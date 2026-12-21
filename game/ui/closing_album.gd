extends Control

const FONT := preload("res://assets/ui/town-ui.otf")
const INK := Color("#493127")
const TEAL := Color("#215950")
const PAPER := Color("#fff1d6")
const MAPLE := preload("res://assets/market/maple_4.png")
const STAR := preload("res://assets/ui/yangyang-1.webp")
const NAP := preload("res://assets/ui/yangyang-2.webp")
const SECONDS := 7.5
const PAGES := [
	["演出表", "初雪的约定", "羊羊和伙伴们", [
		["羊羊", "送信、敲铃，还负责尝点心"],
		["仔仔、枫叶", "在花园放船的老搭档"],
		["兮兮、黑黑、喝喝", "桥边的三位好朋友"],
		["Gakki", "画了第四朵花的帮手"]]],
	["演出表", "阁楼窗边的枫叶", "小镇的街坊", [
		["熊猫、小熊", "一盘热乎乎的点心，一车红苹果"],
		["兔子、水獭", "送信的邮差和拍照的朋友"],
		["奶奶、螃蟹兄妹", "渡口的灯，潮池的回音"],
		["小鼠", "门外的第五只爪，台上的主角"]]],
	["特别致谢", "羊羊和金星", "现实里的羊羊", [
		"谢谢羊羊，借给我们一双小爪子，",
		"还有一肚子好奇心。", "",
		"也谢谢一路陪她走来的你。",
		"这颗星星，咱们一人一半。"]],
	["羊羊来解谜   ·   第一季", "晚安，羊羊", "感谢游玩", [
		"小镇的灯，一盏一盏地熄了。", "",
		"羊羊还没讲完今天的冒险，",
		"就先睡着了。"]]
]
var group: Texture2D
var visited := {}
var page := 0
var elapsed := 0.0
var paused := false
var prev: Button
var pause: Button
var next: Button
var skip: Button
var exit_label: String
var portrait_layout := false

func _ready() -> void:
	get_parent().resized.connect(_resize,CONNECT_DEFERRED)

static func show_album(host: Control, picture: Texture2D, exit_text: String, leave: Callable) -> void:
	var album := new()
	album.name = "ClosingAlbum"
	album.group = picture
	host.hide()
	host.get_parent().add_child(album)
	album.exit_label = exit_text
	album.prev = album._button("上一页",album._step.bind(-1))
	album.pause = album._button("暂停",album._pause)
	album.next = album._button("下一页",album._step.bind(1))
	album.skip = album._button("跳至结尾",func():
		if album.page==PAGES.size()-1: leave.call()
		else: album._go(PAGES.size()-1)
	)
	album._go(0)
	album.pause.grab_focus()
	album.modulate.a = 0.0
	album.create_tween().tween_property(album,"modulate:a",1.0,0.45)

func _button(title: String,action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",24)
	preload("res://game/ui/button_style.gd").apply(b, false)
	b.pressed.connect(action)
	add_child(b)
	return b

func _resize() -> void:
	# The Web backing canvas includes the hidden walking strip. Only the
	# parent book (or gallery) describes the visible area.
	var area := get_parent_control().size
	if area.x<=0 or area.y<=0: return
	portrait_layout = area.y > area.x
	size = Vector2(720,maxf(1160,720*area.y/area.x)) if portrait_layout else Vector2(1280,548)
	var fit := minf(area.x/size.x,area.y/size.y)
	scale = Vector2.ONE*fit
	position = (area-size*fit)/2
	var last := page==PAGES.size()-1
	var row := [prev,next,skip] if last else [prev,pause,next,skip]
	var gap := 12 if portrait_layout else 18
	var x := 20 if portrait_layout else 50
	var exit_width := (242 if last else 194) if portrait_layout else 250
	var width := 182.0
	if portrait_layout:
		width = (size.x-2*x-exit_width)/(row.size()-1)-gap
	for button in row:
		var action: bool = button==skip
		var w := float(exit_width) if action else width
		button.size = Vector2(w,76 if portrait_layout else 70)
		button.position = Vector2(size.x-x-w if action else x+row.find(button)*(width+gap),size.y-(98 if portrait_layout else 88))
	queue_redraw()

func _pause() -> void:
	paused = not paused
	pause.text = "继续" if paused else "暂停"

func _step(delta: int) -> void:
	if page==PAGES.size()-1 and delta>0:
		if paused: _pause()
		_go(0)
		pause.grab_focus()
		return
	if not paused: _pause()
	_go(page+delta)

func _go(index: int) -> void:
	page = clampi(index,0,PAGES.size()-1)
	elapsed = 0
	var last := page==PAGES.size()-1
	visited[page] = true
	if last and visited.size()==PAGES.size():
		preload("res://game/collection/collection.gd").new().earn("credits")
	prev.disabled = page==0
	pause.visible = not last
	next.text = "从头播放" if last else "下一页"
	skip.text = exit_label if last else "跳至结尾"
	preload("res://game/ui/button_style.gd").apply(skip,last)
	_resize()
	if last: skip.grab_focus()
	elif prev.disabled and prev.has_focus(): next.grab_focus()
	queue_redraw()

func _process(delta: float) -> void:
	if paused or page==PAGES.size()-1: return
	elapsed += delta
	if elapsed>=SECONDS:
		_go(page+1)
		self_modulate.a = 0.35
		create_tween().tween_property(self,"self_modulate:a",1.0,0.35)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		skip.pressed.emit()
	elif event.is_action_pressed("ui_accept") and not get_viewport().gui_get_focus_owner():
		skip.grab_focus()
	else: return
	get_viewport().set_input_as_handled()

func _text(words: String,x: float,y: float,w: float,pt: int,color: Color) -> void:
	draw_string(FONT,Vector2(x,y),words,HORIZONTAL_ALIGNMENT_CENTER,w,pt,color)

func _draw() -> void:
	var data: Array = PAGES[page]
	if portrait_layout:
		_draw_portrait(data)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#36251f"))
	var sheet := StyleBoxFlat.new()
	sheet.set_corner_radius_all(16)
	sheet.bg_color = PAPER
	draw_style_box(sheet,Rect2(32,16,1216,429))
	draw_line(Vector2(640,23),Vector2(640,438),Color("#dfbf92"),2)
	var picture: Texture2D = [group,MAPLE,STAR,NAP][page]
	var fit := picture.get_size()
	fit *= minf(540/fit.x,332/fit.y)
	draw_set_transform(Vector2(337,204),-0.032)
	var frame := Rect2(-fit/2,fit)
	draw_rect(frame.grow(12),Color("#c79c68"))
	draw_rect(frame.grow(9),Color("#fffaf0"))
	if page==1: draw_rect(frame,Color("#a5c6bc"))
	draw_texture_rect(picture,frame,false)
	draw_set_transform(Vector2.ZERO)
	_text(data[1],48,422,578,22,INK)
	_text(data[0],650,67,582,22,TEAL)
	_text(data[2],650,124,582,40,INK)
	draw_line(Vector2(778,148),Vector2(1104,148),Color("#bd935d"),2)
	for i in data[3].size():
		var row = data[3][i]
		if page<2:
			_text(row[0],650,188+66*i,582,25,TEAL)
			_text(row[1],650,216+66*i,582,21,INK)
		else:
			_text(row,650,213+44*i,582,26,INK)
	_text("%d / %d" % [page+1,PAGES.size()],650,504,300,26,PAPER)

func _draw_portrait(data: Array) -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#36251f"))
	var sheet := StyleBoxFlat.new()
	sheet.set_corner_radius_all(16)
	sheet.bg_color = PAPER
	draw_style_box(sheet,Rect2(20,90,size.x-40,size.y-205))
	var picture: Texture2D = [group,MAPLE,STAR,NAP][page]
	var fit := picture.get_size()
	fit *= minf((size.x-90)/fit.x,350/fit.y)
	draw_set_transform(Vector2(size.x/2,340),-0.032)
	var frame := Rect2(-fit/2,fit)
	draw_rect(frame.grow(12),Color("#c79c68"))
	draw_rect(frame.grow(9),Color("#fffaf0"))
	if page==1: draw_rect(frame,Color("#a5c6bc"))
	draw_texture_rect(picture,frame,false)
	draw_set_transform(Vector2.ZERO)
	_text(data[0],45,590,size.x-90,24,TEAL)
	_text(data[1],45,636,size.x-90,28,INK)
	_text(data[2],45,685,size.x-90,36,INK)
	draw_line(Vector2(70,708),Vector2(size.x-70,708),Color("#bd935d"),2)
	for i in data[3].size():
		var row = data[3][i]
		if page<2:
			_text(row[0],45,760+67*i,180,22,TEAL)
			_text(row[1],225,760+67*i,size.x-270,22,INK)
		else:
			_text(row,45,760+48*i,size.x-90,25,INK)
	_text("%d / %d" % [page+1,PAGES.size()],0,60,size.x,28,PAPER)
