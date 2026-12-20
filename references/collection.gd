extends SceneTree

const Album := preload("res://game/collection/album.gd")
const Store := Album.Store
const C := Store.Catalog
const Platform := Store.Platform
const Save := Store.Memories.Save

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(C.NAMES.size()==C.COUNT)
	for page in C.PAGES.size():
		for id in C.page_ids(page): assert(C.page_of(id)==page)
	var wx := Platform.WeChat.new()
	wx.sdk = preload("res://references/wechat.gd").Storage.new()
	var native := Platform.current
	Platform.current = wx
	var store := Store.new()
	assert(store.sync() and store.stock(1)==1)
	assert(store.open(0,4) and not store.open(0,4))
	assert(store.win(4) and not store.win(4) and store.win(5) and store.win(6))
	assert(store.data.gold==1 and store.win(11) and store.data.days==1)
	assert(store.open(1) and store.data.latest.size()==3)
	assert(store.data.latest.any(func(row): return C.rank(row[0])>=1))
	assert(store.open(2) and store.data.latest.size()==5)
	assert(store.data.latest.any(func(row): return C.rank(row[0])>=2))
	assert(not store.open(2))
	assert(Save.save_checkpoint(Save.Checkpoint.LETTER_DELIVERED))
	var before := Save.bytes()
	Store.Memories.remember(8)
	assert(store.sync() and store.sync() and store.data.gold==8)
	wx.sdk.full = true
	assert(not store.open(2) and store.data.gold==8)
	wx.sdk.full = false
	for i in 3:
		var d := Store.FRESH.duplicate(true)
		d.pity[i] = Store.PITY[i]-1
		assert(store._draw(d,0)>=i+2 and d.pity[i]==0)
	var all := Store.FRESH.duplicate(true)
	all.items = range(C.COUNT)
	for i in 100:
		all.latest = []
		var old: int = all.stars
		var rank := store._draw(all,0)
		assert(all.stars-old==Store.DUST[rank])
	all.items.erase(99)
	all.stars = 300
	all.latest = []
	all.gold = 1
	assert(store._commit(all))
	assert(not store.equip(99) and store.exchange(99) and not store.exchange(99))
	assert(store.data.stars==0 and store.equip(99) and not store.equip(100))
	assert(store.reload() and store.data.wear==99 and Save.bytes()==before)
	var cat := preload("res://game/actors/cat.gd").new()
	root.add_child(cat)
	assert(cat.accessory.item==99)
	cat.queue_free()
	if not OS.get_environment("YY_TEST_WX_ART"):
		Platform.current = native
		if native.exists(Store.PATH):
			push_error("Use a fresh XDG_DATA_HOME")
			quit(1)
			return
		assert(store._commit(store.data))
	var ui := Album.new()
	root.add_child(ui)
	await process_frame
	ui._pick(2)
	ui._open()
	ui._open()
	await create_timer(1.1).timeout
	assert(ui.results and ui.store.data.latest.size()==5)
	for page in C.PAGES.size():
		ui._select(C.page_ids(page)[0])
		while ui.pending: await process_frame
		for panel in [ui.left,ui.right]:
			for child in panel.get_children():
				if child is Label: assert(Rect2(Vector2.ZERO,panel.size).encloses(child.get_rect()))
		await process_frame
		for node in ui.sheet.find_children("*","TextureRect",true,false):
			assert(node.texture!=null)
	ui._zoom()
	ui._zoom()
	ui._navigate(4)
	ui.queue_free()
	await process_frame
	Platform.current = wx
	assert(wx.write(Store.PATH,"{}".to_utf8_buffer()))
	assert(not store.open(1) and wx.read(Store.PATH).get_string_from_utf8()=="{}")
	print("Collection checks passed")
	quit()
