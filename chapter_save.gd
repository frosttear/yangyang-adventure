extends RefCounted

enum Checkpoint { NONE, PROLOGUE, MARKET_OPENED, LETTER_DELIVERED, APPLES_DELIVERED, MARKET_LIT, WINDMILL, SNOW }

const SAVE_PATH := "user://chapter.save"
const FORMAT_VERSION := 1


static func load_checkpoint() -> Checkpoint:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null or file.get_length() not in [2, 4] or file.get_8() != FORMAT_VERSION:
		return Checkpoint.NONE
	var checkpoint := file.get_8()
	if checkpoint < Checkpoint.PROLOGUE or checkpoint > Checkpoint.SNOW:
		return Checkpoint.NONE
	if checkpoint in [Checkpoint.WINDMILL, Checkpoint.SNOW]:
		var last: int = preload("res://windmill_puzzles.gd").Stage.GROUP if checkpoint == Checkpoint.WINDMILL else preload("res://snow_puzzles.gd").Stage.END
		if file.get_length() != 4 or file.get_8() > last:
			return Checkpoint.NONE
	elif file.get_length() != 2:
		return Checkpoint.NONE
	return checkpoint as Checkpoint


static func load_windmill() -> Vector2i:
	return load_detail(Checkpoint.WINDMILL)


static func load_detail(expected: Checkpoint) -> Vector2i:
	if load_checkpoint() != expected:
		return Vector2i.ZERO
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	file.seek(2)
	return Vector2i(file.get_8(), file.get_8())


static func save_checkpoint(checkpoint: Checkpoint, detail := Vector2i.ZERO) -> bool:
	var temporary_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not open the chapter save.")
		return false
	file.store_8(FORMAT_VERSION)
	file.store_8(checkpoint)
	if checkpoint in [Checkpoint.WINDMILL, Checkpoint.SNOW]:
		file.store_8(detail.x)
		file.store_8(detail.y)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SAVE_PATH)
	if error != OK:
		push_warning("Could not write the chapter save: %s" % error_string(error))
	return error == OK
