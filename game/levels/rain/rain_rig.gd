extends Control

signal leave(stage: int,data: int)

const R := preload("res://game/levels/rain/rain_state.gd")
const S := R.Stage
const FONT := preload("res://assets/ui/town-ui.otf")
const CREAM := Color("#ffefc9")
const GOLD := Color("#ffcb69")
const DARK := Color("#163439")
const LIGHT := Color("#8ee5eb")
const TOP := Vector2(425,130)
const SPOONS := [TOP,Vector2(230,237),Vector2(620,237)]
const WELLS := [Vector2(126,350),Vector2(327,350),Vector2(522,350),Vector2(723,350)]
const Sound := preload("res://game/levels/garden/garden_sound.gd")
var setting := 0
var count := 0
var hook := 0
var trial := true
var arcade_next := ""
var board: Texture2D
var cast: Texture2D
var props: Texture2D
var stride := 0.0
var facing := 1.0
var gakki_at := 115.0
var last_beat := -1
var message := ""
var buttons: Array[Button] = []
var pouring := false
var phase := 0.0
var hint := 0
var automatic := false
var show_part := -1
var audio := AudioStreamPlayer.new()
var notes := [Sound.sample(false,430),Sound.sample(false,635),Sound.sample(false,285),Sound.sample(false,530)]
var pointer := -1
var clear_time := 0.0

func setup(at: int,data: int,textures: Dictionary) -> void:
	size = Vector2(1280,548)
	trial = at==S.TEST
	setting = data&7
	count = (data>>3)&3 if trial else data>>3
	hook = data>>5 if trial else at-S.DRY
	board = textures.rain_shed
	cast = textures.rain_cast
	props = textures.rain_props
	if count:
		pointer = R.route(setting,count)[-1]
		gakki_at = WELLS[pointer].x-39
	add_child(audio)
	audio.volume_db = -10
	for i in 3:
		_button("",Rect2(SPOONS[i]-Vector2(75,42),Vector2(150,84)),_flip.bind(i),true)
	for i in 4:
		_button("",Rect2(WELLS[i]-Vector2(72,18),Vector2(144,111)),_inspect.bind(i),true)
	_button("放一瓢",Rect2(863,307,175,58),_start.bind(false))
	_button("连续放水",Rect2(1048,307,194,58),_start.bind(true))
	_button("泄水复原",Rect2(863,375,175,58),_drain)
	_button("问 Gakki",Rect2(1048,375,194,58),_help)
	_button("回到猫道" if trial else "去看树根",Rect2(863,438,379,50),_exit)
	_report()

func _button(label: String,r: Rect2,callback: Callable,clear := false) -> void:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.text = label
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",24)
	b.focus_mode = FOCUS_NONE
	for mode in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT if clear else Color("#266260" if mode=="normal" else "#3a7774")
		if mode=="disabled" and not clear: style.bg_color = Color("#687370")
		style.set_corner_radius_all(12)
		if mode=="hover" or mode=="pressed":
			style.set_border_width_all(2)
			style.border_color = GOLD
		b.add_theme_stylebox_override(mode,style)
	b.pressed.connect(callback)
	buttons.append(b)
	add_child(b)

func _failed() -> bool:
	if trial:
		return count>0 and R.route(setting,count)[-1]!=R.ORDER[count-1]
	return not R.fault(R.route(setting,count),hook).is_empty()

func _done() -> bool:
	if trial: return count==3 and Array(R.route(setting,3))==R.ORDER
	if count!=8 or _failed(): return false
	var paths := R.route(setting,8)
	return R.totals(paths.slice(0,4),hook)==[1,1,0,2] and R.totals(paths.slice(4),hook)==[1,1,0,2]

func _refresh() -> void:
	if _done():
		for i in 11: buttons[i].hide()
		var next_button := buttons[11]
		next_button.disabled = false
		next_button.text = "看看窗下" if trial else "跟着雨滴走"
		if not arcade_next.is_empty(): next_button.text = arcade_next
		next_button.position.y = 350
		next_button.size.y = 76
		for mode in ["normal","hover","pressed"]:
			next_button.get_theme_stylebox(mode).bg_color = GOLD if mode=="normal" else CREAM
			next_button.add_theme_color_override("font_color" if mode=="normal" else "font_"+mode+"_color",DARK)
		queue_redraw()
		return
	for i in 3: buttons[i].disabled = pouring
	for i in range(3,7): buttons[i].disabled = pouring
	buttons[7].disabled = pouring or _failed() or _done()
	buttons[8].disabled = buttons[7].disabled
	buttons[9].disabled = not pouring and count==0
	buttons[10].disabled = pouring
	buttons[11].disabled = pouring
	buttons[11].text = "回到猫道" if trial else "去看树根"
	if not arcade_next.is_empty(): buttons[11].text = "换题"
	queue_redraw()

func _report() -> void:
	if _done():
		message = "Gakki「嘘，窗底下又响了。是小鼠在叫咱们吗？」" if trial else "两轮都接住了。树根底下一滴也没漏！"
	elif _failed():
		if trial:
			message = ["顶绳被外沿缠住了。","篷脚还够不到地钩。","水流进了树根。","篷布还压着外沿。"][R.route(setting,count)[-1]]
		else: message = R.fault(R.route(setting,count),hook)
	elif trial:
		message = ["点下方试拉，绳子会自己松开。先拨好铜斗，再放水拉紧。","篷顶撑起来了，外沿能动了。","外沿已经伸出。地钩就在篷脚下。"][count]
	elif hook!=2:
		message = "每轮四瓢。小缸各有进水管，花圃还有一条干沟。点出口查看。"
	elif count==0:
		message = "右缸开闸，左缸关闸。每四瓢缸底排水，闸没关就会倒灌。"
	elif count==4:
		message = "第一轮接好了！铜斗已转回原位，再试一轮。"
	else:
		message = ["左缸落下，闸关了。","右缸落下，闸打开了。","回流水穿过闸门，流进了干沟。","这一瓢直接浇进花圃，不经过闸门。"][pointer]
	_refresh()

func _help() -> void:
	var tips := ["只有流过水的斗才会翻面。","第一瓢和第三瓢，得从哪只下斗出去？","让第一瓢先向左，再向左。第二瓢避开树根。"] if trial else [
		"每四瓢，四个出口各接一次。宽叶能改变回流水的去向。","小缸本来就有水进，花圃却有一条沟还干着。","去树根接线，系在花圃木桩上，再爬折梯回来试水。"]
	if not trial and hook==2:
		tips = ["直通花圃的水不用过闸。想想另外三瓢的先后。","右缸拉开闸，回流水才能通过。过完水再让左缸关闸。","试试先让右缸接水。上斗朝左，左下斗朝右，右下斗朝左。"]
	message = tips[mini(hint,2)]
	hint += 1
	queue_redraw()

func _inspect(i: int) -> void:
	show_part = i
	clear_time = 1.3
	if not trial:
		message = ["左缸接一瓢就满，缸底的绳子把闸拉下。","右缸接一瓢就满，另一头的绳子拉起闸门。","回流水要趁闸开，沿宽叶进第二条沟。" if hook==2 else "回流水落在宽叶上。叶柄系在哪边，水就往哪儿走。","第一条沟直接进水。第二条沟只能靠宽叶引水。"][i]
	elif i==2:
		message = "这里没有绳子。水会沿着旧沟流走。"
	elif R.ORDER.find(i)<count-int(_failed()):
		message = R.OUTLETS[i]+"已经拉紧了，绳子一动也不动。"
	elif _failed():
		message = "绳子卡住了。泄水复原后再试。"
	elif i!=R.ORDER[count]:
		message = "篷脚还够不到地钩。" if i==1 else "篷布压着外沿，拉不动。"
	else:
		message = ["篷顶抬起来了","篷脚碰到地钩了","","外沿伸出来了"][i]+"！一松爪又回去了，得靠水拉紧。"
	_play(i)
	queue_redraw()

func _play(i: int) -> void:
	audio.stream = notes[i]
	audio.play()

func _flip(i: int) -> void:
	if pouring or _done(): return
	if count:
		message = "放水后铜斗会自己翻转。泄水复原后才能重新拨动。"
		queue_redraw()
		return
	show_part = -1
	setting ^= 1<<i
	_play(i)
	_report()

func _drain() -> void:
	pouring = false
	automatic = false
	count = 0
	show_part = -1
	pointer = -1
	gakki_at = 115
	facing = 1.0
	_report()

func _start(auto: bool) -> void:
	if pouring or _failed() or _done(): return
	pouring = true
	automatic = auto
	phase = 0
	show_part = -1
	message = "Gakki「我在下面看着！」" if trial and count==0 else "留意刚才接到水的铜斗。"
	if not trial: message = "四瓢后缸底排水，闸没关就会倒灌。" if hook==2 else "看看回流这一瓢落到了哪里。"
	_refresh()

func _exit() -> void:
	if pouring: return
	if _done():
		leave.emit(S.LEAK if trial else S.RETURN,(setting|(hook<<3)) if trial else 0)
	else:
		leave.emit(S.SHED if trial else S.ROOTS,setting|(hook<<3))

func _process(delta: float) -> void:
	if show_part>=0:
		clear_time -= delta
		if clear_time<=0:
			show_part = -1
			queue_redraw()
	if not pouring: return
	phase += delta
	var beat := 2 if phase>0.56 else 1 if phase>0.17 else 0
	if beat!=last_beat:
		last_beat = beat
		if beat: _play(beat-1)
	var target: float = WELLS[R.route(setting,count+1)[-1]].x-39
	if gakki_at != target:
		facing = signf(target-gakki_at)
		stride += delta
	else:
		stride = 0
	gakki_at = move_toward(gakki_at,target,delta*520)
	if phase>=1.18:
		count += 1
		pointer = R.route(setting,count)[-1]
		_play(pointer)
		pouring = false
		_report()
		if automatic and not _failed() and not _done(): _start(true)
	queue_redraw()

func _word(line: String,x: float,y: float,w: float,point := 22,color := CREAM) -> void:
	draw_string(FONT,Vector2(x,y),line,HORIZONTAL_ALIGNMENT_CENTER,w,point,color)

func _pipe(a: Vector2,b: Vector2,active: bool) -> void:
	draw_line(a,b,Color("#211e1b"),17,true)
	draw_line(a,b,Color("#a07446"),12,true)
	draw_line(a,b,LIGHT if active else Color("#533b34"),6,true)

func _draw() -> void:
	draw_texture_rect(board,Rect2(0,0,1280,548),false)
	draw_rect(Rect2(0,0,1280,548),Color("#12292b50"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#102d31ef")
	panel.set_corner_radius_all(20)
	draw_style_box(panel,Rect2(842,64,422,465))
	var fixed := count-int(_failed())
	if _done():
		_word("雨篷撑好了！" if trial else "分水成功！",854,123,398,34,GOLD)
		_word("三根绳都拉紧了，小鼠的窗不漏雨了。" if trial else "两轮水都接好了，树根是干的。",854,169,398,21,LIGHT)
	else:
		_word("三声雨" if trial else "给雨留一条路",858,103,390,28,GOLD)
		_word("撑开雨篷，替小鼠的窗挡雨" if trial else ("回流时开闸，每轮结束关闸" if hook==2 else "让树根保持干燥，别让床下进水"),854,141,398,24)
		_word("用三瓢水按顺序拉紧三根篷绳" if trial else "每轮左右缸各一瓢，花圃两瓢",854,175,398,23,LIGHT)
	draw_line(Vector2(870,189),Vector2(1236,189),Color("#466362"),2)
	draw_multiline_string(FONT,Vector2(874,221),message,HORIZONTAL_ALIGNMENT_LEFT,360,21,-1,CREAM,TextServer.BREAK_MANDATORY|TextServer.BREAK_GRAPHEME_BOUND)
	var paths := R.route(setting,count)
	var gate := R.sluice(paths)
	var current := R.facing(setting,count)
	var next := R.route(setting,count+1)[-1]
	var branch := next/2
	var progress := minf(1,phase) if pouring else 0.0
	for i in 2:
		_pipe(TOP,SPOONS[i+1],pouring and branch==i and progress>0.17)
	for i in 4:
		_pipe(SPOONS[1+i/2],WELLS[i],pouring and next==i and progress>0.56)
	for i in 3:
		var p: Vector2 = SPOONS[i]
		var right := (current&(1<<i))!=0
		var turned := pouring and ((i==0 and progress>0.32) or (i==branch+1 and progress>0.74))
		var sign_x := 1 if right!=turned else -1
		draw_set_transform(p,sign_x*0.21)
		draw_colored_polygon(PackedVector2Array([Vector2(-56,-13),Vector2(56,-13),Vector2(33,19),Vector2(-33,19)]),Color("#bd7644"))
		draw_line(Vector2(-55,-13),Vector2(55,-13),GOLD,5,true)
		draw_circle(Vector2.ZERO,9,DARK)
		draw_circle(Vector2.ZERO,5,GOLD)
		draw_set_transform(Vector2.ZERO)
		var arrow := p+Vector2(sign_x*62,14)
		draw_colored_polygon(PackedVector2Array([arrow+Vector2(12*sign_x,5),
			arrow+Vector2(-9*sign_x,-14),arrow+Vector2(-9*sign_x,14)]),GOLD)
	if pouring:
		var mid: Vector2 = SPOONS[branch+1]
		var pos := Vector2(425,45).lerp(TOP,minf(1,progress/0.17))
		if progress>=0.17: pos = TOP.lerp(mid,(progress-0.17)/0.39)
		if progress>=0.56: pos = mid.lerp(WELLS[next],(progress-0.56)/0.44)
		draw_circle(pos,13,LIGHT)
		draw_circle(pos-Vector2(4,4),4,Color.WHITE)
	# Empty the measuring tubes only after a complete cycle has been visible.
	var sample := paths.slice(4) if count>4 else paths
	var totals := R.totals(sample,0 if trial else hook)
	for i in 4:
		var p: Vector2 = WELLS[i]
		if i==show_part: p.y += 11
		draw_style_box(panel,Rect2(p.x-77,p.y-6,154,96))
		if i!=2:
			draw_texture_rect_region(props,Rect2(p.x-72,p.y+4,36,42),R.BUCKET)
		var label: String = R.OUTLETS[i] if trial else ["左缸","右缸","回流","花圃"][i]
		_word(label,p.x-71,p.y+29,142,23,GOLD if i==show_part else CREAM)
		if trial:
			var secured := i!=2 and R.ORDER.find(i)<fixed
			var status := "已拉紧" if secured else ("未拉紧" if i!=2 else "排水沟")
			if _failed() and pointer==i: status = "漏水" if i==2 else "拉不动"
			_word(status,p.x-71,p.y+60,142,21,LIGHT if secured else GOLD)
			if i!=2:
				var selected := i==show_part
				draw_line(p+Vector2(0,86),Vector2(425,477),GOLD if selected else Color("#dac18b"),5 if selected else 2,true)
			continue
		for j in totals[i]:
			draw_circle(p+Vector2((j-(totals[i]-1)*0.5)*26,58),10,LIGHT)
		if hook==2 and i==2:
			_word("闸已开" if gate else "闸已关",p.x-70,p.y+78,140,19,LIGHT if gate else GOLD)
		if i!=2:
			for j in (2 if i==3 else 1):
				draw_line(p+Vector2(-14,75+j*5),p+Vector2(14,75+j*5),GOLD,2)
	if not trial and hook:
		var redirected := Vector2(327 if hook==1 else 723,440)
		_pipe(Vector2(522,440),redirected,hook==1 or gate)
		if pouring and next==2 and phase>=0.88 and (hook==1 or gate):
			draw_circle(Vector2(522,440).lerp(redirected,(phase-0.88)/0.3),11,LIGHT)
	if not trial:
		_word("第二轮" if count>4 or (count==4 and pouring) else "第一轮",443,486,158,22,GOLD)
		if hook==2:
			_word("左缸关闸",45,482,162,21,CREAM)
			_word("右缸开闸",246,482,162,21,CREAM)
			_word("直通花圃",642,482,162,21,CREAM)
			var bar := Vector2(619,421 if gate else 440)
			draw_line(bar-Vector2(0,14),bar+Vector2(0,14),GOLD,7,true)
	draw_style_box(panel,Rect2(19,17,280,58))
	_word("已拉紧 %d / 3 根绳" % fixed if trial else "第 %d / 8 瓢" % count,22,56,270,24)
	_word(" · ".join(_trace(paths)),14,526,810,20)
	if trial:
		var preview := show_part if fixed<3 and not _failed() and show_part==R.ORDER[fixed] else -1
		var height := 28 if fixed>=1 or preview==0 else 5
		var width := 122 if fixed>=2 or preview==3 else 44
		var tip := Vector2(425+width,482-height+18)
		draw_texture_rect_region(props,Rect2(361,446-height,101+width*0.36,40+height),R.AWNING)
		draw_line(Vector2(425,482),Vector2(425,482-height),CREAM,5)
		draw_line(Vector2(425,482-height),tip,LIGHT,10,true)
		draw_line(tip,Vector2(tip.x,484 if fixed==3 or preview==1 else tip.y+5),GOLD,4)
	if trial:
		for y in range(325,462,24):
			draw_line(Vector2(14,y),Vector2(47,y),Color("#ce9363"),6)
		for x in [13,48]: draw_line(Vector2(x,310),Vector2(x,478),Color("#92613f"),6)
		var jump := 48*sin(clampf(phase,0,1)*PI) if pouring and count==0 else 0.0
		var frame := 4 if pointer>=0 or pouring else 18
		if pouring and stride>0: frame = 12+int(stride*12)%6
		var src := R.gakki_frame(frame)
		var x := lerpf(gakki_at,62,clampf(jump/48,0,1))
		draw_set_transform(Vector2(x,488-jump),0,Vector2(facing,1))
		draw_texture_rect_region(cast,Rect2(-42,-84,84,84),src)
		draw_set_transform(Vector2.ZERO)
	if pointer>=0:
		var at: Vector2 = WELLS[pointer]
		draw_arc(at+Vector2(0,40),61,0,TAU,48,GOLD,3,true)

func _trace(paths: PackedInt32Array) -> PackedStringArray:
	var line := PackedStringArray()
	var actual := R.delivered(paths,hook) if not trial else paths
	for i in paths.size():
		var p := paths[i]
		if trial: line.append(R.OUTLETS[p])
		elif p==2: line.append(["漏水","引入右缸","漏水","引入花圃"][actual[i]])
		else: line.append(["左缸","右缸","","花圃"][p])
	return line
