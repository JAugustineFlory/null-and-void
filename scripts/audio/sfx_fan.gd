class_name SfxFan
extends Node
## A duct's supply fan: its hum (the blades' drone, the air rushing through, a loose
## guard ticking) for as long as its circuit is live. Pull its fuse and it winds
## down to nothing; fit one and it spins back up. It follows FuseBox.circuit_changed,
## which plays on every machine, so the whole crew hears it stop.
## A fan with no fuse box just runs.

const RATE := 11025
## The loop's length, in seconds: every tone in it is a whole number of cycles.
const LENGTH := 2.0
## Seconds to spin down from full speed when its power's cut, and back up (as the
## blades do: GroundVents).
const SPIN_DOWN := 2.0
const SPIN_UP := 2.0
## How low it sounds as it slows, against full speed.
const SLOWEST := 0.3

var fan: Node3D
var box: FuseBox
var circuit := ""
## It has power (where it's heading), and how fast it's turning now, 0 to 1.
var running := true
var spin := 1.0
var hum: AudioStreamPlayer3D
var _db := 0.0


## Gives `fan` its hum, at `at` (in its space), powered from `on_box`'s `on_circuit`.
static func attach(f: Node3D, on_box: FuseBox = null, on_circuit := "", at := Vector3.ZERO) -> SfxFan:
	var s := SfxFan.new()
	s.name = "FanSound"
	s.fan = f
	s.box = on_box
	s.circuit = on_circuit
	s.running = on_box == null or on_box.is_live(on_circuit)
	s.spin = 1.0 if s.running else 0.0
	f.add_child(s)
	s.hum = Sfx.loop(f, "supply_fan", at)
	s.hum.autoplay = false  # it plays while the fan turns
	s._db = s.hum.volume_db
	if on_box:
		on_box.circuit_changed.connect(func(c, live, _peer): if c == on_circuit: s.running = live)
	s._apply()
	return s


func _process(delta: float) -> void:
	spin = move_toward(spin, 1.0 if running else 0.0, delta / (SPIN_UP if running else SPIN_DOWN))
	_apply()


func _apply() -> void:
	if not is_instance_valid(hum):
		return
	# Slowing, it drops in pitch and fades; stopped, it's silent (and costs nothing).
	hum.pitch_scale = lerpf(SLOWEST, 1.0, spin)
	hum.volume_db = _db + linear_to_db(maxf(spin * spin, 0.0001))
	if spin <= 0.0 and hum.playing:
		hum.stop()
	elif spin > 0.0 and not hum.playing and hum.is_inside_tree():
		hum.play(randf() * hum.stream.get_length())


## The fan's hum, ready to loop, or null for any other `kind`.
static func make(kind: String) -> AudioStreamWAV:
	if kind != "supply_fan":
		return null
	var n := int(LENGTH * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var air := SfxSynth._noise("supply_fan_air", n, 0.3)
	var deep := SfxSynth._noise("supply_fan_deep", n, 0.03)
	for i in n:
		var t := float(i) / RATE
		# Six blades at 20 turns a second: a 120 Hz drone and its overtones, pulsing
		# a little once a turn; the guard ticks where a blade's tip catches it.
		var turn := 0.85 + 0.15 * sin(TAU * 20.0 * t)
		var drone := sin(TAU * 120.0 * t) * 0.35 + sin(TAU * 240.0 * t) * 0.15 + sin(TAU * 360.0 * t) * 0.06
		var into := fmod(t, 0.05)
		var tick := sin(TAU * 2100.0 * into) * exp(-into * 300.0) * 0.08
		out[i] = drone * turn + air[i] * 0.5 * turn + deep[i] * 3.0 + tick
	var top := 0.0
	for v in out:
		top = maxf(top, absf(v))
	for i in n:
		out[i] *= 0.6 / top
	return SfxSynth._loop(SfxSynth._wav(out, RATE))
