extends SceneTree

const T := preload("res://game/core/save_transfer.gd")
const Save := T.Save
const CP := Save.Checkpoint

func _initialize() -> void:
	for path in [Save.SAVE_PATH,Save.LETTER,T.Memories.PATH,T.HISTORY]:
		if FileAccess.file_exists(path):
			printerr("Run with a clean XDG_DATA_HOME.")
			quit(1)
			return
	call_deferred("_run")

func _run() -> void:
	assert(T.current().is_empty())
	var incoming := {"raw":PackedByteArray([1,CP.TIDE,Save.Tide.Stage.FIRST,0,4,5]),"ends":4,"wish":2}
	var code := T.code(incoming)
	assert(T.parse(code)==incoming)
	assert(T.describe(incoming).begins_with("5-"))
	assert(T.parse(T.export_json(incoming))==incoming)
	for bad in ["",code+"f",code.replace("YYA1","YYA2"),"{}","x".repeat(4097)]:
		assert(not T.parse(bad))
	for raw in [[1,255],[1,CP.RAIN],[1,CP.TIDE,Save.Tide.Stage.FIRST,0,70,0],[1,CP.FIRST_SNOW,255,0]]:
		assert(not T.parse(T.code({"raw":PackedByteArray(raw),"ends":0,"wish":-1})))
	assert(T.replace(incoming))
	assert(Save.load_moves()==PackedByteArray([4,5]) and Save.wish()==2)
	assert(T.history().is_empty())
	var early := {"raw":PackedByteArray([1,CP.PROLOGUE]),"ends":0,"wish":-1}
	assert(T.describe(early)=="1-1　集市开张")
	Save.trial = early.duplicate(true)
	assert(Save.wish()==-1)
	assert(Save.save_checkpoint(CP.SNOW,Vector2i(Save.Snow.END,1)))
	assert(Save.wish()==1)
	T.Memories.remember(8)
	assert(not T.replace(early))
	Save.trial = {}
	assert(T.current()==incoming and T.history().is_empty())
	assert(T.replace(early))
	assert(Save.wish()==-1 and T.Memories.sync()==4)
	assert(T.replace(T.parse(T.history()[0].code)))
	assert(T.current()==incoming)
	for i in 7:
		assert(T.replace(early if i%2==0 else incoming))
	assert(T.history().size()==5 and T.parse(T.history()[0].code)==incoming)
	var menu = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await process_frame
	for child in menu.get_children():
		if child is Button and child.text=="存档管理": child.pressed.emit()
	var manager = menu.get_child(-1)
	manager._history()
	manager._preview(code)
	assert(manager.page=="导入预览" and Save.load_checkpoint()==CP.PROLOGUE)
	manager._home()
	manager._preview(code)
	manager._try(incoming)
	await scene_changed
	await process_frame
	var town = current_scene
	assert(town.checkpoint==CP.TIDE and Save.load_moves()==PackedByteArray([4,5]))
	var story = town.opening_layer.get_child(0).get_child(0)
	var journal = story.journal
	assert(journal.header.get_child(1).text=="退出体验")
	town.save_checkpoint(CP.SNOW,Vector2i(Save.Snow.END,0))
	assert(Save.wish()==0 and Save.load_checkpoint()==CP.SNOW)
	journal.toggle()
	journal.header.get_child(1).pressed.emit()
	journal.confirm.get_child(0).pressed.emit()
	await scene_changed
	assert(not Save.trial and not paused and Save.load_checkpoint()==CP.PROLOGUE)
	assert(Save.wish()==-1 and T.Memories.sync()==4)
	# Allow the audio mixer to release the market music after returning to the title.
	await create_timer(0.5).timeout
	print("SAVE TRANSFER PASS")
	quit()
