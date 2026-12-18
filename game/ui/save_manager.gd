extends ColorRect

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
var upload
var receive
var clipboard_result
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
	_button("导出文件",90,187,390,_export,not local)
	_button("导入文件",520,187,390,_import_file)
	_button("复制存档码",90,275,390,_copy,not local)
	_button("粘贴存档码",520,275,390,_paste)
	_button("历史备份",90,363,390,_history,Transfer.history().is_empty())
	_button("返回主菜单",520,363,390,_close).grab_focus()
	notice.text = "换设备时，在新设备导入文件或粘贴存档码。"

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
	_button("替换存档" if local else "导入存档",360,380,280,_replace.bind(record))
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
	if OS.has_feature("web"):
		clipboard_result = JavaScriptBridge.create_callback(_copied)
		JavaScriptBridge.eval("window.yyCopy = (s,done) => navigator.clipboard?.writeText(s).then(()=>done(true)).catch(()=>done(false))",true)
		JavaScriptBridge.get_interface("window").yyCopy(value,clipboard_result)
	elif DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(value)
		_copied([DisplayServer.clipboard_get()==value])

func _copied(result: Array) -> void:
	if page=="复制存档码" and result[0]: notice.text = "存档码已复制。"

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
	if OS.has_feature("web"):
		var value = JavaScriptBridge.get_interface("window").prompt("粘贴完整的 YYA1 存档码","")
		if value is String: _preview(value)
		return
	_begin("粘贴存档码")
	_text("请粘贴以 YYA1 开头的完整存档码。",110)
	var field := _field("")
	field.text_submitted.connect(_preview)
	_button("查看预览",175,340,300,func(): _preview(field.text))
	_button("取消",525,340,300,_home)

func _export() -> void:
	var data := Transfer.export_json(local)
	var filename := "yangyang-"+Time.get_datetime_string_from_system().replace(":","-")+".json"
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(data.to_utf8_buffer(),filename,"application/json")
		notice.text = "已请求下载，请查看浏览器下载列表。"
	else:
		_dialog(filename)

func _import_file() -> void:
	if not OS.has_feature("web"):
		_dialog("")
		return
	receive = JavaScriptBridge.create_callback(_received)
	upload = JavaScriptBridge.get_interface("document").createElement("input")
	upload.type = "file"
	upload.accept = ".json,application/json"
	JavaScriptBridge.eval("""
		window.yyRead = (input,limit,done) => {
			input.onchange = async () => {
				const file = input.files[0];
				if (!file) return;
				try { done(file.size <= limit ? await file.text() : ""); }
				catch { done(""); }
			};
		};
	""",true)
	JavaScriptBridge.get_interface("window").yyRead(upload,Transfer.LIMIT,receive)
	upload.click()

func _received(args: Array) -> void:
	if page=="存档管理": _preview(args[0])

func _dialog(filename: String) -> void:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE if filename.is_empty() else FileDialog.FILE_MODE_SAVE_FILE
	dialog.filters = PackedStringArray(["*.json"])
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	dialog.current_file = filename
	dialog.use_native_dialog = true
	add_child(dialog)
	dialog.canceled.connect(dialog.queue_free)
	dialog.file_selected.connect(func(path: String):
		dialog.queue_free()
		if filename.is_empty():
			var file := FileAccess.open(path,FileAccess.READ)
			_preview(file.get_as_text() if file and file.get_length()<=Transfer.LIMIT else "")
		else:
			var file := FileAccess.open(path,FileAccess.WRITE)
			if file:
				file.store_string(Transfer.export_json(local))
				file.flush()
			notice.text = "文件已导出。" if file and file.get_error()==OK else "导出失败，请检查文件权限。")
	dialog.popup_centered_ratio(0.85)
