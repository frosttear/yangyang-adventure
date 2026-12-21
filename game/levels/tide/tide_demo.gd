extends "res://game/core/story_book.gd"

signal round_started
signal round_won

signal finished
var daily_colors := []
var assisted := false
var campaign := false
var remaining := -1

enum Mode { CLASSIC, MIRROR, TIDAL }
var mode := Mode.CLASSIC
const BOARDS := [[
	"3413311051234321003051535044134452352011354124001123542004311052",
	"4020553505142032325231204103013424503252335520344341432245515200",
	"0215155232324351415301445503245041220412200543041235030040315520"],
	["5012215223011032440234255323353542015431133414224040524353113522", "4522115211332542232552111503203513403505022125234302425233044245", "2445404201243002550403141435105151543512203054352455332512532500"],
	["5454224040131154142414334303213525543013322011230515420042514450", "0335323323443003040223103313202302401142420330042534115213254235", "1501530133013022425543434543515111312250210502115320440511323005"]]
const ORDERS := [["510","05213","3254531"],["413", "14351", "5024354"],["254", "20314", "5231013"]]
var order := ""
var falls := {}
var motion := 1.0
const TITLES := ["雾里的浮标","一拨两响","留给回程的光"]
const ENDINGS := ["雾里亮起了第一枚浮标。","礁石间露出一排脚印。","来路和回路都亮了！小螃蟹举起了钳子。"]
const TILES := ["sun","diamond","moon","flower","star","heart"]
const TILE_REGION := Rect2(23,23,146,146)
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
var tide := 0 # Includes bonus waves, even when the target didn't advance.
enum Speed { NORMAL, SLOW, STEP }
var speed := Speed.NORMAL
signal advance_wave
var waiting := false
var help_level := 0
var suggestion := Vector2i(-1,-1)
var preview := []
var preview_time := 0.0
var preview_wave := 0
var showing_hint := false
var held := 0.0
var moved := false
var candidate := -1
var anchor := -1
const GUIDE := ["提示","再提示","看演示","带我做","停止引导"]
const RULE := ["按顺序点亮即可，额外消除不影响光序。","中途严格按序，点完后允许多消。","严格按序，点完后也不能多消。"]

func _ready() -> void:
	size = Vector2(1280,548)
	add_child(sound)
	add_child(buttons)
	buttons.size = size
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(journal)
	journal.hide()
	_start(level)

func _start(index: int) -> void:
	if busy: return
	assisted = false
	round_started.emit()
	level = index
	error = ""
	board = BOARDS[mode][index]
	# In the story B1 opens a second flower match that strands the return lights.
	if campaign and index==2: board[1] = "3"
	order = ORDERS[mode][index]
	# Relabel both sides together to preserve the puzzle's solution.
	if daily_colors:
		for i in board.length(): board[i] = str(daily_colors[int(board[i])])
		for i in order.length(): order[i] = str(daily_colors[int(order[i])])
	remaining = 4 if campaign and index==1 else -1
	progress = 0
	tide = 0
	_reset_help()
	history.clear()
	hints.clear()
	selected = -1
	drag = -1
	message = ["横竖三连。点「常速」可换慢速或逐波。","五道光，试试用四次交换完成。","第一道光对了，后面也能接上吗？"][level]
	if mode==Mode.MIRROR: message = "白框和金框两侧同步交换，不能碰空格。"
	if mode==Mode.TIDAL: message = "第一波消除后，窗片会浮到顶部。"
	_refresh()

static func adjacent(a: int,b: int) -> bool:
	return a>=0 and b>=0 and a<64 and b<64 and absi(a%8-b%8)+absi(a/8-b/8)==1

static func reflected(i: int) -> int:
	return i + 7 - 2*(i%8)

func rises(at: int) -> bool:
	return mode==Mode.TIDAL and at%2==0

# Resolve the entire swap before committing any part of a chain.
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

# A bonus wave changes gravity even when it doesn't light the next target.
func _advance_target(symbol: String, at: int) -> int:
	if at<order.length() and symbol==order[at]: return at+1
	if level==0 or (level==1 and at==order.length()): return at
	return -1

func _next_target(waves: Array, at: int) -> int:
	for wave in waves:
		at = _advance_target(wave.symbol,at)
		if at<0: break
	return at

# Prefer a complete route that makes visible progress on each exchange.
func _hint_move(state: String, at: int, phase: int, budget := remaining) -> Vector2i:
	if at==order.length(): return Vector2i(64,64)
	if budget==0: return Vector2i(-1,-1)
	var key := str(budget)+":"+str(at)+str(phase%2)+state
	if hints.has(key): return hints[key]
	var target := order[at]
	for i in 64:
		for j in [i+1,i+8]:
			if j>=64: continue
			if mode==Mode.MIRROR:
				if i%8>3: continue
			elif level>0 and state[i]!=target and state[j]!=target: continue
			var waves := resolve(state,i,j,phase)
			var following := _next_target(waves,at)
			if following>at and _hint_move(waves.back().after,following,phase+waves.size(),maxi(-1,budget-1)).x>=0:
				hints[key] = Vector2i(i,j)
				return hints[key]
	hints[key] = Vector2i(-1,-1)
	return hints[key]

func _reset_help() -> void:
	help_level = 0
	suggestion = Vector2i(-1,-1)
	_cancel_preview()

func _cancel_preview() -> void:
	drag = -1
	candidate = -1
	preview = []
	showing_hint = false
	queue_redraw()

func _preview_move(a: int,b: int) -> void:
	preview = resolve(board,a,b,tide)
	preview_time = 0.0
	preview_wave = 0
	queue_redraw()

func _process(delta: float) -> void:
	if busy: return
	if drag>=0 and candidate>=0 and held<0.25:
		held += delta
		if held>=0.25:
			_preview_move(anchor,candidate)
			if preview.is_empty():
				message = "这两片无法组成三连。"
				if mode==Mode.MIRROR and (board[reflected(anchor)]=="." or board[reflected(candidate)]=="."):
					message = "镜像位置有空格，不能交换。"
	if preview:
		preview_time += delta
		preview_wave = int(preview_time/1.8)%preview.size()
		queue_redraw()

func _aim(point: Vector2) -> void:
	var delta := point-origin
	var to := drag
	var start := selected
	if maxf(absf(delta.x),absf(delta.y))>=20:
		moved = true
		if selected>=0 and adjacent(selected,drag):
			if point.distance_to(_center(selected))<45: to = -1
		else:
			start = drag
			to = drag+int(signf(delta.x) if absf(delta.x)>absf(delta.y) else 8*signf(delta.y))
	if not GRID.has_point(point) or not adjacent(start,to) or board[to]==".": to = -1
	if anchor!=start or candidate!=to:
		anchor = start
		candidate = to
		held = 0.0
		preview = []
		queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if preview or drag>=0:
				_cancel_preview()
				_refresh()
			elif not campaign or not busy: finished.emit()
			return
		if waiting and event.keycode==KEY_SPACE:
			get_viewport().set_input_as_handled()
			_next_wave()
			return
	if busy or progress==order.length(): return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if drag>=0 and finger==(event.index if event is InputEventScreenDrag else -1):
			_aim(make_canvas_position_local(event.position))
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventScreenTouch or event is InputEventMouseButton): return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	var id: int = event.index if event is InputEventScreenTouch else -1
	var point := make_canvas_position_local(event.position)
	if event.pressed:
		if drag>=0 or not GRID.has_point(point): return
		if showing_hint:
			_cancel_preview()
			_refresh()
		origin = point
		moved = false
		finger = id
		var local := point-GRID.position
		drag = int(local.x/64)+8*int(local.y/64)
		if board[drag]==".": drag = -1
		else: _aim(point)
	elif drag>=0 and finger==id:
		_aim(point)
		var cell := drag
		var to := candidate
		var from := anchor
		_cancel_preview()
		if not event.canceled and GRID.has_point(point):
			if to>=0:
				selected = from
				_tap(to)
			elif not moved:
				_tap(cell)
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
	if remaining==0:
		message = "铜簧用完了，还有灯没亮。"
		queue_redraw()
		return
	var from := selected
	var waves := resolve(board,selected,cell,tide)
	if waves.is_empty():
		message = "再点上下左右的一枚窗片。" if selected<0 else "没有三连，已改选这枚窗片。"
		selected = cell
		queue_redraw()
		return
	selected = -1
	var original := board
	var start := progress
	var guiding := help_level==4
	_reset_help()
	busy = true
	_refresh()
	for i in waves.size():
		var wave: Dictionary = waves[i]
		wave_index = tide+i
		board = wave.before
		cut = wave.cut
		var symbol: String = wave.symbol
		var first_error := false
		var name_text: String = "混光" if symbol=="!" else NAMES[int(symbol)]
		if error.is_empty():
			error = _wave_error(symbol,progress)
			first_error = not error.is_empty()
		if error.is_empty():
			var next := _advance_target(symbol,progress)
			message = ("透光 · " if next>progress else "额外消除 · ")+name_text
			progress = next
			sound.pitch_scale = 1.0 if symbol=="!" else 1.0+int(symbol)*0.12
			_play(LATCH)
		else:
			message = error
			sound.pitch_scale = 0.85
			_play(CLICK)
		queue_redraw()
		if speed==Speed.STEP:
			waiting = true
			_refresh()
			await advance_wave
			_refresh()
		else:
			await get_tree().create_timer(1.05 if first_error or speed==Speed.SLOW else 0.38,false).timeout
		board = wave.after
		cut = {}
		if speed!=Speed.NORMAL or mode!=Mode.CLASSIC or waves.size()>1 or not error.is_empty():
			falls = wave.offsets
			motion = 0.0
			var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_method(_animate_fall,0.0,1.0,0.25 if speed==Speed.NORMAL else 0.62)
			await tween.finished
			falls = {}
	busy = false
	if not error.is_empty():
		board = original
		progress = start
		message = error+"已回位。"
		_refresh()
		return
	history.append([original,start,tide,from,cell])
	if remaining>0: remaining -= 1
	tide += waves.size()
	if progress==order.length():
		round_won.emit()
		message = ENDINGS[level] if mode==Mode.CLASSIC else "光序全部点亮了！"
	elif remaining==0:
		preload("res://game/core/session_stats.gd").exhausted += 1
		message = "铜簧用完了，还有灯没亮。"
	elif _hint_move(board,progress,tide).x<0:
		preload("res://game/core/session_stats.gd").exhausted += 1
		message = "找不到连续点亮的路线，试试撤销。"
	elif guiding:
		help_level = 3
		_help()
		return
	else:
		message = "下一道光 · "+"日菱月花星心"[int(order[progress])]
	_refresh()

func _wave_error(symbol: String, at: int) -> String:
	if _advance_target(symbol,at)>=0: return ""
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
	tide = last[2]
	if remaining>=0: remaining += 1
	_reset_help()
	selected = -1
	drag = -1
	message = "已撤回整次交换和连消。"
	_refresh()

func _help() -> void:
	if busy: return
	error = ""
	_cancel_preview()
	selected = -1
	assisted = true
	help_level = (help_level+1)%5
	suggestion = _hint_move(board,progress,tide)
	if suggestion.x<0:
		help_level = 0
		message = "先撤销，留住后面需要的窗片。"
	elif help_level==0:
		message = "已收起引导。"
	elif help_level==1:
		message = "观察亮起的区域，找能连成线的窗片。"
	elif help_level==2:
		selected = suggestion.x
		message = "试试从白框里的窗片开始。"
	elif help_level==3:
		showing_hint = true
		_preview_move(suggestion.x,suggestion.y)
	else:
		selected = suggestion.x
		message = "点箭头指向的窗片，完成后继续引导。"
	_refresh()

func _cycle_speed() -> void:
	speed = (speed+1)%3
	_refresh()

func _next_wave() -> void:
	if not waiting: return
	waiting = false
	advance_wave.emit()

func _end_example() -> void:
	_cancel_preview()
	selected = suggestion.x
	message = "可以自己试试，或点「带我做」。"
	_refresh()

func _refresh() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	if not campaign: _button("回委托页" if daily_colors else "回乐园",Rect2(1065,32,156,60),finished.emit)
	_button(["常速","慢速","逐波"][speed],Rect2(924,32,126,60),_cycle_speed,speed!=Speed.NORMAL)
	if not campaign and not daily_colors:
		var tabs := ["轻松","进阶","挑战"]
		for i in 3:
			_choice(tabs[i],Rect2(719+i*170,109,160,58),_start.bind(i),level==i)
	if busy:
		for child in buttons.get_children():
			if child.text in ["回乐园","回委托页"]: continue
			child.disabled = true
		if waiting:
			_button("下一波",Rect2(720,448,490,62),_next_wave,true)
		return
	if showing_hint:
		_button("结束演示",Rect2(719,448,232,62),_end_example)
		_button("带我做",Rect2(972,448,241,62),_help,true)
		return
	_button("撤销",Rect2(719,448,133,62),_undo_step)
	buttons.get_child(-1).disabled = history.is_empty() or (not daily_colors.is_empty() and progress==order.length())
	_button("重来",Rect2(865,448,133,62),_start.bind(level)).disabled = not daily_colors.is_empty() and progress==order.length()
	if progress==order.length():
		if campaign or daily_colors:
			_button("交委托" if daily_colors else "收起窗框",Rect2(1011,448,202,62),finished.emit,true)
		else: _button(("下一扇窗" if mode==Mode.CLASSIC else "下一难度") if level<2 else "再玩一次",Rect2(1011,448,202,62),_start.bind((level+1)%3),true)
	else:
		_button(GUIDE[help_level],Rect2(1011,448,202,62),_help,true)
	queue_redraw()

func _gem(index: int, rect: Rect2, lit: bool, alpha := 1.0) -> void:
	var tex: Texture2D = art.textures[TILES[index]]
	draw_texture_rect_region(tex,rect,TILE_REGION,Color(1,1,1,alpha if lit else alpha*0.58))

func _center(i: int) -> Vector2:
	return GRID.position+Vector2(i%8,i/8)*64+Vector2(32,32)

func _arrow(a: Vector2,b: Vector2) -> void:
	var d := a.direction_to(b)
	var points := PackedVector2Array([b-d.rotated(0.6)*13,b,b-d.rotated(-0.6)*13])
	for width in [9,4]:
		var color := INK if width==9 else Color.WHITE
		draw_line(a,b,color,width,true)
		draw_polyline(points,color,width,true)

func _draw_preview() -> void:
	var wave: Dictionary = preview[preview_wave]
	var phase := fmod(preview_time,1.8)
	var focus := -1
	for i in 64:
		if wave.before[i]==".": continue
		var r := Rect2(_center(i)-Vector2(32,32),Vector2(64,64))
		if wave.cut.has(i):
			if phase<0.85:
				_gem(int(wave.before[i]),r.grow(-4),true)
				draw_rect(r.grow(-3),Color.WHITE,false,5)
		else:
			_gem(int(wave.before[i]),r.grow(-3),true,1.0 if phase<0.85 else 0.18)
	for dest in wave.offsets:
		var offset: int = wave.offsets[dest]
		if offset!=0 and (focus<0 or absi(offset)>absi(wave.offsets[focus])): focus = dest
		if phase>=0.85:
			var r := Rect2(_center(dest)-Vector2(29,29),Vector2(58,58))
			r.position.y += offset*64*clampf((1.35-phase)/0.5,0,1)
			_gem(int(wave.after[dest]),r,true,0.85 if offset else 1.0)
	if focus>=0 and phase>=0.85:
		var end := _center(focus)+Vector2(19,0)
		_arrow(end+Vector2(0,wave.offsets[focus]*64),end)
	if preview_wave==0 and phase<0.85:
		var a := suggestion.x if showing_hint else anchor
		var b := suggestion.y if showing_hint else candidate
		_arrow(_center(a),_center(b))
		if mode==Mode.MIRROR and reflected(a)!=b:
			_arrow(_center(reflected(a)),_center(reflected(b)))

func _draw_board() -> void:
	var region := Rect2()
	if help_level==1:
		region = Rect2(_center(suggestion.x),Vector2.ZERO).expand(_center(suggestion.y)).grow(95)
	for i in 64:
		if board[i]==".": continue
		var r := Rect2(_center(i)-Vector2(32,32),Vector2(64,64))
		r.position.y += 64.0*falls.get(i,0)*(1.0-motion)
		var echo := mode==Mode.MIRROR and selected>=0 and reflected(selected)==i
		if selected==i or echo:
			_panel(r,GOLD if echo else Color.WHITE,9)
			_panel(r.grow(-5),Color("#142d43"),8)
		_gem(int(board[i]),r.grow(-9 if selected==i or echo else -3),true)
		if help_level==1 and not region.has_point(_center(i)): draw_rect(r,Color("#142d4399"))
		if cut.has(i):
			if error.is_empty():
				draw_rect(r.grow(-3),Color.WHITE,false,5)
			else:
				draw_rect(r.grow(-3),Color.WHITE,false,7)
				draw_rect(r.grow(-3),Color("#df3826"),false,5)
	if help_level==4: _arrow(_center(suggestion.x),_center(suggestion.y))

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,548),Color("#142d43"))
	draw_texture_rect(art.textures.tower,Rect2(0,0,1280,548),false)
	draw_rect(Rect2(0,0,1280,548),Color("#112741a0"))
	draw_texture_rect(art.textures.brass,GRID.grow(70),false)
	_panel(GRID.grow(6),Color("#366076"),12)
	if preview: _draw_preview()
	else: _draw_board()
	var phase := wave_index if busy else tide+(preview_wave if preview else 0)
	if mode==Mode.MIRROR:
		draw_line(Vector2(358,14),Vector2(358,534),GOLD,4)
	elif mode==Mode.TIDAL and (busy or progress<order.length()):
		var up := rises(phase)
		for y in [130,282,434]:
			_label("↑" if up else "↓",Vector2(29,y),62,43,GOLD)
	_panel(Rect2(679,14,578,520),PAPER)
	_text_line([TITLES[level],"镜像窗","涨落潮"][mode],72,25,TEAL)
	if mode==Mode.TIDAL and (busy or progress<order.length()):
		_label("涨潮 ↑ 上浮" if rises(phase) else "退潮 ↓ 下落",Vector2(954,213),243,22,TEAL)
	if daily_colors: _text_line("每日委托  ·  %d 步"%history.size(),141,23,TEAL)
	if campaign:
		var info: String = ["横竖三连透光。","哥哥「四次……还差一盏。」","同时照亮来路和回路。"][level]
		_text_line(info,131,22,INK)
		_text_line("剩余铜簧  %d / 4" % remaining if level==1 else "水獭的笔记在日志里。",166,20,TEAL)
	_text_line("从左到右点亮光序",213,21,INK)
	for i in order.length():
		var r := Rect2(720+i*70,230,58,58)
		_panel(r.grow(3),TEAL if i<=progress else Color("#c4b398"),12)
		_gem(int(order[i]),r,i<=progress)
		if i<progress: draw_line(r.position+Vector2(4,65),r.end+Vector2(-4,7),TEAL,5)
	var caption := message
	if preview:
		_text_line("第 %d / %d 波 · 白框消除，虚影显示落点" % [preview_wave+1,preview.size()],332,21,TEAL)
		_text_line("演示不会改变棋盘" if showing_hint else "松手交换，滑回起点取消",367,21,INK)
		caption = " → ".join(preview.map(func(w): return "混光" if w.symbol=="!" else NAMES[int(w.symbol)]))
	else:
		_text_line(RULE[level],330,21,INK)
		var tip := "选中一片，按住相邻片预览，滑回取消。"
		if campaign and level>0: tip = ""
		if busy: tip = "白框是本波要消除的窗片。"
		elif progress==order.length(): tip = "本局完成，共交换 %d 次。" % history.size()
		_text_line(tip,364,20,TEAL)
	draw_multiline_string(FONT,Vector2(720,405),caption,HORIZONTAL_ALIGNMENT_LEFT,490,21,-1,ALERT if error and not preview else TEAL,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)

func _text_line(line: String,y: int,pt: int,color: Color) -> void:
	draw_string(FONT,Vector2(720,y),line,HORIZONTAL_ALIGNMENT_LEFT,500,pt,color)

# Rebuild undo snapshots with exactly the same rules as a live exchange.
func restore_moves(data: PackedByteArray) -> void:
	for i in range(0,data.size()-1,2):
		if remaining==0 or progress==order.length(): break
		var a := data[i]
		var b := data[i+1]
		var waves := resolve(board,a,b,tide)
		var next := _next_target(waves,progress)
		if waves.is_empty() or next<0: break
		history.append([board,progress,tide,a,b])
		if remaining>0: remaining -= 1
		board = waves.back().after
		tide += waves.size()
		progress = next
	if progress==order.length(): message = ENDINGS[level]
	elif history: message = "上次的光序还在，可以接着试。"
	_refresh()
