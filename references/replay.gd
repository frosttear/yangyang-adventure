extends SceneTree
const Save = preload("res://game/core/chapter_save.gd")
func _initialize():
	call_deferred("run")
func menu_button(title: Control, caption: String) -> Button:
	return title.find_children("*", "Button", true, false).filter(func(b): return b.text == caption)[0]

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
	var title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	var start := menu_button(title,"新的开始")
	var resume := menu_button(title,"继续游戏")
	if not title.portrait_title:
		assert(title.title_buttons.size()==6)
		for i in 3:
			var left: Rect2 = title.title_buttons[2*i].get_rect()
			var right: Rect2 = title.title_buttons[2*i+1].get_rect()
			assert(left.position.y==right.position.y and left.end.x<right.position.x)
			assert(left.size==right.size and left.position.x==resume.position.x)
			assert(right.position.x==start.position.x)
	for escape in [false, true]:
		start.pressed.emit()
		assert(title.cancel_start.has_focus() and not start.visible)
		if escape:
			var event := InputEventAction.new()
			event.action = "ui_cancel"
			event.pressed = true
			root.push_input(event)
		else:
			title.cancel_start.pressed.emit()
		await process_frame
		assert(resume.has_focus() and start.visible)
		assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH) == before)
	title.replay_button.pressed.emit()
	await process_frame
	var entries = title.chapter_scroll.find_children("*","Button",true,false)
	assert(entries.size() == 13)
	var scroll = title.chapter_scroll
	# Ensure a scrollable list even on the square headless viewport.
	scroll.size.y = 320
	await process_frame
	await process_frame
	for edge in [1,-1]:
		scroll.scroll_vertical = 0 if edge==1 else 10000
		await process_frame
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.relative = Vector2(0,120*edge)
		scroll.scroll_started.emit()
		scroll.gui_input.emit(motion)
		assert(is_equal_approx(scroll.content.position.y,32.0*edge))
		scroll.scroll_ended.emit()
		await create_timer(0.45).timeout
		assert(is_zero_approx(scroll.content.position.y))
	scroll.scroll_vertical = 0
	var first = entries[1]
	assert(entries[0].get_child(0).text == "序章")
	assert(first.text == "集市开张" and first.get_child(0).text == "1-1")
	assert(entries[5].get_child(0).text == "2-1" and entries[12].get_child(0).text == "3-4")
	assert(entries.all(func(b): return b.is_visible_in_tree()))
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
	menu_button(current_scene,"继续游戏").pressed.emit()
	await scene_changed
	assert(not current_scene.replaying)
	assert(current_scene.opening_layer.get_child(0).get_child(0).wish == 2)
	journal = current_scene.opening_layer.get_child(0).get_child(0).journal
	journal.toggle()
	assert(journal.header.get_child(1).text == "返回主菜单")
	journal.header.get_child(1).pressed.emit()
	assert(journal.confirm.visible and paused)
	journal.confirm.get_child(-1).pressed.emit()
	assert(journal.header.visible and paused)
	journal.header.get_child(1).pressed.emit()
	journal.confirm.get_child(0).pressed.emit()
	await scene_changed
	assert(not paused and FileAccess.get_file_as_bytes(Save.SAVE_PATH) == before)
	current_scene.queue_free()
	await process_frame
	for existing in [true, false]:
		if not existing:
			DirAccess.remove_absolute(Save.SAVE_PATH)
		title = load("res://game/ui/title_screen.tscn").instantiate()
		root.add_child(title)
		current_scene = title
		menu_button(title,"新的开始").pressed.emit()
		if existing:
			title.find_children("*", "Button", true, false).filter(func(b): return b.text=="确认重新开始")[0].pressed.emit()
		await scene_changed
		assert(current_scene.show_opening and not current_scene.replaying)
		assert(FileAccess.file_exists(Save.SAVE_PATH) == existing)
		if existing:
			assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH) == before)
		current_scene.queue_free()
		await process_frame
	OS.delay_msec(200)
	await process_frame
	print("REPLAY PASS")
	quit()
