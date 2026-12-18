extends "res://game/core/walk_scene.gd"

const T := preload("res://game/levels/tide/tide_state.gd")
const S := T.Stage
const REEF := [S.FIND,S.TRACK,S.RETURN,S.SHORE]
const POOL := [S.POOL,S.BACK,S.ALIGN,S.CROSS]
const BANK_Y := 374
const ROCK_HALF := 40
const BANK_EDGE := 650
const REEF_STEPS := [Vector2(752,BANK_Y),Vector2(882,349),Vector2(1016,BANK_Y)]
const SPRINGS := [Vector2(430,BANK_Y),REEF_STEPS[0],REEF_STEPS[1],Vector2(1240,BANK_Y)]
const STEPS := [Vector2(570,365),Vector2(716,331),Vector2(862,353)]
const CLICK := preload("res://assets/audio/lantern-click.wav")
const LAMP := Color("#ffdf89")
var spawn := Vector2.ZERO
var crossing := 0.0
var pressed := false
var visited := 0
var next_knock := 0.6
var knock: Sprite2D
var rest := Vector2.ZERO

func _gap_start(i: int) -> Vector2:
	return Vector2(BANK_EDGE,BANK_Y) if i==0 else REEF_STEPS[i-1]+Vector2.RIGHT*ROCK_HALF

func _build() -> void:
	map_label = ""
	heading = T.TITLES[T.chapter(stage)]
	objective = T.GOALS[stage]
	if stage in REEF:
		wall_insets = Vector2i(175,110)
		_solid(0,BANK_Y,BANK_EDGE,180)
		var right := int(REEF_STEPS[2].x)-ROCK_HALF
		_solid(right,BANK_Y,WIDTH-right,180)
		for i in 2:
			_solid(int(REEF_STEPS[i].x)-ROCK_HALF,int(REEF_STEPS[i].y),2*ROCK_HALF,180)
		if stage!=S.FIND:
			# At low tide the shoulders emerge. The three summits never move.
			cat.floor_snap_length = 8
			for i in 3:
				var a := _gap_start(i)
				var b: Vector2 = REEF_STEPS[i]-Vector2.RIGHT*ROCK_HALF
				var rock := StaticBody2D.new()
				rock.collision_layer = 128
				var slope := CollisionPolygon2D.new()
				slope.polygon = PackedVector2Array([a,b,b+Vector2.DOWN*90,a+Vector2.DOWN*90])
				rock.add_child(slope)
				world.add_child(rock)
		if stage==S.TRACK: _say("哥哥「看，这个印子缺了个尖！她上回磕掉的，还藏着不让我看。」\n羊羊「那旁边这几排小的呢？」")
		spawn = Vector2(1420 if stage==S.RETURN else 226,374)
		if stage==S.FIND: update_springs()
		if stage==S.RETURN: _say("羊羊「要是前后两排灯一块儿亮，最小那只也敢走了吧？」")
	elif stage in POOL:
		_solid(0,390,510,160)
		_solid(950,287,350,260)
		_solid(1240,0,34,548)
		spawn = Vector2(390 if stage in [S.BACK,S.CROSS] else 125,390)
		if stage in [S.ALIGN,S.CROSS]: _otter(215,378)
		if stage==S.BACK: _say("哥哥「我在这儿陪她说话。羊羊，灯就拜托你啦。」\n羊羊「好，你们等我。」")
		if stage==S.CROSS:
			for p in STEPS: _solid(int(p.x)-56,int(p.y),112,16,true)
			_say("妹妹「石头看得见了。谁先走？」\n羊羊「我先。看我踩哪儿啊。」")
		else:
			_solid(504,0,24,548)
	else:
		world_width = 1280
		wall_insets = Vector2i(130,105)
		_solid(0,462,1280,90)
		spawn = Vector2(185 if stage==S.KNOCK else (1150 if stage in [S.INSTALL,S.TURN] else 825),462)
		_otter(395,448)
		if stage==S.KNOCK:
			knock = Sprite2D.new()
			knock.texture = textures.knock
			knock.hframes = 6
			knock.material = _material()
			knock.position = Vector2(873,316)
			knock.scale = Vector2.ONE*0.52
			world.add_child(knock)
			_say("水獭「听，那边又敲了两下。」")
		if stage==S.OUT: _say("哥哥「就亮了最近这一盏。妹妹还在雾那边呢。」\n水獭「昨晚一个浪打进窗来，把转灯的铜簧全卷到礁滩上了。」")
		if stage==S.INSTALL: _say("水獭「这四枚铜簧，拨一次就松一枚。」\n羊羊「可灯谱上画着五盏灯啊……」")
		if stage==S.FOLLOW: _say("哥哥「亮到第五盏啦！羊羊，出去瞧瞧。」")
		if stage==S.TURN: _say("水獭「找着妹妹了？」\n羊羊「找到了。她还带着三只小蟹呢。两边的灯能一起亮吗？」")
		if stage==S.TAKE: _say("咔哒。窗台下的铜槽里滑出一小片玻璃。")
		if stage==S.CARRY: _say("水獭「老灯匠刻的，涨潮时靠它认路。你先走，我去拿相机。」\n羊羊「这串脚印……我在潮池见过。」")
	cat.position = spawn
	cat.sprite.flip_h = stage in [S.RETURN,S.BACK,S.INSTALL,S.TURN]
	rest = spawn
	audio.stream = CLICK
	audio.volume_db = -10

func _otter(x: float,y: float) -> void:
	var otter := Sprite2D.new()
	otter.texture = textures.otter_walk
	otter.hframes = 6
	otter.frame = 1
	otter.material = _material()
	otter.position = Vector2(x,y)
	otter.scale = Vector2.ONE*0.34
	otter.offset.y = -171
	world.add_child(otter)

func update_springs() -> void:
	objective = "四枚铜簧都找齐了" if flags==15 else "在礁滩找回铜簧  %d / 4" % _count()

func _count() -> int:
	var n := 0
	for i in 4: n += (flags>>i)&1
	return n

func _near_spring() -> int:
	for i in 4:
		if not flags&(1<<i) and cat.position.distance_to(SPRINGS[i])<65: return i
	return -1

func _action() -> String:
	var x := cat.position.x
	if not cat.is_on_floor(): return ""
	match stage:
		S.KNOCK,S.INSTALL,S.TURN,S.TAKE:
			if absf(x-882)<112:
				return {S.KNOCK:"听听敲窗声",S.INSTALL:"装回四枚铜簧",S.TURN:"转动回程窗",S.TAKE:"取下足迹刻片"}[stage]
		S.OUT,S.FOLLOW,S.CARRY:
			if x>1060: return "从拱门去礁滩"
		S.FIND:
			if _near_spring()>=0: return "拾起铜簧"
			if flags==15 and x<303: return "回灯塔"
		S.TRACK,S.SHORE:
			if x>1420: return "去潮池"
		S.POOL:
			if x>325: return "和妹妹说话"
		S.BACK:
			if x<145: return "回礁滩"
		S.RETURN:
			if x<303: return "回灯塔"
		S.ALIGN:
			if x>320: return "举起足迹刻片"
	return ""

func interact() -> void:
	if _action().is_empty(): return
	if stage==S.FIND and _near_spring()>=0:
		flags |= 1<<_near_spring()
		update_springs()
		audio.play()
		_say("四枚凑齐，正好填满窗框上的缺口。" if flags==15 else "铜簧在猫爪下弹了两下。  %d / 4" % _count())
		reached.emit(stage)
		return
	reached.emit(stage+1)

func _process(delta: float) -> void:
	super(delta)
	if knock:
		knock.frame = mini(5,int(fmod(elapsed,2.4)*5))
		if elapsed>=next_knock:
			audio.play()
			next_knock += 0.36 if knock.frame<4 else 2.04
	if cat.position.y>526:
		cat.position = rest
		cat.velocity = Vector2.ZERO
		_say("哗啦！脚下踩了个空。")
	if cat.is_on_floor() and stage==S.FIND:
		if cat.position.x<=BANK_EDGE:
			rest = Vector2(minf(cat.position.x,BANK_EDGE-44),BANK_Y)
		elif cat.position.x>=REEF_STEPS[2].x:
			rest = cat.position
		else:
			for peak in REEF_STEPS:
				if absf(cat.position.x-peak.x)<ROCK_HALF+6: rest = peak
	if stage!=S.CROSS: return
	if cat.is_on_floor() and visited<3 and cat.position.distance_to(STEPS[visited])<65:
		rest = STEPS[visited]
		visited += 1
		audio.pitch_scale = 1.0+visited*0.13
		audio.play()
	pressed = cat.is_on_floor() and absf(cat.position.x-1060)<51 and visited==3
	if cat.position.x>949 and visited<3:
		_say("还有石阶没亮，小蟹们停下来了。")
	if pressed:
		objective = "石板放平了，小蟹们正往这边来"
		crossing += delta
		if crossing>=5.2:
			set_process(false)
			reached.emit(S.END)
	elif crossing>0:
		crossing = maxf(0,crossing-delta*1.5)
		objective = "爪子一松，石板又翘了起来"

func _piece(key: String, pos: Vector2, width: float, cols := 1, frame := 0) -> void:
	var tex: Texture2D = textures[key]
	var src := Vector2(tex.get_size())/Vector2(cols,1)
	var dims := src*(width/src.x)
	draw_texture_rect_region(tex,Rect2(pos-dims*0.5,dims),Rect2(Vector2(src.x*frame,0),src))

func _light(p: Vector2, radius: float) -> void:
	for i in range(5,0,-1):
		draw_circle(p,radius*i*0.2,Color(1,0.81,0.37,0.15),true,-1,true)
	draw_circle(p,4,LAMP)

func _stone(p: Vector2,i: int,lit: bool) -> void:
	var top: int = [136,122,108][i]
	draw_texture_rect_region(textures.stones,Rect2(p.x-80,p.y-13,160,(250-top)*0.5),Rect2(i*320,top,320,250-top))
	if lit:
		draw_line(p-Vector2(40,0),p+Vector2(40,0),LAMP,3,true)
		_light(p,18+3*sin(elapsed*3))

func _reef_rock(i: int) -> void:
	var p: Vector2 = REEF_STEPS[i]
	var width := 2*ROCK_HALF+10
	# Submerge the foot of each rock at a common waterline.
	var water_y := 426
	var top: int = [136,122,108][i]
	var bottom: int = [221,224,215][i]
	var face := Rect2(p.x-width/2,p.y-14,width,water_y-p.y+14)
	draw_set_transform(world.position+Vector2(p.x,water_y-4),0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,width*0.46,Color("#173c4444"))
	draw_set_transform(world.position)
	var source := Rect2(i*320,top,320,bottom-top)
	var fade := 14
	var ratio := source.size.y/face.size.y
	draw_texture_rect_region(textures.stones,Rect2(face.position,Vector2(width,face.size.y-fade)),
		Rect2(source.position,Vector2(320,source.size.y-fade*ratio)))
	for j in fade:
		var line := Rect2(face.position.x,water_y-fade+j,width,1)
		var row := Rect2(source.position.x,bottom-(fade-j)*ratio,320,ratio)
		draw_texture_rect_region(textures.stones,line,row,Color(1,1,1,1.0-float(j)/fade))
	for j in 5:
		if i==2 and j>2: continue
		var x := p.x-42+j*17
		var y := water_y-5+sin(elapsed*2+i+j)*3
		draw_line(Vector2(x,y),Vector2(x+16,y+1),Color("#d4f6e99c"),2,true)

# Positions mark the waterline, from the cove to the outer channel.
const MOORINGS := [Vector2(795,298),Vector2(885,263),Vector2(966,239),Vector2(1058,234),Vector2(1164,213)]

func _buoy(i: int) -> void:
	var p: Vector2 = MOORINGS[i]+Vector2(0,sin(elapsed*1.7+i)*1.6)
	var w := 45.0-i*5.5
	draw_set_transform(world.position+p,0,Vector2(1,0.19))
	draw_circle(Vector2.ZERO,w*0.59,Color("#1e46498a"))
	draw_arc(Vector2.ZERO,w*0.74,0.1,3.1,24,Color("#c9f7e4b0"),2,true)
	draw_set_transform(world.position)
	for j in 4:
		var y := p.y+(j+1)*w*0.1
		var d := w*(0.32-0.05*j+sin(elapsed*3+j)*0.06)
		draw_line(Vector2(p.x-d,y),Vector2(p.x+d,y),Color("#ffedafac"),1.7,true)
	var tex: Texture2D = textures.buoy
	var h := w*tex.get_height()/tex.get_width()
	draw_texture_rect_region(tex,Rect2(p.x-w/2,p.y-h*0.84,w,h*0.84),Rect2(Vector2.ZERO,tex.get_size()*Vector2(1,0.84)))
	draw_line(p-Vector2(w*0.31,0),p+Vector2(w*0.31,0),Color("#e5fcf0ba"),1.6,true)
	_light(p-Vector2(0,h*0.50),w*0.48)

func _paint_bank() -> void:
	if stage in REEF:
		draw_texture_rect(textures.reef,Rect2(0,0,WIDTH,548),false)
		for i in (1 if stage==S.FIND else 5): _buoy(i)
		if stage!=S.FIND:
			for i in 3:
				var a := _gap_start(i)
				var b: Vector2 = REEF_STEPS[i]-Vector2.RIGHT*ROCK_HALF
				draw_set_transform(world.position+(a+b)*0.5,a.angle_to_point(b))
				draw_texture_rect_region(textures.stones,Rect2(-66,-9,132,58),Rect2(0,136,320,85))
				draw_set_transform(world.position)
		for i in 3: _reef_rock(i)
		if stage==S.FIND:
			for i in 4:
				if flags&(1<<i): continue
				var p: Vector2 = SPRINGS[i]-Vector2(0,20)
				_light(p,28+5*sin(elapsed*3))
				_piece("spring",p,78)
		else:
			for x in [420,635,882,1080,1320]:
				var strip := Rect2(x-80,330 if x==882 else 355,160,32)
				var prints := Rect2(44,50,320,82)
				draw_texture_rect_region(textures.tracks,strip,prints,Color("#371e15"))
				strip.position.y -= 2
				draw_texture_rect_region(textures.tracks,strip,prints,Color(3.6,2.9,1.8,1))
			if stage==S.TRACK:
				var bx := clampf(cat.position.x+155,340,1510)
				_piece("brother",Vector2(bx,348-25*clampf((94-absf(bx-882))/54,0,1)),82,6,int(elapsed*7)%6 if absf(cat.velocity.x)>1 else 0)
	elif stage in POOL:
		_paint_pool()
	else:
		draw_texture_rect(textures.tower,Rect2(0,0,1280,548),false)
		if stage==S.KNOCK:
			draw_rect(Rect2(766,133,224,204),Color("#dbf3f999"))
			draw_texture_rect(textures.frost,Rect2(766,133,224,204),false)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(780,155),Vector2(980,155),Vector2(1050,340),Vector2(709,340)]),Color(1,0.92,0.56,0.18))
			_light(Vector2(885,265),80)
		_piece("trough",Vector2(881,362),265)
		if stage==S.TAKE: _piece("shard",Vector2(885,334),72)
		if stage in [S.OUT,S.INSTALL,S.FOLLOW]: _piece("siblings",Vector2(999,420),100,2,0)

func _paint_pool() -> void:
	draw_texture_rect(textures.pool,Rect2(0,0,WIDTH,548),false)
	_piece("buoy",Vector2(700,234+4*sin(elapsed*2)),66)
	if stage in [S.ALIGN,S.CROSS]:
		_light(Vector2(700,219),41)
		for p in STEPS:
			draw_line(Vector2(700,219),p+Vector2(0,60),Color("#ffefb420"),8,true)
			_light(p+Vector2(0,60),20+sin(elapsed*3)*4)
	_piece("siblings",Vector2(307,358),92,2,0)
	for i in 3:
		var p: Vector2 = STEPS[i]
		if stage==S.CROSS:
			_stone(p,i,i>=visited)

	if stage==S.CROSS:
		var end := Vector2(1010,333 if pressed else 304)
		draw_line(Vector2(868,355),end,Color("#584434"),13,true)
		draw_line(Vector2(868,351),end-Vector2(0,4),Color("#d5b875"),6,true)
		draw_line(end,Vector2(1060,284),Color("#916238"),5,true)
	var spring_y := 285 if pressed else 273
	_piece("spring",Vector2(1060,spring_y),95)
	if stage==S.CROSS: _light(Vector2(1060,280),25)
	for i in 4:
		var t := clampf((crossing-i*0.48)/3.6,0,1)
		var origin_x := 1026+i*55
		var x := lerpf(origin_x,348+i*41,t)
		var y := 359.0
		if t>0:
			var path := [Vector2(origin_x,359),Vector2(862,353),Vector2(716,331),Vector2(570,365),Vector2(348+i*41,390)]
			var k := mini(3,int(t*4))
			var point: Vector2 = path[k].lerp(path[k+1],t*4-k)
			x = point.x
			y = point.y-absf(sin(elapsed*15))*3
		if i==0:
			_piece("sister",Vector2(x,y-25),86,6,int(elapsed*8)%6 if t>0 and t<1 else 0)
		else:
			_piece("babies",Vector2(x,y-15),48,3,i-1)
