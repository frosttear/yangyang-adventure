extends RefCounted

const FONT := preload("res://assets/ui/town-ui.otf")
const CREAM := Color("#fff2cb")
const INK := Color("#42251e")

static func caption(parent: Control, text: String, at: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = at
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CREAM)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 8)
	parent.add_child(label)
	return label

static func stamp(parent: Control, title: String) -> void:
	var label := caption(parent, title, Vector2(26, 22), 29)
	var plaque := StyleBoxFlat.new()
	plaque.bg_color = Color("#184d47f5")
	plaque.border_color = Color("#edbd77")
	plaque.set_border_width_all(2)
	plaque.set_corner_radius_all(14)
	plaque.content_margin_left = 19
	plaque.content_margin_right = 19
	plaque.content_margin_top = 7
	plaque.content_margin_bottom = 9
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_stylebox_override("normal", plaque)

static func primary(button: Button) -> void:
	for state in ["normal", "hover", "focus", "pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#ffde91") if state != "normal" else CREAM
		style.border_color = Color("#bf7935")
		style.set_border_width_all(3)
		style.set_corner_radius_all(16)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override("font_" + state + "_color", INK)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_font_size_override("font_size", 26)
	button.custom_minimum_size = Vector2(215, 62)

static func spoken(parent: Control, images: Dictionary, who: String, text: String, at: Vector2, pt: int) -> void:
	const Faces := preload("res://game/ui/dialogue_faces.gd")
	var label := caption(parent,text,at,pt)
	var portrait := Faces.face(who,images)
	if not portrait.is_empty():
		label.draw.connect(Faces.badge.bind(label,portrait,Vector2(-pt,pt*0.7),pt*1.6))
