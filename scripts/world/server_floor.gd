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
# The rebuild (Augustine 2026-12-12): twice each length, 88 x 78 m, with the rooms a
# real data floor needs around Server Room A. North band, north corridor, the middle
# (Server Room A between the NOC and cable vault and Server Room B and the break
# room), south corridor, south band.

## The data hall, in the middle of the floor: the controller bank DC-1 to DC-8.
const SERVER_ROOM_A := Rect2(-14, -22, 28, 36)
const SERVER_ROOM_A_H := 3.6
## The corridor along the south, from the arrival lobby past the NOC to Server Room A.
const SOUTH_CORRIDOR := Rect2(-44, 14, 88, 4)
## The corridor along the north, from Server Room A's rear exit to the lift hall.
const NORTH_CORRIDOR := Rect2(-44, -26, 88, 4)
const CORRIDOR_H := 3.0
## Network operations: the night shift's consoles facing the status wall.
const NOC := Rect2(-44, -6, 28, 20)
## The cable vault, behind the NOC (its back door is on the fire interlock).
const CABLE_VAULT := Rect2(-44, -22, 28, 16)
const SERVER_ROOM_B := Rect2(16, -6, 28, 20)
const BREAK_ROOM := Rect2(16, -22, 28, 16)
## Behind one of the stuck doors, off the north corridor.
const SERVER_ROOM_C := Rect2(-40, -44, 18, 18)
const ROOM_H := 3.0
## The cooling plant is double height, as plant rooms are: its air handlers stand at
## their real 2.6 m with standing room on top.
const PLANT_H := 6.0
## The chilled-water pair from chiller 2 into air handler 2, low on its stands: a
## step up off the floor, and from it onto the air handler (each under MANTLE_MAX).
## [west end x, east end x (air handler 2's face), z of its middle, top].
const CHW_RUN := [37.0, 42.28, -36.0, 1.3]
## F4: the tape library's robot that jammed mid-swap: the east end cabinet of the
## row (index of six), and its gear train on that cabinet's open east side.
const TAPE_JAMMED := 5
const TAPE_GEARS := Vector3(-9.215, 1.2, -43.43)
## Its reward (approved by Augustine 2026-12-17 15:16Z, plan/approvals/floor-14-tape-robot-draft.md):
## Mercer's second tape in the freed robot's I/O slot, played on the backup operator's
## DAT deck. The deck sits on the operator's desk by the door (dress_level_1's, at
## tape_library's east end), beside the CRT: its middle, on the desk top. The tape is
## the holder's for the run, so it isn't in LEAVE_ON_14.
const TAPE_DECK := Vector3(-8.12, 0.76, -29.47)
const MERCER_TAPE := "mercer_tape"
const MERCER_TAPE_LABEL := "H.M. - KEEP - DO NOT RECYCLE"
const MERCER_TAPE_SECRET := "secret:mercer_robot_tape"
## How often each working tape robot makes a swap you can hear, in seconds (fewest, most).
const TAPE_SWAP_EVERY := Vector2(20.0, 60.0)
## What floor 14 hands out stays on floor 14 (as floor G's does, GroundVents.
## leave_gear): later floors are built on finding their own screwdriver, and the
## tile lifter, keyboard, cord and fuse are this floor's. The cable vault's cable goes on.
const LEAVE_ON_14 := ["screwdriver", "tile_lifter", "keyboard", "power_cord", "fuse"]


## Whoever carries floor 14's gear off the floor leaves it behind (run it on every
## machine: each drops its own player's).
static func leave_gear(inventory: Inventory) -> void:
	if inventory == null:
		return
	for item in LEAVE_ON_14:
		while inventory.has(item):
			inventory.remove(item)


## F5: the spare fuses' parts cabinet on electrical's south wall, beside the fuse
## cabinet (ServerVents.PANEL): the middle of its back, on the wall's face. A good
## fuse lies in its drawer; swapped for the blown ENGINEERING LIGHTS, engineering lights up.
const SPARES_BOX := Vector3(7.55, 1.4, -26.1)
const SPARES_BOX_SIZE := Vector3(0.36, 0.26, 0.24)
## F3: staging is double height too, for its storage loft over the back half.
const STAGING_H := 6.0
## The loft's deck (wall face to wall face), its top, and where its ladder hung: the
## railing's gap at the west end, over a boarded bay. The ladder's gone (it's up on
## the deck), so the first one up takes a leg-up, or stacks staging's two crates
## alone; then a network cable tied off there (CableAnchor) for the rest.
const LOFT := Rect2(33.12, 25.4, 10.76, 4.48)
const LOFT_TOP := 3.4
const LOFT_GAP_END := 35.6
## Staging's two crates (E1's solo route), under the loft's east end.
const LOFT_CRATES := [[Vector3(42.0, 0, 27.2), 0.0], [Vector3(41.1, 0, 27.3), 12.0]]
## Where the car up from the ground floor opens.
const ARRIVAL_LOBBY := Rect2(-36, 18, 12, 10)
## Lift 1 (up to 22) and STAIR 1.
const LIFT_HALL := Rect2(16, -36, 14, 10)
## The rooms the rebuild adds around the floor's work. Each stands bare behind its
## locked door until its own PR furnishes it (plan/floor-14/layout-plan.md):
## name -> [room, its door's id]. The doors are in DOORS.
const STAFF_ROOMS := {
	"men": [Rect2(-22, 18, 6, 9), "MEN"],
	"janitor": [Rect2(-16, 18, 3, 9), "JANITOR"],
	"women": [Rect2(-13, 18, 6, 9), "WOMEN"],
	"print_room": [Rect2(-5, 18, 12, 8), "PRINT"],
	"engineering": [Rect2(9, 18, 22, 12), "ENGINEERING"],
	"staging": [Rect2(33, 18, 11, 12), "STAGING"],
	"tape_library": [Rect2(-20, -44, 14, 18), "TAPE"],
	"electrical": [Rect2(-4, -44, 18, 18), "ELECTRICAL"],
	"cooling_plant": [Rect2(32, -48, 12, 22), "COOLING"],
}


## Every room you can walk into tonight, by name, for sweeps and tests.
static func rooms() -> Dictionary:
	return {
		"server_room_a": SERVER_ROOM_A, "south_corridor": SOUTH_CORRIDOR, "north_corridor": NORTH_CORRIDOR,
		"noc": NOC, "cable_vault": CABLE_VAULT, "server_room_b": SERVER_ROOM_B, "break_room": BREAK_ROOM,
		"server_room_c": SERVER_ROOM_C, "arrival_lobby": ARRIVAL_LOBBY, "lift_hall": LIFT_HALL,
	}


## The staff rooms that stand open (furnished); the rest stay locked for the night.
const OPEN_ROOMS := ["men", "women", "janitor", "print_room", "engineering", "staging", "tape_library", "electrical", "cooling_plant"]
## Each door's sign, word for word as approved (plan/approvals/floor-14-door-signs.md).
const SIGNS := {"men": "MEN", "women": "WOMEN", "janitor": "JANITOR", "print_room": "PRINT ROOM",
	"engineering": "SYSTEMS ENGINEERING", "staging": "STAGING", "tape_library": "TAPE LIBRARY",
	"electrical": "ELECTRICAL", "cooling_plant": "COOLING PLANT"}
## A restroom stall (along x, along z) and its doorway, as on the ground floor.
const STALL := Vector2(1.6, 1.7)
const STALL_DOORWAY := 1.0
## Systems engineering's cubicles: their middles (x) and each row's desk line (z).
const CUBICLE_X := [13.5, 17.5, 21.5]
const CUBICLE_ROWS := [21.0, 25.5]
const CUBICLE_W := 4.0
## The engineering manager's office, in engineering's south-east corner.
const ENG_OFFICE := Rect2(25, 23, 6, 7)
## The shift supervisor's glass office, in the NOC's south-west corner: the NOC's own
## walls on two sides, glass partitions on the others.
const SUPERVISOR_OFFICE := Rect2(-44, 5, 7, 9)
const SUPERVISOR_DOOR_Z := 11.0


## The floor centre of each of a restroom's two stalls, along its east wall from
## the far (south) end, the one by the wall first.
static func stalls(r: Rect2) -> Array:
	var out := []
	for k in 2:
		out.append(Vector3(r.end.x - STALL.x / 2.0, 0, r.end.y - 0.1 - STALL.y * (k + 0.5)))
	return out


## Every staff room's Rect2, by name.
static func staff_rooms() -> Dictionary:
	var out := {}
	for k in STAFF_ROOMS:
		out[k] = STAFF_ROOMS[k][0]
	return out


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
	"shift_log": [Vector3(-30, 0.762, 5.6), 180.0],  # on a NOC desk
	"controllers_card": [Vector3(-5.25, 0.902, 13.35), 175.0],  # on the terminal desk
	"reminders": [Vector3(-3.55, 0.902, 13.3), -170.0],  # by the terminal's keyboard
	"warden_printout": [Vector3(-3.55, 0.902, 13.62), 174.0],  # on the terminal desk
	"signoff": [Vector3(-3.9, 0.902, 13.6), -176.0],  # on the terminal desk
	"interlock_plate": [Vector3(-18.85, 1.5, -5.89), 180.0],  # by the cable vault's back door, NOC side
	"rack_card": [Vector3(28.1, 1.5, 13.89), 0.0],  # inside Server Room B's door
	"facilities_card": [Vector3(28.1, 1.45, -21.89), 180.0],  # inside the break room's door
	"bulb_sticky": [Vector3(27.0, 1.15, -22.12), 180.0],  # on the break room's door frame, corridor side
	"coffee_fund": [Vector3(43.0, 0.902, -14.0), -90.0],  # on the break room counter
	"syslog": [Vector3(-31, 0.762, -43.1), 0.0],  # on Server Room C's printer desk
	"lift_sign": [Vector3(21, 1.45, -36.06), 180.0],  # on Lift 1's doors
	# Spots waiting for papers: Playtest fixes' one-page notebook moves them here.
	"bank_card": [Vector3(-2.6, 1.45, -6.54), 180.0],  # on the bank's nearest rack, west of the aisle, facing the way in
	"bank_clipboard": [Vector3(2.6, 1.3, -6.54), 180.0],  # on the bank's nearest rack, east of the aisle
	"print_room_printer": [Vector3(1.0, 1.012, 25.0), 180.0],  # on the line printer's flat lid (top 1.01 m)
	"line_printer": [Vector3(1.0, 0, 25.0), 0.0],  # the print room's line printer, its front to the room  # on the print room's line printer (the room opens with its furniture)
	# Furniture and things to use.
	"terminal_desk": [Vector3(-4.5, 0, 13.4), 180.0],  # the desk's foot, middle; the terminal faces into the room
	"noc_walkies": [Vector3(-28.5, 0.8, 2.2), 0.0],  # the spare walkie charger on a NOC desk
	"cable_coils": [Vector3(-32.5, 1.25, -20.84), 0.0],  # the spare coils, hung on the front of a cable vault shelf
	"light_reset": [Vector3(27.3, 1.3, -21.86), 180.0],  # the break room's lighting circuit reset
	"syslog_desk": [Vector3(-31, 0, -43.2), 0.0],
	"break_table": [Vector3(32.5, 0, -13.5), 0.0],
	"break_table_2": [Vector3(24.5, 0, -13.5), 0.0],  # the second table, nearer the door
	# Lifts and stairs.
	"arrival_lift": [Vector3(-30, 0, 28), 0.0],  # the car up from the ground floor, opening north into its lobby
	"lobby_certificate": [Vector3(-28.3, 1.5, 27.89), 0.0],  # the arrival car's inspection certificate, framed beside its doors
	"lift_1": [Vector3(21, 0, -36), 180.0],  # Lift 1, up to 22
	"stair_1": [Vector3(27, 0, -36), 0.0],
	# F1: the spare console, the NOC's third seat on its back row, its screen to the seat.
	"spare_console": [Vector3(-27.0, 0.762, 8.8), 0.0],
	# Where a fallen player gets up again.
	"respawn": [Vector3(0, 0.1, 16.0), 0.0],
}

## F1: where the spare console's keyboard and power cord can be (one of each per
## run, by the seed): [position on the surface, facing]. Keyboards: staging's bench,
## the tape library's fire safe, the engineering manager's files, the shift
## supervisor's files, on top of the cooling plant's air handler 2, staging's loft.
## Cords: by the sinks in MEN and WOMEN, the print room's table, staging's bench, on
## top of air handler 2 (up the chilled-water pipes, CHW_RUN), staging's loft.
const SPARE_KEYBOARDS := [
	[Vector3(33.55, 0.9, 20.9), 90.0],
	[Vector3(-19.48, 1.4, -29.0), 0.0],
	[Vector3(30.55, 1.32, 23.95), 0.0],
	[Vector3(-43.4, 1.32, 11.1), 0.0],
	[Vector3(43.2, 2.6, -37.7), 80.0],
	[Vector3(38.6, 3.4, 27.0), 10.0],
]
const SPARE_CORDS := [
	[Vector3(-21.63, 0.9, 24.7), 20.0],
	[Vector3(-12.63, 0.9, 24.7), -30.0],
	[Vector3(6.5, 0.9, 23.0), 10.0],
	[Vector3(33.55, 0.9, 23.1), 0.0],
	[Vector3(43.3, 2.6, -36.6), -15.0],
	[Vector3(36.2, 3.4, 27.3), 25.0],
]
## The rooms whose night staff stepped out (LevelBase.idle_spot): the crew may say
## something walking in.
const STEPPED_OUT := ["noc", "supervisor_office", "tape_library", "print_room", "staging", "break_room"]

## Rourke's walks: from the arrival car to the terminal desk, and from the rear exit
## to Lift 1 (the first point of that one is where he stands, so it's left out).
const WALK_IN := [Vector3(-30, 0, 28.6), Vector3(-30, 0, 26), Vector3(-30, 0, 16), Vector3(-2, 0, 16), Vector3(0, 0, 12.8), Vector3(-2.4, 0, 11.4)]
const WALK_OUT := [Vector3(0, 0, -20.8), Vector3(0, 0, -24), Vector3(23, 0, -24), Vector3(23, 0, -31), Vector3(22.8, 0, -34)]
## Where Rourke waits, and where he steps back to before he badges a rack.
const ROURKE_AT_DESK := Vector3(-2.4, 0, 11.4)
const ROURKE_AISLE := Vector3(0, 0, 10)


## `points` with steps no longer than `most` metres between them: Rourke's straight
## walks give up after a few seconds, so a long walk goes in short legs.
static func steps(points: Array, most := 10.0) -> Array:
	var out := []
	for i in points.size():
		if i > 0:
			var a: Vector3 = points[i - 1]
			var b: Vector3 = points[i]
			var n := int(ceil(a.distance_to(b) / most))
			for k in range(1, n):
				out.append(a.lerp(b, float(k) / n))
		out.append(points[i])
	return out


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
	"SRA-ENTRY": Vector3(0, 0, 14),
	"SRA-EXIT": Vector3(0, 0, -22),
	"NOC": Vector3(-24, 0, 14),
	"CABLE-VAULT": Vector3(-30, 0, -22),
	"VAULT-BACK": Vector3(-20, 0, -6),  # cable vault to the NOC, on the fire interlock
	"SRB": Vector3(30, 0, 14),
	"BREAK": Vector3(26, 0, -22),
	"BREAK-SRB": Vector3(24, 0, -6),  # an open doorway from Server Room B to the break room
	"SRC": Vector3(-31, 0, -26),
	"ARRIVAL": Vector3(-30, 0, 18),  # an open way from the arrival lobby into the south corridor
	"LIFT-HALL": Vector3(23, 0, -26),  # an open way from the north corridor into the lift hall
	# The staff rooms' doors (STAFF_ROOMS), locked until each room is furnished.
	"MEN": Vector3(-19, 0, 18),
	"JANITOR": Vector3(-14.5, 0, 18),
	"WOMEN": Vector3(-10, 0, 18),
	"PRINT": Vector3(1, 0, 18),
	"ENGINEERING": Vector3(14, 0, 18),
	"STAGING": Vector3(38.5, 0, 18),
	"TAPE": Vector3(-13, 0, -26),
	"ELECTRICAL": Vector3(5, 0, -26),
	"COOLING": Vector3(38, 0, -26),
}
## How wide the open ways (no door) are.
const OPEN_W := 4.0


## A doorway's middle, on the floor.
static func door(id: String) -> Vector3:
	return DOORS[id]


## The plate beside each door with its id and a light: red while it won't release.
## [door id, plate position (on the corridor side), facing]
const PLATES := [
	["SRA-ENTRY", Vector3(1.3, 1.6, 14.11), 0.0],
	["SRA-EXIT", Vector3(-1.3, 1.6, -22.11), 180.0],
	["SRC", Vector3(-29.95, 1.6, -25.89), 0.0],
	["LIFT-1", Vector3(19.25, 1.6, -35.89), 0.0],
	["NOC", Vector3(-22.95, 1.6, 14.11), 0.0],
	["CABLE-VAULT", Vector3(-28.95, 1.6, -22.11), 180.0],
	["BREAK", Vector3(27.05, 1.6, -22.11), 180.0],
	["SRB", Vector3(31.05, 1.6, 14.11), 0.0],
]

## Server Room A's controller bank, DC-1 to DC-8: four rows (their z), two racks a
## row either side of the center aisle (its x), ids on the aisle end.
const BANK_ROWS := [-16.0, -13.0, -10.0, -7.0]
const BANK_AISLE_X := 0.0
## Server Room B's racks, RB-1 on: rows (their z) by columns (their x).
const SRB_ROWS := [-1.0, 4.0, 9.0]
const SRB_COLUMNS := [25.0, 35.0]
## Server Room A's compute racks south of the bank (their z), and the air-handling
## units along both side walls.
const COMPUTE_ROWS := [-2.5, 1.0, 4.5]
const CRAC_ROWS := [-17.0, -9.0, -1.0, 7.0]
## The NOC's console rows (their z) and the seats along each (their x).
const NOC_ROWS := [2.0, 5.5, 9.0]
const NOC_SEATS := [-33.0, -30.0, -27.0]
## The cable vault's shelves along its north wall (their x).
const VAULT_SHELVES := [-41.5, -38.5, -35.5, -32.5]
