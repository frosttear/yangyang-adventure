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
	down.position = Vector2(400,274)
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
	a._tools(0)
	assert(not a.mill.history)
	var arrows := a.buttons.get_children().filter(func(b): return b.text==a.ARROWS[step])
	assert(arrows.size()==1)
	arrows[0].pressed.emit()
	assert(a.mill.state==trial.state)
	a._tools(0)
	a.mill.board = ["########","#      #","#      #","#      #","########"]
	a.mill.state = [9,10]
	a.mill.goals.assign([11])
	a._walk_to(Vector2(390,274-70))
	assert(a.mill.state==[11,10] and a.mill.history.size()==1 and a.walk_path.size()==5)
	a._tools(0)
	assert(a.mill.state==[9,10] and not a.walk_path)
	a._walk_to(Vector2(320,274-70))
	assert(a.mill.state==[10,11] and a.pushes==1)
	pad.setup(true)
	assert(pad._direction(Vector2(42,2))==2 and pad._direction(Vector2(-144,12))==0)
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
	await _adventure()
	print("ARCADE PAD PASS")
	quit()

const River := preload("res://game/levels/windmill/windmill.gd")
const Snow := preload("res://game/levels/snow/snow.gd")

func gesture(start: Vector2,delta: Vector2):
	var down := InputEventScreenTouch.new()
	down.position=start
	down.pressed=true
	root.push_input(down,true)
	var drag := InputEventScreenDrag.new()
	drag.position=start+delta
	root.push_input(drag,true)
	down.pressed=false
	down.position=drag.position
	root.push_input(down,true)

func _adventure() -> void:
	var w:=River.new()
	root.add_child(w)
	w.begin(Vector2i(w.S.BRIDGE,0),w.Art.new("windmill",["places","cast"]))
	while w.busy: await process_frame
	gesture(Vector2(320,200),Vector2(140,0))
	assert(w.game.state==[2,0])
	w._enter(w.S.SHADOW,false)
	gesture(Vector2(319,300),Vector2(110,0))
	assert(w.game.state[0]==0)
	gesture(Vector2(427,300),Vector2(0,-75))
	assert(w.game.state[3]==1)
	w._enter(w.S.TRAIN,false)
	assert(w.gestures.visible)
	w.hide()
	var s:=Snow.new()
	root.add_child(s)
	s.begin(Vector2i(s.S.FIRST,0),s.Art.new("snow",["slope","posthouse"]))
	while s.busy: await process_frame
	var action:int=s.game.route()[0]
	var after:=s.game.slide(s.game.state,action/4,action%4)
	gesture(s._ice(s.game.state[action/4])+Vector2(33,33),[Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT][action%4]*55)
	assert(s.game.state==after)
	await create_timer(.6).timeout
	w.free()
	s.free()
