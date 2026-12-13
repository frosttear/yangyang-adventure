extends "res://story_book.gd"

signal finished

enum Mode { CLASSIC, MIRROR, TIDAL }
var mode := Mode.CLASSIC
const BOARDS := [[
	"3413211351234321003051535044534452352214351124001123543301311052",
	"4020553505142032325231204103013424503252335520344341432245515200",
	"0014155134354353315303205533245310220412150255310420130033020415"],
	["5012215223411032440234235323353542045401103414220541524153113522", "4052115111005225031554111212344114511533542200445323505033044523", "4141511432431334150044315430115551543220202012302455033502503425"],
	["5454214040121144141412334003505025503310322012250512050122512551", "0035313353442003020223203313502302421142120330042514113243255253", "2501530133113013225503035503515111312250250502115310440520325005"]]
const ORDERS := [["510","05213","3254531"],["413", "14351", "5024354"],["254", "20314", "5231013"]]
var order := ""
var falls := {}
var motion := 1.0
const TITLES := ["雾里的浮标","一拨两响","留给回程的光"]
const ENDINGS := ["雾里亮起了第一枚浮标。","礁石间露出一排脚印。","来路和回路都亮了！小螃蟹举起了钳子。"]
const COLORS := ["#ffcf67","#80d8d1","#b7b7fa","#ff9f90","#a3d581","#f8aaca"]
const GLYPHS := "☀◆月✿★♥"
const GRID := Rect2(102,18,512,512)
var level := 0
var board := ""
var progress := 0
var history := []
var selected := -1
const NAMES := ["太阳","菱形","月亮","花朵","星星","爱心"]
const ALERT := Color("#a33028")
var error := ""
var wave_index := 0
var message := ""
var cut := {}
var drag := -1
var finger := -1
var origin := Vector2.ZERO
var hints := {}

func _ready() -> void:
	size = Vector2(1280,548)
	add_child(sound)
	add_child(buttons)
	buttons.size = size
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(journal)
	journal.hide()
	_start(0)

func _start(index: int) -> void:
	if busy: return
	level = index
	error = ""
	board = BOARDS[mode][index]
	order = ORDERS[mode][index]
	progress = 0
	history.clear()
	hints.clear()
	selected = -1
	drag = -1
	message = ["先看窗框上从左到右的三枚印记。","五道光，试试用四次交换完成。","第一道光对了，后面也能接上吗？"][level]
	if mode==Mode.MIRROR: message = "白框是你选的窗片，金框是它的镜像。"
	if mode==Mode.TIDAL: message = "第一波消除后，窗片会浮到顶部。"
	_refresh()

static func adjacent(a: int,b: int) -> bool:
	return a>=0 and b>=0 and a<64 and b<64 and absi(a%8-b%8)+absi(a/8-b/8)==1

# Resolve the entire swap before committing any part of a chain.
static func reflected(i: int) -> int:
	return i + 7 - 2*(i%8)

func rises(at: int) -> bool:
	return mode==Mode.TIDAL and at%2==0

func resolve(state: String,a: int,b: int,at: int) -> Array:
	if not adjacent(a,b) or state[a]=="." or state[b]==".": return []
	var next := state
	next[a] = state[b]
	next[b] = state[a]
	if mode==Mode.MIRROR and reflected(a)!=b:
		var left := reflected(a)
		var right := reflected(b)
		if state[left]=="." or state[right]==".": return []
		next[left] = state[right]
		next[right] = state[left]
	if next==state: return []
	var waves := []
	while true:
		var removed := {}
		for i in 64:
			if next[i]==".": continue
			for d in [1,8]:
				if (d==1 and i%8>5) or i+2*d>=64: continue
				if next[i]==next[i+d] and next[i]==next[i+2*d]:
					for j in 3: removed[i+d*j] = true
		if removed.is_empty(): break
		var symbol := next[removed.keys()[0]]
		for i in removed:
			if next[i]!=symbol: symbol = "!"
		var fallen := ".".repeat(64)
		var offsets := {}
		var up := rises(at+waves.size())
		var stride := 8 if up else -8
		for x in 8:
			var dest := x if up else 56+x
			for i in range(dest,64 if up else -1,stride):
				if not removed.has(i) and next[i]!=".":
					fallen[dest] = next[i]
					offsets[dest] = (i-dest)/8
					dest += stride
		waves.append({"symbol":symbol,"before":next,"cut":removed,"after":fallen,"offsets":offsets})
		next = fallen
	return waves

func _valid(waves: Array, at: int) -> bool:
	if waves.is_empty() or at+waves.size()>order.length(): return false
	for i in waves.size():
		if waves[i].symbol!=order[at+i]: return false
	return true

func _hint_cell(state: String, at: int) -> int:
	if at==order.length(): return 64
	var key := str(at)+state
	if hints.has(key): return hints[key]
	var target: String = order[at]
	for i in 64:
		for j in [i+1,i+8]:
			if j>=64: continue
			if mode==Mode.MIRROR:
				if i%8>3: continue # Equivalent move on the other side.
			elif state[i]!=target and state[j]!=target: continue
			var waves := resolve(state,i,j,at)
			if _valid(waves,at) and _hint_cell(waves.back().after,at+waves.size())>=0:
				hints[key] = i
				return i
	hints[key] = -1
	return -1

func _input(event: InputEvent) -> void:
	if busy: return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		finished.emit()
		return
	if progress==order.length(): return
	if not (event is InputEventScreenTouch or event is InputEventMouseButton): return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	var id: int = event.index if event is InputEventScreenTouch else -1
	var point := make_canvas_position_local(event.position)
	if event.pressed:
		if drag>=0 or not GRID.has_point(point): return
		origin = point
		finger = id
		var local := point-GRID.position
		drag = int(local.x/64)+8*int(local.y/64)
		if board[drag]==".": drag = -1
	elif drag>=0 and finger==id:
		var cell := drag
		drag = -1
		if event.canceled: return
		var delta := point-origin
		if maxf(absf(delta.x),absf(delta.y))<20:
			_tap(cell)
		else:
			var to := cell+int(signf(delta.x) if absf(delta.x)>absf(delta.y) else 8*signf(delta.y))
			if adjacent(cell,to) and board[to]!=".":
				selected = cell
				_tap(to)
	else: return
	get_viewport().set_input_as_handled()

func _tap(cell: int) -> void:
	if busy or board[cell]=="." or progress==order.length(): return
	error = ""
	if selected==cell:
		selected = -1
		message = ""
		queue_redraw()
		return
	if mode==Mode.MIRROR and (board[reflected(cell)]=="." or (selected>=0 and board[reflected(selected)]==".")):
		message = "对面的镜像位置是空格，换一对窗片吧。"
		selected = -1
		queue_redraw()
		return
	var waves := resolve(board,selected,cell,progress)
	if waves.is_empty():
		message = "再点上下左右的一枚窗片。" if selected<0 else "没有三连，已改选这枚窗片。"
		selected = cell
		queue_redraw()
		return
	selected = -1
	var original := board
	var start := progress
	busy = true
	for i in waves.size():
		var wave: Dictionary = waves[i]
		wave_index = start+i
		board = wave.before
		cut = wave.cut
		var symbol: String = wave.symbol
		var first_error := false
		if error.is_empty():
			error = _wave_error(symbol,wave_index)
			first_error = not error.is_empty()
		if error.is_empty():
			progress += 1
			message = "透光 · "+NAMES[int(symbol)]
			sound.pitch_scale = 1.0+int(symbol)*0.12
			_play(LATCH)
		else:
			message = error
			sound.pitch_scale = 0.85
			_play(CLICK)
		queue_redraw()
		await get_tree().create_timer(1.05 if first_error else 0.38).timeout
		board = wave.after
		cut = {}
		if mode!=Mode.CLASSIC or waves.size()>1 or not error.is_empty():
			falls = wave.offsets
			motion = 0.0
			var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_method(_animate_fall,0.0,1.0,0.25)
			await tween.finished
			falls = {}
	busy = false
	if not error.is_empty():
		board = original
		progress = start
		message = error+"已回位。"
		_refresh()
		return
	history.append([original,start])
	if progress==order.length():
		message = ENDINGS[level] if mode==Mode.CLASSIC else "光序全部点亮了！"
	elif _hint_cell(board,progress)<0:
		message = "剩下的窗片接不上了，撤销一步再试试。"
	else:
		message = "下一道光 · "+"日菱月花星心"[int(order[progress])]
	_refresh()

func _wave_error(symbol: String, at: int) -> String:
	if symbol=="!": return "同一波亮了多种图案，只能亮一种。"
	var actual: String = NAMES[int(symbol)]
	if at>=order.length(): return "目标已满，连消多亮了"+actual+"。"
	if order[at]!=symbol:
		return "第%d道应亮%s，却亮了%s。" % [at+1,NAMES[int(order[at])],actual]
	return ""

func _animate_fall(value: float) -> void:
	motion = value
	queue_redraw()

func _undo_step() -> void:
	if busy or history.is_empty(): return
	error = ""
	var last: Array = history.pop_back()
	board = last[0]
	progress = last[1]
	selected = -1
	drag = -1
	message = "已撤回整次交换和连消。"
	_refresh()

func _help() -> void:
	if busy: return
	error = ""
	selected = _hint_cell(board,progress)
	message = "从白框里的窗片想一想。" if selected>=0 else "先撤销，留住后面需要的窗片。"
	queue_redraw()

func _refresh() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	_button("回合集",Rect2(1065,32,156,60),finished.emit)
	var tabs := ["第一窗","第二窗","第三窗"] if mode==Mode.CLASSIC else ["轻松","进阶","挑战"]
	for i in 3:
		_button(tabs[i],Rect2(719+i*170,109,160,58),_start.bind(i),level==i)
	_button("撤销",Rect2(719,448,133,62),_undo_step)
	buttons.get_child(-1).disabled = history.is_empty()
	_button("重来",Rect2(865,448,133,62),_start.bind(level))
	if progress==order.length():
		_button(("下一扇窗" if mode==Mode.CLASSIC else "下一难度") if level<2 else "再玩一次",Rect2(1011,448,202,62),_start.bind((level+1)%3),true)
	else:
		_button("提示",Rect2(1011,448,202,62),_help,true)
	queue_redraw()

func _gem(index: int, rect: Rect2, lit: bool) -> void:
	var color := Color(COLORS[index])
	_panel(rect,color if lit else PAPER,10)
	var c := rect.get_center()
	var ink := Color("#203654") if lit else Color("#86765d")
	if index==2:
		draw_circle(c,18,ink,true,-1,true)
		draw_circle(c+Vector2(8,-5),15,color if lit else PAPER,true,-1,true)
	else:
		_label(GLYPHS[index],rect.position+Vector2(0,rect.size.y*0.5+13),rect.size.x,36,ink)

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,548),Color("#142d43"))
	_panel(GRID.grow(6),Color("#366076"),12)
	for i in 64:
		if board[i]==".": continue
		var r := Rect2(GRID.position+Vector2(i%8,i/8)*64,Vector2(64,64))
		r.position.y += 64.0*falls.get(i,0)*(1.0-motion)
		var echo := mode==Mode.MIRROR and selected>=0 and reflected(selected)==i
		if selected==i or echo:
			_panel(r,GOLD if echo else Color.WHITE,9)
			_panel(r.grow(-5),Color("#142d43"),8)
		_gem(int(board[i]),r.grow(-9 if selected==i or echo else -3),true)
		if cut.has(i):
			if error.is_empty():
				_panel(r.grow(-3),Color("#ffffffbb"),10)
			else:
				draw_rect(r.grow(-3),Color.WHITE,false,7)
				draw_rect(r.grow(-3),Color("#df3826"),false,5)
	if mode==Mode.MIRROR:
		draw_line(Vector2(358,14),Vector2(358,534),GOLD,4)
	elif mode==Mode.TIDAL and (busy or progress<order.length()):
		var up := rises(wave_index if busy else progress)
		for y in [130,282,434]:
			_label("↑" if up else "↓",Vector2(29,y),62,43,GOLD)
	_panel(Rect2(679,14,578,520),PAPER)
	_text_line([TITLES[level],"镜像窗","涨落潮"][mode],74,31,TEAL)
	if mode==Mode.TIDAL and (busy or progress<order.length()):
		_label("涨潮 ↑ 上浮" if rises(wave_index if busy else progress) else "退潮 ↓ 下落",Vector2(954,213),243,22,TEAL)
	_text_line("从左到右点亮光序",213,21,INK)
	for i in order.length():
		var r := Rect2(720+i*70,230,58,58)
		_panel(r.grow(3),TEAL if i<=progress else Color("#c4b398"),12)
		_gem(int(order[i]),r,i<=progress)
		if i<progress: draw_line(r.position+Vector2(4,65),r.end+Vector2(-4,7),TEAL,5)
	var rules := [
		["轻扫或点相邻两片，横竖三连。每波只亮一种。","连消也算一道光，最后一枚亮起后不能再消。"],
		["左右同步交换，跨中线只交换一次。","两侧都不能碰空格。每波只能亮一种图案。"],
		["相邻交换，横竖三连。涨潮上浮，退潮下落。","每消一波就换向，连消也要按光序。"]]
	for i in 2: _text_line(rules[mode][i],338+i*28,20,INK)
	draw_multiline_string(FONT,Vector2(720,405),message,HORIZONTAL_ALIGNMENT_LEFT,490,21,-1,ALERT if error else TEAL,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)

func _text_line(line: String,y: int,pt: int,color: Color) -> void:
	draw_string(FONT,Vector2(720,y),line,HORIZONTAL_ALIGNMENT_LEFT,500,pt,color)
