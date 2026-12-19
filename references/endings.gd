extends SceneTree

const Save := preload("res://game/core/chapter_save.gd")
const Town := preload("res://game/levels/market/market_scene.tscn")
const ENDS := {
	Save.Checkpoint.WINDMILL: Vector2i(Save.Wind.END,3),
	Save.Checkpoint.SNOW: Vector2i(Save.Snow.END,2),
	Save.Checkpoint.WORKSHOP: Vector2i(Save.Workshop.Stage.END,0),
	Save.Checkpoint.TIDE: Vector2i(Save.Tide.Stage.END,0),
	Save.Checkpoint.GARDEN: Vector2i(Save.Garden.Stage.END,0),
	Save.Checkpoint.RAIN: Vector2i(Save.Rain.Stage.END,0)
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	Save.trial = {"raw": PackedByteArray(), "wish": -1, "ends": 0}
	for chapter in ENDS:
		Save.save_checkpoint(chapter,ENDS[chapter])
		var town = Town.instantiate()
		town.checkpoint = Save.load_checkpoint()
		root.add_child(town)
		var book = town.opening_layer.get_child(0).get_child(0)
		for i in 180:
			await process_frame
			if book.loading.is_empty(): break
		await process_frame
		await process_frame
		var areas: Array[Rect2] = []
		for item in book.buttons.get_children():
			if not item.visible or not (item is Button or item is Label): continue
			var area: Rect2 = item.get_rect()
			assert(Rect2(974,0,306,548).encloses(area))
			for other in areas: assert(not area.intersects(other))
			areas.append(area)
		assert(areas.size()==(5 if chapter==Save.Checkpoint.WINDMILL else 4))
		town.queue_free()
		await process_frame
	await create_timer(0.4).timeout
	OS.delay_msec(200)
	await process_frame
	print("ENDINGS PASS")
	quit()
