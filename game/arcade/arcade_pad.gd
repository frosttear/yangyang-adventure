extends Node2D

# Direction indices match the four existing arrow buttons.
signal step(direction: int)
signal alternate

const FONT := preload("res://assets/ui/town-ui.otf")
const PAPER := Color("#fff1cf")
const MIN_SWIPE := 32.0
const FREE := -2
var finger := FREE
var origin := Vector2.ZERO
var direction := -1
var caption := ""
var action := Button.new()
var strip_scale := 1.0

func _ready() -> void:
	add_to_group("touch_pads")
	z_index = 100
	add_child(action)
	action.add_theme_font_override("font",FONT)
	action.add_theme_font_size_override("font_size",30)
	preload("res://game/ui/button_style.gd").apply(action,true)
	action.pressed.connect(alternate.emit)
	hide()

func setup(height: int, hint: String, label: String) -> void:
	reset_input()
	strip_scale = height/162.0
	caption = hint
	action.text = label
	action.position = Vector2(954,548+24*strip_scale)
	action.size = Vector2(236,114*strip_scale)
	show()

func reset_input() -> void:
	finger = FREE
	direction = -1
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		reset_input()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.device==InputEvent.DEVICE_ID_EMULATION: return
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	if not touch and not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	var id: int = event.index if touch else -1
	var p := make_canvas_position_local(event.position)
	var button := event is InputEventMouseButton or event is InputEventScreenTouch
	if button and event.pressed and not event.canceled:
		if finger!=FREE or not Rect2(0,548,900,162*strip_scale).has_point(p): return
		finger = id
		origin = p
	if id!=finger: return
	get_viewport().set_input_as_handled()
	direction = _direction(p-origin)
	if button and (not event.pressed or event.canceled):
		var choice := direction
		reset_input()
		if not event.canceled and choice>=0: step.emit(choice)
	else:
		queue_redraw()

# Only commit on release. Sliding back to the origin cancels the move.
func _direction(delta: Vector2) -> int:
	var d := delta.abs()
	if maxf(d.x,d.y)<MIN_SWIPE: return -1
	if d.x>d.y*1.35: return 0 if delta.x<0 else 3
	if d.y>d.x*1.35: return 1 if delta.y<0 else 2
	return -1

func _draw() -> void:
	var height := 162*strip_scale
	draw_rect(Rect2(0,548,1280,height),Color("#37271e"))
	var area := Rect2(26,548+height*0.12,874,height*0.76)
	draw_rect(area,Color("#574034"))
	var y := 548+height/2
	for i in 4:
		var color := Color("#ffbf69") if direction==i else PAPER
		draw_string(FONT,Vector2(54+i*62,y+12),["←","↑","↓","→"][i],HORIZONTAL_ALIGNMENT_CENTER,58,38 if direction==i else 30,color)
	draw_string(FONT,Vector2(309,y+10),caption,HORIZONTAL_ALIGNMENT_CENTER,578,28,PAPER)
