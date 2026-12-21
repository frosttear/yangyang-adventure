extends Node2D
const Hud := preload("res://game/ui/hud_style.gd")
const Faces := preload("res://game/ui/dialogue_faces.gd")

signal reached(stage: int)
signal map_requested
signal journal_requested

const Touch := preload("res://game/ui/touch_controls.gd")
const FONT := preload("res://assets/ui/town-ui.otf")
const FLOOR_Y := 490
const WIDTH := 1644
const CREAM := Color("#fff1ce")
const INK := Color("#4a2b1e")
var cat := preload("res://game/actors/cat.gd").new()
var controls := Touch.new()
var world := Node2D.new()
var audio := preload("res://game/core/preferences.gd").player()
var stage: int
var textures: Dictionary
var offset_x := 0.0
var flags := 0
var objective := ""
var heading := ""
var world_width := WIDTH
# Insets to the painted floor edges. The cat collider only covers the paws.
var wall_insets := Vector2i(72,72)
var external_hud := false
var speech := ""
var conversation := ""
var countdown := 0.0
var elapsed := 0.0
var map_label := "水路图"
var map_button := Button.new()
var interact_button := Button.new()
var task_style := Hud.paper(true)
var key_style := Hud.paper()
var hud_copy := ""
var hud_rows := PackedStringArray()
var hud_width := 0.0

func setup(at: int, images: Dictionary, saved_flags: int) -> void:
	stage = at
	flags = saved_flags
	textures = images
	add_child(world)
	add_child(audio)
	# This canvas shares the town's physics space, but has independent terrain.
	_build()
	var right := world_width-wall_insets.y
	_solid(0,0,wall_insets.x,548)
	_solid(right,0,wall_insets.y,548)
	# A saved position or a return from a wider room may be inside a wall.
	var half_width := cat.BODY_WIDTH * 0.5 + 1.0
	cat.position.x = clampf(cat.position.x,wall_insets.x+half_width,right-half_width)
	cat.collision_layer = 128
	cat.collision_mask = 128
	world.add_child(cat)
	controls.visible = Touch.device_has_touch()
	controls.activated.connect(_activate_touch)
	if controls.visible:
		Touch.fit_game(get_window(), true)
	controls.movement_changed.connect(_move)
	controls.action_requested.connect(_touch)
	# Keep the joystick in viewport coordinates, including the extra phone strip.
	add_child(controls)
	controls.top_level = true
	get_viewport().size_changed.connect(controls.queue_redraw)
	_button(map_button, map_label, Rect2(914,15,160,57), _map)
	map_button.visible = not map_label.is_empty()
	_button(interact_button,"",Rect2(498,98,284,58), interact)
	interact_button.hide()
	controls.interaction_button = interact_button
	_update_view()

func _button(b: Button, title: String, area: Rect2, callback: Callable) -> void:
	b.text = title
	b.position = area.position
	b.size = area.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",23)
	preload("res://game/ui/button_style.gd").apply(b, b == interact_button)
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

static func _material() -> ShaderMaterial:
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
	return key

func _actor(frame: int, at: Vector2, scale_factor := 0.235) -> Sprite2D:
	var actor := Sprite2D.new()
	actor.texture = textures["cast"]
	actor.hframes = 4
	actor.vframes = 2
	actor.frame = frame
	actor.material = _material()
	actor.scale = Vector2.ONE * scale_factor
	actor.position = at
	world.add_child(actor)
	return actor

func _build() -> void:
	pass

func _paint_bank() -> void:
	pass

func _action() -> String:
	return ""

func interact() -> void:
	pass

func _activate_touch() -> void:
	controls.show()
	Touch.fit_game(get_window(), true)

func _move(direction: float, running: bool) -> void:
	cat.touch_direction = direction
	cat.touch_running = running

func _touch(action: StringName) -> void:
	match action:
		&"journal": journal_requested.emit()
		&"jump": cat.touch_jump_requested = true
		&"drop": cat.touch_drop_requested = true
		&"context": interact()

func _map() -> void:
	if map_button.visible:
		map_requested.emit()

func pause_walk(paused: bool) -> void:
	controls.reset_input()
	cat.touch_jump_requested = false
	cat.touch_drop_requested = false
	cat.velocity.x = 0
	visible = not paused
	if controls.visible:
		Touch.fit_game(get_window(), not paused)
	process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT

func _input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		interact()

func _process(delta: float) -> void:
	elapsed += delta
	countdown = maxf(0,countdown-delta)
	_update_view()
	queue_redraw()

func _update_view() -> void:
	offset_x = clampf(cat.position.x-640,0,world_width-1280)
	world.position.x = -offset_x
	var action := _action()
	interact_button.visible = not action.is_empty()
	controls.action_available = interact_button.visible
	external_hud = controls.present_hud(heading,objective,speech if countdown > 0 else "",action)
	interact_button.text = action if controls.visible else "E  " + action

func _say(line: String) -> void:
	speech = line
	countdown = preload("res://game/core/preferences.gd").duration(4.0)
	if "\n" in line:
		conversation = line
		countdown = preload("res://game/core/preferences.gd").duration(7.5)

# Keep the map and journal clear even when a conversation fills several lines.
func _layout_text(line: String) -> void:
	var copy := heading+"\n"+line
	if hud_copy == copy: return
	hud_copy = copy
	hud_rows.clear()
	hud_width = maxf(320,FONT.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+44)
	for row in line.split("\n"):
		while Faces.width(row,textures,23)>828:
			var end := mini(35,row.length()-1)
			while end>1 and Faces.width(row.left(end),textures,23)>828:
				end -= 1
			# Prefer a complete phrase over a single dangling punctuation mark.
			for i in range(end-1,end/2,-1):
				if row[i] in "，。！？；、" and row[i+1]!="」":
					end = i+1
					break
			hud_rows.append(row.left(end))
			row = row.substr(end)
		hud_rows.append(row)
	for row in hud_rows:
		hud_width = maxf(hud_width,Faces.width(row,textures,23)+44)


func _draw() -> void:
	draw_set_transform(world.position)
	_paint_bank()
	draw_set_transform(Vector2.ZERO)
	if external_hud:
		interact_button.position.y = 110
		return
	_layout_text(speech if countdown > 0 else objective)
	var card := Rect2(18,14,hud_width,86+38*(hud_rows.size()-1))
	draw_style_box(task_style,card)
	var prompt_y := card.end.y+10
	# On high platforms the cat stands behind the usual prompt position.
	if cat.position.y>=prompt_y-10 and cat.position.y-76<prompt_y+interact_button.size.y:
		prompt_y = int(cat.position.y)+50
	interact_button.position.y = prompt_y
	draw_string(FONT,Vector2(40,45),heading,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Hud.TEAL)
	for i in hud_rows.size():
		var at := Vector2(40,80+38*i)
		if Faces.paint(self,textures,hud_rows[i],at,hud_width-40,23,INK): continue
		draw_string(FONT,at,hud_rows[i],HORIZONTAL_ALIGNMENT_LEFT,-1,23,INK)
	if not controls.visible:
		draw_style_box(key_style,Rect2(18,499,508,41))
		draw_string(FONT,Vector2(31,527),"A / D 移动    Shift 跑    空格 跳    E 互动    J 日志",HORIZONTAL_ALIGNMENT_LEFT,-1,20,INK)
