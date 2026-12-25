extends Control
const Faces := preload("res://game/ui/dialogue_faces.gd")

signal checkpoint(detail: Vector2i)
signal loading_progress(done: int, total: int)
signal loading_finished

const ClearScreen := preload("res://game/ui/clear_screen.gd")
const FONT := preload("res://assets/ui/town-ui.otf")
const CLICK := preload("res://assets/audio/lantern-click.wav")
const SLIDE := preload("res://assets/audio/crate-slide.wav")
const LATCH := preload("res://assets/audio/door-latch.wav")
const GATE := preload("res://assets/audio/gate-slide.wav")
const INK := Color("#503528")
const PAPER := Color("#fff1cf")
const TEAL := Color("#225b59")
const GOLD := Color("#ffc766")

const Art := preload("res://game/levels/windmill/windmill_art.gd")
var art: Art
var started_ms := 0
var loading := ""
var sound := preload("res://game/core/preferences.gd").player()
var buttons := Control.new()
var level_name := "第二关"
var busy := false
var journal := preload("res://game/ui/task_journal.gd").new()

const JournalWalk := preload("res://game/core/walk_scene.gd")



func _layout_journal(enabled: bool, scene: JournalWalk) -> void:
	var walking := scene != null
	journal.visible = enabled
	if not enabled: return
	journal.move_to_front()
	journal.set_strip_visible(walking and scene.controls.visible)
	# Keep the journal in the header. Putting it in the footer can cover a chapter's
	# continue button when the story page is rebuilt after a stage transition.
	journal.open_button.position = Vector2(1089,15) if walking else Vector2(1108,22)
	journal.open_button.size = Vector2(172,57) if walking else Vector2(142,48)

func _body_height(text: String, width: float, font_size: int) -> float:
	var total := 0.0
	var line_height := FONT.get_height(font_size)
	var flags := TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND
	for row in text.split("\n",true):
		if Faces.width(row,art.textures,font_size) <= width:
			total += line_height
			continue
		for part in row.split("　",true):
			var words := part
			var part_width := width
			if not Faces.face(Faces.speaker(part),art.textures).is_empty():
				words = "　　"+part
				part_width = maxf(24,width-font_size*1.44)
			total += maxf(line_height,FONT.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,part_width,font_size,-1,flags).y)
	return total

func _body_font_size(text: String, width: float, height: float) -> int:
	for font_size in range(23,15,-1):
		if _body_height(text,width,font_size) <= height:
			return font_size
	return 16

func _fill_journal() -> void:
	pass

# Each row describes one objective and the stages where it is still active.
# Use story order, since later walking stages were appended to the save enum.
func _record_tasks(rows: Array, stage: int, goal: String, guide := "") -> void:
	journal.tasks.clear()
	for row in rows:
		var active: bool = stage in row[0]
		journal.add_task(row[1], row[1], goal if active else row[2])
		if active:
			journal.tasks[row[1]].guide = guide
			break
		journal.complete_task(row[1], row[2])


func begin(detail: Vector2i, cache: Art) -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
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
	if preload("res://game/ui/touch_controls.gd").device_has_touch():
		journal.use_touch_label()
	_load_art(_required_art(detail.x), _resume.bind(detail))

func _required_art(_stage: int) -> Array:
	return art.names

func _load_art(required: Array, ready_action: Callable) -> void:
	var load_start := Time.get_ticks_msec()
	busy = true
	var line := preload("res://game/ui/loading_lines.gd").line(level_name)
	loading = line
	queue_redraw()
	for b in buttons.get_children():
		b.hide()
		b.queue_free()
	# A previous prefetch may still be decoding. Only block on this screen's files.
	while art.pending and not art.textures.has_all(required):
		await art.updated
	art.start(self, required)
	while art.pending > 0 and not art.textures.has_all(required):
		var done := art.loaded_count(required)
		loading = "%s   %s  %d / %d" % [line, level_name, done, required.size()]
		loading_progress.emit(done, required.size())
		queue_redraw()
		await art.updated
	if not art.textures.has_all(required):
		loading = preload("res://game/platform/platform.gd").current.loading_failure(level_name)
		queue_redraw()
		_button("重试", Rect2(455,314,175,65), _load_art.bind(required, ready_action), true)
		_button("回到标题", Rect2(650,314,175,65), _title)
		loading_finished.emit()
		return
	loading = ""
	busy = false
	preload("res://game/core/session_stats.gd").loaded(level_name,Time.get_ticks_msec()-load_start)
	ready_action.call()
	loading_progress.emit(required.size(), required.size())
	loading_finished.emit()
	if started_ms:
		print("[Windmill] playable ms=", Time.get_ticks_msec() - started_ms, " textures=", art.textures.size())
		started_ms = 0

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

func _choice(title: String, area: Rect2, callback: Callable, selected: bool) -> void:
	_button(title, area, callback)
	if selected:
		var styles := preload("res://game/ui/button_style.gd")
		styles.paint(buttons.get_child(-1), styles.TEAL)

func _button(title: String, area: Rect2, callback: Callable, primary := false, clear := false) -> Button:
	var b := Button.new()
	b.text = title
	b.position = area.position
	b.size = area.size
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", 23)
	preload("res://game/ui/button_style.gd").apply(b, primary, clear)
	b.pressed.connect(callback)
	buttons.add_child(b)
	return b

func _row(labels: Array, action: Callable, y: int, active := -1) -> void:
	var w := 370.0 / labels.size()
	for i in labels.size():
		var area := Rect2(868 + w*i, y, w-6, 59)
		if labels.size() == 1:
			_button(labels[i],area,action.bind(i),true)
		else:
			_choice(labels[i],area,action.bind(i),active == i)

func _tool_row(action: Callable, y: int, can_undo: bool, hint := "") -> void:
	var width := 370.0 / (2 if hint.is_empty() else 3)
	_button("撤销",Rect2(868,y,width-6,59),action.bind(0)).disabled = not can_undo
	_button("重来",Rect2(868+width,y,width-6,59),action.bind(1))
	if not hint.is_empty():
		_button(hint,Rect2(868+width*2,y,width-6,59),action.bind(2),true)

func _ending_controls(title: String, proceed: Callable, message: String, speaker := "") -> void:
	ClearScreen.stamp(buttons,title,Vector2(1010,30))
	ClearScreen.spoken(buttons,art.textures,speaker,message,Vector2(1007,108 if speaker.is_empty() else 148),22)
	if not proceed.is_valid():
		_button("回到标题",Rect2(1007,342,240,70),_title,true)
		return
	_button("进入下一关",Rect2(1007,342,240,70),proceed,true)
	_button("回到标题",Rect2(1007,432,240,70),_title)

func _ending_picture(image: Texture2D) -> void:
	draw_rect(Rect2(0,0,1280,548),Color("#35251c"))
	var fit := image.get_size() * minf(974.0/image.get_width(),548.0/image.get_height())
	draw_texture_rect(image,Rect2((Vector2(974,548)-fit)/2,fit),false)

func _title() -> void:
	get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")

func _panel(r: Rect2, color: Color, radius := 18) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _label(text: String, at: Vector2, width: float, font_size := 24, color := INK) -> void:
	if art != null and Faces.paint(self,art.textures,text,at,width,font_size,color,true): return
	draw_string(FONT,at,text,HORIZONTAL_ALIGNMENT_CENTER,width,font_size,color)

const Warehouse := preload("res://game/levels/windmill/windmill_puzzles.gd")

func _warehouse_board(game: Warehouse, offset := Vector2.ZERO) -> void:
	var a := game.state
	for y in game.board.size():
		for x in 8:
			var cell := y*8+x
			var r := Rect2(145+x*70,274+(y-game.board.size()*0.5)*70,69,69)
			var c := r.get_center()
			if game.wall(cell):
				_panel(r,Color("#88664f"),6)
				draw_line(r.position+Vector2(6,6),r.position+Vector2(62,6),Color("#b38e6b"),4)
				continue
			_panel(r,Color("#efd6ac"),4)
			var goal := cell in game.goals
			if goal:
				draw_circle(c,24,TEAL,false,6,true)
			if cell!=a[0] and cell in a:
				_panel(r.grow(-4),TEAL if goal else Color("#aa542e"),6)
				draw_rect(r.grow(-10),PAPER,false,3)
				for sign_x in [-1,1]:
					var d := Vector2(22*sign_x,22)
					draw_line(c-d,c+d,PAPER,3,true)
	var cell_id: int = a[0]
	var cat := Vector2(145+cell_id%8*70,274+(cell_id/8-game.board.size()*0.5)*70)
	draw_texture_rect(preload("res://assets/characters/idle_0.png"),Rect2(cat+offset,Vector2(69,69)).grow(3),false)

var walk_path := []
var walk_time := 0.0
const Gestures := preload("res://game/arcade/arcade_pad.gd")
var gestures: Gestures

func _board_gestures(enabled: bool,commit: Callable,preview: Callable,bridge := false) -> void:
	if not enabled:
		if gestures:
			gestures.reset_input()
			gestures.hide()
		return
	if not gestures:
		gestures = preload("res://game/arcade/arcade_pad.gd").new()
		add_child(gestures)
		gestures.committed.connect(commit)
		gestures.preview_changed.connect(preview)
		gestures.blocker = journal.overlay
	gestures.setup(bridge)

func _warehouse_tap(mill: Warehouse,point: Vector2,push: Callable) -> String:
	var xy := ((point-Vector2(145,274-35*mill.board.size()))/70).floor()
	if not Rect2(0,0,8,mill.board.size()).has_point(xy): return ""
	var cell := int(xy.y*8+xy.x)
	var start: int = mill.state[0]
	if mill.wall(cell) or cell==start: return ""
	if cell in mill.state:
		var step := [-1,-8,8,1].find(cell-start)
		if step>=0: push.call(step)
		return ""
	# Search floor cells only. Record the whole walk as one undoable action.
	var queue := [start]
	var parent := {start:-1}
	while queue and not parent.has(cell):
		var at: int = queue.pop_front()
		for d in [-1,-8,8,1]:
			var next: int = at+d
			if parent.has(next) or mill.wall(next) or next in mill.state: continue
			parent[next] = at
			queue.append(next)
	if not parent.has(cell):
		return "这里走不过去。"
	var next_state := mill.state.duplicate()
	next_state[0] = cell
	mill.record(next_state)
	walk_path.clear()
	while cell>=0:
		walk_path.push_front(cell)
		cell = parent[cell]
	walk_time = 0
	_play(CLICK)
	return ""

func _walk_tick(delta: float) -> void:
	if not walk_path: return
	walk_time += delta*minf(32,12+walk_path.size())
	if walk_time>=walk_path.size()-1: walk_path.clear()
	queue_redraw()

func _walk_offset() -> Vector2:
	if not walk_path: return Vector2.ZERO
	var from: int = walk_path[int(walk_time)]
	var to: int = walk_path[int(walk_time)+1]
	var end: int = walk_path.back()
	return 70*(Vector2(from%8,from/8).lerp(Vector2(to%8,to/8),fmod(walk_time,1))-Vector2(end%8,end/8))
