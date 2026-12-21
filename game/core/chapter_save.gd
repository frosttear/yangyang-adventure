extends RefCounted

const Platform := preload("res://game/platform/platform.gd")

enum Checkpoint { NONE, PROLOGUE, MARKET_OPENED, LETTER_DELIVERED, APPLES_DELIVERED, MARKET_LIT, WINDMILL, SNOW, WORKSHOP, TIDE, GARDEN, RAIN, FIRST_SNOW }
const FirstSnow := preload("res://game/levels/first_snow/first_snow_state.gd")
const LETTER := "user://winter-letter"
const Rain := preload("res://game/levels/rain/rain_state.gd")
const Garden := preload("res://game/levels/garden/garden_state.gd")
const Tide := preload("res://game/levels/tide/tide_state.gd")
const Workshop := preload("res://game/levels/workshop/workshop_state.gd")

const Backup := preload("res://game/core/backup.gd")
const SAVE_PATH := "user://chapter.save"
const FORMAT_VERSION := 1


# A trial lives only until the next visit to the title screen.
static var trial := {}

static func bytes() -> PackedByteArray:
	if trial: return trial.raw
	var raw := Platform.current.read(SAVE_PATH,46)
	if raw.size()>0 and raw[0]>FORMAT_VERSION: return PackedByteArray()
	return Backup.recover(SAVE_PATH,46,func(data): return validate(data)!=Checkpoint.NONE,raw)

static func wish() -> int:
	if trial: return trial.wish
	var data := Platform.current.read(LETTER, 1)
	return data[0] if data.size() == 1 and data[0] < 3 else -1

static func load_checkpoint() -> Checkpoint:
	return validate(bytes())

static func validate(raw: PackedByteArray) -> Checkpoint:
	if raw.size()<2 or raw[0]!=FORMAT_VERSION: return Checkpoint.NONE
	var checkpoint := raw[1]
	if checkpoint < Checkpoint.PROLOGUE or checkpoint > Checkpoint.FIRST_SNOW:
		return Checkpoint.NONE
	if checkpoint == Checkpoint.FIRST_SNOW:
		if raw.size()!=4: return Checkpoint.NONE
		var at := raw[2]
		if not FirstSnow.STARTS.has(at) and at!=FirstSnow.Stage.END: return Checkpoint.NONE
		return checkpoint if raw[3]==0 else Checkpoint.NONE
	if checkpoint == Checkpoint.RAIN:
		if raw.size()!=4 or not Rain.valid(raw[2],raw[3]): return Checkpoint.NONE
		return Checkpoint.RAIN
	if checkpoint == Checkpoint.GARDEN:
		if raw.size()!=4 or not Garden.valid(raw[2],raw[3]): return Checkpoint.NONE
		return Checkpoint.GARDEN
	if checkpoint == Checkpoint.TIDE:
		var length := raw.size()
		if length<4 or length>46 or length%2: return Checkpoint.NONE
		var stage := raw[2]
		if stage==Tide.Stage.FIT and raw[3]>=24: return Checkpoint.NONE
		if stage>Tide.Stage.TRAIL or (length>4 and stage not in Tide.WINDOWS): return Checkpoint.NONE
		return Checkpoint.TIDE
	if checkpoint in [Checkpoint.WINDMILL, Checkpoint.SNOW, Checkpoint.WORKSHOP]:
		var last: int = preload("res://game/levels/windmill/windmill_puzzles.gd").Stage.GROUP if checkpoint == Checkpoint.WINDMILL else preload("res://game/levels/snow/snow_puzzles.gd").Stage.END
		if checkpoint == Checkpoint.WORKSHOP:
			last = Workshop.Stage.END
		if raw.size() != 4 or raw[2] > last:
			return Checkpoint.NONE
	elif raw.size() != 2:
		return Checkpoint.NONE
	return checkpoint as Checkpoint


static func load_windmill() -> Vector2i:
	return load_detail(Checkpoint.WINDMILL)


static func load_detail(expected: Checkpoint) -> Vector2i:
	var raw := bytes()
	if raw.size()<4 or validate(raw)!=expected: return Vector2i.ZERO
	return Vector2i(raw[2],raw[3])

static func load_moves() -> PackedByteArray:
	var raw := bytes()
	return raw.slice(4) if validate(raw)==Checkpoint.TIDE else PackedByteArray()

static func save_checkpoint(checkpoint: Checkpoint, detail := Vector2i.ZERO, moves := PackedByteArray()) -> bool:
	var raw := PackedByteArray([FORMAT_VERSION,checkpoint])
	if checkpoint>=Checkpoint.WINDMILL: raw.append_array(PackedByteArray([detail.x,detail.y]))
	if checkpoint==Checkpoint.TIDE: raw.append_array(moves)
	if trial:
		trial.raw = raw
		if checkpoint==Checkpoint.SNOW and detail.x==Snow.END: trial.wish = detail.y
		return true
	var old := Platform.current.read(SAVE_PATH,46)
	if old.size()>0 and old[0]>FORMAT_VERSION: return false
	if not Platform.current.write(SAVE_PATH, raw):
		push_warning("Could not write the chapter save.")
		return false
	Backup.mirror(SAVE_PATH,raw)
	if checkpoint == Checkpoint.PROLOGUE:
		Platform.current.write(LETTER, PackedByteArray())
	elif checkpoint == Checkpoint.SNOW and detail.x == Snow.END:
		Platform.current.write(LETTER, PackedByteArray([detail.y]))
	return true


const Wind := preload("res://game/levels/windmill/windmill_puzzles.gd").Stage
const Snow := preload("res://game/levels/snow/snow_puzzles.gd").Stage
const BOOK_STARTS := {
	Checkpoint.WINDMILL: [Wind.INTRO, Wind.LANDING, Wind.PIER, Wind.TOWER],
	Checkpoint.SNOW: [Snow.INTRO, Snow.POND, Snow.DOOR, Snow.DESK],
	Checkpoint.WORKSHOP: Workshop.STARTS,
	Checkpoint.TIDE: Tide.STARTS,
	Checkpoint.GARDEN: Garden.STARTS,
	Checkpoint.RAIN: Rain.STARTS,
	Checkpoint.FIRST_SNOW: FirstSnow.STARTS,
}

# Old saves may point inside a puzzle. Stage ids are not in story order.
static func book_chapter(level: Checkpoint, stage: int) -> int:
	match level:
		Checkpoint.WINDMILL:
			if stage in [Wind.LANDING, Wind.BRIDGE, Wind.CROSSING]: return 1
			if stage in [Wind.PIER, Wind.QUAY, Wind.OIL, Wind.FERRY]: return 2
			if stage in [Wind.TOWER, Wind.LIGHT, Wind.FOCUS, Wind.SHADOW, Wind.LIT,
					Wind.RETURN, Wind.HOME, Wind.GROUP, Wind.CAMERA, Wind.END]: return 3
			return 0
		Checkpoint.SNOW: return BOOK_STARTS[level].bsearch(stage,false)-1
		Checkpoint.WORKSHOP: return Workshop.chapter(stage)
		Checkpoint.TIDE: return Tide.chapter(stage)
		Checkpoint.GARDEN: return Garden.chapter(stage)
		Checkpoint.RAIN: return Rain.chapter(stage)
		Checkpoint.FIRST_SNOW: return FirstSnow.chapter(stage)
	return -1


# Display numbers only. The prologue has its own slot before 1-1.
static func chapter_code(index: int) -> String:
	return "序章" if index == 0 else "%d-%d" % [1+(index-1)/4,1+(index-1)%4]

static func replay_chapters() -> Array[Dictionary]:
	return chapters_for(bytes())

static func chapters_for(raw: PackedByteArray) -> Array[Dictionary]:
	var checkpoint := validate(raw)
	if checkpoint == Checkpoint.NONE:
		return []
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
	titles.append_array(FirstSnow.TITLES)
	var latest := mini(checkpoint, Checkpoint.APPLES_DELIVERED)
	var starts := []
	for level in BOOK_STARTS:
		if level==checkpoint:
			latest = 5 + starts.size() + book_chapter(checkpoint,raw[2])
		starts.append_array(BOOK_STARTS[level])
	for i in range(latest + 1):
		var level := i if i < 5 else (Checkpoint.WINDMILL if i < 9 else Checkpoint.SNOW)
		if i >= 13: level = Checkpoint.WORKSHOP
		if i >= 17: level = Checkpoint.TIDE
		if i >= 21: level = Checkpoint.GARDEN
		if i >= 25: level = Checkpoint.RAIN
		if i >= 29: level = Checkpoint.FIRST_SNOW
		var detail := Vector2i(starts[i - 5], 0) if i >= 5 else Vector2i.ZERO
		if level==Checkpoint.RAIN: detail.y = Rain.initial(detail.x)
		if level==Checkpoint.GARDEN: detail.y = Garden.initial(detail.x)
		entries.append({"title": titles[i], "code": chapter_code(i), "name": titles[i].get_slice(" · ",1),
			"checkpoint": level, "detail": detail})
	return entries
