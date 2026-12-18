extends "res://game/core/walk_scene.gd"

const W := preload("res://game/levels/workshop/workshop_state.gd")
const S := W.Stage
const K := 1644.0/1280
var room := 0
var spawn := 250.0
var riding := false
var cart: Sprite2D
signal used(action: String)

func _build() -> void:
	heading = W.TITLES[W.chapter(stage)]
	objective = W.GOALS[stage]
	map_label = "工坊手记"
	_solid(0,490,WIDTH,60)
	cat.position = Vector2(spawn*K,490)
	# Floor between the posts in the hall, prop room and projection room.
	wall_insets = [Vector2i(275,252),Vector2i(393,367),Vector2i(350,380)][room]
	if room == 1:
		_solid(510,397,130,10,true)
		_solid(643,351,129,10,true)
	if room == 2:
		cart = Sprite2D.new()
		cart.texture = textures.ws_cart
		cart.region_enabled = true
		cart.region_rect = Rect2(119,470,1042,420)
		cart.material = _material()
		cart.scale = Vector2.ONE*0.16
		cart.rotation = 0.14
		cart.position = Vector2(590,349)*K
		world.add_child(cart)
	if room == 0:
		for i in 3:
			var friend := Sprite2D.new()
			friend.texture = textures.friends
			friend.hframes = 2
			friend.vframes = 2
			friend.frame = i
			friend.scale = Vector2.ONE*0.16
			friend.position = Vector2((640+106*i)*K,446)
			world.add_child(friend)

func _action() -> String:
	if riding or not cat.is_on_floor(): return ""
	var x := cat.position.x/K
	if room == 1:
		if absf(x-330)<60: return "回到前厅"
		if absf(x-555)<62: return "转动镜灯" if cat.position.y<370 else "查看矮柜"
		if absf(x-735)<96: return "穿线拉开抽屉" if stage == S.STRING else "摆放纸偶"
		if absf(x-960)<65: return "推开蓝门"
	elif room == 2:
		if absf(x-310)<55: return "检查蓝门"
		if absf(x-555)<94: return "搭布景车" if stage==S.RIDE else "查看放映机"
		if absf(x-800)<80: return "翻看排练照"
		if absf(x-945)<60: return "拨开踢脚板"
	else:
		if absf(x-255)<68: return "拨动钟摆" if stage in [S.CLUES,S.CAST] else "查看玻璃门"
		if absf(x-412)<68: return "拉木马环"
		if absf(x-525)<42 and stage in [S.PLATES,S.WELCOME]: return "踩下踏板"
		if absf(x-638)<68:
			if stage==S.INSERT: return "插入鼠偶"
			if stage in [S.CLUES,S.CAST] and not flags & 1: return "检查戏台两端"
			return "穿过戏台"
		if absf(x-775)<62 and stage==S.BLADE: return "拾起风车叶片"
		if absf(x-912)<60: return "检查风车"
		if absf(x-1040)<60: return "拉快门绳"
	return ""

func interact() -> void:
	var a := _action()
	match a:
		"": return
		"查看矮柜": _say("镜灯太高了。旁边的箱子倒是很结实。")
		"查看玻璃门":
			if stage==S.CAMERA: _say("玻璃上有四枚爪印。门闩连着地板下的弹簧。")
			elif stage==S.WELCOME: _say("玻璃外的绳子松了，小老鼠已经进来了。")
			elif stage>=S.INSERT: _say("小老鼠还在外头等着。")
			else: _say("玻璃外闪过一条细细的尾巴。")
		"拉快门绳" when stage>=S.INSERT: _say("第五枚爪印，正好和鼠偶的爪子一样大。")
		"拉快门绳" when stage != S.CAMERA: _say("喝喝「我真就按了一回。」\n兮兮「知道啦，你爪子哪有那么小。」")
		"检查风车" when stage != S.AXLE: _say("高处的风车连着一根能拉下来的轴。")
		"拉木马环" when stage not in [S.RING,S.LATCH]: _say("木马晃了晃。背后的齿轮空转了一圈。")
		"穿过戏台" when stage < S.CLUES: _say("帷幕卡住了，右边台脚下有东西。")
		"穿过戏台" when stage>=S.LATCH: _say("鼠偶的底座已经卡进小圆孔了。")
		"穿过戏台" when stage >= S.PLATES: _say("舞台中央有个小圆孔。")
		"推开蓝门" when stage != S.KEY: _say("门锁上刻着一个抽屉。")
		"摆放纸偶" when stage == S.KEY: _say("底座中央还留着一个小圆孔。")
		"检查蓝门": _say("门后的风吹动了白幕。沿轨道可以回前厅。")
		"拨开踢脚板" when stage==S.RIDE: _say("木偶拿出来了，里面空空的。")
		"拨开踢脚板" when stage!=S.MOUSE: _say("板子上有两道划痕。墙里传来窸窸窣窣的响声。")
		"查看放映机" when stage!=S.PROJECT: _say("放映机旁有一条窄缝，刚好能插一张描图片。")
		"翻看排练照" when stage!=S.ROLL: _say("一串小脚印从照片边缘延伸出去。")
		"搭布景车":
			riding = true
			cat.hide()
			var passenger := Sprite2D.new()
			passenger.texture = preload("res://assets/characters/idle_0.png")
			passenger.position = Vector2(0,-310)
			passenger.rotation = -cart.rotation
			passenger.scale = Vector2.ONE*2.7
			cart.add_child(passenger)
			controls.reset_input()
			var ride := create_tween()
			ride.tween_property(cart,"position:x",982*K,1.65).set_trans(Tween.TRANS_SINE)
			ride.tween_callback(used.emit.bind(a))
		_: used.emit(a)

func _part(id: int, x: float, y: float, size: float) -> void:
	draw_texture_rect_region(textures.mechanics,Rect2(x-size/2,y-size/2,size,size),Rect2(id%3*418,id/3*418,418,418))

func _icon(id: int, rect: Rect2) -> void:
	draw_texture_rect_region(textures.trinkets,rect,Rect2(id%3*418,id/3*418,418,418))

func _paint_bank() -> void:
	draw_set_transform(world.position,0,Vector2.ONE*K)
	draw_texture_rect(textures[["ws_hall","ws_props","ws_projection"][room]],Rect2(0,0,1280,427),false)
	if room==0:
		_part(0,410,319,138)
		_icon(2,Rect2(451,308,35,40))
		for i in (4 if stage==S.CAMERA else 5):
			_icon(5,Rect2(224+16*(i%3),210+23*(i/3),18,18))
		if stage<S.CLUES:
			# Sample the fabric alone. The room already has a carved stage frame.
			draw_texture_rect_region(textures.mechanics,Rect2(595,182,94,122 if stage==S.CAMERA else 92),Rect2(963,151,155,172))
		if stage==S.BLADE: _part(1,774,356,45)
		if stage in [S.CLUES,S.INSERT]:
			for edge in [546,730]:
				draw_colored_polygon(PackedVector2Array([Vector2(edge,314),Vector2(edge+13,295),Vector2(edge+26,314)]),INK)
			if stage==S.INSERT: draw_circle(Vector2(642,309),7,INK)
		for i in 4:
			if i==1 and stage in [S.BLADE,S.AXLE]: continue
			draw_set_transform(world.position+Vector2(901,138)*K,i*PI/2,Vector2.ONE*K)
			_part(1,27,-26,100)
		draw_set_transform(world.position,0,Vector2.ONE*K)
		draw_circle(Vector2(901,138),9,GOLD_COLOR)
		draw_line(Vector2(265,69), Vector2(265,42) if stage==S.CAMERA else Vector2(286,69),INK,3)
		if stage>=S.PLATES:
			for i in 4:
				draw_rect(Rect2(493+i*106,378,69,6),GOLD_COLOR if i or stage==S.WELCOME else INK)
			if stage>=S.WELCOME:
				_part(7,329,354,64)
				_part(5,351,361,48)
			elif stage>=S.LATCH: _part(6,329,354,64)
	elif room==1:
		if stage==S.STRING: _icon(8,Rect2(725,224,55,55))
		if stage>=S.KEY: draw_rect(Rect2(700,295,78,15),INK)
	else:
		_part(4,803,235,81)
		_part(3,665,314,100)
		if stage>=S.MOUSE:
			draw_polyline(PackedVector2Array([Vector2(464,277),Vector2(553,241),Vector2(636,282),Vector2(481,189),Vector2(625,194),Vector2(945,333)]),CREAM,3,true)
			draw_circle(Vector2(945,333),9,CREAM)
const GOLD_COLOR := Color("#e5aa4b")
