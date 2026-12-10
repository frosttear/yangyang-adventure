extends CharacterBody2D

signal paw_contact

const SPEED := 210.0
const RUN_SPEED := 320.0
const GRAVITY := 1090.0
const JUMP_SPEED := 474.0

var sprite := AnimatedSprite2D.new()
var landing_time := 0.0


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(49, 34)
	shape.position.y = -17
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
	if grounded and Input.is_action_just_pressed(&"swat") and not _swatting():
		sprite.stop()
		sprite.play(&"swat")
		landing_time = 0.0

	var direction := Input.get_axis(&"left", &"right")
	var running := Input.is_action_pressed(&"run")
	if _swatting():
		direction = 0.0

	var target_speed := direction * (RUN_SPEED if running else SPEED)
	velocity.x = move_toward(velocity.x, target_speed, 1950.0 * delta)
	if _swatting():
		velocity.x = 0.0
	if direction != 0.0:
		sprite.flip_h = direction < 0.0

	velocity.y += GRAVITY * delta
	if grounded and Input.is_action_just_pressed(&"jump") and not _swatting():
		velocity.y = -JUMP_SPEED
	move_and_slide()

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


func _swatting() -> bool:
	return sprite.animation == &"swat" and sprite.is_playing()


func _show_jump_frame(index: int) -> void:
	sprite.animation = &"jump"
	sprite.pause()
	sprite.set_frame_and_progress(index, 0.0)


func _on_frame_changed() -> void:
	if _swatting() and sprite.frame == 2:
		paw_contact.emit()
