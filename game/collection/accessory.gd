extends Node2D

const COLORS := ["#d84439","#609248","#e7a936","#3d92bb","#9974b5","#ed7442","#238579","#374e99","#f4bc50","#db5555","#65b590","#599fdc","#fff5cb","#bd91d5","#a3d2ee","#ffc449"]
const EDGE := Color("#603727")
const Catalog := preload("res://game/collection/catalog.gd")
var item := -1

func place(animation: StringName, frame: int, flip: bool) -> void:
	var direction := -1.0 if flip else 1.0
	rotation = PHOTO_TILT[frame]*direction if animation==&"photo" and item<110 else 0.0
	position = offset_for(item,animation,frame)*Vector2(direction,1)
	scale = Vector2(direction,1)
	if item>=110:
		scale *= 0.92 if animation!=&"crawl" else 0.8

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

func _ear() -> void:
	draw_arc(Vector2(0,-3),5,0,TAU,16,EDGE,3,true)
	draw_arc(Vector2(0,-3),5,0,TAU,16,Color("#efbd67"),1.5,true)
	match item:
		106:
			for side in [-1,1]:
				draw_line(Vector2.ZERO,Vector2(side*5,9),Color("#50703f"),2,true)
				_gem(Vector2(side*5,10),Color("#e64843"),4.5)
		107:
			_shape([Vector2(0,0),Vector2(7,9),Vector2(0,17),Vector2(-7,9)],Color("#4cacc8"))
			draw_line(Vector2(-3,8),Vector2(0,4),Color.WHITE,2,true)
		108:
			for i in 5: _gem(Vector2(0,4)+Vector2.from_angle(i*TAU/5)*6,Color("#fff7df"),3.6)
			_gem(Vector2(0,4),Color("#ffbf36"),3.8)
		109:
			_star(Vector2(0,8),10)

func _bag() -> void:
	var cloth := Color(["#bc7141","#63906b","#b94336","#344882","#bb6348","#457d9c"][item-110])
	var trim := Color("#e6af65")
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

func _draw() -> void:
	if item>=106 and item<110:
		_ear()
		return
	if item>=110 and item<Catalog.COUNT:
		_bag()
		return
	if item<84 or item>=100: return
	var n := item-84
	var cloth := Color(COLORS[n])
	var light := cloth.lightened(0.4)
	if n<8:
		if n<4:
			_shape([Vector2(-17,2),Vector2(-42,1),Vector2(-37,8),Vector2(-44,14),Vector2(-12,10)],cloth.darkened(0.15))
		else:
			_shape([Vector2(-19,2),Vector2(7,23),Vector2(20,2)],cloth)
			_gem(Vector2(7,13),Color("#ffd883"),3)
		_shape([Vector2(-22,-9),Vector2(-6,-3),Vector2(21,0),Vector2(20,8),Vector2(0,9),Vector2(-21,2)],cloth)
		draw_polyline([Vector2(-19,-5),Vector2(-6,0),Vector2(18,3)],light,2,true)
		if n<4: _gem(Vector2(-14,1),light)
	elif n<12:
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
# Photo frames have individual head, neck, ear and bag anchors in the 250×210 tile.
const PHOTO_DETAILS := [
	Vector4(116,54,107,121),Vector4(102,55,96,122),Vector4(123,111,87,113),
	Vector4(147,55,115,147),Vector4(151,109,96,128),Vector4(135,120,89,135)]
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
	if id>=110:
		point += Vector2(-66,0)
		if animation==&"jump" and frame in [1,2]: point.y += 22
		if animation==&"groom": point += Vector2(0,9)
		elif animation==&"crawl": point += Vector2(-4,-12)
		elif animation==&"run": point.y -= 7
	elif id>=106:
		point = Vector2(pose.x-25,pose.y+7)
	elif id>=96:
		point = Vector2(pose.x,pose.y+(5 if id<98 else 0))
	elif id>=92:
		point += Vector2(8,5)
	if animation==&"photo":
		var details: Vector4 = PHOTO_DETAILS[frame]
		if id>=110: point = Vector2(details.z,details.w)
		elif id>=106: point = Vector2(details.x,details.y)
	return point-Vector2(125,105)
