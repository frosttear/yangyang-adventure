extends Control

const Platform := preload("res://game/platform/platform.gd")

const Buttons := preload("res://game/ui/button_style.gd")
const Logo := preload("res://game/ui/title_logo.gd")
const ChapterSave := preload("res://game/core/chapter_save.gd")
const TouchControls := preload("res://game/ui/touch_controls.gd")
const FONT := preload("res://assets/ui/town-ui.otf")
const STREET := preload("res://game/levels/market/market_scene.tscn")


var cancel_start: Button
var portrait_title := false
var title_buttons: Array[Button] = []
var responsive_popup: Control
var chapter_picker: ColorRect
var chapter_picker_portrait := false
var chapter_level := -1


func _ready() -> void:
	# The scrolling market and the title share the root viewport.
	get_viewport().canvas_transform = Transform2D.IDENTITY
	ChapterSave.trial = {}
	get_window().size_changed.connect(_layout_touch_title, CONNECT_DEFERRED)
	get_window().size_changed.connect(_resize_popup, CONNECT_DEFERRED)
	var art := TextureRect.new()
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

	var checkpoint := ChapterSave.load_checkpoint()
	var start := _menu_button("新的开始")
	var resume := _menu_button("继续游戏")
	resume.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	resume.pressed.connect(_start_game.bind(checkpoint))
	var replay := _menu_button("章节重玩")
	replay.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	replay.pressed.connect(_show_chapters)
	var memories := preload("res://game/core/memories.gd").sync()
	if Platform.market_only:
		var ending := _menu_button("回顾结局")
		ending.disabled = memories == 0
		ending.pressed.connect(_market_album)
		title_buttons = [start,resume,replay,ending]
	else:
		var arcade := _menu_button("小游戏合集")
		arcade.pressed.connect(_show_arcade)
		var gallery := _menu_button("场景回顾")
		var manage := _menu_button("存档管理")
		manage.pressed.connect(func(): preload("res://game/ui/save_manager.gd").new().open(self,manage))
		gallery.pressed.connect(_show_gallery.bind(gallery,memories))
		title_buttons = [start,resume,replay,arcade,gallery,manage]
	if resume.disabled:
		start.pressed.connect(_start_game.bind(ChapterSave.Checkpoint.NONE))
		start.grab_focus()
	else:
		start.pressed.connect(_confirm_start.bind(resume))
		resume.grab_focus()
		title_buttons[0] = resume
		title_buttons[1] = start
	Buttons.apply(title_buttons[0], true)
	_layout_touch_title()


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
	if cancel_start and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel_start.pressed.emit()


func _confirm_start(resume: Button) -> void:
	if cancel_start:
		return
	var menu := get_children().filter(func(child): return child is Button)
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


func _market_album() -> void:
	var camera := preload("res://game/ui/ending_camera.gd")
	var layer := ColorRect.new()
	add_child(layer)
	layer.color = Color("#241913")
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := _menu_button("返回主菜单",0)
	back.reparent(layer,false)
	back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE,18)
	back.pressed.connect(layer.queue_free)
	camera.mount(layer,preload("res://assets/market/market-ending.webp"),camera.Level.MARKET,back)


func _show_gallery(entry: Button,count: int) -> void:
	var menu := get_children().filter(func(child): return child is Button)
	for item in menu: item.hide()
	var album := preload("res://game/ui/scene_gallery.gd").new()
	add_child(album)
	album.closed.connect(func() -> void:
		album.queue_free()
		for item in menu: item.show()
		entry.grab_focus())
	album.open(count)


func _show_arcade() -> void:
	var arcade := preload("res://game/arcade/arcade.gd").new()
	get_tree().change_scene_to_node(arcade)


func _show_chapters() -> void:
	if is_instance_valid(chapter_picker):
		chapter_picker.queue_free()
	else:
		chapter_level = -1
	var picker := ColorRect.new()
	chapter_picker = picker
	picker.color = Color("#291e17ee")
	add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := Control.new()
	picker.add_child(page)
	var viewport := Vector2(get_window().content_scale_size)
	var portrait := viewport.y > viewport.x
	chapter_picker_portrait = portrait
	page.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	page.size = Vector2(680,760) if portrait else Vector2(1076,510)
	var chapters := ChapterSave.replay_chapters()
	var names := ["第一关　石板集市", "第二关　照片外的朋友", "第三关　寄给明年的我", "第四关　门外的第五只爪", "第五关　潮汐窗", "第六关　积木花园", "第七关　雨夜里的脚步声", "第八关　初雪，轮到我躲了"]
	var tabs := ButtonGroup.new()
	var entries: Array[Button] = []
	for i in chapters.size():
		var entry := chapters[i]
		var chapter_group := 0 if i<=4 else 1+(i-5)/4
		var slot := i if chapter_group==0 else (i-5)%4
		var button := _menu_button(entry.title,12+(i if i<=4 else (i-1)%4)*83 if not portrait else 226+slot*64)
		button.reparent(page, false)
		button.position.x = 456 if not portrait else 18
		button.size = Vector2(620,70) if not portrait else Vector2(644,58)
		button.add_theme_font_size_override("font_size",26 if not portrait else 27)
		button.pressed.connect(_start_game.bind(entry.checkpoint, true, entry.detail))
		button.hide()
		entries.append(button)
	var latest := maxi(0, chapters.size()-2)/4
	if chapter_level < 0:
		chapter_level = latest
	chapter_level = clampi(chapter_level, 0, latest)
	for level in latest+1:
		var tab := _menu_button(names[level],10+level*51 if not portrait else 8+(level/2)*52)
		tab.reparent(page, false)
		tab.position.x = 0 if not portrait else 10+(level%2)*330
		tab.add_theme_font_size_override("font_size",26 if not portrait else 24)
		tab.size = Vector2(408,47) if not portrait else Vector2(320,46)
		tab.toggle_mode = true
		tab.button_group = tabs
		tab.add_theme_stylebox_override("pressed", _button_style(Color(Buttons.TEAL[0])))
		for state in ["pressed", "hover_pressed"]:
			tab.add_theme_color_override("font_"+state+"_color", Color(Buttons.TEAL[3]))
		tab.add_theme_stylebox_override("hover_pressed", tab.get_theme_stylebox("pressed"))
		tab.toggled.connect(func(active: bool) -> void:
			if active:
				chapter_level = level
			for i in range(0 if level==0 else level*4+1, mini(entries.size(),level*4+5)):
				entries[i].visible = active)
		if level == chapter_level:
			tab.button_pressed = true
			tab.grab_focus()
	var back := _menu_button("返回主菜单",425 if not portrait else 686)
	back.reparent(page, false)
	back.position.x = 0 if not portrait else 180
	if portrait: back.size = Vector2(320,58)
	var note := Label.new()
	note.text = "重玩不会覆盖存档。可在任务日志中退出。"
	note.add_theme_font_override("font", FONT)
	note.add_theme_font_size_override("font_size",23 if not portrait else 22)
	note.position = Vector2(456,445) if not portrait else Vector2(14,620)
	if portrait: note.size = Vector2(652,48)
	page.add_child(note)
	back.pressed.connect(func() -> void:
		chapter_level = -1
		chapter_picker = null
		picker.queue_free()
		for child in get_children():
			if child is Button:
				child.show()
		get_children().filter(func(child): return child is Button)[2].grab_focus())
	for child in get_children():
		if child is Button:
			child.hide()
	responsive_popup = page
	_fit_popup(page)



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


func _start_game(checkpoint: ChapterSave.Checkpoint, replay := false, detail := Vector2i.ZERO) -> void:
	Platform.current.game_view(get_window(), 548, 548, false)
	var street := STREET.instantiate()
	street.checkpoint = checkpoint
	street.replaying = replay
	street.replay_detail = detail
	street.show_opening = checkpoint == ChapterSave.Checkpoint.NONE
	get_tree().change_scene_to_node(street)


func _layout_touch_title() -> void:
	if not is_inside_tree(): return
	TouchControls.fit_touch_title(get_window())
	var portrait := get_window().size.y > get_window().size.x
	portrait_title = portrait
	var logo := get_node_or_null("TitleLogo") as Control
	if not logo or title_buttons.is_empty(): return
	var viewport := Vector2(get_window().content_scale_size)
	var footer := get_node("BuildVersion") as Label
	var compact := title_buttons.size() == 4
	var center := viewport.x / 2 if portrait else 385.0
	var width := viewport.x * 0.80 if portrait else 510.0
	var top := 272.0 if compact else 226.0
	if portrait:
		var total := 82 + (title_buttons.size()-1)*92
		top = minf(viewport.y - footer.get_combined_minimum_size().y - 36 - total, viewport.y*0.42)
		logo.size = Vector2(viewport.x-72,165)
		logo.position = Vector2(36,minf(viewport.y*0.13,top-195))
	else:
		logo.size = Vector2(516,144)
		logo.position = Vector2(127,top-162)
	for i in title_buttons.size():
		var button := title_buttons[i]
		var last := i == title_buttons.size()-1
		var x := center
		var y := top
		var w := width
		var h := 82.0 if portrait else 74.0
		if i > 0:
			h = 76.0 if portrait else 64.0
			if portrait:
				y += 98 + (i-1)*92
			elif last:
				y += 168 if compact else 244
			else:
				w = 245
				x += -132.5 if i%2 else 132.5
				y += 90 + floorf((i-1)/2.0)*76
			if last and not compact:
				w *= 0.62
				h = 72 if portrait else 56
		button.add_theme_font_size_override("font_size", 33 if i == 0 else (25 if last and not compact else 29))
		button.size = Vector2(w,h)
		button.position = Vector2(x-w/2,y)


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
		var portrait := get_window().size.y > get_window().size.x
		if portrait != chapter_picker_portrait:
			_show_chapters()
			return
	if is_instance_valid(responsive_popup):
		_fit_popup(responsive_popup)
