extends SceneTree

const Arcade := preload("res://arcade.gd")
const Save := preload("res://chapter_save.gd")
const MOVES := [[
	[[8,16],[42,50],[40,41]],
	[[27,35],[53,61],[42,43],[30,38]],
	[[10,11],[28,36],[20,21],[22,30],[45,46],[24,25]]],
	[[[10, 18], [25, 26]], [[8, 16], [24, 25], [50, 58], [34, 35]], [[34, 42], [56, 57], [41, 42], [58, 59], [50, 51], [42, 43]]],
	[[[32, 40], [41, 42], [24, 25]], [[17, 18], [15, 23], [42, 43], [26, 27]], [[20, 28], [28, 29], [20, 28], [36, 37], [34, 42], [49, 50]]]]

func _initialize() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH):
		quit(1)
		return
	call_deferred("run")

func run() -> void:
	var arcade := Arcade.new()
	root.add_child(arcade)
	assert(arcade.testing and arcade.available==0)
	for mode in 3:
		arcade._select_demo(mode)
		await test_mode(arcade,mode)
	arcade.queue_free()
	# The fixed-FPS test outruns the audio mixer. Let it release the final latch.
	OS.delay_msec(150)
	await process_frame
	print("TIDE PASS")
	quit()

func test_mode(arcade,mode):
	arcade._launch_demo()
	var demo = arcade.demo
	assert(not demo.adjacent(7,8) and demo.mode==mode)
	if mode==0:
		for pair in [[8,16],[7,15]]:
			demo._tap(pair[0])
			await demo._tap(pair[1])
		var before = demo.board
		assert(demo.progress==2)
		demo._tap(32)
		await demo._tap(33)
		assert("多亮了星星" in demo.message and not demo.busy)
		assert(demo.board==before and demo.progress==2 and demo.history.size()==2)
		demo._undo_step()
		assert(demo.progress==1 and demo.error.is_empty())
		assert("多种图案" in demo._wave_error("!",1))
		assert("应亮菱形" in demo._wave_error("0",1))
	if mode==1:
		assert(demo.reflected(3)==4)
		var center = demo.resolve(demo.board,43,44,0)
		assert(center.size()==1 and center[0].before[43]==demo.board[44])
		assert(center[0].before[44]==demo.board[43])
		var opening = demo.board
		demo._tap(25)
		await demo._tap(26)
		assert(demo.board==opening and demo.progress==0 and demo.history.is_empty())
		demo._tap(18)
		await demo._tap(26)
		assert(demo.progress==1 and demo._hint_cell(demo.board,1)==-1)
		demo._undo_step()
		assert(demo.board==opening and demo.progress==0)
		assert(demo.resolve(demo.board,10,18,0)==demo.resolve(demo.board,13,21,0))
		var hole = demo.board
		hole[13]="."
		assert(demo.resolve(hole,10,18,0).is_empty())
	for stage in 3:
		demo._start(stage)
		demo._help()
		assert(demo.selected==MOVES[mode][stage][0][0])
		demo._start(stage)
		for pair in MOVES[mode][stage]:
			var before = demo.board
			var n = demo.progress
			demo._tap(pair[0])
			await demo._tap(pair[1])
			assert(demo.progress>n)
			if mode==2:
				assert(demo.rises(demo.progress)==(demo.progress%2==0))
				for x in 8:
					var gap := false
					for y in 8:
						var row = y if demo.progress%2==1 else 7-y
						if demo.board[8*row+x]==".": gap=true
						else: assert(not gap)
			if demo.progress>n+1:
				demo._undo_step()
				assert(demo.board==before and demo.progress==n)
				demo._tap(pair[0])
				await demo._tap(pair[1])
		assert(demo.progress==demo.order.length())
	demo.finished.emit()
	await process_frame
	assert(not arcade.demo and arcade.buttons.visible and not FileAccess.file_exists(Save.SAVE_PATH))
