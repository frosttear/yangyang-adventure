extends SceneTree

const Market := preload("res://game/levels/market/market.gd")
const Save := preload("res://game/core/chapter_save.gd")

const Platform := preload("res://game/platform/platform.gd")
var reverse := "--reverse" in OS.get_cmdline_user_args()
var town
var cat

func _initialize() -> void:
	if FileAccess.file_exists(Save.SAVE_PATH):
		push_error("测试需要独立的空存档目录。")
		quit(1)
		return
	Platform.market_only = "--market-only" in OS.get_cmdline_user_args()
	call_deferred("run")

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func require(ok: bool, step: String) -> bool:
	print(step, " ", cat.position, " ", town.scarf_state)
	if not ok:
		push_error("Failed: " + step)
		quit(1)
	return ok

func tap(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(3)
	event = InputEventAction.new()
	event.action = action
	Input.parse_input_event(event)

func walk_to(x: float) -> void:
	var action: StringName = &"right" if x > cat.position.x else &"left"
	Input.action_press(action)
	for i in 750:
		if absf(cat.position.x - x) < 8.0:
			break
		await physics_frame
	Input.action_release(action)
	await frames(9)

func climb(x: float) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	event.pressed = true
	Input.parse_input_event(event)
	await walk_to(x)
	event = InputEventKey.new()
	event.physical_keycode = KEY_SPACE
	Input.parse_input_event(event)
	await frames(60)

func run() -> void:
	town = load("res://game/levels/market/market_scene.tscn").instantiate()
	root.add_child(town)
	cat = town.cat
	await frames(8)
	if not require(town.chapter.street_service_door.is_visible_in_tree() and town.chapter.distant_window.is_visible_in_tree(), "Door and blue window exist before delivery"): return
	if not require(town.chapter.distant_window.texture == Market.BLUE_WINDOW_CLOSED, "Distant window starts closed"): return
	if not require(town.get_children().any(func(node): return node is AudioStreamPlayer and node.playing and node.stream.loop) and town.dog.animation == &"idle" and town.dog.sprite_frames.get_frame_texture(&"idle", 0) != null, "Zaizai visible before input"): return
	await frames(15)
	if not require(cat.sprite.animation == &"groom" and cat.sprite.sprite_frames.get_frame_count(&"groom") == 6, "Idle uses six grooming frames"): return
	await walk_to(197)
	await tap(&"interact")
	if not require(town.met_dog and town.dialogue_name.text == "仔仔" and town.dialogue_portrait.texture.atlas.resource_path.ends_with("point_0.png"), "Talk to Zaizai with portrait"): return
	if not require(town.dialogue_panel.get_rect().end.y<town.GROUND_Y-80 and town.touch_controls.action_available, "Dialogue fits above the player and the action is available"): return
	await walk_to(557)
	await climb(646)
	if not require(absf(cat.position.y-424) < 2, "Land on crate"): return
	await climb(783)
	if not require(absf(cat.position.y-367) < 2, "Land on sill"): return
	await walk_to(857)
	await climb(990)
	if not require(absf(cat.position.y-310) < 2, "Land on awning"): return
	await walk_to(1049)
	await tap(&"swat")
	await frames(100)
	if not require(town.scarf_state == town.ScarfState.ON_STREET, "Swat scarf to street"): return
	await walk_to(1140)
	await frames(45)
	await tap(&"interact")
	if not require(town.scarf_state == town.ScarfState.CARRIED and town.dialogue_name.text == "羊羊" and town.dialogue_portrait.texture.atlas.resource_path.ends_with("idle_0.png"), "Pick up scarf with Yangyang portrait"): return
	if not require(cat.scarf_anchor.is_visible_in_tree() and not town.scarf.visible and not town.dog_scarf.visible, "Cat carries the scarf"): return
	var cloth = cat.carried_scarf
	var tip: int = cloth.rest.size()-3
	if not require(cloth.polygon[tip].y > 60 and absf(cloth.swing)<0.05, "Scarf hangs below the bite"): return
	Input.action_press(&"left")
	await frames(14)
	Input.action_release(&"left")
	if not require(cloth.polygon[tip].x > cloth.rest[tip].x+12, "Fringe trails leftward movement"): return
	await frames(55)
	if not require(absf(cloth.swing)<0.05, "Scarf settles after stopping"): return
	await climb(1045)
	if not require(cat.sprite.flip_h and cat.scarf_anchor.scale.x == -1.0 and cat.scarf_anchor.is_visible_in_tree(), "Scarf follows a turned left jump"): return
	await walk_to(220)
	await tap(&"interact")
	if not require(town.save_notice.visible and town.save_notice_label.text == "自动保存中…", "Auto-save indicator for 序章"): return
	await frames(120)
	if not require(town.scarf_state == town.ScarfState.RETURNED and town.dog_scarf.is_visible_in_tree() and not cat.scarf_anchor.visible, "Return scarf and equip it on Zaizai"): return
	if not require(town.chapter.started, "Main task activated by return"): return
	if not require(Save.load_checkpoint() == Save.Checkpoint.PROLOGUE, "Autosave PROLOGUE"): return
	await walk_to(557)
	await climb(655)
	await climb(780)
	await walk_to(853)
	await climb(989)
	await walk_to(1060)
	await climb(1132)
	if not require(absf(cat.position.y - 215) < 2, "Jump from awning to the painted upper window sill"): return
	await tap(&"interact")
	var chapter = town.chapter
	if not require(chapter.room == chapter.Room.ATTIC, "Entered attic from street"): return
	await walk_to(Market.ATTIC_X + 628)
	await tap(&"interact")
	if not require(chapter.met_maple, "Met Maple by the box"): return
	await walk_to(Market.ATTIC_X + 882)
	await climb(Market.ATTIC_X + 976)
	if not require(absf(cat.position.y-430) < 2, "Attic crate supports player"): return
	await walk_to(Market.ATTIC_X + 1005)
	await climb(Market.ATTIC_X + 1125)
	if not require(absf(cat.position.y-367) < 2, "Reached attic window"): return
	await tap(&"swat")
	await frames(45)
	if not require(chapter.opened_window and chapter.effects.stream == chapter.WINDOW_SOUND, "Opened window with sound"): return
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.ROOF, "Entered roof"): return
	if not require(town.journal.tasks.has(&"rope_clip") and town.journal.tasks.has(&"rope_hatch"), "Both rope tasks start"): return
	if not require(chapter.upper_rope.visible and chapter.lower_rope.visible and chapter.rope_tail.visible and not chapter.ring.visible, "Caught rope illustrated before interacting"): return
	if not require(not chapter.market_stairs.visible, "Market ladder hidden before opening"): return
	if reverse:
		await free_hatch()
		await free_clip()
	else:
		await free_clip()
		await free_hatch()
	if not require(chapter.clip_free and chapter.hatch_free and chapter.ring.visible and not chapter.upper_rope.visible and not chapter.rope_tail.visible, "Caught rope cleared and ring lowered"): return
	await walk_to(Market.ROOF_X + 904)
	await climb(Market.ROOF_X + 1003)
	if not require(absf(cat.position.y - 364) < 2, "Reached exterior eave"): return
	await tap(&"drop")
	await frames(60)
	if not require(absf(cat.position.y-470) < 2 and absf(cat.position.x-(Market.ROOF_X + 1003)) < 12, "Dropped vertically to bell landing"): return
	await tap(&"swat")
	await frames(50)
	if not require(chapter.bell_rung and chapter.opening_decor.visible and chapter.market_stairs.visible, "Bell opens the market"): return
	await walk_to(Market.ROOF_X + 1160)
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.STREET and absf(cat.position.x - chapter.MARKET_STAIRS_FOOT.x) < 3, "Return to foot of right-hand ladder"): return
	if not require(root.canvas_transform.origin.x <= -600, "Camera follows the street to the far east"): return
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.ROOF, "Ladder climbs back to the roof"): return
	await walk_to(chapter.ROOF_X + chapter.MARKET_STAIRS.x)
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.STREET and absf(cat.position.x - chapter.MARKET_STAIRS_FOOT.x) < 3, "Ladder returns to the same street foot"): return
	await walk_to(333)
	await tap(&"interact")
	if not require(chapter.finished and town.journal.tasks[&"market_bell"].completed, "Main task finished at Panda"): return
	if not require(Save.load_checkpoint() == Save.Checkpoint.MARKET_OPENED, "Autosave MARKET_OPENED"): return
	if not require(town.save_notice.visible and town.save_notice_label.text == "自动保存中…", "Auto-save indicator for 第一章"): return
	if not require(chapter.rabbit.visible and not chapter.rabbit_ready, "Rabbit enters before becoming interactive"): return
	await frames(95)
	if not require(chapter.rabbit_ready, "Rabbit reaches the stall"): return
	if not require(not town.journal.tasks.has(chapter.LETTER), "Letter remains optional"): return
	await walk_to(563)
	await tap(&"interact")
	if not require(chapter.delivery == chapter.Delivery.INVITED and town.dialogue_item.visible, "Accept letter and see moon clue"): return
	await walk_to(chapter.STREET_BLUE_WINDOW.x)
	await tap(&"interact")
	if not require(chapter.delivery == chapter.Delivery.VIEW_BLOCKED, "At street level the roof hides part of the clue"): return
	await walk_to(Market.STREET_LOOKOUT.x - 170)
	await climb(Market.STREET_LOOKOUT.x - 102)
	await climb(Market.STREET_LOOKOUT.x)
	await tap(&"interact")
	if not require(chapter.delivery == chapter.Delivery.WINDOW_FOUND, "Identify the street window"): return
	await walk_to(438)
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.BLUE_WINDOW_ROOF, "Street arch leads into the blue window area"): return
	await walk_to(Market.BLUE_ROOF_X + 350)
	await frames(20)
	if not require(chapter._plate_pressed() and chapter.gate_open and chapter.delivery_gate.get_child(0).disabled, "Cat weight raises the gate"): return
	await walk_to(Market.BLUE_ROOF_X + 420)
	await frames(24)
	if not require(not chapter._plate_pressed() and not chapter.gate_open and is_zero_approx(chapter.gate_slats.position.y), "Leaving the plate lowers the gate"): return
	await walk_to(Market.BLUE_ROOF_X + 437)
	await tap(&"swat")
	await frames(40)
	await tap(&"swat")
	await frames(40)
	if not require(chapter.delivery_crate.position.x == Market.BLUE_ROOF_X + Market.CRATE_MAX_X, "Right stop keeps the crate clear of the wall"): return
	await climb(Market.BLUE_ROOF_X + 591)
	await walk_to(Market.BLUE_ROOF_X + 563)
	await tap(&"swat")
	await frames(40)
	if not require(chapter.delivery_crate.position.x == Market.BLUE_ROOF_X + Market.CRATE_START_X, "Crate can be pushed back from the right stop"): return
	await walk_to(Market.BLUE_ROOF_X + 528)
	await walk_to(Market.BLUE_ROOF_X + 822)
	await climb(Market.BLUE_ROOF_X + 925)
	if not require(cat.position.x < Market.BLUE_ROOF_X + 850 and not chapter.gate_open, "Closed gate prevents jumping through"): return
	await walk_to(Market.BLUE_ROOF_X + 505)
	await tap(&"swat")
	await frames(40)
	if not require(absf(chapter.delivery_crate.position.x - (Market.BLUE_ROOF_X + 410)) < 2, "Push left from behind the crate"): return
	await walk_to(Market.BLUE_ROOF_X + 445)
	await tap(&"swat")
	await frames(40)
	if not require(chapter._plate_pressed() and chapter.gate_open, "Crate holds the gate up"): return
	await walk_to(Market.BLUE_ROOF_X + 385)
	await tap(&"swat")
	await frames(40)
	if not require(chapter.delivery_crate.position.x == Market.BLUE_ROOF_X + Market.CRATE_MIN_X and not chapter._plate_pressed(), "Overshooting the plate is recoverable"): return
	await climb(Market.BLUE_ROOF_X + 229)
	await walk_to(Market.BLUE_ROOF_X + 251)
	await tap(&"swat")
	await frames(40)
	if not require(chapter._plate_pressed() and chapter.gate_open and chapter.delivery_gate.get_child(0).disabled, "Crate can be pushed back from the left stop"): return

	await walk_to(Market.BLUE_ROOF_X + 305)
	await climb(Market.BLUE_ROOF_X + 417)
	await walk_to(Market.BLUE_ROOF_X + 774)
	await climb(Market.BLUE_ROOF_X + 806)
	if not require(absf(cat.position.y - 447) < 2, "Land on lower step"): return
	await climb(Market.BLUE_ROOF_X + 835)
	if not require(absf(cat.position.y - 425) < 2, "Land on upper step"): return
	await climb(Market.BLUE_ROOF_X + 895)
	if not require(absf(cat.position.y - 395) < 2, "Land on window walkway"): return
	await walk_to(Market.BLUE_ROOF_X + 911)
	await climb(Market.BLUE_ROOF_X + 940)
	if not require(absf(cat.position.y - 326) < 2, "Reach the first exterior landing"): return
	await climb(Market.BLUE_ROOF_X + 987)
	if not require(absf(cat.position.y - 252) < 2, "Reach the second-floor window landing"): return
	await walk_to(Market.BLUE_ROOF_X + 1004)
	Input.action_press(&"right")
	await frames(50)
	Input.action_release(&"right")
	if not require(cat.position.x < Market.BLUE_ROOF_X + Market.BLUE_ROOF_WALL_X and absf(cat.position.y - 252) < 2, "Right wall blocks the cat at window height"): return
	await tap(&"interact")
	if not require(chapter.delivery == chapter.Delivery.DELIVERED and town.journal.tasks[chapter.LETTER].completed and chapter.bear.visible, "Deliver letter to bear"): return
	if not require(Save.load_checkpoint() == Save.Checkpoint.LETTER_DELIVERED, "Autosave LETTER_DELIVERED"): return
	if not require(town.save_notice.visible and town.save_notice_label.text == "自动保存中…", "Auto-save indicator for 第二章"): return
	await tap(&"interact")
	if not require(not town.dialogue_item.visible and town.dialogue.text.contains("这篮苹果"), "Repeat interaction after delivery"): return
	await tap(&"drop")
	await frames(40)
	if not require(absf(cat.position.y - 326) < 2, "Drop to the landing beside the service bolt"): return
	await tap(&"swat")
	await frames(34)
	if not require(chapter.apples == chapter.Apples.DOOR_OPEN and not chapter.closed_service_doors[0].visible, "Open the service doorway from inside"): return
	if not require(not chapter.bear.visible and chapter.apple_cart.visible, "Bear leaves the upstairs window when the cart appears"): return
	for side in 2:
		if not require(chapter.ajar_service_doors[side].visible and not chapter.closed_service_doors[side].visible, "Both sides show a partly open door"): return
	await tap(&"drop")
	await frames(40)
	await tap(&"drop")
	await frames(40)
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.STREET and chapter.apple_cart.visible and chapter.apple_cart.position == chapter.APPLE_CART_SPOT, "Opening the shortcut reveals the cart stopped by the drain"): return
	if not require(chapter.distant_window.texture == chapter.blue_window.texture and chapter.distant_window.texture != Market.BLUE_WINDOW_CLOSED, "Distant window matches the open courtyard window"): return
	await walk_to(chapter.APPLE_CART_SPOT.x)
	await tap(&"interact")
	if not require(town.dialogue.text.contains("这条沟"), "Inspect the stopped apple cart"): return
	await walk_to(chapter.STREET_SERVICE_DOOR.x)
	await tap(&"interact")
	await walk_to(Market.BLUE_ROOF_X + chapter.SPARE_PLANK_SPOT.x)
	await tap(&"interact")
	if not require(chapter.apples == chapter.Apples.PLANK_CARRIED and cat.plank_anchor.visible and not chapter.spare_plank.visible, "Pick up and carry the loose board"): return
	await walk_to(Market.BLUE_ROOF_X + chapter.COURTYARD_SERVICE_DOOR.x)
	await tap(&"interact")
	await walk_to(chapter.DRAIN_SPOT.x)
	await tap(&"interact")
	if not require(chapter.apples == chapter.Apples.PLANK_DOWN and chapter.drain_plank.visible and not cat.plank_anchor.visible, "Lay the board across the existing drain"): return
	await walk_to(chapter.APPLE_CART_SPOT.x)
	await tap(&"interact")
	var original_bear = chapter.cart_bear.frame
	await frames(28)
	if not require(chapter.cart_moving and chapter.cart_wheels[0].rotation < 0.0 and chapter.cart_bear.is_playing() and chapter.cart_bear.frame != original_bear, "Bear moves with the cart and its wheels spin"): return
	await frames(175)
	if not require(chapter.apples == chapter.Apples.AT_MARKET and chapter.apple_cart.visible and not chapter.cart_bear.is_playing() and chapter.cart_bear.frame == 2 and chapter.apple_cart.position.x + chapter.cart_bear.position.x == chapter.APPLE_STALL_SPOT.x, "Bear brings the apples across the plank"): return
	await walk_to(chapter.STREET_SERVICE_DOOR.x)
	await tap(&"interact")
	if not require(chapter.room == chapter.Room.BLUE_WINDOW_ROOF, "Service doorway works in both directions"): return
	await walk_to(Market.BLUE_ROOF_X + chapter.COURTYARD_SERVICE_DOOR.x)
	await tap(&"interact")
	await walk_to(chapter.PANDA.x)
	await tap(&"interact")
	if not require(town.journal.tasks[chapter.APPLES].completed and Save.load_checkpoint() == Save.Checkpoint.APPLES_DELIVERED, "Finish and save chapter three"): return
	if not require(town.save_notice.visible and town.save_notice_label.text == "自动保存中…", "Auto-save indicator for 第三章"): return
	if not require(chapter.evening_tint.color.r > 0.95, "Dusk starts close to daylight"): return
	await frames(155)
	if not require(chapter.evening_tint.color.r < 0.96 and chapter.evening_tint.color.r > chapter.EVENING_COLOR.r, "Dusk passes through an intermediate shade"): return
	await frames(220)
	if not require(chapter.evening_tint.color.is_equal_approx(chapter.EVENING_COLOR), "Dusk reaches the evening shade"): return
	await walk_to(chapter.APPLE_STALL_SPOT.x)
	await tap(&"interact")
	if not require(chapter.night == chapter.Night.CARRYING and cat.lantern_anchor.is_visible_in_tree(), "Collect the lantern from Bear and hold it in the mouth"): return
	await walk_to(797)
	if not require(cat.lantern_anchor.position.x < 0, "Held lantern follows the mouth when facing left"): return
	await walk_to(chapter.STREET_SERVICE_DOOR.x)
	if not require(cat.lantern_anchor.position.x > 0, "Held lantern follows the mouth when facing right"): return
	await tap(&"interact")
	if not require(chapter.night == chapter.Night.SAW_ENTRANCE, "Look at the unlit lane before climbing"): return
	await walk_to(557)
	await climb(655)
	await climb(780)
	await walk_to(853)
	await climb(989)
	await walk_to(1060)
	await climb(1132)
	await tap(&"interact")
	await walk_to(Market.ATTIC_X + 628)
	await tap(&"interact")
	if not require(chapter.night == chapter.Night.SITED and chapter.lantern_hook.visible, "Maple points out the hook"): return
	await walk_to(Market.ATTIC_X + 882)
	await climb(Market.ATTIC_X + 976)
	await walk_to(Market.ATTIC_X + 1005)
	await climb(Market.ATTIC_X + 1125)
	await tap(&"interact")
	await walk_to(Market.ROOF_X + 904)
	await climb(Market.ROOF_X + 1003)
	await walk_to(Market.ROOF_X + 1050)
	await tap(&"interact")
	if not require(chapter.night == chapter.Night.HUNG and chapter.rooftop_lantern.visible and not cat.lantern_anchor.visible, "Mount the lantern on the eave"): return
	await tap(&"drop")
	await frames(55)
	await tap(&"swat")
	await frames(30)
	if not require(chapter.reflector_step == 1 and not chapter.street_lantern.visible, "Wall side of reflector leaves the lane dark"): return
	await tap(&"swat")
	await frames(30)
	if not require(chapter.night == chapter.Night.LIT and chapter.street_lantern.visible, "Aim light at the entrance"): return
	await walk_to(Market.ROOF_X + 1160)
	await tap(&"interact")
	if not require(chapter.lantern_guest.visible and chapter.lantern_guest.flip_h, "The first guest faces the direction of travel"): return
	await walk_to(chapter.PANDA.x)
	await tap(&"interact")
	if not require(town.journal.tasks[chapter.LANTERN].completed and Save.load_checkpoint() == Save.Checkpoint.MARKET_LIT, "Finish and save chapter four"): return
	if not require(town.save_notice.visible and town.save_notice_label.text == "自动保存中…", "Auto-save indicator for 第四章"): return
	await frames(25)
	if not require(town.save_notice_icon.rotation > 0 and town.save_notice_icon.rotation < TAU and town.save_notice.position.x > 1000 and town.save_notice.position.y > 350, "Cat icon spins at bottom right"): return
	await frames(55)
	if not require(not town.save_notice.visible, "Save indicator fades away"): return
	await walk_to(chapter.ENDING_TREAT.x)
	if not require(chapter.interact_hint() == "吃点心", "Treat interaction is available after the finale"): return
	await tap(&"interact")
	if not require(town.opening_layer != null and not cat.is_physics_processing(), "Treat opens the ending illustration and pauses movement"): return
	var story_labels = town.opening_layer.find_children("*", "Label", true, false)
	if not require(story_labels.size() == 2 and story_labels[0].text == "石板集市的第一个傍晚" and story_labels[1].text.contains("排水沟"), "Ending begins with the story recap"): return
	var next_button = town.opening_layer.find_children("*", "Button", true, false)[0]
	if not require(next_button.text == "看结局图", "Recap has a button for the final illustration"): return
	next_button.pressed.emit()
	await frames(3)
	var textures = town.opening_layer.find_children("*", "TextureRect", true, false)
	if not require(textures.size() == 1 and textures[0].texture.resource_path.ends_with("market-ending.webp"), "Ending uses the market illustration"): return
	var labels = town.opening_layer.find_children("*", "Label", true, false)
	if not require(labels[0].text == "第一关 cleared", "First level clear stamp"): return
	var buttons = town.opening_layer.find_children("*", "Button", true, false)
	if not require(buttons.size() == 1 and buttons[0].text == ("返回主菜单" if Platform.market_only else "进入下一关"), "Ending shows the continuation footer"): return
	var camera = town.opening_layer.find_child("EndingCamera",true,false)
	if not require(not buttons[0].is_visible_in_tree() and not camera.finished,"Controls wait for the camera"): return
	await tap(&"interact")
	if not require(camera.finished and buttons[0].is_visible_in_tree(),"Skip restores controls"): return
	if Platform.market_only and not require(town.second_art.textures.is_empty() and town.second_art.pending == 0, "Market edition does not load windmill"): return
	if not Platform.market_only:
		buttons[0].pressed.emit()
		await frames(3)
		if not require(Save.load_checkpoint() == Save.Checkpoint.WINDMILL, "Continue into windmill after skipping the ending"): return
	town.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	OS.delay_msec(200)
	await process_frame
	print("MARKET PASS ", reverse)
	quit()

func free_hatch() -> void:
	await walk_to(Market.ROOF_X + 650)
	Input.action_press(&"right")
	await frames(20)
	require(cat.crawling and cat.position.x > Market.ROOF_X + 668.0, "Walk through the low grate in crawl pose")
	Input.action_release(&"right")
	await walk_to(Market.ROOF_X + 820)
	await tap(&"swat")
	await frames(55)
	require(chapter_value("hatch_free"), "Released the hatch")

func free_clip() -> void:
	await walk_to(Market.ROOF_X + 384)
	await climb(Market.ROOF_X + 498)
	require(absf(cat.position.y-405) < 2, "Reached roof bridge")
	await tap(&"swat")
	await frames(55)
	require(chapter_value("clip_free"), "Released the wooden clip")
	await tap(&"drop")
	await frames(50)

func chapter_value(key: String) -> bool:
	return town.chapter.get(key)
