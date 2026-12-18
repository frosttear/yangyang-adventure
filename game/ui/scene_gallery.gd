extends ColorRect

signal closed

const Art := preload("res://game/levels/windmill/windmill_art.gd")
const Camera := preload("res://game/ui/ending_camera.gd")
const FontFace := preload("res://assets/ui/town-ui.otf")
const PAPER := Color("#fff0ce")
const INK := Color("#573225")
const SCENES := [
	["石板集市","market"],
	["照片外的朋友","windmill"],
	["寄给明年的我","snow"],
	["门外的第五只爪","workshop"],
	["潮汐窗","tide"],
	["积木花园","garden"],
	["雨夜里的脚步声","rain"],
	["初雪，轮到我躲了","first_snow"]
]
const NUMBERS := "一二三四五六七八"
var dock: Texture2D
var cards: Array[Button] = []
var pictures := {}
var album := Control.new()
var viewer: ColorRect
var current := -1
var unlocked := 0

func open(count: int) -> void:
	name = "SceneGallery"
	unlocked = count
	color = Color("#221811ec")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(album)
	album.size = Vector2(1200,530)
	album.set_anchors_and_offsets_preset(PRESET_CENTER,PRESET_MODE_KEEP_SIZE)
	_text(album,"场景回顾",Rect2(0,0,174,65),34,PAPER)
	var note := "通关后，结局会收藏在这里。" if count==0 else "已收藏  %d / 8     ·     回顾不会改变冒险进度" % count
	_text(album,note,Rect2(190,0,660,65),23,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	var back := _button(album,"返回主菜单",Rect2(977,1,212,62),closed.emit)
	for i in SCENES.size():
		var x := 10+(i%4)*300
		var y := 80+(i/4)*225
		var card := _button(album,"",Rect2(x,y,280,205),_select.bind(i))
		cards.append(card)
		card.disabled = i>=count
		var caption: String = SCENES[i][0] if not card.disabled else "第"+NUMBERS[i]+"关  ·  未解锁"
		_text(card,caption,Rect2(0,150,280,54),23,INK)
		if card.disabled:
			card.draw.connect(_placeholder.bind(card))
		else:
			_load_card(i)
	if count and not cards[count-1].disabled: cards[count-1].grab_focus()
	else: back.grab_focus()

func _placeholder(card: Button) -> void:
	var ink := Color("#b89c77")
	card.draw_rect(Rect2(7,7,266,142),Color("#cfb997"))
	card.draw_circle(Vector2(140,91),24,ink,true,-1,true)
	for i in 4:
		var offset := i-1.5
		card.draw_circle(Vector2(140+22*offset,45+9*absf(offset)),10,ink,true,-1,true)

func _load_card(i: int) -> void:
	var card := cards[i]
	card.disabled = true
	card.text = "加载中…"
	var key: String = Camera.END_KEYS[i+1]
	if i==0:
		pictures[i] = preload("res://assets/market/market-ending.webp")
	else:
		var art := Art.new(SCENES[i][1],[key,"garden_end"] if i+1==Camera.Level.GARDEN else [key])
		art.start(self)
		while art.pending: await art.updated
		if i+1==Camera.Level.GARDEN: dock = art.textures.get("garden_end")
		if art.textures.has(key): pictures[i] = art.textures[key]
	card.disabled = false
	if not pictures.has(i):
		card.text = "点击重试"
		return
	card.text = ""
	_thumbnail(card,pictures[i])

	if album.visible and not get_viewport().gui_get_focus_owner(): card.grab_focus()

func _thumbnail(host: Control,texture: Texture2D) -> void:
	var image := TextureRect.new()
	image.texture = texture
	image.mouse_filter = MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.position = Vector2(7,7)
	image.size = Vector2(266,143)
	host.add_child(image)

func _text(host: Control,title: String,r: Rect2,pt: int,ink: Color,align := HORIZONTAL_ALIGNMENT_CENTER,bg := Color.TRANSPARENT) -> void:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.position = r.position
	label.size = r.size
	label.text = title
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",FontFace)
	label.add_theme_font_size_override("font_size",pt)
	label.add_theme_color_override("font_color",ink)
	if bg.a>0:
		var style := StyleBoxFlat.new()
		style.bg_color = bg
		style.set_corner_radius_all(6)
		label.add_theme_stylebox_override("normal",style)
	host.add_child(label)

func _button(host: Control,title: String,r: Rect2,action: Callable) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.text = title
	b.add_theme_font_override("font",FontFace)
	b.add_theme_font_size_override("font_size",24)
	for mode in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(12)
		style.bg_color = PAPER if mode=="normal" else Color("#ddccaf") if mode=="disabled" else Color("#ffdb96")
		if mode=="focus":
			style.draw_center = false
			style.border_color = Color("#ffb741")
			style.set_border_width_all(4)
		b.add_theme_stylebox_override(mode,style)
		b.add_theme_color_override("font_"+mode+"_color",INK)
	b.add_theme_color_override("font_color",INK)
	b.pressed.connect(action)
	host.add_child(b)
	return b

func _select(i: int) -> void:
	if i<0 or i>=unlocked: return
	if not pictures.has(i):
		_load_card(i)
		return
	current = i
	album.hide()
	if viewer:
		viewer.hide()
		viewer.queue_free()
	viewer = ColorRect.new()
	viewer.color = Color("#241913")
	add_child(viewer)
	var viewport := get_viewport_rect().size
	viewer.size = Vector2(minf(1280,viewport.x),minf(548,viewport.y))
	viewer.set_anchors_and_offsets_preset(PRESET_CENTER,PRESET_MODE_KEEP_SIZE)
	var back := _button(viewer,"返回回顾",Rect2(25,461,170,66),_back)
	_button(viewer,"再看一次",Rect2(1085,461,170,66),_select.bind(i))
	if i+1==Camera.Level.WINTER:
		_button(viewer,"演出表与致谢",Rect2(521,461,238,66),_credits)
	Camera.mount(viewer,pictures[i],i+1,back,false,dock)

func _credits() -> void:
	preload("res://game/ui/closing_album.gd").show_album(viewer,pictures[current],"返回回顾",_back)

func _back() -> void:
	var credits := get_node_or_null("ClosingAlbum")
	if credits:
		credits.hide()
		credits.queue_free()
	viewer.hide()
	viewer.queue_free()
	viewer = null
	album.show()
	cards[current].grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"): return
	if has_node("ClosingAlbum"): return
	get_viewport().set_input_as_handled()
	if viewer: _back()
	else: closed.emit()
