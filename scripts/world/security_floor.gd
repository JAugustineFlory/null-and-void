class_name SecurityFloor
extends RefCounted
## Floor 22, the security floor (Level 2): every room as one Rect2, every door and
## doorway, and every named place on the floor (papers, terminals, keypads, the
## cameras' view, the Watcher's stages, Rourke's walks, the vent, the ledge, the lifts
## and the stairs). Level 2, Level2Floor, Level2Lab, DressLevel2 and the tests place
## things from here, so a room that moves or grows takes what's in it along.
##
## Coordinates are Level 2's own: x east, z south (north is -Z). A room is
## Rect2(its west wall's x, its north wall's z, how wide east, how deep south).
## The rebuild (plan/floor-22/layout-plan.md, approved 2026-12-14): twice each length,
## 52 x 58 m, with the rooms a security floor with secure labs needs.

# --- The rooms --------------------------------------------------------------------
## Every room's height, floor to ceiling.
const ROOM_H := 3.2

# The east column: the way the crew comes in, the guards' rooms and the way out.
## The arrival lift lobby: where the car up from floor 14 opens (its east wall).
const LANDING := Rect2(2, 10, 10, 8)
## The night-desk reception: after hours every visitor signs in here.
const RECEPTION := Rect2(-16, 10, 18, 8)
## The booth corridor: the guard checkpoint in front of the office, its west end shut.
const CORRIDOR := Rect2(-16, 6, 28, 4)
## The security office, the control room: the monitor wall, the night desk, the gear
## lockers, the Watcher. Its west and north walls stand off the rooms beyond them by the
## vent's chase (VENT_LEGS).
const OFFICE := Rect2(-10.6, -12.6, 22.6, 18.6)
## The exit vestibule, past the office: the panel, the breakers, SEC-EXIT.
const VESTIBULE := Rect2(-4, -20, 8, 7.4)
## Past SEC-EXIT: the dead lift (north wall) and STAIR 1 (east wall).
const EXIT_LOBBY := Rect2(-6, -32, 12, 12)
## The guards' rooms along the patrol corridor's east side.
const BADGE := Rect2(-16, -4, 4, 10)
const EQUIPMENT := Rect2(-16, -14, 4, 8)
## The office's back hall: from its back door (SEC-OFFICE-BACK) out to the patrol
## corridor, low under the vent's duct. The Watcher leaves the office this way at M7.
const BACK_HALL := Rect2(-16, -6, 5.4, 2)
const BREAK := Rect2(-16, -22, 10, 8)
## The CCTV room: the time-lapse recorders, and the tapes nobody pulled.
const CAMERA_ROOM := Rect2(-16, -32, 10, 10)
## Security systems: the server the booth's terminal talks to.
const SERVER := Rect2(-16, -40, 10, 8)
## The patrol corridor: long and straight, for a chase.
const PATROL := Rect2(-19, -40, 3, 58)

# The west block, between the patrol corridor and the lab corridor.
const LOCKERS := Rect2(-29, -37, 10, 10)
const BRIEFING := Rect2(-29, -27, 10, 8)
## Secure Lab B, Dr. Vale's lab (Level2Lab furnishes it).
const LAB_B := Rect2(-29, -19, 10, 14)
const INTERVIEW := Rect2(-29, -5, 10, 6)
## The other side of the interview room's one-way glass.
const OBSERVATION := Rect2(-29, 1, 10, 4)
const MEN := Rect2(-29, 5, 5, 6)
const WOMEN := Rect2(-24, 5, 5, 6)
const JANITOR := Rect2(-29, 11, 10, 4)
## The labs' back corridor (it was the service passage), and the halls joining it to
## the patrol corridor at both ends, so a chase can go round in a loop.
const SERVICE := Rect2(-32, -37, 3, 52)
const NORTH_HALL := Rect2(-32, -40, 13, 3)
const SOUTH_HALL := Rect2(-32, 15, 13, 3)

# The lab wing, west of the lab corridor.
const LAB_A := Rect2(-40, -40, 8, 14)
const LAB_SUPPORT := Rect2(-40, -26, 8, 12)
const RESEARCH := Rect2(-40, -14, 8, 10)
const LAB_C := Rect2(-40, -4, 8, 14)
const LAB_STORES := Rect2(-40, 10, 8, 8)

## Lab B's walls are built with the rest now (Greybox.share_walls), not inside them.
const LAB_INSET := 0.0


## Every room you can walk into tonight, by name, for sweeps and tests.
static func rooms() -> Dictionary:
	return {
		"landing": LANDING, "reception": RECEPTION, "corridor": CORRIDOR, "office": OFFICE, "vestibule": VESTIBULE,
		"exit_lobby": EXIT_LOBBY, "camera_room": CAMERA_ROOM, "patrol": PATROL,
		"lockers": LOCKERS, "briefing": BRIEFING, "lab_b": LAB_B, "interview": INTERVIEW,
		"service": SERVICE, "north_hall": NORTH_HALL, "south_hall": SOUTH_HALL, "back_hall": BACK_HALL,
	}


## Rooms that aren't ROOM_H tall: the booth corridor and the vestibule reach up to the
## vent's grate and hatch; the back hall is low under the duct.
const HEIGHTS := {"corridor": 3.8, "vestibule": 3.8, "back_hall": 2.28}


## A room's height, by name.
static func height(k: String) -> float:
	return HEIGHTS.get(k, ROOM_H)


## The rooms the rebuild adds. Each stands bare behind its shut door until its own PR
## furnishes it: name -> [room, its door's id]. The doors are in DOORS.
const STAFF_ROOMS := {
	"badge": [BADGE, "BADGE"],
	"equipment": [EQUIPMENT, "EQUIPMENT"],
	"break": [BREAK, "BREAK"],
	"server": [SERVER, "SECURITY-SYSTEMS"],
	"observation": [OBSERVATION, "OBSERVATION"],
	"men": [MEN, "MEN"],
	"women": [WOMEN, "WOMEN"],
	"janitor": [JANITOR, "JANITOR"],
	"lab_a": [LAB_A, "LAB-A"],
	"lab_support": [LAB_SUPPORT, "LAB-SUPPORT"],
	"research": [RESEARCH, "RESEARCH"],
	"lab_c": [LAB_C, "LAB-C"],
	"lab_stores": [LAB_STORES, "LAB-STORES"],
}
## The staff rooms that stand open (furnished); the rest stay locked for the night.
const OPEN_ROOMS := ["badge", "observation", "break", "men", "women", "janitor", "equipment", "server", "lab_a", "lab_support", "research", "lab_c", "lab_stores"]


## Every staff room's Rect2, by name.
static func staff_rooms() -> Dictionary:
	var out := {}
	for k in STAFF_ROOMS:
		out[k] = STAFF_ROOMS[k][0]
	return out


## Every room, open or shut.
static func all_rooms() -> Dictionary:
	var out := rooms()
	out.merge(staff_rooms())
	return out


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


## A room's space as a box from `bottom` up `h` (players' and the Watcher's checks:
## the level tests a body's middle against it).
static func space(r: Rect2, h: float, bottom := -1.0) -> AABB:
	return AABB(Vector3(r.position.x, bottom, r.position.y), Vector3(r.size.x, h, r.size.y))


# --- Doors and doorways -----------------------------------------------------------
## Side rooms' doors: too narrow for the Watcher's navigation, so a shut side room is
## somewhere to hide.
const SIDE_DOOR := 1.0
## Each door's middle, on the floor, in the wall it's in. The doors are placed from
## these (they stand 1.15 to 1.2 m up, half their height).
const DOORS := {
	"SEC-OFFICE": Vector3(0, 0, 6),  # corridor to the office, behind the guard-PIN keypad
	"SEC-EXIT": Vector3(0, 0, -20),  # vestibule to the exit lift lobby: the way off the floor
	"SECLAB-B": Vector3(-19, 0, -12),  # Secure Lab B from the patrol corridor
	"SECLAB-B-REAR": Vector3(-29, 0, -12),  # Secure Lab B's rear door, onto the lab corridor
	"CAMERA-ROOM": Vector3(-16, 0, -27),
	"INTERVIEW": Vector3(-19, 0, -2),
	"BRIEFING": Vector3(-19, 0, -23),
	"LOCKERS": Vector3(-19, 0, -32),
	# The new rooms' doors (STAFF_ROOMS), shut until each room is furnished.
	"BADGE": Vector3(-16, 0, 1),
	"EQUIPMENT": Vector3(-16, 0, -9),
	"BREAK": Vector3(-16, 0, -18),
	"SECURITY-SYSTEMS": Vector3(-16, 0, -37),
	"OBSERVATION": Vector3(-19, 0, 3),
	"WOMEN": Vector3(-19, 0, 8),
	"MEN": Vector3(-29, 0, 8),
	"JANITOR": Vector3(-19, 0, 13),
	"LAB-A": Vector3(-32, 0, -33),
	"LAB-SUPPORT": Vector3(-32, 0, -20),
	"RESEARCH": Vector3(-32, 0, -9),
	"LAB-C": Vector3(-32, 0, 3),
	"LAB-STORES": Vector3(-32, 0, 14),
	# The office's back door, onto the back hall: shut and locked until the Watcher wakes.
	"SEC-OFFICE-BACK": Vector3(-10.6, 0, -5),
}
## Which room each door opens into.
const DOOR_ROOMS := {
	"SEC-OFFICE": "office", "SEC-EXIT": "vestibule", "SECLAB-B": "lab_b", "SECLAB-B-REAR": "lab_b",
	"CAMERA-ROOM": "camera_room", "INTERVIEW": "interview", "BRIEFING": "briefing", "LOCKERS": "lockers",
	"BADGE": "badge", "EQUIPMENT": "equipment", "BREAK": "break", "SECURITY-SYSTEMS": "server",
	"OBSERVATION": "observation", "WOMEN": "women", "MEN": "men", "JANITOR": "janitor",
	"LAB-A": "lab_a", "LAB-SUPPORT": "lab_support", "RESEARCH": "research", "LAB-C": "lab_c", "LAB-STORES": "lab_stores",
	"SEC-OFFICE-BACK": "office",
}
## The facility's own doors (FacilityDB's doors table, Level2Data): full width.
const DB_DOORS := ["SEC-OFFICE", "SEC-EXIT", "SECLAB-B", "SECLAB-B-REAR"]
## The doors in walls running east-west; every other door is in a wall running north-south.
const EW_DOORS := ["SEC-OFFICE", "SEC-EXIT"]
## The office's back door: wide enough for the Watcher, as low as the back hall. Level 2
## hangs it; it has no sign.
const BACK_DOOR := "SEC-OFFICE-BACK"
const BACK_DOOR_SIZE := Vector2(1.8, 2.2)
## Each door's sign, word for word as approved (plan/approvals/floor-22-door-signs.md),
## over the door on the side you come from.
const SIGNS := {
	"CAMERA-ROOM": "CCTV", "INTERVIEW": "INTERVIEW", "BRIEFING": "BRIEFING", "LOCKERS": "LOCKER ROOM",
	"BADGE": "BADGE OFFICE", "EQUIPMENT": "EQUIPMENT", "BREAK": "BREAK ROOM", "SECURITY-SYSTEMS": "SECURITY SYSTEMS",
	"OBSERVATION": "OBSERVATION", "WOMEN": "WOMEN", "MEN": "MEN", "JANITOR": "JANITOR",
	"LAB-A": "SECURE LAB A", "LAB-SUPPORT": "LAB SUPPORT", "RESEARCH": "RESEARCH OFFICE", "LAB-C": "SECURE LAB C",
	"LAB-STORES": "LAB STORES",
}

## Every other opening in a wall: [middle on the floor, "x" for a gap in a wall running
## east-west or "z" for one running north-south, width, height, sill]. Every room whose
## wall lies on that line builds the gap (gaps()), so two rooms side by side open onto
## each other. The doors' own gaps come from DOORS.
const OPENINGS := [
	[Vector3(2, 0, 14), "z", 1.8, 2.4, 0.0],  # arrival lobby to reception
	[Vector3(-16, 0, 13), "z", 1.6, 2.4, 0.0],  # reception to the patrol corridor
	[Vector3(7, 0, 10), "x", 1.8, 2.4, 0.0],  # arrival lobby to the booth corridor
	[Vector3(0, 0, -12.6), "x", 1.6, 2.4, 0.0],  # office to the vestibule
	[Vector3(-19, 0, -38.5), "z", 1.6, 2.4, 0.0],  # patrol corridor to the north hall
	[Vector3(-30.5, 0, -37), "x", 1.6, 2.4, 0.0],  # north hall to the lab corridor
	[Vector3(-19, 0, 16.5), "z", 1.6, 2.4, 0.0],  # patrol corridor to the south hall
	[Vector3(-30.5, 0, 15), "x", 1.6, 2.4, 0.0],  # south hall to the lab corridor
	[Vector3(-3, 0, 6), "x", 2.4, 2.2, 1.0],  # the office's window onto the corridor (Level2Glass)
	[Vector3(-11.3, 0, 6), "x", 1.0, 3.6, 2.6],  # the vent's grate, high in the corridor's north wall
	[Vector3(12, 0, 8), "z", 1.1, 1.0, 0.0],  # the corridor's low outside window, onto the ledge
	[Vector3(-4, 0, -16.3), "z", 1.0, 3.6, 2.6],  # the vent's hatch, high in the vestibule's west wall
	[Vector3(-16, 0, -5), "z", 1.8, 2.28, 0.0],  # the back hall onto the patrol corridor
	[Vector3(4, 0, -13.35), "z", 1.2, 1.0, 0.0],  # the vestibule's low window, the ledge's way back in
]


## A lift's doorway (Elevator.DOORWAY x DOOR_H) and a stair door's (Stairwell.DOOR_W x
## DOOR_H), written out so the tests can load this file without the level's scripts.
const LIFT_DOOR := Vector2(1.24, 2.1)
const STAIR_DOOR := Vector2(1.2, 2.2)


## A door's middle at height `y` (the door itself stands at half its height).
static func door_at(id: String, y: float) -> Vector3:
	return DOORS[id] + Vector3(0, y, 0)


## Every opening in `r`'s walls, as Greybox.room gaps: OPENINGS, every door in DOORS,
## and `extra` ([middle, along, width, height, sill] like OPENINGS: the lifts, the stairs).
static func gaps(r: Rect2, extra := []) -> Array:
	var all: Array = OPENINGS + extra
	for id in DOORS:
		var db: bool = id in DB_DOORS
		if id == BACK_DOOR:
			all.append([DOORS[id], "z", BACK_DOOR_SIZE.x, height("back_hall"), 0.0])
			continue
		all.append([DOORS[id], "x" if id in EW_DOORS else "z", 1.8 if db else SIDE_DOOR, 2.4 if db else 2.3, 0.0])
	var out := []
	var c := mid(r)
	for o in all:
		var at: Vector3 = o[0]
		var half: float = o[2] / 2.0
		if o[1] == "x":  # a gap in a wall running east-west: the room's north or south wall
			if at.x - half < r.position.x - 0.001 or at.x + half > r.end.x + 0.001:
				continue
			var wall := "n" if is_equal_approx(at.z, r.position.y) else ("s" if is_equal_approx(at.z, r.end.y) else "")
			if wall != "":
				out.append({"wall": wall, "at": at.x - c.x, "width": o[2], "height": o[3], "bottom": o[4]})
		else:
			if at.z - half < r.position.y - 0.001 or at.z + half > r.end.y + 0.001:
				continue
			var wall := "w" if is_equal_approx(at.x, r.position.x) else ("e" if is_equal_approx(at.x, r.end.x) else "")
			if wall != "":
				out.append({"wall": wall, "at": at.z - c.z, "width": o[2], "height": o[3], "bottom": o[4]})
	return out


# --- Named places -----------------------------------------------------------------
# name: [position, facing in degrees about +Y]. A paper's facing is Document.place's,
# a terminal's Terminal.spawn's.

const PLACES := {
	# Papers. Each moves with the wall or the furniture it's on.
	"lockdown_policy": [Vector3(2.15, 1.35, 6.11), 180.0],  # beside the office door's keypad, corridor side
	"reader_card": [Vector3(-1.6, 1.0, 9.86), 0.0],  # under the badge reader by the booth
	"shift_notice": [Vector3(-1.6, 1.72, 9.86), 0.0],  # above the badge reader
	"sign_in_sheet": [Vector3(-2.3, 1.45, 9.86), 0.0],  # on the booth wall
	"camera_card": [Vector3(-4.3, 1.5, 9.86), 0.0],  # on the booth wall
	"warden_manual": [Vector3(-5.3, 1.6, 9.86), 0.0],  # on the booth wall
	"masking_tape": [Vector3(-2.745, 1.17, 9.42), -90.0],  # on the booth monitor's east side
	"policy_card": [Vector3(-2.35, 0.905, 9.45), 180.0],  # on the booth desk
	"keyboard_tray_note": [Vector3(-3.6, 0.905, 9.22), 180.0],  # on the booth's keyboard tray
	"bezel_note": [Vector3(-2.86, 1.0, 9.255), 180.0],  # on the booth monitor's bezel
	"door_card": [Vector3(-3.55, 1.7, -19.86), 180.0],  # above the vestibule panel
	"incident_statement": [Vector3(-24.5, 0.76, -1.9), 90.0],  # on the interview table
	"night_roster": [Vector3(-28.85, 1.5, -23.0), -90.0],  # on the briefing room's whiteboard
	"lab_door_card": [Vector3(-23.2, 1.4, -5.32), 0.0],  # over Secure Lab B's bench
	# Where Teaching's paper spread (plan/floor-22/paper-spread-draft.md) moves papers to;
	# Playtest fixes moves them. Facings are for a paper on a wall (Document.place).
	"night_desk_sheet": [Vector3(-5.0, 1.45, 10.14), 180.0],  # the wall behind the night desk, under its label, facing the desk
	"badge_office_reader": [Vector3(-12.12, 1.3, 1.0), 90.0],  # the badge office's east wall, facing its door
	"badge_office_card": [Vector3(-12.14, 1.0, 1.0), 90.0],  # under that reader
	"badge_office_notice": [Vector3(-12.14, 1.72, 1.0), 90.0],  # above it
	# Terminals, keypads and things to use.
	"booth_terminal": [Vector3(-3, 0.9, 9.5), 180.0],  # on the booth desk, facing the corridor
	"badge_terminal": [Vector3(-14.0, 1.0, -2.65), 0.0],  # X2: the badge office's spare terminal, on its counter, facing the room
	"vestibule_panel": [Vector3(-2.9, 0.9, -19.4), 0.0],  # under CAM-3
	"vale_terminal": [Vector3(-24.4, 0.8, -18.2), 0.0],  # on Vale's desk in Secure Lab B
	"office_pad": [Vector3(1.3, 1.3, 6.13), 0.0],  # SEC-OFFICE's guard-PIN keypad
	"exit_pad": [Vector3(1.3, 1.3, -19.85), 0.0],  # SEC-EXIT's guard-PIN keypad
	"seal_button": [Vector3(1.3, 1.3, -20.16), 0.0],  # past SEC-EXIT: shuts and locks it
	"breaker_box": [Vector3(-3.87, 1.3, -13.55), 90.0],  # the vestibule's west wall, under the vent
	"answering_machine": [Vector3(8.5, 0.85, 3.0), 0.0],  # on the office's night desk
	"spare_walkies": [Vector3(9.2, 0.9, 2.75), 0.0],  # beside it
	"key_box": [Vector3(11.75, 1.4, 16.6), -90.0],  # the break-glass screwdrivers, on the arrival lobby's east wall by the car
	"crate": [Vector3(-11.3, 0, 6.6), 0.0],  # under the vent's grate
	# Hiding places (the floor under each, its open side's facing; watcher.md's 12 m rule).
	"badge_counter": [Vector3(-13.4, 0, -2.6), 180.0],  # the badge office's counter, its kneehole facing the room
	"booth_cupboard": [Vector3(-6.6, 0, 9.59), 0.0],  # a tall supply cupboard on the booth corridor's south wall, west of the booth, doors north
	"vestibule_cupboard": [Vector3(-3.59, 0, -17.6), -90.0],  # a tall supply cupboard on the vestibule's west wall, doors east
	"stores_cabinet": [Vector3(-36.5, 0, 10.41), 180.0],  # the lab stores' flammables cabinet on its north wall, doors south
	"vent_grate": [Vector3(-11.3, 3.1, 6.05), 0.0],  # the corridor end of the duct, screwed shut (a north wall)
	"vent_hatch": [Vector3(-3.95, 3.1, -16.3), 90.0],  # the vestibule end, hinged (a west wall)
	# Glass.
	"office_glass": [Vector3(-3, 2.1, 6), 0.0],  # the office's window onto the corridor
	"ledge_glass": [Vector3(12.0, 0.5, 8.0), 90.0],  # the corridor's low outside window, onto the ledge
	"vestibule_glass": [Vector3(4.0, 0.5, -13.35), 90.0],  # the ledge's way back in
	"key_glass": [Vector3(11.71, 1.4, 16.6), -90.0],  # the key box's glass
	# Lifts and stairs.
	"arrival_lift": [Vector3(12, 0, 14), 90.0],  # the car up from floor 14, opening west into the arrival lobby
	"exit_lift": [Vector3(0, 0, -32), 180.0],  # dead tonight
	"stair_1": [Vector3(6, 0, -26), -90.0],  # the stairwell door, down to 18
	# Where players start and get up again.
	"spawn": [Vector3(13.2, 0.1, 14), 90.0],  # in the arrival car, facing out
	"vestibule_respawn": [Vector3(0, 0.1, -18.8), 0.0],  # the checkpoint past the office
	"lab_respawn": [Vector3(-23.2, 0.1, -7.4), 0.0],  # inside Secure Lab B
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


# --- Today's furniture, carried into the rebuild ----------------------------------
## The kept rooms as they were before the rebuild, and the rooms they became. The shell
## carries their furniture into the bigger rooms (carry); each room's own PR furnishes it
## properly, and its entry here goes once nothing calls carry for it any more.
const WAS := {
	"landing": [Rect2(2.5, 6, 3, 4), LANDING], "office": [Rect2(-6, -8, 12, 10), OFFICE],
	"vestibule": [Rect2(-2.5, -12, 5, 4), VESTIBULE], "exit_lobby": [Rect2(-2, -17, 4, 5), EXIT_LOBBY],
	"reception": [Rect2(-8, 6, 10.5, 4), RECEPTION], "interview": [Rect2(-16, 4, 6, 4), INTERVIEW],
	"briefing": [Rect2(-16, -10, 6, 6), BRIEFING], "lockers": [Rect2(-16, -16, 6, 6), LOCKERS],
	"lab_b": [Rect2(-16, -4, 6, 8), LAB_B], "camera_room": [Rect2(-7.8, -20, 4.8, 5), CAMERA_ROOM],
}
## The booth corridor kept its booth where it was along its south wall: everything in it
## moved south with that wall.
const CORRIDOR_WAS := Rect2(-6, 2, 12, 4)
const CORRIDOR_SHIFT := Vector3(0, 0, 4)


## Where a point in one of today's rooms goes in the rebuild: things against a wall stay
## that far from it, and things in the middle stay in the middle.
static func carry(v: Vector3) -> Vector3:
	if CORRIDOR_WAS.has_point(Vector2(v.x, v.z)):
		return v + CORRIDOR_SHIFT
	for k in WAS:
		var old: Rect2 = WAS[k][0]
		if old.has_point(Vector2(v.x, v.z)):
			var now: Rect2 = WAS[k][1]
			return Vector3(_carry_axis(v.x, old.position.x, old.size.x, now.position.x, now.size.x), v.y,
				_carry_axis(v.z, old.position.y, old.size.y, now.position.y, now.size.y))
	return v


static func _carry_axis(v: float, lo: float, size: float, now_lo: float, now_size: float) -> float:
	var c := lo + size / 2.0
	if v < c - 0.5:
		return v + (now_lo - lo)
	if v > c + 0.5:
		return v + (now_lo + now_size) - (lo + size)
	return v + (now_lo + now_size / 2.0) - c


# --- The vent and the ledge -------------------------------------------------------
## The vent: from the grate high in the booth corridor's north wall, north up the
## chase between the guards' rooms and the office, east along the band between the
## break room and the office, then south-west down the chase beside the vestibule to
## its hatch. Each leg: [one end, the other end], the middle of the duct's floor
## (VENT_FLOOR up, clear over the back hall), 1.0 m wide inside, 1.5 m tall inside.
const VENT_FLOOR := 2.6
const VENT_LEGS := [
	[Vector3(-11.3, 2.6, 5.9), Vector3(-11.3, 2.6, -13.8)],
	[Vector3(-11.8, 2.6, -13.3), Vector3(-4.5, 2.6, -13.3)],
	[Vector3(-5.0, 2.6, -12.8), Vector3(-5.0, 2.6, -16.8)],
]
## The ledge: half a metre of concrete outside the corridor's window, north along the
## office's east wall, then west along its north wall into the setback, to a landing by
## the vestibule's window. Each run: [from, to, out from the wall].
const LEDGE := [
	[Vector3(12.1, 0, 8.55), Vector3(12.1, 0, -13.15), Vector3(1, 0, 0)],
	[Vector3(12.55, 0, -12.7), Vector3(5.1, 0, -12.7), Vector3(0, 0, -1)],
]
const LEDGE_LANDING := Vector3(4.6, -0.1, -13.45)

# --- The cameras and the Watcher --------------------------------------------------
## Where each camera can see, as boxes in Level 2's space. Only working cameras hold
## the Watcher. CAM-3 only watches the vestibule's panel corner, so the Watcher can
## still come through the vestibule after players on the main route.
const CAM_ZONES := {
	"CAM-2": [AABB(Vector3(-10.6, -1, -12.6), Vector3(22.6, 6, 18.6))],
	"CAM-3": [AABB(Vector3(-4, -1, -20), Vector3(3.7, 6, 3.4))],
	"CAM-5": [AABB(Vector3(12.1, -3, -13.2), Vector3(0.6, 8, 21.8)), AABB(Vector3(4.1, -3, -14.2), Vector3(8.5, 8, 1.6))],
}
## The camera housings, with a red light while they run.
const CAMERA_BOXES := [Vector3(11.7, 3.0, 5.7), Vector3(3.7, 3.0, -12.9)]
## Where the Watcher stands as players get closer to the PIN: out of sight behind the
## gear lockers, then mid-office, then at the window staring out. [where, facing toward].
const STAGES := {
	"hidden": [Vector3(10.3, 0, -11.8), Vector3(10.3, 0, -3.3)],
	"near": [Vector3(-6.1, 0, -3.8), Vector3(-3, 0, 8)],
	"window": [Vector3(-3, 0, 5.2), Vector3(-3, 0, 9)],
}
## Where the Watcher goes back to when the crew restarts at the vestibule: the corridor
## by the booth, looking toward the vestibule.
const WATCHER_RESET := [Vector3(-4.5, 0, 8.5), Vector3(0, 0, -16.3)]

# --- Rourke's walks ---------------------------------------------------------------
## Where Rourke stands in the arrival car, and his walk from it to Secure Lab B's door,
## in legs of 10 m or less (his straight walks give up after a few seconds).
const ROURKE_START := Vector3(13.4, 0, 13.2)
const LEAD_PATH := [Vector3(11.5, 0, 14), Vector3(2, 0, 14), Vector3(-7, 0, 14), Vector3(-15, 0, 13),
	Vector3(-17.5, 0, 13), Vector3(-17.5, 0, 4), Vector3(-17.5, 0, -5), Vector3(-17.5, 0, -13.8)]
const AT_LAB_DOOR := Vector3(-17.5, 0, -13.8)
## Inside the lab, by Vale's coat; and just outside its door again.
const BY_COAT := Vector3(-27.6, 0, -17.0)
const OUTSIDE_LAB := Vector3(-17.5, 0, -13.4)
## His way round to the lab's rear door (by the north hall), and the two sides of it.
const ROUND_BACK := [Vector3(-17.5, 0, -22), Vector3(-17.5, 0, -30), Vector3(-17.5, 0, -38.5), Vector3(-25, 0, -38.5),
	Vector3(-30.5, 0, -38.5), Vector3(-30.5, 0, -30), Vector3(-30.5, 0, -21), Vector3(-30.5, 0, -12)]
const BEHIND_REAR := Vector3(-30.5, 0, -12)
const INSIDE_REAR := Vector3(-28, 0, -12)


# --- What stays on floor 22 -------------------------------------------------------
## What floor 22 hands out stays on floor 22 (as floor 14's does, ServerFloor.
## LEAVE_ON_14): the badge office terminal's keyboard and power cord (X2) and the lab
## wing's fuses (X3) are this floor's, and floor 18 is built on finding its own. The
## break-glass screwdrivers go on: floor G's way out needs the crew to carry one down.
const LEAVE_ON_22 := ["keyboard", "power_cord", "fuse"]


## Whoever carries floor 22's gear off the floor leaves it behind (run it on every
## machine: each drops its own player's).
static func leave_gear(inventory: Inventory) -> void:
	if inventory == null:
		return
	for item in LEAVE_ON_22:
		while inventory.has(item):
			inventory.remove(item)
