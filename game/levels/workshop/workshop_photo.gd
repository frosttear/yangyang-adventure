extends Control

signal picked(index: int)
const TEAL := Color("#196861")
const GOLD := Color("#ffca65")
const DARK := Color("#40212a")
# Local coordinates use the 480 x 320 photo. Last two practice changes
# share the pulley and do not belong to the path.
const FIRST := [Vector2(63,60),Vector2(124,225),Vector2(240,177),Vector2(406,75),Vector2(426,187)]
const SECOND := [Vector2(101,233),Vector2(231,190),Vector2(380,237),Vector2(124,99),Vector2(378,122),Vector2(233,108),Vector2(48,178)]
var images: Dictionary
var second := false
var mask := 0
var after := true
var changes := 127

func _changed(i: int) -> bool:
	return after and (changes & (1<<i))!=0

var path: Array = []
var tracing := false
var selected := 0
var paired := true
var secret := false

func _gui_input(event: InputEvent) -> void:
	# Ignore mouse events synthesized from a touch already handled here.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT or event is InputEventScreenTouch) and event.pressed:
		accept_event()
		var p: Vector2 = event.position*480.0/size.x
		if secret:
			if p.distance_to(Vector2(407,240))<43: picked.emit(5)
			return
		var best := 41.0
		var chosen := -1
		for i in points().size():
			if not (changes & (1<<i)): continue
			var d := p.distance_to(points()[i])
			if not second and i==1: d = minf(d,p.distance_to(Vector2(114,249)))
			if not second and i==3: d = minf(d,p.distance_to(Vector2(435,102)))
			if second and i==5: d = minf(d,p.distance_to(Vector2(273,108)))
			if d<best:
				best = d
				chosen = i
		if chosen>=0: picked.emit(chosen)

func points() -> Array:
	return SECOND if second else FIRST

func _part(i: int, rect: Rect2) -> void:
	draw_texture_rect_region(images.mechanics,rect,Rect2(i%3*418,i/3*418,418,418))

func _icon(i: int,r: Rect2) -> void:
	draw_texture_rect_region(images.trinkets,r,Rect2(i%3*418,i/3*418,418,418))

func _paw(p: Vector2, color: Color) -> void:
	draw_circle(p,5,color)
	for i in 3: draw_circle(p+Vector2(6*(i-1),-7+abs(i-1)*2),2.6,color)

func _draw() -> void:
	var zoom := size.x/480
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)
	draw_texture_rect(images.practice if second else images.flash,Rect2(0,0,480,320),false)
	if second:
		var shifted := _changed(5) and paired
		_icon(3,Rect2(247 if shifted else 207,82,52,52))
		_icon(4,Rect2(22,158,52,33 if _changed(6) and paired else 61))
		if _changed(0):
			draw_circle(SECOND[0],8,DARK)
			for i in 5: draw_circle(Vector2(96+i*3,243+i*4),3,Color.WHITE)
		if _changed(1): _paw(SECOND[1],Color.WHITE)
		if _changed(2):
			draw_arc(SECOND[2],21,0.4,3.1,22,Color("#ffdb81"),4)
			draw_line(Vector2(357,243),Vector2(338,221),Color("#e45435"),3)
		if _changed(4):
			draw_circle(Vector2(379,119),7,Color("#1d2130"))
			draw_circle(Vector2(389,122),6,Color("#1d2130"))
		if not _changed(3):
			_icon(6,Rect2(101,65,44,39))
	else:
		draw_set_transform(FIRST[0]*zoom,PI/2 if _changed(0) else 0,Vector2.ONE*zoom)
		_icon(0,Rect2(-14,-24,27,28))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)
		draw_line(FIRST[0],Vector2(51,69),DARK,3)
		draw_set_transform(Vector2(101,219)*zoom,-2.0 if _changed(1) else -0.45,Vector2.ONE*zoom)
		_icon(1,Rect2(-22,-3,45,46))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)
		_part(0,Rect2(17,174,109,109))
		draw_texture_rect_region(images.mechanics,Rect2(211,123,49,39 if _changed(2) else 69),Rect2(963,151,155,172))
		for i in 4:
			if i==1 and _changed(3): continue
			draw_set_transform(FIRST[3]*zoom,i*PI/2,Vector2.ONE*zoom)
			_part(1,Rect2(-15,-43,58,58))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE*zoom)
		draw_circle(FIRST[3],6,GOLD)
		for i in 4:
			_icon(5,Rect2(396+i*18,150,21,21))
		if _changed(4): _paw(FIRST[4],DARK)
		if secret:
			draw_rect(Rect2(390,229,34,28),DARK)
			draw_circle(Vector2(407,229),17,DARK)
			draw_arc(Vector2(397,241),4,0,TAU,20,GOLD,2)
	for i in points().size():
		if mask & (1<<i):
			var p: Vector2 = points()[i]
			if second and i==5 and after and paired: p.x+=40
			draw_arc(p,27,0,TAU,40,Color.WHITE,5,true)
			draw_arc(p,27,0,TAU,40,TEAL,3,true)
			if selected & (1<<i):
				draw_arc(p,23,0,TAU,40,GOLD,6,true)
	if tracing:
		for i in 5:
			draw_arc(SECOND[i],23,0,TAU,32,TEAL if i in path else GOLD,5,true)
		for i in path.size():
			if i>0:
				draw_line(SECOND[path[i-1]],SECOND[path[i]],DARK,6,true)
				draw_line(SECOND[path[i-1]],SECOND[path[i]],Color.WHITE,3,true)
			var badge: Vector2 = SECOND[path[i]]+Vector2(19,-19)
			draw_circle(badge,13,Color.WHITE)
			draw_circle(badge,11,TEAL)
			draw_string(preload("res://assets/ui/town-ui.otf"),badge+Vector2(-10,6),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,20,16,Color.WHITE)
