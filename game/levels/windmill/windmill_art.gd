extends RefCounted

const Platform := preload("res://game/platform/platform.gd")

signal updated

const NAMES := ["places", "cast", "old", "map", "new", "trial", "view", "river", "harbor", "beacon", "hehe_walk", "otter_walk"]
var textures: Dictionary[String, Texture2D] = {}

var pending := 0
var folder: String
var names: Array

func _init(directory := "windmill", files := NAMES) -> void:
	folder = directory
	names = files


# The town owns the requests so changing or closing the illustration keeps them alive.
func start(host: Node, required: Array = []) -> void:
	if pending > 0:
		return
	var batch := names if required.is_empty() else required
	pending = batch.size() - loaded_count(batch)
	for key in batch:
		if not textures.has(key):
			_load_one(host, key)

func loaded_count(batch: Array) -> int:
	var count := 0
	for key in batch:
		if textures.has(key): count += 1
	return count

func _load_one(host: Node, key: String) -> void:
	await _fetch(host, key)
	pending -= 1
	updated.emit()

func _fetch(host: Node, key: String) -> bool:
	if textures.has(key):
		return true
	var file := key + ".webp"
	var directory := "windmill" if key == "otter_walk" else folder
	var tex := await Platform.current.texture(host, directory + "/" + file)
	if not tex: return false
	textures[key] = tex
	return true
