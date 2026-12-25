# Run with a real renderer, --resolution 1500x1680 and a clean XDG_DATA_HOME.
extends SceneTree

const Cat := preload("res://game/actors/cat.gd")
const Piece := preload("res://game/collection/accessory.gd")
const TILE := Vector2i(250,210)
const SIZE := Vector2i(1500,1680)
var cats := []
var frames := []
var failed := false
var checks := 0
var right := {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.content_scale_size = SIZE
	root.transparent_bg = true
	for anim in Piece.POSES:
		for frame in Piece.POSES[anim].size():
			var cat := Cat.new()
			root.add_child(cat)
			cat.set_physics_process(false)
			cat.scale = Vector2.ONE / Cat.SPRITE_SCALE
			cat.position = Vector2(_origin(cats.size())) + Vector2(125,185)
			var sprites := cat.sprite.sprite_frames
			sprites.add_animation(&"photo")
			for j in 6:
				var tile := AtlasTexture.new()
				tile.atlas = preload("res://assets/characters/photo_poses.png")
				tile.region = Rect2(j%3*250,j/3*210,250,210)
				sprites.add_frame(&"photo",tile)
			assert(sprites.get_frame_count(anim)==Piece.POSES[anim].size())
			cat.sprite.animation = anim
			cat.sprite.frame = frame
			cat.sprite.pause()
			cats.append(cat)
			frames.append("%s-%d"%[anim,frame])
	for flip in [false,true]:
		for cat in cats:
			cat.sprite.flip_h = flip
			cat.set_outfit([])
		await RenderingServer.frame_post_draw
		var base := root.get_texture().get_image()
		if not base or base.get_size()!=SIZE:
			quit(1)
			return
		for id in range(84,92):
			for cat in cats:
				cat.set_outfit([id])
				var piece = cat.accessory
				piece.set_process(false)
				for tick in 32: piece._process(0.05)
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			var folder := OS.get_environment("SCARF_PROOFS")
			if folder and shot.save_png(folder.path_join("%s-%s.png"%[id,int(flip)]))!=OK: failed = true
			for i in cats.size():
				check(base,shot,i,id,flip)
	print("Scarf render checks ",checks," failed=",failed)
	quit(1 if failed or checks!=736 else 0)

func _origin(i: int) -> Vector2i:
	return Vector2i(i%6,i/6)*TILE

func check(base: Image, shot: Image, i: int, id: int, flip: bool) -> void:
	var area := 0
	var outside := 0
	var bounds := Rect2i()
	var origin := _origin(i)
	for y in range(0,TILE.y):
		for x in range(0,TILE.x):
			var p := origin+Vector2i(x,y)
			var before := base.get_pixelv(p)
			var after := shot.get_pixelv(p)
			var delta := before-after
			if absf(delta.r)+absf(delta.g)+absf(delta.b)<0.16: continue
			# Ignore tiny filtering differences in the restored paw and tail.
			if after.s<0.28 or after.a<0.45: continue
			if before.a<0.1: outside+=1
			if not area: bounds.position=Vector2i(x,y)
			bounds=bounds.expand(Vector2i(x,y))
			area+=1
	checks+=1
	# Actual visible pixels, not the unoccluded dimensions of the accessory.
	var key := "%d/%s"%[id,frames[i]]
	var minimum := 510
	if frames[i].begins_with("crawl"): minimum = 440
	if frames[i].begins_with("photo"): minimum = 360
	if frames[i] in ["photo-0","photo-1"]: minimum = 850
	var invalid := area<minimum or outside>16 or bounds.size.x<20 or bounds.size.y<12
	var anchor: Vector2 = cats[i].accessory.position+Vector2(125,105)
	if not Rect2(bounds).grow(4).has_point(anchor): invalid = true
	if flip:
		var original: Vector3 = right[key]
		if absf(area-original.x)>original.x*0.05: invalid = true
		if absf(bounds.get_center().x+original.y-250)>4 or absf(bounds.get_center().y-original.z)>4: invalid = true
	else:
		right[key] = Vector3(area,bounds.get_center().x,bounds.get_center().y)
	if invalid:
		print("FIT ",id," ",int(flip)," ",frames[i]," ",area," ",outside," ",bounds," ",anchor)
	if invalid: failed = true
