extends RefCounted

enum Stage { INTRO, KNOCK, CLEAN, FIRST, OUT, FIND, INSTALL, SECOND, FOLLOW, TRACK,
	POOL, BACK, RETURN, TURN, THIRD, TAKE, CARRY, SHORE, ALIGN, CROSS, END, FIT, TRAIL }
const S := Stage
const STARTS := [S.INTRO,S.OUT,S.POOL,S.TAKE]
const TITLES := ["第十七章 · 雾里的浮标","第十八章 · 一拨两响","第十九章 · 留给回程的光","第二十章 · 走过的路"]
const WINDOWS := [S.FIRST,S.SECOND,S.THIRD]
const ART := ["tower","reef","pool","knock","siblings","brother","sister","babies","tracks",
	"brass","sun","diamond","moon","flower","star","heart","spring","trough","shard",
	"frost","buoy","stones","tide_end","otter_walk"]
const GOALS := [
	"听听灯塔下层的声音","找到敲窗的小家伙","擦净窗上的盐霜","点亮雾里的浮标",
	"去塔外看看浮标照亮了什么","找回四枚铜簧","把铜簧装回潮汐窗","用四枚铜簧点亮五盏灯",
	"雾散了，妹妹在哪儿？","沿着蟹足迹走向潮池","问问妹妹为什么还没回来",
	"回礁滩，替小蟹们照亮回程","穿过礁滩回灯塔","能给两岸都留一盏灯吗？","把来路和回路一起照亮",
	"看看回收槽里落下了什么","带着刻片去塔外","把刻片带回潮池","让刻片上的足迹与倒影重合",
	"让三只小蟹都能过岸","小蟹们都到家了","让四枚铜簧归位","辨认通往潮池的足迹"]
const GUIDES := [
	"旋梯下面传来两声轻响。","靠近大窗，听听是谁在敲玻璃。","沿窗面滑动，或逐块点去白霜。","三片同图案连成一线就能透光。按住第二片可以预览。",
	"从窗户右边的拱门出去。","找找两岸和水中的石阶。靠近闪光的铜簧再拾起。","从礁滩左端的门回塔，检查大窗。","铜簧是在拨动时松开的。窗片自己落下时呢？|按住相邻窗片预览，留意下一波。|找一次能接连点亮两盏灯的交换，注意光序。",
	"穿过右侧拱门。","顺着浮标下新露出的浅滩，到最右边的礁台。","在水边听妹妹说话。","沿左岸退回礁滩。",
	"逆着足迹走回左边的木门。","靠近大窗，水獭把两排灯接在了一起。","第一步相同的光，可能留下不同的窗片。试着预览下一步。",
	"窗台下的长铜槽响了一声。","从右边的拱门出去。","越过礁滩，走到最右侧。","脚印之间的空隙一样宽吗？|比较左右的间距，翻面后再将三处反光对齐。",
	"水里哪几处和刻片上的脚印相合？|只有反光的石阶能承重。|落在最后一块的铜簧上，等最后一只小蟹走完。","水獭拍下了回家的路。",
	"中间那道刻度最小。|哪两枚铜簧加起来只有三圈？|从左到右是三、二、一、四圈。",
	"岸边记的是整行或整列，包括已经留下的脚印。|数字相同也可能走不通。先找不能分岔的地方。|从上往下，第三行补第二格，第四行补第四格，末行补第二、三格。"]

static func chapter(stage: int) -> int:
	if stage==S.FIT: return 1
	if stage==S.TRAIL: return 2
	for i in range(3,0,-1):
		if stage>=STARTS[i]: return i
	return 0
