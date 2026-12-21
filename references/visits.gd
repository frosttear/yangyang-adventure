extends SceneTree

const Store := preload("res://game/collection/collection.gd")
const V := Store.Visits
const Save := Store.Memories.Save
const Transfer := preload("res://game/core/save_transfer.gd")
const Album := preload("res://game/collection/album.gd")
const Arcade := preload("res://game/arcade/arcade.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var host := Store.Platform.current
	if host.exists(Store.PATH) or host.exists(Save.SAVE_PATH):
		quit(1)
		return
	var store := Store.new()
	var old := Store.FRESH.duplicate(true)
	old.erase("visits")
	assert(Store._valid(old) and old.visits==V.FRESH)
	old.visits.points[0] = 900
	assert(not Store._valid(old))
	var day := int(Time.get_unix_time_from_datetime_string("2026-12-21T00:00:00")/86400)
	assert(V.winter(day-1)==-1 and V.winter(day)==2026 and V.winter(day+11)==2026 and V.winter(day+12)==-1)
	assert(store.record(day,9,false) and 115 in store.data.items)
	assert(store.read_letter(46,day))
	assert(store.open(0,day))
	assert(store.claim_week(day) and not store.claim_week(day))
	assert(store.data.stars>=30)
	assert(store.record(day,6,false) and store.data.visits.points[5]==1)
	assert(not store.exchange(114))
	store.data.ends = 8
	assert(store._commit(store.data))
	day += 7
	var id: int = store.board(day).host
	assert(id>0 and not store.claim_week(day))
	assert(store.visit("talk",id,day) and not store.visit("talk",id,day))
	assert(store.visit("pose",id,day) and not store.visit("pose",id,day))
	assert(store.win(day) and store.record(day,4,true))
	assert(store.data.visits.tasks==15)
	assert(store.claim_week(day) and not store.claim_week(day))
	assert(store.data.letters.any(func(row): return row[0]==id+31))
	for i in range(1,6): assert(store.visit("talk",id,day+i))
	assert(114 in store.data.items and store.data.visits.points[id-1]==8)
	assert(not store.visit("talk",id,day-1))
	assert(store.board(day+7).tasks==0)
	assert(not store.claim_set(2))
	for part in V.SETS[2].slice(1): V.gift(store.data,part)
	assert(store._commit(store.data))
	var gold: int = store.data.gold
	assert(store.claim_set(2) and store.data.gold==gold+1 and not store.claim_set(2))
	assert(store.bonus(Store.today()) and not store.bonus(Store.today()))
	assert(not store.bonus(Store.today()-1))
	var record := Transfer.current()
	assert(Transfer.parse(Transfer.export_json(record))==record)
	var album := Album.new()
	root.add_child(album)
	album._navigate(2)
	album._show_set(2)
	album._wear_set()
	assert(album.store.data.outfit==V.SETS[2].slice(1))
	album._navigate(6)
	album._choose_partner(id)
	album._toggle_bond()
	album.free()
	var scene := Arcade.new()
	scene.direct_daily = true
	root.add_child(scene)
	await process_frame
	assert(scene.daily and not scene.history_view)
	scene._history_toggle()
	assert(scene.history_view)
	scene._history_toggle()
	scene.queue_free()
	await create_timer(0.6).timeout
	print("VISITS PASS")
	quit()
