extends RefCounted

const DETAILS := [
	["并肩过桥","错开脚步","交替配合"],
	["整罐分配","来回调配","巧留余油"],
	["最少 2 至 3 趟","最少 4 至 5 趟","最少 6 至 7 趟"],
	["调整一块","调整两块","调整三块"],
	["找 2 处","找 3 处","找 4 处"],
	["直接位置","出场先后","间隔推理"],
	["找 3 处","找 5 处","找 6 处"],
	[],[],[],
	["最少 1 步","最少 2 步","最少 3 步"],
	["补 2 枚脚印","补 4 枚脚印","补 6 枚脚印"],
	["最少 2 步","最少 4 步","最少 6 步"]
]

# Run the original puzzle controls without a campaign root or save listeners.
class RiverRound extends "res://game/levels/windmill/windmill.gd":
	signal finished
	signal round_won

	# Verified by constrained reachability in references/arcade.gd.
	# Bridge: synchronized / forward with offsets / retreat and stall both cats.
	const BRIDGES := [
		[
			[["....#.#.#..", "..#.#....#."], [7, 7]],
			[["...#.#..#..", "...#.#..#.."], [10, 10]],
			[["...#.#...#.", "...#.#.#..."], [10, 10]],
			[["..#..#..#..", "..#..#..#.."], [9, 9]],
			[["..#.#.#....", "..#.#....#."], [10, 10]],
			[["..#...#.#..", "..#.#.#...."], [7, 7]]
		],
		[
			[["....#.#.#..", "..#.#.#...."], [10, 9]],
			[["...#.#..#..", "..#..#...#."], [9, 10]],
			[["...#.#...#.", "..#.#...#.."], [7, 9]],
			[["..#..#..#..", "....#.#..#."], [9, 10]],
			[["..#.#.#....", "...#...#.#."], [5, 10]],
			[["..#...#.#..", "....#.#..#."], [9, 7]]
		],
		[
			[["....#.#.#..", "..#.#.#...."], [9, 3]],
			[["...#.#..#..", "...#..#..#."], [4, 7]],
			[["...#.#...#.", "...#..#..#."], [10, 2]],
			[["..#..#..#..", "....#.#..#."], [4, 10]],
			[["..#.#.#....", "..#.#....#."], [9, 3]],
			[["..#...#.#..", "..#.#...#.."], [3, 7]]
		]
	]
	# Oil: whole measures / return oil / keep a partial small measure.
	const JUGS := [
		[[6,4,1],[8,5,2],[8,6,2],[10,6,1],[12,7,3],[12,9,2]],
		[[6,5,2],[8,7,3],[10,7,2],[10,8,3],[10,9,2],[10,9,4]],
		[[8,5,3],[10,7,3],[10,7,4],[12,7,5],[12,8,5],[12,9,4]]
	]
	var rank := 0

	func generate(stage_id: int) -> Array:
		match stage_id:
			S.BRIDGE:
				var board: Array = BRIDGES[rank].pick_random()
				game.lanes = board[0]
				game.bridge_goal = board[1]
			S.FERRY: game.initial_state = _ferry_bank().pick_random()
			S.OIL:
				game.capacity = JUGS[rank].pick_random()
				game.initial_state = [game.capacity[0],0,0]
			S.SHADOW:
				game.shadow_goal = [0,-randi_range(1,2),randi_range(1,2),randi()%2,0,randi()%2]
				game.initial_state = game.shadow_goal.duplicate()
				var pieces := range(3)
				pieces.shuffle()
				for i in pieces.slice(0,rank+1):
					game.initial_state[i] = clampi(game.shadow_goal[i]+[-2,-1,1,2].pick_random(),-2,2)
					if i==1 and game.initial_state[i]==game.shadow_goal[i]: game.initial_state[i] = 0
					if i!=1 and (rank==2 or game.initial_state[i]==game.shadow_goal[i] or randi()%2):
						game.initial_state[i+3] ^= 1
		return [game.lanes,game.bridge_goal,game.initial_state,game.capacity,game.shadow_goal]

	# Ferry crossings are reversible.
	func _ferry_bank() -> Array:
		var sim := Puzzle.new()
		sim.start(S.FERRY)
		var queue := [[1,1,1,1]]
		var depth := {queue[0]:0}
		var choices := []
		var index := 0
		while index<queue.size():
			var pos: Array = queue[index]
			index += 1
			for action in 4:
				sim.state = pos
				sim.cross(action)
				if depth.has(sim.state): continue
				var steps: int = depth[pos]+1
				depth[sim.state] = steps
				queue.append(sim.state)
				if steps>=2 and mini(2,steps/2-1)==rank: choices.append(sim.state)
		return choices

	func _instructions(s: int) -> String:
		if s==S.FERRY: return "把麻雀、谷袋、铜猫都送到右岸。每趟最多带一样。羊羊不在时，麻雀不能和谷袋或铜猫留在一起。"
		if s==S.OIL: return "大罐和中罐各留 %d 份，小罐倒空。先点倒出的罐，再点接油的罐，每次倒满或倒空。" % (game.capacity[0]/2)
		return super._instructions(s)

	func _tools(index: int) -> void:
		if index!=2:
			super._tools(index)
			return
		comment = {S.BRIDGE:["看两排都有木板的地方，能一起落脚吗？","一只猫遇到缺口停下时，另一只还能走。","往回走时，也能让其中一只停下。试着换一只猫先走。"][rank],
			S.OIL:["半罐灯油能装满几次小罐？","把小罐里的油倒回大罐，能给下一次留出多少地方？","如果小罐里只留一部分油，下一次能接多少？"][rank],
			S.FERRY:"回程也能把乘客带回来。",S.SHADOW:"先看高度选轨道，再对准底边。"}[game.stage]
		_refresh()

	func _prefetch(_stage: int) -> void:
		pass

	func _next(_title_text: String, _target: int) -> void:
		round_won.emit()
		_button("完成 · 回乐园",Rect2(868,456,364,58),finished.emit,true)

	func _refresh() -> void:
		super._refresh()
		journal.hide()
		_button("回乐园",Rect2(1108,22,142,48),finished.emit)


class TheatreRound extends "res://game/levels/workshop/workshop.gd":
	signal finished
	signal round_won

	var rank := 0

	func generate(stage_id: int) -> Array:
		changes = 0
		if stage_id==S.CAST:
			cast_target = range(4)
			cast_target.shuffle()
			while cast_target==W.cast_order(7): cast_target.shuffle()
		else:
			var marks := range(5 if stage_id==S.FLASH else 7)
			marks.shuffle()
			var count: int = rank+2 if stage_id==S.FLASH else [3,5,6][rank]
			for i in marks.slice(0,count): changes |= 1<<i
		return [cast_target,changes]

	func _clues() -> String:
		var a := []
		for id in cast_target: a.append(W.ORDER[id])
		match rank:
			0: return "%s第一个，%s第二个。\n%s最后一个。" % [a[0],a[1],a[3]]
			1: return "%s在%s前面。\n%s紧跟着%s。\n%s比%s晚出场。" % [a[0],a[1],a[2],a[1],a[3],a[2]]
			_: return "%s和%s中间隔一位。\n%s和%s中间也隔一位。\n%s紧跟着%s。\n%s比%s早出场。" % [a[0],a[2],a[1],a[3],a[2],a[1],a[0],a[3]]

	func _input(_event: InputEvent) -> void:
		pass

	func _refresh() -> void:
		super._refresh()
		journal.hide()
		_button("回乐园",Rect2(1108,22,142,48),finished.emit)

		if (stage==S.CAST and feedback=="试演成功！") or (stage in [S.FLASH,S.COMPARE] and bits==changes):
			round_won.emit()

	func _go(_i: int) -> void:
		finished.emit()


class WaterRound extends "res://game/core/water_story.gd":
	signal finished
	signal round_won

	# [mirror cells, wheel cells, unique solved orientation mask]
	const CHANNELS := [
		[[4,5,7,10,12,13,14,15],[8,9,11],85],
		[[0,1,2,3,7,8,13,14],[9,10,11],106],
		[[0,1,4,6,7,11,13,14],[5,9,10],114],
		[[0,2,5,6,7,8,13,15],[10,11,14],126],
		[[0,3,4,5,7,11,13,15],[6,9,14],66],
		[[0,3,6,9,10,11,12,13],[5,7,8],102],
		[[0,2,4,8,10,11,12,15],[9,13,14],66],
		[[0,2,6,8,10,11,14,15],[1,5,9],90]
	]
	var rank := 0

	func generate(kind: int) -> Array:
		match kind:
			Lock.SPRINGS:
				var target := range(1,5)
				target.shuffle()
				if target[0]>target[3]: target.reverse()
				# The sums 3,5,7 allow two arrangements even with the end clue.
				if target[0]+target[1]==3 and target[1]+target[2]==5: target = [1,3,2,4]
				layout.sums = []
				for i in 3: layout.sums.append(target[i]+target[i+1])
				var options := []
				for n in 24:
					var slots := springs(n)
					var moves := 0
					for i in 4:
						if slots[i]==target[i]: continue
						var j := slots.find(target[i])
						slots[j] = slots[i]
						slots[i] = target[i]
						moves += 1
					if moves==rank+1: options.append(n)
				initial_value = options.pick_random()
			Lock.PRINTS:
				# Monotone paths have one cell per diagonal and no branches.
				var steps := [1,1,1,1,5,5,5,5]
				steps.shuffle()
				var trail := [0]
				layout.rows = [1,0,0,0,0]
				layout.cols = [1,0,0,0,0]
				for step in steps:
					var cell: int = trail.back()+step
					trail.append(cell)
					layout.rows[cell/5] += 1
					layout.cols[cell%5] += 1
				var blanks := range(25).filter(func(i): return i not in trail)
				blanks.shuffle()
				var hidden := trail.slice(1,8)
				hidden.shuffle()
				var count := 2+2*rank
				layout.sand = hidden.slice(0,count)+blanks.slice(0,count)
				layout.sand.sort()
				layout.prints = trail.filter(func(i): return i not in layout.sand)
			Lock.CHANNEL:
				var channel: Array = CHANNELS.pick_random()
				layout.vanes = channel[0]
				layout.wheels = channel[1]
				var handles := range(8)
				handles.shuffle()
				initial_value = channel[2]
				for i in handles.slice(0,2+2*rank): initial_value ^= 1<<i

		return [layout,initial_value]

	func _resume(detail: Vector2i) -> void:
		_open_lock(detail.x,initial_value,func(_data): pass,_complete)
		_button("回乐园",Rect2(1108,32,142,52),finished.emit)

	func _complete() -> void:
		round_won.emit()
		finished.emit()

	func _draw() -> void:
		if mechanism >= 0: _draw_lock(preload("res://assets/ui/title.webp"))
