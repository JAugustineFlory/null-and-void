class_name ServerVents
extends Node3D
## Floor 14's ventilation (environment-play E10, plan/floor-14/ventilation.md). The
## cooling plant's air handlers push supply air west through one trunk under the
## north corridor; it feeds Server Room A's raised floor (the F2 cable trench runs
## south under it) and Server Room C. The trunk and the trench are big enough to
## crawl: 1.0 m square inside, under the rooms' 0.2 m floor slab. Nothing says so
## anywhere: the only telltale is the ribbon on each floor vent, which flutters while
## the fan runs.
##
## `build` makes the ducts (static, under the level's geo). `cut_floor` lays a room's
## floor in pieces round the openings in it. `fit` adds what moves and what's
## pressed: the floor tiles and the filter hatch, the supply fan and its fuse in
## electrical's cabinet, and the tile lifter in the janitor's closet.

const F := preload("res://scripts/world/server_floor.gd")

## The duct floor. Its top (0.08 m) lies under the rooms' 0.2 m slab.
const Y := -1.28
const INNER := Vector2(1.0, 1.0)
## The trunk's line under the north corridor, and the branches' x.
const TRUNK_Z := -24.0
const PLANT_X := 41.0
const TRENCH_X := -9.0
const ROOM_C_X := -28.0
## The crawlable runs, [from, to] on the plan (x, z). A run that ends under an
## opening carries on half a duct past it, so the whole opening is over it.
const RUNS := [
	[Vector2(PLANT_X, -30.5), Vector2(PLANT_X, TRUNK_Z)],  # from under the cooling plant's filter hatch
	[Vector2(PLANT_X, TRUNK_Z), Vector2(ROOM_C_X, TRUNK_Z)],  # west, under the north corridor, through the fan
	[Vector2(ROOM_C_X, TRUNK_Z), Vector2(ROOM_C_X, -30.5)],  # and north, into Server Room C's floor
	[Vector2(TRENCH_X, TRUNK_Z), Vector2(TRENCH_X, 8.5)],  # the F2 cable trench, south under Server Room A
]
## The ways in and out: [id, where (x, z), how it opens, where you stand once you've
## climbed out (x, z)]. "lifter": a raised-floor tile, lifted from the room with the
## tile lifter in hand, or pushed up from underneath by hand; "hand": the filter
## hatch, lifted out by hand from either side.
const OPENINGS := [
	["room_a", Vector2(TRENCH_X, 8.0), "lifter", Vector2(-7.8, 8.0)],  # T1, in Server Room A's west aisle
	["room_c", Vector2(ROOM_C_X, -30.0), "lifter", Vector2(ROOM_C_X, -28.8)],  # T2, in Server Room C (shut until the reset)
	["plant", Vector2(PLANT_X, -30.0), "hand", Vector2(39.8, -30.0)],  # G1, at the south air handler's foot
]
## The supply fan, in the trunk just west of the cooling plant. Running, it's a wall.
const FAN := Vector2(30.0, TRUNK_Z)
## Electrical's fuse cabinet, on the room side of its south wall east of the door
## (its case is 0.1 m deep, so it stands that far off the wall's face), and its
## circuits. The first is the fan's; the second's fuse is blown tonight.
const PANEL := Vector3(8.4, 1.45, -26.2)
const FAN_CIRCUIT := "AIR HANDLER"
const LIGHTS_CIRCUIT := "ENGINEERING LIGHTS"
const CIRCUITS := [FAN_CIRCUIT, LIGHTS_CIRCUIT]
## The lights the lighting circuit feeds (Level 1's light group).
const LIGHT_GROUP := "engineering"
## The tile lifter, on top of the janitor's cart.
const LIFTER := Vector3(-15.6, 1.0, 22.34)
const TILE_LIFTER := "tile_lifter"
## Words. Floor G's, approved (plan/approvals/v0.10-vent-strings.md), and the tile's
## and the fuses', approved 2026-12-15 (plan/approvals/floor-14-vent-words-draft.md).
const LIFT := "Lift the floor grille"
const PUSH := "Push the grille up"
const LIFT_TILE := "Lift the tile with the tile lifter"
## Where the night's hiding spot is: under a cable tray in the trench (x, z), and its
## felt-pen lines, word for word as approved (plan/approvals/hiding-spot-scratches.md,
## row 14), broken to fit the tray.
const SCRATCH := Vector2(TRENCH_X, -15.0)
const SCRATCH_TEXT := "TUE 10/14 22:15.\nDoors locked us in.\nWaiting it out\ndown here."

## What `fit` made, by id.
var openings := {}
var fuse_box: FuseBox
var fan: StaticBody3D
var lifter: GearPickup
var _blades: Node3D
var _spin := 0.0


static func at(spot: Vector2, y: float = Y) -> Vector3:
	return Vector3(spot.x, y, spot.y)


## The middles of the openings in `room`'s floor (each INNER.x square).
static func holes_in(room: Rect2) -> Array:
	return OPENINGS.map(func(o): return o[1]).filter(func(spot): return room.has_point(spot))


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
	var color := ((old.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
	geo.remove_child(old)
	old.free()
	for piece in GroundFloor.floor_pieces(room, holes, INNER.x):
		var slab := Greybox.box(geo, Vector3(piece.get_center().x, -0.1, piece.get_center().y), Vector3(piece.size.x, 0.2, piece.size.y), color, "Floor")
		slab.set_meta("room", room)


## What moves and what's pressed, under `level`.
static func fit(level: Node3D) -> ServerVents:
	var v := ServerVents.new()
	v.name = "ServerVents"
	level.add_child(v)
	for o in OPENINGS:
		var id: String = o[0]
		var out := at(o[3], 0.0)
		var center := at(o[1], 0.02)
		match o[2]:
			"lifter":
				v.openings[id] = VentGrille.place(v, "f14_" + id, center, Vector3.UP, INNER, TILE_LIFTER, LIFT_TILE, PUSH, out)
			_:
				v.openings[id] = VentGrille.place(v, "f14_" + id, center, Vector3.UP, INNER, "", LIFT, PUSH, out)
	v._add_fan()
	v.fuse_box = FuseBox.make(v, "elec14", PANEL, 180.0, CIRCUITS, [1])
	v.fuse_box.circuit_changed.connect(v._on_circuit)
	# Two-word circuits are wider than a fuse: each label takes two lines (as on G),
	# and a long word goes smaller, to stay under its own fuse.
	for label in v.fuse_box.find_children("*", "Label3D", false, false):
		label.text = label.text.replace(" ", "\n")
		label.line_spacing = -6.0
		var longest: int = Array(label.text.split("\n")).map(func(w): return w.length()).max()
		label.font_size = mini(label.font_size, int(label.font_size * 7.0 / longest))
	v.lifter = GearPickup.make(v, TILE_LIFTER, LIFTER, 90.0)
	SfxFan.attach(v.fan, v.fuse_box, FAN_CIRCUIT)  # it hums while its circuit's live
	return v


## Is the supply fan turning?
func fan_runs() -> bool:
	return fuse_box == null or fuse_box.is_live(FAN_CIRCUIT)


## Once the level's lights are there: engineering's follow their fuse (blown tonight).
func follow_lights(level: Node) -> void:
	_follow(level, LIGHTS_CIRCUIT, fuse_box.is_live(LIGHTS_CIRCUIT))


# The fan: a frame across the trunk, three blades on a hub. Running, it's a wall.
func _add_fan() -> void:
	fan = StaticBody3D.new()
	fan.name = "SupplyFan14"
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


# Every machine: a fuse went in or came out.
func _on_circuit(circuit: String, live: bool, _peer: int) -> void:
	_follow(KitPiece.level_of(self), circuit, live)


# What hangs off `circuit` on `level` follows it: the fan and every ribbon, or
# engineering's lights.
func _follow(level: Node, circuit: String, live: bool) -> void:
	if circuit == FAN_CIRCUIT:
		for c in fan.get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", not live)
		for ribbon in (level.find_children("*", "VentRibbon", true, false) if level else []):
			ribbon.blowing = live
		return
	if circuit != LIGHTS_CIRCUIT or level == null:
		return
	for l: Light3D in level.lights.get(LIGHT_GROUP, []):
		if not l.has_meta("fused_energy"):
			l.set_meta("fused_energy", l.light_energy)
		l.light_energy = l.get_meta("fused_energy") if live else 0.0


func _process(delta: float) -> void:
	if _blades == null:
		return
	_spin = move_toward(_spin, 1.0 if fan_runs() else 0.0, delta * 0.5)  # it winds down, and back up
	_blades.rotation.z = wrapf(_blades.rotation.z + _spin * 28.0 * delta, 0.0, TAU)
