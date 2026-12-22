extends Node2D

# Direction indices match the four existing arrow buttons.
signal step(direction: int)
signal alternate

const FONT := preload("res://assets/ui/town-ui.otf")
const PAPER := Color("#fff1cf")
const ORIGIN := Vector2(190,81)
const FREE := -2
var finger := FREE
var center := ORIGIN
var offset := Vector2.ZERO
var direction := -1
var repeat_delay := 0.0
var repeating := false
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

func setup(height: int, hint: String, label: String, repeat: bool) -> void:
	reset_input()
	strip_scale = height/162.0
	caption = hint
	repeating = repeat
	action.text = label
	action.position = Vector2(954,548+24*strip_scale)
	action.size = Vector2(236,114*strip_scale)
	show()

func reset_input() -> void:
	finger = FREE
	center = ORIGIN
	offset = Vector2.ZERO
	direction = -1
	repeat_delay = 0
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
		if p.y<548 or finger!=FREE or p.x>640: return
		finger = id
		var local := (p-Vector2(0,548))/strip_scale
		center = ORIGIN if local.distance_to(ORIGIN)<=72 else local
	if id!=finger: return
	get_viewport().set_input_as_handled()
	if button and (not event.pressed or event.canceled):
		reset_input()
		return
	offset = (((p-Vector2(0,548))/strip_scale-center)/62.0).limit_length()
	queue_redraw()
	var next := -1
	if offset.length()>=0.4:
		if absf(offset.x)>absf(offset.y): next = 0 if offset.x<0 else 3
		else: next = 1 if offset.y<0 else 2
	if next==direction: return
	direction = next
	repeat_delay = 0.39
	if direction>=0: step.emit(direction)

func _process(delta: float) -> void:
	if finger==FREE or not is_visible_in_tree(): return
	if repeating and direction>=0:
		repeat_delay -= delta
		if repeat_delay<=0:
			repeat_delay = 0.17
			step.emit(direction)

func _draw() -> void:
	draw_rect(Rect2(0,548,1280,162*strip_scale),Color("#37271e"))
	draw_string(FONT,Vector2(340,548+81*strip_scale+10),caption,HORIZONTAL_ALIGNMENT_CENTER,580,28,PAPER)
	draw_set_transform(Vector2(0,548),0,Vector2.ONE*strip_scale)
	var base := Vector2(clampf(center.x,76,640/strip_scale-76),81)
	draw_circle(base,72,Color("#644730"))
	draw_circle(base,72,PAPER,false,2,true)
	for i in 4:
		var pos: Vector2 = base+[Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT][i]*52
		draw_string(FONT,pos+Vector2(-17,8),["←","↑","↓","→"][i],HORIZONTAL_ALIGNMENT_CENTER,34,22,PAPER)
	draw_circle(base+offset*40,28,Color("#eeb473"))
