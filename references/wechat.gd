extends SceneTree

const Platform := preload("res://game/platform/platform.gd")
const Save := preload("res://game/core/chapter_save.gd")

class Storage:
	var records := {}
	var state := "ready"
	var prefetched := false
	func loadWindmill(prefetch := false, _folder := "windmill"):
		if prefetch: prefetched = true
		return self
	func invalidateWindmill(_folder := "windmill"): pass
	var files := []
	func readWindmill(path: String):
		files.append(path)
		var directory := OS.get_environment("YY_TEST_WX_ART")
		if directory:
			var manifest := directory.path_join("manifest.json")
			if FileAccess.file_exists(manifest):
				var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest))
				var entry: Dictionary = index.books[path.get_base_dir()][path]
				return {"state":"ready","data":FileAccess.get_file_as_bytes(directory.path_join(entry.path))}
			var zip := ZIPReader.new()
			if zip.open(directory.get_base_dir().path_join(path.get_base_dir()).path_join("art.zip")) != OK: return {"state":"failed"}
			var data := zip.read_file(path.get_file())
			zip.close()
			return {"state":"ready", "data":data}
		return {"state":"ready", "data":FileAccess.get_file_as_bytes("res://assets/" + path)}
	var full := false
	func storageGet(key, fallback): return records.get(key, fallback)
	func storageSet(key, value):
		if not full: records[key] = value
	func storageRemove(key): records.erase(key)

class Network extends Storage:
	var first := {"state":"loading", "active":true, "error":"TIME"}
	func loadWindmill(_prefetch := false, _folder := "windmill"):
		return {"state":"ready", "remote":true}
	func readWindmill(path: String):
		if path == "windmill/cast.webp":
			files.append(path)
			return first
		return super.readWindmill(path)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wx := Platform.WeChat.new()
	wx.sdk = Network.new()
	wx.texture(root, "windmill/cast.webp")
	var second = await wx.texture(root, "windmill/places.webp")
	assert(second != null and wx.sdk.files.size() == 2)
	wx.sdk.first.state = "failed"
	for frame in 8: await process_frame
	assert(wx.windmill_error == "TIME")
	wx = Platform.WeChat.new()
	wx.sdk = Storage.new()
	wx._charge_decode(1, 3000)
	assert(wx.resume_frame == 0)
	wx._charge_decode(1, 3500)
	assert(wx.resume_frame == 2)
	wx._charge_decode(2, 80000)
	assert(wx.resume_frame == 5)
	wx.resume_frame = 0
	Platform.current = wx
	assert(wx.write(Save.SAVE_PATH, PackedByteArray([1,5])))
	assert(Save.load_checkpoint() == Save.Checkpoint.MARKET_LIT)
	assert(Save.validate(PackedByteArray([1,6,0,0])) == Save.Checkpoint.WINDMILL)
	wx.sdk.full = true
	assert(not wx.write(Save.SAVE_PATH, PackedByteArray([1,1])))
	assert(Save.load_checkpoint() == Save.Checkpoint.MARKET_LIT)
	wx.sdk.full = false
	preload("res://game/core/memories.gd").remember(1)
	var title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	assert(title.manage==null and title.title_buttons.back().text=="伙伴委托")
	assert(title.title_buttons.size() == 6 and title.title_buttons[3].text == "小游戏乐园")
	title.title_buttons[4].pressed.emit()
	await process_frame
	assert(title.get_node("SceneGallery").pictures.has(0))
	assert(wx.write(Save.SAVE_PATH, PackedByteArray()) and not wx.exists(Save.SAVE_PATH))
	title.queue_free()
	await process_frame
	assert(wx.write(Save.SAVE_PATH, PackedByteArray([1,6,16,3])))
	title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	title.title_buttons[4].pressed.emit()
	await process_frame
	var gallery = title.get_node("SceneGallery")
	assert(gallery.cards.size() == 8 and gallery.pictures.size() == 2)
	gallery.closed.emit()
	await process_frame
	current_scene = title
	wx.sdk.state = "failed"
	assert(title.title_buttons[0].text == "继续游戏")
	title.title_buttons[0].pressed.emit()
	assert(root.has_node("MarketLoading") and current_scene == title)
	assert("第二关" in root.get_node("MarketLoading").label.text)
	await process_frame
	assert(current_scene == title and not wx.sdk.prefetched)
	await scene_changed
	assert(wx.sdk.prefetched)
	var town = current_scene
	assert(not "chapter" in town and not "cat" in town)
	await process_frame
	var book = town.opening_layer.get_child(0).get_child(0)
	assert(book.busy and "W02" in book.loading and not wx.sdk.files.has("windmill/cast.webp"))
	assert(Save.load_windmill() == Vector2i(16,3))
	await create_timer(0.35).timeout
	assert(not root.has_node("MarketLoading"))
	wx.sdk.state = "ready"
	for button in book.buttons.get_children():
		if button.text == "重试": button.pressed.emit()
	for i in 20: await process_frame
	assert(not book.busy and book.game.stage == Save.Wind.END)
	assert(book.art.textures.size() == 4 and book.art.textures.has("new"))
	assert(wx.common_textures.size() == 2)
	assert(await wx.texture(book, "windmill/cast.webp") == book.art.textures["cast"])
	town.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	wx.release_windmill()
	wx.sdk.files.clear()
	title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await create_timer(0.5).timeout
	title._input(InputEventScreenTouch.new())
	await create_timer(0.5).timeout
	assert(wx.sdk.files.is_empty())
	await create_timer(1.6).timeout
	assert(wx.sdk.files == Platform.WeChat.COMMON and wx.common_textures.size() == 2)
	title.queue_free()
	await process_frame
	assert(wx.write(Save.SAVE_PATH, PackedByteArray()))
	title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	title.title_buttons[0].pressed.emit()
	title.title_buttons[0].pressed.emit()
	assert(root.has_node("MarketLoading") and current_scene == title)
	await scene_changed
	assert(wx.common_textures.is_empty())
	assert(current_scene.show_opening and root.has_node("MarketLoading"))
	await create_timer(0.4).timeout
	assert(not root.has_node("MarketLoading"))
	await _enter_town()
	current_scene.queue_free()
	await process_frame
	Save.save_checkpoint(Save.Checkpoint.PROLOGUE)
	var before := Save.bytes()
	title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	title.replay_button.pressed.emit()
	await process_frame
	title.chapter_scroll.find_children("*","Button",true,false)[0].pressed.emit()
	await scene_changed
	await create_timer(0.4).timeout
	assert(current_scene.replaying and current_scene.show_opening)
	await _enter_town()
	assert(Save.bytes() == before)
	current_scene.queue_free()
	await process_frame
	OS.delay_msec(200)
	await process_frame
	print("WECHAT PASS")
	quit()

func _touch(point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	root.push_input(event, true)

func _enter_town() -> void:
	var town = current_scene
	var pad = town.touch_controls
	assert(not pad.is_processing_input())
	var enter = town.opening_layer.find_children("*","Button",true,false)[0]
	assert(enter.text == "走进小镇")
	enter.pressed.emit()
	await process_frame
	await process_frame
	var origin := Vector2(0, pad._strip_bottom())
	var right: Vector2 = origin + (pad.MOVE_CENTER + Vector2(48,0)) * pad._control_scale()
	_touch(right, true)
	assert(town.cat.touch_direction > 0)
	_touch(right, false)
	assert(town.cat.touch_direction == 0)
	var journal: Vector2 = origin + pad._action_center(0) * pad._control_scale()
	_touch(journal, true)
	_touch(journal, false)
	assert(town.journal.overlay.visible)
	town.journal.toggle()
