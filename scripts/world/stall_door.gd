class_name StallDoor
extends Node3D
## A restroom stall's door: a light leaf on its jamb, off the floor like any
## stall's. It stands open into the stall. While someone hides in there (`spot`, a
## HidingSpot) it's pushed to; it swings open again as they get out. It follows
## whoever is in the spot, a teammate's puppet too, so every machine shows the same
## door without asking the host. For looking at: nothing collides with it.

## Open, it stands this far round from shut.
const OPEN_DEG := 82.0
## Shut to open (or back) in about a third of a second.
const SPEED := 3.0
const COLOR := Color(0.5, 0.56, 0.58)

## The stall's hiding place, if the floor has made one.
var spot: Node
## 0 open, 1 shut.
var shut := 0.0


## A door hung at `hinge` (the floor under the doorway's north jamb, on the stall's
## west front), `wide` across, opening east into the stall.
static func make(parent: Node, hinge: Vector3, wide: float) -> StallDoor:
	var d := StallDoor.new()
	d.position = hinge  # before add_child
	var leaf := MeshInstance3D.new()
	leaf.name = "Leaf"
	var box := BoxMesh.new()
	box.size = Vector3(0.03, 1.6, wide - 0.04)
	leaf.mesh = box
	leaf.position = Vector3(0, 0.3 + 0.8, wide / 2.0)
	leaf.material_override = Greybox.mat(COLOR, 0.0, 0.6)
	d.add_child(leaf)
	var latch := MeshInstance3D.new()
	latch.name = "Latch"
	var knob := BoxMesh.new()
	knob.size = Vector3(0.05, 0.04, 0.08)
	latch.mesh = knob
	latch.position = Vector3(0, 1.0, wide - 0.1)
	latch.material_override = Greybox.mat(Color(0.75, 0.76, 0.78), 0.6, 0.35)
	d.add_child(latch)
	parent.add_child(d)
	d._pose()
	return d


func _process(delta: float) -> void:
	var to := 1.0 if spot != null and is_instance_valid(spot) and Counterplay.hiding_in(spot) != null else 0.0
	if is_equal_approx(shut, to):
		return
	shut = move_toward(shut, to, delta * SPEED)
	_pose()
	if shut == 1.0:
		Sfx.play(get_parent(), "stall_latch", position)  # pushed to: its bolt slides across


func _pose() -> void:
	rotation.y = deg_to_rad(OPEN_DEG * (1.0 - shut))
