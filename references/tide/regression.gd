extends SceneTree

const Arcade := preload("res://game/arcade/arcade.gd")
const Save := preload("res://game/core/chapter_save.gd")
const MOVES := [
	[[[8,16],[7,15],[32,33]],
	[[27,35],[53,61],[42,43],[30,38]],
	[[10,11],[28,36],[44,45],[22,30],[44,45],[17,18]]],
	[[[18,26],[3,11],[9,17]],
	[[8,16],[57,58],[49,57],[19,27]],
	[[34,42],[56,57],[27,35],[50,51],[50,51],[43,51]]],
	[[[32,40],[41,42],[16,17]],
	[[48,49],[15,23],[44,45],[34,42]],
	[[20,28],[28,29],[20,28],[43,51],[49,57],[59,60]]]]

func _initialize() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH):
		quit(1)
		return
	call_deferred("run")

func run() -> void:
	Save.save_checkpoint(Save.Checkpoint.TIDE)
	var before := Save.bytes()
	var arcade := Arcade.new()
	root.add_child(arcade)
	arcade._tab(1)
	for mode in 3:
		arcade._choose_kind(Arcade.K.CLASSIC+mode)
		arcade._new_round()
		assert(arcade.active_round.art == arcade.tide_art and not arcade.active_round.campaign)
		for key in arcade.Tide.TILES + ["tower","brass"]:
			assert(arcade.active_round.art.textures.has(key))
		await test_mode(arcade.active_round,mode)
		arcade.active_round.finished.emit()
		await process_frame
		assert(not arcade.active_round and arcade.buttons.visible and Save.bytes()==before)
	arcade.queue_free()
	OS.delay_msec(150)
	await process_frame
	print("TIDE PASS")
	quit()

# Every swap that advances the sequence must leave a direct path on the first two tiers.
func verify_branches(demo,state,progress,phase):
	if progress==demo.order.length(): return
	var options := 0
	for i in 64:
		for j in [i+1,i+8]:
			if demo.mode==1 and i%8>3: continue
			var waves = demo.resolve(state,i,j,phase)
			var n = demo._next_target(waves,progress)
			if n<=progress: continue
			options += 1
			verify_branches(demo,waves.back().after,n,phase+waves.size())
	assert(options>0)

func test_mode(demo,mode):
	assert(not demo.adjacent(7,8) and demo.mode==mode)
	if mode==0:
		demo.speed = demo.Speed.STEP
		demo._tap(8)
		demo._tap(16)
		assert(demo.waiting and demo.busy and demo.history.is_empty())
		demo._next_wave()
		while demo.busy: await process_frame
		assert(demo.progress==1)
		demo.speed = demo.Speed.NORMAL
	elif mode==1:
		assert(demo.reflected(3)==4)
		assert(demo.resolve(demo.board,18,26,0)==demo.resolve(demo.board,21,29,0))
		var hole = demo.board
		hole[21]="."
		assert(demo.resolve(hole,18,26,0).is_empty())
	elif mode==2:
		demo._tap(8)
		await demo._tap(9)
		assert(demo.progress==0 and demo.tide==1 and not demo.rises(demo.tide))
		demo._undo_step()
		assert(demo.tide==0)
	for stage in 3:
		demo._start(stage)
		var opening = demo.board
		if stage<2: verify_branches(demo,opening,0,0)
		if stage>0:
			var rejected := false
			for i in 56:
				var waves = demo.resolve(opening,i,i+8,0)
				if demo._next_target(waves,0)<0:
					demo._tap(i)
					await demo._tap(i+8)
					assert(demo.error and demo.board==opening and demo.history.is_empty())
					assert(demo.tide==0 and demo.progress==0)
					rejected = true
					break
			assert(rejected)
		demo._help()
		assert(demo.help_level==1 and demo.selected==-1)
		demo._help()
		assert(demo.selected==MOVES[mode][stage][0][0])
		demo._help()
		assert(demo.showing_hint and demo.preview.size()>0)
		demo._help()
		assert(demo.help_level==4 and demo.board==opening and demo.history.is_empty())
		var first = demo.suggestion
		await demo._tap(first.y)
		assert(demo.help_level==4 and demo.progress>0)
		demo._help()
		assert(demo.help_level==0)
		demo._start(stage)
		assert(demo._advance_target("!",0)==(0 if stage==0 else -1))
		assert(demo._advance_target("0",demo.order.length())==(demo.order.length() if stage<2 else -1))
		if stage>0:
			assert("多种图案" in demo._wave_error("!",1))
			assert("应亮" in demo._wave_error(str((int(demo.order[0])+1)%6),0))
		if stage==2: assert("多亮了星星" in demo._wave_error("4",demo.order.length()))
		for pair in MOVES[mode][stage]:
			var before = demo.board
			var n = demo.progress
			var tide = demo.tide
			demo._preview_move(pair[0],pair[1])
			var count = demo.preview.size()
			var expected = demo.preview.back().after
			demo._cancel_preview()
			assert(demo.board==before and demo.progress==n and demo.tide==tide)
			demo._tap(pair[0])
			await demo._tap(pair[1])
			assert(demo.progress>n and demo.board==expected and demo.tide==tide+count)
			if mode==2:
				for x in 8:
					var gap := false
					for y in 8:
						var row = y if demo.tide%2==1 else 7-y
						if demo.board[8*row+x]==".": gap=true
						else: assert(not gap)
			if count>1:
				demo._undo_step()
				assert(demo.board==before and demo.progress==n and demo.tide==tide)
				demo._tap(pair[0])
				await demo._tap(pair[1])
		assert(demo.progress==demo.order.length())
		if mode==0 and stage==0: assert(demo.tide==4 and demo.progress==3)
