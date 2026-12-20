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
		K.BRIDGE:
			for i in 5:
				_box(3+i*12,28,10,14,WOOD)
			for x in [9,55]:
				_box(x-3,12,6,40,GOLD)
			draw_arc(Vector2(32,4),27,0.55,2.59,24,INK,3,true)
		K.OIL:
			for i in 3:
				var h := 36-8*i
				_box(4+20*i,50-h,16,h,GOLD)
				_box(7+20*i,44-h,10,6,WOOD)
		K.FERRY,K.SHADOW:
			_shape([Vector2(4,38),Vector2(60,38),Vector2(48,53),Vector2(16,53)],WOOD)
			_box(29,6,4,32,INK)
			_shape([Vector2(35,9),Vector2(55,33),Vector2(35,33)],MILK if kind==K.FERRY else JADE)
			if kind==K.SHADOW: _dot(14,15,9,GOLD)
		K.FLASH,K.COMPARE:
			_box(6,8,40,36,MILK)
			_dot(23,24,10,GOLD if kind==K.FLASH else RED)
			draw_line(Vector2(40,37),Vector2(56,53),INK,7,true)
			draw_arc(Vector2(33,30),16,0,TAU,32,JADE,5,true)
		K.CAST:
			for i in 3:
				_box(11+i*17,29,7,24,WOOD)
				_dot(14+i*17,22+5*(i%2),10,[RED,GOLD,JADE][i])
		K.CLASSIC,K.MIRROR,K.TIDAL:
			for i in 3:
				_dot(12+i*20,31+(8*(i%2) if kind==K.TIDAL else 0),10,[GOLD,RED,SKY][kind-K.CLASSIC])
			if kind==K.MIRROR: draw_line(Vector2(32,9),Vector2(32,53),MILK,3,true)
		K.SPRINGS:
			for i in 5:
				_box(13,9+i*9,38,7,GOLD)
		K.PRINTS:
			for p in [Vector2(17,38),Vector2(45,23)]:
				_dot(p.x,p.y,10,WOOD)
				for i in 3: _dot(p.x-10+i*10,p.y-12-4*(i%2),5,WOOD)
		K.CHANNEL:
			_dot(32,32,24,SKY)
			for i in 8: draw_line(Vector2(32,32),Vector2(32,32)+Vector2.RIGHT.rotated(i*PI/4)*23,INK,3,true)
			_dot(32,32,8,GOLD)
