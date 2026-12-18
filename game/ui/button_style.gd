extends RefCounted

# Invisible puzzle hotspots keep their artwork and only show a focus outline.
static func apply(button: Button, primary := false, clear := false, padding := 0) -> void:
	var colors := ["#225b59", "#327370", "#174542"] if primary else ["#fff0ce", "#ffe1a2", "#edbe85"]
	var ink := Color("#fff4dd") if primary else Color("#503528")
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
		style.border_color = Color("#ad7953")
		if states[i] == "disabled":
			style.border_color = Color("#aaa49b")
		elif states[i] == "focus":
			style.border_color = Color("#ffc766") if primary or clear else Color("#965a3a")
		style.set_border_width_all(0 if clear and states[i] in ["normal", "disabled"] else 2)
		if padding > 0:
			style.set_content_margin_all(padding)
		button.add_theme_stylebox_override(states[i], style)
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
