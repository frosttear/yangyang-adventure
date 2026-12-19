extends SceneTree

const Pad := preload("res://game/ui/touch_controls.gd")
var pad := Pad.new()
var actions := []
var direction := 0.0

func _initialize():
	call_deferred("run")

func touch(index: int,point: Vector2,pressed := true):
	var event := InputEventScreenTouch.new()
	event.position = point
	event.index = index
	event.pressed = pressed
	pad._input(event)

func move(index: int,point: Vector2):
	var event := InputEventScreenDrag.new()
	event.position = point
	event.index = index
	pad._input(event)

func run():
	root.add_child(pad)
	pad.movement_changed.connect(func(x,_running): direction=x)
	pad.action_requested.connect(func(action): actions.append(action))
	var button := Button.new()
	root.add_child(button)
	button.position = Vector2(498,204)
	button.size = Vector2(284,58)
	pad.interaction_button = button
	touch(0,Vector2(560,230))
	assert(pad.movement_finger==-1)
	touch(1,Vector2(620,621))
	assert(actions.pop_back()==&"journal" and pad.movement_finger==-1)
	touch(1,Vector2.ZERO,false)
	for start in [Vector2(2,2),Vector2(639,200),Vector2(313,510),Vector2(420,610),Vector2(2,709),Vector2(574,621)]:
		touch(0,start)
		assert(pad.movement_finger==0 and direction==0)
		var center := pad._visible_pad_center()
		assert(center.x>=69 and center.y<=-69 and center.y>=69-pad._strip_bottom())
		assert(center.distance_to(pad._action_center(0))>=69+Pad.ACTION_HIT_RADIUS)
		move(0,start+Vector2(96,0))
		assert(direction==1.0)
		touch(1,Vector2(50,125))
		move(1,Vector2(7,222))
		assert(direction==1.0)
		touch(1,Vector2.ZERO,false)
		move(0,start+Vector2(0,72))
		assert(pad._drop_ready())
		touch(1,Vector2(1144,621))
		assert(actions.pop_back()==&"drop")
		touch(1,Vector2.ZERO,false)
		touch(0,Vector2.ZERO,false)
		assert(direction==0 and pad.movement_center==Pad.MOVE_CENTER and not pad._drop_ready())
	touch(2,Vector2(640,300))
	assert(pad.movement_finger==-1)
	touch(0,Vector2(125,620))
	assert(direction<0)
	pad.reset_input()
	assert(direction==0 and pad.movement_finger==-1)
	print("TOUCH PASS")
	quit()
