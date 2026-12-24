extends "res://game/core/story_book.gd"
signal ending_shown
signal next_level

const Puzzle := preload("res://game/levels/snow/snow_puzzles.gd")
const Walk := preload("res://game/levels/snow/snow_walk.gd")
const S := Puzzle.Stage
const CHAPTERS := ["第九章   ·   雪坡驿站","第十章   ·   冰上的热茶","第十一章   ·   无名的信","第十二章   ·   明年的邮戳"]
const WISHES := ["明年，还和大家一起拍照吧。","下一场雪，换我陪你送信。","走错路也没关系，记得回家吃点心。"]
const STORY := {
	S.INTRO: ["寄给明年的我","兔子从相馆取了五张合照。等她送完最后一张，雪已经盖住了石桥。","兔子「还得往山坡送热茶和毯子。羊羊，陪我跑一趟？这回我真认得路。」","跟上兔子"],
	S.LETTER: ["毯子里的一封信","羊羊抖开最后一条毯子，一封信掉了出来。封口画着金信封，邮戳是去年的。","兔子「名字都洇了。等等，背面还夹着张寄存票。」","收好旧信"],
	S.READ: ["给一年后的我","兔子「是我写的……“明年的我，你还会在那块路牌底下兜圈子吗？”」","羊羊「那今天呢？」　兔子「送了五张照片，一趟没走错。」","去看红邮筒"]}
const TASKS := {
	S.SIGN: ["木纹里的路","从左上铜钉到右下铜钉，接通白色刻痕。点两块交换，选中一块也能左右翻面。","先看哪块木片的刻痕碰得到最上面的钉孔。"],
	S.FIRST: ["第一趟  ·  雪堆","雪橇碰到雪堆、岸边或另一辆车才停。让两辆车停在各自的字印上。","茶车下方正好有一堆雪。"],
	S.SECOND: ["第二趟  ·  借个肩膀","第二批热茶要送到冰面中央。那里连一小堆雪都没有。","让另一辆车当挡板。"],
	S.LAST: ["第三趟  ·  差一格","桌脚下的冰裂了。茶桌往右挪了一格，毯架还在原处。","停对的车也可以先借走。"],
	S.RACK: ["五格寄存架","按两张纸上的线索整理物件。依次点两张木牌交换位置。","把毛线帽和茶杯看成一对。灯前面至少有几件东西？"],
	S.PRESS: ["旧压印机","每根手柄带动两个字轮向前一格。让试印纸和寄存票相同，查出收件人。","看看左边的字轮，印到了纸的哪一头？"]}
const DONE := {
	S.SIGN:["刻痕连成了一条路。沿着冰场走，就能到驿站。","挂回路牌"],
	S.FIRST:["第一批客人捧到了热茶。兔子又装满了两辆车。","再送一趟"],
	S.SECOND:["咔嚓！茶桌下传来一声轻响。","去看看"],
	S.LAST:["毯子底下露出了一个小小的纸角。","展开毯子"],
	S.RACK:["信背面的三个箭头依次指着第三格、第一格和第二格。把这三枚印记拓到寄存票上吧。","带上寄存票"],
	S.PRESS:["抽屉弹开了！里面装着一张去年的收件人画像。","翻看画像"]}
const ARROWS := ["←","↑","↓","→"]
const CARGO := ["茶","毯"]
const DYES := [Color("#ad482c"),Color("#674985")]
var game := Puzzle.new()
var walk: Walk
var wish := 0
var notes := false
var feedback := ""
var asked := false
var press_help := 0
const HELP_LABELS := ["问兔子","再问问","带我做","收起帮助"]
const HANDLES := ["左＋中","中＋右","左＋右"]
var motion := 1.0
var previous := []

func _init() -> void:
	level_name = "第三关"

func _resume(detail: Vector2i) -> void:
	wish = clampi(detail.y,0,WISHES.size()-1)
	_enter(detail.x,detail == Vector2i.ZERO)

func _enter(at: int, save := true) -> void:
	if walk:
		walk.pause_walk(true)
		walk.queue_free()
		walk = null
	game.start(at)
	asked = false
	press_help = 0
	notes = false
	motion = 1.0
	feedback = ""
	if at in Walk.OBJECTIVES:
		walk = Walk.new()
		add_child(walk)
		walk.setup(at,art.textures,0)
		walk.reached.connect(_enter)
		walk.journal_requested.connect(journal.toggle)
		walk.controls.activated.connect(journal.set_strip_visible.bind(true))
		walk.map_requested.connect(_notebook)
	_refresh()
	if save:
		checkpoint.emit(Vector2i(at,wish))

func _notebook() -> void:
	notes = not notes
	walk.pause_walk(notes)
	_refresh()

func _next() -> void:
	_play(LATCH)
	_enter(game.stage+1)

func _refresh() -> void:
	_board_gestures(game.stage in [S.FIRST,S.SECOND,S.LAST] and not game.solved(),_ice_input,_ice_redraw)
	_layout_journal(not notes and game.stage != S.END, walk)
	for b in buttons.get_children():
		buttons.remove_child(b)
		b.queue_free()
	queue_redraw()
	var s := game.stage
	if s in STORY or s in [S.RECIPIENT,S.WRITE]:
		journal.open_button.position = Vector2(32,18)
	if walk:
		if notes: _button("收起笔记",Rect2(520,425,240,64),_notebook,true)
		return
	if s == S.END:
		ending_shown.emit()
		_ending_controls("第三关 cleared",next_level.emit,WISHES[wish])
	elif s in STORY:
		_button(STORY[s][3],Rect2(815,411,340,68),_next,true)
	elif s in [S.RECIPIENT,S.WRITE]:
		var choices := WISHES if s == S.WRITE else ["送信的兔子","蓝窗后的小熊","桥边的水獭"]
		for i in choices.size():
			_button(choices[i],Rect2(665,204+i*80,530,66),_choose.bind(i),false)
	elif game.solved():
		_button(DONE[s][1],Rect2(868,370,364,70),_next,true)
	else:
		_puzzle_controls(s)

func _puzzle_controls(s: int) -> void:
	var can_clear := s in [S.SIGN,S.RACK] and game.selected >= 0
	_tool_row(_tools,447,can_clear or not game.history.is_empty(),HELP_LABELS[press_help])
	if s in [S.SIGN,S.RACK]:
		for i in 5:
			_button("",_slot(i),_act.bind(i),false,true)
		if s == S.SIGN: _row(["左右翻面"],_flip,361)
	elif s == S.PRESS:
		var next := -1
		if press_help==3:
			var counts := game.lever_counts()
			next = counts.find_custom(func(n): return n>0)
		_row(HANDLES,_act,362,next)
	else:
		for i in 2:
			_button("",Rect2(_ice(game.state[i]),Vector2(66,66)),_select.bind(i),false,true)
		_row(["热茶","毯子"],_select,280,game.selected)
		_row(ARROWS,_act,355)

func _choose(i: int) -> void:
	if game.stage == S.WRITE:
		wish = i
	elif i != 0:
		feedback = "羊羊想了想，谁的耳尖总是折着呢？"
		queue_redraw()
		return
	_next()

func _select(i: int) -> void:
	game.selected = i
	_refresh()

func _tools(i: int) -> void:
	motion = 1.0
	feedback = ""
	match i:
		0: game.undo()
		1: game.start(game.stage)
		2 when game.stage == S.PRESS:
			press_help = (press_help+1)%HELP_LABELS.size()
		2:
			feedback = TASKS[game.stage][2]
			if asked and game.stage in [S.FIRST,S.SECOND,S.LAST]:
				var path := game.route()
				if path.is_empty():
					feedback = "两辆车都卡住了。试试撤销或重来。"
				else:
					var move: int = path[0]
					feedback = "从这里试试  %s  %s" % [CARGO[move/4],ARROWS[move%4]]
			asked = true
	_play(CLICK)
	_refresh()

func _act(i: int) -> void:
	feedback = ""
	previous = game.state.duplicate()
	if game.stage == S.SIGN and i == -1 and game.selected < 0:
		feedback = "先选一块想翻面的木片。"
	game.act(i)
	var sliding := game.stage in [S.FIRST,S.SECOND,S.LAST] and previous != game.state
	motion = 0.0 if sliding else 1.0
	_play(LATCH if game.solved() else (SLIDE if sliding else CLICK))
	_refresh()

func _flip(_index: int) -> void:
	_act(-1)

func _input(event: InputEvent) -> void:
	if busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	if notes and event.keycode in [KEY_J,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_notebook()
	elif game.stage in [S.FIRST,S.SECOND,S.LAST] and not game.solved():
		var i := [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT,KEY_A,KEY_W,KEY_S,KEY_D].find(event.keycode)
		if i >= 0:
			get_viewport().set_input_as_handled()
			_act(i%4)
		elif event.keycode == KEY_TAB:
			get_viewport().set_input_as_handled()
			_select(1-game.selected)

func _process(delta: float) -> void:
	if motion < 1:
		motion = minf(1,motion+delta*4.5)
		queue_redraw()

func _slot(i: int) -> Rect2:
	return Rect2(108+i*125,105,123,342) if game.stage==S.SIGN else Rect2(78+i*142,116,132,151)

func _ice(cell: int) -> Vector2:
	return Vector2(193+66*(cell%7),43+66*(cell/7))

func _text(line: String,x: int,y: int,w: int,font_size := 24,color := INK) -> void:
	if Faces.paint(self,art.textures,line,Vector2(x,y),w,font_size,color): return
	draw_multiline_string(FONT,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,w,font_size,-1,color,TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND)

func _draw() -> void:
	if loading:
		_label(loading,Vector2(0,264),1280,32,PAPER)
		return
	if walk and not notes:
		return
	var s := game.stage
	var chapter := 0 if s < S.POND else (1 if s < S.DOOR else (2 if s < S.DESK else 3))
	if s == S.END:
		_ending_picture(art.textures["winterletter"])
		return
	var picture := "slope" if s <= S.DOOR else "posthouse"
	draw_texture_rect(art.textures[picture],Rect2(-182,0,1644,548),false)
	draw_rect(Rect2(0,0,1280,548),Color("#10263273"))
	if notes:
		_panel(Rect2(246,40,788,470),PAPER)
		_label(CHAPTERS[chapter],Vector2(246,110),788,32,TEAL)
		_text(walk.notes(),303,175,680)
	elif s in STORY:
		_panel(Rect2(728,32,515,483),PAPER)
		_text(CHAPTERS[chapter],766,87,437,22,TEAL)
		_text(STORY[s][0],766,146,437,35)
		_text(STORY[s][1],766,203,437,23)
		_text(STORY[s][2],766,327,437,23,TEAL)
	elif s in [S.RECIPIENT,S.WRITE]:
		_panel(Rect2(58,45,1164,458),PAPER)
		if s == S.RECIPIENT:
			draw_texture_rect(Walk.BUNNY,Rect2(230,90,202,370),false,Color("#70412b"))
			_text("一只耳朵折了下来。\n这封信该交给谁？",667,118,520,29)
			_text(feedback,667,476,521,22,TEAL)
		else:
			_panel(Rect2(117,118,490,312),Color("#fffaf0"))
			_label("给明年的羊羊",Vector2(117,249),490,35)
			_label("第一场雪时拆开",Vector2(117,315),490,23,TEAL)
			_text("羊羊蘸了蘸墨水，想写下哪句话？",667,149,521,28)
	else:
		_panel(Rect2(22,16,810,516),Color("#193b45eb"))
		_panel(Rect2(844,16,416,516),PAPER)
		_text(CHAPTERS[chapter],860,56,246,20,TEAL)
		_text(TASKS[s][0],868,113,370,32)
		var line: String = DONE[s][0] if game.solved() else TASKS[s][1]
		if s==S.PRESS and press_help and not game.solved():
			_press_guide()
		else:
			_text(line,868,161,364,23)
		if feedback: _text(feedback,868,255 if s in [S.FIRST,S.SECOND,S.LAST] else 281,364,21,TEAL)
		match s:
			S.SIGN: _sign()
			S.RACK: _rack()
			S.PRESS: _press()
			_: _pond()

func _sign() -> void:
	_label("雪坡旧路牌",Vector2(22,73),810,27,PAPER)
	for i in 5:
		var r := _slot(i)
		_panel(r,GOLD if i==game.selected else Color("#bf8051"),6)
		_panel(r.grow(-5),Color("#a56740"),4)
		var ends := game.edges(game.state[i])
		var left := r.position + Vector2(0,45+ends.x*50)
		var right := r.position + Vector2(125,45+ends.y*50)
		for j in 6:
			var p := r.position+Vector2(0,45+50*j)
			draw_line(p,p+Vector2(123,0),Color("#835038"),2)
		var route := PackedVector2Array([left,left+Vector2(25,0),right-Vector2(25,0),right])
		draw_polyline(route,INK,15,true)
		draw_polyline(route,PAPER,8,true)
	for p in [Vector2(88,150),Vector2(753,400)]:
		draw_circle(p,23,INK)
		draw_circle(p,17,GOLD)
		draw_circle(p,7,INK)
	_label("铜钉之间的刻痕要连成一条线",Vector2(22,496),810,23,PAPER)

func _sled_at(point: Vector2) -> int:
	for i in 2:
		if Rect2(_ice(game.state[i]),Vector2(66,66)).has_point(point): return i
	return -1

func _ice_redraw(_index: int) -> void:
	queue_redraw()

func _ice_input(point: Vector2,index: int,tap: bool) -> void:
	var sled := _sled_at(point)
	if sled>=0: _select(sled)
	if not tap: _act(index)

func _ice_preview(control: Gestures) -> void:
	if not control or not control.visible or control.direction<0 or game.solved(): return
	var sled := _sled_at(control.origin)
	if sled<0: sled = game.selected
	var stop: int = game.slide(game.state,sled,control.direction)[sled]
	draw_circle(_ice(stop)+Vector2(33,33),30,GOLD,false,6,true)

func _pond() -> void:
	_paint_pond()
	_ice_preview(gestures)

func _paint_pond() -> void:
	var goal := game.destination
	_panel(Rect2(185,35,478,478),GOLD,10)
	for i in 49:
		var p := _ice(i)
		var r := Rect2(p,Vector2(66,66))
		draw_rect(r,Color("#b6deeb") if i%2 else Color("#c4e7f1"))
		draw_rect(r,Color("#e8fbff"),false,1)
		if i in Puzzle.ROCKS:
			_panel(r.grow(-2),Color("#527784"),12)
			_panel(Rect2(p+Vector2(3,3),Vector2(60,40)),Color("#f4ffff"),13)
		elif i in goal:
			var k := goal.find(i)
			_panel(r.grow(-3),DYES[k],31)
			_panel(r.grow(-7),PAPER,28)
			_label(CARGO[k],p+Vector2(0,44),66,29,DYES[k])
	for i in 2:
		var p := _ice(game.state[i])
		if motion < 1:
			p = _ice(previous[i]).lerp(p,1-pow(1-motion,2))
		var r := Rect2(p,Vector2(66,66))
		_panel(r,INK,12)
		_panel(r.grow(-3),GOLD if i==game.selected else PAPER,10)
		_panel(r.grow(-8),DYES[i],7)
		_label(CARGO[i],p+Vector2(0,43),66,30,PAPER)
		if game.state[i]==goal[i] and motion==1:
			draw_circle(p+Vector2(54,12),10,TEAL)
			draw_polyline(PackedVector2Array([p+Vector2(48,12),p+Vector2(53,16),p+Vector2(59,8)]),PAPER,3)
	_label("%d 步" % game.history.size(),Vector2(666,94),158,23,PAPER)
	_label("圆印",Vector2(25,202),154,24,PAPER)
	_label("停靠处",Vector2(25,235),154,21,GOLD)
	_label("方牌",Vector2(25,339),154,24,PAPER)
	_label("雪橇",Vector2(25,372),154,21,GOLD)
	_label("Tab 换车",Vector2(666,479),158,20,PAPER)

func _rack() -> void:
	_label("寄存单上的四行字",Vector2(22,76),810,27,PAPER)
	for i in 5:
		var r := _slot(i)
		_panel(r,GOLD if game.selected==i else Color("#bf8051"),12)
		_panel(r.grow(-6),PAPER,9)
		_label(str(i+1),r.position+Vector2(0,38),132,21,TEAL)
		_label(Puzzle.ITEMS[game.state[i]],r.position+Vector2(0,114),132,54)
	for i in 4:
		_text("·  "+Walk.NOTES[i],93,326+i*48,690,25,PAPER)

func _press_guide() -> void:
	var target := game.ticket.map(func(i): return Puzzle.ITEMS[i])
	var paper := "、".join(target)
	target.reverse()
	_text("兔子「试印纸左右是反的。要印出%s，字轮就得排成%s。」" % [paper,"、".join(target)],868,156,364,21)
	if press_help==1:
		_text("还差几格？来，咱们数一数。",868,284,364,20,TEAL)
	elif press_help==2:
		_text("一次转两个轮，转五格就回到原字。要我陪你试一遍吗？",868,275,364,20,TEAL)
	else:
		_text("按亮起的手柄。下方是各自还要按的次数。",868,259,364,19,TEAL)
		var counts := game.lever_counts()
		for i in 3:
			_label("%d 次" % counts[i],Vector2(868+123*i,343),117,24,TEAL)

func _press() -> void:
	_label("字轮顺序     帽  →  杯  →  信  →  灯  →  铃  →  帽",Vector2(22,79),810,24,PAPER)
	if press_help>=2 and not game.solved():
		_label("字轮还差",Vector2(66,509),155,22,GOLD)
		var gaps := game.wheel_gaps()
		for i in 3:
			_label("已对齐" if gaps[i]==0 else "%d 格" % gaps[i],Vector2(270+157*i,509),115,22,GOLD)
	for row in 3:
		var y := 110+row*130
		_label(["字  轮","试印纸","寄存票"][row],Vector2(66,y+64),155,26,PAPER)
		var items: Array = [game.state,game.imprint(),game.ticket][row]
		_panel(Rect2(238,y,496,103),Color("#9d643d") if row==0 else PAPER,13)
		for i in 3:
			var x := 270+i*157
			if row==0: _panel(Rect2(x,y+7,115,88),GOLD,18)
			else: draw_circle(Vector2(x+57,y+51),40,Color("#a44230"),false,3,true)
			_label(Puzzle.ITEMS[items[i]],Vector2(x,y+67),115,41,INK if row==0 else Color("#a44230"))

const JOURNAL_ROWS := [
	[[S.INTRO,S.SIGNPOST,S.SIGN], "木纹里的路", "雪盖住了小路，路牌上的白色刻痕也断成了几截。木片拼回原位，羊羊和兔子才看清，去驿站得先经过冰场。"],
	[[S.POND,S.FIRST], "第一趟雪橇", "雪橇一上冰面就停不下来。好在岸边堆着雪，第一批客人总算捧到了热茶。兔子转身又装满了两辆车。"],
	[[S.SECOND], "第二趟雪橇", "冰场中央连一小堆雪都没有，两辆雪橇只好互相挡一挡。车刚停稳，茶桌底下忽然传来一声轻轻的咔嚓。"],
	[[S.LAST], "第三趟雪橇", "茶桌下的冰裂了，大家把桌子挪开一格。最后一趟送完，羊羊抖开毯子，一封盖着去年邮戳的信掉了出来。"],
	[[S.LETTER,S.DOOR], "金信封", "信上的名字已经洇开了，背面却夹着一张寄存票。封口上那只金信封，和驿站绿门上的记号一模一样。"],
	[[S.SHELF], "两半寄存单", "驿站里，寄存单散成了两半。单看一张，怎么都对不上架上的物件。把两张摆在一起，空着的几格终于有了着落。"],
	[[S.RACK], "五格寄存架", "五件寄存物各归原位，信背面的箭头也有了意思。羊羊照着顺序拓下三枚印记，带着寄存票来到旧压印机前。"],
	[[S.DESK,S.PRESS], "旧压印机", "试印纸上的图案终于和寄存票对上了。抽屉咔哒一响，里面躺着一张去年的画像。名字虽然看不清，模样却还认得出来。"],
	[[S.RECIPIENT], "无名的信", "画像上的收件人竟然就是兔子。去年还常走错路的她，给一年后的自己寄了封信。今年五张照片一张都没送错，倒是信迷了路。"],
	[[S.READ,S.MAILBOX,S.WRITE], "明年的邮戳", "寄出了给明年的信。"]]

func _fill_journal() -> void:
	journal.opening_story = "兔子送完第五张合照，桥上已经积了一层雪。她搓了搓冻红的爪子，问羊羊能不能再陪她跑一趟。山坡上还有人等着热茶和毯子。"
	if walk:
		walk.controls.reset_input()
	var s := game.stage
	var goal := ""
	if walk:
		goal = walk.objective
	elif s in TASKS:
		goal = DONE[s][1] if game.solved() else TASKS[s][1]
	elif s in STORY:
		goal = STORY[s][3]
	elif s == S.RECIPIENT:
		goal = "对照画像，找出旧信的收件人。"
	elif s == S.WRITE:
		goal = "选一句话写给明年的自己。"
	var guide: String = {
		S.SIGNPOST:"沿雪坡向右走，到木牌下查看。",
		S.POND:"走到冰面中央，靠近装货的雪橇。",
		S.DOOR:"沿冰面往右走，留意门上的邮戳。",
		S.SHELF:"跳到高处找纸片，随身笔记会记下找到的线索。" if s==S.SHELF and walk.slips!=3 else "两张纸上的条件要同时满足。",
		S.DESK:"压印机在右边的高台上。",
		S.MAILBOX:"跳上右侧邮筒旁的小凳子。"
	}.get(s,"")
	if s in TASKS and not game.solved():
		guide = TASKS[s][2]
	if s==S.PRESS and not game.solved():
		guide = "点「问兔子」看试印方向，再问可查看差几格。选「带我做」可跟着当前盘面逐步操作。"
	_record_tasks(JOURNAL_ROWS, s, goal, guide)
