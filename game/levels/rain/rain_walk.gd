extends "res://game/core/walk_scene.gd"

const R := preload("res://game/levels/rain/rain_state.gd")
const S := R.Stage
const Sound := preload("res://game/levels/garden/garden_sound.gd")
const GOLD := Color("#ffd481")
const BLUE := Color("#88dce3")
const MOUSE := preload("res://assets/market/mouse_4.png")
var locked := false
var ambient := preload("res://game/core/preferences.gd").player()
var note := Sound.sample(false,602)
var steps: Array[Vector2] = []
var journey := 0.0
var pulling := 0.0
var snag := 0.0
var high_step: StaticBody2D
var clue := -10.0
var last_tick := -1
var gakki_departure := -1.0
var seen_root := false
var tug := false

var ladder_progress := 0.0

func _platform(x: int,y: int,w: int) -> void:
	steps.append(Vector2(x,y))
	_solid(x,y,w,14,true)

func _build() -> void:
	map_label = ""
	wall_insets = Vector2i(110,126)
	add_child(ambient)
	ambient.stream = Sound.sample(true)
	ambient.volume_db = -18
	ambient.play()
	audio.volume_db = -11
	if stage in [S.LANE,S.TRAIL]:
		_solid(0,435,WIDTH,114)
		for i in 3: _platform(372+103*i,364-69*i,114)
		_solid(656,155,527,18,true)
		cat.position = Vector2(972 if stage==S.TRAIL else 195,435)
		if stage==S.LANE: _say("仔仔「你去上头看看，我再找找底下。」")
	else:
		_solid(0,473,WIDTH,75)
		_solid(172,247,357,15,true)
		_solid(1107,247,454,15,true)
		for i in 2:
			_platform(644-109*i,396-75*i,119)
			_platform(886+109*i,396-75*i,119)
		cat.position = Vector2(284,247)
		if stage==S.WINCH:
			cat.position = Vector2(383,247)
			_make_step()
		if stage>=S.SHED:
			cat.position = Vector2(1305,247)
			_ladder()
			ladder_progress = 1
		if stage==S.ROOTS and flags>>3==0:
			cat.position = Vector2(750,473)
			_say("Gakki「看，树根那儿一直滴水。先把水引开，再回分水棚试试吧。」")
		if stage==S.ROOTS and flags>>3==3: cat.position = Vector2(1095,473)
		if stage==S.COIL: _say("羊羊「这卷绳比洞口还宽呢。」\nGakki「我侧身试试，你往旁边让让。」")
	_refresh()

func _make_step() -> void:
	_solid(1250,173,129,14,true)
	high_step = world.get_child(-1)

func _ladder() -> void:
	for i in 3:
		_solid(1356,414-i*56,105,9,true)

func _refresh() -> void:
	heading = R.TITLES[R.chapter(stage)]
	objective = R.GOALS[stage]
	if stage==S.ROOTS:
		match flags>>3:
			3: objective = "把线系在折梯两侧的挂点之一"
			1,2: objective = "进分水棚试水，看看回流落在哪儿" if cat.position.y<255 else "爬上右侧折梯，回分水棚试水"
			0:
				if seen_root: objective = "沿树槽向右找宽叶上的线头"
	if stage==S.LANE and flags&1: objective = "铜斗还在响，花架上又是谁？"

func _advance(at: int,data := 0) -> void:
	stage = at
	flags = data
	countdown = 0
	_refresh()
	reached.emit(stage)

func _next(at: int,data := 0) -> void:
	flags = data
	reached.emit(at)

func _near(x: float,r := 77.0) -> bool:
	return absf(cat.position.x-x)<r

func _action() -> String:
	if locked or not cat.is_on_floor(): return ""
	var y := cat.position.y
	match stage:
		S.TRAIL:
			if cat.position.x>1340: return "听窗边的敲击"
		S.LANE:
			if y<165 and _near(1000,170): return "翻看叶背"
			if y>415 and _near(1160): return "拨一下铜斗"
			if y>415 and _near(717): return "查看空绑带"
			if cat.position.x>1340: return "听树屋的动静"
		S.COIL,S.TAG,S.TIED,S.CROSS:
			if y<257 and stage==S.TIED:
				if _near(466,51): return "系个结"
				if _near(340,74): return "递出线头"
			elif y<257 and _near(390,126): return ["帮忙送绳卷","拨松标签","","让 Gakki 带线"][stage-S.COIL]
			if y<257 and _near(1180,112): return "查看对岸的空环"
			if y>451 and _near(742,110): return "沿树根试着拉绳"
		S.WINCH:
			if y<185 and _near(1314,76): return "提起线头"
			if y<257 and _near(1180,110): return "转动卷轴"
			if y>450 and _near(742): return "看看槽底"
		S.SHED,S.ROOTS:
			var hook := flags>>3
			if y<255 and cat.position.x>1220 and not _near(1408,60): return "进分水棚试水" if stage==S.ROOTS else "走进分水棚"
			if y>450:
				if _near(760,112): return "看野花旁的滴水"
				if _near(1040,99): return "接住线头" if hook==0 else "看看宽叶"
				if _near(1250,83): return "挂在小缸旧钉上" if hook==3 else "解开旧钉" if hook==1 else "看看旧钉"
				if _near(1530,78): return "挂在花圃木桩上" if hook==3 else "解开木桩" if hook==2 else "看看木桩"
			if _near(1408,60): return "沿折梯下去" if y<350 else "爬上折梯"
	return ""

func _tap(clip: AudioStream) -> void:
	audio.stream = clip
	audio.play()

func interact() -> void:
	var action := _action()
	if action=="": return
	_tap(note)
	match action:
		"查看空绑带": _say("羊羊「两道浅印子，刚好一边一根。」")
		"听树屋的动静": _say("羊羊「咦？声音在右边，怎么左边的叶子动了？」")
		"拨一下铜斗":
			clue = elapsed
			_advance(S.LANE,flags|1)
			_say("哒，哒。雨点落进铜斗，另一串脚印却往树屋去了。")
		"翻看叶背":
			_advance(S.TRAIL,flags|2)
			_say("羊羊「叶背上有黑毛……看，那条卷尾巴往树屋去了！」")
		"听窗边的敲击": _next(S.REVEAL)
		"查看对岸的空环": _say("羊羊「树杈顶上有条缝，能看见槽底。」")
		"沿树根试着拉绳":
			tug = true
			_say("红结抵住了放线环。再往前走，绳子就绷紧了。")
		"帮忙送绳卷":
			await _travel(1.8)
			_advance(S.TAG)
			_say("Gakki「别拉，我能退出来。」\n羊羊「没拉呀。你看，那小标签倒过去了。」")
		"拨松标签":
			cat.touch_swat_requested = true
			_advance(S.TIED)
			_say("绳卷底下还绕着一截很长的细线。")
		"递出线头": _say("Gakki「我都拽到头了。你那边动没动？」\n羊羊「没动。整根线都让你抽走了。」")
		"系个结":
			cat.touch_swat_requested = true
			_advance(S.CROSS)
			_say("Gakki「这回我咬住。你那头……」\n羊羊「拿着呢。」")
		"让 Gakki 带线":
			await _travel(3.0)
			_make_step()
			_advance(S.WINCH)
			_say("Gakki「唔！唔！」\n羊羊「看见啦。先别说话，当心线掉了。」")
		"看看槽底","看野花旁的滴水":
			seen_root = true
			if stage==S.ROOTS:
				_refresh()
				_say("羊羊「这水是从右边那片宽叶底下流过来的！」" if flags>>3==0 else "Gakki「回分水棚试试？我留在这儿看水往哪儿流。」")
				return
			_say("树槽底是连着的。水珠从另一头滚出来，滴进花丛。")
		"转动卷轴":
			locked = true
			_say("咔。红结卡在槽口，卷轴空转了半圈。")
			var recoil := create_tween()
			recoil.tween_property(self,"snag",1.0,0.48)
			recoil.tween_property(self,"snag",0.0,0.38)
			await recoil.finished
			locked = false
		"提起线头":
			locked = true
			cat.set_physics_process(false)
			_tap(preload("res://assets/audio/gate-slide.wav"))
			await create_tween().tween_property(self,"pulling",1.0,1.25).finished
			await create_tween().tween_property(self,"ladder_progress",1.0,0.55).finished
			_ladder()
			high_step.queue_free()
			cat.set_physics_process(true)
			locked = false
			_advance(S.SHED)
			_say("卷轴扣住了！通往树根的折梯放了下来。")
		"走进分水棚","进分水棚试水":
			var hook := flags>>3
			if stage==S.SHED: _next(S.TEST,(flags&7)|(hook<<5))
			elif hook==3: _say("手里的线还没固定。折梯下有两处挂点。")
			else: _next(S.DRY+hook,flags&7)
		"接住线头":
			await _travel(1.15)
			_hook(3)
			if stage==S.ROOTS:
				_say("Gakki「拉拉看！系哪边，叶尖就朝哪边。」\n羊羊「得找个接得住水的地方。那口小缸……还有旁边的花圃。」")
			else:
				_say("Gakki 衔住了另一头。\n羊羊「这头我拿着。你可咬稳了啊。」")
		"解开旧钉","解开木桩":
			_hook(3)
			_say("线头回到爪心，可以换个挂点。")
		"挂在小缸旧钉上": _hook(1)
		"挂在花圃木桩上": _hook(2)
		"看看宽叶": _say("叶柄跟着细线转动，能把雨水送进另一条沟。")
		"看看旧钉": _say("羊羊「这缸有管子接水，一瓢就满了。再来一瓢呢？」")
		"看看木桩": _say("羊羊「两条沟，就一条有水。木桩边土还是干的。」")
		"沿折梯下去","爬上折梯":
			locked = true
			cat.set_physics_process(false)
			await create_tween().tween_property(cat,"position",Vector2(1408,473 if cat.position.y<350 else 247),0.75).finished
			_refresh()
			cat.set_physics_process(true)
			locked = false

func _hook(value: int) -> void:
	_advance(stage,(flags&7)|(value<<3))
	if stage==S.ROOTS and value in [1,2]:
		_say("Gakki「系牢了！我在这儿看着，你上折梯回分水棚放水试试。」")

func _travel(seconds: float) -> void:
	locked = true
	journey = 0
	await create_tween().tween_property(self,"journey",1.0,seconds).finished
	locked = false

func _process(delta: float) -> void:
	super(delta)
	if stage==S.ROOTS and flags>>3==3 and cat.position.y>450:
		if _near(1250,83):
			countdown = 0
			objective = "小缸有管子供水，一瓢就满了"
		elif _near(1530,78):
			countdown = 0
			objective = "花圃有两条沟，靠木桩那条还干着"
		else: objective = "把线系在折梯两侧的挂点之一"
	if stage==S.LANE:
		if gakki_departure<0 and flags==0 and cat.position.x>=740:
			gakki_departure = elapsed
		var beat := int(elapsed/0.75)
		if beat!=last_tick:
			last_tick = beat
			if beat%8<5: _tap(note)
			elif beat%8==6: _tap(preload("res://assets/audio/lantern-click.wav"))
		if flags&1 and elapsed-clue>1.6 and cat.position.x>1235:
			_advance(S.TRAIL,flags)
			_say("雨歇了一瞬。卷尾巴朝右边的窗户去了。")
	if tug and (countdown<=0 or not _near(742,145)): tug = false

func _plank(a: Vector2,b: Vector2,w := 12.0) -> void:
	draw_line(a,b,Color("#39231f"),w+4,true)
	draw_line(a,b,Color("#966039"),w,true)
	draw_line(a-Vector2(0,w*0.32),b-Vector2(0,w*0.32),Color("#d5a469"),2,true)

func _gakki(frame: int,x: float,y: float,left := false) -> void:
	var src: Rect2 = R.gakki_frame(frame)
	draw_set_transform(world.position+Vector2(x,y),0,Vector2(-1 if left else 1,1))
	var size := Vector2(126,126)
	draw_texture_rect_region(textures.rain_cast,Rect2(Vector2(-size.x/2,-size.y),size),src)
	draw_set_transform(world.position)

func _prop(src: Rect2,dest: Rect2) -> void:
	draw_texture_rect_region(textures.rain_props,dest,src)

func _paint_bank() -> void:
	var lane := stage in [S.LANE,S.TRAIL]
	draw_texture_rect(textures.rain_lane if lane else textures.rain_tree,Rect2(0,0,WIDTH,548),false)
	if not lane: _prop(R.BRANCH,Rect2(402,249,846,117))
	for p in steps:
		var base := 435 if lane else 473
		for x in [p.x+22,p.x+95]:
			_plank(Vector2(x,p.y+30),Vector2(x,base-4),9)
		_prop(R.STEP,Rect2(p.x-4,p.y-8,125,85))
	if lane: _lane()
	else: _tree()
	if not lane or int(elapsed/0.75)%8<5:
		for i in 95:
			var p := Vector2(fposmod(i*155-elapsed*55,WIDTH),fposmod(i*113+elapsed*455,548))
			draw_line(p,p+Vector2(-2,16),Color("#b5e4ff55"),1,true)

func _lane() -> void:
	_prop(R.BEAM,Rect2(648,149,544,66))
	var t := fmod(elapsed,6)
	# Only the rain and the leaves repeat. Gakki crosses once on approach.
	var run := elapsed-gakki_departure
	if stage==S.LANE and gakki_departure>=0 and run<2.3:
		var gakki_x := 1054+run*172
		_prop(R.POLES,Rect2(gakki_x+29,123,82,29))
		draw_texture_rect_region(textures.rain_cast,Rect2(gakki_x-52,124+14*sin(run*6),51,44),R.gakki_frame(5))
	for i in 5:
		var p := Vector2(846+i*57,140+sin(i*3.0+t*2)*4)
		draw_circle(p,8,Color("#d6e78a"))
		if t>i*0.24 and (i<3 or t>3.75+(i-3)*0.48):
			draw_circle(p+Vector2(0,25),5,Color("#92e5e9"))
			for j in 3: draw_circle(p+Vector2(5+j%2*3,20+j*4),2,BLUE)
	_plank(Vector2(1163,231),Vector2(1163,392),5)
	draw_set_transform(world.position+Vector2(1163,368),0.45*sin(elapsed*8.38) if t<3.75 or elapsed-clue<1 else 0)
	_prop(R.BUCKET,Rect2(-32,-48,64,77))
	draw_set_transform(world.position)
	draw_arc(Vector2(720,386),15,0,5,24,GOLD,4)
	draw_line(Vector2(735,386),Vector2(745,420),GOLD,3)
	if stage==S.TRAIL: draw_arc(Vector2(1447,142),35+fmod(elapsed*30,29),0,TAU,32,GOLD,3)

func _tree() -> void:
	var a := Vector2(478,217)
	var b := Vector2(1156,217)
	var hook := flags>>3
	var moving := locked and stage==S.CROSS
	_prop(R.WINCH,Rect2(1135,183,93,66))
	draw_arc(Vector2(1127,223),24,0,PI,24,GOLD,5,true)
	for p in [a,b]:
		_plank(p+Vector2(0,30),p,9)
		draw_arc(p,13,0,TAU,24,GOLD,5,true)
	if stage<=S.CROSS and not moving:
		var dx := sin(PI*journey)*83 if stage==S.COIL and locked else 0.0
		_gakki(1 if stage==S.COIL else 2 if stage in [S.TIED,S.CROSS] else 0,388+dx,247+dx*0.69)
		if stage==S.COIL and locked:
			draw_rect(Rect2(480+640*journey,272,24,14),CREAM)
		if stage==S.TAG: draw_rect(Rect2(440,224,26,16),CREAM)
	if stage>=S.TAG:
		_prop(R.SPOOL,Rect2(426,194,66,54))
	if tug:
		draw_polyline(PackedVector2Array([a,Vector2(562,268),cat.position-Vector2(0,22)]),GOLD,4,true)
		draw_circle(a,9,Color.TOMATO)
	if stage==S.TIED or stage==S.CROSS:
		draw_line(a,Vector2(448,181),CREAM,2)
	if moving:
		var pos := Vector2(498,292).lerp(Vector2(1132,318),minf(1,journey*1.33))
		pos.y -= 89*clampf((journey-0.75)*4,0,1)
		_gakki(6+int(elapsed*12)%6,pos.x,pos.y)
		var mouth := pos+Vector2(52,-65)
		var bend := Vector2(800,298)
		if pos.x>800: draw_polyline(PackedVector2Array([a,bend,mouth]),CREAM,3,true)
		else: draw_line(a,mouth,CREAM,3,true)
	elif stage>=S.WINCH:
		if stage==S.WINCH:
			_gakki(3,1450,247,true)
			var high := Vector2(1250,148)
			_plank(Vector2(1250,182),Vector2(1250,138),8)
			draw_arc(high,16,0,PI*1.55,24,GOLD,5,true)
			_prop(R.STEP,Rect2(1244,166,141,83))
			var t := minf(1,pulling*2.5)
			var line := PackedVector2Array([a,Vector2(510,313).lerp(Vector2(510,217),t),
				Vector2(807,292).lerp(Vector2(807,217),t),Vector2(1104,313).lerp(Vector2(1104,217),t),
				b,high.lerp(b,maxf(0,(pulling-0.4)/0.6))])
			draw_line(line[-1],Vector2(1390,184),CREAM,3,true)
			draw_polyline(line,CREAM,3,true)
			draw_circle(a.lerp(line[1],snag),7,Color("#ff5f4c"))
			draw_line(a,a.lerp(b,maxf(0,(pulling-0.4)/0.6)),Color("#daa460"),7)
		else: draw_line(a,b,Color("#daa460"),7)
	if ladder_progress>0:
		for x in [1360,1456]: _plank(Vector2(x,234),Vector2(x,234+237*ladder_progress),7)
		for i in 4:
			if i*56<237*ladder_progress: _plank(Vector2(1360,246+i*56),Vector2(1456,246+i*56),7)
	if stage>=S.SHED:
		_gakki(0 if hook==0 else 2,960+journey*35 if locked and hook==0 and _near(1040,120) else 960,473)
		if stage==S.ROOTS:
			_prop(R.AWNING,Rect2(184,358,156,117))
		_prop(R.BUCKET,Rect2(1184,415,46,58))
		if stage==S.ROOTS:
			# Feed the existing jar and far furrow. The near furrow has no inlet.
			var inlet := PackedVector2Array([Vector2(1152,349),Vector2(1152,392),Vector2(1207,392)])
			draw_polyline(inlet,INK,13,true)
			draw_polyline(inlet,Color("#b18053"),8,true)
			draw_circle(Vector2(1207,395+27*fmod(elapsed*1.8,1.0)),5,BLUE)
			draw_line(Vector2(1192,425),Vector2(1222,425),BLUE,4,true)
			for j in 2:
				var start := Vector2(1518,477+j*12)
				var end := start+Vector2(113,0)
				draw_line(start,end,INK,11,true)
				draw_line(start,end,BLUE if j else Color("#b48355"),6,true)
		for j in 3:
			var stem := Vector2(1560+20*j,468)
			var tip := stem-Vector2(0,49+14*(j%2))
			draw_line(stem,tip,Color("#91bc76"),4,true)
			for k in 6: draw_circle(tip+Vector2.RIGHT.rotated(k*TAU/6)*7,5,GOLD)
			draw_circle(tip,6,INK)
		for x in [1250,1510]:
			_plank(Vector2(x,472),Vector2(x,417))
			draw_circle(Vector2(x,417),8,GOLD)
		var end := cat.position-Vector2(0,23) if hook==3 else Vector2(1250 if hook==1 else 1510,417)
		if hook: draw_line(Vector2(1040,402),end,CREAM,3)
		draw_set_transform(world.position+Vector2(1040,402),[-0.4,0.4,-0.85,0.0][hook])
		draw_colored_polygon(PackedVector2Array([Vector2(-49,0),Vector2(-14,-15),Vector2(40,-11),Vector2(58,0),Vector2(0,15)]),Color("#91bd65"))
		draw_set_transform(world.position)
		draw_texture_rect(MOUSE,Rect2(250,419,55,55),false)
		if stage==S.ROOTS:
			draw_line(Vector2(166,473),Vector2(447,473),BLUE,6)
			if hook==0:
				draw_polyline(PackedVector2Array([Vector2(1040,402),Vector2(1076,445),Vector2(1120,459)]),CREAM,4,true)
				draw_arc(Vector2(1129,459),9,0,TAU,24,GOLD,4,true)
			elif hook==3:
				for x in [1250,1510]: draw_arc(Vector2(x,417),16+3*sin(elapsed*4),0,TAU,32,GOLD,3,true)
			else:
				var arrow := Vector2(1408,290+6*sin(elapsed*4))
				draw_polyline(PackedVector2Array([arrow+Vector2(-14,14),arrow,arrow+Vector2(14,14)]),GOLD,5,true)
	if seen_root or stage>=S.WINCH:
		var t := fmod(elapsed*0.52,1)
		var start := Vector2(1050,326)
		var out := Vector2(766,346)
		var droplet := start.lerp(out,minf(1,t*2)) if seen_root else out
		droplet.y += pow(maxf(0,t*2-1),2)*119
		draw_circle(droplet,5,BLUE)
