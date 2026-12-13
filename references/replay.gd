extends SceneTree
const Save = preload("res://chapter_save.gd")
func _initialize():
	call_deferred("run")
func run():
	if FileAccess.file_exists(Save.SAVE_PATH):
		push_error("测试需要独立的空存档目录。")
		quit(1)
		return
	assert(Save.replay_chapters().is_empty())
	Save.save_checkpoint(Save.Checkpoint.PROLOGUE)
	assert(Save.replay_chapters().size() == 2)
	Save.save_checkpoint(Save.Checkpoint.WINDMILL, Vector2i(21, 0))
	assert(Save.replay_chapters().size() == 7)
	Save.save_checkpoint(Save.Checkpoint.SNOW, Vector2i(17, 2))
	assert(Save.replay_chapters().size() == 13)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	var title = load("res://title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	title.find_children("*", "Button", true, false)[2].pressed.emit()
	var buttons = title.find_children("*", "Button", true, false)
	var snow = buttons.filter(func(b): return b.text.begins_with("第九章"))[0]
	var first = buttons.filter(func(b): return b.text.begins_with("第一章"))[0]
	assert(snow.visible and not first.visible)
	buttons.filter(func(b): return b.text.begins_with("第一关"))[0].button_pressed = true
	assert(not snow.visible and first.visible)
	first.pressed.emit()
	await scene_changed
	var town = current_scene
	assert(town.replaying and town.checkpoint == Save.Checkpoint.PROLOGUE)
	town.save_checkpoint(Save.Checkpoint.MARKET_OPENED)
	town._start_windmill()
	town._start_snow()
	town.save_checkpoint(Save.Checkpoint.SNOW, Vector2i(17, 0))
	assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH) == before)
	var story = town.opening_layer.get_child(0).get_child(0)
	await process_frame
	await process_frame
	story._enter(story.S.PRESS)
	var journal = story.journal
	journal.toggle()
	assert(paused and not story.can_process() and journal.can_process())
	assert(journal.active_list.get_child_count()==1)
	journal.header.get_child(1).pressed.emit()
	assert(journal.confirm.visible and not journal.header.visible)
	journal.confirm.get_child(-1).pressed.emit()
	assert(journal.header.visible and paused)
	journal.header.get_child(1).pressed.emit()
	journal.confirm.get_child(0).pressed.emit()
	assert(not paused and FileAccess.get_file_as_bytes(Save.SAVE_PATH) == before)
	await scene_changed
	current_scene.find_children("*", "Button", true, false)[1].pressed.emit()
	await scene_changed
	assert(not current_scene.replaying)
	assert(current_scene.opening_layer.get_child(0).get_child(0).wish == 2)
	current_scene.queue_free()
	await process_frame
	OS.delay_msec(200)
	await process_frame
	print("REPLAY PASS")
	quit()
