extends Node2D

# A single walkable set beyond the four market rooms. Only the selected set is built.
const Walk := preload("res://game/core/walk_scene.gd")
const Coast := preload("res://game/levels/windmill/coast_walk.gd")
const Faces := preload("res://game/ui/dialogue_faces.gd")
const X := 7200.0
enum Place { MARKET, BRIDGE, DOCK, TOWER, SLOPE, POST, HALL, SEA, GARDEN, LANE, YARD, STAGE }
const TITLES := ["石板集市","双拱桥畔","渡口","灯塔","雪坡","邮局","工坊舞台","潮汐塔","积木花园","雨夜花巷","初雪庭院","小剧场"]
const LEVEL := [1,2,2,2,3,3,4,5,6,7,8,8]
const NEXT := {Place.BRIDGE:Place.DOCK,Place.DOCK:Place.TOWER,Place.SLOPE:Place.POST,Place.YARD:Place.STAGE}
const EXTRA := {Place.SEA:["siblings","brother","sister"],Place.GARDEN:["maple_idle"],Place.LANE:["rain_cast"]}
const FILES := ["","river","harbor","beacon","slope","posthouse","ws_hall","tower","garden_dock","rain_lane","snow_courtyard","snow_theatre"]
const FLOORS := [471,Walk.FLOOR_Y,Coast.DOCK_Y,461,469,475,487,460,417,455,469,474]
const STARTS := [143,420,214,158,400,270,433,330,312,378,380,288]
const NAMES := ["喝喝","黑黑","兮兮","水獭","奶奶","仔仔","兔子","小鼠","哥哥","妹妹","枫叶","Gakki","兔子","小鼠"]
const FRIENDS := {
	Place.BRIDGE:{0:564,1:824,2:1084},
	Place.DOCK:{4:956},
	Place.TOWER:{3:301},
	Place.SLOPE:{5:702}, Place.POST:{6:1060}, Place.HALL:{7:642},
	Place.SEA:{8:572,9:908}, Place.GARDEN:{10:710}, Place.LANE:{11:841},
	Place.YARD:{12:555}, Place.STAGE:{13:834}
}
const LINES := [
	["你看桥下那两只耳朵！你一动它也动。咦，我的呢？","咱俩跳起来拍一张吧。你数到三，我保证这回不抢。"],
	["帮我看看，背上是不是又粘了片叶子？我才在树底下坐了一小会儿。","刚才兮兮给我梳毛，梳出半根草，还有喝喝找了一早上的纽扣。"],
	["我把照片夹进书里了。每次翻到这一页，喝喝就在跟我招手。","往桥边挪一点，好啦。现在两个桥洞都在你身后。"],
	["听见咔嗒声了吗？是灯在转。刚搬来那阵儿，我老以为有人在给我拍照。","今天换你拍？那我可得先把胡子理一理。"],
	["你来得正好。小船还得一会儿才走，坐这儿陪我吹吹风吧。","桥头那两盏灯，我刚添过油。回去的时候，替我瞧瞧亮不亮。"],
	["你看那一串脚印，到树底下就没了。","我在这儿等了半天，刚才树上掉下来一颗松果。差一点就砸着我。"],
	["你来得正巧，帮我闻闻，这张信纸还有橘子味吗？","昨天剥了个橘子，忘了洗爪子就去叠信纸了。收信的小朋友还想要一张。"],
	["我躲在这儿听。空场的时候，连最后一排的椅子响都听得见。","开场那天我听见有人在底下说，咦，箱子怎么长耳朵啦？"],
	["窗台上那颗圆石头是妹妹捡的。我拿两枚贝壳跟她换，她都不肯。","她说石头里有海浪声。我听了半天，原来窗户开着。"],
	["哥哥又在打我那颗石头的主意啦？","你看，翻个面，像不像他睡着的样子？"],
	["小船到这儿就爱打转。我蹲着看了一下午。","后来我也没捞它。船上有只瓢虫，正忙着从这头爬到那头呢。"],
	["往我这边站站。花架上攒了一大兜水，风一吹就……哎呀！","别笑。你背上也湿了一小块。"],
	["你来啦！别动，让我看看你身后。","你刚才踩的那串脚印，中间有两步特别远。是不是在追雪花？"],
	["刚才谢幕，我鞠了三个躬。你猜怎么还在响？","是我尾巴。每次弯腰都敲一下箱子。"]
]
var place: Place
var span := Walk.WIDTH
var images: Dictionary
var seconds := 0.0

func build(where: Place, art: Dictionary) -> void:
	place = where
	images = art
	position.x = X
	var tower := place==Place.TOWER
	span = 1316 if tower else Walk.WIDTH
	_solid(0,0,105 if tower else 72,548)
	_solid(span-(110 if tower else 72),0,110 if tower else 72,548)
	_solid(0,FLOORS[place],span,100)
	if tower:
		for ledge in [[466,370,64],[282,307,186],[532,307,117],[758,348,198],[649,405,83]]:
			_solid(ledge[0],ledge[1],ledge[2],12,true)
		_actor(6,414,307,0.132)
	elif place==Place.BRIDGE:
		_solid(118,356,127,12,true)
		_solid(266,421,78,12,true)
	elif place==Place.DOCK:
		_actor(4,1390,Coast.DOCK_Y,0.12)
		_actor(5,1460,Coast.DOCK_Y,0.14)
	for i in FRIENDS[place]:
		if i>=5: _guest(i)
		elif i!=4: _actor(i,FRIENDS[place][i],FLOORS[place],0.226)

func _guest(i: int) -> void:
	var sprite := Sprite2D.new()
	var height := 87.0
	var bottom: float = FLOORS[place]
	match place:
		Place.SEA:
			sprite.texture = images.siblings
			sprite.hframes = 2
			sprite.frame = i-8
			height = 79
			bottom += 13
		Place.LANE:
			sprite.texture = images.rain_cast
			sprite.region_enabled = true
			sprite.region_rect = preload("res://game/levels/rain/rain_state.gd").gakki_frame(0)
			height = 120
			bottom += 8
		Place.GARDEN:
			sprite.texture = images.maple_idle
			height = 73
		Place.HALL,Place.STAGE:
			sprite.texture = Faces.MOUSE
			height = 58
			bottom -= 24
		_:
			sprite.texture = Faces.BASE[NAMES[i]][0]
			if place==Place.SLOPE:
				sprite.material = Walk._material()
				bottom += 12
			else: height = 110
	sprite.scale = Vector2.ONE*height/sprite.get_rect().size.y
	sprite.position = Vector2(FRIENDS[place][i],bottom-height/2)
	add_child(sprite)
	if place in [Place.HALL,Place.STAGE]:
		var box := Sprite2D.new()
		box.texture = preload("res://assets/market/crate.png")
		box.scale = Vector2(82,48)/box.texture.get_size()
		box.position = Vector2(sprite.position.x,FLOORS[place]-24)
		add_child(box)

func _solid(x: int,y: int,w: int,h: int,ledge := false) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x+w*0.5,y+h*0.5)
	var hit := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(w,h)
	hit.shape = shape
	hit.one_way_collision = ledge
	if ledge: body.add_to_group(&"drop_through")
	body.add_child(hit)
	add_child(body)

func _actor(frame: int,x: int,y: int,factor: float) -> void:
	var actor := Sprite2D.new()
	actor.texture = images.cast
	actor.hframes = 4
	actor.vframes = 2
	actor.frame = frame
	actor.material = Walk._material()
	actor.scale = Vector2.ONE*factor
	actor.position = Vector2(x,y-actor.texture.get_height()*factor*0.22)
	add_child(actor)
	if frame<=3:
		var idle := actor.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		idle.tween_property(actor,"scale:y",factor*1.018,1.2+frame*0.13)
		idle.tween_property(actor,"scale:y",factor,1.2+frame*0.13)

func nearby(at: Vector2) -> int:
	if absf(at.y-FLOORS[place])>6: return -1
	for i in FRIENDS[place]:
		if absf(at.x-FRIENDS[place][i])<105: return i
	return -1

func exit_at(at: Vector2) -> int:
	if absf(at.y-FLOORS[place])>6: return -1
	if at.x<185:
		if place==Place.BRIDGE: return Place.MARKET
		if NEXT.values().has(place): return NEXT.find_key(place)
	if at.x>1450: return NEXT.get(place,-1)
	return -1

func _process(delta: float) -> void:
	if place not in [Place.TOWER,Place.BRIDGE]: return
	seconds += delta
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(images[FILES[place]],Rect2(0,0,span,548),false)
	match place:
		Place.BRIDGE:
			for i in 9:
				var left := 570+fmod(i*143+seconds*8,620)
				var y := 397+i%4*17
				draw_line(Vector2(left,y),Vector2(left+22,y),Color(1,1,0.86,0.32+0.2*sin(seconds*3+i)),2)
			draw_texture_rect(preload("res://assets/market/crate.png"),Rect2(248,421,115,69),false)
			draw_rect(Rect2(124,244,114,110),Color("#3e2b21"))
			draw_texture_rect(preload("res://assets/market/window_open.png"),Rect2(91,237,181,127),false)
		Place.DOCK:
			var start := Coast.BRIDGE_LEFT
			var y := Coast.DOCK_Y
			draw_rect(Rect2(start,y,Coast.BRIDGE_RIGHT-start,23),Walk.INK)
			for i in 14:
				var x := start+i*17
				draw_rect(Rect2(x,y+1,16,17),Color("#c99051") if i%2 else Color("#dca86f"))
				draw_circle(Vector2(x+8,y+9),2,Walk.INK)
			# Rest the portrait and paws just behind the painted counter.
			draw_circle(Vector2(956,305),21,Color("#82644c"))
			draw_texture_rect(Faces.BASE["奶奶"][0],Rect2(928,249,56,56),false)
			var sill := Rect2(913,307,88,30)
			var ratio: Vector2 = images.harbor.get_size()/Vector2(span,548)
			draw_texture_rect_region(images.harbor,sill,Rect2(sill.position*ratio,sill.size*ratio))
			for dx in [-17,17]:
				draw_circle(Vector2(956+dx,307),6,Color("#674937"))
				draw_circle(Vector2(956+dx,306),5,Color("#eacfa1"))
		Place.TOWER:
			draw_texture_rect(preload("res://assets/market/crate.png"),Rect2(645,400,94,61),false)
			var center := Vector2(852,220)
			for direction in [-1,1]:
				var tip := center+Vector2(direction*930,sin(seconds)*204)
				draw_colored_polygon([center,tip+Vector2(0,116),tip-Vector2(0,116)],Color("#fff6935f"))
			for i in range(8,0,-1): draw_circle(center,18*i,Color("#fff47519"))
