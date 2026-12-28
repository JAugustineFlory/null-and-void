class_name ArchiveVents
extends Node3D
## Floor 18's ventilation (environment-play E10, plan/floor-18/ventilation.md). Paper
## has to stay cool and dry, so the archive's air never stops: the plant room's air
## handler pushes supply air into one trunk under the north corridor, with a spur to
## the stacks, a branch under the east hall to the legal-hold cage, and a stub to the
## darkroom. All of it is big enough to crawl: 1.0 m square inside, under the rooms'
## 0.2 m floor slab. The three vaults get their air through fire dampers far too small
## for anyone, so a crawl never skips the night's puzzle. Nothing says so anywhere:
## the only telltale is the ribbon on each floor vent, which flutters while the fan runs.
##
## `build` makes the ducts (static, under the level's geo). `cut_floor` lays a room's
## floor in pieces round the openings in it. `fit` adds what moves and what's pressed:
## the grilles, the supply fan and its fuse in the plant room's panel, the padlocked
## gate, and the tools (the crowbar in processing, the screwdriver in the janitor's
## closet).

const F := preload("res://scripts/world/archive_floor.gd")

## The duct floor. Its top (0.08 m) lies under the rooms' 0.2 m slab.
const Y := -1.28
const INNER := Vector2(1.0, 1.0)
## The trunk's line under the north corridor (against its north side, so the grille
## in the corridor is off the walking line), and the branches' x.
const TRUNK_Z := -51.3
const PLANT_X := 24.5
const SPUR_X := -3.0
const EAST_X := 18.0
const CONSERVATION_X := -22.5
const CAGE_Z := -21.0
## The crawlable runs, [from, to] on the plan (x, z). A run that ends under an
## opening carries on half a duct past it, so the whole opening is over it.
const RUNS := [
	[Vector2(PLANT_X, -46.1), Vector2(PLANT_X, -60.5)],  # from under the air handler's hatch, north under the darkroom
	[Vector2(PLANT_X, TRUNK_Z), Vector2(CONSERVATION_X, TRUNK_Z)],  # west, under the north corridor, through the fan
	[Vector2(CONSERVATION_X, TRUNK_Z), Vector2(CONSERVATION_X, -41.0)],  # and south, into conservation's floor
	[Vector2(SPUR_X, TRUNK_Z), Vector2(SPUR_X, -33.0)],  # the stacks spur, under a range to the cross aisle
	[Vector2(EAST_X, TRUNK_Z), Vector2(EAST_X, CAGE_Z)],  # the east branch, under the east hall, through the gate
	[Vector2(EAST_X, CAGE_Z), Vector2(28.0, CAGE_Z)],  # and east, under the legal hold into its cage
]
## The ways in and out: [id, where (x, z), what opens it from the room, where you stand
## once you've climbed out (x, z)]. "hand": the air handler's filter hatch, lifted out
## by hand from either side; "crowbar": a floor grille set tight in its frame, pried
## up from the room with the crowbar in hand, pushed up from underneath by hand
## (Augustine, 2026-12-11); "screwdriver": the darkroom's, screwed down, opened only
## from the room with the screwdriver in hand.
const OPENINGS := [
	["plant", Vector2(PLANT_X, -46.6), "hand", Vector2(23.3, -46.6)],  # G1, at the air handler's foot
	["north", Vector2(-5.0, TRUNK_Z), "crowbar", Vector2(-5.0, -50.0)],  # N1, in the north corridor, by processing's door
	["conservation", Vector2(CONSERVATION_X, -41.5), "crowbar", Vector2(-21.3, -41.5)],  # C1
	["stacks", Vector2(SPUR_X, -33.5), "crowbar", Vector2(SPUR_X, -32.3)],  # S, in an aisle off the cross aisle
	["cage", Vector2(27.5, CAGE_Z), "crowbar", Vector2(26.3, CAGE_Z)],  # L, inside the legal-hold cage
	["darkroom", Vector2(PLANT_X, -60.0), "screwdriver", Vector2(25.7, -60.0)],  # X
]
## The supply fan, in the trunk just west of the plant room's end. Running, it's a wall.
const FAN := Vector2(21.5, TRUNK_Z)
## The padlocked gate across the east branch.
const GATE := Vector2(EAST_X, -40.0)
## The plant room's fuse panel, on its north wall west of the air handler (its case is
## 0.1 m deep, so it stands that far off the wall's face), and its circuit.
const PANEL := Vector3(21.5, 1.45, -47.8)
const FAN_CIRCUIT := "AIR HANDLER"
## The second circuit is the box conveyor's (Y2, ArchiveConveyor): its fuse is out.
const CIRCUITS := [FAN_CIRCUIT, ArchiveConveyor.CIRCUIT]
## The tools: the crowbar on the new boxes in processing, the screwdriver on the
## janitor's steel shelf (the approved layout's), lying along the front of its second
## deck, in front of the boxes.
const CROWBAR_AT := Vector3(4.5, 1.2, -65.15)
const SCREWDRIVER_AT := Vector3(29.42, 0.735, -7.0)
## Words, all approved before: floor G's (plan/approvals/v0.10-vent-strings.md,
## plan/approvals/grilles-and-garage-pcs-words.md).
const LIFT := "Lift the floor grille"
const PUSH := "Push the grille up"
const PRY_GRILLE := "Pry the grille up with the crowbar"
const PRY_GATE := "Pry the gate open with the crowbar"
const PADLOCKED := "It's padlocked."
## What's found here stays here (as on floors G and 14): the crowbar, and the fan's
## fuse (it has no other slot on 18). Never the screwdriver: floor G's way out
## (Level 4) is built on the crew carrying floor 22's down through 18, and one is
## like another. A crew that lost 22's can take the janitor's along instead.
const GEAR := [VentGrille.CROWBAR, "fuse"]

## What `fit` made, by id.
var openings := {}
var fuse_box: FuseBox
var fan: StaticBody3D
var gate: ItemLock
var crowbar: GearPickup
var screwdriver: GearPickup
var _blades: Node3D
var _spin := 0.0


static func at(spot: Vector2, y: float = Y) -> Vector3:
	return Vector3(spot.x, y, spot.y)


## The middles of the openings in `room`'s floor (each INNER.x square).
static func holes_in(room: Rect2) -> Array:
	return OPENINGS.map(func(o): return o[1]).filter(func(spot): return room.has_point(spot))


## The rooms with an opening in their floor.
static func rooms_with_holes() -> Array:
	var all := F.rooms()
	return all.keys().filter(func(k): return not holes_in(all[k]).is_empty()).map(func(k): return all[k])


## The ducts, under `geo`. Returns the crawl volumes.
static func build(geo: Node3D) -> Array[MovementVolume]:
	var runs := RUNS.map(func(r): return [at(r[0]), at(r[1])])
	var holes := OPENINGS.map(func(o): return at(o[1], Y + INNER.y))
	return Traversal.ducts(geo, runs, INNER, [], holes)


## Room `room`'s floor (Greybox.room's one slab, under `geo`) laid again in pieces
## round the openings in it, each piece knowing its room (ArtPerf). No openings, no
## change.
static func cut_floor(geo: Node3D, room: Rect2) -> void:
	var holes := holes_in(room)
	if holes.is_empty():
		return
	var c := F.mid(room, -0.1)
	var old: StaticBody3D
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("Floor") and (b as Node3D).position.is_equal_approx(c):
			old = b
	if old == null:
		push_error("ArchiveVents: no floor slab at %s" % c)
		return
	var color := ((old.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
	geo.remove_child(old)
	old.free()
	for piece in GroundFloor.floor_pieces(room, holes, INNER.x):
		var slab := Greybox.box(geo, Vector3(piece.get_center().x, -0.1, piece.get_center().y), Vector3(piece.size.x, 0.2, piece.size.y), color, "Floor")
		slab.set_meta("room", room)


## What moves and what's pressed, under `level`.
static func fit(level: Node3D) -> ArchiveVents:
	var v := ArchiveVents.new()
	v.name = "ArchiveVents"
	level.add_child(v)
	for o in OPENINGS:
		var id: String = o[0]
		var out := at(o[3], 0.0)
		var center := at(o[1], 0.02)
		match o[2]:
			"crowbar":
				v.openings[id] = VentGrille.place(v, "f18_" + id, center, Vector3.UP, INNER, VentGrille.CROWBAR, PRY_GRILLE, PUSH, out)
			"screwdriver":
				v.openings[id] = VentGrille.place(v, "f18_" + id, center, Vector3.UP, INNER, VentGrille.SCREWDRIVER, VentGrille.UNSCREW, "", out)
			_:
				v.openings[id] = VentGrille.place(v, "f18_" + id, center, Vector3.UP, INNER, "", LIFT, PUSH, out)
	v._add_fan()
	v._add_gate()
	v.fuse_box = FuseBox.make(v, "plant18", PANEL, 0.0, CIRCUITS, [], [CIRCUITS.find(ArchiveConveyor.CIRCUIT)])
	v.fuse_box.circuit_changed.connect(v._on_circuit)
	for label in v.fuse_box.find_children("*", "Label3D", false, false):
		if label.text == ArchiveConveyor.CIRCUIT:
			label.text = ArchiveConveyor.LABEL  # C1
		label.text = label.text.replace(" ", "\n")  # two words: two lines, as on 14
		label.line_spacing = -6.0
	if ArchiveConveyor.LABEL == "":
		v.fuse_box.slot(ArchiveConveyor.CIRCUIT).enabled = false
	v.crowbar = GearPickup.make(v, VentGrille.CROWBAR, CROWBAR_AT, 20.0)
	v.screwdriver = GearPickup.make(v, VentGrille.SCREWDRIVER, SCREWDRIVER_AT, 90.0)  # along the shelf
	SfxFan.attach(v.fan, v.fuse_box, FAN_CIRCUIT)  # it hums while its circuit's live
	return v


## Whoever carries floor 18's gear off the floor leaves it behind (run it on every
## machine: each drops its own player's).
static func leave_gear(inventory: Inventory) -> void:
	if inventory == null:
		return
	for item in GEAR:
		while inventory.has(item):
			inventory.remove(item)


## Is the supply fan turning?
func fan_runs() -> bool:
	return fuse_box == null or fuse_box.is_live(FAN_CIRCUIT)


# The fan: a frame across the trunk, three blades on a hub. Running, it's a wall.
func _add_fan() -> void:
	fan = StaticBody3D.new()
	fan.name = "SupplyFan18"
	fan.position = at(FAN, Y + INNER.y / 2.0)
	fan.rotation_degrees.y = 90.0  # across a run along x
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(INNER.x, INNER.y, 0.3)
	shape.shape = box
	fan.add_child(shape)
	add_child(fan)
	var steel := Color(0.3, 0.32, 0.34)
	for sx in [-1.0, 1.0]:
		KitPiece._box(fan, Vector3(sx * (INNER.x / 2.0 - 0.02), 0, 0), Vector3(0.04, INNER.y, 0.3), steel)
		KitPiece._box(fan, Vector3(0, sx * (INNER.y / 2.0 - 0.02), 0), Vector3(INNER.x - 0.08, 0.04, 0.3), steel)
	KitPiece._box(fan, Vector3(0, 0, 0.1), Vector3(INNER.x - 0.08, 0.03, 0.03), steel)  # the motor's strut
	_blades = Node3D.new()
	_blades.name = "Blades"
	fan.add_child(_blades)
	KitPiece._box(_blades, Vector3.ZERO, Vector3(0.14, 0.14, 0.16), steel.darkened(0.3))  # the hub
	for i in 3:
		var arm := Node3D.new()
		arm.rotation.z = TAU * i / 3.0
		_blades.add_child(arm)
		KitPiece._box(arm, Vector3(0, 0.26, 0), Vector3(0.2, 0.4, 0.012), Color(0.62, 0.64, 0.66)).rotation.y = 0.5
	_spin = 1.0


# The gate across the east branch (a run along z): iron bars, a padlock, pried open
# with the crowbar (floor G's).
func _add_gate() -> void:
	gate = ItemLock.make(self, "f18_gate", at(GATE, Y + INNER.y / 2.0), Vector3(INNER.x, INNER.y, 0.08), VentGrille.CROWBAR, PRY_GATE, PADLOCKED)
	gate.sound = "clatter"
	var swing := Node3D.new()
	swing.name = "Bars"
	swing.position = Vector3(-INNER.x / 2.0, 0, 0)
	gate.add_child(swing)
	var iron := Color(0.2, 0.2, 0.22)
	for i in 6:
		KitPiece._box(swing, Vector3(0.08 + i * 0.168, 0, 0), Vector3(0.03, INNER.y - 0.02, 0.03), iron)
	for y in [-0.4, 0.4]:
		KitPiece._box(swing, Vector3(INNER.x / 2.0, y, 0), Vector3(INNER.x - 0.02, 0.04, 0.04), iron)
	var padlock := KitPiece._box(swing, Vector3(INNER.x - 0.1, 0, -0.05), Vector3(0.07, 0.09, 0.04), Color(0.7, 0.6, 0.25))
	gate.opened.connect(func(_peer):
		for c in gate.get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", true)
		padlock.visible = false
		swing.rotation.y = -PI / 2.0)


# Every machine: a fuse went in or came out.
func _on_circuit(circuit: String, live: bool, _peer: int) -> void:
	if circuit != FAN_CIRCUIT:
		return
	for c in fan.get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", not live)
	var level := KitPiece.level_of(self)
	for ribbon in (level.find_children("*", "VentRibbon", true, false) if level else []):
		ribbon.blowing = live


func _process(delta: float) -> void:
	if _blades == null:
		return
	_spin = move_toward(_spin, 1.0 if fan_runs() else 0.0, delta * 0.5)  # it winds down, and back up
	_blades.rotation.z = wrapf(_blades.rotation.z + _spin * 28.0 * delta, 0.0, TAU)
