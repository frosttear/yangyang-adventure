extends Control

const FONT := preload("res://assets/ui/title-logo.ttf")
const TITLE := "羊羊大冒险"
const INK := Color("#522e45")
const CREAM := Color("#fff0cb")
const COLORS := [Color("#ffd77b"), Color("#ffba72"), Color("#ff9a85"), Color("#a9e5d0"), Color("#c8e9a0")]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var unit := minf(size.x / 7.35, size.y / 1.63)
	if unit < 1.0:
		return
	var font_size := roundi(unit)
	var center := size * 0.5
	var advance := unit * 0.94
	for i in range(TITLE.length()):
		var column := float(i) - 2.0
		var glyph := TITLE.substr(i, 1)
		var x := column * advance
		var y := (column * column * 0.065 - 0.10) * unit
		draw_set_transform(center + Vector2(x, y), column * 0.095)
		var glyph_width := FONT.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at := Vector2(-glyph_width * 0.5, (FONT.get_ascent(font_size) - FONT.get_descent(font_size)) * 0.5)
		if i == 0:
			draw_ear(Vector2(-0.25, -0.33) * unit, -1.0, unit)
			draw_ear(Vector2(0.23, -0.33) * unit, 1.0, unit)
		draw_string_outline(FONT, at + Vector2(0, unit * 0.065), glyph,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(1, roundi(unit * 0.19)), Color("#39233cbb"))
		draw_string_outline(FONT, at, glyph,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(1, roundi(unit * 0.15)), CREAM)
		draw_string_outline(FONT, at, glyph,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, maxi(1, roundi(unit * 0.078)), INK)
		draw_string(FONT, at, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COLORS[i])
	draw_set_transform(center + Vector2(-2.87, 0.26) * unit, -0.38)
	draw_paw(unit * 0.86)
	draw_set_transform(center + Vector2(2.91, 0.02) * unit, 0.42)
	draw_paw(unit)


func draw_ear(base: Vector2, side: float, unit: float) -> void:
	var tip := base + Vector2(side * 0.14, -0.32) * unit
	var heel := base + Vector2(side * 0.17, 0.09) * unit
	var inner := base + Vector2(-side * 0.18, 0.05) * unit
	var points := PackedVector2Array([heel, tip, inner])
	draw_colored_polygon(points, CREAM)
	draw_polyline(PackedVector2Array([heel, tip, inner]), INK, unit * 0.037, true)
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(side * 0.10, 0.012) * unit,
		base + Vector2(side * 0.105, -0.235) * unit,
		base + Vector2(-side * 0.083, 0.008) * unit,
	]), Color("#ed9da0"))


func draw_paw(unit: float) -> void:
	paw_dot(Vector2(0, 0.07) * unit, unit * 0.133)
	for i in range(4):
		var u := float(i) - 1.5
		paw_dot(Vector2(u * 0.094, -0.145 + absf(u) * 0.047) * unit, unit * 0.057)


func paw_dot(at: Vector2, radius: float) -> void:
	draw_circle(at, radius + radius * 0.20, CREAM, true, -1.0, true)
	draw_circle(at, radius, Color("#d58584"), true, -1.0, true)
