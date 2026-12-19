extends RefCounted

# Normal, hover, pressed, text and edge.
const PAPER := ["#fff0d0", "#fff8e6", "#ebc997", "#583821", "#b58456"]
const HONEY := ["#efb467", "#ffca80", "#df974b", "#50301b", "#99582f"]
const TEAL := ["#397568", "#417f72", "#285c53", "#fff8e6", "#23564c"]
const CLAY := ["#a9533d", "#b45a42", "#883e30", "#fff8e6", "#793523"]


static func apply(button: Button, primary := false, clear := false, padding := 0) -> void:
	paint(button, HONEY if primary else PAPER, clear, padding)


static func paint(button: Button, palette: Array, clear := false, padding := 0) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["", "hover_", "pressed_", "hover_pressed_", "focus_"]:
		button.add_theme_color_override("font_"+state+"color", Color(palette[3]))
	button.add_theme_color_override("font_disabled_color", Color("#706151"))
	var states := ["normal", "hover", "pressed", "disabled", "focus"]
	var fills := [palette[0], palette[1], palette[2], "#ded3c0", "#00000000"]
	for i in states.size():
		var style := StyleBoxFlat.new()
		style.bg_color = Color(fills[i])
		style.draw_center = not clear and states[i] != "focus"
		style.set_corner_radius_all(16)
		style.border_color = Color(palette[4])
		if states[i] == "disabled":
			style.border_color = Color("#b6a38a")
		elif states[i] == "focus":
			style.border_color = Color("#ffc766" if clear else "#703e28")
			style.set_expand_margin_all(3)
		elif clear:
			style.border_color = Color("#eac58a")
		style.set_border_width_all(0 if clear and states[i] in ["normal", "disabled"] else 2)
		if not clear and states[i] in ["normal", "hover"]:
			style.shadow_color = Color("#60351c55")
			style.shadow_offset = Vector2(0, 3)
			style.shadow_size = 3
		if padding > 0:
			style.set_content_margin_all(padding)
		if not clear and states[i] == "pressed":
			# Shift the face and the caption without changing layout or hit bounds.
			style.expand_margin_top = -2
			style.expand_margin_bottom = 2
			style.content_margin_top = maxi(2,padding)+2
			style.content_margin_bottom = maxi(2,padding)-2
		button.add_theme_stylebox_override(states[i], style)
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
