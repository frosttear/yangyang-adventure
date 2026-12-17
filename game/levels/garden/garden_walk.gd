extends "res://game/levels/garden/garden_mechanics.gd"

# Trim the empty borders of the supplied transparent sheets at draw time.
const CROP := {
	"bark_boat":Rect2(45,89,313,208),"diverter":Rect2(21,21,357,90),
	"drifting_leaf":Rect2(48,115,301,174),"exit_grate":Rect2(12,16,367,100),
	"float_box":Rect2(48,84,383,203),"guide":Rect2(8,15,271,547),
	"jammed_block":Rect2(57,57,285,285),"knock_pipe":Rect2(43,13,73,453),
	"loose_cover":Rect2(56,43,266,181),"maple_idle":Rect2(33,19,300,233),
	"paddle":Rect2(26,28,347,81),"paw_sign":Rect2(51,22,297,207),
	"service_lift":Rect2(19,35,361,87),"sluice":Rect2(75,26,249,343),
	"waterwheel":Rect2(28,28,543,543),"wedge":Rect2(38,34,323,133)
}
const TEAL := Color("#23524e")

func _item(key: String,at: Vector2,w: float,angle := 0.0) -> void:
	var src: Rect2 = CROP[key]
	var size := Vector2(w,w*src.size.y/src.size.x)
	draw_set_transform(world.position+at,angle)
	draw_texture_rect_region(textures[key],Rect2(-size*0.5,size),src)
	draw_set_transform(world.position)

func _animal(key: String,x: float,y: float,still := false) -> void:
	var frame := 0 if still else int(elapsed*(6 if key.ends_with("hold") else 10))%6
	var top := 10 if key.ends_with("run") else 37
	var foot := 237
	if key=="zaizai_run": foot = 222
	if key=="maple_run":
		foot = 201
	if key=="maple_tap":
		foot = 243
		# Two deliberate taps, then listen with the paw down.
		var beat := fmod(elapsed-tap_start,3.8)
		frame = [0,1,2,3,4,5,1,0][mini(int(beat/0.21),7)] if elapsed>=tap_start else 0
	var src := Rect2(256*frame+6,top,244,foot-top+3)
	var scale_factor := 0.46 if key!="maple_tap" else 0.38
	draw_texture_rect_region(textures[key],Rect2(Vector2(x-122*scale_factor,y-(foot-top)*scale_factor),src.size*scale_factor),src)

func _water(x: float,y: float,w: float,h: float) -> void:
	if h<=0: return
	draw_rect(Rect2(x,y,w,h),Color("#439caa76"))
	draw_line(Vector2(x,y),Vector2(x+w,y),Color("#d2fcf1b0"),2)
	for i in int(w/17):
		var p := Vector2(x+fmod(41*i+elapsed*33,w-22),y+h*(0.5+0.39*sin(i*1.7+elapsed)))
		draw_line(p,p+Vector2(9+i%12,0),Color("#e0fff99b"),1.7,true)

func _boat(pos: Vector2) -> void:
	if stage!=S.GATE:
		pos.y += sin(elapsed*3)*2
		draw_arc(pos+Vector2(0,17),32,0.18,2.98,24,Color("#f4ffecad"),2,true)
	_item("bark_boat",pos,83,0.04*sin(3*elapsed) if stage!=S.GATE else 0.0)

func _footbridges() -> void:
	for span: Vector2 in FOOTBRIDGES.get(room,[]):
		var deck := Rect2(span.x,PATH_Y-13,span.y-span.x,52)
		draw_texture_rect_region(textures.service_lift,deck,CROP.service_lift)

func _garden() -> void:
	var wet := stage>=S.LAUNCH
	if wet:
		if stage==S.DOCK:
			_water(0,469,1092,27)
			_water(909,446,174,23)
		else: _water(98 if room=="garden_gate" else 0,469,1546 if room=="garden_gate" else WIDTH,27)
	if room=="garden_gate":
		if wet:
			draw_line(Vector2(104,390),Vector2(104,476),Color("#65b9c4bd"),13,true)
			for i in 4:
				draw_circle(Vector2(104+4*sin(i*2),393+fmod(elapsed*154+i*22,82)),3,Color("#d4fffaaf"))
		if stage==S.CHASE:
			var x := minf(1710,700+travel*194)
			_animal("zaizai_run",x-58,PATH_Y)
			_animal("maple_run",minf(1720,955+travel*202),PATH_Y)
			_boat(Vector2(x,457))
		else:
			var dx := nudge*17
			_animal("zaizai_hold" if nudge==0 else "zaizai_run",648+dx,PATH_Y)
			if stage==S.LAUNCH: _item("maple_idle",Vector2(978,PATH_Y-42),110)
			_boat(Vector2(700+dx,458))
	elif room=="garden_dock":
		_footbridges()
		var x := minf(1020,92+travel*186)
		_animal("zaizai_run" if travel<5 else "zaizai_hold",x-45,PATH_Y)
		if travel<5:
			_animal("maple_run",x+90,PATH_Y)
			if x>690: draw_rect(Rect2(x-100,283,110,94),Color("#b1ebdf16"))
		else: _item("maple_idle",Vector2(1230,PATH_Y-41),106)
		_boat(Vector2(x,450))
	else: _fork(wet)

func _fork(wet: bool) -> void:
	if wet:
		for bank in [[416,529,588,530],[1072,1012,1063,1194]]:
			draw_colored_polygon(PackedVector2Array([Vector2(bank[0],469),Vector2(bank[1],377),
				Vector2(bank[2],377),Vector2(bank[3],469)]),Color("#439caa76"))
	_footbridges()
	if not wet:
		_item("sluice",Vector2(563,306),68)
		_animal("maple_tap",413,414)
		_item("knock_pipe",Vector2(459,366),16)
		_item("loose_cover",Vector2(1039+cover*59,343),57,-cover*0.36)
		if stage==S.LEAF: _item("drifting_leaf",Vector2(909+128*leaf,386-24*leaf),40-32*leaf,leaf*4)
		return
	_item("diverter",Vector2(454,461),85,-0.76 if inner else 0.06)
	var t := clampf(travel/5,0,1)
	var x := lerpf(361,1710,t)
	var boat := Vector2(x,457)
	if inner and x>465 and x<1110:
		if x<790: boat = Vector2(465,457).lerp(Vector2(563,348),minf(1,(x-465)/135))
		else: boat = Vector2(1034,350).lerp(Vector2(1110,457),maxf(0,(x-965)/145))
	if not inner or x<600 or x>965: _boat(boat)
	if inner and x>960 and x<1120:
		draw_texture_rect_region(textures.bridge_front,Rect2(701,139,491,232),Rect2(669,130,449,211))
	for bx in [578,800,1022]:
		draw_texture_rect_region(textures.float_box,Rect2(bx-67,339,134,PATH_Y-339),CROP.float_box)
	_animal("zaizai_run" if departed else "zaizai_hold",x-78,PATH_Y)
	if departed: _animal("maple_run",x+110,PATH_Y)
	else: _item("maple_idle",Vector2(740,301),98)

func _cistern() -> void:
	_item("exit_grate",Vector2(509+cover*166,90),186)
	if stage==S.BOXES:
		var x := fmod(132*elapsed,680)-205
		if absf(x)<75:
			draw_texture_rect_region(textures.zaizai_run,Rect2(455+x,44,102,32),Rect2(int(elapsed*10)%6*256+6,147,244,78))
	for i in 2:
		var x := _x(TARGETS[i])
		_item("guide",Vector2(x,329),151)
		_item("knock_pipe",Vector2(x+(-97 if i==0 else 97),356),33)
		for j in 3:
			var y := 418-59*j
			draw_line(Vector2(x-63,y),Vector2(x+63,y),Color("#79aaa78a"),3)
		for drop in 2:
			var time := fmod(elapsed*0.74+drop*0.5+i*0.23,1)
			draw_circle(Vector2(397+i*830,120+293*time*time),3,Color("#afe8ea"))
	_water(274,482-water*59,1155,66+water*59)
	if is_instance_valid(bridge) and not bridge.is_queued_for_deletion():
		for i in 4: _item("service_lift",Vector2(638+140*i,316),141)
	for crate in crates: _item("float_box",crate.position+Vector2(0,24),122)
	_item("paw_sign",Vector2(1320,204),119)

func _print_mark(pos: Vector2,kind: int) -> void:
	var radius := 0.6+kind*2.6
	draw_circle(pos+Vector2(0,3),radius,CREAM)
	for j in 3: draw_circle(pos+Vector2(j-1,-1.0-0.38*(j%2))*radius,radius*0.43,CREAM)

func _machine_art() -> void:
	var jam := stage==S.WEDGE
	var release := cover if jam else 1.0
	_water(291,479-58*release,1156,69+58*release)
	if release>0:
		draw_rect(Rect2(793,143,44,279),Color("#489caad0"))
		for i in 18:
			var p := Vector2(795+i*2.3,143+fmod(elapsed*250+53*i,245))
			draw_line(p,p+Vector2(0,26),Color("#cbf7ed85"),2,true)
	_item("jammed_block",Vector2(736,299+release*79),87,release*PI/2)
	if jam: _item("wedge",Vector2(687-cover*100,295+cover*129),69,cover*PI)
	_item("service_lift",lift.position+Vector2(0,9),151)
	_item("knock_pipe",Vector2(866,207),26)
	var angle := wheel*TAU/8
	_item("waterwheel",CENTER,180,-angle)
	for i in 8:
		var a := i*TAU/8-angle
		var p := CENTER+Vector2.UP.rotated(a)*81
		_item("paddle",p,55,a)
		draw_circle(p,19,TEAL)
		_print_mark(p,PRINTS[i])
	_item("paw_sign",Vector2(1221,189),152)
	for i in matched: draw_circle(Vector2(1180+43*i,244),6,GOLDEN)
	draw_arc(CENTER+Vector2(0,-81),22,0,TAU,40,GOLDEN,3,true)
	if stage==S.PASS: _item("paddle",Vector2(1050,238),139)

const GOLDEN := Color("#ffda7a")
func _paint_bank() -> void:
	draw_texture_rect(textures[room],Rect2(0,0,WIDTH,548),false)
	match room:
		"garden_cistern": _cistern()
		"garden_wheel_room": _machine_art()
		_: _garden()
	var age := elapsed-pulse
	if age<0.55:
		draw_arc(source,10+age*96,0,TAU,32,Color(1,0.89,0.53,1-age/0.55),5,true)
