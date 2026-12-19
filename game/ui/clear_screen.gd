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

static func stamp(parent: Control, title: String, at := Vector2(26,22)) -> void:
	var label := caption(parent, title, at, 29)
	var plaque := StyleBoxFlat.new()
	plaque.bg_color = Color("#184d47f5")
	plaque.border_color = Color("#edbd77")
	plaque.border_width_left = 5
	plaque.set_corner_radius_all(3)
	plaque.content_margin_left = 19
	plaque.content_margin_right = 19
	plaque.content_margin_top = 7
	plaque.content_margin_bottom = 9
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_stylebox_override("normal", plaque)

static func primary(button: Button) -> void:
	preload("res://game/ui/button_style.gd").apply(button, true)
	button.add_theme_font_size_override("font_size", 26)
	button.custom_minimum_size = Vector2(215, 62)

static func spoken(parent: Control, images: Dictionary, who: String, text: String, at: Vector2, pt: int) -> void:
	const Faces := preload("res://game/ui/dialogue_faces.gd")
	var label := caption(parent,text,at,pt)
	var portrait := Faces.face(who,images)
	if not portrait.is_empty():
		label.draw.connect(Faces.badge.bind(label,portrait,Vector2(-pt,pt*0.7),pt*1.6))
