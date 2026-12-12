extends SceneTree
const Save = preload("res://chapter_save.gd")
const S = preload("res://windmill_puzzles.gd").Stage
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
	var cat = w.river.cat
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
	print("River ", w.game.stage, " ", cat.position, " ", w.river._action())
	check(absf(cat.position.x-x)<18 and cat.is_on_floor())

func press(label):
	for b in w.buttons.get_children():
		if b.text == label:
			b.pressed.emit()
			return
	print("missing ",label)
	check(false)

func run():
	Save.save_checkpoint(Save.Checkpoint.MARKET_LIT)
	town=load("res://town.tscn").instantiate()
	town.checkpoint=Save.load_checkpoint()
	root.add_child(town)
	await process_frame
	town._show_market_ending_illustration()
	town.opening_layer.find_children("*","Button",true,false)[1].pressed.emit()
	w=town.opening_layer.get_child(0).get_child(0)
	await render_stage()
	press("去河边看看")
	await frames(4)
	await walk_to(716)
	w.river.interact()
	await render_stage()
	w._act(1)
	w._rotate_piece()
	w._act(1)
	w._act(10)
	for j in 3: w._rotate_piece()
	w._act(10)
	for i in 12:
		if w.game.state[i]!=i:
			w._act(i)
			w._act(w.game.state.find(i))
	check(w.game.solved())
	press("翻到背面")
	await render_stage()
	press("去磨坊看看")
	await frames(4)
	await walk_to(385)
	await walk_to(306,true)
	await walk_to(182,true)
	w.river.interact()
	await render_stage()
	for c in "luuurDrRRlllDldRRRR".to_lower(): w._act("ludr".find(c))
	press("推开观察窗")
	await frames(5)
	check(w.game.stage == S.SEARCH)
	var position = w.river.cat.position
	w.river._map()
	Input.action_press(&"right")
	await frames(10)
	Input.action_release(&"right")
	check(w.river.cat.position == position)
	await render_stage()
	press("合上相册")
	await walk_to(1526)
	w.river.interact()
	await render_stage()
	for c in "lluuullDldRRRurDDldllUdrruulLuRurDldR".to_lower(): w._act("ludr".find(c))
	press("拉开水闸")
	await frames(6)
	await walk_to(1240)
	for x in [1148,1006,864]:
		await walk_to(x,true)
		w.river.interact()
		await frames(30)
	check(w.river.switches == [true,true,true])
	w.river.interact()
	await render_stage()
	press("蹲下")
	press("右墩")
	press("拨动细线")
	await render_stage()
	press("去渡口找线索")
	press("走→")
	press("撤销")
	press("问兮兮")
	await render_stage()
	for i in [2,2,3,3,2,3,3,1]: w._act(i)
	press("走过浮桥")
	await render_stage()
	press("带着透镜上船")
	check(w.game.flags==0)
	w._enter(S.PIER)
	press("帮奶奶分灯油")
	await render_stage()
	for i in [0,1,1,2,2,0,1,2,0,1,1,2,2,0]: w._act(i)
	press("挂好两盏灯")
	press("带着透镜上船")
	press("谷袋")
	check(w.game.history.is_empty())
	await render_stage()
	for i in [1,0,2,1,3,0,1]: w._act(i)
	press("登上灯塔")
	await render_stage()
	press("装上透镜")
	await render_stage()
	for j in 3:
		w._select(j)
		for i in [[2,2,1],[0,0,0,1],[2,2,1]][j]:w._act(i)
	press("拉开帆幕")
	await render_stage()
	press("拍一张纪念照")
	press("试拍")
	press("合上相册")
	await render_stage()
	check(Save.load_windmill()==Vector2i(S.CAMERA,3))
	town.queue_free()
	await process_frame
	town=load("res://town.tscn").instantiate()
	town.checkpoint=Save.load_checkpoint()
	root.add_child(town)
	await process_frame
	w=town.opening_layer.get_child(0).get_child(0)
	press("摆铜猫")
	press("上发条")
	press("挪快门")
	press("上发条")
	await create_timer(2.7).timeout
	await render_stage()
	check(Save.load_windmill()==Vector2i(S.END,3))
	press("试拍照")
	press("合上相册")
	town.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	print("WINDMILL PASS")
	quit()
