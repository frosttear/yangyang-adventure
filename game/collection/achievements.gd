extends RefCounted

const Save := preload("res://game/core/chapter_save.gd")
const Catalog := preload("res://game/collection/catalog.gd")
const GROUPS := ["旅途上篇","旅途下篇","特别时刻","每日委托","收藏足迹"]
# Permanent save key, title, condition, stardust, illustration.
const ROWS := [
	["market","开张啦","完成第一关，和伙伴们一起吃点心。",10,4],
	["bridge","照片外的朋友","完成第二关，让水獭叔叔也站进合照。",10,10],
	["post","寄给明年的我","完成第三关，寄出冬天的心愿。",10,25],
	["theatre","掌声响起来","完成第四关，陪小鼠演完这场戏。",10,26],
	["tide","听见潮声","完成第五关，点亮回程的光。",15,83],
	["garden","小船靠岸","完成第六关，送树皮船抵达港口。",15,58],
	["rain","雨停了","完成第七关，和 Gakki 一起守住小鼠的窗。",15,68],
	["winter","初雪的约定","完成第八关，和大家拍下全家福。",30,80],
	["bell","小镇第一声钟响","在石板集市敲响开张铃。",5,0],
	["credits","晚安，羊羊","依次翻过演出表和致谢，看到「感谢游玩」。",15,80],
	["box","一步不多","在乐园或委托中以最少推动次数完成推箱子。",20,2],
	["tower","稳稳当当","在乐园或委托中以最少步数完成汉诺塔。",20,81],
	["letter","收到第一封信","完成一次每日委托。",5,7],
	["solo","我自己想到了","不使用提示完成一次每日委托。",10,82],
	["sunday","两件事都办好了","完成仔仔的周日双题委托。",15,57],
	["week","一周的约定","同一周内，周一到周日每天都完成委托。",30,25],
	["page","一页小故事","集齐任意一页贴纸，解锁小故事。",15,7],
	["friends","老朋友","收齐喝喝、黑黑、兮兮、水獭、仔仔、枫叶和 Gakki 的贴纸。",25,68],
	["closet","今天穿什么","收齐围巾、方巾、领结和头饰。",30,97],
	["photos","羊羊的相册","收齐全部 6 张真实照片。",50,80]
]
const FRIENDS := [15,16,17,18,57,58,68]

static func valid(d: Dictionary) -> bool:
	for field in ["badges","claimed"]:
		if not d[field] is Array or d[field].size()>ROWS.size(): return false
		var seen := {}
		for key in d[field]:
			if not key is String or seen.has(key): return false
			if not ROWS.any(func(row): return row[0]==key): return false
			if field=="claimed" and key not in d.badges: return false
			seen[key] = true
	return true

static func count_items(items: Array,ids: Array) -> int:
	var count := 0
	for item in ids:
		if item in items: count += 1
	return count

static func best_week(scores: Array) -> int:
	var weeks := {}
	var best := 0
	for row in scores:
		var week := (int(row[0])+3)/7
		weeks[week] = weeks.get(week,0)+1
		best = maxi(best,weeks[week])
	return best

static func update(d: Dictionary,ends: int,bell: bool) -> void:
	var keys := []
	for i in ends: keys.append(ROWS[i][0])
	if bell or ends>0: keys.append("bell")
	if d.scores:
		keys.append("letter")
		if d.scores.any(func(row): return row[1]>=0): keys.append("solo")
		if d.scores.any(func(row): return (row[0]+3)%7==6): keys.append("sunday")
		if best_week(d.scores)==7: keys.append("week")
	for page in 9:
		var ids := Catalog.page_ids(page)
		if count_items(d.items,ids)==ids.size():
			keys.append("page")
			break
	if count_items(d.items,FRIENDS)==FRIENDS.size(): keys.append("friends")
	if count_items(d.items,range(84,100))==16: keys.append("closet")
	if count_items(d.items,range(100,106))==6: keys.append("photos")
	for key in keys:
		if key not in d.badges: d.badges.append(key)

static func progress(d: Dictionary,key: String) -> String:
	match key:
		"week": return "最佳一周  %d / 7 天"%best_week(d.scores)
		"friends": return "已收集  %d / 7 位"%count_items(d.items,FRIENDS)
		"closet": return "已收集  %d / 16 件"%count_items(d.items,range(84,100))
		"photos": return "已收集  %d / 6 张"%count_items(d.items,range(100,106))
	return "尚未达成"
