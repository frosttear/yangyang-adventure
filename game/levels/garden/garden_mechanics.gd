extends "res://game/core/walk_scene.gd"

const G := preload("res://game/levels/garden/garden_state.gd")
const S := G.Stage
const Sound := preload("res://game/levels/garden/garden_sound.gd")
const SLIDE := preload("res://assets/audio/crate-slide.wav")
const LATCH := preload("res://assets/audio/door-latch.wav")
const TARGETS := [1,6]
const PRINTS := [1,3,2,1,2,3,1,2]
const ORDER := [3,2,1]
const CENTER := Vector2(1050,305)
var room := ""
var slots: Array[int] = []
var crates: Array[StaticBody2D] = []
var bridge: StaticBody2D
var lift: StaticBody2D
var sides: Array[CollisionShape2D] = []
var water := 0.0
var locked := false
var leaf := 0.0
var cover := 0.0
var nudge := 0.0
var tap_start := 0.0
var left_slot := 1
var pulse := -10.0
var source := Vector2.ZERO
var stream := preload("res://game/core/preferences.gd").player()
var tap := Sound.sample(false)
var reply := Sound.sample(false,720)
var wheel := 0.0
var matched := 0
var stopped := false
var travel := 0.0
var departed := false
var inner := false
var anchor := Vector2.ZERO

const PATH_Y := 418
const FOOTBRIDGES := {
	"garden_fork":[Vector2(372,607),Vector2(986,1260)],
	"garden_dock":[Vector2(815,1152)]
}

func _build() -> void:
	map_label = ""
	add_child(stream)
	audio.volume_db = -9
	match stage:
		S.GATE,S.LAUNCH,S.CHASE:
			room = "garden_gate"
			cat.position = Vector2(735 if stage==S.CHASE else 222,PATH_Y)
			if stage==S.LAUNCH: _say("仔仔「这回我数到三，一块儿追。」\n羊羊「上回你刚数到二就跑了，我和枫叶还没到岸边呢。」")
			if stage==S.GATE: _say("仔仔「听，桥那边又响了两下。」\n羊羊「我去看看。仔仔，船先别放，等我回来！」")
		S.LEAF,S.COVER,S.OPEN,S.FORK:
			room = "garden_fork"
			cat.position = Vector2(946 if stage in [S.COVER,S.OPEN] else 130,PATH_Y)
			if stage==S.OPEN: cover = 1
			if stage==S.FORK:
				inner = flags&1
				departed = flags&2
				if departed: cat.position.x = 655
				for x in [578,800,1022]: _solid(x-67,339,134,12,true)
			elif stage==S.LEAF and flags: _talk_maple()
		S.DOCK:
			room = "garden_dock"
			cat.position = Vector2(115,PATH_Y)
			travel = flags/10.0
		S.BOXES,S.HOME: _pool()
		_: _machine()
	if room in ["garden_gate","garden_fork","garden_dock"]:
		_solid(0,PATH_Y,WIDTH,130)
	if stage>=S.ECHO: _flow()
	_refresh()

func _flow() -> void:
	stream.stream = Sound.sample(true)
	stream.volume_db = -12 if stage==S.ECHO else -22
	stream.play()

func _pool() -> void:
	room = "garden_cistern"
	_solid(0,480,WIDTH,90)
	_solid(1245,300,399,20,true)
	# The upper doorway ends before the lower basin, which stays open for pushing.
	_solid(1425,0,WIDTH-1425,300)
	if not flags: flags = G.initial(stage)
	slots = [flags&7,(flags>>3)&7]
	water = flags>>6
	for i in 2:
		_solid(_x(slots[i])-60,_top(i),120,15,true)
		crates.append(world.get_child(-1))
		# The platform supports paws from above. At low water, a second
		# shape stops walking through the crate while still allowing jumps.
		var side := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(120,60)
		side.shape = shape
		side.position.y = 23
		side.disabled = water>0
		crates[i].add_child(side)
		sides.append(side)
	cat.position = Vector2(302,480)
	if stage==S.HOME and water==2:
		cat.position = Vector2(1370,300)
		if slots[0]==1: _bridge()
	elif water>0:
		var i := 0 if stage==S.HOME else 1
		cat.position = Vector2(_x(slots[i]),_top(i))
	elif stage==S.BOXES: _say("羊羊「玻璃房那条沟干了，底下倒快成池塘啦。」\n枫叶「对着铜管敲一下，我就开闸！」")

func _bridge() -> void:
	_solid(568,300,560,12,true)
	bridge = world.get_child(-1)

func _x(slot: int) -> int:
	return 372+slot*136

func _top(i: int) -> int:
	return 418-int(water)*59 if slots[i]==TARGETS[i] else 418

func _machine() -> void:
	room = "garden_wheel_room"
	_solid(472,308,180,24,true)
	_solid(1152,302,492,30,true)
	wall_insets = Vector2i(465,219)
	_solid(837,305,142,18,true)
	lift = world.get_child(-1)
	if stage==S.WEDGE: lift.position.x = 564
	anchor = Vector2(lift.position.x,305)
	cat.position = anchor
	# Keep the exact return crate position even if the player moved it away.
	left_slot = flags%6
	if stage==S.WHEEL:
		var brake := (flags/6)%9
		stopped = brake!=0
		wheel = maxi(0,brake-1)
		matched = flags/54
	elif stage==S.PASS: matched = 3
	if stage==S.PASS: _crossing()
	if stage==S.ECHO: _say("水声盖住了一切。枫叶呢？")
	if stage==S.WEDGE: _say("羊羊「轮子里卡了块积木！水全往池子里流了。」\n枫叶「隔墙后头就是玻璃房。你一过去，我可就看不见你了。」")

func _crossing() -> void:
	_solid(982,224,136,14,true)

func _refresh() -> void:
	heading = G.TITLES[G.chapter(stage)]
	objective = G.GOALS[stage]
	if stage in [S.BOXES,S.HOME]:
		if water==1: objective = "枫叶「我只敢开一半。站稳没？」"
		elif water==0 and stage==S.HOME: objective = "回到天光照进来的地方"
		elif water==2 and stage==S.HOME and slots[0]!=1: objective = "格栅下空着，池水还很深"
		elif water==2 and stage==S.BOXES: objective = "查查检修台上的木牌"
	if stage==S.LEAF and flags: objective = "水声从哪儿来？"
	if stage==S.WHEEL: objective = "水轮上的爪印  %d / 3" % matched
	if stage==S.FORK:
		objective = "追着红旗去玻璃房" if departed else "水路 · "+("穿桥洞" if inner else "绕花坛")
	if stage==S.DOCK and travel>=5: objective = "去小码头看看小红旗"

func _save() -> void:
	_refresh()
	reached.emit(stage)

func _next(at: int,data := 0) -> void:
	flags = data
	reached.emit(at)

func _change(at: int,data := 0) -> void:
	stage = at
	flags = data
	countdown = 0
	conversation = ""
	_save()

func _near(x: float,distance := 86.0) -> bool:
	return absf(cat.position.x-x)<=distance

func _rider() -> int:
	for i in crates.size():
		var p := crates[i].position
		if _near(p.x,65) and absf(cat.position.y-p.y+7.5)<5: return i
	return -1

func _pushable() -> int:
	for i in 2:
		if _near(crates[i].position.x,100): return i
	return -1

func _pool_action() -> String:
	var rider := _rider()
	if stage==S.HOME and water==2 and slots[0]==1 and _near(508) and cat.position.y<320:
		return "推开天光格栅"
	if stage==S.BOXES and water==2 and _near(1370) and cat.position.y<320:
		return "查看木牌，进门"
	if water==0:
		if rider>=0 and slots[rider]==TARGETS[rider]: return "敲铜管"
		if cat.position.y>466 and _pushable()>=0: return "推浮箱"
		if _near(508) or _near(1188): return "敲铜管"
	elif water==1 and rider==(0 if stage==S.HOME else 1): return "敲铜管"
	elif _near(508,112) or _near(1188,112) or _near(1370) or rider>=0: return "敲铜管"
	return ""

func _action() -> String:
	if locked or not cat.is_on_floor(): return ""
	if stage in [S.LEAF,S.COVER,S.OPEN] and _near(413,120): return "和枫叶说话"
	if stage==S.LAUNCH and _near(978,96): return "和枫叶说话"
	match stage:
		S.GATE:
			if _near(700): return "拨一下小船"
			if cat.position.x>1400: return "去水闸边"
		S.LEAF:
			if _near(980,154): return "听听石缝"
		S.COVER:
			if _near(1040,110): return "拨开松动的木板"
		S.OPEN:
			if _near(1040,110): return "钻进检修口"
		S.BOXES,S.HOME: return _pool_action()
		S.WEDGE: return "拔出木楔"
		S.ECHO: return "敲一下铜管"
		S.WHEEL: return "敲管开闸" if stopped else "敲管停轮"
		S.PASS:
			if _near(1370) and cat.position.y<315: return "穿过检修门"
		S.LAUNCH:
			if _near(700): return "拨一下船尾"
		S.CHASE:
			if cat.position.x>1400: return "追到分岔口"
		S.FORK:
			if not departed:
				if _near(440): return "转动导流板"
				if cat.position.x>535: return "放船通过"
			elif cat.position.x>1400: return "去玻璃房"
		S.DOCK:
			if _near(1130,108): return "迎接小船" if travel>=5 else "望向玻璃墙"
	return ""

func _sound(clip: AudioStream) -> void:
	audio.stream = clip
	audio.play()

func _knock(at: Vector2,answer := false) -> void:
	source = at
	pulse = elapsed
	_sound(reply if answer else tap)

func interact() -> void:
	var action := _action()
	if action=="": return
	if action=="和枫叶说话":
		if stage==S.LEAF and not flags:
			flags = 1
			_save()
		_talk_maple()
		return
	match stage:
		S.GATE:
			if cat.position.x>1400: _next(S.LEAF)
			else:
				cat.touch_swat_requested = true
				nudge = 1
				_sound(SLIDE)
				_say("船底在石头上蹭了一下，仔仔已经蹿了出去。\n仔仔「哎呀，跑早了！我可练了一冬天呢。」")
		S.LEAF: _discover()
		S.COVER:
			locked = true
			cat.touch_swat_requested = true
			_sound(LATCH)
			await create_tween().tween_property(self,"cover",1.0,0.55).finished
			locked = false
			_next(S.STACK)
		S.OPEN:
			locked = true
			cat.crawl_requested = true
			await get_tree().create_timer(0.4,false).timeout
			_next(S.BOXES,G.initial(S.BOXES))
		S.BOXES,S.HOME: _pool_use(action)
		S.WEDGE: _release()
		S.ECHO: _call()
		S.WHEEL: _brake()
		S.PASS: _next(S.HOME,G.boxes(left_slot,6,2))
		S.LAUNCH:
			cat.touch_swat_requested = true
			_sound(LATCH)
			_change(S.CHASE)
			_say("仔仔「一、二、三——跑哇！」")
		S.CHASE: _next(S.FLOW)
		S.FORK:
			if departed: _next(S.DOCK,clampi(roundi((travel-5)*10),0,50))
			elif _near(440):
				inner = not inner
				_sound(LATCH)
				flags = int(inner)
				_save()
			else:
				departed = true
				flags |= 2
				_save()
		S.DOCK:
			if travel>=5: _next(S.PHOTO)
			else: _say("玻璃里，小红旗后头还跟着两条尾巴！")

func _talk_maple() -> void:
	tap_start = elapsed+3.0
	if stage==S.LAUNCH:
		_say("枫叶「我在这头等着。仔仔，这回可得数完啊。」")
	elif stage==S.LEAF:
		_say("枫叶「嘘，听。闸我都关了，桥下还哗哗响呢。」\n羊羊「可一路过来，沟里一滴水也没有啊。」")
	else:
		_say("枫叶「我在这儿守着闸。你到了底下，敲一下铜管，我就知道了。」\n羊羊「好。你听见了，也回我一声啊。」")

func _discover() -> void:
	locked = true
	await create_tween().tween_property(self,"leaf",1.0,1.6).finished
	locked = false
	_change(S.COVER)
	_say("羊羊「叶子往石缝里钻！水也往那儿去了。」\n枫叶敲敲桥边的铜管，木板底下也响了一声。")

func _pool_use(action: String) -> void:
	if action=="推开天光格栅":
		_sound(LATCH)
		locked = true
		cat.set_physics_process(false)
		var rise := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		rise.tween_property(self,"cover",1.0,0.6)
		rise.tween_property(cat,"position",Vector2(508,95),1.25)
		rise.tween_property(crates[0],"position:y",102.5,1.25)
		await rise.finished
		_next(S.REUNION)
	elif action=="查看木牌，进门":
		_next(S.WEDGE,slots[0])
	elif action=="推浮箱":
		var i := _pushable()
		var step := 1 if cat.position.x<crates[i].position.x else -1
		var dest := slots[i]+step
		if dest<0 or dest>6 or abs(dest-slots[1-i])<2:
			_say("箱角抵住了石壁。")
			return
		locked = true
		cat.sprite.flip_h = step<0
		cat.touch_swat_requested = true
		_sound(SLIDE)
		slots[i] = dest
		await create_tween().tween_property(crates[i],"position:x",float(_x(dest)),0.46).finished
		locked = false
		flags = G.boxes(slots[0],slots[1],0)
		_save()
		if dest==TARGETS[i]: _knock(Vector2(_x(dest),400),true)
	else:
		var rider := _rider()
		var needed := 0 if stage==S.HOME else 1
		_knock(Vector2(508 if cat.position.x<850 else 1188,cat.position.y-43))
		if water==0 and (rider!=needed or slots[needed]!=TARGETS[needed]):
			_say("枫叶「我从格栅往下看，没瞧见你。你在哪儿呢？」" if needed==0 else "枫叶「闸是开了，可水又从箱子旁边漏走了。」")
			return
		_raise(int(water)+1 if water==0 or (water==1 and rider==needed) else 0,rider)

func _raise(level: int,rider: int) -> void:
	locked = true
	cat.set_physics_process(false)
	if stage==S.HOME and water==2 and slots[0]==1:
		bridge.queue_free()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self,"water",float(level),1.05)
	for i in 2:
		if slots[i]!=TARGETS[i]: continue
		var y := 418-59*level
		tween.tween_property(crates[i],"position:y",y+7.5,1.05)
		if rider==i: tween.tween_property(cat,"position:y",float(y),1.05)
	await tween.finished
	if level==2 and stage==S.HOME: _bridge()
	for i in 2:
		sides[i].disabled = level!=0
		if level==0 and rider!=i and _near(crates[i].position.x,66) and cat.position.y>418:
			cat.position = Vector2(crates[i].position.x,418)
	if level==0 and stage==S.HOME and cat.position.x>1250:
		cat.position = Vector2(1350,480)
		_say("穿过侧门，回到了池底。")
	cat.set_physics_process(true)
	locked = false
	flags = G.boxes(slots[0],slots[1],level)
	_save()

func _release() -> void:
	locked = true
	cat.set_physics_process(false)
	_sound(LATCH)
	_flow()
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self,"cover",1.0,0.65)
	tween.tween_property(lift,"position:x",908.0,1.8).set_delay(0.6)
	tween.tween_property(cat,"position:x",908.0,1.8).set_delay(0.6)
	await tween.finished
	anchor = Vector2(908,305)
	cat.set_physics_process(true)
	locked = false
	_change(S.ECHO,flags)
	stream.volume_db = -12
	_say("羊羊「枫叶？……水声这么响，难怪听不见。」")

func _call() -> void:
	locked = true
	_knock(Vector2(868,245))
	for wait in [0.85,0.55]:
		await get_tree().create_timer(wait,false).timeout
		_knock(Vector2(868,203),true)
	locked = false
	stream.volume_db = -22
	_change(S.WHEEL,flags)
	_say("羊羊「一下……两下。枫叶听见了！」\n闸链慢慢绷紧，水轮也慢了下来。")

func _brake() -> void:
	_knock(Vector2(868,245))
	stopped = not stopped
	wheel = roundi(wheel)%8
	if stopped:
		var index := int(wheel)
		if PRINTS[index]==ORDER[matched]:
			matched += 1
			_say("咔哒。木牌上亮起了一枚爪印。")
		else: _say("爪印大小不合。已经亮起的没有熄灭。")
	else: countdown = 0
	flags = left_slot + 6*((int(wheel)+1 if stopped else 0)+9*matched)
	if matched==3:
		_crossing()
		_change(S.PASS,left_slot)
	else: _save()

func _process(delta: float) -> void:
	nudge = maxf(0,nudge-delta)
	if stage==S.LEAF and not locked:
		if not flags and cat.position.x>530:
			flags = 1
			_save()
			_talk_maple()
		if cat.position.x>810: _discover()
	if stage in [S.CHASE,S.DOCK] or (stage==S.FORK and departed):
		var before := travel
		travel += delta
		if stage==S.DOCK and before<5 and travel>=5: _refresh()
	if room=="garden_cistern" and not locked and water>0 and cat.position.y>477-water*59:
		var i := 0 if stage==S.HOME else 1
		cat.position = Vector2(_x(slots[i]),_top(i)) if slots[i]==TARGETS[i] else Vector2(1370,300)
		cat.velocity = Vector2.ZERO
		_say("水漫过了池底，脚够不到地。")
	if room=="garden_wheel_room":
		if stage==S.ECHO or (stage==S.WHEEL and not stopped):
			wheel = fmod(wheel+delta*0.72,8)
		if not locked and (cat.position.y>443 or (stage!=S.PASS and cat.position.x>980)):
			cat.position = anchor
			cat.velocity = Vector2.ZERO
			_say("叶板滑开了。落脚处还没停稳。")
		if stage==S.PASS and cat.is_on_floor() and cat.position.x>1160: anchor = Vector2(1220,302)
	super(delta)
