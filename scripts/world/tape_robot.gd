class_name TapeRobot
extends Node3D
## F4 (floor 14): a tape library cabinet's robot stopped mid-swap. Its picker is
## half way down the gantry with a cartridge in its hand, its fault light amber,
## because a screwdriver's jammed in the gear train on the cabinet's side
## (GearTrain, E3). Pull it out and the gears turn: the picker finishes its swap,
## seats the cartridge in a drive, and goes back to work like the others; the I/O
## station's hatch on the front drops open. Driven by the GearTrain as its gate
## (`openness`, `set_jammed`), so every machine plays the swap from the host's
## jam; nothing here is decided on its own.

## The swap's done (every machine, once).
signal finished

## Where the swap is: 0 the stop it jammed at, 1 done.
var openness := 0.0
var jammed := true
## Of the swap per second, once it's free.
const SPEED := 0.3
var cabinet: StaticBody3D
var _beam: Node3D
var _hand: Node3D
var _tape: Node3D
var _fault: MeshInstance3D
var hatch: Node3D
var _done := false
## Its swap has been heard starting (once).
var _heard := false

## The picker's way through the swap, in the cabinet's space: [progress, gantry
## y, hand x, tape z (in the hand, + into the drives)].
const PATH := [[0.0, 0.84, -0.16, 0.0], [0.3, 0.84, 0.0, 0.0], [0.65, 1.27, -0.13, 0.0], [1.0, 1.27, -0.13, 0.3]]


## Fit the robot to `cab` (an ArtProps.tape_library built with working = false).
static func fit(cab: StaticBody3D) -> TapeRobot:
	var r := TapeRobot.new()
	r.name = "TapeRobot"
	r.cabinet = cab
	cab.add_child(r)
	r._beam = cab.get_node("Gantry")
	r._hand = r._beam.get_node("Picker")
	# The cartridge in its hand: black, a white label on its end.
	r._tape = Node3D.new()
	r._tape.name = "Cartridge"
	r._hand.add_child(r._tape)
	var m := ArtMesh.new()
	m.box(Vector3(0, -0.07, 0), Vector3(0.1, 0.1, 0.11), Color(0.07, 0.07, 0.08))
	m.box(Vector3(0, -0.05, -0.0565), Vector3(0.07, 0.03, 0.002), Color(0.9, 0.9, 0.85))
	m.commit(r._tape, "Mesh", false, 0.6)
	# The fault light on the control panel, beside the screen.
	r._fault = MeshInstance3D.new()
	r._fault.mesh = Greybox.box_mesh(Vector3(0.02, 0.02, 0.004))
	r._fault.material_override = ArtPalette.glow(Color(1.0, 0.55, 0.1), 1.6)
	r._fault.position = Vector3(0.47, 0.35, -0.465)
	cab.add_child(r._fault)
	# The I/O station: a hatch low on the front, hinged at its foot.
	var recess := ArtMesh.new()
	recess.box(Vector3(-0.25, 0.33, -0.44), Vector3(0.3, 0.16, 0.02), Color(0.05, 0.05, 0.06))
	recess.commit(cab, "IoRecess", false, 0.8)
	r.hatch = Node3D.new()
	r.hatch.name = "IoHatch"
	r.hatch.position = Vector3(-0.25, 0.25, -0.462)
	cab.add_child(r.hatch)
	var hm := ArtMesh.new()
	hm.box(Vector3(0, 0.08, 0), Vector3(0.3, 0.16, 0.012), Color(0.3, 0.31, 0.34))
	hm.box(Vector3(0, 0.13, -0.008), Vector3(0.12, 0.015, 0.006), Color(0.62, 0.63, 0.6))  # its finger pull
	hm.commit(r.hatch, "Mesh", false, 0.5)
	r._pose()
	return r


## The GearTrain's gate: stopped by the jam, or free to run on.
func set_jammed(on: bool, at: float) -> void:
	jammed = on
	if _done:
		return  # the swap's over: jamming its gears again doesn't undo it
	if not on and not _heard:
		_heard = true
		Sfx.play(cabinet, "tape_robot", Vector3(0, 1.0, 0))  # free, its picker whirs on through the swap
	openness = clampf(at, 0.0, 1.0)
	_pose()


func _physics_process(delta: float) -> void:
	if jammed or _done:
		return
	openness = minf(1.0, openness + SPEED * delta)
	_pose()
	if openness >= 1.0:
		_finish()


func _pose() -> void:
	var a: Array = PATH[0]
	var b: Array = PATH[-1]
	for i in PATH.size() - 1:
		if openness <= PATH[i + 1][0]:
			a = PATH[i]
			b = PATH[i + 1]
			break
	var t := 0.0 if is_equal_approx(b[0], a[0]) else clampf((openness - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	t = smoothstep(0.0, 1.0, t)
	_beam.position.y = lerpf(a[1], b[1], t)
	_hand.position.x = lerpf(a[2], b[2], t)
	_tape.position.z = lerpf(a[3], b[3], t)
	if is_instance_valid(_fault):
		_fault.visible = openness < 1.0


## Done: the cartridge stays in the drive, the hatch drops open, and the picker
## goes back to its errands with the rest.
func _finish() -> void:
	_done = true
	var at := _tape.global_transform
	_hand.remove_child(_tape)
	cabinet.add_child(_tape)
	_tape.global_transform = at
	hatch.rotation_degrees.x = -80.0  # its top out toward the room
	Sfx.play(cabinet, "clunk", hatch.position)  # it drops open
	ArtProps._tape_robot(_beam, _hand, 3)
	finished.emit()
