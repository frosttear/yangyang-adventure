extends SceneTree

const Album := preload("res://game/collection/album.gd")
const Store := Album.Store
const Friends := Store.Friends
const Transfer := preload("res://game/core/save_transfer.gd")
const Piece := preload("res://game/collection/accessory.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wx := Store.Platform.WeChat.new()
	wx.sdk = preload("res://references/wechat.gd").Storage.new()
	Store.Platform.current = wx
	var store := Store.new()
	assert(not Friends.met(1,0,0) and Friends.met(1,0,Friends.CP.MARKET_OPENED))
	assert(not Friends.met(14,6,0) and Friends.met(14,7,0))
	var old := Store.FRESH.duplicate(true)
	old.erase("letters")
	old.ends = 8
	old.scores = [[10,2,-1],[9,-1,3]]
	assert(wx.write(Store.PATH,JSON.stringify(old).to_utf8_buffer()))
	assert(store.reload() and store.data.letters.size()==10)
	assert(store.read_letter(6,10) and store.reload() and store.data.letters.has([6,0,true]))
	assert(store.record(10,1,false) and store.data.letters.size()==10)
	assert(store.record(11,4,true) and store.data.letters[0]==[8,11,false])
	assert(store.read_letter(8,11) and store.record(11,1,false))
	assert(store.data.letters[0]==[8,11,true])
	wx.sdk.full = true
	assert(not store.read_letter(7,11) and store.data.letters.has([7,0,false]))
	wx.sdk.full = false
	for day in range(12,45): assert(store.record(day,8,false))
	assert(store.data.letters.size()==36 and store.data.scores.size()==30)
	assert(store.earn("credits"))
	store.data.items = Store.Badges.FRIENDS.duplicate()
	assert(store._commit(store.data))
	assert(store.record(365,2,true))
	for i in range(1,15):
		Store.Visits.bond(store.data,i,365,4)
	assert(store._commit(store.data))
	assert(store.data.letters.size()==Friends.CARDS.size())
	var record := Transfer.current()
	assert(Transfer.parse(Transfer.code(record))==record)
	record.album.letters.append(record.album.letters[0])
	assert(Transfer.parse(Transfer.code(record)).is_empty())
	var ui := Album.new()
	root.add_child(ui)
	ui._navigate(6)
	for i in Friends.PEOPLE.size():
		ui._choose_partner(i)
		await process_frame
		check_layout(ui)
	ui._navigate(7)
	assert(ui.store.unread())
	for i in Friends.CARDS.size():
		ui._turn_page(i/4)
		ui._read(i)
		await process_frame
		check_layout(ui)
	assert(store.sync() and not store.unread())
	for animation in Piece.POSES:
		for i in Piece.POSES[animation].size():
			var hat := Piece.offset_for(99,animation,i)
			var collar := Piece.offset_for(84,animation,i)
			assert(hat.y+32<collar.y and hat.x>collar.x)
	ui.queue_free()
	await create_timer(0.3).timeout
	print("COMPANIONS PASS")
	quit()

func check_layout(ui: Album) -> void:
	for panel in [ui.left,ui.right]:
		for child in panel.get_children():
			if child is Control: assert(Rect2(Vector2.ZERO,panel.size).encloses(child.get_rect()))
			if child is Label and child.autowrap_mode!=TextServer.AUTOWRAP_OFF:
				assert(child.get_line_count()<=3)
