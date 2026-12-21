extends SceneTree

const Platform := preload("res://game/platform/platform.gd")
const Save := preload("res://game/core/chapter_save.gd")
const Title := preload("res://game/ui/title_screen.gd")
const Arcade := preload("res://game/arcade/arcade.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wx := Platform.WeChat.new()
	wx.sdk = preload("res://references/wechat.gd").Storage.new()
	Platform.current = wx
	change_scene_to_node(Title.new())
	await scene_changed
	var menu = current_scene
	for button in menu.title_buttons:
		if button.text == "小游戏乐园":
			button.pressed.emit()
			break
	await scene_changed
	assert(current_scene is Arcade)
	assert(current_scene.available == 0 and wx.sdk.files.is_empty())
	for art in [current_scene.river_art, current_scene.theatre_art, current_scene.tide_art, current_scene.rain_art, current_scene.winter_art, current_scene.art]:
		art.start(current_scene)
		while art.pending: await art.updated
		assert(art.textures.has_all(art.names))
	for level in range(Save.Checkpoint.WINDMILL, Save.Checkpoint.FIRST_SNOW + 1):
		assert(Save.save_checkpoint(level))
		change_scene_to_node(Title.new())
		await scene_changed
		current_scene._start_game(level)
		await scene_changed
		var story = current_scene.opening_layer.get_child(0).get_child(0)
		await check_book(story, level)
		if level < Save.Checkpoint.FIRST_SNOW:
			var previous = story.art
			story.ending_shown.emit()
			story.next_level.emit()
			await process_frame
			assert(previous.textures.is_empty())
			await check_book(current_scene.opening_layer.get_child(0).get_child(0), level + 1)
			assert(Save.load_checkpoint() == level + 1)
	current_scene.queue_free()
	await create_timer(0.6).timeout
	print("WECHAT FULL PASS")
	quit()

func check_book(story: Control, level: int) -> void:
	while story.busy and story.art.pending: await process_frame
	assert(not story.busy)
	assert(story.art.folder == Platform.WeChat.BOOKS[level - Save.Checkpoint.WINDMILL])
	await process_frame
