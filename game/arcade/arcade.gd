extends "res://game/levels/snow/snow.gd"

const Generator := preload("res://game/arcade/arcade_puzzles.gd")
const K := Generator.Kind
# Each demo is a standalone 1280x548 Control that emits finished to return.
const Tide := preload("res://game/levels/tide/tide_demo.gd")
const DEMOS := [{
	"title":"潮汐窗 · 三消", "icon":"sun",
	"description":"交换相邻窗片，让三枚相同图案连成一线。按顺序点亮潮标，连消也要算进去。",
	"scene":Tide
},{
	"title":"镜像窗 · 三消", "icon":"diamond",
	"description":"中线两侧同步交换。选一枚窗片，看对面的金框。试着用一次拨动，让另一侧的图案也连起来。",
	"scene":Tide, "mode":Tide.Mode.MIRROR
},{
	"title":"涨落潮 · 三消", "icon":"moon",
	"description":"涨潮时窗片上浮，退潮时向下落。每消一波就换向，连消也会换向。留意下一波的箭头。",
	"scene":Tide, "mode":Tide.Mode.TIDAL
}]
const MenuView := preload("res://game/ui/touch_controls.gd")
const MENU_HEIGHT := 1170.0
var vertical_menu := false
var menu_window := Vector2i.ZERO
var info_offset := Vector2.ZERO
var testing := false
var demo_index := 0
var demo: Control
var tide_art := Art.new("tide",Tide.TILES+["tower","brass"])
const NAMES := ["仓库推箱子","三猫合照","木纹路牌","冰面雪橇","旧压印机","汉诺塔","铜斗分水","工坊道岔","景车调度","戏台捉迷藏","无声弹板"]
const UNLOCK_CHAPTERS := [2,5,9,10,12,21,27,30,30,32,32]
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
	"按脚下的点数横跳或竖跳，避开铃铛，跳到松果屋。"]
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
	get_window().size_changed.connect(_resize_menu,CONNECT_DEFERRED)
	add_child(sound)
	add_child(buttons)
	_fit_collection()
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(journal)
	journal.hide()
	preload("res://game/ui/page_motion.gd").reveal(self)
	available = Generator.unlocked()
	testing = available==0
	art = Art.new("windmill",["old"])
	art.updated.connect(_refresh)
	rain_art.updated.connect(_refresh)
	winter_art.updated.connect(_refresh)
	tide_art.updated.connect(_tide_updated)
	if testing: tide_art.start(self)
	_refresh()

func _tide_updated() -> void:
	if not tide_art.pending and testing and not demo:
		_refresh()

func _resize_menu() -> void:
	if not is_inside_tree() or playing or demo or menu_window == get_window().size: return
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
	if demo: return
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

func _tab(show_tests: bool) -> void:
	testing = show_tests
	if testing: tide_art.start(self)
	preload("res://game/ui/page_motion.gd").reveal(buttons,0.65)
	_refresh()

func _select_demo(i: int) -> void:
	demo_index = i
	_refresh()

func _launch_demo() -> void:
	var entry: Dictionary = DEMOS[demo_index]
	if entry.scene == Tide and tide_art.textures.size() < tide_art.names.size():
		tide_art.start(self)
		_refresh()
		return
	_fit_board()
	demo = entry.scene.new()
	if entry.scene == Tide: demo.set("art",tide_art)
	if entry.has("mode"): demo.set("mode",entry.mode)
	buttons.hide()
	demo.connect("finished",_close_demo,CONNECT_ONE_SHOT)
	add_child(demo)

func _close_demo() -> void:
	demo.queue_free()
	demo = null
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
	if kind==K.PHOTO and art.textures.is_empty(): art.start(self)
	if kind==K.RAIN: rain_art.start(self)
	if kind>=K.POINTS: winter_art.start(self)
	_refresh()

func _difficulty(i: int) -> void:
	level = i
	_refresh()

func _begin_play() -> void:
	if not playing: _fit_board()
	playing = true


func _new_round() -> void:
	if kind>=available: return
	if kind>=K.POINTS:
		if winter_art.textures.size()!=winter_art.names.size():
			winter_art.start(self)
			_refresh()
			return
		_begin_play()
		buttons.hide()
		winter = Winter.new()
		add_child(winter)
		winter.closed.connect(_gallery)
		winter.setup(winter_art,kind-K.POINTS,level)
		queue_redraw()
		return
	if kind==K.PHOTO and art.textures.is_empty():
		art.start(self)
		_refresh()
		return
	if kind==K.RAIN:
		if rain_art.textures.size()!=rain_art.names.size():
			rain_art.start(self)
			_refresh()
			return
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

func _category(caption: String, x: int, trials: bool) -> void:
	var selected := testing == trials
	var area := Rect2(372 if trials else 36,108,312,70) if vertical_menu else Rect2(x,24,210,64)
	_button(caption,area,_tab.bind(trials))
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


func _demo_icon(button: Button, entry: Dictionary) -> void:
	var key: String = entry.get("icon","")
	if not tide_art.textures.has(key): return
	var tile := AtlasTexture.new()
	tile.atlas = tide_art.textures[key]
	tile.region = Tide.TILE_REGION
	var icon := TextureRect.new()
	icon.texture = tile
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2.ONE * (78 if vertical_menu else 62)
	icon.position = Vector2(32,(button.size.y-icon.size.y)/2)
	button.add_child(icon)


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
		_category("剧情小游戏",414,false)
		_category("新玩法试玩",635,true)
		if testing:
			for i in DEMOS.size():
				var area := Rect2(36,220+i*154,648,124) if vertical_menu else Rect2(54,116+i*108,510,88)
				_choice(DEMOS[i].title,area,_select_demo.bind(i),i==demo_index)
				if vertical_menu: buttons.get_child(-1).add_theme_font_size_override("font_size",30)
				_demo_icon(buttons.get_child(-1),DEMOS[i])
			var assets_ready: bool = DEMOS[demo_index].scene != Tide or tide_art.textures.size() == tide_art.names.size()
			var caption := "开始试玩" if assets_ready else ("加载中" if tide_art.pending else "点击重试")
			_button(caption,start_area,_launch_demo,true)
			buttons.get_child(-1).disabled = not assets_ready and tide_art.pending > 0
			return
		for i in NAMES.size():
			var code := Generator.Save.chapter_code(UNLOCK_CHAPTERS[i])
			var text: String = NAMES[i] if i<available else NAMES[i]+"\n"+code+" "+UNLOCK_HINTS[i]+"解锁"
			var area := Rect2(35+(i%3)*188,114+(i/3)*98,180,86)
			if vertical_menu: area = Rect2(35+(i%3)*222,208+(i/3)*122,206,106)
			_choice(text,area,_choose_kind.bind(i),i==kind and available>0)
			var tab := buttons.get_child(-1) as Button
			tab.disabled = i>=available
			if tab.disabled:
				tab.add_theme_font_size_override("font_size",21 if vertical_menu else 18)
			else:
				if vertical_menu: tab.add_theme_font_size_override("font_size",27)
				_illustrate(tab,i)
		if not available:
			_button("去试玩",start_area,_tab.bind(true),true)
		else:
			_difficulty_picker()
			var label := "开始游戏"
			if kind==K.PHOTO and art.textures.is_empty(): label = "加载中" if art.pending else "重新加载合照"
			if kind==K.RAIN and rain_art.textures.size()!=rain_art.names.size():
				label = "加载中" if rain_art.pending else "重新加载分水棚"
			if kind>=K.POINTS and winter_art.textures.size()!=winter_art.names.size():
				label = "加载中" if winter_art.pending else "重新加载戏台"
			_button(label,start_area,_new_round,true)
			if (kind==K.PHOTO and art.pending) or (kind==K.RAIN and rain_art.pending) or (kind>=K.POINTS and winter_art.pending): buttons.get_child(-1).disabled = true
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
		if testing:
			_text(DEMOS[demo_index].title,646,174,540,34)
			_text(DEMOS[demo_index].description,646,235,540,24)
			_text("无需解锁，试玩不影响剧情存档。",646,368,550,22,TEAL)
		elif available:
			_text(NAMES[kind],646,174,520,34)
			_text(RULES[kind],646,225,548,23)
			var detail: String = [["双箱 · 至少 6 推","三箱 · 至少 13 推","四箱 · 至少 21 推"],["12 块","20 块","30 块"],["只需交换","两片反向","四片反向"],["最少 3 步","最少 6 步","最少 10 步"],["2 至 4 次","5 至 7 次","8 至 10 次"],["三层 · 至少 5 步","四层 · 至少 11 步","五层 · 至少 22 步"],["撑雨篷","控回流","两轮连闯"],["转乱 3 块","转乱 6 块","转乱 9 块"],["最少 4 步","最少 8 步","最少 11 步"],["最少 2 步","最少 3 步","最少 5 步"],["最少 3 至 4 跳","最少 5 至 7 跳","至少 8 跳"]][kind][level]
			_label(detail,Vector2(622,355),235,23,TEAL)
			_label("随机初始斗向" if kind==K.RAIN else "每局随机出题",Vector2(622,451),235,22,TEAL)
		else:
			_text("从石板集市出发",650,200,555,34)
			_text("在 1-2 把信交给蓝窗里的小熊，\n就能解锁第一个小游戏。",650,266,525,25)
		draw_set_transform(buttons.position,0,buttons.scale)
		if not testing:
			_label("独立游玩，不影响剧情存档",Vector2(110,1140) if vertical_menu else Vector2(65,535),500,23 if vertical_menu else 21,PAPER)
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
	rig.setup(RainStage.TEST if trial else RainStage.FLOWERS,last_setting,rain_art.textures)
	rig.leave.connect(_water_exit)
	rig._button("回合集",Rect2(1082,5,164,54),_gallery)
	_refresh()

func _water_exit(_at: int,_data: int) -> void:
	if level==2 and rig.trial and rig._done():
		_water_round(false)
	else:
		_water_round(rig.trial if not rig._done() else level!=1)
