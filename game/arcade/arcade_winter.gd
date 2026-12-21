extends "res://game/levels/first_snow/first_snow.gd"

signal round_started
signal round_won

signal closed
const ASSETS := ["snow_yard_board","roof","pine","bridge","moon","scenery_cart","bell","cone","button","snow_stage_model","yangyang_hide","peephole","brass_handle"]
const STAGES := [S.POINTS,S.RAIL,S.HIDE,S.QUIET]
const RESULTS := ["三条轨道都通车了！","四辆景车都归位了！","三个孔都看不见羊羊了！","到了！一只铃铛也没响。"]
var difficulty := 0
var won := false
var initial_tracks := []
var solved_rails := []
var route := []

func setup(cache: Art,index: int,rank: int) -> void:
	size = Vector2(1280,548)
	art = cache
	add_child(sound)
	add_child(buttons)
	buttons.size = size
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(journal)
	stage = STAGES[index]
	difficulty = rank
	_random_round()

# Only the puzzle controls are shared. Never enter a story scene or save.
func _enter(_at: int,_x := -1.0) -> void:
	won = true
	round_won.emit()
	message = ""
	_refresh()

func _back(_title_text: String,_to: int) -> void:
	pass

func _restart() -> void:
	history.clear()
	tracks = initial_tracks.duplicate()
	_undo()

func _refresh() -> void:
	super._refresh()
	journal.hide()
	if won:
		for child in buttons.get_children():
			child.hide()
			child.queue_free()
		_button("再来一题",Rect2(856,275,350,76),_random_round,true)
		_button("回乐园",Rect2(856,372,350,70),closed.emit)
	else:
		_button("换题",Rect2(1025,13,105,58),_random_round)
		_button("回乐园",Rect2(1138,13,115,58),closed.emit)

func _draw() -> void:
	super._draw()
	if won:
		_panel(Rect2(798,5,466,539),PAPER)
		_label("过关啦",Vector2(810,145),440,36,TEAL)
		_label(RESULTS[STAGES.find(stage)],Vector2(810,214),440,25)

func _random_round() -> void:
	round_started.emit()
	won = false
	message = ""
	selected = -1
	match stage:
		S.POINTS:
			_make_rails()
			boards.reset_rails()
		S.RAIL:
			_make_tracks()
			_restart()
			return
		S.HIDE:
			screen_offset = (screen_offset+randi_range(2,3))%3-1
			rig_start = [Vector3i(1,1,0),Vector3i(1,1,1),Vector3i(0,0,1)][difficulty]
			levers = rig_start
			previous = _screens()
			slide = 1
			bump = 0
			house = -1
		S.QUIET:
			_make_floor()
			boards.path = [G.START_PAD]
	_refresh()

# Grow a spanning tree from the incoming rail, then attach all three exits.
func _make_rails() -> void:
	solved_rails = [0,0,0,0,8,0,0,0,0,0,0,0]
	var frontier := [4]
	while frontier:
		var cell: int = frontier.pick_random()
		var directions := [0,1,2,3]
		directions.shuffle()
		frontier.erase(cell)
		for d in directions:
			if (d==1 and cell%4==3) or (d==3 and cell%4==0): continue
			var other: int = cell+G.DELTAS[d]
			if other<0 or other>=12 or solved_rails[other]: continue
			solved_rails[cell] |= 1<<d
			solved_rails[other] = 1<<((d+2)%4)
			frontier.append(cell)
			frontier.append(other)
			break
	for cell in G.EXITS: solved_rails[cell] |= 2
	boards.start_rails = solved_rails.duplicate()
	var cells := range(12)
	cells.shuffle()
	var remaining := 3+3*difficulty
	for cell in cells:
		if solved_rails[cell]==15: continue
		for n in randi_range(1,3): boards.start_rails[cell] = G.turn(boards.start_rails[cell])
		if boards.start_rails[cell]==solved_rails[cell]:
			boards.start_rails[cell] = G.turn(boards.start_rails[cell])
		remaining -= 1
		if not remaining: break

# Every transfer is reversible. Each breadth-first layer has exact move cost.
func _make_tracks() -> void:
	var layer := [[G.TARGET,"",""]]
	var seen := {"/".join(layer[0]):true}
	for depth in [4,8,11][difficulty]:
		var following := []
		for state in layer:
			for a in 3:
				for b in 3:
					var dest := G.transfer(state,a,b)
					if not dest: continue
					var key := "/".join(dest)
					if seen.has(key): continue
					seen[key] = true
					following.append(dest)
		layer = following
	if layer.size()>1: layer.erase(initial_tracks)
	initial_tracks = layer.pick_random()

func _shortest(tiles: Array) -> Array:
	var queue := [[G.START_PAD]]
	var seen := [G.START_PAD]
	for path in queue:
		for tile in tiles.size():
			if tile in seen or not tiles[tile] or not G.can_jump(path.back(),tile,tiles): continue
			if tile==G.GOAL_PAD: return path+[tile]
			seen.append(tile)
			queue.append(path+[tile])
	return []

func _make_floor() -> void:
	for attempt in 256:
		var tiles := G.FLOOR.duplicate()
		tiles.shuffle()
		tiles[G.START_PAD] = 1
		tiles[G.GOAL_PAD] = 1
		route = _shortest(tiles)
		var jumps := route.size()-1
		if jumps>=[3,5,8][difficulty] and jumps<=[4,7,30][difficulty] and tiles!=boards.tiles:
			boards.tiles = tiles
			return
	# Bounded fallback boards with shortest routes of 4, 6 and 9 jumps.
	boards.tiles = [
		[2,1,1,3,1,0, 0,2,1,0,0,1, 1,4,1,0,0,2, 2,3,1,2,3,2, 1,0,2,1,1,1],
		[2,0,1,3,0,0, 1,0,2,1,3,2, 1,0,0,1,2,1, 1,1,2,4,1,2, 3,0,1,1,2,1],
		[1,1,1,3,0,2, 1,0,0,2,1,2, 1,0,0,1,1,2, 1,3,3,4,1,2, 1,2,0,1,1,1]
	][difficulty]
	route = _shortest(boards.tiles)
