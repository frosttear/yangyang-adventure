extends Control

# The illustration sits on the back plane. Air, light and paper are drawn
# independently so they can keep moving once the camera settles.
const FONT := preload("res://assets/ui/town-ui.otf")
const DURATION := 9.0
const FLASH := 6.65
const PAPER := Color("#fff2d0")
const INK := Color("#44291c")
var snow := false
var time := 0.0
var finished := false
var photo := TextureRect.new()
var air := Control.new()
var reveal: Array[Control] = []
var focus_after: Control
var shutter: AudioStreamPlayer

static func mount(parent: Control, texture: Texture2D, winter: bool, focus: Control, immediate := false) -> void:
	var camera := new()
	camera.name = "EndingCamera"
	camera.snow = winter
	camera.photo.texture = texture
	camera.focus_after = focus
	for child in parent.get_children():
		if child is Control and child.visible:
			camera.reveal.append(child)
			child.hide()
	parent.add_child(camera)
	parent.move_child(camera,0)
	camera.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if immediate: camera.finish()

func _ready() -> void:
	clip_contents = true
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(photo)
	add_child(air)
	air.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	air.mouse_filter = MOUSE_FILTER_IGNORE
	air.draw.connect(_paint)
	if snow:
		shutter = AudioStreamPlayer.new()
		add_child(shutter)
		shutter.stream = preload("res://assets/audio/lantern-click.wav")
		shutter.pitch_scale = 1.45
	resized.connect(_compose)
	_compose()

func finish() -> void:
	if finished: return
	finished = true
	time = DURATION
	mouse_filter = MOUSE_FILTER_IGNORE
	for item in reveal: item.show()
	if focus_after: focus_after.grab_focus()
	_compose()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		accept_event()
		finish()

func _unhandled_input(event: InputEvent) -> void:
	if finished or not is_visible_in_tree() or event.is_echo(): return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		finish()

func _process(delta: float) -> void:
	var before := time
	time += delta
	if not finished:
		if snow and before<FLASH and time>=FLASH: shutter.play()
		if time>=DURATION: finish()
		else: _compose()
	else: air.queue_redraw()

func _compose() -> void:
	if not photo.texture or size.y<=0: return
	var aspect := photo.texture.get_size().aspect()
	var fit := Vector2(aspect,1)*minf(size.y,size.x/aspect)
	var pan := smoothstep(0.45,4.55,time)
	var pull := smoothstep(4.1,8.65,time)
	var target := Vector2(0.255,0.26).lerp(Vector2(0.5,0.643),pan)
	var zoom := lerpf(2.76,2.07,pan)
	if snow:
		target = Vector2(0.52,0.68).lerp(Vector2(0.49,0.59),pan)
		zoom = lerpf(2.62,1.84,pan)
	photo.size = fit*lerpf(zoom,1,pull)
	photo.position = size/2-photo.size*target.lerp(Vector2(0.5,0.5),pull)
	air.queue_redraw()

func _glow(at: Vector2,r: float,phase: float) -> void:
	var power := 0.84+0.09*sin(time*2.8+phase)+0.07*sin(time*6.5+phase)
	for ring in range(12,0,-1):
		air.draw_circle(at,r*ring/12.0,Color(1,0.79,0.31,power*(13-ring)*0.006))

func _market() -> void:
	for point in [Vector2(84,48),Vector2(38,279),Vector2(320,110),Vector2(465,107)]:
		_glow(point,47 if point.x<100 else 23,point.x)
	# Two rising ribbons above the teapot, drifting apart as they cool.
	for i in 2:
		for j in 25:
			var u := j/25.0
			var x := 381+sin(time*1.9-u*7+i)*u*9+i*4
			air.draw_circle(Vector2(x,253-u*44),1.3+u*2.7,Color(1,0.98,0.88,0.095*sin(u*PI)))
	for i in 32:
		var pos := Vector2(fposmod(i*97+sin(i+time*0.6)*13,620),fposmod(i*47-time*(4+i%6),349))
		if pos.x>105 and pos.x<515 and pos.y>135: continue
		air.draw_circle(pos,0.65+i%3*0.32,Color(1,0.87,0.45,0.35+0.33*sin(time*2+i)))

func _winter() -> void:
	for point in [Vector2(128,59),Vector2(329,70),Vector2(402,70)]: _glow(point,20,point.x)
	# Clip snow to the open arch and leave the door frame in front.
	for i in 58:
		var z := 1.0+(i%5)*0.35
		var y := fposmod(53*i+time*42/z,165)+12
		var x := fposmod(i*31+sin(time+i)*4+time*6/z,58)+34
		if y<48 and Vector2(x,y).distance_to(Vector2(63,48))>28: continue
		if y>166+(92-x)*0.18: continue
		air.draw_circle(Vector2(x,y),1.65/z,Color(1,1,1,0.95),true,-1,true)

func _letter() -> void:
	var t := smoothstep(0.8,2.65,time)
	var center := size/2+Vector2(-80*t,520*t)
	air.draw_set_transform(center,-0.09-0.24*t,Vector2.ONE*(1+0.28*t))
	var paper := Rect2(-202,-139,404,278)
	air.draw_rect(Rect2(paper.position+Vector2(6,9),paper.size),Color("#311e1860"))
	air.draw_rect(paper,PAPER)
	air.draw_rect(paper.grow(-10),Color("#bd8c54"),false,2,true)
	for i in 4:
		var angle := -0.96+i*0.64
		air.draw_set_transform(center+Vector2(0,-51).rotated(angle-0.09-0.24*t)*(1+0.28*t),angle*0.4-0.09-0.24*t,Vector2(0.76,1)*(1+0.28*t))
		air.draw_circle(Vector2.ZERO,15,Color("#a75437"),true,-1,true)
	air.draw_set_transform(center,-0.09-0.24*t,Vector2.ONE*(1+0.28*t))
	for p in [Vector2(-17,16),Vector2(17,16),Vector2(0,-2)]:
		air.draw_circle(p,23,Color("#a75437"),true,-1,true)
	air.draw_string(FONT,Vector2(-180,92),"寄给明年的我",HORIZONTAL_ALIGNMENT_CENTER,360,25,INK)
	air.draw_set_transform(Vector2.ZERO)

func _paint() -> void:
	if photo.size.x<1: return
	air.draw_set_transform(photo.position,0,photo.size/Vector2(620,349))
	if snow: _winter()
	else: _market()
	air.draw_set_transform(Vector2.ZERO)
	if finished: return
	if snow and time<2.65: _letter()
	if snow and time>=FLASH:
		air.draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.97,0.87,0.64*(1-smoothstep(FLASH,FLASH+0.65,time))))
	var line := "灯亮了，集市开张了。" if time<4.1 else "羊羊终于吃上了第一口点心。"
	if snow: line = "去年留下的小爪印。" if time<4.1 else "这次，大家都在照片里了。"
	var u := time if time<4.1 else time-4.1
	var alpha := smoothstep(0.25,0.85,u)*(1-smoothstep(3.15,4.0,u))
	var at := Vector2(0,size.y-45)
	air.draw_string_outline(FONT,at,line,HORIZONTAL_ALIGNMENT_CENTER,size.x,29,9,Color(INK,alpha))
	air.draw_string(FONT,at,line,HORIZONTAL_ALIGNMENT_CENTER,size.x,29,Color(PAPER,alpha))
	air.draw_rect(Rect2(size.x-177,18,154,50),Color("#271b16ad"))
	air.draw_string(FONT,Vector2(size.x-177,52),"点击跳过",HORIZONTAL_ALIGNMENT_CENTER,154,22,PAPER)
