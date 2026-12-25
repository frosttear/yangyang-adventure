extends Control

const Store := preload("res://game/collection/collection.gd")
const C := Store.Catalog
const Art := preload("res://game/collection/art.gd")
const Parcel := preload("res://game/collection/parcel.gd")
const Buttons := preload("res://game/ui/button_style.gd")
const Platform := Store.Platform
const FONT := preload("res://assets/ui/town-ui.otf")
const PAPER := "#fff1d4"
const INK := "#523526"
const GREEN := "#246159"
const TABS := ["邮包","贴纸","装扮","照片","规则","成就","伙伴","来信"]
const Friends := Store.Friends
var partner := 0
var mail_page := 0
var letter := -1
var checkpoint := 0
const Badges := Store.Badges
var badge := 0
var store := Store.new()
var sheet := Control.new()
var guide_tab := -1
var open_festival_letter := false
var tab := 0
var page := 0
var selected := 0
var set_index := -1
var bond_info := false
var bonus_pending := false
var bonus_note := ""
var pack := 0
var milestone := false
var results := false
var confirm := false
var enlarged := false
var opening := false
var left: Panel
var right: Panel
var cache := {}
var pending := {}
var wide := true
var header_inset := 0.0
var parcel: Node2D
var day := Store.today()
var chime := preload("res://game/core/preferences.gd").player()

func _ready() -> void:
	store.sync()
	if open_festival_letter:
		for i in store.data.letters.size():
			if store.data.letters[i][0]==46:
				mail_page = i/4
				if store.read_letter(46): letter = i
				break
	checkpoint = Store.Memories.Save.load_checkpoint()
	if not store.stock(0): pack = 1 if store.stock(1) else (2 if store.stock(2) else 0)
	chime.stream = preload("res://assets/audio/lantern-click.wav")
	chime.volume_db = -7
	add_child(chime)
	var bg := TextureRect.new()
	bg.texture = preload("res://assets/ui/title.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color("#544238")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(sheet)
	get_window().size_changed.connect(_layout,CONNECT_DEFERRED)
	_layout()
	if guide_tab>=0: _navigate(guide_tab)
	var timer := Timer.new()
	add_child(timer)
	timer.timeout.connect(_midnight)
	timer.start(2)

func _midnight() -> void:
	if not opening and day!=Store.today():
		day = Store.today()
		bonus_note = ""
		pack = 0
		_render()

func _layout() -> void:
	if not is_inside_tree(): return
	var ratio := get_window().size.aspect()
	if ratio<=0 or not is_finite(ratio): return
	wide = ratio>=1
	sheet.size = Vector2(1280,640) if wide else Vector2(684,1140)
	var view := Vector2i(roundi(maxf(sheet.size.x,sheet.size.y*ratio)),roundi(maxf(sheet.size.y,sheet.size.x/ratio)))
	header_inset = Platform.current.album_view(get_window(),view,sheet.size)
	size = Vector2(view)
	sheet.position = (size-sheet.size)/2
	_render()

func _panel(r: Rect2) -> Panel:
	var p := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PAPER)
	style.set_corner_radius_all(22)
	style.border_color = Color("#c99558")
	style.set_border_width_all(3)
	p.add_theme_stylebox_override("panel",style)
	p.position = r.position
	p.size = r.size
	sheet.add_child(p)
	return p

func _text(parent: Control,s: String,r: Rect2,pt := 24,ink := INK) -> Label:
	var l := Label.new()
	l.text = s
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",Color(ink))
	l.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _button(parent: Control,s: String,r: Rect2,action: Callable,palette := Buttons.TEAL,off := false) -> Button:
	var b := Button.new()
	b.text = s
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",25)
	Buttons.paint(b,palette)
	b.size = r.size
	b.position = r.position
	b.disabled = off or opening
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not opening:
		if enlarged or confirm or set_index>=0 or bond_info:
			set_index = -1
			bond_info = false
			enlarged = false
			confirm = false
			_render()
		elif results or tab!=0: _navigate(0)
		else: _home()

func _home() -> void:
	get_tree().change_scene_to_file("res://game/ui/title_screen.tscn")

func _navigate(index: int) -> void:
	if opening: return
	tab = index
	set_index = -1
	bond_info = false
	results = false
	confirm = false
	enlarged = false
	if tab==7:
		letter = -1
		mail_page = 0
		for i in store.data.letters.size():
			if not store.data.letters[i][2]:
				mail_page = i/4
				break
	if tab==5:
		for i in Badges.ROWS.size():
			var key: String = Badges.ROWS[i][0]
			if key in store.data.badges and key not in store.data.claimed:
				badge = i
				break
	if tab in [1,2,3]:
		var first: int = store.data.wear if tab==2 and store.data.wear>=0 else [0,0,84,100][tab]
		for id in store.data.new:
			if _tab_for(id)==tab:
				first = id
				break
		_select(first)
	else: _render()

func _tab_for(id: int) -> int:
	return 1 if id<84 else (2 if C.slot(id)>=0 else 3)

func _select(id: int) -> void:
	set_index = -1
	if id in store.data.new: store.seen(id)
	selected = id
	page = C.page_of(id)
	tab = _tab_for(id)
	confirm = false
	results = false
	_render()

func _render() -> void:
	for child in sheet.get_children():
		sheet.remove_child(child)
		child.queue_free()
	var w := sheet.size.x
	_text(sheet,"旅行手账",Rect2(20,8,172,66),36,PAPER)
	_text(sheet,"收藏 %d / %d   ·   星屑 %d" % [store.data.items.size(),C.COUNT,store.data.stars],Rect2(188,10,w-375-header_inset,64),23,PAPER)
	_button(sheet,"返回主菜单",Rect2(w-183-header_inset,12,164,56),_home,Buttons.PAPER)
	var step := (w-36)/TABS.size()
	for i in TABS.size():
		var unread: bool = store.data.new.any(func(id): return _tab_for(id)==i)
		if i==2 and _set_reward()>=0: unread = true
		if i==5: unread = store.available()>0
		if i==7: unread = store.unread()
		_button(sheet,TABS[i],Rect2(22+i*step,85,step-8,57),_navigate.bind(i),Buttons.HONEY if i==tab else Buttons.TEAL)
		if unread:
			var dot := Panel.new()
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#bf4534")
			style.set_corner_radius_all(9)
			style.set_border_width_all(2)
			style.border_color = Color(PAPER)
			dot.add_theme_stylebox_override("panel",style)
			dot.mouse_filter = MOUSE_FILTER_IGNORE
			dot.position = Vector2(2+(i+1)*step,80)
			dot.size = Vector2(17,17)
			sheet.add_child(dot)
	if enlarged:
		var p := _panel(Rect2(20,160,w-40,sheet.size.y-180))
		_art(p,selected,Rect2(14,12,p.size.x-28,p.size.y-102))
		_button(p,"收起照片",Rect2(p.size.x/2-100,p.size.y-76,200,60),_zoom)
		return
	left = _panel(Rect2(14 if wide else 32,160,620,460))
	right = _panel(Rect2(646,160,620,460) if wide else Rect2(32,640,620,460))
	if store.error:
		_text(left,store.error,Rect2(0,140,620,100),24)
		_button(left,"重试",Rect2(185,270,250,68),_retry)
	elif tab==0:
		_mail()
	elif tab==4:
		_rules()
	elif tab==5:
		_badges()
	elif tab==6: _partners()
	elif tab==7: _letters()
	else: _book()

func _retry() -> void:
	store.sync()
	_render()

func _mail() -> void:
	if results:
		_text(left,("收集十件！金盒和 25 星屑已送达" if store.data.milestones==1 else "收藏达标，另送金色礼盒！") if milestone else "来自小镇的礼物",Rect2(0,14,620,50),31,GREEN)
		var gifts: Array = store.data.latest
		for i in gifts.size():
			var row := i/3
			var count := mini(3,gifts.size()-row*3)
			var x := 310-count*96+i%3*192
			var y := (78 if gifts.size()>3 else 156)+row*178
			var gift: Array = gifts[i]
			var area := Rect2(158,80,304,316) if gifts.size()==1 else Rect2(x,y,182,164)
			_card(left,gift[0],area,"新收藏" if gift[1]==0 else "+%d 星屑"%gift[1])
		_text(left,"点选礼物，在手账里查看",Rect2(0,422,620,28),20,GREEN)
	else:
		_text(left,Store.PACKS[pack],Rect2(0,18,620,56),33,GREEN)
		_text(left,["每日一件惊喜","三件礼物，至少一件稀有或以上","五件礼物，至少一件史诗或以上"][pack],Rect2(0,76,620,40))
		parcel = Parcel.new()
		parcel.pack = pack
		parcel.position = Vector2(305,235)
		left.add_child(parcel)
		_art(left,25,Rect2(26,136,146,198))
		_art(left,81,Rect2(404,160,204,180))
		var n := store.stock(pack)
		_button(left,"正在拆封…" if opening else ("拆开盲盒" if n else "暂时没有邮包"),Rect2(160,357,300,76),_open,Buttons.HONEY,n==0)
	if Platform.current.has_bonus() and not results:
		var received: bool = store.data.visits.ad>=day
		if bonus_note or received:
			_text(right,bonus_note if bonus_note else "今日额外蓝包已领取",Rect2(0,10,620,54),24,GREEN)
		else:
			_button(right,"观看视频，额外领取一个蓝包",Rect2(30,10,560,54),_bonus,Buttons.PAPER)
	else:
		_mail_heading()
	var days: int = store.data.days if Store.week_of(day)==store.data.week else 0
	var notes := ["每日免费一次","乐园每日首胜","每关首次通关"]
	for i in 3:
		_button(right,"%s  × %d"%[Store.PACKS[i],store.stock(i)],Rect2(22,75+i*76,298,63),_pick.bind(i),Buttons.HONEY if pack==i and not results else Buttons.TEAL)
		_text(right,notes[i],Rect2(323,75+i*76,276,63))
	if store.available():
		_button(right,"有 %d 项成就可领奖"%store.available(),Rect2(30,305,560,51),_navigate.bind(5),Buttons.HONEY)
	else:
		_text(right,"本周 %d / 3 天首胜，满三天再送金色礼盒"%mini(days,3),Rect2(0,305,620,48),23,GREEN)
	_button(right,"上次拆封",Rect2(24,370,275,62),_recent,Buttons.PAPER,store.data.latest.is_empty() or results)
	_button(right,"查看概率与保底",Rect2(314,370,282,62),_navigate.bind(4),Buttons.PAPER)

func _mail_heading() -> void:
	var count: int = store.data.milestones
	var label := "已领完收集奖励" if count==Store.MILESTONES.size() else "收集 %d 件再送金盒"%Store.MILESTONES[count]
	_text(right,"小镇邮局  ·  "+label,Rect2(0,10,620,52),26,GREEN)

func _bonus() -> void:
	if opening or bonus_pending or not Platform.current.has_bonus() or store.data.visits.ad>=day: return
	var started := day
	bonus_pending = true
	bonus_note = "正在准备视频…"
	_render()
	var result: String = await Platform.current.watch_bonus(self)
	bonus_pending = false
	if result=="complete" and store.bonus(started):
		bonus_note = "额外蓝包已送达"
		pack = 1
	else:
		bonus_note = "未看完，未领取" if result=="cancel" else "暂时无法领取，请稍后重试"
		get_tree().create_timer(2.5).timeout.connect(_dismiss_note)
	_render()

func _dismiss_note() -> void:
	bonus_note = ""
	_render()

func _pick(i: int) -> void:
	pack = i
	_navigate(0)

func _recent() -> void:
	if opening:
		var top := 0
		for row in store.data.latest: top = maxi(top,C.rank(row[0]))
		chime.pitch_scale = 0.85+top*0.18
		chime.play()
		if top>=2:
			var melody := create_tween()
			for i in range(top-1):
				melody.tween_interval(0.14)
				melody.tween_callback(_ring.bind(1.45+0.18*i))
	else: milestone = false
	opening = false
	results = true
	_render()

func _ring(pitch: float) -> void:
	chime.pitch_scale = pitch
	chime.play()

func _open() -> void:
	if opening: return
	var previous_count: int = store.data.milestones
	if not store.open(pack):
		_render()
		return
	milestone = store.data.milestones>previous_count
	opening = true
	_render()
	var t := create_tween()
	var previous := 0.0
	for angle in [-0.14,0.14,-0.09,0.09,0.0]:
		t.tween_method(_shake,previous,angle,0.09)
		previous = angle
	t.tween_method(_lift,0.0,1.0,0.32)
	t.tween_callback(_recent)

func _shake(angle: float) -> void:
	parcel.rotation = angle

func _lift(f: float) -> void:
	parcel.position.y = 235-42*f
	parcel.scale = Vector2.ONE*(1+0.18*f)
	parcel.modulate.a = 1-f*f

func _share_collectible() -> void:
	if selected not in store.data.items: return
	var ok := Store.Platform.current.share_card("羊羊的旅行手账 · 我收集到了「"+C.NAMES[selected]+"」！")
	if not ok:
		for child in right.get_children()+left.get_children():
			if child is Button and child.text=="分享收藏": child.text = "重试分享"

func _rules() -> void:
	_text(left,"盲盒里有什么？",Rect2(0,18,620,48),32,GREEN)
	_text(left,"品质　　　 基础概率　　 重复所得　　 兑换",Rect2(0,82,620,42),23)
	for i in 5:
		var values := [C.RANK[i],["50%","30%","15%","4.5%","0.5%"][i],str(Store.DUST[i]),str(Store.COST[i])]
		for j in 4:
			_text(left,values[j],Rect2(12+j*150,136+i*52,150,48),24,C.INK[i])
	_text(left,"重复品自动换成星屑，可指定兑换缺少的收藏。",Rect2(0,396,620,42),22,GREEN)
	_text(right,"离下一次保底",Rect2(0,18,620,48),32,GREEN)
	for i in 3:
		var quality: String = C.RANK[i+2]+("或以上" if i<2 else "")
		_text(right,"最多再拆 %d 件，必得 %s"%[Store.PITY[i]-store.data.pity[i],quality],Rect2(0,83+i*53,620,48),25,C.INK[i+2])
	_text(right,"所有盲盒累计计数，抽到对应或更高品质后重计。\n同品质等概率。蓝包、金盒若前面没出保底品质，\n最后一件至少为稀有、史诗，取更高的保底。\n\n首次打开送蓝包，收集十件另送 25 星屑。\n北京时间零点换日，周一重新累计首胜天数。",Rect2(8,237,604,208),22)

func _card(parent: Control,id: int,r: Rect2,note := "") -> void:
	var rank := C.rank(id)
	var owned: bool = id in store.data.items
	var fill: String = C.TINT[rank] if owned else "#efdfc3"
	var edge: String = C.INK[rank]
	var b := _button(parent,"",r,_select.bind(id),[fill,"#fffbef","#ffdda6",INK,"#167365" if id==selected and not results else edge])
	if id==selected and not results:
		b.get_theme_stylebox("normal").set_border_width_all(5)
	var w := r.size.x
	var tag: String = "NEW" if id in store.data.new and not note else C.RANK[rank]
	if not owned and C.slot(id)>=0: tag = "未收藏"
	if id in store.data.outfit and not note: tag = "已佩戴"
	_text(b,tag,Rect2(0,6,w,28),19,edge)
	if owned or C.slot(id)>=0:
		_art(b,id,Rect2(6,35,w-12,r.size.y-71-(25 if note else 0)))
	else:
		_text(b,"?",Rect2(0,34,w,r.size.y-70),37,"#997959")
	_text(b,C.NAMES[id] if owned or C.slot(id)>=0 else "未收藏",Rect2(0,r.size.y-(60 if note else 35),w,30),18 if w<136 else 21)
	if note:
		_text(b,note,Rect2(0,r.size.y-33,w,29),20,GREEN)
		b.pivot_offset = r.size/2
		b.scale = Vector2.ONE*0.8
		var t := b.create_tween()
		t.tween_property(b,"scale",Vector2.ONE,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if rank>=2:
			for i in 2+rank:
				var a := TAU*i/(2+rank)
				var star := _text(b,"★",Rect2(r.size/2-Vector2(14,16),Vector2(28,32)),27,edge)
				var shine := star.create_tween().set_parallel()
				shine.tween_property(star,"position",star.position+Vector2.from_angle(a)*r.size*0.41,0.55)
				shine.tween_property(star,"modulate:a",0.0,0.35).set_delay(0.24)
		if rank>=3:
			t.set_loops(3)
			t.tween_property(b,"modulate",Color(1.15,1.1,1.0),0.45)
			t.tween_property(b,"modulate",Color.WHITE,0.45)

func _set_reward() -> int:
	for i in Store.Visits.SETS.size():
		if not (store.data.visits.sets & (1<<i)) and Store.Visits.complete_set(store.data,i): return i
	return -1

func _show_set(index: int) -> void:
	confirm = false
	set_index = index
	_render()

func _collect_set() -> void:
	if store.claim_set(set_index): _ring(1.25)
	_render()

func _wear_set() -> void:
	var parts: Array = Store.Visits.SETS[set_index].slice(1)
	if store.save_outfit(parts): _ring(1.1)
	_render()

func _sets() -> void:
	for i in Store.Visits.SETS.size():
		var row: Array = Store.Visits.SETS[i]
		var count := 0
		for id in row.slice(1):
			if id in store.data.items: count += 1
		var label := "%s　%d / 4"%[row[0],count]
		if count==4: label += "　已领奖" if store.data.visits.sets & (1<<i) else "　可领奖"
		_button(left,label,Rect2(22,86+i*80,576,68),_show_set.bind(i),Buttons.HONEY if i==set_index else Buttons.TEAL)
	_text(left,"集齐一套送一个金盒，每套可领一次。",Rect2(0,402,620,48),23,GREEN)
	var parts: Array = Store.Visits.SETS[set_index].slice(1)
	_preview(parts[3],Rect2(24,9,572,204),parts)
	for i in parts.size(): _card(right,parts[i],Rect2(20+i*146,214,140,125))
	var ready := Store.Visits.complete_set(store.data,set_index)
	var paid: bool = (store.data.visits.sets & (1<<set_index))!=0
	_button(right,"已领金盒" if paid else "领取金盒",Rect2(24,366,275,66),_collect_set,Buttons.HONEY,not ready or paid)
	_button(right,"一键穿戴" if store.data.outfit!=parts else "已穿戴",Rect2(320,366,275,66),_wear_set,Buttons.TEAL,not ready or store.data.outfit==parts)

func _book() -> void:
	var ids := C.page_ids(page)
	var total := 0
	if tab==2:
		var part := C.slot(selected)
		for i in C.SLOTS.size():
			var options := C.slot_ids(i)
			var target: int = options[0]
			for id in options:
				if id in store.data.outfit or id in store.data.new:
					target = id
					break
			_button(left,C.SLOTS[i],Rect2(18+i*96,13,90,58),_select.bind(selected if i==part else target),Buttons.HONEY if i==part and set_index<0 else Buttons.TEAL)
		var ready := _set_reward()
		_button(left,"套装" if ready<0 else "套装奖",Rect2(498,13,104,58),_show_set.bind(maxi(0,ready)),Buttons.HONEY if set_index>=0 or ready>=0 else Buttons.TEAL)
		if set_index>=0:
			_sets()
			return
		var pieces := C.slot_ids(part)
		var step := 121 if pieces.size()>8 else 160
		for i in pieces.size():
			_card(left,pieces[i],Rect2(18+i%4*147,80+i/4*step,140,step-6))
	else:
		for id in ids:
			if id in store.data.items: total += 1
		var share_sticker: bool = tab==1 and selected in store.data.items and Platform.current.can_share()
		_text(left,"%s    %d / %d"%[C.PAGES[page],total,ids.size()],Rect2(0,12,416 if share_sticker else 620,55),29,GREEN)
		if share_sticker: _button(left,"分享收藏",Rect2(414,9,181,56),_share_collectible,Buttons.PAPER)
		var cols := 5 if ids.size()==10 else (3 if page==12 else 4)
		var step := 590.0/cols
		for i in ids.size():
			_card(left,ids[i],Rect2(18+step*(i%cols),(138 if page==8 else 72)+i/cols*148,step-7,141))
		if page!=12:
			var pages := 9
			var base := 0
			for direction in [-1,1]:
				var dest := base+posmod(page-base+direction,pages)
				_button(left,"上一页" if direction<0 else "下一页",Rect2(24 if direction<0 else 412,382,184,58),_select.bind(C.page_ids(dest)[0]))
			_text(left,"%d / %d"%[page-base+1,pages],Rect2(210,382,200,58))
		else: _text(left,"六张羊羊的真实照片",Rect2(0,382,620,58),24,GREEN)
	var rank := C.rank(selected)
	var owned: bool = selected in store.data.items
	var wearable := tab==2
	_text(right,C.NAMES[selected]+"   ·   "+C.RANK[rank],Rect2(0,14,620,53),30,C.INK[rank])
	if wearable:
		_preview(selected,Rect2(26,74,568,222),store.data.outfit)
	elif owned:
		_art(right,selected,Rect2(26,74,568,222))
	else:
		_text(right,"?",Rect2(0,74,620,213),100,"#bb945e")
	if not owned and selected in C.GIFTS:
		var reason := "任一伙伴好感达到 8 时获得" if selected==114 else "12 月 21 日至 1 月 1 日完成每日委托"
		_text(right,reason,Rect2(0,313,620,50),24,GREEN)
		_text(right,"限定礼物  ·  不参与抽取与兑换",Rect2(0,375,620,48),22)
		return
	if not owned:
		var cost: int = Store.COST[rank]
		var enough: bool = store.data.stars>=cost
		_text(right,"花费 %d 星屑兑换这件收藏？"%cost if confirm else (C.SLOTS[C.slot(selected)]+"试穿中，兑换后即可佩戴" if wearable else "从邮包中获得，或用星屑兑换"),Rect2(0,305,620,49))
		if confirm:
			_button(right,"取消",Rect2(30,367,260,68),_select.bind(selected),Buttons.PAPER)
			_button(right,"确认兑换",Rect2(327,367,260,68),_exchange,Buttons.HONEY)
		else:
			_button(right,"%d 星屑兑换"%cost if enough else "还差 %d 星屑"%(cost-store.data.stars),Rect2(142,367,336,68),_ask,Buttons.HONEY,not enough)
	elif wearable:
		var wearing := "无"
		for part in store.data.outfit:
			if C.slot(part)==C.slot(selected): wearing = C.NAMES[part]
		_text(right,C.SLOTS[C.slot(selected)]+" · 当前佩戴 "+wearing,Rect2(0,305,620,49))
		var share := Store.Platform.current.can_share()
		_button(right,"取下装扮" if selected in store.data.outfit else "给羊羊戴上",Rect2(32 if share else 140,367,340,68),_equip)
		if share: _button(right,"分享收藏",Rect2(384,367,204,68),_share_collectible,Buttons.PAPER)
	elif page==12:
		_text(right,C.PHOTO_NOTES[selected-100],Rect2(0,305,620,49))
		_button(right,"放大照片",Rect2(140,367,340,68),_zoom)
	elif total==ids.size():
		var story := _text(right,"",Rect2(32,296,556,150),22,GREEN)
		story.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		story.text = C.SHORTS[page]
		story.size = Vector2(556,150)
	else:
		_text(right,"再收集本页 %d 张贴纸，解锁一段小故事。"%(ids.size()-total),Rect2(0,319,620,84),23,GREEN)

func _zoom() -> void:
	enlarged = not enlarged
	_render()

func _ask() -> void:
	confirm = true
	_render()

func _exchange() -> void:
	store.exchange(selected)
	confirm = false
	_render()

func _equip() -> void:
	if selected in store.data.outfit: store.equip(-1,selected)
	else: store.equip(selected)
	_render()

var preview_pose := 0
var preview_flip := false
var model: AnimatedSprite2D
var pose_label: Label

func _preview(id: int,box: Rect2,outfit: Array) -> void:
	model = Art.fitting_room(right,id,box,outfit)
	var y := box.get_center().y
	_button(right,"上一姿势",Rect2(22,y-73,138,63),_change_pose.bind(-1))
	_button(right,"下一姿势",Rect2(22,y+10,138,63),_change_pose.bind(1))
	pose_label = _text(right,"",Rect2(451,y-76,162,68),24,GREEN)
	_button(right,"转身",Rect2(462,y+10,136,63),_turn)
	_change_pose(0)

func _change_pose(delta: int) -> void:
	preview_pose = posmod(preview_pose+delta,Art.PREVIEWS.size())
	var pose: Array = Art.PREVIEWS[preview_pose]
	pose_label.text = pose[2]+("
动态" if pose[1]<0 else "
定格")
	Art.show_pose(model,preview_pose,preview_flip)

func _turn() -> void:
	preview_flip = not preview_flip
	Art.show_pose(model,preview_pose,preview_flip)

func _art(parent: Control,id: int,r: Rect2) -> void:
	if C.slot(id)>=0:
		Art.wear(parent,id,r)
		return
	var path: String = Art.SOURCES[id] if id<84 else Art.PHOTOS[id-100]
	var target := TextureRect.new()
	target.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	target.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	target.mouse_filter = MOUSE_FILTER_IGNORE
	target.position = r.position
	target.size = r.size
	parent.add_child(target)
	if path.get_extension():
		target.texture = load("res://assets/"+path)
		return
	if cache.has(path):
		_assign(target,id,cache[path])
		return
	var busy := _text(target,"加载中",Rect2(Vector2.ZERO,r.size),17)
	if pending.has(path):
		pending[path].append([target,id,busy])
		return
	pending[path] = [[target,id,busy]]
	var image := await Platform.current.texture(self,path+".webp")
	if image:
		if cache.size()>=6: cache.erase(cache.keys()[0])
		cache[path] = image
	for row in pending[path]:
		if not is_instance_valid(row[0]) or not row[0].is_inside_tree(): continue
		if image:
			row[2].hide()
			_assign(row[0],row[1],image)
		else: row[2].text = "点卡重试"
	pending.erase(path)

func _assign(target: TextureRect,id: int,image: Texture2D) -> void:
	var source := Art.region(id)
	if source.has_area():
		var tile := AtlasTexture.new()
		tile.atlas = image
		tile.region = source
		target.texture = tile
	else: target.texture = image

func _choose_badge(index: int) -> void:
	badge = index
	_render()

func _claim_badge() -> void:
	if store.claim(badge):
		_ring(1.35)
	_render()

func _badges() -> void:
	var group := badge/4
	var d := store.data
	_text(left,"%s   ·   总成就 %d / %d"%[Badges.GROUPS[group],d.badges.size(),Badges.ROWS.size()],Rect2(0,8,620,58),29,GREEN)
	for i in 4:
		var index := group*4+i
		var entry: Array = Badges.ROWS[index]
		var earned: bool = entry[0] in d.badges
		var ready: bool = earned and entry[0] not in d.claimed
		var status := "可领奖" if ready else ("已领取" if earned else "未达成")
		var palette := Buttons.TEAL if index==badge else (Buttons.HONEY if ready else Buttons.PAPER)
		_button(left,entry[1]+"　 ·　"+status,Rect2(26,72+i*75,568,63),_choose_badge.bind(index),palette)
	for direction in [-1,1]:
		var dest := posmod(group+direction,Badges.GROUPS.size())*4
		_button(left,"上一页" if direction<0 else "下一页",Rect2(24 if direction<0 else 412,382,184,58),_choose_badge.bind(dest))
	_text(left,"%d / %d"%[group+1,Badges.GROUPS.size()],Rect2(210,382,200,58))
	var row: Array = Badges.ROWS[badge]
	var key: String = row[0]
	_text(right,row[1],Rect2(0,12,620,54),32,GREEN)
	_art(right,row[4],Rect2(180,73,260,151))
	var description := _text(right,"",Rect2(32,227,556,90),24)
	description.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	description.text = row[2]
	if key not in d.badges:
		_text(right,Badges.progress(d,key),Rect2(0,317,620,48),23,GREEN)
		_text(right,"达成奖励  ·  %d 星屑"%row[3],Rect2(0,374,620,54),26)
	elif key in d.claimed:
		_text(right,"已领取  ·  %d 星屑"%row[3],Rect2(0,334,620,74),28,GREEN)
	else:
		_button(right,"领取 %d 星屑"%row[3],Rect2(130,343,360,78),_claim_badge,Buttons.HONEY)

func _turn_page(index: int) -> void:
	if tab==6: partner = index*4
	else:
		mail_page = index
		letter = -1
	_render()

func _pager(index: int,count: int) -> void:
	var pages := ceili(count/4.0)
	if pages<=1: return
	for direction in [-1,1]:
		var dest := posmod(index+direction,pages)
		_button(left,"上一页" if direction<0 else "下一页",Rect2(24 if direction<0 else 412,382,184,58),_turn_page.bind(dest))
	_text(left,"%d / %d"%[index+1,pages],Rect2(210,382,200,58))

func _toggle_bond() -> void:
	bond_info = not bond_info
	_render()

func _choose_partner(index: int) -> void:
	bond_info = false
	partner = index
	_render()

func _portrait(index: int,box: Rect2) -> void:
	var id: int = Friends.PEOPLE[index][1]
	if id>=0:
		_art(right,id,box)
		return
	var granny := TextureRect.new()
	granny.texture = Art.Faces.BASE["奶奶"][0]
	granny.position = box.position
	granny.size = box.size
	granny.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	granny.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(granny)

func _paragraph(body: String,box: Rect2) -> void:
	var label := _text(right,"",box,25)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = body

func _partners() -> void:
	var group := partner/4
	var count := Friends.PEOPLE.size()
	var known := 0
	for i in count:
		if Friends.met(i,store.data.ends,checkpoint): known += 1
	_text(left,"伙伴图鉴   ·   已相识 %d / %d"%[known,count],Rect2(0,8,620,58),29,GREEN)
	for i in range(group*4,mini(count,group*4+4)):
		var p: Array = Friends.PEOPLE[i]
		var met := Friends.met(i,store.data.ends,checkpoint)
		var title := "%s　·　%s"%[p[0],p[4]] if met else "第 %d 关　·　尚未相识"%p[2]
		_button(left,title,Rect2(26,72+i%4*75,568,63),_choose_partner.bind(i),Buttons.TEAL if i==partner else Buttons.PAPER,not met)
	_pager(group,count)
	var person: Array = Friends.PEOPLE[partner]
	if not Friends.met(partner,store.data.ends,checkpoint):
		_art(right,7,Rect2(208,78,204,150))
		_text(right,"完成第 %d 关后，再翻开这一页吧。"%person[2],Rect2(0,248,620,76),26,GREEN)
		return
	_text(right,person[0]+"   ·   "+person[4],Rect2(0,10,620,54),31,GREEN)
	_portrait(partner,Rect2(172,65,276,158))
	if partner==0:
		_paragraph(person[5],Rect2(42,224,536,132))
		_button(right,"羊羊的真实照片",Rect2(130,371,360,64),_navigate.bind(3))
		return
	var value: int = store.data.visits.points[partner-1]
	if bond_info:
		_text(right,"每天聊天、合影各 +1，完成对方的委托 +1。",Rect2(0,224,620,44),23,GREEN)
		_text(right,"2 点新对白　·　4 点来信　·　6 点合影姿势",Rect2(0,268,620,44),23)
		_text(right,"任一伙伴达到 8 点，送爪印小包。",Rect2(0,312,620,43),23)
	else:
		_paragraph(person[5],Rect2(42,224,536,132))
	_button(right,"回到介绍" if bond_info else "好感 %d / 8"%value,Rect2(24,371,260,64),_toggle_bond,Buttons.HONEY)
	if person[1]>=0:
		_button(right,"查看伙伴贴纸",Rect2(302,371,295,64),_select.bind(person[1]))
	else:
		_text(right,"第二关 · 双拱桥边",Rect2(302,371,295,64),23,GREEN)

func _read(index: int) -> void:
	var row: Array = store.data.letters[index]
	if store.read_letter(row[0]):
		letter = index
		_ring(1.15)
	_render()

func _letters() -> void:
	var rows: Array = store.data.letters
	var unread := rows.filter(func(row): return not row[2]).size()
	_text(left,"伙伴来信   ·   %d 封未读   /   共 %d 封"%[unread,rows.size()],Rect2(0,8,620,58),28,GREEN)
	for i in range(mail_page*4,mini(rows.size(),mail_page*4+4)):
		var row: Array = rows[i]
		var card: Array = Friends.CARDS[row[0]]
		var title := "%s%s　·　%s"%["" if row[2] else "未读  ",Friends.PEOPLE[card[0]][0],card[1]]
		var palette := Buttons.TEAL if i==letter else (Buttons.PAPER if row[2] else Buttons.HONEY)
		_button(left,title,Rect2(26,72+i%4*75,568,63),_read.bind(i),palette)
	_pager(mail_page,rows.size())
	if not rows:
		_text(left,"信箱里还没有信",Rect2(0,174,620,70),28)
	if letter<0 or letter>=rows.size():
		_art(right,7,Rect2(170,66,280,188))
		_text(right,"点一封信，看看伙伴们的近况吧。" if rows else "每天完成委托，就会收到一张明信片。",Rect2(0,268,620,70),26,GREEN)
		_text(right,"通关和特别成就也会带来新的信件。",Rect2(0,345,620,56),23)
		return
	var entry: Array = rows[letter]
	var id: int = entry[0]
	var message: Array = Friends.CARDS[id]
	var source := "第 %d 关之后"%(id+1) if id<8 else ("每日委托" if id<29 else "特别来信")
	if id>=32: source = "初雪节" if id==46 else "好感来信"
	if entry[1]>0: source += "   ·   "+Time.get_date_string_from_unix_time(entry[1]*86400)
	_text(right,source,Rect2(38,26,390,45),22,GREEN)
	_text(right,message[1],Rect2(38,76,390,62),32)
	_art(right,message[3],Rect2(440,20,142,110))
	_text(right,"羊羊：",Rect2(32,147,108,48),26,GREEN)
	_paragraph(message[2],Rect2(46,194,528,147))
	_text(right,"—— "+Friends.PEOPLE[message[0]][0],Rect2(295,361,264,62),27,GREEN)
	_portrait(message[0],Rect2(202,350,84,84))
