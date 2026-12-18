extends "res://game/core/walk_scene.gd"

const S := preload("res://game/levels/windmill/windmill_puzzles.gd").Stage

const Puzzle := preload("res://game/levels/windmill/windmill_puzzles.gd")
const OBJECTIVES := {
	S.LANDING: "前面的浮桥收起来了。喝喝追了上来。",
	S.CROSSING: "浮桥放下来了，黑黑在对岸招手。",
	S.QUAY: "透镜已收好。渡口的船还在等你。",
	S.TOWER: "水獭在塔顶等着修好的透镜。",
	S.FOCUS: "白帆上的光还是散的。去工作台看看发条猫。",
	S.LIT: "灯亮了！对岸也亮起一弯小月亮。",
	S.HOME: "带水獭走过浮桥，回双拱桥边拍照。",
	S.GROUP: "三只猫都摆好了姿势。快门在谁手里？"}
const DOCK_Y := 389
const BRIDGE_LEFT := 490
const BRIDGE_RIGHT := 728
var companion: Sprite2D
var toy: Sprite2D
var bridge_angle := 0.0
var locked := false
var clocked := false
var lens_ready := false
var stride := 0.0
var idle_time := 0.0

func _build() -> void:
	objective = OBJECTIVES[stage]
	heading = "第八章   ·   灯塔"
	if stage in [S.TOWER,S.FOCUS,S.LIT]:
		_tower()
	elif stage == S.GROUP:
		_group()
	else:
		_harbor()

func _harbor() -> void:
	heading = "第六章   ·   浮桥"
	if stage == S.QUAY:
		heading = "第七章   ·   渡口"
	elif stage == S.HOME:
		heading = "第八章   ·   归途"
	_solid(0,DOCK_Y,BRIDGE_LEFT,180)
	_solid(BRIDGE_RIGHT,DOCK_Y,WIDTH-BRIDGE_RIGHT,180)
	cat.position = Vector2(180, DOCK_Y)
	if stage in [S.LANDING,S.CROSSING]:
		companion = _walker(71)
		_actor(1,Vector2(864,DOCK_Y-46),0.19)
		bridge_angle = -1.23
		if stage == S.LANDING:
			_solid(BRIDGE_LEFT-12,0,20,548)
		else:
			cat.position.x = 402
			companion.position.x = 319
			locked = true
			audio.stream = preload("res://assets/audio/gate-slide.wav")
			audio.play()
			var tween := create_tween()
			tween.tween_property(self,"bridge_angle",0.0,1.15).set_trans(Tween.TRANS_SINE)
			tween.tween_callback(_finish_lowering)
	else:
		_finish_lowering()
		if stage == S.QUAY:
			cat.position.x = 993
			_actor(4,Vector2(1390,353),0.12)
			_actor(5,Vector2(1450,353),0.14)
			_actor(6,Vector2(1518,353),0.14)
			_actor(1,Vector2(887,340),0.19)
		else:
			cat.position.x = 1490
			cat.sprite.flip_h = true
			companion = _walker(1588)
			_actor(6,Vector2(1420,357),0.12)

func _walker(x: float) -> Sprite2D:
	var otter := stage == S.HOME
	var actor := Sprite2D.new()
	actor.texture = textures["otter_walk" if otter else "hehe_walk"]
	actor.material = _material()
	actor.hframes = 6
	actor.frame = 1
	actor.flip_h = otter
	actor.position = Vector2(x, DOCK_Y)
	actor.scale = Vector2.ONE * (0.34 if otter else 0.325)
	# The two source strips have different amounts of white paper below the feet.
	actor.offset.y = -171 if otter else -150
	world.add_child(actor)
	return actor

func _finish_lowering() -> void:
	_solid(BRIDGE_LEFT,DOCK_Y,BRIDGE_RIGHT-BRIDGE_LEFT,22)
	locked = false

func _tower() -> void:
	world_width = 1316
	wall_insets = Vector2i(105,110)
	_solid(0,461,world_width,100)
	_solid(466,370,64,12,true)
	_solid(282,307,186,12,true)
	_solid(532,307,117,12,true)
	_solid(758,348,198,12,true)
	_solid(649,405,83,12,true)
	cat.position = Vector2(130,461)
	_actor(3,Vector2(285,406),0.226)
	toy = _actor(6,Vector2(414,275),0.132)
	if stage == S.FOCUS:
		cat.position.x = 342
	elif stage == S.LIT:
		cat.position.x = 1144
		cat.sprite.flip_h = true

func _group() -> void:
	heading = "第八章   ·   双拱桥畔"
	_solid(0,FLOOR_Y,WIDTH,100)
	cat.position = Vector2(1432,FLOOR_Y)
	cat.sprite.flip_h = true
	for i in 3:
		_actor(i,Vector2(801+i*102,432),0.22)
	_actor(3,Vector2(1143,418),0.267)
	_actor(7,Vector2(1218,430),0.242)
	_actor(6,Vector2(1306,448),0.135)

func _physics_process(delta: float) -> void:
	if locked and stage == S.CROSSING:
		cat.velocity = Vector2.ZERO
		cat.position = Vector2(402,DOCK_Y)
		return
	if not companion:
		return
	var distance := cat.position.x-companion.position.x
	if absf(distance) <= 84:
		idle_time += delta
		if idle_time < 0.1:
			return
		companion.frame = 1
		stride = 0.0
		return
	idle_time = 0.0
	companion.flip_h = distance < 0
	var before := companion.position.x
	companion.position.x = move_toward(before, cat.position.x - signf(distance)*80, 300*delta)
	stride = fmod(stride + absf(companion.position.x - before), 108.0)
	companion.frame = int(stride / 18.0)

func _action() -> String:
	if not cat.is_on_floor() or locked:
		return ""
	var x := cat.position.x
	var y := cat.position.y
	match stage:
		S.LANDING:
			if x > 334: return "查看绞盘"
			if x < 217: return "和喝喝说话"
		S.CROSSING:
			if absf(x-942)<122: return "出示寄存票"
			if x>1064: return "看看小船"
		S.QUAY:
			if absf(x-1261)<100: return "看灯" if flags & Puzzle.LAMPS else "帮奶奶分灯油"
			if x > 1380: return "带着透镜上船"
			if absf(x-951)<114: return "和黑黑说话"
		S.TOWER,S.FOCUS,S.LIT:
			if x < 209: return "走下旋梯"
			if absf(x-285)<72: return "和水獭说话"
			if stage == S.FOCUS:
				if not clocked and absf(x-415)<82: return "拧发条" if y<330 else "看看工作台"
				if not lens_ready and absf(x-852)<110: return "调焦" if y<364 else "查看灯座"
				if x>1045: return "调整白帆上的影子" if lens_ready else "检查白帆"
		S.HOME:
			if x < 140: return "回双拱桥"
			if absf(x-1261)<93: return "看看灯铺"
		S.GROUP:
			if absf(x-1218)<104: return "查看取景框"
			if absf(x-904)<164: return "和伙伴们说话"
	return ""

func interact() -> void:
	var action := _action()
	if not action:
		return
	audio.stream = preload("res://assets/audio/lantern-click.wav")
	audio.play()
	match action:
		"和喝喝说话": _say("喝喝「我能跟上你！你走一步，我走一步。」")
		"查看绞盘": reached.emit(S.BRIDGE)
		"出示寄存票": reached.emit(S.PIER)
		"看看小船": _say("黑黑「咱们捡到的票上，写的是这儿吧？」")
		"帮奶奶分灯油": reached.emit(S.OIL)
		"看灯": _say("奶奶「你们回来时，远远望见这两盏灯，就知道快到桥边了。」")
		"和黑黑说话": _say("黑黑「我挥爪你看不清吧？等灯一亮，我把脖子上这黄圈举起来。」")
		"带着透镜上船": reached.emit(S.FERRY)
		"和水獭说话":
			if stage == S.TOWER:
				reached.emit(S.LIGHT)
			elif stage == S.FOCUS:
				_say(objective if clocked else "水獭「灯座上的刻度早磨没了。好在这小家伙还记得从前的位置。」")
			else:
				_say("水獭「快，趁天还亮。上回拍晚了，黑黑说照片里就剩他那个圈。」")
		"走下旋梯":
			if stage == S.LIT:
				reached.emit(S.RETURN)
			else:
				_say("小船还系在塔下，等着灯光照亮航道。")
		"看看工作台": _say("工作台上有只发条猫，矮凳还够高。")
		"拧发条": _wind_toy()
		"查看灯座": _say("铜轮藏在灯座顶上，旁边的踏板够得到。")
		"调焦":
			if not clocked:
				_say("指针来回晃个不停。有什么能帮它停住呢？")
			else:
				lens_ready = true
				countdown = 0.0
				cat.touch_swat_requested = true
				objective = "调焦完成。跳下灯座，向右走到白帆前互动，调整木片。"
		"检查白帆", "调整白帆上的影子":
			if lens_ready:
				reached.emit(S.SHADOW)
			else:
				_say("光晕虚虚的，连木片的边缘也看不清。")
		"看看灯铺": _say("两盏灯一起亮了，桥板上暖洋洋的。" if flags & Puzzle.LAMPS else "店门口挂着两盏等着添油的灯。")
		"回双拱桥": reached.emit(S.GROUP)
		"和伙伴们说话": _say("黑黑「羊羊，站我左边。右边嘛……先空着。」")
		"查看取景框": reached.emit(S.CAMERA)

func _wind_toy() -> void:
	locked = true
	cat.touch_swat_requested = true
	for beat in 3:
		audio.play()
		toy.rotation = -0.18
		await get_tree().create_timer(0.24,false).timeout
		toy.rotation = 0.0
		await get_tree().create_timer(0.22,false).timeout
	clocked = true
	if not lens_ready:
		objective = "指针停住了。跳上右边的灯座调焦。"
	locked = false
	_say("啪！第三声，铜猫一爪拍住了连着灯座的拉线。")

func _paint_bank() -> void:
	if stage == S.GROUP:
		draw_texture_rect(textures["river"],Rect2(0,0,WIDTH,548),false,Color("#ffd3a6"))
		if flags & Puzzle.LAMPS:
			for x in [760,1070]:
				_lamp(Vector2(x,261))
				for i in 5:
					var y := 395+i*8
					var left: float = x+sin(elapsed*2+i)*6
					draw_line(Vector2(left-21,y),Vector2(left+21,y),Color("#ffe998ad"),4)
	elif stage in [S.TOWER,S.FOCUS,S.LIT]:
		_paint_tower()
	else:
		var return_trip := stage == S.HOME
		draw_texture_rect(textures["harbor"],Rect2(0,0,WIDTH,548),false,Color("#f5ba91") if return_trip else Color.WHITE)
		if return_trip and flags & Puzzle.LAMPS:
			for x in [836,1095]:
				_lamp(Vector2(x,247))
		var hinge := Vector2(BRIDGE_LEFT,DOCK_Y)
		draw_set_transform(world.position + hinge,bridge_angle)
		var length := BRIDGE_RIGHT-BRIDGE_LEFT
		draw_rect(Rect2(0,0,length,24),INK)
		for i in 14:
			draw_rect(Rect2(i*17,1,16,17),Color("#c99051") if i%2 else Color("#dca86f"))
			draw_circle(Vector2(i*17+8,9),2,INK)
		draw_circle(Vector2(2,11),11,INK)
		draw_circle(Vector2(2,11),6,CREAM)

func _lamp(p: Vector2) -> void:
	draw_line(p-Vector2(0,70),p,INK,3)
	draw_circle(p,58,Color("#ffbf402a"))
	draw_circle(p,34,Color("#ffcf5448"))
	draw_circle(p,16,INK)
	draw_circle(p,13,Color("#ffe165"))

func _paint_tower() -> void:
	draw_texture_rect(textures["beacon"],Rect2(0,0,world_width,548),false)
	draw_texture_rect(preload("res://assets/market/crate.png"),Rect2(645,400,94,61),false)
	var center := Vector2(852,220)
	if stage == S.LIT:
		var angle := sin(elapsed)*0.22
		for sign_x in [-1,1]:
			var tip := center+Vector2(sign_x*930,angle*930)
			draw_colored_polygon(PackedVector2Array([center,tip+Vector2(0,116),tip-Vector2(0,116)]),Color("#fff6935f"))
		for i in range(8,0,-1):
			draw_circle(center,18*i,Color(1,0.85,0.36,0.12))
	elif stage == S.FOCUS:
		var end := Vector2(1165,234)
		draw_line(Vector2(419,304),Vector2(852,304),INK,4)
		draw_circle(center,55,Color("#ffd87f7a"))
		draw_line(center,center+Vector2.UP.rotated(0.9 if clocked else sin(elapsed*3))*51,INK,6)
		if lens_ready:
			draw_colored_polygon(PackedVector2Array([center,end+Vector2(0,82),end-Vector2(0,82)]),Color("#fff494a0"))
			draw_line(end-Vector2(22,67),end+Vector2(24,65),INK,9)
			for d in [-1,1]:
				draw_colored_polygon(PackedVector2Array([end+Vector2(32*d,-48),end+Vector2(73*d,32),end+Vector2(22*d,54)]),INK)
		else:
			for i in range(6,0,-1):
				draw_circle(end,15*i,Color(1,0.92,0.5,0.1))
