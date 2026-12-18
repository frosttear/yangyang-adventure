extends RefCounted

const Save := preload("res://game/core/chapter_save.gd")
const PATH := "user://endings.unlock"
const ENDS := [Save.Wind.END,Save.Snow.END,Save.Workshop.Stage.END,Save.Tide.Stage.END,
	Save.Garden.Stage.END,Save.Rain.Stage.END,Save.FirstSnow.Stage.END]

# The adventure is linear. Keep the highest cleared level across new games.
static func remember(count: int) -> int:
	if Save.trial:
		Save.trial.ends = maxi(count,Save.trial.ends)
		return Save.trial.ends
	var old := 0
	var file := FileAccess.open(PATH,FileAccess.READ)
	if file and file.get_length()==1:
		old = file.get_8()
		if old>ENDS.size()+1: old = 0
	if count<=old: return old
	file = FileAccess.open(PATH,FileAccess.WRITE)
	if file: file.store_8(count)
	return count

static func sync() -> int:
	var cp := Save.load_checkpoint()
	# Lighting the market precedes eating the treat. Only seeing the picture
	# or reaching the windmill proves the first ending has played.
	if cp<Save.Checkpoint.WINDMILL: return remember(0)
	var index := cp-Save.Checkpoint.WINDMILL
	return remember(index+2 if Save.load_detail(cp).x==ENDS[index] else index+1)
