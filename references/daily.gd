extends SceneTree

const T := preload("res://game/core/save_transfer.gd")
const Store := T.Store
const G := preload("res://game/arcade/arcade_puzzles.gd")
const K := G.Kind

class Arcade extends "res://game/arcade/arcade.gd":
	var date := 4
	func _today() -> int:
		return date

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if T.Platform.current.exists(Store.PATH) or T.Platform.current.exists(T.Save.SAVE_PATH):
		quit(1)
		return
	var menu = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	assert(menu.manage and menu.title_buttons.back().text=="伙伴委托")
	menu.title_buttons.back().pressed.emit()
	assert(current_scene == menu and root.has_node("MarketLoading"))
	assert("伙伴委托" in root.get_node("MarketLoading").label.text)
	menu._show_arcade(false)
	await process_frame
	assert(current_scene == menu)
	await scene_changed
	assert(current_scene.direct_daily and current_scene.daily and not current_scene.playing)
	current_scene._leave_daily()
	await scene_changed
	assert(current_scene.title_buttons.back().text=="伙伴委托")
	await create_timer(0.3).timeout
	assert(not root.has_node("MarketLoading"))
	current_scene.album_entry.pressed.emit()
	assert("旅行手账" in root.get_node("MarketLoading").label.text)
	await scene_changed
	assert(current_scene.get_script().resource_path.ends_with("album.gd"))
	current_scene.free()
	var a := Arcade.new()
	root.add_child(a)
	for i in 7:
		a.date = 4+i
		a._daily_menu()
		assert(a.daily.weekday==i)
		var cache := a._assets()
		while cache and cache.pending: await process_frame
		a._new_round()
		assert(a.playing or a.active_round)
		if a.kind in [K.BOX,K.ICE,K.SIGN,K.PHOTO,K.HANOI]:
			var original := [a.initial.duplicate(),a.game.destination.duplicate(),a.mill.goals.duplicate()]
			seed(45678)
			a._new_round()
			assert(original==[a.initial,a.game.destination,a.mill.goals])
		match a.kind:
			K.BOX:
				var r := a.daily.rng()
				var board: Array = G.CRATES[1][r.randi_range(0,G.CRATES[1].size()-1)]
				var flip := r.randi_range(0,3)
				for key in board[2]:
					var d: int = G.STEPS["LUDR".find(key)]
					if (abs(d)==1 and flip&1) or (abs(d)==8 and flip&2): d = -d
					a._push(G.STEPS.find(d))
				assert(a.pushes==board[1])
			K.PHOTO:
				for j in 20:
					if a.mill.state[j]!=j:
						a._tile_press(a.mill.state.find(j))
						a._tile_press(j)
			K.ICE:
				var path := a.game.route()
				assert(path.size()==6)
				a._tools(2)
				for move in path:
					a.game.selected = move/4
					a._act(move%4)
			K.MIRROR:
				var tide = a.active_round
				while tide.progress<tide.order.length():
					var swap: Vector2i = tide._hint_move(tide.board,tide.progress,tide.tide)
					assert(swap.x>=0)
					tide._tap(swap.x)
					await tide._tap(swap.y)
			K.RAIN:
				for j in 3:
					if (a.rig.setting^4)&(1<<j): a.rig._flip(j)
				a.rig._start(true)
				for j in 3: a.rig._process(1.2)
			K.SIGN:
				for j in 5:
					if a.game.state[j]!=j+1:
						a._act(a.game.state.find(j+1))
						a._act(j)
				assert(a._won() and a.rewards.data.scores.size()==6)
				a._again(0)
				assert(a.kind==K.HANOI)
		if a.kind==K.HANOI: tower(a,a.game.state.size()-1,2)
		assert(a.daily.scored and a.rewards.data.scores.size()==i+1)
		if i==0: assert("box" in a.rewards.data.badges)
		if i==4: assert("tower" in a.rewards.data.badges)
		assert(a.rewards.data.scores[0][2 if i==2 else 1]>0)
		if a.active_round: a._close_round()
		else: a._gallery()
		a._leave_daily()
		await process_frame
	a._daily_menu()
	a.date += 1
	a._check_date()
	assert(a.daily.day==a.date and a.kind==K.BOX)
	a._new_round()
	a.date += 1
	a._award()
	assert(a.rewards.data.scores.size()==7 and a.daily_note.contains("跨日"))
	a._gallery()
	var store := a.rewards
	assert(store.data.blue==8 and store.data.gold==1)
	assert(store.record(10,1,true) and not store.record(10,2,true))
	assert(store.data.blue==8 and store.data.scores[0][1]>1)
	assert(not T.Save.bytes())
	a.queue_free()
	await process_frame
	var album := T.current()
	assert(album.raw.is_empty() and T.parse(T.code(album))==album)
	var old := {"raw":PackedByteArray([1,T.Save.Checkpoint.PROLOGUE]),"ends":0,"wish":-1}
	assert(T.replace(old))
	var complete := T.current()
	assert(complete.album.scores.size()==7)
	assert(T.parse(T.export_json(complete))==complete)
	assert(store.open(1) and store.data.blue==7)
	assert(T.replace(T.parse(T.code(complete))) and store.reload() and store.data.blue==8)
	assert(T.parse(T.history()[0].code).album.blue==7)
	assert(T.replace(album) and T.Save.bytes()==old.raw)
	var previous := Store.FRESH.duplicate(true)
	for key in ["new","scores","milestones"]: previous.erase(key)
	previous.items = range(10)
	assert(T.Platform.current.write(Store.PATH,JSON.stringify(previous).to_utf8_buffer()))
	assert(store.sync() and store.sync() and store.data.gold==1)
	assert(store.open(1))
	if store.data.new:
		var item: int = store.data.new[0]
		assert(store.seen(item) and not store.seen(item))
	for day in range(100,140): assert(store.record(day,18,false))
	assert(store.data.scores.size()==30 and T.parse(T.export_json(T.current()))==T.current())
	await create_timer(0.4).timeout
	print("DAILY PASS")
	quit()

func tower(a: Arcade,disk: int,target: int) -> void:
	if disk<0: return
	var source: int = a.game.state[disk]
	if source!=target:
		tower(a,disk-1,3-source-target)
		a._move_disk(source)
		a._move_disk(target)
	tower(a,disk-1,target)
