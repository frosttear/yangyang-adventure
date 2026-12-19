extends SceneTree

const Platform := preload("res://game/platform/platform.gd")
const Save := preload("res://game/core/chapter_save.gd")
const Root := preload("res://game/core/adventure_root.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wx := Platform.WeChat.new()
	wx.sdk = preload("res://references/wechat.gd").Storage.new()
	Platform.current = wx
	Platform.windmill_demo = true
	var archive: ZIPReader
	for stage in Save.Wind.values():
		var host := Root.new()
		host.replaying = true
		host.checkpoint = Save.Checkpoint.WINDMILL
		host.replay_detail = Vector2i(stage, 0)
		root.add_child(host)
		var story = host.opening_layer.get_child(0).get_child(0)
		while story.busy: await process_frame
		assert(story.game.stage == (Save.Wind.SEARCH if stage == Save.Wind.DOOR else stage))
		assert(story.art.textures.size() <= 6)
		if archive == null: archive = wx.windmill_zip
		assert(archive != null and wx.windmill_zip == archive)
		await process_frame
		if stage == Save.Wind.INTRO:
			assert(story.art.textures.size() == 2)
			story._advance(Save.Wind.MEET)
			while story.busy: await process_frame
			assert(story.walk != null and story.art.textures.has("river"))
		if story.walk:
			story._show_album(1)
			await process_frame
			story._close_album(0)
		host.queue_free()
		await process_frame
	await create_timer(0.5).timeout
	print("WECHAT RESUME PASS")
	quit()
