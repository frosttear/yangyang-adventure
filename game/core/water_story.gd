extends "res://game/core/story_book.gd"

# Each mechanism uses one byte of checkpoint data. Only the selected handle is transient.
enum Lock { SPRINGS, PRINTS, BOARDS, CHANNEL }
const CAPTIONS := ["铜簧的刻度","潮沙上的脚印","检修口的套板","岔口的水车"]
const NOTES := [
	"水獭「铜簧都在了，可哪一枚装哪儿呢？」\n\n每对相邻铜簧的圈数之和刻在下方。左端比右端短。",
	"哥哥「她从左上角一路走到右下角，没往回走。」\n\n岸边的数字是每行、每列的脚印数。浅色沙地被潮水冲过，深色水面没有脚印。",
	"枫叶「检修口底下水声真大。那四块板还压在上头呢。」\n\n一次只能搬最上面一块。宽板压在窄板上会滑下来。",
	"仔仔「船一到岔口就搁浅了。以前这三架水车转得飞快呢！」\n\n水从左岸流入，经过斜板就拐弯。三架水车和右岸出口都得有水。"]
const RULES := ["点两枚铜簧交换位置","轻点浅沙添减脚印，只能横竖相连","点起点和落点，套板都收进右架","点斜板换方向，浅蓝线是水流"]
const SUCCESS := ["四枚铜簧扣回了灯座。","脚印一直通向潮池。","检修口露出来了。","水流到了岔口，船浮起来了！"]
const SAND := [5,11,13,16,18,21,22,23]
const PRINTS := [0,1,6,10,15,17,19,20,24]
const ROWS := [2,1,2,4,4]
const COLS := [4,4,2,1,2]
const VANES := [0,3,5,9,10,11,12,14]
const WHEELS := [1,8,13]
const POWERS := [1,3,9,27]
const BRASS := Color("#efbc65")
const SEA := Color("#174954")
const FLOW := Color("#87ede1")
# The adventure uses the original layout and checkpoint encoding.
const STORY_LAYOUT := {sand=SAND, prints=PRINTS, rows=ROWS, cols=COLS, sums=[5,3,5], wheels=WHEELS, vanes=VANES}
var layout := STORY_LAYOUT.duplicate()
var initial_value := 0
var mechanism := -1
var value := 0
var picked := -1
var undo_steps: Array[int] = []
var lock_undo: Button
var notice := ""
var persist: Callable
var onward: Callable

func _process(_delta: float) -> void:
	if mechanism==Lock.CHANNEL and not journal.overlay.visible: queue_redraw()

func _open_lock(kind: int, data: int, save: Callable, done: Callable) -> void:
	mechanism = kind
	value = data
	persist = save
	onward = done
	picked = -1
	notice = ""
	undo_steps.clear()
	for i in [4,layout.sand.size(),3,8][kind]:
		_button("",_area(i),_choose_piece.bind(i),false,true)
	lock_undo = _button("退一步",Rect2(785,423,136,63),_undo_lock)
	lock_undo.disabled = true
	_button("复原",Rect2(934,423,122,63),_reset_lock)
	_button("确认",Rect2(1069,423,160,63),_check_lock,true)

func _area(i: int) -> Rect2:
	match mechanism:
		Lock.SPRINGS: return Rect2(67+i*171,143,148,219)
		Lock.PRINTS: return _cell(layout.sand[i],5)
		Lock.BOARDS: return Rect2(59+228*i,115,218,337)
		_: return _cell(layout.vanes[i],4)

func _cell(i: int,n: int) -> Rect2:
	var side := 80 if n==5 else 100
	return Rect2(175+(i%n)*side,(107 if n==5 else 92)+(i/n)*side,side,side)

static func springs(data: int) -> Array:
	var pool := [2,1,4,3]
	var result := []
	for divisor in [6,2,1,1]:
		result.append(pool.pop_at(data/divisor))
		data %= divisor
	return result

static func _top(data: int,post: int) -> int:
	for i in 4:
		if (data/POWERS[i])%3==post: return i
	return 4

static func _prints(data: int, board: Dictionary) -> Array:
	var trail: Array = board.prints.duplicate()
	for i in board.sand.size():
		if data&(1<<i): trail.append(board.sand[i])
	return trail

static func _trail_error(data: int, board: Dictionary) -> String:
	var trail := _prints(data,board)
	for i in 5:
		var row := 0
		var col := 0
		for p in trail:
			if p/5==i: row += 1
			if p%5==i: col += 1
		if row!=board.rows[i] or col!=board.cols[i]: return "脚印数和岸边的记录对不上。"
	var pos := 0
	while pos!=24:
		trail.erase(pos)
		var next := -1
		for p in trail:
			if absi(p%5-pos%5)+absi(p/5-pos/5)==1:
				if next!=-1: return "脚印分了岔。"
				next = p
		if next==-1: return "脚印在半路断了。"
		pos = next
	return "" if trail.size()==1 else "还有一串孤零零的脚印。"

# Directions are east, south, west, north. Each diagonal reflects in either direction.
static func current(data: int, vanes := VANES) -> Array:
	var p := Vector2i(0,1)
	var direction := 0
	var route := []
	while Rect2i(0,0,4,4).has_point(p):
		var index := p.y*4+p.x
		route.append(index)
		var vane := vanes.find(index)
		if vane>=0: direction ^= 1 if data&(1<<vane) else 3
		p += [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][direction]
	route.append(16 if p==Vector2i(4,2) else -1-direction)
	return route

static func problem(kind: int,data: int,board := STORY_LAYOUT) -> String:
	match kind:
		Lock.SPRINGS:
			var s := springs(data)
			for i in 3:
				if s[i]+s[i+1]!=board.sums[i]: return "有一对铜簧没对上刻度。"
			if s[0]>s[3]: return "左端的铜簧顶住了窗框。"
		Lock.PRINTS: return _trail_error(data,board)
		Lock.BOARDS:
			if data!=80: return "套板还没收齐。"
		Lock.CHANNEL:
			var route := current(data,board.vanes)
			if route.back()!=16: return "水没流到右岸的出口。"
			for wheel in board.wheels:
				if wheel not in route: return "还有水车没转起来。"
	return ""

func _choose_piece(i: int) -> void:
	notice = ""
	if mechanism in [Lock.CHANNEL,Lock.PRINTS]:
		_commit_lock(value^(1<<i))
		return
	var start := picked
	picked = -1
	lock_undo.disabled = undo_steps.is_empty()
	queue_redraw()
	_play(CLICK)
	if start==i: return
	if start<0:
		if mechanism==Lock.BOARDS and _top(value,i)==4: notice = "这里没有套板。"
		else:
			picked = i
			lock_undo.disabled = false
	elif mechanism==Lock.BOARDS:
		var disk := _top(value,start)
		if disk>_top(value,i): notice = "宽板滑了下来。"
		else: _commit_lock(value+(i-start)*POWERS[disk])
	else:
		var slots := springs(value)
		var first = slots[start]
		slots[start] = slots[i]
		slots[i] = first
		for n in 24:
			if springs(n)==slots:
				_commit_lock(n)
				return

func _commit_lock(data: int, remember := true) -> void:
	if remember: undo_steps.append(value)
	value = data
	lock_undo.disabled = undo_steps.is_empty()
	picked = -1
	notice = ""
	_play(CLICK)
	persist.call(value)
	queue_redraw()

func _undo_lock() -> void:
	if picked>=0 or not undo_steps: _commit_lock(value,false)
	else: _commit_lock(undo_steps.pop_back(),false)

func _reset_lock() -> void:
	_commit_lock(initial_value,value!=initial_value)

func _check_lock() -> void:
	notice = problem(mechanism,value,layout)
	if notice.is_empty():
		_play(LATCH)
		onward.call()
	else:
		_play(CLICK)
		queue_redraw()

func _draw_lock(background: Texture2D) -> void:
	draw_texture_rect(background,Rect2(0,0,1280,548),false)
	draw_rect(Rect2(0,0,1280,548),Color("#21191082"))
	_panel(Rect2(28,22,716,504),Color("#12393efa"))
	_panel(Rect2(762,22,495,504),PAPER)
	_label(CAPTIONS[mechanism],Vector2(777,74),310,30,TEAL)
	_label(RULES[mechanism],Vector2(40,56),690,24,PAPER)
	draw_multiline_string(FONT,Vector2(794,138),NOTES[mechanism],HORIZONTAL_ALIGNMENT_LEFT,427,23,-1,INK,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
	var status: String = SUCCESS[mechanism] if not problem(mechanism,value,layout) else notice
	_label(status,Vector2(776,382),464,22,TEAL)
	match mechanism:
		Lock.SPRINGS:
			for i in 4:
				var r := _area(i)
				var x := r.get_center().x
				var turns: int = springs(value)[i]
				_panel(r,BRASS if picked==i else SEA)
				draw_line(Vector2(x,175),Vector2(x,303),Color("#84613c"),13)
				for j in turns:
					var a := Vector2(x-38,289-j*27)
					draw_line(a,a+Vector2(76,-13),INK,19,true)
					draw_line(a,a+Vector2(76,-13),BRASS,12,true)
				_label(str(turns)+" 圈",Vector2(x-68,344),136,24,INK if picked==i else PAPER)
				if i<3:
					draw_polyline(PackedVector2Array([Vector2(x,373),Vector2(x,395),Vector2(x+171,395),Vector2(x+171,373)]),BRASS,3)
					_label(str(layout.sums[i]),Vector2(x+47,437),77,30,BRASS)
		Lock.PRINTS:
			var trail := _prints(value,layout)
			for i in 25:
				var r := _cell(i,5)
				_panel(r.grow(-3),Color("#e3bc82") if i in layout.sand else (Color("#669087") if i in layout.prints else SEA),9)
				if i in trail:
					var p := r.get_center()
					draw_circle(p+Vector2(0,5),13,INK)
					for d in [-1,1]:
						for j in 3:
							var a := p+Vector2(d*10,j*6)
							draw_line(a,a+Vector2(d*10,(j-1)*6),INK,3,true)
						draw_circle(p+Vector2(12*d,-11),6,INK)
			for i in 5:
				_label(str(layout.rows[i]),Vector2(102,156+i*80),65,26,BRASS)
				_label(str(layout.cols[i]),Vector2(182+i*80,100),65,26,BRASS)
		Lock.BOARDS:
			for i in 3:
				var x := _area(i).get_center().x
				draw_line(Vector2(x,150),Vector2(x,402),Color("#b78451"),18)
				draw_line(Vector2(x-103,401),Vector2(x+103,401),BRASS,9)
				_label(["检修口","临时架","收纳架"][i],Vector2(x-104,447),208,24,PAPER)
				var y := 349
				for j in range(3,-1,-1):
					if (value/POWERS[j])%3!=i: continue
					var w := 86+j*35
					_panel(Rect2(x-w/2,y,w,44),PAPER if picked==i and j==_top(value,i) else Color("#cf9455"),8)
					_label(str(j+1),Vector2(x-38,y+31),76,22)
					y -= 50
		Lock.CHANNEL:
			var route := current(value,layout.vanes)
			for i in 16: _panel(_cell(i,4).grow(-3),SEA,10)
			_label("来水",Vector2(51,250),117,24,FLOW)
			_label("岔口",Vector2(580,350),122,24,BRASS)
			var last := Vector2(168,242)
			var t := Time.get_ticks_msec()*0.001
			for i in route:
				if i<0:
					var dir: Vector2 = [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP][-i-1]
					draw_line(last,last+dir*48,FLOW,8,true)
					break
				var p := Vector2(582,342) if i==16 else _cell(i,4).get_center()
				draw_line(last,p,FLOW,8,true)
				draw_circle(last.lerp(p,fmod(t*1.4,1)),5,PAPER)
				last = p
			for i in layout.wheels:
				var p := _cell(i,4).get_center()
				var ink := FLOW if i in route else PAPER
				draw_arc(p,29,0,TAU,32,ink,5,true)
				for j in 4: draw_line(p,p+Vector2(28,0).rotated(j*PI/2+(t if i in route else 0.4)),ink,6,true)
			for i in 8:
				var p := _area(i).get_center()
				var d := Vector2(31,31 if value&(1<<i) else -31)
				draw_line(p-d,p+d,INK,17,true)
				draw_line(p-d,p+d,BRASS,10,true)
