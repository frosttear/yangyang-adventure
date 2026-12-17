extends RefCounted

enum Stage { INTRO, YARD, TRACKS, SORT, DEPOT, RAIL, CALL, WINGS, HALL, PEEK, MODEL, FOUND, HIDE, FINALE, END, FORKS, POINTS, MIRROR, QUIET, EMPTY, SEARCH, BACKSTAGE, PARTY }
const S := Stage
const STARTS := [S.INTRO,S.SORT,S.WINGS,S.HIDE]
const TITLES := ["第二十九章 · 脚印到这儿就没了","第三十章 · 后台调车场","第三十一章 · 你看得见我吗","第三十二章 · 这回我来数"]
const ART := [
	"bell",
	"brass_handle",
	"bridge",
	"button",
	"cone",
	"first_letter",
	"first_snow_end",
	"moon",
	"mouse_peek",
	"mouse_print",
	"mouse_scarf",
	"peephole",
	"pine",
	"rabbit_print",
	"red_thread",
	"roof",
	"scenery_cart",
	"snow_courtyard",
	"snow_sorting",
	"snow_stage_model",
	"snow_theatre",
	"snow_tracks",
	"snow_wings",
	"snow_yard_board",
	"wheel_track",
	"yangyang_count",
	"yangyang_hide",
]
const HOUSES := ["bell","cone","button"]
const NAMES := ["铃铛屋","松果屋","纽扣屋"]
const PRINTS := ["rabbit_print","mouse_print","wheel_track"]
const SCENES := ["roof","pine","bridge","moon"]
const TARGET := "DBCA"
const LIMITS := [4,2,2]
const FIXED := [2,3,5]
const MOUSE := 2

static func chapter(stage: int) -> int:
	match stage:
		S.FORKS: return 0
		S.POINTS: return 1
		S.MIRROR: return 2
	return STARTS.bsearch(stage,false)-1

static func transfer(tracks: Array,i: int,j: int) -> Array:
	if i==j or tracks[i]=="" or tracks[j].length()>=LIMITS[j]: return []
	var result := tracks.duplicate()
	result[j] += tracks[i][-1]
	result[i] = tracks[i].left(-1)
	return result

# Carry the first move along each shortest path, even after an arbitrary detour.
static func next_move(tracks: Array) -> Vector2i:
	var queue := [[tracks,Vector2i(-1,-1)]]
	var seen := {"/".join(tracks):true}
	for item in queue:
		if item[0][0]==TARGET: return item[1]
		for i in 3:
			for j in 3:
				var dest := transfer(item[0],i,j)
				if dest.is_empty(): continue
				var key := "/".join(dest)
				if seen.has(key): continue
				seen[key] = true
				queue.append([dest,Vector2i(i,j) if item[1].x<0 else item[1]])
	return Vector2i(-1,-1)

static func screens(v: Vector3i) -> Array:
	return [1+v.x,3+v.y-v.x,3+v.y+v.z]

static func blocked(v: Vector3i,index: int,delta: int) -> String:
	var dest := v
	dest[index] += delta
	if dest[index]<0:
		return ["屋顶和树已经分到最远了。","树和桥已经移到最左边了。","吊臂已经缩到最短了。"][index]
	if dest[index]>[2,2,1][index]:
		return ["屋顶和树不能再靠近了。","树和桥已经移到最右边了。","吊臂已经伸到最长了。"][index]
	if index==1 and v.z==1 and maxi(dest.y,v.y)==2:
		return "吊臂被低梁挡住了，过不去。"
	var p := screens(dest)
	if p[0]>=p[1]: return "屋顶和树会撞在一起。"
	if p[1]>=p[2]: return "树和桥会撞在一起。"
	return ""

# On the middle rail a sightline crosses halfway from 4*hole to 2+2*house.
static func visible_from(hole: int,house: int,positions: Array) -> bool:
	return not positions.has(2*hole+1+house)

# Bits clockwise from north. Entry is west of cell 4. All three east
# exits must be connected, so an isolated closed loop cannot pass.
const INITIAL_RAILS := [12,3,12,7,11,10,5,13,9,7,3,6]
const EXITS := [3,7,11]
const DELTAS := [-4,1,4,-1]
const FLOOR := [1,0,4,2,2,2, 1,0,3,0,0,2, 1,1,2,1,1,2, 3,2,1,0,1,1, 1,1,0,1,3,0]
const START_PAD := 27
const GOAL_PAD := 2

static func turn(mask: int) -> int:
	return ((mask<<1)&15)|(mask>>3)

static func connected(rails: Array) -> Array:
	var live := []
	if rails[4]&8: live.append(4)
	for cell in live:
		for d in 4:
			if not (rails[cell] & (1<<d)): continue
			if (d==1 and cell%4==3) or (d==3 and cell%4==0): continue
			var other: int = cell+DELTAS[d]
			if other<0 or other>=12 or other in live: continue
			if rails[other] & (1<<((d+2)%4)): live.append(other)
	return live

static func exits_open(rails: Array,live: Array) -> int:
	var count := 0
	for cell in EXITS:
		if cell in live and rails[cell]&2: count += 1
	return count

static func can_jump(a: int,b: int,tiles: Array=FLOOR) -> bool:
	if a==GOAL_PAD or not tiles[a]: return false
	return (a/6==b/6 and absi(a-b)==tiles[a]) or (a%6==b%6 and absi(a-b)==6*tiles[a])

static func quiet_hint(at: int) -> String:
	var queue := [[at,at]]
	var visited := [at]
	for step in queue:
		if step[0]==GOAL_PAD:
			var delta: int = step[1]-at
			var direction := "上" if delta<=-6 else "下" if delta>=6 else "左" if delta<0 else "右"
			return "这里可以往%s跳 %d 格。" % [direction,FLOOR[at]]
		for tile in FLOOR.size():
			if tile not in visited and FLOOR[tile] and can_jump(step[0],tile):
				queue.append([tile,tile if step[0]==at else step[1]])
				visited.append(tile)
	return "这边没有安静的路了。退回前一个岔口吧。"
