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
const FRESH := {"v":1,"items":[],"stars":0,"wear":-1,"pity":[0,0,0],"daily":-1,"wins":-1,"week":-1,"days":0,"blue":1,"gold":0,"ends":0,"latest":[]}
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
	if not d is Dictionary or not d.has_all(FRESH.keys()) or not _integer(d.v,1,1): return false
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
	if d.wear!=-1 and (d.wear<Catalog.WEAR or d.wear>=Catalog.PHOTOS or not seen.has(d.wear)): return false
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
	if not _valid(saved):
		error = "手账读取失败，已保留原记录。"
		return false
	data = saved
	return true

func _commit(next: Dictionary) -> bool:
	if not Platform.current.write(PATH,JSON.stringify(next).to_utf8_buffer()):
		error = "手账保存失败，奖励未扣除。请重试。"
		return false
	data = next
	return true

func sync() -> bool:
	if not reload(): return false
	var ends := Memories.sync()
	if ends<=data.ends: return true
	var next := data.duplicate(true)
	next.gold += ends-next.ends
	next.ends = ends
	return _commit(next)

func win(day := today()) -> bool:
	if not reload() or day<=data.wins: return false
	var next := data.duplicate(true)
	next.wins = day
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
		if Catalog.rank(id)==rank: pool.append(id)
	var item: int = pool[rng.randi_range(0,pool.size()-1)]
	var dust := 0
	if item in next.items:
		dust = DUST[rank]
		next.stars += dust
	else:
		next.items.append(item)
	next.latest.append([item,dust])
	return rank

func open(pack: int, day := today()) -> bool:
	if pack<0 or pack>=PACKS.size() or not reload() or stock(pack,day)==0: return false
	var next := data.duplicate(true)
	match pack:
		0: next.daily = day
		1: next.blue -= 1
		2: next.gold -= 1
	next.latest = []
	var best := 0
	for i in SIZES[pack]:
		var minimum := pack if i==SIZES[pack]-1 and best<pack else 0
		best = maxi(best,_draw(next,minimum))
	return _commit(next)

func exchange(id: int) -> bool:
	if id<0 or id>=Catalog.COUNT or not reload() or id in data.items: return false
	var cost: int = COST[Catalog.rank(id)]
	if data.stars<cost: return false
	var next := data.duplicate(true)
	next.stars -= cost
	next.items.append(id)
	return _commit(next)

func equip(id: int) -> bool:
	if not reload() or (id!=-1 and (id<Catalog.WEAR or id>=Catalog.PHOTOS or id not in data.items)): return false
	var next := data.duplicate(true)
	next.wear = id
	return _commit(next)
