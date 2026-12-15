extends SceneTree

const Save := preload("res://chapter_save.gd")
const G := preload("res://rain_state.gd")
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
	town = load("res://town.tscn").instantiate()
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
	await frames(58 if jump else 35)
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

func pages(n,last):
	for i in n-1: await button("继续")
	await button(last)

func test_routes():
	var solutions := []
	for setting in 8:
		var paths := G.route(setting,8)
		if Array(paths.slice(0,3))==G.ORDER: solutions.append(setting)
		assert(G.facing(setting,4)==setting)
		for hook in 3:
			assert((G.totals(paths.slice(0,4),hook)==[1,1,0,2])==(hook==2))
			assert((G.totals(paths,hook)==[2,2,0,4])==(hook==2))
	assert(solutions==[4])

func run():
	test_routes()
	Save.save_checkpoint(Save.Checkpoint.GARDEN,Vector2i(preload("res://garden_state.gd").Stage.END,0))
	await restore()
	assert(town.rain_art.textures.size()==G.ART.size())
	await button("进入下一关")
	story = town.opening_layer.get_child(0).get_child(0)
	assert(not str(story.lines).contains("狐狸") and not str(story.lines).contains("尾尖"))
	await pages(3,"去花架看看")
	story._fill_journal()
	assert(not story.journal.opening_story.contains("狐狸") and not story.walk.speech.contains("狐狸"))
	await use(715)
	await use(1160)
	await walk(1290)
	await frames(120)
	assert(story.stage==S.TRAIL)
	await use(1450)
	assert(story.lines[0][1].contains("小狐狸"))
	await pages(4,"看看缺桥")
	await use(376)
	await frames(118)
	assert(story.stage==S.TAG)
	await tap()
	await tap()
	assert(story.stage==S.TIED)
	story.journal.toggle()
	var clue = story.journal.active_list.get_child(0).get_child(0).get_child(-1)
	assert(not clue.visible)
	var tips = G.GUIDES[S.TIED].split("|")
	for i in tips.size():
		await button("需要一点提示" if i==0 else "再想深一点")
		assert(clue.visible and clue.text=="线索 · "+tips[i])
	story.journal.toggle()
	story.journal.toggle()
	assert(not story.journal.active_list.get_child(0).get_child(0).get_child(-1).visible)
	story.journal.toggle()
	await use(466)
	assert(Save.load_detail(Save.Checkpoint.RAIN).x==S.REVEAL)
	assert(story.stage==S.CROSS)
	await use(385)
	await frames(190)
	assert(Save.load_detail(Save.Checkpoint.RAIN).x==S.REVEAL)
	await walk(836)
	await walk(951,true)
	await walk(1054,true)
	await use(1170,true)
	await frames(60)
	assert(story.stage==S.WINCH)
	await use(1308,true)
	await frames(140)
	assert(story.stage==S.SHED)
	await use(1330)
	assert(story.stage==S.TEST)
	story.journal.toggle()
	assert(story.journal.active_list.get_child_count()==1)
	story.journal.toggle()
	for i in 4: story.rig.buttons[3+i].pressed.emit()
	assert(story.rig.message.contains("拉不动") and story.rig.count==0)
	for i in 3: await button("问狐狸")
	await button("连续放水")
	await frames(155)
	assert(story.rig._failed() and story.rig.count==2)
	await restore()
	assert(story.stage==S.SHED and not town.save_notice.visible)
	await use(1330)
	assert(story.rig.count==0)
	story.rig.buttons[2].pressed.emit()
	await button("回到猫道")
	assert(story.stage==S.SHED and not town.save_notice.visible)
	assert(Save.load_detail(Save.Checkpoint.RAIN)==Vector2i(S.SHED,0))
	# Restore the failure as an old-format fixture, not an automatic save.
	Save.save_checkpoint(Save.Checkpoint.RAIN,Vector2i(S.TEST,2<<3))
	await restore()
	assert(story.rig._failed() and story.rig.setting==0)
	await button("泄水复原")
	story.rig.buttons[2].pressed.emit()
	await button("放一瓢")
	await frames(73)
	assert(Save.load_detail(Save.Checkpoint.RAIN)==Vector2i(S.TEST,2<<3))
	assert(not town.save_notice.visible)
	assert(story.rig.count==1 and story.rig.setting==4)
	story.rig.buttons[0].pressed.emit()
	assert(story.rig.message.contains("泄水复原") and story.rig.setting==4)
	await button("连续放水")
	await frames(154)
	assert(Save.load_detail(Save.Checkpoint.RAIN)==Vector2i(S.TEST,2<<3))
	assert(story.rig._done())
	for i in 11: assert(not story.rig.buttons[i].visible)
	assert(story.rig.buttons[11].visible and not story.rig.buttons[11].disabled)
	await button("看看窗下")
	await pages(2,"去看看树根")
	var journal = story.journal
	journal.toggle()
	await frames()
	assert(journal.page==6 and journal.next_page.disabled)
	assert(not journal.tasks["给雨留一条路"].completed)
	var area: Rect2 = journal.completed_list.get_global_rect()
	for pressed in [true,false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = pressed
		touch.position = area.get_center()+Vector2(-70 if pressed else 70,0)
		root.push_input(touch,true)
	assert(journal.page==5 and journal.completed_list.get_child(5).visible)
	journal.next_page.pressed.emit()
	assert(journal.page==6 and journal.next_page.disabled)
	for i in 6: journal.previous_page.pressed.emit()
	assert(journal.page==0 and journal.previous_page.disabled)
	assert(journal.completed_list.get_child(0).visible and paused)
	journal.toggle()
	await use(756)
	await walk(1408)
	await tap(54)
	await use(1300)
	assert(story.stage==S.DRY)
	await button("连续放水")
	await frames(300)
	assert(story.rig._failed())
	await button("去看树根")
	await use(1040)
	await frames(75)
	await use(1250)
	assert(Save.load_detail(Save.Checkpoint.RAIN).x==S.LEAK)
	assert(story.bits>>3==1)
	await use(1408)
	await frames(50)
	await use(1310)
	await button("连续放水")
	await frames(298)
	assert(story.rig._failed() and story.stage==S.JAR)
	await button("去看树根")
	await walk(1410)
	story.walk.cat.touch_drop_requested = true
	await frames(25)
	for i in 4:
		story.walk.cat.touch_drop_requested = true
		await frames(26)
	await use(1250)
	await use(1510)
	await use(1408)
	await frames(50)
	await use(1300)
	assert(story.stage==S.FLOWERS)
	await button("连续放水")
	await frames(323)
	assert(Save.load_detail(Save.Checkpoint.RAIN).x==S.LEAK)
	assert(story.rig.count==4)
	await button("连续放水")
	await frames(307)
	assert(story.rig._done())
	for i in 11: assert(not story.rig.buttons[i].visible)
	assert(story.rig.buttons[11].visible and not story.rig.buttons[11].disabled)
	await button("跟着雨滴走")
	await pages(3,"一起回家")
	await restore()
	assert(story.stage==S.END)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	var entries := Save.replay_chapters()
	assert(entries.size()==29)
	town.replaying = true
	for i in 4:
		var entry = entries[25+i]
		assert(entry.checkpoint==Save.Checkpoint.RAIN and entry.detail.x==G.STARTS[i])
		town._start_rain(entry.detail)
		await frames()
		story = town.opening_layer.get_child(0).get_child(0)
		assert(story.stage==G.STARTS[i] and story.journal.replaying)
		assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	story._enter(S.LANE)
	await frames()
	await walk(349)
	for x in [425,537,638,766]: await walk(x,true)
	await walk(1000)
	var lane = story.walk
	assert(lane._action()=="翻看叶背" and lane.interact_button.visible)
	assert(lane.interact_button.position.y>lane.cat.position.y+30)
	var departure: float = lane.fox_departure
	assert(departure>=0)
	await frames(370)
	assert(lane.fox_departure==departure)
	await tap()
	assert(story.stage==S.TRAIL and story.bits==2)
	assert(lane._action()=="" and not lane.interact_button.visible)
	lane.interact()
	assert(story.bits==2)
	await walk(1450)
	assert(lane._action()=="听窗边的敲击")
	story._enter(S.SHED)
	await frames()
	await walk(1190)
	await walk(806)
	await use(1040)
	await frames(77)
	await use(1510)
	await use(1408)
	await frames(55)
	await use(1290)
	assert(story.stage==S.TEST and story.rig.hook==2)
	assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	town.queue_free()
	await frames()
	OS.delay_msec(200)
	await frames()
	print("RAIN STORY PASS")
	quit()
