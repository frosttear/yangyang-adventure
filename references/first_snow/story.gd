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
		if b.visible and b.text.get_slice("\n",0)==label:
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

# Keep running into a doorway, jump against it, then use it without backing up.
func run_to_door(direction: int, door: String) -> void:
	var walk = story.walk
	var cat = walk.cat
	cat.touch_direction = direction
	cat.touch_running = true
	await frames(260)
	cat.touch_jump_requested = true
	for frame in 64:
		await physics_frame
		assert(cat.position.x>=150 and cat.position.x<=1480.6)
	cat.touch_direction = 0
	cat.touch_running = false
	assert(cat.is_on_floor() and walk._action()==door)
	walk.interact()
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
	assert(story.stage==S.FORKS)
	await button("木桥边")
	await button("石阶旁")
	await button("沿这道车辙走")
	assert(story.message!="")
	await button("松树旁")
	await button("沿这道车辙走")
	assert(story.stage==S.SORT)
	await restore()
	await pages()
	await go(814)
	assert(story.stage==S.POINTS)
	await button("试车")
	assert(story.message!="")
	var target := [6,12,6,14,13,5,5,7,3,11,9,3]
	for i in 12:
		for j in 3:
			if story.boards.rails[i]==target[i]: break
			await tap(182+i%4*132,142+i/4*132)
	assert(story.boards.rails==target)
	await button("试车")
	assert(story.stage==S.RAIL)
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
	for x in [500,852,1190,1380]:
		story.walk.cat.position.x = x
		await frames()
		assert(story.walk._action()=="")
		story.walk.interact()
		assert(story.stage==S.WINGS)
	await run_to_door(-1,"穿过红幕去前厅")
	assert(story.stage==S.HALL)
	await run_to_door(1,"回到后台")
	assert(story.stage==S.WINGS)
	await run_to_door(-1,"穿过红幕去前厅")
	for x in [674,847,1019]:
		await go(x)
		await button("回前厅")
	await go(1280)
	assert(story.stage==S.MIRROR)
	await button("收起右孔的镜子")
	assert(story.reflection)
	await button("收起左孔的镜子")
	assert(not story._seen(0))
	await button("查看模型")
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
	await button("靠拢")
	assert(story._screens()==[1,3,4] and story.blocked_screens==[0,1])
	var positions := [[1,4,5],[2,3,5],[2,3,5],[2,3,4],[2,4,5],[2,4,6]]
	var moves := ["右移","靠拢","右移","收短","右移","伸长"]
	for step in moves.size():
		await button(moves[step])
		assert(story._screens()==positions[step])
		if step==2: assert(story.message.contains("低梁"))
	assert(story._covered()==3 and story.stage==S.HIDE)
	for undo in ["收短","左移","伸长","分开","左移"]:
		await button(undo)
	assert(story._screens()==[1,3,4])
	for step in [0,1,3,4,5]:
		await button(moves[step])
		assert(story._screens()==positions[step])
	await button("松果屋")
	assert(story.stage==S.QUIET)
	var saves := []
	story.checkpoint.connect(func(detail): saves.append(detail))
	await button("回戏台模型")
	assert(story.stage==S.HIDE and story._covered()==3)
	await button("松果屋")
	assert(story.stage==S.QUIET and saves.is_empty())
	await tap(446,371)
	assert(story.boards.path==[27] and story.message.contains("铃"))
	await tap(547,469)
	await button("退一步")
	for i in [28,25,24,18,0,6,12,13,14,2]:
		story._fill_journal()
		await tap(143+i%6*101,77+i/6*98)
	assert(story.stage==S.FINALE)
	await pages()
	assert(story.stage==S.SEARCH)
	for x in [847,605,605,1250,1460,410,1350,190]: await go(x)
	assert(story.clues.size()==4)
	await go(847)
	assert(story.stage==S.SEARCH)
	for x in [1460,852,852,190]: await go(x)
	assert(story.clues.size()==5 and story.TRACES[4].contains("Gakki"))
	assert(Save.load_detail(Save.Checkpoint.FIRST_SNOW).x==S.HIDE)
	await go(847)
	assert(story.stage==S.PARTY and saves.is_empty())
	assert(not story.Faces.face("Gakki",story.art.textures).is_empty())
	await pages()
	var camera = story.buttons.get_node("EndingCamera")
	assert(not camera.finished and Save.load_detail(Save.Checkpoint.FIRST_SNOW).x==S.END)
	await tap(625,260)
	assert(camera.finished)
	assert(story.has_node("ClosingAlbum"))
	var credits = story.get_node("ClosingAlbum")
	# Web keeps the 162px touch strip in the backing canvas even when cropped.
	root.content_scale_size = Vector2i(1280,710)
	await process_frame
	for i in 4:
		if i>0: credits._process(8)
		for control in [credits.prev,credits.pause,credits.next,credits.skip]:
			if control.visible:
				assert(story.get_global_rect().encloses(control.get_global_rect()))
	root.content_scale_size = Vector2i(1280,548)
	assert(credits.page==3 and credits.skip.text=="回到标题")
	await restore()
	camera = story.buttons.get_node("EndingCamera")
	assert(camera.finished)
	for item in camera.reveal:
		assert(not camera.photo.get_global_rect().intersects(item.get_global_rect()))
	assert(not story.has_node("ClosingAlbum"))
	await button("演出表与致谢")
	assert(story.has_node("ClosingAlbum"))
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
