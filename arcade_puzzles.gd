extends RefCounted

const Save := preload("res://chapter_save.gd")
const Snow := preload("res://snow_puzzles.gd")
const Mill := preload("res://windmill_puzzles.gd")
enum Kind { BOX, PHOTO, SIGN, ICE, PRESS }
const STEPS := [-1,-8,8,1]
const ICE_DEPTH := [3,6,10]

static func unlocked() -> int:
	var cp := Save.load_checkpoint()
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

# Starting with boxes on goals, walk to a free side and pull a box back.
# Reversing the exact player path is a witness solution for the generated board.
static func crates(game: Mill, level: int) -> Array:
	game.start(Mill.Stage.STORE)
	var solution := []
	var best := -1
	var initial := []
	var targets := []
	var cells := range(56).filter(func(i): return not game.wall(i))
	for attempt in 18:
		cells.shuffle()
		game.state = cells.slice(0,level+2)
		var goals := game.state.slice(1)
		var reverse := []
		for step in 4+level*5:
			var queue := [game.state[0]]
			var routes := {game.state[0]:[]}
			var options := []
			var head := 0
			while head < queue.size():
				var here: int = queue[head]
				head += 1
				for d in STEPS:
					var dest: int = here+d
					if game.wall(dest) or game.state.find(dest,1)>=0: continue
					if not routes.has(dest):
						routes[dest] = routes[here]+[d]
						queue.append(dest)
					var box := game.state.find(here-d,1)
					if box>=1: options.append([here,d,box])
			if options.is_empty(): break
			var choice: Array = options.pick_random()
			reverse.append_array(routes[choice[0]])
			reverse.append(choice[1])
			game.state[0] = choice[0]+choice[1]
			game.state[choice[2]] = choice[0]
			var score := 0
			for box in game.state.slice(1):
				var distance := 99
				for g in goals:
					distance = mini(distance,absi(box%8-g%8)+absi(box/8-g/8))
				score += distance
			if score>best and score>0:
				best = score
				initial = game.state.duplicate()
				targets = goals
				solution = reverse.duplicate()
			if best>=2+level*2: break
		if best>=2+level*2: break
	if initial.is_empty():
		# There is open floor on row 5, even if all random pulls were blocked.
		initial = [41,42,21,35].slice(0,level+2)
		targets = [43,21,35].slice(0,level+1)
		solution = [-1]
	game.state = initial
	game.goals.assign(targets)
	solution.reverse()
	return solution.map(func(d): return -d)
