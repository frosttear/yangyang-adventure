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
const POSES := [[&"idle",0,"站好"],[&"groom",0,"坐下"],[&"groom",2,"舔爪"],[&"swat",3,"挥爪"],
	[&"photo",0,"歪头"],[&"photo",1,"招招手"],[&"photo",2,"伸懒腰"],
	[&"photo",3,"打滚"],[&"photo",4,"趴下"],[&"photo",5,"睡觉"],
	[&"groom",4,"眯眼笑"]]
var choosing_pose := false
const MapArt := preload("res://game/levels/windmill/windmill_art.gd")
const Bank := preload("res://game/levels/windmill/roam_bank.gd")
const Place := Bank.Place
var bank: Bank
var cleared := 0
var coast_unlocked := false
var travel_id := 0
enum Mode { WALK, DRESS, CAMERA, MAP }
var mode := Mode.WALK
var toolbar := Control.new()
var wardrobe := Store.new()
var chats := {}
var draft := []
var dress_slot := 0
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
	var frames := cat.sprite.sprite_frames
	frames.add_animation(&"photo")
	for i in 6:
		var tile := AtlasTexture.new()
		tile.atlas = preload("res://assets/characters/photo_poses.png")
		tile.region = Rect2(i%3*250,i/3*210,250,210)
		tile.filter_clip = true
		frames.add_frame(&"photo",tile)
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
	wardrobe.sync()
	cleared = Memories.sync()
	coast_unlocked = cleared>=2
	_walk()

func _update_hud() -> void:
	if mode!=Mode.WALK: return
	toolbar.position.x = -Platform.current.walk_inset
	location_label.text = "小镇漫游　·　"+(Bank.TITLES[bank.place] if bank else chapter.heading())
	objective.hide()
	var who := _nearby()
	var prompt := _passage()
	if prompt.is_empty() and who>=0: prompt = "和"+_companion(who)+"说话"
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
	if mode!=Mode.WALK: return
	if bank:
		_follow_bank()
		_update_hud()
	else: super._process(delta)

func _follow_bank() -> void:
	var x := clampf(cat.position.x-640,Bank.X,Bank.X+bank.span-1280)
	get_viewport().canvas_transform = Transform2D(0,-Vector2(x,0))

func _companion(who: int) -> String:
	return Bank.NAMES[who] if bank else SPEAKER_NAMES[who]

func _nearby() -> int:
	if bank: return bank.nearby(cat.position-bank.position)
	if chapter.room==Room.ATTIC and chapter._near(Market.MAPLE,100): return Speaker.MAPLE
	if chapter.room!=Room.STREET: return -1
	if chapter._near(DOG_POSITION,90): return Speaker.ZAIZAI
	if chapter._near(Market.PANDA,70): return Speaker.PANDA
	if chapter._near(Market.RABBIT,64): return Speaker.RABBIT
	if chapter._near(Vector2(930,GROUND_Y),49): return Speaker.MOUSE
	if chapter._near(Market.APPLE_STALL_SPOT,75): return Speaker.BEAR
	return -1

func _passage() -> String:
	if bank:
		var target := bank.exit_at(cat.position-bank.position)
		if target==Place.TOWER: return "坐船去灯塔"
		if target==Place.DOCK and bank.place==Place.TOWER: return "下楼坐船回渡口"
		return "去"+Bank.TITLES[target] if target>=0 else ""
	if _bridge_exit(): return "去双拱桥畔"
	var prompt := chapter.interact_hint()
	return prompt if prompt in PASSAGES else ""

func _bridge_exit() -> bool:
	return coast_unlocked and chapter.room==Room.STREET and chapter._near(Vector2(90,GROUND_Y),25)

func _interact() -> void:
	if mode!=Mode.WALK: return
	if _passage():
		if bank or _bridge_exit():
			var to := bank.exit_at(cat.position-bank.position) if bank else Place.BRIDGE
			_open(Mode.MAP)
			if mode==Mode.MAP: _travel(to,bank!=null and to<bank.place)
		else:
			dialogue_timer.stop()
			chapter.interact()
		return
	var who := _nearby()
	if who<0:
		cat.touch_swat_requested = true
		return
	var friend := Store.Visits.partner(_companion(who))
	wardrobe.visit("talk",friend)
	var familiar: bool = friend>0 and wardrobe.data.visits.points[friend-1]>=2
	if bank:
		var key := _companion(who)
		var source := Bank.Faces.face(key,bank.images)
		var face := _portrait(source[0],source[1])
		var turns: int = chats.get(key,0)
		_show_line(key,face,Store.Visits.LINES[friend] if familiar and turns%3==0 else Bank.LINES[who][turns%2])
		chats[key] = turns+1
		return
	var n: int = chats.get(who,0)
	var line: String = CHAT[who][n%2]
	if who==Speaker.ZAIZAI and n%2==0:
		if 98 in wardrobe.data.outfit or 99 in wardrobe.data.outfit: line = "陛下，您今天还亲自爬屋顶呀？"
		elif 96 in wardrobe.data.outfit or 97 in wardrobe.data.outfit: line = "先别动！我看看你头上的花会不会招蝴蝶。"
		elif cat.accessory.item>=84: line = "咱俩都打扮好了。快，趁风没把我的围巾吹走！"
	elif who==Speaker.MAPLE: chapter.maple.play(&"peek")
	if familiar and n%3==0: line = Store.Visits.LINES[friend]
	chats[who] = n+1
	_say(who,line)

func _unhandled_input(event: InputEvent) -> void:
	if busy: return
	if event.is_action_pressed("ui_cancel"):
		if mode==Mode.WALK: _home()
		elif choosing_pose: _camera()
		elif mode==Mode.DRESS: _cancel_dress()
		else: _walk()
		get_viewport().set_input_as_handled()
	elif mode==Mode.WALK: super._unhandled_input(event)

func _home() -> void:
	get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")

func _clear() -> void:
	toolbar.position = Vector2.ZERO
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
	travel_id += 1
	if mode!=Mode.WALK:
		cat.position = origin
		cat.sprite.flip_h = facing
		cat.set_physics_process(true)
		cat.sprite.play(&"idle")
		get_viewport().canvas_transform = Transform2D(0,-Vector2(chapter._room_x(),0))
		if bank: _follow_bank()
		else: chapter.update_street_camera()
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
	_button("地图",520,138,_open.bind(Mode.MAP))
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
	if mode==Mode.MAP:
		_map_menu()
	elif mode==Mode.DRESS:
		draft = wardrobe.data.outfit.duplicate()
		var first: int = wardrobe.data.wear
		if first<0:
			for id in wardrobe.data.items:
				if Store.Catalog.slot(id)>=0:
					first = id
					break
		_dress(maxi(0,Store.Catalog.slot(first)))
	else:
		_camera()

func _frame(factor: float, focus: Vector2) -> void:
	var left := Bank.X if bank else chapter._room_x()
	var width := Market.STREET_WIDTH if chapter.room==Room.STREET else 1280.0
	if bank: width = bank.span
	var x := clampf(focus.x*factor-640,left*factor,(left+width)*factor-1280)
	var y := clampf(focus.y*factor-302,0,548*factor-548)
	get_viewport().canvas_transform = Transform2D(0,Vector2.ONE*factor,0,-Vector2(x,y))

func _try_piece(id: int) -> void:
	if id<0: draft.clear()
	elif id in draft: draft.erase(id)
	else: draft = Store.Catalog.fitted(draft,id)
	_dress(dress_slot)

func _dress(part: int) -> void:
	dress_slot = part
	cat.set_outfit(draft)
	_pose()
	# Keep the wardrobe on the opposite side even at the ends of the street.
	var left := Bank.X if bank else chapter._room_x()
	var on_right := cat.position.x-left < 275
	_frame(3.5,cat.position+Vector2(90 if on_right else -90,-31))
	_clear()
	var x := 636 if on_right else 62
	var shade := ColorRect.new()
	shade.color = Color("#39271ee8")
	shade.position = Vector2(x-12,82)
	shade.size = Vector2(606,445)
	toolbar.add_child(shade)
	for i in Store.Catalog.SLOTS.size():
		_button(Store.Catalog.SLOTS[i],x+i*117,111,_dress.bind(i),i==part).position.y = 94
	var ids := Store.Catalog.slot_ids(part).filter(func(id): return id in wardrobe.data.items)
	for i in ids.size():
		var id: int = ids[i]
		var b := _button(Store.Catalog.NAMES[id],x+i%3*196,188,_try_piece.bind(id),id in draft)
		b.position.y = 169+i/3*69
		b.size.y = 61
		b.add_theme_font_size_override("font_size",20 if b.text.length()>4 else 22)
		b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for state in ["normal","hover","pressed","focus"]:
			b.get_theme_stylebox(state).content_margin_right = 13
		preload("res://game/collection/art.gd").wear(b,id,Rect2(4,6,72,49),false,[])
	var clear := _button("全部取下",x,188,_try_piece.bind(-1))
	clear.disabled = draft.is_empty()
	clear.position.y = 450
	_button("取消",x+196,188,_cancel_dress).position.y = 450
	_button("保存搭配",x+392,188,_equip,true).position.y = 450
	var tip := Label.new()
	tip.text = wardrobe.error if wardrobe.error else ("还没有这类装扮，去旅行手账看看吧。" if ids.is_empty() else "点选试穿，再点取下。金色为当前搭配。")
	tip.add_theme_font_override("font",UI_FONT)
	tip.add_theme_font_size_override("font_size",23)
	tip.add_theme_constant_override("outline_size",7)
	tip.position = Vector2(62,25)
	toolbar.add_child(tip)

func _cancel_dress() -> void:
	cat.set_outfit(wardrobe.data.outfit)
	_walk()

func _equip() -> void:
	if wardrobe.save_outfit(draft): _cancel_dress()
	else: _dress(dress_slot)

func _pose() -> void:
	cat.sprite.animation = POSES[pose][0]
	cat.sprite.pause()
	cat.sprite.frame = POSES[pose][1]
	cat._place_accessory()

func _camera() -> void:
	choosing_pose = false
	_pose()
	var focus := cat.position-Vector2(0,40)
	if bank and together:
		focus.x -= 55
		focus.y -= 33 if bank.place==Place.DOCK else 12
	_frame(minf(zoom,_zoom_limit()),focus)
	_clear()
	_button("姿势 · "+POSES[pose][2],58,188,_pose_menu)
	_button("转身",258,120,_turn)
	_button("缩小",390,110,_zoom.bind(-0.5)).disabled = zoom<=1
	_button("放大",512,110,_zoom.bind(0.5)).disabled = zoom>=_zoom_limit()
	var invite := _button("原位" if together else ("和"+_companion(guest)+"合影" if guest>=0 else "靠近伙伴合影"),634,206,_together)
	invite.disabled = guest<0
	if Platform.current.can_share():
		_button("保存",852,104,_capture,true)
		_button("分享",968,104,_capture.bind(true))
		_button("返回",1084,104,_walk)
	else:
		_button("保存照片",852,168,_capture,true)
		_button("返回",1032,140,_walk)
	_note(status)

func _pose_menu() -> void:
	_clear()
	choosing_pose = true
	var id := Store.Visits.partner(_companion(guest)) if together else 0
	var unlocked: bool = id>0 and wardrobe.data.visits.points[id-1]>=6
	_button("返回取景",1010,178,_camera)
	var count := POSES.size() if unlocked else POSES.size()-1
	for i in count:
		var columns := 6 if unlocked else 5
		var row := i/columns
		var width := mini(columns,count-row*columns)
		var x := 640-width*91+(i%columns)*182
		var tile := _button(POSES[i][2],x,168,_select_pose.bind(i),i==pose)
		tile.position.y = 98+row*189
		tile.size.y = 176
		tile.icon = cat.sprite.sprite_frames.get_frame_texture(POSES[i][0],POSES[i][1])
		tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		tile.expand_icon = true
		tile.add_theme_constant_override("icon_max_width",136)

func _select_pose(index: int) -> void:
	pose = index
	status = ""
	_camera()

func _turn() -> void:
	cat.sprite.flip_h = not cat.sprite.flip_h
	_camera()

func _zoom_limit() -> float:
	if bank and together: return 2.5 if bank.place==Place.DOCK else 3.5
	return 4.0

func _zoom(delta: float) -> void:
	zoom = clampf(minf(zoom,_zoom_limit())+delta,1,_zoom_limit())
	_camera()

func _together() -> void:
	together = not together
	status = ""
	if together:
		var id := Store.Visits.partner(_companion(guest))
		var full: bool = id>0 and wardrobe.data.visits.points[id-1]>=8
		if wardrobe.visit("pose",id):
			status = _companion(guest)+("  ·  好朋友" if full else "  ·  好感 +1")
		elif wardrobe.error: status = wardrobe.error
	elif pose==POSES.size()-1: pose = 0
	if bank:
		var x: int = Bank.FRIENDS[bank.place][guest]
		cat.position.x = Bank.X+x+110 if together else origin.x
		cat.sprite.flip_h = true if together else facing
		_camera()
		return
	var spots := {Speaker.ZAIZAI:139,Speaker.PANDA:435,Speaker.RABBIT:636,Speaker.BEAR:706,Speaker.MOUSE:1003,Speaker.MAPLE:785}
	cat.position.x = chapter._room_x()+spots[guest] if together else origin.x
	cat.sprite.flip_h = guest not in [Speaker.ZAIZAI,Speaker.BEAR] if together else facing
	_camera()

func _capture(share := false) -> void:
	if busy: return
	busy = true
	hud_layer.hide()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	hud_layer.show()
	if not image or image.is_empty():
		_saved("无法读取画面，请重试")
		return
	# Exclude margins reserved for the host menu from the saved photo.
	var layout := get_window().global_canvas_transform
	if layout!=Transform2D.IDENTITY:
		var pixels := Vector2(image.get_size())/Vector2(get_window().content_scale_size)
		image = image.get_region(Rect2i((layout.origin*pixels).round(),(layout.get_scale()*Vector2(image.get_size())).floor()))
	# Web touch hosts may retain a taller backing canvas for the virtual pad.
	var height := roundi(image.get_height()*548.0/get_window().content_scale_size.y)
	if height<image.get_height(): image.crop(image.get_width(),height)
	# The browser stretches the backing store to fit its CSS scene.
	if image.get_size()!=Vector2i(1280,548): image.resize(1280,548,Image.INTERPOLATE_BILINEAR)
	if share:
		var title := "羊羊和"+_companion(guest)+"的合影" if together else "看，羊羊今天穿这身！"
		image.resize(960,411,Image.INTERPOLATE_BILINEAR)
		_saved("" if Platform.current.share_card(title,image.save_jpg_to_buffer(0.86)) else "暂时无法分享，请稍后重试")
		return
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

func _map_menu(message := "") -> void:
	_clear()
	var shade := ColorRect.new()
	shade.color = Color("#2c211aa6")
	shade.size = Vector2(1280,548)
	toolbar.add_child(shade)
	for i in Bank.TITLES.size():
		var here := bank.place==i if bank else i==0 and chapter.room==Room.STREET
		var locked: bool = Bank.LEVEL[i]>cleared
		var title: String = Bank.TITLES[i]
		if locked: title += " · 第%d关" % Bank.LEVEL[i]
		var button := _button(title,60+i%4*235,219,_travel.bind(i),here)
		button.position.y = 181+floori(i/4.0)*90
		button.disabled = locked
	_button("返回",1004,164,_walk).position.y = 181
	_note(message if message else "选择目的地。金色标出当前位置，通关后开放对应地点。")

func _travel(to: int, reverse := false) -> void:
	if mode!=Mode.MAP or Bank.LEVEL[to]>cleared: return
	travel_id += 1
	var request := travel_id
	var destination := {}
	if to!=Place.MARKET:
		var level: int = Bank.LEVEL[to]
		var art: MapArt = [second_art,snow_art,workshop_art,tide_art,garden_art,rain_art,first_snow_art][level-2]
		var files := [Bank.FILES[to]]
		if level==2: files.append("cast")
		files.append_array(Bank.EXTRA.get(to,[]))
		_clear()
		_button("取消",1004,164,_walk)
		_note("正在前往"+Bank.TITLES[to]+"…")
		while art.pending>0:
			await art.updated
			if request!=travel_id: return
		# A displayed set keeps its own texture references until travel succeeds.
		if level>2: art.textures.clear()
		art.start(self,files)
		while art.pending>0:
			await art.updated
			if request!=travel_id: return
		if not art.textures.has_all(files):
			_map_menu("没能加载"+Bank.TITLES[to]+"，点地点重试，或返回原处。")
			return
		destination = art.textures.duplicate()
		if level>2: art.textures.clear()
	if bank:
		remove_child(bank)
		bank.queue_free()
		bank = null
	chapter.room = Room.STREET
	facing = reverse and to!=Place.MARKET
	if to==Place.MARKET:
		origin = Vector2(143,GROUND_Y)
	else:
		bank = Bank.new()
		bank.build(to,destination)
		add_child(bank)
		origin = Vector2(Bank.X+(bank.span-240 if reverse else Bank.STARTS[to]),Bank.FLOORS[to])
	_walk()
