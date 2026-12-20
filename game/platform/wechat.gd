extends "res://game/platform/services.gd"

# The exporter installs this bridge before loading project.binary.
const PREFIX := "yy.market.v1."
var sdk = JavaScriptBridge.get_interface("godotMiniGameBridgeV1")

func has_touch() -> bool:
	return true

func compact_controls(_window: Window) -> bool:
	return true

func title_view(window: Window, logical_size: Vector2i, _home := false) -> void:
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = logical_size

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
	if sdk != null and code in ["W03", "W04", "W06", "W07"]: sdk.invalidateWindmill(path.get_base_dir())
	push_warning("[Windmill] %s %s" % [code, path])
	return null

func release_windmill() -> void:
	common_textures.clear()

const BOOKS := ["windmill", "snow", "workshop", "tide", "garden", "rain", "first_snow"]

func prefetch_windmill(folder := "windmill") -> void:
	if sdk != null: sdk.loadWindmill(true, folder)

func texture(host: Node, path: String) -> Texture2D:
	var folder := path.get_base_dir()
	if folder not in BOOKS and folder != "album":
		return super.texture(host, path)
	if sdk == null: return _art_failure("W01", path)
	if common_textures.has(path): return common_textures[path]
	var pack = sdk.loadWindmill(false, folder)
	var tree := host.get_tree()
	while pack.state == "loading" or reading:
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree(): return null
		if common_textures.has(path): return common_textures[path]
	if pack.state != "ready": return _art_failure("W02", path)
	# A single outstanding read bounds peak memory even if a full batch starts.
	reading = true
	var start := Time.get_ticks_usec()
	var request = sdk.readWindmill(path)
	while request.state == "loading" or Engine.get_process_frames() < resume_frame:
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			reading = false
			return null
	reading = false
	if request.state != "ready":
		return _art_failure("W02" if pack is JavaScriptObject and pack.remote else "W03", path)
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
	_charge_decode(Engine.get_process_frames(), finished - read_at)
	print("[Windmill] ", path, " read/decode/upload us=", read_at-start, "/", decoded_at-read_at, "/", finished-decoded_at)
	if path in COMMON: common_textures[path] = texture
	return texture

func loading_failure(level_name: String) -> String:
	var phase := "资源文件"
	if windmill_error == "W02": phase = "下载"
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
