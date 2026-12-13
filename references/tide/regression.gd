extends SceneTree

const Arcade := preload("res://arcade.gd")
const Save := preload("res://chapter_save.gd")
const MOVES := [
	[[8,16],[42,50],[40,41]],
	[[27,35],[53,61],[42,43],[30,38]],
	[[10,11],[28,36],[20,21],[22,30],[45,46],[24,25]]]

func _initialize() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH):
		quit(1)
		return
	call_deferred("run")

func run() -> void:
	var arcade := Arcade.new()
	root.add_child(arcade)
	assert(arcade.testing and arcade.available==0)
	arcade._launch_demo()
	var demo = arcade.demo
	assert(not demo.adjacent(7,8))
	for stage in 3:
		demo._start(stage)
		demo._help()
		assert(demo.selected==MOVES[stage][0][0])
		demo._start(stage)
		for pair in MOVES[stage]:
			var before = demo.board
			var n = demo.progress
			demo._tap(pair[0])
			await demo._tap(pair[1])
			assert(demo.progress>n)
			if demo.progress>n+1:
				demo._undo_step()
				assert(demo.board==before and demo.progress==n)
				demo._tap(pair[0])
				await demo._tap(pair[1])
		assert(demo.progress==demo.ORDERS[stage].length())
	demo.finished.emit()
	await process_frame
	assert(not arcade.demo and arcade.buttons.visible and not FileAccess.file_exists(Save.SAVE_PATH))
	arcade.queue_free()
	await process_frame
	print("TIDE PASS")
	quit()
