extends SceneTree

const Save := preload("res://game/core/chapter_save.gd")
const G := preload("res://game/levels/first_snow/first_snow_state.gd")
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

# Exercise GUI hit testing, including pictures with no text labels.
func tap(x: int,y: int):
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = story.get_global_transform_with_canvas()*Vector2(x,y)
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)
		await frames()

func go(x):
	story.walk.cat.position.x = x
	await frames()
	assert(story.walk._action()!="")
	story.walk.interact()
	await frames()

func pages():
	while story.lines: await button("继续")

func check_rules():
	var legal := 0
	var wins := []
	for i in 3:
		for j in 3:
			for k in 2:
				var v := Vector3i(i,j,k)
				var p := G.screens(v)
				if p[0]>=p[1] or p[1]>=p[2]: continue
				legal += 1
				for h in 3:
					if not [0,1,2].any(func(a): return G.visible_from(a,h,p)): wins.append([v,h])
	assert(legal==7 and wins==[[Vector3i(1,2,1),1]])
	for i in 3:
		for j in 3:
			assert(G.visible_from(i,j,G.FIXED)==[[true,false,false],[false,true,true],[false,false,true]][j][i])
	assert(G.blocked(Vector3i(1,2,1),1,-1)!="")
	assert(G.blocked(Vector3i(1,1,1),1,1)!="")

func run():
	check_rules()
	Save.save_checkpoint(Save.Checkpoint.SNOW,Vector2i(Save.Snow.END,1))
	Save.save_checkpoint(Save.Checkpoint.RAIN,Vector2i(Save.Rain.Stage.END,0))
	await restore()
	assert(town.first_snow_art.textures.size()==27)
	await button("进入下一关")
	story = town.opening_layer.get_child(0).get_child(0)
	assert(story.wish==1)
	await pages()
	await go(485)
	await button("回雪院")
	await go(826)
	await button("回雪院")
	await go(1150)
	for name in ["车辙","小爪印","兔脚印","兔脚印","小爪印","车辙","上轨","下轨"]: await button(name)
	assert(story.stage==S.SORT)
	await restore()
	await pages()
	await go(814)
	await tap(210,182)
	assert(story.selected==0)
	await tap(420,295)
	await button("回调车场")
	await go(814)
	assert(story.tracks[1]=="D")
	await button("退一步")
	for i in 11:
		story._fill_journal()
		var move := G.next_move(story.tracks)
		assert(move.x>=0)
		await button(story.TRACK_NAMES[move.x])
		await button(story.TRACK_NAMES[move.y])
	assert(story.stage==S.CALL)
	await pages()
	await restore()
	assert(story.stage==S.WINGS)
	for x in [500,852,1190,1490]:
		story.walk.cat.position.x = x
		await frames()
		assert(story.walk._action()=="")
		story.walk.interact()
		assert(story.stage==S.WINGS)
	await go(155)
	for x in [674,847,1019]:
		await go(x)
		await button("回前厅")
	await go(1280)
	await tap(398,422)
	assert(story.selected==1)
	await button("铃铛屋")
	await tap(570,62)
	assert(story.stage==S.FOUND)
	await pages()
	await restore()
	assert(story.stage==S.HIDE)
	await tap(398,62)
	assert(story.house==1 and story._covered()==1)
	await tap(1180,340)
	assert(story.levers.y==1 and story.house==1)
	await tap(1031,477)
	assert(story.levers==Vector3i(0,0,1) and story.house==-1)
	await tap(398,62)
	for name in ["右移","靠拢","右移","收短","右移","伸长"]: await button(name)
	assert(story._covered()==3 and story.stage==S.HIDE)
	await button("松果屋")
	assert(story.stage==S.FINALE)
	await pages()
	var camera = story.buttons.get_node("EndingCamera")
	assert(not camera.finished and Save.load_detail(Save.Checkpoint.FIRST_SNOW).x==S.END)
	await tap(625,260)
	assert(camera.finished)
	await restore()
	assert(story.buttons.get_node("EndingCamera").finished)
	assert(story.stage==S.END and Save.replay_chapters().size()==33)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	town.replaying = true
	for i in 4:
		var entry = Save.replay_chapters()[29+i]
		assert(entry.checkpoint==Save.Checkpoint.FIRST_SNOW and entry.detail.x==G.STARTS[i])
		town._start_first_snow(entry.detail)
		await frames()
		story = town.opening_layer.get_child(0).get_child(0)
		assert(story.wish==1 and story.stage==G.STARTS[i])
		story._fill_journal()
	assert(before==FileAccess.get_file_as_bytes(Save.SAVE_PATH))
	Save.save_checkpoint(Save.Checkpoint.PROLOGUE)
	assert(not FileAccess.file_exists(Save.LETTER))
	Save.save_checkpoint(Save.Checkpoint.FIRST_SNOW)
	await restore()
	assert(story.wish==-1 and story.lines[3][0].contains("爪印"))
	town.queue_free()
	await frames()
	OS.delay_msec(200)
	await frames()
	print("First snow OK")
	quit()
