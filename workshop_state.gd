extends RefCounted

enum Stage { INTRO, CAMERA, FLASH, BLADE, AXLE, RING, CLUES, CAST, STRING, KEY,
	ROLL, COMPARE, CRANK, TRACE, PROJECT, MOUSE, RIDE, PLATES, OUTSIDE, INSERT,
	ALIGN, LATCH, WELCOME, END }
const S := Stage
const STARTS := [S.INTRO,S.CLUES,S.ROLL,S.PLATES]
const TITLES := ["第十三章 · 玻璃上的第五枚爪印","第十四章 · 会撒谎的镜子","第十五章 · 追着一块奶酪走","第十六章 · 从里面开门"]
const ART := ["details","friends","trinkets","ws_hall","ws_props","ws_projection","ws_cart","flash","practice","players","mechanics","workshop_end"]
const ORDER := ["猫","鱼","兔","鸟"]
const ROUTE := ["麦穗","杯","线轴","方块","奶酪"]
const GOALS := [
	"去弹弹工坊赴约。","找老相机，拍下门闩落下时的前厅。","对照闪光前后，找出五处变化。",
	"风车少了一片叶子。它掉到哪儿了？","叶片根部有个方孔。","风车补好了，木马尾巴下露出一个拉环。",
	"前厅和道具间各有线索。试着还原纸偶的出场顺序。","让四只纸偶按彩排顺序登台。",
	"小鸟带来一根线。抽屉的把手去哪儿了？","带着钥匙和描图片去蓝门后面。",
	"找找工作台上留下的排练照。","对比两张排练照，找出七处变化。","找出绞盘牵动的两件布景。",
	"根据排练记录，还原小老鼠经过五处印记的顺序。","把描图片装进放映机。","光点停在右侧墙脚。","带上鼠偶，搭布景车回前厅。",
	"伙伴们都站好了，试试最后一块踏板。","门外还有谁？","戏台中央有一个比猫爪还小的孔。",
	"把门影和墙上的痕迹对齐。","再拉一次木马的拉环。","小老鼠进来了！回到自己的踏板上。",""]
static func chapter(s: int) -> int:
	return STARTS.bsearch(s,false)-1

# One byte stores progress inside each stage. The 24 cast permutations
# occupy the upper five bits, the three discovered clues the lower bits.
static func cast_order(code: int) -> Array:
	var pool := [2,3,1,0]
	var result := []
	code = (code >> 3) % 24
	while pool:
		result.append(pool.pop_at(code % pool.size()))
		code /= pool.size()+1
	return result

static func encode(order: Array, clues: int) -> int:
	var pool := [2,3,1,0]
	var scale := 8
	var code := clues & 7
	for item in order:
		code += pool.find(item)*scale
		scale *= pool.size()
		pool.erase(item)
	return code

# The flour mark anchors the strip. Keep the six legacy prefix codes first.
static func trace_paths() -> Array:
	var paths := [[],[0],[0,1],[0,1,2],[0,1,2,3],[0,1,2,3,4]]
	var index := 1
	while index < paths.size():
		var path: Array = paths[index]
		for mark in range(1,5):
			if mark not in path and not paths.has(path+[mark]):
				paths.append(path+[mark])
		index += 1
	return paths
