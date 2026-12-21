extends SceneTree

const Store := preload("res://game/collection/collection.gd")
const Guide := preload("res://game/ui/welcome.gd")
const Stats := preload("res://game/core/session_stats.gd")
const Screen := preload("res://game/ui/title_screen.tscn")

class Fake extends "res://game/platform/native.gd":
	var cards := []
	func can_share() -> bool: return true
	func share_card(title: String, jpeg := PackedByteArray()) -> bool:
		cards.append([title,jpeg.size()])
		return true

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var host := Fake.new()
	if host.exists(Store.PATH) or host.exists(Guide.PATH) or host.exists(Store.Memories.Save.SAVE_PATH):
		quit(1)
		return
	Store.Platform.current = host
	var title := Screen.instantiate()
	root.add_child(title)
	title._first_trip()
	assert(title.cancel_start and not title.options.visible)
	title.cancel_start.pressed.emit()
	assert(title.options.visible and title.welcome.seen==1)
	title.queue_free()
	await process_frame
	var store := Store.new()
	assert(store.win())
	var g := Guide.new()
	g.load_state(true)
	assert(g.next_tip(store.data)==1)
	g.finish(1)
	store.data.items = [84]
	assert(g.next_tip(store.data)==2)
	g.finish(2)
	store.data.letters = [[0,0,false]]
	assert(g.next_tip(store.data)==3)
	g.finish(3,true)
	g.load_state(false)
	assert(g.seen==Guide.ALL and g.next_tip(store.data)==-1)
	assert(host.write(Guide.PATH,PackedByteArray()))
	g.load_state(true)
	assert(g.seen==Guide.ALL)
	var old := Store.FRESH.duplicate(true)
	old.erase("starter")
	old.items = range(10)
	old.milestones = 1
	assert(host.write(Store.PATH,JSON.stringify(old).to_utf8_buffer()))
	assert(store.sync() and store.sync() and store.data.stars==25 and store.data.gold==0)
	assert(store.record(Store.today(),7,false))
	var arcade := preload("res://game/arcade/arcade.gd").new()
	arcade.direct_daily = true
	root.add_child(arcade)
	assert(arcade._score_shareable() and host.cards.is_empty())
	arcade._share_daily()
	assert(host.cards.size()==1 and "7" in host.cards[0][0])
	arcade.queue_free()
	await process_frame
	var wx := Store.Platform.WeChat.new()
	wx._lifecycle(["memory"],root)
	wx._lifecycle(["script_error"],root)
	assert(Stats.memory_warnings==1 and Stats.runtime_errors==1)
	assert("微信" not in Stats.summary() and "脚本异常 1 次" in wx.traffic_report())
	Stats.failed("W03")
	Stats.loaded("第二关",345)
	assert("W03" in Stats.summary() and "345" in Stats.summary())
	await create_timer(0.6).timeout
	print("LAUNCH PASS")
	quit()
