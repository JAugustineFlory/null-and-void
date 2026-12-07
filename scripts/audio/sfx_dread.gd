class_name SfxDread
extends Node
## What floor G's dread pass sounds like (GroundDread, which plays on every machine).
## Nothing in it says WARDEN; it's the building, doing things by itself:
##   a hall light coming on ahead of the crew: somewhere in the wall a contactor
##     clunks, the tube's starter ticks and it strikes with a ping;
##   the lift's counter dropping: the indicator's relay ticks once a floor, faster
##     and faster as it comes the rest of the way;
##   it reads G: the car's brake catches behind the doors (the doors' own bell
##     follows as they open: SfxElevator).
## Duck-typed (it only needs the signals), so it can be fitted to any floor's dread.

const RATE := 11025
## Sound kind -> seconds.
const KINDS := {"tube_strike": 0.9, "floor_tick": 0.05}
## The indicator's relay can't tick faster than this (seconds): at arrive()'s pace
## it chatters.
const TICK_GAP := 0.05
## Where the floor indicator is, over the lift's doors (the lift's space).
const INDICATOR := Vector3(0, 2.6, 0)

var dread: Node
## What played, newest last (tests): kinds.
var heard: Array[String] = []
var _since_tick := INF


## Gives `d` (a GroundDread) its sounds. Call once, after it's made.
static func attach(d: Node) -> SfxDread:
	var s := SfxDread.new()
	s.name = "Sounds"
	s.dread = d
	d.add_child(s)
	d.connect("hall_light_on", s._on_light)
	d.connect("lift_floor_changed", s._on_floor)
	d.connect("lift_arrived", s._on_arrived)
	return s


func _process(delta: float) -> void:
	_since_tick += delta


func _on_light(_index: int, at: Vector3) -> void:
	var space = dread.get("floor_space")
	if space is Node3D and space.is_inside_tree():
		_play(space, "tube_strike", (space as Node3D).to_local(at))


func _on_floor(_label: String) -> void:
	if _since_tick < TICK_GAP:
		return
	_since_tick = 0.0
	_play_at_lift("floor_tick", -6.0)


func _on_arrived() -> void:
	_play_at_lift("lift_thunk", -2.0)


func _play_at_lift(kind: String, db := 0.0) -> void:
	var lift = dread.get("elevator")
	if lift is Node3D and is_instance_valid(lift) and lift.get_parent() is Node3D:
		_play(lift.get_parent(), kind, (lift as Node3D).position + (lift as Node3D).basis * INDICATOR, db)


func _play(parent: Node, kind: String, pos: Vector3, db := 0.0) -> void:
	heard.append(kind)
	if heard.size() > 32:
		heard.pop_front()
	Sfx.play(parent, kind, pos, db)


## The sound called `kind`, or null.
static func make(kind: String) -> AudioStreamWAV:
	if not KINDS.has(kind):
		return null
	var secs: float = KINDS[kind]
	var n := int(secs * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var lower := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		lower = lerpf(lower, noise, 0.04)
		var v := 0.0
		match kind:
			"tube_strike":
				# A contactor in the wall closing (a deep clunk), the starter ticking
				# twice, and the tube striking with a bright ping and a buzz that settles.
				v = lower * 3.0 * exp(-t * 25.0) + sin(TAU * 70.0 * t) * 0.4 * exp(-t * 18.0)
				for at in [0.18, 0.32]:
					var s: float = t - at
					if s >= 0.0:
						v += noise * exp(-s * 500.0) * 0.5
				var on := t - 0.45
				if on >= 0.0:
					v += sin(TAU * 3200.0 * on) * exp(-on * 18.0) * 0.25
					v += (sin(TAU * 120.0 * on) * 0.3 + sin(TAU * 240.0 * on) * 0.12) * exp(-on * 4.0) * minf(1.0, on * 40.0)
			"floor_tick":
				# The indicator's stepping relay: one small dry tick.
				v = noise * exp(-t * 600.0) * 0.6 + sin(TAU * 1900.0 * t) * exp(-t * 180.0) * 0.4
		out[i] = v
	var top := 0.0
	for v in out:
		top = maxf(top, absf(v))
	for i in n:
		out[i] *= 0.8 / top
	return SfxSynth._wav(out, RATE)
