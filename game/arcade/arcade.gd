extends "res://game/levels/snow/snow.gd"

const Store := preload("res://game/collection/collection.gd")
var rewards := Store.new()

func _award() -> void:
	if rewards.data.wins<Store.today():
		rewards.win()

const Generator := preload("res://game/arcade/arcade_puzzles.gd")
const K := Generator.Kind
const Tide := preload("res://game/levels/tide/tide_demo.gd")
const Rounds := preload("res://game/arcade/story_rounds.gd")
const PAGES := [
	[K.BOX,K.PHOTO,K.BRIDGE,K.OIL,K.FERRY,K.SHADOW,K.SIGN,K.ICE,K.PRESS,K.FLASH,K.CAST,K.COMPARE],
	[K.CLASSIC,K.MIRROR,K.TIDAL,K.SPRINGS,K.PRINTS,K.HANOI,K.CHANNEL,K.RAIN,K.POINTS,K.RAIL,K.HIDE,K.QUIET]
]
const MenuView := preload("res://game/ui/touch_controls.gd")
const MENU_HEIGHT := 1170.0
var vertical_menu := false
var menu_window := Vector2i.ZERO
var info_offset := Vector2.ZERO
var page := 0
var chapter := 0
var active_round: Control
var river_art := Art.new("windmill",["places","cast"])
var theatre_art := Art.new("workshop",["ws_hall","ws_projection","ws_props","players","mechanics","trinkets","practice","flash"])
var tide_art := Art.new("tide",Tide.TILES+["tower","brass"])
const NAMES := ["仓库推箱子","三猫合照","木纹路牌","冰面雪橇","旧压印机","汉诺塔","铜斗分水","工坊道岔","景车调度","戏台捉迷藏","无声弹板",
	"双猫浮桥","平分灯油","渡船难题","影子航标","闪光找不同","纸偶试演","排练找不同",
	"潮汐三消","镜像三消","涨落潮三消","铜簧刻度","潮沙脚印","岔口水车"]
const UNLOCK_CHAPTERS := [2,5,9,10,12,21,27,30,30,32,32,6,7,7,8,13,14,15,17,17,17,18,18,24]
const UNLOCK_HINTS := ["交信后","拼图时","修路牌时","冰场上","压印时","","","","","",""]
const LEVELS := ["轻松","进阶","挑战"]
const RULES := [
	"用方向键移动羊羊，把每只木箱推到圆环上。箱子只能推，不能拉。",
	"点两块交换位置。按住「看原图」可以对照完整合照。",
	"交换木片，接通两枚铜钉。选中木片后可以左右翻面。",
	"让两辆雪橇停在对应的圆印上。雪堆、岸边和另一辆车都能让它停下。",
	"每根手柄带动两个字轮。让试印纸和寄存票完全相同。",
	"把套板都移到右架。先点起点，再点落点。每次只移顶板，大板不能压小板。",
	"拨动铜斗安排水路。水每经过一只斗，它就会翻向另一边。放水后可泄水复原。",
	"点木块转动轨道。把接车台接到三条轨道上，每块都要接通。",
	"把景车按图排回主轨。每次只能移走靠近岔口的一辆。",
	"选一间屋，挪动布景挡住三个孔的视线，再点这间屋躲好。",
	"按脚下的点数横跳或竖跳，避开铃铛，跳到松果屋。",
	"羊羊和喝喝要同时踩住两枚铜扣。试试走和跳各会让对方往哪儿走。",
	"把灯油平分给两盏灯。依次点出发罐和接油罐，倒到罐空或装满为止。",
	"船上只有一个空位。别留下麻雀和谷袋独处，也别让铜猫吓到麻雀。",
	"挪动桅杆和两片帆，换轨改变影子的大小，让船影贴合金线。",
	"快门响过，戏台有五处变化。对照两幅画，点出不同的地方。",
	"读钟声、底座和镜子的线索，交换纸偶的位置，排好出场顺序。",
	"在两张排练照里找出七处不同。放大后可以在同一位置切换原图和变化图。",
	"交换相邻窗片，横竖三连。按顺序点亮潮标，连消也会点亮下一道光。",
	"中线两侧同步交换。留意金框里的窗片，另一侧也能帮你点亮潮标。",
	"每消一波，窗片的浮沉方向就会改变。留意箭头，按顺序点亮潮标。",
	"交换四枚铜簧，让相邻的圈数之和对上刻度，左端比右端短。",
	"按岸边的数字补出一条连续的脚印，从左上走到右下。",
	"转动斜板，让水流经过三架水车，再流到右岸的出口。"]
const Winter := preload("res://game/arcade/arcade_winter.gd")
var winter: Winter
var winter_art := Art.new("first_snow",Winter.ASSETS)
const Rig := preload("res://game/levels/rain/rain_rig.gd")
const RainStage := Rig.S
var rain_art := Art.new("rain",["rain_shed","rain_cast","rain_props"])
var rig: Rig
var last_setting := -1
const PHOTO_RECT := Rect2(100,28,656,492)
var available := 0
var kind := 0
var level := 0
var rooms := [[], [], []]
var minimum_pushes := 0
var pushes := 0
var playing := false
var mill := Warehouse.new()
var initial := []
var preview := false
var photo_size := Vector2i.ZERO

func _ready() -> void:
	rewards.reload()
	get_window().size_changed.connect(_resize_menu,CONNECT_DEFERRED)
	add_child(sound)
	add_child(buttons)
	_fit_collection()
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(journal)
	journal.hide()
	preload("res://game/ui/page_motion.gd").reveal(self)
	available = Generator.unlocked()
	chapter = Generator.Save.replay_chapters().size()-1
	art = Art.new("windmill",["old"])
	for cache in [art, rain_art, winter_art, tide_art, river_art, theatre_art]:
		cache.updated.connect(_art_updated)
	_refresh()

func _art_updated() -> void:
	if not playing and not active_round: _refresh()

func _resize_menu() -> void:
	if not is_inside_tree() or playing or active_round or menu_window == get_window().size: return
	_fit_collection()
	_refresh()


func _fit_collection() -> void:
	menu_window = get_window().size
	vertical_menu = menu_window.y > menu_window.x
	if not vertical_menu:
		_fit_board()
		return
	MenuView.fit_touch_title(get_window())
	size = Vector2(get_window().content_scale_size)
	var fit := minf(1.0,(size.y-24)/MENU_HEIGHT)
	buttons.size = Vector2(720,MENU_HEIGHT)
	buttons.scale = Vector2.ONE*fit
	buttons.position = (size-buttons.size*fit)/2
	# Move the whole details panel below the grid, including its interactive controls.
	info_offset = Vector2(35,704)-Vector2(608,114)


func _fit_board() -> void:
	vertical_menu = false
	info_offset = Vector2.ZERO
	MenuView.fit_game(get_window(),false)
	size = Vector2(1280,548)
	buttons.size = size
	buttons.scale = Vector2.ONE
	buttons.position = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if active_round:
		if not active_round is Tide and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close_round()
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if playing: _gallery()
		else: _title()
		return
	if not playing or _won(): return
	if kind==K.ICE: super._input(event)
	if kind==K.BOX:
		var key := [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT,KEY_A,KEY_W,KEY_S,KEY_D].find(event.keycode)
		if key>=0:
			get_viewport().set_input_as_handled()
			_push(key%4)

func _unlocked(i: int) -> bool:
	return i < available if i <= K.QUIET else chapter >= UNLOCK_CHAPTERS[i]

func _tab(index: int) -> void:
	page = index
	_choose_kind(PAGES[index][0])

func _assets() -> Art:
	match kind:
		K.PHOTO: return art
		K.RAIN: return rain_art
		K.POINTS,K.RAIL,K.HIDE,K.QUIET: return winter_art
		K.CLASSIC,K.MIRROR,K.TIDAL: return tide_art
		K.BRIDGE,K.OIL,K.FERRY,K.SHADOW: return river_art
		K.FLASH,K.CAST,K.COMPARE: return theatre_art
	return null

func _launch_round() -> void:
	_fit_board()
	var detail := Vector2i.ZERO
	var cache := _assets()
	if kind <= K.SHADOW:
		active_round = Rounds.RiverRound.new()
		active_round.standalone = true
		detail.x = [Warehouse.Stage.BRIDGE,Warehouse.Stage.OIL,Warehouse.Stage.FERRY,Warehouse.Stage.SHADOW][kind-K.BRIDGE]
	elif kind <= K.COMPARE:
		active_round = Rounds.TheatreRound.new()
		active_round.standalone = true
		const Stages := Generator.Save.Workshop.Stage
		detail.x = [Stages.FLASH,Stages.CAST,Stages.COMPARE][kind-K.FLASH]
		if kind==K.CAST: detail.y = 7
	elif kind <= K.TIDAL:
		active_round = Tide.new()
		active_round.art = tide_art
		active_round.mode = kind-K.CLASSIC
		active_round.level = level
	else:
		active_round = Rounds.WaterRound.new()
		detail.x = [Rounds.WaterRound.Lock.SPRINGS,Rounds.WaterRound.Lock.PRINTS,Rounds.WaterRound.Lock.CHANNEL][kind-K.SPRINGS]
		cache = Art.new("tide",[])
	buttons.hide()
	active_round.round_won.connect(_award)
	active_round.finished.connect(_close_round,CONNECT_ONE_SHOT)
	add_child(active_round)
	if not active_round is Tide: active_round.begin(detail,cache)

func _close_round() -> void:
	active_round.queue_free()
	active_round = null
	_fit_collection()
	buttons.show()
	_refresh()

func _gallery() -> void:
	if winter:
		winter.hide()
		winter.queue_free()
		winter = null
		buttons.show()
	_clear_rig()
	playing = false
	_fit_collection()
	preview = false
	_refresh()

func _choose_kind(i: int) -> void:
	kind = i
	var cache := _assets()
	if _unlocked(kind) and cache: cache.start(self)
	_refresh()

func _difficulty(i: int) -> void:
	level = i
	_refresh()

func _begin_play() -> void:
	if not playing: _fit_board()
	playing = true


func _new_round() -> void:
	if not _unlocked(kind) or active_round: return
	var cache := _assets()
	if cache and not cache.textures.has_all(cache.names):
		cache.start(self)
		_refresh()
		return
	if kind >= K.BRIDGE:
		_launch_round()
		return
	if kind>=K.POINTS:
		_begin_play()
		buttons.hide()
		winter = Winter.new()
		add_child(winter)
		winter.round_won.connect(_award)
		winter.closed.connect(_gallery)
		winter.setup(winter_art,kind-K.POINTS,level)
		queue_redraw()
		return
	if kind==K.RAIN:
		_begin_play()
		_water_round(level!=1)
		return
	_begin_play()
	if kind==K.HANOI:
		initial = Generator.hanoi(level,initial)
		_restart()
		return
	var old := [initial,mill.goals.duplicate(),game.ticket,game.grooves,game.destination]
	for attempt in 4:
		if kind==K.BOX:
			if rooms[level].is_empty():
				rooms[level] = range(Generator.CRATES[level].size())
				rooms[level].shuffle()
			minimum_pushes = Generator.crates(mill,level,rooms[level].pop_back(),randi_range(0,3))
		elif kind==K.PHOTO:
			mill.start(Warehouse.Stage.PHOTO)
			photo_size = Vector2i(4+level,3+level)
			mill.state = range(photo_size.x*photo_size.y)
			mill.state.shuffle()
			if mill.state == range(mill.state.size()): mill.state.reverse()
		else:
			Generator.snow_board(game,kind,level)
		initial = (mill.state if kind<=K.PHOTO else game.state).duplicate()
		if old != [initial,mill.goals,game.ticket,game.grooves,game.destination]: break
	press_help = 0
	_restart()

func _restart() -> void:
	pushes = 0
	asked = false
	preview = false
	feedback = ""
	motion = 1.0
	if kind<=K.PHOTO:
		mill.state = initial.duplicate()
		mill.history.clear()
		mill.selected = -1
	else:
		game.state = initial.duplicate()
		game.history.clear()
		game.selected = 0 if kind==K.ICE else -1
	_refresh()

func _won() -> bool:
	if winter: return winter.won
	if kind==K.RAIN: return rig!=null and rig._done()
	if kind==K.HANOI: return game.state.count(2)==game.state.size()
	if kind==K.PHOTO: return mill.state==range(mill.state.size())
	return mill.solved() if kind==K.BOX else game.solved()

func _tools(i: int) -> void:
	if i==1: _restart()
	elif kind==K.HANOI:
		game.undo()
		game.selected = -1
		feedback = ""
		_refresh()
	elif kind<=K.PHOTO:
		if kind==K.BOX and not mill.history.is_empty() and mill.state[0] in mill.history.back():
			pushes -= 1
		mill.undo()
		feedback = ""
		_refresh()
	else: super._tools(i)

func _push(i: int) -> void:
	if _won(): return
	var count := mill.history.size()
	mill.move(Generator.STEPS[i])
	if count!=mill.history.size() and mill.state[0] in mill.history.back():
		pushes += 1
	feedback = "这里推不动，试试绕到另一边。" if count==mill.history.size() else ""
	_play(LATCH if _won() else CLICK)
	_refresh()

func _tile_press(i: int) -> void:
	if preview: return
	mill.pair(i)
	_play(LATCH if _won() else CLICK)
	_refresh()

func _preview(show: bool) -> void:
	preview = show
	queue_redraw()

func _tile_rect(i: int) -> Rect2:
	var extent := PHOTO_RECT.size / Vector2(photo_size)
	return Rect2(PHOTO_RECT.position + Vector2(i%photo_size.x,i/photo_size.x)*extent,extent)

func _category(caption: String, x: int, index: int) -> void:
	var selected := page == index
	var area := Rect2(372 if index else 36,108,312,70) if vertical_menu else Rect2(x,24,210,64)
	_button(caption,area,_tab.bind(index))
	var tab := buttons.get_child(-1) as Button
	if vertical_menu: tab.add_theme_font_size_override("font_size",29)
	for state in ["normal","pressed","hover"]:
		var style := tab.get_theme_stylebox(state) as StyleBoxFlat
		style.draw_center = false
		style.shadow_size = 0
		style.set_border_width_all(0)
		style.border_width_bottom = 4 if selected or state != "normal" else 1
		style.border_color = GOLD if selected or state != "normal" else Color("#d7bd98")
		style.set_corner_radius_all(0)
	for state in ["","hover_","pressed_","focus_"]:
		tab.add_theme_color_override("font_"+state+"color", GOLD if selected else PAPER)
	tab.get_theme_stylebox("focus").border_color = GOLD


func _illustrate(button: Button,index: int) -> void:
	var art_icon := preload("res://game/arcade/menu_art.gd").new(index)
	button.add_child(art_icon)
	art_icon.scale = Vector2.ONE * 0.74
	art_icon.position = Vector2((button.size.x-47)/2,(button.size.y-78)/2-3)
	for state in ["normal","hover","pressed"]:
		button.get_theme_stylebox(state).content_margin_top += 39


func _difficulty_picker() -> void:
	for i in LEVELS.size():
		_choice(LEVELS[i],Rect2(info_offset+Vector2(866+122*i,317),Vector2(122,59)),_difficulty.bind(i),level==i)
		var segment := buttons.get_child(-1) as Button
		for state in ["normal","hover","pressed","focus"]:
			var style := segment.get_theme_stylebox(state) as StyleBoxFlat
			style.shadow_size = 0
			if i > 0:
				style.corner_radius_top_left = 0
				style.corner_radius_bottom_left = 0
			if i < LEVELS.size()-1:
				style.corner_radius_top_right = 0
				style.corner_radius_bottom_right = 0
				if state != "focus": style.border_width_right = 0


func _refresh() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	queue_redraw()
	if not playing:
		var start_area := Rect2(info_offset+Vector2(868,408),Vector2(364,70))
		_button("返回主菜单",Rect2(460 if vertical_menu else 991,28,224,62),_title)
		_category("第 1–4 关",414,0)
		_category("第 5–8 关",635,1)
		for slot in PAGES[page].size():
			var i: int = PAGES[page][slot]
			var code := Generator.Save.chapter_code(UNLOCK_CHAPTERS[i])
			var text: String = NAMES[i] if _unlocked(i) else NAMES[i]+"\n"+code+" "+(UNLOCK_HINTS[i] if i<UNLOCK_HINTS.size() else "")+"解锁"
			var area := Rect2(35+(slot%3)*188,114+(slot/3)*98,180,86)
			if vertical_menu: area = Rect2(35+(slot%3)*222,208+(slot/3)*122,206,106)
			_choice(text,area,_choose_kind.bind(i),i==kind and _unlocked(i))
			var tab := buttons.get_child(-1) as Button
			tab.disabled = not _unlocked(i)
			if tab.disabled:
				tab.add_theme_font_size_override("font_size",21 if vertical_menu else 18)
			else:
				if vertical_menu: tab.add_theme_font_size_override("font_size",27)
				_illustrate(tab,i)
		if _unlocked(kind):
			if kind<=K.QUIET or kind in [K.CLASSIC,K.MIRROR,K.TIDAL]: _difficulty_picker()
			var cache := _assets()
			var label := "开始游戏"
			if cache and not cache.textures.has_all(cache.names):
				label = "加载中" if cache.pending else "重新加载"
			_button(label,start_area,_new_round,true).disabled = cache != null and cache.pending > 0
		return
	if kind>=K.RAIN: return
	_button("回合集",Rect2(1094,30,142,58),_gallery)
	if _won():
		_row(["再来一题"],_again,360,0)
		_button("换个玩法",Rect2(868,440,364,60),_gallery)
		return
	_button("换题",Rect2(868,30,142,58),_new_round)
	if kind==K.HANOI:
		for i in 3: _button("",Rect2(52+250*i,88,236,388),_move_disk.bind(i),false,true)
		_tool_row(_tools,447,not game.history.is_empty() or game.selected >= 0)
		return
	if kind>=K.SIGN:
		_puzzle_controls(game.stage)
		return
	_tool_row(_tools,447,not mill.history.is_empty() or mill.selected >= 0)
	if kind==K.BOX:
		_row(ARROWS,_push,362)
	else:
		for i in mill.state.size(): _button("",_tile_rect(i),_tile_press.bind(i),false,true)
		_button("看原图",Rect2(868,360,364,62),func(): pass)
		var peek := buttons.get_child(-1) as Button
		peek.button_down.connect(_preview.bind(true))
		peek.button_up.connect(_preview.bind(false))

func _again(_i: int) -> void:
	_new_round()

func _photo_board() -> void:
	if preview or _won():
		draw_texture_rect(art.textures.old,PHOTO_RECT,false)
		return
	var ratio := Vector2(art.textures.old.get_size()) / PHOTO_RECT.size
	for i in mill.state.size():
		var src := _tile_rect(mill.state[i])
		draw_texture_rect_region(art.textures.old,_tile_rect(i).grow(-1),Rect2((src.position-PHOTO_RECT.position)*ratio,src.size*ratio))
	if mill.selected>=0: draw_rect(_tile_rect(mill.selected).grow(-3),GOLD,false,6)

func _draw() -> void:
	var backdrop := preload("res://assets/ui/title.webp")
	var extent := size
	if vertical_menu: extent.x = extent.y*backdrop.get_width()/backdrop.get_height()
	draw_texture_rect(backdrop,Rect2((size-extent)/2,extent),false)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#261917bb"))
	if not playing:
		draw_set_transform(buttons.position,0,buttons.scale)
		_label("小游戏合集",Vector2(36 if vertical_menu else 70,76),240 if vertical_menu else 320,42,PAPER)
		draw_set_transform(buttons.position+info_offset*buttons.scale,0,buttons.scale)
		_panel(Rect2(608,114,650,382),PAPER)
		if page==1 and chapter<17:
			_text("第五关开启更多玩法",646,200,546,32)
			_text("抵达潮汐窗后，三种三消玩法都会解锁。",646,266,530,24)
		elif _unlocked(kind):
			_text(NAMES[kind],646,174,520,34)
			_text(RULES[kind],646,225,548,23)
			if kind in [K.CLASSIC,K.MIRROR,K.TIDAL]:
				_label("三消 · "+LEVELS[level],Vector2(622,355),235,23,TEAL)
			elif kind>=K.BRIDGE:
				_text("剧情原题  ·  "+Generator.Save.chapter_code(UNLOCK_CHAPTERS[kind]),646,356,540,23,TEAL)
			else:
				var detail: String = [["双箱 · 至少 6 推","三箱 · 至少 13 推","四箱 · 至少 21 推"],["12 块","20 块","30 块"],["只需交换","两片反向","四片反向"],["最少 3 步","最少 6 步","最少 10 步"],["2 至 4 次","5 至 7 次","8 至 10 次"],["三层 · 至少 5 步","四层 · 至少 11 步","五层 · 至少 22 步"],["撑雨篷","控回流","两轮连闯"],["转乱 3 块","转乱 6 块","转乱 9 块"],["最少 4 步","最少 8 步","最少 11 步"],["最少 2 步","最少 3 步","最少 5 步"],["最少 3 至 4 跳","最少 5 至 7 跳","至少 8 跳"]][kind][level]
				_label(detail,Vector2(622,355),235,23,TEAL)
				_label("随机初始斗向" if kind==K.RAIN else "每局随机出题",Vector2(622,451),235,22,TEAL)
		else:
			_text("从石板集市出发",650,200,555,34)
			_text("在 1-2 把信交给蓝窗里的小熊，\n就能解锁第一个小游戏。",650,266,525,25)
		draw_set_transform(buttons.position,0,buttons.scale)
		_label(rewards.error if rewards.error else ("今日首胜邮包已送到旅行手账" if rewards.data.wins>=Store.today() else "今日首胜可得蓝色邮包"),Vector2(110,1140) if vertical_menu else Vector2(65,535),500,23 if vertical_menu else 21,PAPER)
		return
	if kind>=K.RAIN: return
	_panel(Rect2(22,16,810,516),Color("#193b45f5"))
	_panel(Rect2(844,16,416,516),PAPER)
	match kind:
		K.BOX: _warehouse_board(mill)
		K.PHOTO: _photo_board()
		K.SIGN: _sign()
		K.ICE: _pond()
		K.PRESS: _press()
		K.HANOI: _draw_tower()
	if _won():
		_award()
		_label("最少推数通关！" if kind==K.BOX and pushes==minimum_pushes else "挑战完成！",Vector2(850,194),395,36,TEAL)
		var moves := mill.history.size() if kind<=K.PHOTO else game.history.size()
		_label("%s  ·  %d 步" % [LEVELS[level],moves],Vector2(850,268),395,26)
		if kind==K.HANOI: _label("最少 %d 步" % Generator.hanoi_distance(initial,2),Vector2(850,315),395,23,TEAL)
		if kind==K.BOX:
			_label("推箱 %d 次 · 最少 %d 次" % [pushes,minimum_pushes],Vector2(850,310),395,23,TEAL)
	elif kind==K.PRESS and press_help:
		_press_guide()
	else:
		_text(NAMES[kind]+"  ·  "+LEVELS[level],868,142,368,28)
		_text(RULES[kind],868,188,365,20)
		if feedback:
			_text(feedback,868,265,365,19,TEAL)
		elif kind==K.BOX:
			_label("已走 %d 步 · 推箱 %d 次" % [mill.history.size(),pushes],Vector2(868,278),365,22,TEAL)
			_label("本题最少推 %d 次" % minimum_pushes,Vector2(868,314),365,22,TEAL)
		elif kind==K.HANOI:
			_label("已走 %d 步 · 最少 %d 步" % [game.history.size(),Generator.hanoi_distance(initial,2)],Vector2(868,314),365,22,TEAL)
		elif kind==K.PHOTO:
			_label("已走 %d 步" % mill.history.size(),Vector2(868,314),365,22,TEAL)

func _move_disk(post: int) -> void:
	if _won(): return
	var origin: int = game.selected
	var top := game.state.find(post)
	feedback = ""
	if origin==post:
		game.selected = -1
	elif origin<0:
		if top<0: feedback = "这根架子是空的。"
		else: game.selected = post
	else:
		var disk := game.state.find(origin)
		if top>=0 and disk>top:
			feedback = "大板不能压小板，换个落点吧。"
		else:
			game.history.append(game.state.duplicate())
			game.state[disk] = post
			game.selected = -1
	_play(LATCH if _won() else CLICK)
	_refresh()

func _draw_tower() -> void:
	_label("把套板都移到右架",Vector2(50,82),750,28,PAPER)
	for i in 3:
		var x := 170+250*i
		_panel(Rect2(x-9,129,18,273),Color("#b78451"),8)
		_panel(Rect2(x-112,399,224,12),GOLD if i==2 else Color("#daac75"),5)
		var y := 349
		for disk in range(game.state.size()-1,-1,-1):
			if game.state[disk]!=i: continue
			var w := 80+disk*32
			var selected := i==game.selected and disk==game.state.find(i)
			_panel(Rect2(x-w/2,y, w,44),PAPER if selected else Color("#cf9455"),8)
			_label(str(disk+1),Vector2(x-40,y+31),80,22)
			y -= 50
		_label(["左架","中架","右架 · 目标"][i],Vector2(x-112,455),224,24,GOLD if i==2 else PAPER)

func _clear_rig() -> void:
	if rig:
		rig.hide()
		rig.queue_free()
		rig = null

func _water_round(trial: bool) -> void:
	_clear_rig()
	var choices := [0,1,2,3,5,6,7] if trial else [0,1,3,4,5,6]
	choices.erase(last_setting)
	last_setting = choices.pick_random()
	rig = Rig.new()
	add_child(rig)
	rig.arcade_next = "继续控回流" if trial and level==2 else "再来一题"
	if level!=2 or not trial: rig.round_won.connect(_award)
	rig.setup(RainStage.TEST if trial else RainStage.FLOWERS,last_setting,rain_art.textures)
	rig.leave.connect(_water_exit)
	rig._button("回合集",Rect2(1082,5,164,54),_gallery)
	_refresh()

func _water_exit(_at: int,_data: int) -> void:
	if level==2 and rig.trial and rig._done():
		_water_round(false)
	else:
		_water_round(rig.trial if not rig._done() else level!=1)
