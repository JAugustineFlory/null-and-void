class_name Level2Patch
extends Node3D
## X6, the camera re-patch (plan/floor-22/layout-plan.md): the camera lines' patch
## panel on the security systems room's north wall, one port and one jack per camera.
## CAM-4's lead hangs loose ("unplugged for the coffee machine", says the cameras
## table); plug it into its own jack and the break room's camera works again: its row
## reads live, and it holds the Watcher in its view like the others. CAM-1's lead can
## come out and go back, but its lens is smashed, so its row never changes. The
## working cameras' leads are tied in (no prompt): pulling them would break the
## cameras' own case. The level owns the cameras table: this only says what's linked.

## The panel: the north wall's middle, facing into the room.
const PANEL := Vector3(-11.0, 1.45, -39.84)
const LABELS := ["CAM-1", "CAM-2", "CAM-3", "CAM-4", "CAM-5"]
## The line that's off tonight, and the one whose lead is loose but can't help.
const LOOSE := "CAM-4"
const SPARE := "CAM-1"
## CAM-4's housing, high in the break room's north-west corner, and what it watches.
const HOUSING := Vector3(-15.74, 2.6, -21.7)
const ZONE := AABB(Vector3(-15.9, -1, -21.9), Vector3(9.8, 6, 7.8))

var panel: PatchPanel
## The housing's red light: on while CAM-4 runs.
var light: MeshInstance3D


static func fit(level: Node3D) -> Level2Patch:
	var p := Level2Patch.new()
	p.name = "CameraPatch"
	level.add_child(p)
	p.panel = PatchPanel.make(p, "f22_cameras", PANEL, 0.0, LABELS, "f22_cameras")
	p.panel.required = [LOOSE]
	for i in LABELS.size():
		var label: String = LABELS[i]
		if label != LOOSE:
			p.panel.plugged[i] = p.panel.jack_labels.find(label)
		var tied: bool = label != LOOSE and label != SPARE
		p.panel.ports[i].enabled = not tied
		p.panel.jacks[p.panel.jack_labels.find(label)].enabled = not tied
		p.panel._draw_lead(i)
	Greybox.panel(p, HOUSING, Vector3(0.25, 0.18, 0.35), Color(0.2, 0.2, 0.22))
	p.light = Greybox.panel(p, HOUSING + Vector3(0, -0.115, 0.12), Vector3(0.05, 0.05, 0.05), Color(1, 0.1, 0.1), 4.0)
	p.light.visible = false
	return p


func live() -> bool:
	return panel.is_linked(LOOSE)


## Every machine: CAM-4 runs (or stops).
func show_live(on: bool) -> void:
	light.visible = on
