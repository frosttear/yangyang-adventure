extends Node2D
const Platform := preload("res://game/platform/platform.gd")
const TouchControls := preload("res://game/ui/touch_controls.gd")
const EndingCamera := preload("res://game/ui/ending_camera.gd")
const Memories := preload("res://game/core/memories.gd")
const ChapterSave := preload("res://game/core/chapter_save.gd")
const Hud := preload("res://game/ui/hud_style.gd")
const INK := Hud.INK
const UI_FONT := preload("res://assets/ui/town-ui.otf")
var replaying := false
var replay_detail := Vector2i.ZERO
var checkpoint := ChapterSave.Checkpoint.NONE
var saved_book_chapter := -1
var opening_layer: CanvasLayer
var save_notice: PanelContainer
var save_notice_icon: TextureRect
var save_notice_label: Label
var save_notice_tween: Tween
var music := preload("res://game/core/preferences.gd").player(true)
var first_snow_art := preload("res://game/levels/windmill/windmill_art.gd").new("first_snow", ChapterSave.FirstSnow.ART)
var rain_art := preload("res://game/levels/windmill/windmill_art.gd").new("rain", preload("res://game/levels/rain/rain_state.gd").ART)
var garden_art := preload("res://game/levels/windmill/windmill_art.gd").new("garden", preload("res://game/levels/garden/garden_state.gd").ART)
var tide_art := preload("res://game/levels/windmill/windmill_art.gd").new("tide", preload("res://game/levels/tide/tide_state.gd").ART)
var workshop_art := preload("res://game/levels/windmill/windmill_art.gd").new("workshop", preload("res://game/levels/workshop/workshop_state.gd").ART)
var snow_art := preload("res://game/levels/windmill/windmill_art.gd").new("snow", ["slope", "posthouse", "winterletter", "parcel"])
var second_art := preload("res://game/levels/windmill/windmill_art.gd").new()
var hud_theme := Theme.new()

var started_ms := 0
var initial_loading: CanvasLayer

# A direct book resume does not need the market's actors, HUD or physics.
func _ready() -> void:
	_bind_controls()
	_start_music()
	hud_theme.default_font = UI_FONT
	var hud := CanvasLayer.new()
	add_child(hud)
	_build_save_notice(hud)
	var books := [_start_windmill, _start_snow, _start_workshop, _start_tide, _start_garden, _start_rain, _start_first_snow]
	books[checkpoint - ChapterSave.Checkpoint.WINDMILL].call(replay_detail if replaying else ChapterSave.load_detail(checkpoint))


func _bind_controls() -> void:
	_bind_keys(&"left", [KEY_A, KEY_LEFT])
	_bind_keys(&"right", [KEY_D, KEY_RIGHT])
	_bind_keys(&"jump", [KEY_SPACE])
	_bind_keys(&"drop", [KEY_DOWN, KEY_S])
	_bind_keys(&"run", [KEY_SHIFT])
	_bind_keys(&"interact", [KEY_E])
	_bind_keys(&"swat", [KEY_F])


func _start_music() -> void:
	var theme: AudioStreamOggVorbis = preload("res://assets/audio/stone-market.ogg").duplicate()
	theme.loop = true
	music.stream = theme
	music.volume_db = -13.0
	add_child(music)
	music.play()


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
	save_notice_icon.texture = _portrait(preload("res://assets/characters/idle_0.png"), Rect2(123, 37, 97, 97))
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


func _prepare_next(story: Control, art: RefCounted) -> void:
	if Platform.current is Platform.WeChat:
		story.ending_shown.connect(Platform.current.prefetch_windmill.bind(art.folder))
	else:
		story.ending_shown.connect(art.start.bind(self))


func _start_windmill(detail := Vector2i.ZERO) -> void:
	var story := preload("res://game/levels/windmill/windmill.gd").new()
	_prepare_next(story, snow_art)
	story.next_level.connect(_start_snow)
	_start_book(story, detail, second_art, ChapterSave.Checkpoint.WINDMILL, story.S.END)


func _start_snow(detail := Vector2i.ZERO) -> void:
	var story: Control = load("res://game/levels/snow/snow.gd").new()
	_prepare_next(story, workshop_art)
	story.next_level.connect(_start_workshop)
	_start_book(story, detail, snow_art, ChapterSave.Checkpoint.SNOW, story.S.END)


func _start_workshop(detail := Vector2i.ZERO) -> void:
	var story: Control = load("res://game/levels/workshop/workshop.gd").new()
	_prepare_next(story, tide_art)
	story.next_level.connect(_start_tide)
	_start_book(story, detail, workshop_art, ChapterSave.Checkpoint.WORKSHOP, story.S.END)


func _start_tide(detail := Vector2i.ZERO) -> void:
	var story: Control = load("res://game/levels/tide/tide.gd").new()
	_prepare_next(story, garden_art)
	story.next_level.connect(_start_garden)
	if not replaying: story.moves = ChapterSave.load_moves()
	_start_book(story, detail, tide_art, ChapterSave.Checkpoint.TIDE, story.S.END)


func _start_garden(detail := Vector2i.ZERO) -> void:
	var story: Control = load("res://game/levels/garden/garden.gd").new()
	_prepare_next(story, rain_art)
	story.next_level.connect(_start_rain)
	story.music = music
	_start_book(story, detail, garden_art, ChapterSave.Checkpoint.GARDEN, story.S.END)


func _start_rain(detail := Vector2i.ZERO) -> void:
	var story: Control = load("res://game/levels/rain/rain.gd").new()
	_prepare_next(story, first_snow_art)
	story.next_level.connect(_start_first_snow)
	_start_book(story, detail, rain_art, ChapterSave.Checkpoint.RAIN, story.S.END)

func _start_first_snow(detail := Vector2i.ZERO) -> void:
	var story: Control = load("res://game/levels/first_snow/first_snow.gd").new()
	_start_book(story, detail, first_snow_art, ChapterSave.Checkpoint.FIRST_SNOW, story.S.END)


func _start_book(story: Control, detail: Vector2i, art: RefCounted, level: ChapterSave.Checkpoint, ending: int) -> void:
	if Platform.current is Platform.WeChat:
		for previous in [second_art, snow_art, workshop_art, tide_art, garden_art, rain_art, first_snow_art]:
			if previous != art: previous.textures.clear()
		if art != second_art: Platform.current.release_windmill()
	var shade := _open_story_layer()
	shade.color = Color("#38251c")
	opening_layer.process_mode = Node.PROCESS_MODE_ALWAYS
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
			if detail.x!=ending: preload("res://game/core/session_stats.gd").finish(number)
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
	if started_ms:
		print("[Windmill] scene ready ms=", Time.get_ticks_msec() - started_ms)
		story.started_ms = started_ms
	if initial_loading:
		story.loading_progress.connect(initial_loading.show_progress)
		story.loading_finished.connect(initial_loading.finish, CONNECT_ONE_SHOT)
		initial_loading = null
	_place_save_notice(8 + maxi(0, get_window().content_scale_size.y - TouchControls.SCENE_HEIGHT))
	story.journal.replaying = replaying
	story.begin(detail, art)


func _open_story_layer() -> ColorRect:
	if opening_layer:
		opening_layer.hide()
		opening_layer.queue_free()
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


func _bind_keys(action: StringName, keys: Array[int]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
