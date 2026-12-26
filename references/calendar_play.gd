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
		assert(page.fixed.is_empty() and page.hint.is_empty() and page.board.result.is_empty())
		if level==0:
			for vertical in [true,false]:
				page.layout(vertical)
				assert(page.origin.y+page.board.grid.y*page.step+16<page.tray.y if vertical else page.origin.x+page.board.grid.x*page.step+16<page.tray.x)
				assert(page._slot(7).end.y<page.tools.y if vertical else page._slot(7).end.x<page.tools.x)
			var tested := false
			for moves in page.board.options.values():
				for move in moves:
					if move[1]&page.board.target or page.board.solve({move[0]:move}): continue
					page.shapes[move[0]] = move[3]
					page._place(move[0],move[2]+move[3][0])
					assert(page.note.contains("撤销") and page.hint.is_empty())
					page._act(2)
					assert(page.fixed.is_empty())
					tested = true
					break
				if tested: break
			assert(tested)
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
	page._act(6)
	page._browse(Time.get_unix_time_from_datetime_dict({"year":2024,"month":2,"day":29})/86400)
	for year in [1,1900,1969,2000,2024,2100,9999]:
		page._years(year/20*20)
		assert(page.year_page<=year and page.year_page+20>year)
		page._choose_year(year)
		var date := Time.get_date_dict_from_unix_time(page.month*86400)
		assert(date.year==year and date.month==2 and date.day==1)
		assert(page.get_child_count()==(34 if year in [2000,2024] else 33))
	var today := Arcade.Store.today()
	assert(menu.rewards.win(today,true,false,-1))
	assert(menu.rewards.reload() and page._marked(-1) and not page._marked(-366))
	assert(menu.rewards.data.stars==stars+5)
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
