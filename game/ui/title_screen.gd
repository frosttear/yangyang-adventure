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
var chapter_scroll: ScrollContainer
var replay_button: Button
var replay_entries: Array[Dictionary] = []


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
	var resume: Button
	if checkpoint != ChapterSave.Checkpoint.NONE:
		resume = _menu_button("继续游戏")
		resume.pressed.connect(_start_game.bind(checkpoint))
		title_buttons.append(resume)
	var start := _menu_button("新的开始")
	if resume:
		start.pressed.connect(_confirm_start.bind(resume))
	else:
		start.pressed.connect(_start_game.bind(ChapterSave.Checkpoint.NONE))
	replay_button = _menu_button("章节重玩")
	replay_button.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	replay_button.pressed.connect(_show_chapters)
	var arcade := _menu_button("小游戏合集")
	arcade.pressed.connect(_show_arcade)
	var memories := preload("res://game/core/memories.gd").sync()
	var gallery := _menu_button("场景回顾")
	var manage := _menu_button("存档管理")
	manage.pressed.connect(func(): preload("res://game/ui/save_manager.gd").new().open(self,manage))
	gallery.pressed.connect(_show_gallery.bind(gallery,memories))
	title_buttons.append_array([start,replay_button,arcade,gallery,manage])
	title_buttons[0].grab_focus()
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
	if is_instance_valid(chapter_picker) and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_picker_back()
	elif cancel_start and event.is_action_pressed("ui_cancel"):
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


const LEVEL_NAMES := ["第一关　石板集市", "第二关　照片外的朋友", "第三关　寄给明年的我", "第四关　门外的第五只爪",
	"第五关　潮汐窗", "第六关　积木花园", "第七关　雨夜里的脚步声", "第八关　初雪，轮到我躲了"]


func _show_chapters() -> void:
	replay_entries = ChapterSave.replay_chapters()
	if replay_entries.is_empty(): return
	for button in title_buttons:
		button.hide()
	chapter_picker = ColorRect.new()
	chapter_picker.color = Color("#291e17ef")
	add_child(chapter_picker)
	chapter_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_render_picker()


func _picker_back() -> void:
	chapter_picker.queue_free()
	chapter_picker = null
	responsive_popup = null
	replay_entries.clear()
	for button in title_buttons:
		button.show()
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

	var scroll := ScrollContainer.new()
	chapter_scroll = scroll
	page.add_child(scroll)
	scroll.position.y = top
	scroll.size = Vector2(width,height-top-62)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.scroll_deadzone = 10
	var list := Control.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(list)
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
		var code := "序章" if i == 0 else "%d-%d" % [level+1,slot+1]
		var title := String(entry.title).get_slice(" · ",1)
		var button := _menu_button(title)
		button.reparent(list,false)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.set_meta("chapter",i)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size",30 if portrait else 26)
		button.position = Vector2(10+(slot%columns)*(w+26),y)
		button.size = Vector2(2*w+26 if i == 0 and columns == 2 else w,stride-16)
		for state in ["normal","hover","pressed"]:
			button.get_theme_stylebox(state).content_margin_left = 116
		var number := _picker_label(button,code,Rect2(16,0,80,button.size.y),27,Color("#286557"))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_start_game.bind(entry.checkpoint,true,entry.detail))
		if i == index:
			target = button
		if i == 0 or slot%columns == columns-1 or i == replay_entries.size()-1:
			y += stride
	list.custom_minimum_size = Vector2(width-30,y)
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
	var center := viewport.x / 2 if portrait else 385.0
	var width := viewport.x * 0.80 if portrait else 510.0
	var top := 226.0 if title_buttons.size() == 6 else 264.0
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
			else:
				w = 245
				if not last or i%2 == 0:
					x += -132.5 if i%2 else 132.5
				y += 90 + floorf((i-1)/2.0)*76
		button.add_theme_font_size_override("font_size", 33 if i == 0 else 29)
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
		if responsive_popup.size.y != get_window().content_scale_size.y-40 or (responsive_popup.size.x == 660) != portrait_title:
			_render_picker()
		return
	if is_instance_valid(responsive_popup):
		_fit_popup(responsive_popup)
