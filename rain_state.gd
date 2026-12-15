extends RefCounted

# Stable ids stored in chapter.save. The last three trials share the same rig.
enum Stage { INTRO, LANE, TRAIL, REVEAL, COIL, TAG, TIED, CROSS, WINCH, SHED, TEST,
	LEAK, ROOTS, DRY, JAR, FLOWERS, RETURN, END }
const S := Stage
const STARTS := [S.INTRO,S.REVEAL,S.SHED,S.LEAK]
const TITLES := ["第二十五章 · 比雨快一步","第二十六章 · 过不去的绳卷",
	"第二十七章 · 三声雨","第二十八章 · 给雨留一条路"]
const ART := ["rain_lane","rain_tree","rain_shed","rain_cast","rain_reveal","rain_end","rain_props"]
const GOALS := ["看看花架","花架上的撑杆去哪儿了？","跟着白尾尖去树屋","看看小鼠的窗户",
	"试着把绳子送到缺桥对面","看看刚才穿过树洞的东西","怎样把篷绳送过缺桥？",
	"粗绳卷过不了树洞","绳头还留在这边","沿上层的折梯去分水棚","用三瓢水拉紧三根篷绳",
	"听听小鼠床下的声音","查清回流水的去处","让水路自己循环","让水路自己循环","让水路自己循环",
	"把撑杆带回码头","雨停了"]
const GUIDES := ["三朵小花是仔仔画的。","铜斗在右边。也能从花架左侧借两级木台跳上横梁，看看叶背。",
	"往右走到树屋下，留意窗边的敲击。","看看窗外撑着油布的竹竿。","去左岸找狐狸。绕行时留意绳子上的红结。",
	"大绳卷过不去，标签却跟着风穿过去了。","标签能过去，绳卷过不去。|让细线牵着别的东西一起走。|在绳卷旁系好绳头，再回到狐狸身边。","让狐狸先带着线钻过树杈。",
	"卷轴和树槽不在同一条线上。|从左岸跳下去，沿树根走，借右边两级木台上岸。|想让线从顶缝出来，就站到卷轴上方的木台提线。","走到右上方的折梯，也可以先看看下层野花和旧钉。",
	"水落在树根会流走，落到另外三处才会拉动篷绳。顺序对了，雨篷才能撑开。|点下方的出口试拉篷绳。每一瓢只会翻动它经过的斗。","窗下的积水从哪儿来？",
	"下层野花旁能看到树槽出口。|接住线头，在折梯旁选挂点，再去上层试水。",
	"四瓢后看浮珠。只调斗向，落点总数会变吗？","小缸的水痕只有一道。看看花圃的两条引水沟。",
	"连续放八瓢，让两个周期都保持平衡。","仔仔也有事想请狐狸帮忙。","初雪时再去驿站。"]

static func chapter(at: int) -> int:
	for i in range(3,0,-1):
		if at>=STARTS[i]: return i
	return 0

static func initial(at: int) -> int:
	return 4 if at==S.LEAK else 0

# From left to right the four outlets are roof, foot, drain, eave.
const ORDER := [0,3,1]
const OUTLETS := ["篷顶","篷脚","树根","外沿"]
static func route(setting: int,count: int) -> PackedInt32Array:
	var paths := PackedInt32Array()
	for i in count:
		var branch := setting&1
		var mask := 2<<branch
		paths.append(2*branch+int((setting&mask)!=0))
		setting ^= 1|mask
	return paths

static func facing(setting: int,count: int) -> int:
	for path in route(setting,count): setting ^= 1|(2<<(path/2))
	return setting

static func totals(paths: PackedInt32Array,hook: int) -> Array[int]:
	var counts: Array[int] = [0,0,0,0]
	for path in paths:
		var outlet: int = [2,1,3][hook] if path==2 else path
		counts[outlet] += 1
	return counts

static func valid(at: int,data: int) -> bool:
	match at:
		S.LANE,S.TRAIL: return data<4
		S.SHED,S.LEAK,S.ROOTS: return data<32
		S.TEST: return data<128
		S.DRY,S.JAR,S.FLOWERS: return data<72
		_: return at<=S.END and data==0


# Regions share a single alpha atlas in the web edition.
const BRANCH := Rect2(2,17,1248,239)
const BEAM := Rect2(0,302,1254,248)
const STEP := Rect2(0,593,430,282)
const BUCKET := Rect2(489,555,280,327)
const SPOOL := Rect2(885,587,363,294)
const POLES := Rect2(1,987,411,148)
const WINCH := Rect2(428,918,402,291)
const AWNING := Rect2(838,906,416,312)
