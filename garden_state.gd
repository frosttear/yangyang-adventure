extends RefCounted

# Append only. These values are stored in chapter.save.
enum Stage { INTRO, GATE, LEAF, COVER, OPEN, BOXES, WEDGE, ECHO, WHEEL, PASS,
	HOME, REUNION, LAUNCH, CHASE, FORK, DOCK, PHOTO, END, STACK, FLOW }
const S := Stage
const STARTS := [S.INTRO,S.BOXES,S.WEDGE,S.LAUNCH]
const TITLES := ["第二十一章 · 没有水的港口","第二十二章 · 花园底下也有一座花园",
	"第二十三章 · 回我两下","第二十四章 · 这次一起追"]
const ART := ["garden_gate","garden_fork","garden_dock","garden_cistern","garden_wheel_room",
	"bark_boat","paw_sign","bridge_front","loose_cover","drifting_leaf","float_box","guide",
	"exit_grate","service_lift","knock_pipe","sluice","waterwheel","paddle","jammed_block",
	"wedge","diverter","maple_idle","zaizai_hold","zaizai_run","maple_run","maple_tap","garden_end","seed_closeup"]
const GOALS := [
	"去花园赴约","去水闸边找枫叶","去桥下看看枫叶在听什么","落叶去哪儿了？","钻进检修口",
	"去检修台查查支渠","检查卡住水轮的积木","隔着水帘联系枫叶","想办法让水轮搭桥",
	"到隔墙另一边去","回到地面和伙伴会合","和枫叶会合","等大家站好，一起放船",
	"沿水渠去追红旗","陪小船通过花园岔口","到玻璃房的小码头相聚","看看船舱里有什么","等花开了，就能看见码头了","腾出检修口","让岔口重新有水"]
const GUIDE := [
	"仔仔在镇外的石渠旁等你。","沿着干水沟向右，水闸在积木桥那边。","走近桥拱，看看那片叶子被水带去了哪里。",
	"检查积木拱桥下的木板。","再靠近打开的入口。","墙上有成对的导轨，水池两头都有。|从箱子侧面推，跳到另一边能推回来。导轨下的箱子会随水上浮。|站在箱上敲铜管，注意左边格栅下也有一对导轨。",
	"检修台左边那块积木的缺口里露出一截木头。","敲敲铜片，留意墙另一侧的回应。",
	"木牌和叶板上都留着爪印。|木牌从左到右记录了三种掌印。|叶板走到正上方时敲管停轮，再敲一次继续。停错不会抹去前面的印记。",
	"从停稳的木板上跳到右边石台，再进高处的门。","从格栅往下看，那里也有一对导轨。|格栅下的浮箱能送你上去。|没对准时，敲管退水，从下层检修侧门回池底。站上箱子再敲管。",
	"格栅外，枫叶一直在等你。","走近仔仔按着的小船，拨一下船尾。","沿右岸追过去。船会在分岔口等你。",
	"到花坛左边决定是否转动导流板，再让船出发。可以从浮箱上越过花坛，也可以沿岸慢慢走。",
	"在木码头旁等伙伴们。谁先到都可以。","看一眼小红旗下的船舱。","春天的第一趟航行结束了。",
	"最大的一块只能在右架空着时搬过去。|先让上面三块全都叠在临时架上，再搬最底下那块。|从头开始，最小板先到中间，二号去右边，再把最小板放到二号上。重复这个方法搬小叠板。",
	"先看每架水车的上下左右，哪些方向没有斜板？|左岸的水可以再次流经入口格。下方的水车要先转起来。|两只顶角的斜板向右上斜，其余六块都向右下斜。"]

static func chapter(stage: int) -> int:
	if stage==S.STACK: return 0
	if stage==S.FLOW: return 3
	for i in range(3,0,-1):
		if stage>=STARTS[i]: return i
	return 0

# Two 3-bit rail positions and the water height. A zero byte means a fresh room.
static func boxes(left: int,right: int,water: int) -> int:
	return left | (right<<3) | (water<<6)

static func initial(stage: int) -> int:
	if stage==S.BOXES: return boxes(2,4,0)
	if stage==S.HOME: return boxes(1,6,2)
	if stage==S.WEDGE: return 1
	return 0

static func valid(stage: int,flags: int) -> bool:
	match stage:
		S.LEAF: return flags<=1
		S.STACK: return flags<81
		S.FLOW: return flags<=255
		S.BOXES,S.HOME:
			var left := flags&7
			var right := (flags>>3)&7
			var height := flags>>6
			if height>2 or right>6 or right-left<2: return false
			if stage==S.BOXES: return height==0 or right==6
			return height!=1 or left==1
		S.WEDGE,S.ECHO,S.PASS: return flags<6
		S.WHEEL: return flags<162
		S.FORK: return flags<4
		S.DOCK: return flags<=50
		_: return stage<=S.END and flags==0
