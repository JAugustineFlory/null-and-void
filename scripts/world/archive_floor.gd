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

## Where the stairs from 22 come in: the dead lifts on its south wall.
const LOBBY := Rect2(-4, 4, 8, 4)
## The reading room: the records desk, the returns cart, the card catalogue.
const READING := Rect2(-8, -6, 16, 10)
## The stacks: a tall room (the shelf tops are 2 m under its ceiling).
const STACKS := Rect2(-8, -22, 16, 16)
const STACKS_H := 5.6
## The halls down each side of the stacks, with the side rooms off them.
const HALL_W := Rect2(-11, -22, 3, 20)
const HALL_E := Rect2(8, -22, 3, 20)
## Behind the stacks, joining the halls: the exceptions sheet hangs here.
const NORTH := Rect2(-11, -25, 22, 3)
## The Shredder's room.
const SHRED := Rect2(-11, -33, 11, 8)
const SHRED_H := 3.6
const FICHE := Rect2(2, -31, 9, 6)
## A closet with a door that shuts: somewhere to hide.
const SUPPLY := Rect2(11, -12, 3, 3)
## Every other room's height.
const ROOM_H := 3.2

## The side rooms off the halls (compact shelving on a crank), and which wall is
## their back wall: `back` points from the room into it. Mercer's room is beyond the
## night's (Level3Data's host) back wall.
const SIDE_ROOMS := {
	"VAULT C": {"center": Vector3(-13.5, 0, -19), "back": Vector3(-1, 0, 0), "door_id": "ARC-VAULT-C", "label": "VAULT C"},
	"MAP ROOM": {"center": Vector3(-13.5, 0, -11), "back": Vector3(-1, 0, 0), "door_id": "ARC-MAP", "label": "MAP ROOM"},
	"COLD STORE": {"center": Vector3(13.5, 0, -19), "back": Vector3(1, 0, 0), "door_id": "ARC-COLD", "label": "COLD STORE"},
}
const SIDE_ROOM_SIZE := Vector3(5, 3.2, 6)
const SAFE_ROOM_SIZE := Vector3(5, 3, 6)


## Every room you can walk into tonight, by name, for sweeps and tests (the side
## rooms and Mercer's room are side_room() and safe_room()).
static func rooms() -> Dictionary:
	return {"lobby": LOBBY, "reading": READING, "stacks": STACKS, "hall_w": HALL_W, "hall_e": HALL_E,
		"north": NORTH, "shred": SHRED, "fiche": FICHE, "supply": SUPPLY}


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
	"lobby": [["n", 0.0, 2.4, 2.4], ["w", 6.0, STAIR_DOOR.x, STAIR_DOOR.y], ["e", 6.0, STAIR_DOOR.x, STAIR_DOOR.y]],
	"reading": [["s", 0.0, 2.4, 2.4], ["n", -4.0, 2.0, 2.6], ["n", 4.0, 2.0, 2.6], ["w", -4.0, 1.0, 2.3], ["e", -4.0, 1.0, 2.3]],
	"stacks": [["s", -4.0, 2.0, 2.6], ["s", 4.0, 2.0, 2.6], ["n", -4.0, 2.0, 2.6], ["n", 4.0, 2.0, 2.6], ["w", -14.0, 1.0, 2.3], ["e", -14.0, 1.0, 2.3]],
	"hall_w": [["e", -4.0, 1.0, 2.3], ["e", -14.0, 1.0, 2.3], ["n", -9.5, 1.6, 2.4], ["w", -19.0, 1.0, 2.3], ["w", -11.0, 1.0, 2.3]],
	"hall_e": [["w", -4.0, 1.0, 2.3], ["w", -14.0, 1.0, 2.3], ["n", 9.5, 1.6, 2.4], ["e", -19.0, 1.0, 2.3], ["e", -10.5, 1.0, 2.3]],
	"north": [["s", -9.5, 1.6, 2.4], ["s", 9.5, 1.6, 2.4], ["s", -4.0, 2.0, 2.6], ["s", 4.0, 2.0, 2.6], ["n", -5.5, 2.4, 2.4], ["n", 6.5, 1.0, 2.3]],
	"shred": [["s", -5.5, 2.4, 2.4]],
	"fiche": [["s", 6.5, 1.0, 2.3]],
	"supply": [["w", -10.5, 1.0, 2.3]],
}
## A side room's door (in the wall opposite its back wall, at its middle) and, in
## the night's room, the opening onto Mercer's door (in the back wall).
const SIDE_DOOR := Vector3(0.08, 2.3, 1.0)  # thin along x: a door in a wall that runs along z
const MERCER_DOOR_AT := 1.0  # how far south of the side room's middle
const MERCER_DOOR := Vector2(1.0, 2.2)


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
	"facilities_memo": [Vector3(0, 1.5, 7.87), 0.0],  # by the lifts
	"locks_notice": [Vector3(0.5, 1.5, 7.87), 0.0],  # beside facilities' memo (M2)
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
	# The returns cart (its middle on the floor) and the note taped to it (M3).
	"returns_cart": [Vector3(7.1, 0, 1.3), 0.0],
	"cart_note": [Vector3(6.74, 0.92, 1.9), 90.0],
	# The card catalogue on the reading room's west wall, and what's pinned on it.
	"card_catalogue": [Vector3(-7.45, 0.7, 1.0), 0.0],
	"retention_memo": [Vector3(-7.02, 1.15, 2.3), -90.0],
	"drawer_labels": [Vector3(-7.02, 0.95, 0.9), -90.0],
	"exec_card": [Vector3(-7.02, 0.45, -0.3), -90.0],
	# Reading tables: a top on four legs, room to hide under (their middles on the floor).
	"reading_table_w": [Vector3(-4.5, 0, -3), 0.0],
	"reading_table_e": [Vector3(4.5, 0, -3), 0.0],
	# The stacks doors: September's tally beside a reader (M4), the lighting notice.
	"reader_tally": [Vector3(6.3, 1.45, -5.87), 180.0],
	"lighting_notice": [Vector3(-1.6, 1.5, -5.88), 180.0],
	"records_cart": [Vector3(1.5, 0.45, -12), 0.0],  # left in an aisle of the stacks
	# The north corridor: the exceptions sheet by the shredding room's door.
	"exceptions_sheet": [Vector3(-3.3, 1.5, -24.88), 180.0],
	"supply_shelf": [Vector3(13.6, 1.0, -10.5), 0.0],
}

## Where the stairs meet the lobby's walls: in from 22 (west), down to 10 (east).
const STAIR_IN_AT := Vector3(-4, 0, 6)
const STAIR_IN_YAW := 90.0
const STAIR_OUT_AT := Vector3(4, 0, 6)
const STAIR_OUT_YAW := -90.0
## The dead lifts on the lobby's south wall (their doors' middles, x).
const LIFTS_X := [-1.5, 1.5]

## The stacks: five shelf units (aisles A1-A5, the catalogue's own), their middles'
## x, and the units' middle z and length.
const STACK_UNITS_X := [-6.0, -3.0, 0.0, 3.0, 6.0]
const STACK_UNIT_Z := -15.0
const STACK_UNIT_LEN := 10.0

## The Shredder: its bed among the machines, and where it wanders once awake.
const SHREDDER_HOME := Vector3(-5.5, 0, -27)
const ROAM_POINTS := [Vector3(0, 0, -23.5), Vector3(-4.5, 0, -14), Vector3(4.5, 0, -14), Vector3(-9.5, 0, -8), Vector3(9.5, 0, -8), Vector3(0, 0, -1)]
## The shredding room's machines (block middles): two shredders, the conveyor
## feeding them, the bins, the paper bale.
const SHREDDERS := [Vector3(-9.0, 0.9, -31.5), Vector3(-6.5, 0.9, -31.5)]
const CONVEYOR := Vector3(-4.5, 0.4, -29.5)
const BINS := [Vector3(-2.0, 0.55, -32.0), Vector3(-0.9, 0.55, -32.0)]
const PAPER_BALE := Vector3(-9.5, 0.6, -27.0)
## The microfiche room: three reader desks along its north wall, the dead monitor's desk.
const FICHE_DESKS_X := [3.5, 5.5, 7.5]
const FICHE_DESK_Z := -30.3
const FICHE_READER_Z := -30.5
const MONITOR_DESK := Vector3(9.8, 0.4, -27.5)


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
	[Vector3(5.4, 1.3, -5.88), 180.0, "STACKS", Vector3(0, 0, 1)],  # the stacks doors, reading room side
	[Vector3(-8.12, 1.3, -14.9), 90.0, "STACKS", Vector3(-1, 0, 0)],  # the stacks' hall doors
	[Vector3(8.12, 1.3, -14.9), -90.0, "STACKS", Vector3(1, 0, 0)],
	[Vector3(10.88, 1.3, -9.6), -90.0, "SUPPLY", Vector3(-1, 0, 0)],
	[Vector3(-4.3, 1.3, -24.88), 180.0, "SHRED ROOM", Vector3(0, 0, 1)],
	[Vector3(7.4, 1.3, -24.88), 180.0, "MICROFICHE", Vector3(0, 0, 1)],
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
	["L18-LOBBY", Vector3(0, 3.2, 6), 6.0, 0.9],
	["L18-DESK", Vector3(0, 3.2, 1.5), 7.0, 1.0],
	["L18-READ", Vector3(-5, 3.2, -3), 7.0, 0.9],
	["L18-READ", Vector3(5, 3.2, -3), 7.0, 0.9],
	["L18-STACKS", Vector3(0, 5.6, -9), 9.0, 0.9],
	["L18-STACKS", Vector3(0, 5.6, -14), 9.0, 0.9],
	["L18-STACKS", Vector3(0, 5.6, -19), 9.0, 0.9],
	["L18-HALL-W", Vector3(-9.5, 3.2, -6), 6.0, 0.8],
	["L18-HALL-E", Vector3(9.5, 3.2, -6), 6.0, 0.8],
	["L18-HALL-W", Vector3(-9.5, 3.2, -16), 6.0, 0.8],
	["L18-HALL-E", Vector3(9.5, 3.2, -16), 6.0, 0.8],
	["L18-NORTH", Vector3(-7, 3.2, -23.5), 6.0, 0.8],
	["L18-NORTH", Vector3(0, 3.2, -23.5), 6.0, 0.8],
	["L18-NORTH", Vector3(7, 3.2, -23.5), 6.0, 0.8],
	["L18-SHRED", Vector3(-8.5, 3.6, -29), 8.0, 1.1],
	["L18-SHRED", Vector3(-2.5, 3.6, -29), 8.0, 1.1],
]
## The microfiche room's flickering tube.
const FICHE_LIGHT := Vector3(6.5, 3.2, -28)
