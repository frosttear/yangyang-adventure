extends Control

signal checkpoint(detail: Vector2i)

const ClearScreen := preload("res://clear_screen.gd")
const Puzzle := preload("res://windmill_puzzles.gd")
const S := Puzzle.Stage
const FONT := preload("res://assets/town-ui.otf")
const CAT := preload("res://assets/idle_0.png")
const CLICK := preload("res://assets/audio/lantern-click.wav")
const SLIDE := preload("res://assets/audio/crate-slide.wav")
const LATCH := preload("res://assets/audio/door-latch.wav")
const GATE := preload("res://assets/audio/gate-slide.wav")
const INK := Color("#503528")
const PAPER := Color("#fff1cf")
const TEAL := Color("#225b59")
const GOLD := Color("#ffc766")
const PHOTO := Rect2(102, 28, 656, 492)
const TITLES := ["风雨过后", "散落的合照", "相框的背面", "磨坊观察窗", "消失的水路", "检修室", "三脚架的印子", "水边的快门线", "两只猫，一座桥", "渡口寄存处", "两盏迎客灯", "谁把船又划回来了", "灯塔上的朋友", "影子航标", "回到双拱桥", "都到齐了吗", "照片外的朋友"]
const TEXT := [
	"集市开张后的清晨，雨刚停。风车房的水轮不动了。\n\n兮兮「风把相框摔碎了。羊羊，能把我们三个拼回去吗？」",
	"喝喝「最后一片在桌子底下！」\n\n依次点两块交换位置。选中一块后，也能转动它。",
	"黑黑「这是我们画的旧水路图！水獭叔叔每年都在这儿给我们拍照。今年他还没来。」",
	"两只木箱挡在观察窗前。地板上的铜扣连着窗闩。\n\n用方向键或点箭头推箱，箱子只能推，不能拉。",
	"窗外的水全流进了废渠。兮兮「地图上那道小记号，会是检修门吗？」",
	"闸板背后三道锁栓扣得紧紧的。地板上磨出了三圈亮亮的铜印。",
	"开闸后，河滩露出三块石墩。\n照片是从哪里拍的呢？\n试着让桥和风车的虚影重合。",
	"喝喝「水里那只爪子是谁的？我的两只都在这儿呀。」\n\n羊羊顺着细线拉起一个相机箱。箱盖上夹着渡口的寄存票。",
	"喝喝「我跟着你走！」\n\n一步一格，一跳两格。\n脚下没板，就停在原处。\n同时踩住两枚铜扣才能放桥。",
	"票上写着三只猫的名字。\n水獭托大家把透镜送去灯塔。\n岸边的奶奶守着两盏空油灯。",
	"奶奶「两盏灯要一样亮，还得把小罐空出来。」\n\n先点倒出的罐，再点接油的罐。每次倒满或倒空。",
	"透镜绑在舱底。羊羊每趟还能带一位乘客或一件货物。\n\n羊羊不在时，麻雀会偷吃谷子，发条猫会吓飞麻雀。",
	"水獭「昨晚看见你们集市的灯了。我也想给晚归的船留一盏。」\n\n他把发条猫放上工作台。小铜爪下压着一根细细的拉线。",
	"挪动木片，让影子拼成帆船。\n换到靠近灯的轨道，影子高度\n和离中线的距离都会加倍。",
	"灯光越过河面，黑黑举起柠檬软圈，像一轮小月亮。\n\n水獭带上发条猫，跟着羊羊走向小船。",
	"水獭架好了相机。黑黑翻了翻以前的照片，又看了看取景框。",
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

const River := preload("res://river_walk.gd")
const Coast := preload("res://coast_walk.gd")
const WalkScene := preload("res://walk_scene.gd")
var walk: WalkScene
var oil_session: Puzzle
const Art := preload("res://windmill_art.gd")
var art: Art
var loading := ""
var previous: Array = []
var motion := 1.0
var game := Puzzle.new()
var sound := AudioStreamPlayer.new()
var buttons := Control.new()
var comment := ""
var hint_index := 0
var album := -1
var busy := false

func begin(detail: Vector2i, cache: Art) -> void:
	art = cache
	size = Vector2(1280, 548)
	get_viewport().size_changed.connect(_fit)
	_fit()
	add_child(sound)
	add_child(buttons)
	buttons.size = size
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	_load_art(detail)

func _load_art(detail: Vector2i) -> void:
	busy = true
	loading = "正在加载第二关"
	queue_redraw()
	for b in buttons.get_children():
		b.hide()
		b.queue_free()
	art.start(self)
	while art.pending > 0:
		loading = "正在加载第二关  %d / %d" % [art.textures.size(), art.NAMES.size()]
		queue_redraw()
		await art.updated
	if art.textures.size() < art.NAMES.size():
		loading = "第二关加载失败，请检查网络后重试"
		_button("重试", Rect2(455,314,175,65), _load_art.bind(detail), true)
		_button("回到标题", Rect2(650,314,175,65), _title)
		return
	loading = ""
	busy = false
	game.flags = detail.y
	_enter(detail.x, detail == Vector2i.ZERO)

func _fit() -> void:
	var bounds := get_viewport_rect().size
	scale = Vector2.ONE * minf(bounds.x / size.x, bounds.y / size.y)
	position = (bounds - size * scale) * 0.5

func _process(delta: float) -> void:
	if motion < 1.0:
		motion = minf(1, motion + delta * 4.5)
		queue_redraw()

func _enter(stage: int, save := true) -> void:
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
		walk.map_requested.connect(_show_album.bind(1))
	hint_index = 0
	album = -1
	comment = ""
	_refresh()
	if save:
		checkpoint.emit(Vector2i(stage, game.flags))

func _play(stream: AudioStream) -> void:
	sound.stream = stream
	sound.volume_db = -9
	sound.play()

func _button(title: String, area: Rect2, callback: Callable, primary := false, clear := false) -> void:
	var b := Button.new()
	b.text = title
	b.position = area.position
	b.size = area.size
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 23)
	for mode in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT if clear or mode == "focus" else (TEAL if primary else Color("#f3d9a9"))
		style.set_corner_radius_all(12)
		style.border_color = GOLD if mode != "normal" else Color("#ad7953")
		style.set_border_width_all(0 if clear and mode == "normal" else 2)
		b.add_theme_stylebox_override(mode, style)
		b.add_theme_color_override("font_"+mode+"_color", PAPER if primary else INK)
	b.add_theme_color_override("font_color", PAPER if primary else INK)
	b.pressed.connect(callback)
	buttons.add_child(b)

func _row(labels: Array, action: Callable, y: int, active := -1) -> void:
	var w := 370.0 / labels.size()
	for i in labels.size():
		_button(labels[i], Rect2(868 + w*i, y, w-6, 59), action.bind(i), active == i)

func _next(title: String, target: int) -> void:
	_button(title, Rect2(868, 362, 364, 64), _advance.bind(target), true)

func _advance(target: int) -> void:
	_play(GATE if game.stage == S.STORE else LATCH)
	_enter(target)

func _refresh() -> void:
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
			_row(["大罐","中罐","小罐"], _act, 355, game.selected)
			_button("回渡口", Rect2(55, 450, 165, 60), _advance.bind(S.QUAY))
		S.FERRY:
			_row(["空船","麻雀","谷袋","铜猫"], _act, 355)
		S.SHADOW:
			_row(["桅杆","左帆","右帆"], _select, 282, game.selected)
			_row(["左移","换轨","右移"], _act, 355)
		S.CAMERA:
			_row(["试拍","摆铜猫","挪快门"], _act, 284)
			_button("上发条", Rect2(868,355,364,59), _act.bind(3), true)
		S.END:
			ClearScreen.stamp(buttons, "第二关 cleared")
			ClearScreen.caption(buttons, "未完待续", Vector2(1064, 456), 39)
			ClearScreen.caption(buttons, "水獭轻轻地说\n「洗五张吧。\n  这回，我也要一张。」", Vector2(1000, 185), 23)
			_button("旧合照", Rect2(38,270,194,58), _show_album.bind(0))
			if game.flags & Puzzle.TEST_PHOTO:
				_button("试拍照", Rect2(38,342,194,58), _show_album.bind(2))
			_button("回到标题", Rect2(38,454,194,62), _title, true)
	if s in HINTS:
		_row(["撤销","重来","问兮兮"], _tools, 427)
		if s != S.PHOTO:
			_button("相册", Rect2(694, 20, 120, 54), _show_album.bind(0))

func _title() -> void:
	get_tree().change_scene_to_file("res://title_screen.tscn")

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
	comment = ""
	var next := game.state.duplicate()
	var effect := CLICK
	match game.stage:
		S.PHOTO, S.OIL: game.pair(i)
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
					checkpoint.emit(Vector2i(game.stage, game.flags))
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
		comment = "羊羊「水獭叔叔，快过来！」    " + str(n)
		_play(CLICK)
		_refresh()
		await get_tree().create_timer(0.8).timeout
	busy = false
	_advance(S.END)

func _input(event: InputEvent) -> void:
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

func _panel(r: Rect2, color: Color, radius := 18) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _label(text: String, at: Vector2, width: float, font_size := 24, color := INK) -> void:
	draw_string(FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)

func _portrait(index: int, center: Vector2, diameter: float) -> void:
	draw_circle(center,diameter*0.5+4,Color("#926341"),true,-1,true)
	draw_circle(center,diameter*0.5+1,Color.WHITE,true,-1,true)
	var r := Rect2(center-Vector2.ONE*diameter*0.47,Vector2.ONE*diameter*0.94)
	if index == 8:
		draw_texture_rect(CAT,r,false)
	else:
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for step in 48:
			var d := Vector2.from_angle(TAU * step / 48.0)
			points.append(center + diameter*0.5*d)
			uv.append((Vector2(index%4,index/4) + Vector2.ONE*0.5 + d*0.5)/Vector2(4,2))
		draw_polygon(points,PackedColorArray([Color.WHITE]),uv,art.textures["cast"])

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
	_label(chapter,Vector2(852,61),400,21,TEAL)
	var title: String = "" if walk else TITLES[s]
	var body: String = "" if walk else (comment if comment else TEXT[s])
	if game.solved() and s != S.CAMERA:
		body = {S.PHOTO:"喝喝「咦，左边的水里，好像有谁举着相机……」",S.TRAIN:"咔哒。两道窗闩都松开了。",S.STORE:"三道锁栓同时弹开，水声从墙后传来。",S.VIEW:"桥栏和风车重合了！石墩边的芦苇里，有根细线轻轻晃动。",S.BRIDGE:"喝喝「原来一起走，也可以停在不同的地方。」",S.OIL:"奶奶「等天黑了，就能从桥下看见这两盏灯啦。」",S.FERRY:"一袋谷子，一只麻雀，一只发条猫。全都平安到岸了。",S.SHADOW:"帆幕上的小船完整了。"}[s]
	if album >= 0:
		title = ["去年的夏天","旧水路图","试拍的照片"][album]
		body = ["兮兮、黑黑和喝喝。河里还藏着一只举着相机的爪子。","水穿过双拱桥后才分岔。","水獭「都到齐啦。」\n\n黑黑却盯着照片，一动不动。"][album]
		draw_texture_rect([art.textures["old"],art.textures["map"],art.textures["trial"]][album],PHOTO,false)
	else:
		_scene(place)
	_label(title,Vector2(850,112),404,32)
	draw_line(Vector2(874,133),Vector2(1230,133),Color("#cb9f6e"),2)
	draw_multiline_string(FONT,Vector2(871,174),body,HORIZONTAL_ALIGNMENT_LEFT,360,23,-1,INK,TextServer.BREAK_MANDATORY | TextServer.BREAK_GRAPHEME_BOUND)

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
		S.TRAIN,S.STORE: _warehouse()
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

func _warehouse() -> void:
	var a := game.state
	for y in game.board.size():
		for x in 8:
			var cell := y*8+x
			var r := Rect2(145+x*70,274+(y-game.board.size()*0.5)*70,69,69)
			var c := r.get_center()
			if game.wall(cell):
				_panel(r,Color("#88664f"),6)
				draw_line(r.position+Vector2(6,6),r.position+Vector2(62,6),Color("#b38e6b"),4)
				continue
			_panel(r,Color("#efd6ac"),4)
			var goal := cell in game.goals
			if goal:
				draw_circle(c,24,TEAL,false,6,true)
			if cell == a[0]:
				draw_texture_rect(CAT,r.grow(3),false)
			elif cell in a:
				_panel(r.grow(-4),TEAL if goal else Color("#aa542e"),6)
				draw_rect(r.grow(-10),PAPER,false,3)
				for sign_x in [-1,1]:
					var d := Vector2(22*sign_x,22)
					draw_line(c-d,c+d,PAPER,3,true)

func _bridge() -> void:
	_landscape(2,Rect2(36,32,782,482))
	draw_rect(Rect2(36,32,782,482),Color("#153d4966"))
	for k in 2:
		var y := 211+k*207
		for i in Puzzle.LANES[k].length():
			var x: int = 52+i*68
			if Puzzle.LANES[k][i] == "#":
				continue
			var goal: bool = Puzzle.GOAL[k] == i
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

func _oil() -> void:
	for i in 3:
		var x := 140+i*230
		var h: int = Puzzle.CAPACITY[i]*38
		var fill: int = game.state[i]*38
		var r := Rect2(x,405-h,130,h)
		_panel(r,Color("#ffeacf33"))
		draw_rect(Rect2(x,405-fill,130,fill),Color("#df9232"))
		draw_rect(r,GOLD if game.selected == i else PAPER,false,5)
		for t in Puzzle.CAPACITY[i]:
			draw_line(Vector2(x,405-t*38),Vector2(x+23,405-t*38),PAPER,3)
		_label("%d / %d" % [game.state[i],Puzzle.CAPACITY[i]],Vector2(x,385-h),130,28,PAPER)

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
		var a := [0,-1,1,1,0,1] if target else game.state
		for i in 3:
			var factor: int = 1+a[i+3]
			var p := Vector2(427+54*a[i]*factor,401)
			var top := p-Vector2(0,[3,4,2][i]*48*factor)
			var shape := PackedVector2Array([p,top, p+Vector2(-130 if i == 1 else 95,0),p])
			if i == 0:
				shape = PackedVector2Array([p-Vector2(7,0),top-Vector2(7,0),top+Vector2(7,0),p+Vector2(7,0),p-Vector2(7,0)])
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
	_panel(Rect2(286,12,708,524),PAPER,8)
	draw_texture_rect(image,Rect2(296,16,688,516),false)
	if game.flags & Puzzle.LAMPS:
		for x in [1058,1198]:
			draw_line(Vector2(x,0),Vector2(x,76),GOLD,3)
			draw_circle(Vector2(x,94),46,Color("#ffbf3540"))
			draw_circle(Vector2(x,94),32,Color("#ffd66060"))
			_panel(Rect2(x-16,70,32,48),GOLD,13)
			for y in [68,116]:
				draw_line(Vector2(x-12,y),Vector2(x+12,y),INK,5)
