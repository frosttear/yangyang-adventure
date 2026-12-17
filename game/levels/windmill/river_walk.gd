extends "res://game/core/walk_scene.gd"

const S := preload("res://game/levels/windmill/windmill_puzzles.gd").Stage

const STONES := [864, 1006, 1148]
const COPPER := Color("#b8662f")
const OBJECTIVES := {
	S.MEET: "昨晚风把相框吹落了，合照碎片都在桌上",
	S.MILL: "磨坊的观察窗关着，水轮一动不动",
	S.SEARCH: "水流进了废渠。地图上的记号在哪儿？",
	S.BANK: "水位退了，石墩上露出三枚铜扣"}
const SPAWNS := {S.MEET: 386, S.MILL: 742, S.SEARCH: 181, S.BANK: 1510}

var switches := [true,false,true]

func _build() -> void:
	if stage == S.MEET:
		map_label = ""
	heading = "第五章   ·   双拱桥畔"
	objective = OBJECTIVES[stage]
	cat.sprite.flip_h = stage in [S.MILL,S.BANK]
	_solid(-20, FLOOR_Y, WIDTH+40, 80)
	_solid(118,356,127,12,true)
	_solid(266,421,78,12,true)
	if stage == S.BANK:
		for x in STONES:
			_solid(x-52,413,104,12,true)
	_draw_friends()
	cat.position = Vector2(SPAWNS[stage],356 if stage == S.SEARCH else FLOOR_Y)

func _friends() -> Array:
	return [566,866,989] if stage != S.BANK else [510,616,722]

func _draw_friends() -> void:
	var positions := _friends()
	for i in 3:
		var friend := _actor(i,Vector2(positions[i],426))
		var breathe := friend.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		breathe.tween_property(friend,"position:y",424.0,1.0+i*0.15)
		breathe.tween_property(friend,"position:y",426.0,1.0+i*0.15)

func _stone() -> int:
	if not cat.is_on_floor() or absf(cat.position.y-413)>2:
		return -1
	for i in STONES.size():
		if absf(cat.position.x-STONES[i])<57:
			return i
	return -1

func _action() -> String:
	if not cat.is_on_floor():
		return ""
	var x := cat.position.x
	if stage == S.BANK and _stone() >= 0:
		return "举起旧照片" if switches.all(func(v): return v) else "拨动铜扣"
	if absf(x-1525)<85:
		return "推开检修门" if stage == S.SEARCH else "看看门锁"
	if absf(x-182)<69:
		return "查看观察窗" if cat.position.y<360 else "抬头看窗台"
	if absf(x-716)<90 and stage != S.BANK:
		return "帮忙拼合照" if stage == S.MEET else "翻看水路图"
	var positions := _friends()
	for i in 3:
		if absf(x-positions[i])<58:
			return ["和喝喝说话","和黑黑说话","和兮兮说话"][i]
	return ""

func interact() -> void:
	var action := _action()
	if action.is_empty():
		return
	audio.stream = preload("res://assets/audio/lantern-click.wav")
	audio.play()
	match action:
		"帮忙拼合照": reached.emit(S.PHOTO)
		"推开检修门": reached.emit(S.STORE)
		"翻看水路图": _map()
		"举起旧照片": reached.emit(S.VIEW)
		"拨动铜扣":
			if cat.sprite.animation == &"swat" and cat.sprite.is_playing():
				return
			var i := _stone()
			for j in range(maxi(0,i-1),mini(3,i+2)):
				switches[j] = not switches[j]
			cat.touch_swat_requested = true
			if switches.all(func(v): return v):
				_say("咔哒！三枚铜扣都亮了，石墩上弹起了一个取景框。")
			else:
				_say("旁边也传来了咔哒声。")
		"看看门锁": _say("水压把门顶住了，门闩连着磨坊的观察窗。" if stage != S.BANK else "闸板已经升起来了。")
		"抬头看窗台": _say("窗台下的木箱上，有一串小小的爪印。")
		"查看观察窗":
			if stage == S.MILL:
				reached.emit(S.TRAIN)
			else:
				_say("雨水挤进了废渠，尽头的石墙上有一扇门。" if stage == S.SEARCH else "窗下有水声。")
		"和喝喝说话":
			_say({
				S.MEET:"喝喝「刚才咔嚓一声，我还冲着桥笑了半天。」\n羊羊「谁在拍？」　喝喝「没人。树枝断了。」",
				S.MILL:"喝喝「窗台上那几个爪印是我的。我够着窗了，没推开。」",
				S.SEARCH:"喝喝「我把耳朵贴门上听了一下。」\n羊羊「听见什么了？」　喝喝「你等会儿，我这边耳朵还嗡嗡响呢。」",
				S.BANK:"喝喝「你去石墩上站站，我在这儿给你招手。」"
			}[stage])
		"和黑黑说话":
			_say({
				S.MEET:"黑黑「去年拍照，叔叔趴在河边，肚子上的毛都湿透了。」",
				S.MILL:"黑黑「图上那条河是我画的。画歪的地方……河本来就弯。」",
				S.SEARCH:"黑黑「水獭叔叔说过，旧渠好些年没这么多水了。」",
				S.BANK:"黑黑「去年我就站这儿。叔叔在对面喊，叫我把肚子收一收。」"
			}[stage])
		"和兮兮说话":
			_say({
				S.MEET:"兮兮「捡到的都放桌上了。羊羊，你帮我看看还缺不缺？」",
				S.MILL:"兮兮「左边磨坊的窗台上有爪印。喝喝，你又爬窗了？」",
				S.SEARCH:"兮兮「我记得在图上画过一扇小门。借我看一眼？」",
				S.BANK:"兮兮「刚才明明只碰了一枚，旁边那枚也响了。你听见了吗？」"
			}[stage])

func _paint_bank() -> void:
	draw_texture_rect(textures["river"],Rect2(0,0,WIDTH,548),false)
	draw_texture_rect(preload("res://assets/market/crate.png"), Rect2(248,421,115,69),false)
	if stage in [S.SEARCH,S.BANK]:
		draw_rect(Rect2(124,244,114,110),Color("#3e2b21"))
		draw_texture_rect(preload("res://assets/market/window_open.png"),Rect2(91,237,181,127),false)
	if stage != S.BANK:
		for x in [648,768]:
			draw_rect(Rect2(x,428,14,51),INK)
		draw_rect(Rect2(630,415,173,17),INK)
		draw_rect(Rect2(630,415,173,9),Color("#da9b5a"))
		draw_rect(Rect2(670,357,90,61),INK)
		draw_texture_rect(textures["old"],Rect2(675,362,80,51),false)
		if stage == S.MEET:
			for i in 3:
				draw_line(Vector2(695+20*i,362),Vector2(687+20*i,413),CREAM,2)
			for i in 2:
				draw_line(Vector2(675,378+16*i),Vector2(755,382+16*i),CREAM,2)
	else:
		for i in 3:
			var x: int = STONES[i]
			if i<2:
				draw_line(Vector2(x,442),Vector2(x+142,442),INK,8)
				draw_line(Vector2(x,442),Vector2(x+142,442),COPPER,4)
			var block := StyleBoxFlat.new()
			block.bg_color = Color("#ab8563")
			block.border_color = INK
			block.set_border_width_all(3)
			block.set_corner_radius_all(7)
			draw_style_box(block,Rect2(x-50,414,100,75))
			draw_style_box(block,Rect2(x-54,413,108,14))
			draw_line(Vector2(x-48,416),Vector2(x+48,416),CREAM,3)
			for side in [-1,1]:
				draw_line(Vector2(x+side*48,461),Vector2(x+side*24,461),Color("#836046"),2)
				draw_line(Vector2(x+side*35,462),Vector2(x+side*35,486),Color("#836046"),2)
				draw_line(Vector2(x+side*47,464),Vector2(x+side*25,464),Color("#dbb98b"),2)
			draw_circle(Vector2(x,455),22,INK)
			draw_circle(Vector2(x,455),18,COPPER)
			draw_circle(Vector2(x,455),13,Color("#ffdf66") if switches[i] else INK)
			if switches[i]:
				draw_line(Vector2(x,447),Vector2(x,463),CREAM,4)
			else:
				draw_line(Vector2(x-8,455),Vector2(x+8,455),COPPER,4)
		if switches.all(func(v): return v):
			draw_rect(Rect2(940,303,132,86),INK,false,9)
			draw_rect(Rect2(940,303,132,86),CREAM,false,3)
			draw_line(Vector2(1006,389),Vector2(1006,413),INK,7)
	for i in 10:
		var x := 570+fmod(i*143+elapsed*(45 if stage == S.BANK else 8),620)
		var y := 397+i%4*17
		draw_line(Vector2(x,y),Vector2(x+23,y),Color(1,1,0.86,0.4+0.3*sin(elapsed*3+i)),2,true)
