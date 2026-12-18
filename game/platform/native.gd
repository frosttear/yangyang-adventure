extends "res://game/platform/services.gd"

func supports_files() -> bool:
	return true

func copy_code(value: String, done: Callable) -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(value)
		done.call(DisplayServer.clipboard_get() == value)

func import_file(host: Node, limit: int, done: Callable) -> void:
	var dialog := _dialog(host, "")
	dialog.file_selected.connect(func(path: String):
		dialog.queue_free()
		done.call(read(path, limit).get_string_from_utf8()))
	dialog.popup_centered_ratio(0.85)

func export_file(host: Node, filename: String, data: String, done: Callable) -> void:
	var dialog := _dialog(host, filename)
	dialog.file_selected.connect(func(path: String):
		dialog.queue_free()
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(data)
			file.flush()
		done.call("文件已导出。" if file and file.get_error()==OK else "导出失败，请检查文件权限。"))
	dialog.popup_centered_ratio(0.85)

func _dialog(host: Node, filename: String) -> FileDialog:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE if filename.is_empty() else FileDialog.FILE_MODE_SAVE_FILE
	dialog.filters = PackedStringArray(["*.json"])
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	dialog.current_file = filename
	dialog.use_native_dialog = true
	host.add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	return dialog
