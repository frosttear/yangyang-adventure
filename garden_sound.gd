extends RefCounted

# Short mono loops, independent of the music bus and the copper tap.
static func sample(water: bool, pitch := 480.0) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 16000
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var length := 32000 if water else 5600
	var raw := PackedByteArray()
	raw.resize(length*2)
	var low := 0.0
	for i in length:
		var t := float(i)/stream.mix_rate
		var value: float
		if water:
			low = lerpf(low,randf_range(-1,1),0.19)
			value = low*(0.48+0.08*sin(t*TAU))
		else:
			var phase := t*pitch*TAU
			value = (0.54*sin(phase)+0.25*sin(phase*2.48))*exp(-15*t)
		raw.encode_s16(i*2,int(value*32000))
	stream.data = raw
	if water:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = length
	return stream
