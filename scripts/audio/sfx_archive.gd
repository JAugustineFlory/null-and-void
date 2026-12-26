class_name SfxArchive
## The records archive's machines, made in code (floor 18): a desk radio playing a
## made-up 1997 station (an original tune, written here note by note, through a
## small speaker with a little static), the click as it's switched off, a
## microfiche reader-printer's print run and the overhead box conveyor running.
## Floor builders place them with Sfx.loop and Sfx.play.

const RATE := 11025
## A desk radio's speaker carries nothing above about 3.4 kHz, and the fiche
## printer's whirr little more: 8 kHz holds them, in less memory.
const LOW_RATE := 8000
## Sound kind -> seconds.
const KINDS := {"radio_station": 16.0, "radio_off": 0.45, "fiche_printer": 6.0, "conveyor_motor": 3.0}
## The ones that loop (seamlessly).
const LOOPS := ["radio_station", "conveyor_motor"]

## The station's tune: 120 beats a minute, eight bars of four, C Am F G twice.
const BEAT := 0.5
const CHORDS := [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]
## The loop starts this far before the first downbeat, between notes, so its seam
## never falls on a hit.
const LEAD_IN := 0.125


## The sound called `kind`, or null if there's no such sound.
static func make(kind: String) -> AudioStreamWAV:
	match kind:
		"radio_station": return _radio()
		"radio_off": return _radio_off()
		"fiche_printer": return _fiche()
		"conveyor_motor": return _conveyor()
	return null


static func _hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## Adds one note into `s` from `at` seconds, `secs` long, wrapping past the end so
## a tail rings on into the loop's start: `voice` gives a sample at time t (s). A
## note is worked out once per `key` (kept in `made`) and copied after that.
static func _note(s: PackedFloat32Array, rate: int, at: float, secs: float, key: String, made: Dictionary, voice: Callable) -> void:
	if not made.has(key):
		var w := PackedFloat32Array()
		w.resize(int(secs * rate))
		var attack := 0.003 * rate  # 3 ms in: no note starts with a click
		for j in w.size():
			w[j] = voice.call(float(j) / rate) * minf(1.0, j / attack)
		made[key] = w
	var wave: PackedFloat32Array = made[key]
	var start := int((at + LEAD_IN) * rate)
	var n := s.size()
	for j in wave.size():
		s[(start + j) % n] += wave[j]


## The station: drums, bass, electric-piano chords and a lead line, an original
## tune made up here, then squeezed through a desk radio's speaker with a hiss of
## static and the odd crackle. Sixteen seconds (eight bars) that loop with no seam.
static func _radio() -> AudioStreamWAV:
	var secs: float = KINDS.radio_station
	var n := int(secs * LOW_RATE)
	var mix := PackedFloat32Array()
	mix.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("radio_station")
	var hiss := SfxSynth._noise("radio_hiss", n, 1.0)
	var made := {}
	# The lead's line for four bars, then again with its last bar changed: a hook.
	var line := []
	for bar in 4:
		var tones: Array = CHORDS[bar]
		for eighth in 8:
			var play := rng.randf() < (0.85 if eighth % 2 == 0 else 0.45)
			line.append(tones[rng.randi() % 3] + 12 if play else -1)
	for bar in 8:
		var chord: Array = CHORDS[bar % 4]
		var t0 := bar * 4 * BEAT
		for beat in 4:
			var at := t0 + beat * BEAT
			# Kick on one and three, snare on two and four, hats on every eighth.
			if beat % 2 == 0:
				_note(mix, LOW_RATE, at, 0.25, "kick", made, func(t): return sin(TAU * (50.0 + 70.0 * exp(-t * 30.0)) * t) * exp(-t * 12.0) * 0.9)
			else:
				_note(mix, LOW_RATE, at, 0.2, "snare", made, func(t): return (sin(TAU * 190.0 * t) * 0.4 + sin(t * 99991.0) * 0.5) * exp(-t * 22.0))
			for half in 2:
				_note(mix, LOW_RATE, at + half * BEAT / 2.0, 0.06, "hat%d" % half, made, func(t): return sin(t * 7919.0 * 37.0 + half) * exp(-t * 70.0) * 0.25)
			# Bass: the root on one and three, a passing eighth before the next bar.
			var root: float = _hz(chord[0] - 12)
			if beat % 2 == 0:
				_note(mix, LOW_RATE, at, 0.45, "bass%d" % chord[0], made, func(t): return (sin(TAU * root * t) + sin(TAU * root * 2.0 * t) * 0.5 + sin(TAU * root * 3.0 * t) * 0.25) * exp(-t * 4.0) * 0.45)
			# Chords: the piano on the off-beats.
			if beat % 2 == 1:
				for m in chord:
					var f := _hz(m)
					_note(mix, LOW_RATE, at, 0.4, "keys%d" % m, made, func(t): return (sin(TAU * f * t) + sin(TAU * f * 2.0 * t) * 0.25) * exp(-t * 6.0) * 0.18)
		# The lead line.
		for eighth in 8:
			var m: int = line[(bar % 4) * 8 + eighth]
			if bar == 7 and eighth >= 4:
				m = [72, 74, 76, 79][eighth - 4]  # the turnaround back to the top
			if m < 0:
				continue
			var f := _hz(m)
			_note(mix, LOW_RATE, t0 + eighth * BEAT / 2.0, 0.3, "lead%d" % m, made, func(t): return (sin(TAU * f * t) + sin(TAU * f * 3.0 * t) * 0.3 + sin(TAU * f * 5.0 * t) * 0.15) * exp(-t * 7.0) * 0.3)
	# A few crackles, here and there.
	for c in 7:
		var at := rng.randf() * secs
		var pop := rng.randf_range(0.3, 0.6)
		_note(mix, LOW_RATE, at, 0.01, "pop%d" % c, made, func(t): return sin(t * 52000.0) * exp(-t * 600.0) * pop)
	# The radio: a small speaker drops the lows (high-pass about 300 Hz) and rounds
	# off the top, and the cheap amp squashes it. Each filter goes round twice so
	# it runs on across the seam.
	var lo := 0.0
	var top := 0.0
	var a_hp := exp(-TAU * 300.0 / LOW_RATE)
	var a_lp := 1.0 - exp(-TAU * 2800.0 / LOW_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for pass_i in 2:
		for i in n:
			var x := mix[i]
			lo = lo * a_hp + x * (1.0 - a_hp)
			top = lerpf(top, x - lo, a_lp)
			if pass_i == 1:
				out[i] = tanh(top * 1.6) * 0.8 + hiss[i] * 0.035
	return SfxSynth._loop(SfxSynth._wav(SfxPlant._level(out, 0.7), LOW_RATE))


## Switching the radio off: the knob's switch clicks, the speaker thumps and the
## last of the static dies away.
static func _radio_off() -> AudioStreamWAV:
	var secs: float = KINDS.radio_off
	var n := int(secs * RATE)
	var hiss := SfxSynth._noise("radio_off", n, 1.0)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var click := sin(TAU * 3200.0 * t) * exp(-t * 400.0) + hiss[i] * exp(-t * 300.0)
		var thump := sin(TAU * 70.0 * t) * exp(-t * 35.0) * 0.6
		var dying := hiss[i] * 0.25 * exp(-t * 9.0)
		out[i] = (click + thump + dying) * SfxSynth._edges(t, secs, 0.003)
	return SfxSynth._wav(SfxPlant._level(out, 0.75), RATE)


## A microfiche reader-printer printing a page: its relay clicks, the drum motor
## spins up and whirs, the paper feeds through on its rollers while the stepper
## ticks it along, the cutter chops and the copy slides out as the motor runs down.
static func _fiche() -> AudioStreamWAV:
	var secs: float = KINDS.fiche_printer
	var n := int(secs * LOW_RATE)
	var grit := SfxSynth._noise("fiche_grit", n, 0.35)
	var paper := SfxSynth._noise("fiche_paper", n, 0.7)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / LOW_RATE
		var v := 0.0
		# The relay, at once.
		v += sin(TAU * 2400.0 * t) * exp(-t * 300.0) * 0.7
		# The drum motor: up to speed in half a second, down over the last second.
		var speed := clampf((t - 0.05) / 0.5, 0.0, 1.0) * clampf((secs - 0.1 - t) / 0.9, 0.0, 1.0)
		phase += TAU * (40.0 + 140.0 * speed) / LOW_RATE
		v += (sin(phase) * 0.35 + sin(phase * 2.0) * 0.2 + sin(phase * 5.0) * 0.06) * speed
		v += grit[i] * 0.3 * speed
		# Paper over the rollers, 1.0 to 4.8 s, with the stepper's ticks.
		var feeding := clampf((t - 1.0) / 0.2, 0.0, 1.0) * clampf((4.8 - t) / 0.2, 0.0, 1.0)
		var step := fmod(t, 0.04)
		v += (paper[i] * (0.25 + 0.1 * sin(TAU * 8.0 * t)) + sin(TAU * 1500.0 * step) * exp(-step * 400.0) * 0.25) * feeding
		# The cutter, and the copy sliding out into the tray.
		var cut := t - 5.0
		if cut >= 0.0:
			v += (grit[i] * 1.2 + sin(TAU * 140.0 * cut) * 0.8) * exp(-cut * 40.0)
		var slide := t - 5.15
		if slide >= 0.0:
			v += paper[i] * 0.4 * exp(-slide * 5.0) * clampf(slide / 0.05, 0.0, 1.0)
		out[i] = v * SfxSynth._edges(t, secs, 0.01)
	return SfxSynth._wav(SfxPlant._level(out, 0.75), LOW_RATE)


## An overhead box conveyor running: its motor's 60 Hz roar and gearbox whine, the
## rollers rumbling, a clack four times a second where each roller passes a joint
## in the belt, and the drive chain's rattle. Loud. Three seconds, no seam.
static func _conveyor() -> AudioStreamWAV:
	var secs: float = KINDS.conveyor_motor
	var n := int(secs * RATE)
	var rumble := SfxSynth._noise("conveyor_rumble", n, 0.05)
	var rattle := SfxSynth._noise("conveyor_rattle", n, 0.6)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var motor := sin(TAU * 60.0 * t) * 0.4 + sin(TAU * 120.0 * t) * 0.35 + sin(TAU * 180.0 * t) * 0.15
		var whine := sin(TAU * 420.0 * t) * 0.08
		var joint := fmod(t, 0.25)
		var clack := (sin(TAU * 900.0 * joint) * 0.5 + rattle[i]) * exp(-joint * 60.0) * minf(1.0, joint / 0.002) * (0.6 if int(t / 0.25) % 2 == 0 else 0.4)
		var chain := rattle[i] * 0.2 * (0.6 + 0.4 * sin(TAU * 12.0 * t))
		out[i] = tanh(motor * 1.4) * 0.7 + whine + rumble[i] * 3.0 + clack + chain
	return SfxSynth._loop(SfxSynth._wav(SfxPlant._level(out, 0.8), RATE))
