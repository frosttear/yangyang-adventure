extends RefCounted

const Platform := preload("res://game/platform/platform.gd")

const Save := preload("res://game/core/chapter_save.gd")
const Memories := preload("res://game/core/memories.gd")
const HISTORY := "user://save-history.json"
const Store := preload("res://game/collection/collection.gd")
const LIMIT := 8192
const PREFIX := "YYA1-"

static func current() -> Dictionary:
	var raw := Save.bytes()
	var result := {}
	if Save.validate(raw): result = {"raw":raw,"wish":Save.wish(),"ends":Memories.sync()}
	var store := Store.new()
	if Platform.current.exists(Store.PATH) and store.reload():
		if not result: result = {"raw":PackedByteArray(),"wish":-1,"ends":0}
		result.album = store.data
	return result

static func describe(record: Dictionary) -> String:
	if not record: return "暂无存档"
	if record.raw.is_empty(): return "仅旅行手账"
	var chapters := Save.chapters_for(record.raw)
	var chapter: Dictionary = chapters.back()
	return "%s　%s" % [chapter.code,chapter.name]

# The checksum catches transcription errors. All decoded fields are still untrusted.
static func code(record: Dictionary) -> String:
	if record.has("album"):
		var base := record.duplicate()
		base.erase("album")
		var content := JSON.stringify([code(base) if base.raw.size() else "",record.album])
		var payload := Marshalls.utf8_to_base64(content)
		return "YYA2-"+payload+"-"+payload.sha256_text().left(8)
	var data := PackedByteArray([record.ends,record.wish+1])
	data.append_array(record.raw)
	var body := data.hex_encode()
	return PREFIX+body+"-"+body.sha256_text().left(8)

static func export_json(record: Dictionary) -> String:
	return JSON.stringify({"game":"yangyang-adventure","version":2 if record.has("album") else 1,"code":code(record)},"  ")

static func parse(text: String) -> Dictionary:
	if text.length()>LIMIT: return {}
	var value := text.strip_edges()
	if value.begins_with("{"):
		var doc = JSON.parse_string(value)
		if not doc is Dictionary or doc.get("game")!="yangyang-adventure": return {}
		if not Store._integer(doc.get("version"),1,2) or not doc.get("code") is String: return {}
		value = doc.code
		if not value.begins_with("YYA%d-"%int(doc.version)): return {}
	var fields := value.split("-")
	if fields.size()!=3: return {}
	if fields[0]=="YYA2":
		if fields[1].length()<100: return {}
		if fields[2]!=fields[1].sha256_text().left(8): return {}
		var decoded = JSON.parse_string(Marshalls.base64_to_utf8(fields[1]))
		if not decoded is Array or decoded.size()!=2 or not decoded[0] is String or not Store._valid(decoded[1]): return {}
		var record := {"raw":PackedByteArray(),"wish":-1,"ends":0}
		if decoded[0]:
			if not decoded[0].begins_with(PREFIX): return {}
			record = parse(decoded[0])
			if not record: return {}
		record.album = decoded[1]
		return record
	if fields[0]!="YYA1": return {}
	var body := fields[1]
	if body.length()<8 or body.length()>96 or body.length()%2 or not body.is_valid_hex_number(): return {}
	if fields[2]!=body.sha256_text().left(8): return {}
	var data := body.hex_decode()
	if data.hex_encode()!=body or data[0]>8 or data[1]>3: return {}
	var raw := data.slice(2)
	var cp := Save.validate(raw)
	if not cp: return {}
	if cp==Save.Checkpoint.TIDE:
		for i in range(4,raw.size()):
			if raw[i]>=64: return {}
	if cp==Save.Checkpoint.SNOW and raw[3]>2: return {}
	return {"raw":raw,"wish":data[1]-1,"ends":data[0]}

static func history() -> Array:
	var records := []
	if not Platform.current.exists(HISTORY): return records
	var rows = JSON.parse_string(Platform.current.read(HISTORY).get_string_from_utf8())
	if rows is Array:
		for row in rows.slice(0,5):
			if row is Dictionary and row.get("code") is String and row.get("time") is String and parse(row.code):
				records.append(row)
	return records

static func replace(record: Dictionary) -> bool:
	if Save.trial or not record or not parse(code(record)): return false
	var old := current()
	if Platform.current.exists(Save.SAVE_PATH) and (not old or not old.raw.size()): return false
	if record.has("album") and Platform.current.exists(Store.PATH) and not old.has("album"): return false
	if old:
		var rows := history()
		rows.push_front({"time":Time.get_datetime_string_from_system(false,true),"code":code(old)})
		if not Platform.current.write(HISTORY,JSON.stringify(rows.slice(0,5)).to_utf8_buffer()): return false
	# Commit the main checkpoint last. Roll side files back on an I/O failure.
	var paths := [Save.LETTER,Memories.PATH,Save.SAVE_PATH]
	var values := [PackedByteArray() if record.wish<0 else PackedByteArray([record.wish]),
		PackedByteArray([maxi(Memories.sync(),record.ends)]),record.raw]
	if not record.raw.size():
		paths.clear()
		values.clear()
	if record.has("album"):
		paths.push_front(Store.PATH)
		values.push_front(JSON.stringify(record.album).to_utf8_buffer())
	var prior := []
	for i in paths.size():
		prior.append(Platform.current.read(paths[i]))
		if not Platform.current.write(paths[i],values[i]):
			for j in i: Platform.current.write(paths[j],prior[j])
			return false
	for i in paths.size():
		if paths[i]!=Save.LETTER: Save.Backup.mirror(paths[i],values[i])
	return true
