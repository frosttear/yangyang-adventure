extends SceneTree
const Save = preload("res://game/core/chapter_save.gd")
const S = preload("res://game/levels/workshop/workshop_state.gd").Stage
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
	print("Workshop ", w.stage, " ", cat.position, " ", w.walk._action())
	check(absf(cat.position.x-x)<18 and cat.is_on_floor())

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
	await walk_to(x*1.284375)
	check(w.walk._action()==action)
	w.walk.interact()
	await render_stage()

func run():
	Save.save_checkpoint(Save.Checkpoint.SNOW,Vector2i(17,2))
	await restore()
	check(town.workshop_art.textures.size()==12)
	press("进入下一关")
	await render_stage()
	w=town.opening_layer.get_child(0).get_child(0)
	press("拉开工坊的门")
	check(w.walk.speech.contains("第四"))
	await use_at(1040,"拉快门绳")
	w._pick(0)
	w._pick(0)
	check(Save.load_detail(Save.Checkpoint.WORKSHOP)==Vector2i(S.INTRO,0))
	check(w.bits==1)
	for i in range(1,5): w._pick(i)
	press("继续")
	await use_at(775,"拾起风车叶片")
	await use_at(912,"检查风车")
	await use_at(412,"拉木马环")
	await use_at(255,"拨动钟摆")
	press("收起手记")
	await use_at(638,"检查戏台两端")
	await use_at(638,"穿过戏台")
	await walk_to(569,true)
	await walk_to(714,true)
	check(w.walk._action()=="转动镜灯")
	w.walk.interact()
	press("收起手记")
	await use_at(735,"摆放纸偶")
	check(w.bits==7)
	press("试演")
	check(w.stage==S.CAST and w.feedback=="试演失败，请再试一次。")
	for code in 24:
		var order = w.W.cast_order(code<<3)
		if order == [0,1,2,3]: continue
		w.bits = (code<<3)|7
		press("试演")
		check(w.stage==S.CAST and w.feedback=="试演失败，请再试一次。")
		check(w.W.cast_order(w.bits)==order)
	press("重排")
	w._swap(0)
	w._swap(3)
	check(Save.load_detail(Save.Checkpoint.WORKSHOP)==Vector2i(S.CLUES,0))
	check(w.bits&7==7)
	for i in 4:
		w._swap(i)
		w._swap(w.W.cast_order(w.bits).find(i))
	press("试演")
	check(w.stage==S.STRING and w.walk.speech.contains("试演成功"))
	await use_at(735,"穿线拉开抽屉")
	w._thread(0)
	w._thread(1)
	press("打结拉开")
	await use_at(960,"推开蓝门")
	await use_at(800,"翻看排练照")
	for i in 7: w._pick(i)
	press("继续")
	w._pick(1)
	w._pick(5)
	press("摇动绞盘")
	check(w.stage==S.CRANK and w.feedback!="")
	w._pick(1)
	w._pick(6)
	press("摇动绞盘")
	check(w.stage==S.TRACE)
	for i in [0,3,2,1,4]: w._pick(i)
	press("取下描图片")
	check(w.stage==S.TRACE and w.feedback!="")
	press("拉纸角")
	w._pick(4)
	check(w.bits==0)
	w._pick(0)
	w._pick(0)
	check(w.bits==1)
	press("退一步")
	check(w.bits==0)
	for i in 5:
		w._pick(i)
		w._pick(i)
		check(w.bits==i+1)
	press("取下描图片")
	await use_at(555,"查看放映机")
	await use_at(945,"拨开踢脚板")
	check(w.walk.speech.contains("木偶") and not w.walk.speech.contains("小老鼠"))
	await use_at(555,"搭布景车")
	await frames(115)
	check(w.walk.speech.contains("墙外"))
	await use_at(525,"踩下踏板")
	press("走出正门")
	press("回去看看")
	await use_at(638,"插入鼠偶")
	check(w.bits==16)
	w._pick(5)
	press("中")
	press("朝左")
	check(Save.load_detail(Save.Checkpoint.WORKSHOP)==Vector2i(S.PLATES,0))
	press("检查门影")
	press("拉动连杆")
	await use_at(412,"拉木马环")
	await use_at(525,"踩下踏板")
	check(w.stage==S.END and Save.replay_chapters().size()==17)
	check(w.get_node("EndingShot/EndingCamera").level==4 and not w.buttons.visible)
	await restore()
	check(w.stage==S.END)
	check(not w.has_node("EndingShot") and w.buttons.visible)
	town.queue_free()
	await process_frame
	OS.delay_msec(200)
	await process_frame
	print("WORKSHOP PASS")
	quit()
