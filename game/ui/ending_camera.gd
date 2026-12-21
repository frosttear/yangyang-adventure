extends Control

# The illustration sits on the back plane. Air, light and paper are drawn
# independently so they can keep moving once the camera settles.
const FONT := preload("res://assets/ui/town-ui.otf")
const DURATION := 9.0
const FLASH := 6.65
const PAPER := Color("#fff2d0")
const INK := Color("#44291c")
signal settled

enum Level { MARKET=1, RIVER, POST, STAGE, COAST, GARDEN, RAIN, WINTER }
const END_KEYS := ["","market-ending","new","winterletter","workshop_end","tide_end","seed_closeup","rain_morning","first_snow_end"]
const SNAPSHOTS := [Level.RIVER,Level.COAST,Level.WINTER]
# Camera targets use fractions of the original illustration, independent of aspect ratio.
# Each shot starts close, travels to the second subject and opens out to the whole picture.
const SHOTS := {
	Level.MARKET: [Vector2(0.255,0.26),Vector2(0.5,0.643),2.76,2.07],
	Level.RIVER: [Vector2(0.66,0.20),Vector2(0.53,0.63),2.82,1.88],
	Level.POST: [Vector2(0.30,0.33),Vector2(0.53,0.44),2.28,1.75],
	Level.STAGE: [Vector2(0.17,0.39),Vector2(0.51,0.50),2.95,2.12],
	Level.COAST: [Vector2(0.26,0.205),Vector2(0.665,0.574),2.59,1.89],
	Level.GARDEN: [Vector2(0.52,0.364),Vector2(0.49,0.715),1.49,2.14],
	Level.RAIN: [Vector2(0.31,0.19),Vector2(0.49,0.65),2.52,2.15],
	Level.WINTER: [Vector2(0.52,0.68),Vector2(0.49,0.59),2.62,1.84]
}
const WORDS := {
	Level.MARKET: ["灯亮了，集市开张了。","羊羊终于吃上了第一口点心。"],
	Level.RIVER: ["上回在这儿拍照，水獭站在相机后头。","这回，羊羊往旁边挪了挪。"],
	Level.POST: ["羊羊把信往里推了推。","等下一场雪，收信的也是她。"],
	Level.STAGE: ["门绳松了。喝喝陪小鼠坐上了布景车。","车刚停在台口，底下就响起了掌声。"],
	Level.COAST: ["潮水退了，石桥上响了两声。","嗒，嗒。哥哥也敲了两下。"],
	Level.GARDEN: ["仔仔说，船上还带了客人。","一颗、两颗……正好一人一颗。"],
	Level.RAIN: ["第二天一早，仔仔刚推开门，","Gakki 已经叼着画笔在等他了。"],
	Level.WINTER: ["去年留下的小爪印。","这次，大家都在照片里了。"]
}
var level: int
var dock: Texture2D
var story_layer: ColorRect
var time := 0.0
var finished := false
const SIDEBAR := 306.0
var photo := TextureRect.new()
var glow := GradientTexture2D.new()
var air := Control.new()
var reveal: Array[Control] = []
var focus_after: Control
var shutter: AudioStreamPlayer

static func mount(parent: Control, texture: Texture2D, number: int, focus: Control, immediate := false, opening: Texture2D = null) -> Control:
	var camera := new()
	camera.name = "EndingCamera"
	camera.level = number
	camera.dock = opening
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
	return camera

# Chapters 2–7 already have their own ending compositions, including the
# player's letter and optional photo. Reveal them intact after the shot.
static func play_story(book: Control,controls: Control,number: int,images: Dictionary) -> void:
	var layer := ColorRect.new()
	layer.name = "EndingShot"
	layer.color = Color("#38251c")
	book.add_child(layer)
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	controls.hide()
	var camera := mount(layer,images[END_KEYS[number]],number,null,false,images.get("garden_end"))
	camera.story_layer = layer
	camera.settled.connect(func():
		layer.hide()
		layer.queue_free()
		controls.show()
		for b in controls.get_children():
			if b is Button and b.visible:
				b.grab_focus()
				break
	,CONNECT_ONE_SHOT)

func _ready() -> void:
	clip_contents = true
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.mouse_filter = MOUSE_FILTER_IGNORE
	photo.size = photo.texture.get_size()
	photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# One radial texture replaces twelve overlapping circles for every lamp.
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0,0.5,1.0])
	glow.gradient.colors = PackedColorArray([Color(1,1,1,0.38),Color(1,1,1,0.12),Color(1,1,1,0)])
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1,0.5)
	glow.width = 96
	glow.height = 96
	add_child(photo)
	add_child(air)
	air.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	air.mouse_filter = MOUSE_FILTER_IGNORE
	air.draw.connect(_paint)
	if level in SNAPSHOTS:
		shutter = preload("res://game/core/preferences.gd").player()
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
	settled.emit()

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
		if story_layer: story_layer.modulate.a = 1.0-smoothstep(DURATION-0.65,DURATION,time)
		if level in SNAPSHOTS and before<FLASH and time>=FLASH: shutter.play()
		if time>=DURATION: finish()
		else: _compose()
	else: air.queue_redraw()

func _compose() -> void:
	if not photo.texture or size.y<=0: return
	var aspect := photo.texture.get_size().aspect()
	var fit := Vector2(aspect,1)*minf(size.y,size.x/aspect)
	var pan := smoothstep(0.45,4.55,time)
	var pull := smoothstep(4.1,8.65,time)
	var shot: Array = SHOTS[level]
	var target: Vector2 = shot[0].lerp(shot[1],pan)
	var zoom := lerpf(shot[2],shot[3],pan)
	if level==Level.GARDEN:
		target = Vector2(0.55,0.60)
		zoom = 1.52
	# Keep the frame inside the painting while travelling, then reveal the margins.
	var half := size/(2*fit*zoom)
	target = target.clamp(half,Vector2.ONE-half)
	# Landscape viewers with controls reserve the right column as the shot settles.
	var frame := size
	if not reveal.is_empty() and size.x > size.y:
		frame.x -= SIDEBAR
	var final_fit := Vector2(aspect,1)*minf(frame.y,frame.x/aspect)
	var extent := (fit*zoom).lerp(final_fit,pull)
	photo.scale = extent/photo.texture.get_size()
	photo.position = size.lerp(frame,pull)/2-extent*target.lerp(Vector2(0.5,0.5),pull)
	air.queue_redraw()

func _glow(at: Vector2,r: float,phase: float) -> void:
	var power := 0.84+0.09*sin(time*2.8+phase)+0.07*sin(time*6.5+phase)
	air.draw_texture_rect(glow,Rect2(at-Vector2.ONE*r,Vector2.ONE*2*r),false,Color(1,0.79,0.31,power))

func _glow_steam(at: Vector2,r: float,u: float) -> void:
	air.draw_texture_rect(glow,Rect2(at-Vector2.ONE*r,Vector2.ONE*2*r),false,Color(1,0.98,0.88,0.56*sin(u*PI)))

func _market() -> void:
	for point in [Vector2(84,48),Vector2(38,279),Vector2(320,110),Vector2(465,107)]:
		_glow(point,47 if point.x<100 else 23,point.x)
	# Two rising ribbons above the teapot, drifting apart as they cool.
	for i in 2:
		for j in 12:
			var u := j/12.0
			var x := 381+sin(time*1.9-u*7+i)*u*9+i*4
			_glow_steam(Vector2(x,253-u*44),3.5+u*5.0,u)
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
	if not photo.texture: return
	air.draw_set_transform(photo.position,0,photo.texture.get_size()*photo.scale/Vector2(620,349))
	match level:
		Level.MARKET: _market()
		Level.RIVER: _river()
		Level.POST: _post()
		Level.STAGE: _stage()
		Level.COAST: _coast()
		Level.GARDEN: _garden()
		Level.RAIN: _rain()
		Level.WINTER: _winter()
	air.draw_set_transform(Vector2.ZERO)
	if finished: return
	if level==Level.WINTER and time<2.65: _letter()
	if level in SNAPSHOTS and time>=FLASH:
		air.draw_rect(Rect2(Vector2.ZERO,size),Color(1,0.97,0.87,0.64*(1-smoothstep(FLASH,FLASH+0.65,time))))
	var line: String = WORDS[level][0 if time<4.1 else 1]
	var u := time if time<4.1 else time-4.1
	var alpha := smoothstep(0.25,0.85,u)*(1-smoothstep(3.15,4.0,u))
	var at := Vector2(0,size.y-45)
	air.draw_string_outline(FONT,at,line,HORIZONTAL_ALIGNMENT_CENTER,size.x,29,9,Color(INK,alpha))
	air.draw_string(FONT,at,line,HORIZONTAL_ALIGNMENT_CENTER,size.x,29,Color(PAPER,alpha))
	air.draw_rect(Rect2(size.x-177,18,154,50),Color("#271b16ad"))
	air.draw_string(FONT,Vector2(size.x-177,52),"点击跳过",HORIZONTAL_ALIGNMENT_CENTER,154,22,PAPER)

# Coordinates below are in the same 620 × 349 art space as the market.
func _glints(box: Rect2,count: int,phase: float) -> void:
	for i in count:
		var t := time*1.6+phase+2.4*i
		var a := maxf(0,sin(t))*0.65
		var point := box.position+box.size*Vector2(fmod(i*0.618,1),fmod(i*0.327,1))
		point.x += 3*sin(t*0.4)
		var span := Vector2(1+5*a,0)
		air.draw_line(point-span,point+span,Color(1,0.96,0.76,a),1.2,true)

func _river() -> void:
	_glow(Vector2(323,59),53,0)
	_glints(Rect2(12,168,71,31),18,1)
	_glints(Rect2(554,150,58,46),17,2)
	# Petals travel in front of the lens at different depths.
	for i in 13:
		var t := time*(0.68+i%4*0.1)+i*4.3
		var point := Vector2(fposmod(i*131+t*18,620),fposmod(i*83+t*23,376)-14)
		var axis := Vector2(2+sin(t*2),0).rotated(t)
		air.draw_line(point-axis,point+axis,Color(1,0.86,0.42,0.72),1.9,true)

func _post() -> void:
	_glow(Vector2(223,63),42,0)
	_glow(Vector2(66,105),56,2)
	_glints(Rect2(478,196,130,30),22,0)
	for i in 108:
		var z := 1.0+(i%7)*0.39
		var x := fposmod(i*107+time*12/z+sin(time+i)*6,620)
		var y := fposmod(i*61+time*57/z,349)
		if z>1.5 and x>165 and x<450 and y>70: continue
		air.draw_circle(Vector2(x,y),2.1/z,Color(1,1,1,0.87),true,-1,true)

func _stage() -> void:
	for pos in [Vector2(33,68),Vector2(251,100),Vector2(389,100)]:
		_glow(pos,29,pos.x)
	# The spotlight rises as the view moves from the slack rope to the stage.
	var light := smoothstep(1.6,4.2,time)
	air.draw_rect(Rect2(0,0,620,349),Color(0.12,0.05,0.02,0.32*(1-light)))
	_glow(Vector2(316,152),74*light,3)
	for i in 37:
		var point := Vector2(318+sin(i*43.0)*35+sin(time+i)*4,74+fposmod(i*83-time*6,116))
		air.draw_circle(point,0.85,Color(1,0.93,0.66,light*(0.32+0.23*sin(time*2+i))))

func _coast() -> void:
	var lamp := Vector2(113,46)
	var pulse := pow(maxf(0,cos(time*1.65)),5)
	var fan := PackedVector2Array([lamp,Vector2(550,8),Vector2(550,98)])
	air.draw_polygon(fan,PackedColorArray([Color(1,0.94,0.65,0.40*pulse),Color.TRANSPARENT,Color.TRANSPARENT]))
	_glow(lamp,25+24*pulse,1)
	_glints(Rect2(354,134,105,23),27,1)
	_glints(Rect2(501,290,104,42),22,3)
	_glints(Rect2(13,154,107,19),19,0)

func _garden() -> void:
	_glints(Rect2(441,0,139,39),16,2)
	if not dock or time>=5.3: return
	var pan := smoothstep(0.45,4.55,time)
	var shot: Array = SHOTS[level]
	var target: Vector2 = shot[0].lerp(shot[1],pan)
	var extent := Vector2(620,349)*size.y/349*lerpf(shot[2],shot[3],pan)
	var alpha := 1.0-smoothstep(4.1,5.3,time)
	var origin := size/2-extent*target
	air.draw_set_transform(Vector2.ZERO)
	air.draw_texture_rect(dock,Rect2(origin,extent),false,Color(1,1,1,alpha))
	air.draw_set_transform(origin,0,extent/Vector2(620,349))
	for i in 3:
		var spread := fposmod(time*0.55+i/3.0,1.0)
		var points := PackedVector2Array()
		for j in 25:
			var angle := PI*j/24
			points.append(Vector2(315,272)+Vector2(cos(angle)*(62+55*spread),sin(angle)*(6+18*spread)))
		air.draw_polyline(points,Color(1,0.95,0.78,alpha*(1-spread)*0.58),1.6,true)

func _rain() -> void:
	_glow(Vector2(196,56),65,1)
	_glints(Rect2(39,162,66,20),14,2)
	_glints(Rect2(266,307,127,22),14,4)
	# A drop of paint catches the light at the brush tip.
	_glow(Vector2(273,237),9,2)
	for i in 16:
		var t := time*0.54+i*2.1
		var point := Vector2(400+sin(t)*13+i*13,15+fposmod(i*31+t*6,110))
		air.draw_circle(point,1.1,Color(1,0.94,0.65,0.35+0.26*sin(t)))
