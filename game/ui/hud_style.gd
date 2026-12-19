extends RefCounted

const TEAL := Color("#286358")
const INK := Color("#482d1e")
const GOLD := Color("#f4b969")

static func paper(accent := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff4def5")
	style.border_color = Color("#ba8a57")
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.shadow_color = Color("#49271440")
	style.shadow_size = 4
	style.shadow_offset = Vector2(0,3)
	style.set_content_margin_all(10)
	style.content_margin_left = 18 if accent else 12
	style.content_margin_right = 14
	if accent:
		style.border_width_left = 6
		style.border_color = TEAL
	return style
