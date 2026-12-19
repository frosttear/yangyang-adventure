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

# Spread decoding over frames. The scene owns the textures, not the global SDK.
var last_decode := -1

func texture(host: Node, path: String) -> Texture2D:
	if not path.begins_with("windmill/"):
		return super.texture(host, path)
	if sdk == null: return null
	var request = sdk.loadWindmill()
	var tree := host.get_tree()
	while request.state == "loading" or last_decode == Engine.get_process_frames():
		await tree.process_frame
		if not is_instance_valid(host) or not host.is_inside_tree(): return null
	if request.state != "ready": return null
	last_decode = Engine.get_process_frames()
	var buffer = sdk.windmillBytes(path)
	if buffer == null: return null
	var bytes: PackedByteArray = buffer if buffer is PackedByteArray else JavaScriptBridge.js_buffer_to_packed_byte_array(buffer)
	var image := Image.new()
	if image.load_webp_from_buffer(bytes) != OK: return null
	return ImageTexture.create_from_image(image)
