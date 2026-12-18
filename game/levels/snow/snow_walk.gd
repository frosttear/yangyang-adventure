extends "res://game/core/walk_scene.gd"

const S := preload("res://game/levels/snow/snow_puzzles.gd").Stage
const BUNNY := preload("res://assets/market/delivery/rabbit-idle.png")
const OBJECTIVES := {
	S.SIGNPOST: "风刮走了路牌上的木片。兔子在雪地里捡到了五块。",
	S.POND: "沿着路牌去冰面，找装着热茶和毯子的雪橇。",
	S.DOOR: "旧信上的金信封，和哪扇门上的记号一样？",
	S.SHELF: "柜子上的寄存单撕成了两半，窗边还有一角纸。",
	S.DESK: "寄存票上拓好了三枚印记。驿站里有台旧压印机。",
	S.MAILBOX: "羊羊也想寄一封信。去试试红邮筒旁的小凳子。"}
const SPAWN := {S.SIGNPOST:92, S.POND:322, S.DOOR:772, S.SHELF:86, S.DESK:394, S.MAILBOX:1250}
const NOTES := ["毛线帽的线头缠住了紧挨在右边的茶杯。","信和铃之间恰好隔了一件东西。","灯在茶杯右边。","信也在灯左边。"]
var slips := 0
var indoors := false

func _build() -> void:
	indoors = stage >= S.SHELF
	if indoors: wall_insets = Vector2i(85,100)
	map_label = "随身笔记"
	heading = "第九章   ·   雪坡驿站"
	if stage == S.POND:
		heading = "第十章   ·   冰上的热茶"
	elif stage in [S.DOOR,S.SHELF]:
		heading = "第十一章   ·   无名的信"
	elif indoors:
		heading = "第十二章   ·   明年的邮戳"
	objective = OBJECTIVES[stage]
	_solid(0,FLOOR_Y,WIDTH,70)
	cat.position = Vector2(SPAWN[stage],FLOOR_Y)
	if indoors:
		_solid(310,413,115,14,true)
		_solid(255,342,116,14,true)
		_solid(610,410,100,14,true)
		_solid(623,353,456,14,true)
		_solid(1090,418,94,14,true)
		_solid(1100,362,350,14,true)
		_solid(1458,412,114,14,true)
		if stage == S.MAILBOX:
			cat.position.y = 362
	var bunny := Sprite2D.new()
	bunny.texture = BUNNY
	bunny.scale = Vector2.ONE * 119.0 / BUNNY.get_height()
	bunny.position = Vector2(1015 if indoors else 552,FLOOR_Y-59)
	world.add_child(bunny)

func _near(x: float, y := 490.0, radius := 92.0) -> bool:
	return absf(cat.position.x-x)<radius and absf(cat.position.y-y)<28 and cat.is_on_floor()

func _action() -> String:
	if _near(1015 if indoors else 552,490,60):
		return "和兔子说话"
	match stage:
		S.SIGNPOST:
			if _near(324): return "查看路牌"
		S.POND:
			if _near(770,490,132): return "推雪橇"
		S.DOOR:
			if _near(1400): return "推开绿门"
		S.SHELF:
			if _near(316,342) and not slips & 1: return "取下半张寄存单"
			if _near(824,353) and not slips & 2: return "拾起窗边的纸"
			if _near(390,490,115): return "查看寄存架"
		S.DESK:
			if _near(1250,362,110): return "查看压印机"
		S.MAILBOX:
			if _near(1510,412): return "寄给明年的我"
	return ""

func interact() -> void:
	var action := _action()
	if action.is_empty(): return
	if action == "和兔子说话":
		var words := {
			S.SIGNPOST:"兔子「我头一回送信，光这块路牌就见了三次。」\n羊羊「送三封？」　兔子「……就一封。」",
			S.POND:"哎哟，站都站不稳！我还是在岸上推吧。",
			S.DOOR:"兔子「这纸我认得，去年我拿它练写地址呢。」\n羊羊「那这记号呢？」　兔子「像驿站门上那个。」",
			S.SHELF:"小时候我总踩着这些包裹，偷偷够最上面一格。",
			S.DESK:"这老机器一转，整张桌子都跟着抖。当心尾巴啊！",
			S.MAILBOX:"兔子「你也写一封吧。明年这时候，我给你送上门。」\n羊羊「找得着我家？」　兔子「闭着眼都找得着。」"}
		_say(words[stage])
	elif stage == S.SHELF:
		if _near(316,342):
			slips |= 1
			_say("寄存单上写着毛线帽和茶杯。先抄进笔记里。")
		elif _near(824,353):
			slips |= 2
			_say(NOTES[2] + NOTES[3])
		elif slips == 3:
			reached.emit(S.RACK)
			return
		else:
			_say("架顶和窗台各有一片纸。" if slips==0 else objective)
		objective = ["找齐两半寄存单。","窗台上还压着半张纸。","寄存架上方露出了半张纸。","寄存单拼好了。回到地面查看寄存架。"][slips]
	else:
		reached.emit(stage+1)

func notes() -> String:
	if stage != S.SHELF:
		return objective
	var lines := ""
	if slips & 1: lines += NOTES[0]+"\n"+NOTES[1]+"\n"
	if slips & 2: lines += NOTES[2]+"\n"+NOTES[3]+"\n"
	return lines + "\n" + objective

func _parcel(x: int, y: int, w: int, h: int) -> void:
	draw_texture_rect(textures["parcel"],Rect2(x-1,y-6,w+2,h+12),false)

func _slip(x: int,y: int) -> void:
	var paper := Rect2(x,y,56,37)
	draw_rect(paper,CREAM)
	draw_rect(paper,INK,false,2)
	for i in 3:
		draw_line(Vector2(x+7,y+8+i*8),Vector2(x+35,y+8+i*8),INK,2)
	draw_circle(Vector2(x+44,y+25),7,Color.FIREBRICK)

func _paint_bank() -> void:
	draw_texture_rect(textures["posthouse" if indoors else "slope"], Rect2(0,0,WIDTH,548),false)
	if indoors:
		_parcel(310,413,115,77)
		_parcel(255,342,116,71)
		_parcel(610,410,100,80)
		_parcel(1090,418,94,72)
		for x in [1474,1556]:
			draw_line(Vector2(x,414),Vector2(x,489),INK,11)
		draw_rect(Rect2(1458,412,114,15),Color("#865334"))
		if stage == S.SHELF:
			if not slips & 1: _slip(284,305)
			if not slips & 2: _slip(796,316)
	else:
		if stage != S.SIGNPOST:
			draw_string(FONT,Vector2(281,264),"冰  场",0,-1,23,INK)
			draw_string(FONT,Vector2(289,314),"驿  站",0,-1,22,INK)
		for i in 90:
			var p := Vector2(fposmod(i*173+sin(elapsed+i)*14,WIDTH),fposmod(i*43+elapsed*(16+i%23),510))
			draw_circle(p,1+i%3,Color("#ffffffbe"))
