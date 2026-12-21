extends RefCounted

const Platform := preload("res://game/platform/platform.gd")
const PATH := "user://options.v1"
const DEFAULT := [10,10,2,10,1,0]
const MINIMUM := [0,0,0,4,0,0]
const MAXIMUM := [10,10,4,10,2,1]
const BUSES := [&"Music",&"Effects"]
static var values := DEFAULT.duplicate()

static func load_options() -> void:
	var bytes := Platform.current.read(PATH,DEFAULT.size())
	values = DEFAULT.duplicate()
	if bytes.size()==DEFAULT.size():
		for i in bytes.size():
			if bytes[i]>=MINIMUM[i] and bytes[i]<=MAXIMUM[i]: values[i] = bytes[i]
	apply_audio()

static func save_options(next: Array) -> bool:
	if not Platform.current.write(PATH,PackedByteArray(next)): return false
	values = next.duplicate()
	apply_audio()
	return true

static func apply_audio() -> void:
	for i in BUSES.size():
		var bus := AudioServer.get_bus_index(BUSES[i])
		if bus<0:
			bus = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus,BUSES[i])
		AudioServer.set_bus_mute(bus,values[i]==0)
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxi(1,values[i])/10.0))

static func player(music := false) -> AudioStreamPlayer:
	var node := AudioStreamPlayer.new()
	node.bus = BUSES[0 if music else 1]
	return node

static func duration(seconds: float) -> float:
	return seconds*[0.75,1.0,1.6][values[4]]
