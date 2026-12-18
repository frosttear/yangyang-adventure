extends "res://game/core/walk_scene.gd"

const G := preload("res://game/levels/first_snow/first_snow_state.gd")
const S := G.Stage
var start_x := 170.0
var found := 0
var room: String
var spots: Array

func _build() -> void:
	map_label = ""
	# Stop in the doorway, with the head and tail clear of the timber posts.
	match stage:
		S.WINGS,S.BACKSTAGE: wall_insets = Vector2i(148,254)
		S.HALL,S.SEARCH,S.DEPOT: wall_insets = Vector2i(150,158)
		S.YARD: wall_insets = Vector2i(122,150)
	heading = G.TITLES[G.chapter(stage)]
	_solid(0,450,WIDTH,98)
	cat.position = Vector2(start_x,450)
	match stage:
		S.YARD:
			room = "snow_courtyard"
			objective = "小鼠往哪儿去了？　雪痕 %d / 3" % flags
			spots = [[194,"问兔子"],[485,"拨开浮雪"],[826,"检查车辙"],[1150,"看看回程的脚印"],[1460,"辨认岔轨"]]
		S.DEPOT:
			room = "snow_sorting"
			objective = "让景车对上墙上的挂位" if flags else "在接车台检查道岔"
			spots = [[814,"操作接车台"],[1450,"看红幕"]]
		S.WINGS:
			room = "snow_wings"
			objective = "穿过左边的红幕，去前厅找小鼠"
			spots = [[155,"穿过红幕去前厅"]]
		S.HALL:
			room = "snow_theatre"
			objective = ("从小孔找红围巾" if flags<3 else "右边桌上有戏台模型")+"　已看 %d / 3" % flags
			spots = [[1460,"回到后台"],[674,"看左孔"],[847,"看中孔"],[1019,"看右孔"],[1280,"看戏台模型"]]

		S.SEARCH:
			room = "snow_theatre"
			spots = [[1460,"穿过红幕去后台"],[605,"看看爪印"],[1250,"查看相机"],[847,"探头看戏台"]]
			update_search(flags)
		S.BACKSTAGE:
			room = "snow_wings"
			spots = [[190,"回到前厅"],[410,"捡起信封"],[1350,"看看箱子边"],[852,"看看小红花"]]
			update_search(flags)

func update_search(count: int) -> void:
	objective = "找伙伴的痕迹　%d / 5" % count
	if count==5:
		objective = "去前厅正中的戏台找大家"
		if stage==S.SEARCH: spots[3][1] = "拉开红幕"

func _near() -> int:
	var best := -1
	var distance := 138.0
	for i in spots.size():
		var d := absf(cat.position.x-spots[i][0])
		if d<distance:
			distance = d
			best = i
	return best

func _action() -> String:
	var i := _near()
	return "" if i<0 else spots[i][1]

func interact() -> void:
	var i := _near()
	if i>=0: reached.emit(i)

func _paint_bank() -> void:
	draw_texture_rect(textures[room],Rect2(0,0,WIDTH,548),false)
	for i in 3:
		match stage:
			S.YARD:
				var x: int = spots[i+1][0]
				draw_texture_rect(textures[G.PRINTS[i]],Rect2(x-66,369,132,87),false)
				if i==1: draw_texture_rect(textures.red_thread,Rect2(x-33,383,66,36),false)
			S.WINGS:
				var x: int = [500,852,1190][i]
				draw_texture_rect(textures[G.HOUSES[i]],Rect2(x-40,126,80,80),false)
			S.HALL:
				var x: int = spots[i+1][0]
				draw_circle(Vector2(x,388),28,INK)
				draw_texture_rect(textures.peephole,Rect2(x-38,350,76,76),false)
	if stage==S.DEPOT:
		for i in 4:
			draw_texture_rect(textures[G.SCENES["ABCD".find(G.TARGET[i])]],Rect2(699+i*68,201,77,77),false)
		draw_texture_rect(textures.scenery_cart,Rect2(766,328,108,108),false)
	if stage==S.HALL:
		draw_texture_rect(textures.moon,Rect2(795,169,104,104),false)
	if stage==S.SEARCH:
		for i in 3:
			var paw := Vector2(555+44*i,417+14*(i%2))
			draw_circle(paw,10,INK)
			for j in 3: draw_circle(paw+Vector2(11*(j-1),-12-5*(j%2)),5,INK)
		draw_rect(Rect2(1214,285,72,49),INK)
		draw_rect(Rect2(1229,277,23,9),INK)
		draw_rect(Rect2(1216,292,68,6),Color("#c99554"))
		draw_circle(Vector2(1247,311),20,Color("#dcb87a"))
		draw_circle(Vector2(1247,311),16,Color("#213942"))
		draw_circle(Vector2(1241,305),5,Color("#a3d1df"))
		_glint(0,Vector2(605,374))
		_glint(1,Vector2(1250,254))
	if stage==S.BACKSTAGE:
		draw_rect(Rect2(366,386,88,49),INK)
		draw_rect(Rect2(369,389,82,43),Color("#fff0cd"))
		draw_polyline(PackedVector2Array([Vector2(369,389),Vector2(410,414),Vector2(451,389)]),INK,2)
		draw_circle(Vector2(410,414),9,Color("#b94128"))
		for i in 6:
			draw_arc(Vector2(1344+i*4,370),35+i*2,1.4,2.6,14,Color("#f4e5cc"),4,true)
		# A crooked petal, like the fourth flower on the bamboo rail.
		var flower := Vector2(852,364)
		draw_line(flower,flower+Vector2(-6,38),Color("#466440"),5,true)
		for i in 5:
			var petal := Vector2(0,-14).rotated(i*TAU/5)
			if i==1: petal += Vector2(9,7)
			draw_circle(flower+petal,11,Color("#c33f38"),true,-1,true)
		draw_circle(flower,8,Color("#ffc766"))
		_glint(4,Vector2(852,314))
		_glint(2,Vector2(410,364))
		_glint(3,Vector2(1350,348))

func _glint(id: int,p: Vector2) -> void:
	if found & (1<<id): return
	draw_circle(p,13,INK)
	draw_line(p-Vector2(8,0),p+Vector2(8,0),Color("#ffe191"),4)
	draw_line(p-Vector2(0,8),p+Vector2(0,8),Color("#ffe191"),4)
