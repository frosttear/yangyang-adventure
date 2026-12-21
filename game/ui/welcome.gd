extends RefCounted

const Platform := preload("res://game/platform/platform.gd")
const Catalog := preload("res://game/collection/catalog.gd")
const PATH := "user://welcome.v1"
const ALL := 15
const TIPS := [
	["欢迎来到石板集市","跟着羊羊去赶集吧！靠近伙伴就能和他们说话。\n想不起接下来去哪儿，翻开日志看看。","出发",0],
	["邮差送来了蓝包","小游戏乐园每天第一次获胜，都能收到一个蓝包。\n到旅行手账里拆开，看看今天收到了什么。","去拆邮包",0],
	["羊羊有新装扮啦","在手账里选一件装扮，试好后记得给羊羊戴上。\n第一关通关后，还能穿着它去小镇漫游、拍照。","去试穿",2],
	["有伙伴给你写信啦","来信收在旅行手账里。漫游时和伙伴聊聊天、\n合张影，熟悉之后，还会收到新的信。","去读信",7]]
var seen := 0

func load_state(existing: bool) -> void:
	var raw := Platform.current.read(PATH,1)
	if raw.size()==1:
		seen = raw[0]
	else:
		seen = ALL if existing else 0
		Platform.current.write(PATH,PackedByteArray([seen]))

func finish(index: int, skip_all := false) -> void:
	seen = ALL if skip_all else seen | (1<<index)
	Platform.current.write(PATH,PackedByteArray([seen]))

func next_tip(data: Dictionary) -> int:
	if seen==ALL: return -1
	if not (seen & 2) and data.wins>=0:
		if data.blue>0: return 1
		finish(1)
	if not (seen & 4) and data.items.any(func(id): return Catalog.slot(id)>=0):
		if data.outfit.is_empty(): return 2
		finish(2)
	if not (seen & 8) and not data.letters.is_empty():
		if data.letters.any(func(row): return not row[2]): return 3
		finish(3)
	return -1
