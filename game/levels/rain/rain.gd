extends "res://game/core/story_book.gd"

signal ending_shown
signal next_level

const R := preload("res://game/levels/rain/rain_state.gd")
const S := R.Stage
const Walk := preload("res://game/levels/rain/rain_walk.gd")
const Rig := preload("res://game/levels/rain/rain_rig.gd")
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
				["入夏时种下的三棵向日葵都开了。一阵急雨，最高的那棵弯下了腰。","仔仔「羊羊，帮我扶一把！我拿竹竿去。」"],
				["仔仔「咦？两根竹竿我明明都绑在花架底下了呀。」","羊羊「你说的是画着小花的那两根？」　仔仔「对，三朵！」"],
				["头顶忽然响起一串急促的脚步声。","羊羊「仔仔，你爬上去了？」　仔仔「我？我还在花架底下呢！」"]]
			_pages("去花架看看")
		S.REVEAL:
			lines = [
				["窗外，画着三朵花的竹竿撑着油布。底下露出一截黑色的卷尾巴。","羊羊「Gakki？你怎么在这儿？」"],
				["Gakki「竹竿我用完就还。仔仔他……生气了？」","羊羊「他还在找呢。哎，你尾巴怎么一直压在那儿？」"],
				["Gakki「我一松开就漏。我答应过小鼠，下雨前能把篷子修好。」","小鼠「你可没说拿尾巴堵啊。快收回去，都湿透了。」"],
				["羊羊「我按住了，松开吧。」","Gakki「绳子我自己送。」它甩甩湿尾巴，把绳卷搂进怀里。"]]
			_pages("看看缺桥")
		S.LEAK:
			lines = [
				["雨篷撑开了。小鼠推开窗，伸出一只接水的碗。","小鼠「屋里倒是干了……可床底下怎么开始下雨啦？」"],
				["Gakki 跑出去两步，又折回来，朝羊羊伸出爪子。","Gakki「羊羊，帮我拉紧点儿。对，就这样。」" if data>>3 else "Gakki「羊羊，帮我拿着这头行吗？我一个人够不着。」"]]
			_pages("去看看树根")
		S.RETURN:
			drop = 0
			create_tween().tween_method(_follow_drop,0.0,1.0,2.4)
			lines = [
				["一滴水沿树槽滚出，落在向日葵叶尖。","Gakki「仔仔……竹竿还你。对不起，拿之前我该问你的。」"],
				["仔仔「你倒是叫我一声呀，我这儿还有块油布呢。来，搭把手。」","Gakki 把两根竹竿拢在一起。仔仔绕了两圈绳，打了个结。"],
				["Gakki「仔仔，明早搭花架……我也能来吗？」","仔仔「当然能！竹竿上还空着呢，第四朵留给你画。」"]]
			_pages("一起回家")
		S.END:
			ending_shown.emit()
			_button("进入下一关",Rect2(1020,450,222,65),next_level.emit,true)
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
	journal.opening_story = "雨把向日葵压弯了。仔仔想给它搭个架子，可放在花架下的两根竹竿不见了。仔仔还在花架底下找，头顶却响起了脚步声。"
	if walk: walk.controls.reset_input()
	_record_tasks([
		[[S.INTRO,S.LANE],"两串脚步","头顶的哒哒声还没停，花架上那条卷尾巴已经往树屋那边去了。"],
		[[S.TRAIL,S.REVEAL],"花架上的撑杆","仔仔的竹竿撑在小鼠窗前。Gakki 答应在下雨前修好雨篷，没赶上，只好用尾巴压着漏雨的布角。羊羊接手时，尾巴已经湿透了。"],
		[[S.COIL,S.TAG,S.TIED,S.CROSS],"过不去的绳卷","去分水棚的桥缺了一截。Gakki 能钻过去，怀里的粗绳卷却过不去。看见小标签穿过树洞，羊羊有了主意。这次 Gakki 只带了一根细线出发。"],
		[[S.WINCH],"牵线过桥","Gakki 在对岸牵，羊羊在这头提。细线带着粗绳越过缺口，终于挂上了卷轴。折梯放了下来，两个人都能去分水棚了。"],
		[[S.SHED,S.TEST],"三声雨","羊羊在上面拨铜斗，Gakki 守在下面看绳子。三瓢水落下，雨篷终于在窗前撑开。小鼠推开窗，爪里还端着一只接雨的碗。"],
		[[S.LEAK],"窗下的敲击","小鼠说，窗边是干了，可床底下怎么开始下雨了？Gakki 急得跑出去两步，又折了回来。这回，它主动请羊羊帮它拉住绳子。"],
		[[S.ROOTS,S.DRY,S.JAR,S.FLOWERS],"给雨留一条路","小缸一瓢就满，花圃却还空着一条沟。两人用宽叶引水，调好铜斗，让水趁闸开流过去。最后一滴水落在向日葵叶尖上。"],
		[[S.RETURN,S.END],"一起回家","竹竿还回来了，仔仔请 Gakki 扶着一头，自己把两根扎牢。他俩约好明早一起搭花架。竹竿上还空着一块，正好再画一朵花。"]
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
	var key := "rain_reveal"
	if stage==S.INTRO: key = "rain_lane"
	elif stage==S.RETURN: key = "rain_end"
	elif stage==S.END: key = "rain_morning"
	draw_texture_rect(art.textures[key],Rect2(-182,0,1644,548) if stage==S.INTRO else Rect2(153,0,974,548),false)
	if stage==S.RETURN and page==0:
		_water_route()
	elif key=="rain_end":
		draw_texture_rect(Walk.MOUSE,Rect2(213,359,52,52),false)
		if stage==S.RETURN: draw_texture_rect_region(art.textures.rain_props,Rect2(398,295,174,62),R.POLES)
	if stage==S.REVEAL:
		draw_set_transform(Vector2(590,245),-1.36)
		draw_texture_rect_region(art.textures.rain_props,Rect2(-144,-18,258,36),R.POLES)
		draw_set_transform(Vector2.ZERO)
	if stage==S.END:
		_panel(Rect2(320,418,640,116),Color("#fff1cff2"))
		_label("Gakki「这瓣画歪了，我擦了重画吧。」",Vector2(320,462),640,25,TEAL)
		_label("仔仔「别擦！一看就知道是你画的。」",Vector2(320,510),640,25)
		return
	_panel(Rect2(32,412,969,121),Color("#fff1cff5"))
	_label(lines[page][0],Vector2(46,459),932,24,TEAL)
	_label(lines[page][1],Vector2(46,502),932,24)
	_panel(Rect2(25,19,448,57),PAPER)
	_label("第七关 · 雨夜里的脚步声" if stage==S.INTRO else R.TITLES[R.chapter(stage)],Vector2(25,58),448,25,TEAL)
