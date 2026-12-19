extends SceneTree

const Save := preload("res://game/core/chapter_save.gd")
const Memories := preload("res://game/core/memories.gd")
var title

func _initialize():
	if FileAccess.file_exists(Save.SAVE_PATH) or FileAccess.file_exists(Memories.PATH):
		quit(1)
		return
	call_deferred("run")

func click(text: String):
	for b in title.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and b.text==text:
			b.pressed.emit()
			await process_frame
			return
	assert(false,"Missing "+text)

func shot(key: String):
	if DisplayServer.get_name()=="headless": return
	if key.begins_with("credits"): await create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/gallery-"+key+".png")

func run():
	assert(Memories.sync()==0)
	Save.save_checkpoint(Save.Checkpoint.MARKET_LIT)
	assert(Memories.sync()==0)
	Save.save_checkpoint(Save.Checkpoint.WINDMILL)
	assert(Memories.sync()==1)
	Save.save_checkpoint(Save.Checkpoint.FIRST_SNOW)
	assert(Memories.sync()==7)
	Save.save_checkpoint(Save.Checkpoint.FIRST_SNOW,Vector2i(Save.FirstSnow.Stage.END,0))
	assert(Memories.sync()==8)
	Save.save_checkpoint(Save.Checkpoint.PROLOGUE)
	var before := FileAccess.get_file_as_bytes(Save.SAVE_PATH)
	title = load("res://game/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	await shot("title")
	await click("场景回顾")
	var gallery = title.get_node("SceneGallery")
	assert(gallery.pictures.size()==8)
	root.content_scale_size = Vector2i(1280,548)
	await process_frame
	await shot("all")
	for i in 8:
		gallery.cards[i].pressed.emit()
		await process_frame
		assert(gallery.current==i)
		var camera = gallery.viewer.get_node("EndingCamera")
		assert(not camera.finished and camera.level==i+1)
		if i==5: assert(camera.dock!=null)
		camera.finish()
		for item in camera.reveal:
			assert(not camera.photo.get_global_rect().intersects(item.get_global_rect()))
		await click("再看一次")
		camera = gallery.viewer.get_node("EndingCamera")
		assert(not camera.finished)
		camera.finish()
		if i==7:
			await click("演出表与致谢")
			var credits = gallery.get_node("ClosingAlbum")
			assert(credits.page==0 and not credits.paused)
			await shot("credits0")
			await click("暂停")
			credits._process(8)
			assert(credits.page==0)
			await click("继续")
			credits._process(8)
			assert(credits.page==1)
			await shot("credits1")
			await click("下一页")
			assert(credits.paused and credits.page==2)
			await shot("credits2")
			await click("上一页")
			await click("跳至结尾")
			assert(credits.page==3)
			await shot("credits3")
			await click("从头播放")
			assert(credits.page==0 and not credits.paused)
			await click("跳至结尾")
		await click("返回回顾")
		assert(gallery.cards[i].has_focus())
	await click("返回主菜单")
	assert(FileAccess.get_file_as_bytes(Save.SAVE_PATH)==before)
	title._show_gallery(title.find_children("*","Button",true,false)[4],0)
	gallery = title.get_node("SceneGallery")
	assert(gallery.pictures.is_empty() and gallery.cards.all(func(b): return b.disabled))
	await shot("empty")
	await click("返回主菜单")
	print("GALLERY PASS")
	quit()
