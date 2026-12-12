class_name ServerFloor
extends RefCounted
## Floor 14, the server floor (Level 1): every room as one Rect2, and every named
## place on the floor (papers, desks, the controller bank, Rourke's walks, the
## lifts). Level 1, DressLevel1 and the tests place things from here, so a room
## that moves or grows takes what's in it along.
##
## Coordinates are Level 1's own: x east, z south (north is -Z). A room is
## Rect2(its west wall's x, its north wall's z, how wide east, how deep south).
## The rebuild (plan/floor-14/layout-plan.md) changes the numbers here.

# --- The rooms --------------------------------------------------------------------

## The data hall, in the middle of the floor: the controller bank DC-1 to DC-8.
const SERVER_ROOM_A := Rect2(-7, -9, 14, 18)
const SERVER_ROOM_A_H := 3.6
## The corridor along the south, where the crew arrives from the ground floor.
const SOUTH_CORRIDOR := Rect2(-22, 9, 44, 4)
## The corridor along the north: Lift 1 up, the stairs, Server Room C.
const NORTH_CORRIDOR := Rect2(-22, -13, 44, 4)
const CORRIDOR_H := 3.0
## Network operations: the night shift's consoles facing the status wall.
const NOC := Rect2(-22, -3, 14, 12)
## The cable vault, behind the NOC (its back door is on the fire interlock).
const CABLE_VAULT := Rect2(-22, -9, 14, 6)
const SERVER_ROOM_B := Rect2(8, -3, 14, 12)
const BREAK_ROOM := Rect2(8, -9, 14, 6)
## Behind one of the stuck doors, off the north corridor.
const SERVER_ROOM_C := Rect2(-17, -24, 10, 11)
const ROOM_H := 3.0


## Every room by name, for sweeps and tests.
static func rooms() -> Dictionary:
	return {
		"server_room_a": SERVER_ROOM_A, "south_corridor": SOUTH_CORRIDOR, "north_corridor": NORTH_CORRIDOR,
		"noc": NOC, "cable_vault": CABLE_VAULT, "server_room_b": SERVER_ROOM_B, "break_room": BREAK_ROOM,
		"server_room_c": SERVER_ROOM_C,
	}


## The middle of a room's floor (at height `y`).
static func mid(r: Rect2, y := 0.0) -> Vector3:
	return Vector3(r.position.x + r.size.x / 2.0, y, r.position.y + r.size.y / 2.0)


## A room's box for Greybox.room: its middle on the floor and its size.
static func box_size(r: Rect2, h: float) -> Vector3:
	return Vector3(r.size.x, h, r.size.y)


## The z of a room's north (-Z) and south (+Z) walls.
static func north(r: Rect2) -> float:
	return r.position.y


static func south(r: Rect2) -> float:
	return r.position.y + r.size.y


## A room's box from the floor (y -0.5) up to `top`, shrunk by `inset_x` on its east
## and west sides and `inset_z` on its north and south (negative grows it), so a
## zone can stop short of the walls it shares (DressLevel1's material zones).
static func zone(r: Rect2, top: float, inset_x := 0.2, inset_z := 0.2) -> AABB:
	return AABB(Vector3(r.position.x + inset_x, -0.5, r.position.y + inset_z), Vector3(r.size.x - 2 * inset_x, top + 0.5, r.size.y - 2 * inset_z))


## A room's box exactly, from the floor to height `h` (a corridor's, for the dark check).
static func box(r: Rect2, h: float) -> AABB:
	return AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, h, r.size.y))


# --- Named places -------------------------------------------------------------------
# name: [position, facing in degrees about +Y]. A paper's facing is Document.place's.

const PLACES := {
	# Papers. Each moves with the furniture under it.
	"shift_log": [Vector3(-15, 0.762, 4.6), 180.0],  # on a NOC desk
	"controllers_card": [Vector3(-5.25, 0.902, 8.35), 175.0],  # on the terminal desk
	"reminders": [Vector3(-3.55, 0.902, 8.3), -170.0],  # by the terminal's keyboard
	"warden_printout": [Vector3(-3.55, 0.902, 8.62), 174.0],  # on the terminal desk
	"signoff": [Vector3(-3.9, 0.902, 8.6), -176.0],  # on the terminal desk
	"interlock_plate": [Vector3(-10.85, 1.5, -2.89), 180.0],  # by the cable vault's back door, NOC side
	"rack_card": [Vector3(12.6, 1.5, 8.89), 0.0],  # inside Server Room B's door
	"facilities_card": [Vector3(14.1, 1.45, -8.89), 180.0],  # inside the break room's door
	"bulb_sticky": [Vector3(13.0, 1.15, -9.12), 180.0],  # on the break room's door frame, corridor side
	"coffee_fund": [Vector3(21.0, 0.902, -6.0), -90.0],  # on the break room counter
	"syslog": [Vector3(-12, 0.762, -23.1), 0.0],  # on Server Room C's printer desk
	"lift_sign": [Vector3(0, 1.45, -13.06), 180.0],  # on Lift 1's doors
	# Furniture and things to use.
	"terminal_desk": [Vector3(-4.5, 0, 8.4), 180.0],  # the desk's foot, middle; the terminal faces into the room
	"noc_walkies": [Vector3(-13.5, 0.8, 1.2), 0.0],  # the spare walkie charger on a NOC desk
	"cable_coils": [Vector3(-17.5, 1.25, -8.3), 0.0],  # the spare coils' shelf in the cable vault
	"light_reset": [Vector3(13.3, 1.3, -8.86), 180.0],  # the break room's lighting circuit reset
	"syslog_desk": [Vector3(-12, 0, -23.2), 0.0],
	# Lifts and stairs.
	"arrival_lift": [Vector3(0, 0, 13), 0.0],  # the car up from the ground floor, opening north
	"lift_1": [Vector3(0, 0, -13), 180.0],  # Lift 1, up to 22
	"stair_1": [Vector3(5, 0, -13), 0.0],
	# Where a fallen player gets up again.
	"respawn": [Vector3(0, 0.1, 11.0), 0.0],
}

## Rourke's walks: from the arrival car to the terminal desk, and from the rear exit
## to Lift 1 (the first point of that one is where he stands, so it's left out).
const WALK_IN := [Vector3(0, 0, 13.6), Vector3(0, 0, 11), Vector3(0, 0, 7.8), Vector3(-2.4, 0, 6.4)]
const WALK_OUT := [Vector3(0, 0, -7.8), Vector3(0, 0, -10.5), Vector3(1.8, 0, -11)]
## Where Rourke waits, and where he steps back to before he badges a rack.
const ROURKE_AT_DESK := Vector3(-2.4, 0, 6.4)
const ROURKE_AISLE := Vector3(0, 0, 5)


## Whether `name` is a named place.
static func has(name: String) -> bool:
	return PLACES.has(name)


## A named place's position, in Level 1's space.
static func at(name: String) -> Vector3:
	return PLACES[name][0]


## A named place's facing, in degrees about +Y.
static func yaw(name: String) -> float:
	return PLACES[name][1]


## A named place as a transform in Level 1's space: the position, turned by its facing.
static func anchor(name: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw(name))), at(name))


## Every named place's name, for tests.
static func names() -> Array:
	return PLACES.keys()


# --- Doors, plates and racks --------------------------------------------------------

## Each doorway's middle, on the floor, in the wall it's in. Greybox gaps, the doors
## and their signs are placed from these.
const DOORS := {
	"SRA-ENTRY": Vector3(0, 0, 9),
	"SRA-EXIT": Vector3(0, 0, -9),
	"NOC": Vector3(-14.5, 0, 9),
	"CABLE-VAULT": Vector3(-12, 0, -9),
	"VAULT-BACK": Vector3(-12, 0, -3),  # cable vault to the NOC, on the fire interlock
	"SRB": Vector3(14.5, 0, 9),
	"BREAK": Vector3(12, 0, -9),
	"BREAK-SRB": Vector3(12, 0, -3),  # an open doorway from Server Room B to the break room
	"SRC": Vector3(-12, 0, -13),
}


## A doorway's middle, on the floor.
static func door(id: String) -> Vector3:
	return DOORS[id]


## The plate beside each door with its id and a light: red while it won't release.
## [door id, plate position (on the corridor side), facing]
const PLATES := [
	["SRA-ENTRY", Vector3(1.3, 1.6, 9.11), 0.0],
	["SRA-EXIT", Vector3(-1.3, 1.6, -9.11), 180.0],
	["SRC", Vector3(-10.95, 1.6, -12.89), 0.0],
	["LIFT-1", Vector3(-1.75, 1.6, -12.89), 0.0],
	["NOC", Vector3(-13.45, 1.6, 9.11), 0.0],
	["CABLE-VAULT", Vector3(-10.95, 1.6, -9.11), 180.0],
	["BREAK", Vector3(13.05, 1.6, -9.11), 180.0],
	["SRB", Vector3(15.55, 1.6, 9.11), 0.0],
]

## Server Room A's controller bank, DC-1 to DC-8: four rows (their z), two racks a
## row either side of the center aisle (its x), ids on the aisle end.
const BANK_ROWS := [-6.0, -3.0, 0.0, 3.0]
const BANK_AISLE_X := 0.0
## Server Room B's racks, RB-1 on: rows (their z) by columns (their x).
const SRB_ROWS := [-1.0, 2.0, 5.0]
const SRB_COLUMNS := [11.0, 19.0]
