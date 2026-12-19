extends RefCounted

const Services := preload("res://game/platform/services.gd")
const Native := preload("res://game/platform/native.gd")
const WeChat := preload("res://game/platform/wechat.gd")
const Web := preload("res://game/platform/web.gd")

# Keep selection here. A host using a Web template may have no browser DOM.
static var windmill_demo := OS.has_feature("windmill_demo")
static var market_only := OS.has_feature("market_only")
static var current: Services = create()

static func create() -> Services:
	if OS.has_feature("wechat"):
		return WeChat.new()
	if OS.has_feature("web"):
		return Web.new()
	return Native.new()
