extends RefCounted

# The page remains interactive throughout the transition, including while the journal pauses play.
static func reveal(page: Control, from_alpha := 0.35) -> void:
	var previous: Tween = page.get_meta("reveal_tween") if page.has_meta("reveal_tween") else null
	if previous and previous.is_valid():
		previous.kill()
	page.modulate.a = from_alpha
	var tween := page.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	page.set_meta("reveal_tween", tween)
	tween.tween_property(page, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
