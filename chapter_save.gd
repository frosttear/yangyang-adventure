extends RefCounted

enum Checkpoint { NONE, PROLOGUE, MARKET_OPENED, LETTER_DELIVERED, APPLES_DELIVERED, MARKET_LIT }

const SAVE_PATH := "user://chapter.save"
const FORMAT_VERSION := 1


static func load_checkpoint() -> Checkpoint:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null or file.get_length() != 2 or file.get_8() != FORMAT_VERSION:
		return Checkpoint.NONE
	var checkpoint := file.get_8()
	if checkpoint < Checkpoint.PROLOGUE or checkpoint > Checkpoint.MARKET_LIT:
		return Checkpoint.NONE
	return checkpoint as Checkpoint


static func save_checkpoint(checkpoint: Checkpoint) -> bool:
	var temporary_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not open the chapter save.")
		return false
	file.store_8(FORMAT_VERSION)
	file.store_8(checkpoint)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SAVE_PATH)
	if error != OK:
		push_warning("Could not write the chapter save: %s" % error_string(error))
	return error == OK
