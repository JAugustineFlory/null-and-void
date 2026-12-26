class_name WatcherLook
extends Node
## The Watcher breaking out of stasis (plan/floor-22/watcher.md, "Breaking out"):
## each lurch of the breakout (Watcher.burst, fired on every machine) makes its
## body stutter for a moment, as if it were breaking out of a shell or being
## rewritten. It jitters in steps, squashes, its arms twitch, and a pale copy of
## it is left behind where it stood. The first, heaviest burst stutters most
## (strength 1.0) and the last barely (0.0). No words.
##
## Co-op: the host's _new_pose() owns, and syncs, the Watcher's own transform,
## Body:rotation and the arm pivots' rotation. This never writes those. It moves
## a "Shell" node it puts between Body and the torso, legs and head, a "Twitch"
## node under each arm pivot, and Body:position. Each machine plays it from its
## own burst signal, so nothing new needs syncing. The collision shape is never
## touched.

## How long one burst's stutter lasts, at strength 0 and at strength 1 (s).
const SHORT := 0.12
const LONG := 0.32
## How often the stutter jumps to a new offset (s): steps, not a smooth shake.
const STEP := 1.0 / 30.0
## At full strength: how far Body jumps sideways (m), how much the shell squashes,
## how far an arm twitches (rad).
const JUMP := 0.07
const SQUASH := 0.09
const TWITCH := 0.45
## How long the pale copy left behind takes to fade (s).
const GHOST_FADE := 0.2

var watcher: Node3D
var shell: Node3D
var twitches: Array[Node3D] = []
var _left := 0.0
var _length := 0.0
var _strength := 0.0
var _step := 0.0
var _rng := RandomNumberGenerator.new()


## Fits `w` (a Watcher) with the look and returns it. Safe before or after the
## Watcher's _ready; calling it twice changes nothing.
static func attach(w: Node3D) -> WatcherLook:
	var had := w.get_node_or_null("WatcherLook")
	if had is WatcherLook:
		return had
	var look := WatcherLook.new()
	look.name = "WatcherLook"
	look.watcher = w
	w.add_child(look)
	if w.has_signal("burst"):
		w.connect("burst", look.play)
	if w.has_signal("started_moving"):
		w.connect("started_moving", look.settle)
	return look


func _ready() -> void:
	_rng.seed = hash(watcher.name) ^ get_instance_id()
	if watcher.get_node_or_null("Body") == null:
		watcher.ready.connect(_fit, CONNECT_ONE_SHOT)
	else:
		_fit()


## Puts Shell between Body and its torso, legs and head, and a Twitch node
## between each arm pivot and its arm.
func _fit() -> void:
	var body: Node3D = watcher.get_node_or_null("Body")
	if body == null or shell != null:
		return
	shell = Node3D.new()
	shell.name = "Shell"
	var parts: Array[Node] = body.get_children().filter(func(c): return c is MeshInstance3D)
	body.add_child(shell)
	for p in parts:
		p.reparent(shell, false)
	for arm_name in ["ArmL", "ArmR"]:
		var pivot: Node3D = body.get_node_or_null(arm_name)
		if pivot == null:
			continue
		var tw := Node3D.new()
		tw.name = "Twitch"
		var arms := pivot.get_children()
		pivot.add_child(tw)
		for a in arms:
			a.reparent(tw, false)
		twitches.append(tw)


## One lurch of the breakout: stutter for a moment, harder for a stronger burst.
func play(strength: float) -> void:
	if shell == null:
		return
	_strength = clampf(strength, 0.0, 1.0)
	_length = lerpf(SHORT, LONG, _strength)
	_left = _length
	_step = 0.0
	_ghost()


## Fluid again: stand still where it is.
func settle() -> void:
	_left = 0.0
	_rest()


func is_stuttering() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0:
		_rest()
		return
	_step -= delta
	if _step > 0.0:
		return
	_step = STEP
	var k := maxf(_strength * 0.4 + 0.6 * _strength * (_left / _length), 0.15)  # eases off over the burst
	var body: Node3D = shell.get_parent()
	body.position = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * JUMP * k
	var sq := _rng.randf_range(0.3, 1.0) * SQUASH * k
	shell.scale = Vector3(1.0 + sq * 0.5, 1.0 - sq, 1.0 + sq * 0.5)
	shell.position = Vector3(_rng.randf_range(-0.02, 0.02) * k, 0, 0)
	for tw in twitches:
		tw.rotation = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-0.5, 0.5)) * TWITCH * k


func _rest() -> void:
	if shell == null:
		return
	(shell.get_parent() as Node3D).position = Vector3.ZERO
	shell.scale = Vector3.ONE
	shell.position = Vector3.ZERO
	for tw in twitches:
		tw.rotation = Vector3.ZERO


## A pale copy of the body left where it stood, fading: the shell it breaks out of.
func _ghost() -> void:
	var level := watcher.get_parent()
	if level == null or not watcher.is_inside_tree():
		return
	var ghost := Node3D.new()
	ghost.name = "WatcherGhost"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.85, 0.88, 0.9, 0.35 * maxf(_strength, 0.3))
	level.add_child(ghost)
	var parts: Array = shell.get_children()
	for tw in twitches:
		parts.append_array(tw.get_children())
	for mi in parts:
		if not mi is MeshInstance3D:
			continue
		var copy := MeshInstance3D.new()
		copy.mesh = (mi as MeshInstance3D).mesh
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
		copy.global_transform = (mi as MeshInstance3D).global_transform
	var tween := ghost.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, GHOST_FADE)
	tween.tween_callback(ghost.queue_free)
