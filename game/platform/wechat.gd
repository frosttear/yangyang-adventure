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
var windmill_zip: ZIPReader
var last_decode := -1
var windmill_error := ""

func _art_failure(code: String, path: String) -> Texture2D:
	common_textures.clear()
	if windmill_zip:
		windmill_zip.close()
		windmill_zip = null
	windmill_error = code
	if path.ends_with("places.webp") or code in ["W06","W07"]: push_warning("[Windmill] %s %s" % [code, path])
	if sdk != null: sdk.invalidateWindmill()
	return null

func release_windmill() -> void:
	common_textures.clear()

func prefetch_windmill() -> void:
	if sdk != null: sdk.loadWindmill(true)

func texture(host: Node, path: String) -> Texture2D:
	if not path.begins_with("windmill/"):
		return super.texture(host, path)
	if sdk == null: return _art_failure("W01", path)
	if common_textures.has(path): return common_textures[path]
	var request = sdk.loadWindmill()
	var tree := host.get_tree()
	while request.state == "loading" or last_decode == Engine.get_process_frames():
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree(): return null
	if request.state != "ready":
		var code: String = {"download":"W02", "read":"W03", "copy":"W04"}.get(str(request.phase),"W01")
		return _art_failure(code, path)
	last_decode = Engine.get_process_frames()
	var start := Time.get_ticks_usec()
	if windmill_zip == null:
		var archive := ZIPReader.new()
		if archive.open(str(request.archive)) != OK: return _art_failure("W05", path)
		windmill_zip = archive
	var bytes := windmill_zip.read_file(path.get_file())
	var read_at := Time.get_ticks_usec()
	if bytes.is_empty(): return _art_failure("W06", path)
	var image := Image.new()
	if image.load_webp_from_buffer(bytes) != OK: return _art_failure("W07", path)
	var decoded_at := Time.get_ticks_usec()
	var texture := ImageTexture.create_from_image(image)
	print("[Windmill] ", path, " read/decode/upload us=", read_at-start, "/", decoded_at-read_at, "/", Time.get_ticks_usec()-decoded_at)
	if path in COMMON: common_textures[path] = texture
	return texture

func loading_failure(level_name: String) -> String:
	var phase := "资源文件"
	if windmill_error == "W02": phase = "下载"
	if windmill_error == "W07": phase = "图片解码"
	return "%s加载失败（%s · %s），请重试" % [level_name,phase,windmill_error]
