extends "res://game/core/water_story.gd"

signal ending_shown
signal next_level

const T := preload("res://game/levels/tide/tide_state.gd")
const S := T.Stage
const Walk := preload("res://game/levels/tide/tide_walk.gd")
const Board := preload("res://game/levels/tide/tide_demo.gd")
const GLASS := Rect2(114,75,402,402)
const MARKS := [-2,0,3]
var stage := S.INTRO
var bits := 0
var moves := PackedByteArray()
var walk: Walk
var board: Board
var feedback := ""
var flipped := false
var shift := 0
var wiping := false

func _init() -> void:
	journal.optional_clues = true
	level_name = "第五关"

func _resume(detail: Vector2i) -> void:
	_enter(detail.x,detail.y)

func _enter(at: int,data := 0) -> void:
	if walk:
		walk.pause_walk(true)
		walk.queue_free()
		walk = null
	if board:
		board.hide()
		board.queue_free()
		board = null
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	mechanism = -1
	stage = at
	bits = data & 15 if stage==S.FIND else data
	if stage not in T.WINDOWS: moves.clear()
	feedback = ""
	wiping = false
	if stage in T.WINDOWS:
		board = Board.new()
		board.campaign = true
		board.art = art
		board.level = T.WINDOWS.find(stage)
		add_child(board)
		board.restore_moves(moves)
		board.finished.connect(_leave_board)
	elif stage==S.FIT:
		_open_lock(Lock.SPRINGS,data,_lock_saved,_enter.bind(S.SECOND))
	elif stage==S.TRAIL:
		_open_lock(Lock.PRINTS,data,_lock_saved,_enter.bind(S.POOL))
	elif stage==S.INTRO:
		_button("走下旋梯",Rect2(804,395,254,64),_enter.bind(S.KNOCK),true)
	elif stage==S.CLEAN:
		bits &= 63
		if bits==63: _clean_done()
	elif stage==S.END:
		ClearScreen.stamp(buttons,"第五关 cleared")
		ending_shown.emit()
		_button("进入下一关",Rect2(1035,452,222,62),next_level.emit,true)
		_button("回到标题",Rect2(35,453,182,62),_title,true)
	else:
		walk = Walk.new()
		add_child(walk)
		walk.setup(stage,art.textures,bits)
		walk.reached.connect(_reached)
		walk.journal_requested.connect(journal.toggle)
		walk.controls.activated.connect(journal.set_strip_visible.bind(true))
	_layout_journal(stage!=S.END,walk)
	if board:
		journal.open_button.position = Vector2(1065,32)
		journal.open_button.size = Vector2(156,60)
	else: checkpoint.emit(Vector2i(stage,bits))
	queue_redraw()

func _lock_saved(data: int) -> void:
	bits = data

func _reached(next: int) -> void:
	if stage==S.INSTALL: _enter(S.FIT)
	elif stage==S.TRACK: _enter(S.TRAIL)
	elif next==stage:
		bits = walk.flags
	elif stage==S.POOL:
		walk.pause_walk(true)
		_layout_journal(true,null)
		_button("去借一束光",Rect2(830,408,277,63),_enter.bind(S.BACK),true)
		queue_redraw()
	elif stage==S.ALIGN:
		walk.pause_walk(true)
		_layout_journal(true,null)
		_button("左移",Rect2(754,324,135,60),_shift.bind(-1))
		_button("翻面",Rect2(899,324,135,60),_flip)
		_button("右移",Rect2(1044,324,135,60),_shift.bind(1))
		_button("对光",Rect2(754,413,425,62),_align,true)
		queue_redraw()
	else:
		_play(LATCH)
		_enter(next)

func _shift(direction: int) -> void:
	shift = clampi(shift+direction,-2,1)
	feedback = ""
	_play(CLICK)
	queue_redraw()

func _flip() -> void:
	flipped = not flipped
	feedback = ""
	_play(CLICK)
	queue_redraw()

func _groove(mark: int) -> int:
	return shift+1+(mark if flipped else -mark)

func _align() -> void:
	if MARKS.all(func(mark): return _groove(mark) in MARKS):
		_play(LATCH)
		_enter(S.CROSS)
	else:
		feedback = "两头的刻痕都偏了。" if not flipped else "刻痕和反光还差一点。"
		_play(CLICK)
		queue_redraw()

func _leave_board() -> void:
	if board.progress==board.order.length():
		_play(GATE)
		_enter(stage+1)
	else:
		journal.toggle()

func _fill_journal() -> void:
	journal.opening_story = "开春了，海雾漫过灯塔脚下的礁滩。水獭把灯转了一圈又一圈，船都找着家了。可羊羊顺着他的爪尖往下一看，塔底下还是黑的。"
	if walk: walk.controls.reset_input()
	var goal: String = T.GOALS[stage]
	if walk:
		goal = walk.objective
		if walk.conversation: goal += "\n\n"+walk.conversation
	if board:
		var sequence := ""
		for digit in board.order: sequence += "日菱月花星心"[int(digit)]
		goal += " · "+sequence+"（%d/%d）" % [board.progress,board.order.length()]
	if stage==S.CLEAN and bits==63: goal = "盐霜擦干净了，打开潮汐窗"
	if stage==S.POOL and walk and not walk.visible: goal = "回灯塔借一束光"
	_record_tasks([
		[[S.INTRO,S.KNOCK,S.CLEAN],"窗外的访客","窗外来了一只小螃蟹。妹妹趁退潮出去捡贝壳，平时哥哥敲两下，她也回两下。今天哥哥等了好久，窗外一直静悄悄的。"],
		[[S.FIRST],"雾里的浮标","水獭找出了灯谱。原来礁滩上的小灯都连着这扇窗。第一束光穿过海雾，浮标亮了起来，羊羊总算看清了脚下的石头。"],
		[[S.OUT,S.FIND,S.INSTALL],"散落的铜簧","羊羊沿着礁石一路找过去，捡回了散落的四枚铜簧。带回灯塔一看，窗框上正好空着四个位置。"],
		[[S.FIT],"铜簧的刻度","铜簧看着相像，刻度却各有不同。最后一枚扣进灯座，窗框里传来两声轻响。羊羊想起了小螃蟹兄妹的暗号。"],
		[[S.SECOND],"一拨两响","这回，窗上的光一拨就响了两声。灯光往礁滩深处挪去，湿漉漉的石头上露出一串横着走的小脚印。"],
		[[S.FOLLOW,S.TRACK,S.TRAIL,S.POOL],"横着走的脚印","兄妹隔着潮池见了面。妹妹守着三只怕黑的小蟹，前头的灯一亮，后面又黑了。哥哥留下来陪他们说话，羊羊回灯塔找水獭。"],
		[[S.BACK,S.RETURN,S.TURN,S.THIRD],"留给回程的光","羊羊把潮池的事讲给水獭听。只照亮领路的那只小蟹，走在最后的就会害怕。这一次，潮池两岸的灯一起亮着，给落在后面的小家伙也留了光。"],
		[[S.TAKE,S.CARRY,S.SHORE,S.ALIGN],"反过来的刻片","羊羊把刻片带回潮池，翻过来对着水面。碎光接成一条路，一阶一阶，刚好够小蟹们横着走过去。"],
		[[S.CROSS],"走过的路","小蟹们平安过了潮池。"]
	],stage,goal,T.GUIDES[stage])

func _input(event: InputEvent) -> void:
	if stage!=S.CLEAN or busy or bits==63 or journal.overlay.visible: return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		wiping = event.pressed and GLASS.has_point(make_canvas_position_local(event.position))
	elif not (event is InputEventScreenDrag or event is InputEventMouseMotion):
		return
	if not wiping: return
	var p := make_canvas_position_local(event.position)
	if not GLASS.has_point(p): return
	get_viewport().set_input_as_handled()
	var i := int((p.x-GLASS.position.x)/134)+3*int((p.y-GLASS.position.y)/201)
	if bits&(1<<i): return
	bits |= 1<<i
	_play(SLIDE)
	if bits==63: _clean_done()
	queue_redraw()

func _clean_done() -> void:
	_button("打开潮汐窗",Rect2(765,390,314,62),_enter.bind(S.FIRST),true)

func _backdrop(key: String) -> void:
	draw_texture_rect(art.textures[key],Rect2(0,0,1280,548) if key=="tower" else Rect2(-182,0,1644,548),false)
	draw_rect(Rect2(0,0,1280,548),Color("#11243499"))

func _draw() -> void:
	if loading:
		_label(loading,Vector2(0,260),1280,32,PAPER)
		return
	if board or (walk and walk.visible): return
	if mechanism>=0:
		_draw_lock(art.textures.tower if stage==S.FIT else art.textures.reef)
		return
	match stage:
		S.INTRO:
			_backdrop("tower")
			_panel(Rect2(170,79,940,403),PAPER)
			_label("第五关　潮汐窗",Vector2(170,151),940,38,TEAL)
			_label("开春了。羊羊回到渡口，海雾正漫过灯塔脚下的礁滩。",Vector2(170,224),940,26)
			_label("水獭把灯转了一圈，又一圈。海上的船都回来了。",Vector2(170,273),940,26)
			_label("水獭「船都找着家了。可塔底下还黑着呢。」",Vector2(170,322),940,26)
			_label("笃，笃。旋梯下传来两声轻响。",Vector2(204,435),550,24,TEAL)
		S.CLEAN:
			_backdrop("tower")
			draw_texture_rect_region(art.textures.tower,GLASS,Rect2(1082,200,306,230))
			draw_texture_rect(art.textures.brass,GLASS.grow(45),false)
			draw_texture_rect_region(art.textures.siblings,Rect2(220,265,193,193),Rect2(0,0,256,256))
			for i in 6:
				if bits&(1<<i): continue
				var pos := Vector2(i%3*134,i/3*201)
				var patch := Rect2(GLASS.position+pos,Vector2(134,201))
				draw_rect(patch,Color("#d9eef8a8"))
				draw_rect(patch.grow(-1),Color("#f4ffff9a"),false,2)
				draw_texture_rect_region(art.textures.frost,patch,Rect2(Vector2(62,62)+pos*1.48,Vector2(134,201)*1.48))
			_panel(Rect2(616,94,610,390),PAPER)
			_label("雾里的浮标",Vector2(616,160),610,33,TEAL)
			_label("哥哥「我妹趁退潮捡贝壳去了，雾一起来就没影了。」",Vector2(616,226),610)
			_label("哥哥「我敲两下，她准会回两下。可今天……我都敲了好久了。」",Vector2(616,269),610)
			_label("水獭「礁滩的灯都连着这扇窗。还好，灯谱还在。」",Vector2(616,338),610,23)
			if bits!=63: _label("滑动或轻点玻璃，擦去盐霜",Vector2(616,429),610,25,TEAL)
		S.POOL:
			_backdrop("pool")
			_panel(Rect2(102,89,1076,402),PAPER)
			draw_texture_rect_region(art.textures.siblings,Rect2(132,129,280,280),Rect2(256,0,256,256))
			draw_texture_rect(art.textures.babies,Rect2(147,348,270,90),false)
			_label("留给回程的光",Vector2(420,153),720,32,TEAL)
			_label("妹妹「哥，我听见你敲了！可我腾不出钳子呀。」",Vector2(420,218),720,25)
			_label("她把怀里的贝壳搁在石头上。三只小蟹探出头来。",Vector2(420,262),720,23)
			_label("妹妹「刚带它们走了两步，身后的灯就灭了。」",Vector2(420,323),720)
			_label("妹妹「最小的那只吓得直往回缩，我哪敢走啊。」",Vector2(420,363),720)
		S.ALIGN: _draw_alignment()
		S.END:
			draw_texture_rect(art.textures.tide_end,Rect2(153,0,974,548),false)
			_panel(Rect2(254,469,773,58),Color("#352617e0"))
			_label("妹妹敲了两下。哥哥也回了两下。水獭按下快门。",Vector2(254,507),773,24,PAPER)

func _draw_alignment() -> void:
	_backdrop("pool")
	_panel(Rect2(708,90,520,416),PAPER)
	_label("走过的路",Vector2(708,151),520,32,TEAL)
	_label("刻片上有三道缺口。水面上，",Vector2(708,205),520)
	_label("三盏灯也在一明一暗地闪。",Vector2(708,242),520)
	_label(feedback,Vector2(708,289),520,22,Color("#9b4029"))
	_panel(Rect2(36,74,639,406),Color("#143844cb"))
	for i in range(-5,6):
		var x := 355+i*54
		draw_line(Vector2(x,147),Vector2(x,392),Color("#d9fdff31"),2)
		if i in MARKS: draw_circle(Vector2(x,270),13,GOLD)
	var center := 355+shift*54
	draw_set_transform(Vector2(center+54,269),0,Vector2(-1 if flipped else 1,1))
	draw_texture_rect(art.textures.shard,Rect2(-221,-200,442,400),false,Color(1,1,1,0.65))
	draw_set_transform(Vector2.ZERO)
	for mark in MARKS:
		var x := 355+54*_groove(mark)
		draw_circle(Vector2(x,270),19,GOLD if _groove(mark) in MARKS else Color.WHITE,false,4,true)
		draw_line(Vector2(x,232),Vector2(x,245),PAPER,4)
	_label("让三个光点同时落在刻痕里",Vector2(36,446),639,24,PAPER)
