extends "res://game/core/story_book.gd"
const HostPlatform := preload("res://game/platform/platform.gd")

signal ending_shown
signal next_level

const Puzzle := preload("res://game/levels/windmill/windmill_puzzles.gd")
const S := Puzzle.Stage
const CAT := preload("res://assets/characters/idle_0.png")
const JARS := ["大罐","中罐","小罐"]
const PHOTO := Rect2(102, 28, 656, 492)
const TITLES := ["风雨过后", "散落的合照", "相框的背面", "磨坊观察窗", "消失的水路", "检修室", "三脚架的印子", "水边的快门线", "两只猫，一座桥", "渡口寄存处", "两盏迎客灯", "谁把船又划回来了", "灯塔上的朋友", "影子航标", "回到双拱桥", "都到齐了吗", "照片外的朋友"]
const TEXT := [
	"夜里下了场大雨。天亮了，磨坊的水轮却没转。\n\n兮兮「喝喝，快抬脚！照片上那只耳朵是我的！」",
	"喝喝「这半条尾巴是我的，别给黑黑接上啊！」\n\n依次点两块交换位置。选中一块后，也能转动它。",
	"黑黑「去年水獭叔叔拍完照，我们仨就在背面画了这张水路图。」\n羊羊「那水獭叔叔今天没来吗？」\n黑黑「往年这会儿，他早该来催我们站好啦。」",
	"两只木箱挡在观察窗前。地板上的铜扣连着窗闩。\n\n用方向键或点箭头推箱，箱子只能推，不能拉。",
	"兮兮「难怪水轮不转，水都流进旧渠了。咦，图上这儿还有扇小门。」",
	"闸板背后三道锁栓扣得紧紧的。地板上磨出了三圈亮亮的铜印。",
	"开闸后，河滩露出三块石墩。\n照片是从哪里拍的呢？\n试着让桥和风车的虚影重合。",
	"羊羊拉起细线，芦苇里露出一个相机箱。\n喝喝「是叔叔的！这道印子还是我挠的呢。」\n羊羊「那这张寄存票呢？」\n喝喝「这可赖不着我。」",
	"喝喝「先迈左爪？行，我也左爪。」\n\n一步一格，一跳两格。\n脚下没板，就停在原处。\n同时踩住两枚铜扣才能放桥。",
	"奶奶接过寄存票，递来一块透镜。上面贴着字条。\n\n「透镜修好了，能帮我捎到灯塔来吗？——水獭」",
	"奶奶「两盏灯分一样多的油，小罐还得留着用呢。」\n\n先点倒出的罐，再点接油的罐。每次倒满或倒空。",
	"透镜绑在舱底。羊羊每趟还能带一位乘客或一件货物。\n\n羊羊不在时，麻雀会偷吃谷子，发条猫会吓飞麻雀。",
	"水獭「昨晚集市都亮灯了，还有条船绕了两圈才靠岸。」\n羊羊「今晚来得及吗？」\n水獭「来得及。帮我抱稳发条猫，别让它踩着快门线。」",
	"拖动桅杆或帆，左右移动，上下换轨，让影子贴合金线。换到近轨，影子高度和离中线的距离都加倍。",
	"灯光越过河面，黑黑举起柠檬软圈，像一轮小月亮。\n\n水獭带上发条猫，跟着羊羊走向小船。",
	"水獭「黑黑，往中间挪挪。」\n黑黑「不挪。叔叔，过来呀，这儿是给你留的。」",
	"水獭的爪子搭在了羊羊肩上。\n「洗五张吧。\n这回，我也要一张。」\n第二部分完"]
const HINTS := {
	S.PHOTO: ["先找三张脸，再看桥栏的斜度。", "从左到右是喝喝、黑黑、兮兮。风车在右上方。"],
	S.TRAIN: ["铜扣亮起后，箱子得留在上面。", "先绕到左箱上面，往下推一格，给右箱让路。"],
	S.STORE: ["别急着把下面的箱子推上去。先腾出横向通道。", "从起点向左两步，上三步，再向左两步。先把左上箱往下推。"],
	S.VIEW: ["试试低一点的视角。", "最右的石墩上有三个磨白的圆坑。"],
	S.BRIDGE: ["两排缺口错开了。", "羊羊的铜扣左边缺了一块板。", "先让两只并排站在羊羊的铜扣那列，再往左走。"],
	S.OIL: ["用小罐从五份里分出两份。", "把两份留在小罐，再装满中罐。"],
	S.FERRY: ["麻雀和另外两样都不能单独相处。", "刚送过河的乘客也可以搭回程船。"],
	S.SHADOW: ["实心影子要刚好盖住金线。", "只有左帆要远离灯。把桅杆移到中间。"],
	S.CAMERA: ["翻翻旧相片。谁一直站在镜头后面？", "发条猫会在第三声落爪。让快门钮落在它爪下。"]}

const River := preload("res://game/levels/windmill/river_walk.gd")
const Coast := preload("res://game/levels/windmill/coast_walk.gd")
const WalkScene := preload("res://game/core/walk_scene.gd")
var walk: WalkScene
var standalone := false
var oil_session: Puzzle
var previous: Array = []
var motion := 1.0
var game := Puzzle.new()
var comment := ""
var hint_index := 0
var album := -1
func _required_art(stage: int) -> Array:
	if not HostPlatform.current is HostPlatform.WeChat:
		return art.names
	var needed := ["cast", "places"]
	if stage in River.OBJECTIVES or stage in [S.DOOR, S.GROUP]:
		needed.append("river")
	if stage in Coast.OBJECTIVES or stage in River.OBJECTIVES or stage in [S.DOOR, S.MAP]:
		needed.append("map")
	match stage:
		S.PHOTO, S.FIND, S.MEET, S.MILL, S.SEARCH, S.DOOR: needed.append("old")
		S.VIEW: needed.append_array(["old", "view"])
		S.LANDING, S.CROSSING: needed.append_array(["harbor", "hehe_walk"])
		S.QUAY: needed.append("harbor")
		S.HOME: needed.append_array(["harbor", "otter_walk"])
		S.TOWER, S.FOCUS, S.LIT: needed.append("beacon")
		S.CAMERA: needed.append_array(["view", "trial", "old", "map"])
		S.END: needed.append_array(["new", "trial"])
	return needed

func _prefetch(stage: int) -> void:
	var upcoming := {S.INTRO:S.MEET, S.MEET:S.PHOTO, S.PHOTO:S.MAP, S.TRAIN:S.SEARCH,
		S.STORE:S.BANK, S.BANK:S.VIEW, S.FIND:S.LANDING, S.FERRY:S.TOWER,
		S.LIT:S.HOME, S.RETURN:S.HOME, S.HOME:S.GROUP, S.GROUP:S.CAMERA, S.CAMERA:S.END}
	if not upcoming.has(stage): return
	await get_tree().process_frame
	await get_tree().process_frame
	if game.stage == stage and not busy and is_inside_tree():
		art.start(self, _required_art(upcoming[stage]))

func _resume(detail: Vector2i) -> void:
	game.flags = detail.y
	_enter(detail.x, detail == Vector2i.ZERO)

func _process(delta: float) -> void:
	_walk_tick(delta)
	if motion < 1.0:
		motion = minf(1, motion + delta * 4.5)
		queue_redraw()

func _enter(stage: int, save := true) -> void:
	walk_path.clear()
	motion = 1.0
	var stone := (walk as River)._stone() if walk is River and stage == S.VIEW else -1
	if walk:
		walk.pause_walk(true)
		walk.queue_free()
		walk = null
	# Older saves used a multiple choice page for the maintenance door.
	if stage == S.DOOR:
		stage = S.SEARCH
	var saved_flags := game.flags
	if game.stage == S.OIL:
		oil_session = null if game.solved() else game
		game = Puzzle.new()
	if stage == S.OIL and oil_session:
		game = oil_session
	else:
		game.start(stage)
	game.flags = saved_flags
	if stone >= 0:
		game.state[0] = stone
	if stage in River.OBJECTIVES or stage in Coast.OBJECTIVES:
		walk = River.new() if stage in River.OBJECTIVES else Coast.new()
		add_child(walk)
		walk.setup(stage, art.textures, game.flags)
		walk.reached.connect(_advance)
		walk.journal_requested.connect(journal.toggle)
		walk.controls.activated.connect(journal.set_strip_visible.bind(true))
		walk.map_requested.connect(_show_album.bind(1))
	hint_index = 0
	album = -1
	comment = ""
	_refresh()
	if HostPlatform.current is HostPlatform.WeChat:
		# Retire scenery after leaving its part of the route.
		var expired := {
			S.LANDING: ["view", "old", "river"],
			S.TOWER: ["harbor", "hehe_walk"],
			S.HOME: ["beacon"],
			S.GROUP: ["harbor", "otter_walk"],
			S.CAMERA: ["river"],
			S.END: ["view", "old", "map"],
		}
		for key in expired.get(stage, []): art.textures.erase(key)
		_prefetch(stage)
	if save:
		checkpoint.emit(Vector2i(stage, game.flags))

var next_action := ""

func _next(title: String, target: int) -> void:
	next_action = title
	_button(title, Rect2(868, 466, 364, 52), _advance.bind(target), true)

func _advance(target: int) -> void:
	_play(GATE if game.stage == S.STORE else LATCH)
	var required := _required_art(target)
	if art.textures.has_all(required):
		_enter(target)
		return
	journal.hide()
	if walk:
		walk.pause_walk(true)
		walk.hide()
	_load_art(required, _enter.bind(target))

func _board_commit(point: Vector2,index: int,tap: bool) -> void:
	if busy or game.solved(): return
	if game.stage in [S.TRAIN,S.STORE] and tap:
		comment = _warehouse_tap(game,point,_act)
		_refresh()
	elif not tap: _act(index)

func _refresh() -> void:
	if shadow_finger!=-2: _cancel_drag()
	if not standalone:
		var interactive := not busy and album<0 and game.stage in [S.TRAIN,S.STORE,S.BRIDGE] and not game.solved()
		_board_gestures(interactive,_board_commit,preview_move,game.stage==S.BRIDGE)
	_layout_journal(not busy and album < 0 and game.stage != S.END, walk)
	for b in buttons.get_children():
		buttons.remove_child(b)
		b.queue_free()
	queue_redraw()
	if busy:
		return
	if album >= 0:
		_row(["合上相册"], _close_album, 368, 0)
		return
	if walk:
		return
	var s := game.stage
	if game.solved() and s != S.CAMERA:
		if s == S.OIL:
			game.flags |= Puzzle.LAMPS
			_next("挂好两盏灯", S.QUAY)
		elif s == S.BRIDGE:
			_next("放下浮桥", S.CROSSING)
		elif s == S.FERRY:
			_next("登上灯塔", S.TOWER)
		elif s == S.SHADOW:
			_next("拉开帆幕", S.LIT)
		elif s == S.STORE:
			_next("拉开水闸", S.BANK)
		elif s == S.TRAIN:
			_next("推开观察窗", S.SEARCH)
		else:
			_next({S.PHOTO:"翻到背面", S.VIEW:"拨动细线"}[s], s+1)
		return
	match s:
		S.INTRO: _next("去河边看看", S.MEET)
		S.MAP: _next("去磨坊看看", S.MILL)
		S.FIND: _next("去渡口找线索", S.LANDING)
		S.LIGHT: _next("装上透镜", S.FOCUS)
		S.RETURN: _next("乘船回渡口", S.HOME)
		S.PIER: _next("去码头", S.QUAY)
		S.PHOTO:
			if game.selected >= 0:
				_button("顺时针转动", Rect2(868,355,364,59), _rotate_piece, true)
			for i in 12:
				_button("", _tile(i), _act.bind(i), false, true)
		S.TRAIN, S.STORE:
			_row(["←", "↑", "↓", "→"], _act, 355)
		S.VIEW:
			_row(["左墩","中墩","右墩"], _act, 355, game.state[0])
			_row(["站起","蹲下"], _set_height, 285, game.state[1])
		S.BRIDGE: _row(["←跳","←走","走→","跳→"], _act, 355)
		S.OIL:
			_row(JARS, _act, 355, game.selected)
			for i in JARS.size():
				# Include the volume label and the jar name, even for a one-unit jar.
				var hit := _jar_rect(i).grow_individual(25,55,25,40)
				_button("",hit,_act.bind(i),false,true)
			if not standalone: _button("回渡口", Rect2(55, 450, 165, 60), _advance.bind(S.QUAY))
		S.FERRY:
			_row(["空船","麻雀","谷袋","铜猫"], _act, 355)
		S.SHADOW:
			_row(["桅杆","左帆","右帆"], _select, 282, game.selected)
			_row(["左移","换轨","右移"], _act, 355)
		S.CAMERA:
			_row(["试拍","摆铜猫","挪快门"], _act, 284)
			_button("上发条", Rect2(868,355,364,59), _act.bind(3), true)
		S.END:
			ending_shown.emit()
			_ending_controls("第二关 cleared",next_level.emit,"水獭轻轻地说\n「洗五张吧。\n这回，我也要一张。」","水獭")
			if game.flags & Puzzle.TEST_PHOTO:
				_button("试拍照",Rect2(1007,264,240,60),_show_album.bind(2))
	if s in HINTS:
		_tool_row(_tools,427,not game.history.is_empty() or game.selected >= 0,"问兮兮")

func _show_album(index: int) -> void:
	if walk:
		walk.pause_walk(true)
	album = index
	_refresh()

func _close_album(_i: int) -> void:
	if walk:
		walk.pause_walk(false)
	album = -1
	_refresh()

func _tools(index: int) -> void:
	walk_path.clear()
	motion = 1.0
	comment = ""
	match index:
		0: game.undo()
		1: game.start(game.stage)
		2:
			var hints: Array = HINTS[game.stage]
			comment = hints[mini(hint_index, hints.size()-1)]
			hint_index += 1
	_refresh()

func _select(i: int) -> void:
	game.selected = i
	comment = ""
	_refresh()

func _set_height(i: int) -> void:
	game.record([game.state[0], i])
	_refresh()

func _rotate_piece() -> void:
	var next := game.state.duplicate()
	var j := game.selected
	next[j] = (next[j]+12)%48
	game.record(next)
	if game.solved():
		game.selected = -1
	_play(CLICK)
	_refresh()

func _act(i: int) -> void:
	walk_path.clear()
	comment = ""
	var next := game.state.duplicate()
	var effect := CLICK
	match game.stage:
		S.PHOTO: game.pair(i)
		S.OIL:
			if game.selected<0 and game.state[i]==0:
				comment = JARS[i]+"是空的，先点有油的罐。"
			elif game.selected>=0 and game.selected!=i and game.state[i]==game.capacity[i]:
				comment = JARS[i]+"已经满了，换个罐接油吧。"
			else:
				game.pair(i)
		S.TRAIN, S.STORE:
			game.move([-1,-8,8,1][i])
			if game.state.slice(1) != next.slice(1):
				effect = SLIDE
		S.VIEW: game.record([i, next[1]])
		S.BRIDGE: game.walk([-2,-1,1,2][i])
		S.FERRY: comment = game.cross(i)
		S.SHADOW:
			var j := game.selected
			if j == -1:
				comment = "先选一块木片。"
			elif i == 1:
				next[j+3] = 1-next[j+3]
			else:
				next[j] = clampi(next[j]+i-1, -2, 2)
			game.record(next)
		S.CAMERA:
			match i:
				0:
					game.flags |= Puzzle.TEST_PHOTO
					album = 2
				1, 2:
					next[i-1] = 1-next[i-1]
					game.record(next)
					comment = ["", "小铜爪正对着石墩上的爪印。", "快门钮移到了爪印上。"][i] if next[i-1] else "放回了原处。"
				3:
					if game.solved():
						_countdown()
						return
					comment = "啪！石墩上多了一枚爪印。" if next[0] else "小铜爪拍在了草地上。"
	if game.stage in [S.BRIDGE,S.FERRY] and next != game.state:
		previous = next
		motion = 0.0
	_play(LATCH if game.solved() else effect)
	_refresh()

func _countdown() -> void:
	busy = true
	for n in [3,2,1]:
		comment = "羊羊「水獭叔叔，快来！」    " + str(n)
		_play(CLICK)
		_refresh()
		await get_tree().create_timer(0.8).timeout
	busy = false
	_advance(S.END)

var shadow_finger := -2
var shadow_origin := Vector2.ZERO
var shadow_preview := []

func _cancel_drag() -> void:
	shadow_finger = -2
	shadow_preview.clear()
	queue_redraw()

func _shadow_shape(a: Array,i: int) -> PackedVector2Array:
	var factor: int = 1+a[i+3]
	var p := Vector2(427+54*a[i]*factor,401)
	var top := p-Vector2(0,[3,4,2][i]*48*factor)
	if i==0:
		return PackedVector2Array([p-Vector2(7,0),top-Vector2(7,0),top+Vector2(7,0),p+Vector2(7,0),p-Vector2(7,0)])
	return PackedVector2Array([p,top,p+Vector2(-130 if i==1 else 95,0),p])

func _drag_shadow(event: InputEvent) -> void:
	if journal.overlay.visible or busy or game.solved() or not is_visible_in_tree():
		if shadow_finger!=-2: _cancel_drag()
		return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	if not touch and not (event is InputEventMouseButton or event is InputEventMouseMotion): return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	var button := event is InputEventMouseButton or event is InputEventScreenTouch
	var id: int = event.index if touch else -1
	var p := make_canvas_position_local(event.position)
	if button and event.pressed and not event.canceled:
		if shadow_finger!=-2: return
		for i in [2,1,0]:
			var shape := _shadow_shape(game.state,i)
			if Geometry2D.is_point_in_polygon(p,shape) or (i==0 and Geometry2D.get_closest_point_to_segment(p,shape[0],shape[1]).distance_to(p)<22):
				_select(i)
				shadow_origin = p
				shadow_finger = id
				break
	if id!=shadow_finger: return
	get_viewport().set_input_as_handled()
	var j := game.selected
	var delta := p-shadow_origin
	shadow_preview = game.state.duplicate()
	if absf(delta.y)>absf(delta.x) and absf(delta.y)>42:
		shadow_preview[j+3] = 1-game.state[j+3]
	else:
		var step := 54*(1+int(game.state[j+3]))
		shadow_preview[j] = clampi(game.state[j]+roundi(delta.x/step),-2,2)
	queue_redraw()
	if button and (not event.pressed or event.canceled):
		if not event.canceled and shadow_preview!=game.state:
			game.record(shadow_preview.duplicate())
			_play(LATCH if game.solved() else SLIDE)
		_cancel_drag()
		_refresh()

func _input(event: InputEvent) -> void:
	if game.stage==S.SHADOW: _drag_shadow(event)
	if walk and album >= 0 and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_J,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_close_album(0)
		return
	if walk or busy or album >= 0 or game.solved() or not event is InputEventKey or not event.pressed:
		return
	var key: int = event.keycode
	if game.stage in [S.TRAIN,S.STORE]:
		var i := [KEY_LEFT, KEY_UP, KEY_DOWN, KEY_RIGHT, KEY_A, KEY_W, KEY_S, KEY_D].find(key)
		if i != -1:
			get_viewport().set_input_as_handled()
			_act(i%4)
	elif game.stage == S.BRIDGE and key in [KEY_LEFT,KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		_act((0 if event.shift_pressed else 1) if key == KEY_LEFT else (3 if event.shift_pressed else 2))

func _tile(i: int) -> Rect2:
	return Rect2(PHOTO.position + Vector2(i%4,i/4)*164, Vector2(164,164))

func _portrait(index: int, center: Vector2, diameter: float, alpha := 1.0) -> void:
	draw_circle(center,diameter*0.5+4,Color(Color("#926341"),alpha),true,-1,true)
	draw_circle(center,diameter*0.5+1,Color(Color.WHITE,alpha),true,-1,true)
	var r := Rect2(center-Vector2.ONE*diameter*0.47,Vector2.ONE*diameter*0.94)
	if index == 8:
		draw_texture_rect(CAT,r,false,Color(Color.WHITE,alpha))
	else:
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for step in 48:
			var d := Vector2.from_angle(TAU * step / 48.0)
			points.append(center + diameter*0.5*d)
			uv.append((Vector2(index%4,index/4) + Vector2.ONE*0.5 + d*0.5)/Vector2(4,2))
		draw_polygon(points,PackedColorArray([Color(Color.WHITE,alpha)]),uv,art.textures["cast"])

func _landscape(place: int, area: Rect2) -> void:
	var w := minf(1536,area.size.x/area.size.y*250)
	draw_texture_rect_region(art.textures["places"],area,Rect2((1536-w)*0.5, place*256+3,w,250))

func _draw() -> void:
	if loading:
		_label(loading,Vector2(0,264),1280,32,PAPER)
		return
	if game.stage == S.END and album < 0:
		_ending()
		return
	if walk and album < 0:
		return
	var s := game.stage
	var place := 0
	if s in [S.TRAIN,S.STORE]:
		place = 1
	elif s >= S.BRIDGE and s <= S.FERRY:
		place = 2
	elif s in [S.LIGHT,S.SHADOW]:
		place = 3
	_landscape(place,Rect2(0,0,1280,548))
	draw_rect(Rect2(0,0,1280,548),Color("#321d13a0"))
	_panel(Rect2(22,16,810,516),Color("#382419de"))
	_panel(Rect2(844,16,416,516),PAPER)
	var chapter := "第五章  ·  风车房的水闸"
	if s == S.BRIDGE:
		chapter = "第六章  ·  浮桥"
	elif s >= S.PIER and s <= S.FERRY:
		chapter = "第七章  ·  渡口"
	elif s >= S.LIGHT and s <= S.END:
		chapter = "第八章  ·  灯塔"
	_label(chapter,Vector2(852,56),254,20,TEAL)
	var title: String = "" if walk else TITLES[s]
	var body: String = "" if walk else (comment if comment else _instructions(s))
	if game.solved() and s != S.CAMERA:
		body = {S.PHOTO:"喝喝「咦，左边水里……好像有谁举着相机呢？」",S.TRAIN:"咔哒。两道窗闩都松开了。",S.STORE:"三道锁栓同时弹开，水声从墙后传来。",S.VIEW:"桥栏和风车重合了！石墩边的芦苇里，有根细线轻轻晃动。",S.BRIDGE:"喝喝「嘿，我这边也响了！听见没？」",S.OIL:"奶奶「等天黑了，从桥下就能瞧见这两盏灯啦。」",S.FERRY:"一袋谷子，一只麻雀，一只发条猫。全都平安到岸了。",S.SHADOW:"帆幕上的小船完整了。"}[s]
	if album >= 0:
		title = ["去年的夏天","旧水路图","试拍的照片"][album]
		body = ["兮兮、黑黑和喝喝。河里还藏着一只举着相机的爪子。","水穿过双拱桥后才分岔。","水獭「这张好，谁也没眨眼。」\n黑黑「叔叔，数数，几只？」"][album]
		draw_texture_rect(art.textures[["old","map","trial"][album]],PHOTO,false)
	else:
		_scene(place)
	_label(title,Vector2(850,112),404,32)
	draw_line(Vector2(874,133),Vector2(1230,133),Color("#cb9f6e"),2)
	var body_bottom := 516.0
	for child in buttons.get_children():
		if child is Button and child.visible and child.position.x >= 844 and child.position.x < 1232 and child.position.y >= 174:
			body_bottom = minf(body_bottom,child.position.y-14)
	var body_font := _body_font_size(body,360,body_bottom-174)
	if not Faces.paint(self,art.textures,body,Vector2(871,174),360,body_font,INK):
		draw_multiline_string(FONT,Vector2(871,174),body,HORIZONTAL_ALIGNMENT_LEFT,360,body_font,-1,INK,TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND)

func _scene(place: int) -> void:
	var a := game.state
	match game.stage:
		S.PHOTO:
			for i in 12:
				var id: int = a[i]%12
				var source := Rect2(Vector2(id%4,id/4)*362,Vector2(362,362))
				draw_set_transform(_tile(i).get_center(),(a[i]/12)*PI/2)
				draw_texture_rect_region(art.textures["old"],Rect2(-82,-82,164,164),source)
				draw_set_transform(Vector2.ZERO)
				if not game.solved():
					draw_rect(_tile(i),INK,false,2)
			if game.selected != -1:
				draw_rect(_tile(game.selected).grow(-4),GOLD,false,8)
		S.MAP: draw_texture_rect(art.textures["map"],PHOTO,false)
		S.TRAIN,S.STORE: _warehouse_board(game,_walk_offset())
		S.VIEW:
			draw_texture_rect(art.textures["view"],PHOTO,false)
			var shift := Vector2((a[0]-2)*30,(a[1]-1)*22)
			var source := Rect2(0,0,1448,540)
			var region := Rect2(PHOTO.position+shift,Vector2(656,245))
			# Bridge posts in the foreground drift farther than the distant mill.
			for strip in 49:
				var offset := shift * lerpf(0.55,1.0,smoothstep(20,35,strip))
				var dest := Rect2(PHOTO.position+offset+Vector2(0,strip*5),Vector2(656,5))
				var src := Rect2(0,strip*source.size.y/49,1448,source.size.y/49)
				draw_texture_rect_region(art.textures["old"],dest,src,Color(1,1,1,0.55))
			draw_rect(region, PAPER,false,3)
			if game.solved():
				draw_line(Vector2(218,310),Vector2(128,477),INK,4,true)
		S.FIND:
			draw_texture_rect(art.textures["old"],PHOTO,false)
			draw_circle(Vector2(206,308),36,GOLD,false,4,true)
		S.BRIDGE: _bridge()
		S.OIL: _oil()
		S.FERRY: _ferry()
		S.SHADOW: _shadows()
		S.CAMERA: _camera()
		_:
			_landscape(place,Rect2(36,32,782,286))
			var cast := [0,1,2]
			var labels := ["喝喝","黑黑","兮兮"]
			match game.stage:
				S.PIER:
					cast = [4,5,6]
					labels = ["麻雀","谷袋","发条猫"]
				S.LIGHT,S.RETURN:
					cast = [3,6,8]
					labels = ["水獭","发条猫","羊羊"]
			for i in cast.size():
				var x := 427.0 + (i-(cast.size()-1)*0.5)*248
				_portrait(cast[i],Vector2(x,386),146)
				_label(labels[i],Vector2(x-90,501),180,25,PAPER)

func _instructions(s: int) -> String:
	return TEXT[s]

var landing := []

func preview_move(index: int) -> void:
	landing.clear()
	if game.stage==S.BRIDGE and index>=0 and not busy and not game.solved():
		landing = game.landing([-2,-1,1,2][index])
	queue_redraw()

func _bridge() -> void:
	_draw_bridge()
	for k in landing.size():
		var p := Vector2(84+68*landing[k],170+207*k)
		if landing[k]!=game.state[k]: _portrait(8 if k==0 else 0,p,76,0.55)
		draw_circle(p,43,GOLD,false,4,true)

func _draw_bridge() -> void:
	_landscape(2,Rect2(36,32,782,482))
	draw_rect(Rect2(36,32,782,482),Color("#153d4966"))
	for k in 2:
		var y := 211+k*207
		for i in game.lanes[k].length():
			var x: int = 52+i*68
			if game.lanes[k][i] == "#":
				continue
			var goal: bool = game.bridge_goal[k] == i
			var occupied: bool = game.state[k] == i
			var color := Color("#bd7950")
			if goal:
				color = TEAL if occupied else GOLD
			_panel(Rect2(x,y,65,43),INK,5)
			_panel(Rect2(x+2,y+2,61,34),color,4)
			if goal:
				draw_circle(Vector2(x+32,y+19),10,PAPER if occupied else INK,false,4,true)
			if occupied:
				var pos := Vector2(x+32,y-41)
				if motion < 1 and previous[k] != i:
					pos.x += (previous[k]-i)*68*(1-motion)
					pos.y -= sin(motion*PI)*(48 if abs(previous[k]-i)==2 else 13)
				_portrait(8 if k == 0 else 0,pos,76)

func _jar_rect(index: int) -> Rect2:
	var height: int = game.capacity[index]*mini(38,305/game.capacity[0])
	return Rect2(140+index*230,405-height,130,height)

func _oil() -> void:
	for i in JARS.size():
		var r := _jar_rect(i)
		var unit: float = r.size.y/game.capacity[i]
		var fill: float = game.state[i]*unit
		var ink := GOLD if game.selected==i else PAPER
		_panel(r,Color("#ffeacf33"))
		draw_rect(Rect2(r.position.x,r.end.y-fill,r.size.x,fill),Color("#df9232"))
		draw_rect(r,ink,false,7 if game.selected==i else 5)
		for t in game.capacity[i]:
			var tick := Vector2(r.position.x,r.end.y-t*unit)
			draw_line(tick,tick+Vector2(23,0),PAPER,3)
		_label("%d / %d" % [game.state[i],game.capacity[i]],r.position-Vector2(0,20),r.size.x,28,ink)
		_label(JARS[i],Vector2(r.position.x,r.end.y+32),r.size.x,23,ink)
	if not game.solved():
		var prompt := "点一下要倒出灯油的罐子"
		if game.selected>=0:
			prompt = "从%s倒出，点另一个罐接油。再点%s取消。" % [JARS[game.selected],JARS[game.selected]]
		_label(prompt,Vector2(226,489),596,23,PAPER)

func _ferry() -> void:
	_landscape(2,Rect2(36,32,782,217))
	_panel(Rect2(36,255,782,256),TEAL)
	for side in 2:
		var x := 42+side*498
		_panel(Rect2(x,257,272,244),Color("#c99869"))
		_label("渡口" if side == 0 else "灯塔",Vector2(x,299),272)
	for i in range(1,4):
		var bank: float = game.state[i]
		if motion < 1:
			bank = lerpf(previous[i], bank, motion)
		_portrait(3+i,Vector2(89+(i-1)*88+bank*498,373),78)
	var boat_x: float = 349+game.state[0]*150
	if motion < 1:
		boat_x = lerpf(349+previous[0]*150,boat_x,motion)
	_portrait(8,Vector2(boat_x,433),78)
	draw_colored_polygon(PackedVector2Array([Vector2(boat_x-76,470),Vector2(boat_x+76,470),Vector2(boat_x+53,496),Vector2(boat_x-53,496)]),GOLD)

func _shadows() -> void:
	_panel(Rect2(46,89,765,385),Color("#ecc68c"))
	draw_line(Vector2(427,98),Vector2(427,420),Color("#bd835e"),2)
	draw_colored_polygon(PackedVector2Array([Vector2(244,412),Vector2(628,412),Vector2(553,459),Vector2(312,459)]),INK)
	for target in [false,true]:
		var a := game.shadow_goal if target else (shadow_preview if shadow_preview else game.state)
		for i in 3:
			var factor: int = 1+a[i+3]
			var shape := _shadow_shape(a,i)
			if target:
				draw_polyline(shape,Color("#fff7c6"),6,true)
			else:
				draw_colored_polygon(shape,TEAL if game.selected == i else Color("#462f27be"))
				_label(["桅杆","左帆","右帆"][i]+(" · 近" if factor==2 else " · 远"),Vector2(100+i*220,509),220,22,PAPER)

func _camera() -> void:
	draw_texture_rect(art.textures["view"],PHOTO,false)
	for i in 3:
		_portrait(i,Vector2(278+i*141,300),122)
	_portrait(8,Vector2(401,396),94)
	_portrait(3,Vector2(516,399) if busy else Vector2(179,382),106)
	_portrait(7,Vector2(173,470),80)
	var button := Vector2(585 if game.state[1] else 290,482)
	draw_line(Vector2(213,482),button,INK,5,true)
	draw_circle(Vector2(585,482),21,INK,false,4,true)
	draw_circle(button,15,Color("#c35232"))
	_portrait(6,Vector2(614 if game.state[0] else 706,426),80)


func _ending() -> void:
	var image: Texture2D = art.textures["new"]
	draw_texture_rect_region(image, Rect2(0,0,1280,548),Rect2(0,0,1448,620),Color("#534035"))
	draw_rect(Rect2(0,0,1280,548),Color("#2a1512a0"))
	draw_rect(Rect2(974,0,306,548),Color("#35251c"))
	_panel(Rect2(133,12,708,524),PAPER,8)
	draw_texture_rect(image,Rect2(143,16,688,516),false)
	if game.flags & Puzzle.LAMPS:
		for x in [64,910]:
			draw_line(Vector2(x,0),Vector2(x,76),GOLD,3)
			draw_circle(Vector2(x,94),46,Color("#ffbf3540"))
			draw_circle(Vector2(x,94),32,Color("#ffd66060"))
			_panel(Rect2(x-16,70,32,48),GOLD,13)
			for y in [68,116]:
				draw_line(Vector2(x-12,y),Vector2(x+12,y),INK,5)

const JOURNAL_ROWS := [
	[[S.INTRO,S.MEET,S.PHOTO], "散落的合照", "风把相框吹落了，三只猫趴在河边捡了半天。合照拼好后，喝喝在水里的倒影中认出一台相机。翻到背面，零碎的线条也接成了一张水路图。"],
	[[S.MAP,S.MILL,S.TRAIN], "磨坊观察窗", "循着旧图来到磨坊，观察窗前堆着两只木箱。窗闩一开，兮兮就看出了水轮停转的缘故。河水全拐进旧渠去了。"],
	[[S.SEARCH,S.STORE], "废渠里的水", "图上的小门通向检修室。三道锁栓松开，闸板升起，河滩上慢慢露出了三块石墩。站在哪一块上，才能看见照片里的风景呢？"],
	[[S.BANK,S.VIEW], "石墩上的铜扣", "羊羊站上石墩，举起旧照片。桥拱和风车终于跟眼前的景色重合了。水边还有一根细线，正是相机的快门线。"],
	[[S.FIND,S.LANDING,S.BRIDGE], "两只猫，一座桥", "顺着细线，羊羊拉起一个相机箱。喝喝一眼就认出了水獭叔叔的相机。箱盖上夹着渡口的寄存票，两只猫合力放下浮桥，赶往渡口。"],
	[[S.CROSSING,S.PIER], "渡口寄存处", "奶奶接过寄存票，递来一块修好的透镜。上面还贴着水獭的字条。他在灯塔等这块透镜，想请人帮忙捎过去。"],
	[[S.QUAY,S.OIL,S.FERRY], "渡船上的乘客", "透镜绑在舱底，小船每趟只多出一个空位。发条猫会吓着麻雀，麻雀又惦记着谷子。羊羊来回划了好几趟，终于把大家都送到了对岸。"],
	[[S.TOWER,S.LIGHT], "灯塔上的朋友", "原来昨晚水獭看见集市亮了灯，也想给晚归的船留一盏。羊羊把修好的透镜交到他爪里，两人一起把它装回了灯座。"],
	[[S.FOCUS], "灯塔调焦", "灯座上的光起初散成一团。透镜调好后，白帆上浮出了几块木片的影子，边缘越来越清楚。"],
	[[S.SHADOW], "影子航标", "最后一块影子落好，一艘小帆船出现在白帆上。灯光越过河面，岸那头的黑黑举起柠檬软圈，像举起了一轮小月亮。"],
	[[S.LIT,S.RETURN,S.HOME], "回到双拱桥", "灯塔亮了，水獭终于能带着发条猫回到双拱桥。三只猫等的摄影师到了，可羊羊看了看镜头后面，总觉得还少了谁。"],
	[[S.GROUP,S.CAMERA], "照片外的朋友", "和水獭一起拍下了新合照。"]]
const GOALS := {
	S.INTRO:"去河边找三只猫。", S.MEET:"走到三个伙伴中间，查看散落的合照。",
	S.PHOTO:"交换、转动碎片，拼好合照。", S.MAP:"带着水路图去磨坊。",
	S.MILL:"爬上左侧窗台，查看观察窗。", S.TRAIN:"把木箱推到标记处。",
	S.SEARCH:"去右侧的检修门查看水路。", S.STORE:"把木箱推到三处标记上。",
	S.BANK:"查看石墩上的三枚铜扣。", S.VIEW:"调整取景位置，让桥栏和风车重合。",
	S.FIND:"带上寄存票，去渡口。", S.LANDING:"到浮桥边查看绞盘。",
	S.BRIDGE:"和喝喝同时踩住两枚铜扣。", S.CROSSING:"过桥，到黑黑身边出示寄存票。",
	S.PIER:"带上透镜去码头。", S.QUAY:"带着透镜到右侧小船上。",
	S.OIL:"帮奶奶平分灯油，也可以先回渡口。", S.FERRY:"把所有乘客和货物安全送到对岸。",
	S.TOWER:"和灯塔里的水獭说话。", S.LIGHT:"把透镜装上灯座。",
	S.SHADOW:"移动桅杆和两片帆，换轨调整大小，让影子贴合金线。",
	S.LIT:"从左边的旋梯下塔。", S.RETURN:"和水獭乘船回渡口。",
	S.HOME:"向左过浮桥，回双拱桥。", S.GROUP:"去右侧查看相机取景框。",
	S.CAMERA:"想办法让水獭也能入镜。"}

func _fill_journal() -> void:
	journal.opening_story = "雨停了，磨坊的水轮也停了。双拱桥那头传来兮兮的声音。喝喝一抬脚，爪子底下竟然露出半只猫耳朵。"
	if walk:
		walk.controls.reset_input()
	var s := game.stage
	var goal: String = GOALS.get(s, "")
	if s == S.FOCUS:
		goal = walk.objective
	elif s == S.BANK and walk.switches.all(func(v): return v):
		goal = "站在石墩上举起旧照片。"
	if game.solved():
		goal = "给相机上发条。" if s == S.CAMERA else "已经解开了！" + next_action + "。"
	var guide := ""
	if not game.solved():
		if s in HINTS:
			guide = HINTS[s][0]
		elif s == S.BANK and goal == GOALS[s]:
			guide = "拨一枚铜扣时，观察相邻的灯。"
		elif s == S.FOCUS:
			guide = "工作台、灯座和白帆从左到右排开。站到台面上才能操作高处的机关。"
		elif s == S.QUAY:
			guide = "灯铺在船边，帮奶奶分油是顺路可以做的事。"
	var rows := JOURNAL_ROWS.duplicate()
	if game.flags & Puzzle.LAMPS:
		# Keep the optional stop between the pier and the crossing.
		rows.insert(6, [[], "两盏迎客灯", "渡口还有两盏迎客灯要点。趁着等船的工夫，羊羊帮奶奶把灯油分好，回来时也能从水面上认出渡口了。"])
	_record_tasks(rows, s, goal, guide)
