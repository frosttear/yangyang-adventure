extends RefCounted

const Save := preload("res://game/core/chapter_save.gd")
const Memories := preload("res://game/core/memories.gd")
const HISTORY := "user://save-history.json"
const LIMIT := 4096
const PREFIX := "YYA1-"

static func current() -> Dictionary:
	var raw := Save.bytes()
	if not Save.validate(raw): return {}
	return {"raw":raw,"wish":Save.wish(),"ends":Memories.sync()}

static func describe(record: Dictionary) -> String:
	if not record: return "暂无存档"
	var chapters := Save.chapters_for(record.raw)
	var level := maxi(1,record.raw[1]-Save.Checkpoint.WINDMILL+2)
	return "第 %d 关　%s" % [level,chapters.back().title]

# The checksum catches transcription errors. All decoded fields are still untrusted.
static func code(record: Dictionary) -> String:
	var data := PackedByteArray([record.ends,record.wish+1])
	data.append_array(record.raw)
	var body := data.hex_encode()
	return PREFIX+body+"-"+body.sha256_text().left(8)

static func export_json(record: Dictionary) -> String:
	return JSON.stringify({"game":"yangyang-adventure","version":1,"code":code(record)},"  ")

static func parse(text: String) -> Dictionary:
	if text.length()>LIMIT: return {}
	var value := text.strip_edges()
	if value.begins_with("{"):
		var doc = JSON.parse_string(value)
		if not doc is Dictionary or doc.get("game")!="yangyang-adventure": return {}
		if doc.get("version")!=1 or not doc.get("code") is String: return {}
		value = doc.code
	var fields := value.split("-")
	if fields.size()!=3 or fields[0]!="YYA1": return {}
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
	if not FileAccess.file_exists(HISTORY): return records
	var rows = JSON.parse_string(FileAccess.get_file_as_string(HISTORY))
	if rows is Array:
		for row in rows.slice(0,5):
			if row is Dictionary and row.get("code") is String and row.get("time") is String and parse(row.code):
				records.append(row)
	return records

static func _write(path: String,data: PackedByteArray) -> bool:
	if data.is_empty():
		return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path)==OK
	var temp := path+".importing"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	file.store_buffer(data)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(temp,path)==OK

static func replace(record: Dictionary) -> bool:
	if Save.trial or not record or not parse(code(record)): return false
	var old := current()
	if not old and FileAccess.file_exists(Save.SAVE_PATH): return false
	if old:
		var rows := history()
		rows.push_front({"time":Time.get_datetime_string_from_system(false,true),"code":code(old)})
		if not _write(HISTORY,JSON.stringify(rows.slice(0,5)).to_utf8_buffer()): return false
	# Commit the main checkpoint last. Roll side files back on an I/O failure.
	var paths := [Save.LETTER,Memories.PATH,Save.SAVE_PATH]
	var values := [PackedByteArray() if record.wish<0 else PackedByteArray([record.wish]),
		PackedByteArray([maxi(Memories.sync(),record.ends)]),record.raw]
	var prior := []
	for i in paths.size():
		prior.append(FileAccess.get_file_as_bytes(paths[i]) if FileAccess.file_exists(paths[i]) else PackedByteArray())
		if not _write(paths[i],values[i]):
			for j in i: _write(paths[j],prior[j])
			return false
	return true
