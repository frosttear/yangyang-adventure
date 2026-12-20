extends RefCounted

const Save := preload("res://game/core/chapter_save.gd")
const Snow := preload("res://game/levels/snow/snow_puzzles.gd")
const Mill := preload("res://game/levels/windmill/windmill_puzzles.gd")
enum Kind { BOX, PHOTO, SIGN, ICE, PRESS, HANOI, RAIN, POINTS, RAIL, HIDE, QUIET, BRIDGE, OIL, FERRY, SHADOW, FLASH, CAST, COMPARE, CLASSIC, MIRROR, TIDAL, SPRINGS, PRINTS, CHANNEL }
const STEPS := [-1,-8,8,1]
const ICE_DEPTH := [3,6,10]

static func unlocked() -> int:
	var cp := Save.load_checkpoint()
	if cp == Save.Checkpoint.FIRST_SNOW:
		var chapter := Save.FirstSnow.chapter(Save.load_detail(cp).x)
		return 11 if chapter>=3 else 9 if chapter>=1 else 7
	if cp == Save.Checkpoint.RAIN:
		return 7 if Save.Rain.chapter(Save.load_detail(cp).x)>=2 else 6
	if cp == Save.Checkpoint.GARDEN: return 6
	if cp > Save.Checkpoint.SNOW: return 5
	if cp == Save.Checkpoint.SNOW:
		var s := Save.load_detail(cp).x
		if s >= Snow.Stage.PRESS: return 5
		if s >= Snow.Stage.FIRST: return 4
		if s >= Snow.Stage.SIGN: return 3
		return 2
	if cp == Save.Checkpoint.WINDMILL:
		return 1 if Save.load_windmill().x in [Mill.Stage.INTRO,Mill.Stage.MEET] else 2
	return 1 if cp >= Save.Checkpoint.LETTER_DELIVERED else 0

static func snow_board(game: Snow, kind: int, level: int) -> void:
	match kind:
		Kind.SIGN:
			game.start(Snow.Stage.SIGN)
			var inside := [1,2,3,4]
			inside.shuffle()
			game.grooves = [0]+inside+[5]
			game.state = [1,2,3,4,5]
			var order := range(5)
			order.shuffle()
			for i in range(1,3+level):
				game.state[order[i]] = order[i-1]+1
			game.state[order[0]] = order[2+level]+1
			order.shuffle()
			for i in level*2: game.state[order[i]] *= -1
		Kind.ICE:
			game.start(Snow.Stage.FIRST)
			var cells := range(49).filter(func(i): return i not in Snow.ROCKS)
			for attempt in 10:
				cells.shuffle()
				game.state = cells.slice(0,2) if attempt<9 else Snow.START[2].duplicate()
				if game.route(ICE_DEPTH[level]): break
		Kind.PRESS:
			game.start(Snow.Stage.PRESS)
			var symbols := range(5)
			symbols.shuffle()
			game.ticket = symbols.slice(0,3)
			# Back up from the requested imprint by a known number of pulls.
			game.state = [game.ticket[2],game.ticket[1],game.ticket[0]]
			var pulls := range(12)
			pulls.shuffle()
			for i in randi_range(2+level*3,4+level*3):
				for wheel in Snow.LEVERS[pulls[i]%3]:
					game.state[wheel] = posmod(game.state[wheel]-1,5)

const CRATES := preload("res://game/arcade/arcade_crates.gd").BOARDS

# Reflect the entire room, including its walls. Keep adventure boards untouched.
static func crates(game: Mill, level: int, index: int, flip: int) -> int:
	var puzzle: Array = CRATES[level][index]
	var layout: String = puzzle[0]
	game.start(Mill.Stage.STORE)
	game.board = []
	game.goals.clear()
	game.state = [0]
	for y in 7:
		var row := ""
		for x in 8:
			var cell := 8*y+x
			var source := 8*(6-y if flip&2 else y)+(7-x if flip&1 else x)
			var tile := layout[source]
			row += tile
			match tile:
				"@", "+":
					game.state[0] = cell
					if tile=="+": game.goals.append(cell)
				"$": game.state.append(cell)
				".": game.goals.append(cell)
		game.board.append(row)
	return puzzle[1]

# Move the smaller disks to the spare peg before moving the largest misplaced
# one. The resulting full stack then takes 2^i - 1 moves to reach the target.
static func hanoi_distance(disks: Array, target: int) -> int:
	var steps := 0
	for i in range(disks.size()-1,-1,-1):
		if disks[i]!=target:
			steps += 1<<i
			target = 3-target-disks[i]
	return steps

static func hanoi(level: int, previous: Array) -> Array:
	var disks := []
	while true:
		disks.clear()
		for i in level+3: disks.append(randi_range(0,2))
		if disks!=previous and hanoi_distance(disks,2)>=[5,11,22][level]: break
	return disks
