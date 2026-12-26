extends SceneTree

const Walk := preload("res://game/levels/market/roam.gd")
const Save := Walk.ChapterSave
const Room := Walk.Room
const Market := Walk.Market
const TITLE := preload("res://game/ui/title_screen.tscn")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if Save.bytes().size() or Walk.Platform.current.exists(Walk.Store.PATH):
		quit(1)
		return
	var title = TITLE.instantiate()
	root.add_child(title)
	assert(title.roam_entry.disabled)
	assert(title.roam_entry.get_combined_minimum_size().x<=184)
	title.free()
	assert(Save.save_checkpoint(Save.Checkpoint.WINDMILL,Vector2i(21,0)))
	var before := Save.bytes()
	var book := Walk.Store.new()
	book.data.items = [84,85,99,106,110,116]
	assert(book._commit(book.data))
	title = TITLE.instantiate()
	root.add_child(title)
	current_scene = title
	assert(not title.roam_entry.disabled)
	for button in [title.roam_entry,title.manage,title.season]:
		if not button: continue
		assert(button.get_theme_font("font")==title.album_entry.get_theme_font("font"))
		assert(button.get_theme_font_size("font_size")==title.album_entry.get_theme_font_size("font_size"))
		assert(button.get_combined_minimum_size().x<=184)
	title.roam_entry.pressed.emit()
	await scene_changed
	var scene := current_scene as Walk
	assert(scene and scene.chapter.gate_open)
	assert(scene.chapter.lantern_guest.visible and not scene.chapter.mouse.visible)
	for i in 6: await physics_frame
	scene._interact()
	assert(scene.dialogue_name.text=="仔仔")
	scene._open(Walk.Mode.DRESS)
	scene._dress(1)
	scene._try_piece(99)
	assert(scene.cat.accessory.item==99)
	scene._cancel_dress()
	assert(scene.cat.accessory.item==-1)
	scene._open(Walk.Mode.DRESS)
	scene._dress(1)
	scene._try_piece(99)
	scene._dress(0)
	scene._try_piece(84)
	assert(scene.draft==[99,84])
	scene._try_piece(85)
	assert(scene.draft==[99,85])
	scene._try_piece(85)
	for part in [2,3]:
		scene._dress(part)
		scene._try_piece(106 if part==2 else 110)
	scene._dress(0)
	scene._try_piece(84)
	scene._equip()
	assert(book.reload() and book.data.outfit==[99,106,110,84])
	scene._open(Walk.Mode.DRESS)
	scene._try_piece(-1)
	assert(scene.draft.is_empty())
	scene._cancel_dress()
	assert(scene.cat.accessory.item==84)
	scene._open(Walk.Mode.DRESS)
	scene._try_piece(-1)
	scene._dress(1)
	scene._try_piece(99)
	scene._equip()
	assert(book.reload() and book.data.wear==99)
	for id in range(84,92):
		scene.cat.set_outfit([99,id,106,110,116])
		var scarf = scene.cat.pieces.filter(func(piece): return piece.item==id)[0]
		for sign_x in [1,-1]:
			scene.cat.sprite.flip_h = sign_x<0
			scene.cat._place_accessory()
			scene.cat.velocity = Vector2(320*sign_x,0)
			for tick in 45: scarf._process(1.0/30)
			assert(scarf.tip.x*sign_x < -0.9)
			scene.cat.velocity = Vector2.ZERO
			for tick in 6: scarf._process(1.0/60)
			assert(scarf.tip.y < scarf.drape.y)
			for tick in 120: scarf._process(1.0/60)
			assert(scarf.tip.y>0.9 and scarf.tip.distance_to(scarf.drape)<0.01)
		assert((scarf.material!=null)==(id!=84))
		for anim in scarf.POSES:
			for frame in scarf.POSES[anim].size():
				scarf.place(anim,frame,false)
				var at_right: Vector2 = scarf.position
				scarf.place(anim,frame,true)
				assert(scarf.position==at_right*Vector2(-1,1))
				assert(scarf.is_processing()==(anim!=&"photo"))
				if anim!=&"photo":
					assert(scarf.collar_width==scarf.COLLAR_WIDTH[anim][frame])
				else:
					var rest = scarf.tip
					scene.cat.velocity = Vector2(320,0)
					scarf._process(0.1)
					assert(scarf.tip==rest and scarf.pose_index==frame)
					scene.cat.velocity = Vector2.ZERO
	# Check both facing directions and all frames, including rolling upside down.
	for i in 6:
		var hat_id := 106+i%4
		scene.cat.set_outfit([99,hat_id,110+i])
		var bag = scene.cat.pieces[0]
		var hat = scene.cat.pieces[1]
		var crown = scene.cat.pieces[2]
		assert(crown.paired_hat==hat_id)
		for anim in hat.POSES:
			for frame in hat.POSES[anim].size():
				for flip in [false,true]:
					for layer in [bag,hat,crown]: layer.place(anim,frame,flip)
					var side := Vector2(-1 if flip else 1,1)
					var fit: Vector4 = bag.SLING[anim][frame]
					var shoulder := (Vector2(fit.z,fit.w)-Vector2(125,105))*side
					assert((bag.transform*bag.strap_end).is_equal_approx(shoulder))
					assert(crown.z_index>hat.z_index and crown.position.distance_to(hat.position)<17)
	scene.cat.set_outfit([99])
	assert(scene.cat.accessory.paired_hat==-1)
	scene.cat.set_outfit([99,92,106,110,116])
	assert(scene.cat.pieces[3].material==null)
	scene.cat.set_outfit([99,84,106,110,116])
	scene.cat.sprite.flip_h = false
	var at := scene.cat.position
	scene._open(Walk.Mode.CAMERA)
	scene._together()
	scene._zoom(3)
	for i in range(4,10):
		scene._pose_menu()
		var tile = scene.toolbar.get_child(i+1)
		assert(tile.text == Walk.POSES[i][2] and tile.icon)
		tile.pressed.emit()
		assert(scene.cat.sprite.animation == &"photo" and scene.cat.sprite.frame == i-4)
		scene._turn()
		assert(scene.pose == i and not scene.cat.sprite.is_playing())
	scene._pose_menu()
	scene.toolbar.get_child(0).pressed.emit()
	assert(scene.pose==9 and not scene.choosing_pose)
	scene._walk()
	assert(scene.cat.position==at and scene.cat.is_physics_processing())
	for step in [
		[Market.STREET_WINDOW,Room.ATTIC],[Market.WINDOW,Room.ROOF],
		[Market.MARKET_STAIRS,Room.STREET],[Market.MARKET_STAIRS_FOOT,Room.ROOF],
		[Vector2(190,470),Room.ATTIC],[Vector2(130,486),Room.STREET],
		[Market.MARKET_ARCH,Room.BLUE_WINDOW_ROOF],[Market.COURTYARD_SERVICE_DOOR,Room.STREET],
		[Market.STREET_SERVICE_DOOR,Room.BLUE_WINDOW_ROOF],[Market.BACK_LANE_DOOR,Room.STREET]]:
		scene.cat.position = step[0]+Vector2(scene.chapter._room_x(),0)
		scene._interact()
		assert(scene.chapter.room==step[1])
	for point in [Market.PANDA,Market.RABBIT,Market.APPLE_STALL_SPOT,Vector2(930,471)]:
		scene.cat.position = point
		scene._interact()
		assert(scene.dialogue_name.text==scene.SPEAKER_NAMES[scene._nearby()])
	scene._home()
	await scene_changed
	assert(Save.bytes()==before and root.canvas_transform==Transform2D.IDENTITY)
	assert(book.reload() and book.data.wear==99 and book.data.scores.is_empty())
	await create_timer(0.4).timeout
	print("ROAM PASS")
	quit()
