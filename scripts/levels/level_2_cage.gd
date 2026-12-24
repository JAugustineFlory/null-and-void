class_name Level2Cage
extends Node3D
## X1, the equipment cage (plan/floor-22/layout-plan.md): a wire cage along the
## equipment room's south wall, where the guards keep what they take off visitors.
## Its door is padlocked, but its hinge pins are on the outside: holding the
## break-glass screwdriver, lift them out and the door comes off. Inside, a carton
## with a tag (room find W26) and a seventh visitor's things. Whoever takes the door
## off earns Lost Property (approved by Augustine 2026-12-24 17:55Z,
## plan/approvals/floor-22-set-pieces-words-draft.md). It opens no route.

## The cage's footprint (x, z, width, depth) against the south wall, 1 cm off it.
const CAGE := Rect2(-15.4, -7.1, 2.2, 0.99)
const CAGE_H := 2.2
const BAR := 0.04
## The door in its front: middle x, width, height.
const DOOR_X := -14.3
const DOOR_W := 0.9
const DOOR_H := 2.1
## Where the door stands once it's off: against the cage's east side, outside it.
const DOOR_OFF := Vector3(-13.13, 0, -6.6)
## The carton inside, on the cage's floor, and its tag on top.
const CARTON := Vector3(-14.8, 0.2, -6.55)
const CARTON_SIZE := Vector3(0.5, 0.4, 0.4)
## W25 and the reused words (floor G's ItemLock, Movement's tool hint).
const LIFT_PINS := "Lift the hinge pins out with the screwdriver"
const PADLOCKED := "It's padlocked."
## W26, the carton's tag.
const TAG_TITLE := "CONFISCATED - FLOOR 22"
const TAG := [
	TAG_TITLE,
	"Visitor, no escort. Hold for the security manager.",
	"Badge: VIS-07",
	{"text": "Never collected.", "hand": true},
]
## W27/W28 are its row in Achievements.
const FOUND := "secret:lost_property"

var door: Node3D
var door_body: StaticBody3D
var lock: HingeLock
var tag: Document
var is_open := false


## The hinge side: only a held screwdriver lifts the pins; carried, it says which
## tool would (VentGrille.TOOL_HINT); without one, the padlock is all you see.
class HingeLock extends ItemLock:
	func prompt_for(hand: Dictionary) -> String:
		if is_open:
			return ""
		if can_use(hand):
			return use_text
		if KitPiece.carries(hand, item):
			return VentGrille.TOOL_HINT % str(Inventory.ITEMS.get(item, {}).get("name", item)).to_lower()
		return need_text

	func can_use(hand: Dictionary) -> bool:
		return not is_open and str(hand.get("held", "")) == item


static func fit(level: Node3D) -> Level2Cage:
	var c := Level2Cage.new()
	c.name = "EquipmentCage"
	level.add_child(c)
	c._build(level.geo)
	return c


func _build(geo: Node3D) -> void:
	var steel := Color(0.32, 0.33, 0.34)
	var x0 := CAGE.position.x
	var x1 := CAGE.end.x
	var front := CAGE.position.y
	var back := CAGE.end.y
	var mid_z := (front + back) / 2.0
	var depth := back - front
	# The solids (geo, so navigation sees them): two sides, the front either side of
	# the door, the roof. Drawn as wire by the cage's own mesh, so their blocks hide.
	var d0 := DOOR_X - DOOR_W / 2.0
	var d1 := DOOR_X + DOOR_W / 2.0
	for spec in [
		["CageSide", Vector3(x0 + BAR / 2.0, CAGE_H / 2.0, mid_z), Vector3(BAR, CAGE_H, depth)],
		["CageSide", Vector3(x1 - BAR / 2.0, CAGE_H / 2.0, mid_z), Vector3(BAR, CAGE_H, depth)],
		["CageFront", Vector3((x0 + BAR + d0) / 2.0, CAGE_H / 2.0, front + BAR / 2.0), Vector3(d0 - x0 - BAR, CAGE_H, BAR)],
		["CageFront", Vector3((d1 + x1 - BAR) / 2.0, CAGE_H / 2.0, front + BAR / 2.0), Vector3(x1 - BAR - d1, CAGE_H, BAR)],
		["CageFront", Vector3(DOOR_X, (DOOR_H + CAGE_H) / 2.0, front + BAR / 2.0), Vector3(DOOR_W, CAGE_H - DOOR_H, BAR)],
		["CageRoof", Vector3((x0 + x1) / 2.0, CAGE_H - BAR / 2.0, mid_z + BAR / 2.0), Vector3(x1 - x0 - 2.0 * BAR, BAR, depth - BAR)],
	]:
		var b := Greybox.box(geo, spec[1], spec[2], steel, spec[0])
		for m in b.get_children():
			if m is MeshInstance3D:
				m.visible = false
	Greybox.box(geo, CARTON, CARTON_SIZE, Color(0.62, 0.48, 0.32), "CageCarton")
	# The wire: a frame round each side, bars every 10 cm, a rail every 50.
	var wire := ArtMesh.new()
	_wire(wire, Vector3(x0 + BAR / 2.0, 0, front), Vector3(x0 + BAR / 2.0, 0, back), steel)  # west side
	_wire(wire, Vector3(x1 - BAR / 2.0, 0, front), Vector3(x1 - BAR / 2.0, 0, back), steel)  # east side
	_wire(wire, Vector3(x0, 0, front + BAR / 2.0), Vector3(d0, 0, front + BAR / 2.0), steel)
	_wire(wire, Vector3(d1, 0, front + BAR / 2.0), Vector3(x1, 0, front + BAR / 2.0), steel)
	wire.box(Vector3(DOOR_X, (DOOR_H + CAGE_H) / 2.0, front + BAR / 2.0), Vector3(DOOR_W, CAGE_H - DOOR_H, BAR * 0.5), steel.darkened(0.2))
	for k in 12:  # the roof's mesh, front to back
		wire.box(Vector3((x0 + x1) / 2.0, CAGE_H - 0.01, front + 0.05 + k * (depth - 0.1) / 11.0), Vector3(x1 - x0 - 0.02, 0.012, 0.012), steel)
	wire.commit(self, "CageWire", true, 0.5, 0.6)
	# The door, on its own: it comes off.
	door = Node3D.new()
	door.name = "CageDoor"
	door.position = Vector3(DOOR_X, 0, front + BAR / 2.0)
	add_child(door)
	door_body = StaticBody3D.new()
	door_body.name = "CageDoorBody"
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(DOOR_W - 0.02, DOOR_H - 0.02, BAR)
	shape.shape = bs
	shape.position.y = DOOR_H / 2.0
	door_body.add_child(shape)
	door.add_child(door_body)
	var dm := ArtMesh.new()
	_wire(dm, Vector3(-DOOR_W / 2.0 + 0.01, 0.01, 0), Vector3(DOOR_W / 2.0 - 0.01, 0.01, 0), steel.lightened(0.1), DOOR_H - 0.02)
	# The hinges and their pins outside on the east edge; the hasp and padlock on the west.
	for y in [0.35, 1.75]:
		dm.box(Vector3(DOOR_W / 2.0 - 0.02, y, -0.035), Vector3(0.05, 0.1, 0.02), Color(0.25, 0.25, 0.26))
		dm.rod(Vector3(DOOR_W / 2.0 - 0.02, y + 0.07, -0.05), Vector3(DOOR_W / 2.0 - 0.02, y - 0.07, -0.05), 0.008, Color(0.7, 0.68, 0.6))
	dm.box(Vector3(-DOOR_W / 2.0 + 0.04, 1.05, -0.035), Vector3(0.06, 0.04, 0.02), Color(0.25, 0.25, 0.26))
	dm.box(Vector3(-DOOR_W / 2.0 + 0.04, 0.97, -0.055), Vector3(0.045, 0.055, 0.02), Color(0.72, 0.6, 0.25))  # the padlock
	dm.commit(door, "CageDoorWire", true, 0.5, 0.6)
	lock = HingeLock.new()
	lock.name = "Lock_f22_cage"
	lock.position = Vector3(DOOR_X, 1.05, front - 0.04)
	lock.item = VentGrille.SCREWDRIVER
	lock.use_text = LIFT_PINS
	lock.need_text = PADLOCKED
	lock.kind = "lever"
	lock.sound = "clunk"
	lock._shape(Vector3(DOOR_W, 2.0, 0.05))
	lock.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)  # aimed at, never bumped into
	add_child(lock)
	lock.add_to_group("interactable")
	lock.opened.connect(_on_opened)
	# Inside: the carton, its tag (W26), and what was in it laid on top.
	tag = Document.place(geo, CARTON + Vector3(-0.05, CARTON_SIZE.y / 2.0 + 0.002, 0.02), 90.0, TAG_TITLE, TAG, true, "paper", Vector2(0.2, 0.14))
	tag.name = "Doc_CageTag"
	var top := CARTON.y + CARTON_SIZE.y / 2.0
	ArtProps._piece(geo, Vector3(0.055, 0.004, 0.085), Vector3(CARTON.x + 0.17, top + 0.003, CARTON.z - 0.1), ArtPalette.flat(Color(0.9, 0.9, 0.86), 0.6))  # the torn badge
	ArtProps._piece(geo, Vector3(0.06, 0.022, 0.09), Vector3(CARTON.x + 0.16, top + 0.012, CARTON.z + 0.1), ArtPalette.flat(Color(0.1, 0.1, 0.11), 0.5))  # the dead pager
	ArtProps._piece(geo, Vector3(0.1, 0.014, 0.064), Vector3(CARTON.x - 0.15, top + 0.008, CARTON.z - 0.12), ArtPalette.flat(Color(0.15, 0.15, 0.16), 0.4))  # the unlabelled cassette


## A wire panel from `a` to `b` along the floor (same height for both), `h` tall:
## its frame, bars every 10 cm, a rail every 50 cm.
static func _wire(m: ArtMesh, a: Vector3, b: Vector3, color: Color, h := CAGE_H) -> void:
	var along := b - a
	var length := along.length()
	var dir := along / length
	var turn := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	var at := func(u: float, y: float) -> Vector3: return a + dir * u + Vector3(0, a.y + y, 0)
	m.oriented_box(at.call(0.015, h / 2.0), Vector3(0.03, h, 0.03), color, turn)
	m.oriented_box(at.call(length - 0.015, h / 2.0), Vector3(0.03, h, 0.03), color, turn)
	for y in [0.015, h - 0.015]:
		m.oriented_box(at.call(length / 2.0, y), Vector3(length, 0.03, 0.03), color, turn)
	var rails := int(h / 0.5)
	for k in range(1, rails + 1):
		if k * 0.5 < h - 0.05:
			m.oriented_box(at.call(length / 2.0, k * 0.5), Vector3(length - 0.04, 0.012, 0.012), color, turn)
	var bars := int(length / 0.1)
	for k in range(1, bars):
		m.oriented_box(at.call(k * length / bars, h / 2.0), Vector3(0.006, h - 0.04, 0.006), color, turn)


## Every machine: player `peer` lifted the pins. The door comes off and stands against
## the cage's east side, out of the doorway; the host gives the opener Lost Property.
func _on_opened(peer: int) -> void:
	if is_open:
		return
	is_open = true
	door.position = DOOR_OFF
	door.rotation_degrees.y = 90.0
	var sync := LevelSync.of(self)
	if sync and sync.is_host():
		sync.unlock_for([peer], FOUND)
