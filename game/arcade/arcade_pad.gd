extends Node2D

signal committed(start: Vector2, index: int, tap: bool)
signal preview_changed(index: int)

const FREE := -2
const MIN_SWIPE := 32.0
const JUMP := 118.0
const BOARD := Rect2(30,30,788,488)
var blocker: Control
var finger := FREE
var origin := Vector2.ZERO
var direction := -1
var bridge := false
var moved := false

func _ready() -> void:
	add_to_group("touch_pads")
	z_index = 100
	hide()

func setup(on_bridge: bool) -> void:
	reset_input()
	bridge = on_bridge
	show()

func reset_input() -> void:
	finger = FREE
	moved = false
	_preview(-1)

func _preview(index: int) -> void:
	if direction==index: return
	direction = index
	preview_changed.emit(index)
	queue_redraw()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		reset_input()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.device==InputEvent.DEVICE_ID_EMULATION: return
	if blocker and blocker.is_visible_in_tree():
		reset_input()
		return
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	if not touch and not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	var id: int = event.index if touch else -1
	var p := make_canvas_position_local(event.position)
	var button := event is InputEventMouseButton or event is InputEventScreenTouch
	if button and event.pressed and not event.canceled:
		if finger!=FREE or not BOARD.has_point(p): return
		finger = id
		origin = p
	if id!=finger: return
	get_viewport().set_input_as_handled()
	var delta := p-origin
	moved = moved or delta.length()>16
	var index := _direction(delta)
	if button and (not event.pressed or event.canceled):
		var tap := not moved
		reset_input()
		if not event.canceled and (tap or index>=0): committed.emit(origin,index,tap)
	else:
		_preview(index)

func _direction(delta: Vector2) -> int:
	var d := delta.abs()
	if maxf(d.x,d.y)<MIN_SWIPE: return -1
	if d.x>d.y*1.35:
		if bridge and d.x<JUMP: return 1 if delta.x<0 else 2
		return 0 if delta.x<0 else 3
	if not bridge and d.y>d.x*1.35: return 1 if delta.y<0 else 2
	return -1

func _draw() -> void:
	if direction<0: return
	var axis: Vector2 = [Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT][direction]
	if bridge: axis = Vector2.LEFT if direction<2 else Vector2.RIGHT
	var center := (origin-Vector2(0,74)).clamp(Vector2(100,70),Vector2(747,475))
	draw_circle(center,36,Color("#133e40ef"))
	var tip := center+axis*21
	var tail := tip-axis*17
	var side := axis.orthogonal()*15
	draw_line(center-axis*21,tip,Color.WHITE,5,true)
	draw_polyline(PackedVector2Array([tail+side,tip,tail-side]),Color.WHITE,5,true)
	if bridge:
		var x := center.x+38 if center.x<680 else center.x-100
		draw_circle(Vector2(x+30,center.y),29,Color("#133e40ef"))
		draw_string(preload("res://assets/ui/town-ui.otf"),Vector2(x,center.y+10),"跳" if direction in [0,3] else "走",HORIZONTAL_ALIGNMENT_CENTER,60,27,Color.GOLD)
