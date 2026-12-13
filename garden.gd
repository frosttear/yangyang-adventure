extends "res://story_book.gd"

signal ending_shown
signal next_level

const G := preload("res://garden_state.gd")
const S := G.Stage
const Walk := preload("res://garden_walk.gd")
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
	match at:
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
	if walk: walk.controls.reset_input()
	var goal: String = walk.objective if walk else G.GOALS[stage]
	if walk and walk.conversation: goal += "\n\n"+walk.conversation
	_record_tasks([
		[[S.INTRO,S.GATE],"干涸的港口","仔仔的树皮船等了一整个冬天。"],
		[[S.LEAF,S.COVER,S.OPEN],"被吸走的叶子","叶子被吸进了桥下。原来水都绕去了蓄水池。"],
		[[S.BOXES],"两只浮箱","枫叶在地面看闸，羊羊搭浮箱查支渠。"],
		[[S.WEDGE,S.ECHO],"水帘另一边","枫叶听见了羊羊。"],
		[[S.WHEEL,S.PASS],"三枚爪印","叶板在缺口搭起小桥。"],
		[[S.HOME,S.REUNION],"回到阳光下","一下是听见了，第二下是催羊羊快点。"],
		[[S.LAUNCH,S.CHASE,S.FORK],"追上小红旗","两条水路都通向玻璃房。"],
		[[S.DOCK,S.PHOTO,S.END],"小码头","三颗葵花籽留在了岸边。"]
	],stage,goal,G.GUIDE[stage])

func _draw() -> void:
	if loading!="":
		_label(loading,Vector2(0,270),1280,30,PAPER)
		return
	if walk: return
	if stage in [S.INTRO,S.REUNION]:
		var intro := stage==S.INTRO
		draw_texture_rect(art.textures["garden_gate" if intro else "garden_fork"],Rect2(-182,0,1644,548),false)
		_panel(Rect2(164,52,952,447),Color("#fff1cff5"))
		_label("第六关 · 积木花园" if intro else "回我两下",Vector2(180,127),920,40,TEAL)
		var lines := [
			"次年春天，水獭洗好了潮池的照片。羊羊带着照片回了镇。",
			"花园门口，仔仔正往干沟里放一艘船。小红旗是旧围巾的余线织的。",
			"仔仔「帮我看一眼，旗子歪不歪？」",
			"枫叶「你打算让它从这儿走过去吗？」",
			"仔仔「去年它漂到玻璃房时，我回头一看，你俩还在起点。」"
		] if intro else [
			"格栅刚掀开，羊羊就看见了枫叶的鼻尖。",
			"羊羊「我刚才只敲了一下。」",
			"枫叶「我知道。第一下是说我听见了。」",
			"羊羊「第二下呢？」",
			"枫叶「催你快点，船要开了。」"]
		for i in lines.size(): _label(lines[i],Vector2(180,193+45*i),920,24)
	else:
		var end := stage==S.END
		draw_texture_rect(art.textures["seed_closeup" if end else "garden_end"],Rect2(153,0,974,548),false)
		_panel(Rect2(246,437,732,97),Color("#fff1cff0"))
		_label("枫叶「今年种在哪儿？」" if end else "三张脸挤在水面上。小船撞了撞软木条，停了。",Vector2(246,473),732)
		_label("仔仔「就这儿吧。明年远远地就能看见码头了。」" if end else "仔仔「小红旗下，咱们一人一颗。别再落下谁啦。」",Vector2(246,512),732,24,TEAL)
