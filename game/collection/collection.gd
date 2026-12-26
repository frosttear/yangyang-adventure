extends RefCounted

const Platform := preload("res://game/platform/platform.gd")
const Catalog := preload("res://game/collection/catalog.gd")
const Memories := preload("res://game/core/memories.gd")
const PATH := "user://collection-v1.json"
const PITY := [10,50,100]
const DUST := [2,5,12,30,60]
const COST := [10,25,60,150,300]
const PACKS := ["牛皮纸包裹","蓝色邮包","金色礼盒"]
const SIZES := [1,3,5]
const MILESTONES := [10,30,60,90,106]
const Badges := preload("res://game/collection/achievements.gd")
const Friends := preload("res://game/collection/companions.gd")
const Visits := preload("res://game/collection/visits.gd")
const FRESH := {"calendar":{},"starter":false,"park":0,"classic":0,"visits":Visits.FRESH,"letters":[],"badges":[],"claimed":[],"new":[],"milestones":0,"scores":[],"v":1,"items":[],"stars":0,"wear":-1,"outfit":[],"pity":[0,0,0],"daily":-1,"wins":-1,"week":-1,"days":0,"blue":1,"gold":0,"ends":0,"latest":[]}
var data := FRESH.duplicate(true)
var error := ""
var rng := RandomNumberGenerator.new()

static func today() -> int:
	# All hosts reset at midnight in the town (UTC+8).
	return floori((Time.get_unix_time_from_system()+28800)/86400)

static func week_of(day: int) -> int:
	return (day+3)/7

static func _integer(n, lo: int, hi: int) -> bool:
	return (n is float or n is int) and n>=lo and n<=hi and int(n)==n

static func _valid(d) -> bool:
	if not d is Dictionary: return false
	if not d.has("calendar"): d.calendar = {}
	if not d.calendar is Dictionary: return false
	for key in d.calendar:
		if not key is String or not key.is_valid_int() or not _integer(d.calendar[key],0,2147483647): return false
		d.calendar[key] = int(d.calendar[key])
	if not d.has("starter"): d.starter = false
	if not d.starter is bool: return false
	if not d.has("park") and not d.has("classic"):
		d.park = 0
		d.classic = 0
	if not _integer(d.get("park"),0,100000000) or not _integer(d.get("classic"),0,int(d.park)): return false
	d.park = int(d.park)
	d.classic = int(d.classic)
	if not d.has("visits"): d.visits = Visits.FRESH.duplicate(true)
	if not Visits.valid(d.visits): return false
	var legacy: bool = not d.has("letters")
	for key in ["letters","new","milestones","scores","badges","claimed"]:
		if not d.has(key): d[key] = 0 if key=="milestones" else []
	if not d.has("outfit") and d.has("wear"):
		d.outfit = [] if d.wear==-1 else [d.wear]
	if d.size()!=FRESH.size() or not d.has_all(FRESH.keys()) or not _integer(d.v,1,1): return false
	if not Friends.valid(d) or not Badges.valid(d): return false
	d.v = 1
	for key in ["stars","blue","gold","ends","days","daily","wins","week","wear"]:
		if not _integer(d[key],-1 if key in ["daily","wins","week","wear"] else 0,100000000): return false
		d[key] = int(d[key])
	if d.ends>8 or d.days>7: return false
	if not d.pity is Array or d.pity.size()!=3: return false
	for i in 3:
		if not _integer(d.pity[i],0,PITY[i]-1): return false
		d.pity[i] = int(d.pity[i])
	if not d.items is Array or d.items.size()>Catalog.COUNT: return false
	var seen := {}
	for i in d.items.size():
		if not _integer(d.items[i],0,Catalog.COUNT-1): return false
		var id := int(d.items[i])
		if seen.has(id): return false
		d.items[i] = id
		seen[id] = true
	if not _integer(d.milestones,0,MILESTONES.size()): return false
	d.milestones = int(d.milestones)
	if not d.new is Array or d.new.size()>seen.size(): return false
	var marked := {}
	for i in d.new.size():
		if not _integer(d.new[i],0,Catalog.COUNT-1): return false
		d.new[i] = int(d.new[i])
		if not seen.has(d.new[i]) or marked.has(d.new[i]): return false
		marked[d.new[i]] = true
	if not d.scores is Array or d.scores.size()>30: return false
	var last := 100000000
	for row in d.scores:
		if not row is Array or row.size()!=3: return false
		for i in 3:
			if not _integer(row[i],-1,9999999): return false
			row[i] = int(row[i])
		if row[0]<0 or row[0]>=last or (row[1]<0 and row[2]<0): return false
		last = row[0]
	if legacy:
		for i in range(d.scores.size()-1,-1,-1): Friends.daily(d,d.scores[i][0])
		Friends.catch_up(d)
	if not d.outfit is Array or d.outfit.size()>Catalog.SLOTS.size(): return false
	var used := {}
	for i in d.outfit.size():
		if not _integer(d.outfit[i],Catalog.WEAR,Catalog.COUNT-1): return false
		var part := int(d.outfit[i])
		var slot := Catalog.slot(part)
		if slot<0 or used.has(slot) or not seen.has(part): return false
		used[slot] = true
		d.outfit[i] = part
	if d.wear!=(-1 if d.outfit.is_empty() else d.outfit.back()): return false
	if not d.latest is Array or d.latest.size()>5: return false
	for entry in d.latest:
		if not entry is Array or entry.size()!=2 or not _integer(entry[0],0,Catalog.COUNT-1) or not _integer(entry[1],0,60): return false
		entry[0] = int(entry[0])
		entry[1] = int(entry[1])
		if not seen.has(entry[0]): return false
	return true

func reload() -> bool:
	error = ""
	var host := Platform.current
	if not host.exists(PATH):
		data = FRESH.duplicate(true)
		return true
	var raw := host.read(PATH,16384)
	var saved = JSON.parse_string(raw.get_string_from_utf8()) if raw.size()>0 else null
	var valid := _valid(saved)
	if valid:
		if not host.exists(PATH+".bak"): Memories.Save.Backup.mirror(PATH,raw)
	elif not (saved is Dictionary and saved.get("v",0) is float and saved.v>1):
		var copy := host.read(PATH+".bak",16384)
		var fallback = JSON.parse_string(copy.get_string_from_utf8()) if copy.size()>0 else null
		if _valid(fallback):
			saved = fallback
			valid = true
			if not host.write(PATH,copy): push_warning("Using album backup in memory")
	if not valid:
		error = "手账读取失败，已保留原记录。"
		return false
	data = saved
	return true

static func _milestone(d: Dictionary) -> bool:
	return d.milestones<MILESTONES.size() and d.items.size()>=MILESTONES[d.milestones]

func _commit(next: Dictionary) -> bool:
	Badges.update(next,next.ends,false)
	Friends.catch_up(next)
	_collection_rewards(next)
	var raw := JSON.stringify(next).to_utf8_buffer()
	if not Platform.current.write(PATH,raw):
		error = "手账保存失败，奖励未扣除。请重试。"
		return false
	Memories.Save.Backup.mirror(PATH,raw)
	data = next
	return true

static func _collection_rewards(next: Dictionary) -> void:
	while _milestone(next):
		next.milestones += 1
		next.gold += 1
	if next.milestones>0 and not next.starter:
		next.starter = true
		next.stars += COST[1]

func sync() -> bool:
	if not reload(): return false
	var ends := Memories.sync()
	var next := data.duplicate(true)
	Badges.update(next,ends,Memories.Save.load_checkpoint()>=Memories.Save.Checkpoint.MARKET_OPENED)
	if ends<=data.ends and (data.starter or data.milestones==0) and not _milestone(data) and next.badges==data.badges: return true
	next.gold += maxi(0,ends-next.ends)
	next.ends = maxi(ends,next.ends)
	return _commit(next)

func win(day := today(), count_round := false, classic := false, stamp: Variant = null) -> bool:
	if not reload() or day<data.wins or (day==data.wins and not count_round): return false
	var next := data.duplicate(true)
	if stamp!=null:
		var d := Time.get_date_dict_from_unix_time(stamp*86400)
		var key := str(d.year*100+d.month)
		var mask: int = 1<<(d.day-1)
		var month := int(next.calendar.get(key,0))
		if month & mask: return true
		next.calendar[key] = month|mask
		if stamp==day: next.stars += 5
	if count_round:
		next.park += 1
		if classic: next.classic += 1
	if day==data.wins: return _commit(next)
	next.wins = day
	Visits.mark(next,"win",day)
	next.blue += 1
	if next.week!=week_of(day):
		next.week = week_of(day)
		next.days = 0
	next.days += 1
	if next.days==3: next.gold += 1
	return _commit(next)

func stock(pack: int, day := today()) -> int:
	return [int(day>data.daily),data.blue,data.gold][pack]

static func tier(roll: int) -> int:
	if roll<500: return 0
	if roll<800: return 1
	if roll<950: return 2
	if roll<995: return 3
	return 4

func _draw(next: Dictionary, minimum: int) -> int:
	var rank := maxi(minimum,tier(rng.randi_range(0,999)))
	for i in 3:
		if next.pity[i]+1>=PITY[i]: rank = maxi(rank,i+2)
	for i in 3:
		next.pity[i] = 0 if rank>=i+2 else next.pity[i]+1
	var pool := []
	for id in Catalog.COUNT:
		if id in Catalog.GIFTS: continue
		if Catalog.rank(id)==rank: pool.append(id)
	var item: int = pool[rng.randi_range(0,pool.size()-1)]
	var dust := 0
	if item in next.items:
		dust = DUST[rank]
		next.stars += dust
	else:
		next.items.append(item)
		next.new.append(item)
	next.latest.append([item,dust])
	return rank

func open(pack: int, day := today()) -> bool:
	if pack<0 or pack>=PACKS.size() or not reload() or stock(pack,day)==0: return false
	var next := data.duplicate(true)
	match pack:
		0: next.daily = day
		1: next.blue -= 1
		2: next.gold -= 1
	Visits.mark(next,"open",day)
	next.latest = []
	var best := 0
	for i in SIZES[pack]:
		var minimum := pack if i==SIZES[pack]-1 and best<pack else 0
		best = maxi(best,_draw(next,minimum))
	return _commit(next)

func exchange(id: int) -> bool:
	if id<0 or id>=Catalog.COUNT or id in Catalog.GIFTS or not reload() or id in data.items: return false
	var cost: int = COST[Catalog.rank(id)]
	if data.stars<cost: return false
	var next := data.duplicate(true)
	next.stars -= cost
	next.items.append(id)
	next.new.append(id)
	return _commit(next)

func save_outfit(parts: Array) -> bool:
	if not reload(): return false
	var next := data.duplicate(true)
	if parts and parts!=data.outfit: Visits.mark(next,"wear",today())
	next.outfit = parts.duplicate()
	next.wear = -1 if parts.is_empty() else parts.back()
	return _valid(next) and _commit(next)

func equip(id: int, remove := -1) -> bool:
	if not reload(): return false
	var next := data.duplicate(true)
	if id!=-1:
		if Catalog.slot(id)<0 or id not in data.items: return false
		if id not in data.outfit: Visits.mark(next,"wear",today())
		next.outfit = Catalog.fitted(data.outfit,id)
	elif remove!=-1:
		if remove not in data.outfit: return false
		next.outfit.erase(remove)
	else:
		next.outfit.clear()
	next.wear = -1 if next.outfit.is_empty() else next.outfit.back()
	return _commit(next)

func seen(id: int) -> bool:
	if not reload() or id not in data.new: return false
	var next := data.duplicate(true)
	next.new.erase(id)
	return _commit(next)

func week_count(day: int) -> int:
	var count := 0
	for row in data.scores:
		if week_of(row[0])==week_of(day): count += 1
	return count

# Each row stores the town date and the best unaided and assisted scores.
func record(day: int, moves: int, assisted: bool) -> bool:
	if not reload() or moves<0 or moves>9999999: return false
	var next := data.duplicate(true)
	if not next.scores or next.scores[0][0]!=day:
		if next.scores and day<next.scores[0][0]: return false
		if week_count(day)==4: next.gold += 1
		next.blue += 1
		Visits.daily(next,day)
		Friends.daily(next,day)
		next.scores.push_front([day,-1,-1])
		if next.scores.size()>30: next.scores.pop_back()
	var slot := 2 if assisted else 1
	var best: int = next.scores[0][slot]
	if best>=0 and best<=moves: return false
	next.scores[0][slot] = moves
	return _commit(next)

func available() -> int:
	return data.badges.size()-data.claimed.size()

func pending(ends: int,checkpoint: int) -> bool:
	var copy := data.duplicate(true)
	Badges.update(copy,ends,checkpoint>=Memories.Save.Checkpoint.MARKET_OPENED)
	return unread() or copy.badges.size()>copy.claimed.size()

func earn(key: String) -> bool:
	if Memories.Save.trial or key not in ["credits","bell","box","tower"]: return false
	if not reload() or key in data.badges: return false
	var next := data.duplicate(true)
	next.badges.append(key)
	return _commit(next)

func claim(index: int) -> bool:
	if index<0 or index>=Badges.ROWS.size() or Memories.Save.trial or not reload(): return false
	var row: Array = Badges.ROWS[index]
	if row[0] not in data.badges or row[0] in data.claimed: return false
	var next := data.duplicate(true)
	next.claimed.append(row[0])
	next.stars += row[3]
	return _commit(next)

func unread() -> bool:
	return data.letters.any(func(row): return not row[2])

func read_letter(id: int, day := today()) -> bool:
	if not reload(): return false
	var next := data.duplicate(true)
	for row in next.letters:
		if row[0]==id:
			if not Visits.mark(next,"read",day) and row[2]: return true
			row[2] = true
			return _commit(next)
	return false

func visit(key: String, who: int, day := today()) -> bool:
	if Memories.Save.trial or not reload() or key not in ["pose","talk"]: return false
	var next := data.duplicate(true)
	return Visits.mark(next,key,day,who) and _commit(next)

func board(day := today()) -> Dictionary:
	var copy := data.duplicate(true)
	Visits.prepare(copy,day)
	return copy.visits

func claim_week(day := today()) -> bool:
	if Memories.Save.trial or not reload(): return false
	var next := data.duplicate(true)
	Visits.prepare(next,day)
	var v: Dictionary = next.visits
	if v.week!=week_of(day) or v.tasks!=15 or v.paid: return false
	v.paid = true
	next.stars += 30
	Visits.bond(next,v.host,day,2)
	return _commit(next)

func claim_set(index: int) -> bool:
	if Memories.Save.trial or not reload() or not Visits.complete_set(data,index): return false
	if data.visits.sets & (1<<index): return false
	var next := data.duplicate(true)
	next.visits.sets |= 1<<index
	next.gold += 1
	return _commit(next)

func bonus(day: int) -> bool:
	if Memories.Save.trial or day!=today() or not reload() or data.visits.ad>=day: return false
	var next := data.duplicate(true)
	next.visits.ad = day
	next.blue += 1
	return _commit(next)
