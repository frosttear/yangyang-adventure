extends SceneTree

const Arcade := preload("res://game/arcade/arcade.gd")
const K := Arcade.K

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var a := Arcade.new()
	root.add_child(a)
	a.pad_enabled = true
	var pad := a.pad
	a._choose_kind(K.BOX)
	a._new_round()
	await process_frame
	assert(pad.visible)
	var trial := Arcade.Generator.Mill.new()
	trial.start(a.mill.stage)
	trial.board = a.mill.board
	var step := -1
	for i in 4:
		trial.state = a.mill.state.duplicate()
		trial.move(Arcade.Generator.STEPS[i])
		if trial.state!=a.mill.state:
			step = i
			break
	assert(step>=0)
	var down := InputEventScreenTouch.new()
	down.index = 2
	down.position = Vector2(190,629)
	down.pressed = true
	root.push_input(down,true)
	assert(pad.finger==2 and not a.mill.history)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = down.position+[Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT][step]*55
	root.push_input(drag,true)
	assert(not a.mill.history and pad.direction==step)
	var start := down.position
	down.position = drag.position
	down.pressed = false
	root.push_input(down,true)
	assert(pad.finger==pad.FREE)
	assert(a.mill.state==trial.state and a.mill.history.size()==1)
	for delta in [Vector2.ZERO,Vector2(8,3),Vector2(50,48),Vector2(-49,50)]:
		down.position = start
		down.pressed = true
		root.push_input(down,true)
		root.push_input(drag,true)
		down.position = start+delta
		down.pressed = false
		root.push_input(down,true)
		assert(a.mill.history.size()==1)
	for i in 4:
		assert(pad._direction([Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT][i]*60)==i)
	pad.action.pressed.emit()
	assert(not a.mill.history)
	var arrows := a.buttons.get_children().filter(func(b): return b.text==a.ARROWS[step])
	assert(arrows.size()==1)
	arrows[0].pressed.emit()
	assert(a.mill.state==trial.state)
	a._gallery()
	assert(not pad.visible)
	a._choose_kind(K.PHOTO)
	a._new_round()
	await process_frame
	assert(not pad.visible)
	for pressed in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = a._tile_rect(0).get_center()
		click.pressed = pressed
		root.push_input(click,true)
	await process_frame
	await process_frame
	assert(a.mill.selected==0)
	a._gallery()
	a._choose_kind(K.BOX)
	a.pad_enabled = false
	a._new_round()
	assert(not pad.visible)
	await create_timer(0.5).timeout
	a.free()
	print("ARCADE PAD PASS")
	quit()
