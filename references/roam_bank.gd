extends SceneTree

const Walk := preload("res://game/levels/market/roam.gd")
const Bank := Walk.Bank
const P := Bank.Place
const Save := Walk.ChapterSave

class SlowHost extends "res://game/platform/native.gd":
	var fail := true
	func texture(host: Node,path: String) -> Texture2D:
		await host.get_tree().process_frame
		if fail: return null
		return await super.texture(host,path)

func _initialize() -> void:
	call_deferred("run")

func settle() -> void:
	for i in 6: await physics_frame

func run() -> void:
	if Save.bytes().size() or Walk.Platform.current.exists(Walk.Store.PATH):
		quit(1)
		return
	var host := SlowHost.new()
	Walk.Platform.current = host
	var locked := Walk.new()
	root.add_child(locked)
	await settle()
	locked._open(Walk.Mode.MAP)
	locked._travel(P.BRIDGE)
	assert(not locked.bank and locked.mode==Walk.Mode.MAP)
	locked.free()
	assert(Save.save_checkpoint(Save.Checkpoint.SNOW,Vector2i(17,2)))
	var before := Save.bytes()
	var a := Walk.new()
	root.add_child(a)
	await settle()
	assert(a.coast_unlocked)
	a._open(Walk.Mode.MAP)
	await a._travel(P.BRIDGE)
	assert(not a.bank and a.mode==Walk.Mode.MAP)
	host.fail = false
	a._travel(P.BRIDGE)
	a._walk()
	await settle()
	assert(not a.bank and a.mode==Walk.Mode.WALK)
	a._open(Walk.Mode.MAP)
	await a._travel(P.BRIDGE)
	for place in [P.BRIDGE,P.DOCK,P.TOWER,P.DOCK,P.BRIDGE]:
		await settle()
		assert(a.bank.place==place and a.cat.is_on_floor())
		assert(absf(a.cat.position.y-Bank.FLOORS[place])<1)
		for who in Bank.FRIENDS[place]:
			a.cat.position.x = Bank.X+Bank.FRIENDS[place][who]
			a._interact()
			assert(a.dialogue_name.text==Bank.NAMES[who])
			var here := a.cat.position
			a._open(Walk.Mode.CAMERA)
			a._together()
			a._zoom(3)
			assert(a.together and a.cat.position.x>here.x)
			a._walk()
			assert(a.cat.position==here)
		var returning := a.chats.has("水獭")
		a.cat.position.x = Bank.X+(134 if returning else 1510)
		assert(not a._passage().is_empty())
		a._interact()
		while a.mode==Walk.Mode.MAP: await process_frame
	await settle()
	assert(not a.bank and a.cat.is_on_floor() and Save.bytes()==before)
	a._open(Walk.Mode.MAP)
	await a._travel(P.STAGE)
	assert(not a.bank and a.mode==Walk.Mode.MAP)
	a.cleared = 8
	for place in range(P.SLOPE,Bank.TITLES.size()):
		await a._travel(place)
		await settle()
		assert(a.bank.place==place and a.cat.is_on_floor())
		for who in Bank.FRIENDS[place]:
			a.cat.position.x = Bank.X+Bank.FRIENDS[place][who]
			a._interact()
			assert(a.dialogue_name.text==Bank.NAMES[who] and a.dialogue_portrait.texture)
			var spot := a.cat.position
			a._open(Walk.Mode.CAMERA)
			a._together()
			assert(a.together and a.cat.position.x>spot.x)
			a._walk()
			assert(a.cat.position==spot)
		if Bank.NEXT.has(place):
			a.cat.position.x = Bank.X+1510
			a._interact()
			while a.mode==Walk.Mode.MAP: await process_frame
			await settle()
			assert(a.bank.place==Bank.NEXT[place])
			a.cat.position.x = Bank.X+134
			a._interact()
			while a.mode==Walk.Mode.MAP: await process_frame
			await settle()
			assert(a.bank.place==place)
		a._open(Walk.Mode.MAP)
	host.fail = true
	await a._travel(P.SEA)
	assert(a.bank.place==P.STAGE and a.mode==Walk.Mode.MAP)
	await a._travel(P.MARKET)
	await settle()
	assert(not a.bank and a.cat.is_on_floor() and Save.bytes()==before)
	a.queue_free()
	await create_timer(0.3).timeout
	print("ROAM BANK PASS")
	quit()
