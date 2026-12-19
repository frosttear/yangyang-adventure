extends SceneTree
const Save = preload("res://game/core/chapter_save.gd")
const S = preload("res://game/levels/snow/snow_puzzles.gd").Stage
var town
var w


func _initialize():
	if FileAccess.file_exists(Save.SAVE_PATH):
		push_error("测试需要独立的空存档目录。")
		quit(1)
		return
	call_deferred("run")

func check(ok):
	if not ok:
		print_stack()
		quit(2)
		assert(ok)

func render_stage():
	await process_frame
	await process_frame

func frames(n):
	for i in n:
		await physics_frame

func walk_to(x, jump := false):
	var cat = w.walk.cat
	var direction = &"right" if cat.position.x < x else &"left"
	if jump:
		cat.touch_jump_requested = true
	Input.action_press(direction)
	for i in 500:
		if absf(cat.position.x-x)<11:
			break
		await physics_frame
	Input.action_release(direction)
	await frames(60 if jump else 12)
	print("Snow ", w.game.stage, " ", cat.position, " ", w.walk._action())
	check(absf(cat.position.x-x)<18 and cat.is_on_floor())

func undo_disabled():
	for button in w.buttons.get_children():
		if button is Button and button.text == "撤销": return button.disabled
	assert(false,"Missing undo")
	return false

func press(label):
	for b in w.buttons.get_children():
		if b is Button and b.text == label:
			b.pressed.emit()
			return
	print("missing ",label)
	check(false)

func restore():
	if town:
		town.queue_free()
		await process_frame
	town=load("res://game/levels/market/market_scene.tscn").instantiate()
	town.checkpoint=Save.load_checkpoint()
	root.add_child(town)
	await render_stage()
	w=town.opening_layer.get_child(0).get_child(0)

func use_at(x,action):
	await walk_to(x)
	check(w.walk._action()==action)
	w.walk.interact()
	await render_stage()

func check_press():
	var puzzle = preload("res://game/levels/snow/snow_puzzles.gd").new()
	for n in 125:
		puzzle.start(S.PRESS)
		puzzle.state = [n%5, n/5%5, n/25]
		var counts = puzzle.lever_counts()
		for i in 3:
			for step in counts[i]:
				check(puzzle.lever_counts()[i]==counts[i]-step)
				puzzle.act(i)
		check(puzzle.solved() and puzzle.lever_counts()==[0,0,0])

func run():
	check_press()
	var end = preload("res://game/levels/windmill/windmill_puzzles.gd").Stage.END
	Save.save_checkpoint(Save.Checkpoint.WINDMILL,Vector2i(end,3))
	await restore()
	check(Save.load_windmill()==Vector2i(end,3))
	check(town.snow_art.textures.size()==town.snow_art.names.size())
	press("进入下一关")
	await render_stage()
	w=town.opening_layer.get_child(0).get_child(0)
	check(w.art==town.snow_art and Save.load_checkpoint()==Save.Checkpoint.SNOW)
	press("跟上兔子")
	await frames(8)
	await use_at(324,"查看路牌")
	check(undo_disabled())
	w._act(0)
	check(not undo_disabled())
	press("左右翻面")
	check(w.game.state[0]==3)
	press("撤销")
	check(w.game.state[0]==-3)
	for i in [0,2,1,4,0,-1,0,1,-1,1,2,-1]:
		w._act(i)
	check(w.game.solved())
	press("挂回路牌")
	await frames(8)
	await use_at(770,"推雪橇")
	for round_index in 3:
		if round_index==2:
			check(Save.load_detail(Save.Checkpoint.SNOW).x==S.POND)
			check(w.game.stage==S.LAST)
			w.journal.toggle()
			check(w.journal.tasks["第二趟雪橇"].completed and not w.journal.tasks["第三趟雪橇"].completed)
			w.journal.toggle()
		check(undo_disabled())
		var route=w.game.route()
		check(route.size()==[3,6,12][round_index])
		if round_index==2: check(route[0]>=4)
		press("问兔子")
		press("问兔子")
		check("从这里" in w.feedback)
		w._select(route[0]/4)
		w._act(route[0]%4)
		check(w.game.history.size()==1 and not undo_disabled())
		press("重来")
		for move in route:
			w._select(move/4)
			press(w.ARROWS[move%4])
			await frames(15)
		check(w.game.solved())
		press(w.DONE[w.game.stage][1])
	press("收好旧信")
	await frames(10)
	await use_at(1400,"推开绿门")
	await frames(8)
	await use_at(390,"查看寄存架")
	check(w.game.stage==S.SHELF and w.walk.slips==0)
	await walk_to(366,true)
	await walk_to(310,true)
	await use_at(315,"取下半张寄存单")
	w.walk._touch(&"journal")
	check(w.journal.overlay.visible and w.journal.active_list.get_child_count() == 1)
	w.journal.toggle()
	w.walk.map_requested.emit()
	check(w.notes and not w.walk.visible)
	press("收起笔记")
	await walk_to(559)
	await walk_to(654,true)
	await walk_to(793,true)
	await use_at(825,"拾起窗边的纸")
	check(w.walk.slips==3)
	await use_at(394,"查看寄存架")
	for i in [0,4,1,3,2,3,3,4]:
		w._act(i)
	check(w.game.solved())
	press("带上寄存票")
	await frames(8)
	await walk_to(1040)
	await walk_to(1135,true)
	await walk_to(1248,true)
	await use_at(1250,"查看压印机")
	press("问兔子")
	press("再问问")
	press("带我做")
	check(w.press_help==3 and w.game.lever_counts()==[2,3,4])
	press("中＋右")
	check(w.game.lever_counts()==[2,2,4])
	press("撤销")
	check(w.game.lever_counts()==[2,3,4])
	press("左＋右")
	press("重来")
	check(w.game.lever_counts()==[2,3,4])
	press("收起帮助")
	check(w.press_help==0)
	for i in [0,0,1,1,1,2,2,2,2]: w._act(i)
	check(w.game.solved())
	press("翻看画像")
	press("桥边的水獭")
	check(w.game.stage==S.RECIPIENT and w.feedback!="")
	press("送信的兔子")
	press("去看红邮筒")
	await frames(8)
	await use_at(1510,"寄给明年的我")
	press(w.WISHES[2])
	await render_stage()
	check(Save.load_detail(Save.Checkpoint.SNOW)==Vector2i(S.END,2))
	check(w.get_node("EndingShot/EndingCamera").level==3 and not w.buttons.visible)
	await restore()
	check(w.game.stage==S.END and w.wish==2)
	check(not w.has_node("EndingShot") and w.buttons.visible)
	for title in ["第三关 cleared",w.WISHES[2]]:
		check(w.buttons.find_children("*","Label",true,false).any(func(l): return l.text==title))
	town.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	OS.delay_msec(200)
	await process_frame
	print("SNOW PASS")
	quit()
