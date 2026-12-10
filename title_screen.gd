extends Control

const Logo := preload("res://title_logo.gd")
const FONT := preload("res://assets/town-ui.otf")
const STREET := "res://town.tscn"


func _ready() -> void:
	get_window().content_scale_size = Vector2i(1280, 720)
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

	var start := Button.new()
	start.text = "开始游戏"
	start.position = Vector2(119, 291)
	start.size = Vector2(255, 76)
	start.add_theme_font_override("font", FONT)
	start.add_theme_font_size_override("font_size", 31)
	start.add_theme_color_override("font_color", Color("#573225"))
	start.add_theme_color_override("font_hover_color", Color("#573225"))
	start.add_theme_color_override("font_pressed_color", Color("#573225"))
	start.add_theme_color_override("font_focus_color", Color("#573225"))
	start.add_theme_stylebox_override("normal", _button_style(Color("#fff0ce")))
	start.add_theme_stylebox_override("hover", _button_style(Color("#ffe1a2")))
	start.add_theme_stylebox_override("pressed", _button_style(Color("#edbe85")))
	var focus := _button_style(Color("#ffffff00"))
	focus.draw_center = false
	focus.border_color = Color("#965a3a")
	start.add_theme_stylebox_override("focus", focus)
	start.pressed.connect(_start_game)
	add_child(start)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_start_game()


func _start_game() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.yangyangTryLandscape?.()")
	get_window().content_scale_size = Vector2i(1280, 548)
	get_tree().change_scene_to_file(STREET)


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
