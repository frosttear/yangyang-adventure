extends Control

enum Style { PAPER, LIGHTS, SPARKS, PAW, WATER }
const COLORS := [Color("ffca55"),Color("fc8670"),Color("80e4c2"),Color("ffedaa"),Color("93ceff"),Color("e8a6ed")]
var style := Style.PAPER
var elapsed := 0.0
var focus := Vector2(0.34,0.46)

static func start(host: Control,kind: Style,center := Vector2(0.34,0.46)) -> void:
	clear(host)
	var effect := new()
	effect.name = "VictoryEffect"
	effect.style = kind
	effect.focus = center
	effect.mouse_filter = MOUSE_FILTER_IGNORE
	effect.z_index = 200
	host.add_child(effect)
	effect.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

static func clear(host: Control) -> void:
	var previous := host.get_node_or_null("VictoryEffect")
	if previous:
		host.remove_child(previous)
		previous.queue_free()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed>=1.45:
		queue_free()
		return
	modulate.a = 1.0-smoothstep(0.92,1.44,elapsed)
	queue_redraw()

func _star(at: Vector2,r: float,c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at+Vector2(0,-r),at+Vector2(.21,-.21)*r,at+Vector2(.75,0)*r,at+Vector2(.21,.21)*r,
		at+Vector2(0,r),at+Vector2(-.21,.21)*r,at+Vector2(-.75,0)*r,at+Vector2(-.21,-.21)*r]),c)

func _stamp(at: Vector2) -> void:
	var scale_factor := 1.0+0.65*(1.0-smoothstep(0.0,0.18,elapsed))-0.12*exp(-pow((elapsed-0.18)/0.055,2))
	draw_set_transform(at,-0.21,Vector2.ONE*scale_factor)
	var ink := Color("bd4c33")
	draw_circle(Vector2.ZERO,54,Color("fff1cc"))
	draw_arc(Vector2.ZERO,49,0,TAU,48,ink,4,true)
	draw_circle(Vector2(0,12),17,ink)
	for side in [-1,1]:
		draw_circle(Vector2(11*side,17),10,ink)
		draw_circle(Vector2(10*side,-22),8,ink)
		draw_circle(Vector2(26*side,-7),7,ink)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var center := focus*size
	var span := minf(size.x,size.y)
	if style==Style.PAW: _stamp(center)
	# Deterministic spacing keeps effects independent of the next puzzle's random seed.
	for i in (48 if style==Style.PAPER else 26):
		var t := elapsed-(i%7)*0.044
		if style==Style.PAW: t -= 0.15
		if t<=0: continue
		var c: Color = COLORS[i%COLORS.size()]
		var f := fmod(i*0.618034,1.0)
		var r := 5.0+i%5
		match style:
			Style.PAPER:
				var side := 1 if i%2==0 else -1
				var x := (0.1+f*t*0.65)*size.x
				var y := (0.85-(1.7+(i%9)*0.12)*t+1.94*t*t)*size.y
				var at := Vector2(x if side==1 else size.x-x,y)
				var axis := Vector2.from_angle(i+t*7)*r
				draw_line(at-axis,at+axis,c,2+absf(sin(t*9+i))*6,true)
			Style.WATER:
				var at := Vector2(size.x*(0.08+0.6*f)+sin(t*6+i)*14,size.y*(1.04-t*(0.5+0.1*(i%6))))
				draw_circle(at,r*1.4,Color("72dff675"))
				draw_arc(at,r*1.4,0,TAU,20,Color("aaf2ff"),2,true)
				draw_circle(at-Vector2.ONE*r*0.48,2,Color.WHITE)
			Style.LIGHTS:
				var at := center+Vector2.from_angle(f*TAU)*span*(0.1+0.48*t)
				for k in 3: draw_circle(at,r*(3-k),Color(c,0.09+k*0.14))
				draw_circle(at,r*0.6,Color.WHITE)
			_:
				var at := center+Vector2.from_angle(f*TAU)*span*(0.12+0.23*t+0.03*(i%6))
				_star(at,r*(1.5+sin(10*t+i)),Color("ffcf54") if i%2 else Color("fffbd5"))
