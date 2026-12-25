extends CharacterBody2D

signal paw_contact

const SPEED := 210.0
const RUN_SPEED := 320.0
const GRAVITY := 1090.0
const JUMP_SPEED := 474.0
const BODY_WIDTH := 11.0
const BODY_HEIGHT := 34.0
const CRAWL_HEIGHT := 19.0
const CRAWL_SPEED := 125.0
const POSTURE_SECONDS := 0.15
const SPRITE_SCALE := 0.40
const FEET_FROM_CENTER := 80.0
const DROP_SPEED := 100.0
const MOUTH_POSITIONS := {
	&"idle": [Vector2(202, 99), Vector2(207, 98), Vector2(202, 96), Vector2(201, 96), Vector2(204, 99), Vector2(205, 98)],
	&"walk": [Vector2(204, 102), Vector2(201, 102), Vector2(204, 98), Vector2(202, 102), Vector2(204, 99)],
	&"run": [Vector2(208, 105), Vector2(198, 111), Vector2(216, 114), Vector2(210, 106), Vector2(207, 110)],
	&"jump": [Vector2(204, 120), Vector2(205, 77), Vector2(209, 94), Vector2(213, 111), Vector2(209, 107), Vector2(206, 103)],
	&"swat": [Vector2(201, 99), Vector2(204, 102), Vector2(203, 110), Vector2(204, 118), Vector2(202, 101), Vector2(205, 99)],
}

const Piece := preload("res://game/collection/accessory.gd")
var accessory := Piece.new()
var pieces := [accessory]
var sprite := AnimatedSprite2D.new()
var landing_time := 0.0
var touch_direction := 0.0
var touch_running := false
var touch_jump_requested := false
var touch_swat_requested := false
var touch_drop_requested := false
var skipped_platform: StaticBody2D
var skipped_surface_y := 0.0
var dropping := false
var crawl_requested := false
var crawling := false
var posture_blend := 0.0
var shape := CollisionShape2D.new()
var rectangle := RectangleShape2D.new()
var scarf_anchor := Node2D.new()
var carried_scarf := preload("res://game/actors/carried_scarf.gd").new()
var lantern_anchor := Node2D.new()
var plank_anchor := Node2D.new()


const PHOTO_POSES := [[&"idle",0,"站好"],[&"groom",0,"坐下"],[&"groom",2,"舔爪"],[&"swat",3,"挥爪"],
	[&"photo",0,"歪头"],[&"photo",1,"招招手"],[&"photo",2,"伸懒腰"],
	[&"photo",3,"打滚"],[&"photo",4,"趴下"],[&"photo",5,"睡觉"],
	[&"groom",4,"眯眼笑"]]

static func add_photo_frames(frames: SpriteFrames) -> void:
	frames.add_animation(&"photo")
	for i in 6:
		var tile := AtlasTexture.new()
		tile.atlas = preload("res://assets/characters/photo_poses.png")
		tile.region = Rect2(i%3*250,i/3*210,250,210)
		tile.filter_clip = true
		frames.add_frame(&"photo",tile)

static func add_loops(frames: SpriteFrames, preview := false) -> void:
	# In place, the fifth walk frame repeats the extended paw just before wraparound.
	add_animation(frames, &"idle", 6, 9.0, true, [23.0, 1.0, 1.0, 1.0, 1.0, 5.0])
	add_animation(frames, &"groom", 6, 8.0, true, [9.0, 2.0, 2.0, 2.0, 2.0, 6.0])
	add_animation(frames, &"walk", 4 if preview else 5, 11.0, true)
	add_animation(frames, &"run", 5, 14.0, true)

func _ready() -> void:
	# Platform support should follow the center of the paws, not the full sprite.
	rectangle.size = Vector2(BODY_WIDTH, BODY_HEIGHT)
	shape.position.y = -BODY_HEIGHT / 2.0
	shape.shape = rectangle
	add_child(shape)

	sprite.sprite_frames = SpriteFrames.new()
	add_loops(sprite.sprite_frames)
	add_animation(sprite.sprite_frames, &"jump", 6, 10.0, false)
	add_animation(sprite.sprite_frames, &"swat", 6, 15.0, false)
	add_animation(sprite.sprite_frames, &"crawl", 6, 10.0, true, [], "market/")
	sprite.scale = Vector2.ONE * SPRITE_SCALE
	sprite.position.y = -FEET_FROM_CENTER * SPRITE_SCALE
	sprite.frame_changed.connect(_on_frame_changed)
	add_child(sprite)
	sprite.play(&"groom")
	sprite.add_child(accessory)
	var collection := preload("res://game/collection/collection.gd").new()
	if collection.reload(): set_outfit(collection.data.outfit)

	scarf_anchor.hide()
	scarf_anchor.add_child(carried_scarf)
	sprite.add_child(scarf_anchor)
	lantern_anchor.hide()
	sprite.add_child(lantern_anchor)
	plank_anchor.hide()
	sprite.add_child(plank_anchor)


func set_carrying_scarf(carrying: bool) -> void:
	scarf_anchor.visible = carrying
	carried_scarf.reset()
	if carrying:
		_update_carried_items()


func set_carrying_lantern(carrying: bool) -> void:
	lantern_anchor.visible = carrying
	if carrying:
		_update_carried_items()


func set_carrying_plank(carrying: bool) -> void:
	plank_anchor.visible = carrying
	if carrying:
		_update_carried_items()


func set_outfit(ids: Array) -> void:
	while pieces.size()<ids.size():
		var piece := Piece.new()
		sprite.add_child(piece)
		pieces.append(piece)
	for i in pieces.size():
		var part: Piece = pieces[i]
		part.item = ids[ids.size()-1-i] if i<ids.size() else -1
		part.visible = part.item>=0
		part.match_headwear(ids)
		part.queue_redraw()
	_place_accessory()

func _place_accessory() -> void:
	for piece in pieces:
		if piece.visible: piece.place(sprite.animation,sprite.frame,sprite.flip_h)

func _process(_delta: float) -> void:
	if accessory.item>=0: _place_accessory()
	if scarf_anchor.visible or lantern_anchor.visible or plank_anchor.visible:
		_update_carried_items()


func _update_carried_items() -> void:
	var facing := -1.0 if sprite.flip_h else 1.0
	var poses: Array = MOUTH_POSITIONS.get(sprite.animation, MOUTH_POSITIONS[&"idle"])
	var mouth: Vector2 = poses[sprite.frame]
	var mouth_offset := (mouth - Vector2(125, 105)) * Vector2(facing, 1.0)
	scarf_anchor.position = mouth_offset
	scarf_anchor.scale.x = facing
	carried_scarf.scale.x = facing
	lantern_anchor.position = mouth_offset
	lantern_anchor.scale.x = facing
	plank_anchor.position = mouth_offset
	plank_anchor.scale.x = facing


static func add_animation(
	frames: SpriteFrames, animation: StringName, count: int, fps: float, looping: bool, durations: Array[float] = [], directory := "characters/"
) -> void:
	frames.add_animation(animation)
	frames.set_animation_speed(animation, fps)
	frames.set_animation_loop(animation, looping)
	for i in count:
		var duration := durations[i] if i < durations.size() else 1.0
		frames.add_frame(animation, load("res://assets/%s%s_%d.png" % [directory, animation, i]), duration)


func _physics_process(delta: float) -> void:
	if crawling != crawl_requested:
		crawling = crawl_requested
		rectangle.size.y = CRAWL_HEIGHT if crawling else BODY_HEIGHT
		shape.position.y = -rectangle.size.y / 2.0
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
	if dropping or _swatting():
		direction = 0.0

	var target_speed := direction * (CRAWL_SPEED if crawling else (RUN_SPEED if running else SPEED))
	velocity.x = move_toward(velocity.x, target_speed, 1950.0 * delta)
	if dropping or _swatting():
		velocity.x = 0.0
	if direction != 0.0:
		sprite.flip_h = direction < 0.0

	velocity.y += GRAVITY * delta
	if grounded and jump_requested and not crawling and not starting_drop and not _swatting():
		velocity.y = -JUMP_SPEED
	move_and_slide()
	if scarf_anchor.visible:
		_update_carried_items()
		carried_scarf.advance(delta, velocity, is_on_floor(), FEET_FROM_CENTER - scarf_anchor.position.y - 2.0)
	if is_instance_valid(skipped_platform) and global_position.y > skipped_surface_y + BODY_HEIGHT + 2.0:
		remove_collision_exception_with(skipped_platform)
		skipped_platform = null
	if is_on_floor():
		dropping = false

	posture_blend = move_toward(posture_blend, 1.0 if crawling else 0.0, delta / POSTURE_SECONDS)
	_set_sprite_height(1.0)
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
	elif posture_blend > 0.0 and posture_blend < 1.0:
		# The fixed floor anchor keeps the paws planted through the posture change.
		sprite.animation = &"idle"
		sprite.pause()
		sprite.set_frame_and_progress(0, 0.0)
		_set_sprite_height(lerpf(1.0, 0.70, smoothstep(0.0, 1.0, posture_blend)))
	elif crawling:
		sprite.play(&"crawl")
		if absf(velocity.x) < 10.0:
			sprite.pause()
	elif absf(velocity.x) > 10.0:
		sprite.play(&"run" if running else &"walk")
	else:
		sprite.play(&"idle" if scarf_anchor.visible or lantern_anchor.visible or plank_anchor.visible else &"groom")


func _set_sprite_height(height: float) -> void:
	sprite.scale.y = SPRITE_SCALE * height
	sprite.position.y = -FEET_FROM_CENTER * sprite.scale.y


func _start_drop() -> bool:
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var platform := contact.get_collider() as StaticBody2D
		if platform == null or not platform.is_in_group(&"drop_through") or contact.get_normal().dot(up_direction) < 0.7:
			continue
		skipped_platform = platform
		skipped_surface_y = contact.get_position().y
		add_collision_exception_with(platform)
		dropping = true
		velocity.y = DROP_SPEED
		return true
	return false


func _swatting() -> bool:
	return sprite.animation == &"swat" and sprite.is_playing()


func _show_jump_frame(index: int) -> void:
	sprite.animation = &"jump"
	sprite.pause()
	sprite.set_frame_and_progress(index, 0.0)


func _on_frame_changed() -> void:
	if accessory.item>=0: _place_accessory()
	if _swatting() and sprite.frame == 2:
		paw_contact.emit()
