extends SceneTree

# Standalone comparison. Run with --resolution 1000x1320.
func _initialize():
	call_deferred("show")

func show():
	root.content_scale_size=Vector2i(1000,1320)
	for col in 4:
		var bg=ColorRect.new()
		bg.color=Color("#fff1d5" if col%2==0 else "#fae2be")
		bg.size=Vector2(250,1320)
		bg.position.x=250*col
		root.add_child(bg)
		var title=Label.new()
		title.text=["围巾","搭配条纹衫","三角巾","搭配条纹衫"][col]
		title.add_theme_font_override("font",preload("res://assets/ui/town-ui.otf"))
		title.add_theme_font_size_override("font_size",25)
		title.add_theme_color_override("font_color",Color("#653626"))
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.size=Vector2(250,60)
		title.position=bg.position
		root.add_child(title)
		for i in 6:
			var c=preload("res://game/actors/cat.gd").new()
			root.add_child(c)
			c.set_physics_process(false)
			c.position=Vector2(125+250*col,165+i*210)
			c.sprite.scale=Vector2.ONE
			c.sprite.position=Vector2.ZERO
			c.sprite.sprite_frames.add_animation("photo")
			for j in 6:
				var t=AtlasTexture.new()
				t.atlas=load("res://assets/characters/photo_poses.png")
				t.region=Rect2(j%3*250,j/3*210,250,210)
				c.sprite.sprite_frames.add_frame("photo",t)
			c.sprite.animation="photo"
			c.sprite.frame=i
			c.sprite.pause()
			c.sprite.flip_h = col%2==1
			var id := 84 if col<2 else 89
			c.set_outfit([id,116] if col%2==1 else [id])
	await RenderingServer.frame_post_draw
	var args := OS.get_cmdline_user_args()
	var output := args[0] if args.size() else "user://knits.png"
	var result := root.get_texture().get_image().save_png(output)
	print(ProjectSettings.globalize_path(output))
	quit(result)
