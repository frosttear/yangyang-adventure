extends RefCounted

# Invisible puzzle hotspots keep their artwork and only show a focus outline.
static func apply(button: Button, primary := false, clear := false, padding := 0) -> void:
	var colors := ["#225b59", "#327370", "#174542"] if primary else ["#385572", "#496b8c", "#263f59"]
	var ink := Color("#fff4dd")
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_color_override("font_color", ink)
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_color_override("font_"+state+"_color", ink)
	button.add_theme_color_override("font_disabled_color", Color("#625e59"))
	var states := ["normal", "hover", "pressed", "disabled", "focus"]
	colors.append_array(["#dedbd6", "#00000000"])
	for i in states.size():
		var style := StyleBoxFlat.new()
		style.bg_color = Color(colors[i])
		style.draw_center = not clear and states[i] != "focus"
		style.set_corner_radius_all(12)
		style.border_color = Color("#eac58a")
		if states[i] == "disabled":
			style.border_color = Color("#aaa49b")
		elif states[i] == "focus":
			style.border_color = Color("#ffc766")
		style.set_border_width_all(0 if clear and states[i] in ["normal", "disabled"] else 2)
		if not clear and states[i] in ["normal", "hover"]:
			style.shadow_color = Color("#271e19a0")
			style.shadow_offset = Vector2(0, 3)
			style.shadow_size = 1
		if padding > 0:
			style.set_content_margin_all(padding)
		button.add_theme_stylebox_override(states[i], style)
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
