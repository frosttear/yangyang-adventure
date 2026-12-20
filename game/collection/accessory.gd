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

static func offset_for(id: int,mouth: Vector2) -> Vector2:
	var offset := Vector2(-27,-56) if id>=96 else Vector2(-32,8)
	return mouth+offset-Vector2(125,105)
