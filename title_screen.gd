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
	logo.position = Vector2(36, 121)
	logo.size = Vector2(516, 144)
	add_child(logo)

	var checkpoint := ChapterSave.load_checkpoint()
	var start := _menu_button("新的开始", 291)
	start.pressed.connect(_start_game.bind(ChapterSave.Checkpoint.NONE))
	var resume := _menu_button("加载存档", 382)
	resume.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	resume.pressed.connect(_start_game.bind(checkpoint))
	var replay := _menu_button("章节重玩", 466)
	replay.disabled = checkpoint == ChapterSave.Checkpoint.NONE
	replay.pressed.connect(_show_chapters)
	if resume.disabled:
		start.grab_focus()
	else:
		resume.grab_focus()


func _show_chapters() -> void:
	var picker := Control.new()
	add_child(picker)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#2c211a")
	picker.add_child(backdrop)
	backdrop.size = Vector2(1280, 720)
	var chapters := ChapterSave.replay_chapters()
	var first: Button
	for i in chapters.size():
		var entry := chapters[i]
		var button := _menu_button(entry.title, 34 + (i / 3) * 80)
		button.reparent(picker, false)
		button.position.x = 53 + (i % 3) * 397
		button.size = Vector2(380, 68)
		button.add_theme_font_size_override("font_size", 25)
		button.pressed.connect(_start_game.bind(entry.checkpoint, true, entry.detail))
		if i == 0:
			first = button
	var back := _menu_button("返回主菜单", 447)
	back.reparent(picker, false)
	if chapters.size()>15: back.position.x = 908
	back.pressed.connect(func() -> void:
		picker.queue_free()
		for child in get_children():
			if child is Button:
				child.show()
		get_children().filter(func(child): return child is Button).back().grab_focus())
	for child in get_children():
		if child is Button:
			child.hide()
	if first:
		first.grab_focus()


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
