extends Node2D

signal activated
signal movement_changed(direction: float, running: bool)
signal action_requested(action: StringName)

const FONT := preload("res://assets/town-ui.otf")
const SCENE_HEIGHT := 548
const STRIP_HEIGHT := 162
const COMPACT_STRIP := 104
const MOVE_HIT_AREA := Rect2(45, -160, 280, 133)
const MOVE_CENTER := Vector2(181, -90)
const MOVE_RADIUS := 63.0
const DEAD_ZONE := 0.14
const ACTION_Y := -89.0
const ACTION_RADIUS := 62.0
const ACTION_HIT_RADIUS := 68.0
const ACTIONS: Array[StringName] = [&"journal", &"speed", &"context", &"jump"]

var journal_available := true
var movement_finger := -1
var movement_offset := Vector2.ZERO
var running := false
var action_fingers: Dictionary[int, int] = {}


static func device_has_touch() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		return JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || matchMedia('(any-pointer: coarse)').matches") == true
	return false


func _ready() -> void:
	get_window().size_changed.connect(_resize, CONNECT_DEFERRED)


func _resize() -> void:
	reset_input()
	if is_visible_in_tree() and get_window().get_meta("touch_walking", false):
		fit_game(get_window(), true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not visible and event.pressed:
			activated.emit()
			return
		if not visible:
			return
		if event.pressed and not event.canceled:
			if movement_finger == -1 and MOVE_HIT_AREA.has_point(_control_point(event.position)):
				movement_finger = event.index
				_update_movement(_control_point(event.position))
			else:
				for i in ACTIONS.size():
					if (i != 0 or journal_available) and _control_point(event.position).distance_to(_action_center(i)) <= ACTION_HIT_RADIUS:
						action_fingers[event.index] = i
						_press_action(ACTIONS[i])
						break
		elif event.index == movement_finger:
			movement_finger = -1
			_update_movement(MOVE_CENTER)
		else:
			action_fingers.erase(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == movement_finger:
		_update_movement(_control_point(event.position))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		reset_input()


func reset_input() -> void:
	movement_finger = -1
	action_fingers.clear()
	_update_movement(MOVE_CENTER)


func _update_movement(point: Vector2) -> void:
	movement_offset = ((point - MOVE_CENTER) / MOVE_RADIUS).limit_length()
	_emit_movement()
	queue_redraw()


func _emit_movement() -> void:
	var x := movement_offset.x
	var strength := maxf(absf(x) - DEAD_ZONE, 0.0) / (1.0 - DEAD_ZONE)
	movement_changed.emit(signf(x) * strength, running)


func _press_action(action: StringName) -> void:
	if action == &"speed":
		running = not running
		_emit_movement()
	elif action == &"jump" and movement_offset.y >= 0.48 and absf(movement_offset.x) <= 0.62:
		action_requested.emit(&"drop")
	else:
		action_requested.emit(action)


func _action_center(index: int) -> Vector2:
	return Vector2((652 + index * 164) / _control_scale(), ACTION_Y)


func _control_scale() -> float:
	return 0.65 if get_window().size.aspect() > 1.0 and OS.has_feature("web") else 1.0


func _strip_bottom() -> float:
	return SCENE_HEIGHT + (COMPACT_STRIP if _control_scale() < 1.0 else STRIP_HEIGHT)


# Keep the playfield and the controls in disjoint rectangles even on short screens.
static func fit_game(window: Window, walking: bool) -> void:
	window.set_meta("touch_walking", walking)
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE if OS.has_feature("web") else Window.CONTENT_SCALE_ASPECT_KEEP
	var strip := COMPACT_STRIP if OS.has_feature("web") and window.size.aspect() > 1.0 else STRIP_HEIGHT
	var visible_height := SCENE_HEIGHT + (strip if walking else 0)
	# Web keeps a fixed backing viewport. Crop the unused control strip for illustrations.
	window.content_scale_size = Vector2i(1280, SCENE_HEIGHT + STRIP_HEIGHT if OS.has_feature("web") else visible_height)
	_sync_web_aspect(window, visible_height, walking)


static func fit_touch_title(window: Window) -> void:
	var size := window.size
	var landscape := size.x > size.y and size.y > 0
	var height := maxi(548, roundi(1280.0 * size.y / maxi(size.x, 1))) if landscape else 720
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE if landscape or OS.has_feature("web") else Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_size = Vector2i(1280, height)
	_sync_web_aspect(window, height)


static func _sync_web_aspect(window: Window, visible_height: int, walking := false) -> void:
	if OS.has_feature("web"):
		var canvas = JavaScriptBridge.get_interface("document").getElementById("canvas")
		# Keep the backing buffer stable while the control strip appears or hides.
		canvas.fitScene(1280.0 / visible_height, float(window.content_scale_size.y) / visible_height, walking)


func _control_point(point: Vector2) -> Vector2:
	return (point - Vector2(0, _strip_bottom())) / _control_scale()


func _draw() -> void:
	var height := _strip_bottom()
	var strip_height := maxf(0.0, height - SCENE_HEIGHT)
	if strip_height > 0.0:
		draw_rect(Rect2(0, SCENE_HEIGHT, 1280, strip_height), Color("#352820"))
		draw_line(Vector2(0, SCENE_HEIGHT), Vector2(1280, SCENE_HEIGHT), Color("#b99b78"), 2.0)
	draw_set_transform(Vector2(0, height), 0, Vector2.ONE * _control_scale())
	draw_circle(MOVE_CENTER, 67, Color("#594332dd"), true, -1, true)
	draw_arc(MOVE_CENTER, 67, 0, TAU, 64, Color("#b99b78"), 2, true)
	_draw_caption(MOVE_CENTER + Vector2(-48, 0), "←", 19)
	_draw_caption(MOVE_CENTER + Vector2(48, 0), "→", 19)
	_draw_caption(MOVE_CENTER + Vector2(0, 48), "↓", 19)
	draw_circle(MOVE_CENTER + movement_offset * 43, 25, Color("#a97d55"), true, -1, true)
	_draw_caption(Vector2(280 / _control_scale(), ACTION_Y), "↓ ＋ 跳跃  下跳", 22)
	var labels := ["日志", "奔跑" if running else "走路", "行动", "跳跃"]
	for i in ACTIONS.size():
		if i == 0 and not journal_available:
			continue
		var center := _action_center(i)
		var active := i in action_fingers.values() or (ACTIONS[i] == &"speed" and running)
		var fill := Color("#a97d55") if active else Color("#594332dd")
		draw_circle(center, ACTION_RADIUS, fill, true, -1, true)
		draw_arc(center, ACTION_RADIUS, 0, TAU, 64, Color("#b99b78"), 2, true)
		_draw_caption(center, labels[i])


func _draw_caption(center: Vector2, caption: String, size := 32) -> void:
	var width := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(FONT, center + Vector2(-width / 2, size * 0.32), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#fff4dd"))
