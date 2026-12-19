extends Control

# Small, resolution-independent illustrations for the collection. No level textures needed.
const K := preload("res://game/arcade/arcade_puzzles.gd").Kind
const INK := Color("#603b29")
const GOLD := Color("#ffc565")
const WOOD := Color("#d38449")
const RED := Color("#ce6248")
const JADE := Color("#429a86")
const SKY := Color("#85cbd2")
const MILK := Color("#fff6d9")
var kind: int

func _init(index: int) -> void:
	kind = index
	mouse_filter = MOUSE_FILTER_IGNORE

func _shape(points: PackedVector2Array, fill: Color) -> void:
	draw_colored_polygon(points,fill)
	points.append(points[0])
	draw_polyline(points,INK,2.5,true)

func _box(x: int,y: int,w: int,h: int,fill: Color) -> void:
	var area := Rect2(x,y,w,h)
	draw_rect(area,fill)
	draw_rect(area,INK,false,2.5,true)

func _dot(x: int,y: int,r: float,fill: Color) -> void:
	draw_circle(Vector2(x,y),r,INK,true,-1,true)
	draw_circle(Vector2(x,y),r-2,fill,true,-1,true)

func _draw() -> void:
	match kind:
		K.BOX:
			_box(10,12,44,42,WOOD)
			_box(15,17,34,32,GOLD)
			for sign_x in [-1,1]:
				draw_line(Vector2(32-15*sign_x,18),Vector2(32+15*sign_x,48),INK,6,true)
				draw_line(Vector2(32-15*sign_x,18),Vector2(32+15*sign_x,48),WOOD,3,true)
		K.PHOTO:
			_box(4,10,56,44,MILK)
			_box(9,15,46,29,SKY)
			for i in 3:
				var x := 17+15*i
				var y := 29 if i==1 else 34
				_shape([Vector2(x-8,y),Vector2(x-8,y-11),Vector2(x-2,y-6),
					Vector2(x+2,y-6),Vector2(x+8,y-11),Vector2(x+8,y),Vector2(x+4,y+6),
					Vector2(x-4,y+6)],[GOLD,MILK,WOOD][i])
				for dx in [-3,3]: draw_circle(Vector2(x+dx,y),1.4,INK)
		K.SIGN:
			_box(28,6,8,51,WOOD)
			_shape([Vector2(10,10),Vector2(48,10),Vector2(58,19),Vector2(48,28),Vector2(10,28)],GOLD)
			_shape([Vector2(6,41),Vector2(16,32),Vector2(53,32),Vector2(53,50),Vector2(16,50)],JADE)
			_dot(32,19,4,MILK)
			_dot(32,41,4,MILK)
		K.ICE:
			_box(15,20,32,15,RED)
			_box(12,14,10,20,GOLD)
			for x in [21,42]: _box(x,35,5,10,WOOD)
			draw_polyline([Vector2(7,47),Vector2(49,47),Vector2(58,38)],INK,8,true)
			draw_polyline([Vector2(7,47),Vector2(49,47),Vector2(58,38)],SKY,4,true)
		K.PRESS:
			_box(9,43,46,11,WOOD)
			_box(15,18,7,25,GOLD)
			_box(7,12,50,8,JADE)
			_dot(53,15,7,RED)
			_box(32,21,8,10,WOOD)
			_box(24,30,24,8,RED)
			_box(24,40,26,5,MILK)
		K.HANOI:
			_box(28,6,8,43,WOOD)
			for i in 3: _box(20-6*i,16+12*i,24+12*i,12,[GOLD,RED,JADE][i])
		K.RAIN:
			_shape([Vector2(6,24),Vector2(56,24),Vector2(48,44),Vector2(17,44)],WOOD)
			_box(5,20,54,7,GOLD)
			_dot(32,35,6,MILK)
			for x in [17,32,47]:
				draw_line(Vector2(x+3,6),Vector2(x,15),SKY,5,true)
			draw_line(Vector2(44,45),Vector2(53,55),SKY,6,true)
		K.POINTS:
			for rail in [[Vector2(32,56),Vector2(32,32),Vector2(10,9)],
					[Vector2(32,32),Vector2(54,9)]]:
				draw_polyline(rail,INK,12,true)
				draw_polyline(rail,GOLD,6,true)
			_dot(32,32,8,RED)
		K.RAIL:
			_box(10,14,44,28,JADE)
			_box(7,10,50,7,RED)
			for x in [15,34]: _box(x,21,14,12,MILK)
			for x in [19,45]: _dot(x,46,8,GOLD)
		K.HIDE:
			_box(9,10,46,44,INK)
			for x in [24,40]: _dot(x,33,5,MILK)
			for x in [7,45]: _box(x,13,12,42,RED)
			_box(5,8,54,9,GOLD)
		K.QUIET:
			_dot(32,48,7,WOOD)
			_shape([Vector2(10,44),Vector2(18,34),Vector2(20,20),Vector2(26,13),
				Vector2(38,13),Vector2(44,20),Vector2(46,34),Vector2(54,44)],GOLD)
			_dot(32,11,6,RED)
			draw_line(Vector2(25,22),Vector2(23,33),MILK,4,true)
