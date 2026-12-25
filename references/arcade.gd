extends SceneTree

const Arcade := preload("res://game/arcade/arcade.gd")
const G := preload("res://game/arcade/arcade_puzzles.gd")
const Save := G.Save

func _initialize() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH):
		quit(1)
		return
	call_deferred("run")

func run() -> void:
	seed(1127)
	_check_water_variants()
	_check_river_strategies()
	_check_ships()
	assert(G.unlocked()==0)
	var empty := Arcade.new()
	root.add_child(empty)
	assert(empty.available==0 and empty.tide_art.textures.is_empty())
	for i in G.Kind.size():
		assert(empty._unlocked(i)==(i in [G.Kind.PHOTO,G.Kind.BOX,G.Kind.HANOI,G.Kind.RAIN,G.Kind.FLASH,G.Kind.CLASSIC]))
	empty._choose_kind(G.Kind.PHOTO)
	assert(not empty._assets() and not empty._difficulty_open(1))
	empty._new_round()
	empty._award()
	var effect := empty.get_node("VictoryEffect")
	assert(effect.style==Arcade.Victory.Style.SPARKS and effect.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	empty._award()
	assert(empty.get_node("VictoryEffect")==effect)
	assert(empty.rewards.data.park==1)
	var blue: int = empty.rewards.data.blue
	empty._gallery()
	assert(not empty.has_node("VictoryEffect"))
	empty._tab(1)
	empty._choose_kind(G.Kind.MIRROR)
	empty._new_round()
	assert(not empty.active_round)
	empty.kind = G.Kind.CLASSIC
	for n in range(1,11):
		empty._round_started()
		assert(not empty.has_node("VictoryEffect"))
		empty._award()
		assert(empty.get_node("VictoryEffect").style==Arcade.Victory.Style.LIGHTS)
		assert(empty._unlocked(G.Kind.MIRROR)==(n>=5))
		assert(empty._unlocked(G.Kind.TIDAL)==(n>=10))
	assert(empty.rewards.reload() and empty.rewards.data.blue==blue and empty.rewards.data.park==11)
	assert(not empty._unlocked(G.Kind.HIDE))
	empty.rewards.data.visits.points[0]=6
	assert(empty._unlocked(G.Kind.HIDE))
	empty.queue_free()
	await process_frame
	assert(not FileAccess.file_exists(Save.SAVE_PATH))
	Save.save_checkpoint(Save.Checkpoint.LETTER_DELIVERED)
	assert(G.unlocked()==1)
	Save.save_checkpoint(Save.Checkpoint.WINDMILL,Vector2i(G.Mill.Stage.PHOTO,0))
	assert(G.unlocked()==2)
	for i in 3:
		Save.save_checkpoint(Save.Checkpoint.SNOW,Vector2i([G.Snow.Stage.SIGN,G.Snow.Stage.FIRST,G.Snow.Stage.PRESS][i],0))
		assert(G.unlocked()==3+i)
	Save.save_checkpoint(Save.Checkpoint.GARDEN,Vector2i(Save.Garden.Stage.INTRO,0))
	assert(G.unlocked()==6)
	Save.save_checkpoint(Save.Checkpoint.RAIN,Vector2i(Save.Rain.Stage.REVEAL,0))
	assert(G.unlocked()==6)
	Save.save_checkpoint(Save.Checkpoint.RAIN,Vector2i(Save.Rain.Stage.SHED,0))
	assert(G.unlocked()==7)
	for i in 4:
		Save.save_checkpoint(Save.Checkpoint.FIRST_SNOW,Vector2i(Save.FirstSnow.STARTS[i],0))
		assert(G.unlocked()==[7,9,9,11][i])
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	var arcade := Arcade.new()
	root.add_child(arcade)
	arcade.pad_enabled = true
	for page in 2:
		arcade._tab(page)
		for entry in Arcade.PAGES[page]:
			assert(arcade._unlocked(entry))
			if entry<=G.Kind.QUIET: continue
			for rank in 3:
				arcade._choose_kind(entry)
				arcade._difficulty(rank)
				arcade._new_round()
				await process_frame
				var board = arcade.active_round
				assert(board and not board.journal.visible)
				assert(arcade.pad.visible==(entry==G.Kind.BRIDGE))
				if entry not in [G.Kind.CLASSIC,G.Kind.MIRROR,G.Kind.TIDAL]:
					assert(board.rank==rank)
				if entry==G.Kind.SHADOW:
					var solutions := []
					_solve_ship(board.blocks.duplicate(),board.stock.duplicate(),board.fixed,board.target,board.n,0,solutions)
					assert(solutions.size()==1 and not board.won)
					for cell in board.blocks.size():
						if cell!=board.fixed and solutions[0][cell]:
							board._select(solutions[0][cell])
							board._place(cell)
					assert(board.won)
				if entry<G.Kind.SHADOW:
					assert(not board.game.solved())
					var start: Array = board.game.state.duplicate()
					board._tools(1)
					assert(board.game.state==start)
				if entry==G.Kind.OIL:
					for jar in [0,2]:
						for down in [true,false]:
							var tap := InputEventScreenTouch.new()
							tap.position = board.get_global_transform_with_canvas()*board._jar_rect(jar).get_center()
							tap.pressed = down
							root.push_input(tap,true)
					var caps: Array = board.game.capacity
					assert(board.game.state==[caps[0]-caps[2],0,caps[2]])
					assert(board.game.history.size()==1 and board.game.selected==-1)
					board._tools(0)
					assert(board.game.state==[caps[0],0,0])
				if entry==G.Kind.CAST:
					assert(board.bits==7)
					board._test(1)
					board.bits = board.W.encode(board.cast_target,7)
					board._test(0)
					assert(board.walk==null and board.feedback=="试演成功！")
				if entry in [G.Kind.FLASH,G.Kind.COMPARE]:
					var prior_wins: int = arcade.rewards.data.park
					for mark in (5 if entry==G.Kind.FLASH else 7):
						board._pick(mark)
						assert((board.bits & ~board.changes)==0)
					assert(board.bits==board.changes)
					assert(arcade.rewards.data.blue==2 and arcade.rewards.data.park==prior_wins+1)
					board._assist()
					assert(not arcade.active_round)
					await process_frame
					continue
				if entry>=G.Kind.SPRINGS:
					assert(board.problem(board.mechanism,board.value,board.layout)!="")
					board._commit_lock(board.value^1)
					board._reset_lock()
					assert(board.value==board.initial_value)
					for value in (24 if entry==G.Kind.SPRINGS else (1<<board.layout.sand.size() if entry==G.Kind.PRINTS else 256)):
						if board.problem(board.mechanism,value,board.layout)=="":
							board._commit_lock(value)
							board._check_lock()
							break
					assert(not arcade.active_round)
					await process_frame
					continue
				var back = board.buttons.get_children().filter(func(b): return b is Button and b.text=="回乐园")
				assert(back.size()==1)
				back[0].pressed.emit()
				await process_frame
				assert(not arcade.active_round and arcade.buttons.visible)
	arcade._tab(0)
	for level in 3:
		for index in G.CRATES[level].size():
			for flip in 4:
				var mill := G.Mill.new()
				var best := G.crates(mill,level,index,flip)
				assert(best >= [6,13,21][level] and mill.goals.size()==level+2)
				assert(not mill.solved())
				var pushes := 0
				for key in G.CRATES[level][index][2]:
					var d: int = G.STEPS["LUDR".find(key)]
					if (abs(d)==1 and flip&1) or (abs(d)==8 and flip&2): d = -d
					if mill.state[0]+d in mill.state: pushes += 1
					mill.move(d)
				assert(mill.solved() and pushes==best)
		for n in 30:
			var game := G.Snow.new()
			G.snow_board(game,G.Kind.ICE,level)
			var route := game.route()
			assert(route.size()==G.ICE_DEPTH[level])
			for move in route:
				game.selected = move/4
				game.act(move%4)
			assert(game.solved())
			G.snow_board(game,G.Kind.PRESS,level)
			var pulls := game.lever_counts()
			for i in 3:
				for step in pulls[i]: game.act(i)
			assert(game.solved() and game.history.size() in range(2+level*3,5+level*3))
		for kind in 5:
			arcade._gallery()
			arcade._choose_kind(kind)
			arcade._difficulty(level)
			arcade._new_round()
			await process_frame
			assert(arcade.playing and not arcade._won())
			var start := arcade.initial.duplicate()
			if kind==G.Kind.BOX:
				for i in 4:
					if start[0]+G.STEPS[i] in start:
						arcade._push(i)
						if arcade.pushes: break
				assert(arcade.pushes==1)
				arcade._tools(0)
				assert(arcade.pushes==0 and arcade.mill.state==start)
			if kind==G.Kind.PHOTO:
				for i in start.size():
					if arcade.mill.state[i]!=i:
						arcade._tile_press(i)
						arcade._tile_press(arcade.mill.state.find(i))
				assert(arcade._won())
			if kind==G.Kind.SIGN:
				for i in 5:
					var j := arcade.game.state.map(func(v): return absi(v)).find(i+1)
					if i!=j:
						arcade._act(i)
						arcade._act(j)
					if arcade.game.state[i]<0:
						arcade._act(i)
						arcade._act(-1)
						arcade._act(i) # Deselect after flipping.
				assert(arcade._won())
			arcade._restart()
			assert(not arcade._won() and arcade.initial==start)
		arcade._gallery()
		arcade._choose_kind(G.Kind.HANOI)
		arcade._new_round()
		await process_frame
		var disks := arcade.initial.duplicate()
		assert(disks.size()==level+3)
		var distance := G.hanoi_distance(disks,2)
		assert(distance>=[5,11,22][level])
		arcade._move_disk(disks[0])
		arcade._move_disk((disks[0]+1)%3)
		arcade._tools(0)
		assert(arcade.game.state==disks and arcade.game.history.is_empty())
		solve_tower(arcade,disks.size()-1,2)
		assert(arcade._won() and arcade.game.history.size()==distance)
		arcade._new_round()
		assert(arcade.initial!=disks)
		arcade._gallery()
		arcade._choose_kind(G.Kind.RAIN)
		arcade._new_round()
		await process_frame
		assert(arcade.rig.trial==(level!=1))
		var setting := arcade.rig.setting
		arcade.rig.buttons[11].pressed.emit()
		assert(arcade.rig.setting!=setting)
		solve_rig(arcade)
		arcade.rig.buttons[11].pressed.emit()
		if level==2:
			assert(not arcade.rig.trial)
			solve_rig(arcade)
			arcade.rig.buttons[11].pressed.emit()
		assert(arcade.rig.trial==(level!=1) and arcade.rig.count==0)
		arcade.rig.buttons.back().pressed.emit()
		assert(not arcade.playing and not arcade.rig)
		await process_frame
	for kind in range(G.Kind.POINTS,G.Kind.QUIET+1):
		arcade._gallery()
		arcade._choose_kind(kind)
		while arcade.winter_art.pending: await process_frame
		for rank in 3:
			arcade._difficulty(rank)
			arcade._new_round()
			for repeat in 4:
				var w := arcade.winter
				w._random_round()
				assert(not w.won)
				match kind:
					G.Kind.POINTS:
						w.boards.test_rails()
						assert(not w.won)
						for tile in 12:
							for turn in 3:
								if w.boards.rails[tile]!=w.solved_rails[tile]: w.boards.rotate_tile(tile)
						w.boards.test_rails()
					G.Kind.RAIL:
						for move in [4,8,11][rank]:
							assert(not w.won)
							var step := Save.FirstSnow.next_move(w.tracks)
							w._rail(step.x)
							w._rail(step.y)
					G.Kind.HIDE:
						w._choose(1+w.screen_offset)
						for step in [[1,1],[0,1],[2,-1],[1,1],[2,1]].slice([3,2,0][rank]):
							w._shift(step[0],step[1])
						assert(w._covered()==3)
						w._choose(w.house)
					G.Kind.QUIET:
						assert(w.route.size()-1>=[3,5,8][rank])
						assert(w.route.size()-1<=[4,7,30][rank])
						for pad in w.route.slice(1): w.boards.jump(pad)
				assert(arcade._won())
				await process_frame
			arcade._gallery()
			await process_frame
	assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	assert(arcade.rewards.reload() and arcade.rewards.data.blue==2)
	arcade.queue_free()
	await process_frame
	# Allow the audio mixer to release the last played effect before exiting.
	OS.delay_msec(250)
	await process_frame
	print("ARCADE PASS")
	quit()

func solve_tower(arcade: Arcade, disk: int, target: int) -> void:
	if disk<0: return
	var source: int = arcade.game.state[disk]
	if source!=target:
		solve_tower(arcade,disk-1,3-source-target)
		arcade._move_disk(source)
		arcade._move_disk(target)
	solve_tower(arcade,disk-1,target)

func solve_rig(arcade: Arcade) -> void:
	var rig := arcade.rig
	var answer := 4 if rig.trial else 2
	assert(rig.setting!=answer and (rig.trial or rig.setting!=7))
	for i in 3:
		if (rig.setting^answer)&(1<<i): rig.buttons[i].pressed.emit()
	rig.buttons[8].pressed.emit()
	for i in (3 if rig.trial else 8): rig._process(1.2)
	assert(arcade._won())

func _check_water_variants() -> void:
	var water := Arcade.Rounds.WaterRound.new()
	var channel := water.Lock.CHANNEL
	root.add_child(water)
	water.begin(Vector2i(channel,0),Arcade.Art.new("tide",[]))
	for spec in water.CHANNELS:
		water.layout.vanes = spec[0]
		water.layout.wheels = spec[1]
		var answers := []
		for mask in 256:
			if water.problem(channel,mask,water.layout).is_empty(): answers.append(mask)
		assert(answers==[spec[2]])
	for rank in 3:
		water.rank = rank
		for trial in 48:
			water.generate(water.Lock.SPRINGS)
			var answers := []
			for slot in 24:
				if water.problem(water.Lock.SPRINGS,slot,water.layout).is_empty(): answers.append(slot)
			assert(answers.size()==1 and water.initial_value not in answers)
	water.free()

# Try every legal route under a restriction. A failed search proves that
# the excluded idea is necessary, even if the player takes a longer route.
enum Limit { FREE, TOGETHER, FORWARD, TOP_MOVES, BOTTOM_MOVES, NO_RETURN, WHOLE, DIRECT }

func _reachable(sim: G.Mill, limit: Limit) -> bool:
	sim.start(sim.stage)
	var queue := [sim.state]
	var seen := {sim.state:true}
	var bridge := sim.stage==G.Mill.Stage.BRIDGE
	var index := 0
	while index<queue.size():
		var pos: Array = queue[index]
		index += 1
		for action in (4 if bridge else 9):
			sim.state = pos
			if bridge:
				if limit==Limit.FORWARD and action<2: continue
				sim.walk([-2,-1,1,2][action])
				if limit==Limit.TOGETHER and sim.state[0]!=sim.state[1]: continue
				if limit==Limit.TOP_MOVES and sim.state[0]==pos[0]: continue
				if limit==Limit.BOTTOM_MOVES and sim.state[1]==pos[1]: continue
			else:
				if limit in [Limit.NO_RETURN,Limit.DIRECT] and action%3==0: continue
				sim.pair(action/3)
				sim.pair(action%3)
				if limit in [Limit.WHOLE,Limit.DIRECT] and sim.state[2] not in [0,sim.capacity[2]]: continue
			if sim.solved(): return true
			if not seen.has(sim.state):
				seen[sim.state] = true
				queue.append(sim.state)
	return false

func _check_river_strategies() -> void:
	var sim := G.Mill.new()
	for rank in 3:
		sim.stage = G.Mill.Stage.BRIDGE
		for board in Arcade.Rounds.RiverRound.BRIDGES[rank]:
			sim.lanes = board[0]
			sim.bridge_goal = board[1]
			assert(_reachable(sim,Limit.FREE))
			assert(_reachable(sim,Limit.TOGETHER)==(rank==0))
			assert(_reachable(sim,Limit.FORWARD)==(rank<2))
			if rank==2:
				assert(not _reachable(sim,Limit.TOP_MOVES))
				assert(not _reachable(sim,Limit.BOTTOM_MOVES))
		sim.stage = G.Mill.Stage.OIL
		for cap in Arcade.Rounds.RiverRound.JUGS[rank]:
			sim.capacity = cap
			sim.initial_state = [cap[0],0,0]
			assert(_reachable(sim,Limit.FREE))
			assert(_reachable(sim,Limit.DIRECT)==(rank==0))
			assert(_reachable(sim,Limit.NO_RETURN)==(rank==0))
			assert(_reachable(sim,Limit.WHOLE)==(rank<2))
		sim.initial_state = []

const Ship := preload("res://game/arcade/ship_shadow.gd")

func _check_ships() -> void:
	# All permutations used by generate() are bijections of the rows and columns.
	for rank in 3:
		for spec in Ship.MODELS[rank]:
			var model := []
			for digit in spec[0]: model.append(int(digit))
			var fixed: int = spec[1]
			var n := 2 if rank==0 else 3
			var stock := [model.count(0),model.count(1),model.count(2),model.count(3)]
			var solutions := []
			_solve_ship(model.duplicate(),stock,fixed,Ship.projection(model,n),n,0,solutions)
			assert(solutions==[model])

func _solve_ship(cells: Array,left: Array,fixed: int,target: Array,n: int,i: int,out: Array) -> void:
	if i==cells.size():
		if Ship.projection(cells,n)==target: out.append(cells.duplicate())
		return
	for h in 4:
		if not left[h] or (i==fixed and cells[i]!=h): continue
		if h>target[i%n] or h>target[n+i/n]: continue
		cells[i] = h
		left[h] -= 1
		_solve_ship(cells,left,fixed,target,n,i+1,out)
		left[h] += 1
