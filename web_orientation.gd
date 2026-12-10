extends Node

var orientation_callback: JavaScriptObject
var portrait_paused := false
var previous_pause := false


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	var window := JavaScriptBridge.get_interface("window")
	orientation_callback = JavaScriptBridge.create_callback(_on_orientation_changed)
	window.yangyangOrientationChanged = orientation_callback
	_set_portrait_paused(window.yangyangPortraitBlocked == true)


func _on_orientation_changed(arguments: Array) -> void:
	_set_portrait_paused(arguments[0] == true)


func _set_portrait_paused(blocked: bool) -> void:
	if blocked == portrait_paused:
		return
	portrait_paused = blocked
	if blocked:
		previous_pause = get_tree().paused
		get_tree().call_group(&"web_touch_input", &"reset_input")
		get_tree().paused = true
	else:
		get_tree().paused = previous_pause
