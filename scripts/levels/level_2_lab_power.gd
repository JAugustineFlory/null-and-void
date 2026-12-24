class_name Level2LabPower
extends Node3D
## X3, Lab A's lights (plan/floor-22/layout-plan.md): the lab wing's lighting panel on
## the lab corridor's wall by LAB-A, one fuse per room, each labelled with the room's
## door sign. SECURE LAB A's fuse is missing tonight, so Lab A is dark. Fit a fuse (a
## spare lies on the equipment room's sign-out counter) or pull another room's, and
## Lab A's lights come up, with its researcher's note (room find F3) on the bench.
## Every circuit drives its own room's lights; nothing here opens a door.

## The panel: on the lab corridor's west wall, north of LAB-A's door, facing east.
const PANEL := Vector3(-31.795, 1.45, -35.0)
## The wing's rooms on the panel, west wall north to south, by their doors.
const ROOM_DOORS := ["LAB-A", "LAB-SUPPORT", "RESEARCH", "LAB-C", "LAB-STORES"]
const DARK_DOOR := "LAB-A"
## The spare on the equipment room's sign-out counter.
const SPARE_FUSE := Vector3(-13.3, 0.9, -13.55)
## Room find F3, approved 2026-12-14 (plan/approvals/floor-22-room-finds-draft.md),
## taped flat to Lab A's west bench. Readable once the lights are back.
const NOTE_AT := Vector3(-39.2, 0.922, -34.2)
const NOTE := [
	"BENCH RESERVED: BATCH 7 RE-TEST",
	"Cold room readings by hand, every 4 hours. Don't trust the chart.",
	{"text": "- I.V.", "hand": true},
]

var fuse_box: FuseBox
var spare_fuse: GearPickup
var note: Document


## Each room's lights group on the level (Level2Floor puts them there).
static func group_of(door: String) -> String:
	return "wing_" + String(SecurityFloor.DOOR_ROOMS[door])


## The circuit's label: the room's door sign.
static func circuit_of(door: String) -> String:
	return SecurityFloor.SIGNS[door]


static func fit(level: Node3D) -> Level2LabPower:
	var p := Level2LabPower.new()
	p.name = "LabPower"
	level.add_child(p)
	var circuits := ROOM_DOORS.map(func(d: String) -> String: return circuit_of(d))
	p.fuse_box = FuseBox.make(p, "lab22", PANEL, 90.0, circuits, [], [ROOM_DOORS.find(DARK_DOOR)])
	p.fuse_box.circuit_changed.connect(p._on_circuit)
	# Two-word circuits are wider than a fuse: two lines each, as on 14 and G.
	for label in p.fuse_box.find_children("*", "Label3D", false, false):
		label.text = label.text.replace(" ", "\n")
		label.line_spacing = -6.0
		var longest: int = Array(label.text.split("\n")).map(func(w): return w.length()).max()
		label.font_size = mini(label.font_size, int(label.font_size * 7.0 / longest))
	p.spare_fuse = GearPickup.make(p, "fuse", SPARE_FUSE, 20.0)
	p.spare_fuse.name = "Gear_f22_spare_fuse"
	p.note = Document.place(p, NOTE_AT, 90.0, NOTE[0], NOTE, true, "paper")
	p.note.name = "Doc_LabABenchNote"
	for d in ROOM_DOORS:
		p._follow(level, circuit_of(d), p.fuse_box.is_live(circuit_of(d)))
	return p


## Is room `door`'s circuit live?
func lit(door: String) -> bool:
	return fuse_box.is_live(circuit_of(door))


# Every machine: a fuse went in or came out.
func _on_circuit(circuit: String, live: bool, _peer: int) -> void:
	_follow(KitPiece.level_of(self), circuit, live)


# The room on `circuit` follows it: its lights, and in Lab A the note's legible.
func _follow(level: Node, circuit: String, live: bool) -> void:
	if level == null:
		return
	for d in ROOM_DOORS:
		if circuit_of(d) != circuit:
			continue
		for l: Light3D in level.lights.get(group_of(d), []):
			if not l.has_meta("fused_energy"):
				l.set_meta("fused_energy", l.light_energy)
			l.light_energy = l.get_meta("fused_energy") if live else 0.0
		if d == DARK_DOOR and note:
			note.enabled = live
