extends "res://game/platform/services.gd"

func supports_files() -> bool:
	return true

# Each save dialog owns its JS handles until the dialog closes.
var upload
var receive
var clipboard_result

func has_touch() -> bool:
	return super.has_touch() or JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || matchMedia('(any-pointer: coarse)').matches") == true

func compact_controls(window: Window) -> bool:
	return window.size.aspect() > 1.0

func game_view(window: Window, visible_height: int, backing_height: int, walking: bool) -> void:
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	window.content_scale_size = Vector2i(1280, backing_height)
	_sync(window, visible_height, walking)

func title_view(window: Window, logical_size: Vector2i, home := false) -> void:
	super.title_view(window, logical_size)
	_sync(window, logical_size.y, false, home)

var hud_canvas
var last_hud := []

func walking_hud(heading: String, goal: String, speech: String, action: String) -> bool:
	if hud_canvas == null or hud_canvas.portraitWalk != true: return false
	var content := [heading,goal,speech,action]
	if content != last_hud:
		hud_canvas.walkingHud(heading,goal,speech,action)
		last_hud = content
	return true

func _sync(window: Window, height: int, walking: bool, home := false) -> void:
	var canvas = JavaScriptBridge.get_interface("document").getElementById("canvas")
	hud_canvas = canvas if walking else null
	canvas.fitScene(float(window.content_scale_size.x)/height, float(window.content_scale_size.y)/height, walking, home)

func request_code(done: Callable) -> bool:
	var value = JavaScriptBridge.get_interface("window").prompt("粘贴完整的 YYA1 或 YYA2 存档码","")
	if value is String: done.call(value)
	return true

func export_file(_host: Node, filename: String, data: String, done: Callable) -> void:
	JavaScriptBridge.download_buffer(data.to_utf8_buffer(),filename,"application/json")
	done.call("已请求下载，请查看浏览器下载列表。")

func copy_code(value: String, done: Callable) -> void:
	clipboard_result = JavaScriptBridge.create_callback(func(args: Array):
		if done.is_valid(): done.call(args[0]))
	JavaScriptBridge.eval("window.yyCopy = (s,done) => navigator.clipboard?.writeText(s).then(()=>done(true)).catch(()=>done(false))",true)
	JavaScriptBridge.get_interface("window").yyCopy(value,clipboard_result)

func import_file(_host: Node, limit: int, done: Callable) -> void:
	receive = JavaScriptBridge.create_callback(func(args: Array):
		if done.is_valid(): done.call(args[0]))
	upload = JavaScriptBridge.get_interface("document").createElement("input")
	upload.type = "file"
	upload.accept = ".json,application/json"
	JavaScriptBridge.eval("""
		window.yyRead = (input,limit,done) => {
			input.onchange = async () => {
				const file = input.files[0];
				if (!file) return;
				try { done(file.size <= limit ? await file.text() : ""); }
				catch { done(""); }
			};
		};
	""",true)
	JavaScriptBridge.get_interface("window").yyRead(upload,limit,receive)
	upload.click()

func texture(host: Node, path: String) -> Texture2D:
	var file := path.get_file()
	var doc := JavaScriptBridge.get_interface("document")
	var meta = doc.querySelector('meta[name="%s"]' % file)
	var url := str(JavaScriptBridge.create_object("URL", path, doc.baseURI).href)
	if meta:
		url += "?v=" + str(meta.content)
	var request := HTTPRequest.new()
	request.timeout = 20.0
	host.add_child(request)
	if request.request(url) != OK:
		request.queue_free()
		return null
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		return null
	var image := Image.new()
	if image.load_webp_from_buffer(response[3]) != OK:
		return null
	return ImageTexture.create_from_image(image)

func save_photo(_host: Node, jpg: PackedByteArray, done: Callable) -> void:
	JavaScriptBridge.download_buffer(jpg,"yangyang-%d.jpg"%Time.get_ticks_msec(),"image/jpeg")
	done.call("已请求下载照片，请查看浏览器下载列表")
