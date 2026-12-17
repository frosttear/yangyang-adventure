extends SceneTree

const Save := preload("res://game/core/chapter_save.gd")
const T := preload("res://game/levels/tide/tide_state.gd")
const S := T.Stage
const MOVES := preload("res://references/tide/regression.gd").MOVES[0]
var town
var story

func _initialize():
	if FileAccess.file_exists(Save.SAVE_PATH):
		quit(1)
		return
	call_deferred("run")

func frames(n := 3):
	for i in n: await physics_frame

func restore():
	if town:
		town.queue_free()
		await process_frame
	town = load("res://game/levels/market/market_scene.tscn").instantiate()
	town.checkpoint = Save.load_checkpoint()
	root.add_child(town)
	await frames()
	story = town.opening_layer.get_child(0).get_child(0)

func button(label):
	for b in story.find_children("*","Button",true,false):
		if b.visible and b.text==label:
			b.pressed.emit()
			await frames()
			return
	assert(false,"Missing "+label)

func walk(x,jump := false):
	var cat = story.walk.cat
	var key := &"right" if cat.position.x<x else &"left"
	cat.touch_jump_requested = jump
	Input.action_press(key)
	for i in 480:
		await physics_frame
		if absf(cat.position.x-x)<4: break
	Input.action_release(key)
	await frames(58 if jump else 10)
	print("stage ",story.stage," ",cat.position," → ",x," ",story.walk._action())
	assert(absf(cat.position.x-x)<22 and cat.is_on_floor())

func use(x,jump := false):
	await walk(x,jump)
	assert(story.walk._action()!="")
	story.walk.interact()
	await frames()

func reef(back := false):
	var points := [602,752,882,1016] if story.stage==S.FIND else []
	if back: points.reverse()
	for i in points.size(): await walk(points[i],i!=0)
	await use(216 if back else 1490)

func solve(index):
	var b = story.board
	assert(b.level==index and b.campaign)
	story.journal.toggle()
	assert(story.journal.active_list.get_child_count()==1)
	story.journal.toggle()
	if index==2:
		# Both starts light a flower. B1–B2 leaves no complete route.
		b._tap(1)
		await b._tap(9)
		assert(b.progress==1 and b._hint_move(b.board,1,b.tide).x<0)
		b._undo_step()
		assert(b._hint_move(b.board,0,0)==Vector2i(10,11))
	var count := 0
	for pair in MOVES[index]:
		assert(b._hint_move(b.board,b.progress,b.tide).x>=0)
		b._tap(pair[0])
		await b._tap(pair[1])
		count += 1
		assert(b.history.size()==count and not b.error)
		assert(Save.load_moves().is_empty() if index!=0 or count==1 else Save.load_moves()==PackedByteArray(MOVES[index][0]))
		if count==1 and index==0:
			var original = b.board
			assert(Save.load_detail(Save.Checkpoint.TIDE).x==T.STARTS[index])
			# Explicitly exercise saves made before chapter-only saving.
			Save.save_checkpoint(Save.Checkpoint.TIDE,Vector2i(story.stage,0),PackedByteArray(pair))
			await restore()
			b = story.board
			assert(b.board==original and b.history.size()==1)
			b._undo_step()
			assert(b.progress==0 and Save.load_moves()==PackedByteArray(pair))
			b._tap(pair[0])
			await b._tap(pair[1])
	assert(b.progress==b.order.length())
	if index==1: assert(b.remaining==0)
	await button("收起窗框")
	assert(Save.load_moves().is_empty())

func run():
	var puzzle = preload("res://game/core/water_story.gd")
	for kind in 4:
		var solutions := []
		for data in [24,256,81,256][kind]:
			if puzzle.problem(kind,data)=="": solutions.append(data)
		assert(solutions==[[18],[114],[80],[126]][kind])
	Save.save_checkpoint(Save.Checkpoint.WORKSHOP,Vector2i(23,0))
	await restore()
	assert(town.tide_art.pending==0 and town.tide_art.textures.size()==T.ART.size())
	await button("进入下一关")
	story = town.opening_layer.get_child(0).get_child(0)
	assert(story.stage==S.INTRO and Save.replay_chapters().size()==18)
	await button("走下旋梯")
	await use(865)
	for i in 6:
		if i==3:
			assert(Save.load_detail(Save.Checkpoint.TIDE).x==S.INTRO)
			assert(story.bits==7)
		var event := InputEventMouseButton.new()
		event.pressed = true
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = story.get_global_transform_with_canvas() * Vector2(161+i%3*134,173+i/3*201)
		story._input(event)
	assert(story.bits==63)
	await button("打开潮汐窗")
	await solve(0)
	await use(1140)
	await use(430)
	assert(Save.load_detail(Save.Checkpoint.TIDE).x==S.OUT)
	assert(story.walk.flags==1)
	await walk(602)
	Input.action_press(&"right")
	await frames(23)
	Input.action_release(&"right")
	await frames(55)
	assert(story.walk.cat.position.distance_to(Vector2(606,374))<2)
	await use(752,true)
	Input.action_press(&"right")
	await frames(27)
	Input.action_release(&"right")
	await frames(55)
	assert(story.walk.cat.position.distance_to(Vector2(752,374))<2 and story.walk.flags==3)
	await use(882,true)
	await walk(1016,true)
	await walk(1100)
	await use(1240)
	assert(story.bits==15)
	await reef(true)
	await use(877)
	assert(story.stage==S.FIT)
	await button("确认")
	assert(story.notice!="")
	story._choose_piece(0)
	story._choose_piece(3)
	await frames()
	assert(Save.load_detail(Save.Checkpoint.TIDE).x==S.OUT)
	assert(story.value==21)
	for i in [1,2]:
		story._choose_piece(i)
		story._choose_piece(3)
	await button("确认")
	await solve(1)
	await use(1150)
	await reef()
	assert(story.stage==S.TRAIL)
	for i in [1,4,5,6]: story._choose_piece(i)
	await button("退一步")
	assert(Save.load_detail(Save.Checkpoint.TIDE).x==S.OUT)
	assert(story.value==50)
	story._choose_piece(6)
	await button("确认")
	await use(410)
	await button("去借一束光")
	assert(story.walk.speech.begins_with("哥哥"))
	await use(95)
	await reef(true)
	assert(story.walk.speech.begins_with("水獭"))
	await use(875)
	await solve(2)
	await use(875)
	await use(1140)
	await reef()
	await use(410)
	await button("对光")
	assert(story.feedback!="")
	await button("翻面")
	await button("左移")
	await button("对光")
	assert(story.stage==S.CROSS)
	await walk(459)
	for x in [570,716,862,1000]: await walk(x,true)
	await walk(1060)
	await frames(70)
	assert(story.walk.crossing>0)
	await walk(1160)
	assert(not story.walk.pressed)
	await walk(1060)
	await frames(320)
	assert(story.stage==S.END)
	assert(story.get_node("EndingShot/EndingCamera").level==5 and not story.buttons.visible)
	await restore()
	assert(story.stage==S.END)
	assert(not story.has_node("EndingShot") and story.buttons.visible)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	var entries := Save.replay_chapters()
	assert(entries.size()==21)
	town.replaying = true
	for i in 4:
		var entry = entries[17+i]
		assert(entry.checkpoint==Save.Checkpoint.TIDE and entry.detail.x==T.STARTS[i])
		town._start_tide(entry.detail)
		await frames()
		story = town.opening_layer.get_child(0).get_child(0)
		assert(story.stage==T.STARTS[i] and story.journal.replaying)
		story._enter(S.FIRST)
		story.board._tap(8)
		await story.board._tap(16)
		assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	town.queue_free()
	await frames()
	OS.delay_msec(200)
	await frames()
	print("TIDE STORY PASS")
	quit()
