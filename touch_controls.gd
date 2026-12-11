extends Node2D

signal activated
signal movement_changed(direction: float, running: bool)
signal action_requested(action: StringName)

const FONT := preload("res://assets/town-ui.otf")
const MOVE_AREA := Rect2(14, 560, 400, 138)
const MOVE_HIT_AREA := Rect2(0, 548, 446, 162)
const MOVE_CENTER := Vector2(214, 629)
const ACTION_Y := 629.0
const ACTION_RADIUS := 70.0
const ACTION_HIT_RADIUS := 77.0
const ACTIONS: Array[StringName] = [&"interact", &"swat", &"drop", &"jump"]
const ACTION_LABELS := ["互动", "拨爪", "下跳", "跳跃"]

var movement_finger := -1
var movement_offset := 0.0
var action_fingers: Dictionary[int, int] = {}


func _ready() -> void:
	add_to_group(&"web_touch_input")


static func device_has_touch() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		return JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || matchMedia('(any-pointer: coarse)').matches") == true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not visible and event.pressed:
			activated.emit()
			return
		if not visible:
			return
		if event.pressed and not event.canceled:
			if movement_finger == -1 and MOVE_HIT_AREA.has_point(event.position):
				movement_finger = event.index
				_update_movement(event.position.x)
			else:
				for i in ACTIONS.size():
					if event.position.distance_to(_action_center(i)) <= ACTION_HIT_RADIUS:
						action_fingers[event.index] = i
						action_requested.emit(ACTIONS[i])
						break
		elif event.index == movement_finger:
			movement_finger = -1
			_update_movement(MOVE_CENTER.x)
		else:
			action_fingers.erase(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == movement_finger:
		_update_movement(event.position.x)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		reset_input()


func reset_input() -> void:
	movement_finger = -1
	action_fingers.clear()
	_update_movement(MOVE_CENTER.x)


func _update_movement(x: float) -> void:
	movement_offset = clampf((x - MOVE_CENTER.x) / 151.0, -1.0, 1.0)
	var direction := signf(movement_offset) if absf(movement_offset) > 0.13 else 0.0
	movement_changed.emit(direction, absf(movement_offset) > 0.70)
	queue_redraw()


func _action_center(index: int) -> Vector2:
	return Vector2(704 + index * 163, ACTION_Y)


func _draw() -> void:
	draw_rect(Rect2(0, 548, 1280, 162), Color("#352820"))
	draw_line(Vector2(0, 548), Vector2(1280, 548), Color("#b99b78"), 2.0)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color("#594332")
	rail.set_corner_radius_all(69)
	rail.border_color = Color("#b99b78")
	rail.set_border_width_all(2)
	draw_style_box(rail, MOVE_AREA)
	draw_circle(MOVE_CENTER + Vector2(movement_offset * 128, 0), 53, Color("#a97d55"), true, -1, true)
	_draw_caption(Vector2(65, ACTION_Y), "←")
	_draw_caption(Vector2(363, ACTION_Y), "→")
	_draw_caption(Vector2(507, ACTION_Y), "推到底奔跑")
	for i in ACTIONS.size():
		var center := _action_center(i)
		var fill := Color("#a97d55") if i in action_fingers.values() else Color("#594332")
		draw_circle(center, ACTION_RADIUS, fill, true, -1, true)
		draw_arc(center, ACTION_RADIUS, 0, TAU, 64, Color("#b99b78"), 2, true)
		_draw_caption(center, ACTION_LABELS[i])


func _draw_caption(center: Vector2, caption: String) -> void:
	var width := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	draw_string(FONT, center + Vector2(-width / 2, 11), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#fff4dd"))
