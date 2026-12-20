extends SceneTree

const Platform := preload("res://game/platform/platform.gd")
class Host extends "res://game/platform/native.gd":
	var last := {}
	func has_rank() -> bool: return true
	func rank_message(message: Dictionary) -> bool:
		last = message
		return true
	func draw_rank(_area: Rect2,_extent: Vector2) -> bool: return true

class Arcade extends "res://game/arcade/arcade.gd":
	var date := 10
	func _today() -> int: return date

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	assert(not Platform.current.has_rank())
	var host := Host.new()
	Platform.current = host
	var a := Arcade.new()
	root.add_child(a)
	a._daily_menu()
	a.rewards.data.scores = [[10,4,2],[9,-1,1],[4,10,-1],[3,7,-1]]
	a._open_rank()
	assert(host.last.records==[[10,4],[4,10]])
	a._rank_tab(true)
	assert(host.last.week and host.last.action=="tab")
	a._close_rank()
	assert(host.last.action=="close")
	a._open_rank()
	a.date += 1
	a._check_date()
	assert(not a.ranking and host.last.action=="close" and a.daily.day==11)
	a._open_rank()
	a.free()
	assert(host.last.action=="close")
	print("RANK PASS")
	quit()
