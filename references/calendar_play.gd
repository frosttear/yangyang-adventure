extends SceneTree

const Arcade := preload("res://game/arcade/arcade.gd")

func _init():
	if FileAccess.file_exists(Arcade.Store.PATH):
		quit(1)
		return
	call_deferred("run")

func run():
	var menu := Arcade.new()
	root.add_child(menu)
	menu._calendar()
	await process_frame
	var page := menu.active_round as Arcade.Calendar
	var stars: int = menu.rewards.data.stars
	for level in [1,2,0]:
		page.level = level
		page._reset()
		page._act(3)
		page._act(3)
		assert(page.hint)
		var answer := page.board.result.duplicate()
		for i in answer:
			var move: Array = answer[i]
			page.shapes[i] = move[3]
			var pos: int = move[2]+move[3][0]
			page._place(i,pos)
			assert(page.fixed.has(i))
			if page.fixed.size()==1:
				page._act(2)
				assert(not page.fixed)
				page._place(i,pos)
				page.layout(true)
				page.layout(false)
				assert(page.fixed.has(i))
		assert(page.won and menu.rewards.reload())
		assert(page.get_node("VictoryEffect").style==Arcade.Victory.Style.PAW)
		assert(menu.rewards.data.stars==stars+5)
		page._act(6)
		assert(not page.has_node("VictoryEffect"))
		await process_frame
		page._select(page.day)
	page._act(7)
	await process_frame
	assert(not menu.active_round)
	menu._daily_menu()
	menu._calendar()
	await process_frame
	menu.active_round.finished.emit()
	assert(menu.daily and not menu.active_round)
	menu.queue_free()
	await process_frame
	print("CALENDAR PLAY PASS")
	quit()
