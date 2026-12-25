extends RefCounted

# IDs are permanent. Pages and display names may change independently.
const PAGES := ["石板集市","双拱桥边","雪坡驿站","弹弹工坊","潮汐窗","积木花园","雨夜树屋","初雪聚会","羊羊日常","围巾衣架","领结与花冠","帽饰与背包","镜头里的羊羊","小衣橱"]
const RANK := ["C 普通","R 稀有","SR 史诗","SSR 传说","UR 典藏"]
const INK := ["#5b534b","#235e96","#744398","#94530b","#aa335b"]
const TINT := ["#ede6d8","#cce9fb","#ebd9ff","#ffe093","#ffd5dd"]
const NAMES := [
	"开张铃","红苹果","木箱","蓝窗","烤点心","熊猫摊主","围裙小熊","邀请函","屋顶上的风","灯火集市",
	"木浮桥","三猫合照","水路图","小渡口","灯塔","喝喝","黑黑","兮兮","水獭叔叔","多洗一张",
	"雪坡","小包裹","邮局","麻绳","信封","邮差兔","小鼠","雪花窗","小木牌","寄给明年",
	"木马","布景车","钟针","马尾","排练照","猫纸偶","兔纸偶","鱼纸偶","鸟纸偶","幕布打开",
	"太阳窗片","菱形窗片","月亮窗片","花窗片","小星星","潮汐瓶","小浮标","哥哥","妹妹","退潮时分",
	"小木楔","枫叶","树皮船","浮箱","桨叶","水车","爪印木牌","仔仔","窗边的枫叶","三颗种子",
	"铜斗","线轴卷","撑杆","木凳","绞盘","雨篷","小鼠","树屋","Gakki","雨过天晴",
	"松果","纽扣","红线","小铃","小松树","月亮","小鼠的围巾","铜把手","去年那封信","全家福",
	"舔舔爪","轻轻拨爪","踏着风","轻轻一跃",
	"莓果围巾","青草围巾","柠檬围巾","海盐围巾","丁香方巾","晚霞方巾","松石方巾","星夜方巾",
	"蜜糖领结","樱桃领结","薄荷领结","晴空领结","雏菊花冠","紫藤花冠","月光王冠","太阳王冠",
	"闪亮的奖杯","午安，小爪子","睁开眼睛","绿垫上的梦","睡个午觉","猫抓盆里的夜晚",
	"樱桃贝雷帽","海蓝水手帽","雏菊发箍","星月发箍","栗子挎包","青苔背包","邮差背包","星夜行囊","爪印小包","初雪背包",
	"海风条纹衫","草莓针织衫","雏菊马甲","星月斗篷"]
const SHORTS := [
	"小熊收摊时，篮底还剩一只苹果。仔仔刚想拿，小熊把它切成了两半。「另一半给楼上那位。今天的钟，是谁敲的呀？」",
	"水獭挨个儿问谁要照片。数到四，喝喝把他的爪子也举了起来。后来，桥边的相馆里多了一张五个朋友的合影。",
	"兔子收好最后一封信，一摸口袋，还有一张空邮票。他把邮票贴在自己的信封上，写了四个字，明年再拆。",
	"小鼠第一次谢幕时，台下空荡荡的。忽然，四只爪子从幕布底下钻出来，拍得比满屋子的人还响。",
	"妹妹把一枚贝壳搁在窗台。哥哥敲了两下，贝壳里也响了两下。羊羊凑过去一听，妹妹就在窗子另一头偷笑。",
	"仔仔把三颗种子种成一排。第二天，枫叶带着小凳子来了。「我坐这儿等花开。你去吃早饭吧。」",
	"Gakki 寄来一张明信片。上面只有三个字，没漏雨。翻到背面，小鼠画了一张干干爽爽的小床，床底下还塞着一把伞。",
	"拍完合照，大家找了好久才找到羊羊。椅垫上鼓着一小块，尾巴尖露在外头。谁也没叫醒它。",
	"今天不用赶路。羊羊把两只前爪洗得干干净净，又把尾巴从头到尾梳了一遍。窗外刚好起风，正适合再睡一觉。"]
const PHOTO_NOTES := ["星星归谁？羊羊决定先咬一口。","趁它睡着，数数小肉垫。","刚睡醒，耳朵先听见了快门。","这个位置，今天也给羊羊留着。","屋里安静下来，呼噜声就响了。","小小的猫抓盆，刚好装下一只羊羊。"]
const WEAR := 84
const PHOTOS := 100
const GIFTS := [114,115]
const CLOTHES := 116
const COUNT := 120
const SLOTS := ["颈饰","头饰","帽饰","背包","衣服"]

static func slot(id: int) -> int:
	if id>=WEAR and id<PHOTOS: return 0 if id<96 else 1
	if id>=CLOTHES and id<COUNT: return 4
	if id>=106 and id<CLOTHES: return 2 if id<110 else 3
	return -1

static func slot_ids(part: int) -> Array:
	return range(WEAR,COUNT).filter(func(id): return slot(id)==part)

static func fitted(outfit: Array, id: int) -> Array:
	var result := outfit.filter(func(other): return slot(other)!=slot(id))
	result.append(id)
	return result

static func page_ids(page: int) -> Array:
	if page<8: return range(page*10,page*10+10)
	return [range(80,84),range(84,92),range(92,100),range(106,CLOTHES),range(100,106),range(CLOTHES,COUNT)][page-8]

static func page_of(id: int) -> int:
	if id<80: return id/10
	if id<WEAR: return 8
	if id<PHOTOS: return 9+(id-WEAR)/8
	if id>=CLOTHES: return 13
	return 11 if id>=106 else 12

static func rank(id: int) -> int:
	if id>=106: return [0,1,2,3,0,1,2,4,3,3,0,1,2,3][id-106]
	if id>=PHOTOS: return 4
	if id>=WEAR: return [0,0,0,0,1,1,2,2,0,0,1,1,2,2,3,4][id-WEAR]
	if id>=80: return 2
	return [0,0,0,0,0,1,1,1,2,3][id%10]
