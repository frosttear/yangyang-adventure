extends RefCounted

signal updated

const NAMES := ["places", "cast", "old", "map", "new", "trial", "view", "river", "harbor", "beacon"]
var textures: Dictionary[String, Texture2D] = {}

var pending := 0

# The town owns the requests so changing or closing the illustration keeps them alive.
func start(host: Node) -> void:
	if pending > 0:
		return
	pending = NAMES.size() - textures.size()
	for key in NAMES:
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
	if not OS.has_feature("web"):
		var tex := load("res://assets/windmill/" + file) as Texture2D
		if not tex:
			return false
		textures[key] = tex
		return true
	var doc := JavaScriptBridge.get_interface("document")
	var meta = doc.querySelector('meta[name="%s"]' % file)
	var url := str(JavaScriptBridge.create_object("URL", "windmill/" + file, doc.baseURI).href)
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
