extends "res://game/core/story_book.gd"
signal ending_shown
signal next_level

var changes := 0
var cast_target := [0,1,2,3]

func _change_mask() -> int:
	return changes if changes else (31 if stage==S.FLASH else 127)

const W := preload("res://game/levels/workshop/workshop_state.gd")
const S := W.Stage
const Walk := preload("res://game/levels/workshop/workshop_walk.gd")
const Photo := preload("res://game/levels/workshop/workshop_photo.gd")
const CLUES := ["戏台两端都是三角槽。猫和鸟的底座是三角形。","钟摆带动一排铜铃。猫先敲响，兔随后才到。","镜中，兔和鱼从左到右紧挨着，共用一块短底板。"]
const ROOMS := {S.CAMERA:0,S.BLADE:0,S.AXLE:0,S.RING:0,S.CLUES:1,S.STRING:1,S.KEY:1,S.ROLL:2,S.PROJECT:2,S.MOUSE:2,S.RIDE:2,S.PLATES:0,S.INSERT:0,S.LATCH:0,S.WELCOME:0}
const SPAWN := {S.CAMERA:251,S.BLADE:1040,S.AXLE:775,S.RING:900,S.CLUES:330,S.STRING:730,S.KEY:730,S.ROLL:310,S.PROJECT:800,S.MOUSE:560,S.RIDE:945,S.PLATES:958,S.INSERT:255,S.LATCH:640,S.WELCOME:410}
var standalone := false
var stage := 0
var bits := 0
var walk: Walk
var selected := -1
var feedback := ""
var evidence_button: Button
var notes := false
var large := false
var after := true
var closeup := -1
var outside := false
var last_hint := -1
var aligned := false
var paths := W.trace_paths()
const GUIDES := {
	S.CAMERA:"快门绳垂在前厅右侧的三脚架旁。",
	S.FLASH:"先看轮廓，再比较那些在原地转动的东西。",
	S.BLADE:"从风车往下看，留意戏台脚边。",
	S.AXLE:"检查前厅右侧的高架，看看轴头的形状。",
	S.CLUES:"前厅的钟和戏台、道具间的镜灯都值得检查。日志里可以翻看照片和线索。",
	S.CAST:"分清哪些线索来自镜子，哪些是直接看到或听到的。",
	S.STRING:"看看长桌抽屉上留下的孔。",
	S.ROLL:"排练照在白幕右侧的工作台上。",
	S.COMPARE:"放大后切换原图和变化图，留意物件移动的方向。",
	S.CRANK:"绳子只能拉动物件。比较原图和变化图，看哪些东西整体移动了。",
	S.TRACE:"把五处痕迹想成五个位置。先确定两端，再考虑哪两处必须相邻。",
	S.PROJECT:"查看白幕前的放映机。",
	S.MOUSE:"顺着光点检查墙脚的木板。",
	S.RIDE:"沿轨道走回白幕前。",
	S.PLATES:"戏台左边还有一块空踏板。",
	S.INSERT:"对比鼠偶的底座和戏台中央的小孔。",
	S.ALIGN:"先比较门框大小，再看把手的位置。",
	S.WELCOME:"回到戏台左边，和伙伴们一起踩下踏板。"}

func _init() -> void:
	level_name = "第四关"

func _resume(detail: Vector2i) -> void:
	evidence_button = journal._action("照片与线索", _open_evidence)
	journal.header.add_child(evidence_button)
	journal.header.move_child(evidence_button, journal.header.get_child_count()-2)
	_enter(detail.x,detail.y)


func _open_evidence() -> void:
	journal.toggle()
	_notes()


func _close_evidence() -> void:
	var return_to_journal := closeup < 0
	_notes()
	if return_to_journal: journal.toggle()


func _enter(at: int, data := 0, room := -1, x := -1) -> void:
	if walk:
		walk.pause_walk(true)
		walk.queue_free()
		walk = null
	stage = at
	bits = 0 if at==S.TRACE and data>=paths.size() else data
	feedback = ""
	closeup = -1
	last_hint = -1
	outside = stage==S.OUTSIDE and bits==1
	selected = -1
	notes = false
	large = false
	after = true
	aligned = false
	if stage in ROOMS:
		walk = Walk.new()
		walk.room = ROOMS[stage] if room<0 else room
		walk.spawn = SPAWN[stage] if x<0 else x
		add_child(walk)
		walk.setup(stage,art.textures,bits)
		walk.used.connect(_use)
		walk.journal_requested.connect(journal.toggle)
		walk.controls.activated.connect(journal.set_strip_visible.bind(true))
		if stage==S.CLUES and bits&7==7: walk.objective = "线索齐了。到道具间的长桌试演。"
		if stage==S.CAMERA: walk._say("羊羊按下第四个爪印，门在身后咔哒一声锁上了。")
		if stage==S.BLADE: walk._say("喝喝「谁多按了一回？我数出五个爪印了！」\n兮兮「你看最底下那个，比咱们的都小。」")
		if stage==S.RIDE: walk._say("羊羊从踢脚板后面捧出一只小木偶。\n喝喝「你看它的小爪子！带它一起坐车吧！」")
		if stage==S.PLATES: walk._say("布景车拐了个弯，四只猫笑成一团。墙外也传来一声轻笑。")
		if stage==S.WELCOME: walk._say("羊羊「小鼠，绳子松开也没事啦！你想坐哪儿？」\n喝喝「坐我旁边吧！拐弯的时候可得抓紧。」")
	_refresh()
	checkpoint.emit(Vector2i(stage,bits))

func _use(action: String) -> void:
	_play(LATCH)
	match action:
		"拉快门绳": _enter(S.FLASH)
		"拾起风车叶片": _enter(S.AXLE)
		"检查风车": _enter(S.RING)
		"拉木马环": _enter(S.WELCOME if stage==S.LATCH else S.CLUES,0,0,412)
		"穿过戏台": _enter(stage,bits,1,330)
		"回到前厅": _enter(stage,bits,0,638)
		"检查戏台两端","拨动钟摆","转动镜灯":
			var i := ["检查戏台两端","拨动钟摆","转动镜灯"].find(action)
			bits |= 1<<i
			walk.flags = bits
			walk._say(CLUES[i])
			if i>0:
				closeup = 2-i
				_notes()
			if bits&7==7: walk.objective = "线索齐了。到道具间的长桌试演。"
		"摆放纸偶": _enter(S.CAST,bits)
		"穿线拉开抽屉":
			closeup = 2
			_notes()
		"推开蓝门": _enter(S.ROLL)
		"翻看排练照": _enter(S.COMPARE)
		"查看放映机": _enter(S.MOUSE)
		"拨开踢脚板": _enter(S.RIDE)
		"搭布景车": _enter(S.PLATES)
		"踩下踏板": _enter(S.OUTSIDE if stage==S.PLATES else S.END)
		"插入鼠偶": _enter(S.ALIGN,16)

func _notes() -> void:
	if notes: closeup = -1
	notes = not notes
	walk.pause_walk(notes)
	_refresh()

func _fill_journal() -> void:
	journal.opening_story = "寄完信，羊羊在驿站隔壁遇到了三只猫。弹弹工坊的逃跑屋开门了，大家约好一起进去玩。"
	evidence_button.visible = walk != null
	if walk: walk.controls.reset_input()
	journal.tasks.clear()
	for i in W.chapter(stage)+1:
		var key: String = W.TITLES[i]
		var goal: String = walk.objective if walk else W.GOALS[stage]
		if stage==S.OUTSIDE and outside: goal = "怎么让拉绳的小老鼠也进来？"
		if stage==S.ALIGN and bits>=16: goal = "找出放映后多出来的影子。"
		journal.add_task(key,key,goal)
		if i==W.chapter(stage):
			journal.tasks[key].guide = "比较两张图的墙脚。" if stage==S.ALIGN and bits>=16 else GUIDES.get(stage,"")
		else:
			journal.complete_task(key,["四只猫按了四个爪印。快门一响，玻璃上多了一枚小小的爪印，风车也少了片叶子。叶片装回轴上，木马尾巴下露出一个拉环，幕布终于升起来了。","镜子里的左右和台上恰好相反。把钟声、底座和镜里的身影放在一起想，四只纸偶终于按彩排的顺序登台了。抽屉里还藏着一张描图片。","描图片上的小脚印一路追着奶酪。白幕亮起，光点停在墙脚。羊羊带着藏在那里的鼠偶坐上布景车，沿轨道回到前厅。"][i])

func _input(event: InputEvent) -> void:
	if loading or journal.overlay.visible: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if notes: _close_evidence()
		elif stage==S.CAST: _enter(S.CLUES,bits,1,735)
		else: return
		get_viewport().set_input_as_handled()

func _refresh() -> void:
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	_layout_journal(not notes and stage!=S.END,walk)
	queue_redraw()
	if notes:
		_button("返回日志" if closeup<0 else "收起特写",Rect2(874,395,315,58),_close_evidence,true)
		if not journal.replaying:
			_button("拉红绳离场",Rect2(874,464,315,56),_title)
		if closeup==2:
			for i in 2: _button("",Rect2(284+158*i,205,112,112),_thread.bind(i),false,true)
			if bits==3: _button("打结拉开",Rect2(875,300,310,60),_go.bind(0),true)
		elif closeup<0 and stage>S.FLASH:
			_photo(true,Rect2(50,28,750,500),false)
		elif closeup<0:
			_photo(false,Rect2(50,28,750,500),false)
		return
	if walk: return
	if stage==S.END:
		ending_shown.emit()
		_ending_controls("第四关 cleared",next_level.emit,"小老鼠「明年换我躲，你们找！」","小老鼠")
		return
	if stage in [S.FLASH,S.COMPARE,S.TRACE,S.CRANK]:
		_comparison()
		return
	match stage:
		S.INTRO: _row(["拉开工坊的门"],_go,425)
		S.CAST:
			for i in 4: _button("",Rect2(48+i*188,145,178,217),_swap.bind(i),false,true)
			_row(["试演","重排"],_test,375)
			if not standalone: _row(["回房间找线索"],_back,450)
		S.OUTSIDE:
			_row(["回去看看","叫大家出来"] if outside else ["走出正门"],_outside,435)
		S.ALIGN:
			if bits>=16:
				for i in 2: _photo(i==1,Rect2(22+626*i,92,606,404))
				return
			_row(["近","中","远"],_distance,300,bits/3)
			_row(["朝左","朝中","朝右"],_angle,375,bits%3)
			_row(["拉动连杆" if aligned else "检查门影"],_check,450)
			_button("",Rect2(240,105,350,365),_check.bind(0),false,true)

func _go(_i: int) -> void:
	_play(GATE)
	_enter(stage+1)

func _back(_i: int) -> void:
	_enter(S.CLUES,bits,1,735)

func _outside(_i: int) -> void:
	if outside: _enter(S.INSERT)
	else:
		outside = true
		bits = 1
		_play(GATE)
		_refresh()

func _distance(i: int) -> void:
	_adjust(i*3+bits%3)

func _angle(i: int) -> void:
	_adjust(bits/3*3+i)

func _adjust(value: int) -> void:
	bits = value
	aligned = false
	feedback = ""
	_play(SLIDE)
	_refresh()

func _check(_i: int) -> void:
	if aligned:
		_go(0)
		return
	aligned = bits==3
	feedback = "咔哒！拉环连上了墙脚的暗闩。" if aligned else ("门框对上了，可把手还在晃。" if bits/3==1 else "门框和两道刻痕还没重合。")
	_play(LATCH if aligned else CLICK)
	_refresh()

func _swap(i: int) -> void:
	feedback = ""
	if selected<0: selected=i
	else:
		var a := W.cast_order(bits)
		var tmp = a[i]
		a[i] = a[selected]
		a[selected] = tmp
		bits = W.encode(a,bits)
		selected = -1
		_play(SLIDE)
	_refresh()

func _test(i: int) -> void:
	selected = -1
	if i==1:
		bits &= 7
		feedback = ""
	else:
		var order := W.cast_order(bits)
		if order==cast_target:
			_play(GATE)
			if standalone:
				feedback = "试演成功！"
				_refresh()
				return
			_enter(S.STRING)
			walk._say("试演成功！小鸟带来一根粗线，落在抽屉旁。")
			return
		feedback = "试演失败，请再试一次。"
		_play(CLICK)
	_refresh()

func _photo(current: bool, rect: Rect2, interactive := true) -> void:
	var photo := Photo.new()
	photo.position = rect.position
	photo.size = rect.size
	photo.images = art.textures
	photo.second = stage>=S.COMPARE if interactive else stage>=S.PROJECT
	photo.mask = bits if stage in [S.FLASH,S.COMPARE] else (127 if photo.second else (31 if stage>S.FLASH else 0))
	photo.after = current
	if changes: photo.changes = changes
	photo.paired = stage<S.TRACE
	if stage==S.CRANK: photo.selected = bits
	if stage==S.TRACE or (not interactive and photo.second):
		photo.tracing = true
		photo.path = paths[bits] if stage==S.TRACE else range(5)
	if stage==S.ALIGN:
		photo.second = false
		photo.mask = 31
		photo.after = true
		photo.secret = current
	if interactive: photo.picked.connect(_pick)
	buttons.add_child(photo)

func _comparison() -> void:
	if stage in [S.TRACE,S.CRANK] or large:
		_photo(after,Rect2(38,22,750,500))
	else:
		for i in 2: _photo(i==1,Rect2(22+626*i,92,606,404))
	if stage==S.TRACE:
		_button("退一步",Rect2(868,371,179,59),_undo.bind(0)).disabled = paths[bits].is_empty()
		_button("拉纸角",Rect2(1053,371,179,59),_undo.bind(1))
		if paths[bits].size()==5: _row(["取下描图片"],_verify_trace,448)
	elif stage==S.CRANK:
		_row(["看原图" if after else "看变化"],_flip,358)
		_row(["摇动绞盘"],_verify_crank,432)
	else:
		var done := bits==_change_mask()
		var y := 430 if large else 16
		var x := 827 if large else 405
		_button("并排" if large else "放大",Rect2(x,y,115,59),_zoom)
		_button("看原图" if after else "看变化",Rect2(x+125,y,130,59),_flip)
		_button("继续" if done else "找线索",Rect2(x+265,y,146,59),_assist,true)

func _zoom() -> void:
	large = not large
	_refresh()

func _flip() -> void:
	large = true
	after = not after
	_refresh()

func _assist() -> void:
	if bits==_change_mask():
		_go(0)
		return
	var names := ["左上","左下","戏台","右上","右下"] if stage==S.FLASH else ["左下","杯口","右下","左上","右侧","星空","幕边"]
	for i in names.size():
		if not (_change_mask() & (1<<i)): continue
		if not bits & (1<<i):
			feedback = "看看"+names[i]
			if last_hint==i:
				var objects := ["分针方向","木马尾巴","帷幕下沿","风车叶片","玻璃印记"] if stage==S.FLASH else ["面粉袋","杯沿","线轴","桥顶积木","奶酪尖","月亮","左边系带"]
				feedback = "留意"+objects[i]
			last_hint = i
			break
	_refresh()

func _verify_crank(_i: int) -> void:
	if bits == (1<<5 | 1<<6):
		_go(0)
		return
	feedback = "绳子没绷紧，再检查两处挂点。"
	_play(CLICK)
	_refresh()

func _verify_trace(_i: int) -> void:
	if paths[bits] == range(5):
		_go(0)
		return
	feedback = "路线与排练记录不符。"
	_play(CLICK)
	_refresh()

func _pick(i: int) -> void:
	if stage==S.ALIGN and bits>=16:
		if i==5:
			_play(LATCH)
			_enter(S.ALIGN,1)
		return
	if stage==S.CRANK:
		if not bits & (1<<i) and bits & (bits-1):
			feedback = "先点金圈取消一处挂点。"
			_refresh()
			return
		bits ^= 1<<i
		feedback = ""
	elif stage==S.TRACE:
		var path: Array = paths[bits]
		if i in path: return
		if i>=5 or (not path and i!=0):
			feedback = "从面粉袋起笔。" if not path else "这件布景已经复原了。"
			_refresh()
			return
		bits = paths.find(path+[i])
		feedback = ""
	elif stage in [S.FLASH,S.COMPARE]:
		if bits & (1<<i) or not (_change_mask() & (1<<i)): return
		bits |= 1<<i
		feedback = (["分针","马尾","帷幕","风车","第五枚爪印"] if stage==S.FLASH else ["面粉袋","杯口","线轴","积木桥","奶酪","月亮","系带"])[i]
	else: return
	_play(CLICK)
	_refresh()

func _undo(i: int) -> void:
	bits = 0 if i else paths.find(paths[bits].slice(0,-1))
	feedback = ""
	_refresh()

func _text(line: String,x: int,y: int,w: int,pt:=23,color:=INK) -> void:
	if Faces.paint(self,art.textures,line,Vector2(x,y),w,pt,color): return
	draw_multiline_string(FONT,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_LEFT,w,pt,-1,color,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)

func _item(i: int,r: Rect2) -> void:
	draw_texture_rect_region(art.textures.mechanics,r,Rect2(i%3*418,i/3*418,418,418))

func _clues() -> String:
	var lines := ""
	for i in 3:
		if bits & (1<<i): lines += CLUES[i]+"\n"
		else: lines += ["戏台两端还没看过。","前厅的钟摆还没响。","矮柜上的镜灯没亮。"][i]+"\n"
	return lines

func _thread(i: int) -> void:
	bits ^= 1<<i
	_play(CLICK)
	_refresh()

func _detail(i: int) -> void:
	draw_texture_rect_region(art.textures.details,Rect2(50,28,750,500),Rect2(i%2*768,i/2*512,768,512))

func _draw() -> void:
	if loading:
		_label(loading,Vector2(0,260),1280,32,PAPER)
		return
	if walk and not notes: return
	if stage==S.END:
		_ending_picture(art.textures.workshop_end)
		return
	var bg := "ws_props" if stage==S.CAST else ("ws_projection" if stage in [S.CRANK,S.TRACE,S.COMPARE] else "ws_hall")
	draw_texture_rect(art.textures[bg],Rect2(-182,0,1644,548),false)
	draw_rect(Rect2(0,0,1280,548),Color("#180f13ac"))
	if stage==S.ALIGN and bits>=16:
		_panel(Rect2(30,16,1000,60),PAPER)
		_label("羊羊转动放映机。五处标记都还在，右图却多了一样东西……",Vector2(34,56),990)
		_label("放映前",Vector2(22,530),606,22,PAPER)
		_label("放映后",Vector2(648,530),606,22,PAPER)
		return
	if stage in [S.FLASH,S.COMPARE]:
		var count := 0
		for i in 7: count += (bits>>i)&1
		var total := 0
		for i in 7: total += (_change_mask()>>i)&1
		var status := "找到 %d / %d   %s" % [count,total,feedback]
		if not large:
			_panel(Rect2(18,16,372,60),PAPER)
			_label(status,Vector2(21,55),366,21)
			_label("原图",Vector2(20,532),605,23,PAPER)
			_label("变化后",Vector2(648,532),605,23,PAPER)
			return
		_panel(Rect2(812,96,440,302),PAPER)
		_label("变化后" if after else "原图",Vector2(825,170),410,30)
		_label(status,Vector2(825,230),410)
		_text("在同一位置切换两张照片。点出变化，原图和新图都会留下标记。",850,294,370)
		return
	_panel(Rect2(842,16,420,516),PAPER)
	_text("照片与线索" if notes and closeup<0 else "弹弹工坊",867,57,236,22,TEAL)
	if notes:
		if closeup>=0:
			_detail(closeup)
			if closeup==2:
				_text("鸟儿留下的粗线刚好能穿过这两个孔。点两处穿线，再打一个结。",867,126,351)
				for i in 2:
					if bits & (1<<i):
						draw_line(Vector2(344+i*159,259),Vector2(424,369),Color("#e4bd77"),11,true)
				if bits==3: draw_circle(Vector2(424,368),12,INK)
			else:
				var ids := [2,1] if closeup==0 else [0,2]
				for i in 2:
					var id: int = ids[i]
					var pos := Vector2(284+145*i,151) if closeup==0 else Vector2(190+i*257,189)
					var side := 140 if closeup==0 else 190
					draw_texture_rect_region(art.textures.players,Rect2(pos,Vector2.ONE*side),Rect2(id%2*627,id/2*627,627,627))
				_text(CLUES[2-closeup],867,133,350)
				_text("兮兮「我抬的是左爪。镜子里呢？」" if closeup==0 else "传送带向右转动，先响一声，过一会儿又响一声。",867,252,350,22,TEAL)
			return
		_text("排练照上的标记" if stage>S.FLASH else "工坊里的排练照",867,111,363)
		if stage==S.CLUES: _text(_clues(),867,200,360,20,TEAL)
		elif stage>=S.PROJECT: _text("纸带上的印记\n麦穗 · 杯 · 线轴 · 方块 · 奶酪",867,239,360,21,TEAL)
		return
	match stage:
		S.INTRO:
			_label("门外的第五只爪",Vector2(45,113),750,48,PAPER)
			for i in 3:
				draw_texture_rect_region(art.textures.friends,Rect2(41+i*238,179,246,246),Rect2(i%2*627,i/2*627,627,627))
			_text("羊羊刚寄出信，兮兮就在驿站隔壁招手。\n\n兮兮「羊羊！来玩逃跑屋吗？」\n喝喝「我们仨都按爪印啦。给你留了个空！」",868,116,364)
		S.CAST:
			_text("点两只纸偶交换位置，再点「试演」。",864,105,376,21)
			_text(_clues(),864,173,376,19,TEAL)
			if feedback:
				_panel(Rect2(210,391,414,70),Color("#44251df5"))
				_label(feedback,Vector2(210,435),414,26,GOLD)
			var order := W.cast_order(bits)
			for i in 4:
				var id: int = order[i]
				var x := 48+i*188
				_panel(Rect2(x,145,178,217),GOLD if selected==i else PAPER)
				draw_texture_rect_region(art.textures.players,Rect2(x+6,152,166,166),Rect2(id%2*627,id/2*627,627,627))
				_label(W.ORDER[id],Vector2(x,348),178)
		S.CRANK:
			_text("七处变化，只有五处是小老鼠留下的。另两处是布景师收绳时一起动的。",866,105,366,22)
			_text("绞盘有两根绳，一根向右拉，一根向上提。点出两个挂点，再试转。",866,218,366,22,TEAL)
			_label(feedback,Vector2(855,337),390,20)
		S.TRACE:
			_text("月亮和系带归位了。按排练记录，依次点出小老鼠走过的五处。",865,105,372,21)
			_text("它从面粉袋出发，最后吃到奶酪。\n杯子和积木桥之间恰好隔了一站。\n线轴滚走后，它紧接着就跳上了积木桥。",865,202,372,20,TEAL)
			_label("已连接 %d / 5  %s" % [paths[bits].size(),feedback],Vector2(855,349),390,19,TEAL)
		S.OUTSIDE:
			if outside:
				_detail(3)
				draw_texture_rect_region(art.textures.friends,Rect2(286,199,248,248),Rect2(627,627,627,627))
			else:
				_item(5,Rect2(257,154,280,280))
			_text("雪地里，小老鼠正收着绳子。\n\n小老鼠「我也想坐一回。可我一松手，门就关了。等最后一个人出来，里头的灯也灭了。」\n\n羊羊把鼠偶的小手贴上玻璃，刚好盖住第五个爪印。" if outside else "四块踏板同时沉下，门开了。羊羊刚一抬脚，门就弹了回来。\n\n玻璃外那条绳子忽然绷紧了。\n「快过来！我拉着呢！」",868,123,360)
		S.ALIGN:
			_panel(Rect2(40,45,758,452),Color("#ecd197"))
			_item(8,Rect2(57,282,152,180))
			_item(3,Rect2(610,288,156,170))
			var scale_factor: float = [1.26,1.0,0.76][bits/3]
			var width := 216*scale_factor
			var x := 412-width/2
			draw_rect(Rect2(x,442-207*scale_factor,width,207*scale_factor),Color("#483338d4"))
			draw_circle(Vector2(412,442-207*scale_factor),width/2,Color("#483338"))
			for edge in [304,520]: draw_line(Vector2(edge,368),Vector2(edge,461),TEAL,6)
			draw_circle(Vector2(412+78*(bits%3-1)*scale_factor,327),13,GOLD)
			draw_arc(Vector2(334,327),20,0,TAU,32,TEAL,6)
			_text("墙脚有两道划痕。门把手的影子，像极了木马尾巴下的拉环。\n\n移动放映机，转动鼠偶，再检查门影。",865,105,368,21)
			_text(feedback,865,253,363,20,TEAL)
