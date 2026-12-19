extends RefCounted

const G := preload("res://game/levels/first_snow/first_snow_state.gd")
const S := G.Stage
const DIR := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const RAILS := ["主轨","上支轨","下支轨"]
const FORKS := ["木桥边","矮墙边","松树旁","石阶旁"]
const EVIDENCE := [
	"车轮有缺口。红线压在雪面上，小爪印一路跟着车走。",
	"没有缺口。轮印里有一截红线，旁边是兔脚印。",
	"车轮有缺口。红线卡在缺口里，车后只有两道轮印。",
	"车轮有缺口。车辙旁是红色的漆屑，没有丝线。"]
const BOARDS := [S.FORKS,S.POINTS,S.MIRROR,S.QUIET]
var bell := preload("res://game/levels/garden/garden_sound.gd").sample(false,940.0)
var tiles := G.FLOOR
var start_rails := G.INITIAL_RAILS
var rails := start_rails.duplicate()
var repaired := false
var path := [G.START_PAD]
var undo_pad: Button
var inspected := []
var book

func _init(owner) -> void:
	book = owner

func _btn(title: String,area: Rect2,action: Callable,primary := false) -> void:
	book._button(title,area,action,primary,title.is_empty())

func controls() -> void:
	match book.stage:
		S.FORKS:
			for i in 4:
				_btn(FORKS[i],Rect2(105+360*(i%2),197+233*(i/2),224,62),inspect.bind(i),book.selected==i)
				_btn("",Rect2(50+360*(i%2),51+233*(i/2),325,146),inspect.bind(i))
			if book.selected>=0: _btn("沿这道车辙走",Rect2(819,350,426,65),follow,true)
			book._back("再看拓印",S.TRACKS)
		S.POINTS:
			for i in 12: _btn("",_rail_rect(i),rotate_tile.bind(i))
			_btn("试车",Rect2(819,269,426,67),test_rails,true)
			_btn("复原",Rect2(819,353,426,64),reset_rails)
			book._back("回调车场",S.DEPOT)
		S.MIRROR:
			for i in [0,2]:
				_btn("收起"+book.SIDES[i]+"孔的镜子",Rect2(58+194*i,394,286,76),mirror.bind(i))
			book._back("回前厅",S.HALL)
		S.QUIET:
			for i in 30: _btn("",_pad_rect(i),jump.bind(i))
			undo_pad = book._button("退一步",Rect2(818,358,206,68),undo)
			undo_pad.disabled = path.size() <= 1
			_btn("回起点",Rect2(1035,358,206,68),restart)
			book._back("回戏台模型",S.HIDE)

func feedback(text: String) -> void:
	book.message = text
	book._play(book.LATCH)
	book.queue_redraw()

func inspect(i: int) -> void:
	book.selected = i
	if i not in inspected: inspected.append(i)
	book.message = ""
	book._play(book.CLICK)
	book._refresh()

func follow() -> void:
	if inspected.size()<2: feedback("只有一道轮印，还没法比对。")
	elif book.selected==2: book._enter(S.SORT)
	else: feedback(["车走了，小爪印还在往前。","这道轮纹是完整的。","","红漆一碰就碎了。"][book.selected])

func _rail_rect(i: int) -> Rect2:
	return Rect2(118+132*(i%4),78+132*(i/4),128,128)

func rotate_tile(i: int) -> void:
	rails[i] = G.turn(rails[i])
	book.message = ""
	book._play(book.CLICK)
	book.queue_redraw()

func test_rails() -> void:
	var live := G.connected(rails)
	if G.exits_open(rails,live)<3: feedback("还有轨道接不到车台。")
	elif live.size()<12: feedback("还有一段轨道不通。")
	else:
		repaired = true
		book._play(book.GATE)
		book._enter(S.RAIL)

func reset_rails() -> void:
	rails = start_rails.duplicate()
	book.message = ""
	book.queue_redraw()

func mirror(i: int) -> void:
	if i==2:
		feedback("这里是空的。红穗还在晃呢。")
		return
	book.reflection = false
	book._play(book.SLIDE)
	book.view = 0
	book._enter(S.PEEK)
	book.message = "镜子一收，左孔只剩一棵松树。"

func _pad_rect(i: int) -> Rect2:
	return Rect2(95+i%6*101,31+i/6*98,96,92)

func jump(i: int) -> void:
	if not G.can_jump(path.back(),i,tiles):
		feedback("木板只能沿直线弹出指定格数。")
	elif not tiles[i]:
		book.message = "叮！铃响了，羊羊缩回了爪子。"
		book._play(bell)
		book.queue_redraw()
	elif i==G.GOAL_PAD:
		book._play(book.CLICK)
		book._enter(S.FINALE)
	else:
		path.append(i)
		if is_instance_valid(undo_pad): undo_pad.disabled = false
		book._play(book.CLICK)
		book.message = ""
		book.queue_redraw()

func undo() -> void:
	if path.size()>1: path.pop_back()
	if is_instance_valid(undo_pad): undo_pad.disabled = path.size() <= 1
	book.message = ""
	book.queue_redraw()

func restart() -> void:
	path.resize(1)
	undo()

func draw() -> void:
	book._pic("snow_tracks" if book.stage==S.FORKS else "snow_yard_board",Rect2(17,0,762,548))
	book._panel(Rect2(798,5,466,539),book.PAPER)
	var title := ""
	var lines := []
	match book.stage:
		S.FORKS:
			title = "雪里的岔路"
			lines = ["下轨分成了四道。小鼠去了哪儿？","点两处以上的车辙，比一比。"]
			if book.selected>=0:
				var note: String = EVIDENCE[book.selected]
				lines.append("")
				lines.append(note.get_slice("。",0)+"。")
				lines.append(note.get_slice("。",1)+"。")
			_draw_forks()
		S.POINTS:
			title = "脱开的道岔"
			var live := G.connected(rails)
			lines = ["接车台要能开到右边三条轨道。","点木板转动轨道，金色表示已接通。","", "接通 %d / 3　　轨道 %d / 12" % [G.exits_open(rails,live),live.size()]]
			_draw_rails(live)
		S.MIRROR:
			title = "两条红围巾？"
			lines = ["羊羊「小鼠，你到底有几条围巾？」","小鼠「就一条啊。月亮也只有一个。」","","台上的月牙开口朝右。","哪一个孔里藏了镜子？"]
			for i in [0,2]:
				book.draw_circle(Vector2(201+194*i,219),147,book.INK)
				book._red_view(Rect2(65+194*i,83,272,272),i==0)
				book._pic("peephole",Rect2(24+194*i,42,354,354))
		S.QUIET:
			title = "别惊动铃铛"
			lines = ["小鼠「我闭眼也听得见哦！」","弹板上有几个点，就得跳几格。","从羊羊所在的绿色弹板出发。","只能横着或竖着跳，点落脚处。","能跳过铃铛，不能落在上面。","","到松果屋去　·　这次跳 %d 格"%tiles[path.back()]]
			_draw_floor()
	book._label(title,Vector2(813,56),210,26,book.TEAL)
	for i in lines.size(): book._label(lines[i],Vector2(810,109+32*i),440,22,book.INK)
	if book.message:
		var y := 236 if book.stage==S.POINTS else 329 if book.stage==S.QUIET else 306
		book._panel(Rect2(811,y-28,440,46),book.TEAL)
		book._label(book.message,Vector2(815,y+3),432,21,book.PAPER)

func _draw_forks() -> void:
	for i in 4:
		var x := 52+360*(i%2)
		var y := 48+233*(i/2)
		book._panel(Rect2(x,y,326,147),Color("#fff9ecdc"),12)
		book._pic("wheel_track",Rect2(x+5,y+13,314,106))
		if i!=1: book._panel(Rect2(x+162,y+48,20,36),book.PAPER,3)
		if i==0: book._pic("mouse_print",Rect2(x+220,y-15,109,164))
		if i==1: book._pic("rabbit_print",Rect2(x+195,y+55,69,92))
		if i==3:
			for k in 5: book.draw_circle(Vector2(x+110+k*20,y+110-9*(k%2)),4,Color("#b34531"))
		else: book._pic("red_thread",Rect2(x+110,y+(82 if i==0 else 42),119,53))

func _draw_rails(live: Array) -> void:
	book._label("接车台",Vector2(23,241),93,21)
	book.draw_line(Vector2(44,274),Vector2(118,274),book.TEAL,10)
	for i in 12:
		var tile := _rail_rect(i)
		var center := tile.get_center()
		var lit := i in live
		book._panel(tile,Color("#34605b") if lit else Color("#815637"),9)
		for d in 4:
			if not (rails[i] & (1<<d)): continue
			var end: Vector2 = center+DIR[d]*66
			book.draw_line(center,end,book.INK,22)
			book.draw_line(center,end,book.GOLD if lit else book.PAPER,12)
		book.draw_circle(center,12,book.GOLD if lit else book.PAPER)
		book.draw_circle(center,5,book.INK)
		if i in G.EXITS:
			book.draw_line(center+Vector2(65,0),center+Vector2(119,0),book.TEAL,9)
			book._label(RAILS[i/4],Vector2(649,center.y-20),111,21)

func _draw_floor() -> void:
	for i in 30:
		var tile := _pad_rect(i)
		var center := tile.get_center()
		book._panel(tile,book.TEAL if i==path.back() else Color("#be955e") if i in path else book.PAPER,9)
		if i==G.GOAL_PAD: book._pic("cone",tile)
		elif not tiles[i]: book._pic("bell",tile)
		else:
			if i==path.back(): book._pic("yangyang_hide",Rect2(center.x-45,center.y-46,90,68))
			for j in tiles[i]:
				book.draw_circle(center+Vector2((j-(tiles[i]-1)*0.5)*23,24 if i==path.back() else 0),8,book.GOLD if i==path.back() else book.INK)
