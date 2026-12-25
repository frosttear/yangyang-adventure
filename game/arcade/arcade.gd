extends "res://game/levels/snow/snow.gd"

const Stats := preload("res://game/core/session_stats.gd")
const Store := preload("res://game/collection/collection.gd")
var rewards := Store.new()

const Daily := preload("res://game/arcade/daily.gd")
var daily: Daily
var direct_daily := false
var history_page := 0
var history_view := false
var daily_note := ""
var old_kind := 0
var old_level := 0

func _today() -> int:
	return Store.today()

const Victory := preload("res://game/arcade/celebration.gd")
var counted := false
var celebrated := false

func _celebrate() -> void:
	if celebrated: return
	celebrated = true
	var style := Victory.Style.PAPER
	match kind:
		K.CLASSIC,K.MIRROR,K.TIDAL: style = Victory.Style.LIGHTS
		K.PHOTO,K.FLASH,K.COMPARE,K.PRINTS,K.SHADOW,K.HIDE: style = Victory.Style.SPARKS
		K.RAIN,K.OIL,K.FERRY,K.CHANNEL,K.SPRINGS: style = Victory.Style.WATER
	Victory.start(self,style)


func _round_started() -> void:
	Victory.clear(self)
	celebrated = false
	counted = false
	if not daily: Stats.plays += 1

func _award() -> void:
	if (not daily and counted) or (daily and daily.scored): return
	_celebrate()
	if kind==K.BOX and pushes==minimum_pushes and pushes>0:
		rewards.earn("box")
	if kind==K.HANOI and game.history.size()==Generator.hanoi_distance(initial,2):
		rewards.earn("tower")
	if daily:
		daily.scored = true
		if daily.day!=_today():
			daily_note = "已跨日，回委托页查看新题。"
			return
		var moves := 0
		match kind:
			K.BOX: moves = pushes
			K.PHOTO: moves = mill.history.size()
			K.RAIN:
				moves = rig.flips
				daily.assisted = rig.hint>0
			K.MIRROR:
				moves = active_round.history.size()
				daily.assisted = active_round.assisted
			_: moves = game.history.size()
		daily.assisted = daily.assisted or (asked and kind in [K.ICE,K.SIGN])
		if daily.weekday==6 and not daily.second:
			daily.first_moves = moves
			return
		moves += daily.first_moves
		var first: bool = not rewards.data.scores or rewards.data.scores[0][0]!=daily.day
		var improved := rewards.record(daily.day,moves,daily.assisted)
		daily_note = "辅助成绩" if daily.assisted else "今日成绩"
		daily_note += " %d · "%moves
		daily_note += ("邮包和来信已送达" if first else "刷新最佳") if improved else "保留原纪录"
		if first and improved and rewards.week_count(daily.day)==5: daily_note += "，另送金盒"
		if rewards.error: daily_note = "保存失败，请重试"
		return
	counted = rewards.win(_today(),true,kind==K.CLASSIC)
	if counted: Stats.victories += 1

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
var previous_questions := {}
var pad := preload("res://game/arcade/arcade_pad.gd").new()
var pad_enabled := true
var active_round: Control
var river_art := Art.new("windmill",["places","cast"])
var theatre_art := Art.new("workshop",["ws_hall","ws_projection","ws_props","players","mechanics","trinkets","practice","flash"])
var tide_art := Art.new("tide",Tide.TILES+["tower","brass"])
const NAMES := ["仓库推箱子","小镇拼图","木纹路牌","冰面雪橇","旧压印机","汉诺塔","铜斗分水","工坊道岔","景车调度","戏台捉迷藏","无声弹板",
	"双猫浮桥","平分灯油","渡船难题","消失的船影","闪光找不同","纸偶试演","排练找不同",
	"经典三消","镜像三消","涨落潮三消","铜簧刻度","潮沙脚印","岔口水车"]
const UNLOCK_CHAPTERS := [2,5,9,10,12,21,27,30,30,32,32,6,7,7,8,13,14,15,17,17,17,18,18,24]
# Indexed by Generator.Kind. Mirror and tidal use classic wins only.
const WINS := [0,0,2,4,7,0,0,16,18,22,24,3,5,6,8,0,9,10,0,5,10,12,14,15]
const HOSTS := [3,7,5,10,5,2,14,4,6,1,2,9,8,11,11,4,4,4,12,12,13,12,13,2]
const BASIC := [K.BOX,K.PHOTO,K.HANOI,K.RAIN]
const LEVELS := ["轻松","进阶","挑战"]
const RULES := [
	"点空地走过去，点身边的箱子推一格。也能滑动或按方向键，把箱子推到圆环上。",
	"点两块交换位置。按住「看原图」可以对照完整图片。",
	"交换木片，接通两枚铜钉。选中木片后可以左右翻面。",
	"拖动雪橇或选中后滑动，让两辆雪橇停在各自的圆印上。",
	"每根手柄带动两个字轮。让试印纸和寄存票完全相同。",
	"把套板都移到右架。先点起点，再点落点。每次只移顶板，大板不能压小板。",
	"拨动铜斗安排水路。水每经过一只斗，它就会翻向另一边。放水后可泄水复原。",
	"点木块转动轨道。把接车台接到三条轨道上，每块都要接通。",
	"把景车按图排回主轨。每次只能移走靠近岔口的一辆。",
	"选一间屋，挪动布景挡住三个孔的视线，再点这间屋躲好。",
	"按脚下的点数横跳或竖跳，避开铃铛，跳到松果屋。",
	"羊羊和喝喝要同时踩住两枚铜扣。左右短滑走，长滑跳。",
	"把灯油平分给两盏灯。依次点出发罐和接油罐，倒到罐空或装满为止。",
	"船上只有一个空位。别留下麻雀和谷袋独处，也别让铜猫吓到麻雀。",
	"根据正面和侧面的影子，用手里的木块还原船上的模型。",
	"快门响过，戏台悄悄变了。对照两幅画，点出不同的地方。",
	"读出场线索，交换纸偶的位置，排好出场顺序。",
	"在两张排练照里找出不同。放大后可以在同一位置切换原图和变化图。",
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
	rewards.sync()
	var clock := Timer.new()
	add_child(clock)
	clock.timeout.connect(_check_date)
	clock.start(5)
	get_window().size_changed.connect(_resize_menu,CONNECT_DEFERRED)
	add_child(sound)
	add_child(buttons)
	add_child(pad)
	pad.committed.connect(_board_input)
	pad.preview_changed.connect(_board_preview)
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
	if direct_daily: _daily_menu()
	else: _refresh()

func _art_updated() -> void:
	if not playing and not active_round: _refresh()

func _resize_menu() -> void:
	if not is_inside_tree() or menu_window == get_window().size: return
	if active_round is Calendar:
		_fit_collection()
		active_round.layout(vertical_menu)
		return
	if playing or active_round:
		menu_window = get_window().size
		if pad_enabled and _uses_pad(): _fit_pad()
		return
	_fit_collection()
	if ranking: _rank_action("load")
	_refresh()


func _fit_collection() -> void:
	walk_path.clear()
	pad.reset_input()
	pad.hide()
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


func _uses_pad() -> bool:
	return kind in [K.BOX,K.ICE,K.BRIDGE]

func _pad_toggle() -> void:
	pad_enabled = not pad_enabled
	_refresh()

func _fit_pad() -> void:
	pad.setup(kind==K.BRIDGE)

func _board_preview(index: int) -> void:
	if kind==K.BRIDGE and active_round:
		active_round.preview_move(index)
	elif kind==K.ICE:
		queue_redraw()

func _board_input(point: Vector2,index: int,tap: bool) -> void:
	if kind==K.BRIDGE:
		if active_round and not active_round.busy and not active_round.game.solved() and not tap:
			active_round._act(index)
		return
	if not playing or _won(): return
	if kind==K.BOX:
		if tap: _walk_to(point)
		else: _push(index)
	elif kind==K.ICE:
		_ice_input(point,index,tap)

func _walk_to(point: Vector2) -> void:
	feedback = _warehouse_tap(mill,point,_push)
	_refresh()

func _process(delta: float) -> void:
	super._process(delta)
	_walk_tick(delta)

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
		elif ranking: _close_rank()
		elif daily: _leave_daily()
		else: _title()
		return
	if not playing or _won(): return
	if kind==K.ICE: super._input(event)
	if kind==K.BOX:
		var key := [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT,KEY_A,KEY_W,KEY_S,KEY_D].find(event.keycode)
		if key>=0:
			get_viewport().set_input_as_handled()
			_push(key%4)

func _story_access(i: int) -> bool:
	return i < available if i <= K.QUIET else chapter >= UNLOCK_CHAPTERS[i]

func _progress(i: int) -> int:
	return rewards.data.classic if i in [K.MIRROR,K.TIDAL] else rewards.data.park

func _bond(i: int) -> int:
	return rewards.data.visits.points[HOSTS[i]-1]

func _unlocked(i: int) -> bool:
	return _story_access(i) or _progress(i)>=WINS[i] or _bond(i)>=6

func _difficulty_open(rank: int) -> bool:
	return kind not in BASIC or _story_access(kind) or rewards.data.park>=[0,2,6][rank] or _bond(kind)>=6

func _check_date() -> void:
	if not playing and not active_round and daily and daily.day!=_today():
		if ranking: _close_rank()
		daily_note = ""
		_daily_menu()

func _daily_menu(second := false) -> void:
	Victory.clear(self)
	if not daily:
		history_view = false
		old_kind = kind
		old_level = level
	if second:
		daily.second = true
	else:
		daily = Daily.new(_today())
	history_page = 0
	level = daily.level()
	_choose_kind(daily.kind())

func _leave_daily() -> void:
	if direct_daily:
		_title()
		return
	daily = null
	daily_note = ""
	level = old_level
	_choose_kind(old_kind)

func _tab(index: int) -> void:
	page = index
	_choose_kind(PAGES[index][0])

func _assets() -> Art:
	match kind:
		K.PHOTO: return art if daily or level>0 or _story_access(kind) else null
		K.RAIN: return rain_art
		K.POINTS,K.RAIL,K.HIDE,K.QUIET: return winter_art
		K.CLASSIC,K.MIRROR,K.TIDAL: return tide_art
		K.BRIDGE,K.OIL,K.FERRY: return river_art
		K.FLASH,K.CAST,K.COMPARE: return theatre_art
	return null

func _launch_round() -> void:
	_fit_board()
	if pad_enabled and _uses_pad(): _fit_pad()
	var detail := Vector2i.ZERO
	var cache := _assets()
	if kind==K.SHADOW:
		active_round = preload("res://game/arcade/ship_shadow.gd").new()
		cache = Art.new("windmill",[])
	elif kind < K.SHADOW:
		active_round = Rounds.RiverRound.new()
		active_round.standalone = true
		detail.x = [Warehouse.Stage.BRIDGE,Warehouse.Stage.OIL,Warehouse.Stage.FERRY][kind-K.BRIDGE]
	elif kind <= K.COMPARE:
		active_round = Rounds.TheatreRound.new()
		active_round.standalone = true
		const Stages := Generator.Save.Workshop.Stage
		detail.x = [Stages.FLASH,Stages.CAST,Stages.COMPARE][kind-K.FLASH]
		if kind==K.CAST: detail.y = 7
	elif kind <= K.TIDAL:
		active_round = Tide.new()
		active_round.art = tide_art
		if daily:
			active_round.daily_colors = range(6)
			daily.shuffle(active_round.daily_colors,daily.rng())
		active_round.mode = kind-K.CLASSIC
		active_round.level = level
	else:
		active_round = Rounds.WaterRound.new()
		detail.x = [Rounds.WaterRound.Lock.SPRINGS,Rounds.WaterRound.Lock.PRINTS,Rounds.WaterRound.Lock.CHANNEL][kind-K.SPRINGS]
		cache = Art.new("tide",[])
	if not active_round is Tide:
		active_round.rank = level
		var key := Vector2i(kind,level)
		var question: Array = active_round.generate(detail.x)
		# Small pools (especially the ferry) otherwise often repeat immediately.
		for attempt in 24:
			if question!=previous_questions.get(key,[]): break
			question = active_round.generate(detail.x)
		previous_questions[key] = question.duplicate(true)
	buttons.hide()
	if active_round is Tide: active_round.round_started.connect(_round_started)
	active_round.round_won.connect(_award)
	active_round.finished.connect(_close_round,CONNECT_ONE_SHOT)
	add_child(active_round)
	if not active_round is Tide: active_round.begin(detail,cache)

func _close_round() -> void:
	Victory.clear(self)
	active_round.queue_free()
	active_round = null
	_fit_collection()
	buttons.show()
	if daily: _daily_menu()
	else: _refresh()

func _gallery() -> void:
	Victory.clear(self)
	if winter:
		winter.hide()
		winter.queue_free()
		winter = null
		buttons.show()
	_clear_rig()
	playing = false
	_fit_collection()
	preview = false
	if daily: _daily_menu()
	else: _refresh()

func _choose_kind(i: int) -> void:
	kind = i
	if not daily and not _difficulty_open(level): level = 0
	var cache := _assets()
	if (daily or _unlocked(kind)) and cache: cache.start(self)
	_refresh()

func _difficulty(i: int) -> void:
	if not _difficulty_open(i): return
	level = i
	_choose_kind(kind)

func _begin_play() -> void:
	if not playing: _fit_board()
	if pad_enabled and _uses_pad(): _fit_pad()
	playing = true


func _new_round() -> void:
	if (not daily and (not _unlocked(kind) or not _difficulty_open(level))) or active_round: return
	if daily:
		if daily.day!=_today():
			playing = false
			_fit_collection()
			daily_note = ""
			_daily_menu()
			return
		daily_note = ""
		daily.scored = false
		if not daily.second: daily.assisted = false
		press_help = 0
	var cache := _assets()
	if cache and not cache.textures.has_all(cache.names):
		cache.start(self)
		_refresh()
		return
	if kind not in [K.CLASSIC,K.TIDAL,K.MIRROR,K.RAIN,K.POINTS,K.RAIL,K.HIDE,K.QUIET]:
		_round_started()
	if kind >= K.BRIDGE:
		_launch_round()
		return
	if kind>=K.POINTS:
		_begin_play()
		buttons.hide()
		winter = Winter.new()
		add_child(winter)
		winter.round_started.connect(_round_started)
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
	if daily:
		daily.prepare(self)
		_restart()
		return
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
	walk_path.clear()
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
	walk_path.clear()
	if i==1:
		Stats.restarts += 1
		_restart()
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
	walk_path.clear()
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

func _category(caption: String, index: int) -> void:
	var selected := page == index
	var area := Rect2(250 if index else 36,108,204,70) if vertical_menu else Rect2(430 if index else 265,24,157,64)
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
		segment.disabled = not _difficulty_open(i)
		if segment.disabled:
			segment.text = "%d 胜开"%[0,2,6][i]
			segment.add_theme_font_size_override("font_size",22)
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
	if playing and kind in [K.BOX,K.ICE] and _won():
		pad.reset_input()
		pad.hide()
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	queue_redraw()
	if not playing:
		if not ranking and _uses_pad():
			_button("滑动：开" if pad_enabled else "滑动：关",Rect2(info_offset+Vector2(1084,124),Vector2(154,57)),_pad_toggle)
		if daily:
			_daily_controls()
			return
		_button("木头日历",Rect2(470,108,214,70) if vertical_menu else Rect2(598,24,181,65),_calendar)
		_button("每日委托",Rect2(266 if vertical_menu else 797,24,180,65),_daily_menu,true)
		var start_area := Rect2(info_offset+Vector2(868,408),Vector2(364,70))
		_button("返回主菜单",Rect2(460 if vertical_menu else 991,28,224,62),_title)
		_category("第 1–4 关",0)
		_category("第 5–8 关",1)
		for slot in PAGES[page].size():
			var i: int = PAGES[page][slot]
			var text: String = NAMES[i]
			if not _unlocked(i): text += "\n%s %d/%d"%["经典" if i in [K.MIRROR,K.TIDAL] else "胜场",_progress(i),WINS[i]]
			var area := Rect2(35+(slot%3)*188,114+(slot/3)*98,180,86)
			if vertical_menu: area = Rect2(35+(slot%3)*222,208+(slot/3)*122,206,106)
			_choice(text,area,_choose_kind.bind(i),i==kind)
			var tab := buttons.get_child(-1) as Button
			if not _unlocked(i):
				tab.add_theme_font_size_override("font_size",21 if vertical_menu else 18)
			else:
				if vertical_menu: tab.add_theme_font_size_override("font_size",27)
				_illustrate(tab,i)
		if _unlocked(kind):
			_difficulty_picker()
			var cache := _assets()
			var label := "开始游戏"
			if cache and not cache.textures.has_all(cache.names):
				label = "加载中" if cache.pending else "重新加载"
			_button(label,start_area,_new_round,true).disabled = cache != null and cache.pending > 0
		return
	if kind>=K.RAIN: return
	_button("回委托页" if daily else "回乐园",Rect2(1094,30,142,58),_gallery)
	if _won():
		_award()
		var next := daily!=null and daily.weekday==6 and not daily.second
		_row(["下一项" if next else ("再试一次" if daily else "再来一题")],_again,360,0)
		_button("回委托页" if daily else "换个玩法",Rect2(868,440,364,60),_gallery)
		return
	if not daily: _button("换题",Rect2(868,30,142,58),_new_round)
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
	if daily and daily.weekday==6:
		if daily.second:
			_daily_menu()
			return
		playing = false
		_daily_menu(true)
	_new_round()

func _photo_board() -> void:
	var picture: Texture2D = art.textures.old if _assets() else preload("res://assets/ui/title.webp")
	var extent := Vector2(picture.get_size())
	var ratio := minf(extent.x/PHOTO_RECT.size.x,extent.y/PHOTO_RECT.size.y)
	var crop := (extent-PHOTO_RECT.size*ratio)/2
	if preview or _won():
		draw_texture_rect_region(picture,PHOTO_RECT,Rect2(crop,PHOTO_RECT.size*ratio))
		return
	for i in mill.state.size():
		var src := _tile_rect(mill.state[i])
		draw_texture_rect_region(picture,_tile_rect(i).grow(-1),Rect2(crop+(src.position-PHOTO_RECT.position)*ratio,src.size*ratio))
	if mill.selected>=0: draw_rect(_tile_rect(mill.selected).grow(-3),GOLD,false,6)

func _draw() -> void:
	var backdrop := preload("res://assets/ui/title.webp")
	var extent := size
	if vertical_menu: extent.x = extent.y*backdrop.get_width()/backdrop.get_height()
	draw_texture_rect(backdrop,Rect2((size-extent)/2,extent),false)
	draw_rect(Rect2(Vector2.ZERO,size),Color("#261917bb"))
	if active_round is Calendar: return
	if not playing:
		draw_set_transform(buttons.position,0,buttons.scale)
		if daily:
			_draw_daily()
			return
		_label("小游戏乐园",Vector2(22,76),230,40,PAPER)
		draw_set_transform(buttons.position+info_offset*buttons.scale,0,buttons.scale)
		_panel(Rect2(608,114,650,382),PAPER)
		if _unlocked(kind):
			_text(NAMES[kind],646,174,425 if _uses_pad() else 520,34)
			_text(RULES[kind],646,225,548,23)
			if kind in [K.CLASSIC,K.MIRROR,K.TIDAL]:
				_label("三消 · "+LEVELS[level],Vector2(622,355),235,23,TEAL)
			elif kind>=K.BRIDGE:
				_label(Rounds.DETAILS[kind-K.BRIDGE][level],Vector2(622,355),235,22,TEAL)
				_label("每局随机出题",Vector2(622,451),235,22,TEAL)
			else:
				var detail: String = [["双箱 · 至少 6 推","三箱 · 至少 13 推","四箱 · 至少 21 推"],["12 块","20 块","30 块"],["只需交换","两片反向","四片反向"],["最少 3 步","最少 6 步","最少 10 步"],["2 至 4 次","5 至 7 次","8 至 10 次"],["三层 · 至少 5 步","四层 · 至少 11 步","五层 · 至少 22 步"],["撑雨篷","控回流","两轮连闯"],["转乱 3 块","转乱 6 块","转乱 9 块"],["最少 4 步","最少 8 步","最少 11 步"],["最少 2 步","最少 3 步","最少 5 步"],["最少 3 至 4 跳","最少 5 至 7 跳","至少 8 跳"]][kind][level]
				_label(detail,Vector2(622,355),235,23,TEAL)
				_label("随机初始斗向" if kind==K.RAIN else "每局随机出题",Vector2(622,451),235,22,TEAL)
		else:
			_text(NAMES[kind],646,176,540,34)
			_text("任选一种方式解锁",646,231,540,26,TEAL)
			var mode := "经典三消" if kind in [K.MIRROR,K.TIDAL] else "乐园累计"
			_text("冒险到达 "+Generator.Save.chapter_code(UNLOCK_CHAPTERS[kind]),646,300,540,28)
			_text("%s获胜　%d / %d 场"%[mode,_progress(kind),WINS[kind]],646,367,540,28)
			_text("%s的好感　%d / 6"%[Store.Friends.PEOPLE[HOSTS[kind]][0],_bond(kind)],646,434,540,28)
		draw_set_transform(buttons.position,0,buttons.scale)
		_label(rewards.error if rewards.error else ("今日首胜邮包已送到旅行手账" if rewards.data.wins>=_today() else "今日首胜可得蓝色邮包"),Vector2(110,1140) if vertical_menu else Vector2(65,535),500,23 if vertical_menu else 21,PAPER)
		return
	if kind>=K.RAIN: return
	_panel(Rect2(22,16,810,516),Color("#193b45f5"))
	_panel(Rect2(844,16,416,516),PAPER)
	match kind:
		K.BOX: _warehouse_board(mill,_walk_offset())
		K.PHOTO: _photo_board()
		K.SIGN: _sign()
		K.ICE:
			_pond()
			_ice_preview(pad)
		K.PRESS: _press()
		K.HANOI: _draw_tower()
	if _won():
		_label("最少推数通关！" if kind==K.BOX and pushes==minimum_pushes else "挑战完成！",Vector2(850,194),395,36,TEAL)
		if daily and daily_note: _label(daily_note,Vector2(850,125),395,18,TEAL)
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
	if trial or level!=2: _round_started()
	_clear_rig()
	var choices := [0,1,2,3,5,6,7] if trial else [0,1,3,4,5,6]
	choices.erase(last_setting)
	last_setting = [0,1,2,3,5,6,7][daily.rng().randi_range(0,6)] if daily else choices.pick_random()
	rig = Rig.new()
	add_child(rig)
	rig.arcade_next = "交委托" if daily else "继续控回流" if trial and level==2 else "再来一题"
	if level!=2 or not trial: rig.round_won.connect(_award)
	rig.setup(RainStage.TEST if trial else RainStage.FLOWERS,last_setting,rain_art.textures)
	rig.leave.connect(_water_exit)
	rig._button("回乐园",Rect2(1082,5,164,54),_gallery)
	_refresh()

func _water_exit(_at: int,_data: int) -> void:
	if daily: _gallery()
	elif level==2 and rig.trial and rig._done():
		_water_round(false)
	else:
		_water_round(rig.trial if not rig._done() else level!=1)

func _daily_history(delta: int) -> void:
	history_page += delta
	_refresh()

func _history_toggle() -> void:
	history_view = not history_view
	history_page = 0
	_refresh()

func _claim_week() -> void:
	if daily.day!=_today():
		_check_date()
		return
	if rewards.claim_week(daily.day):
		daily_note = "本周奖励已收入手账！"
	elif rewards.error: daily_note = rewards.error
	_refresh()

func _weekly(y: int) -> void:
	var v := rewards.board(daily.day)
	var id: int = v.host
	var who: String = Store.Friends.PEOPLE[id][0]
	var title := "本周约定  ·  "+(who if id else "初来小镇")
	_label(title,Vector2(45,151+y),504,28,TEAL)
	_label("「"+Store.Visits.INVITES[id]+"」",Vector2(44,190+y),504,20,TEAL)
	var rows := ["完成一次每日委托","在小游戏乐园赢一局","漫游 · "+Store.Visits.PLACES[id]+"找"+who+"聊天","和对方合影，或换件装扮"]
	if not id: rows = ["完成一次每日委托","在旅行手账拆一个邮包","在旅行手账读一封来信"]
	for i in rows.size():
		var done: bool = (v.tasks & (1<<i))!=0
		_text(("已完成　" if done else "待完成　")+rows[i],54,230+y+36*i,493,21,TEAL if done else INK)
	var prize := "30 星屑"+("  ·  好感 +2" if id else "")
	_label("周一更新　"+prize,Vector2(48,389+y),500,22,TEAL)

func _daily_controls() -> void:
	if ranking:
		_rank_controls()
		return
	if Store.Platform.current.has_rank():
		_button("好友排行",Rect2(55 if vertical_menu else 470,140 if vertical_menu else 25,186,63),_open_rank)
	_button("木头日历",Rect2(470,138,200,63) if vertical_menu else Rect2(780,25,196,63),_calendar)
	_button("返回主菜单" if direct_daily else "回乐园",Rect2(472 if vertical_menu else 1000,25,202,63),_leave_daily)
	var pos := Vector2(120,574) if vertical_menu else Vector2(55,416)
	if history_view:
		_button("上一页",Rect2(pos,Vector2(150,58)),_daily_history.bind(-1)).disabled = history_page==0
		_button("下一页",Rect2(pos+Vector2(310,0),Vector2(150,58)),_daily_history.bind(1)).disabled = (history_page+1)*5>=rewards.data.scores.size()
		_button("本周约定",Rect2(pos+Vector2(155,0),Vector2(150,58)),_history_toggle,true)
	else:
		var v := rewards.board(daily.day)
		_button("历史成绩",Rect2(pos,Vector2(196,58)),_history_toggle)
		_button("本周已领" if v.paid else "领取本周奖励",Rect2(pos+Vector2(212,0),Vector2(248,58)),_claim_week,true).disabled = v.paid or v.tasks!=15
	var cache := _assets()
	var ready := not cache or cache.textures.has_all(cache.names)
	var caption := "接受委托" if ready else ("加载中" if cache.pending else "重新加载")
	_button(caption,Rect2(info_offset+Vector2(891,413),Vector2(330,62)),_new_round,true).disabled = not ready and cache.pending>0

	if _score_shareable():
		_button("分享今日成绩",Rect2(info_offset+Vector2(634,413),Vector2(236,62)),_share_daily)

func _score_shareable() -> bool:
	return Store.Platform.current.can_share() and not rewards.data.scores.is_empty() and rewards.data.scores[0][0]==daily.day

func _share_daily() -> void:
	if daily.day!=_today():
		_check_date()
		return
	if not _score_shareable(): return
	var score: String = Daily.score_line(rewards.data.scores[0])
	if not Store.Platform.current.share_card("羊羊的每日委托 · "+Daily.date_label(daily.day)+" · "+score):
		daily_note = "暂时无法分享，请稍后重试"
		_refresh()

func _draw_daily() -> void:
	if ranking:
		_draw_rank()
		return
	var i := daily.weekday
	_label("伙伴委托" if direct_daily else "每日委托",Vector2(36,74),228,40,PAPER)
	_label(Daily.date_label(daily.day),Vector2(265,74),170,30,GOLD)
	var y := 158 if vertical_menu else 0
	if vertical_menu: draw_set_transform(buttons.position+Vector2(63,0)*buttons.scale,0,buttons.scale)
	_panel(Rect2(-28 if vertical_menu else 32,114+y,650 if vertical_menu else 530,382),PAPER)
	if not history_view:
		_weekly(y)
	else:
		_label("历史成绩  ·  第 %d 页"%[history_page+1],Vector2(38,158+y),518,23,TEAL)
		if not rewards.data.scores:
			_label("第一封委托还在等你",Vector2(38,285+y),518,25)
		for j in 5:
			var index := history_page*5+j
			if index>=rewards.data.scores.size(): break
			var row: Array = rewards.data.scores[index]
			_label("%s  %s  %s"%[Daily.date_label(row[0]),Daily.FRIENDS[(row[0]+3)%7],Daily.score_line(row)],Vector2(34,207+y+j*43),524,22)
	draw_set_transform(buttons.position+info_offset*buttons.scale,0,buttons.scale)
	_panel(Rect2(608,114,650,382),PAPER)
	var title: String = "路牌与汉诺塔" if i==6 else NAMES[kind]
	_text(Daily.FRIENDS[i]+"  ·  "+title,638,165,438 if _uses_pad() else 594,28 if _uses_pad() else 30,TEAL)
	_text(Daily.LETTERS[i],638,211,588,23)
	var unit: String = {K.BOX:"推动木箱",K.PHOTO:"交换拼片",K.MIRROR:"交换窗片",K.RAIN:"手动拨斗"}.get(kind,"移动")
	_text("按"+unit+"次数计分，使用提示单列辅助成绩。",638,265,590,22)
	var season := Store.Visits.winter(daily.day)
	var bonus := "每日完成送蓝包，每周满五天再送金盒。"
	if season>=0:
		bonus = "初雪节 · 今日完成另送初雪背包和来信" if rewards.data.visits.winter<season else "初雪节 · 礼物已送达旅行手账"
	_text(bonus,638,308,585,23,TEAL)
	var line := "每日零点换题，可反复挑战。"
	if rewards.data.scores and rewards.data.scores[0][0]==daily.day:
		line = ("本周 %d 天  ·  "%rewards.week_count(daily.day) if _score_shareable() else "今天已完成  ·  ")+Daily.score_line(rewards.data.scores[0])
	_text(daily_note if daily_note else line,638,365,590,23)
	if not _score_shareable(): _label("本周已完成 %d 天"%rewards.week_count(daily.day),Vector2(619,454),260,22,TEAL)

var ranking := false
var rank_week := false
var rank_failed := false

func _rank_area() -> Rect2:
	return Rect2(40,206,640,764) if vertical_menu else Rect2(90,119,1100,304)

func _open_rank() -> void:
	ranking = true
	rank_week = false
	RenderingServer.frame_post_draw.connect(_paint_rank)
	tree_exiting.connect(_stop_rank)
	_rank_action("load")
	_refresh()

func _stop_rank() -> void:
	ranking = false
	RenderingServer.frame_post_draw.disconnect(_paint_rank)
	tree_exiting.disconnect(_stop_rank)
	Store.Platform.current.rank_message({"type":"dailyRank","action":"close"})

func _close_rank() -> void:
	_stop_rank()
	_refresh()

func _paint_rank() -> void:
	if rank_failed or not is_visible_in_tree(): return
	var area := _rank_area()
	area.position = buttons.position + area.position*buttons.scale
	area.size *= buttons.scale
	if not Store.Platform.current.draw_rank(area,size):
		rank_failed = true
		queue_redraw()

func _rank_action(action: String, delta := 0) -> void:
	var msg := {"type":"dailyRank","action":action,"week":rank_week,"delta":delta}
	if action=="load":
		var records := []
		for row in rewards.data.scores:
			if row[0]>=daily.day-daily.weekday and row[0]<=daily.day and row[1]>=0:
				records.append([row[0],row[1]])
		msg.merge({"records":records,"day":daily.day,"version":Daily.VERSION,
			"width":int(_rank_area().size.x),"height":int(_rank_area().size.y)})
	rank_failed = not Store.Platform.current.rank_message(msg)
	queue_redraw()

func _rank_tab(week: bool) -> void:
	rank_week = week
	_rank_action("tab")
	_refresh()

func _rank_controls() -> void:
	var width := 720 if vertical_menu else 1280
	var y := 1010 if vertical_menu else 447
	_button("今日榜",Rect2(40,19,176,64),_rank_tab.bind(false),not rank_week)
	_button("本周榜",Rect2(232,19,176,64),_rank_tab.bind(true),rank_week)
	_button("回委托",Rect2(width-216,19,176,64),_close_rank)
	_button("上一页",Rect2(width/2-306,y,182,66),_rank_action.bind("page",-1))
	_button("刷新",Rect2(width/2-91,y,182,66),_rank_action.bind("load"))
	_button("下一页",Rect2(width/2+124,y,182,66),_rank_action.bind("page",1))

func _draw_rank() -> void:
	var rule := "每天 100 减最佳次数，最低 1 分，周一重新累计" if rank_week else "只计正式成绩，次数越少越好，同分并列"
	_label(rule,Vector2(35,153) if vertical_menu else Vector2(421,60),650 if vertical_menu else 630,23,PAPER)
	_panel(_rank_area(),PAPER)
	_label("好友榜暂不可用，请刷新" if rank_failed else "正在读取好友成绩…",_rank_area().get_center()+Vector2(-250,10),500,26,TEAL)

const Calendar := preload("res://game/arcade/calendar.gd")

func _calendar() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	active_round = Calendar.new()
	active_round.store = rewards
	active_round.finished.connect(_close_round,CONNECT_ONE_SHOT)
	buttons.add_child(active_round)
	queue_redraw()
	active_round.layout(vertical_menu)
