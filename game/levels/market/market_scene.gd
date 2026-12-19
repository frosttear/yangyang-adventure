extends Node2D
const Platform := preload("res://game/platform/platform.gd")

const Cat := preload("res://game/actors/cat.gd")
const TouchControls := preload("res://game/ui/touch_controls.gd")
const TaskJournal := preload("res://game/ui/task_journal.gd")
const ClearScreen := preload("res://game/ui/clear_screen.gd")
const EndingCamera := preload("res://game/ui/ending_camera.gd")
const Memories := preload("res://game/core/memories.gd")
const Market := preload("res://game/levels/market/market.gd")
const ChapterSave := preload("res://game/core/chapter_save.gd")
const SCARF_TASK := &"zaizai_scarf"
const SCARF_COMPLETE := "一阵风把仔仔的围巾吹上了雨棚。羊羊爬上去拨下围巾，跑回街上捡给他。仔仔刚围好，耳朵又竖了起来。都这个时候了，怎么还没听见铃声？"
const GROUND_Y := 471.0
const SCARF_ON_AWNING := Vector2(1088, 305)
const SCARF_ON_STREET := Vector2(1138, GROUND_Y)
const DOG_POSITION := Vector2(219, GROUND_Y)
const AWNING_FLOOR_Y := 310.0
const Hud := preload("res://game/ui/hud_style.gd")
const INK := Hud.INK
const UI_FONT := preload("res://assets/ui/town-ui.otf")

enum ScarfState { HUNG, FALLING, ON_STREET, CARRIED, RETURNED }
enum Speaker { YANGYANG, ZAIZAI, MAPLE, MOUSE, PANDA, RABBIT, BEAR }
const SPEAKER_NAMES := ["羊羊", "仔仔", "枫叶", "小鼠", "熊猫", "兔子", "小熊"]

var cat := Cat.new()
var dog := AnimatedSprite2D.new()
var scarf := Sprite2D.new()
var dog_scarf := Node2D.new()
var scarf_state := ScarfState.HUNG
var replaying := false
var replay_detail := Vector2i.ZERO
var checkpoint := ChapterSave.Checkpoint.NONE
var saved_book_chapter := -1
var show_opening := false
var opening_layer: CanvasLayer
var hud_layer: CanvasLayer
var met_dog := false
var objective: Label
var hint: Label
var objective_panel: PanelContainer
var hint_panel: PanelContainer
var controls_panel: PanelContainer
var save_notice: PanelContainer
var save_notice_icon: TextureRect
var save_notice_label: Label
var save_notice_tween: Tween
var touch_controls := TouchControls.new()
var journal := TaskJournal.new()
var chapter := Market.new()
var music := AudioStreamPlayer.new()
var first_snow_art := preload("res://game/levels/windmill/windmill_art.gd").new("first_snow", ChapterSave.FirstSnow.ART)
var rain_art := preload("res://game/levels/windmill/windmill_art.gd").new("rain", preload("res://game/levels/rain/rain_state.gd").ART)
var garden_art := preload("res://game/levels/windmill/windmill_art.gd").new("garden", preload("res://game/levels/garden/garden_state.gd").ART)
var tide_art := preload("res://game/levels/windmill/windmill_art.gd").new("tide", preload("res://game/levels/tide/tide_state.gd").ART)
var workshop_art := preload("res://game/levels/windmill/windmill_art.gd").new("workshop", preload("res://game/levels/workshop/workshop_state.gd").ART)
var snow_art := preload("res://game/levels/windmill/windmill_art.gd").new("snow", ["slope", "posthouse", "winterletter", "parcel"])
var second_art := preload("res://game/levels/windmill/windmill_art.gd").new()
var location_label: Label
var dialogue: Label
var dialogue_name: Label
var dialogue_portrait: TextureRect
var dialogue_item: TextureRect
var portraits: Dictionary[Speaker, AtlasTexture]
var dialogue_panel: PanelContainer
var hud_theme := Theme.new()
var dialogue_timer := Timer.new()


func _ready() -> void:
	_bind_keys(&"left", [KEY_A, KEY_LEFT])
	_bind_keys(&"right", [KEY_D, KEY_RIGHT])
	_bind_keys(&"jump", [KEY_SPACE])
	_bind_keys(&"drop", [KEY_DOWN, KEY_S])
	_bind_keys(&"run", [KEY_SHIFT])
	_bind_keys(&"interact", [KEY_E])
	_bind_keys(&"swat", [KEY_F])

	_draw_street()
	_solid(Vector2(Market.STREET_WIDTH / 2, GROUND_Y + 35), Vector2(Market.STREET_WIDTH, 70))
	_solid(Vector2(34, 274), Vector2(68, 548))
	_solid(Vector2(Market.STREET_WIDTH - 34, 274), Vector2(68, 548))

	_picture(preload("res://assets/market/crate.png"), Vector2(590, 408), 117)
	_platform(Vector2(599, 424), 699.0)
	_picture(preload("res://assets/market/sill.png"), Vector2(731, 360), 149)
	_platform(Vector2(739, 367), 872.0)
	_picture(preload("res://assets/market/awning.png"), Vector2(890, 263), 224)
	_platform(Vector2(946, AWNING_FLOOR_Y), 1098.0)
	_picture(preload("res://assets/market/crate.png"), Vector2(1449, 412), 103)
	_platform(Vector2(1457, 424), 1540.0)
	_picture(preload("res://assets/market/sill.png"), Vector2(1518, 370), 136)
	_platform(Vector2(1526, 377), 1644.0)

	scarf.texture = preload("res://assets/market/scarf_hung.png")
	scarf.position = SCARF_ON_AWNING
	scarf.scale = Vector2.ONE * 0.077
	add_child(scarf)

	dog.sprite_frames = SpriteFrames.new()
	Cat.add_animation(dog.sprite_frames, &"point", 5, 8.0, false, [1.0, 1.0, 3.0, 5.0, 1.0])
	Cat.add_animation(dog.sprite_frames, &"look", 6, 8.0, false, [1.0, 1.0, 3.0, 3.0, 1.0, 1.0], "market/")
	Cat.add_animation(dog.sprite_frames, &"receive", 7, 8.0, false, [1.0, 2.0, 2.0, 3.0, 2.0, 1.0, 2.0], "market/")
	dog.sprite_frames.add_animation(&"idle")
	dog.sprite_frames.add_frame(&"idle", dog.sprite_frames.get_frame_texture(&"point", 0))
	dog.scale = Vector2.ONE * 0.43
	dog.position = DOG_POSITION + Vector2(0, -35)
	add_child(dog)
	dog.play(&"idle")
	dog.animation_finished.connect(_on_dog_animation_finished)
	dog.frame_changed.connect(_on_dog_frame_changed)
	_build_dog_scarf()

	cat.position = Vector2(104, GROUND_Y)
	cat.paw_contact.connect(_on_paw_contact)
	add_child(cat)
	cat.z_index = 2
	var theme: AudioStreamOggVorbis = preload("res://assets/audio/stone-market.ogg").duplicate()
	theme.loop = true
	music.stream = theme
	music.volume_db = -13.0
	add_child(music)
	music.play()
	_build_hud()
	chapter.town = self
	add_child(chapter)
	var look_timer := Timer.new()
	look_timer.wait_time = 5.0
	look_timer.timeout.connect(_dog_look_around)
	add_child(look_timer)
	look_timer.start()
	journal.add_task(SCARF_TASK, "仔仔的围巾", "去找集市入口的仔仔")
	dialogue_timer.one_shot = true
	dialogue_timer.timeout.connect(func() -> void: dialogue_panel.hide())
	add_child(dialogue_timer)
	if checkpoint == ChapterSave.Checkpoint.WINDMILL:
		_start_windmill(replay_detail if replaying else ChapterSave.load_windmill())
	elif checkpoint == ChapterSave.Checkpoint.FIRST_SNOW:
		_start_first_snow(replay_detail if replaying else ChapterSave.load_detail(checkpoint))
	elif checkpoint == ChapterSave.Checkpoint.RAIN:
		_start_rain(replay_detail if replaying else ChapterSave.load_detail(checkpoint))
	elif checkpoint == ChapterSave.Checkpoint.GARDEN:
		_start_garden(replay_detail if replaying else ChapterSave.load_detail(checkpoint))
	elif checkpoint == ChapterSave.Checkpoint.TIDE:
		_start_tide(replay_detail if replaying else ChapterSave.load_detail(checkpoint))
	elif checkpoint == ChapterSave.Checkpoint.WORKSHOP:
		_start_workshop(replay_detail if replaying else ChapterSave.load_detail(checkpoint))
	elif checkpoint == ChapterSave.Checkpoint.SNOW:
		_start_snow(replay_detail if replaying else ChapterSave.load_detail(checkpoint))
	elif checkpoint != ChapterSave.Checkpoint.NONE:
		_restore_checkpoint()
	elif show_opening:
		_show_opening()
	_update_hud()


func _restore_checkpoint() -> void:
	met_dog = true
	scarf_state = ScarfState.RETURNED
	scarf.hide()
	dog_scarf.show()
	journal.complete_task(SCARF_TASK, SCARF_COMPLETE)
	chapter.begin()
	if checkpoint == ChapterSave.Checkpoint.PROLOGUE:
		cat.position = Vector2(320, GROUND_Y)
	else:
		chapter.restore_market(checkpoint)


func _physics_process(_delta: float) -> void:
	cat.crawl_requested = chapter.should_crawl()


func _process(_delta: float) -> void:
	chapter.update_street_camera()
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact") or event.is_echo():
		return
	_interact()
	get_viewport().set_input_as_handled()


func _interact() -> void:
	if opening_layer:
		return
	if chapter.interact():
		return
	if _can_pick_up():
		scarf_state = ScarfState.CARRIED
		journal.update_task(SCARF_TASK, "把围巾还给仔仔")
		scarf.hide()
		cat.set_carrying_scarf(true)
		_say(Speaker.YANGYANG, "仔仔，别找啦！围巾在我这儿！")
	elif _near_dog():
		_talk_to_dog()


func _on_paw_contact() -> void:
	if chapter.swat():
		return
	if scarf_state != ScarfState.HUNG or not _can_reach_scarf():
		return
	scarf_state = ScarfState.FALLING
	journal.update_task(SCARF_TASK, "到街上捡起围巾")
	scarf.texture = preload("res://assets/market/scarf_falling.png")
	var fall := create_tween().set_parallel()
	fall.tween_property(scarf, "position:x", SCARF_ON_STREET.x, 0.66)
	fall.tween_property(scarf, "position:y", SCARF_ON_STREET.y - 16.0, 0.66).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(scarf, "rotation", 0.53, 0.66)
	fall.finished.connect(_land_scarf)


func _land_scarf() -> void:
	scarf_state = ScarfState.ON_STREET
	scarf.texture = preload("res://assets/market/scarf_ground.png")
	scarf.rotation = 0.0
	scarf.position.y = GROUND_Y - scarf.texture.get_height() * scarf.scale.y * 0.5


func _talk_to_dog() -> void:
	met_dog = true
	match scarf_state:
		ScarfState.HUNG:
			journal.update_task(SCARF_TASK, "跳上雨棚，拨下仔仔的围巾")
			dog.stop()
			dog.play(&"point")
			_say(Speaker.ZAIZAI, "羊羊，不许笑啊！我就松了那么一下，想重系个结……你看雨棚上。")
		ScarfState.FALLING, ScarfState.ON_STREET:
			_say(Speaker.ZAIZAI, "掉了掉了！我接——哎？哪儿去了？")
		ScarfState.CARRIED:
			scarf_state = ScarfState.RETURNED
			journal.complete_task(SCARF_TASK, SCARF_COMPLETE)
			dog.stop()
			dog.play(&"receive")
			chapter.begin()
			save_checkpoint(ChapterSave.Checkpoint.PROLOGUE)
			_say(Speaker.ZAIZAI, "谢啦！这回我非打俩死结不可。哎，我光顾着找围巾，开张铃响了吗？")
		ScarfState.RETURNED:
			if chapter.bell_rung:
				_say(Speaker.ZAIZAI, "这回听清了！一激动，差点又把围巾甩出去。")
			else:
				_say(Speaker.ZAIZAI, "刚还瞧见枫叶在阁楼探头呢。就雨棚旁边那扇窗。")


func _build_dog_scarf() -> void:
	# A front-facing neck wrap and hanging end reuse the original knit texture.
	var knit := preload("res://assets/market/scarf_ground.png")
	var ends := Sprite2D.new()
	ends.texture = knit
	ends.region_enabled = true
	ends.region_rect = Rect2(492, 270, 370, 365)
	ends.position = Vector2(50, 28)
	ends.scale = Vector2(0.11, 0.16)
	dog_scarf.add_child(ends)

	var wrap := Polygon2D.new()
	wrap.texture = knit
	wrap.polygon = PackedVector2Array([
		Vector2(22, -17), Vector2(33, -11), Vector2(59, -9), Vector2(75, -18),
		Vector2(70, 1), Vector2(61, 11), Vector2(39, 9), Vector2(25, 1),
	])
	wrap.uv = PackedVector2Array([
		Vector2(173, 160), Vector2(225, 188), Vector2(355, 231), Vector2(469, 213),
		Vector2(448, 282), Vector2(403, 327), Vector2(302, 318), Vector2(208, 253),
	])
	dog_scarf.add_child(wrap)
	dog_scarf.hide()
	dog.add_child(dog_scarf)


func _on_dog_animation_finished() -> void:
	dog.play(&"idle")


func _dog_look_around() -> void:
	if scarf_state != ScarfState.RETURNED and dog.animation == &"idle":
		dog.play(&"look")


func _on_dog_frame_changed() -> void:
	if dog.animation != &"receive":
		return
	if dog.frame == 3:
		cat.set_carrying_scarf(false)
		scarf.position = Vector2(247, 430)
		scarf.texture = preload("res://assets/market/scarf_ground.png")
		scarf.scale = Vector2.ONE * 0.032
		scarf.show()
	elif dog.frame == 4:
		scarf.hide()
		dog_scarf.show()


func _near_dog() -> bool:
	return cat.position.distance_to(DOG_POSITION) < 105.0


func _can_pick_up() -> bool:
	return scarf_state == ScarfState.ON_STREET and cat.position.distance_to(SCARF_ON_STREET) < 63.0


func _can_reach_scarf() -> bool:
	var distance := SCARF_ON_AWNING.x - cat.position.x
	var facing := -1.0 if cat.sprite.flip_h else 1.0
	return absf(distance) < 69.0 and distance * facing > -9.0 and absf(cat.position.y - AWNING_FLOOR_Y) < 12.0


func _update_hud() -> void:
	location_label.text = chapter.heading()
	var task_id := Market.MAIN if chapter.started else SCARF_TASK
	if journal.tasks.has(Market.LETTER):
		task_id = Market.LETTER
	if journal.tasks.has(Market.APPLES):
		task_id = Market.APPLES
	if journal.tasks.has(Market.LANTERN):
		task_id = Market.LANTERN
	if chapter.night == Market.Night.FINISHED:
		objective.text = "去点心摊吃熊猫留的点心"
	elif chapter.finished and task_id == Market.MAIN:
		objective.text = "去点心摊旁找兔子" if chapter.rabbit_ready else "点心摊旁有人过来了"
	else:
		objective.text = journal.tasks[task_id].progress

	var prompt := _swat_prompt()
	var key := "F"
	if prompt.is_empty():
		prompt = chapter.interact_hint()
		key = "E"
	if not prompt.is_empty():
		prompt = prompt if touch_controls.visible else key + "  " + prompt
	elif _can_pick_up():
		prompt = "捡起围巾" if touch_controls.visible else "E  捡起围巾"
	elif _near_dog():
		prompt = "归还围巾" if scarf_state == ScarfState.CARRIED else "和仔仔说话"
		if not touch_controls.visible:
			prompt = "E  " + prompt
	touch_controls.action_available = not prompt.is_empty()
	var speaking := not dialogue_timer.is_stopped()
	var line := dialogue_name.text+"「"+dialogue.text+"」" if speaking else ""
	var external := hud_layer.visible and touch_controls.present_hud(location_label.text,objective.text,line,prompt)
	objective_panel.visible = not external
	dialogue_panel.visible = speaking and (not external or dialogue_item.visible)
	hint.text = prompt
	hint_panel.visible = not prompt.is_empty()
	if not prompt.is_empty():
		_place_hint()


func _place_hint() -> void:
	var feet := cat.get_global_transform_with_canvas().origin
	hint_panel.reset_size()
	var extent := hint_panel.size
	var left := clampf(feet.x - extent.x * 0.5, 12, 1268 - extent.x)
	var below := TouchControls.SCENE_HEIGHT - extent.y - 10
	if not touch_controls.visible:
		below = controls_panel.position.y - extent.y - 8
	var top := feet.y - 86 - extent.y
	for y in [top, feet.y + 14, below]:
		if y < 8 or y > below: continue
		var area := Rect2(Vector2(left, y), extent).grow(5)
		if area.intersects(objective_panel.get_rect()): continue
		if dialogue_panel.visible and area.intersects(dialogue_panel.get_rect()): continue
		if journal.open_button.visible and area.intersects(journal.open_button.get_rect()): continue
		hint_panel.position = area.position + Vector2(5, 5)
		return
	hint_panel.position = Vector2(left, below)


func _say(speaker: Speaker, line: String, item: Texture2D = null) -> void:
	dialogue_portrait.texture = portraits[speaker]
	dialogue_item.texture = item
	dialogue_item.visible = item != null
	dialogue_name.text = SPEAKER_NAMES[speaker]
	# Leave room for the portrait and, when present, the item being discussed.
	var width := UI_FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
	dialogue.custom_minimum_size.x = minf(width+4,680 if item else 790)
	dialogue.size.x = dialogue.custom_minimum_size.x
	dialogue.text = line
	dialogue_panel.reset_size()
	dialogue_panel.show()
	preload("res://game/ui/page_motion.gd").reveal(dialogue_panel,0.65)
	dialogue_timer.start(4.7)


func _build_hud() -> void:
	hud_theme.default_font = UI_FONT
	var hud := CanvasLayer.new()
	hud_layer = hud
	add_child(hud)
	objective_panel = _panel(hud, Vector2(18, 15), Color("#fff4dd"))
	objective_panel.add_theme_stylebox_override("panel",Hud.paper(true))
	objective_panel.minimum_size_changed.connect(objective_panel.reset_size)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",0)
	objective_panel.add_child(column)
	location_label = Label.new()
	location_label.add_theme_font_size_override("font_size", 24)
	location_label.add_theme_color_override("font_color", Hud.TEAL)
	column.add_child(location_label)
	objective = Label.new()
	objective.add_theme_font_size_override("font_size", 22)
	objective.add_theme_color_override("font_color", INK)
	column.add_child(objective)

	controls_panel = _panel(hud, Vector2(18, 497), Color("#fff4dd"))
	var controls := Label.new()
	controls.text = "← → / A D  移动     Shift  跑     空格  跳     E  互动     F  拨爪     ↓ / S  下跳"
	controls.add_theme_font_size_override("font_size", 16)
	controls.add_theme_color_override("font_color", INK)
	controls_panel.add_child(controls)

	hint_panel = _panel(hud, Vector2(1050, 497), Color("#fff4dd"))
	var ribbon := Hud.paper()
	ribbon.bg_color = Hud.GOLD
	ribbon.border_color = Color("#955a31")
	hint_panel.add_theme_stylebox_override("panel", ribbon)
	hint = Label.new()
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", INK)
	hint_panel.add_child(hint)
	hint_panel.hide()

	portraits = {
		Speaker.YANGYANG: _portrait(preload("res://assets/characters/idle_0.png"), Rect2(123, 37, 97, 97)),
		Speaker.ZAIZAI: _portrait(preload("res://assets/characters/point_0.png"), Rect2(111, 10, 112, 112)),
	}
	dialogue_panel = _panel(hud, Vector2(18, 108), Color("#fff4dd"))
	dialogue_panel.minimum_size_changed.connect(dialogue_panel.reset_size)
	var dialogue_row := HBoxContainer.new()
	dialogue_row.add_theme_constant_override("separation", 12)
	dialogue_panel.add_child(dialogue_row)
	dialogue_portrait = TextureRect.new()
	dialogue_portrait.custom_minimum_size = Vector2(76, 76)
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_row.add_child(dialogue_portrait)
	var speech := VBoxContainer.new()
	speech.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dialogue_row.add_child(speech)
	dialogue_name = Label.new()
	dialogue_name.add_theme_font_size_override("font_size", 22)
	dialogue_name.add_theme_color_override("font_color", Hud.TEAL)
	speech.add_child(dialogue_name)
	dialogue = Label.new()
	dialogue.add_theme_font_size_override("font_size", 23)
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.add_theme_color_override("font_color", INK)
	speech.add_child(dialogue)
	dialogue_item = TextureRect.new()
	dialogue_item.custom_minimum_size = Vector2(110, 70)
	dialogue_item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_row.add_child(dialogue_item)
	dialogue_panel.hide()

	touch_controls.hide()
	hud.add_child(touch_controls)
	hud.move_child(hint_panel, -1)
	touch_controls.activated.connect(_enable_touch_controls)
	touch_controls.movement_changed.connect(_on_touch_movement)
	touch_controls.action_requested.connect(_on_touch_action)
	journal.replaying = replaying
	journal.theme = hud_theme
	hud.add_child(journal)
	journal.opening.connect(_guide_market)
	journal.visibility_toggled.connect(_on_journal_toggled)
	_build_save_notice(hud)
	if TouchControls.device_has_touch():
		_enable_touch_controls()


func _build_save_notice(hud: CanvasLayer) -> void:
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	save_notice = _panel(overlay, Vector2.ZERO, Color("#fff4dd"))
	save_notice.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	save_notice.offset_left = -218
	save_notice.offset_right = -18
	_place_save_notice(63)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	save_notice.add_child(row)
	save_notice_icon = TextureRect.new()
	save_notice_icon.texture = portraits[Speaker.YANGYANG]
	save_notice_icon.custom_minimum_size = Vector2(30, 30)
	save_notice_icon.pivot_offset = Vector2(15, 15)
	save_notice_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	save_notice_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	save_notice_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(save_notice_icon)
	save_notice_label = Label.new()
	save_notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_notice_label.add_theme_font_size_override("font_size", 18)
	save_notice_label.add_theme_color_override("font_color", INK)
	row.add_child(save_notice_label)
	save_notice.hide()


func _place_save_notice(bottom_margin: float) -> void:
	save_notice.offset_top = -bottom_margin - 51
	save_notice.offset_bottom = -bottom_margin


func save_checkpoint(progress: ChapterSave.Checkpoint, detail := Vector2i.ZERO, moves := PackedByteArray()) -> bool:
	if replaying:
		return false
	if ChapterSave.trial:
		return ChapterSave.save_checkpoint(progress,detail,moves)
	if save_notice_tween and save_notice_tween.is_running():
		save_notice_tween.kill()
	save_notice.modulate.a = 1.0
	save_notice_icon.rotation = 0.0
	save_notice_label.text = "自动保存中…"
	save_notice.show()
	var saved := ChapterSave.save_checkpoint(progress, detail, moves)
	save_notice_tween = create_tween()
	if saved:
		save_notice_tween.tween_property(save_notice_icon, "rotation", TAU, 0.95)
	else:
		save_notice_label.text = "自动保存失败"
		save_notice_tween.tween_interval(2.1)
	save_notice_tween.tween_property(save_notice, "modulate:a", 0.0, 0.22)
	save_notice_tween.tween_callback(save_notice.hide)
	return saved


func _show_opening() -> void:
	_show_story_text(
		"石板集市开张前",
		"羊羊住在一座红瓦小镇。每逢集市日，街坊们就到石板街上摆摊，等屋顶的开张铃一响，再掀开摊布。\n\n今天离开张还有一会儿。羊羊刚走到街口，就看见仔仔在街边直转悠。",
		"走进小镇",
		_close_opening
	)


func show_market_ending() -> void:
	dialogue_timer.stop()
	dialogue_panel.hide()
	_show_story_text(
		"石板集市的第一个傍晚",
		"早上，仔仔满街找围巾。等羊羊把围巾还给他，两人才发现，今天还没听见开张铃。多亏枫叶和小鼠帮忙，屋顶上终于响起了铃声。\n\n兔子还剩最后一封邀请函。羊羊把它送到了二楼的蓝窗边，又帮小熊打开小门，在排水沟上铺了块木板。车轮一过沟，满街都是苹果香。\n\n天黑了，羊羊挂起的灯照亮了巷口。小鼠终于探出头，跑向点心摊。熊猫掀开锅盖，早上答应给羊羊留的那盘点心，还冒着热气。",
		"看结局图",
		_show_market_ending_illustration
	)


func _show_story_text(title: String, body: String, button_label: String, action: Callable) -> void:
	var shade := _open_story_layer()
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := _panel(center, Vector2.ZERO, Color("#fff4dd"))
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = 675
	page.add_theme_constant_override("separation", 16)
	panel.add_child(page)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 31)
	heading.add_theme_color_override("font_color", INK)
	page.add_child(heading)
	var story := Label.new()
	story.text = body
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.add_theme_font_size_override("font_size", 22)
	story.add_theme_color_override("font_color", INK)
	page.add_child(story)
	var proceed := _story_button(button_label, action)
	proceed.size_flags_horizontal = Control.SIZE_SHRINK_END
	page.add_child(proceed)
	proceed.grab_focus()


func _show_market_ending_illustration() -> void:
	Memories.remember(1)
	var shade := _open_story_layer()
	shade.color = Color("#241913")
	ClearScreen.stamp(shade, "第一关 cleared",Vector2(1010,110))
	var next := _story_button("返回主菜单", _market_title) if Platform.market_only else _story_button("进入下一关", _start_windmill)
	ClearScreen.primary(next)
	next.position = Vector2(1007,255)
	next.size = Vector2(240,70)
	shade.add_child(next)
	var camera := EndingCamera.mount(shade,preload("res://assets/market/market-ending.webp"),EndingCamera.Level.MARKET,next)
	if Platform.windmill_demo and Platform.current is Platform.WeChat:
		Platform.current.prefetch_windmill()
		camera.settled.connect(second_art.start.bind(self), CONNECT_ONE_SHOT)
	elif not Platform.market_only:
		second_art.start(self)


func _market_title() -> void:
	get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")


func _start_windmill(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/windmill/windmill.gd").new()
	if not Platform.windmill_demo:
		story.ending_shown.connect(snow_art.start.bind(self))
		story.next_level.connect(_start_snow)
	_start_book(story, detail, second_art, ChapterSave.Checkpoint.WINDMILL, story.S.END)


func _start_snow(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/snow/snow.gd").new()
	story.ending_shown.connect(workshop_art.start.bind(self))
	story.next_level.connect(_start_workshop)
	_start_book(story, detail, snow_art, ChapterSave.Checkpoint.SNOW, story.S.END)


func _start_workshop(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/workshop/workshop.gd").new()
	story.ending_shown.connect(tide_art.start.bind(self))
	story.next_level.connect(_start_tide)
	_start_book(story, detail, workshop_art, ChapterSave.Checkpoint.WORKSHOP, story.S.END)


func _start_tide(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/tide/tide.gd").new()
	story.ending_shown.connect(garden_art.start.bind(self))
	story.next_level.connect(_start_garden)
	if not replaying: story.moves = ChapterSave.load_moves()
	_start_book(story, detail, tide_art, ChapterSave.Checkpoint.TIDE, story.S.END)


func _start_garden(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/garden/garden.gd").new()
	story.ending_shown.connect(rain_art.start.bind(self))
	story.next_level.connect(_start_rain)
	story.music = music
	_start_book(story, detail, garden_art, ChapterSave.Checkpoint.GARDEN, story.S.END)


func _start_rain(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/rain/rain.gd").new()
	story.ending_shown.connect(first_snow_art.start.bind(self))
	story.next_level.connect(_start_first_snow)
	_start_book(story, detail, rain_art, ChapterSave.Checkpoint.RAIN, story.S.END)

func _start_first_snow(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/first_snow/first_snow.gd").new()
	_start_book(story, detail, first_snow_art, ChapterSave.Checkpoint.FIRST_SNOW, story.S.END)


func _start_book(story: Control, detail: Vector2i, art: RefCounted, level: ChapterSave.Checkpoint, ending: int) -> void:
	var shade := _open_story_layer()
	shade.color = Color("#38251c")
	opening_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	touch_controls.set_process_input(false)
	set_process_unhandled_input(false)
	# Only chapter boundaries and the ending may write or show the save notice.
	# Loading an old mid-chapter save must not roll it back at a room transition.
	var starts: Array = ChapterSave.BOOK_STARTS[level]
	saved_book_chapter = -1
	if checkpoint==level:
		saved_book_chapter = starts.size() if detail.x==ending else ChapterSave.book_chapter(level,detail.x)
	story.checkpoint.connect(func(data: Vector2i) -> void:
		if data.x==ending:
			var number := level-ChapterSave.Checkpoint.WINDMILL+2
			Memories.remember(number)
			if detail.x!=ending and level!=ChapterSave.Checkpoint.FIRST_SNOW:
				EndingCamera.play_story(story,story.buttons,number,art.textures)
		var milestone := starts.size() if data.x==ending else starts.find(data.x)
		if replaying or milestone<=saved_book_chapter: return
		var margin := 112 if data.x==ending else 8
		if level==ChapterSave.Checkpoint.RAIN and not story.walk: margin = 115
		if level==ChapterSave.Checkpoint.FIRST_SNOW and not story.walk:
			margin = 335 if data.x==ChapterSave.FirstSnow.Stage.HIDE else 115
		if get_window().content_scale_size.y > TouchControls.SCENE_HEIGHT:
			margin += TouchControls.STRIP_HEIGHT
		_place_save_notice(margin)
		if save_checkpoint(level,data):
			saved_book_chapter = milestone)
	shade.add_child(story)
	save_notice.get_parent().reparent(opening_layer)
	_place_save_notice(8 + maxi(0, get_window().content_scale_size.y - TouchControls.SCENE_HEIGHT))
	story.journal.replaying = replaying
	story.begin(detail, art)


func _open_story_layer() -> ColorRect:
	if opening_layer:
		opening_layer.hide()
		opening_layer.queue_free()
	cat.set_physics_process(false)
	journal.set_process_unhandled_key_input(false)
	touch_controls.reset_input()
	hud_layer.hide()
	if touch_controls.visible:
		TouchControls.fit_game(get_window(), false)
	opening_layer = CanvasLayer.new()
	opening_layer.layer = 5
	add_child(opening_layer)
	var shade := ColorRect.new()
	shade.color = Color("#241913aa")
	opening_layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Anchor recap and ending controls above the hidden touch strip.
	shade.offset_bottom = -maxi(0, get_window().content_scale_size.y - TouchControls.SCENE_HEIGHT)
	return shade


func _story_button(label: String, action: Callable, primary := true) -> Button:
	var proceed := Button.new()
	proceed.text = label
	proceed.theme = hud_theme
	proceed.custom_minimum_size = Vector2(170, 55)
	proceed.add_theme_font_size_override("font_size", 21)
	preload("res://game/ui/button_style.gd").apply(proceed, primary)
	proceed.pressed.connect(action)
	return proceed


func _close_opening() -> void:
	opening_layer.queue_free()
	opening_layer = null
	hud_layer.show()
	if touch_controls.visible:
		TouchControls.fit_game(get_window(), true)
	journal.set_process_unhandled_key_input(true)
	cat.set_physics_process(true)


func _enable_touch_controls() -> void:
	TouchControls.fit_game(get_window(), hud_layer.visible)
	_place_save_notice(TouchControls.STRIP_HEIGHT + 8)
	controls_panel.hide()
	touch_controls.show()
	journal.use_touch_label()
	journal.set_strip_visible(true)


func _guide_market() -> void:
	var guides := {
		"去找集市入口的仔仔":"沿石板街走近小狗，等它停下来再说话。",
		"跳上雨棚，拨下仔仔的围巾":"先借旁边的矮箱垫脚。",
		"从雨棚跳上阁楼窗台":"站到雨棚高的一侧，再向窗台跳。",
		"解开屋顶上卡住铃绳的两处地方":"顺着绳子看，一处在高处，一处贴着地面。",
		"集市开张了！回街面找熊猫":"屋顶右侧的木梯已经放下来了。",
		"换个高处，看清蓝窗边的木牌":"试试街边的石窗台，看看木牌和信封有什么相同的地方。",
		"穿过集市拱门，去里面的蓝窗":"往回走，拱门在点心摊右边。",
		"找路去二楼的蓝窗":"先看看挡门旁的铜线通到哪里。",
		"找出挡门的开法":"踩上铜线尽头的踏板，再走开，留意门的变化。",
		"帮小熊打开楼下的小门":"从蓝窗往下看，中间平台有根插销。",
		"找一块能盖住排水沟的木板":"回后院看看柴堆旁边。",
		"去屋顶外檐挂灯笼":"街道右边的木梯也可以爬上去。",
		"从外檐下跳，看看灯光照向哪里":"留意灯罩的方向，巷口还暗着吗？"}
	for task in journal.tasks.values():
		task.guide = guides.get(task.progress, "")


func _on_journal_toggled(open: bool) -> void:
	if open:
		touch_controls.reset_input()
		cat.touch_jump_requested = false
		cat.touch_swat_requested = false
		cat.touch_drop_requested = false


func _on_touch_movement(direction: float, running: bool) -> void:
	cat.touch_direction = direction
	cat.touch_running = running


func _on_touch_action(action: StringName) -> void:
	if opening_layer:
		return
	match action:
		&"journal":
			journal.toggle()
		&"jump":
			cat.touch_jump_requested = true
		&"drop":
			cat.touch_drop_requested = true
		&"context":
			if not _swat_prompt().is_empty():
				cat.touch_swat_requested = true
			else:
				_interact()


func _swat_prompt() -> String:
	var prompt := chapter.swat_hint()
	if prompt.is_empty() and scarf_state == ScarfState.HUNG and _can_reach_scarf():
		return "拨下围巾"
	return prompt


func _portrait(texture: Texture2D, region: Rect2) -> AtlasTexture:
	var portrait := AtlasTexture.new()
	portrait.atlas = texture
	portrait.region = region
	portrait.filter_clip = true
	return portrait


func _panel(parent: Node, at: Vector2, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.theme = hud_theme
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Hud.paper()
	style.bg_color = color
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _draw_street() -> void:
	# One panorama. Scale the blank stretch between buildings independently to
	# keep both illustrated windows over their existing playable ledges.
	var source_x := [0, 1460, 1658, 2170]
	var street_x := [0, 1228, 1524, Market.STREET_WIDTH]
	for i in 3:
		var part := Sprite2D.new()
		part.texture = preload("res://assets/market/stone-market.webp")
		part.centered = false
		part.region_enabled = true
		part.region_rect = Rect2(source_x[i], 11, source_x[i+1]-source_x[i], 681)
		part.position.x = street_x[i]
		part.scale = Vector2(street_x[i+1]-street_x[i], 548) / part.region_rect.size
		add_child(part)


func _picture(texture: Texture2D, at: Vector2, width: float, parent: Node = self) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = at
	sprite.scale = Vector2.ONE * width / texture.get_width()
	parent.add_child(sprite)


func _platform(left: Vector2, right_x: float) -> void:
	var width := right_x - left.x
	var body := _solid(left + Vector2(width / 2, 4), Vector2(width, 8), true)
	body.add_to_group(&"drop_through")
	_platform_mark(left, 1.0)
	_platform_mark(Vector2(right_x, left.y), -1.0)


func _platform_mark(edge: Vector2, direction: float) -> void:
	var mark := Line2D.new()
	mark.position = edge
	mark.points = PackedVector2Array([
		Vector2(0, 5), Vector2.ZERO, Vector2(11 * direction, 0),
	])
	mark.width = 4.0
	mark.default_color = Color("#583b29")
	mark.antialiased = true
	add_child(mark)

	var highlight := Line2D.new()
	highlight.points = mark.points
	highlight.width = 1.5
	highlight.default_color = Color("#e8c795")
	highlight.antialiased = true
	mark.add_child(highlight)


func _solid(at: Vector2, dimensions: Vector2, one_way := false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = at
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = dimensions
	collision.shape = rectangle
	collision.one_way_collision = one_way
	body.add_child(collision)
	add_child(body)
	return body


func _bind_keys(action: StringName, keys: Array[int]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
