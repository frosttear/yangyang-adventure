extends RefCounted

# Run the original puzzle controls without a campaign root or save listeners.
class RiverRound extends "res://game/levels/windmill/windmill.gd":
	signal finished

	func _prefetch(_stage: int) -> void:
		pass

	func _next(_title_text: String, _target: int) -> void:
		_button("完成 · 回合集",Rect2(868,456,364,58),finished.emit,true)

	func _refresh() -> void:
		super._refresh()
		journal.hide()
		_button("回合集",Rect2(1108,22,142,48),finished.emit)


class TheatreRound extends "res://game/levels/workshop/workshop.gd":
	signal finished

	func _input(_event: InputEvent) -> void:
		pass

	func _refresh() -> void:
		super._refresh()
		journal.hide()
		_button("回合集",Rect2(1108,22,142,48),finished.emit)

	func _go(_i: int) -> void:
		finished.emit()


class WaterRound extends "res://game/core/water_story.gd":
	signal finished

	func _resume(detail: Vector2i) -> void:
		_open_lock(detail.x,0,func(_data): pass,finished.emit)
		_button("回合集",Rect2(1108,32,142,52),finished.emit)

	func _draw() -> void:
		if mechanism >= 0: _draw_lock(preload("res://assets/ui/title.webp"))
