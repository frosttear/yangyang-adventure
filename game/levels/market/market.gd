extends Node2D

enum Room { STREET, ATTIC, ROOF, BLUE_WINDOW_ROOF }
enum Delivery { WAITING, INVITED, VIEW_BLOCKED, WINDOW_FOUND, DELIVERED }
enum Apples { WAITING, DOOR_OPEN, PLANK_CARRIED, PLANK_DOWN, AT_MARKET, FINISHED }
enum Night { WAITING, CARRYING, SAW_ENTRANCE, SITED, HUNG, LIT, FINISHED }

const ChapterSave := preload("res://game/core/chapter_save.gd")
const MAIN := &"market_bell"
const CLIP := &"rope_clip"
const HATCH := &"rope_hatch"
const LETTER := &"blue_window_letter"
const APPLES := &"market_apples"
const APPLES_TITLE := "苹果从哪边来"
const LANTERN := &"market_lantern"
const LANTERN_TITLE := "留一盏灯"
const DELIVERY_TITLE := "送到蓝窗的信"
const CLIP_COMPLETE := "从阁楼钻上屋顶，羊羊才看清铃绳拐了好几个弯。晾衣架上，一只木夹连绳圈也夹了进去。轻轻一拨，绳圈就滑了下来。"
const HATCH_COMPLETE := "格栅里传来一阵窸窸窣窣的声音。羊羊掀开木挡板，小鼠正抱着铃绳的另一头。它使劲往外一推，绳头终于露了出来。"
const INVITATION := preload("res://assets/market/delivery/invitation.png")
const BLUE_WINDOW_CLOSED := preload("res://assets/market/delivery/blue-window-closed.png")
const STREET_WIDTH := 1956.0
const ATTIC_X := 2200.0
const ROOF_X := 3700.0
const BLUE_ROOF_X := 5200.0
const STREET_WINDOW := Vector2(1143, 215)
const MAPLE := Vector2(676, 486)
const WINDOW := Vector2(1143, 367)
const CLIP_SPOT := Vector2(514, 405)
const HATCH_SPOT := Vector2(823, 470)
const RING_SPOT := Vector2(1038, 470)
const MARKET_STAIRS := Vector2(1210, 470)
const MARKET_STAIRS_FOOT := Vector2(1692, 471)
const PANDA := Vector2(333, 471)
const ENDING_TREAT := Vector2(375, 471)
const RABBIT := Vector2(553, 471)
const STREET_BLUE_WINDOW := Vector2(1583, 471)
const STREET_LOOKOUT := Vector2(1585, 377)
const MARKET_ARCH := Vector2(438, 471)
const BACK_LANE_DOOR := Vector2(193, 470)
const BEAR_WINDOW := Vector2(994, 252)
const SERVICE_BOLT := Vector2(986, 326)
const COURTYARD_SERVICE_DOOR := Vector2(994, 470)
const STREET_SERVICE_DOOR := Vector2(1870, 471)
const SPARE_PLANK_SPOT := Vector2(541, 470)
const DRAIN_SPOT := Vector2(1635, 471)
const APPLE_CART_SPOT := Vector2(1757, 471)
const APPLE_STALL_SPOT := Vector2(842, 471)
const LANTERN_HOOK := Vector2(1050, 364)
const LANTERN_REFLECTOR := Vector2(1050, 470)
const EVENING_COLOR := Color("#aaa5c4")
const BLUE_ROOF_WALL_X := 1020.0
const PRESSURE_PLATE_X := 350.0
const CRATE_START_X := 470.0
const CRATE_STEP := 60.0
const CRATE_TOP := 416.0
const CRATE_MIN_X := PRESSURE_PLATE_X - CRATE_STEP
const CRATE_MAX_X := CRATE_START_X + CRATE_STEP
const DELIVERY_GATE_X := 893.0
const DELIVERY_GATE_WIDTH := 86.0
const DELIVERY_GATE_LIFT := 160.0
const BROWN := Color("#6d4831")
const WINDOW_SOUND := preload("res://assets/audio/window-open.wav")
const CRATE_SOUND := preload("res://assets/audio/crate-slide.wav")
const BOLT_SOUND := preload("res://assets/audio/door-latch.wav")
const GATE_SOUND := preload("res://assets/audio/gate-slide.wav")
const LANTERN_SOUND := preload("res://assets/audio/lantern-click.wav")

var town: Node2D
var room := Room.STREET
var started := false
var met_maple := false
var opened_window := false
var roof_visited := false
var clip_free := false
var hatch_free := false
var ring_ready := false
var bell_rung := false
var finished := false
var delivery := Delivery.WAITING
var delivery_decor := Node2D.new()
var rabbit: Sprite2D
var rabbit_ready := false
var back_lane_sign: PanelContainer
var bear: Sprite2D
var window_apples: Sprite2D
var apples := Apples.WAITING
var night := Night.WAITING
var reflector_step := 0
var lantern_hook: Line2D
var rooftop_lantern: Node2D
var roof_light: Polygon2D
var street_lantern: Node2D
var lantern_guest: Sprite2D
var lantern_guest_pending := false
var ending_treat: Sprite2D
var evening_tint := CanvasModulate.new()
var street_service_door := Node2D.new()
var courtyard_service_door := Node2D.new()
var ajar_service_doors: Array[Node2D] = []
var closed_service_doors: Array[Node2D] = []
var service_bolt: Line2D


var apple_route := Node2D.new()
var drain_plank := Node2D.new()
var spare_plank := Node2D.new()
var apple_cart := Node2D.new()
var cart_bear := AnimatedSprite2D.new()
var cart_wheels: Array[Line2D] = []
var cart_moving := false
var blue_window: Sprite2D
var distant_window: Sprite2D
var delivery_crate: StaticBody2D
var crate_moving := false
var pressure_plate: Line2D
var delivery_gate: StaticBody2D
var gate_slats: Node2D
var gate_open := false
var gate_motion: Tween
var window_sprite: Sprite2D
var maple: AnimatedSprite2D
var mouse: AnimatedSprite2D
var rope: Sprite2D
var upper_rope: Line2D
var lower_rope: Line2D
var rope_tail: Line2D
var clip: Sprite2D
var hatch: Sprite2D
var ring: Sprite2D
var bell: Sprite2D
var street_door := Node2D.new()
var street_sill: CollisionShape2D
var opening_decor := Node2D.new()
var market_stairs := Node2D.new()
var bell_audio := preload("res://game/core/preferences.gd").player()
var effects := preload("res://game/core/preferences.gd").player()


func _ready() -> void:
	_build_attic()
	_build_roof()
	_build_street()
	_build_delivery()
	_build_lantern_chapter()
	add_child(evening_tint)
	add_child(bell_audio)
	effects.volume_db = -7.0
	add_child(effects)


func begin() -> void:
	started = true
	street_door.show()
	street_sill.set_deferred("disabled", false)
	town.journal.add_task(MAIN, "石板集市开张啦", "从雨棚跳上阁楼窗台")


func restore_market(checkpoint: ChapterSave.Checkpoint) -> void:
	met_maple = true
	opened_window = true
	window_sprite.texture = preload("res://assets/market/window_open.png")
	roof_visited = true
	clip_free = true
	clip.hide()
	hatch_free = true
	hatch.texture = preload("res://assets/market/hatch_open.png")
	hatch.offset = Vector2(-69, -156)
	mouse.position.y -= 23.0
	mouse.frame = mouse.sprite_frames.get_frame_count(&"peek") - 1
	_add_rope_tasks()
	town.journal.complete_task(CLIP, CLIP_COMPLETE)
	town.journal.complete_task(HATCH, HATCH_COMPLETE)
	_show_released_ring()
	_lower_ring(1.0)
	ring.rotation = 0.0
	ring_ready = true
	_open_market()
	_finish_market(false)
	if checkpoint >= ChapterSave.Checkpoint.LETTER_DELIVERED:
		town.journal.add_task(LETTER, DELIVERY_TITLE, "")
		back_lane_sign.show()
		delivery_crate.position.x = BLUE_ROOF_X + PRESSURE_PLATE_X
		_update_pressure_plate()
		_set_delivery_gate(true, false)
		_finish_delivery()
		if checkpoint >= ChapterSave.Checkpoint.APPLES_DELIVERED:
			_open_service_door()
			_lower_drain_plank(false)
			_bring_apples_to_market()
			_finish_apples(false)
			if checkpoint == ChapterSave.Checkpoint.MARKET_LIT:
				lantern_hook.show()
				rooftop_lantern.show()
				roof_light.rotation = 0
				_light_market(false)
				_finish_lantern_chapter()
			_enter(Room.STREET, PANDA + Vector2(58, 0))
		else:
			_enter(Room.BLUE_WINDOW_ROOF, BEAR_WINDOW)
	else:
		_enter(Room.STREET, Vector2(570, 471))


func heading() -> String:
	match room:
		Room.ATTIC: return "枫叶的阁楼"
		Room.ROOF: return "晾衣架屋顶"
		Room.BLUE_WINDOW_ROOF: return "蓝窗后院"
		_: return "石板集市"


func swat_hint() -> String:
	match room:
		Room.ATTIC:
			if met_maple and not opened_window and _near(WINDOW):
				return "拨开侧窗"
		Room.ROOF:
			if night == Night.HUNG and _near(LANTERN_REFLECTOR, 48):
				return "拨动灯罩"
			if not clip_free and _near(CLIP_SPOT):
				return "拨掉木夹"
			if not hatch_free and _near(HATCH_SPOT):
				return "掀开挡板"
			if ring_ready and not bell_rung and _near(RING_SPOT):
				return "拨动拉环"
		Room.BLUE_WINDOW_ROOF:
			if delivery == Delivery.DELIVERED and apples == Apples.WAITING and _near(SERVICE_BOLT, 46):
				return "拨开小门插销"
			if delivery != Delivery.DELIVERED and not crate_moving and _can_push_crate():
				return "推木箱"
	return ""


func interact_hint() -> String:
	match room:
		Room.STREET:
			if bell_rung and _near(MARKET_STAIRS_FOOT, 47):
				return "沿木梯上屋顶"
			if started and _near(STREET_WINDOW):
				return "进入阁楼"
			if delivery >= Delivery.WINDOW_FOUND and _near(MARKET_ARCH, 32):
				return "穿过拱门"
			if night == Night.FINISHED and _near(ENDING_TREAT, 21):
				return "吃点心"
			if bell_rung and _near(PANDA, 66):
				return "和熊猫说话"
			if rabbit_ready and _near(RABBIT, 55):
				return "和兔子说话"
			if delivery == Delivery.INVITED and _near(STREET_BLUE_WINDOW, 77):
				return "抬头找蓝窗"
			if delivery == Delivery.VIEW_BLOCKED and _near(STREET_LOOKOUT, 65):
				return "看清月亮木牌"
			if apples == Apples.FINISHED and night == Night.WAITING and _near(APPLE_STALL_SPOT, 56):
				return "和小熊说话"
			if apples == Apples.PLANK_CARRIED and _near(DRAIN_SPOT, 40):
				return "铺上木板"
			if _near(APPLE_CART_SPOT, 17):
				if apples == Apples.PLANK_DOWN and not cart_moving:
					return "请小熊推车"
				if apples == Apples.DOOR_OPEN:
					return "看看苹果车"
			if delivery == Delivery.DELIVERED and _near(STREET_SERVICE_DOOR, 38):
				if night == Night.CARRYING:
					return "看看巷口"
				return "查看小门" if apples == Apples.WAITING else "从小门进后院"
		Room.ATTIC:
			if _near(Vector2(130, 486), 85):
				return "回到街面"
			if _near(MAPLE, 90):
				return "和枫叶说话"
			if opened_window and _near(WINDOW, 72):
				return "走到屋顶"
		Room.ROOF:
			if night == Night.SITED and _near(LANTERN_HOOK, 62):
				return "挂上灯笼"
			if _near(Vector2(190, 470), 84):
				return "回到阁楼"
			if bell_rung and _near(MARKET_STAIRS, 55):
				return "回到集市"
		Room.BLUE_WINDOW_ROOF:
			if _near(BACK_LANE_DOOR, 42):
				return "回到集市"
			if apples == Apples.DOOR_OPEN and _near(SPARE_PLANK_SPOT, 52):
				return "捡起木板"
			if not gate_open and absf(_local_cat().x - DELIVERY_GATE_X) < 65:
				return "查看挡门"
			if delivery == Delivery.DELIVERED and _near(COURTYARD_SERVICE_DOOR, 47):
				return "查看小门" if apples == Apples.WAITING else "从小门回集市"
			if gate_open and apples == Apples.WAITING and _near(BEAR_WINDOW, 54):
				return "把信交给小熊" if delivery == Delivery.WINDOW_FOUND else "和小熊说话"
	return ""


func interact() -> bool:
	var action := interact_hint()
	match action:
		"进入阁楼":
			_enter(Room.ATTIC, Vector2(208, 486))
			if not met_maple:
				town.journal.update_task(MAIN, "去纸箱旁找枫叶")
		"回到街面":
			_enter(Room.STREET, STREET_WINDOW)
		"和枫叶说话":
			if night == Night.SAW_ENTRANCE:
				night = Night.SITED
				lantern_hook.show()
				town.journal.update_task(LANTERN, "去屋顶外檐挂灯笼")
				town._say(town.Speaker.MAPLE, "我从外檐往下看，整条街都亮堂了，就巷口那块儿黑着。")
				return true
			if night >= Night.LIT:
				town._say(town.Speaker.MAPLE, "嗯，这儿看得清了。小家伙总算肯往前挪了。")
				return true
			if night == Night.HUNG:
				town._say(town.Speaker.MAPLE, "亮是亮了，可巷口还是黑的呀。")
				return true
			if night == Night.SITED:
				town._say(town.Speaker.MAPLE, "外檐有个空钩子，去年我在那儿挂过灯。")
				return true
			if bell_rung:
				town._say(town.Speaker.MAPLE, "铃一响，我趴在窗台上，连胡子都跟着颤了一下。")
				return true
			if not met_maple:
				met_maple = true
				maple.play(&"peek")
				town.journal.update_task(MAIN, "从木箱跳上窗台，拨开右侧窗户")
			town._say(town.Speaker.MAPLE, "你也没听见铃声？刚才屋顶上“咔”的一声，就没动静了。")
		"走到屋顶":
			_enter(Room.ROOF, Vector2(263, 470))
			if not roof_visited:
				roof_visited = true
				town.journal.update_task(MAIN, "解开屋顶上卡住铃绳的两处地方")
				_add_rope_tasks()
		"回到阁楼":
			_enter(Room.ATTIC, Vector2(1100, 367))
		"沿木梯上屋顶":
			_enter(Room.ROOF, MARKET_STAIRS - Vector2(64, 0))
		"回到集市":
			var from_roof := room == Room.ROOF
			var street_spawn := MARKET_STAIRS_FOOT if from_roof else Vector2(480, 471)
			_enter(Room.STREET, street_spawn)
			if from_roof and not finished:
				town.journal.update_task(MAIN, "沿石板街往左走，到点心摊找熊猫")
		"和熊猫说话":
			if not finished:
				_finish_market(true)
				town.save_checkpoint(ChapterSave.Checkpoint.MARKET_OPENED)
			if apples == Apples.AT_MARKET:
				_finish_apples(true)
				town.save_checkpoint(ChapterSave.Checkpoint.APPLES_DELIVERED)
				town._say(town.Speaker.PANDA, "苹果来喽！小熊说这是今年头一篮，分给赶集的街坊们。")
			elif night == Night.LIT:
				_finish_lantern_chapter()
				town.save_checkpoint(ChapterSave.Checkpoint.MARKET_LIT)
				town._say(town.Speaker.PANDA, "小鼠也来了。羊羊，这儿！给你那盘一直搁锅上温着呢。")
			elif night == Night.FINISHED:
				town._say(town.Speaker.PANDA, "慢点儿吃啊，底下那块还烫着。")
			elif night == Night.HUNG:
				town._say(town.Speaker.PANDA, "我这儿能看见灯笼，可拐角怎么还黑乎乎的？")
			elif apples == Apples.FINISHED:
				town._say(town.Speaker.PANDA, "尝一块？刚切的。咦，巷口那盏灯怎么还没亮？")
			else:
				town._say(town.Speaker.PANDA, "一听这动静就知道是你。头一盘给你留着呢，忙完赶紧过来啊。")
		"和兔子说话":
			_talk_to_rabbit()
		"吃点心":
			town.show_market_ending()
		"抬头找蓝窗":
			delivery = Delivery.VIEW_BLOCKED
			town.journal.update_task(LETTER, "换个高处，看清蓝窗边的木牌")
			town._say(town.Speaker.YANGYANG, "有扇蓝窗！唔，屋檐把牌子挡住了一半……", INVITATION)
		"看清月亮木牌":
			delivery = Delivery.WINDOW_FOUND
			back_lane_sign.show()
			town.journal.update_task(LETTER, "穿过集市拱门，去里面的蓝窗")
			town._say(town.Speaker.YANGYANG, "月牙尖上也缺了一角！就是这家，拱门后头那扇蓝窗！", BLUE_WINDOW_CLOSED)
		"穿过拱门":
			_enter(Room.BLUE_WINDOW_ROOF, Vector2(242, BACK_LANE_DOOR.y))
			if delivery == Delivery.WINDOW_FOUND:
				town.journal.update_task(LETTER, "找路去二楼的蓝窗")
		"查看挡门":
			town.journal.update_task(LETTER, "找出挡门的开法")
			town._say(town.Speaker.YANGYANG, "门底下留了条缝……咦，这根铜线连着哪儿？")
		"把信交给小熊", "和小熊说话":
			if room == Room.STREET:
				night = Night.CARRYING
				town.cat.set_carrying_lantern(true)
				town.journal.update_task(LANTERN, "拿着灯笼去看看巷口")
				town._say(town.Speaker.BEAR, "你看巷口，那条小尾巴探出来三回了，还是不敢过来。我这盏灯你拿去吧。")
			else:
				_talk_to_bear()
		"看看巷口":
			night = Night.SAW_ENTRANCE
			town.journal.update_task(LANTERN, "去阁楼问枫叶哪里能挂灯")
			town._say(town.Speaker.YANGYANG, "站在摊子这儿看，拐角正好把巷口挡住了。")
		"挂上灯笼":
			night = Night.HUNG
			town.cat.set_carrying_lantern(false)
			rooftop_lantern.show()
			_play_effect(LANTERN_SOUND)
			town.journal.update_task(LANTERN, "从外檐下跳，看看灯光照向哪里")
			town._say(town.Speaker.YANGYANG, "灯倒是亮了，可全照天上去了。")
		"查看小门":
			if room == Room.STREET:
				town._say(town.Speaker.YANGYANG, "从里头闩上了……门缝吹出来的风，一股苹果味儿。")
			else:
				town._say(town.Speaker.YANGYANG, "拉线绕到楼梯上头去了。刚才在窗台上，好像能看见另一头。")
		"从小门进后院":
			_enter(Room.BLUE_WINDOW_ROOF, COURTYARD_SERVICE_DOOR - Vector2(52, 0))
		"从小门回集市":
			_enter(Room.STREET, STREET_SERVICE_DOOR - Vector2(47, 0))
		"看看苹果车":
			town.journal.update_task(APPLES, "找一块能盖住排水沟的木板")
			town._say(town.Speaker.BEAR, "我一步就跨过了这条沟。回头一看，好家伙，车轮还卡在沟里呢！")
		"捡起木板":
			apples = Apples.PLANK_CARRIED
			spare_plank.hide()
			town.cat.set_carrying_plank(true)
			town.journal.update_task(APPLES, "把木板带到小门外的排水沟")
		"铺上木板":
			_lower_drain_plank(true)
		"请小熊推车":
			_send_apple_cart()
		_: return false
	return true


func _add_rope_tasks() -> void:
	town.journal.add_task(CLIP, "晾衣架上的绳圈", "跳上木桥，拨掉夹住绳圈的木夹")
	town.journal.add_task(HATCH, "格栅里的绳头", "贴着地面钻过格栅，掀开木挡板")


func _finish_market(animate_rabbit: bool) -> void:
	finished = true
	town.journal.complete_task(MAIN, "铃绳两头都松开了，拉环垂了下来。羊羊一拉，铃声从屋顶一路传到石板街。摊主们终于等到了开张的信号。")
	delivery_decor.show()
	rabbit.show()
	if not animate_rabbit:
		rabbit_ready = true
		return

	var destination := rabbit.position
	rabbit.position = destination + Vector2(-111, -13)
	rabbit.flip_h = true
	rabbit.modulate.a = 0.0
	var arrival := create_tween()
	arrival.tween_property(rabbit, "modulate:a", 1.0, 0.18)
	var origin := rabbit.position
	arrival.tween_method(func(progress: float) -> void:
		rabbit.position = origin.lerp(destination, progress)
		rabbit.position.y -= absf(sin(progress * PI * 3.0)) * 11.0
	, 0.0, 1.0, 1.15)
	arrival.tween_callback(func() -> void:
		rabbit.flip_h = false
		rabbit_ready = true)


func _talk_to_rabbit() -> void:
	match delivery:
		Delivery.WAITING:
			delivery = Delivery.INVITED
			town.journal.add_task(LETTER, DELIVERY_TITLE, "往街面右边走，找挂着月亮木牌的蓝窗")
			town._say(town.Speaker.RABBIT, "羊羊，能帮我把最后这封邀请函送给小熊吗？他住二楼，听不见我敲门。窗边挂着块月牙牌。", INVITATION)
		Delivery.INVITED:
			town._say(town.Speaker.RABBIT, "把信翻过来瞧瞧。我把那块月牙牌画在背面了。", INVITATION)
		Delivery.VIEW_BLOCKED:
			town._say(town.Speaker.RABBIT, "我站在街上看不清。那块石窗台倒是比我高得多。")
		Delivery.WINDOW_FOUND:
			town._say(town.Speaker.RABBIT, "找到啦？从集市拱门往里走，就是那排房子。")
		Delivery.DELIVERED:
			town._say(town.Speaker.RABBIT, "送到啦？那我就放心了。今儿就数这封信最费劲。")


func _talk_to_bear() -> void:
	if delivery == Delivery.DELIVERED:
		town._say(town.Speaker.BEAR, "这篮苹果随便挑！哎，左边那个留给兔子啊，她爱吃酸的。")
		return
	_finish_delivery()
	_play_effect(WINDOW_SOUND)
	town.save_checkpoint(ChapterSave.Checkpoint.LETTER_DELIVERED)
	bear.texture = preload("res://assets/market/delivery/bear-receiving.png")
	get_tree().create_timer(2.0, false).timeout.connect(func() -> void:
		bear.texture = preload("res://assets/market/delivery/bear-idle.png"))
	town._say(town.Speaker.BEAR, "哎哟，信都送到二楼来了！我这车苹果早装好了，偏偏楼下门只开这么一条缝。")


func _finish_delivery() -> void:
	delivery = Delivery.DELIVERED
	blue_window.texture = preload("res://assets/market/delivery/blue-window-open.png")
	distant_window.texture = blue_window.texture
	bear.show()
	town.journal.complete_task(LETTER, "兔子还剩一封画着月亮的邀请函。穿过拱门，羊羊在小院二楼认出了同样的月亮。蓝窗推开，小熊接过了信，窗边还摆着一篮红苹果。")
	town.journal.add_task(APPLES, APPLES_TITLE, "帮小熊打开楼下的小门")
	courtyard_service_door.show()


func _open_service_door() -> void:
	apples = Apples.DOOR_OPEN
	for door in closed_service_doors:
		door.hide()
	for door in ajar_service_doors:
		door.show()
	service_bolt.rotation = -0.7
	apple_route.show()
	bear.hide()
	apple_cart.show()
	town.journal.update_task(APPLES, "从小门出去，看看小熊的苹果车")


func _lower_drain_plank(animate: bool) -> void:
	apples = Apples.PLANK_DOWN
	town.cat.set_carrying_plank(false)
	spare_plank.hide()
	drain_plank.show()
	if animate:
		_play_effect(GATE_SOUND)
	town.journal.update_task(APPLES, "回小门边，叫小熊推车过来")


func _send_apple_cart() -> void:
	cart_moving = true
	town._say(town.Speaker.BEAR, "羊羊，往边上靠靠！苹果要是滚下来，接住就归你！")
	var start := apple_cart.position.x
	var destination := APPLE_STALL_SPOT.x - cart_bear.position.x
	var travel := destination - start
	cart_bear.play(&"bear_push")
	var trip := create_tween()
	trip.tween_method(func(progress: float) -> void:
		# Brake over the final 0.4 seconds, slowing legs and wheels together.
		var brake := clampf((progress * 3.0 - 2.6) / 0.4, 0.0, 1.0)
		cart_bear.speed_scale = 1.0 - brake
		progress = (progress * 3.0 - 0.2 * brake * brake) / 2.8
		apple_cart.position.x = lerpf(start, destination, progress)
		for wheel in cart_wheels:
			wheel.rotation = travel * progress / 8.0
	, 0.0, 1.0, 3.0)
	trip.tween_callback(_bring_apples_to_market)


func _bring_apples_to_market() -> void:
	apples = Apples.AT_MARKET
	cart_moving = false
	cart_bear.pause()
	cart_bear.frame = 2
	apple_cart.position = APPLE_STALL_SPOT - Vector2(cart_bear.position.x, 0)
	bear.hide()
	window_apples.hide()
	town.journal.update_task(APPLES, "去点心摊找熊猫")


func _finish_apples(animate_evening: bool) -> void:
	apples = Apples.FINISHED
	if animate_evening:
		var sunset := create_tween()
		sunset.tween_property(evening_tint, "color", Color("#e1c7bc"), 2.4).set_trans(Tween.TRANS_SINE)
		sunset.tween_property(evening_tint, "color", EVENING_COLOR, 3.6).set_trans(Tween.TRANS_SINE)
	else:
		evening_tint.color = EVENING_COLOR
	town.journal.complete_task(APPLES, "小熊的车装满了苹果，车轮却过不了门前的水沟。羊羊找来木板铺在沟上。车轮咕噜咕噜滚过小门，苹果赶在天黑前到了集市。")
	town.journal.add_task(LANTERN, LANTERN_TITLE, "去苹果篮旁找小熊")


func _turn_lantern_reflector() -> void:
	_play_effect(LANTERN_SOUND)
	reflector_step += 1
	if reflector_step == 1:
		roof_light.rotation = -PI / 2.0
		town._say(town.Speaker.YANGYANG, "全照墙上了，巷口还是暗的。")
	else:
		roof_light.rotation = 0.0
		_light_market(true)
		town._say(town.Speaker.YANGYANG, "这回亮了！巷口有条小尾巴在动呢。")


func _light_market(animate_guest: bool) -> void:
	night = Night.LIT
	street_lantern.show()
	# The mouse has left the rooftop hatch for the lit lane.
	mouse.hide()
	lantern_guest_pending = animate_guest
	if not animate_guest:
		lantern_guest.show()
	town.journal.update_task(LANTERN, "回集市找熊猫")


func _finish_lantern_chapter() -> void:
	night = Night.FINISHED
	ending_treat.show()
	town.journal.complete_task(LANTERN, "天暗下来了，巷口却还黑着。羊羊叼着灯笼跑了一趟，暖光终于照亮了石板路。忙了一整天，熊猫还给羊羊留着点心。")


func _welcome_lantern_guest() -> void:
	lantern_guest_pending = false
	var destination := lantern_guest.position
	var origin := Vector2(STREET_SERVICE_DOOR.x - 18, destination.y)
	lantern_guest.position = origin
	lantern_guest.flip_h = origin.x > destination.x
	lantern_guest.show()
	var crossing := create_tween()
	crossing.tween_method(func(progress: float) -> void:
		lantern_guest.position = origin.lerp(destination, progress)
		lantern_guest.position.y -= absf(sin(progress * PI * 8.0)) * 5.0
	, 0.0, 1.0, 4.3)


func swat() -> bool:
	var action := swat_hint()
	match action:
		"拨开侧窗":
			opened_window = true
			window_sprite.texture = preload("res://assets/market/window_open.png")
			_play_effect(WINDOW_SOUND)
			town.journal.update_task(MAIN, "穿过侧窗，到晾衣架屋顶")
		"拨掉木夹":
			clip_free = true
			var falling_clip := create_tween().set_parallel()
			falling_clip.tween_property(clip, "position", clip.position + Vector2(34, 68), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			falling_clip.tween_property(clip, "rotation", 1.15, 0.34)
			falling_clip.finished.connect(clip.hide)
			rope.texture = preload("res://assets/market/rope_loose.png")
			rope.offset.x = -rope.texture.get_width() / 2.0
			rope.rotation = -0.09
			create_tween().tween_property(rope, "rotation", 0.0, 0.65).set_trans(Tween.TRANS_SINE)
			town.journal.complete_task(CLIP, CLIP_COMPLETE)
			_check_rope()
		"掀开挡板":
			hatch_free = true
			hatch.texture = preload("res://assets/market/hatch_open.png")
			hatch.offset = Vector2(-69, -156)
			mouse.position.y -= 23.0
			mouse.play(&"peek")
			town._say(town.Speaker.MOUSE, "抓住啦！别拽别拽，等我尾巴抽出来……好了！")
			town.journal.complete_task(HATCH, HATCH_COMPLETE)
			_check_rope()
		"拨动拉环":
			_ring_bell()
		"推木箱":
			_push_delivery_crate()
		"拨开小门插销":
			_open_service_door()
			_play_effect(BOLT_SOUND)
			town._say(town.Speaker.YANGYANG, "楼下“咔哒”一声，小门开啦！")
		"拨动灯罩":
			_turn_lantern_reflector()
		_: return false
	return true


func _can_push_crate() -> bool:
	var cat := _local_cat()
	var crate_x := delivery_crate.position.x - BLUE_ROOF_X
	var facing := -1.0 if town.cat.sprite.flip_h else 1.0
	var distance := (crate_x - cat.x) * facing
	var target := crate_x + CRATE_STEP * facing
	return town.cat.is_on_floor() and absf(cat.y - BACK_LANE_DOOR.y) < 12.0 \
		and distance > 25.0 and distance < 58.0 \
		and target >= CRATE_MIN_X and target <= CRATE_MAX_X


func _push_delivery_crate() -> void:
	var direction := -1.0 if town.cat.sprite.flip_h else 1.0
	_play_effect(CRATE_SOUND)
	crate_moving = true
	_update_pressure_plate()
	var crate_slide := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	crate_slide.tween_property(delivery_crate, "position:x", delivery_crate.position.x + direction * CRATE_STEP, 0.19)
	crate_slide.tween_callback(func() -> void:
		crate_moving = false
		_update_pressure_plate())


func _plate_pressed() -> bool:
	if not crate_moving and is_equal_approx(delivery_crate.position.x, BLUE_ROOF_X + PRESSURE_PLATE_X):
		return true
	return room == Room.BLUE_WINDOW_ROOF and town.cat.is_on_floor() \
		and absf(_local_cat().y - BACK_LANE_DOOR.y) < 8.0 \
		and absf(_local_cat().x - PRESSURE_PLATE_X) < 31.0


func _physics_process(_delta: float) -> void:
	if room == Room.BLUE_WINDOW_ROOF:
		var pressed := _plate_pressed()
		if pressed != gate_open:
			_update_pressure_plate()
			_set_delivery_gate(pressed, true)


func _update_pressure_plate() -> void:
	var pressed := _plate_pressed()
	pressure_plate.position.y = 469 if pressed else 464
	pressure_plate.default_color = Color("#dfc064") if pressed else Color("#956b35")


func _set_delivery_gate(open: bool, animate: bool) -> void:
	gate_open = open
	var height := -DELIVERY_GATE_LIFT if open else 0.0
	if gate_motion and gate_motion.is_running():
		gate_motion.kill()
	var collision := delivery_gate.get_child(0) as CollisionShape2D
	if not animate:
		gate_slats.position.y = height
		collision.set_deferred("disabled", open)
		return

	_play_effect(GATE_SOUND)
	collision.set_deferred("disabled", false)
	gate_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var duration := 0.20 if open else 0.30
	gate_motion.tween_property(gate_slats, "position:y", height, duration).set_trans(Tween.TRANS_SINE)
	if open:
		gate_motion.tween_callback(func() -> void: collision.set_deferred("disabled", true))


func should_crawl() -> bool:
	if room != Room.ROOF:
		return false
	var point := _local_cat()
	return point.x > 650.0 and point.x < 800.0 and point.y > 456.0


func _check_rope() -> void:
	_update_rope_illustration()
	if not clip_free or not hatch_free:
		return

	var reel := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reel.tween_interval(0.18)
	reel.tween_method(_reel_rope, 0.0, 1.0, 0.46)
	reel.tween_callback(_show_released_ring)
	reel.tween_method(_lower_ring, 0.1, 1.0, 0.52)
	reel.tween_property(ring, "rotation", -0.10, 0.13)
	reel.tween_property(ring, "rotation", 0.055, 0.13)
	reel.tween_property(ring, "rotation", 0.0, 0.12)
	reel.tween_callback(_make_ring_ready)


func _reel_rope(progress: float) -> void:
	var attachment := Vector2(1040, 235)
	var remaining := 1.0 - progress
	for strand in [upper_rope, lower_rope, rope_tail]:
		strand.position = Vector2(ROOF_X, 0.0) + attachment * progress
		strand.scale = Vector2.ONE * maxf(remaining, 0.001)
	rope.position = Vector2(ROOF_X, 0.0) + Vector2(528, 348).lerp(attachment, progress)
	rope.scale = Vector2.ONE * (38.0 / preload("res://assets/market/rope_tight.png").get_width()) * remaining


func _show_released_ring() -> void:
	for sprite in [upper_rope, lower_rope, rope_tail, rope]:
		sprite.hide()
	_lower_ring(0.1)
	ring.rotation = 0.19
	ring.show()


func _lower_ring(progress: float) -> void:
	# Reveal more rope above the wooden ring without stretching the ring itself.
	var texture_size := ring.texture.get_size()
	var visible_height := maxf(texture_size.y * progress, texture_size.x)
	ring.region_rect = Rect2(0.0, texture_size.y - visible_height, texture_size.x, visible_height)


func _make_ring_ready() -> void:
	ring_ready = true
	town.journal.update_task(MAIN, "到外檐下方，拨动已经垂下的拉环")


func _ring_bell() -> void:
	preload("res://game/collection/collection.gd").new().earn("bell")
	_open_market()
	town.journal.update_task(MAIN, "集市开张了！回街面找熊猫")
	bell_audio.stream = _bell_sound()
	bell_audio.play()
	var swing := create_tween()
	for angle in [0.19, -0.16, 0.10, -0.06, 0.0]:
		swing.tween_property(bell, "rotation", angle, 0.18).set_trans(Tween.TRANS_SINE)
	town._say(town.Speaker.YANGYANG, "响啦！听，楼下热闹起来了！")


func _open_market() -> void:
	bell_rung = true
	opening_decor.show()
	market_stairs.show()


func _enter(target: Room, spawn: Vector2) -> void:
	room = target
	var x := _room_x()
	get_viewport().canvas_transform = Transform2D(0.0, Vector2(-x, 0))
	town.cat.position = spawn + Vector2(x, 0)
	town.cat.velocity = Vector2.ZERO
	update_street_camera()
	town.dialogue_panel.hide()
	if room == Room.STREET and lantern_guest_pending:
		_welcome_lantern_guest()


func update_street_camera() -> void:
	if room == Room.STREET:
		var shift := clampf(town.cat.position.x - 935.0, 0.0, STREET_WIDTH - 1280.0)
		get_viewport().canvas_transform = Transform2D(0.0, Vector2(-shift, 0))


func _room_x() -> float:
	match room:
		Room.ATTIC: return ATTIC_X
		Room.ROOF: return ROOF_X
		Room.BLUE_WINDOW_ROOF: return BLUE_ROOF_X
		_: return 0.0


func _local_cat() -> Vector2:
	return town.cat.position - Vector2(_room_x(), 0)


func _near(point: Vector2, distance := 61.0) -> bool:
	var cat_position := _local_cat()
	return absf(cat_position.x - point.x) < distance and absf(cat_position.y - point.y) < 23.0


func _sprite(name: String, at: Vector2, width: float, parent: Node = self) -> Sprite2D:
	var texture: Texture2D = load("res://assets/market/" + name)
	var image := Sprite2D.new()
	image.texture = texture
	image.centered = false
	image.position = at
	image.scale = Vector2.ONE * (width / texture.get_width())
	parent.add_child(image)
	return image


func _peek(name: String, at: Vector2, size: float) -> AnimatedSprite2D:
	var actor := AnimatedSprite2D.new()
	actor.sprite_frames = SpriteFrames.new()
	actor.sprite_frames.add_animation(&"peek")
	actor.sprite_frames.set_animation_speed(&"peek", 6)
	actor.sprite_frames.set_animation_loop(&"peek", false)
	for i in 5:
		actor.sprite_frames.add_frame(&"peek", load("res://assets/market/%s_%d.png" % [name, i]))
	actor.animation = &"peek"
	actor.position = at
	actor.scale = Vector2.ONE * size
	add_child(actor)
	return actor


func _room_floor(x: float, y: float) -> void:
	town._solid(Vector2(x + 640, y + 31), Vector2(1280, 62))
	var left := 108.0 if x==ATTIC_X else 154.0
	town._solid(Vector2(x + left/2, 274), Vector2(left, 548))
	town._solid(Vector2(x + 1244, 274), Vector2(72, 548))


func _build_attic() -> void:
	var x := ATTIC_X
	_sprite("attic.jpg", Vector2(x, 0), 1280)
	_room_floor(x, 486)
	_sprite("box_back.png", Vector2(x + 595, 400), 143)
	maple = _peek("maple", Vector2(x + 667, 394), 0.36)
	_sprite("box_front.png", Vector2(x + 595, 400), 143)
	_window_view("rooftop.jpg", Rect2(20, 42, 290, 440), Rect2(x + 1096, 186, 93, 136), self)
	window_sprite = _sprite("window_closed.png", Vector2(x + 1058, 147), 170)
	window_sprite.scale.y *= 1.87
	town._picture(preload("res://assets/market/crate.png"), Vector2(x + 927, 419), 102, self)
	town._platform(Vector2(x + 936, 430), x + 1020)
	town._platform(Vector2(x + 1076, 367), x + 1209)
	town.portraits[town.Speaker.MAPLE] = town._portrait(
		preload("res://assets/market/maple_4.png"), Rect2(54, 17, 142, 142))


func _build_roof() -> void:
	var x := ROOF_X
	_sprite("rooftop.jpg", Vector2(x, 0), 1280)
	_room_floor(x, 470)
	_sprite("bridge.png", Vector2(x + 302, 363), 254)
	town._platform(Vector2(x + 335, 405), x + 535)
	_sprite("rack.png", Vector2(x + 453, 319), 153)
	upper_rope = _rope_line()
	lower_rope = _rope_line()
	rope = _sprite("rope_tight.png", Vector2(x + 528, 348), 38)
	rope.offset.x = -rope.texture.get_width() / 2.0
	clip = _sprite("clip.png", Vector2(x + 505, 375), 47)
	clip.rotation = -0.25

	var grate := _sprite("grate.png", Vector2(x + 675, 380), 105)
	grate.scale.y *= 1.38
	town._solid(Vector2(x + 727, 376), Vector2(98, 135))
	mouse = _peek("mouse", Vector2(x + 822, 419), 0.27)
	hatch = _sprite("hatch_closed.png", Vector2(x + 793, 443), 67)
	rope_tail = _rope_line()
	_update_rope_illustration()
	town.portraits[town.Speaker.MOUSE] = town._portrait(
		preload("res://assets/market/mouse_4.png"), Rect2(62, 15, 142, 142))

	_sprite("eave.png", Vector2(x + 928, 344), 222)
	town._platform(Vector2(x + 947, 364), x + 1132)
	_sprite("bracket.png", Vector2(x + 1012, 104), 114)
	ring = _sprite("pull.png", Vector2(x + 1042, 219), 48)
	ring.offset.x = -ring.texture.get_width() / 2.0
	ring.region_enabled = true
	ring.hide()
	bell = _sprite("bell.png", Vector2(x + 1038, 148), 77)
	bell.offset = Vector2(-bell.texture.get_width() / 2.0, -32)
	_build_market_stairs()


func _build_market_stairs() -> void:
	market_stairs.position = Vector2(ROOF_X, 0) + MARKET_STAIRS
	add_child(market_stairs)
	var opening := Polygon2D.new()
	opening.polygon = PackedVector2Array([
		Vector2(-29, -8), Vector2(23, -8), Vector2(32, 13), Vector2(-21, 13),
	])
	opening.color = Color("#463127")
	market_stairs.add_child(opening)
	var left := Vector2(-20, -14)
	var right := Vector2(17, -14)
	var descent := Vector2(-12, 99)
	for step in 6:
		var offset := descent * (0.15 + step * 0.155)
		_stair_wood(market_stairs, left + offset, right + offset, 8.0)
	_stair_wood(market_stairs, left, left + descent, 9.0)
	_stair_wood(market_stairs, right, right + descent, 9.0)

	var sign: PanelContainer = town._panel(market_stairs, Vector2(-108, -105), Color("#fff4dd"))
	var label := Label.new()
	label.text = "回到集市 ↓"
	label.add_theme_color_override("font_color", BROWN)
	sign.add_child(label)
	market_stairs.hide()


func _stair_wood(parent: Node2D, from: Vector2, to: Vector2, width: float) -> void:
	var plank := Line2D.new()
	plank.points = PackedVector2Array([from, to])
	plank.width = width
	plank.default_color = Color("#513522")
	plank.antialiased = true
	parent.add_child(plank)
	var face := Line2D.new()
	face.points = plank.points
	face.width = width - 3.0
	face.default_color = Color("#c39160")
	face.antialiased = true
	plank.add_child(face)


func _rope_line() -> Line2D:
	var rope_line := Line2D.new()
	rope_line.position.x = ROOF_X
	rope_line.width = 8.0
	rope_line.default_color = Color("#563725")
	rope_line.antialiased = true
	rope_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	rope_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(rope_line)
	var highlight := rope_line.duplicate() as Line2D
	highlight.position = Vector2(0, -0.7)
	highlight.width = 4.5
	highlight.default_color = Color("#d7a36b")
	rope_line.add_child(highlight)
	return rope_line


func _rope_curve(line: Line2D, knots: Array[Vector2]) -> void:
	var curve := Curve2D.new()
	for i in knots.size():
		var tangent := Vector2.ZERO
		if i > 0 and i < knots.size() - 1:
			tangent = (knots[i + 1] - knots[i - 1]) * 0.16
		curve.add_point(knots[i], -tangent, tangent)
	line.points = curve.get_baked_points()
	var highlight := line.get_child(0) as Line2D
	highlight.points = line.points


func _update_rope_illustration() -> void:
	if clip_free:
		_rope_curve(upper_rope, [Vector2(1040, 235), Vector2(905, 275), Vector2(692, 329), Vector2(570, 305), Vector2(528, 348)])
	else:
		_rope_curve(upper_rope, [Vector2(1040, 235), Vector2(918, 268), Vector2(703, 278), Vector2(565, 294), Vector2(528, 348)])
	if hatch_free:
		_rope_curve(lower_rope, [Vector2(537, 460), Vector2(607, 465), Vector2(695, 460), Vector2(779, 464), Vector2(825, 461)])
		_rope_curve(rope_tail, [Vector2(825, 461), Vector2(855, 465), Vector2(878, 460), Vector2(892, 464)])
	else:
		_rope_curve(lower_rope, [Vector2(537, 460), Vector2(603, 465), Vector2(688, 453), Vector2(766, 454), Vector2(825, 449)])
		_rope_curve(rope_tail, [Vector2(827, 451), Vector2(850, 458), Vector2(869, 463)])


func _build_street() -> void:
	add_child(street_door)
	var door_leaf := Polygon2D.new()
	door_leaf.polygon = PackedVector2Array([Vector2(1091,114),Vector2(1149,124),Vector2(1147,191),Vector2(1091,194)])
	door_leaf.color = Color("#79563c")
	street_door.add_child(door_leaf)
	for y in [130,150,170]: _stair_wood(street_door,Vector2(1095,y),Vector2(1146,y+2),3)
	street_door.hide()
	var sill: StaticBody2D = town._solid(Vector2(1142, STREET_WINDOW.y + 4), Vector2(146, 8), true)
	sill.add_to_group(&"drop_through")
	street_sill = sill.get_child(0) as CollisionShape2D
	street_sill.disabled = true
	add_child(opening_decor)
	_sprite("flags.png", Vector2(242, 254), 166, opening_decor)
	_sprite("panda.png", Vector2(303, 349), 98, opening_decor)
	_sprite("counter.png", Vector2(259, 405), 150, opening_decor)
	_sprite("pastries.png", Vector2(306, 414), 42, opening_decor)
	ending_treat = _sprite("pastries.png", Vector2(358, 414), 32, opening_decor)
	ending_treat.hide()
	var left := MARKET_STAIRS_FOOT + Vector2(-16, 0)
	var right := MARKET_STAIRS_FOOT + Vector2(16, 0)
	var rise := Vector2(0, -232)
	for rung in 10:
		var offset := rise * (0.07 + rung * 0.10)
		_stair_wood(opening_decor, left + offset, right + offset, 7.0)
	_stair_wood(opening_decor, left, left + rise, 9.0)
	_stair_wood(opening_decor, right, right + rise, 9.0)
	opening_decor.hide()
	town.portraits[town.Speaker.PANDA] = town._portrait(
		preload("res://assets/market/panda.png"), Rect2(74, 0, 258, 258))


func _window_view(asset: String, source: Rect2, opening: Rect2, parent: Node) -> Sprite2D:
	var inset := _sprite(asset, opening.position, opening.size.x, parent)
	inset.region_enabled = true
	inset.region_rect = source
	inset.scale = opening.size / source.size
	return inset


func _build_delivery() -> void:
	add_child(delivery_decor)
	rabbit = _sprite("delivery/rabbit-idle.png", RABBIT, 60, delivery_decor)
	rabbit.position += Vector2(-30, -rabbit.texture.get_height() * rabbit.scale.y)
	rabbit.hide()
	var recess := Polygon2D.new()
	recess.polygon = PackedVector2Array([Vector2(19,14), Vector2(63,14), Vector2(63,55), Vector2(19,55)])
	recess.color = Color("#645044")
	recess.position = Vector2(1799,205)
	add_child(recess)
	distant_window = _sprite("delivery/blue-window-closed.png", recess.position, 86, self)
	distant_window.modulate = Color("#e2d4bf")
	delivery_decor.hide()

	back_lane_sign = town._panel(self, Vector2(373, 305), Color("#fff4dd"))
	var sign := Label.new()
	sign.text = "蓝窗后院 ↑"
	sign.add_theme_color_override("font_color", BROWN)
	back_lane_sign.add_child(sign)
	back_lane_sign.hide()

	var x := BLUE_ROOF_X
	_sprite("delivery/courtyard.jpg", Vector2(x, 0), 1280)
	_room_floor(x, BACK_LANE_DOOR.y)
	town._solid(Vector2(x + (BLUE_ROOF_WALL_X + 1280.0) / 2.0, 274), Vector2(1280.0 - BLUE_ROOF_WALL_X, 548))

	# The lower painted window stays on the ground floor. The blue window
	# sits above it at the top of the exterior landings.
	var casement := Node2D.new()
	casement.transform = Transform2D(Vector2(1, 0.13), Vector2.DOWN, Vector2(x + 1027, 148))
	add_child(casement)
	var window_interior := Polygon2D.new()
	window_interior.polygon = PackedVector2Array([
		Vector2(17, 3), Vector2(72, 3), Vector2(72, 90), Vector2(17, 90),
	])
	window_interior.color = Color("#524036")
	casement.add_child(window_interior)
	bear = _sprite("delivery/bear-idle.png", Vector2(16, 27), 45, casement)
	bear.hide()
	window_apples = _sprite("delivery/apple-basket.png", Vector2(54, 62), 19, casement)
	blue_window = _sprite("delivery/blue-window-closed.png", Vector2.ZERO, 96, casement)
	# The background already includes the tile awning.
	blue_window.region_enabled = true
	blue_window.region_rect = Rect2(0, 70, 460, 265)
	blue_window.scale.y = 100.0 / blue_window.region_rect.size.y
	var walkway := _sprite("delivery/wooden-platform.png", Vector2(x + 779, 394), 251)
	walkway.scale.y = 0.43
	town._platform(Vector2(x + 799, 447), x + 813)
	town._platform(Vector2(x + 825, 425), x + 842)
	town._platform(Vector2(x + 861, 395), x + BLUE_ROOF_WALL_X)
	_build_upper_landing(Vector2(916, 326))
	_build_upper_landing(Vector2(954, BEAR_WINDOW.y))
	_build_delivery_gate()
	_build_service_shortcut()

	town.portraits[town.Speaker.RABBIT] = town._portrait(rabbit.texture, Rect2(35, 90, 178, 178))
	town.portraits[town.Speaker.BEAR] = town._portrait(bear.texture, Rect2(105, 0, 212, 212))


func _build_service_shortcut() -> void:
	_build_service_door(street_service_door, STREET_SERVICE_DOOR - Vector2(28, 98), 55)
	street_service_door.show()
	_build_service_door(courtyard_service_door, Vector2(BLUE_ROOF_X + 1031, 383), 69)
	var line_x := BLUE_ROOF_X + 1024
	_mechanism_line(courtyard_service_door, [
		Vector2(line_x + 18, 408), Vector2(line_x + 18, 306), Vector2(line_x, 306),
	], 3, Color("#b18b58"))
	service_bolt = _mechanism_line(courtyard_service_door, [Vector2(-5, 0), Vector2(13, 0)], 7, Color("#d6ab69"))
	service_bolt.position = Vector2(line_x, 310)
	_build_apple_route()


func _build_apple_route() -> void:
	add_child(apple_route)
	var dark := Color("#543d30")
	_mechanism_line(self, [DRAIN_SPOT + Vector2(-21, 4), DRAIN_SPOT + Vector2(21, 4)], 13, dark)
	_mechanism_line(self, [DRAIN_SPOT + Vector2(-21, -3), DRAIN_SPOT + Vector2(21, -3)], 4, Color("#aa8f74"))
	_mechanism_line(self, [DRAIN_SPOT + Vector2(-16, 6), DRAIN_SPOT + Vector2(16, 6)], 3, Color("#5e6868"))
	drain_plank.position = DRAIN_SPOT + Vector2(24, -3)
	add_child(drain_plank)
	_draw_bridge_plank(drain_plank)
	drain_plank.hide()

	spare_plank.position = Vector2(BLUE_ROOF_X + SPARE_PLANK_SPOT.x + 22, 464)
	spare_plank.rotation = 0.14
	add_child(spare_plank)
	_draw_bridge_plank(spare_plank)
	var carried_plank := Node2D.new()
	carried_plank.position = Vector2(26, 5)
	carried_plank.scale = Vector2.ONE * 1.5
	carried_plank.rotation = -0.12
	town.cat.plank_anchor.add_child(carried_plank)
	_draw_bridge_plank(carried_plank)

	apple_cart.position = APPLE_CART_SPOT
	apple_route.add_child(apple_cart)
	cart_bear.sprite_frames = SpriteFrames.new()
	var frame_durations: Array[float] = []
	town.Cat.add_animation(cart_bear.sprite_frames, &"bear_push", 6, 11.0, true, frame_durations, "market/delivery/")
	cart_bear.animation = &"bear_push"
	cart_bear.frame = 2
	cart_bear.position = Vector2(49, -41)
	cart_bear.scale = Vector2.ONE * 0.44
	_sprite("delivery/apple-basket.png", Vector2(-19, -69), 39, apple_cart)
	_mechanism_line(apple_cart, [Vector2(-24, -22), Vector2(20, -22), Vector2(25, -33), Vector2(35, -33)], 8, dark)
	for wheel_x in [-15, 15]:
		var wheel := Line2D.new()
		wheel.position = Vector2(wheel_x, -10)
		wheel.width = 5.0
		wheel.default_color = dark
		wheel.closed = true
		wheel.antialiased = true
		for segment in 14:
			wheel.add_point(Vector2.from_angle(TAU * float(segment) / 14.0) * 8.0)
		apple_cart.add_child(wheel)
		_mechanism_line(wheel, [Vector2(-7, 0), Vector2(7, 0)], 2, Color("#bd986d"))
		_mechanism_line(wheel, [Vector2(0, -7), Vector2(0, 7)], 2, Color("#bd986d"))
		cart_wheels.append(wheel)
	apple_cart.add_child(cart_bear)
	apple_route.hide()


func _draw_bridge_plank(parent: Node2D) -> void:
	_mechanism_line(parent, [Vector2(-48, 1), Vector2(2, 1)], 10, Color("#543d30"))
	_mechanism_line(parent, [Vector2(-47, -2), Vector2(2, -2)], 5, Color("#c9915e"))


func _build_lantern_chapter() -> void:
	var hook := LANTERN_HOOK + Vector2(ROOF_X, 0)
	lantern_hook = _mechanism_line(self, [
		hook + Vector2(17, -38), hook + Vector2(5, -38), hook + Vector2(5, -19),
		hook + Vector2(-6, -16), hook + Vector2(-10, -23),
	], 5, Color("#573b2a"))
	lantern_hook.hide()
	rooftop_lantern = Node2D.new()
	rooftop_lantern.position = hook + Vector2(-6, 4)
	add_child(rooftop_lantern)
	roof_light = _draw_lantern(rooftop_lantern, 97)
	roof_light.rotation = PI
	_mechanism_line(rooftop_lantern, [Vector2(14, 12), Vector2(14, 66), Vector2(3, 72)], 4, Color("#68462f"))
	rooftop_lantern.hide()

	street_lantern = Node2D.new()
	street_lantern.position = STREET_SERVICE_DOOR + Vector2(-27, -145)
	add_child(street_lantern)
	_draw_lantern(street_lantern, 137)
	street_lantern.hide()
	lantern_guest = _sprite("mouse_4.png", Vector2(905, APPLE_STALL_SPOT.y - 48), 53)
	lantern_guest.flip_h = true
	# The flipped window portrait ends at row 197. Round off the body and
	# add hind paws in texture coordinates, with soles at row 217.
	for part in [
		[Vector2(116, 182), Vector2(175, 182), 48, "#614c42"],
		[Vector2(116, 181), Vector2(175, 181), 44, "#ad9d90"],
		[Vector2(110, 184), Vector2(138, 184), 39, "#e1d4c6"],
		[Vector2(93, 207), Vector2(121, 207), 20, "#614c42"],
		[Vector2(93, 207), Vector2(121, 207), 14, "#eab29c"],
		[Vector2(150, 207), Vector2(177, 207), 20, "#614c42"],
		[Vector2(150, 207), Vector2(177, 207), 14, "#eab29c"],
	]:
		var stroke := _mechanism_line(lantern_guest, [part[0], part[1]], part[2], Color(part[3]))
		stroke.begin_cap_mode = Line2D.LINE_CAP_ROUND
		stroke.end_cap_mode = Line2D.LINE_CAP_ROUND
		stroke.show_behind_parent = true
	lantern_guest.hide()

	var carried_lantern := Node2D.new()
	carried_lantern.position = Vector2(0, 29)
	carried_lantern.scale = Vector2.ONE * 1.4
	town.cat.lantern_anchor.add_child(carried_lantern)
	_draw_lantern(carried_lantern, 0)


func _draw_lantern(parent: Node2D, reach: float) -> Polygon2D:
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([Vector2(-11, 9), Vector2(11, 9), Vector2(65, reach), Vector2(-65, reach)])
	beam.color = Color("#ffd17347")
	beam.visible = reach > 0.0
	parent.add_child(beam)
	var glass := Polygon2D.new()
	glass.polygon = PackedVector2Array([
		Vector2(-12, -10), Vector2(12, -10), Vector2(9, 11), Vector2(-9, 11),
	])
	glass.color = Color("#ffe0a0")
	parent.add_child(glass)
	var frame_color := Color("#623d29")
	_mechanism_line(parent, [Vector2(-14, -11), Vector2(14, -11)], 5, frame_color)
	_mechanism_line(parent, [Vector2(-11, 12), Vector2(11, 12)], 5, frame_color)
	_mechanism_line(parent, [Vector2(-11, -9), Vector2(-8, 11)], 3, frame_color)
	_mechanism_line(parent, [Vector2(11, -9), Vector2(8, 11)], 3, frame_color)
	_mechanism_line(parent, [Vector2(0, -11), Vector2(0, -21)], 4, frame_color)
	return beam


func _build_service_door(art: Node2D, top_left: Vector2, width: float) -> void:
	add_child(art)
	art.hide()
	var height := 470.0 - top_left.y
	var frame := Node2D.new()
	art.add_child(frame)
	var street := art == street_service_door
	# The same hinge is on opposite sides when seen from the lane and yard.
	if street:
		frame.transform = Transform2D(Vector2.LEFT, Vector2.DOWN, top_left + Vector2(width,0))
	else:
		# Follow the painted sill and wall footing, leaving the cord in world space.
		frame.transform = Transform2D(Vector2(1,0.20), Vector2(0,0.83), top_left + Vector2(4,-27))
	var opening := Polygon2D.new()
	opening.polygon = PackedVector2Array([Vector2.ZERO, Vector2(width,0),
		Vector2(width,height), Vector2(0,height)])
	opening.vertex_colors = PackedColorArray([Color("#33241c"), Color("#473325"),
		Color("#ffda90"), Color("#946d47")])
	frame.add_child(opening)
	for x in [-2.0,width+2]:
		_stair_wood(frame,Vector2(x,0),Vector2(x,height),9)
	_stair_wood(frame,Vector2(-7,1),Vector2(width+7,1),11)
	_stair_wood(frame,Vector2(-4,height-1),Vector2(width+4,height-1),6)
	var closed := Node2D.new()
	frame.add_child(closed)
	closed_service_doors.append(closed)
	var ajar := Node2D.new()
	frame.add_child(ajar)
	ajar.hide()
	ajar_service_doors.append(ajar)
	_door_leaf(closed,width,height,0)
	_door_leaf(ajar,width*0.76,height,-5.0 if street else 6.0)


func _door_leaf(parent: Node2D, w: float, h: float, taper: float) -> void:
	var grain := ["#b17d51","#a2714b","#b9885b","#ac794f","#b68556"]
	for i in 5:
		var a := i/5.0
		var b := (i+1)/5.0
		var board := Polygon2D.new()
		board.polygon = PackedVector2Array([Vector2(w*a,5+taper*a),Vector2(w*b,5+taper*b),
			Vector2(w*b,h-3-taper*b),Vector2(w*a,h-3-taper*a)])
		board.color = Color(grain[i])
		parent.add_child(board)
		_mechanism_line(parent,[board.polygon[0],board.polygon[3]],1.4,Color("#67432b"))
		_mechanism_line(parent,[board.polygon[0]+Vector2(2,1),board.polygon[3]+Vector2(2,-1)],1,Color("#d5a16a"))
	_mechanism_line(parent,[Vector2(w,5+taper),Vector2(w,h-3-taper)],4,Color("#533521"))
	for y in [14.0,h-14.0]:
		var end: float = y+taper*signf(h/2-y)
		_stair_wood(parent,Vector2(1,y),Vector2(w-1,end),8)
		_mechanism_line(parent,[Vector2(0,y),Vector2(11,y)],4,Color("#564235"))
	_mechanism_line(parent,[Vector2(w-13,h/2),Vector2(w-5,h/2)],7,Color("#68442b"))
	_mechanism_line(parent,[Vector2(w-12,h/2-1),Vector2(w-6,h/2-1)],4,Color("#f3bd64"))


func _build_upper_landing(left: Vector2) -> void:
	var landing := Node2D.new()
	landing.position = Vector2(BLUE_ROOF_X, 0)
	add_child(landing)
	var end := Vector2(1041, left.y)
	var wood := Color("#704a34")
	_mechanism_line(landing, [left + Vector2(14, 6), end + Vector2(-6, 38)], 8, wood)
	_mechanism_line(landing, [left + Vector2(1, 7), end + Vector2(0, 7)], 14, wood)
	_mechanism_line(landing, [left + Vector2(1, 2), end + Vector2(0, 2)], 5, Color("#bf966a"))
	town._platform(left + Vector2(BLUE_ROOF_X, 0), BLUE_ROOF_X + BLUE_ROOF_WALL_X)


func _build_delivery_gate() -> void:
	var mechanism := Node2D.new()
	mechanism.position.x = BLUE_ROOF_X
	add_child(mechanism)
	var wood := Color("#6d4934")
	var brass := Color("#a8783d")
	_mechanism_line(mechanism, [
		Vector2(318, 465), Vector2(305, 465), Vector2(305, 380), Vector2(850, 380),
	], 3, brass)
	_mechanism_line(mechanism, [Vector2(312, 471), Vector2(388, 471)], 9, wood)
	pressure_plate = _mechanism_line(mechanism, [Vector2(312, 0), Vector2(388, 0)], 8, brass)
	for stop_x in [CRATE_MIN_X - 31.0, CRATE_MAX_X + 31.0]:
		_mechanism_line(mechanism, [Vector2(stop_x - 5, 470), Vector2(stop_x + 5, 470)], 9, wood)
	_build_mechanism_crate()
	_update_pressure_plate()

	delivery_gate = town._solid(Vector2(BLUE_ROOF_X + DELIVERY_GATE_X, 370), Vector2(DELIVERY_GATE_WIDTH, 200))
	var opening := Control.new()
	opening.position = Vector2(DELIVERY_GATE_X - DELIVERY_GATE_WIDTH / 2, 276)
	opening.size = Vector2(DELIVERY_GATE_WIDTH, 149)
	opening.clip_contents = true
	opening.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mechanism.add_child(opening)
	gate_slats = Node2D.new()
	opening.add_child(gate_slats)
	for bar_x in [8, 25, 43, 61, 78]:
		_mechanism_line(gate_slats, [Vector2(bar_x, 0), Vector2(bar_x, 149)], 9, Color("#9c704a"))
	for beam_y in [6, 77, 143]:
		_mechanism_line(gate_slats, [Vector2(3, beam_y), Vector2(83, beam_y)], 8, wood)


func _build_mechanism_crate() -> void:
	var height := BACK_LANE_DOOR.y - CRATE_TOP
	delivery_crate = town._solid(Vector2(BLUE_ROOF_X + CRATE_START_X, CRATE_TOP + height / 2), Vector2(58, height))
	var texture := preload("res://assets/market/crate.png")
	var art := Sprite2D.new()
	art.texture = texture
	art.scale = Vector2(62, height + 4) / texture.get_size()
	delivery_crate.add_child(art)


func _mechanism_line(parent: Node2D, points: PackedVector2Array, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.points = points
	line.width = width
	line.default_color = color
	line.antialiased = true
	parent.add_child(line)
	return line


func _play_effect(sound: AudioStream) -> void:
	effects.stream = sound
	effects.play()


func _bell_sound() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050 * 4)
	for i in 44100:
		var time := float(i) / sound.mix_rate
		var wave := sin(TAU * 498.0 * time) * exp(-3.4 * time)
		wave += 0.47 * sin(TAU * 1267.0 * time) * exp(-8.5 * time)
		wave += 0.22 * sin(TAU * 2039.0 * time) * exp(-14.0 * time)
		data.encode_s16(i * 2, int(clampf(wave * 0.57, -1.0, 1.0) * 18000.0))
	sound.data = data
	return sound
