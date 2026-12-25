extends RefCounted

const Rain := preload("res://game/levels/rain/rain_state.gd")
const Faces := preload("res://game/ui/dialogue_faces.gd")
const Accessory := preload("res://game/collection/accessory.gd")
const SOURCES := [
	"market/bell.png","market/delivery/apple-basket.png","market/crate.png","market/delivery/blue-window-closed.png","market/pastries.png","market/panda.png","market/delivery/bear-idle.png","market/delivery/invitation.png","market/rooftop.jpg","market/market-ending.webp",
	"market/bridge.png","windmill/old","windmill/map","windmill/harbor","windmill/beacon","windmill/cast","windmill/cast","windmill/cast","windmill/cast","windmill/new",
	"snow/slope","snow/parcel","snow/posthouse","market/rope_loose.png","market/delivery/invitation.png","market/delivery/rabbit-idle.png","market/mouse_4.png","market/window_closed.png","market/bracket.png","snow/winterletter",
	"workshop/mechanics","workshop/ws_cart","workshop/trinkets","workshop/trinkets","workshop/practice","workshop/players","workshop/players","workshop/players","workshop/players","workshop/workshop_end",
	"tide/sun","tide/diamond","tide/moon","tide/flower","tide/star","tide/bottle","tide/buoy","tide/brother","tide/sister","tide/tide_end",
	"garden/wedge","garden/drifting_leaf","garden/bark_boat","garden/float_box","garden/paddle","garden/waterwheel","garden/paw_sign","characters/point_0.png","market/maple_4.png","garden/seed_closeup",
	"rain/rain_props","rain/rain_props","rain/rain_props","rain/rain_props","rain/rain_props","rain/rain_props","market/mouse_4.png","rain/rain_tree","shared/gakki.png","rain/rain_end",
	"first_snow/cone","first_snow/button","first_snow/red_thread","first_snow/bell","first_snow/pine","first_snow/moon","first_snow/mouse_scarf","first_snow/brass_handle","first_snow/first_letter","first_snow/first_snow_end",
	"characters/groom_2.png","characters/swat_2.png","characters/run_1.png","characters/jump_1.png"]
const PHOTOS := ["ui/yangyang-1.webp","ui/yangyang-2.webp","album/yangyang-awake","album/yangyang-green-cushion","album/yangyang-nap","album/yangyang-scratcher"]

static func region(id: int) -> Rect2:
	if id>=15 and id<=18: return Faces.SHEETS.cast[["喝喝","黑黑","兮兮","水獭"][id-15]]
	if id in [30,32,33]: return Rect2(418 if id==33 else 0,0,418,418)
	if id>=35 and id<=38:
		var tile: int = [0,2,1,3][id-35]
		return Rect2(tile%2*627,tile/2*627,627,627)
	if id>=60 and id<=65: return [Rain.BUCKET,Rain.SPOOL,Rain.POLES,Rain.STEP,Rain.WINCH,Rain.AWNING][id-60]
	return Rect2()

const Cat := preload("res://game/actors/cat.gd")
const PREVIEWS := [[&"idle",-1,"待机"],[&"walk",-1,"走路"],[&"run",-1,"奔跑"],[&"groom",-1,"舔爪"]] + Cat.PHOTO_POSES

static func fitting_room(parent: Control,id: int,box: Rect2,outfit: Array) -> AnimatedSprite2D:
	var cat := AnimatedSprite2D.new()
	cat.sprite_frames = SpriteFrames.new()
	Cat.add_loops(cat.sprite_frames,true)
	Cat.add_animation(cat.sprite_frames,&"swat",6,15.0,false)
	Cat.add_photo_frames(cat.sprite_frames)
	cat.position = box.get_center()
	cat.scale = Vector2.ONE*minf(box.size.x/250,box.size.y/210)
	parent.add_child(cat)
	var fitting := Accessory.Catalog.fitted(outfit,id)
	for part in fitting:
		var layer := Accessory.new()
		layer.item = part
		layer.match_headwear(fitting)
		cat.add_child(layer)
	cat.frame_changed.connect(_pose.bind(cat))
	return cat

static func show_pose(cat: AnimatedSprite2D,index: int,flip: bool) -> void:
	var pose: Array = PREVIEWS[index]
	cat.flip_h = flip
	if pose[1]<0:
		cat.play(pose[0])
	else:
		cat.pause()
		cat.animation = pose[0]
		cat.set_frame_and_progress(pose[1],0.0)
	_pose(cat)

static func wear(parent: Control,id: int,box: Rect2) -> void:
	var piece := Accessory.new()
	piece.item = id
	piece.position = box.get_center()
	piece.scale = Vector2.ONE*minf(box.size.x/80,box.size.y/54)
	if id>=Accessory.Catalog.CLOTHES:
		piece.scale *= 0.78
		piece.position.x += 24*piece.scale.x
	elif id>=106 and id<110:
		piece.scale *= 1.12
	elif id<88:
		piece.position.x += 10*piece.scale.x
	parent.add_child(piece)

static func _pose(cat: AnimatedSprite2D) -> void:
	for piece in cat.get_children():
		piece.place(cat.animation,cat.frame,cat.flip_h)
