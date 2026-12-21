extends SceneTree

const Album := preload("res://game/collection/album.gd")
const Store := Album.Store
const Badges := Store.Badges
const T := preload("res://game/core/save_transfer.gd")
const Credits := preload("res://game/ui/closing_album.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wx := T.Platform.WeChat.new()
	wx.sdk = preload("res://references/wechat.gd").Storage.new()
	T.Platform.current = wx
	var store := Store.new()
	assert(store.sync() and store.available()==0)
	assert(not store.claim(0) and not store.claim(20))
	var old := Store.FRESH.duplicate(true)
	old.erase("badges")
	old.erase("starter")
	old.erase("claimed")
	old.items = range(106)
	old.ends = 8
	old.milestones = 5
	assert(wx.write(Store.PATH,JSON.stringify(old).to_utf8_buffer()))
	assert(store.reload() and store.pending(8,0))
	T.Memories.remember(8)
	assert(store.sync() and store.available()==13)
	assert(store.data.gold==0 and store.data.stars==Store.COST[1])
	T.Save.trial = {"raw":PackedByteArray([1,1]),"ends":0,"wish":-1}
	assert(not store.earn("box") and not store.claim(0))
	T.Save.trial = {}
	assert(store.earn("box") and not store.earn("box"))
	assert(store.earn("tower"))
	var host := Control.new()
	var frame := Control.new()
	frame.size = Vector2(1280,548)
	root.add_child(frame)
	frame.add_child(host)
	Credits.show_album(host,Credits.STAR,"返回",func(): pass)
	var credits := frame.get_node("ClosingAlbum") as Credits
	credits.skip.pressed.emit()
	assert(store.reload() and "credits" not in store.data.badges)
	credits._step(1)
	for i in 3: credits._step(1)
	assert(store.reload() and "credits" in store.data.badges)
	credits.queue_free()
	frame.queue_free()
	for i in 7: assert(store.record(4+i,5,i!=6))
	assert(store.available()==20)
	for i in 32: assert(store.record(12+i,2,true))
	assert(store.available()==20)
	wx.sdk.full = true
	assert(not store.claim(0) and store.data.stars==Store.COST[1])
	wx.sdk.full = false
	var ui := Album.new()
	root.add_child(ui)
	ui._navigate(5)
	for i in Badges.ROWS.size():
		ui._choose_badge(i)
		await process_frame
		for panel in [ui.left,ui.right]:
			for child in panel.get_children():
				if child is Control: assert(Rect2(Vector2.ZERO,panel.size).encloses(child.get_rect()))
		var before: int = ui.store.data.stars
		ui._claim_badge()
		assert(not store.claim(i) and store.data.stars==before+Badges.ROWS[i][3])
	assert(store.available()==0 and store.sync() and store.available()==0)
	var backup := T.current()
	assert(T.parse(T.export_json(backup))==backup)
	backup.album.claimed.append("box")
	assert(T.parse(T.code(backup)).is_empty())
	ui.queue_free()
	await create_timer(0.4).timeout
	print("ACHIEVEMENTS PASS")
	quit()
