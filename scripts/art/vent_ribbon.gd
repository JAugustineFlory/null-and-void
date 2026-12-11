class_name VentRibbon
extends Node3D
## A strip of ribbon tied to a floor vent, the way building engineers check a
## supply: it stands up and trembles in the air while the fan runs (`blowing`),
## and lies over when the fan stops. Looks only.

var blowing := true
var _t := 0.0
var _lift := 1.0


## A ribbon tied at `pos` (in `parent`'s space), `turn` degrees round.
static func make(parent: Node3D, pos: Vector3, turn: float = 0.0) -> VentRibbon:
	var r := VentRibbon.new()
	r.name = "VentRibbon"
	r.position = pos
	r.rotation_degrees.y = turn
	r._t = fmod(absf(pos.x * 3.1 + pos.z * 1.7), TAU)  # no two in step
	var strip := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.018, 0.2, 0.001)
	strip.mesh = mesh
	strip.position.y = 0.1
	strip.material_override = ArtPalette.flat(Color(0.75, 0.16, 0.12), 0.9)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hinge := Node3D.new()
	hinge.name = "Strip"
	hinge.add_child(strip)
	r.add_child(hinge)
	parent.add_child(r)
	return r


func _process(delta: float) -> void:
	_lift = move_toward(_lift, 1.0 if blowing else 0.0, delta * 0.7)
	if _lift > 0.0:
		_t += delta * 11.0
	var strip := get_child(0) as Node3D
	strip.rotation.x = lerpf(1.5, sin(_t) * 0.2 + sin(_t * 2.3) * 0.08, _lift)
	strip.rotation.z = sin(_t * 1.7) * 0.14 * _lift
