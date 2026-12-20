extends Node2D

const COLORS := ["#d84439","#609248","#e7a936","#3d92bb","#9974b5","#ed7442","#238579","#374e99","#f4bc50","#db5555","#65b590","#599fdc","#fff5cb","#bd91d5","#a3d2ee","#ffc449"]
const EDGE := Color("#603727")
var item := -1

func _shape(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,EDGE,2.2,true)

func _gem(p: Vector2, color: Color, radius := 5.0) -> void:
	draw_circle(p,radius+1.3,EDGE,true,-1,true)
	draw_circle(p,radius,color,true,-1,true)
	draw_circle(p-Vector2(1.5,1.5),radius*0.32,Color.WHITE,true,-1,true)

func _draw() -> void:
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
const POSES := {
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
	if id>=96:
		point = Vector2(pose.x,pose.y+(5 if id<98 else 0))
	elif id>=92:
		point += Vector2(8,5)
	return point-Vector2(125,105)
