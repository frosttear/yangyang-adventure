extends SceneTree

const Save := preload("res://game/core/chapter_save.gd")
const G := preload("res://game/levels/garden/garden_state.gd")
const S := G.Stage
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

func tap(wait := 5):
	assert(story.walk._action()!="")
	story.walk.interact()
	await frames(wait)

func push(x):
	await use(x)
	await frames(35)

func raise_box(x):
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	await use(x,true)
	await frames(70)
	assert(story.walk.water==1)
	assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	await tap(73)
	assert(story.walk.water==2)

func machine():
	await tap(155)
	assert(story.stage==S.ECHO)
	await tap(96)
	assert(story.stage==S.WHEEL)
	await tap()
	assert(story.walk.stopped)
	assert(Save.load_detail(Save.Checkpoint.GARDEN).x==S.WEDGE)
	assert(story.walk.stopped)
	await tap()
	while story.stage==S.WHEEL:
		var w=story.walk
		for i in 780:
			if w.PRINTS[roundi(w.wheel)%8]==w.ORDER[w.matched]: break
			await physics_frame
		await tap()
		if story.stage==S.WHEEL: await tap()
	assert(story.stage==S.PASS)
	await walk(1050,true)
	await use(1370,true)
	assert(story.stage==S.HOME)

func transfer(n: int, a: int, b: int):
	if n==0: return
	await transfer(n-1,a,3-a-b)
	story._choose_piece(a)
	story._choose_piece(b)
	await frames(1)
	await transfer(n-1,3-a-b,b)

func chase(inner):
	var saved := Save.load_detail(Save.Checkpoint.GARDEN)
	assert(saved.x==(S.END if inner else S.LAUNCH))
	await use(700)
	await use(1450)
	assert(story.stage==S.FLOW)
	for i in range(1,7): story._choose_piece(i)
	assert(Save.load_detail(Save.Checkpoint.GARDEN)==saved)
	assert(story.value==126)
	await button("确认")
	assert(story.stage==S.FORK)
	if inner: await use(440)
	await use(625)
	assert(Save.load_detail(Save.Checkpoint.GARDEN)==saved)
	assert(story.walk.inner==inner and story.walk.departed)
	if inner: await frames(620)
	await use(1480)
	assert(story.stage==S.DOCK)
	await walk(1130)
	await frames(80)
	await tap()
	assert(story.stage==S.PHOTO)
	await button("看看船舱")
	assert(story.stage==S.END)
	assert(story.get_node("EndingShot/EndingCamera").level==6 and not story.buttons.visible)

func run():
	Save.save_checkpoint(Save.Checkpoint.TIDE,Vector2i(preload("res://game/levels/tide/tide_state.gd").Stage.END,0))
	await restore()
	assert(town.garden_art.textures.size()==28)
	await button("进入下一关")
	story = town.opening_layer.get_child(0).get_child(0)
	await button("去看小船")
	await use(700)
	await use(1450)
	await use(390)
	assert(story.walk.flags==1 and "枫叶" in story.walk.speech)
	assert(Save.load_detail(Save.Checkpoint.GARDEN).x==S.INTRO)
	assert(story.stage==S.LEAF and story.walk.flags==1)
	await walk(965)
	await frames(109)
	assert(story.stage==S.COVER)
	await use(1030)
	await frames(38)
	assert(story.stage==S.STACK)
	await transfer(3,0,1)
	assert(Save.load_detail(Save.Checkpoint.GARDEN).x==S.INTRO)
	assert(story.value==13)
	await transfer(1,0,2)
	await transfer(3,1,2)
	await button("确认")
	await tap(40)
	assert(story.stage==S.BOXES)
	story.journal.toggle()
	assert(story.journal.active_list.get_child_count()==1)
	story.journal.toggle()
	await walk(576)
	await walk(712,true)
	await push(710)
	assert(Save.load_detail(Save.Checkpoint.GARDEN).x==S.BOXES)
	assert(story.walk.slots[0]==1)
	await walk(444,true)
	await walk(584,true)
	await push(578)
	await push(440)
	assert(story.walk.slots[0]==0)
	await walk(298,true)
	await push(298)
	assert(story.walk.slots[0]==1)
	await walk(441)
	await walk(585,true)
	await push(840)
	await push(976)
	await walk(1120)
	await raise_box(1188)
	await use(1370,true)
	await machine()
	await use(508)
	await frames(85)
	await button("回花园门口")
	await chase(false)
	await restore()
	assert(story.stage==S.END)
	assert(not story.has_node("EndingShot") and story.buttons.visible)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	var entries := Save.replay_chapters()
	assert(entries.size()==25)
	town.replaying = true
	for i in 4:
		var entry = entries[21+i]
		assert(entry.checkpoint==Save.Checkpoint.GARDEN and entry.detail.x==G.STARTS[i])
		town._start_garden(entry.detail)
		await frames()
		story = town.opening_layer.get_child(0).get_child(0)
		assert(story.stage==G.STARTS[i] and story.journal.replaying)
		assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	town.replaying = false
	story._enter(S.HOME,G.boxes(2,6,2))
	await frames()
	await tap(75)
	assert(story.walk.water==0)
	await walk(1255)
	await walk(1090,true)
	await push(715)
	await walk(577)
	await raise_box(508)
	await tap(85)
	await button("回花园门口")
	await chase(true)
	town.queue_free()
	await frames()
	OS.delay_msec(200)
	await frames()
	print("GARDEN STORY PASS")
	quit()
