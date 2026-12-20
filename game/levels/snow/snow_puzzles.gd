extends RefCounted

# Append stages to preserve saves.
enum Stage { INTRO, SIGNPOST, SIGN, POND, FIRST, SECOND, LAST, LETTER, DOOR,
	SHELF, RACK, DESK, PRESS, RECIPIENT, READ, MAILBOX, WRITE, END }

const ROCKS := [1, 39, 40, 11, 46, 14, 15, 28]
const START := [[5,25], [36,20], [23,16]]
const GOAL := [[29,32], [23,16], [24,16]]
const DIR := [-1,-7,7,1]
const ITEMS := ["帽","杯","信","灯","铃"]
const GROOVES := [0,2,4,1,3,5]
const PRINT := [2,0,1]
const LEVERS := [[0,1],[1,2],[0,2]]
var grooves := GROOVES.duplicate()
var ticket := PRINT.duplicate()
var destination := []
var stage: int
var state := []
var history := []
var selected := -1

func start(at: int) -> void:
	stage = at
	selected = -1
	history.clear()
	state = []
	match stage:
		Stage.SIGN: state = [-3,5,-1,4,-2]
		Stage.FIRST, Stage.SECOND, Stage.LAST:
			destination = GOAL[stage-Stage.FIRST].duplicate()
			state = START[stage-Stage.FIRST].duplicate()
			selected = 0
		Stage.RACK: state = [3,2,4,1,0]
		Stage.PRESS: state = [0,0,0]

func edges(piece: int) -> Vector2i:
	var i := absi(piece)
	var ends := Vector2i(grooves[i-1],grooves[i])
	return ends if piece > 0 else Vector2i(ends.y,ends.x)

func solved() -> bool:
	match stage:
		Stage.SIGN:
			var path := 0
			for piece in state:
				var ends := edges(piece)
				if ends.x != path:
					return false
				path = ends.y
			return path == 5
		Stage.FIRST, Stage.SECOND, Stage.LAST:
			return state == destination
		Stage.RACK:
			return state.find(1)==state.find(0)+1 and absi(state.find(2)-state.find(4))==2 \
				and state.find(1)<state.find(3) and state.find(2)<state.find(3)
		Stage.PRESS:
			return imprint() == ticket
	return false

func imprint() -> Array:
	return [state[2], state[1], state[0]]

func wheel_gaps() -> Array:
	var gaps := []
	for i in 3:
		gaps.append(posmod(ticket[2-i] - state[i], ITEMS.size()))
	return gaps

func lever_counts() -> Array:
	var gaps := wheel_gaps()
	# Every pull advances two wheels. 3 is the inverse of 2 modulo 5.
	var total := 3 * int(gaps[0] + gaps[1] + gaps[2])
	# Subtract the wheel each lever skips, in LEVERS order.
	return [posmod(total-gaps[2],5), posmod(total-gaps[0],5), posmod(total-gaps[1],5)]

func slide(pair: Array, who: int, direction: int) -> Array:
	var result := pair.duplicate()
	var cell: int = pair[who]
	while true:
		var n: int = cell + DIR[direction]
		if n < 0 or n >= 49 or absi(n%7-cell%7)>1 or n in ROCKS or n == pair[1-who]:
			break
		cell = n
	result[who] = cell
	return result

# Breadth-first search from the actual position, including after detours.
func route(depth := 0, fixed_order := false) -> Array:
	var queue := [state]
	var paths := {state: []}
	var i := 0
	while i < queue.size():
		var pair: Array = queue[i]
		i += 1
		if depth > 0 and paths[pair].size()==depth:
			destination = pair.duplicate()
			return paths[pair]
		if depth==0 and pair == destination:
			return paths[pair]
		var moves := range(8)
		if depth>0 and not fixed_order: moves.shuffle()
		for move in moves:
			var next := slide(pair,move/4,move%4)
			if not paths.has(next):
				paths[next] = paths[pair] + [move]
				queue.append(next)
	return []

func undo() -> void:
	if not history.is_empty():
		state = history.pop_back()
	if stage in [Stage.SIGN,Stage.RACK]:
		selected = -1

func act(i: int) -> void:
	if solved():
		return
	var before := state.duplicate()
	match stage:
		Stage.SIGN, Stage.RACK:
			if i == -1:
				if selected >= 0 and stage == Stage.SIGN:
					state[selected] *= -1
			elif selected < 0:
				selected = i
			else:
				state[i] = before[selected]
				state[selected] = before[i]
				selected = -1
		Stage.FIRST, Stage.SECOND, Stage.LAST:
			state = slide(state,selected,i)
		Stage.PRESS:
			for wheel in LEVERS[i]:
				state[wheel] = (state[wheel]+1)%ITEMS.size()
	if before != state:
		history.append(before)
