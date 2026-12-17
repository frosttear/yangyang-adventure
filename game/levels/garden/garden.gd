extends "res://game/core/water_story.gd"

signal ending_shown
signal next_level

const G := preload("res://game/levels/garden/garden_state.gd")
const S := G.Stage
const Walk := preload("res://game/levels/garden/garden_walk.gd")
var music: AudioStreamPlayer
var walk: Walk
var stage := S.INTRO
var bits := 0

func _init() -> void:
	journal.optional_clues = true
	level_name = "第六关"

func _resume(detail: Vector2i) -> void:
	_enter(detail.x,detail.y)

func _enter(at: int,data := 0) -> void:
	if walk:
		walk.pause_walk(true)
		walk.queue_free()
		walk = null
	for child in buttons.get_children():
		child.hide()
		child.queue_free()
	mechanism = -1
	match at:
		S.STACK: _open_lock(Lock.BOARDS,data,_lock_saved,_enter.bind(S.OPEN))
		S.FLOW: _open_lock(Lock.CHANNEL,data,_lock_saved,_enter.bind(S.FORK))
		S.INTRO: _button("去看小船",Rect2(829,416,250,64),_enter.bind(S.GATE),true)
		S.REUNION: _button("回花园门口",Rect2(829,416,250,64),_enter.bind(S.LAUNCH),true)
		S.PHOTO: _button("看看船舱",Rect2(1007,458,240,62),_enter.bind(S.END),true)
		S.END:
			ClearScreen.stamp(buttons,"第六关 cleared")
			ending_shown.emit()
			_button("进入下一关",Rect2(1015,455,235,62),next_level.emit,true)
			_button("回到标题",Rect2(28,455,184,62),_title,true)
		_:
			walk = Walk.new()
			add_child(walk)
			walk.setup(at,art.textures,data)
			walk.reached.connect(_reached)
			walk.journal_requested.connect(journal.toggle)
			walk.controls.activated.connect(journal.set_strip_visible.bind(true))
			data = walk.flags
	_layout_journal(at!=S.END,walk)
	_record(at,data)
	queue_redraw()

func _lock_saved(data: int) -> void:
	_record(stage,data)

func _reached(at: int) -> void:
	if walk.stage==at:
		_record(at,walk.flags)
	else:
		_enter(at,walk.flags)

func _record(at: int,data: int) -> void:
	stage = at
	bits = data
	if music:
		var target := -52.0 if stage==S.ECHO else -13.0
		if music.volume_db!=target:
			create_tween().tween_property(music,"volume_db",target,1.1)
	checkpoint.emit(Vector2i(stage,bits))

func _fill_journal() -> void:
	journal.opening_story = "水獭洗好了潮池的照片，羊羊带着照片回到镇上。花园里，仔仔正把树皮船往沟里放。围巾剩下的毛线做成了小红旗，船底下却一滴水也没有。"
	if walk: walk.controls.reset_input()
	var goal: String = walk.objective if walk else G.GOALS[stage]
	if walk and walk.conversation: goal += "\n\n"+walk.conversation
	_record_tasks([
		[[S.INTRO,S.GATE],"干涸的港口","仔仔练了整整一个冬天，就等今天放船。明明早上沟里还有水，转眼就见了底。去看水闸的枫叶还没回来，积木桥那头倒是响了两下。"],
		[[S.LEAF,S.COVER,S.STACK,S.OPEN],"被吸走的叶子","枫叶关了闸，桥底下却还哗哗作响。一片叶子突然钻进石缝，羊羊跟过去一看，通向玻璃房的水全绕进了蓄水池。"],
		[[S.BOXES],"两只浮箱","羊羊踩着两只浮箱往支渠里走。枫叶留在地面守闸，怕羊羊站不稳，起初只敢开一半。两人隔着格栅，靠一根铜管传话。"],
		[[S.WEDGE,S.ECHO],"水帘另一边","一块积木卡在轮子里，水才走错了路。隔墙挡住了枫叶的视线。羊羊朝铜管敲了一下，水帘那头响起了回声，闸链一点点收紧了。"],
		[[S.WHEEL,S.PASS],"三枚爪印","缺口挡住了回去的路。三枚爪印对上，叶板在水面上搭起一座小桥。再往前，已经能看见格栅缝里透下来的阳光。"],
		[[S.HOME,S.REUNION],"回到阳光下","格栅一开，先露出枫叶的鼻尖。羊羊这才知道，刚才听见的两声，一声是说听见啦，另一声是催羊羊快点。船要开了！"],
		[[S.LAUNCH,S.CHASE,S.FLOW,S.FORK],"追上小红旗","上回仔仔刚数到二就跑了。这回总算数完了三声，三个伙伴一起追着小船跑。小红旗在岔口一晃，两条水路竟都通往玻璃房。"],
		[[S.DOCK,S.PHOTO,S.END],"小码头","仔仔在船舱里藏了一份惊喜。"]
	],stage,goal,G.GUIDE[stage])

func _draw() -> void:
	if loading!="":
		_label(loading,Vector2(0,270),1280,30,PAPER)
		return
	if walk: return
	if mechanism>=0:
		_draw_lock(art.textures.garden_gate if stage==S.STACK else art.textures.garden_fork)
		return
	if stage in [S.INTRO,S.REUNION]:
		var intro := stage==S.INTRO
		draw_texture_rect(art.textures["garden_gate" if intro else "garden_fork"],Rect2(-182,0,1644,548),false)
		_panel(Rect2(164,52,952,447),Color("#fff1cff5"))
		_label("第六关 · 积木花园" if intro else "回我两下",Vector2(180,127),920,40,TEAL)
		var lines := [
			"几天后，水獭洗好了潮池的照片。羊羊带着照片回了镇。",
			"花园门口，仔仔正往干沟里放小船。他用织围巾剩的毛线做了面小红旗。",
			"仔仔「羊羊，你蹲下来瞧瞧。旗子是不是有点歪？」",
			"羊羊「旗子挺直。你打算让它在泥上开呀？」",
			"仔仔「早上还有水呢！枫叶说去看一眼水闸，这一眼看了好久了。」"
		] if intro else [
			"格栅刚掀开，羊羊就看见了枫叶的鼻尖。",
			"羊羊「我才敲了一下，你怎么回了两下？」",
			"枫叶「第一下是说，听见啦。」",
			"羊羊「第二下呢？」",
			"枫叶「催你快点，船要开了。」"]
		for i in lines.size(): _label(lines[i],Vector2(180,193+45*i),920,24)
	else:
		var end := stage==S.END
		draw_texture_rect(art.textures["seed_closeup" if end else "garden_end"],Rect2(153,0,974,548),false)
		_panel(Rect2(246,437,732,97),Color("#fff1cff0"))
		_label("枫叶「三颗葵花籽！仔仔，咱们就种在这儿？」" if end else "小船轻轻碰上码头。水面上挤着三张笑脸。",Vector2(246,473),732)
		_label("仔仔「嗯，三棵挨着。等花一开，老远就能认出咱们的码头。」" if end else "仔仔「这回都追上啦！我在旗子底下藏了点东西。」",Vector2(246,512),732,24,TEAL)
