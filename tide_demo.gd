extends "res://story_book.gd"

signal finished

const BOARDS := [
	"3413211351234321003051535044534452352214351124001123543301311052",
	"4020553505142032325231204103013424503252335520344341432245515200",
	"0014155134354353315303205533245310220412150255310420130033020415"]
const ORDERS := ["510","05213","3254531"]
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
	board = BOARDS[index]
	progress = 0
	history.clear()
	hints.clear()
	selected = -1
	drag = -1
	message = ["先看窗框上从左到右的三枚印记。","五道光，试试用四次交换完成。","第一道光对了，后面也能接上吗？"][level]
	_refresh()

static func adjacent(a: int,b: int) -> bool:
	return a>=0 and b>=0 and a<64 and b<64 and absi(a%8-b%8)+absi(a/8-b/8)==1

# Resolve the entire swap before committing any part of a chain.
static func resolve(state: String,a: int,b: int) -> Array:
	if not adjacent(a,b) or state[a]=="." or state[b]=="." or state[a]==state[b]: return []
	var next := state
	next[a] = state[b]
	next[b] = state[a]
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
		for x in 8:
			var dest := 56+x
			for i in range(dest,-1,-8):
				if not removed.has(i) and next[i]!=".":
					fallen[dest] = next[i]
					dest -= 8
		waves.append({"symbol":symbol,"before":next,"cut":removed,"after":fallen})
		next = fallen
	return waves

func _valid(waves: Array, at: int) -> bool:
	if waves.is_empty() or at+waves.size()>ORDERS[level].length(): return false
	for i in waves.size():
		if waves[i].symbol!=ORDERS[level][at+i]: return false
	return true

func _hint_cell(state: String, at: int) -> int:
	if at==ORDERS[level].length(): return 64
	var key := str(at)+state
	if hints.has(key): return hints[key]
	var target: String = ORDERS[level][at]
	for i in 64:
		for j in [i+1,i+8]:
			if j>=64 or (state[i]!=target and state[j]!=target): continue
			var waves := resolve(state,i,j)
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
	if progress==ORDERS[level].length(): return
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
	if busy or board[cell]=="." or progress==ORDERS[level].length(): return
	if selected==cell:
		selected = -1
		message = ""
		queue_redraw()
		return
	var waves := resolve(board,selected,cell)
	if waves.is_empty():
		message = "再点上下左右的一枚窗片。" if selected<0 else "没有三连，已改选这枚窗片。"
		selected = cell
		queue_redraw()
		return
	selected = -1
	if not _valid(waves,progress):
		message = "光序不符，窗片已回位。连消也要对上下一枚印记。"
		_play(CLICK)
		queue_redraw()
		return
	history.append([board,progress])
	busy = true
	for wave in waves:
		progress += 1
		board = wave.before
		cut = wave.cut
		message = "透光 · "+"日菱月花星心"[int(wave.symbol)]
		sound.pitch_scale = 1.0+int(wave.symbol)*0.12
		_play(LATCH)
		queue_redraw()
		await get_tree().create_timer(0.38).timeout
		board = wave.after
	cut = {}
	busy = false
	if progress==ORDERS[level].length():
		message = ENDINGS[level]
	elif _hint_cell(board,progress)<0:
		message = "剩下的窗片接不上了，撤销一步再试试。"
	else:
		message = "下一道光 · "+"日菱月花星心"[int(ORDERS[level][progress])]
	_refresh()

func _undo_step() -> void:
	if busy or history.is_empty(): return
	var last: Array = history.pop_back()
	board = last[0]
	progress = last[1]
	selected = -1
	drag = -1
	message = "已撤回整次交换和连消。"
	_refresh()

func _help() -> void:
	if busy: return
	selected = _hint_cell(board,progress)
	message = "从白框里的窗片想一想。" if selected>=0 else "先撤销，留住后面需要的窗片。"
	queue_redraw()

func _refresh() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	_button("回合集",Rect2(1065,32,156,60),finished.emit)
	for i in 3:
		_button(["第一窗","第二窗","第三窗"][i],Rect2(719+i*170,109,160,58),_start.bind(i),level==i)
	_button("撤销",Rect2(719,448,133,62),_undo_step)
	buttons.get_child(-1).disabled = history.is_empty()
	_button("重来",Rect2(865,448,133,62),_start.bind(level))
	if progress==ORDERS[level].length():
		_button("下一扇窗" if level<2 else "再玩一次",Rect2(1011,448,202,62),_start.bind((level+1)%3),true)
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
		if selected==i: _panel(r,Color.WHITE,9)
		_gem(int(board[i]),r.grow(-7 if selected==i else -3),true)
		if cut.has(i): _panel(r.grow(-3),Color("#ffffffbb"),10)
	_panel(Rect2(679,14,578,520),PAPER)
	_text_line(TITLES[level],74,31,TEAL)
	_text_line("从左到右点亮光序",213,21,INK)
	for i in ORDERS[level].length():
		var r := Rect2(720+i*70,230,58,58)
		_panel(r.grow(3),TEAL if i<=progress else Color("#c4b398"),12)
		_gem(int(ORDERS[level][i]),r,i<=progress)
		if i<progress: draw_line(r.position+Vector2(4,65),r.end+Vector2(-4,7),TEAL,5)
	_text_line("轻扫或点相邻两片，横竖三连。每波只能亮一种",338,20,INK)
	_text_line("图案，落下的连消也算下一道光。",366,20,INK)
	draw_multiline_string(FONT,Vector2(720,405),message,HORIZONTAL_ALIGNMENT_LEFT,490,21,-1,TEAL,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)

func _text_line(line: String,y: int,pt: int,color: Color) -> void:
	draw_string(FONT,Vector2(720,y),line,HORIZONTAL_ALIGNMENT_LEFT,500,pt,color)
