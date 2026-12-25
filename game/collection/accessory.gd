extends Node2D

const COLORS := ["#d84439","#609248","#e7a936","#3d92bb","#9974b5","#ed7442","#238579","#374e99","#f4bc50","#db5555","#65b590","#599fdc","#fff5cb","#bd91d5","#a3d2ee","#ffc449"]
const EDGE := Color("#603727")
const Catalog := preload("res://game/collection/catalog.gd")
static var dye_material: ShaderMaterial
var item := -1:
	set(value):
		if item==value: return
		item = value
		if item>84 and item<92:
			if not dye_material:
				dye_material = ShaderMaterial.new()
				dye_material.shader = preload("res://game/collection/scarf.gdshader")
			material = dye_material
		else:
			material = null
		set_process(_is_scarf() and pose_index<0)
		queue_redraw()

func _is_scarf() -> bool:
	return item>=84 and item<92

const SAIL := preload("res://assets/characters/sailor.png")
var drape := Vector2(-0.32,0.95)
var tip := drape
var tip_speed := Vector2.ZERO
var back_lift := 0.0
# Visible neck width below the muzzle, in sprite pixels. Exclude raised paws.
const COLLAR_WIDTH := {
	&"idle":[25.5,25,24,22,23,24],
	&"walk":[20,19,19,20,19],
	&"run":[16,17,18,17,15],
	&"jump":[19,18,20,15,15,19],
	&"swat":[21,20,18,16,19,21],
	&"groom":[21,18,17,17,17,20],
	&"crawl":[15,16,14,14,12,14],
}
var collar_width := 22.0
var swing := Vector2.ZERO
var pose_index := -1
var sleeve := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(delta: float) -> void:
	if pose_index>=0 or not _is_scarf() or not is_visible_in_tree() or not get_parent() is AnimatedSprite2D: return
	var actor := get_parent().get_parent() as CharacterBody2D
	var speed := actor.velocity if actor else Vector2.ZERO
	var side := signf(scale.x)
	# Keep spring state in world axes across facing changes. The free end
	# trails the knot, especially on landing and abrupt changes of direction.
	var target := Vector2(-side*0.34-speed.x/118,1.0-speed.y/270).normalized()
	if target.x*side>0: target = Vector2.DOWN
	if drape.distance_squared_to(target)+tip.distance_squared_to(target)<0.00001 and swing.length_squared()+tip_speed.length_squared()<0.0001:
		return
	var remaining := minf(delta,0.1)
	while remaining>0.0:
		var dt := minf(remaining,1.0/120)
		swing = (swing+(target-drape)*175*dt)*exp(-20*dt)
		drape += swing*dt
		tip_speed = (tip_speed+(drape-tip)*115*dt)*exp(-12*dt)
		tip += tip_speed*dt
		remaining -= dt
	queue_redraw()

func _tail_angle(vector: Vector2) -> float:
	var local := vector.rotated(-rotation)*scale.sign()
	local.x = minf(-0.18,local.x)
	return Vector2.LEFT.angle_to(local)

func _fabric(points: PackedVector2Array, region: Rect2) -> void:
	var uv := PackedVector2Array()
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
		uv.append((region.position+corner*region.size)/SAIL.get_size())
	var dye := Color(Color(COLORS[item-84]),0.5) if _is_scarf() and item!=84 else Color.WHITE
	draw_colored_polygon(points,dye,uv,SAIL)

func _scarf() -> void:
	var knot := Vector2(-15,-6)
	var worn := get_parent() is AnimatedSprite2D
	var base_angle := _tail_angle(drape) if worn else 0.0
	var tip_angle := _tail_angle(tip) if worn else 0.0
	var length := 4.25
	# The return band tucks behind the knot instead of ending on the chest.
	if worn:
		var back := shoulder
		_fabric([Vector2(-23,back),Vector2(-15,back-3),Vector2(-10,-6),Vector2(-19,-4)],Rect2(745,975,390,134))
	if item<88:
		var prev := knot
		var edge := Vector2(0,4.8)
		for i in 8:
			var t := (i+1)/8.0
			var tangent := Vector2.LEFT.rotated(lerpf(base_angle,tip_angle,t)*smoothstep(0.0,0.83,t))
			var next := prev+tangent*length
			var end := tangent.orthogonal()*4.8
			_fabric([next-end,prev-edge,prev+edge,next+end],Rect2(610+(7-i)*76,926,76,210))
			prev = next
			edge = end
	else:
		_bandana(worn)
	# Wrap the knot up the shoulder, keeping the front edge under the chin.
	var top := Vector2(-24,-21)
	var bottom := Vector2(-26,-2)
	for i in 12:
		var u := (i+1)/12.0
		var lift := 12.0*(1.0-u)*(1.0-u)
		# Fold the dangling corner under the jaw, leaving the knot fixed.
		var wrap := smoothstep(0.54,1.0,u)
		var inset := (20.5-collar_width)*wrap
		var a := Vector2(-24+46*u-inset,-9-lift+5*wrap)
		var b := Vector2(-26+48*u-inset-3*wrap,10-lift-3*wrap)
		_fabric([top,a,b,bottom],Rect2(590.0*i/12,920,590.0/12,240))
		top = a
		bottom = b

# The lower fold follows the breastbone rather than the centre of the collar.
# Shorten it when a paw rises, or the chest flattens against the ground.
const CHEST := {
	&"idle":[Vector2(6,22),Vector2(6,22),Vector2(6,21),Vector2(5,21),Vector2(5,21),Vector2(6,22)],
	&"walk":[Vector2(5,21),Vector2(4,20),Vector2(2,19),Vector2(4,20),Vector2(3,19)],
	&"run":[Vector2(-2,17),Vector2(0,19),Vector2(-1,18),Vector2(-3,17),Vector2(-3,17)],
	&"jump":[Vector2(2,20),Vector2(3,16),Vector2(3,16),Vector2(-3,19),Vector2(-3,19),Vector2(4,21)],
	&"swat":[Vector2(5,22),Vector2(5,21),Vector2(3,18),Vector2(2,16),Vector2(3,19),Vector2(5,22)],
	&"groom":[Vector2(6,20),Vector2(4,17),Vector2(3,16),Vector2(3,16),Vector2(4,17),Vector2(6,20)],
	&"crawl":[Vector2(-4,15),Vector2(-4,15),Vector2(-4,15),Vector2(-4,15),Vector2(-4,15),Vector2(-4,15)],
}
const SHOULDER := {
	&"idle":[-21,-22,-23,-24,-23,-22], &"walk":[-26,-25,-24,-24,-24],
	&"run":[-28,-25,-25,-27,-27], &"jump":[-23,-17,-18,-28,-27,-23],
	&"swat":[-22,-27,-27,-29,-21,-22], &"groom":[-26,-28,-28,-30,-28,-26],
	&"crawl":[-24,-24,-24,-24,-24,-24]
}
var shoulder := -25.0
var chest := Vector2(5,23)

func _bandana(worn: bool) -> void:
	var fall := tip.rotated(-rotation)*scale.sign() if worn else Vector2.DOWN
	var swing_room := clampf((chest.y-12)/8.0,0.1,1.0)
	var point := chest + Vector2(clampf(fall.x,-1,0.35)*4,clampf(fall.y-0.8,-1,0.4)*3)*swing_room
	var left := Vector2(-19,-6)
	var right := Vector2(collar_width-2,-1)
	var edge := PackedVector2Array()
	var uv := PackedVector2Array()
	var stitches := PackedVector2Array()
	for i in 13:
		var t := i/6.0
		var p := left.bezier_interpolate(Vector2(-15,6),point+Vector2(-6,-3),point,t) if i<=6 else point.bezier_interpolate(point+Vector2(5,-1),right+Vector2(0,9),right,t-1)
		edge.append(p)
		stitches.append(p.lerp(Vector2(0,0),0.18))
		uv.append(Vector2(758+213*t,982+95*(1-absf(t-1)))/SAIL.get_size())
	var cloth := Color(COLORS[item-84])
	draw_colored_polygon(edge,Color(cloth,0.5),uv,SAIL)
	draw_polyline(edge,cloth.darkened(0.36),1.25,true)
	# A soft crease under the rolled neck; leave room for the chin.
	draw_polyline([left,Vector2(-6,7),Vector2(5,9),right],Color("#39180748"),3,true)
	for i in range(2,11,2):
		draw_line(stitches[i],stitches[i+1],Color("#fff1c4be"),1,true)
	if chest.y>=16:
		_gem(point.lerp(Vector2(0,3),0.42),Color("#ffd883"),1.9)

func _sailor() -> void:
	# Keep the ribbed hem straight and bend only the sleeve below the shoulder.
	for col in 3:
		var left := _seam(col,0)
		var right := _seam(col+1,0)
		for i in 6:
			var t := (i+1)/6.0
			var a := _seam(col,t)
			var b := _seam(col+1,t)
			_fabric([left,right,b,a],Rect2(90+col*1120.0/3,100+i*115,1120.0/3,115))
			left = a
			right = b

func _seam(col: int,t: float) -> Vector2:
	var shift := sleeve*smoothstep(0.46,0.94,t)
	if col==3:
		var cuff := 29 if pose_index>=0 else 55
		return Vector2(9+shift-14*(1-t),-20+cuff*t)
	var lift := back_lift*(1.0-smoothstep(0.3,0.76,t))
	# Taper the ribbing towards the waist without shortening the sleeve.
	var taper: float = [10.0,7.0,1.0][col]
	var tuck := taper*smoothstep(0.30,0.75,t)*(0.5 if pose_index>=0 else 1.0)
	return Vector2(-75+col*28+shift*col/2,-46+88*t-lift-tuck)

var paired_hat := -1

func match_headwear(ids: Array) -> void:
	paired_hat = -1
	if item<96 or item>=100: return
	for id in ids:
		if id>=106 and id<110:
			paired_hat = id
			return

func place(animation: StringName, frame: int, flip: bool) -> void:
	if _is_scarf() and animation!=&"photo":
		var width: float = COLLAR_WIDTH[animation][frame]
		if shoulder!=SHOULDER[animation][frame]:
			shoulder = SHOULDER[animation][frame]
			queue_redraw()
		if item>=88 and chest!=CHEST[animation][frame]:
			chest = CHEST[animation][frame]
			queue_redraw()
		if width!=collar_width:
			collar_width = width
			queue_redraw()
	var photo := frame if animation==&"photo" else -1
	if photo>=0 and (_is_scarf() or item>=110) and (scale.x<0)!=flip: queue_redraw()
	if pose_index!=photo:
		pose_index = photo
		set_process(_is_scarf() and photo<0)
		queue_redraw()
	if item==116:
		# Follow the near foreleg, never the paw visible behind it.
		var bend := -14.0
		var lift := 0.0
		match animation:
			&"walk": bend = [-19.0,-6.0,-15.0,-5.0,-15.0][frame]
			&"run":
				bend = [-16.0,0.0,11.0,-13.0,-18.0][frame]
				lift = [7.0,3.0,0.0,7.0,6.0][frame]
			&"jump":
				bend = [-19.0,3.0,9.0,11.0,6.0,-12.0][frame]
				lift = [10.0,1.0,0.0,3.0,-3.0,0.0][frame]
			&"groom":
				bend = -20.0
				lift = 6.0
			&"photo": bend = 0.0
			&"swat": bend = [-14.0,-14.0,-12.0,-4.0,-12.0,-14.0][frame]
		if bend!=sleeve or lift!=back_lift:
			sleeve = bend
			back_lift = lift
			queue_redraw()
	var direction := -1.0 if flip else 1.0
	rotation = PHOTO_TILT[frame]*direction if animation==&"photo" and item<110 else 0.0
	position = offset_for(item,animation,frame)*Vector2(direction,1)
	scale = Vector2(direction,1)
	z_index = 0 if item>=Catalog.CLOTHES else (1 if item>=110 else 2)
	if item>=Catalog.CLOTHES:
		var axis: Vector2 = offset_for(84,animation,frame)+Vector2(125,105)-WAIST[animation][frame]
		rotation = axis.angle()*direction
		scale = Vector2(direction*axis.length()/70.0,0.78 if animation in [&"photo",&"crawl"] else 1.0)
		if photo>=0 and item==116:
			# The lifted paw, curled belly and sleeping muzzle need separate fits.
			var fit: Vector4 = PHOTO_FIT[photo]
			position += Vector2(fit.x*direction,fit.y)
			rotation = fit.z*direction
			scale = Vector2(direction*fit.w,0.85 if photo<4 else 0.74)
	elif item>=110:
		scale *= 0.75 if animation in [&"photo",&"crawl"] else 0.83
		var anchors: Vector4 = SLING[animation][frame]
		var end := Vector2(anchors.z-anchors.x,anchors.w-anchors.y)/scale.y
		var back := Vector2(9,-BACK_DROP[animation][frame])/scale.y
		if end!=strap_end or back!=strap_back:
			strap_end = end
			strap_back = back
			queue_redraw()
	elif item>=106:
		if animation==&"groom": rotation = 0.12*direction
		if animation==&"jump" and frame==1: scale *= 0.88
	elif paired_hat>=0:
		# Wear the crown as a pin on the free side of the hat.
		z_index = 3
		position = offset_for(paired_hat,animation,frame)*Vector2(direction,1)
		position += Vector2(14*direction,-5 if paired_hat<108 else 4).rotated(rotation)
		scale *= 0.43
	elif _is_scarf() and photo>=0:
		var fit: Rect2 = (KNIT if item<88 else BIB)[photo]
		position = (fit.get_center()-Vector2(125,105))*Vector2(direction,1)
		rotation = PHOTO_TURN[photo]*direction
	elif _is_scarf():
		position += Vector2(-2*direction,2)

const PHOTO_FIT := [
	Vector4(6,6,-0.97,0.80),Vector4(7,7,-0.99,0.80),
	Vector4(-6,-5,0.53,0.96),Vector4(1,13,-0.73,0.83),
	Vector4(-9,-6,0.15,0.91),Vector4(-20,-17,0.08,0.74)]
# Hand-painted photo layers in the same 250x210 coordinates as the cat.
const PHOTO_SCARVES := preload("res://assets/characters/photo_scarves.png")
const PHOTO_TURN := [0.0,0.0,0.0,0.85,0.0,0.68]
const KNIT := [
	Rect2(104,85,64,52), Rect2(93,82,64,52), Rect2(95,136,65,34),
	Rect2(110,90,55,48), Rect2(120,129,55,32), Rect2(94,132,47,34)]
const BIB := [
	Rect2(105,85,63,54), Rect2(94,82,63,54), Rect2(98,135,63,37),
	Rect2(111,92,53,47), Rect2(120,128,56,36), Rect2(94,132,47,34)]
const CHIN := [
	[113,72,120,86,130,94,145,97,157,94,165,90,175,79,175,55],
	[102,72,110,87,124,96,137,96,150,91,161,81,164,58],
	[116,129,123,141,138,148,152,149,169,143,175,116],
	[132,91,134,100,148,109,166,114,178,109,180,85],
	[132,124,139,132,151,139,168,142,178,139,191,130,191,117],
	[125,117,126,129,133,139,142,149,160,155,173,143,174,120]]

func _photo_scarf() -> void:
	var i := pose_index
	var bib := item>=88
	var size: Vector2 = (BIB if bib else KNIT)[i].size
	# Each cell has four pixels of padding. Use only the painted height.
	var height: int = ([172,171,83,180,110,107] if bib else [171,163,80,157,88,96])[i]
	var source := Rect2(i%3*192+4,i/3*192+4+(384 if bib else 0),184,height)
	var tint := Color(COLORS[item-84],0.5) if item!=84 else Color.WHITE
	draw_texture_rect_region(PHOTO_SCARVES,Rect2(-size/2,size),source,tint)

func _shape(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,EDGE,2.2,true)

func _gem(p: Vector2, color: Color, radius := 5.0) -> void:
	draw_circle(p,radius+1.3,EDGE,true,-1,true)
	draw_circle(p,radius,color,true,-1,true)
	draw_circle(p-Vector2(1.5,1.5),radius*0.32,Color.WHITE,true,-1,true)

func _star(p: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(p+Vector2.from_angle(i*PI/5-PI/2)*radius*(1 if i%2==0 else 0.5))
	_shape(points,Color("#ffdc76"))

const HATS := preload("res://assets/characters/headwear.png")
# Atlas coordinates before the mobile texture import size limit.
const HAT_REGIONS := [
	Rect2(43,151,544,365),Rect2(625,171,600,409),
	Rect2(58,800,511,244),Rect2(673,800,507,246)]
const HAT_RECTS := [
	Rect2(-28,-27,52,35),Rect2(-33,-24,57,39),
	Rect2(-34,-7,62,30),Rect2(-31,-8,60,29)]

func _headwear() -> void:
	var index := item-106
	var src: Rect2 = HAT_REGIONS[index]
	var ratio := HATS.get_size()/1254.0
	var dest: Rect2 = HAT_RECTS[index]
	if not get_parent() is AnimatedSprite2D:
		dest.position = -dest.size/2
	draw_texture_rect_region(HATS,dest,Rect2(src.position*ratio,src.size*ratio))

# Bag centre and the top of the strap on the near shoulder, in sprite pixels.
const SLING := {
	&"idle":[Vector4(103,119,144,86),Vector4(103,117,145,84),Vector4(103,116,144,83),Vector4(103,117,144,84),Vector4(103,119,145,86),Vector4(103,116,144,83)],
	&"walk":[Vector4(102,121,143,90),Vector4(102,124,142,94),Vector4(102,121,144,90),Vector4(102,124,143,94),Vector4(102,121,144,90)],
	&"run":[Vector4(106,124,146,96),Vector4(101,125,141,98),Vector4(99,131,151,103),Vector4(110,120,151,93),Vector4(108,121,150,94)],
	&"jump":[Vector4(109,132,142,95),Vector4(109,108,144,69),Vector4(107,117,146,83),Vector4(104,103,154,91),Vector4(114,118,156,101),Vector4(102,118,144,85)],
	&"swat":[Vector4(103,119,144,86),Vector4(103,117,143,84),Vector4(104,120,146,92),Vector4(104,125,142,98),Vector4(103,119,143,88),Vector4(103,117,145,84)],
	&"groom":[Vector4(107,136,140,98),Vector4(107,136,140,98),Vector4(107,136,140,98),Vector4(107,136,140,98),Vector4(107,136,140,98),Vector4(107,136,140,98)],
	&"crawl":[Vector4(107,128,153,106),Vector4(107,127,153,105),Vector4(107,126,153,104),Vector4(107,129,153,107),Vector4(107,126,153,104),Vector4(107,129,153,107)],
	&"photo":[Vector4(107,134,121,97),Vector4(96,134,112,98),Vector4(86,121,121,129),Vector4(95,138,140,151),Vector4(94,134,130,116),Vector4(85,137,123,120)]
}
# Vertical distance from the pouch to the curved back where the strap wraps away.
const BACK_DROP := {
	&"idle":[35,35,35,34,37,37], &"walk":[35,33,34,32,35],
	&"run":[40,30,32,41,40], &"jump":[39,28,30,33,29,31],
	&"swat":[36,37,34,35,30,36], &"groom":[37,37,37,37,37,37],
	&"crawl":[39,41,39,40,38,40], &"photo":[33,33,32,-18,22,27]
}
var strap_end := Vector2.ZERO
var strap_back := Vector2.ZERO

func _strap() -> void:
	for rear in [true,false]:
		var path := PackedVector2Array()
		var start := Vector2(-15 if rear else 15,10 if pose_index==3 else -10)
		var end := strap_back if rear else strap_end
		for i in 13:
			var t := i/12.0
			path.append(start.lerp(end,t)+Vector2(3,3)*sin(t*PI))
		draw_polyline(path,EDGE,7,true)
		draw_polyline(path,Color("#bd8050"),4.5,true)
		draw_polyline(path,Color("#ffdc92"),1.2,true)

func _bag() -> void:
	var cloth := Color(["#bc7141","#63906b","#b94336","#344882","#bb6348","#457d9c"][item-110])
	var trim := Color("#e6af65")
	if get_parent() is AnimatedSprite2D:
		_strap()
	else:
		draw_polyline([Vector2(-10,-14),Vector2(-10,-22),Vector2(8,-22),Vector2(10,-13)],EDGE,6,true)
		draw_polyline([Vector2(-10,-14),Vector2(-10,-22),Vector2(8,-22),Vector2(10,-13)],trim,3,true)
	_shape([Vector2(-22,-16),Vector2(19,-16),Vector2(22,12),Vector2(16,18),Vector2(-16,18),Vector2(-22,12)],cloth.darkened(0.14))
	_shape([Vector2(-22,-16),Vector2(19,-16),Vector2(21,-5),Vector2(0,5),Vector2(-22,-4)],cloth.lightened(0.18))
	draw_line(Vector2(-16,13),Vector2(15,13),trim,1.6,true)
	if item==115:
		for i in 6:
			var ray := Vector2.UP.rotated(i*TAU/6)
			draw_line(Vector2.ZERO,ray*11,Color.WHITE,2.2,true)
			for side in [-1,1]:
				draw_line(ray*6,ray*6+ray.rotated(side*0.8)*4,Color.WHITE,1.6,true)
	elif item==114:
		draw_circle(Vector2(0,4),5,Color("#ffdda0"),true,-1,true)
		for x in [-7,-2,3,8]:
			draw_circle(Vector2(x,-6 if abs(x)<5 else -3),2.3,Color("#ffdda0"),true,-1,true)
	elif item==113: _star(Vector2(0,2),10)
	elif item==112:
		draw_rect(Rect2(-11,-4,22,14),EDGE)
		draw_rect(Rect2(-10,-3,20,12),Color("#fff1d2"))
		draw_polyline([Vector2(-10,-3),Vector2(0,4),Vector2(10,-3)],EDGE,1.5,true)
	else:
		for x in ([-11,10] if item==111 else [0]):
			draw_rect(Rect2(x-3,-12,6,21),trim)
			_gem(Vector2(x,4),Color("#ffd568"),3)

# Waist centres in the same sprite coordinates as POSES. The shirt runs
# from here to the collar, shortening as the cat curls up.
const WAIST := {
	&"idle":[Vector2(88,113),Vector2(88,112),Vector2(88,111),Vector2(88,112),Vector2(88,113),Vector2(88,111)],
	&"walk":[Vector2(87,116),Vector2(88,118),Vector2(87,115),Vector2(87,118),Vector2(87,115)],
	&"run":[Vector2(92,120),Vector2(88,122),Vector2(81,128),Vector2(96,110),Vector2(93,116)],
	&"jump":[Vector2(99,139),Vector2(91,121),Vector2(91,126),Vector2(91,97),Vector2(103,108),Vector2(87,112)],
	&"swat":[Vector2(89,111),Vector2(88,110),Vector2(89,114),Vector2(90,119),Vector2(89,115),Vector2(89,111)],
	&"groom":[Vector2(107,142),Vector2(107,142),Vector2(107,142),Vector2(107,142),Vector2(107,142),Vector2(107,142)],
	&"crawl":[Vector2(96,129),Vector2(96,128),Vector2(96,127),Vector2(96,130),Vector2(96,126),Vector2(96,130)],
	&"photo":[Vector2(114,150),Vector2(104,149),Vector2(93,104),Vector2(93,134),Vector2(93,136),Vector2(102,143)]
}

func _shirt() -> void:
	var style := item-Catalog.CLOTHES
	var fabric := Color(["#3977a0","#c64c56","#478166","#48447e"][style])
	var trim := Color(["#ffedc7","#ffbbad","#ffd572","#f4c363"][style])
	var hem := -78 if style==3 else -70
	_shape([Vector2(hem,-22),Vector2(-61,-27),Vector2(-49,-29),Vector2(-32,-29),Vector2(-18,-26),
		Vector2(-9,-12),Vector2(11,1),Vector2(8,15),Vector2(0,21),Vector2(-14,20),
		Vector2(-26,26),Vector2(-46,25),Vector2(hem+9,23),Vector2(hem+3,21),Vector2(hem+6,6),Vector2(hem+5,-6)],fabric)
	_shape([Vector2(hem+3,13),Vector2(-41,18),Vector2(-20,16),Vector2(-28,25),Vector2(-46,25),Vector2(hem+3,21)],fabric.darkened(0.19))
	draw_polyline([Vector2(hem+5,-21),Vector2(hem+10,-2),Vector2(hem+7,20)],trim,4,true)
	draw_polyline([Vector2(-58,-22),Vector2(-38,-24),Vector2(-22,-22)],fabric.lightened(0.35),2,true)
	match style:
		0:
			for x in [-53,-40,-27]:
				draw_polyline([Vector2(x,-24),Vector2(x+4,-5),Vector2(x+3,20)],trim,5,true)
		1:
			for x in [-52,-38,-24]:
				for y in [-14,0,14]:
					draw_polyline([Vector2(x-3,y-2),Vector2(x,y+2),Vector2(x+3,y-2)],trim,2,true)
		2:
			for x in [-46,-25]:
				var center := Vector2(x,5 if x==-46 else -10)
				for i in 6: draw_circle(center+Vector2.from_angle(i*TAU/6)*6,3.6,Color.FLORAL_WHITE)
				_gem(center,trim,3)
		3:
			draw_circle(Vector2(-44,-4),11,trim)
			draw_circle(Vector2(-39,-8),10,fabric)
			for p in [Vector2(-60,7),Vector2(-27,-13),Vector2(-31,11)]: _gem(p,trim,2)
	if style<2:
		_shape([Vector2(-23,8),Vector2(-19,4),Vector2(-11,3),Vector2(-6,6),Vector2(1,24),Vector2(-4,28),Vector2(-15,31),Vector2(-23,21)],fabric)
		draw_line(Vector2(-16,26),Vector2(-1,22),trim,4,true)
	draw_polyline([Vector2(-18,-24),Vector2(-13,-12),Vector2(-4,-4),Vector2(10,2)],trim,5,true)
	_gem(Vector2(4,8),trim,3)

# Restore the near paw and curled tail from the original sprite above the fabric.
const FOREGROUND := [
	[],[],
	[[117,151,134,157,155,159,179,169,181,185,118,185]],
	[[130,120,136,114,150,112,162,121,158,137,146,138,134,130],
	 [87,154,102,136,112,133,122,141,116,155,97,166]],
	[[121,157,144,151,178,164,181,185,125,185]],
	[[59,155,92,168,111,168,123,160,130,164,129,180,99,185,63,178],
	 [123,134,135,145,158,151,179,140,178,164,161,168,137,162]]
]

func _foreground() -> void:
	if pose_index<0: return
	var atlas := preload("res://assets/characters/photo_poses.png")
	var start := Vector2(pose_index%3*250,pose_index/3*210)
	var inverse := transform.affine_inverse()
	var paths: Array = FOREGROUND[pose_index]
	if _is_scarf(): paths = paths + [CHIN[pose_index]]
	for path in paths:
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in range(0,path.size(),2):
			var pixel := Vector2(path[i],path[i+1])
			points.append(inverse*((pixel-Vector2(125,105))*scale.sign()))
			uv.append((start+pixel)/atlas.get_size())
		draw_colored_polygon(points,Color.WHITE,uv,atlas)

func _draw() -> void:
	if _is_scarf():
		if pose_index>=0: _photo_scarf()
		else: _scarf()
		_foreground()
		return
	if item==116:
		_sailor()
		_foreground()
		return
	if item>=Catalog.CLOTHES:
		_shirt()
		return
	if item>=106 and item<110:
		_headwear()
		return
	if item>=110 and item<Catalog.COUNT:
		_bag()
		if pose_index==3: _foreground()
		return
	if item<84 or item>=100: return
	var n := item-84
	var cloth := Color(COLORS[n])
	var light := cloth.lightened(0.4)
	if n<12:
		for d in [-1,1]:
			_shape([Vector2(0,0),Vector2(18*d,-11),Vector2(21*d,2),Vector2(17*d,12)],cloth)
			draw_line(Vector2(3*d,0),Vector2(13*d,2),light,3,true)
		_gem(Vector2.ZERO,Color("#ffda76"),6)
	elif n<14:
		for x in [-14,0,14]:
			var p := Vector2(x,abs(x)*0.23)
			for i in 5: _gem(p+Vector2.from_angle(TAU*i/5)*5,cloth,3.5)
			_gem(p,Color("#ffb74a"),3)
	else:
		_shape([Vector2(-15,5),Vector2(-20,-15),Vector2(-7,-7),Vector2(0,-21),Vector2(9,-6),Vector2(20,-15),Vector2(15,5)],cloth)
		draw_line(Vector2(-13,1),Vector2(13,1),light,3,true)
		_gem(Vector2(0,-6),Color("#e35441") if n==15 else Color("#4578b5"),4)

# Sprite-space anchors measured at the fur between the ears, and the collar.
# Each frame stores head x/y and neck x/y independently of the mouth.
const PHOTO_TILT := [-0.23,-0.31,-0.12,0.45,0.06,0.31]
const POSES := {
	&"photo":[Vector4(136,45,139,92),Vector4(126,44,128,91),Vector4(150,105,142,150),
		Vector4(169,50,145,93),Vector4(164,103,160,148),Vector4(161,116,148,156)],
	&"idle":[Vector4(183,53,165,105),Vector4(184,51,167,104),Vector4(180,50,163,103),Vector4(179,53,162,105),Vector4(183,51,166,104),Vector4(181,48,164,101)],
	&"walk":[Vector4(179,63,163,113),Vector4(176,68,160,117),Vector4(183,63,166,112),Vector4(179,68,161,118),Vector4(183,63,166,112)],
	&"run":[Vector4(184,76,164,122),Vector4(181,74,162,118),Vector4(195,82,174,125),Vector4(191,73,171,117),Vector4(193,73,173,118)],
	&"jump":[Vector4(177,74,158,119),Vector4(181,34,167,82),Vector4(191,51,168,95),Vector4(193,78,168,118),Vector4(193,84,172,127),Vector4(181,65,164,112)],
	&"swat":[Vector4(182,53,164,105),Vector4(182,56,163,107),Vector4(188,66,166,114),Vector4(184,73,165,121),Vector4(180,61,162,110),Vector4(186,51,166,104)],
	&"groom":[Vector4(181,66,161,117),Vector4(179,72,160,119),Vector4(179,73,160,120),Vector4(187,76,163,122),Vector4(183,71,161,119),Vector4(181,67,161,117)],
	&"crawl":[Vector4(194,90,174,138),Vector4(192,88,172,136),Vector4(192,86,172,134),Vector4(195,89,175,137),Vector4(195,86,175,134),Vector4(192,91,172,139)]
}

static func offset_for(id: int,animation: StringName,frame: int) -> Vector2:
	var pose: Vector4 = POSES[animation][frame]
	var point := Vector2(pose.z,pose.w)
	if id>=Catalog.CLOTHES: return point-Vector2(125,105)
	if id>=110:
		var sling: Vector4 = SLING[animation][frame]
		point = Vector2(sling.x,sling.y)
	elif id>=106:
		point = Vector2(pose.x-3,pose.y+1)
		if animation==&"photo":
			point += [Vector2(2,1),Vector2(2,1),Vector2.ZERO,Vector2(-2,18),Vector2(2,1),Vector2(-2,3)][frame]
	elif id>=96:
		point = Vector2(pose.x,pose.y+(5 if id<98 else 0))
	elif id>=92:
		point += Vector2(8,5)
	return point-Vector2(125,105)
