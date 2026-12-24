extends "res://game/core/story_book.gd"

signal finished
signal round_won

# Permuting whole rows/columns or transposing preserves every solution.
const MODELS := [
	[["1003",-1],["2003",-1],["1002",-1]],
	[["100020003",-1]],
	[["010202103",6],["330120001",3],["302010103",6],["033012100",4],
	 ["023032100",4],["130002330",0],["020303103",6],["001230320",3]]
]
const WOOD := [Color("#305052"),Color("#e8bd76"),Color("#dd884b"),Color("#af5134")]
var rank := 0
var n := 2
var target := []
var stock := []
var fixed := -1
var blocks := []
var picked := 1
var history := []
var won := false
var sail := 0.0
var note := ""

func generate(_id: int) -> Array:
	n = 2 if rank==0 else 3
	var spec: Array = MODELS[rank].pick_random()
	var rows := range(n)
	var cols := range(n)
	rows.shuffle()
	cols.shuffle()
	var transpose := randi()%2==0
	var model := []
	fixed = -1
	for y in rows:
		for x in cols:
			var index: int = x*n+y if transpose else y*n+x
			if index==spec[1]: fixed = model.size()
			model.append(int(spec[0][index]))
	target = projection(model,n)
	stock = [model.count(0),model.count(1),model.count(2),model.count(3)]
	blocks = []
	blocks.resize(n*n)
	blocks.fill(0)
	if fixed>=0: blocks[fixed] = model[fixed]
	return [target,stock,fixed,blocks.duplicate()]

static func projection(model: Array, width: int) -> Array:
	var result := []
	result.resize(width*2)
	result.fill(0)
	for i in model.size():
		result[i%width] = maxi(result[i%width],model[i])
		result[width+i/width] = maxi(result[width+i/width],model[i])
	return result

func _resume(_detail: Vector2i) -> void:
	picked = _available()
	_refresh()

func _available() -> int:
	for h in range(1,4):
		if blocks.count(h)<stock[h]: return h
	return 0

func _cell(i: int) -> Rect2:
	var step := 360.0/n
	return Rect2(296+(i%n)*step,148+(i/n)*step,step-7,step-7)

func _refresh() -> void:
	for b in buttons.get_children():
		buttons.remove_child(b)
		b.queue_free()
	_button("回乐园",Rect2(1086,35,144,54),finished.emit)
	if won:
		_button("完成",Rect2(865,430,350,63),finished.emit,true)
	else:
		for i in blocks.size():
			_button("",_cell(i),_place.bind(i),false,true)
		for i in 3:
			var h := i+1
			var left: int = stock[h]-blocks.count(h)
			_choice("%d 层 × %d"%[h,left],Rect2(840+i*134,304,126,66),_select.bind(h),picked==h)
			buttons.get_child(-1).disabled = left==0
		_button("撤销",Rect2(840,434,126,63),_undo).disabled = not history
		_button("重来",Rect2(974,434,126,63),_reset)
		_button("提示",Rect2(1108,434,126,63),_hint)
	queue_redraw()

func _select(h: int) -> void:
	picked = h
	note = ""
	_refresh()

func _place(i: int) -> void:
	if won: return
	if i==fixed:
		note = "这块木头固定在船底。"
		queue_redraw()
		return
	if not blocks[i] and not picked:
		note = "先点一块木头把它收回。"
		queue_redraw()
		return
	history.append(blocks.duplicate())
	if blocks[i]:
		picked = blocks[i]
		blocks[i] = 0
	else:
		blocks[i] = picked
		picked = _available()
	note = ""
	won = not _available() and projection(blocks,n)==target
	_play(LATCH if won else CLICK)
	if won:
		round_won.emit()
		create_tween().tween_method(_sail,0.0,1.0,3.5)
	elif not picked: note = "还有影子没对上，点木块收回。"
	_refresh()

func _sail(t: float) -> void:
	sail = t
	queue_redraw()

func _undo() -> void:
	if not history: return
	blocks = history.pop_back()
	picked = _available()
	note = ""
	_refresh()

func _reset() -> void:
	if not history: return
	blocks = history.front()
	history.clear()
	picked = _available()
	note = ""
	_refresh()

func _hint() -> void:
	note = "最高的木块只能在两道高影交点。" if rank<2 else "矮木块也能藏在高影后面。"
	queue_redraw()

func _bars(center: Vector2,goal: int,actual: int) -> void:
	var ink := FLOW if goal==actual else (GOLD if actual<goal else Color("#ff8670"))
	for h in 3:
		var r := Rect2(center+Vector2(-26,-h*20),Vector2(52,17))
		if h<actual: draw_rect(r,ink)
		if h<goal: draw_rect(r,PAPER,false,2)
	_label(str(goal),center+Vector2(30,8),30,25,ink)

const FLOW := Color("#86e3cd")

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,548),Color("#32231d"))
	_panel(Rect2(18,16,782,516),Color("#153d42"))
	_panel(Rect2(816,16,444,516),PAPER)
	_label("消失的船影",Vector2(825,74),252,32,TEAL)
	if won:
		_finish_picture()
		return
	_label("正面看每列",Vector2(70,84),200,25,PAPER)
	_label("侧面看每行",Vector2(39,137),200,25,PAPER)
	var live := projection(blocks,n)
	for i in n:
		_bars(Vector2(_cell(i).get_center().x-12,98),target[i],live[i])
		_bars(Vector2(179,_cell(i*n).get_center().y+10),target[n+i],live[n+i])
	for i in blocks.size():
		var r := _cell(i)
		var c := r.get_center()
		_panel(r,Color("#486665") if i!=fixed else Color("#84673f"),12)
		if not blocks[i]:
			draw_circle(c,5,Color("#91aaa1"))
			continue
		var h: int = blocks[i]
		for k in h:
			var pos := c+Vector2(-34,(h-1)*11-k*22-9)
			_panel(Rect2(pos+Vector2(0,4),Vector2(68,21)),INK,4)
			_panel(Rect2(pos,Vector2(68,20)),WOOD[h],4)
			draw_line(pos+Vector2(6,4),pos+Vector2(61,4),Color("#ffffff65"),2)
		if i==fixed: _label("固定",c+Vector2(-49,51),98,18,PAPER)
	draw_multiline_string(FONT,Vector2(841,136),"白框是要拼出的船影。每行、每列只看最高的木块。影子对上会变绿。\n选好高度，点空格放下，再点收回。所有木块都要用上。",HORIZONTAL_ALIGNMENT_LEFT,388,23,-1,INK,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
	_label(note,Vector2(826,410),424,21,TEAL)

func _finish_picture() -> void:
	_label("灯塔亮了！",Vector2(832,218),405,34,TEAL)
	_label("小船顺着光，向远方出发了。",Vector2(830,273),415,24)
	var lamp := Vector2(696,170)
	var ray := 100*sin(sail*PI)
	draw_colored_polygon(PackedVector2Array([lamp,Vector2(45,66+ray),Vector2(45,208+ray)]),Color("#ffda8b27"))
	for radius in [84,65,48,32]:
		draw_circle(lamp,radius,Color("#ffdb791e"))
	for i in 4:
		var y := 306-i*30
		var w := 38-i*5
		draw_colored_polygon(PackedVector2Array([Vector2(696-w,y+30),Vector2(696+w,y+30),Vector2(691+w,y),Vector2(701-w,y)]),WOOD[3] if i%2 else PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(661,155),Vector2(696,127),Vector2(731,155)]),WOOD[2])
	draw_rect(Rect2(678,155,36,31),GOLD)
	draw_rect(Rect2(668,184,56,6),INK)
	draw_circle(lamp,11,PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(614,337),Vector2(649,312),Vector2(675,318),Vector2(717,308),Vector2(771,337)]),Color("#456567"))
	for i in 39:
		var p := Vector2(45+fmod(i*119-sail*140+670,670),342+(i%7)*24)
		draw_line(p,p+Vector2(41,0),Color("#79bbad"),4,true)
	draw_set_transform(Vector2(180+376*sail,341+sin(sail*TAU*3)*4),sin(sail*TAU*3)*0.04,Vector2.ONE*(1.15-sail*0.48))
	draw_colored_polygon(PackedVector2Array([Vector2(-132,-18),Vector2(147,-18),Vector2(92,30),Vector2(-90,30)]),WOOD[2])
	draw_line(Vector2(0,-18),Vector2(0,-225),WOOD[1],7)
	for side in [-1,1]:
		var cloth := PackedVector2Array([Vector2(8*side,-30),Vector2(8*side,-212 if side<0 else -171)])
		for j in range(1,13):
			var t := j/12.0
			cloth.append(Vector2(side*(8+105*t+sin(t*PI)*18*sail),lerpf(-212 if side<0 else -171,-30,t)))
		draw_colored_polygon(cloth,PAPER if side<0 else GOLD)
