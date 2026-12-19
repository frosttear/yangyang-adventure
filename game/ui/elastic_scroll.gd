extends ScrollContainer

# Keep the native scroll range and focus tracking intact. Only the inner list moves.
const LIMIT := 64.0
var content := Control.new()
var pull := 0.0
var rebound: Tween
var dragging := false
var coasting := false
var release_edge := 0


func _ready() -> void:
	var frame := Control.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(frame)
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll_started.connect(func(): dragging = true)
	scroll_ended.connect(_finish_scroll)
	gui_input.connect(_track)
	get_window().focus_exited.connect(_release)


func set_content_size(extent: Vector2) -> void:
	content.get_parent().custom_minimum_size = extent


# Sign of the outward drag in screen coordinates.
func _edge() -> int:
	var bar := get_v_scroll_bar()
	if bar.max_value <= bar.page: return 0
	if bar.value <= bar.min_value+1: return 1
	if bar.value+bar.page >= bar.max_value-1: return -1
	return 0


func _track(event: InputEvent) -> void:
	var edge := _edge()
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if not dragging: return
		if edge==0:
			if pull>0:
				pull = 0
				_bounce(0.0)
			return
		if absf(event.relative.y)<absf(event.relative.x): return
		pull = maxf(0,pull+edge*event.relative.y)
		if rebound: rebound.kill()
		content.position.y = edge*LIMIT*pull/(pull+120.0)
	elif event is InputEventMouseButton and event.pressed:
		coasting = false
		if (edge==1 and event.button_index==MOUSE_BUTTON_WHEEL_UP) or (edge==-1 and event.button_index==MOUSE_BUTTON_WHEEL_DOWN):
			_bounce(edge*18.0)


func _input(event: InputEvent) -> void:
	if dragging and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		release_edge = _edge()
		coasting = true
		_release()


func _finish_scroll() -> void:
	var edge := _edge()
	if coasting and edge!=0 and edge!=release_edge:
		_bounce(edge*22.0)
	coasting = false
	_release()


func _release() -> void:
	dragging = false
	pull = 0
	if not is_zero_approx(content.position.y) and not (rebound and rebound.is_running()):
		_bounce(0.0)


func _bounce(distance: float) -> void:
	if rebound: rebound.kill()
	rebound = create_tween()
	if distance != 0:
		rebound.tween_property(content,"position:y",distance,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rebound.tween_property(content,"position:y",0.0,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
