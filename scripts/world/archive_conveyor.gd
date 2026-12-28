class_name ArchiveConveyor
extends Node3D
## Floor 18's Y2 (plan/floor-18/y2-conveyor.md): the box conveyor. Boxes a reader
## asks for go from processing to the records desk on a powered roller bed inside a
## sheet-steel tunnel: up a riser in processing's south-east corner, east through
## the plenum over the north corridor, south along the stacks' ceiling over the
## aisle by the east ranges, through the plenum over the reading room, and down a
## chute beside the records desk. The tunnel is 1.0 m inside, so it's a crawl from
## processing to the desk (CrewBody.largest() fits): rungs up the riser, rungs back
## up the chute. Over the stacks' cross aisle its maintenance hatch stands open onto
## the east range's top, its panel off and lying on the range beside it.
##
## Its fuse is out of the plant room panel's second circuit (ArchiveVents); a spare
## lies on the plant room's shelf, or the air handler's fuse will do. Powered, the
## start switch on the motor housing by the riser runs the bed: anyone on it rides
## toward the desk (each machine's physics carries its own player: the bed's floor
## pieces move, the way a belt does), and the motor is loud, a lure the Shredder
## comes to. It trips its thermal cutout after RUN_MAX and won't start again for
## COOL_DOWN (Combat). Pulling the fuse stops it at once.
##
## Co-op: the host decides (the switch, the cutout) and every machine plays it out
## (_run). The circuit's own change is already every machine's.
##
## Words: the panel's label (C1) and the switch's two prompts (C2, C3), approved
## 12-24 (plan/floor-18/y2-conveyor.md). While one's blank, the slot and the switch
## offer nothing.

const F := preload("res://scripts/world/archive_floor.gd")

## The tunnel floor (its top, 1 cm over Y), over the 3.2 m rooms' ceiling slabs
## (3.2..3.4), and level with the stack ranges' tops (3.6) where its hatch opens.
const Y := 3.59
const INNER := Vector2(1.0, 1.0)
## Its line: the riser's x in processing, the stacks run's x (over the aisle west of
## the x = 12 ranges, clear of the stacks' doors at x = 8), the corridor plenum's z,
## and the reading room plenum's z, by the desk.
const RISER := Vector2(6.9, -53.0)
const RUN_X := 10.75
const CORRIDOR_Z := -50.0
const DESK_Z := 1.0
const CHUTE := Vector2(3.0, DESK_Z)
## The maintenance hatch: a stub off the stacks run, open onto the east range's top
## (the x = 12 range's west face is at 11.4), beside the cross aisle.
const HATCH_Z := -28.5
const HATCH_X := 11.37
## The hatch's panel, lying on the range top (3.6) past the hatch.
const HATCH_PANEL := [Vector3(12.0, 3.615, -26.6), Vector3(0.9, 0.03, 0.9)]
## The crawlable runs, [from, to] on the plan, and which way the bed carries each
## (toward the desk). A run that ends at a shaft carries on half a duct past it.
const RUNS := [
	[Vector2(RISER.x, RISER.y - 0.5), Vector2(RISER.x, CORRIDOR_Z), Vector3(0, 0, 1)],
	[Vector2(RISER.x, CORRIDOR_Z), Vector2(RUN_X, CORRIDOR_Z), Vector3(1, 0, 0)],
	[Vector2(RUN_X, CORRIDOR_Z), Vector2(RUN_X, DESK_Z), Vector3(0, 0, 1)],
	[Vector2(RUN_X, DESK_Z), Vector2(CHUTE.x - 0.5, DESK_Z), Vector3(-1, 0, 0)],
	[Vector2(RUN_X, HATCH_Z), Vector2(HATCH_X, HATCH_Z), Vector3.ZERO],
]
## The riser and the chute: each a shaft from the tunnel floor down DROP to its
## mouth, 2.2 m over the room's floor (under it you reach its rungs).
const DROP := 1.39
## Over each shaft the tunnel's roof rises into a hood, HOOD over the tunnel floor:
## where the lift's boxes turn, and where you come up off the rungs (the largest of
## the crew straightens up there before going down on hands and knees). It reaches
## HOOD_ON past the shaft over the tunnel, so the top of the rungs is a ledge you
## pull yourself onto, not a roof's top you'd reach for.
const HOOD := 2.1
const HOOD_ON := 0.5
## The two shafts: where, and which way the tunnel carries on from each.
const SHAFTS := [[RISER, Vector3(0, 0, 1)], [CHUTE, Vector3(1, 0, 0)]]
## Where the tunnel passes through the stacks' walls (5.6 m high; every other room
## it crosses is under it): Greybox gaps, sill to head.
const STACKS_GAPS := [
	{"wall": "n", "at": RUN_X, "width": 1.2, "height": Y + INNER.y + 0.12, "bottom": Y - 0.1},
	{"wall": "s", "at": RUN_X, "width": 1.2, "height": Y + INNER.y + 0.12, "bottom": Y - 0.1},
]
## The rooms whose ceiling slab the shafts come down through, and where.
const CEILING_HOLES := {"processing": [RISER], "reading": [CHUTE]}
const HOLE := 1.2
## The loading end: the roller bed by the riser (its middle, size), the motor housing
## under its riser end, the switch on the housing's west face.
const BED := [Vector3(6.9, 0.45, -55.6), Vector3(1.0, 0.9, 3.0)]
const SWITCH_AT := Vector3(6.38, 1.05, -54.6)
## The bed's speed, toward the desk.
const SPEED := 1.2
## Loud while it runs (Combat, 12-24): a pulse every NOISE_EVERY s at NOISE_LOUD
## (Shredder.hear: loudness x 16 m), from the motor.
const NOISE_LOUD := 1.8
const NOISE_EVERY := 2.0
## The thermal cutout (Combat, 12-24): it trips after RUN_MAX s, and won't start
## again until it's been off COOL_DOWN s.
const RUN_MAX := 30.0
const COOL_DOWN := 30.0
## Words (C1-C3): the panel's label, the switch's prompts.
const LABEL := "CONVEYOR"
const START := "Start the conveyor"
const STOP := "Stop the conveyor"
## The circuit's id in the panel (its label once approved).
const CIRCUIT := "CONVEYOR"
## The spares shelf under the plant room's panel (ArchiveVents.PANEL), and the spare
## fuse lying on it.
const SPARE_SHELF := [Vector3(21.5, 1.0, -47.77), Vector3(0.5, 0.03, 0.24)]
const SPARE_FUSE := Vector3(21.5, 1.015, -47.77)

var running := false
var tripped := false
var switch: Interactable
var floors: Array[StaticBody3D] = []
var _flow := {}  # floor piece -> its direction
var _ran := 0.0
var _off := INF  # seconds since it stopped
var _pulse := 0.0
var _motor: AudioStreamPlayer3D


## The tunnel, shafts and openings (static, under `geo`). Returns the crawl volumes.
static func build(geo: Node3D) -> Array[MovementVolume]:
	var runs := RUNS.map(func(r): return [Vector3(r[0].x, Y, r[0].y), Vector3(r[1].x, Y, r[1].y)])
	var holes := []
	for sh in SHAFTS:
		holes.append(Vector3(sh[0].x, Y, sh[0].y))
		holes.append(Vector3(sh[0].x, Y + INNER.y, sh[0].y))
		holes.append(Vector3(sh[0].x, Y + INNER.y, sh[0].y) + sh[1] * HOOD_ON)
	var vols := Traversal.ducts(geo, runs, INNER, [Vector3(HATCH_X, Y, HATCH_Z)], holes)
	for sh in SHAFTS:
		vols.append(Traversal.drop(geo, Vector3(sh[0].x, Y, sh[0].y), DROP, sh[1], INNER))
		_hood(geo, sh[0], sh[1])
	Greybox.box(geo, BED[0], BED[1], Color(0.32, 0.36, 0.42), "ConveyorBed")
	Greybox.box(geo, SPARE_SHELF[0], SPARE_SHELF[1], Color(0.45, 0.46, 0.47), "SpareShelf")
	Greybox.box(geo, HATCH_PANEL[0], HATCH_PANEL[1], Traversal.DUCT, "HatchPanel")
	return vols


## The hood over a shaft at `at`: four sides up from the tunnel's roof, and a lid,
## reaching HOOD_ON further over the tunnel carrying on (`on`); its side there
## stands on that tunnel's roof.
static func _hood(geo: Node3D, at: Vector2, on: Vector3) -> void:
	var t := 0.08
	var w := INNER.x
	var top := Y + HOOD
	var c := Vector3(at.x, 0, at.y) + on * (HOOD_ON / 2.0)
	var inside := Vector3(w, 0, w) + on.abs() * HOOD_ON  # x, z
	for dir: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var from := Y + INNER.y + (t if dir == on else 0.0)
		var along_x := absf(dir.z) > 0.5
		var size := Vector3(inside.x + 2 * t if along_x else t, top - from, t if along_x else inside.z)
		var reach := (inside.z if along_x else inside.x) / 2.0 + t / 2.0
		Greybox.box(geo, c + dir * reach + Vector3.UP * (from + top) / 2.0, size, Traversal.DUCT, "ShaftHood")
	Greybox.box(geo, c + Vector3.UP * (top + t / 2.0), Vector3(inside.x + 2 * t, t, inside.z + 2 * t), Traversal.DUCT, "ShaftHood")


## Room `name`'s ceiling slab laid again round the shafts through it.
static func cut_ceiling(geo: Node3D, name: String) -> void:
	var room: Rect2 = F.rooms()[name]
	var c := F.mid(room, F.ROOM_H + 0.1)
	var old: StaticBody3D
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("Ceiling") and (b as Node3D).position.is_equal_approx(c):
			old = b
	if old == null:
		push_error("ArchiveConveyor: no ceiling slab at %s" % c)
		return
	var color := ((old.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
	geo.remove_child(old)
	old.free()
	for piece in GroundFloor.floor_pieces(room, CEILING_HOLES[name], HOLE):
		Greybox.box(geo, Vector3(piece.get_center().x, c.y, piece.get_center().y), Vector3(piece.size.x, 0.2, piece.size.y), color, "Ceiling")


## What moves and what's pressed, under `level`: the bed's floor pieces (found in
## `geo`, built by build()), the switch, the spare fuse.
static func fit(level: Node3D, geo: Node3D) -> ArchiveConveyor:
	var cv := ArchiveConveyor.new()
	cv.name = "ArchiveConveyor"
	level.add_child(cv)
	for b in geo.get_children():
		if not (b is StaticBody3D and String(b.name).begins_with("VentFloor")) or absf(b.position.y - (Y - 0.03)) > 0.01:
			continue
		var at := Vector2(b.position.x, b.position.z)
		var size: Vector3 = ((b.get_child(0) as MeshInstance3D).mesh as BoxMesh).size
		for r in RUNS:
			if r[2] != Vector3.ZERO and (absf(r[2].x) > 0.5) == (size.x > size.z) and _on_run(at, r):
				cv.floors.append(b)
				cv._flow[b] = r[2]
				break
	cv.switch = Interactable.create(cv, SWITCH_AT, Vector3(0.06, 0.14, 0.14), START, Color(0.2, 0.2, 0.22))
	cv.switch.name = "ConveyorSwitch"
	cv.switch.kind = "switch"  # its click, on every machine, when pressed (SfxTouch)
	cv.switch.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)  # something to press, not to bump
	cv.switch.collision_mask = 0
	cv.switch.used.connect(func(_p): cv._switched())
	GearPickup.make(cv, "fuse", SPARE_FUSE, 15.0).name = "Gear_f18_conveyor_fuse"
	cv._prompt()
	return cv


static func _on_run(at: Vector2, r: Array) -> bool:
	var a: Vector2 = r[0]
	var b: Vector2 = r[1]
	if absf(a.x - b.x) < 0.01:
		return absf(at.x - a.x) < 0.05 and at.y >= minf(a.y, b.y) - 0.6 and at.y <= maxf(a.y, b.y) + 0.6
	return absf(at.y - a.y) < 0.05 and at.x >= minf(a.x, b.x) - 0.6 and at.x <= maxf(a.x, b.x) + 0.6


## The level: is its circuit live?
func powered() -> bool:
	var level := KitPiece.level_of(self)
	var vents = level.get("vents") if level else null
	return vents != null and vents.fuse_box != null and vents.fuse_box.is_live(CIRCUIT)


## Can it be started now (powered, cooled down)?
func can_start() -> bool:
	return powered() and not running and _off >= COOL_DOWN


## Host: the switch was pressed: start it, or stop it.
func _switched() -> void:
	var level := KitPiece.level_of(self)
	if running:
		level.sync.event("_conveyor_run", [false, false])
	elif can_start():
		level.sync.event("_conveyor_run", [true, false])


## Every machine: the bed starts or stops (`trip`: its cutout).
func run(on: bool, trip: bool) -> void:
	if on == running:
		return
	running = on
	tripped = trip
	_ran = 0.0
	_off = 0.0 if not on else _off
	_pulse = 0.0
	for b in floors:
		b.constant_linear_velocity = _flow[b] * SPEED if on else Vector3.ZERO
	if trip:
		Sfx.play(self, "switch", SWITCH_AT)  # the cutout clicks it off (a press clicks by itself)
	if on:
		_motor = Sfx.loop(self, "conveyor_motor", BED[0])  # the motor, under the bed's riser end
	elif is_instance_valid(_motor):
		_motor.queue_free()
		_motor = null
	_prompt()


## Every machine: its circuit went dead or live.
func on_circuit(live: bool) -> void:
	if not live and running:
		run(false, false)
	_prompt()


func _prompt() -> void:
	if switch == null:
		return
	switch.prompt = STOP if running else START
	switch.enabled = switch.prompt != "" and (running or powered())


func _physics_process(delta: float) -> void:
	if not running:
		_off += delta
		return
	_ran += delta
	var level := KitPiece.level_of(self)
	if level == null or not level.sync.is_host():
		return
	_pulse -= delta
	if _pulse <= 0.0:
		_pulse = NOISE_EVERY
		level.noise.emit(to_global(SWITCH_AT), NOISE_LOUD)
	if _ran >= RUN_MAX:
		level.sync.event("_conveyor_run", [false, true])
