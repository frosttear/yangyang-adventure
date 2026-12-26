extends Control

signal finished
const Victory := preload("res://game/arcade/celebration.gd")
const Board := preload("res://game/arcade/calendar_board.gd")
const Store := preload("res://game/collection/collection.gd")
const FONT := preload("res://assets/ui/town-ui.otf")
const COLORS := ["dc8956","60a697","ecc267","b497c9","ea9285","89bad3","a7b964","deab76","e5a8b4","78c1ba","bd93ae","dda75d"]
var store: Store
var board: Board
var day := Store.today()
var level := 1
var fixed := {}
var shapes := []
var undo := []
var selected := -1
var note := ""
var hint := []
var checked := false
var origin: Vector2
var tray: Vector2
var tools: Vector2
var step: int
var columns: int
var vertical := false
var pitch := 110
var start := Vector2.ZERO
var pointer := Vector2.ZERO
var dragging := false
var held := -1
var grab := 0
var won := false
var picker := false

func layout(portrait: bool) -> void:
	size = get_parent().size
	vertical = portrait
	held = -1
	dragging = false
	if not board: _reset()
	else: _controls()

func _fit_puzzle() -> void:
	var mini := level==0
	step = (90 if vertical else 68) if mini else (80 if vertical else 60)
	var space := Vector2(640,560) if vertical else Vector2(480,420)
	origin = Vector2(40,14) if vertical else Vector2(18,66)
	if mini:
		origin += (space-board.grid*step)/2
		if vertical: origin.y = 24
	columns = (4 if vertical else 2) if mini else (6 if vertical else 3)
	pitch = 155 if mini and vertical else 110
	tray = Vector2(30,590) if vertical else Vector2(518,68)
	if mini: tray += Vector2(20,-90) if vertical else Vector2(55,0)
	tools = Vector2(30,826) if vertical else Vector2(872,80)

func _reset() -> void:
	board = Board.new(level)
	board.date(Time.get_date_dict_from_unix_time(day*86400))
	shapes = board.pieces.duplicate(true)
	fixed.clear()
	undo.clear()
	won = false
	selected = -1
	picker = false
	_changed()
	_controls()

func _changed() -> void:
	hint = []
	checked = false
	note = ["只露出金色的 %d 日，拼满其余格子"%Time.get_date_dict_from_unix_time(day*86400).day,"拼满木板，只露出金色日期","只露出金色的月、日和星期"][level]
	queue_redraw()

func _button(title: String,rect: Rect2,action: Callable,accent := false) -> void:
	var b := Button.new()
	b.text = title
	b.position = rect.position
	b.size = rect.size
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",23)
	preload("res://game/ui/button_style.gd").apply(b,accent,false)
	b.pressed.connect(action)
	add_child(b)

func _controls() -> void:
	_fit_puzzle()
	for b in get_children():
		remove_child(b)
		b.queue_free()
	queue_redraw()
	if picker:
		_month()
		return
	var wide := vertical
	var actions := ["旋转","翻面","撤销","提示","重来","难度 · "+["入门","普通","挑战"][level],"选日期","返回"]
	for i in actions.size():
		var cols := 4 if wide else 2
		var w := 165 if wide else 182
		var pos := tools+Vector2(i%cols*w,(i/cols)*75+(152 if wide else 122))
		_button(actions[i],Rect2(pos,Vector2(w-9,62)),_act.bind(i),i==6)
		if won and i<4: get_child(-1).disabled = true

func _act(i: int) -> void:
	match i:
		0,1:
			if selected<0: note = "先点一块木块"
			else:
				shapes[selected] = Board.turn(shapes[selected],i==1)
				_changed()
		2:
			if undo:
				fixed = undo.pop_back()
				selected = -1
				_changed()
			else: note = "还没有可以撤销的步骤"
		3: _help()
		4: _reset()
		5:
			level = (level+1)%3
			_reset()
		6:
			picker = true
			month = day
			_controls()
		7: finished.emit()
	queue_redraw()

func _help() -> void:
	if not checked:
		checked = true
		if board.solve(fixed):
			note = "还可以拼好，再点提示看落点"
		else:
			note = "当前无解，试试撤销"
			for i in fixed:
				var test := fixed.duplicate()
				test.erase(i)
				if board.solve(test):
					hint = fixed[i]
					note = "挪开描边的这块就有解"
					break
	elif board.result and not hint:
		selected = board.result.keys()[0]
		hint = board.result[selected]
		shapes[selected] = hint[3]
		note = "已转好，点描边处放下"

func _slot(i: int) -> Rect2:
	return Rect2(tray+Vector2(i%columns,i/columns)*pitch,Vector2.ONE*(pitch-6))

func _cell(pos: int) -> Vector2:
	return origin+Vector2(pos%8,pos/8)*step

func _at(point: Vector2) -> int:
	var v := ((point-origin)/step).floor()
	if v.x<0 or v.x>=board.grid.x or v.y<0 or v.y>=board.grid.y: return -1
	return int(v.x+8*v.y)

func _gui_input(e: InputEvent) -> void:
	if won or picker: return
	if e is InputEventMouseMotion and held>=0:
		pointer = e.position
		dragging = dragging or pointer.distance_to(start)>10
		queue_redraw()
	if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT: return
	if e.pressed:
		start = e.position
		grab = 0
		for i in board.count:
			if _slot(i).has_point(start) and not fixed.has(i):
				selected = i
				held = i
				queue_redraw()
				return
		var pos := _at(start)
		if not board.cells.has(pos): return
		for i in fixed:
			if fixed[i][1] & (1<<pos):
				held = i
				grab = pos-fixed[i][2]
				shapes[i] = fixed[i][3]
				return
		if selected>=0: _place(selected,pos)
		else:
			note = "先选木块，再点空格"
			queue_redraw()
	elif held>=0:
		var i := held
		held = -1
		if dragging:
			dragging = false
			_place(i,_at(_drop_point(e.position)))
		elif fixed.has(i):
			undo.append(fixed.duplicate())
			fixed.erase(i)
			selected = i
			_changed()
		grab = 0
		queue_redraw()

func _drop_point(point: Vector2) -> Vector2:
	# Fade out the finger offset near the last row so it stays reachable.
	var bottom := origin.y+step*(board.grid.y-0.5)
	return point-Vector2(0,clampf((bottom-point.y)*0.5,0,step))

func _candidate(i: int,pos: int) -> Array:
	if not board.cells.has(pos): return []
	var blocked := board.target
	for j in fixed:
		if j!=i: blocked |= fixed[j][1]
	var shape: Array = shapes[i]
	var anchors := [grab] if fixed.has(i) else shape
	for a in anchors:
		var base: int = pos-a
		if base<0 or pos%8<a%8: continue
		for move in board.options.get(base+shape[0],[]):
			if move[0]==i and move[3]==shape and not (move[1]&blocked): return move
	return []

func _place(i: int,pos: int) -> void:
	var move := _candidate(i,pos)
	if not move:
		note = "这里放不下，试试旋转或翻面"
		queue_redraw()
		return
	undo.append(fixed.duplicate())
	fixed[i] = move
	selected = -1
	_changed()
	if level==0 and fixed.size()<board.count and not board.solve(fixed):
		note = "这样会拼不完，试试撤销"
	if fixed.size()==board.count:
		var today := Store.today()
		var bonus := day==today and not _marked(day)
		if not store.win(today,true,false,day):
			note = "保存失败，撤销后再试"
			return
		won = true
		note = "盖章成功！星屑 +5" if bonus else "拼好了，日历已盖章！"
		_controls()
		Victory.start(self,Victory.Style.PAW,(origin+board.grid*step/2)/size)

var month := 0
var year_page := -1

func _years(first: int) -> void:
	year_page = clampi(first,0,9980)
	_controls()

func _choose_year(year: int) -> void:
	var d := Time.get_date_dict_from_unix_time(month*86400)
	# Browse from the first so a leap day never rolls into March.
	_browse(Time.get_unix_time_from_datetime_dict({"year":year,"month":d.month,"day":1})/86400)

func _year_grid(left: Vector2,d: Dictionary) -> void:
	for i in 20:
		var year := year_page+i
		if year==0: continue
		_button(str(year),Rect2(left+Vector2(i%5*127,i/5*80),Vector2(119,70)),_choose_year.bind(year),year==d.year)
	for i in 4:
		var offset: int = [-100,-20,20,100][i]
		_button(["前100年","前20年","后20年","后100年"][i],Rect2(left+Vector2(i*160,-75),Vector2(150,60)),_years.bind(year_page+offset))
		get_child(-1).disabled = (offset<0 and year_page==0) or (offset>0 and year_page==9980)
	_button("今年",Rect2(left+Vector2(300,335),Vector2(150,60)),_choose_year.bind(Time.get_date_dict_from_unix_time(Store.today()*86400).year))
	_button("返回",Rect2(left+Vector2(470,335),Vector2(150,60)),_browse.bind(month))

func _marked(at: int) -> bool:
	var d := Time.get_date_dict_from_unix_time(at*86400)
	return bool(int(store.data.calendar.get(str(d.year*100+d.month),0)) & (1<<(d.day-1)))

func _select(at: int) -> void:
	if day==at:
		picker = false
		_controls()
	else:
		day = at
		_reset()

func _browse(at: int) -> void:
	year_page = -1
	month = at
	_controls()

func _month() -> void:
	var d := Time.get_date_dict_from_unix_time(month*86400)
	var first: int = month-d.day+1
	var center := size/2
	var left := center-Vector2(315,165)
	if year_page>=0:
		_year_grid(left,d)
		return
	_button("%d 年 · 选年份"%d.year,Rect2(left+Vector2(158,-75),Vector2(203,60)),_years.bind(d.year/20*20))
	var n := 0
	while Time.get_date_dict_from_unix_time((first+n)*86400).month==d.month:
		var at: int = first+n
		_button(str(n+1),Rect2(left+Vector2(n%7*90,n/7*65),Vector2(82,58)),_select.bind(at),_marked(at))
		n += 1
	_button("上个月",Rect2(left+Vector2(0,-75),Vector2(145,60)),_browse.bind(first-1))
	get_child(-1).disabled = d.year==1 and d.month==1
	_button("下个月",Rect2(left+Vector2(475,-75),Vector2(145,60)),_browse.bind(first+n))
	get_child(-1).disabled = d.year==9999 and d.month==12
	_button("今天",Rect2(left+Vector2(300,335),Vector2(150,60)),_select.bind(Store.today()))
	_button("返回",Rect2(left+Vector2(470,335),Vector2(150,60)),_select.bind(day))

func _text(s: String,p: Vector2,w: int,px: int,color := Color("ffedcb")) -> void:
	draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_CENTER,w,px,color)

func _block(p: Vector2,w: int,i: int) -> void:
	var c := Color(COLORS[i])
	draw_rect(Rect2(p+Vector2(1,2),Vector2(w-2,w-2)),c.darkened(0.32))
	draw_rect(Rect2(p+Vector2(1,1),Vector2(w-2,w-5)),c)
	draw_line(p+Vector2(3,3),p+Vector2(w-3,3),c.lightened(0.4),2)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("362115d9"))
	for box in [Rect2(origin-Vector2.ONE*8,board.grid*step+Vector2.ONE*14),Rect2(tray-Vector2.ONE*8,Vector2(columns,2 if vertical else 4)*pitch+Vector2.ONE*10)]:
		if picker: break
		draw_rect(box,Color("91613f"))
		draw_rect(box,Color("dea56d"),false,3)
	if picker:
		var d := Time.get_date_dict_from_unix_time(month*86400)
		if year_page>=0:
			_text("选择年份 · 保留 %d 月"%d.month,size/2+Vector2(-315,212),290,23)
			return
		_text("%d 月"%d.month,size/2+Vector2(52,-199),102,29)
		_text("金色为已盖章日期",size/2+Vector2(-315,212),290,25)
		return
	var d := Time.get_date_dict_from_unix_time(day*86400)
	var width := 650 if vertical else 356
	_text("%d 年 %d 月 %d 日 · 周%s"%[d.year,d.month,d.day,"日一二三四五六"[d.weekday]],tools+Vector2(0,28),width,26)
	_text(note,tools+Vector2(0,67),width,22,Color("ffd288"))
	_text("选个新日期，或换个难度再拼" if won else "拖动或点选摆放 · 点已放木块收回",tools+Vector2(0,102),width,20)
	if not vertical:
		_text("羊羊的木头日历",Vector2(18,43),480,29)
		_text("今日首次拼好可得 5 星屑",Vector2(510,43),345,21)
	else:
		_text("今日首次拼好可得 5 星屑",tools+Vector2(0,136),width,21)
	for p in board.cells:
		var gold := bool(board.target & (1<<p))
		draw_rect(Rect2(_cell(p),Vector2.ONE*(step-2)),Color("ffc34e") if gold else Color("edd2a1"))
		_text(board.cells[p],_cell(p)+Vector2(0,step*0.63),step,24,Color("603820"))
	for i in board.count:
		var slot := _slot(i)
		draw_rect(slot,Color("604638"))
		if fixed.has(i):
			var center := slot.get_center()
			var ink := Color(COLORS[i])
			draw_circle(center+Vector2(0,9),12,ink)
			for toe in [Vector2(-15,-4),Vector2(-5,-14),Vector2(6,-14),Vector2(15,-4)]:
				draw_circle(center+toe,5,ink)
			if dragging and held==i: continue
			for p in fixed[i][3]: _block(_cell(fixed[i][2]+p),step,i)
			continue
		if selected==i: draw_rect(slot,Color("ffd477"),false,4)
		var extent := Vector2.ZERO
		for p in shapes[i]: extent = extent.max(Vector2(p%8,p/8)+Vector2.ONE)
		var tile := 34 if pitch>110 else 24
		for p in shapes[i]: _block(slot.get_center()+(Vector2(p%8,p/8)-extent/2)*tile,tile,i)
	var outline := hint
	if dragging:
		var point := _drop_point(pointer)
		outline = _candidate(held,_at(point))
		if not outline:
			var a: int = grab if fixed.has(held) else shapes[held][0]
			for p in shapes[held]:
				_block(point+Vector2(p%8-a%8,p/8-a/8)*step-Vector2.ONE*step/2,step,held)
	if outline:
		for p in outline[3]:
			var at := _cell(outline[2]+p)
			if dragging: _block(at,step,held)
			draw_rect(Rect2(at+Vector2.ONE*3,Vector2.ONE*(step-7)),Color("166753"),false,5)
