extends Control

const Logo := preload("res://title_logo.gd")
const ChapterSave := preload("res://chapter_save.gd")
const TouchControls := preload("res://touch_controls.gd")
const FONT := preload("res://assets/town-ui.otf")
const STREET := preload("res://town.tscn")


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280, 720)
	if TouchControls.device_has_touch():
		_layout_touch_title()
		get_window().size_changed.connect(_layout_touch_title, CONNECT_DEFERRED)
	var art := TextureRect.new()
	art.texture = preload("res://assets/title.webp")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var logo := Logo.new()
	logo.position = Vector2(127, 121)
	logo.size = Vector2(516, 144)
	add_child(logo)

	var checkpoint := ChapterSave.load_checkpoint()
	var start := _menu_button("新的开始", 291)
	start.pressed.connect(_start_game.bind(ChapterSave.Checkpoint.NONE))
	var resume := _menu_button("加载存档", 382)
	resume.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	resume.pressed.connect(_start_game.bind(checkpoint))
	var replay := _menu_button("章节重玩", 291)
	replay.position.x = 396
	replay.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	replay.pressed.connect(_show_chapters)
	var arcade := _menu_button("小游戏合集", 382)
	arcade.position.x = 396
	arcade.pressed.connect(_show_arcade)
	if resume.disabled:
		start.grab_focus()
	else:
		resume.grab_focus()


func _show_arcade() -> void:
	var arcade := preload("res://arcade.gd").new()
	get_tree().change_scene_to_node(arcade)


func _show_chapters() -> void:
	var picker := ColorRect.new()
	picker.color = Color("#291e17ee")
	add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := Control.new()
	picker.add_child(page)
	page.set_anchors_preset(Control.PRESET_CENTER)
	page.offset_left = -538
	page.offset_top = -255
	page.offset_right = 538
	page.offset_bottom = 255
	var chapters := ChapterSave.replay_chapters()
	var names := ["第一关　石板集市", "第二关　照片外的朋友", "第三关　寄给明年的我", "第四关　门外的第五只爪", "第五关　潮汐窗", "第六关　积木花园", "第七关　雨夜里的脚步声"]
	var tabs := ButtonGroup.new()
	var entries: Array[Button] = []
	for i in chapters.size():
		var entry := chapters[i]
		var button := _menu_button(entry.title, 12 + (i if i<=4 else (i-1)%4)*83)
		button.reparent(page, false)
		button.position.x = 456
		button.size = Vector2(620, 70)
		button.add_theme_font_size_override("font_size", 26)
		button.pressed.connect(_start_game.bind(entry.checkpoint, true, entry.detail))
		button.hide()
		entries.append(button)
	var latest := maxi(0, chapters.size()-2)/4
	for level in latest+1:
		var tab := _menu_button(names[level], 10 + level*58)
		tab.reparent(page, false)
		tab.position.x = 0
		tab.size = Vector2(408,53)
		tab.add_theme_font_size_override("font_size", 26)
		tab.toggle_mode = true
		tab.button_group = tabs
		tab.add_theme_stylebox_override("pressed", _button_style(Color("#ffbf69")))
		tab.toggled.connect(func(active: bool) -> void:
			for i in range(0 if level==0 else level*4+1, mini(entries.size(),level*4+5)):
				entries[i].visible = active)
		if level == latest:
			tab.button_pressed = true
			tab.grab_focus()
	var back := _menu_button("返回主菜单", 425)
	back.reparent(page, false)
	back.position.x = 0
	var note := Label.new()
	note.text = "重玩不会覆盖存档。可在任务日志中退出。"
	note.add_theme_font_override("font", FONT)
	note.add_theme_font_size_override("font_size", 23)
	note.position = Vector2(456,445)
	page.add_child(note)
	back.pressed.connect(func() -> void:
		picker.queue_free()
		for child in get_children():
			if child is Button:
				child.show()
		get_children().filter(func(child): return child is Button)[2].grab_focus())
	for child in get_children():
		if child is Button:
			child.hide()



func _menu_button(label: String, y: float) -> Button:
	var start := Button.new()
	start.text = label
	start.position = Vector2(119, y)
	start.size = Vector2(255, 76)
	start.add_theme_font_override("font", FONT)
	start.add_theme_font_size_override("font_size", 31)
	start.add_theme_color_override("font_color", Color("#573225"))
	start.add_theme_color_override("font_hover_color", Color("#573225"))
	start.add_theme_color_override("font_pressed_color", Color("#573225"))
	start.add_theme_color_override("font_focus_color", Color("#573225"))
	start.add_theme_color_override("font_disabled_color", Color("#625e59"))
	start.add_theme_stylebox_override("normal", _button_style(Color("#fff0ce")))
	start.add_theme_stylebox_override("hover", _button_style(Color("#ffe1a2")))
	start.add_theme_stylebox_override("pressed", _button_style(Color("#edbe85")))
	var disabled := _button_style(Color("#dedbd6"))
	disabled.border_color = Color("#aaa49b")
	start.add_theme_stylebox_override("disabled", disabled)
	var focus := _button_style(Color("#ffffff00"))
	focus.draw_center = false
	focus.border_color = Color("#965a3a")
	start.add_theme_stylebox_override("focus", focus)
	add_child(start)
	return start


func _start_game(checkpoint: ChapterSave.Checkpoint, replay := false, detail := Vector2i.ZERO) -> void:
	get_window().content_scale_size = Vector2i(1280, 548)
	var street := STREET.instantiate()
	street.checkpoint = checkpoint
	street.replaying = replay
	street.replay_detail = detail
	street.show_opening = checkpoint == ChapterSave.Checkpoint.NONE
	get_tree().change_scene_to_node(street)


func _layout_touch_title() -> void:
	TouchControls.fit_touch_title(get_window())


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
