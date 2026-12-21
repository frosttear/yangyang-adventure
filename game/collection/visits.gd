extends RefCounted

const Friends := preload("res://game/collection/companions.gd")
const Catalog := preload("res://game/collection/catalog.gd")
const SENDERS := [6,9,5,11,2,14,1]
const PLACES := ["","集市入口","阁楼","点心摊","集市木箱旁","集市拱门","苹果摊","双拱桥畔","双拱桥畔","双拱桥畔","渡口","灯塔","潮汐塔","潮汐塔","雨夜花巷"]
const INVITES := ["小镇寄来的第一封信，记得拆呀。","给你留了块点心，趁热来呀！","我在阁楼晒太阳，还空着半边。","今天的馅儿，想请你先尝尝。","经过木箱时，记得往下看一眼！","陪我送趟信吧，路上有花开了。","这筐苹果里有一颗长得像你。","桥边风大，我的领巾都吹歪了。","我给你占了个看水车的好位置。","从桥上能看见几座风车？","我在渡口等你，茶刚泡好。","今天换你来掌镜，怎么样？","我敲了个新调子，来听听？","猜猜我哥今天敲错了几回？","雨停了，陪我去花巷走走？"]
const SETS := [
	["莓果派对",84,96,106,110],
	["林间来信",85,97,108,111],
	["晴日出航",95,99,107,112],
	["月下旅行",91,98,109,113]]
const LINES := ["","你可算来了！我给你留了块没沾糖的。","这儿暖和，给你挪个窝。","嘘，锅底那块脆的，归你。","我在这儿！你往下看一点。","今天没信。就想找你走走。","给，刚擦亮的。瞧，能照见咱俩！","今天换你挥爪，我来数到三。","我把包放这儿。你靠着睡吧。","罗盘借你。等你回来，讲讲路上看见了什么？","灯还亮着呢，慢慢走。","这次你按快门，我也想挤进去。","猜猜这次我敲几下？","听，我哥又在叫我了。一起去？","我正要去找你。走吧，今天我请客！"]
const FRESH := {"week":-1,"host":0,"tasks":0,"paid":false,"sets":0,"ad":-1,"winter":-1,
	"points":[0,0,0,0,0,0,0,0,0,0,0,0,0,0],
	"talk":[-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1],
	"pose":[-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]}

static func valid(v) -> bool:
	if not v is Dictionary or v.size()!=FRESH.size() or not v.has_all(FRESH.keys()) or not v.paid is bool: return false
	for key in ["points","talk","pose"]:
		if not v[key] is Array or v[key].size()!=14: return false
		for i in 14:
			var n = v[key][i]
			if not _number(n,0 if key=="points" else -1,8 if key=="points" else 9999999): return false
			v[key][i] = int(n)
	for key in ["week","host","tasks","sets","ad","winter"]:
		var high := 14 if key=="host" else (15 if key in ["tasks","sets"] else 9999999)
		if not _number(v[key],0 if high<=15 else -1,high): return false
		v[key] = int(v[key])
	return not v.paid or v.tasks==15

static func _number(n,low: int,high: int) -> bool:
	return (n is int or n is float) and n>=low and n<=high and int(n)==n

static func partner(name: String) -> int:
	if name=="水獭": return 11
	for i in range(1,Friends.PEOPLE.size()):
		if Friends.PEOPLE[i][0]==name: return i
	return 0

static func week(day: int) -> int:
	return (day+3)/7

static func prepare(d: Dictionary, day: int) -> void:
	var v: Dictionary = d.visits
	if week(day)<=v.week: return
	v.week = week(day)
	v.paid = false
	v.tasks = 0
	var known := []
	for i in range(1,Friends.PEOPLE.size()):
		if d.ends>=Friends.PEOPLE[i][2]: known.append(i)
	v.host = known[v.week%known.size()] if known else 0
	if not v.host: v.tasks = 8
	# Existing saves may already have played this week.
	if d.scores and week(d.scores[0][0])==v.week: v.tasks |= 1
	if v.host and d.wins>=0 and week(d.wins)==v.week: v.tasks |= 2
	if not v.host and d.daily>=0 and week(d.daily)==v.week: v.tasks |= 2

static func gift(d: Dictionary, id: int) -> void:
	if id not in d.items:
		d.items.append(id)
		d.new.append(id)

static func bond(d: Dictionary, who: int, day: int, amount := 1) -> void:
	if who<=0: return
	var points: Array = d.visits.points
	var old: int = points[who-1]
	points[who-1] = mini(8,old+amount)
	if old<4 and points[who-1]>=4: Friends.deliver(d,31+who,day)
	if points[who-1]==8: gift(d,114)

static func winter(day: int) -> int:
	var date := Time.get_date_dict_from_unix_time(day*86400)
	if date.month==12 and date.day>=21: return date.year
	if date.month==1 and date.day==1: return date.year-1
	return -1

static func daily(d: Dictionary, day: int) -> void:
	prepare(d,day)
	if d.visits.week!=week(day): return
	d.visits.tasks |= 1
	bond(d,SENDERS[(day+3)%7],day)
	var year := winter(day)
	if year>d.visits.winter:
		d.visits.winter = year
		gift(d,115)
		Friends.deliver(d,46,day)

static func mark(d: Dictionary, key: String, day: int, who := 0) -> bool:
	prepare(d,day)
	var v: Dictionary = d.visits
	if v.week!=week(day): return false
	var before: int = v.tasks
	match key:
		"win":
			if v.host: v.tasks |= 2
		"open":
			if not v.host: v.tasks |= 2
		"read":
			if not v.host: v.tasks |= 4
		"wear":
			if v.host: v.tasks |= 8
		"talk","pose":
			if who<1 or who>14 or day<=v[key][who-1]: return false
			v[key][who-1] = day
			bond(d,who,day)
			if who==v.host: v.tasks |= 4 if key=="talk" else 8
			return true
		_: return false
	return before!=v.tasks

static func complete_set(d: Dictionary, index: int) -> bool:
	if index<0 or index>=SETS.size(): return false
	for id in SETS[index].slice(1):
		if id not in d.items: return false
	return true
