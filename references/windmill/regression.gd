extends SceneTree
const Save = preload("res://game/core/chapter_save.gd")
const S = preload("res://game/levels/windmill/windmill_puzzles.gd").Stage
const Platform := preload("res://game/platform/platform.gd")
var wechat := "--wechat" in OS.get_cmdline_user_args()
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
	print("River ", w.game.stage, " ", cat.position, " ", w.walk._action())
	check(absf(cat.position.x-x)<18 and cat.is_on_floor())

func press(label):
	for b in w.buttons.get_children():
		if b.text == label:
			b.pressed.emit()
			return
	print("missing ",label)
	check(false)

func tap_jar(i):
	var center = w._jar_rect(i).get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = w.get_global_transform_with_canvas()*center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,true)

func run():
	if wechat:
		var wx := Platform.WeChat.new()
		wx.sdk = preload("res://references/wechat.gd").Storage.new()
		Platform.current = wx
		check(Save.validate(PackedByteArray([1,7,0,0])) == Save.Checkpoint.SNOW)
	Save.save_checkpoint(Save.Checkpoint.MARKET_LIT)
	town=load("res://game/levels/market/market_scene.tscn").instantiate()
	town.checkpoint=Save.load_checkpoint()
	root.add_child(town)
	if wechat: await frames(20)
	await process_frame
	town._show_market_ending_illustration()
	var ending = town.opening_layer.find_child("EndingCamera",true,false)
	if wechat:
		await frames(120)
		check(town.second_art.textures.is_empty() and town.second_art.pending == 0)
		await frames(460)
	else:
		await frames(550)
	check(ending.finished)
	await render_stage()
	var proceed = town.opening_layer.find_children("*","Button",true,false)[0]
	check(proceed.text == "进入下一关" and proceed.position.x > 900)
	check(town.opening_layer.find_children("*","Label",true,false)[0].text == "第一关 cleared")
	check(Save.load_checkpoint() == Save.Checkpoint.MARKET_LIT)
	if wechat:
		check(town.second_art.textures.size() == 5 and not town.second_art.textures.has("beacon"))
	else:
		check(town.second_art.textures.size() == town.second_art.NAMES.size())
	proceed.pressed.emit()
	w=town.opening_layer.get_child(0).get_child(0)
	await render_stage()
	check(w.art == town.second_art)
	check(Save.load_checkpoint() == Save.Checkpoint.WINDMILL)
	press("去河边看看")
	await frames(4)
	await walk_to(716)
	w.walk.interact()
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
	w.walk.interact()
	await render_stage()
	for c in "luuurDrRRlllDldRRRR".to_lower(): w._act("ludr".find(c))
	press("推开观察窗")
	await frames(5)
	check(w.game.stage == S.SEARCH)
	var position = w.walk.cat.position
	w.walk._map()
	Input.action_press(&"right")
	await frames(10)
	Input.action_release(&"right")
	check(w.walk.cat.position == position)
	await render_stage()
	press("合上相册")
	await walk_to(1526)
	w.walk.interact()
	await render_stage()
	for c in "lluuullDldRRRurDDldllUdrruulLuRurDldR".to_lower(): w._act("ludr".find(c))
	press("拉开水闸")
	await frames(6)
	await walk_to(1240)
	for x in [1148,1006,864]:
		await walk_to(x,true)
		w.walk.interact()
		await frames(30)
	check(w.walk.switches == [true,true,true])
	w.walk.interact()
	await render_stage()
	press("蹲下")
	press("右墩")
	press("拨动细线")
	await render_stage()
	press("去渡口找线索")
	await frames(6)
	await walk_to(403)
	w.walk.interact()
	press("走→")
	press("撤销")
	press("问兮兮")
	await render_stage()
	for i in [2,2,3,3,2,3,3,1]: w._act(i)
	press("放下浮桥")
	await frames(83)
	await walk_to(950)
	w.walk.interact()
	press("去码头")
	await frames(5)
	await walk_to(1520)
	w.walk.interact()
	check(w.game.stage == S.FERRY and w.game.flags==0)
	w._enter(S.QUAY)
	await frames(5)
	await walk_to(1260)
	w.walk.interact()
	await render_stage()
	tap_jar(2)
	check(w.game.selected==-1 and w.game.history.is_empty())
	tap_jar(0)
	check(w.game.selected==0)
	tap_jar(0)
	check(w.game.selected==-1 and w.game.history.is_empty())
	tap_jar(0)
	tap_jar(1)
	check(w.game.state==[3,5,0] and w.game.history.size()==1)
	tap_jar(0)
	tap_jar(1)
	check(w.game.selected==0 and w.game.history.size()==1)
	press("大罐")
	press("回渡口")
	await frames(4)
	await walk_to(1260)
	w.walk.interact()
	check(w.game.state == [3,5,0])
	for i in [1,2,2,0,1,2,0,1,1,2,2,0]: w._act(i)
	press("挂好两盏灯")
	await frames(5)
	await walk_to(1520)
	w.walk.interact()
	press("谷袋")
	check(w.game.history.is_empty())
	await render_stage()
	for i in [1,0,2,1,3,0,1]: w._act(i)
	press("登上灯塔")
	await frames(5)
	await walk_to(280)
	w.walk.interact()
	press("装上透镜")
	await frames(5)
	await walk_to(495,true)
	await walk_to(410,true)
	w.walk.interact()
	await frames(100)
	check(w.walk.clocked)
	await walk_to(684)
	w.walk.cat.touch_jump_requested = true
	await frames(65)
	check(absf(w.walk.cat.position.y-405)<2)
	await walk_to(850,true)
	w.walk.interact()
	check(w.walk.lens_ready and w.walk._action() == "")
	w.walk._touch(&"journal")
	check(w.journal.overlay.visible and w.journal.tasks["灯塔调焦"].progress.contains("向右") and w.journal.tasks["渡口寄存处"].completed)
	w.journal.toggle()
	await walk_to(1155)
	w.walk.interact()
	await render_stage()
	for j in 3:
		w._select(j)
		for i in [[2,2,1],[0,0,0,1],[2,2,1]][j]:w._act(i)
	press("拉开帆幕")
	await render_stage()
	await walk_to(135)
	w.walk.interact()
	press("乘船回渡口")
	await frames(4)
	await walk_to(100)
	w.walk.interact()
	await frames(4)
	await walk_to(1220)
	w.walk.interact()
	press("试拍")
	press("合上相册")
	await render_stage()
	check(Save.load_windmill().x==S.TOWER)
	# A legacy camera save must still open with the photo flags intact.
	Save.save_checkpoint(Save.Checkpoint.WINDMILL,Vector2i(S.CAMERA,3))
	town.queue_free()
	await process_frame
	town=load("res://game/levels/market/market_scene.tscn").instantiate()
	town.checkpoint=Save.load_checkpoint()
	root.add_child(town)
	if wechat: await frames(20)
	await process_frame
	w=town.opening_layer.get_child(0).get_child(0)
	press("摆铜猫")
	press("上发条")
	press("挪快门")
	press("上发条")
	await create_timer(2.7).timeout
	await render_stage()
	check(Save.load_windmill()==Vector2i(S.END,3))
	check(w.buttons.find_children("*","Button",true,false).any(func(l): return l.text == "进入下一关"))
	check(w.has_node("EndingShot") and not w.buttons.visible)
	w.get_node("EndingShot/EndingCamera").finish()
	await frames(2)
	check(w.buttons.visible)
	press("试拍照")
	press("合上相册")
	town.queue_free()
	await process_frame
	town=load("res://game/levels/market/market_scene.tscn").instantiate()
	town.checkpoint=Save.load_checkpoint()
	root.add_child(town)
	if wechat: await frames(20)
	await render_stage()
	w=town.opening_layer.get_child(0).get_child(0)
	check(w.game.stage==S.END and w.album == -1)
	check(w.buttons.find_children("*","Button",true,false).any(func(l): return l.text == "进入下一关"))
	if wechat:
		check(town.snow_art.pending == 0 and town.snow_art.textures.is_empty())
	town.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	OS.delay_msec(200)
	await process_frame
	print("WINDMILL PASS")
	quit()
