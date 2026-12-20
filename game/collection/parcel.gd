extends Node2D

var pack := 0

func _draw() -> void:
	var paper := Color(["#e2a565","#5599ac","#f4b549"][pack])
	var ribbon := Color(["#ae5032","#e4f2df","#af4436"][pack])
	var edge := Color("#593928")
	draw_set_transform(Vector2(0,83),0,Vector2(1,0.12))
	draw_circle(Vector2.ZERO,141,Color("#63372332"),true,-1,true)
	draw_set_transform(Vector2.ZERO,0)
	for r in [Rect2(-105,-42,210,121),Rect2(-114,-71,228,44)]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(9)
		box.bg_color = paper
		box.border_color = edge
		box.set_border_width_all(3)
		draw_style_box(box,r)
		draw_rect(Rect2(-16,r.position.y+3,32,r.size.y-6),ribbon)
		draw_line(r.position+Vector2(10,6),Vector2(r.end.x-10,r.position.y+6),Color("#ffffff70"),3)
	draw_rect(Rect2(-102,-27,204,9),Color("#401d1230"))
	for side in [-1,1]:
		draw_set_transform(Vector2(29*side,-84),side*-0.4,Vector2(1,0.48))
		draw_circle(Vector2.ZERO,29,edge,false,16,true)
		draw_circle(Vector2.ZERO,29,ribbon,false,11,true)
	draw_set_transform(Vector2(0,-26),0)
	draw_circle(Vector2.ZERO,31,edge,true,-1,true)
	draw_circle(Vector2.ZERO,28,Color("#ffdd85"),true,-1,true)
	draw_circle(Vector2(0,7),11,edge,true,-1,true)
	for x in [-15,-6,6,15]:
		draw_circle(Vector2(x,-13+abs(x)*0.55),4.5,edge,true,-1,true)
