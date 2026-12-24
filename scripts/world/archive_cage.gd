class_name ArchiveCage
extends Node3D
## Floor 18's legal-hold cage gate (plan/floor-18/layout-plan.md: "its gate on a
## staff key"; plan/approvals/floor-18-cage-key-draft.md). A chain-link gate fills
## the 2 m gap in the cage's front, locked for the night. Its key hangs on the key
## board by the archivist's office door: the archivist keeps the records, and the
## legal holds with them. Whoever takes the key unlocks the gate for the whole crew,
## as floor G's staff keys do, and from then on it's an ordinary door ("Locked"
## becomes "Open the door"). The other way in is from below, up through grille L
## (ArchiveVents, the crowbar), and that's also the way out for anyone in there.
##
## The key is worn, like the archivist's key, and stays on 18. Its name and line in
## the inventory wait for Augustine's OK (K1, K2): until then they're blank, and the
## key offers nothing to pick up.

const F := preload("res://scripts/world/archive_floor.gd")

## What the one who takes it carries (Inventory.ITEMS).
const ITEM := "cage_key"
## The gate's door id (LevelBase.doors).
const GATE_ID := "ARC-LEGAL-CAGE"
## The gate: its middle and size, thin along x (the cage's front runs along z), in
## the gap between the two runs of cage (z -19.0..-17.0), 2 cm clear of each.
const GATE_AT := Vector3(25.0, 1.15, -18.0)
const GATE_SIZE := Vector3(0.05, 2.3, 1.96)
## The key board on the archivist's office west wall, north of nothing and south of
## the door (z -0.5..0.5): its middle, 5 mm off the wall's face (x 20.1).
const BOARD_AT := Vector3(20.115, 1.45, 1.05)
const BOARD_SIZE := Vector3(0.02, 0.32, 0.36)
## The board's hooks: two rows of three, the cage key on the top row's middle one.
const HOOKS := [Vector2(-0.11, 0.07), Vector2(0.0, 0.07), Vector2(0.11, 0.07), Vector2(-0.11, -0.06), Vector2(0.0, -0.06), Vector2(0.11, -0.06)]
const KEY_HOOK := 1
## The other keys still on the board (hook index): nobody's taking those tonight.
const OTHER_KEYS := [3, 5]
const WIRE := Color(0.55, 0.57, 0.58)
const BRASS := Color(0.78, 0.68, 0.32)
const TAG_RED := Color(0.75, 0.1, 0.08)
const BOARD_WOOD := Color(0.46, 0.32, 0.2)

var gate: Door
var key: KeyPiece
var taken := false


## The gate, under `level` (a LevelBase: it's one of its doors), and the key on its
## board.
static func fit(level: Node3D) -> ArchiveCage:
	var c := ArchiveCage.new()
	c.name = "ArchiveCage"
	level.add_child(c)
	c.gate = level.add_door(GATE_ID, GATE_AT, GATE_SIZE)
	c.gate.make_hinged(Vector3(0, 0, 0.5), 90.0)  # on its south post, swinging into the cage
	c.gate.locked = true
	_gate_model(c.gate)
	_board_model(c)
	c.key = KeyPiece.new()
	c.key.name = "CageKey"
	c.key.owner_piece = c
	c.key.kind = "keys"
	c.key.position = _hook(KEY_HOOK)
	c.add_child(c.key)
	c.key.add_to_group("interactable")
	c.key.aim = c.key._shape(Vector3(0.05, 0.12, 0.08), Vector3(0.02, -0.05, 0))
	# The aim layer only: something to look at and take, nothing to bump into.
	c.key.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)
	c.key.collision_mask = 0
	_key_model(c.key, true)
	c._reach()
	return c


## A hook's tip on the board (level space).
static func _hook(i: int) -> Vector3:
	var h: Vector2 = HOOKS[i]
	return BOARD_AT + Vector3(BOARD_SIZE.x / 2.0 + 0.025, h.y, h.x)


## The gate's look, on the leaf so it swings with it: a steel frame round the same
## mesh as the cage, in place of the plain slab a door draws.
static func _gate_model(d: Door) -> void:
	for n in d.get_children():
		if n is MeshInstance3D:
			n.visible = false
	var m := ArtMesh.new()
	var s := GATE_SIZE
	for z in [-s.z / 2.0 + 0.02, s.z / 2.0 - 0.02]:
		m.box(Vector3(0, 0, z), Vector3(0.04, s.y, 0.04), WIRE)  # its posts
	for y in [-s.y / 2.0 + 0.02, 0.0, s.y / 2.0 - 0.02]:
		m.box(Vector3(0, y, 0), Vector3(0.03, 0.03, s.z - 0.08), WIRE)  # its rails
	for w in 12:
		m.box(Vector3(0, 0, -s.z / 2.0 + 0.155 + w * 0.15), Vector3(0.006, s.y - 0.1, 0.006), WIRE.darkened(0.2))  # the mesh
	m.commit(d, "GateModel", false, 0.5, 0.6)


## The key board: a plank with six brass hooks and two old keys left on it.
static func _board_model(c: ArchiveCage) -> void:
	var m := ArtMesh.new()
	m.box(BOARD_AT, BOARD_SIZE, BOARD_WOOD)
	for i in HOOKS.size():
		var tip := _hook(i)
		m.box(tip - Vector3(0.0125, 0, 0), Vector3(0.025, 0.006, 0.006), BRASS)
	m.commit(c, "KeyBoard", false, 0.6, 0.3)
	for i in OTHER_KEYS:
		var other := Node3D.new()
		other.name = "BoardKey"
		other.position = _hook(i)
		c.add_child(other)
		_key_model(other, false)


## A brass key hanging from its bow, the blade down. The cage key has its red tag,
## with the room's own sign on it.
static func _key_model(root: Node3D, tagged: bool) -> void:
	var m := ArtMesh.new()
	m.box(Vector3(0.0, -0.012, 0), Vector3(0.004, 0.022, 0.02), BRASS)  # its bow
	m.box(Vector3(0.0, -0.045, 0), Vector3(0.003, 0.045, 0.007), BRASS)  # its blade
	m.box(Vector3(0.0, -0.06, 0.005), Vector3(0.003, 0.012, 0.005), BRASS)  # a bit
	if tagged:
		m.box(Vector3(0.004, -0.06, -0.022), Vector3(0.003, 0.05, 0.028), TAG_RED)  # the tag
	m.commit(root, "KeyModel", false, 0.35, 0.6)
	if not tagged:
		return
	var tag := Greybox.label(root, Vector3(0.006, -0.06, -0.022), "LEGAL HOLD", 32, Color(0.95, 0.92, 0.85), 90.0)
	tag.pixel_size = 0.00022
	tag.rotation_degrees = Vector3(0, 90, 90)  # along the tag, read from the room
	tag.name = "KeyTag"


## The key can be taken while it hangs there, once it has words to be taken with.
func _reach() -> void:
	key.enabled = not taken and Inventory.item_name(ITEM) != ""
	key.aim.disabled = not key.enabled


## Every machine: player `peer` took the key, and the gate is unlocked for the crew.
## `quiet` for a floor that starts that way.
func _take(peer: int, quiet := false) -> void:
	if taken:
		return
	taken = true
	key.visible = false
	_reach()
	gate.locked = false
	if not quiet:
		key._give(peer, ITEM)
		key._sound_for(peer, "keys")


## Whoever still carries the key off the floor leaves it behind (every machine).
static func leave(inventory: Inventory) -> void:
	if inventory == null:
		return
	while inventory.has(ITEM):
		inventory.remove(ITEM)


## The key itself: worn, not held.
class KeyPiece:
	extends KitPiece

	var owner_piece: ArchiveCage
	var aim: CollisionShape3D

	func prompt_for(_hand: Dictionary) -> String:
		if Inventory.item_name(ArchiveCage.ITEM) == "":
			return ""
		return KitWords.say("pick_up", [KitWords.item(ArchiveCage.ITEM)])

	func decide(peer: int, _hand: Dictionary) -> void:
		if not owner_piece.taken:
			play("_picked", [peer])

	## Every machine.
	func _picked(peer: int) -> void:
		owner_piece._take(peer)
