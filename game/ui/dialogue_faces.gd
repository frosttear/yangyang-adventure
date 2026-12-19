extends RefCounted

const FONT := preload("res://assets/ui/town-ui.otf")
const MOUSE := preload("res://assets/market/mouse_4.png")
const BASE := {
	"Gakki":[preload("res://assets/shared/gakki.png"),Rect2(0,0,192,192)],
	"羊羊":[preload("res://assets/characters/idle_0.png"),Rect2(123,37,97,97)],
	"仔仔":[preload("res://assets/characters/point_0.png"),Rect2(111,10,112,112)],
	"枫叶":[preload("res://assets/market/maple_4.png"),Rect2(54,17,142,142)],
	"兔子":[preload("res://assets/market/delivery/rabbit-idle.png"),Rect2(35,90,178,178)],
	"小鼠":[MOUSE,Rect2(62,15,142,142)],
	"小老鼠":[MOUSE,Rect2(62,15,142,142)],
	"奶奶":[preload("res://assets/shared/granny.svg"),Rect2(0,0,96,96)]
}
# Chapter sheets stay in their downloaded packs, including on chapter replay.
const SHEETS := {
	"cast":{"喝喝":Rect2(120,15,235,235),"黑黑":Rect2(512,72,236,236),"兮兮":Rect2(962,35,218,218),"水獭":Rect2(1455,18,224,224)},
	"friends":{"喝喝":Rect2(146,0,366,366),"黑黑":Rect2(665,154,412,412),"兮兮":Rect2(68,617,400,400),"小老鼠":Rect2(668,642,483,483)},
	"otter_walk":{"水獭":Rect2(57,116,155,155)},
	"brother":{"哥哥":Rect2(0,0,192,192)},
	"sister":{"妹妹":Rect2(0,0,192,192)}
}

static func face(who: String, images: Dictionary) -> Array:
	for key in SHEETS:
		if images.has(key) and SHEETS[key].has(who):
			return [images[key],SHEETS[key][who]]
	return BASE.get(who,[])

static func speaker(line: String) -> String:
	return line.get_slice("「",0) if line.contains("「") else ""

static func width(line: String, images: Dictionary, pt: int) -> float:
	var size := FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	for part in line.split("　"):
		if not face(speaker(part),images).is_empty(): size += pt*1.8
	return size

static func badge(canvas: CanvasItem, portrait: Array, c: Vector2, d: float) -> void:
	var radius := d/2
	canvas.draw_circle(c,radius+1,Color("#ae7946"),true,-1,true)
	canvas.draw_circle(c,radius,Color("#fff3d5"),true,-1,true)
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var source: Rect2 = portrait[1]
	for i in 32:
		var direction := Vector2.from_angle(TAU*i/32)
		points.append(c+direction*radius)
		uv.append((source.get_center()+direction*source.size/2)/portrait[0].get_size())
	canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,portrait[0])

# Inline reply on wide cards, separate rows in narrow story panels.
static func paint(canvas: CanvasItem, images: Dictionary, text: String, at: Vector2, limit: float, pt: int, color: Color, centered := false) -> bool:
	if not text.contains("「"): return false
	var y := at.y
	for row in text.split("\n"):
		var natural := width(row,images,pt)
		var inline_reply := natural <= limit
		var x := at.x + (maxf(0,limit-natural)/2 if centered else 0.0)
		var height := FONT.get_height(pt)
		for part in row.split("　"):
			if not inline_reply: x = at.x
			var who := speaker(part)
			var portrait := face(who,images)
			var words := part
			if not portrait.is_empty():
				var d := pt*1.44
				badge(canvas,portrait,Vector2(x+d/2,y-pt*0.38),d)
				if inline_reply:
					x += pt*1.8
					if color.get_luminance() < 0.2:
						var name_width := FONT.get_string_size(who,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
						canvas.draw_string(FONT,Vector2(x,y),who,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,Color("#286358",color.a))
						x += name_width
						words = part.substr(who.length())
				else:
					# Only the first line needs room for the portrait.
					words = "　　"+part
			var w := at.x+limit-x
			var flags := TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND
			canvas.draw_multiline_string(FONT,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_LEFT,w,pt,-1,color,flags)
			if inline_reply:
				x += FONT.get_string_size(words+"　",HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
			else:
				y += maxf(height,FONT.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,w,pt,-1,flags).y)
		if inline_reply: y += height
	return true
