extends RefCounted

enum Stage { INTRO, YARD, TRACKS, SORT, DEPOT, RAIL, CALL, WINGS, HALL, PEEK, MODEL, FOUND, HIDE, FINALE, END }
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
	if dest[index]<0 or dest[index]>[2,2,1][index]: return "手柄已经推到头了。"
	if index==1 and v.z==1 and maxi(dest.y,v.y)==2:
		return "伸出的吊臂撞到了低梁。"
	var p := screens(dest)
	if p[0]>=p[1] or p[1]>=p[2]: return "两块景片挤在一起了。"
	return ""

# On the middle rail a sightline crosses halfway from 4*hole to 2+2*house.
static func visible_from(hole: int,house: int,positions: Array) -> bool:
	return not positions.has(2*hole+1+house)
