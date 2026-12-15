class_name GroundKeys
extends Node3D
## Floor G's staff keys (the room audit's P1, plan/floor-g/layout-plan.md): a ring
## of three tagged keys on a hook in the security post's key cabinet. The post is
## reached by duct, so a crew that crawls there and opens the cabinet can take the
## ring, and from then on three staff rooms nobody could get into are ordinary
## doors for the whole crew: visitor badges, the janitor's closet and the kitchen.
## Nothing on the main line needs them.
##
## No new words: the ring is picked up like any gear ("Pick up the key ring", the
## kit's line and floor 18's item name), its tags repeat the three doors' own
## signs, and each door goes from "Locked" to "Open the door". The doors open for
## the whole crew; whoever took the ring has it in their inventory ("Staff keys",
## Augustine's OK 2026-12-14), worn like the visitor badge.
##
## On the way back (GroundCarry) the doors a crew unlocked are still unlocked, and
## the ones they left standing open still stand open; a crew that never took the
## ring finds it where it hung.

## The doors the ring opens (GroundFloor.DOORS ids), and each key's tag: that
## door's sign, word for word.
const DOORS := ["VISITOR-BADGES", "JANITOR", "KITCHEN"]
const TAGS := ["VISITOR BADGES", "JANITOR", "KITCHEN"]
## The hook it hangs from: the middle hook of the cabinet's middle row (the
## dressing leaves it bare, DressGroundRooms._key_cabinet), 1 cm off the back.
const HOOK := GroundFloor.KEY_CABINET + Vector3(-0.03, 0.0, 0.0)
## What the one who takes it carries (Inventory.ITEMS): the doors open for the
## whole crew all the same.
const ITEM := "staff_keys"
const RING_R := 0.022
const TAG := Vector3(0.004, 0.024, 0.1)
const BRASS := Color(0.75, 0.65, 0.3)

var ring: Ring
## By GroundFloor id: the three Doors.
var doors := {}
var taken := false
## The cabinet's own door, once the dressing has hung it (null on a bare floor).
var cabinet: Openable
## Doors that have turned in their lock already (the keys jingle only the first time).
var _turned := {}


## The ring on its hook, under `parent` (a level, or floor G's node in one), for
## that floor's `floor_doors` (GroundFloor.doors). Pieces are named `prefix` + id.
static func fit(parent: Node3D, floor_doors: Dictionary, prefix: String = "") -> GroundKeys:
	var k := GroundKeys.new()
	k.name = "GroundKeys"
	parent.add_child(k)
	for id in DOORS:
		if floor_doors.has(id):
			k.doors[id] = floor_doors[id]
			(floor_doors[id] as Door).moved.connect(k._on_door_moved.bind(id))
	k.ring = Ring.new()
	k.ring.name = prefix + "KeyRing"
	k.ring.position = HOOK
	k.ring.kind = "keys"
	k.ring.keys = k
	k.add_child(k.ring)
	k.ring.add_to_group("interactable")
	# Its aim box stands a little proud of the cabinet's shut door, whose own aim box
	# would otherwise be all a player could look at; `_reach` switches it off
	# whenever that door is shut.
	k.ring.aim = k.ring._shape(Vector3(0.14, 0.24, 0.16), Vector3(-0.05, -0.1, 0))
	_model(k.ring)
	k._find_cabinet.call_deferred()
	return k


## The ring, its three keys and their tags, hanging from the hook (the ring's
## origin), seen from the west.
static func _model(root: Node3D) -> void:
	var m := ArtMesh.new()
	var mid := Vector3(0, -RING_R, 0)
	for i in 10:  # the split ring, a circle facing the room
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		m.rod(mid + Vector3(0, cos(a), sin(a)) * RING_R, mid + Vector3(0, cos(b), sin(b)) * RING_R, 0.0022, Color(0.7, 0.7, 0.72), 5)
	for i in TAGS.size():
		var z := (i - 1) * 0.02
		var top := mid + Vector3(-0.004 - i * 0.003, -RING_R, z * 0.3)
		# A key: its bow on the ring, its blade down.
		m.box(top + Vector3(0, -0.01, z * 0.7), Vector3(0.003, 0.018, 0.016), BRASS)
		m.box(top + Vector3(0, -0.036, z * 0.7), Vector3(0.003, 0.034, 0.007), BRASS)
		# Its tag below, on a loop of cord: three in a column, so each can be read.
		var tag := Vector3(-0.012, -0.108 - i * 0.03, 0)
		m.rod(top + Vector3(-0.004, 0, 0), tag + Vector3(0, TAG.y / 2.0, (i - 1) * 0.03), 0.0012, Color(0.85, 0.85, 0.8), 4)
		m.box(tag, TAG, [Color(0.9, 0.88, 0.78), Color(0.82, 0.86, 0.9), Color(0.9, 0.84, 0.72)][i])
		var words := Greybox.label(root, tag + Vector3(-TAG.x / 2.0 - 0.001, 0, 0), TAGS[i], 32, Color(0.12, 0.12, 0.14), -90)
		words.pixel_size = 0.0003
		words.name = "KeyTag_%d" % i
	m.commit(root, "KeyRingModel", false, 0.45, 0.6)


## Once the floor is dressed: the cabinet's door is the Openable at the cabinet,
## in this level (another floor G may stand in the same place: the way back's,
## under the first night's). The ring is inside it, so it can only be reached
## while that door is open.
func _find_cabinet() -> void:
	if not is_inside_tree():
		return
	var at := to_global(GroundFloor.KEY_CABINET)
	var level := KitPiece.level_of(self)
	for o in get_tree().get_nodes_in_group("openable"):
		if o is Openable and (level == null or level.is_ancestor_of(o)) and (o as Node3D).global_position.distance_to(at) < 0.4:
			cabinet = o
			cabinet.toggled.connect(func(_open, _peer): _reach())
			break
	_reach()


## The ring can be looked at and taken only while it hangs there and its cabinet
## stands open.
func _reach() -> void:
	var open := cabinet == null or cabinet.is_open
	ring.enabled = open and not taken
	ring.aim.disabled = not ring.enabled


## Every machine: player `peer` took the ring, so the three doors are unlocked.
## `quiet` for a floor that starts that way.
func _take(peer: int, quiet := false) -> void:
	if taken:
		return
	taken = true
	ring.visible = false
	_reach()
	for id in doors:
		(doors[id] as Door).locked = false
	if not quiet:
		ring._give(peer, ITEM)
		ring._sound_for(peer, "keys")


## Every machine: a door moved. The first time one of the three opens, a key
## turns in it first.
func _on_door_moved(phase: StringName, id: String) -> void:
	if phase != &"unlatch" or not taken or _turned.has(id):
		return
	_turned[id] = true
	var door: Door = doors[id]
	if door.get_parent() is Node3D and door.is_inside_tree():
		Sfx.play(door.get_parent(), "keys", door.position)


## What the way back needs to know (GroundCarry): was the ring taken, and which
## of its doors stand open.
func carried() -> Dictionary:
	var open := []
	for id in DOORS:
		if doors.has(id) and (doors[id] as Door).is_open:
			open.append(id)
	return {"taken": taken, "open": open}


## Starts as `was` (carried()) says, with no sound and nothing moving.
func start_as(was: Dictionary) -> void:
	if not was.get("taken", false):
		return
	_take(0, true)
	for id in was.get("open", []):
		if doors.has(id):
			_turned[id] = true
			(doors[id] as Door).set_open.call_deferred(true, true)


## The ring itself: gear lying about, except that it is worn, not held.
class Ring:
	extends KitPiece

	var keys: GroundKeys
	var aim: CollisionShape3D

	func prompt_for(_hand: Dictionary) -> String:
		return KitWords.say("pick_up", [KitWords.item("stair_key")])

	func decide(peer: int, _hand: Dictionary) -> void:
		play("_picked", [peer])

	## Every machine.
	func _picked(peer: int) -> void:
		keys._take(peer)
