extends SceneTree
func _init():
	for level in 3:
		var hard := level==2
		var board = preload("res://game/arcade/calendar_board.gd").new(level)
		var fails := 0
		var worst := 0
		for i in (366*7 if hard else 366):
			var d = Time.get_date_dict_from_unix_time(1704067200+(i%366)*86400)
			if hard: d.weekday = i/366
			board.date(d)
			if level==0:
				assert(board.count==8 and board.cells.size()==31)
				assert(board.target==1<<board.dates[d.day-1])
				assert(board.cells[board.dates[d.day-1]]==str(d.day))
			var start = Time.get_ticks_msec()
			if not board.solve({}):
				fails += 1
				if fails<5: print(d)
			else:
				assert(board.result.size()==board.count)
				var used: int = board.target
				for move in board.result.values():
					assert(not (used & move[1]))
					used |= move[1]
				for pos in board.cells: assert(used & (1<<pos))
			worst = maxi(worst,Time.get_ticks_msec()-start)
		print(level," failures ",fails," worst ",worst)
		if fails: quit(1);return
	print("CALENDAR PASS")
	quit()
