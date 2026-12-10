extends CharacterBody2D

signal paw_contact

const SPEED := 210.0
const RUN_SPEED := 320.0
const GRAVITY := 1090.0
const JUMP_SPEED := 474.0
const BODY_HEIGHT := 34.0
const DROP_HOP_SPEED := 235.0
const DROP_GUIDE_SPEED := 485.0
const MOUTH_POSITIONS := {
	&"idle": [Vector2(202, 99), Vector2(207, 98), Vector2(202, 96), Vector2(201, 96), Vector2(204, 99), Vector2(205, 98)],
	&"walk": [Vector2(204, 102), Vector2(201, 102), Vector2(204, 98), Vector2(202, 102), Vector2(204, 99)],
	&"run": [Vector2(208, 105), Vector2(198, 111), Vector2(216, 114), Vector2(210, 106), Vector2(207, 110)],
	&"jump": [Vector2(204, 120), Vector2(205, 77), Vector2(209, 94), Vector2(213, 111), Vector2(209, 107), Vector2(206, 103)],
	&"swat": [Vector2(201, 99), Vector2(204, 102), Vector2(203, 110), Vector2(204, 118), Vector2(202, 101), Vector2(205, 99)],
}

var sprite := AnimatedSprite2D.new()
var landing_time := 0.0
var touch_direction := 0.0
var touch_running := false
var touch_jump_requested := false
var touch_swat_requested := false
var touch_drop_requested := false
var skipped_platform: StaticBody2D
var skipped_surface_y := 0.0
var guiding_drop := false
var drop_target_x := 0.0
var scarf_anchor := Node2D.new()


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	# Platform support should follow the center of the paws, not the full sprite.
	rectangle.size = Vector2(11, BODY_HEIGHT)
	shape.position.y = -BODY_HEIGHT / 2.0
	shape.shape = rectangle
	add_child(shape)

	sprite.sprite_frames = SpriteFrames.new()
	add_animation(sprite.sprite_frames, &"idle", 6, 9.0, true, [23.0, 1.0, 1.0, 1.0, 1.0, 5.0])
	add_animation(sprite.sprite_frames, &"walk", 5, 11.0, true)
	add_animation(sprite.sprite_frames, &"run", 5, 14.0, true)
	add_animation(sprite.sprite_frames, &"jump", 6, 10.0, false)
	add_animation(sprite.sprite_frames, &"swat", 6, 15.0, false)
	sprite.scale = Vector2.ONE * 0.40
	sprite.position.y = -32
	sprite.frame_changed.connect(_on_frame_changed)
	add_child(sprite)
	sprite.play(&"idle")

	var carried_scarf := Sprite2D.new()
	carried_scarf.texture = preload("res://assets/scarf_falling.png")
	carried_scarf.centered = false
	carried_scarf.offset = Vector2(-210, -275)
	carried_scarf.scale = Vector2.ONE * 0.11
	carried_scarf.rotation = 0.48
	scarf_anchor.hide()
	scarf_anchor.add_child(carried_scarf)
	sprite.add_child(scarf_anchor)


func set_carrying_scarf(carrying: bool) -> void:
	scarf_anchor.visible = carrying
	if carrying:
		_update_scarf_anchor()


func _process(_delta: float) -> void:
	if scarf_anchor.visible:
		_update_scarf_anchor()


func _update_scarf_anchor() -> void:
	var facing := -1.0 if sprite.flip_h else 1.0
	var mouth: Vector2 = MOUTH_POSITIONS[sprite.animation][sprite.frame]
	scarf_anchor.position = (mouth - Vector2(125, 105)) * Vector2(facing, 1.0)
	scarf_anchor.scale.x = facing


static func add_animation(
	frames: SpriteFrames, animation: StringName, count: int, fps: float, looping: bool, durations: Array[float] = []
) -> void:
	frames.add_animation(animation)
	frames.set_animation_speed(animation, fps)
	frames.set_animation_loop(animation, looping)
	for i in count:
		var duration := durations[i] if i < durations.size() else 1.0
		frames.add_frame(animation, load("res://assets/%s_%d.png" % [animation, i]), duration)


func _physics_process(delta: float) -> void:
	var grounded := is_on_floor()
	var jump_requested := touch_jump_requested or Input.is_action_just_pressed(&"jump")
	var swat_requested := touch_swat_requested or Input.is_action_just_pressed(&"swat")
	var drop_requested := touch_drop_requested or Input.is_action_just_pressed(&"drop")
	touch_jump_requested = false
	touch_drop_requested = false
	touch_swat_requested = false
	var starting_drop := grounded and drop_requested and not _swatting() and _start_drop()
	if grounded and swat_requested and not starting_drop and not _swatting():
		sprite.stop()
		sprite.play(&"swat")
		landing_time = 0.0

	var direction := Input.get_axis(&"left", &"right")
	var running := Input.is_action_pressed(&"run")
	if touch_direction != 0.0:
		direction = touch_direction
		running = touch_running
	if guiding_drop:
		direction = signf(drop_target_x - global_position.x)
	elif _swatting():
		direction = 0.0

	var target_speed := direction * (RUN_SPEED if running else SPEED)
	velocity.x = move_toward(velocity.x, target_speed, 1950.0 * delta)
	if guiding_drop:
		velocity.x = clampf((drop_target_x - global_position.x) / delta, -DROP_GUIDE_SPEED, DROP_GUIDE_SPEED)
	elif _swatting():
		velocity.x = 0.0
	if direction != 0.0:
		sprite.flip_h = direction < 0.0

	velocity.y += GRAVITY * delta
	if grounded and jump_requested and not starting_drop and not _swatting():
		velocity.y = -JUMP_SPEED
	move_and_slide()
	if is_instance_valid(skipped_platform) and global_position.y > skipped_surface_y + BODY_HEIGHT + 2.0:
		remove_collision_exception_with(skipped_platform)
		skipped_platform = null
	if is_on_floor():
		guiding_drop = false

	if _swatting():
		return
	if not is_on_floor():
		landing_time = 0.0
		_show_jump_frame(1 if velocity.y < -120.0 else (2 if velocity.y < 95.0 else 3))
		return
	if not grounded:
		landing_time = 0.10
	if landing_time > 0.0:
		landing_time -= delta
		_show_jump_frame(4)
	elif absf(velocity.x) > 10.0:
		sprite.play(&"run" if running else &"walk")
	else:
		sprite.play(&"idle")


func _start_drop() -> bool:
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var platform := contact.get_collider() as StaticBody2D
		if platform == null or not platform.has_meta(&"drop_to") or contact.get_normal().dot(up_direction) < 0.7:
			continue
		skipped_platform = platform
		skipped_surface_y = contact.get_position().y
		add_collision_exception_with(platform)
		var lower: Rect2 = platform.get_meta(&"drop_to")
		if lower.has_area():
			drop_target_x = clampf(global_position.x, lower.position.x + 16.0, lower.end.x - 16.0)
			guiding_drop = true
			velocity.y = -DROP_HOP_SPEED
		else:
			velocity.y = 100.0
		return true
	return false


func _swatting() -> bool:
	return sprite.animation == &"swat" and sprite.is_playing()


func _show_jump_frame(index: int) -> void:
	sprite.animation = &"jump"
	sprite.pause()
	sprite.set_frame_and_progress(index, 0.0)


func _on_frame_changed() -> void:
	if _swatting() and sprite.frame == 2:
		paw_contact.emit()
