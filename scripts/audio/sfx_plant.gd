class_name SfxPlant
## The machine floor's plant, made in code (floor 14): the cooling plant's chillers,
## the electrical room's UPS strings, the tape library's pickers and the DAT deck's
## hiss. Floor builders place them with Sfx.loop and Sfx.play.

const RATE := 11025
## Tape hiss lives up high: it needs the full rate.
const HISS_RATE := 22050
## Sound kind -> seconds.
const KINDS := {"chiller": 3.0, "ups_hum": 1.0, "tape_robot": 1.6, "tape_hiss": 1.5}
## The ones that loop (seamlessly).
const LOOPS := ["chiller", "ups_hum", "tape_hiss"]


## The sound called `kind`, or null if there's no such sound.
static func make(kind: String) -> AudioStreamWAV:
	match kind:
		"chiller": return _chiller()
		"ups_hum": return _ups()
		"tape_robot": return _picker()
		"tape_hiss": return _hiss()
	return null


## A chiller's compressor: a 30 Hz motor drone (a four-pole motor at 1800 rpm) and
## its overtones, throbbing once a second as the load rises and falls, refrigerant
## rushing through it and a thin whine off the impeller. Three seconds, no seam.
static func _chiller() -> AudioStreamWAV:
	var secs: float = KINDS.chiller
	var n := int(secs * RATE)
	var rush := SfxSynth._noise("chiller_rush", n, 0.2)
	var deep := SfxSynth._noise("chiller_deep", n, 0.02)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var throb := 0.82 + 0.18 * sin(TAU * 1.0 * t)
		var drone := sin(TAU * 30.0 * t) * 0.5 + sin(TAU * 60.0 * t) * 0.35 + sin(TAU * 90.0 * t) * 0.18 + sin(TAU * 120.0 * t) * 0.08
		var whine := sin(TAU * 680.0 * t) * 0.03 * (0.7 + 0.3 * sin(TAU * (1.0 / 3.0) * t))
		out[i] = drone * throb + rush[i] * 0.35 + deep[i] * 2.5 + whine
	return SfxSynth._loop(SfxSynth._wav(_level(out, 0.6), RATE))


## A UPS string and its switchgear: the transformer's 120 Hz buzz (twice the 60 Hz
## mains) with its hard edge, under the faint rush of the cabinet fans. One second.
static func _ups() -> AudioStreamWAV:
	var secs: float = KINDS.ups_hum
	var n := int(secs * RATE)
	var fans := SfxSynth._noise("ups_fans", n, 0.35)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var buzz := sin(TAU * 120.0 * t) + sin(TAU * 240.0 * t) * 0.45 + sin(TAU * 360.0 * t) * 0.3 + sin(TAU * 480.0 * t) * 0.12 + sin(TAU * 720.0 * t) * 0.06
		out[i] = clampf(buzz * 0.7, -0.6, 0.6) + fans[i] * 0.25
	return SfxSynth._loop(SfxSynth._wav(_level(out, 0.55), RATE))


## A tape library's picker fetching a cartridge: its carriage motor whirs up the
## rail and slows, the gripper clacks shut on a tape, and a shorter whir back.
static func _picker() -> AudioStreamWAV:
	var secs: float = KINDS.tape_robot
	var n := int(secs * RATE)
	var grit := SfxSynth._noise("picker_grit", n, 0.5)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		# Out along the rail (0 to 0.75 s), back (0.95 to 1.5 s): speed up, slow down.
		var run := 0.0
		if t < 0.75:
			run = sin(PI * t / 0.75)
		elif t > 0.95 and t < 1.5:
			run = sin(PI * (t - 0.95) / 0.55) * 0.8
		var hz := 260.0 + 520.0 * run
		phase += TAU * hz / RATE
		v += (sin(phase) * 0.5 + sin(phase * 2.0) * 0.2 + sin(phase * 3.0) * 0.08) * run
		v += grit[i] * 0.35 * run
		# The gripper shutting on the cartridge, and a tick as the carriage parks.
		for hit in [[0.82, 1.0], [1.53, 0.5]]:
			var into: float = t - hit[0]
			if into >= 0.0:
				v += (sin(TAU * 1900.0 * into) * 0.6 + grit[i] * 0.8) * exp(-into * 70.0) * hit[1]
		out[i] = v * SfxSynth._edges(t, secs, 0.02)
	return SfxSynth._wav(_level(out, 0.7), RATE)


## Tape hiss from the deck's speaker: soft, high noise with the capstan motor's faint
## hum far under it. A second and a half, no seam.
static func _hiss() -> AudioStreamWAV:
	var secs: float = KINDS.tape_hiss
	var n := int(secs * HISS_RATE)
	var raw := SfxSynth._noise("tape_hiss", n, 1.0)
	# Raw noise less a smoothed copy of itself: what's left is the top end, the hiss.
	# The smoothing goes round twice so it runs on across the seam.
	var dull := 0.0
	for i in n:
		dull = lerpf(dull, raw[i], 0.12)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / HISS_RATE
		dull = lerpf(dull, raw[i], 0.12)
		out[i] = (raw[i] - dull) * 0.6 + sin(TAU * 50.0 * t) * 0.02
	return SfxSynth._loop(SfxSynth._wav(_level(out, 0.45), HISS_RATE))


## Scales `s` so its loudest sample is `peak`.
static func _level(s: PackedFloat32Array, peak: float) -> PackedFloat32Array:
	var top := 0.0
	for v in s:
		top = maxf(top, absf(v))
	if top > 0.0:
		for i in s.size():
			s[i] *= peak / top
	return s
