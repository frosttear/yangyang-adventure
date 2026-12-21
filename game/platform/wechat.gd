extends "res://game/platform/services.gd"

# The exporter installs this bridge before loading project.binary.
const Stats := preload("res://game/core/session_stats.gd")
const PREFIX := "yy.market.v1."
var sdk = JavaScriptBridge.get_interface("godotMiniGameBridgeV1")

func traffic_report() -> String:
	var result := "\n微信图片读取成功　%d 张　最长 %d"%[Stats.pictures,Stats.peak_image_ms]
	result += "\n内存警告 %d 次　微信脚本异常 %d 次"%[Stats.memory_warnings,Stats.runtime_errors]
	if sdk is JavaScriptObject:
		var cells := str(sdk.artReport()).split(",")
		if cells.size()==3:
			result += "\n图片缓存命中 %s 次，下载尝试 %s 次，失败 %s 次（含重试）"%[cells[0],cells[1],cells[2]]
	return result

func can_share() -> bool:
	return sdk is JavaScriptObject and sdk.canShare()

func share_card(title: String, jpeg := PackedByteArray()) -> bool:
	return can_share() and sdk.shareCard(title,Marshalls.raw_to_base64(jpeg) if not jpeg.is_empty() else "")

func has_bonus() -> bool:
	return sdk is JavaScriptObject and sdk.hasBonus()

func watch_bonus(host: Node) -> String:
	if not has_bonus(): return "failed"
	var job = sdk.watchBonus()
	while job.state=="pending":
		await host.get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree(): return "cancel"
	return str(job.state)

func pulse() -> void:
	if sdk is JavaScriptObject: sdk.feedback()

func has_touch() -> bool:
	return true

func compact_controls(_window: Window) -> bool:
	return true

# The top-right system menu is outside Godot. Convert its inside corner
# into design coordinates after accounting for KEEP letterboxing.
var safe_transform := Transform2D.IDENTITY
var album_sheet := Vector2.ZERO
var walking := false
var borders: CanvasLayer

# The world extends beyond the camera in walking scenes. Mask any parts
# uncovered by the host transform, without intercepting touch events.
func _borders(window: Window, view: Vector2) -> void:
	if safe_transform==Transform2D.IDENTITY:
		if is_instance_valid(borders): borders.hide()
		return
	if not is_instance_valid(borders):
		borders = CanvasLayer.new()
		borders.layer = 120
		for i in 4:
			var bar := ColorRect.new()
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar.color = Color("#30231d")
			borders.add_child(bar)
		window.add_child.call_deferred(borders)
	borders.show()
	var outer := safe_transform.affine_inverse()*Rect2(Vector2.ZERO,view)
	var edges := [Rect2(outer.position,Vector2(outer.size.x,-outer.position.y)),
		Rect2(outer.position,Vector2(-outer.position.x,outer.size.y)),
		Rect2(view.x,outer.position.y,outer.end.x-view.x,outer.size.y),
		Rect2(outer.position.x,view.y,outer.size.x,outer.end.y-view.y)]
	for i in 4:
		var bar := borders.get_child(i) as ColorRect
		bar.position = edges[i].position
		bar.size = Vector2(edges[i].size).max(Vector2.ZERO)


func _menu_corner() -> Vector2:
	if sdk is JavaScriptObject:
		var bounds: String = sdk.menuBounds()
		if not bounds.is_empty():
			var pair: Array = JSON.parse_string(bounds)
			return Vector2(pair[0],pair[1])
	return Vector2(0.78,0.18)

static func menu_cut(screen: Vector2, view: Vector2, corner: Vector2) -> Vector2:
	if screen.x<=0 or screen.y<=0: return Vector2.ZERO
	var fit := minf(screen.x/view.x,screen.y/view.y)
	var point := (screen*corner-(screen-view*fit)/2)/fit
	return Vector2(maxf(0,view.x-point.x),maxf(0,point.y))

static func fit_menu(view: Vector2, cut: Vector2) -> Transform2D:
	if cut.x<=0 or cut.y<=0: return Transform2D.IDENTITY
	# Reserve whichever edge takes less space, preserving the scene aspect.
	var top := cut.y/view.y <= cut.x/view.x
	var factor := 1.0-(cut.y/view.y if top else cut.x/view.x)
	var gap := view*(1.0-factor)
	var offset := Vector2(gap.x/2,gap.y) if top else Vector2(0,gap.y/2)
	return Transform2D(0,Vector2.ONE*factor,0,offset)

func _resize(window: Window) -> float:
	var view := Vector2(window.content_scale_size)
	var cut := menu_cut(Vector2(window.size),view,_menu_corner())
	var inset := 0.0
	walk_inset = 0.0
	# Touch walking puts the journal in the bottom strip. Only the roam
	# toolbar occupies the top right; leave space for the journal overlay.
	if walking and cut.y<=80 and cut.x<=250:
		walk_inset = maxf(0,cut.x-88) if cut.y>0 else 0.0
		cut = Vector2.ZERO
	if album_sheet.x>0:
		var overlap := cut-(view-album_sheet)/2
		if overlap.x<=0 or overlap.y<=0:
			cut = Vector2.ZERO
		elif overlap.y<79 and album_sheet.x-overlap.x>=900:
			inset = overlap.x
			cut = Vector2.ZERO
	safe_transform = fit_menu(view,cut)
	window.global_canvas_transform = safe_transform
	_borders(window,view)
	return inset

# Retain the JS callback for the lifetime of this host, not the current scene.
var lifecycle: JavaScriptObject
var hidden := false
var previous_mute := false

func _lifecycle(args: Array, window: Window) -> void:
	match args[0]:
		"hide":
			if hidden: return
			hidden = true
			previous_mute = AudioServer.is_bus_mute(0)
			AudioServer.set_bus_mute(0,true)
			window.get_tree().call_group("touch_pads","reset_input")
		"show":
			if not hidden: return
			hidden = false
			AudioServer.set_bus_mute(0,previous_mute)
			_resize.call_deferred(window)
		"script_error":
			Stats.runtime_errors += 1
		"memory":
			Stats.memory_warnings += 1
			release_windmill()

func _fit(window: Window, logical_size: Vector2i, sheet := Vector2.ZERO, walk := false) -> float:
	if lifecycle==null and sdk is JavaScriptObject:
		lifecycle = JavaScriptBridge.create_callback(_lifecycle.bind(window))
		sdk.watchGame(lifecycle)
	walking = walk
	album_sheet = sheet
	var resize := _resize.bind(window)
	if not window.size_changed.is_connected(resize):
		window.size_changed.connect(resize)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = logical_size
	return _resize(window)

func album_view(window: Window, logical_size: Vector2i, sheet: Vector2) -> float:
	return _fit(window,logical_size,sheet)

func game_view(window: Window, visible_height: int, _backing_height: int, walk: bool) -> void:
	_fit(window,Vector2i(1280,visible_height),Vector2.ZERO,walk)

func title_view(window: Window, logical_size: Vector2i, _home := false) -> void:
	_fit(window,logical_size)

func _key(path: String) -> String:
	return PREFIX + path.trim_prefix("user://")

func exists(path: String) -> bool:
	return sdk != null and sdk.storageGet(_key(path), "") != ""

func read(path: String, limit := -1) -> PackedByteArray:
	if sdk == null: return PackedByteArray()
	var encoded := str(sdk.storageGet(_key(path), ""))
	if encoded.is_empty() or (limit >= 0 and encoded.length() > 2 * limit):
		return PackedByteArray()
	if encoded.length() % 2 or not encoded.is_valid_hex_number(false):
		return PackedByteArray()
	return encoded.hex_decode()

func write(path: String, data: PackedByteArray) -> bool:
	var ok := _write_data(path,data)
	if not ok: Stats.save_failures += 1
	return ok

func _write_data(path: String, data: PackedByteArray) -> bool:
	if sdk == null: return false
	var key := _key(path)
	var encoded := data.hex_encode()
	if data.is_empty():
		sdk.storageRemove(key)
	else:
		sdk.storageSet(key, encoded)
	# The SDK catches storage exceptions. Confirm persistence before notifying the player.
	return sdk.storageGet(key, "") == encoded

func copy_code(value: String, done: Callable) -> void:
	if sdk != null: sdk.setClipboard(value)
	# setClipboard has no completion result. Keep manual copy available.
	done.call(false)

# Keep only the two shared sheets for a same-session resume. Scenery stays
# with the active book and is released at route boundaries.
const COMMON := ["windmill/cast.webp", "windmill/places.webp"]
var common_textures: Dictionary[String, Texture2D] = {}
# WebP decoding is synchronous. Spend at most one budget before yielding,
# and leave recovery frames after expensive images on slower devices.
const DECODE_BUDGET_US := 6000
var budget_frame := -1
var spent_us := 0
var resume_frame := 0
var reading := false
var windmill_error := ""

func _charge_decode(frame: int, elapsed_us: int) -> void:
	if frame != budget_frame:
		budget_frame = frame
		spent_us = 0
	spent_us += elapsed_us
	if spent_us >= DECODE_BUDGET_US:
		resume_frame = frame + clampi(ceili(float(spent_us) / 16667.0), 1, 3)

func _art_failure(code: String, path: String) -> Texture2D:
	windmill_error = code
	Stats.failed(code)
	if sdk != null and code in ["W03", "W04", "W06", "W07"]: sdk.invalidateWindmill(path.get_base_dir())
	push_warning("[Windmill] %s %s" % [code, path])
	return null

func release_windmill() -> void:
	common_textures.clear()

const BOOKS := ["windmill", "snow", "workshop", "tide", "garden", "rain", "first_snow"]

func prefetch_windmill(folder := "windmill") -> void:
	if sdk != null: sdk.loadWindmill(true, folder)

func texture(host: Node, path: String) -> Texture2D:
	var requested := Time.get_ticks_msec()
	var folder := path.get_base_dir()
	if folder not in BOOKS and folder != "album":
		return super.texture(host, path)
	if sdk == null: return _art_failure("W01", path)
	if common_textures.has(path): return common_textures[path]
	var pack = sdk.loadWindmill(false, folder)
	var tree := host.get_tree()
	var remote: bool = (pack is JavaScriptObject or pack is Dictionary) and pack.remote == true
	while pack.state == "loading" or (not remote and reading):
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree(): return null
		if common_textures.has(path): return common_textures[path]
	if pack.state != "ready": return _art_failure("W02", path)
	# CDN jobs share a bounded JS queue. Waiting on a network request must
	# not own the archive lock or prevent other images from completing.
	if not remote: reading = true
	var start := Time.get_ticks_usec()
	var request = sdk.readWindmill(path)
	var deadline := 0
	while request.state == "loading" or Engine.get_process_frames() < resume_frame:
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			if not remote: reading = false
			return null
		if remote and request.state == "loading" and request.active:
			if deadline == 0: deadline = Time.get_ticks_msec() + 55000
			if Time.get_ticks_msec() < deadline: continue
			return _art_failure("TIME",path)
	if not remote: reading = false
	if request.state != "ready":
		return _art_failure(str(request.error) if remote else "W03", path)
	var buffer = request.data
	var bytes: PackedByteArray
	if buffer is PackedByteArray:
		bytes = buffer
	elif buffer is JavaScriptObject and JavaScriptBridge.is_js_buffer(buffer):
		bytes = JavaScriptBridge.js_buffer_to_packed_byte_array(buffer)
	else:
		return _art_failure("W04", path)
	var read_at := Time.get_ticks_usec()
	if bytes.is_empty(): return _art_failure("W06", path)
	var image := Image.new()
	if image.load_webp_from_buffer(bytes) != OK: return _art_failure("W07", path)
	var decoded_at := Time.get_ticks_usec()
	var texture := ImageTexture.create_from_image(image)
	var finished := Time.get_ticks_usec()
	Stats.pictures += 1
	Stats.peak_image_ms = maxi(Stats.peak_image_ms,Time.get_ticks_msec()-requested)
	_charge_decode(Engine.get_process_frames(), finished - read_at)
	print("[Windmill] ", path, " read/decode/upload us=", read_at-start, "/", decoded_at-read_at, "/", finished-decoded_at)
	if path in COMMON: common_textures[path] = texture
	return texture

func loading_failure(level_name: String) -> String:
	var phase := "资源文件"
	if windmill_error in ["W02","NET","TIME","TLS"]: phase = "下载"
	if windmill_error == "DOMAIN": phase = "下载域名"
	if windmill_error == "READ": phase = "文件读取"
	if windmill_error == "PATH": phase = "文件路径"
	if windmill_error == "CRC": phase = "图片校验"
	if windmill_error.begins_with("HTTP"): phase = "资源响应"
	if windmill_error == "W07": phase = "图片解码"
	return "%s加载失败（%s · %s），请重试" % [level_name,phase,windmill_error]

func request_code(done: Callable) -> bool:
	if sdk == null: return false
	_read_code(sdk.readSaveCode(),done)
	return true

func _read_code(request,done: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var deadline := Time.get_ticks_msec()+12000
	while not request.done and Time.get_ticks_msec()<deadline:
		await tree.process_frame
	if done.is_valid(): done.call(str(request.value))

func has_rank() -> bool:
	return sdk != null and sdk.hasRank()

func rank_message(message: Dictionary) -> bool:
	return sdk != null and sdk.rankMessage(JSON.stringify(message))

func draw_rank(area: Rect2, extent: Vector2) -> bool:
	area = safe_transform * area
	return sdk != null and sdk.drawRank(area.position.x,area.position.y,area.size.x,area.size.y,extent.x,extent.y)

func save_photo(host: Node, jpg: PackedByteArray, done: Callable) -> void:
	if sdk==null:
		done.call("暂时无法使用相册")
		return
	var request = sdk.savePhoto(Marshalls.raw_to_base64(jpg))
	var deadline := Time.get_ticks_msec()+45000
	while not request.done and Time.get_ticks_msec()<deadline:
		await host.get_tree().process_frame
	if done.is_valid():
		done.call("照片已保存到相册" if request.ok else "未保存，请检查相册权限或可用空间")
