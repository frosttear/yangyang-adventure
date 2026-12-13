extends SceneTree

const Arcade := preload("res://arcade.gd")
const G := preload("res://arcade_puzzles.gd")
const Save := G.Save

func _initialize() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH):
		quit(1)
		return
	call_deferred("run")

func run() -> void:
	seed(1127)
	assert(G.unlocked()==0)
	Save.save_checkpoint(Save.Checkpoint.LETTER_DELIVERED)
	assert(G.unlocked()==1)
	Save.save_checkpoint(Save.Checkpoint.WINDMILL,Vector2i(G.Mill.Stage.PHOTO,0))
	assert(G.unlocked()==2)
	for i in 3:
		Save.save_checkpoint(Save.Checkpoint.SNOW,Vector2i([G.Snow.Stage.SIGN,G.Snow.Stage.FIRST,G.Snow.Stage.PRESS][i],0))
		assert(G.unlocked()==3+i)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	var arcade := Arcade.new()
	root.add_child(arcade)
	for level in 3:
		for n in 30:
			var mill := G.Mill.new()
			var solution := G.crates(mill,level)
			assert(not mill.solved() and mill.goals.size()==level+1)
			for d in solution: mill.move(d)
			assert(mill.solved())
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
	assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	arcade.queue_free()
	await process_frame
	# Allow the audio mixer to release the last played effect before exiting.
	OS.delay_msec(250)
	await process_frame
	print("ARCADE PASS")
	quit()
