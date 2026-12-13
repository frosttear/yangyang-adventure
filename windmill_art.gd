extends RefCounted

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
func start(host: Node) -> void:
	if pending > 0:
		return
	pending = names.size() - textures.size()
	for key in names:
		if not textures.has(key):
			_load_one(host, key)

func _load_one(host: Node, key: String) -> void:
	await _fetch(host, key)
	pending -= 1
	updated.emit()

func _fetch(host: Node, key: String) -> bool:
	if textures.has(key):
		return true
	var file := key + ".webp"
	var directory := "windmill" if key == "otter_walk" else folder
	if not OS.has_feature("web"):
		var tex := load("res://assets/" + directory + "/" + file) as Texture2D
		if not tex:
			return false
		textures[key] = tex
		return true
	var doc := JavaScriptBridge.get_interface("document")
	var meta = doc.querySelector('meta[name="%s"]' % file)
	var url := str(JavaScriptBridge.create_object("URL", directory + "/" + file, doc.baseURI).href)
	if meta:
		url += "?v=" + str(meta.content)
	var request := HTTPRequest.new()
	request.timeout = 20.0
	host.add_child(request)
	if request.request(url) != OK:
		request.queue_free()
		return false
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return false
	var image := Image.new()
	if image.load_webp_from_buffer(response[3]) != OK:
		return false
	textures[key] = ImageTexture.create_from_image(image)
	return true
