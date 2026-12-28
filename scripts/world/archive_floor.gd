class_name ArchiveFloor
extends RefCounted
## Floor 18, the Records Archive (Level 3): every room as one Rect2, every doorway,
## and every named place on the floor (papers, the records desk, the returns cart,
## the readers, the Shredder's bed, the stairs). Level 3, DressLevel3 and the tests
## place things from here, so a room that moves or grows takes what's in it along.
##
## Coordinates are Level 3's own: x east, z south (north is -Z). A room is
## Rect2(its west wall's x, its north wall's z, how wide east, how deep south).
## The rebuild (plan/floor-18/layout-plan.md) changes the numbers here.

# --- The rooms --------------------------------------------------------------------

## Where the stairs from 22 come in: lifts 1-4 on its south wall (car 4 is the one
## that comes down from 22, in the World).
const LOBBY := Rect2(-8, 4, 16, 12)
## The reading room: the records desk, the returns cart, the card catalogue.
const READING := Rect2(-16, -12, 32, 16)
## The stacks: a tall room (the shelf tops are 2 m under its ceiling).
const STACKS := Rect2(-16, -48, 32, 36)
const STACKS_H := 5.6
## The halls down each side of the stacks, with the side rooms off them.
const HALL_W := Rect2(-20, -48, 4, 64)
const HALL_E := Rect2(16, -48, 4, 64)
## Behind the stacks, joining the halls: the exceptions sheet hangs here.
const NORTH := Rect2(-30, -52, 60, 4)
## The Shredder's room.
const SHRED := Rect2(-30, -66, 22, 14)
const SHRED_H := 3.6
const FICHE := Rect2(8, -66, 14, 14)
## A closet with a door that shuts: somewhere to hide.
const SUPPLY := Rect2(20, -10, 4, 6)
## Every other room's height.
const ROOM_H := 3.2

## The side rooms off the halls (compact shelving on a crank), and which wall is
## their back wall: `back` points from the room into it. Mercer's room is beyond the
## night's (Level3Data's host) back wall.
const SIDE_ROOMS := {
	"VAULT C": {"center": Vector3(-25, 0, -33), "back": Vector3(-1, 0, 0), "door_id": "ARC-VAULT-C", "label": "VAULT C"},
	"MAP ROOM": {"center": Vector3(-25, 0, -19), "back": Vector3(-1, 0, 0), "door_id": "ARC-MAP", "label": "MAP ROOM"},
	"COLD STORE": {"center": Vector3(25, 0, -33), "back": Vector3(1, 0, 0), "door_id": "ARC-COLD", "label": "COLD STORE"},
}
const SIDE_ROOM_SIZE := Vector3(10, 3.2, 14)
## Mercer's room: the foot of a stair up to a sealed hatch (the hub floor above),
## twice a room's height.
const SAFE_ROOM_SIZE := Vector3(10, 6.4, 12)

## The staff rooms the rebuild adds: [floor plan, door id, sign (word for word as
## approved, plan/approvals/floor-18-door-signs.md)]. Bare behind locked doors
## until each one's PR furnishes it. None has a badge reader: access_log stays
## exactly as approved.
const STAFF_ROOMS := {
	"women": [Rect2(-30, 4, 10, 6), "ARC-WOMEN", "WOMEN"],
	"men": [Rect2(-30, 10, 10, 6), "ARC-MEN", "MEN"],
	"workroom": [Rect2(-30, -10, 10, 14), "ARC-WORKROOM", "WORKROOM"],
	"conservation": [Rect2(-30, -48, 10, 8), "ARC-CONSERVATION", "CONSERVATION"],
	"break_room": [Rect2(20, 4, 10, 12), "ARC-BREAK", "BREAK ROOM"],
	"archivist": [Rect2(20, -4, 10, 8), "ARC-ARCHIVIST", "ARCHIVIST"],
	"janitor": [Rect2(24, -10, 6, 6), "ARC-JANITOR", "JANITOR"],
	"legal_hold": [Rect2(20, -26, 10, 16), "ARC-LEGAL", "LEGAL HOLD"],
	"plant": [Rect2(20, -48, 10, 8), "ARC-PLANT", "PLANT ROOM"],
	"processing": [Rect2(-8, -66, 16, 14), "ARC-PROCESSING", "PROCESSING"],
	"darkroom": [Rect2(22, -66, 8, 14), "ARC-DARKROOM", "DARKROOM"],
}


## Every room on the floor by name, for sweeps and tests, the staff rooms (locked
## tonight) among them (the side rooms and Mercer's room are side_room() and
## safe_room()).
static func rooms() -> Dictionary:
	var out := {"lobby": LOBBY, "reading": READING, "stacks": STACKS, "hall_w": HALL_W, "hall_e": HALL_E,
		"north": NORTH, "shred": SHRED, "fiche": FICHE, "supply": SUPPLY}
	for k in STAFF_ROOMS:
		out[k] = STAFF_ROOMS[k][0]
	return out


## A room's height.
static func height(name: String) -> float:
	return {"stacks": STACKS_H, "shred": SHRED_H}.get(name, ROOM_H)


## A side room's floor plan.
static func side_room(room: String) -> Rect2:
	var c: Vector3 = SIDE_ROOMS[room].center
	return Rect2(c.x - SIDE_ROOM_SIZE.x / 2, c.z - SIDE_ROOM_SIZE.z / 2, SIDE_ROOM_SIZE.x, SIDE_ROOM_SIZE.z)


## Where Mercer's room is if `room` is the night's: beyond its back wall.
static func safe_center(room: String) -> Vector3:
	var spec: Dictionary = SIDE_ROOMS[room]
	return spec.center + spec.back * (SIDE_ROOM_SIZE.x / 2 + SAFE_ROOM_SIZE.x / 2)


static func safe_room(room: String) -> Rect2:
	var c := safe_center(room)
	return Rect2(c.x - SAFE_ROOM_SIZE.x / 2, c.z - SAFE_ROOM_SIZE.z / 2, SAFE_ROOM_SIZE.x, SAFE_ROOM_SIZE.z)


## A spot in Mercer's room if `room` is the night's: `u` metres from its middle
## toward its far wall (away from the door), `v` metres south, `y` up.
static func safe_at(room: String, u: float, v: float, y := 0.0) -> Vector3:
	return safe_center(room) + SIDE_ROOMS[room].back * u + Vector3(0, y, v)


## Mercer's stair, up the room's far wall: its middle's u and its width; it starts
## on the floor at v FOOT and climbs north to the landing at v TOP, LANDING_Y up,
## which runs on to the north wall. The sealed hatch is in the ceiling over it.
const MERCER_STAIR_U := 4.3
const MERCER_STAIR_W := 1.2
const MERCER_STAIR_FOOT := 4.6
const MERCER_STAIR_TOP := -3.4
const MERCER_LANDING_Y := 4.0
const MERCER_HATCH_V := -4.65
## His power room, built with the building (Augustine 2026-12-23 picked a separate
## room behind one door): the office's north wall is flush and panelled, its face
## at v PLANT_WALL (PLANT_THICK thick), from the door wall to a return at u
## PLANT_EAST that leaves the stair's alcove, landing and hatch in the office. The
## power room is behind it, from a partition at u PLANT_WEST to the return, through
## one doorway (its middle's u and width in PLANT_DOOR, PLANT_DOOR_H high) with a
## panelled walnut door standing open. West of the partition the wall holds the
## credenza's recess, u CREDENZA_RECESS, set back to v CREDENZA_RECESS_BACK,
## CREDENZA_RECESS_H high.
const MERCER_PLANT_WALL := -4.4
const MERCER_PLANT_THICK := 0.15
const MERCER_PLANT_EAST := 3.6
const MERCER_PLANT_WEST := -1.85
const MERCER_PLANT_DOOR := Vector2(0.9, 1.0)
const MERCER_PLANT_DOOR_H := 2.2
const MERCER_PLANT_CEILING := 2.7
const MERCER_CREDENZA_RECESS := Vector2(-4.1, -2.3)
const MERCER_CREDENZA_RECESS_BACK := -4.95
const MERCER_CREDENZA_RECESS_H := 2.0
## The plant: the standby set on its plinth (its middle as [u, v] and its size along
## u, up, along v), and the battery rack's three bays against the north wall, the
## first at MERCER_BATTERY, the next two MERCER_BATTERY_STEP along u. His desk, cot
## and the rest stand where they always did from the room's middle.
const MERCER_GENERATOR := Vector2(1.75, -5.2)
const MERCER_GENERATOR_SIZE := Vector3(1.3, 1.1, 1.15)
const MERCER_BATTERY := Vector2(-1.1, -5.6)
const MERCER_BATTERY_STEP := 0.8
const MERCER_BATTERY_SIZE := Vector3(0.78, 1.2, 0.5)
## The power room's walls as solid blocks: [name, middle as (u, y, v), size as
## (along u, up, along v)]. The dressing panels their office faces in walnut.
const MERCER_PLANT_WALLS := [
	["MercerPlantWall", Vector3(-4.5, 3.2, -4.475), Vector3(0.8, 6.4, 0.15)],  # door wall to the recess
	["MercerPlantWall", Vector3(-3.2, 1.0, -4.875), Vector3(1.8, 2.0, 0.15)],  # the recess's back
	["MercerPlantWall", Vector3(-4.15, 1.0, -4.675), Vector3(0.1, 2.0, 0.25)],  # its sides
	["MercerPlantWall", Vector3(-2.25, 1.0, -4.675), Vector3(0.1, 2.0, 0.25)],
	["MercerPlantWall", Vector3(-3.2, 2.05, -4.75), Vector3(1.8, 0.1, 0.4)],  # its top
	["MercerPlantWall", Vector3(-3.2, 4.2, -4.475), Vector3(1.8, 4.4, 0.15)],  # over it
	["MercerPlantWall", Vector3(-0.95, 3.2, -4.475), Vector3(2.7, 6.4, 0.15)],  # to the power room's door
	["MercerPlantWall", Vector3(0.9, 4.3, -4.475), Vector3(1.0, 4.2, 0.15)],  # over it
	["MercerPlantWall", Vector3(2.525, 3.2, -4.475), Vector3(2.25, 6.4, 0.15)],  # on to the return
	["MercerPlantWall", Vector3(-1.85, 3.2, -5.225), Vector3(0.1, 6.4, 1.35)],  # the power room's west wall
	["MercerPlantWall", Vector3(3.6, 3.2, -5.225), Vector3(0.1, 6.4, 1.35)],  # the return
]
## His supplies, on a shelf at the power room's east end: [name, middle as (u, y,
## v), size (u, up, v)].
const MERCER_PLANT_FIXTURES := [
	["MercerPlantShelf", Vector3(3.0, 1.0, -5.65), Vector3(0.7, 2.0, 0.45)],
]
## His office's solid furniture (concept B, the 1970s pass): [name, middle as (u, y, v)
## (safe_at), size as (along u, up, along v), the way its front faces ("-v" north,
## "+v" south, "+u" toward the far wall, "-u" toward the door)]. level_3 builds each as a block,
## the dressing draws it. All of it stays clear of the way from the door to the
## stair's foot, the respawn spot between the desk and the daybed, and the hook.
const MERCER_FURNITURE := [
	["MercerShelf", Vector3(-1.3, 1.4, 5.655), Vector3(6.6, 2.8, 0.41), "-v"],  # the south wall's bookcase
	["MercerCredenza", Vector3(-3.2, 0.36, -4.56), Vector3(1.7, 0.72, 0.45), "+v"],  # in its recess in the power room's wall
	["MercerLounge", Vector3(-4.0, 0.4, 3.9), Vector3(0.85, 0.8, 0.85), "+u"],
	["MercerLounge", Vector3(-1.8, 0.4, 3.9), Vector3(0.85, 0.8, 0.85), "-u"],
	["MercerTable", Vector3(-2.9, 0.2, 3.9), Vector3(1.0, 0.4, 0.6), "-v"],
	["MercerCart", Vector3(-0.3, 0.42, 4.95), Vector3(0.8, 0.84, 0.45), "-v"],
]


## The middle of a room's floor (at height `y`).
static func mid(r: Rect2, y := 0.0) -> Vector3:
	return Vector3(r.position.x + r.size.x / 2.0, y, r.position.y + r.size.y / 2.0)


## A room's box for Greybox.room: its middle on the floor and its size.
static func box_size(r: Rect2, h: float) -> Vector3:
	return Vector3(r.size.x, h, r.size.y)


## A room's box from the floor (y -0.5) up to `top`, shrunk by `inset` on every side
## (DressLevel3's material zones stop short of the walls a room shares).
static func zone(r: Rect2, top: float, inset := 0.1) -> AABB:
	return AABB(Vector3(r.position.x + inset, -0.5, r.position.y + inset), Vector3(r.size.x - 2 * inset, top + 0.5, r.size.y - 2 * inset))


# --- Doorways -----------------------------------------------------------------------
# Each room's openings, by wall, as [wall, where along it (x for n/s, z for e/w, in
# level space), width, height]. Greybox.room's gaps and ArtDress.skirting come from
# these (gaps()), so a doorway moves with its number here. A doorway two rooms share
# is listed in both.

## A stair door's gap (Stairwell.DOOR_W x DOOR_H; written out so the tests can load
## this file without the level's scripts).
const STAIR_DOOR := Vector2(1.2, 2.2)

const DOORWAYS := {
	"lobby": [["n", 0.0, 2.4, 2.4], ["w", 10.0, STAIR_DOOR.x, STAIR_DOOR.y], ["e", 10.0, STAIR_DOOR.x, STAIR_DOOR.y]],
	"reading": [["s", 0.0, 2.4, 2.4], ["n", -8.0, 2.0, 2.6], ["n", 8.0, 2.0, 2.6], ["w", -4.0, 1.0, 2.3], ["e", -4.0, 1.0, 2.3]],
	"stacks": [["s", -8.0, 2.0, 2.6], ["s", 8.0, 2.0, 2.6], ["n", -8.0, 2.0, 2.6], ["n", 8.0, 2.0, 2.6], ["w", -31.0, 1.0, 2.3], ["e", -31.0, 1.0, 2.3]],
	"hall_w": [["e", -4.0, 1.0, 2.3], ["e", -31.0, 1.0, 2.3], ["n", -18.0, 2.0, 2.4],
		["w", -33.0, 1.0, 2.3], ["w", -19.0, 1.0, 2.3],  # VAULT C, MAP ROOM
		["w", 7.0, 1.0, 2.3], ["w", 13.0, 1.0, 2.3], ["w", -3.0, 1.0, 2.3], ["w", -44.0, 1.0, 2.3]],  # WOMEN, MEN, WORKROOM, CONSERVATION
	"hall_e": [["w", -4.0, 1.0, 2.3], ["w", -31.0, 1.0, 2.3], ["n", 18.0, 2.0, 2.4],
		["e", -33.0, 1.0, 2.3], ["e", -7.0, 1.0, 2.3],  # COLD STORE, SUPPLY
		["e", 10.0, 1.0, 2.3], ["e", 0.0, 1.0, 2.3], ["e", -18.0, 1.4, 2.3], ["e", -44.0, 1.0, 2.3]],  # BREAK ROOM, ARCHIVIST, LEGAL HOLD, PLANT ROOM
	"north": [["s", -18.0, 2.0, 2.4], ["s", 18.0, 2.0, 2.4], ["s", -8.0, 2.0, 2.6], ["s", 8.0, 2.0, 2.6],
		["n", -19.0, 2.4, 2.4], ["n", 15.0, 1.0, 2.3],  # SHREDDING, MICROFICHE
		["n", 0.0, 1.8, 2.4], ["n", 26.0, 1.0, 2.3]],  # PROCESSING, DARKROOM
	"shred": [["s", -19.0, 2.4, 2.4]],
	"fiche": [["s", 15.0, 1.0, 2.3]],
	"supply": [["w", -7.0, 1.0, 2.3], ["e", -9.0, 1.0, 2.3]],  # the hall; the janitor's closet behind it
	"women": [["e", 7.0, 1.0, 2.3]],
	"men": [["e", 13.0, 1.0, 2.3]],
	"workroom": [["e", -3.0, 1.0, 2.3]],
	"conservation": [["e", -44.0, 1.0, 2.3]],
	"break_room": [["w", 10.0, 1.0, 2.3]],
	"archivist": [["w", 0.0, 1.0, 2.3]],
	"janitor": [["w", -9.0, 1.0, 2.3]],
	"legal_hold": [["w", -18.0, 1.4, 2.3]],
	"plant": [["w", -44.0, 1.0, 2.3]],
	"processing": [["s", 0.0, 1.8, 2.4]],
	"darkroom": [["s", 26.0, 1.0, 2.3]],
}
## A side room's door (in the wall opposite its back wall, at its middle) and, in
## the night's room, the opening onto Mercer's door (in the back wall).
const SIDE_DOOR := Vector3(0.08, 2.3, 1.0)  # thin along x: a door in a wall that runs along z
const MERCER_DOOR_AT := 1.0  # how far south of the side room's middle
const MERCER_DOOR := Vector2(1.0, 2.2)
## Y3: Mercer's crank for the host room's shelving, on his side of the door wall,
## south of the door: u (just off the wall's panelling), v, and its height.
const INNER_CRANK := Vector3(-4.83, 2.1, 1.32)


## A room's openings as Greybox.room gaps (each one's "at" from the room's middle).
static func gaps(name: String) -> Array:
	var r: Rect2 = rooms()[name]
	var c := mid(r)
	var out := []
	for d in DOORWAYS[name]:
		var along: float = d[1] - (c.x if d[0] == "n" or d[0] == "s" else c.z)
		out.append({"wall": d[0], "at": along, "width": d[2], "height": d[3]})
	return out


## The z of a room's north (-Z) and south (+Z) walls, and the x of its west and east.
static func north(r: Rect2) -> float:
	return r.position.y


static func south(r: Rect2) -> float:
	return r.position.y + r.size.y


static func west(r: Rect2) -> float:
	return r.position.x


static func east(r: Rect2) -> float:
	return r.position.x + r.size.x


# --- Named places -------------------------------------------------------------------
# name: [position, facing in degrees about +Y]. A paper's facing is Document.place's;
# a block's position is its middle (Greybox.box).

const PLACES := {
	# The lift lobby.
	"floor_sign": [Vector3(0, 2.75, 4.12), 0.0],
	"facilities_memo": [Vector3(0, 1.5, 15.87), 0.0],  # by the lifts
	"locks_notice": [Vector3(0.5, 1.5, 15.87), 0.0],  # beside facilities' memo (M2)
	# The records desk, facing the lobby door.
	"records_desk": [Vector3(0, 0.5, 1.6), 0.0],
	"desk_terminal": [Vector3(-0.8, 1.0, 1.6), 0.0],
	"clipboard": [Vector3(1.2, 1.0, 1.6), 0.0],  # on the slip spike
	"slip_spike": [Vector3(1.2, 1.1, 1.6), 0.0],
	"clerk_sticky": [Vector3(-0.52, 1.12, 1.62), 0.0],  # COUNT, on the terminal
	"w3_sticky": [Vector3(-1.08, 1.12, 1.62), 0.0],  # .schema, on the bezel
	"desk_partition": [Vector3(-0.8, 1.35, 1.17), 0.0],
	"policy_card": [Vector3(-1.5, 1.45, 1.2), 180.0],  # on the partition (P5)
	"clerk_chair": [Vector3(-0.6, 0, 2.55), 0.0],
	# The returns cart against the east wall (its middle on the floor) and the note taped to it (M3).
	"returns_cart": [Vector3(15.1, 0, 1.3), 0.0],
	"cart_note": [Vector3(14.74, 0.92, 1.9), 90.0],
	# The card catalogue on the reading room's west wall, and what's pinned on it.
	"card_catalogue": [Vector3(-15.45, 0.7, 1.0), 0.0],
	"retention_memo": [Vector3(-15.02, 1.15, 2.3), -90.0],
	"drawer_labels": [Vector3(-15.02, 0.95, 0.9), -90.0],
	"exec_card": [Vector3(-15.02, 0.45, -0.3), -90.0],
	# Reading tables: a top on four legs, room to hide under (their middles on the
	# floor). Two rows of four; the west one in the back row is the farthest from the desk.
	"reading_table_w": [Vector3(-10, 0, -8), 0.0],
	"reading_table_e": [Vector3(10, 0, -8), 0.0],
	# The stacks doors: September's tally beside a reader (M4), the lighting notice.
	"reader_tally": [Vector3(10.3, 1.45, -11.87), 180.0],
	"lighting_notice": [Vector3(-10.4, 1.5, -11.88), 180.0],
	"records_cart": [Vector3(3.0, 0.45, -22), 0.0],  # left in aisle A4
	# The north corridor: the exceptions sheet by the shredding room's door.
	"exceptions_sheet": [Vector3(-16.8, 1.5, -51.88), 180.0],
	"supply_shelf": [Vector3(23.6, 1.0, -6.0), 0.0],
}
## All eight reading tables (their middles on the floor); reading_table_w and _e are two of them.
const READING_TABLES := [
	Vector3(-10, 0, -8), Vector3(-4, 0, -8), Vector3(4, 0, -8), Vector3(10, 0, -8),
	Vector3(-10, 0, -3), Vector3(-4, 0, -3), Vector3(4, 0, -3), Vector3(10, 0, -3),
]

## Where the stairs meet the lobby's walls: in from 22 (west), down to 10 (east).
const STAIR_IN_AT := Vector3(-8, 0, 10)
const STAIR_IN_YAW := 90.0
const STAIR_OUT_AT := Vector3(8, 0, 10)
const STAIR_OUT_YAW := -90.0
## Lifts 1-3 on the lobby's south wall, dead (their doors' middles, x), and car 4:
## in the World a real car (the one that comes down from 22, E9), its doorway's
## middle on the wall and its facing (Elevator.create); on its own, a dead door too.
const LIFTS_X := [-6.0, -2.0, 2.0]
const LIFT_CAR4 := [Vector3(6, 0, 16), 0.0]


## The lifts that are dead doors: all four, unless car 4 is real (`world`).
static func dead_lifts(world: bool) -> Array:
	return LIFTS_X if world else LIFTS_X + [LIFT_CAR4[0].x]


## The stacks: five double-sided ranges (aisles A1-A5 run beside them, the
## catalogue's own), their middles' x, in two runs either side of a cross aisle.
## The south run (nearer the reading room) carries the catalogue's box labels.
const STACK_UNITS_X := [-12.0, -6.0, 0.0, 6.0, 12.0]
const STACK_UNIT_W := 1.2
const STACK_RUNS_Z := [-23.0, -39.0]
const STACK_UNIT_Z := -23.0
const STACK_UNIT_LEN := 14.0
## The cross aisle between the runs (its middle z), where the hall doors open.
const CROSS_AISLE_Z := -31.0

## The Shredder: its bed among the machines, and where it wanders once awake.
const SHREDDER_HOME := Vector3(-19, 0, -60)
const ROAM_POINTS := [
	Vector3(-18, 0, -50), Vector3(0, 0, -50), Vector3(18, 0, -50),  # the north corridor
	Vector3(-9, 0, -31), Vector3(9, 0, -31),  # the cross aisle
	Vector3(-18, 0, -20), Vector3(18, 0, -20), Vector3(-18, 0, 6), Vector3(18, 0, 6),  # the halls
	Vector3(0, 0, -6),  # the reading room
]
## The shredding room's machines (block middles): two shredders, the conveyor
## feeding them, the bins, the paper bale.
const SHREDDERS := [Vector3(-27.0, 0.9, -64.5), Vector3(-24.5, 0.9, -64.5)]
const CONVEYOR := Vector3(-20.5, 0.4, -62.5)
const BINS := [Vector3(-14.0, 0.55, -65.0), Vector3(-12.9, 0.55, -65.0)]
const PAPER_BALE := Vector3(-27.5, 0.6, -56.0)
## The microfiche room: reader desks along its north wall, the dead monitor's desk.
const FICHE_DESKS_X := [10.5, 13.0, 15.5, 18.0]
const FICHE_DESK_Z := -65.3
const FICHE_READER_Z := -65.5
const MONITOR_DESK := Vector3(20.8, 0.4, -59.0)
## The microfiche room's fiche cabinets along its west wall (middles' z).
const FICHE_CABINETS_Z := [-61.2, -59.0, -56.8]

## The staff rooms open tonight: all of them, furnished.
const OPEN_STAFF := ["women", "men", "workroom", "conservation", "processing", "darkroom", "break_room", "archivist", "janitor", "legal_hold", "plant"]
## Where the night shift stepped out (Augustine 12-14 22:05Z): Voice's idle lines play
## once someone walks in. Room id -> its floor area (x, z, width, depth).
const IDLE_SPOTS := {
	"records_desk": Rect2(-2.2, 1.3, 4.4, 2.5),
	"microfiche": Rect2(9, -65, 12, 12),
	"workroom": Rect2(-29.5, -9.5, 9, 13),
	"conservation": Rect2(-29.5, -47.5, 9, 7),
	"processing": Rect2(-7.5, -65.5, 15, 13),
	"darkroom": Rect2(22.5, -65.5, 7, 13),
	"archivist": Rect2(20.5, -3.5, 9, 7),
	"break_room": Rect2(20.5, 4.5, 9, 11),
}

## The open staff rooms' solid furniture: room -> [name, block middle, size]. level_3
## builds each as a block (navigation and the Shredder see it), the dressing hides
## and draws it. Chairs and small things are drawn only.
const STAFF_FURNITURE := {
	"women": [["StallPanel", Vector3(-29.14, 1.05, 5.45), Vector3(1.5, 1.8, 0.03)], ["StallPanel", Vector3(-29.14, 1.05, 6.75), Vector3(1.5, 1.8, 0.03)], ["StallPanel", Vector3(-29.14, 1.05, 8.05), Vector3(1.5, 1.8, 0.03)]],
	"men": [["StallPanel", Vector3(-29.14, 1.05, 11.45), Vector3(1.5, 1.8, 0.03)], ["StallPanel", Vector3(-29.14, 1.05, 12.75), Vector3(1.5, 1.8, 0.03)], ["StallPanel", Vector3(-29.14, 1.05, 14.05), Vector3(1.5, 1.8, 0.03)]],
	"workroom": [
		["WorkDesk", Vector3(-29.5, 0.38, -8.0), Vector3(0.75, 0.76, 1.5)], ["WorkDesk", Vector3(-29.5, 0.38, -5.6), Vector3(0.75, 0.76, 1.5)],
		["WorkTable", Vector3(-25.0, 0.38, -7.0), Vector3(0.76, 0.76, 1.8)], ["WorkTable", Vector3(-25.0, 0.38, -5.0), Vector3(0.76, 0.76, 1.8)],
		["WorkCabinet", Vector3(-28.6, 0.66, 3.57), Vector3(0.47, 1.32, 0.62)], ["WorkCabinet", Vector3(-28.1, 0.66, 3.57), Vector3(0.47, 1.32, 0.62)], ["WorkCabinet", Vector3(-27.6, 0.66, 3.57), Vector3(0.47, 1.32, 0.62)],
	],
	"conservation": [["ConservationBench", Vector3(-25.5, 0.45, -44.0), Vector3(2.6, 0.9, 1.1)], ["DryingRack", Vector3(-26.0, 0.95, -47.54), Vector3(2.4, 1.9, 0.6)]],
	"processing": [
		["SortingTable", Vector3(-3.5, 0.45, -60.0), Vector3(3.0, 0.9, 1.2)], ["SortingTable", Vector3(3.5, 0.45, -60.0), Vector3(3.0, 0.9, 1.2)],
		["NewBoxes", Vector3(4.5, 0.6, -65.15), Vector3(1.2, 1.2, 1.2)], ["ProcDesk", Vector3(-5.5, 0.38, -65.3), Vector3(1.5, 0.76, 0.75)],
		["FlatbedTrolley", Vector3(4.5, 0.25, -56.5), Vector3(1.2, 0.5, 0.7)],
	],
	"darkroom": [["WetBench", Vector3(22.46, 0.45, -60.5), Vector3(0.7, 0.9, 6.0)], ["EnlargerBench", Vector3(29.54, 0.45, -60.0), Vector3(0.7, 0.9, 4.0)]],
	"break_room": [
		["BreakCounter", Vector3(29.58, 0.45, 10.0), Vector3(0.6, 0.9, 3.0)], ["BreakFridge", Vector3(29.53, 0.9, 13.0), Vector3(0.7, 1.8, 0.7)],
		["BreakVending", Vector3(22.5, 0.9, 4.52), Vector3(1.0, 1.8, 0.8)], ["BreakTable", Vector3(24.5, 0.38, 10.5), Vector3(1.6, 0.76, 0.9)],
		["BreakSofa", Vector3(24.5, 0.4, 15.43), Vector3(2.6, 0.8, 0.9)],
	],
	"archivist": [
		["ArchDesk", Vector3(27.2, 0.38, 0.0), Vector3(0.75, 0.76, 1.6)], ["ArchShelf", Vector3(25.5, 1.05, -3.64), Vector3(3.0, 2.1, 0.4)],
		["ArchCabinet", Vector3(28.4, 0.66, 3.57), Vector3(0.47, 1.32, 0.62)], ["ArchCabinet", Vector3(28.9, 0.66, 3.57), Vector3(0.47, 1.32, 0.62)],
	],
	"janitor": [["JanShelf", Vector3(29.63, 1.0, -7.0), Vector3(0.5, 2.0, 2.0)], ["JanSink", Vector3(27.0, 0.3, -4.47), Vector3(0.8, 0.6, 0.7)]],
	"legal_hold": [
		["LegalCage", Vector3(25.0, 1.2, -22.45), Vector3(0.05, 2.4, 6.9)], ["LegalCage", Vector3(25.0, 1.2, -13.55), Vector3(0.05, 2.4, 6.9)],
		["LegalShelf", Vector3(29.6, 1.1, -23.0), Vector3(0.5, 2.2, 4.0)], ["LegalShelf", Vector3(29.6, 1.1, -18.0), Vector3(0.5, 2.2, 4.0)], ["LegalShelf", Vector3(29.6, 1.1, -13.0), Vector3(0.5, 2.2, 4.0)],
	],
	"plant": [["PlantAHU", Vector3(27.0, 1.1, -44.0), Vector3(3.0, 2.2, 2.4)], ["PlantPump", Vector3(22.5, 0.4, -41.0), Vector3(1.0, 0.8, 0.6)]],
}


## Y6: the workroom's spare terminal, at the end of a folding table by its chairs
## (its bottom, yaw: the screen faces the chairs), switched off for the night with no
## keyboard and no power cord; and where each of those might be, one picked by the
## run's seed. The keyboard: the processing desk, the break room's table or the
## archivist's desk. The cord: a sorting table in processing, the break room's
## counter, the archivist's desk under the lamp, or the floor of the legal-hold cage
## (ventilation call 1). [bottom, yaw].
const WORK_TERMINAL := [Vector3(-25.1, 0.76, -4.5), 90.0]
## Its screen's title bar (W1, plan/approvals/floor-18-workroom-title-draft.md).
const WORK_TERMINAL_NAME := "WORKROOM"
const WORK_KEYBOARDS := [[Vector3(-5.75, 0.76, -65.2), 0.0], [Vector3(24.0, 0.76, 10.4), 10.0], [Vector3(27.15, 0.76, -0.35), 90.0]]
const WORK_CORDS := [[Vector3(4.3, 0.9, -59.55), 20.0], [Vector3(29.55, 0.9, 10.0), 0.0], [Vector3(27.3, 0.76, 0.2), -15.0], [Vector3(28.7, 0.0, -20.5), 40.0]]
## What the workroom terminal needs that this floor hands out: it stays on 18.
const WORK_GEAR := ["keyboard", "power_cord"]


## Going down: the workroom terminal's keyboard and cord stay on 18 with it.
static func leave_work_gear(inventory: Inventory) -> void:
	if inventory == null:
		return
	for item in WORK_GEAR:
		while inventory.has(item):
			inventory.remove(item)


## The `i`th piece called `label` in a staff room's furniture: [middle, size].
static func staff_piece(room: String, label: String, i := 0) -> Array:
	var n := 0
	for f in STAFF_FURNITURE[room]:
		if f[0] == label:
			if n == i:
				return [f[1], f[2]]
			n += 1
	return [Vector3.ZERO, Vector3.ZERO]
## Hiding spots under the reading tables at the room's ends (x = +-10): the desk-style
## tuck, facing the room's middle.
const TABLE_HIDES := [Vector3(-10, 0, -8), Vector3(-10, 0, -3), Vector3(10, 0, -8), Vector3(10, 0, -3)]
## Scratch 18 (approved 12-14 19:49Z): under the reading table farthest from the desk,
## west row, on the underside of its top. 18b: inside the supply closet's door.
const SCRATCH_TABLE := Vector3(-10, 0, -8)
const SCRATCH_18 := "It can't see you. It can hear you. Breathe slow."
const SCRATCH_18B := "Three knocks = me."

## Floors you can hear (call 3, approved 12-14): carpet halves a step's noise in these
## rooms; steel (the shelf tops, the conveyor, Mercer's stair) doubles it.
const CARPET_ROOMS := ["reading", "fiche", "workroom", "archivist"]

## The kept rooms' furniture: [name, block middle, block size, the way its front faces
## (yaw, 0 = +z)]. level_3 builds each as a solid block, the dressing draws it by name.
## Backs stand 6 cm off the wall (clear of the panelling and skirting).
const FURNITURE := [
	# The reading room: reference shelving on three walls, a periodicals rack and a plan chest.
	["Bookcase", Vector3(-3.5, 1.05, -11.64), Vector3(5.0, 2.1, 0.4), 0.0],
	["Bookcase", Vector3(3.5, 1.05, -11.64), Vector3(5.0, 2.1, 0.4), 0.0],
	["Bookcase", Vector3(-15.64, 1.05, -9.8), Vector3(0.4, 2.1, 3.2), 90.0],
	["Bookcase", Vector3(15.64, 1.05, -10.1), Vector3(0.4, 2.1, 2.6), -90.0],
	["Bookcase", Vector3(15.64, 1.05, -6.1), Vector3(0.4, 2.1, 2.2), -90.0],
	["MagazineRack", Vector3(-10.0, 0.6, 3.59), Vector3(1.6, 1.2, 0.5), 180.0],
	["PlanChest", Vector3(10.0, 0.45, 3.34), Vector3(1.4, 0.9, 1.0), 180.0],
	# The shredding room: a baler, a shelf of sacks, a cage of boxes waiting their turn,
	# a pallet of them, the fitter's bench and the full sacks by the bins.
	["Baler", Vector3(-11.0, 1.1, -59.0), Vector3(1.8, 2.2, 1.6), -90.0],
	["ShredShelf", Vector3(-8.46, 1.0, -55.0), Vector3(0.6, 2.0, 3.0), -90.0],
	["RollCage", Vector3(-14.5, 0.85, -55.0), Vector3(0.8, 1.7, 0.7), 0.0],
	["BoxPallet", Vector3(-27.5, 0.5, -53.4), Vector3(1.2, 1.0, 1.0), 0.0],
	["Workbench", Vector3(-29.49, 0.45, -61.5), Vector3(0.7, 0.9, 1.8), 90.0],
	["ShredSacks", Vector3(-11.0, 0.45, -64.9), Vector3(1.6, 0.9, 1.4), 0.0],
	# The microfiche room: a rotary fiche rack and a table of fiche boxes by the reader-printer.
	["FicheCarousel", Vector3(12.5, 0.6, -58.5), Vector3(0.7, 1.2, 0.7), 0.0],
	["FicheTable", Vector3(16.0, 0.38, -58.5), Vector3(1.8, 0.76, 0.9), 0.0],
	# The map room: three plan chests of the building's drawings along the door wall,
	# south of the door and between the shelving's floor rails (Y8). One drawer, by the
	# run seed, holds the floor's own duct plan (DressLevel3._map_chest).
	["MapChest", Vector3(-20.66, 0.45, -17.25), Vector3(1.0, 0.9, 1.4), -90.0],
	["MapChest", Vector3(-20.66, 0.45, -15.75), Vector3(1.0, 0.9, 1.4), -90.0],
	["MapChest", Vector3(-20.66, 0.45, -14.25), Vector3(1.0, 0.9, 1.4), -90.0],
]


## Whether `name` is a named place.
static func has(name: String) -> bool:
	return PLACES.has(name)


## A named place's position, in Level 3's space.
static func at(name: String) -> Vector3:
	return PLACES[name][0]


## A named place's facing, in degrees about +Y.
static func yaw(name: String) -> float:
	return PLACES[name][1]


## A named place as a transform in Level 3's space: the position, turned by its facing.
static func anchor(name: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw(name))), at(name))


## Every named place's name, for tests.
static func names() -> Array:
	return PLACES.keys()


# --- Badge readers ------------------------------------------------------------------
# Every reader on the floor (the source of every access_log row): [position, facing,
# the room it logs, which way its screen looks (into the room it's read from)].
# A side room's reader is placed from its door (side_reader()).

const READERS := [
	[Vector3(9.4, 1.3, -11.88), 180.0, "STACKS", Vector3(0, 0, 1)],  # the stacks doors, reading room side
	[Vector3(-16.12, 1.3, -31.9), 90.0, "STACKS", Vector3(-1, 0, 0)],  # the stacks' hall doors
	[Vector3(16.12, 1.3, -31.9), -90.0, "STACKS", Vector3(1, 0, 0)],
	[Vector3(19.88, 1.3, -6.1), -90.0, "SUPPLY", Vector3(-1, 0, 0)],
	[Vector3(-17.8, 1.3, -51.88), 180.0, "SHRED ROOM", Vector3(0, 0, 1)],
	[Vector3(15.9, 1.3, -51.88), 180.0, "MICROFICHE", Vector3(0, 0, 1)],
]


## The x of a side room's door (in the wall opposite its back wall).
static func side_door_x(room: String) -> float:
	var spec: Dictionary = SIDE_ROOMS[room]
	return spec.center.x - spec.back.x * SIDE_ROOM_SIZE.x / 2


## A side room's reader, hall side of its door: [position, facing, room, out].
static func side_reader(room: String) -> Array:
	var spec: Dictionary = SIDE_ROOMS[room]
	var back: Vector3 = spec.back
	return [Vector3(side_door_x(room) - back.x * 0.12, 1.3, spec.center.z + 0.9), 90.0 if back.x < 0 else -90.0, room, -back]


# --- Lights -------------------------------------------------------------------------
# Each fitting, in the order the floor hangs them, and the lights-table row it
# follows: [id, position, range, energy]. The side rooms' and the microfiche room's
# hang in their own rooms (Level 3).
const LIGHTS := [
	["L18-LOBBY", Vector3(-4, 3.2, 10), 7.0, 0.9],
	["L18-LOBBY", Vector3(4, 3.2, 10), 7.0, 0.9],
	["L18-DESK", Vector3(0, 3.2, 1.5), 7.0, 1.0],
	["L18-READ", Vector3(-10, 3.2, -5.5), 7.0, 0.9],
	["L18-READ", Vector3(-4, 3.2, -5.5), 7.0, 0.9],
	["L18-READ", Vector3(4, 3.2, -5.5), 7.0, 0.9],
	["L18-READ", Vector3(10, 3.2, -5.5), 7.0, 0.9],
	["L18-STACKS", Vector3(-9, 5.6, -18), 9.0, 0.9],
	["L18-STACKS", Vector3(9, 5.6, -18), 9.0, 0.9],
	["L18-STACKS", Vector3(-9, 5.6, -31), 9.0, 0.9],
	["L18-STACKS", Vector3(9, 5.6, -31), 9.0, 0.9],
	["L18-STACKS", Vector3(-9, 5.6, -43), 9.0, 0.9],
	["L18-STACKS", Vector3(9, 5.6, -43), 9.0, 0.9],
	["L18-HALL-W", Vector3(-18, 3.2, 10), 7.0, 0.8],
	["L18-HALL-E", Vector3(18, 3.2, 10), 7.0, 0.8],
	["L18-HALL-W", Vector3(-18, 3.2, -4), 7.0, 0.8],
	["L18-HALL-E", Vector3(18, 3.2, -4), 7.0, 0.8],
	["L18-HALL-W", Vector3(-18, 3.2, -18), 7.0, 0.8],
	["L18-HALL-E", Vector3(18, 3.2, -18), 7.0, 0.8],
	["L18-HALL-W", Vector3(-18, 3.2, -32), 7.0, 0.8],
	["L18-HALL-E", Vector3(18, 3.2, -32), 7.0, 0.8],
	["L18-HALL-W", Vector3(-18, 3.2, -44), 7.0, 0.8],
	["L18-HALL-E", Vector3(18, 3.2, -44), 7.0, 0.8],
	["L18-NORTH", Vector3(-24, 3.2, -50), 7.0, 0.8],
	["L18-NORTH", Vector3(-12, 3.2, -50), 7.0, 0.8],
	["L18-NORTH", Vector3(0, 3.2, -50), 7.0, 0.8],
	["L18-NORTH", Vector3(12, 3.2, -50), 7.0, 0.8],
	["L18-NORTH", Vector3(24, 3.2, -50), 7.0, 0.8],
	["L18-SHRED", Vector3(-25, 3.6, -59), 8.0, 1.1],
	["L18-SHRED", Vector3(-14, 3.6, -59), 8.0, 1.1],
]
## The microfiche room's flickering tube.
const FICHE_LIGHT := Vector3(15, 3.2, -59)
