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
var title_label: Label
var note_label: Label
var album_back: Button
var viewer_back: Button
var viewer_share: Button
var viewer_replay: Button
var viewer_credits: Button
var portrait_album := false
var current := -1
var unlocked := 0

func _ready() -> void:
	get_viewport().size_changed.connect(_resize,CONNECT_DEFERRED)

func open(count: int) -> void:
	name = "SceneGallery"
	unlocked = count
	color = Color("#221811ec")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(album)
	preload("res://game/ui/page_motion.gd").reveal(album)
	title_label = _text(album,"场景回顾",Rect2(0,0,174,65),34,PAPER)
	var total := SCENES.size()
	var note := "通关后，结局会收藏在这里。" if count==0 else "已收藏  %d / %d     ·     回顾不会改变冒险进度" % [count,total]
	note_label = _text(album,note,Rect2(190,0,660,65),23,PAPER,HORIZONTAL_ALIGNMENT_LEFT)
	album_back = _button(album,"返回主菜单",Rect2(977,1,212,62),closed.emit)
	for i in total:
		var card := _button(album,"",Rect2(0,0,280,205),_select.bind(i))
		cards.append(card)
		card.disabled = i>=count
		var caption: String = SCENES[i][0] if not card.disabled else "第"+NUMBERS[i]+"关  ·  未解锁"
		var caption_label := _text(card,caption,Rect2(0,150,280,54),23,INK)
		caption_label.name = "Caption"
		if card.disabled:
			card.draw.connect(_placeholder.bind(card))
		else:
			_load_card(i)
	_layout_album()
	if count and not cards[count-1].disabled: cards[count-1].grab_focus()
	else: album_back.grab_focus()

func _placeholder(card: Button) -> void:
	var ink := Color("#b89c77")
	var width := card.size.x
	card.draw_rect(Rect2(7,7,width-14,142),Color("#cfb997"))
	card.draw_circle(Vector2(width/2,91),24,ink,true,-1,true)
	for i in 4:
		var offset := i-1.5
		card.draw_circle(Vector2(width/2+22*offset,45+9*absf(offset)),10,ink,true,-1,true)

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
	image.size = Vector2(host.size.x-14,143)
	host.add_child(image)

func _text(host: Control,title: String,r: Rect2,pt: int,ink: Color,align := HORIZONTAL_ALIGNMENT_CENTER,bg := Color.TRANSPARENT) -> Label:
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
	return label

func _button(host: Control,title: String,r: Rect2,action: Callable) -> Button:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.text = title
	b.add_theme_font_override("font",FontFace)
	b.add_theme_font_size_override("font_size",24)
	preload("res://game/ui/button_style.gd").apply(b)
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
	viewer_back = null
	viewer_replay = null
	viewer_credits = null
	viewer = ColorRect.new()
	viewer.color = Color("#241913")
	add_child(viewer)
	viewer_back = _button(viewer,"返回回顾",Rect2(25,461,170,66),_back)
	if preload("res://game/platform/platform.gd").current.can_share():
		viewer_share = _button(viewer,"分享场景",Rect2(0,0,190,66),_share_scene)
	viewer_replay = _button(viewer,"再看一次",Rect2(1085,461,170,66),_select.bind(i))
	if i+1==Camera.Level.WINTER:
		viewer_credits = _button(viewer,"演出表与致谢",Rect2(521,461,238,66),_credits)
	_layout_viewer()
	Camera.mount(viewer,pictures[i],i+1,viewer_back,false,dock)

func _share_scene() -> void:
	var img: Image = pictures[current].get_image()
	if not img or img.is_empty(): return
	if img.is_compressed() and img.decompress()!=OK: return
	img.resize(900,maxi(1,roundi(900.0*img.get_height()/img.get_width())),Image.INTERPOLATE_BILINEAR)
	var ok := preload("res://game/platform/platform.gd").current.share_card("羊羊大冒险 · "+SCENES[current][0],img.save_jpg_to_buffer(0.86))
	viewer_share.text = "分享场景" if ok else "重试分享"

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

func _fit_centered(control: Control, design_size: Vector2) -> void:
	var viewport := Vector2(get_window().content_scale_size)
	var factor := minf(1.0,minf((viewport.x-20)/design_size.x,(viewport.y-20)/design_size.y))
	control.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
	control.size = design_size
	control.pivot_offset = Vector2.ZERO
	control.scale = Vector2.ONE*factor
	control.position = (viewport-design_size*factor)/2

func _layout_album() -> void:
	var viewport := Vector2(get_window().content_scale_size)
	portrait_album = viewport.y > viewport.x
	var columns := 2 if portrait_album else 4
	var card_size := Vector2(310,215) if portrait_album else Vector2(280,205)
	var grid_top := 132 if portrait_album else 80
	var album_size := Vector2(680,grid_top + 4 * (card_size.y + 15)) if portrait_album else Vector2(1200,530)
	album.size = album_size
	title_label.position = Vector2(8,4) if portrait_album else Vector2.ZERO
	title_label.size = Vector2(160,65) if portrait_album else Vector2(174,65)
	note_label.position = Vector2(15,72) if portrait_album else Vector2(190,0)
	note_label.size = Vector2(650,48) if portrait_album else Vector2(660,65)
	note_label.add_theme_font_size_override("font_size",23)
	album_back.position = Vector2(450,4) if portrait_album else Vector2(977,1)
	album_back.size = Vector2(200,62) if portrait_album else Vector2(212,62)
	for i in cards.size():
		var card := cards[i]
		var gap := 15 if portrait_album else 20
		card.position = Vector2((15 if portrait_album else 10)+(i%columns)*(card_size.x+gap),grid_top+(i/columns)*(card_size.y+gap))
		if cards.size()==2 and not portrait_album: card.position.x += card_size.x+gap
		card.size = card_size
		for child in card.get_children():
			if child is TextureRect:
				child.size = Vector2(card_size.x-14,143)
			elif child is Label:
				child.position = Vector2(0,card_size.y-56)
				child.size = Vector2(card_size.x,54)
	_fit_centered(album,album_size)

func _layout_viewer() -> void:
	if not is_instance_valid(viewer): return
	var viewport := Vector2(get_window().content_scale_size)
	var portrait := viewport.y > viewport.x
	var design_size := viewport if portrait else Vector2(1280,548)
	viewer.size = design_size
	if is_instance_valid(viewer_share):
		viewer_share.position = Vector2(265,design_size.y-172) if portrait else Vector2(1007,425)
		viewer_share.size = Vector2(190 if portrait else 240,66)
	viewer_back.position = Vector2(20,design_size.y-88) if portrait else Vector2(1007,335)
	viewer_back.size = Vector2(190,66) if portrait else Vector2(240,66)
	viewer_replay.position = Vector2(510,design_size.y-88) if portrait else Vector2(1007,155 if is_instance_valid(viewer_credits) else 245)
	viewer_replay.size = Vector2(190,66) if portrait else Vector2(240,66)
	if is_instance_valid(viewer_credits):
		viewer_credits.position = Vector2(245,design_size.y-88) if portrait else Vector2(1007,245)
		viewer_credits.size = Vector2(250,66) if portrait else Vector2(240,66)
	_fit_centered(viewer,design_size)

func _resize() -> void:
	if is_instance_valid(album): _layout_album()
	if is_instance_valid(viewer): _layout_viewer()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"): return
	if has_node("ClosingAlbum"): return
	get_viewport().set_input_as_handled()
	if viewer: _back()
	else: closed.emit()
