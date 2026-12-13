extends RefCounted

enum Checkpoint { NONE, PROLOGUE, MARKET_OPENED, LETTER_DELIVERED, APPLES_DELIVERED, MARKET_LIT, WINDMILL, SNOW, WORKSHOP, TIDE, GARDEN, RAIN }
const Rain := preload("res://rain_state.gd")
const Garden := preload("res://garden_state.gd")
const Tide := preload("res://tide_state.gd")
const Workshop := preload("res://workshop_state.gd")

const SAVE_PATH := "user://chapter.save"
const FORMAT_VERSION := 1


static func load_checkpoint() -> Checkpoint:
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null or file.get_length() < 2 or file.get_8() != FORMAT_VERSION:
		return Checkpoint.NONE
	var checkpoint := file.get_8()
	if checkpoint < Checkpoint.PROLOGUE or checkpoint > Checkpoint.RAIN:
		return Checkpoint.NONE
	if checkpoint == Checkpoint.RAIN:
		if file.get_length()!=4 or not Rain.valid(file.get_8(),file.get_8()): return Checkpoint.NONE
		return Checkpoint.RAIN
	if checkpoint == Checkpoint.GARDEN:
		if file.get_length()!=4 or not Garden.valid(file.get_8(),file.get_8()): return Checkpoint.NONE
		return Checkpoint.GARDEN
	if checkpoint == Checkpoint.TIDE:
		var length := file.get_length()
		if length<4 or length>46 or length%2: return Checkpoint.NONE
		var stage := file.get_8()
		if stage==Tide.Stage.FIT and file.get_8()>=24: return Checkpoint.NONE
		if stage>Tide.Stage.TRAIL or (length>4 and stage not in Tide.WINDOWS): return Checkpoint.NONE
		return Checkpoint.TIDE
	if checkpoint in [Checkpoint.WINDMILL, Checkpoint.SNOW, Checkpoint.WORKSHOP]:
		var last: int = preload("res://windmill_puzzles.gd").Stage.GROUP if checkpoint == Checkpoint.WINDMILL else preload("res://snow_puzzles.gd").Stage.END
		if checkpoint == Checkpoint.WORKSHOP:
			last = Workshop.Stage.END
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


static func load_moves() -> PackedByteArray:
	if load_checkpoint()!=Checkpoint.TIDE: return PackedByteArray()
	var file := FileAccess.open(SAVE_PATH,FileAccess.READ)
	file.seek(4)
	return file.get_buffer(file.get_length()-4) if file.get_length()>4 else PackedByteArray()


static func save_checkpoint(checkpoint: Checkpoint, detail := Vector2i.ZERO, moves := PackedByteArray()) -> bool:
	var temporary_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not open the chapter save.")
		return false
	file.store_8(FORMAT_VERSION)
	file.store_8(checkpoint)
	if checkpoint in [Checkpoint.WINDMILL, Checkpoint.SNOW, Checkpoint.WORKSHOP, Checkpoint.TIDE, Checkpoint.GARDEN, Checkpoint.RAIN]:
		file.store_8(detail.x)
		file.store_8(detail.y)
	if checkpoint==Checkpoint.TIDE and not moves.is_empty(): file.store_buffer(moves)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temporary_path, SAVE_PATH)
	if error != OK:
		push_warning("Could not write the chapter save: %s" % error_string(error))
	return error == OK


static func replay_chapters() -> Array[Dictionary]:
	var checkpoint := load_checkpoint()
	if checkpoint == Checkpoint.NONE:
		return []
	var wind := preload("res://windmill_puzzles.gd").Stage
	var snow := preload("res://snow_puzzles.gd").Stage
	var entries: Array[Dictionary] = []
	var titles := ["序章 · 仔仔的围巾", "第一章 · 集市开张", "第二章 · 送到蓝窗的信",
		"第三章 · 苹果从哪边来", "第四章 · 留一盏灯", "第五章 · 风车房的水闸",
		"第六章 · 浮桥", "第七章 · 渡口寄存处", "第八章 · 灯塔上的朋友",
		"第九章 · 雪坡驿站", "第十章 · 冰上的热茶", "第十一章 · 无名的信",
		"第十二章 · 明年的邮戳"]
	titles.append_array(Workshop.TITLES)
	titles.append_array(Tide.TITLES)
	titles.append_array(Garden.TITLES)
	titles.append_array(Rain.TITLES)
	var latest := mini(checkpoint, Checkpoint.APPLES_DELIVERED)
	if checkpoint == Checkpoint.WINDMILL:
		var stage := load_windmill().x
		latest = 5
		if stage in [wind.LANDING, wind.BRIDGE, wind.CROSSING]:
			latest = 6
		elif stage in [wind.PIER, wind.QUAY, wind.OIL, wind.FERRY]:
			latest = 7
		elif stage in [wind.TOWER, wind.LIGHT, wind.FOCUS, wind.SHADOW, wind.LIT,
				wind.RETURN, wind.HOME, wind.GROUP, wind.CAMERA, wind.END]:
			latest = 8
	elif checkpoint == Checkpoint.SNOW:
		var stage := load_detail(checkpoint).x
		latest = 12 if stage >= snow.DESK else (11 if stage >= snow.DOOR else (10 if stage >= snow.POND else 9))
	elif checkpoint == Checkpoint.WORKSHOP:
		latest = 13 + Workshop.chapter(load_detail(checkpoint).x)
	elif checkpoint == Checkpoint.TIDE:
		latest = 17 + Tide.chapter(load_detail(checkpoint).x)
	elif checkpoint == Checkpoint.GARDEN:
		latest = 21 + Garden.chapter(load_detail(checkpoint).x)
	elif checkpoint == Checkpoint.RAIN:
		latest = 25 + Rain.chapter(load_detail(checkpoint).x)
	var starts := [wind.INTRO, wind.LANDING, wind.PIER, wind.TOWER,
		snow.INTRO, snow.POND, snow.DOOR, snow.DESK]
	starts.append_array(Workshop.STARTS)
	starts.append_array(Tide.STARTS)
	starts.append_array(Garden.STARTS)
	starts.append_array(Rain.STARTS)
	for i in range(latest + 1):
		var level := i if i < 5 else (Checkpoint.WINDMILL if i < 9 else Checkpoint.SNOW)
		if i >= 13: level = Checkpoint.WORKSHOP
		if i >= 17: level = Checkpoint.TIDE
		if i >= 21: level = Checkpoint.GARDEN
		if i >= 25: level = Checkpoint.RAIN
		var detail := Vector2i(starts[i - 5], 0) if i >= 5 else Vector2i.ZERO
		if level==Checkpoint.RAIN: detail.y = Rain.initial(detail.x)
		if level==Checkpoint.GARDEN: detail.y = Garden.initial(detail.x)
		entries.append({"title": titles[i], "checkpoint": level, "detail": detail})
	return entries
