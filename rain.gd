extends "res://story_book.gd"

const R := preload("res://rain_state.gd")
const S := R.Stage
const Walk := preload("res://rain_walk.gd")
const Rig := preload("res://rain_rig.gd")
var stage := S.INTRO
var bits := 0
var walk: Walk
var rig: Rig
var page := 0
var drop := 0.0
var lines: Array = []

func _init() -> void:
	level_name = "第七关"
	journal.optional_clues = true

func _resume(detail: Vector2i) -> void:
	_enter(detail.x,detail.y)

func _record(data: int) -> void:
	bits = data
	checkpoint.emit(Vector2i(stage,bits))

func _enter(at: int,data := 0) -> void:
	if walk:
		walk.pause_walk(true)
		walk.queue_free()
		walk = null
	if rig:
		rig.hide()
		rig.queue_free()
		rig = null
	for child in buttons.get_children():
		child.hide()
		child.queue_free()
	stage = at
	page = 0
	match stage:
		S.INTRO:
			lines = [
				["盛夏，三株向日葵把码头遮去了一半。","仔仔拴好了红旗船，屋顶忽然响起急促的脚步。"],
				["仔仔「我认得竹竿上那三朵小花，是我画的！」","羊羊刚喊了声小狐狸，白尾尖嗖地一下就不见了。"],
				["仔仔「刚才它还在我左边，怎么跑到前头去了？」","枫叶「等一下。那边的脚步怎么还没停？」"]]
			_pages("去花架看看")
		S.REVEAL:
			lines = [
				["小鼠正把床挪到唯一一块干地上。","窗外撑着油布的两根竹竿上，画着三朵小花。"],
				["小狐狸「我答应它，下雨前一定修好雨篷。」","「我本来想在你们发现之前就修好的。」"],
				["羊羊「那现在我们发现了。」　小狐狸「……所以呢？」","羊羊「所以你可以休息一会儿了。」"],
				["羊羊压住漏雨的布角。小狐狸这才收回湿透的尾巴。","羊羊一伸爪，它却把绳卷抱得更紧了。"]]
			_pages("看看缺桥")
		S.LEAK:
			lines = [
				["雨篷撑开了。小鼠推开窗，伸出一只接水的碗。","小鼠「屋里是干啦。可床底下怎么开始下雨了？」"],
				["狐狸冲出去两步，又折回来。","小狐狸「这回……你来拉紧，好吗？」" if data>>3 else "小狐狸「羊羊，这头你帮我拿着，好吗？」"]]
			_pages("去看看树根")
		S.RETURN:
			drop = 0
			create_tween().tween_method(_follow_drop,0.0,1.0,2.4)
			lines = [
				["一滴水沿树槽滚出，落在向日葵叶尖。","小狐狸抱着两根竹竿，低下了头。「下次我先问你。」"],
				["仔仔「那这次我先问。帮我扶一下？我一个人打不了结。」","小狐狸扶稳竹竿，仔仔把它们扎在一起。三朵小花又露了出来。"],
				["小狐狸「回码头，我知道一条近路。」　仔仔「多近？」","小狐狸把白尾尖伸到岔路口。「你们都能走的那条。」"]]
			_pages("一起回家")
		S.END:
			ClearScreen.stamp(buttons,"第七关 cleared")
			_button("回到标题",Rect2(30,454,190,62),_title,true)
		S.TEST,S.DRY,S.JAR,S.FLOWERS:
			rig = Rig.new()
			add_child(rig)
			rig.setup(at,data,art.textures)
			rig.leave.connect(_enter)
		_:
			walk = Walk.new()
			add_child(walk)
			walk.setup(at,art.textures,data)
			walk.reached.connect(_reached)
			walk.journal_requested.connect(journal.toggle)
			walk.controls.activated.connect(journal.set_strip_visible.bind(true))
	_layout_journal(stage!=S.END,walk)
	_record(data)
	queue_redraw()

func _reached(at: int) -> void:
	if walk.stage==at:
		stage = at
		_record(walk.flags)
	else: _enter(at,walk.flags)

func _pages(last: String) -> void:
	_button("继续",Rect2(1025,448,223,70),_turn.bind(last),true)

func _turn(last: String) -> void:
	_play(CLICK)
	page += 1
	if page==lines.size():
		_enter(stage+1,bits)
		return
	if page==lines.size()-1: buttons.get_child(-1).text = last
	queue_redraw()

func _fill_journal() -> void:
	journal.opening_story = "盛夏，三株向日葵已经遮住了半个码头。仔仔刚拴好红旗船，屋顶就响起一串急促的脚步。小狐狸的白尾尖跑远了，脚步声怎么还在？"
	if walk: walk.controls.reset_input()
	_record_tasks([
		[[S.INTRO,S.LANE],"两串脚步","仔仔认得花架撑杆上那三朵小花，是他亲手画的。现在撑杆不见了。雨点敲得铜斗直响，羊羊追着一闪而过的白尾尖，来到了树屋。"],
		[[S.TRAIL,S.REVEAL],"花架上的撑杆","小鼠把床挪到了屋里唯一的干地上。窗外撑着油布的竹竿上，正是那三朵小花。小狐狸答应过要修好雨篷，原想趁大家发现前，一个人把活干完。"],
		[[S.COIL,S.TAG,S.TIED,S.CROSS],"过不去的绳卷","去分水棚的桥缺了一截。小狐狸能钻过去，怀里的粗绳卷却过不去。看见小标签穿过树洞，羊羊有了主意。这次狐狸只带了一根细线出发。"],
		[[S.WINCH],"牵线过桥","小狐狸在对岸牵，羊羊在这头提。细线带着粗绳越过缺口，终于挂上了卷轴。折梯放了下来，两个人都能去分水棚了。"],
		[[S.SHED,S.TEST],"三声雨","羊羊在上面拨铜斗，小狐狸守在下面看绳子。三瓢水落下，雨篷终于在窗前撑开。小鼠推开窗，爪里还端着一只接雨的碗。"],
		[[S.LEAK],"窗下的敲击","小鼠说，窗边是干了，可床底下怎么开始下雨了？小狐狸急得跑出去两步，又折了回来。这回，它主动请羊羊帮它拉住绳子。"],
		[[S.ROOTS,S.DRY,S.JAR,S.FLOWERS],"给雨留一条路","两人顺着树根找过去，给雨水找了条通往花圃的新路，最后一滴水从树槽滚出来，落在向日葵叶尖上。"],
		[[S.RETURN,S.END],"一起回家","小狐狸等在岔路口。"]
	],stage,walk.objective if walk else R.GOALS[stage],R.GUIDES[stage])

func _follow_drop(t: float) -> void:
	drop = t
	queue_redraw()

func _water_route() -> void:
	var t := smoothstep(0.0,1.0,drop)
	draw_texture_rect(art.textures.rain_lane,Rect2(-360+360*t,0,1644,548),false)
	var chute := Rect2(398-360+360*t,110,1100,161)
	draw_texture_rect_region(art.textures.rain_props,chute,R.BRANCH)
	var x := chute.position.x+1040-1005*minf(1,t*1.25)
	var y := 199-16*cos((x-chute.position.x-550)/100)+maxf(0,t-0.80)*340
	draw_circle(Vector2(x,y),10,Color("#82e1ef"))
	draw_circle(Vector2(x-3,y-4),4,Color.WHITE)

func _draw() -> void:
	if loading!="":
		_label(loading,Vector2(0,270),1280,30,PAPER)
		return
	if walk or rig: return
	var key := "rain_end" if stage>=S.RETURN else "rain_lane" if stage==S.INTRO else "rain_reveal"
	draw_texture_rect(art.textures[key],Rect2(-182,0,1644,548) if stage==S.INTRO else Rect2(153,0,974,548),false)
	if stage==S.RETURN and page==0:
		_water_route()
	elif key=="rain_end":
		draw_texture_rect(Walk.MOUSE,Rect2(213,359,52,52),false)
		if stage==S.RETURN: draw_texture_rect_region(art.textures.rain_props,Rect2(308,327,174,62),R.POLES)
	if stage==S.REVEAL:
		draw_set_transform(Vector2(965,245),-1.36)
		draw_texture_rect_region(art.textures.rain_props,Rect2(-144,-18,258,36),R.POLES)
		draw_set_transform(Vector2.ZERO)
	if stage==S.END:
		_panel(Rect2(292,452,681,68),Color("#fff1cff2"))
		_label("那天，跑得最快的小狐狸，走在了最后。",Vector2(292,495),681,26,TEAL)
		_label("未完待续",Vector2(1060,506),199,29,PAPER)
		return
	_panel(Rect2(32,412,969,121),Color("#fff1cff5"))
	_label(lines[page][0],Vector2(46,459),932,24,TEAL)
	_label(lines[page][1],Vector2(46,502),932,24)
	_panel(Rect2(25,19,448,57),PAPER)
	_label("第七关 · 雨夜里的脚步声" if stage==S.INTRO else R.TITLES[R.chapter(stage)],Vector2(25,58),448,25,TEAL)
