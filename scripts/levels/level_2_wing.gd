class_name Level2Wing
extends RefCounted
## The lab wing's rooms furnished (rooms PR 7), west of the lab corridor: Secure Lab A
## (dark: its fuse is X3's), lab support (the walk-in cold room in its north-west corner
## is X4's, so that corner stays clear), the research office, Secure Lab C (the
## incubators stand ready for X7) and the lab stores (the flammables cabinet is a
## hide). Every solid is a Greybox block here; DressLevel2._wing draws over them.
##
## The rooms are 8 m wide (x -40..-32); their doors are on the east wall. A room's
## inner faces are 0.1 m in from its Rect2 (shared walls are two halves), and every
## block stands 1 cm off them.

## A lab bench: [the floor under its middle, its facing (ArtProps: 0 faces -Z), its
## length]. Against the west wall a bench faces east (-90), its shelf to the wall; an
## island is two benches back to back, their shelves down its middle.
const BENCHES := [
	[Vector3(-39.49, 0, -33.0), -90.0, 6.0], [Vector3(-36.005, 0, -33.0), 90.0, 3.0], [Vector3(-35.195, 0, -33.0), -90.0, 3.0],  # Lab A
	[Vector3(-39.49, 0, 3.0), -90.0, 6.0], [Vector3(-36.005, 0, 3.0), 90.0, 3.0], [Vector3(-35.195, 0, 3.0), -90.0, 3.0],  # Lab C
	[Vector3(-38.0, 0, -14.51), 0.0, 2.4],  # lab support's glass wash, on its south wall
]
## Each kind of equipment's block before it's turned (facing 0).
const KIT_SIZE := {
	"fume_hood": Vector3(1.5, 2.4, 0.9), "biosafety_cabinet": Vector3(1.3, 2.1, 0.8),
	"upright_freezer": Vector3(0.85, 1.98, 0.9), "autoclave": Vector3(0.9, 1.6, 0.95),
	"incubator": Vector3(0.8, 1.8, 0.75),
}
## The wing's equipment: [the floor under its middle, its facing, its kind]. North-wall
## kit faces south (180), south-wall kit north (0), west-wall kit east (-90).
const EQUIPMENT := [
	# Lab A: the fume hood and a biosafety cabinet on the north wall; a freezer and the
	# autoclave on the south wall.
	[Vector3(-37.2, 0, -39.44), 180.0, "fume_hood"], [Vector3(-34.4, 0, -39.49), 180.0, "biosafety_cabinet"],
	[Vector3(-39.0, 0, -26.56), 0.0, "upright_freezer"], [Vector3(-37.9, 0, -26.585), 0.0, "autoclave"],
	# Lab support: the sample freezers along the west wall (south of the cold room's
	# corner), two autoclaves by the glass wash.
	[Vector3(-39.44, 0, -21.4), -90.0, "upright_freezer"], [Vector3(-39.44, 0, -20.5), -90.0, "upright_freezer"],
	[Vector3(-39.44, 0, -19.6), -90.0, "upright_freezer"], [Vector3(-39.44, 0, -18.7), -90.0, "upright_freezer"],
	[Vector3(-35.6, 0, -14.585), 0.0, "autoclave"], [Vector3(-34.6, 0, -14.585), 0.0, "autoclave"],
	# Lab C: two biosafety cabinets on the north wall; two incubators and a freezer on
	# the south wall.
	[Vector3(-37.6, 0, -3.49), 180.0, "biosafety_cabinet"], [Vector3(-35.2, 0, -3.49), 180.0, "biosafety_cabinet"],
	[Vector3(-39.0, 0, 9.515), 0.0, "incubator"], [Vector3(-38.0, 0, 9.515), 0.0, "incubator"],
	[Vector3(-36.7, 0, 9.44), 0.0, "upright_freezer"],
]
## Two stools at each island, on its working side.
const STOOLS := [Vector3(-36.75, 0, -33.6), Vector3(-36.75, 0, -32.4), Vector3(-36.75, 0, 2.4), Vector3(-36.75, 0, 3.6)]
## Lab support's glassware rack on its north wall, east of the cold room's corner.
const GLASS_RACK := Vector3(-34.2, 0.95, -25.665)
const GLASS_RACK_SIZE := Vector3(1.8, 1.9, 0.45)
## The research office: six desks in two rows facing west, each with its chair; two
## bookcases on the east wall either side of the door; the printer table on the north wall.
const STUDY_DESKS := [
	Vector3(-39.54, 0, -12.6), Vector3(-39.54, 0, -9.0), Vector3(-39.54, 0, -5.4),
	Vector3(-36.2, 0, -12.6), Vector3(-36.2, 0, -9.0), Vector3(-36.2, 0, -5.4),
]
const STUDY_DESK_SIZE := Vector3(0.7, 0.76, 1.4)
## A chair 0.8 m east of each desk, facing it.
const STUDY_CHAIRS := [
	[Vector3(-38.74, 0, -12.6), 90.0], [Vector3(-38.74, 0, -9.0), 90.0], [Vector3(-38.74, 0, -5.4), 90.0],
	[Vector3(-35.4, 0, -12.6), 90.0], [Vector3(-35.4, 0, -9.0), 90.0], [Vector3(-35.4, 0, -5.4), 90.0],
]
const BOOKCASES := [Vector3(-32.285, 1.0, -12.8), Vector3(-32.285, 1.0, -5.2)]
const BOOKCASE_SIZE := Vector3(0.35, 2.0, 1.8)
const STUDY_PRINTER := Vector3(-34.0, 0.375, -13.54)
const STUDY_PRINTER_SIZE := Vector3(1.4, 0.75, 0.7)
## The lab stores: steel shelving down the west wall, the gas bottles chained to the
## south wall, the flammables cabinet (SecurityFloor's "stores_cabinet") on the north.
const STORE_SHELVES := [Vector3(-39.64, 1.0, 11.05), Vector3(-39.64, 1.0, 13.0), Vector3(-39.64, 1.0, 14.95)]
const STORE_SHELF_SIZE := Vector3(0.5, 2.0, 1.8)
const GAS_BOTTLES := Vector3(-36.0, 0.75, 17.74)
const GAS_BOTTLES_SIZE := Vector3(1.4, 1.5, 0.3)
const FLAMMABLES := Color(0.85, 0.68, 0.12)


static func build(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var grey := Color(0.4, 0.4, 0.42)
	for b in BENCHES:
		var turn := Basis(Vector3.UP, deg_to_rad(b[1]))
		Greybox.box(geo, b[0] + Vector3(0, 0.45, 0), (turn * Vector3(b[2], 0.9, 0.8)).abs(), grey, "WingBench")
		Greybox.box(geo, b[0] + turn * Vector3(0, 1.4, 0.245), (turn * Vector3(b[2], 0.9, 0.26)).abs(), grey, "WingBenchShelf")
	for e in EQUIPMENT:
		var size: Vector3 = (Basis(Vector3.UP, deg_to_rad(e[1])) * (KIT_SIZE[e[2]] as Vector3)).abs()
		Greybox.box(geo, e[0] + Vector3(0, size.y / 2.0, 0), size, grey, "WingKit")
	for at in STOOLS:
		Greybox.box(geo, at + Vector3(0, 0.36, 0), Vector3(0.4, 0.72, 0.4), Color(0.25, 0.25, 0.27), "WingStool")
	Greybox.box(geo, GLASS_RACK, GLASS_RACK_SIZE, Color(0.6, 0.61, 0.62), "GlassRack")
	# The research office's desks: a top on four legs, open underneath.
	var wood := Color(0.36, 0.3, 0.25)
	var ds := STUDY_DESK_SIZE
	for d in STUDY_DESKS:
		Greybox.box(geo, d + Vector3(0, ds.y - 0.02, 0), Vector3(ds.x, 0.04, ds.z), wood, "StudyDesk")
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				Greybox.box(geo, d + Vector3(sx * (ds.x / 2.0 - 0.04), (ds.y - 0.04) / 2.0, sz * (ds.z / 2.0 - 0.04)), Vector3(0.04, ds.y - 0.04, 0.04), Color(0.3, 0.3, 0.31), "StudyDeskLeg")
	for c in STUDY_CHAIRS:
		Greybox.box(geo, c[0] + Vector3(0, Level2Floor.CHAIR_BLOCK.y / 2.0, 0), Level2Floor.CHAIR_BLOCK, Color(0.16, 0.17, 0.2), "OfficeSeat")
	for at in BOOKCASES:
		Greybox.box(geo, at, BOOKCASE_SIZE, wood, "Bookcase")
	Greybox.box(geo, STUDY_PRINTER, STUDY_PRINTER_SIZE, wood, "StudyTable")
	# The lab stores.
	for at in STORE_SHELVES:
		Greybox.box(geo, at, STORE_SHELF_SIZE, Color(0.5, 0.52, 0.54), "StoreShelf")
	Greybox.box(geo, GAS_BOTTLES, GAS_BOTTLES_SIZE, Color(0.25, 0.4, 0.3), "GasBottles")
	Level2Floor.cupboard(level, "stores_cabinet", FLAMMABLES, "FlammablesCabinet")
	_cold_room(level)
	# The staff who just stepped out.
	for k in ["lab_support", "research", "lab_c", "lab_stores"]:
		var r: Rect2 = SecurityFloor.STAFF_ROOMS[k][0]
		level.idle_spot(k, SecurityFloor.mid(r, 1.0), Vector3(r.size.x - 0.4, 2.0, r.size.y - 0.4))


# --- X4, the cold room ---------------------------------------------------------------
## Lab support's walk-in cold room in its north-west corner (layout plan X4): insulated
## panel walls on its east and south sides, a roof, a door on the east side that swings
## out into the room, wire shelving of samples down its west wall and a light of its own
## on lab support's circuit. Shut inside, the Watcher can't follow: its doorway is too
## narrow, like every side room's. Like a real walk-in it opens from inside too (call 3,
## default a). Its temperature log (room find F4, approved) hangs on the door.
const COLD_ROOM := Rect2(-39.9, -25.9, 3.3, 3.3)
const COLD_H := 2.6
const COLD_PANEL := 0.1
const COLD_DOOR := Vector3(-36.65, 1.05, -24.25)
const COLD_DOOR_SIZE := Vector3(0.1, 2.1, 1.0)
const COLD_WHITE := Color(0.85, 0.87, 0.88)
const COLD_SHELF := Vector3(-39.64, 0.9, -24.25)
const COLD_SHELF_SIZE := Vector3(0.5, 1.8, 2.5)
## F4, word for word as approved 2026-12-14 with Voice's edit ("C", not "°C"; plan/approvals/floor-22-room-finds-draft.md).
const COLD_LOG_TITLE := "COLD ROOM 22-1  -  TEMPERATURE LOG"
const COLD_LOG_RANGE := "KEEP BETWEEN 2 AND 8 C"
const COLD_LOG_COLUMNS := ["DATE", "TIME", "CHART", "BY HAND", "INIT."]
const COLD_LOG_ROWS := [
	[["10/15", "08:00", "4.1", "4.0", "I.V."], 4],
	[["10/15", "12:00", "4.0", "9.5", "I.V."], 3],
	[["10/15", "16:00", "4.1", "11.0", "I.V."], 3],
	[["10/15", "20:00", "4.0", "12.5", "I.V."], 3],
]


## The log's lines for Document: the heading, the range, the table (the printed cells
## typed, the rest in her hand).
static func cold_log_lines() -> Array:
	var lines: Array = [COLD_LOG_TITLE, COLD_LOG_RANGE]
	var widths := [3.0, 3.0, 3.0, 3.0, 2.0]
	lines.append({"columns": COLD_LOG_COLUMNS, "widths": widths})
	for r in COLD_LOG_ROWS:
		lines.append({"row": r[0], "printed": r[1], "pen": 2, "widths": widths})
	return lines


static func _cold_room(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var r := COLD_ROOM
	var x0 := r.position.x + 0.01
	var x1 := r.end.x  # its east face
	var z0 := r.position.y + 0.01
	var z1 := r.end.y  # its south face
	var dz0 := COLD_DOOR.z - COLD_DOOR_SIZE.z / 2.0
	var dz1 := COLD_DOOR.z + COLD_DOOR_SIZE.z / 2.0
	var ex := x1 - COLD_PANEL / 2.0
	# The east side either side of the door, and over it; the south side up to it; the roof.
	Greybox.box(geo, Vector3(ex, COLD_H / 2.0, (z0 + dz0) / 2.0), Vector3(COLD_PANEL, COLD_H, dz0 - z0), COLD_WHITE, "ColdRoomPanel")
	Greybox.box(geo, Vector3(ex, COLD_H / 2.0, (dz1 + z1) / 2.0), Vector3(COLD_PANEL, COLD_H, z1 - dz1), COLD_WHITE, "ColdRoomPanel")
	var head := COLD_DOOR_SIZE.y + 0.05
	Greybox.box(geo, Vector3(ex, (head + COLD_H) / 2.0, COLD_DOOR.z), Vector3(COLD_PANEL, COLD_H - head, COLD_DOOR_SIZE.z), COLD_WHITE, "ColdRoomPanel")
	Greybox.box(geo, Vector3((x0 + x1 - COLD_PANEL) / 2.0, COLD_H / 2.0, z1 - COLD_PANEL / 2.0), Vector3(x1 - COLD_PANEL - x0, COLD_H, COLD_PANEL), COLD_WHITE, "ColdRoomPanel")
	Greybox.box(geo, Vector3((x0 + x1) / 2.0, COLD_H + 0.04, (z0 + z1) / 2.0), Vector3(x1 - x0, 0.08, z1 - z0), COLD_WHITE, "ColdRoomRoof")
	Greybox.box(geo, COLD_SHELF, COLD_SHELF_SIZE, Color(0.6, 0.62, 0.64), "ColdShelf")
	# The door, hinged on its north edge, swinging out into lab support.
	var door := Door.create(level, "COLD-ROOM", COLD_DOOR, COLD_DOOR_SIZE, COLD_WHITE.darkened(0.05)).make_hinged(Vector3(0, 0, -COLD_DOOR_SIZE.z / 2.0), 90.0)
	door.name = "Door_ColdRoom"
	var log := Document.place(door, Vector3(COLD_DOOR_SIZE.x / 2.0 + 0.004, 0.25, 0.15), -90.0, COLD_LOG_TITLE, cold_log_lines(), false, "paper", Vector2(0.3, 0.24))
	log.name = "Doc_ColdRoomLog"
	level.add_light("wing_lab_support", Vector3((x0 + x1) / 2.0, COLD_H - 0.15, (z0 + z1) / 2.0), 3.0, 0.45, Color(0.85, 0.92, 1.0))
