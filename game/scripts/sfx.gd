extends Node
# Sounds synthesized at startup (no audio files needed).

const RATE := 22050
var streams := {}
var players: Array = []

func _ready() -> void:
	streams["ui"] = _tone(660, 880, 0.07, 0.25, "sine")
	streams["pick"] = _tone(520, 1040, 0.18, 0.3, "sine")
	streams["hit"] = _noise(0.06, 0.25, 2200)
	streams["hurt"] = _tone(220, 90, 0.2, 0.45, "square")
	streams["kill"] = _tone(400, 180, 0.12, 0.25, "tri")
	streams["level"] = _arp([523, 659, 784, 1046], 0.08, 0.3)
	streams["boss"] = _tone(90, 50, 1.0, 0.6, "square")
	streams["zap"] = _noise(0.12, 0.3, 6000)
	streams["pulse"] = _tone(180, 360, 0.25, 0.35, "sine")
	streams["exit"] = _arp([392, 523, 659], 0.1, 0.3)
	streams["coin"] = _arp([988, 1318], 0.05, 0.25)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)

func play(id: String, vol_db: float = 0.0) -> void:
	if not Save.d.opts.get("sfx", true) or not streams.has(id):
		return
	for p in players:
		if not p.playing:
			p.stream = streams[id]
			p.volume_db = vol_db
			p.pitch_scale = randf_range(0.94, 1.06)
			p.play()
			return

func _wav(data: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

func _put(buf: PackedByteArray, v: float) -> void:
	var s := int(clamp(v, -1.0, 1.0) * 32000.0)
	buf.append(s & 0xff)
	buf.append((s >> 8) & 0xff)

func _tone(f0: float, f1: float, dur: float, vol: float, wave: String) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var buf := PackedByteArray()
	var ph := 0.0
	for i in n:
		var t := float(i) / n
		var f: float = lerp(f0, f1, t)
		ph += f / RATE
		var x := 0.0
		match wave:
			"sine": x = sin(ph * TAU)
			"square": x = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"tri": x = abs(fmod(ph, 1.0) * 4.0 - 2.0) - 1.0
		var env: float = min(1.0, t * 30.0) * pow(1.0 - t, 2.0)
		_put(buf, x * env * vol)
	return _wav(buf)

func _noise(dur: float, vol: float, cutoff: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var buf := PackedByteArray()
	var y := 0.0
	var a: float = clamp(cutoff / RATE, 0.01, 1.0)
	for i in n:
		var t := float(i) / n
		y += (randf_range(-1, 1) - y) * a
		_put(buf, y * pow(1.0 - t, 2.0) * vol * 2.0)
	return _wav(buf)

func _arp(notes: Array, step: float, vol: float) -> AudioStreamWAV:
	var buf := PackedByteArray()
	for f in notes:
		var n := int(step * RATE)
		for i in n:
			var t := float(i) / n
			_put(buf, sin(TAU * f * i / RATE) * vol * min(1.0, t * 20.0) * (1.0 - t * 0.6))
	return _wav(buf)
