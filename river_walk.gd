extends Node2D

signal reached(stage: int)
signal map_requested

const S := preload("res://windmill_puzzles.gd").Stage
const Touch := preload("res://touch_controls.gd")
const FONT := preload("res://assets/town-ui.otf")
const FLOOR_Y := 490
const WIDTH := 1644
const STONES := [864, 1006, 1148]
const COPPER := Color("#b8662f")
const CREAM := Color("#fff1ce")
const INK := Color("#4a2b1e")
const OBJECTIVES := {
	S.MEET: "雨停了，河边传来了三只猫的说话声",
	S.MILL: "磨坊的观察窗关着，水轮也卡住了",
	S.SEARCH: "水流进了废渠。地图上的记号在哪儿？",
	S.BANK: "水位退了，石墩上露出三枚铜扣"}
const SPAWNS := {S.MEET: 386, S.MILL: 742, S.SEARCH: 181, S.BANK: 1510}

var cat := preload("res://cat.gd").new()
var controls := Touch.new()
var world := Node2D.new()
var audio := AudioStreamPlayer.new()
var stage: int
var textures: Dictionary
var offset_x := 0.0
var switches := [true,false,true]
var last_action := ""
var speech := ""
var countdown := 0.0
var elapsed := 0.0
var map_button := Button.new()
var interact_button := Button.new()

func setup(at: int, images: Dictionary) -> void:
	stage = at
	textures = images
	add_child(world)
	add_child(audio)
	# This canvas shares the town's physics space, but has independent terrain.
	_solid(-20, FLOOR_Y, WIDTH+40, 80)
	_solid(0,0,34,548)
	_solid(WIDTH-34,0,34,548)
	_solid(118,356,127,12,true)
	_solid(266,421,78,12,true)
	if stage == S.BANK:
		for x in STONES:
			_solid(x-52,413,104,12,true)
	_draw_friends()
	cat.position = Vector2(SPAWNS[stage],356 if stage == S.SEARCH else FLOOR_Y)
	cat.collision_layer = 128
	cat.collision_mask = 128
	world.add_child(cat)
	cat.sprite.flip_h = stage in [S.MILL,S.BANK]
	controls.visible = Touch.device_has_touch()
	controls.activated.connect(controls.show)
	controls.movement_changed.connect(_move)
	controls.action_requested.connect(_touch)
	# Keep the joystick in viewport coordinates, including the extra phone strip.
	add_child(controls)
	controls.top_level = true
	get_viewport().size_changed.connect(controls.queue_redraw)
	_button(map_button, "水路图", Rect2(1080,18,174,62), _map)
	map_button.visible = stage != S.MEET
	_button(interact_button,"",Rect2(498,98,284,58), interact)
	interact_button.hide()
	_update_view()

func _button(b: Button, title: String, area: Rect2, callback: Callable) -> void:
	b.text = title
	b.position = area.position
	b.size = area.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",23)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#255650f5")
	style.set_corner_radius_all(14)
	style.border_color = CREAM
	style.set_border_width_all(2)
	for mode in ["normal","pressed","hover"]:
		b.add_theme_stylebox_override(mode,style)
	b.pressed.connect(callback)
	add_child(b)

func _solid(x: int, y: int, w: int, h: int, passable := false) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 128
	body.collision_mask = 128
	body.position = Vector2(x+w*0.5,y+h*0.5)
	var hit := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(w,h)
	hit.shape = box
	hit.one_way_collision = passable
	if passable:
		body.add_to_group(&"drop_through")
	body.add_child(hit)
	world.add_child(body)

func _friends() -> Array:
	return [566,866,989] if stage != S.BANK else [510,616,722]

func _draw_friends() -> void:
	var key := ShaderMaterial.new()
	key.shader = Shader.new()
	key.shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float paper = min(c.r,min(c.g,c.b));
	COLOR = vec4(c.rgb, c.a*(1.0-smoothstep(0.93,0.995,paper)));
}
"""
	var positions := _friends()
	for i in 3:
		var friend := Sprite2D.new()
		friend.texture = textures["cast"]
		friend.hframes = 4
		friend.vframes = 2
		friend.frame = i
		friend.material = key
		friend.scale = Vector2.ONE*0.235
		friend.position = Vector2(positions[i],426)
		world.add_child(friend)
		var breathe := friend.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		breathe.tween_property(friend,"position:y",424.0,1.0+i*0.15)
		breathe.tween_property(friend,"position:y",426.0,1.0+i*0.15)

func _move(direction: float, running: bool) -> void:
	cat.touch_direction = direction
	cat.touch_running = running

func _touch(action: StringName) -> void:
	match action:
		&"jump": cat.touch_jump_requested = true
		&"drop": cat.touch_drop_requested = true
		&"context": interact()

func _map() -> void:
	if stage != S.MEET:
		map_requested.emit()

func pause_walk(paused: bool) -> void:
	controls.reset_input()
	cat.touch_jump_requested = false
	cat.touch_drop_requested = false
	cat.velocity.x = 0
	visible = not paused
	process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT

func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		interact()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_J:
		get_viewport().set_input_as_handled()
		_map()

func _process(delta: float) -> void:
	elapsed += delta
	countdown = maxf(0,countdown-delta)
	_update_view()
	queue_redraw()

func _update_view() -> void:
	offset_x = clampf(cat.position.x-640,0,WIDTH-1280)
	world.position.x = -offset_x
	var height := get_viewport_rect().size.y
	world.position.y = minf(0, (height-548)*0.5-128) if controls.visible else 0.0
	var action := _action()
	interact_button.visible = not action.is_empty()
	interact_button.text = action if controls.visible else "E  " + action

func _stone() -> int:
	if not cat.is_on_floor() or absf(cat.position.y-413)>2:
		return -1
	for i in STONES.size():
		if absf(cat.position.x-STONES[i])<57:
			return i
	return -1

func _action() -> String:
	if not cat.is_on_floor():
		return ""
	var x := cat.position.x
	if stage == S.BANK and _stone() >= 0:
		return "举起旧照片" if switches.all(func(v): return v) else "拨动铜扣"
	if absf(x-1525)<85:
		return "推开检修门" if stage == S.SEARCH else "看看门锁"
	if absf(x-182)<69:
		return "查看观察窗" if cat.position.y<360 else "抬头看窗台"
	if absf(x-716)<90 and stage != S.BANK:
		return "帮忙拼合照" if stage == S.MEET else "翻看水路图"
	var positions := _friends()
	for i in 3:
		if absf(x-positions[i])<58:
			return ["和喝喝说话","和黑黑说话","和兮兮说话"][i]
	return ""

func interact() -> void:
	var action := _action()
	if action.is_empty():
		return
	audio.stream = preload("res://assets/audio/lantern-click.wav")
	audio.play()
	match action:
		"帮忙拼合照": reached.emit(S.PHOTO)
		"推开检修门": reached.emit(S.STORE)
		"翻看水路图": _map()
		"举起旧照片": reached.emit(S.VIEW)
		"拨动铜扣":
			if cat.sprite.animation == &"swat" and cat.sprite.is_playing():
				return
			var i := _stone()
			for j in range(maxi(0,i-1),mini(3,i+2)):
				switches[j] = not switches[j]
			cat.touch_swat_requested = true
			if switches.all(func(v): return v):
				_say("咔哒！三枚铜扣都亮了，石墩上弹起了一个取景框。")
			else:
				_say("旁边也传来了咔哒声。")
		"看看门锁": _say("水压把门顶住了，门闩连着磨坊的观察窗。" if stage != S.BANK else "闸板已经升起来了。")
		"抬头看窗台": _say("窗台下的木箱上，有一串小小的爪印。")
		"查看观察窗":
			if stage == S.MILL:
				reached.emit(S.TRAIN)
			else:
				_say("雨水挤进了废渠，尽头的石墙上有一扇门。" if stage == S.SEARCH else "窗下有水声。")
		"和喝喝说话": _say("喝喝「我刚才听到一声快门响，还以为是水獭叔叔呢。」")
		"和黑黑说话": _say("黑黑「我们去年的合照，也是在这座双拱桥前拍的。」")
		"和兮兮说话":
			_say({S.MEET:"兮兮「碎片都摆在桌上啦。」", S.MILL:"兮兮「磨坊在左边，木窗边留着小小的爪印。」", S.SEARCH:"兮兮「把地图翻出来看看，记号在桥的哪一边？」", S.BANK:"兮兮「每个扣子都连着紧挨它的扣子。三个全亮会怎样？」"}[stage])

func _say(line: String) -> void:
	speech = line
	countdown = 4.0

func _draw() -> void:
	draw_set_transform(world.position)
	_paint_bank()
	draw_set_transform(Vector2.ZERO)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff1d9f5")
	style.set_corner_radius_all(14)
	var line: String = speech if countdown > 0 else OBJECTIVES[stage]
	var w := maxf(390,FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+40)
	draw_style_box(style,Rect2(18,14,w,80))
	draw_string(FONT,Vector2(36,45),"第五章   ·   双拱桥畔",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("#265450"))
	draw_string(FONT,Vector2(36,78),line,HORIZONTAL_ALIGNMENT_LEFT,-1,23,INK)
	if not controls.visible:
		draw_style_box(style,Rect2(18,499,508,41))
		draw_string(FONT,Vector2(31,527),"A / D 移动    Shift 跑    空格 跳    E 互动" + ("    J 水路图" if stage != S.MEET else ""),HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)

func _paint_bank() -> void:
	draw_texture_rect(textures["river"],Rect2(0,0,WIDTH,548),false)
	draw_texture_rect(preload("res://assets/crate.png"), Rect2(248,421,115,69),false)
	if stage in [S.SEARCH,S.BANK]:
		draw_rect(Rect2(124,244,114,110),Color("#3e2b21"))
		draw_texture_rect(preload("res://assets/chapter/window_open.png"),Rect2(91,237,181,127),false)
	if stage != S.BANK:
		for x in [648,768]:
			draw_rect(Rect2(x,428,14,51),INK)
		draw_rect(Rect2(630,415,173,17),INK)
		draw_rect(Rect2(630,415,173,9),Color("#da9b5a"))
		draw_rect(Rect2(670,357,90,61),INK)
		draw_texture_rect(textures["old"],Rect2(675,362,80,51),false)
		if stage == S.MEET:
			for i in 3:
				draw_line(Vector2(695+20*i,362),Vector2(687+20*i,413),CREAM,2)
			for i in 2:
				draw_line(Vector2(675,378+16*i),Vector2(755,382+16*i),CREAM,2)
	else:
		for i in 3:
			var x: int = STONES[i]
			if i<2:
				draw_line(Vector2(x,442),Vector2(x+142,442),INK,8)
				draw_line(Vector2(x,442),Vector2(x+142,442),COPPER,4)
			var block := StyleBoxFlat.new()
			block.bg_color = Color("#ab8563")
			block.border_color = INK
			block.set_border_width_all(3)
			block.set_corner_radius_all(7)
			draw_style_box(block,Rect2(x-50,414,100,75))
			draw_style_box(block,Rect2(x-54,413,108,14))
			draw_line(Vector2(x-48,416),Vector2(x+48,416),CREAM,3)
			for side in [-1,1]:
				draw_line(Vector2(x+side*48,461),Vector2(x+side*24,461),Color("#836046"),2)
				draw_line(Vector2(x+side*35,462),Vector2(x+side*35,486),Color("#836046"),2)
				draw_line(Vector2(x+side*47,464),Vector2(x+side*25,464),Color("#dbb98b"),2)
			draw_circle(Vector2(x,455),22,INK)
			draw_circle(Vector2(x,455),18,COPPER)
			draw_circle(Vector2(x,455),13,Color("#ffdf66") if switches[i] else INK)
			if switches[i]:
				draw_line(Vector2(x,447),Vector2(x,463),CREAM,4)
			else:
				draw_line(Vector2(x-8,455),Vector2(x+8,455),COPPER,4)
		if switches.all(func(v): return v):
			draw_rect(Rect2(940,303,132,86),INK,false,9)
			draw_rect(Rect2(940,303,132,86),CREAM,false,3)
			draw_line(Vector2(1006,389),Vector2(1006,413),INK,7)
	for i in 10:
		var x := 570+fmod(i*143+elapsed*(45 if stage == S.BANK else 8),620)
		var y := 397+i%4*17
		draw_line(Vector2(x,y),Vector2(x+23,y),Color(1,1,0.86,0.4+0.3*sin(elapsed*3+i)),2,true)
