class_name ArchiveKey
extends Node3D
## Floor 18's Y1 (plan/floor-18/y1-archivist-key.md): the archivist's key. The
## stacks lighting notice by the stacks doors says the sensors are off after 19:00,
## "Override at the records desk (archivist key)". The key lies in the top drawer
## of the filing cabinet in the archivist's office (the archivist stepped out, the
## lamp still on); the override is a key switch on the records desk, on the
## clerk's side. Turned, the stacks' lights come on for the night, on every
## machine, and the `lights` table says so. Nothing on the main line needs it: the
## Shredder is blind, so the light only helps the crew see it coming.
##
## The key is worn, like floor G's staff keys: whoever takes it carries it for the
## crew, and it stays in the switch once turned.

const F := preload("res://scripts/world/archive_floor.gd")

## What the one who takes it carries (Inventory.ITEMS).
const ITEM := "archivist_key"
## The cabinet it's in (the first of the archivist's two), and which drawer: the
## top one (ArtProps.filing_cabinet's drawer3).
const CABINET := 0
const DRAWER := "Open_drawer3"
## Where it lies in that drawer (the drawer's moving part's space): on its bottom,
## towards the front, so it's in sight as soon as the drawer slides out.
const IN_DRAWER := Vector3(0.06, -0.113, 0.12)
## The key switch: on the records desk's top, at its south-east corner on the
## clerk's side (the clerk's chair is south of the desk, facing north), clear of
## the slip spike. Its plate faces the clerk.
const SWITCH_AT := Vector3(1.72, 1.002, 1.86)
const SWITCH_SIZE := Vector3(0.12, 0.07, 0.09)
## The lights it overrides (FacilityDB `lights`).
const LIGHT := "L18-STACKS"
## Words (approved by Augustine 2026-12-19, plan/approvals/floor-18-archivist-key-draft.md
## A3, A4; A1 and A2
## are the item's Inventory entry).
const TURN := "Turn the archivist's key"
const PLATE := "STACKS LIGHTS"
const STEEL := Color(0.72, 0.73, 0.75)

var key: KeyPiece
var switch: SwitchPiece
var drawer: Openable
var taken := false
var turned := false


## The key in its drawer and the switch on the desk, under `level` (dressed: the
## drawer is the dressing's). Null-safe on a bare floor: the key then lies on the
## cabinet's top.
static func fit(level: Node3D) -> ArchiveKey:
	var k := ArchiveKey.new()
	k.name = "ArchiveKey"
	level.add_child(k)
	var cab: Vector3 = F.staff_piece("archivist", "ArchCabinet", CABINET)[0] * Vector3(1, 0, 1)
	for o in level.find_children(DRAWER, "Openable", true, false):
		if level.to_local((o as Node3D).global_position).distance_to(cab) < 0.05:
			k.drawer = o
	k.key = KeyPiece.new()
	k.key.name = "ArchivistKey"
	k.key.owner_piece = k
	k.key.kind = "keys"
	if k.drawer:
		k.drawer.part.add_child(k.key)
		k.key.position = IN_DRAWER
		k.drawer.toggled.connect(func(_open, _peer): k._reach())
	else:
		k.add_child(k.key)
		k.key.position = cab + Vector3(0, 1.32, 0)
	k.key.add_to_group("interactable")
	k.key.aim = k.key._shape(Vector3(0.12, 0.05, 0.08), Vector3(0, 0.02, 0))
	_key_model(k.key)
	k.switch = SwitchPiece.new()
	k.switch.name = "StacksKeySwitch"
	k.switch.owner_piece = k
	k.switch.kind = "switch"
	k.switch.position = SWITCH_AT
	k.add_child(k.switch)
	k.switch.add_to_group("interactable")
	k.switch._shape(SWITCH_SIZE + Vector3(0.04, 0.04, 0.04), Vector3(0, SWITCH_SIZE.y / 2.0 + 0.02, 0))  # its foot on the desk top
	_switch_model(k.switch)
	# Both on the aim layer only (as the dressing's drawers are): something to look
	# at and press, nothing anyone bumps into or the Shredder's reach stops at.
	for piece in [k.key, k.switch]:
		piece.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)
		piece.collision_mask = 0
	k._reach()
	return k


## A small steel key with a paper tag, lying flat.
static func _key_model(root: Node3D) -> void:
	var m := ArtMesh.new()
	m.box(Vector3(-0.03, 0.002, 0), Vector3(0.022, 0.004, 0.02), STEEL)  # its bow
	m.box(Vector3(0.0, 0.002, 0), Vector3(0.04, 0.003, 0.006), STEEL)  # its blade
	m.box(Vector3(0.012, 0.002, 0.004), Vector3(0.01, 0.003, 0.004), STEEL)  # a bit
	m.rod(Vector3(-0.04, 0.003, 0), Vector3(-0.06, 0.003, 0.012), 0.001, Color(0.85, 0.85, 0.8), 4)  # the tag's string
	m.box(Vector3(-0.07, 0.0015, 0.02), Vector3(0.026, 0.003, 0.045), Color(0.9, 0.87, 0.76))  # the tag
	m.commit(root, "KeyModel", false, 0.35, 0.6)
	# The tag's word, as the notice calls the place it lights.
	var tag := Greybox.label(root, Vector3(-0.07, 0.0035, 0.02), "STACKS", 32, Color(0.15, 0.15, 0.18), 0)
	tag.pixel_size = 0.00028
	tag.rotation_degrees = Vector3(-90, 90, 0)
	tag.name = "KeyTag"


## A steel box with a keyhole cylinder on its clerk-side face, and its plate.
static func _switch_model(root: Node3D) -> void:
	var m := ArtMesh.new()
	var s := SWITCH_SIZE
	m.box(Vector3(0, s.y / 2.0, 0), s, Color(0.38, 0.39, 0.4))
	m.box(Vector3(0, s.y * 0.45, s.z / 2.0 + 0.004), Vector3(0.026, 0.026, 0.008), Color(0.78, 0.7, 0.4))  # the brass cylinder
	m.box(Vector3(0, s.y * 0.45, s.z / 2.0 + 0.0085), Vector3(0.003, 0.014, 0.001), Color(0.1, 0.1, 0.1))  # its keyway
	m.box(Vector3(0, s.y + 0.0015, 0.0), Vector3(s.x - 0.02, 0.003, s.z - 0.03), Color(0.82, 0.82, 0.78))  # the plate, on top
	m.commit(root, "SwitchModel", false, 0.45, 0.6)
	var plate := Greybox.label(root, Vector3(0, s.y + 0.0035, 0.0), PLATE, 32, Color(0.12, 0.12, 0.14), 0)
	plate.pixel_size = 0.00035
	plate.rotation_degrees.x = -90  # flat on top, read from the clerk's side
	plate.name = "SwitchPlate"
	var turn := Node3D.new()
	turn.name = "KeyIn"  # the key, once it's in the switch
	turn.position = Vector3(0, s.y * 0.45, s.z / 2.0 + 0.02)
	turn.visible = false
	root.add_child(turn)
	var k := ArtMesh.new()
	k.box(Vector3(0, 0, 0), Vector3(0.004, 0.022, 0.02), STEEL)
	k.box(Vector3(0, 0, -0.012), Vector3(0.003, 0.006, 0.01), STEEL)
	k.commit(turn, "KeyInModel", false, 0.35, 0.6)


## The key can be looked at and taken only while it's there and its drawer stands
## open; the switch answers only until it's turned.
func _reach() -> void:
	var open := drawer == null or drawer.is_open
	key.enabled = open and not taken
	key.aim.disabled = not key.enabled
	switch.enabled = not turned


## Every machine: player `peer` took the key.
func _take(peer: int, quiet := false) -> void:
	if taken:
		return
	taken = true
	key.visible = false
	_reach()
	if not quiet:
		key._give(peer, ITEM)
		key._sound_for(peer, "keys")


## Every machine: player `peer` turned the key in the switch. It stays there, and
## the stacks are lit for the night.
func _turn(peer: int, quiet := false) -> void:
	if turned:
		return
	turned = true
	_reach()
	switch.get_node("KeyIn").visible = true
	switch.get_node("KeyIn").rotation.z = -PI / 2.0
	if not quiet:
		key._take(peer, ITEM)
		Sfx.play(self, "keys", switch.position)
		Sfx.play(self, "switch", switch.position)
	var level := KitPiece.level_of(self)
	var db: FacilityDB = level.get("db") if level else null
	if db:
		db.run_silent("UPDATE lights SET is_on = 1 WHERE id = '%s'" % LIGHT)
		db.sync_world()


## Whoever still carries the key off the floor leaves it behind (every machine).
static func leave(inventory: Inventory) -> void:
	if inventory and inventory.has(ITEM):
		inventory.remove(ITEM)


## The key itself: worn, not held.
class KeyPiece:
	extends KitPiece

	var owner_piece: ArchiveKey
	var aim: CollisionShape3D

	func prompt_for(_hand: Dictionary) -> String:
		return KitWords.say("pick_up", [KitWords.item(ArchiveKey.ITEM)])

	func decide(peer: int, _hand: Dictionary) -> void:
		play("_picked", [peer])

	## Every machine.
	func _picked(peer: int) -> void:
		owner_piece._take(peer)


## The key switch on the records desk. Says nothing to anyone without the key.
class SwitchPiece:
	extends KitPiece

	var owner_piece: ArchiveKey

	func prompt_for(hand: Dictionary) -> String:
		return ArchiveKey.TURN if KitPiece.carries(hand, ArchiveKey.ITEM) else ""

	func can_use(hand: Dictionary) -> bool:
		return KitPiece.carries(hand, ArchiveKey.ITEM)

	func decide(peer: int, hand: Dictionary) -> void:
		if can_use(hand):
			play("_turned", [peer])

	## Every machine.
	func _turned(peer: int) -> void:
		owner_piece._turn(peer)
