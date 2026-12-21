extends RefCounted

const Platform := preload("res://game/platform/platform.gd")

# The primary keeps its legacy format. Mirror only committed, validated data.
static func mirror(path: String, data: PackedByteArray) -> void:
	var host := Platform.current
	var copy := path+".bak"
	if not host.write(copy,data):
		push_warning("Backup unavailable: "+path)

static func recover(path: String, limit: int, valid: Callable, raw: PackedByteArray) -> PackedByteArray:
	var host := Platform.current
	if valid.call(raw):
		if not host.exists(path+".bak"): mirror(path,raw)
		return raw
	# Explicit deletion is distinct from a truncated or malformed file.
	if not host.exists(path): return raw
	var backup := host.read(path+".bak",limit)
	if not valid.call(backup): return raw
	if not host.write(path,backup):
		push_warning("Using backup in memory: "+path)
	return backup
