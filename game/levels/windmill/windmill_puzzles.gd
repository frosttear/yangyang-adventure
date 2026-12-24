extends RefCounted

enum Stage { INTRO, PHOTO, MAP, TRAIN, DOOR, STORE, VIEW, FIND, BRIDGE, PIER, OIL, FERRY, LIGHT, SHADOW, RETURN, CAMERA, END, MEET, MILL, SEARCH, BANK, LANDING, CROSSING, QUAY, TOWER, FOCUS, LIT, HOME, GROUP }
const LAMPS := 1
const TEST_PHOTO := 2
const LANES := ["...#....#..", "..#...#...."]
const GOAL := [9, 8]
const CAPACITY := [8, 5, 3]
const TRAINING := [
	"########",
	"#      #",
	"# $ $ .#",
	"#  #   #",
	"# @   .#",
	"########"]
const STOREHOUSE := [
	"########",
	"##   # #",
	"# $$   #",
	"#.   . #",
	"##$#  @#",
	"#    . #",
	"########"]

var lanes := LANES
var bridge_goal := GOAL
var capacity := CAPACITY
var shadow_goal := [0,-1,1,1,0,1]
var initial_state := []
var stage := Stage.INTRO
var flags := 0
var state: Array
var history: Array[Array] = []
var selected := -1
var board: Array
var goals: Array[int] = []

func start(at: Stage) -> void:
	stage = at
	selected = -1
	history.clear()
	state = []
	match stage:
		Stage.PHOTO:
			state = [6, 39, 9, 1, 10, 4, 0, 11, 2, 8, 17, 7] # id + 12 per clockwise turn
		Stage.TRAIN, Stage.STORE:
			board = TRAINING if stage == Stage.TRAIN else STOREHOUSE
			goals.clear()
			state = [0]
			for y in board.size():
				for x in 8:
					var cell := y * 8 + x
					match board[y][x]:
						"@": state[0] = cell
						"$": state.append(cell)
						".": goals.append(cell)
		Stage.VIEW: state = [0, 0]
		Stage.BRIDGE: state = [0, 0]
		Stage.OIL: state = [8, 0, 0]
		Stage.FERRY: state = [0, 0, 0, 0] # boat, sparrow, grain, toy
		Stage.SHADOW: state = [-2, 2, -1, 0, 1, 0]
		Stage.CAMERA: state = [0, 0] # toy at camera, button beneath paw

	if initial_state: state = initial_state.duplicate()

func undo() -> void:
	if not history.is_empty():
		state = history.pop_back()
	selected = -1

func record(next: Array) -> void:
	if next != state:
		history.append(state)
		state = next

func wall(cell: int) -> bool:
	return board[cell / 8][cell % 8] == "#"

func move(direction: int) -> void:
	var next := state.duplicate()
	var to: int = state[0] + direction
	if wall(to):
		return
	if to in state:
		var beyond := to + direction
		if wall(beyond) or beyond in state:
			return
		next[state.find(to)] = beyond
	next[0] = to
	record(next)

func walk(distance: int) -> void:
	record(landing(distance))

func landing(distance: int) -> Array:
	var next := state.duplicate()
	for k in 2:
		var x: int = state[k] + distance
		if x >= 0 and x < lanes[k].length() and lanes[k][x] == ".":
			next[k] = x
	return next

func pair(index: int) -> void:
	if selected < 0:
		selected = index
		return
	var next := state.duplicate()
	if stage == Stage.PHOTO:
		next[selected] = state[index]
		next[index] = state[selected]
	elif selected != index:
		var amount := mini(state[selected], capacity[index] - state[index])
		next[selected] -= amount
		next[index] += amount
	selected = -1
	record(next)

func cross(cargo: int) -> String:
	var next := state.duplicate()
	next[0] = 1 - state[0]
	if cargo > 0:
		if state[cargo] != state[0]:
			return "小船够不到另一岸。"
		next[cargo] = next[0]
	if next[1] != next[0]:
		if next[1] == next[2]:
			return "麻雀已经把头伸进谷袋了！羊羊赶紧勾回缆绳。"
		if next[1] == next[3]:
			return "发条猫一响，麻雀吓得飞回了船上。"
	record(next)
	return ""

func solved() -> bool:
	match stage:
		Stage.PHOTO: return state == range(12)
		Stage.TRAIN, Stage.STORE:
			for target in goals:
				if state.find(target, 1) < 0:
					return false
			return true
		Stage.VIEW: return state == [2, 1]
		Stage.BRIDGE: return state == bridge_goal
		Stage.FERRY: return state == [1, 1, 1, 1]
		Stage.OIL: return state == [capacity[0]/2, capacity[0]/2, 0]
		Stage.SHADOW: return state == shadow_goal
		Stage.CAMERA: return state == [1, 1]
	return false
