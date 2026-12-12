extends Control

signal checkpoint(detail: Vector2i)

const ClearScreen := preload("res://clear_screen.gd")
const FONT := preload("res://assets/town-ui.otf")
const CLICK := preload("res://assets/audio/lantern-click.wav")
const SLIDE := preload("res://assets/audio/crate-slide.wav")
const LATCH := preload("res://assets/audio/door-latch.wav")
const GATE := preload("res://assets/audio/gate-slide.wav")
const INK := Color("#503528")
const PAPER := Color("#fff1cf")
const TEAL := Color("#225b59")
const GOLD := Color("#ffc766")

const Art := preload("res://windmill_art.gd")
var art: Art
var loading := ""
var sound := AudioStreamPlayer.new()
var buttons := Control.new()
var level_name := "第二关"
var busy := false
var journal := preload("res://task_journal.gd").new()

func _layout_journal(enabled: bool, walking: bool) -> void:
	journal.visible = enabled
	if not enabled:
		return
	journal.move_to_front()
	journal.open_button.position = Vector2(1089,15) if walking else Vector2(1108,22)
	journal.open_button.size = Vector2(172,57) if walking else Vector2(142,48)

func _fill_journal() -> void:
	pass

# Each row describes one objective and the stages where it is still active.
# Use story order, since later walking stages were appended to the save enum.
func _record_tasks(rows: Array, stage: int, goal: String) -> void:
	journal.tasks.clear()
	for row in rows:
		var active: bool = stage in row[0]
		journal.add_task(row[1], row[1], goal if active else row[2])
		if active:
			break
		journal.complete_task(row[1], row[2])


func begin(detail: Vector2i, cache: Art) -> void:
	art = cache
	size = Vector2(1280, 548)
	get_viewport().size_changed.connect(_fit)
	_fit()
	add_child(sound)
	add_child(buttons)
	buttons.size = size
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	journal.theme = Theme.new()
	journal.theme.default_font = FONT
	add_child(journal)
	journal.hide()
	journal.opening.connect(_fill_journal)
	if preload("res://touch_controls.gd").device_has_touch():
		journal.use_touch_label()
	_load_art(detail)

func _load_art(detail: Vector2i) -> void:
	busy = true
	loading = "正在加载" + level_name
	queue_redraw()
	for b in buttons.get_children():
		b.hide()
		b.queue_free()
	art.start(self)
	while art.pending > 0:
		loading = "正在加载%s  %d / %d" % [level_name, art.textures.size(), art.names.size()]
		queue_redraw()
		await art.updated
	if art.textures.size() < art.names.size():
		loading = level_name + "加载失败，请检查网络后重试"
		_button("重试", Rect2(455,314,175,65), _load_art.bind(detail), true)
		_button("回到标题", Rect2(650,314,175,65), _title)
		return
	loading = ""
	busy = false
	_resume(detail)

func _resume(_detail: Vector2i) -> void:
	pass

func _fit() -> void:
	var bounds := get_viewport_rect().size
	scale = Vector2.ONE * minf(bounds.x / size.x, bounds.y / size.y)
	position = (bounds - size * scale) * 0.5
	# Walking scenes reserve the entire lower strip for the touch controls.
	if get_window().content_scale_size.y > size.y:
		position.y = 0

func _play(stream: AudioStream) -> void:
	sound.stream = stream
	sound.volume_db = -9
	sound.play()

func _button(title: String, area: Rect2, callback: Callable, primary := false, clear := false) -> void:
	var b := Button.new()
	b.text = title
	b.position = area.position
	b.size = area.size
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 23)
	for mode in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT if clear or mode == "focus" else (TEAL if primary else Color("#f3d9a9"))
		style.set_corner_radius_all(12)
		style.border_color = GOLD if mode != "normal" else Color("#ad7953")
		style.set_border_width_all(0 if clear and mode == "normal" else 2)
		b.add_theme_stylebox_override(mode, style)
		b.add_theme_color_override("font_"+mode+"_color", PAPER if primary else INK)
	b.add_theme_color_override("font_color", PAPER if primary else INK)
	b.pressed.connect(callback)
	buttons.add_child(b)

func _row(labels: Array, action: Callable, y: int, active := -1) -> void:
	var w := 370.0 / labels.size()
	for i in labels.size():
		_button(labels[i], Rect2(868 + w*i, y, w-6, 59), action.bind(i), active == i)

func _title() -> void:
	get_tree().change_scene_to_file("res://title_screen.tscn")

func _panel(r: Rect2, color: Color, radius := 18) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _label(text: String, at: Vector2, width: float, font_size := 24, color := INK) -> void:
	draw_string(FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)
