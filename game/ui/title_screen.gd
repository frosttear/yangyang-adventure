extends Control

const Platform := preload("res://game/platform/platform.gd")

const Buttons := preload("res://game/ui/button_style.gd")
const Logo := preload("res://game/ui/title_logo.gd")
const ChapterSave := preload("res://game/core/chapter_save.gd")
const TouchControls := preload("res://game/ui/touch_controls.gd")
const FONT := preload("res://assets/ui/town-ui.otf")
const MarketLoading := preload("res://game/ui/market_loading.gd")
const STREET := "res://game/levels/market/market_scene.tscn"


const Store := preload("res://game/collection/collection.gd")
var season: Button
var season_day := -1
var welcome := preload("res://game/ui/welcome.gd").new()
var starting := false
var idle_timer: Timer
var cancel_start: Button
var portrait_title := false
var roam_entry: Button
var album_entry: Button
var manage: Button
var options: Button
var title_buttons: Array[Button] = []
var responsive_popup: Control
var chapter_picker: ColorRect
var chapter_scroll: ScrollContainer
var replay_button: Button
var replay_entries: Array[Dictionary] = []


func _ready() -> void:
	# The scrolling market and the title share the root viewport.
	get_viewport().canvas_transform = Transform2D.IDENTITY
	ChapterSave.trial = {}
	preload("res://game/core/preferences.gd").load_options()
	get_window().size_changed.connect(_layout_touch_title, CONNECT_DEFERRED)
	get_window().size_changed.connect(_resize_popup, CONNECT_DEFERRED)
	var art := TextureRect.new()
	art.name = "TitleArt"
	art.texture = preload("res://assets/ui/title.webp")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var logo := Logo.new()
	logo.name = "TitleLogo"
	logo.position = Vector2(127, 121)
	logo.size = Vector2(516, 144)
	add_child(logo)
	_add_version()
	preload("res://game/core/session_stats.gd").ready_menu()

	var checkpoint := ChapterSave.load_checkpoint()
	var resume: Button
	if checkpoint != ChapterSave.Checkpoint.NONE:
		resume = _menu_button("继续游戏")
		resume.pressed.connect(_start_game.bind(checkpoint))
		title_buttons.append(resume)
	var start := _menu_button("新的开始")
	if resume:
		start.pressed.connect(_confirm_start.bind(resume))
	else:
		start.pressed.connect(_first_trip)
	replay_button = _menu_button("章节重玩")
	replay_button.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	replay_button.pressed.connect(_show_chapters)
	var memories := preload("res://game/core/memories.gd").sync()
	var arcade := _menu_button("小游戏乐园")
	arcade.pressed.connect(_show_arcade)
	var gallery := _menu_button("场景回顾")
	gallery.pressed.connect(_show_gallery.bind(gallery,memories))
	title_buttons.append_array([start,replay_button,arcade,gallery])
	var errands := _menu_button("伙伴委托")
	errands.pressed.connect(_show_arcade.bind(true))
	title_buttons.append(errands)
	if not (Platform.current is Platform.WeChat) or OS.has_feature("wechat_save_debug"):
		manage = _menu_button("存档管理")
		manage.add_theme_font_size_override("font_size",25)
		manage.pressed.connect(func(): load("res://game/ui/save_manager.gd").new().open(self,manage))
	roam_entry = _menu_button("小镇漫游" if memories>0 else "通关集市后漫游")
	roam_entry.disabled = memories<1
	roam_entry.add_theme_font_size_override("font_size",25)
	roam_entry.pressed.connect(_start_game.bind(ChapterSave.Checkpoint.MARKET_LIT,false,Vector2i.ZERO,true))
	album_entry = _menu_button("旅行手账")
	season = _menu_button("限时活动")
	season.pressed.connect(_festival)
	_update_season()
	var timer := Timer.new()
	add_child(timer)
	timer.timeout.connect(_season_tick)
	timer.start(2.0)
	var mail := preload("res://game/collection/collection.gd").new()
	welcome.load_state(resume!=null or memories>0 or Platform.current.exists(Store.PATH))
	if mail.reload():
		var tip := welcome.next_tip(mail.data)
		if tip>=0: _guide.call_deferred(tip)
		var weekly := mail.board()
		if mail.data.scores.is_empty() or mail.data.scores[0][0]<mail.today() or (weekly.tasks==15 and not weekly.paid):
			_notify_dot(errands)
		if mail.stock(0) or mail.stock(1) or mail.stock(2) or memories>mail.data.ends or mail.data.new or mail.pending(memories,checkpoint):
			_notify_dot(album_entry)
	album_entry.pressed.connect(_open_section.bind("旅行手账"))
	options = _menu_button("设置")
	options.add_theme_font_size_override("font_size",24)
	options.size = Vector2(140,56)
	options.pressed.connect(func(): get_tree().change_scene_to_node(load("res://game/ui/options.gd").new()))
	title_buttons[0].grab_focus()
	Buttons.apply(title_buttons[0], true)
	_layout_touch_title()
	if Platform.current is Platform.WeChat and checkpoint == ChapterSave.Checkpoint.WINDMILL:
		idle_timer = Timer.new()
		idle_timer.one_shot = true
		idle_timer.wait_time = 0.8
		add_child(idle_timer)
		_warm_windmill()


func _input(event: InputEvent) -> void:
	if starting:
		get_viewport().set_input_as_handled()
		return
	if idle_timer and not starting and (event is InputEventKey or event is InputEventScreenTouch or event is InputEventMouseButton):
		idle_timer.start()


func _warm_windmill() -> void:
	var wx := Platform.current as Platform.WeChat
	for path in wx.COMMON:
		if wx.common_textures.has(path): continue
		idle_timer.start()
		await idle_timer.timeout
		if starting or not title_buttons[0].is_visible_in_tree(): break
		if not await wx.texture(self, path): break
	if idle_timer:
		idle_timer.queue_free()
		idle_timer = null


func _add_version() -> void:
	var badge := Label.new()
	badge.name = "BuildVersion"
	badge.text = "v%s  ·  %s" % [ProjectSettings.get_setting("application/config/version"), Platform.current.build_commit()]
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size", 20)
	badge.add_theme_color_override("font_color", Color("#fff3d8"))
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#38251dcc")
	background.set_corner_radius_all(10)
	background.set_content_margin_all(6)
	background.content_margin_left = 14
	background.content_margin_right = 14
	badge.add_theme_stylebox_override("normal", background)
	add_child(badge)
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 18)


func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(chapter_picker) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_picker_back()
	elif cancel_start and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel_start.pressed.emit()


func _first_trip() -> void:
	if welcome.seen & 1: _start_game(ChapterSave.Checkpoint.NONE)
	else: _guide(0)

func _guide(index: int) -> void:
	if index<0 or starting or cancel_start or not options.is_visible_in_tree(): return
	var menu := get_children().filter(func(child): return child is Button and child.visible)
	for item in menu: item.hide()
	var shade := ColorRect.new()
	shade.color = Color("#291e17db")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel",_button_style(Color("#fff0ce")))
	shade.add_child(card)
	card.size = Vector2(720,338)
	var tip: Array = welcome.TIPS[index]
	_picker_label(card,tip[0],Rect2(42,22,636,66),35,Color("#246159"))
	_picker_label(card,tip[1],Rect2(42,89,636,116),26,Color("#503526"))
	responsive_popup = card
	_fit_popup(card)
	for i in 3:
		var button := _menu_button(["跳过引导","返回菜单" if index==0 else "知道了",tip[2]][i])
		button.reparent(card,false)
		button.add_theme_font_size_override("font_size",26)
		button.size = Vector2(204,72)
		button.position = Vector2(36+i*222,232)
		if i==1: cancel_start = button
		if i==2: Buttons.apply(button,true)
		button.pressed.connect(func():
			if not shade.visible: return
			welcome.finish(index,i==0)
			shade.hide()
			shade.queue_free()
			cancel_start = null
			responsive_popup = null
			for item in menu: item.show()
			title_buttons[0].grab_focus()
			if index==0 and i!=1:
				_start_game(ChapterSave.Checkpoint.NONE)
			elif i==2:
				_open_section("旅行手账", {"guide_tab": tip[3]}))
	cancel_start.grab_focus()


func _confirm_start(resume: Button) -> void:
	if cancel_start:
		return
	var menu := get_children().filter(func(child): return child is Button and child.visible)
	for button in menu:
		button.hide()
	var shade := ColorRect.new()
	shade.color = Color("#291e17db")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", _button_style(Color("#fff0ce")))
	shade.add_child(card)
	card.size = Vector2(760, 324)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var note := Label.new()
	note.text = "要从序章重新开始吗？\n第一次自动保存时，原存档会被覆盖。\n想保留进度，可以用「章节重玩」。"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_override("font", FONT)
	note.add_theme_font_size_override("font_size", 30)
	note.add_theme_color_override("font_color", Color("#573225"))
	note.add_theme_constant_override("line_spacing", 10)
	note.position = Vector2(0, 28)
	note.size.x = card.size.x
	card.add_child(note)
	cancel_start = _menu_button("取消", 208)
	cancel_start.reparent(card, false)
	cancel_start.position.x = 80
	var confirm := _menu_button("确认重新开始", 208)
	confirm.reparent(card, false)
	confirm.position.x = 425
	Buttons.paint(confirm, Buttons.CLAY)
	confirm.pressed.connect(_start_game.bind(ChapterSave.Checkpoint.NONE))
	responsive_popup = card
	_fit_popup(card)
	cancel_start.pressed.connect(func() -> void:
		shade.hide()
		shade.queue_free()
		cancel_start = null
		for button in menu:
			button.show()
		resume.grab_focus())
	cancel_start.grab_focus()


func _show_gallery(entry: Button,count: int) -> void:
	var menu := get_children().filter(func(child): return child is Button and child.visible)
	for item in menu: item.hide()
	var album: Control = load("res://game/ui/scene_gallery.gd").new()
	add_child(album)
	album.closed.connect(func() -> void:
		album.queue_free()
		for item in menu: item.show()
		entry.grab_focus())
	album.open(count)


func _notify_dot(entry: Button) -> void:
	var dot := Panel.new()
	dot.mouse_filter = MOUSE_FILTER_IGNORE
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color("#d84634")
	badge.border_color = Color("#fff4d6")
	badge.set_border_width_all(2)
	badge.set_corner_radius_all(11)
	dot.add_theme_stylebox_override("panel",badge)
	entry.add_child(dot)
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -26
	dot.offset_right = -6
	dot.offset_top = 5
	dot.offset_bottom = 25

func _season_tick() -> void:
	if starting or season_day==Store.today(): return
	if cancel_start or is_instance_valid(chapter_picker) or not options.is_visible_in_tree(): return
	_update_season()
	_layout_touch_title()

func _update_season() -> void:
	season_day = Store.today()
	season.visible = Store.Visits.winter(season_day)>=0
	for dot in season.get_children(): dot.queue_free()
	if not season.visible: return
	var mail := Store.new()
	if mail.reload() and mail.data.letters.any(func(row): return row[0]==46 and not row[2]):
		_notify_dot(season)

func _festival() -> void:
	if cancel_start: return
	_update_season()
	if not season.visible:
		_layout_touch_title()
		return
	var mail := Store.new()
	var loaded := mail.reload()
	var done: bool = loaded and mail.data.visits.winter>=Store.Visits.winter(season_day)
	var menu := get_children().filter(func(child): return child is Button and child.visible)
	for button in menu: button.hide()
	var shade := ColorRect.new()
	shade.color = Color("#152838da")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel",_button_style(Color("#fff0ce")))
	shade.add_child(card)
	card.size = Vector2(700,520)
	var sky := ColorRect.new()
	sky.position = Vector2(12,12)
	sky.size = Vector2(676,176)
	sky.color = Color("#26536a")
	card.add_child(sky)
	sky.draw.connect(func():
		for i in 62:
			sky.draw_circle(Vector2((i*109+7)%676,(i*i*11+5)%174),1.0+i%3,Color("#ffffff77"))
		for i in 9:
			var h := 35+i*17%60
			var x := 398+32*i
			sky.draw_colored_polygon([Vector2(x-21,176),Vector2(x,176-h),Vector2(x+21,176)],Color("#608994"))
		sky.draw_line(Vector2(0,174),Vector2(676,174),Color("#fff9ea"),4))
	var bag := preload("res://game/collection/accessory.gd").new()
	bag.item = 115
	bag.position = Vector2(519,100)
	bag.scale = Vector2.ONE*2.9
	sky.add_child(bag)
	_picker_label(sky,"初雪节",Rect2(43,20,300,80),54,Color("#fff4d9"))
	_picker_label(sky,"12 月 21 日 至 1 月 1 日",Rect2(44,101,360,52),27,Color.WHITE)
	var ink := Color("#503526")
	_picker_label(card,"完成一次每日委托",Rect2(48,206,450,58),34,ink)
	_picker_label(card,("1 / 1" if done else "0 / 1") if loaded else "—",Rect2(550,206,120,58),32,Color("#266458"))
	_picker_label(card,"初雪背包　·　节日来信一封",Rect2(48,274,610,52),29,ink)
	var note := "礼物已送到旅行手账，快拆信吧。" if done else "活动期间首次完成，礼物自动送到旅行手账。"
	_picker_label(card,note if loaded else "手账读取失败，请返回后重试。",Rect2(48,335,620,48),25,Color("#266458"))
	cancel_start = _menu_button("返回主菜单",406)
	cancel_start.reparent(card,false)
	cancel_start.position.x = 48
	var action := _menu_button("查看节日来信" if done else "去每日委托",406)
	action.reparent(card,false)
	action.position.x = 397
	action.disabled = not loaded
	Buttons.apply(action,true)
	action.pressed.connect(func():
		if season_day!=Store.today():
			cancel_start.pressed.emit()
		elif done:
			_open_section("旅行手账", {"tab": 7, "open_festival_letter": true})
		else: _show_arcade(true))
	responsive_popup = card
	_fit_popup(card)
	cancel_start.pressed.connect(func():
		shade.hide()
		shade.queue_free()
		cancel_start = null
		responsive_popup = null
		for button in menu: button.show()
		_update_season()
		_layout_touch_title()
		if season.visible: season.grab_focus()
		else: title_buttons[0].grab_focus())
	cancel_start.grab_focus()

func _show_arcade(direct := false) -> void:
	_open_section("伙伴委托" if direct else "小游戏乐园", {"direct_daily": direct})


func _open_section(section: String, params := {}) -> void:
	if starting: return
	starting = true
	var tree := get_tree()
	var loading := MarketLoading.new()
	tree.root.add_child(loading)
	get_viewport().gui_release_focus()
	await loading.prepare_section(section)
	var path := "res://game/arcade/arcade.gd" if params.has("direct_daily") else "res://game/collection/album.gd"
	var page: Node = load(path).new()
	for key in params:
		page.set(key, params[key])
	if tree.change_scene_to_node(page) == OK:
		tree.scene_changed.connect(loading.finish, CONNECT_ONE_SHOT)
	else:
		page.free()
		loading.queue_free()
		starting = false


const LEVEL_NAMES := ["第一关　石板集市", "第二关　照片外的朋友", "第三关　寄给明年的我", "第四关　门外的第五只爪",
	"第五关　潮汐窗", "第六关　积木花园", "第七关　雨夜里的脚步声", "第八关　初雪，轮到我躲了"]


func _show_chapters() -> void:
	replay_entries = ChapterSave.replay_chapters()
	if replay_entries.is_empty(): return
	for button in title_buttons:
		button.hide()
	roam_entry.hide()
	album_entry.hide()
	season.hide()
	options.hide()
	if manage: manage.hide()
	chapter_picker = ColorRect.new()
	chapter_picker.color = Color("#291e17ef")
	add_child(chapter_picker)
	chapter_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_render_picker()
	preload("res://game/ui/page_motion.gd").reveal(chapter_picker)


func _picker_back() -> void:
	chapter_picker.queue_free()
	chapter_picker = null
	responsive_popup = null
	replay_entries.clear()
	for button in title_buttons:
		button.show()
	roam_entry.show()
	album_entry.show()
	_update_season()
	options.show()
	if manage: manage.show()
	replay_button.grab_focus()


func _picker_label(parent: Control, text: String, area: Rect2, size_pt: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size_pt)
	label.add_theme_color_override("font_color", ink)
	label.position = area.position
	label.size = area.size
	parent.add_child(label)
	return label


func _render_picker() -> void:
	var index := 0
	var offset := 0.0
	if is_instance_valid(responsive_popup):
		var focus := get_viewport().gui_get_focus_owner()
		if focus:
			index = int(focus.get_meta("chapter", -1))
		var bar := chapter_scroll.get_v_scroll_bar()
		offset = bar.value / maxf(1,bar.max_value-bar.page)
		responsive_popup.hide()
		responsive_popup.queue_free()
	var viewport := get_window().content_scale_size
	var portrait := portrait_title
	var width := 660 if portrait else 1080
	var height := viewport.y - 40
	var top := 112 if portrait else 80
	var columns := 1 if portrait else 2
	var stride := 96 if portrait else 76
	var w := 620 if portrait else 506
	var page := Control.new()
	responsive_popup = page
	chapter_picker.add_child(page)
	page.size = Vector2(width,height)
	var paper := Color("#fff0d0")
	_picker_label(page,"章节重玩",Rect2(10,0,300,68),40,paper)
	var back := _menu_button("返回主菜单")
	back.reparent(page,false)
	back.add_theme_font_size_override("font_size",26)
	back.position = Vector2(width-222,4)
	back.size = Vector2(210,62)
	back.pressed.connect(_picker_back)
	_picker_label(page,"重玩不会覆盖存档。可在任务日志中退出。",Rect2(10,height-58,width-20,58),
		25 if portrait else 22,paper).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var scroll := preload("res://game/ui/elastic_scroll.gd").new()
	chapter_scroll = scroll
	page.add_child(scroll)
	scroll.position.y = top
	scroll.size = Vector2(width,height-top-62)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.scroll_deadzone = 10
	var list := scroll.content
	var y := 0
	var target := back
	for i in replay_entries.size():
		# The prologue precedes 1-1 and does not count toward the four chapters per level.
		var level := maxi(0,i-1)/4
		var slot := 0 if i == 0 else (i-1)%4
		if i == 0 or (level > 0 and slot == 0):
			if i > 0:
				y += 16
			var heading := 72 if portrait else 56
			_picker_label(list,LEVEL_NAMES[level],Rect2(12,y,width-40,heading),
				32 if portrait else 28,Color("#ffcc85"))
			y += heading
		var entry := replay_entries[i]
		var button := _menu_button(entry.name)
		button.reparent(list,false)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.set_meta("chapter",i)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size",30 if portrait else 26)
		button.position = Vector2(10+(slot%columns)*(w+26),y)
		button.size = Vector2(2*w+26 if i == 0 and columns == 2 else w,stride-16)
		for state in ["normal","hover","pressed"]:
			button.get_theme_stylebox(state).content_margin_left = 116
		var number := _picker_label(button,entry.code,Rect2(16,0,80,button.size.y),27,Color("#286557"))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_start_game.bind(entry.checkpoint,true,entry.detail))
		if i == index:
			target = button
		if i == 0 or slot%columns == columns-1 or i == replay_entries.size()-1:
			y += stride
	scroll.set_content_size(Vector2(width-30,y))
	_fit_popup(page)
	target.grab_focus()
	scroll.set_deferred("scroll_vertical",roundi(offset*maxi(0,y-int(scroll.size.y))))


func _menu_button(label: String, y := 0.0) -> Button:
	var start := Button.new()
	start.text = label
	start.position = Vector2(119, y)
	start.size = Vector2(255, 76)
	start.add_theme_font_override("font", FONT)
	start.add_theme_font_size_override("font_size", 31)
	Buttons.apply(start)
	add_child(start)
	return start


func _start_game(checkpoint: ChapterSave.Checkpoint, replay := false, detail := Vector2i.ZERO, roam := false) -> void:
	if starting: return
	starting = true
	var started_ms := Time.get_ticks_msec()
	var loading: MarketLoading
	if Platform.current is Platform.WeChat:
		loading = MarketLoading.new()
		get_tree().root.add_child(loading)
		get_viewport().gui_release_focus()
		await loading.prepare(checkpoint - ChapterSave.Checkpoint.WINDMILL)
	Platform.current.game_view(get_window(), 548, 548, false)
	var tree := get_tree()
	if loading and checkpoint >= ChapterSave.Checkpoint.WINDMILL:
		print("[Windmill] overlay ms=", Time.get_ticks_msec() - started_ms)
		var book_root := (load("res://game/core/adventure_root.gd") as GDScript).new() as Node
		book_root.checkpoint = checkpoint
		book_root.replaying = replay
		book_root.replay_detail = detail
		book_root.started_ms = started_ms
		book_root.initial_loading = loading
		tree.change_scene_to_node(book_root)
		return
	if checkpoint<ChapterSave.Checkpoint.WINDMILL and not roam:
		tree.scene_changed.connect(func(): preload("res://game/core/session_stats.gd").loaded("第一关",Time.get_ticks_msec()-started_ms),CONNECT_ONE_SHOT)
	if loading: tree.scene_changed.connect(loading.finish, CONNECT_ONE_SHOT)
	if roam:
		tree.change_scene_to_node(load("res://game/levels/market/roam.gd").new())
		return
	var street := (load(STREET) as PackedScene).instantiate()
	street.checkpoint = checkpoint
	street.replaying = replay
	street.replay_detail = detail
	street.show_opening = checkpoint == ChapterSave.Checkpoint.NONE
	tree.change_scene_to_node(street)


func _layout_touch_title() -> void:
	if not is_inside_tree(): return
	var window := get_window()
	var portrait := window.size.y > window.size.x
	if portrait:
		TouchControls.fit_touch_title(window)
	else:
		var aspect := maxf(1.0,window.size.aspect())
		var height := maxi(600,roundi(960/aspect))
		Platform.current.title_view(window,Vector2i(roundi(height*aspect),height),true)
	portrait_title = portrait
	var logo := get_node_or_null("TitleLogo") as Control
	if not logo or title_buttons.is_empty(): return
	var viewport := Vector2(get_window().content_scale_size)
	options.position = Vector2(32,viewport.y-71)
	var footer := get_node("BuildVersion") as Label
	# On panoramic screens show a little more roof beneath the cat.
	var art := get_node("TitleArt") as TextureRect
	art.offset_top = -clampf((viewport.x-viewport.y*2.5)*0.18,0,viewport.y*0.15)
	if not portrait:
		_layout_landscape(logo,viewport)
		return
	var total := 82 + title_buttons.size()*92
	var top := minf(viewport.y - maxf(88,footer.get_combined_minimum_size().y+36) - total, viewport.y*0.42)
	album_entry.size = Vector2((viewport.x*0.8-24)/3 if manage else viewport.x*0.4-6,76)
	album_entry.position = Vector2(viewport.x*0.1,top+total-76)
	roam_entry.size = album_entry.size
	roam_entry.position = album_entry.position+Vector2(album_entry.size.x+12,0)
	if manage:
		manage.size = album_entry.size
		manage.position = roam_entry.position+Vector2(album_entry.size.x+12,0)
	logo.size = Vector2(viewport.x-72,165)
	logo.position = Vector2(36,clampf(top-195,0,viewport.y*0.13))
	for i in title_buttons.size():
		var button := title_buttons[i]
		button.add_theme_font_size_override("font_size",33 if i==0 else 29)
		button.size = Vector2(viewport.x*0.8,82 if i==0 else 76)
		button.position = Vector2(viewport.x*0.1,top if i==0 else top+98+(i-1)*92)


	if Store.Visits.winter(season_day)>=0:
		var errands := title_buttons.back() as Button
		errands.size.x = (viewport.x*0.8-12)/2
		season.size = errands.size
		season.position = errands.position+Vector2(errands.size.x+12,0)

func _layout_landscape(logo: Control, viewport: Vector2) -> void:
	album_entry.size = Vector2(210,68)
	album_entry.position = viewport-Vector2(244,148)
	roam_entry.size = album_entry.size
	roam_entry.position = album_entry.position-Vector2(0,82)
	if manage:
		manage.size = album_entry.size
		manage.position = roam_entry.position-Vector2(0,82)
	season.size = album_entry.size
	season.position = (manage.position if manage else roam_entry.position)-Vector2(0,82)
	var width := clampf(viewport.x*0.44,490,608)
	var center := maxf(width/2+48,viewport.x*0.295)
	var top := viewport.y/2-48
	logo.size = Vector2(width,150)
	logo.position = Vector2(center-width/2,top-182)
	# With no save, the only start action occupies both columns.
	var single := title_buttons.size()%2 == 1
	for i in title_buttons.size():
		var button := title_buttons[i]
		var slot := i+int(single)
		var full := single and i==0
		var column := (width-18)/2
		button.add_theme_font_size_override("font_size",32 if slot<2 else 29)
		button.size = Vector2(width if full else column,80 if slot<2 else 72)
		button.position = Vector2(center-width/2+(0 if full else slot%2*(column+18)),top+floori(slot/2.0)*88+(8 if slot>=2 else 0))


func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(16)
	style.set_border_width_all(2)
	style.border_color = Color("#b37d55")
	style.shadow_color = Color("#6e402c48")
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 5)
	return style


func _fit_popup(panel: Control) -> void:
	var viewport := Vector2(get_window().content_scale_size)
	var design_size := panel.size
	var fit := minf(1.0,minf((viewport.x-24)/design_size.x,(viewport.y-24)/design_size.y))
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_KEEP_SIZE)
	panel.pivot_offset = Vector2.ZERO
	panel.scale = Vector2.ONE*fit
	panel.position = (viewport-design_size*fit)/2


func _resize_popup() -> void:
	if not is_inside_tree(): return
	if is_instance_valid(chapter_picker):
		if responsive_popup.size.y != get_window().content_scale_size.y-40 or (responsive_popup.size.x == 660) != portrait_title:
			_render_picker()
		return
	if is_instance_valid(responsive_popup):
		_fit_popup(responsive_popup)
