extends Control

signal opening
signal visibility_toggled(open: bool)

const Styles := preload("res://game/ui/button_style.gd")
const Motion := preload("res://game/ui/page_motion.gd")
const INK := Color("#35251d")
const MUTED_INK := Color("#786047")

class Task:
	var title: String
	var progress: String
	var guide := ""
	var completed := false

	func _init(task_title: String, first_step: String) -> void:
		title = task_title
		progress = first_step


var tasks: Dictionary[StringName, Task] = {}
var optional_clues := false
var replaying := false
var strip_visible := false
var confirm := HBoxContainer.new()
var header := HBoxContainer.new()
var open_button := Button.new()
var overlay := ColorRect.new()
var active_list: VBoxContainer
var completed_list: VBoxContainer
var opening_story := "石板街上的摊子都摆好了，开张铃却迟迟没响。羊羊刚到集市，就看见仔仔站在雨棚底下，仰着头往上瞧。"
var page := 0
var page_number: Label
var previous_page: Button
var next_page: Button
var finger := -1
var origin := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	open_button.text = "任务日志  J"
	_style_button(open_button)
	open_button.add_theme_font_size_override("font_size",22)
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.position = Vector2(1089, 15)
	open_button.size = Vector2(172, 57)
	open_button.pressed.connect(toggle)
	add_child(open_button)

	overlay.color = Color("#21181199")
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1152, 506)
	panel.add_theme_stylebox_override("panel", _paper(Color("#fff4dd"), 20))
	center.add_child(panel)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	panel.add_child(body)
	header.add_theme_constant_override("separation", 36)
	body.add_child(header)
	var title := _label("任务日志", 30, INK)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	body.add_child(confirm)
	confirm.hide()
	var trial := not preload("res://game/core/chapter_save.gd").trial.is_empty()
	var exit_text := "返回主菜单"
	var message := "返回主菜单？未保存的进度会丢失。"
	var resume_text := "继续冒险"
	if trial:
		exit_text = "退出体验"
		message = "退出体验？原存档不变。"
		resume_text = "继续体验"
	elif replaying:
		exit_text = "退出重玩"
		message = "退出重玩？本次进度不会保存。"
		resume_text = "继续重玩"
	header.add_child(_action(exit_text, _confirm_exit.bind(true), true))
	confirm.add_theme_constant_override("separation", 36)
	var question := _label(message, 24, INK)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.add_child(_action("确认退出", _leave, true))
	confirm.add_child(question)
	confirm.add_child(_action(resume_text, _confirm_exit.bind(false)))
	header.add_child(_action("关闭", toggle))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	active_list = _section(columns, "进行中")
	completed_list = _section(columns, "已完成 · 故事回顾", true)
	overlay.hide()


func _action(caption: String, action: Callable, danger := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(142, 58)
	_style_button(button,danger)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _next_clue(button: Button, clue: Label, parts: PackedStringArray) -> void:
	preload("res://game/core/session_stats.gd").hints += 1
	var tier := int(button.get_meta("tier",0))
	if tier >= parts.size(): return
	clue.text = "线索 · " + parts[tier]
	button.set_meta("tier",tier+1)
	button.text = "再想深一点"
	button.visible = tier+1 < parts.size()


func _confirm_exit(enabled: bool) -> void:
	header.visible = not enabled
	confirm.visible = enabled


func _leave() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")


func set_strip_visible(enabled: bool) -> void:
	strip_visible = enabled
	open_button.visible = not enabled and not overlay.visible


func add_task(id: StringName, title: String, first_step: String) -> void:
	if tasks.has(id):
		return
	tasks[id] = Task.new(title, first_step)
	_refresh_if_open()


func update_task(id: StringName, progress: String) -> void:
	var task: Task = tasks.get(id)
	if task == null or task.completed or task.progress == progress:
		return
	task.progress = progress
	_refresh_if_open()


func complete_task(id: StringName, summary: String) -> void:
	var task: Task = tasks.get(id)
	if task == null or task.completed:
		return
	task.completed = true
	# Keep completed entries in story order even when several tasks open together.
	tasks.erase(id)
	tasks[id] = task
	task.progress = summary
	_refresh_if_open()


func use_touch_label() -> void:
	open_button.text = "任务日志"


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_J or (overlay.visible and event.physical_keycode == KEY_ESCAPE):
		toggle()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if not overlay.visible:
		opening.emit()
	overlay.visible = not overlay.visible
	if overlay.visible: Motion.reveal(overlay)
	_confirm_exit(false)
	set_strip_visible(strip_visible)
	get_tree().paused = overlay.visible
	_refresh_if_open()
	visibility_toggled.emit(overlay.visible)


func _refresh_if_open() -> void:
	if not overlay.visible:
		return
	for list in [active_list, completed_list]:
		for child in list.get_children():
			list.remove_child(child)
			child.queue_free()
	var intro := Task.new("故事的开始", opening_story)
	intro.completed = true
	for task in [intro] + tasks.values():
		var list: VBoxContainer = completed_list if task.completed else active_list
		var card := PanelContainer.new()
		var sheet := _paper(Color("#f8edd7" if task.completed else "#fff8e8"), 10)
		if not task.completed:
			sheet.border_color = Color("#3b786b")
			sheet.border_width_left = 6
		card.add_theme_stylebox_override("panel", sheet)
		list.add_child(card)
		var text := VBoxContainer.new()
		card.add_child(text)
		text.add_child(_label(task.title, 26, INK if task.completed else Color("#225b59")))
		var summary := _label(task.progress, 24 if task.completed else 22, MUTED_INK if task.completed else INK)
		text.add_child(summary)
		if task.completed:
			summary.add_theme_constant_override("line_spacing", 5)
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if not task.completed and task.guide:
			var clue := _label("线索 · " + task.guide, 21, Color("#225b59"))
			if optional_clues:
				clue.hide()
				var show_clue := _action("需要一点提示",clue.show)
				show_clue.pressed.connect(_next_clue.bind(show_clue,clue,task.guide.split("|",false)))
				text.add_child(show_clue)
			text.add_child(clue)
	if active_list.get_child_count() == 0:
		active_list.add_child(_label("暂无进行中的任务", 18, MUTED_INK))
	finger = -1
	_show_page(completed_list.get_child_count()-1)


func _show_page(index: int) -> void:
	var total := completed_list.get_child_count()
	var previous := page
	page = clampi(index, 0, total-1)
	for i in total:
		completed_list.get_child(i).visible = i == page
	if page != previous:
		Motion.reveal(completed_list.get_child(page), 0.5)
	page_number.text = "%d / %d" % [page+1,total]
	previous_page.disabled = page == 0
	next_page.disabled = page == total-1


func _input(event: InputEvent) -> void:
	if not overlay.is_visible_in_tree(): return
	if event is InputEventScreenTouch:
		if event.pressed:
			if finger == -1 and completed_list.get_global_rect().has_point(event.position):
				finger = event.index
				origin = event.position
		elif event.index == finger:
			finger = -1
			var delta: Vector2 = event.position - origin
			if not event.canceled and absf(delta.x) > maxf(46,absf(delta.y)):
				_show_page(page + (1 if delta.x < 0 else -1))
	elif event is InputEventMouseButton and event.pressed and completed_list.get_global_rect().has_point(event.position):
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_show_page(page + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
			get_viewport().set_input_as_handled()


func _section(parent: HBoxContainer, title: String, history := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _paper(Color("#efe0c6"), 12))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	column.add_child(_label(title, 25, INK))
	if history:
		var pages := VBoxContainer.new()
		pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(pages)
		var nav := HBoxContainer.new()
		column.add_child(nav)
		previous_page = _action("上一页", func(): _show_page(page-1))
		next_page = _action("下一页", func(): _show_page(page+1))
		page_number = _label("", 23, INK)
		page_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		page_number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(previous_page)
		nav.add_child(page_number)
		nav.add_child(next_page)
		for button in [previous_page,next_page]:
			button.custom_minimum_size = Vector2(178,68)
			button.add_theme_font_size_override("font_size",24)
		return pages
	var scroll := preload("res://game/ui/elastic_scroll.gd").new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.content.add_child(list)
	list.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	list.minimum_size_changed.connect(func():
		scroll.set_content_size(Vector2(0,list.get_combined_minimum_size().y)))
	return list


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _style_button(button: Button, danger := false) -> void:
	Styles.paint(button, Styles.CLAY if danger else Styles.PAPER, false, 9)
	button.add_theme_font_size_override("font_size", 20)


func _paper(color: Color, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color("#b99b78")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	style.set_content_margin_all(padding)
	return style
