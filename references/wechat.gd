extends SceneTree

const Platform := preload("res://game/platform/platform.gd")
const Save := preload("res://game/core/chapter_save.gd")

class Storage:
	var records := {}
	var full := false
	func storageGet(key, fallback): return records.get(key, fallback)
	func storageSet(key, value):
		if not full: records[key] = value
	func storageRemove(key): records.erase(key)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var wx := Platform.WeChat.new()
	wx.sdk = Storage.new()
	Platform.current = wx
	Platform.market_only = true
	assert(wx.write(Save.SAVE_PATH, PackedByteArray([1,5])))
	assert(Save.load_checkpoint() == Save.Checkpoint.MARKET_LIT)
	assert(Save.validate(PackedByteArray([1,6,0,0])) == Save.Checkpoint.NONE)
	wx.sdk.full = true
	assert(not wx.write(Save.SAVE_PATH, PackedByteArray([1,1])))
	assert(Save.load_checkpoint() == Save.Checkpoint.MARKET_LIT)
	wx.sdk.full = false
	preload("res://game/core/memories.gd").remember(1)
	var title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	assert(title.title_buttons.size() == 4 and not title.title_buttons[3].disabled)
	title.title_buttons[3].pressed.emit()
	await process_frame
	assert(title.find_child("EndingCamera",true,false) != null)
	assert(wx.write(Save.SAVE_PATH, PackedByteArray()) and not wx.exists(Save.SAVE_PATH))
	print("WECHAT PASS")
	quit()
