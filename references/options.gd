extends SceneTree

const Options := preload("res://game/ui/options.gd")
const Prefs := Options.Prefs
const Save := preload("res://game/core/chapter_save.gd")
const Memories := preload("res://game/core/memories.gd")
const Platform := Prefs.Platform

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var host := Platform.current
	if host.exists(Save.SAVE_PATH) or host.exists(Prefs.PATH) or host.exists(Memories.PATH):
		quit(1)
		return
	assert(Save.save_checkpoint(Save.Checkpoint.MARKET_LIT))
	assert(host.write(Save.SAVE_PATH,PackedByteArray([1])))
	assert(Save.load_checkpoint()==Save.Checkpoint.MARKET_LIT)
	assert(host.read(Save.SAVE_PATH)==PackedByteArray([1,5]))
	Memories.remember(6)
	assert(host.write(Memories.PATH,PackedByteArray([255])))
	assert(Memories.remember(0)==6)
	var title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	title.options.pressed.emit()
	await scene_changed
	var ui := current_scene as Options
	assert(ui)
	ui._adjust(0,-10)
	ui._adjust(1,-4)
	ui._adjust(4,1)
	Prefs.load_options()
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")))
	assert(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")))
	assert(Prefs.values[1]==6 and Prefs.duration(4)>6)
	for dims in [Vector2i(1280,590),Vector2i(844,390),Vector2i(390,844),Vector2i(720,820)]:
		root.size = dims
		await process_frame
		await process_frame
		for i in [-1,0,1,2]:
			ui._show(i)
			await process_frame
			var area := Rect2(Vector2.ZERO,ui.panel.size)
			var boxes := []
			for child in ui.panel.get_children():
				assert(area.encloses(child.get_rect()))
				for box in boxes: assert(not box.intersects(child.get_rect()))
				boxes.append(child.get_rect())
			if OS.get_environment("YY_OPTIONS_SHOTS") and i==-1:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("/tmp/options-%d.png"%dims.x)
	ui._save(Prefs.DEFAULT)
	assert(Prefs.values==Prefs.DEFAULT)
	ui._back()
	ui._back()
	await scene_changed
	assert(current_scene.options.visible)
	print("OPTIONS PASS")
	quit()
