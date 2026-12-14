class_name SecurityFloor
extends RefCounted
## Floor 22, the security floor (Level 2): every room as one Rect2, every door, and
## every named place on the floor (papers, terminals, keypads, the cameras' view, the
## Watcher's stages, Rourke's walks, the lifts and the stairs). Level 2, Level2Floor,
## Level2Lab, DressLevel2 and the tests place things from here, so a room that moves
## or grows takes what's in it along.
##
## Coordinates are Level 2's own: x east, z south (north is -Z). A room is
## Rect2(its west wall's x, its north wall's z, how wide east, how deep south).
## The rebuild (plan/floor-22/layout-plan.md) changes the numbers here.

# --- The rooms --------------------------------------------------------------------
## Every room's height, floor to ceiling.
const ROOM_H := 3.2
## Where the car up from floor 14 opens: the crew's first step on the floor.
const LANDING := Rect2(2.5, 6, 3, 4)
## The booth corridor: the security booth, the vent's grate, the ledge window.
const CORRIDOR := Rect2(-6, 2, 12, 4)
## The security office: the monitor wall, the night desk, the gear lockers, the Watcher.
const OFFICE := Rect2(-6, -8, 12, 10)
## The exit vestibule, past the office: the panel, the breakers, SEC-EXIT.
const VESTIBULE := Rect2(-2.5, -12, 5, 4)
## Past SEC-EXIT: the dead lift and the stairs down.
const EXIT_LOBBY := Rect2(-2, -17, 4, 5)
## The night-desk reception, through the landing's west wall.
const RECEPTION := Rect2(-8, 6, 10.5, 4)
## The patrol corridor: long and straight, for a chase.
const PATROL := Rect2(-10, -18, 2, 28)
## The side rooms off the patrol corridor, each behind an ordinary door that shuts.
const INTERVIEW := Rect2(-16, 4, 6, 4)
const BRIEFING := Rect2(-16, -10, 6, 6)
const LOCKERS := Rect2(-16, -16, 6, 6)
## Secure Lab B (Level2Lab furnishes it). Its walls stand a little inside its
## neighbours' (LAB_INSET), so they sit beside theirs, not inside them.
const LAB_B := Rect2(-16, -4, 6, 8)
const LAB_INSET := 0.2
## The service passage behind the west rooms, and the halls joining it to the patrol
## corridor at both ends, so a chase can go round in a loop.
const SERVICE := Rect2(-18, -16, 2, 24)
const SOUTH_HALL := Rect2(-18, 8, 8, 2)
const NORTH_HALL := Rect2(-18, -18, 8, 2)
## The camera room: the recorders, and the tapes nobody pulled.
const CAMERA_ROOM := Rect2(-7.8, -20, 4.8, 5)


## Every room you can walk into tonight, by name, for sweeps and tests.
static func rooms() -> Dictionary:
	return {
		"landing": LANDING, "corridor": CORRIDOR, "office": OFFICE, "vestibule": VESTIBULE,
		"exit_lobby": EXIT_LOBBY, "reception": RECEPTION, "patrol": PATROL, "interview": INTERVIEW,
		"briefing": BRIEFING, "lockers": LOCKERS, "lab_b": LAB_B, "service": SERVICE,
		"south_hall": SOUTH_HALL, "north_hall": NORTH_HALL, "camera_room": CAMERA_ROOM,
	}


## The middle of a room's floor (at height `y`).
static func mid(r: Rect2, y := 0.0) -> Vector3:
	return Vector3(r.position.x + r.size.x / 2.0, y, r.position.y + r.size.y / 2.0)


## A room's box for Greybox.room: its size, `h` tall.
static func box_size(r: Rect2, h := ROOM_H) -> Vector3:
	return Vector3(r.size.x, h, r.size.y)


## A room's box from the floor (y -0.5) up to `top`, shrunk by `inset` on every side
## (negative grows it), so a zone can stop short of the walls it shares (DressLevel2's
## material zones).
static func zone(r: Rect2, top: float, inset := 0.1) -> AABB:
	return AABB(Vector3(r.position.x + inset, -0.5, r.position.y + inset), Vector3(r.size.x - 2 * inset, top + 0.5, r.size.y - 2 * inset))


## A room's box exactly, from the floor to height `h` (for the dark check).
static func box(r: Rect2, h: float) -> AABB:
	return AABB(Vector3(r.position.x, 0, r.position.y), Vector3(r.size.x, h, r.size.y))


# --- Doors ------------------------------------------------------------------------
## Each door's middle, on the floor, in the wall it's in. The doors are placed from
## these (they stand 1.15 to 1.2 m up, half their height).
const DOORS := {
	"SEC-OFFICE": Vector3(0, 0, 2),  # corridor to the office, behind the guard-PIN keypad
	"SEC-EXIT": Vector3(0, 0, -12),  # vestibule to the stairs: the way off the floor
	"SECLAB-B": Vector3(-10.2, 0, 0),  # Secure Lab B from the patrol corridor
	"SECLAB-B-REAR": Vector3(-15.8, 0, 0),  # Secure Lab B's rear door, onto the service passage
	"CAMERA-ROOM": Vector3(-7.8, 0, -17),
	"INTERVIEW": Vector3(-10, 0, 6),
	"BRIEFING": Vector3(-10, 0, -7),
	"LOCKERS": Vector3(-10, 0, -13),
}
## Which room each door opens into.
const DOOR_ROOMS := {
	"SEC-OFFICE": "office", "SEC-EXIT": "vestibule", "SECLAB-B": "lab_b", "SECLAB-B-REAR": "lab_b",
	"CAMERA-ROOM": "camera_room", "INTERVIEW": "interview", "BRIEFING": "briefing", "LOCKERS": "lockers",
}


## A door's middle at height `y` (the door itself stands at half its height).
static func door_at(id: String, y: float) -> Vector3:
	return DOORS[id] + Vector3(0, y, 0)


# --- Named places -----------------------------------------------------------------
# name: [position, facing in degrees about +Y]. A paper's facing is Document.place's,
# a terminal's Terminal.spawn's.

const PLACES := {
	# Papers. Each moves with the wall or the furniture it's on.
	"lockdown_policy": [Vector3(2.15, 1.35, 2.11), 180.0],  # beside the office door's keypad, corridor side
	"reader_card": [Vector3(-1.6, 1.0, 5.86), 0.0],  # under the badge reader by the booth
	"shift_notice": [Vector3(-1.6, 1.72, 5.86), 0.0],  # above the badge reader
	"sign_in_sheet": [Vector3(-2.3, 1.45, 5.86), 0.0],  # on the booth wall
	"camera_card": [Vector3(-4.3, 1.5, 5.86), 0.0],  # on the booth wall
	"warden_manual": [Vector3(-5.3, 1.6, 5.86), 0.0],  # on the booth wall
	"masking_tape": [Vector3(-2.745, 1.17, 5.42), -90.0],  # on the booth monitor's east side
	"policy_card": [Vector3(-2.35, 0.905, 5.45), 180.0],  # on the booth desk
	"keyboard_tray_note": [Vector3(-3.6, 0.905, 5.22), 180.0],  # on the booth's keyboard tray
	"bezel_note": [Vector3(-2.86, 1.0, 5.255), 180.0],  # on the booth monitor's bezel
	"door_card": [Vector3(-2.05, 1.7, -11.86), 180.0],  # above the vestibule panel
	"incident_statement": [Vector3(-13.5, 0.76, 6.1), 90.0],  # on the interview table
	"night_roster": [Vector3(-15.85, 1.5, -7), -90.0],  # on the briefing room's whiteboard
	"lab_door_card": [Vector3(-12.2, 1.4, 3.68), 0.0],  # over Secure Lab B's bench
	# Terminals, keypads and things to use.
	"booth_terminal": [Vector3(-3, 0.9, 5.5), 180.0],  # on the booth desk, facing the corridor
	"vestibule_panel": [Vector3(-1.4, 0.9, -11.4), 0.0],  # under CAM-3
	"vale_terminal": [Vector3(-13.4, 0.8, -3.2), 0.0],  # on Vale's desk in Secure Lab B
	"office_pad": [Vector3(1.3, 1.3, 2.13), 0.0],  # SEC-OFFICE's guard-PIN keypad
	"exit_pad": [Vector3(1.3, 1.3, -11.85), 0.0],  # SEC-EXIT's guard-PIN keypad
	"seal_button": [Vector3(1.3, 1.3, -12.16), 0.0],  # past SEC-EXIT: shuts and locks it
	"breaker_box": [Vector3(-2.37, 1.3, -8.95), 90.0],  # the vestibule's west wall, under the vent
	"answering_machine": [Vector3(2.5, 0.85, -1.0), 0.0],  # on the office's night desk
	"spare_walkies": [Vector3(3.2, 0.9, -1.25), 0.0],  # beside it
	"key_box": [Vector3(2.75, 1.4, 9.4), 90.0],  # the break-glass screwdrivers, on the landing's west wall
	"crate": [Vector3(-5.4, 0, 4.0), 0.0],  # under the vent's grate
	"vent_grate": [Vector3(-5.95, 2.5, 4.0), 90.0],  # the corridor end of the duct, screwed shut
	"vent_hatch": [Vector3(-2.45, 2.5, -10.0), 90.0],  # the vestibule end, hinged
	# Glass.
	"office_glass": [Vector3(-3, 2.1, 2), 0.0],  # the office's window onto the corridor
	"ledge_glass": [Vector3(6.0, 0.5, 4.0), 90.0],  # the corridor's low outside window, onto the ledge
	"vestibule_glass": [Vector3(2.5, 0.5, -8.75), 90.0],  # the ledge's way back in
	"key_glass": [Vector3(2.79, 1.4, 9.4), 90.0],  # the key box's glass
	# Lifts and stairs.
	"arrival_lift": [Vector3(5.5, 0, 8), 90.0],  # the car up from floor 14, opening west onto the landing
	"exit_lift": [Vector3(0, 0, -17), 180.0],  # dead tonight
	"stair_1": [Vector3(2, 0, -14.5), -90.0],  # the stairwell door, down to 18
	# Where players start and get up again.
	"spawn": [Vector3(6.7, 0.1, 8), 90.0],  # in the arrival car, facing out
	"vestibule_respawn": [Vector3(0, 0.1, -10.8), 0.0],  # the checkpoint past the office
	"lab_respawn": [Vector3(-12.2, 0.1, 1.6), 0.0],  # inside Secure Lab B
}


## Whether `name` is a named place.
static func has(name: String) -> bool:
	return PLACES.has(name)


## A named place's position, in Level 2's space.
static func at(name: String) -> Vector3:
	return PLACES[name][0]


## A named place's facing, in degrees about +Y.
static func yaw(name: String) -> float:
	return PLACES[name][1]


## A named place as a transform in Level 2's space: the position, turned by its facing.
static func anchor(name: String) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw(name))), at(name))


## Every named place's name, for tests.
static func names() -> Array:
	return PLACES.keys()


# --- The cameras and the Watcher --------------------------------------------------
## Where each camera can see, as boxes in Level 2's space. Only working cameras hold
## the Watcher. CAM-3 only watches the vestibule's panel corner, so the Watcher can
## still come through the vestibule after players on the main route.
const CAM_ZONES := {
	"CAM-2": [AABB(Vector3(-6, -1, -8), Vector3(12, 6, 10))],
	"CAM-3": [AABB(Vector3(-2.5, -1, -12), Vector3(2.2, 6, 1.7))],
	"CAM-5": [AABB(Vector3(6.1, -3, -8.6), Vector3(0.6, 8, 13.2)), AABB(Vector3(2.6, -3, -9.6), Vector3(3.6, 8, 1.6))],
}
## The camera housings, with a red light while they run.
const CAMERA_BOXES := [Vector3(5.7, 3.0, 1.7), Vector3(2.2, 3.0, -8.3)]
## Where the Watcher stands as players get closer to the PIN: out of sight behind the
## gear lockers, then mid-office, then at the window staring out. [where, facing toward].
const STAGES := {
	"hidden": [Vector3(4.3, 0, -7.2), Vector3(4.3, 0, -3)],
	"near": [Vector3(-1.5, 0, -3.5), Vector3(-3, 0, 4)],
	"window": [Vector3(-3, 0, 1.2), Vector3(-3, 0, 5)],
}
## Where the Watcher goes back to when the crew restarts at the vestibule: the far end
## of the booth corridor, looking toward the vestibule.
const WATCHER_RESET := [Vector3(-4.5, 0, 4.5), Vector3(0, 0, -10)]

# --- Rourke's walks ---------------------------------------------------------------
## Where Rourke stands in the arrival car, and his walk from it to Secure Lab B's door.
const ROURKE_START := Vector3(6.9, 0, 7.2)
const LEAD_PATH := [Vector3(5.0, 0, 8), Vector3(0, 0, 8), Vector3(-9, 0, 8), Vector3(-9, 0, -1.8)]
const AT_LAB_DOOR := Vector3(-9, 0, -1.8)
## Inside the lab, by Vale's coat; and just outside its door again.
const BY_COAT := Vector3(-14.6, 0, -2.0)
const OUTSIDE_LAB := Vector3(-9.0, 0, -1.4)
## His way round to the lab's rear door, and the two sides of it.
const ROUND_BACK := [Vector3(-9, 0, 9), Vector3(-17, 0, 9), Vector3(-17, 0, 0)]
const BEHIND_REAR := Vector3(-17, 0, 0)
const INSIDE_REAR := Vector3(-15, 0, 0)


## A room's space as a box from `bottom` up `h` (players' and the Watcher's checks:
## the level tests a body's middle against it).
static func space(r: Rect2, h: float, bottom := -1.0) -> AABB:
	return AABB(Vector3(r.position.x, bottom, r.position.y), Vector3(r.size.x, h, r.size.y))
