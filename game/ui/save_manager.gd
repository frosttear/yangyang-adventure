extends ColorRect

const Platform := preload("res://game/platform/platform.gd")

const Transfer := preload("res://game/core/save_transfer.gd")
const Save := preload("res://game/core/chapter_save.gd")
const FONT := preload("res://assets/ui/town-ui.otf")
const INK := Color("#503528")
const TEAL := Color("#225b59")
var card := Panel.new()
var title: Control
var entry: Button
var local := {}
var notice: Label
var exchange := Platform.create()
var page := ""
var font_boost := 1.0

func open(menu: Control,button: Button) -> void:
	title = menu
	entry = button
	for item in menu.get_children():
		if item is Button: item.hide()
	color = Color("#291e17df")
	menu.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(card)
	card.size = Vector2(1000,514)
	_fit_card()
	get_viewport().size_changed.connect(_fit_card,CONNECT_DEFERRED)
	card.add_theme_stylebox_override("panel",title._button_style(Color("#fff1d5")))
	local = Transfer.current()
	_home()

func _fit_card() -> void:
	if not is_inside_tree() or not is_instance_valid(card): return
	var viewport := Vector2(get_window().content_scale_size)
	var fit := minf(1.0,minf((viewport.x-24)/1000.0,(viewport.y-24)/514.0))
	font_boost = minf(1.35,1.0/fit)
	card.pivot_offset = Vector2.ZERO
	card.scale = Vector2.ONE*fit
	card.position = (viewport-card.size*fit)/2

func _close() -> void:
	for item in title.get_children():
		if item is Button: item.show()
	entry.grab_focus()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if page=="存档管理": _close()
		else: _home()

func _text(value: String,y: int,pt := 27) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",roundi(pt*font_boost))
	label.add_theme_color_override("font_color",INK)
	label.position = Vector2(10,y)
	label.size.x = 980
	card.add_child(label)
	return label

func _button(caption: String,x: int,y: int,w: int,action: Callable,disabled := false) -> Button:
	var b: Button = title._menu_button(caption,y)
	b.reparent(card,false)
	b.position = Vector2(x,y)
	b.size = Vector2(w,65)
	b.disabled = disabled
	b.add_theme_font_size_override("font_size",roundi(26*font_boost))
	b.pressed.connect(action)
	return b

func _begin(name_text: String) -> void:
	page = name_text
	for item in card.get_children():
		card.remove_child(item)
		item.queue_free()
	_text(page,18,34).add_theme_color_override("font_color",TEAL)
	notice = _text("",455,22)

func _home() -> void:
	_begin("存档管理")
	_text(Transfer.describe(local),82)
	_text("已解锁结局　%d / 8" % Transfer.Memories.sync(),128,23)
	if exchange.supports_files():
		_button("导出文件",90,187,390,_export,not local)
		_button("导入文件",520,187,390,_import_file)
	else:
		_text("使用存档码在设备间转移进度。",195,24)
	_button("复制存档码",90,275,390,_copy,not local)
	_button("粘贴存档码",520,275,390,_paste)
	_button("历史备份",305,363,390,_history,Transfer.history().is_empty())
	_button("返回主菜单",740,16,240,_close).grab_focus()
	if exchange.supports_files(): notice.text = "换设备时，在新设备导入文件或粘贴存档码。"

func _history() -> void:
	_begin("历史备份")
	var rows := Transfer.history()
	for i in rows.size():
		var row: Dictionary = rows[i]
		var caption := str(row.time)+"　"+Transfer.describe(Transfer.parse(row.code))
		_button(caption,38,76+70*i,924,_preview.bind(row.code))
	_button("返回",350,432,300,_home).grab_focus()

func _preview(value: String) -> void:
	var record := Transfer.parse(value)
	if not record:
		_home()
		notice.text = "存档无效或版本不支持，请检查文件或完整的存档码。"
		return
	_begin("导入预览")
	_text("当前　"+Transfer.describe(local),92)
	_text("导入　"+Transfer.describe(record),155).add_theme_color_override("font_color",TEAL)
	_text("导入的结局　%d / 8　　冬日心愿　%s" % [record.ends,"已写下" if record.wish>=0 else "未写下"],211,23)
	_text("临时体验可从日志退出，回到标题后不保留体验进度。",276,23)
	_text("替换会保留已解锁结局，并备份原存档，最多保留五份。",317,23)
	_button("临时体验",48,380,280,_try.bind(record))
	var replace := _button("替换存档" if local else "导入存档",360,380,280,_replace.bind(record))
	var styles := preload("res://game/ui/button_style.gd")
	styles.paint(replace, styles.CLAY if local else styles.HONEY)
	_button("取消",672,380,280,_home).grab_focus()

func _try(record: Dictionary) -> void:
	Save.trial = record.duplicate(true)
	title._start_game(Save.load_checkpoint())

func _replace(record: Dictionary) -> void:
	if Transfer.replace(record):
		get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")
	else:
		notice.text = "导入失败，请检查存储空间或文件权限。"

func _copy() -> void:
	var value := Transfer.code(local)
	_begin("复制存档码")
	_text("在另一台设备上选择「粘贴存档码」。",108)
	var field := _field(value)
	field.editable = false
	field.select_all()
	_button("返回",350,360,300,_home)
	notice.text = "如未自动复制，请选中上方存档码手动复制。"
	exchange.copy_code(value, _copied)

func _copied(success: bool) -> void:
	if page=="复制存档码" and success: notice.text = "存档码已复制。"

func _field(value: String) -> LineEdit:
	var field := LineEdit.new()
	field.position = Vector2(53,200)
	field.size = Vector2(894,74)
	field.add_theme_font_size_override("font_size",25)
	field.max_length = Transfer.LIMIT
	field.text = value
	card.add_child(field)
	field.grab_focus()
	return field

func _paste() -> void:
	if exchange.request_code(_preview): return
	_begin("粘贴存档码")
	_text("请粘贴以 YYA1 开头的完整存档码。",110)
	var field := _field("")
	field.text_submitted.connect(_preview)
	_button("查看预览",175,340,300,func(): _preview(field.text))
	_button("取消",525,340,300,_home)

func _export() -> void:
	var data := Transfer.export_json(local)
	var filename := "yangyang-"+Time.get_datetime_string_from_system().replace(":","-")+".json"
	exchange.export_file(self, filename, data, _export_result)

func _export_result(message: String) -> void:
	if page=="存档管理": notice.text = message

func _import_file() -> void:
	exchange.import_file(self, Transfer.LIMIT, _received)

func _received(value: String) -> void:
	if page=="存档管理": _preview(value)
