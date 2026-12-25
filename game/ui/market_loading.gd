extends CanvasLayer

const FONT := preload("res://assets/ui/town-ui.otf")
const Lines := preload("res://game/ui/loading_lines.gd")
const TRACK := 384.0
const FRAMES := [
	preload("res://assets/characters/walk_0.png"),
	preload("res://assets/characters/walk_1.png"),
	preload("res://assets/characters/walk_2.png"),
	preload("res://assets/characters/walk_3.png"),
	preload("res://assets/characters/walk_4.png"),
]
var book_name := ""
var label := Label.new()
var fill := ColorRect.new()
var cat := TextureRect.new()
# Keep the cache warm until the new scene has acquired its own references.
var held: Array[Resource] = []


func _ready() -> void:
	name = "MarketLoading"
	layer = 120
	var art := TextureRect.new()
	art.texture = preload("res://assets/ui/title.webp")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("#24170fd6")
	art.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := Panel.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#fff0ce")
	paper.set_corner_radius_all(26)
	paper.border_color = Color("#cf9f62")
	paper.set_border_width_all(3)
	card.add_theme_stylebox_override("panel", paper)
	shade.add_child(card)
	card.size = Vector2(500,220)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	label.text = Lines.line("第一关")
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color("#573225"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0,128)
	label.size.x = card.size.x
	card.add_child(label)
	var track := ColorRect.new()
	track.color = Color("#e0c49a")
	track.position = Vector2(58,115)
	track.size = Vector2(TRACK,8)
	card.add_child(track)
	fill.color = Color("#24665e")
	track.add_child(fill)
	cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cat.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cat.size = Vector2(100,88)
	track.add_child(cat)
	_progress(0.0)


func _progress(ratio: float) -> void:
	fill.size = Vector2(TRACK * ratio,8)
	cat.position = Vector2(fill.size.x - 50,-87)
	cat.texture = FRAMES[int(ratio * 25) % FRAMES.size()]


func show_progress(done: int, total: int) -> void:
	label.text = "%s\n%s  %d / %d" % [Lines.line(book_name), book_name, done, total]
	_progress(float(done) / total)


func prepare_section(section: String) -> void:
	label.text = Lines.line(section)
	# Menu scripts load synchronously. Present the card without a fake percentage.
	fill.get_parent().self_modulate.a = 0
	_progress(0.5)
	fill.hide()
	await get_tree().process_frame
	await get_tree().process_frame


func prepare(book: int) -> void:
	if book >= 0:
		book_name = "第%s关" % "二三四五六七八"[book]
		label.text = Lines.line(book_name)
	# The single-threaded WebAssembly player must present before synchronous loads.
	await get_tree().process_frame
	await get_tree().process_frame
	if book >= 0:
		var wx := preload("res://game/platform/platform.gd").current
		wx.prefetch_windmill(wx.BOOKS[book])
		return
	preload("res://game/platform/platform.gd").current.release_windmill()
	var paths := PackedStringArray()
	for folder in ["characters/", "market/", "market/delivery/"]:
		var directory := "res://assets/" + str(folder)
		for file in ResourceLoader.list_directory(directory):
			if file.get_extension() not in ["png","webp","jpg"] or file == "town.jpg": continue
			var path := directory + file
			if not ResourceLoader.has_cached(path): paths.append(path)
	var start := Time.get_ticks_usec()
	for i in paths.size():
		held.append(load(paths[i]))
		if Time.get_ticks_usec() - start >= 6000:
			_progress(float(i+1)/(paths.size()+1))
			await get_tree().process_frame
			start = Time.get_ticks_usec()
	_progress(1.0)
	await get_tree().process_frame


func finish() -> void:
	held.clear()
	var fade := create_tween()
	fade.tween_property(get_child(0),"modulate:a",0.0,0.18)
	fade.tween_callback(queue_free)
