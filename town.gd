extends Node2D

const Cat := preload("res://cat.gd")
const GROUND_Y := 471.0
const SCARF_ON_AWNING := Vector2(1088, 305)
const SCARF_ON_STREET := Vector2(1138, GROUND_Y)
const DOG_POSITION := Vector2(219, GROUND_Y)
const INK := Color("#35251d")
const UI_FONT := preload("res://assets/town-ui.otf")

enum ScarfState { HUNG, FALLING, ON_STREET, CARRIED, RETURNED }

var cat := Cat.new()
var dog := AnimatedSprite2D.new()
var scarf := Sprite2D.new()
var scarf_state := ScarfState.HUNG
var met_dog := false
var objective: Label
var hint: Label
var hint_panel: PanelContainer
var dialogue: Label
var dialogue_panel: PanelContainer
var hud_theme := Theme.new()
var dialogue_timer := Timer.new()


func _ready() -> void:
	_bind_keys(&"left", [KEY_A, KEY_LEFT])
	_bind_keys(&"right", [KEY_D, KEY_RIGHT])
	_bind_keys(&"jump", [KEY_SPACE])
	_bind_keys(&"run", [KEY_SHIFT])
	_bind_keys(&"interact", [KEY_E])
	_bind_keys(&"swat", [KEY_F])

	_picture(preload("res://assets/town.jpg"), Vector2.ZERO, 1280)
	_solid(Vector2(640, GROUND_Y + 35), Vector2(1280, 70))
	_solid(Vector2(-14, 274), Vector2(28, 548))
	_solid(Vector2(1294, 274), Vector2(28, 548))

	_picture(preload("res://assets/crate.png"), Vector2(590, 408), 117)
	_platform(Vector2(648, 422), 109)
	_picture(preload("res://assets/sill.png"), Vector2(731, 360), 149)
	_platform(Vector2(805, 365), 139)
	_picture(preload("res://assets/awning.png"), Vector2(890, 263), 224)
	_platform(Vector2(1016, 307), 176)

	scarf.texture = preload("res://assets/scarf_hung.png")
	scarf.position = SCARF_ON_AWNING
	scarf.scale = Vector2.ONE * 0.077
	add_child(scarf)

	dog.sprite_frames = SpriteFrames.new()
	Cat.add_animation(dog.sprite_frames, &"point", 5, 8.0, false, [1.0, 1.0, 3.0, 5.0, 1.0])
	dog.scale = Vector2.ONE * 0.43
	dog.position = DOG_POSITION + Vector2(0, -35)
	add_child(dog)

	cat.position = Vector2(104, GROUND_Y)
	cat.paw_contact.connect(_on_paw_contact)
	add_child(cat)
	_build_hud()
	dialogue_timer.one_shot = true
	dialogue_timer.timeout.connect(func() -> void: dialogue_panel.hide())
	add_child(dialogue_timer)
	_update_hud()


func _process(_delta: float) -> void:
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact") or event.is_echo():
		return
	if _can_pick_up():
		scarf_state = ScarfState.CARRIED
		scarf.hide()
		_say("羊羊  捡到围巾啦。拿回去给仔仔吧。")
	elif _near_dog():
		_talk_to_dog()
	get_viewport().set_input_as_handled()


func _on_paw_contact() -> void:
	if scarf_state != ScarfState.HUNG or not _can_reach_scarf():
		return
	scarf_state = ScarfState.FALLING
	scarf.texture = preload("res://assets/scarf_falling.png")
	var fall := create_tween().set_parallel()
	fall.tween_property(scarf, "position:x", SCARF_ON_STREET.x, 0.66)
	fall.tween_property(scarf, "position:y", SCARF_ON_STREET.y - 16.0, 0.66).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(scarf, "rotation", 0.53, 0.66)
	fall.finished.connect(_land_scarf)


func _land_scarf() -> void:
	scarf_state = ScarfState.ON_STREET
	scarf.texture = preload("res://assets/scarf_ground.png")
	scarf.rotation = 0.0
	scarf.position.y = GROUND_Y - scarf.texture.get_height() * scarf.scale.y * 0.5


func _talk_to_dog() -> void:
	met_dog = true
	match scarf_state:
		ScarfState.HUNG:
			dog.stop()
			dog.play(&"point")
			_say("仔仔  一阵风把我的围巾吹到那边的雨棚上啦！")
		ScarfState.FALLING, ScarfState.ON_STREET:
			_say("仔仔  下来啦！看看它落在哪块石板上了。")
		ScarfState.CARRIED:
			scarf_state = ScarfState.RETURNED
			_say("仔仔  找回来啦！谢谢你，羊羊。")
		ScarfState.RETURNED:
			_say("仔仔  下次起风，我可要把围巾系紧一点。")


func _near_dog() -> bool:
	return cat.position.distance_to(DOG_POSITION) < 105.0


func _can_pick_up() -> bool:
	return scarf_state == ScarfState.ON_STREET and cat.position.distance_to(SCARF_ON_STREET) < 63.0


func _can_reach_scarf() -> bool:
	var distance := SCARF_ON_AWNING.x - cat.position.x
	var facing := -1.0 if cat.sprite.flip_h else 1.0
	return absf(distance) < 69.0 and distance * facing > -9.0 and absf(cat.position.y - 307.0) < 12.0


func _update_hud() -> void:
	match scarf_state:
		ScarfState.HUNG:
			objective.text = "去找集市入口的仔仔" if not met_dog else "跳上雨棚，拨下仔仔的围巾"
		ScarfState.FALLING, ScarfState.ON_STREET:
			objective.text = "到街上捡起围巾"
		ScarfState.CARRIED:
			objective.text = "把围巾还给仔仔"
		ScarfState.RETURNED:
			objective.text = "已把围巾还给仔仔"

	var prompt := ""
	if _can_pick_up():
		prompt = "E  捡起围巾"
	elif _near_dog():
		prompt = "E  归还围巾" if scarf_state == ScarfState.CARRIED else "E  和仔仔说话"
	elif scarf_state == ScarfState.HUNG and _can_reach_scarf():
		prompt = "F  拨下围巾"
	hint.text = prompt
	hint_panel.visible = not prompt.is_empty()


func _say(line: String) -> void:
	dialogue.text = line
	dialogue_panel.show()
	dialogue_timer.start(4.7)


func _build_hud() -> void:
	hud_theme.default_font = UI_FONT
	var hud := CanvasLayer.new()
	add_child(hud)
	var panel := _panel(hud, Vector2(18, 15), Color("#fff4dd"))
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "屋顶集市"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", INK)
	column.add_child(title)
	objective = Label.new()
	objective.add_theme_font_size_override("font_size", 17)
	objective.add_theme_color_override("font_color", INK)
	column.add_child(objective)

	var controls_panel := _panel(hud, Vector2(18, 497), Color("#fff4dd"))
	var controls := Label.new()
	controls.text = "← → / A D  移动     Shift  跑     空格  跳     E  互动     F  拨爪"
	controls.add_theme_font_size_override("font_size", 16)
	controls.add_theme_color_override("font_color", INK)
	controls_panel.add_child(controls)

	hint_panel = _panel(hud, Vector2(1050, 497), Color("#fff4dd"))
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", INK)
	hint_panel.add_child(hint)
	hint_panel.hide()

	dialogue_panel = _panel(hud, Vector2(18, 108), Color("#fff4dd"))
	dialogue = Label.new()
	dialogue.add_theme_font_size_override("font_size", 19)
	dialogue.add_theme_color_override("font_color", INK)
	dialogue_panel.add_child(dialogue)
	dialogue_panel.hide()


func _panel(parent: Node, at: Vector2, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.theme = hud_theme
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	style.set_border_width_all(1)
	style.border_color = Color("#b99b78")
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _picture(texture: Texture2D, at: Vector2, width: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = at
	sprite.scale = Vector2.ONE * width / texture.get_width()
	add_child(sprite)


func _platform(at: Vector2, width: float) -> void:
	_solid(at + Vector2(0, 4), Vector2(width, 8), true)


func _solid(at: Vector2, dimensions: Vector2, one_way := false) -> void:
	var body := StaticBody2D.new()
	body.position = at
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = dimensions
	collision.shape = rectangle
	collision.one_way_collision = one_way
	body.add_child(collision)
	add_child(body)


func _bind_keys(action: StringName, keys: Array[int]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
