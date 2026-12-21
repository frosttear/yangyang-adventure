@abstract
extends RefCounted

var walk_inset := 0.0

func traffic_report() -> String:
	return ""

func can_share() -> bool:
	return false

func share_card(_title: String, _jpeg := PackedByteArray()) -> bool:
	return false

func has_bonus() -> bool:
	return false

func watch_bonus(_host: Node) -> String:
	return "failed"

func pulse() -> void:
	Input.vibrate_handheld(24)

func has_touch() -> bool:
	return DisplayServer.is_touchscreen_available()

func compact_controls(_window: Window) -> bool:
	return false

func game_view(window: Window, visible_height: int, _backing_height: int, _walking: bool) -> void:
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = Vector2i(1280, visible_height)

func title_view(window: Window, logical_size: Vector2i, _home := false) -> void:
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	window.content_scale_size = logical_size

func album_view(window: Window, logical_size: Vector2i, _sheet: Vector2) -> float:
	title_view(window, logical_size)
	return 0.0

func texture(_host: Node, path: String) -> Texture2D:
	if path.begins_with("album/"):
		return load("res://references/photos/yangyang/" + path.get_file()) as Texture2D
	return load("res://assets/" + path) as Texture2D

func exists(path: String) -> bool:
	return FileAccess.file_exists(path)

func read(path: String, limit := -1) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or (limit >= 0 and file.get_length() > limit):
		return PackedByteArray()
	return file.get_buffer(file.get_length())

# An empty record removes an optional save. Never overwrite a good record in place.
func write(path: String, data: PackedByteArray) -> bool:
	var ok := _write_data(path,data)
	if not ok: preload("res://game/core/session_stats.gd").save_failures += 1
	return ok

func _write_data(path: String, data: PackedByteArray) -> bool:
	if data.is_empty():
		return not exists(path) or DirAccess.remove_absolute(path) == OK
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file: return false
	file.store_buffer(data)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(temp, path) == OK

func build_commit() -> String:
	if OS.has_feature("editor"):
		var output := []
		if OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--short=8", "HEAD"], output) == 0:
			return str(output[0]).strip_edges()
	elif FileAccess.file_exists("res://build-commit.txt"):
		return FileAccess.get_file_as_string("res://build-commit.txt").strip_edges()
	return "dev"

# Hosts without file exchange can still import and export save codes.
func supports_files() -> bool:
	return false

func import_file(_host: Node, _limit: int, _done: Callable) -> void:
	pass

func export_file(_host: Node, _filename: String, _data: String, _done: Callable) -> void:
	pass

@abstract func copy_code(value: String, done: Callable) -> void

# Return false to use the game's editable text field.
func request_code(_done: Callable) -> bool:
	return false

func walking_hud(_heading: String, _goal: String, _speech: String, _action: String) -> bool:
	return false

func loading_failure(level_name: String) -> String:
	return level_name + "加载失败，请检查网络后重试"

func has_rank() -> bool:
	return false

func rank_message(_message: Dictionary) -> bool:
	return false

func draw_rank(_area: Rect2, _extent: Vector2) -> bool:
	return false

func save_photo(_host: Node, _jpg: PackedByteArray, done: Callable) -> void:
	done.call("当前平台暂不支持保存照片")
