extends SceneTree

const Platform := preload("res://game/platform/platform.gd")
const WX := Platform.WeChat

class Host extends "res://game/platform/wechat.gd":
	func _menu_corner() -> Vector2: return Vector2(0.818,0.119)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for screen in [Vector2(1280,590),Vector2(844,390),Vector2(667,375),Vector2(1024,768),Vector2(390,844)]:
		for design in [Vector2(1280,548),Vector2(1280,710),Vector2(684,1140)]:
			var cut := WX.menu_cut(screen,design,Vector2(0.8,0.15))
			var safe := WX.fit_menu(design,cut)*Rect2(Vector2.ZERO,design)
			assert(safe.end.x<=design.x-cut.x+0.01 or safe.position.y>=cut.y-0.01)
			assert(safe.size.x>0 and safe.end.y<=design.y+0.01)
	var wx := Host.new()
	wx.sdk = preload("res://references/wechat.gd").Storage.new()
	Platform.current = wx
	var controls := preload("res://game/ui/touch_controls.gd").new()
	root.add_child(controls)
	controls.movement_finger = 3
	var muted := AudioServer.is_bus_mute(0)
	wx._lifecycle(["hide"],root)
	wx._lifecycle(["hide"],root)
	assert(AudioServer.is_bus_mute(0) and controls.movement_finger==-1)
	wx._lifecycle(["show"],root)
	assert(AudioServer.is_bus_mute(0)==muted)
	controls.free()
	var book := preload("res://game/collection/album.gd").new()
	root.add_child(book)
	book._navigate(1)
	await process_frame
	var view := Vector2(root.content_scale_size)
	var cut := WX.menu_cut(Vector2(root.size),view,wx._menu_corner())
	for node in book.sheet.get_children():
		if node is Button:
			var rect: Rect2 = root.global_canvas_transform*node.get_global_rect()
			assert(rect.end.x<=view.x-cut.x+0.01 or rect.position.y>=cut.y-0.01)
	book.free()
	wx.game_view(root,548,710,false)
	await process_frame
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var b := Button.new()
	b.position = Vector2(1100,12)
	b.size = Vector2(150,52)
	layer.add_child(b)
	var clicks := [0]
	b.pressed.connect(func(): clicks[0]+=1)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = root.get_final_transform()*b.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event,false)
	assert(clicks[0]==1)
	print("WECHAT MENU PASS")
	quit()
