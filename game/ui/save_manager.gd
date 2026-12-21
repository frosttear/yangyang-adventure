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
var visible_buttons: Array[Button] = []
var local := {}
var notice: Label
var exchange := Platform.create()
var page := ""
var portrait := false
var preview_code := ""
var code_field: LineEdit

func open(menu: Control,button: Button) -> void:
	title = menu
	entry = button
	for item in menu.get_children():
		if item is Button and item.visible:
			visible_buttons.append(item)
			item.hide()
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
	var changed := portrait != (viewport.y > viewport.x)
	portrait = viewport.y > viewport.x
	card.size = Vector2(660,900) if portrait else Vector2(1000,514)
	var fit := minf(1.0,minf((viewport.x-24)/card.size.x,(viewport.y-24)/card.size.y))
	# Rebuild only the view. Rotation must not trigger clipboard or file operations.
	if changed and page != "":
		var message := notice.text
		match page:
			"存档管理": _home()
			"历史备份": _history()
			"导入预览": _preview(preview_code)
			"复制存档码","粘贴存档码": _code_page(code_field.text,page=="复制存档码")
		notice.text = message
	card.pivot_offset = Vector2.ZERO
	card.scale = Vector2.ONE*fit
	card.position = (viewport-card.size*fit)/2

func _close() -> void:
	for item in visible_buttons: item.show()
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
	label.add_theme_font_size_override("font_size",pt+4 if portrait else pt)
	label.add_theme_color_override("font_color",INK)
	label.position = Vector2(10,y)
	label.size.x = card.size.x-40
	label.position.x = 20
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(label)
	return label

func _button(caption: String,x: int,y: int,w: int,action: Callable,disabled := false) -> Button:
	var b: Button = title._menu_button(caption,y)
	b.reparent(card,false)
	b.position = Vector2(x,y)
	b.size = Vector2(w,80 if portrait else 65)
	b.disabled = disabled
	b.add_theme_font_size_override("font_size",30 if portrait else 26)
	b.pressed.connect(action)
	return b

func _begin(name_text: String) -> void:
	page = name_text
	for item in card.get_children():
		card.remove_child(item)
		item.queue_free()
	var heading := _text(page,32 if portrait else 20,34)
	heading.add_theme_color_override("font_color",TEAL)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	heading.position.x = 36
	heading.size.x = 360
	notice = _text("",792 if portrait else 455,22)
	preload("res://game/ui/page_motion.gd").reveal(card)

func _back(caption: String,action: Callable) -> void:
	_button(caption,404 if portrait else 740,20 if portrait else 14,224,action).grab_focus()

func _home() -> void:
	_begin("存档管理")
	_back("返回主菜单",_close)
	var files := exchange.supports_files()
	var summary := _text(Transfer.describe(local),145 if portrait else 83,30)
	summary.add_theme_color_override("font_color",TEAL)
	_text("已解锁结局　%d / 8" % Transfer.Memories.sync(),209 if portrait else 129,23)
	for exporting in [true,false]:
		var x := 34 if portrait else (72 if exporting else 524)
		var y := (300 if exporting else 490) if portrait else 180
		var heading := _text("备份进度" if exporting else "导入进度",y,24)
		heading.position.x = x
		heading.size.x = 592 if portrait else 404
		heading.add_theme_color_override("font_color",TEAL)
		var w := 282 if portrait and files else (592 if portrait else 404)
		if files:
			_button("导出文件" if exporting else "导入文件",x,y+(56 if portrait else 46),w,
				_export if exporting else _import_file,exporting and not local)
		var code_x := x+310 if portrait and files else x
		var code_y := y+56 if portrait else y+(124 if files else 46)
		_button("复制存档码" if exporting else "粘贴存档码",code_x,code_y,w,
			_copy if exporting else _paste,exporting and not local)
	_button("历史备份",34 if portrait else 298,676 if portrait else 380,592 if portrait else 404,_history,Transfer.history().is_empty())
	notice.text = "备份包含旅行手账与委托成绩，导入前请核对。" if local.has("album") else "换设备时，在新设备上导入文件或粘贴存档码。" if files else "使用存档码在设备间转移进度。"

func _history() -> void:
	_begin("历史备份")
	_back("返回",_home)
	var rows := Transfer.history()
	for i in rows.size():
		var row: Dictionary = rows[i]
		var caption := str(row.time)+("\n" if portrait else "　")+Transfer.describe(Transfer.parse(row.code))
		var button := _button(caption,34,132+146*i if portrait else 92+80*i,592 if portrait else 932,_preview.bind(row.code))
		if portrait: button.size.y = 124

func _preview(value: String) -> void:
	var record := Transfer.parse(value)
	if not record:
		_home()
		notice.text = "存档无效或版本不支持，请检查文件或完整的存档码。"
		return
	preview_code = value
	_begin("导入预览")
	_back("取消",_home)
	_text("当前　"+Transfer.describe(local),135 if portrait else 92)
	_text("导入　"+Transfer.describe(record),207 if portrait else 155).add_theme_color_override("font_color",TEAL)
	_text("导入的结局　%d / 8　　冬日心愿　%s" % [record.ends,"已写下" if record.wish>=0 else "未写下"],279 if portrait else 211,23)
	_text(("将替换手账及委托记录 · 导入 %d 件收藏"%record.album.items.size()) if record.has("album") else ("从日志退出临时体验，\n回到主菜单后不保留体验进度。" if portrait else "临时体验可从日志退出，回到标题后不保留体验进度。"),378 if portrait else 267,23)
	_text("替换会保留已解锁结局，\n并备份原存档，最多保留五份。" if portrait else "替换会保留已解锁结局，并备份原存档，最多保留五份。",481 if portrait else 315,23)
	_button("临时体验",34 if portrait else 120,640 if portrait else 375,282 if portrait else 350,_try.bind(record),record.raw.is_empty())
	var replace := _button("替换存档" if local else "导入存档",344 if portrait else 530,640 if portrait else 375,282 if portrait else 350,_replace.bind(record))
	var styles := preload("res://game/ui/button_style.gd")
	styles.paint(replace, styles.CLAY if local else styles.HONEY)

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
	_code_page(value,true)
	notice.text = "如未自动复制，请选中上方存档码手动复制。"
	exchange.copy_code(value, _copied)

func _copied(success: bool) -> void:
	if page=="复制存档码" and success: notice.text = "存档码已复制。"

func _code_page(value: String,copying: bool) -> void:
	_begin("复制存档码" if copying else "粘贴存档码")
	_back("返回" if copying else "取消",_home)
	_text("在另一台设备上选择「粘贴存档码」。" if copying else "请粘贴完整的存档码（YYA1 或 YYA2）。",200 if portrait else 110)
	code_field = LineEdit.new()
	code_field.position = Vector2(34,320 if portrait else 200)
	code_field.size = Vector2(card.size.x-68,92 if portrait else 74)
	code_field.add_theme_font_size_override("font_size",30 if portrait else 25)
	code_field.max_length = Transfer.LIMIT
	code_field.text = value
	code_field.editable = not copying
	card.add_child(code_field)
	code_field.grab_focus()
	if copying:
		code_field.select_all()
	else:
		code_field.text_submitted.connect(_preview)
		_button("查看预览",34 if portrait else 350,490 if portrait else 340,592 if portrait else 300,func(): _preview(code_field.text))

func _paste() -> void:
	if not exchange.request_code(_pasted): _code_page("",false)

func _pasted(value: String) -> void:
	if page!="存档管理": return
	if value: _preview(value)
	else: _code_page("",false)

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
