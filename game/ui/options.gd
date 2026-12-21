extends Control

const Prefs := preload("res://game/core/preferences.gd")
const Style := preload("res://game/ui/button_style.gd")
const FontUI := preload("res://assets/ui/town-ui.otf")
const Names := ["背景音乐","环境与音效","摇杆灵敏度","按键不透明度","对白停留时间","触控振动"]
const About := ["制作与致谢","隐私说明","第三方许可","运行诊断"]
const Privacy := """冒险进度、手账、设置和自动备份保存在当前设备。清除应用数据可能同时删除备份。导出或分享存档会包含进度、收藏和委托记录，请妥善保管。

联网加载插画时，资源服务器会收到网络地址和所请求的文件路径。已缓存的插画可重复使用。

微信版打开或刷新好友榜时同步本周正式成绩，在微信开放数据域显示好友昵称、头像和成绩。无需打开好友榜也能游玩。

选择保存合影时，微信可能请求写入相册。拒绝后仍能继续游戏。运行诊断仅在本次运行中汇总耗时、错误次数和游玩次数，不上传。主动分享会将所选图片或文字交给微信，图片分享会在设备临时保存一张分享图。存档工具只在主动复制、粘贴或导入导出时使用相关功能。"""
var page := -1
var notice := ""
var panel := Panel.new()
var version := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/ui/title.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color("#65554b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(panel)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#fff1d6")
	paper.set_corner_radius_all(24)
	panel.add_theme_stylebox_override("panel",paper)
	version = "v%s  ·  %s"%[ProjectSettings.get_setting("application/config/version"),Prefs.Platform.current.build_commit()]
	get_window().size_changed.connect(_layout,CONNECT_DEFERRED)
	_layout()

func _layout() -> void:
	if not is_inside_tree(): return
	var win := get_window()
	var ratio := win.size.aspect()
	var portrait := ratio<1
	var h := maxi(600,roundi(960/maxf(1,ratio)))
	var viewport := Vector2i(720,maxi(900,roundi(720/ratio))) if portrait else Vector2i(roundi(h*ratio),h)
	Prefs.Platform.current.title_view(win,viewport,true)
	panel.size = Vector2(664,840) if portrait else Vector2(900,548)
	panel.position = (Vector2(viewport)-panel.size)*0.5
	_render()

func _label(value: String,box: Rect2,pt := 26) -> void:
	var label := Label.new()
	label.add_theme_font_override("font",FontUI)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",Color("#483325"))
	label.text = value
	label.position = box.position
	label.size = box.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)

func _button(value: String,box: Rect2,action: Callable,primary := false) -> Button:
	var b := Button.new()
	b.add_theme_font_override("font",FontUI)
	b.add_theme_font_size_override("font_size",24)
	b.text = value
	b.position = box.position
	b.size = box.size
	Style.paint(b,Style.HONEY if primary else Style.TEAL)
	b.pressed.connect(action)
	panel.add_child(b)
	return b

func _render() -> void:
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var w := panel.size.x
	var h := panel.size.y
	var tall := h>w
	_label("游戏设置" if page<0 else About[page],Rect2(16,12,225,68),34)
	_button("返回主菜单" if page<0 else "返回设置",Rect2(w-201,16,175,58),_back,true)
	if page<0: _button("运行诊断",Rect2(w-376,16,162,58),_show.bind(3))
	if page>=0:
		var text := RichTextLabel.new()
		text.position = Vector2(38,96)
		text.size = panel.size-Vector2(76,127)
		text.add_theme_font_override("normal_font",FontUI)
		text.add_theme_font_size_override("normal_font_size",23)
		text.add_theme_color_override("default_color",Color("#47362c"))
		text.text = _article()
		text.focus_mode = FOCUS_ALL
		panel.add_child(text)
		return
	for i in Names.size():
		var x := 24 if tall else 24+(i%2)*436
		var y := 103+i*97 if tall else 102+(i/2)*100
		var dx := 205 if tall else 154
		var span := 332 if tall else 192
		_label(Names[i],Rect2(x,y,dx,68),24)
		var value: int = Prefs.values[i]
		_button("−",Rect2(x+dx,y,68,68),_adjust.bind(i,-1)).disabled = value==Prefs.MINIMUM[i]
		_button("+",Rect2(x+dx+span,y,68,68),_adjust.bind(i,1)).disabled = value==Prefs.MAXIMUM[i]
		var caption := str(value*10)+"%"
		if i==2: caption = str(80+10*value)+"%"
		if i==4: caption = ["较短","标准","较长"][value]
		if i==5: caption = ["关闭","开启"][value]
		_label(caption,Rect2(x+dx+68,y,span-68,68))
	var step := (w-44)/4
	for i in 3:
		_button(About[i],Rect2(26+i*step,h-124,step-8,62),_show.bind(i))
	_button("恢复默认",Rect2(26+3*step,h-124,step-8,62),_save.bind(Prefs.DEFAULT))
	_label(version if notice.is_empty() else notice,Rect2(0,h-59,w,56),21)

func _adjust(i: int, amount: int) -> void:
	var next := Prefs.values.duplicate()
	next[i] = clampi(next[i]+amount,Prefs.MINIMUM[i],Prefs.MAXIMUM[i])
	_save(next)
	if i==5 and Prefs.values[5]: Prefs.Platform.current.pulse()

func _save(next: Array) -> void:
	notice = "" if Prefs.save_options(next) else "设置保存失败，请检查存储空间。"
	_render()

func _article() -> String:
	if page==3: return version+"\n"+preload("res://game/core/session_stats.gd").summary()+Prefs.Platform.current.traffic_report()
	if page==1: return Privacy
	if page==2:
		var notices := "Godot Engine\n"+Engine.get_license_text()+"\n\nNoto Sans CJK SC\nCopyright 2014-2021 Adobe (http://www.adobe.com/).\nCopyright 2010-2012 Google Corporation\n\nZCOOL KuaiLe\n"+FileAccess.get_file_as_string("res://assets/ui/title-logo-OFL.txt")
		if OS.has_feature("wechat"):
			notices += "\n\nGodot Mini Game\n"+FileAccess.get_file_as_string("res://adapter-license.txt")
		return notices
	var content := "羊羊大冒险   ·   第一季     "+version+"\n"
	for section in preload("res://game/ui/closing_album.gd").PAGES:
		content += "\n"+section[2]+"\n"
		for line in section[3]:
			content += ("　".join(line) if line is Array else line)+"\n"
	return content

func _show(index: int) -> void:
	page = index
	_render()

func _back() -> void:
	if page>=0: _show(-1)
	else: get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
