extends "res://game/core/story_book.gd"

const EndingCamera := preload("res://game/ui/ending_camera.gd")
const G := preload("res://game/levels/first_snow/first_snow_state.gd")
const S := G.Stage
const Save := preload("res://game/core/chapter_save.gd")
const Walk := preload("res://game/levels/first_snow/first_snow_walk.gd")
const WISHES := preload("res://game/levels/snow/snow.gd").WISHES
const TRACK_NAMES := ["主轨","上支轨","下支轨"]
const HOUSE_X := [2,4,6]
const SIDES := ["左","中","右"]
const MARKS := ["兔脚印","小爪印","车辙"]
const NOTES := ["小爪印踩塌了长脚印的边。","车辙压断了爪印，缺口里勾着红线。","轮纹完整，兔脚印一路朝驿站去。"]
const HANDLE_LABELS := [
	["分开\n←屋顶　树→","靠拢\n屋顶→　←树"],
	["左移\n←树　←桥","右移\n树→　桥→"],
	["收短\n←桥","伸长\n桥→"],
]
const HANDLE_TOP := 225
const HANDLE_STEP := 80
const Boards := preload("res://game/levels/first_snow/first_snow_boards.gd")
const TRACES := [
	"仔仔的爪印！每隔几步就掉一粒饼干屑。",
	"水獭的相机架好了，镜头正对着戏台。",
	"兔子的邮戳还没干。信封上写着“等羊羊来拆”。",
	"这撮软毛是枫叶的。箱子后头还有一串脚印，往前厅去了。",
	"歪了一瓣的小红花，颜料还没干。Gakki 也来了！"]
var boards := Boards.new(self)
var reflection := true
var clues := []
var walk: Walk
var stage := S.INTRO
var loaded_end := false
var wish := -1
var page := 0
var lines: Array
var elapsed := 0.0
var message := ""
var return_x := 170.0
var prints := []
var view := 0
var order := []
var tracks := ["ABCD","",""]
var history := []
var selected := -1
var holes := []
var levers := Vector3i(0,0,1)
var house := -1
var previous := G.screens(levers)
var rig_start := levers
var screen_offset := 0
var blocked_screens := []
var bump := 0.0
var warning_time := 0.0
var slide := 1.0

func _screens() -> Array:
	var result := G.screens(levers)
	for i in 3: result[i] += screen_offset
	return result

func _init() -> void:
	level_name = "第八关"
	journal.optional_clues = true

func _resume(detail: Vector2i) -> void:
	var file := FileAccess.open(Save.LETTER,FileAccess.READ)
	if file and file.get_length()==1:
		var id := file.get_8()
		if id<WISHES.size(): wish = id
	loaded_end = detail.x==S.END
	_enter(detail.x)

func _enter(at: int,x := -1.0) -> void:
	if walk:
		return_x = walk.cat.position.x
		walk.pause_walk(true)
		walk.hide()
		walk.queue_free()
		walk = null
	if x>=0: return_x = x
	var from_peek := stage==S.PEEK
	var returning_to_rig := stage==S.QUIET and at==S.HIDE
	if at==S.MODEL and reflection and 0 in holes and 2 in holes:
		at = S.MIRROR
	stage = at
	elapsed = 0
	page = 0
	message = ""
	selected = -1
	lines = []
	match stage:
		S.MODEL:
			selected = view if from_peek else (holes.back() if holes else 0)
			house = -1
		S.INTRO:
			lines = [
				["初雪落在花架上。第四朵花有一瓣歪了，正好兜住一小团雪。","羊羊刚走到雪坡驿站，绿门就开了。"],
				["兔子「正好。爪子借我一下。」","羊羊「盖邮戳？」"],
				["兔子「接信呀。你再不接，我可要换只爪子了。」","羊羊「咦，这爪印……我去年按的！」"],
				[WISHES[wish] if wish>=0 else "信封里夹着去年冬天按下的小爪印。","羊羊「这封信真寄到了啊。」" if wish>=0 else "羊羊「那时候我爪子这么小呀。」"],
				["工坊门边，两只圆耳朵冒了出来。","小鼠「羊羊，去年说好了的。今年该谁躲啦？」"],
				["羊羊「你呀！去年你在门外替我们拉绳子，今年换我找你。」","小鼠「那你转过去。数到二十，不许偷看！」"],
				["羊羊「十八，十九……」雪地里沙沙响，接着是车轮咯噔一声。","羊羊「咦，谁打喷嚏了？……二十！我来啦！」"]]
		S.SORT:
			lines = [["羊羊「兔子，刚才那辆车上，是不是有个会打喷嚏的包袱？」","兔子「难怪我说要搬下来，它一个劲儿往里缩！」"],
				["兔子「昨晚换了枕木，转盘还没对齐。你看，景车连岔道都进不去。」","羊羊「我试试。三条轨道通了以后，这几辆车往哪儿开？」"],
				["兔子「先开进两边岔道，再按挂布景的顺序退回来。」","羊羊「墙上四个浅印子，以前就照这儿挂的吧？」"],
				["兔子「嗯。靠墙那头挂月亮，岔口这头留给屋顶。」","幕布后传来细细的笑声。"]]
		S.CALL:
			lines = [["四幅布景顺着吊绳升了起来。","小鼠「羊羊，数到几啦？」"],
				["羊羊「二十。还多数了十一下。」" if history.size()==11 else "羊羊「后来光顾着数车啦！」","小鼠「我就在这三间屋里。说好了，只许从前厅的小孔往里看！」"],
				["羊羊「我换孔看的时候，你可不许换屋！」","小鼠「我不动。哎呀，围巾穗子还露在门外呢……」"]]
		S.FOUND:
			lines = [["羊羊「叩、叩、叩。在家吗？」","小鼠「不在！……哎，我干嘛答应了。」"],
				["羊羊「围巾上怎么少了根红线？」","小鼠「上车时勾住了。我都到后台了，围巾还在站台上呢！」"],
				["羊羊「换我躲。你帮我看看尾巴露出来没有？」","小鼠「才不帮你呢！三个孔我都要看。」"],
				["羊羊「那我先挪挪布景……咦，地板底下怎么叮叮响？」","小鼠「弹板底下挂着铃铛。你走到哪儿，我听得清清楚楚！」"]]
		S.FINALE:
			lines = [["小鼠把三个孔看了两遍，背过身去。","小鼠「咦？三个孔都看过了……刚才是谁的肚子在叫？」"],
				["羊羊「……你又没说还得捂肚子。」","小鼠「我闻见黄油味了。走，去前厅看看！」"]]
		S.EMPTY:
			lines = [["羊羊「仔仔？我好像闻见黄油饼干了……」","前厅里静悄悄的。羊羊一回头，连小鼠都不见了。"],
				["红幕后头传来一声喷嚏。紧接着，好几个人一块儿嘘了一声。","羊羊「好呀，这回你们全躲起来啦？」"]]
		S.PARTY:
			lines = [["羊羊「找着啦！仔仔，你一路走一路掉饼干屑！」","仔仔「啊？我就尝了一小口……你们笑什么呀？」"],
				["枫叶「这块给你留的。快瞧上面！」","饼干上印着一只小爪子，跟去年信封上的一模一样。"],
				["兔子「信在我这儿放了一年，饼干可没放那么久！」","小鼠「饼干一出炉我就闻到了。你们还让我再躲一会儿！」"],
				["兔子「羊羊，去年说好陪我送信的。最后一份，咱俩一起送？」" if wish==1 else "兔子「羊羊，信封里还有一张卡片。帮我递给小鼠好吗？」","羊羊从信封里抽出一张节日卡，递给小鼠。卡片上画着工坊的小门。"],
				["羊羊「这回不用在门外吹冷风啦。」","小鼠「你看，门底下垫了块木头。这回我也能进来啦。」"],
				["仔仔「Gakki，往我这儿挤挤，给你留了个空！」","Gakki「羊羊，你怎么认出我的？我连尾巴都藏好了！」"],
				["羊羊「后台那朵花，你画的吧？」","Gakki「又画歪了？……仔仔，不许笑！」"],
				["水獭按下快门，赶在最后一声滴答前挤进了大家中间。",
				["羊羊「明年还站这儿，给我留个位子啊！」","羊羊「兔子，下次送信还叫我啊！」","羊羊「就知道回家有点心吃！」","羊羊把爪子按到旧印子上，大了整整一圈。"][wish]]]
		S.YARD,S.DEPOT,S.WINGS,S.HALL,S.SEARCH,S.BACKSTAGE:
			walk = Walk.new()
			add_child(walk)
			walk.start_x = return_x
			var progress := prints.size() if stage==S.YARD else holes.size()
			if stage==S.DEPOT: progress = int(boards.repaired)
			if stage in [S.SEARCH,S.BACKSTAGE]:
				for id in clues: walk.found |= 1<<id
				progress = clues.size()
			walk.setup(stage,art.textures,progress)
			walk.reached.connect(_visit)
			walk.journal_requested.connect(journal.toggle)
			walk.controls.activated.connect(journal.set_strip_visible.bind(true))
	_refresh()
	if not returning_to_rig and (stage in G.STARTS or stage==S.END):
		checkpoint.emit(Vector2i(stage,0))

func _visit(i: int) -> void:
	match stage:
		S.YARD:
			if i==0:
				walk._say("兔子「我推回来的那辆是空车。\n另一辆还在工坊呢。」")
				return
			view = i-1
			if view<3 and not prints.has(view): prints.append(view)
			_enter(S.TRACKS)
		S.DEPOT:
			if i==0: _enter(S.RAIL if boards.repaired else S.POINTS)
			else: walk._say("红幕被景车压住了。")
		S.WINGS:
			_enter(S.HALL,1460)
		S.HALL:
			if i==0:
				_enter(S.WINGS,200)
			elif i==4:
				_enter(S.MODEL)
			else:
				view = i-1
				if not holes.has(view): holes.append(view)
				_enter(S.PEEK)

		S.SEARCH,S.BACKSTAGE:
			if i==0:
				if stage==S.SEARCH: _enter(S.BACKSTAGE,190)
				else: _enter(S.SEARCH,1460)
			elif stage==S.SEARCH and i==3:
				if clues.size()==TRACES.size(): _enter(S.PARTY)
				else: walk._say("幕里有人小声说：「嘘……她找着咱们留下的东西了吗？」")
			else:
				var id := i-1 if stage==S.SEARCH else i+1
				if id not in clues:
					clues.append(id)
					walk.found |= 1<<id
					walk.update_search(clues.size())
					_play(CLICK)
				walk._say(TRACES[id])

func _refresh() -> void:
	for child in buttons.get_children():
		child.hide()
		child.queue_free()
	_layout_journal(stage!=S.END,walk)
	queue_redraw()
	if walk: return
	if stage in Boards.BOARDS:
		boards.controls()
		return
	if lines:
		_button("继续",Rect2(1020,439,230,82),_turn,true)
		return
	match stage:
		S.TRACKS:
			if prints.size()==3:
				if order.size()<3:
					for i in 3:
						_button(MARKS[i],Rect2(815+145*i,269,137,65),_mark.bind(i),order.has(i))
				else:
					_button("上轨",Rect2(820,269,207,65),_route.bind(false))
					_button("下轨",Rect2(1036,269,207,65),_route.bind(true))
				_button("重新排列",Rect2(820,352,423,64),_reset_marks)
			for i in prints:
				_button("拓印 "+str(i+1),Rect2(78+222*i,438,205,65),_inspect.bind(i),view==i)
			_back("回雪院",S.YARD)
		S.RAIL:
			for i in 3:
				_button(TRACK_NAMES[i],Rect2(597,142+112*i,149,85),_rail.bind(i),selected==i)
				_button("",Rect2(55,142+112*i,538,85),_rail.bind(i),false,true)
			_button("退一步",Rect2(820,357,205,63),_undo)
			_button("重来",Rect2(1035,357,208,63),_restart)
			_back("回调车场",S.DEPOT)
		S.PEEK:
			_button("对照两处红穗" if reflection and 0 in holes and 2 in holes else "查看模型",Rect2(820,350,423,68),_enter.bind(S.MODEL),true)
			_back("回前厅",S.HALL)
		S.MODEL,S.HIDE:
			for i in 3:
				_button("",Rect2(145+172*i,10,163,100),_choose.bind(i),false,true)
				_button("",Rect2(5+344*i,377,99,90),_line.bind(i),false,true)
				_button(G.NAMES[i],Rect2(145+172*i,110,163,59),_choose.bind(i),house==i)
				_button(SIDES[i]+"孔",Rect2(5+344*i,467,99,63),_line.bind(i),selected==i)
			if stage==S.MODEL:
				_back("回前厅",S.HALL)
			else:
				for i in 3:
					for side in 2:
						var area := Rect2(810+296*side,HANDLE_TOP+HANDLE_STEP*i,146,69)
						_button(HANDLE_LABELS[i][side],area,_shift.bind(i,2*side-1))
						buttons.get_child(-1).add_theme_font_size_override("font_size",21)
				_button("复位",Rect2(951,462,160,70),_reset_rig)
		S.END:
			ClearScreen.stamp(buttons,"第八关 cleared")
			_button("回到标题",Rect2(30,454,190,62),_title,true)
			var back := buttons.get_child(-1) as Button
			_button("演出表与致谢",Rect2(1016,454,236,62),_credits,true)
			var camera := EndingCamera.mount(buttons,art.textures.first_snow_end,EndingCamera.Level.WINTER,back,loaded_end)
			if not loaded_end: camera.settled.connect(_credits,CONNECT_ONE_SHOT)

func _credits() -> void:
	preload("res://game/ui/closing_album.gd").show_album(buttons,art.textures.first_snow_end,"回到标题",_title)

func _back(title: String,to: int) -> void:
	_button(title,Rect2(820,448,423,69),_enter.bind(to))

func _turn() -> void:
	page += 1
	elapsed = 0
	_play(CLICK)
	if page<lines.size():
		queue_redraw()
		return
	match stage:
		S.INTRO: _enter(S.YARD,194)
		S.SORT: _enter(S.DEPOT,185)
		S.CALL: _enter(S.WINGS,1360)
		S.FOUND: _enter(S.HIDE)
		S.FINALE: _enter(S.EMPTY)
		S.EMPTY: _enter(S.SEARCH,420)
		S.PARTY: _enter(S.END)

func _inspect(i: int) -> void:
	view = i
	message = ""
	_refresh()

func _reset_marks() -> void:
	order.clear()
	_inspect(0)

func _mark(i: int) -> void:
	if order.has(i): return
	order.append(i)
	message = ""
	_play(CLICK)
	if order.size()==3:
		if order!=[0,1,2]:
			message = "顺序对不上。再看看谁压住了谁。"
			order.clear()
		else: view = 3
	_refresh()

func _route(notched: bool) -> void:
	if notched: _enter(S.FORKS)
	else:
		message = "轮纹是完整的。这辆车回了驿站。"
		_play(LATCH)
		queue_redraw()

func _rail(i: int) -> void:
	message = ""
	if selected<0:
		if tracks[i]=="": message = "这条轨道上没有车。"
		else: selected = i
	elif selected==i: selected = -1
	else:
		var dest := G.transfer(tracks,selected,i)
		if not dest: message = "这条轨道已经满了。"
		else:
			history.append(tracks)
			tracks = dest
			selected = -1
			_play(SLIDE)
			if tracks[0]==G.TARGET:
				_enter(S.CALL)
				return
	_refresh()

func _undo() -> void:
	if history: tracks = history.pop_back()
	selected = -1
	message = ""
	_refresh()

func _restart() -> void:
	history.clear()
	tracks = ["ABCD","",""]
	_undo()

func _line(i: int) -> void:
	selected = -1 if stage==S.HIDE and selected==i else i
	message = ""
	_refresh()

func _choose(i: int) -> void:
	house = i
	if stage==S.MODEL:
		if reflection: message = "先看左右两孔，比一比月牙。"
		elif holes.size()<3: message = "还差中孔。回前厅看看吧。"
		elif i==G.MOUSE:
			house = -1
			_enter(S.FOUND)
			return
		else: message = "这间屋没动静。再看看红穗的记录。"
	else:
		selected = -1
		message = ""
		if _covered()==3:
			_enter(S.QUIET)
			return
	_refresh()

func _covered() -> int:
	if house<0: return 0
	var count := 0
	var positions := _screens()
	for hole in 3:
		if not G.visible_from(hole,house,positions): count += 1
	return count

func _reset_rig() -> void:
	bump = 0
	previous = _screens()
	slide = 0
	levers = rig_start
	house = -1
	_line(-1)

func _shift(i: int,d: int) -> void:
	message = G.blocked(levers,i,d)
	if message=="":
		previous = _screens()
		slide = 0
		bump = 0
		levers[i] += d
		_play(SLIDE)
	else:
		warning_time = 2.6
		bump = 0.6
		# Highlight both sides of a collision, even the stationary scenery.
		var attempted := levers
		attempted[i] += d
		var dest := G.screens(attempted)
		var current := G.screens(levers)
		blocked_screens.clear()
		for j in 3:
			if dest[j]!=current[j]: blocked_screens.append(j)
		for j in 2:
			if dest[j]>=dest[j+1]:
				blocked_screens = [j,j+1]
				break
		_play(LATCH)
	_refresh()

func _seen(i: int) -> bool:
	return (i==0 and reflection) or G.visible_from(i,G.MOUSE,G.FIXED)

func _record() -> String:
	var result := ""
	for i in holes:
		result += SIDES[i]+("孔有红穗　" if _seen(i) else "孔没看见　")
	return result

func _fill_journal() -> void:
	if walk: walk.controls.reset_input()
	journal.opening_story = "初雪一落，兔子就把去年的信送来了。去年玩逃跑屋，小鼠在门外拉着绳子，让大家先走。它说过，明年换它躲，让我们来找。"
	var goal := "去年寄出的信，今天送到了。小鼠来赴约了。这回它会躲在哪儿？"
	var clue := "在雪院找三处交叉的痕迹。|后留下的痕迹会压住先前的。|仔细看红线旁那道车辙的缺口。"
	for i in prints: goal += NOTES[i]
	if stage in [S.SORT,S.DEPOT,S.RAIL,S.CALL,S.POINTS]:
		goal = "布景压住了红幕。照墙上的轮廓，把四辆车排回主轨。"
		clue = "最靠岔口的车最后回主轨。|月亮要先回到空的主轨，得给它留一条出路。"
		var move := G.next_move(tracks)
		if move.x>=0: clue += "|这一步可以从%s调一辆到%s。" % [TRACK_NAMES[move.x],TRACK_NAMES[move.y]]
	elif stage in [S.WINGS,S.HALL,S.PEEK,S.MODEL,S.FOUND,S.MIRROR]:
		goal = "小鼠不会换屋，红围巾露在门外。穿过左边红幕，从前厅看三个孔，再到右边桌上的模型敲门。"+_record()
		clue = "在模型上点一个孔，沿线看哪些门被挡住。|没看见红穗，也能排除一间屋。|把每个孔的记录合起来。还剩两间屋时，去看最后一个孔。"
	elif stage in [S.HIDE,S.FINALE]:
		goal = "这次换小鼠数数。挪动布景，让同一间屋从三个孔都看不到。"
		clue = "先点一间屋。金线还能通到门口，碰到布景的线就断了。|试试松果屋。三条线穿过中轨的位置刚好隔一格。|先把后两片右移，再让前两片靠拢。过低梁前收短吊臂。"
	if stage==S.FORKS:
		goal = "岔轨旁还有几道旧车辙。小鼠坐车走了，围巾却让车轮勾住了。"
		clue = "找一找红线具体挂在哪里。|上了车，雪地里就不会再有小爪印。"
	elif stage==S.POINTS or (stage==S.DEPOT and not boards.repaired):
		goal = "转盘错了位。让接车台通往三条轨道，每块转盘都要接上。"
		clue = "先看四角，轨道不能伸到墙外。|左上角只能朝右和朝下。右边三块都要朝外。"
	elif stage in [S.HALL,S.PEEK,S.MODEL] and reflection:
		goal = "从前厅的三个孔看看，记下哪儿露出了红穗。"
		if 0 in holes and 2 in holes:
			goal = "小鼠说它不会换屋。左右两个孔里，看到的是同一条围巾吗？"
		goal += _record()
		clue = "先比一比左右两个孔。|留意台上那枚月牙。|看过两边后，去桌上的模型对照。"
	elif stage==S.MIRROR:
		goal = "同一条围巾竟然在两个孔里出现了。哪边是倒影？"
		clue = "镜子会把左右颠倒。|前厅的月牙开口朝右。"
	elif stage==S.QUIET:
		goal = "布景挡住了小鼠的视线，可地板下还挂着铃铛。悄悄跳到松果屋。"
		clue = "有时候得绕远路。|"+G.quiet_hint(boards.path.back())
	elif stage in [S.EMPTY,S.SEARCH,S.BACKSTAGE,S.PARTY]:
		goal = "前厅和后台突然安静下来，连小鼠都藏好了。"
		for id in clues: goal += TRACES[id]
		clue = "右边的红幕通往后台。|前厅有两处，后台有三处。|留意后台中间的红花。"
		if clues.size()==TRACES.size():
			goal = "五个伙伴都来过了。去前厅的戏台揭晓吧！"
			clue = "相机对着前厅正中的戏台。"
	_record_tasks([
		[[S.INTRO,S.YARD,S.TRACKS,S.FORKS],"初雪里的约定","兔脚印上有小爪印，车轮又盖住了小爪印。那根红线带我们找到了开进工坊的景车。"],
		[[S.SORT,S.DEPOT,S.RAIL,S.CALL,S.POINTS],"压住红幕的车","布景升起来了。小鼠还惦记我有没有数到二十，我倒是连调了几次车都记住了。"],
		[[S.WINGS,S.HALL,S.PEEK,S.MODEL,S.FOUND,S.MIRROR],"露馅的红围巾","右孔里闪过一小截红穗。我敲了敲纽扣屋，小鼠在里面大声说自己不在。"],
		[[S.HIDE,S.QUIET,S.FINALE],"藏好尾巴","尾巴没露出来，肚子却叫了。小鼠说，仔仔带了点心来。"],
		[[S.EMPTY,S.SEARCH,S.BACKSTAGE,S.PARTY],"这次谁来找","原来大家一直在等那盘爪印饼干出炉。"]
	],stage,goal,clue)

func _process(delta: float) -> void:
	elapsed += delta
	if stage==S.HIDE and warning_time>0:
		warning_time -= delta
		if warning_time<=0:
			message = ""
			queue_redraw()
	if stage==S.HIDE and (slide<1 or bump>0):
		slide = minf(slide+delta*3.2,1)
		bump = maxf(bump-delta,0)
		queue_redraw()
	if (stage==S.INTRO and page>=4) or stage in [S.PEEK,S.MIRROR]: queue_redraw()

func _pic(key: String,r: Rect2) -> void:
	draw_texture_rect(art.textures[key],r,false)

func _frame(key: String,r: Rect2,frame: int) -> void:
	draw_texture_rect_region(art.textures[key],r,Rect2(frame*256,0,256,256))

func _draw() -> void:
	if loading!="":
		_label(loading,Vector2(0,270),1280,30,PAPER)
		return
	if walk or not art: return
	if stage in Boards.BOARDS:
		boards.draw()
		return
	if stage==S.END: return
	if lines:
		_draw_scene()
		return
	_panel(Rect2(798,5,466,539),PAPER)
	var title := ""
	var text := ""
	match stage:
		S.TRACKS:
			title = "雪里的岔路"
			_draw_tracks()
			text = NOTES[view] if view<3 else "两条岔轨，哪一条通向工坊？"
			if prints.size()<3: text += "\n还有 %d 处雪痕没看过。" % (3-prints.size())
			elif order.size()<3: text += "\n按留下痕迹的先后排列。"
			else: text = "哪条轨道上有去程的车辙？"
			var names := []
			for i in order: names.append(MARKS[i])
			_label("  ·  ".join(names),Vector2(812,247),436,23,TEAL)
		S.RAIL:
			title = "后台调车场"
			text = "照上方的挂位排回主轨。\n先点来源轨，再点目标轨。\n每次只能调走最右边的一辆。\n\n已调车 %d 次" % history.size()
			_draw_rail()
		S.PEEK:
			title = SIDES[view]+"孔"
			_draw_peek()
			text = ["小鼠「听得见吗？」","小鼠「刚是你在挠门吗？」","小鼠「阿嚏！……这声不算。」"][view]
			text += "\n\n"+("看到了！红围巾露在门外。" if _seen(view) else "只看见布景，没看到红围巾。")
			text += "\n小鼠一直躲在同一间屋。\n\n"+_record()
		S.MODEL,S.HIDE:
			_draw_model()
			if stage==S.MODEL:
				title = "小鼠在哪间屋？"
				text = "下面是前厅的孔，上面是三间屋。\n点孔看视线，金线直通门口。"
				_observations()
			else:
				title = "轮到羊羊躲"
				text = "选一间屋，挡住三个孔看向它的金线。\n每按一次，箭头旁的布景各走一格。"
				var status := "先点上方的小屋试躲"
				if house>=0:
					status = "%s　挡住 %d / 3" % [G.NAMES[house],_covered()]
					if _covered()==3: status = "再点"+G.NAMES[house]+"躲好"
				# Keep the right half free for the chapter save notice.
				_panel(Rect2(815,162,239,51),TEAL)
				_label(status,Vector2(818,195),233,20,PAPER)
				if message:
					text = ""
					_panel(Rect2(808,78,444,78),Color("#85462a"))
					_label(message,Vector2(810,125),440,21,PAPER)
	_label(title,Vector2(814,57),210,27,TEAL)
	var rows := text.split("\n")
	for row in rows.size():
		_label(rows[row],Vector2(816,111+row*34),430,22)
	if message!="" and stage!=S.HIDE:
		var y := 197 if stage==S.TRACKS else 394 if stage==S.MODEL else 312
		_panel(Rect2(805,y-28,452,48),TEAL)
		_label(message,Vector2(809,y+4),444,21,PAPER)

func _draw_scene() -> void:
	var key := "first_letter"
	match stage:
		S.INTRO:
			if page>=4: key = "snow_courtyard"
		S.SORT: key = "snow_sorting"
		S.CALL,S.FOUND: key = "snow_wings"
		S.FINALE,S.EMPTY: key = "snow_theatre"
		S.PARTY: key = "first_snow_end"
	if key=="first_snow_end":
		_pic("snow_theatre",Rect2(-182,0,1644,548))
		draw_rect(Rect2(0,0,1280,548),Color("#26150d99"))
		_panel(Rect2(161,-86,958,550),PAPER,10)
		_pic(key,Rect2(168,-79,944,531))
	elif key=="first_letter":
		_pic(key,Rect2(153,0,974,548))
	else: _pic(key,Rect2(-364 if stage==S.INTRO else -182,0,1644,548))
	if stage==S.INTRO and page>=4:
		_frame("yangyang_count",Rect2(412,284,148,148),mini(5,int(elapsed*4)) if page==6 else 0)
		if page!=6: _frame("mouse_peek",Rect2(1018,309,94,94),mini(5,int(elapsed*5)))
	if stage==S.FOUND: _pic("mouse_scarf",Rect2(924,241,173,173))
	if stage==S.FINALE:
		_pic("yangyang_hide",Rect2(469,266,220,165))
		_pic("mouse_scarf",Rect2(699,307,118,118))
	_panel(Rect2(22,17,455,55),PAPER)
	_label(G.TITLES[G.chapter(stage)],Vector2(22,54),455,25,TEAL)
	_panel(Rect2(23,414,977,119),PAPER)
	for i in 2: _label(lines[page][i],Vector2(32,459+45*i),958,23,TEAL if i==0 else INK)

func _track(y: int,notched: bool) -> void:
	_pic("wheel_track",Rect2(112,y-82,559,164))
	if notched:
		_panel(Rect2(422,y-23,25,48),Color("#fffdf0"),3)
		draw_arc(Vector2(435,y),37,0,TAU,48,TEAL,3,true)

func _draw_tracks() -> void:
	_pic("snow_tracks",Rect2(17,0,762,548))
	if view==0:
		_pic("rabbit_print",Rect2(170,45,282,376))
		_pic("mouse_print",Rect2(261,41,360,360))
	elif view==3:
		_track(146,false)
		_track(324,true)
		_label("上轨",Vector2(58,153),74)
		_label("下轨",Vector2(58,331),74)
	else:
		if view==1: _pic("mouse_print",Rect2(194,31,396,396))
		_track(228,view==1)
		if view==1: _pic("red_thread",Rect2(360,192,165,82))
		else:
			for x in [205,369,533]: _pic("rabbit_print",Rect2(x,282,94,125))

func _draw_rail() -> void:
	_pic("snow_yard_board",Rect2(18,0,760,548))
	_label("墙边",Vector2(56,94),91)
	_label("岔口",Vector2(602,94),116)
	for j in 4: _tile(G.TARGET[j],163+j*106,47)
	for i in 3:
		var y := 185+i*112
		var x: int = 584-107*G.LIMITS[i]
		for dy in [-23,23]: draw_line(Vector2(x,y+dy),Vector2(600,y+dy),INK,6)
		for j in G.LIMITS[i]:
			_pic("scenery_cart",Rect2(x+j*107,y-54,107,107))
			if j<tracks[i].length(): _tile(tracks[i][j],x+j*107+10,y-43)
			else: _panel(Rect2(x+j*107+14,y-34,78,68),Color("#503528ad"),7)

func _tile(letter: String,x: int,y: int) -> void:
	var key: String = G.SCENES["ABCD".find(letter)]
	_panel(Rect2(x,y,86,82),PAPER,9)
	var w := 92 if key=="bridge" else 116
	_pic(key,Rect2(x+43-w/2,y+41-w/2,w,w))

func _red_view(r: Rect2,flipped: bool) -> void:
	draw_set_transform(r.get_center(),0,Vector2(-1 if flipped else 1,1)*r.size.x/300)
	_pic("moon",Rect2(-66,-140,132,132))
	_frame("mouse_peek",Rect2(-112,-85,224,224),1+int(elapsed*2)%2)
	_pic("red_thread",Rect2(-28,37,109,56))
	draw_set_transform(Vector2.ZERO)

func _draw_peek() -> void:
	_panel(Rect2(0,0,790,548),Color("#211c1b"))
	draw_circle(Vector2(395,274),214,Color("#543831"))
	if _seen(view):
		_red_view(Rect2(196,75,398,398),view==0)
	else:
		var blocker := G.FIXED.find(2*view+1+G.MOUSE)
		_pic(G.SCENES[blocker],Rect2(153,27,488,488))
	_pic("peephole",Rect2(95,-26,600,600))

func _observations() -> void:
	_label("前厅看到的红围巾",Vector2(815,202),430,23,TEAL)
	for i in 3:
		var x := 815+145*i
		var active := selected==i
		_panel(Rect2(x,217,138,80),TEAL if active else Color("#ecd6ad"),10)
		var result := "还没看" if not holes.has(i) else "看到了" if _seen(i) else "没看到"
		_label(SIDES[i]+"孔",Vector2(x,248),138,21,PAPER if active else INK)
		_label(result,Vector2(x,282),138,23,PAPER if active else INK)
	var clue := "还没从这个孔看过，回前厅看看吧。"
	if selected in holes:
		clue = "看到红穗，小鼠就在能看见的屋里。" if _seen(selected) else "没看到红穗，能看见的屋就排除了。"
	if reflection: clue = "看看左右两孔，月牙有什么不同？"
	_label(clue,Vector2(811,343),440,22)
	if not message:
		_label("看完三个孔再敲门" if holes.size()<3 else "想好后，点上方的小屋敲门",Vector2(811,398),440,23,TEAL)

func _sight(hole: int,room: int,p: Array) -> void:
	var start := Vector2(54+344*hole,422)
	var end := Vector2(226+172*room,166)
	var clear := G.visible_from(hole,room,p)
	var stop := end if clear else start.lerp(end,0.5)
	var dim := stage==S.HIDE and selected>=0 and selected!=hole
	var alpha := 0.35 if dim else 1.0
	draw_line(start,stop,Color(INK,alpha),9,true)
	if clear: draw_line(start,stop,Color(GOLD,alpha),5,true)
	else: draw_dashed_line(start,stop,Color(PAPER,alpha),3,9,true,true)

func _status(x: int,y: int,clear: bool) -> void:
	_panel(Rect2(x-52,y-27,104,38),Color("#80451e") if clear else TEAL,9)
	_label("看得见" if clear else "挡住了",Vector2(x-52,y),104,21,PAPER)

func _draw_model() -> void:
	_pic("snow_stage_model",Rect2(0,0,790,548))
	var p := G.FIXED if stage==S.MODEL else _screens()
	for i in 3:
		var x: int = 54+86*HOUSE_X[i]
		_pic(G.HOUSES[i],Rect2(x-49,13,98,98))
		_pic("peephole",Rect2(12+344*i,380,84,84))
		if stage==S.HIDE and house>=0: _sight(i,house,p)
		elif selected>=0: _sight(selected,i,p)
	draw_line(Vector2(55,294),Vector2(743,294),INK,5)
	var progress := smoothstep(0.0,1.0,slide)
	var flash := bump>0 and fmod(bump,0.3)>0.1
	for j in 9:
		var tick := Vector2(54+j*86,294)
		if stage==S.HIDE:
			draw_line(tick-Vector2(0,15),tick+Vector2(0,15),INK,9)
			draw_line(tick-Vector2(0,13),tick+Vector2(0,13),PAPER,4)
		draw_circle(tick,7,PAPER)
	for i in 3:
		var x := 54.0+86*lerpf(previous[i],p[i],progress) if stage==S.HIDE else float(54+p[i]*86)
		if stage==S.HIDE:
			if flash and i in blocked_screens:
				_panel(Rect2(x-42,251,84,86),Color("#db4926"),9)
			elif slide<1 and previous[i]!=p[i]:
				_panel(Rect2(x-42,251,84,86),GOLD,9)
		_panel(Rect2(x-36,257,72,74),TEAL,6)
		_pic(G.SCENES[i],Rect2(x-45,249,90,90))
	for i in 3:
		if stage==S.HIDE and house>=0:
			_status(79+316*i,366,G.visible_from(i,house,p))
		elif selected>=0:
			_status(226+172*i,202,G.visible_from(selected,i,p))
	if stage==S.HIDE:
		for i in 3:
			var y := HANDLE_TOP+43+HANDLE_STEP*i
			_label(["屋顶和树","树和桥","桥的吊臂"][i],Vector2(956,y-11),150,21,TEAL)
			for j in (2 if i==2 else 3):
				draw_circle(Vector2(1031+(j-1)*30+(15 if i==2 else 0),y+9),8,TEAL if levers[i]==j else Color("#c2ad88"))
		var arm_x := 54+86*lerpf(previous[2],p[2],progress)
		var beam := 527+86*screen_offset
		var jam := bump>0 and message.contains("低梁")
		if jam: arm_x += signf(beam-arm_x)*sin(bump*PI/0.6)*24
		_pic("brass_handle",Rect2(arm_x-16,202 if levers.z else 225,32,62 if levers.z else 39))
		_panel(Rect2(beam-15,181,30,42),Color("#bc402e") if jam and flash else INK,4)
		if house>=0:
			_pic("yangyang_hide",Rect2(150+172*house,154,145,109))
