extends "res://game/levels/market/market_scene.gd"

const Store := preload("res://game/collection/collection.gd")
const Style := preload("res://game/ui/button_style.gd")
const Room := Market.Room
const PASSAGES := ["进入阁楼","回到街面","走到屋顶","回到阁楼","沿木梯上屋顶","回到集市","穿过拱门","从小门进后院","从小门回集市"]
const CHAT := {
	Speaker.ZAIZAI:["你往这儿站，咱俩比比谁的影子长。","刚才有只蝴蝶停在我鼻子上。我忍了半天，还是打了个喷嚏。"],
	Speaker.PANDA:["这盘刚出锅。先吹一吹，上回你可烫着舌头了。","收摊前再来一趟吧，锅底那块最脆的给你留着。"],
	Speaker.RABBIT:["今晚没信要送。我想慢慢走，看看哪家窗子先亮。","哎，你闻闻我的挎包。刚装过苹果，现在每封信都是甜的。"],
	Speaker.BEAR:["你挑个苹果，我给你削个长长的苹果圈。","小鼠说想借我的车。问它运什么，它说，一颗苹果。"],
	Speaker.MOUSE:["你帮我看看，这个苹果够咱俩吃几天？","演完戏我就想吃苹果。台下咔嚓一声，我差点忘了词儿。"],
	Speaker.MAPLE:["嘘，别踩那块板子。底下有只小鸟刚睡着。","往里挪半步。对，从这儿刚好看见整条街的灯。"]
}
const POSES := [[&"idle",0,"站好"],[&"groom",0,"坐下"],[&"groom",2,"舔爪"],[&"swat",3,"挥爪"]]
enum Mode { WALK, DRESS, CAMERA }
var mode := Mode.WALK
var toolbar := Control.new()
var wardrobe := Store.new()
var chats := {}
var choices := [-1]
var choice := 0
var pose := 0
var zoom := 2.0
var origin := Vector2.ZERO
var facing := false
var guest := -1
var together := false
var busy := false
var status := ""

func _ready() -> void:
	# Restore the solved scenery without running a story or replay session.
	checkpoint = ChapterSave.Checkpoint.MARKET_LIT
	replaying = true
	TouchControls.fit_game(get_window(),false)
	super._ready()
	cat.position = Vector2(143,GROUND_Y)
	chapter.maple.frame = 4
	chapter.evening_tint.color = Color("#fff0de")
	chapter.ending_treat.hide()
	journal.hide()
	journal.process_mode = Node.PROCESS_MODE_DISABLED
	touch_controls.journal_available = false
	touch_controls.activated.disconnect(_enable_touch_controls)
	hud_layer.add_child(toolbar)
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wardrobe.reload():
		for id in wardrobe.data.items:
			if id>=84 and id<100: choices.append(id)
	choices.sort()
	_walk()

func _update_hud() -> void:
	if mode!=Mode.WALK: return
	location_label.text = "小镇漫游　·　"+chapter.heading()
	objective.hide()
	var who := _nearby()
	var prompt := _passage()
	if prompt.is_empty() and who>=0: prompt = "和"+SPEAKER_NAMES[who]+"说话"
	touch_controls.action_available = not prompt.is_empty()
	var speaking := not dialogue_timer.is_stopped()
	var line := dialogue_name.text+"「"+dialogue.text+"」" if speaking else ""
	var outside := touch_controls.present_hud(location_label.text,"靠近伙伴聊聊天，或找个地方拍照。",line,prompt)
	objective_panel.visible = not outside
	dialogue_panel.visible = speaking and not outside
	hint_panel.visible = not prompt.is_empty() and not speaking
	if hint_panel.visible:
		hint.text = prompt if touch_controls.visible else "E  "+prompt
		_place_hint()

func _process(delta: float) -> void:
	if mode==Mode.WALK: super._process(delta)

func _nearby() -> int:
	if chapter.room==Room.ATTIC and chapter._near(Market.MAPLE,100): return Speaker.MAPLE
	if chapter.room!=Room.STREET: return -1
	if chapter._near(DOG_POSITION,90): return Speaker.ZAIZAI
	if chapter._near(Market.PANDA,70): return Speaker.PANDA
	if chapter._near(Market.RABBIT,64): return Speaker.RABBIT
	if chapter._near(Vector2(930,GROUND_Y),49): return Speaker.MOUSE
	if chapter._near(Market.APPLE_STALL_SPOT,75): return Speaker.BEAR
	return -1

func _passage() -> String:
	var prompt := chapter.interact_hint()
	return prompt if prompt in PASSAGES else ""

func _interact() -> void:
	if mode!=Mode.WALK: return
	if _passage():
		chapter.interact()
		return
	var who := _nearby()
	if who<0:
		cat.touch_swat_requested = true
		return
	var n: int = chats.get(who,0)
	var line: String = CHAT[who][n%2]
	if who==Speaker.ZAIZAI and n%2==0:
		if cat.accessory.item>=98: line = "陛下，您今天还亲自爬屋顶呀？"
		elif cat.accessory.item>=96: line = "先别动！我看看你头上的花会不会招蝴蝶。"
		elif cat.accessory.item>=84: line = "咱俩都打扮好了。快，趁风没把我的围巾吹走！"
	elif who==Speaker.MAPLE: chapter.maple.play(&"peek")
	chats[who] = n+1
	_say(who,line)

func _unhandled_input(event: InputEvent) -> void:
	if busy: return
	if event.is_action_pressed("ui_cancel"):
		if mode==Mode.WALK: _home()
		elif mode==Mode.DRESS: _cancel_dress()
		else: _walk()
		get_viewport().set_input_as_handled()
	elif mode==Mode.WALK: super._unhandled_input(event)

func _home() -> void:
	get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")

func _clear() -> void:
	for child in toolbar.get_children():
		toolbar.remove_child(child)
		child.queue_free()

func _button(title: String,x: int,width: int,callback: Callable,main := false) -> Button:
	var b := Button.new()
	b.add_theme_font_override("font",UI_FONT)
	b.add_theme_font_size_override("font_size",25)
	b.focus_mode = Control.FOCUS_NONE
	b.text = title
	b.position = Vector2(x,15)
	b.size = Vector2(width,65)
	Style.paint(b,Style.HONEY if main else Style.TEAL)
	b.pressed.connect(callback)
	toolbar.add_child(b)
	return b

func _note(text: String) -> void:
	if text.is_empty(): return
	var panel := _panel(toolbar,Vector2(28,98),Color("#fff4dd"))
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",23)
	label.add_theme_color_override("font_color",INK)
	panel.add_child(label)

func _walk() -> void:
	if busy: return
	if mode!=Mode.WALK:
		cat.position = origin
		cat.sprite.flip_h = facing
		cat.set_physics_process(true)
		cat.sprite.play(&"idle")
		get_viewport().canvas_transform = Transform2D(0,-Vector2(chapter._room_x(),0))
		chapter.update_street_camera()
	chapter.back_lane_sign.show()
	for child in chapter.market_stairs.get_children():
		if child is PanelContainer: child.show()
	mode = Mode.WALK
	var touch := TouchControls.device_has_touch()
	touch_controls.visible = touch
	touch_controls.set_process_input(touch)
	TouchControls.fit_game(get_window(),touch)
	controls_panel.visible = not touch
	objective_panel.show()
	_clear()
	_button("换装",672,145,_open.bind(Mode.DRESS))
	_button("拍照",831,145,_open.bind(Mode.CAMERA),true)
	_button("返回主菜单",990,194,_home)
	_update_hud()

func _open(next: Mode) -> void:
	if mode!=Mode.WALK: return
	if not cat.is_on_floor() or cat.crawling or cat.dropping:
		_say(Speaker.YANGYANG,"等我站稳了再来吧。")
		return
	origin = cat.position
	facing = cat.sprite.flip_h
	guest = _nearby()
	together = false
	mode = next
	dialogue_timer.stop()
	touch_controls.reset_input()
	touch_controls.hide()
	touch_controls.set_process_input(false)
	TouchControls.fit_game(get_window(),false)
	for panel in [controls_panel,objective_panel,hint_panel,dialogue_panel]: panel.hide()
	cat.velocity = Vector2.ZERO
	cat.set_physics_process(false)
	chapter.back_lane_sign.hide()
	for child in chapter.market_stairs.get_children():
		if child is PanelContainer: child.hide()
	pose = 0
	status = ""
	if mode==Mode.DRESS:
		choice = maxi(choices.find(wardrobe.data.wear),0)
		_dress(0)
	else:
		_camera()

func _frame(factor: float, focus: Vector2) -> void:
	var left := chapter._room_x()
	var width := Market.STREET_WIDTH if chapter.room==Room.STREET else 1280.0
	var x := clampf(focus.x*factor-640,left*factor,(left+width)*factor-1280)
	var y := clampf(focus.y*factor-302,0,548*factor-548)
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*factor,0,-Vector2(x,y))

func _wear(id: int) -> void:
	cat.accessory.item = id
	cat.accessory.queue_redraw()
	cat._place_accessory()

func _dress(delta: int) -> void:
	choice = posmod(choice+delta,choices.size())
	var id: int = choices[choice]
	_wear(id)
	_pose()
	_frame(3.5,cat.position-Vector2(0,31))
	_clear()
	_button("上一件",72,154,_dress.bind(-1)).disabled = choices.size()==1
	_button("下一件",242,154,_dress.bind(1)).disabled = choices.size()==1
	var equipped: bool = id==wardrobe.data.wear
	_button("已选择" if equipped else ("摘下" if id==-1 else "戴上"),781,166,_equip,true).disabled = equipped
	_button("返回漫游",962,211,_cancel_dress)
	var info := Label.new()
	info.text = "不戴装饰" if id<0 else Store.Catalog.NAMES[id]
	info.position = Vector2(410,15)
	info.size = Vector2(355,65)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_theme_font_override("font",UI_FONT)
	info.add_theme_font_size_override("font_size",30)
	info.add_theme_color_override("font_outline_color",Color("#422e21"))
	info.add_theme_constant_override("outline_size",8)
	toolbar.add_child(info)
	_note(wardrobe.error if wardrobe.error else ("到旅行手账拆邮包或兑换装扮吧。" if choices.size()==1 else "选好后点戴上或摘下，试穿不会改变原来的装扮。"))

func _cancel_dress() -> void:
	_wear(wardrobe.data.wear)
	_walk()

func _equip() -> void:
	if wardrobe.equip(choices[choice]): _walk()
	else: _dress(0)

func _pose() -> void:
	cat.sprite.animation = POSES[pose][0]
	cat.sprite.pause()
	cat.sprite.frame = POSES[pose][1]
	cat._place_accessory()

func _camera() -> void:
	_pose()
	_frame(zoom,cat.position-Vector2(0,40))
	_clear()
	_button("姿势 · "+POSES[pose][2],58,188,_next_pose)
	_button("转身",258,120,_turn)
	_button("缩小",390,110,_zoom.bind(-0.5)).disabled = zoom<=1
	_button("放大",512,110,_zoom.bind(0.5)).disabled = zoom>=4
	var invite := _button("原位" if together else ("和"+SPEAKER_NAMES[guest]+"合影" if guest>=0 else "靠近伙伴合影"),634,206,_together)
	invite.disabled = guest<0
	_button("保存照片",852,168,_capture,true)
	_button("返回",1032,140,_walk)
	_note(status)

func _next_pose() -> void:
	pose = (pose+1)%POSES.size()
	_camera()

func _turn() -> void:
	cat.sprite.flip_h = not cat.sprite.flip_h
	_camera()

func _zoom(delta: float) -> void:
	zoom = clampf(zoom+delta,1,4)
	_camera()

func _together() -> void:
	together = not together
	var spots := {Speaker.ZAIZAI:139,Speaker.PANDA:435,Speaker.RABBIT:636,Speaker.BEAR:706,Speaker.MOUSE:1003,Speaker.MAPLE:785}
	cat.position.x = chapter._room_x()+spots[guest] if together else origin.x
	cat.sprite.flip_h = guest not in [Speaker.ZAIZAI,Speaker.BEAR] if together else facing
	_camera()

func _capture() -> void:
	if busy: return
	busy = true
	hud_layer.hide()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	hud_layer.show()
	if not image or image.is_empty():
		_saved("无法读取画面，请重试")
		return
	# Web touch hosts may retain a taller backing canvas for the virtual pad.
	var height := roundi(image.get_height()*548.0/get_window().content_scale_size.y)
	if height<image.get_height(): image.crop(image.get_width(),height)
	# The browser stretches the backing store to fit its CSS scene.
	if image.get_size()!=Vector2i(1280,548): image.resize(1280,548,Image.INTERPOLATE_BILINEAR)
	for child in toolbar.get_children():
		if child is Button: child.disabled = true
	status = ""
	for child in toolbar.get_children():
		if child is PanelContainer: child.hide()
	_note("正在保存照片…")
	Platform.current.save_photo(self,image.save_jpg_to_buffer(0.94),_saved)

func _saved(result: String) -> void:
	busy = false
	status = result
	_camera()
