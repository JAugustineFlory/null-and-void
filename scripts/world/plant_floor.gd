class_name PlantFloor
extends RefCounted
## Floor 10, the Power Plant (Level 4): every room as one Rect2, every doorway, and
## every named place on the floor (the breaker panel, the desks and their terminals,
## the papers, the gantry, the Custodian's cradle, the lights). Level 4, DressLevel4
## and the tests place things from here, so a room that moves takes what's in it
## along. Floor G's way out, which Level 4 also builds, is GroundFloor's, not this.
##
## Coordinates are Level 4's own: x east, z south (north is -Z). A room is
## Rect2(its west wall's x, its north wall's z, how wide east, how deep south).
## The rebuild (plan/floor-10/c1-v2.md) changes the numbers here.

# --- The rooms --------------------------------------------------------------------

## The lift lobby: the dead lifts on its south wall, a stair door either side.
const LOBBY := Rect2(-4, 4, 8, 4)
## The switchgear hall: the breaker panel down its west wall, the gantry's rail
## along its north wall, the maintenance desk and the workshop.
const HALL := Rect2(-10, -10, 20, 14)
## The door and lift control room, behind the hall's north wall.
const CTRL := Rect2(2, -18, 8, 8)
## The Custodian's charging bay, beside the control room.
const BAY := Rect2(-10, -18, 10, 8)
## Each room's height, floor to ceiling.
const HEIGHTS := {"lobby": 3.2, "hall": 6.0, "ctrl": 5.4, "bay": 3.5}


## Every room on the floor by name, for sweeps and tests.
static func rooms() -> Dictionary:
	return {"lobby": LOBBY, "hall": HALL, "ctrl": CTRL, "bay": BAY}


## A room's height.
static func height(name: String) -> float:
	return HEIGHTS[name]


## The middle of a room's floor (at height `y`).
static func mid(r: Rect2, y := 0.0) -> Vector3:
	return Vector3(r.position.x + r.size.x / 2.0, y, r.position.y + r.size.y / 2.0)


## A room's box for Greybox.room: its size, `h` high.
static func box_size(r: Rect2, h: float) -> Vector3:
	return Vector3(r.size.x, h, r.size.y)


## A room's box from the floor (y -0.5) up to `top`, shrunk by `inset` on every side
## (DressLevel4's material zones stop short of the walls a room shares).
static func zone(r: Rect2, top: float, inset := 0.1) -> AABB:
	return AABB(Vector3(r.position.x + inset, -0.5, r.position.y + inset), Vector3(r.size.x - 2 * inset, top + 0.5, r.size.y - 2 * inset))


## The z of a room's north (-Z) and south (+Z) walls, and the x of its west and east.
static func north(r: Rect2) -> float:
	return r.position.y


static func south(r: Rect2) -> float:
	return r.position.y + r.size.y


static func west(r: Rect2) -> float:
	return r.position.x


static func east(r: Rect2) -> float:
	return r.position.x + r.size.x


# --- Doorways -----------------------------------------------------------------------
# Each room's openings, by wall, as [wall, where along it (x for n/s, z for e/w, in
# level space), width, height] and, for an opening up a wall, its sill's height
# (the gantry's access panel). Greybox.room's gaps and ArtDress.skirting come from
# these, so a doorway moves with its number here. A doorway two rooms share is
# listed in both.

## A stair door's gap (Stairwell.DOOR_W x DOOR_H; written out so the tests can load
## this file without the level's scripts).
const STAIR_DOOR := Vector2(1.2, 2.2)

## The stairs, where they meet the lobby's walls: in from 18 (west), down to G (east).
const STAIR_IN_AT := Vector3(-4, 0, 6)
const STAIR_IN_YAW := 90.0
const STAIR_OUT_AT := Vector3(4, 0, 6)
const STAIR_OUT_YAW := -90.0
## The control room's and the bay's doors, in the hall's north wall (their middles).
const CTRL_DOOR_AT := Vector3(6, 1.2, -10)
const CTRL_DOOR_SIZE := Vector3(1.6, 2.4, 0.12)
const BAY_DOOR_AT := Vector3(-5, 1.4, -10)
const BAY_DOOR_SIZE := Vector3(3.0, 2.8, 0.12)
## The gantry's access panel, high in the same wall, into the control room (its
## middle). Crouch-high: you duck through it.
const HATCH_AT := Vector3(8.5, 4.35, -10)
const HATCH_SIZE := Vector3(1.0, 1.4, 0.12)

const DOORWAYS := {
	"lobby": [["n", 0.0, 2.4, 2.4], ["w", STAIR_IN_AT.z, STAIR_DOOR.x, STAIR_DOOR.y], ["e", STAIR_OUT_AT.z, STAIR_DOOR.x, STAIR_DOOR.y]],
	"hall": [["s", 0.0, 2.4, 2.4], ["n", CTRL_DOOR_AT.x, CTRL_DOOR_SIZE.x, CTRL_DOOR_SIZE.y], ["n", BAY_DOOR_AT.x, BAY_DOOR_SIZE.x, BAY_DOOR_SIZE.y],
		["n", HATCH_AT.x, HATCH_SIZE.x, HATCH_AT.y + HATCH_SIZE.y / 2, HATCH_AT.y - HATCH_SIZE.y / 2]],
	"ctrl": [["s", CTRL_DOOR_AT.x, CTRL_DOOR_SIZE.x, CTRL_DOOR_SIZE.y],
		["s", HATCH_AT.x, HATCH_SIZE.x, HATCH_AT.y + HATCH_SIZE.y / 2, HATCH_AT.y - HATCH_SIZE.y / 2]],
	"bay": [["s", BAY_DOOR_AT.x, BAY_DOOR_SIZE.x, BAY_DOOR_SIZE.y]],
}


## A room's openings as Greybox.room gaps (each one's "at" from the room's middle).
static func gaps(name: String) -> Array:
	var c := mid(rooms()[name])
	var out := []
	for d in DOORWAYS[name]:
		var along: float = d[1] - (c.x if d[0] == "n" or d[0] == "s" else c.z)
		var g := {"wall": d[0], "at": along, "width": d[2], "height": d[3]}
		if d.size() > 4:
			g["bottom"] = d[4]
		out.append(g)
	return out


## A room's openings down to the floor, for ArtDress.skirting (a high panel leaves
## the skirting whole).
static func floor_gaps(name: String) -> Array:
	return gaps(name).filter(func(g): return not g.has("bottom"))


# --- Named places -------------------------------------------------------------------
# name: [position, facing in degrees about +Y]. A paper's facing is Document.place's,
# a label's Greybox.label's; a block's position is its middle (Greybox.box).

const PLACES := {
	# The lift lobby.
	"floor_sign": [Vector3(0, 2.75, 4.12), 0.0],
	"stair_notice": [STAIR_OUT_AT + Vector3(-0.12, 1.75, 0.9), 90.0],
	# The hall: its sign over the way in, the breaker panel and its lockout card.
	"hall_sign": [Vector3(0, 3.6, 3.88), 180.0],
	"panel_back": [Vector3(-9.7, 1.9, -4.75), 0.0],
	"panel_title": [Vector3(-9.6, 3.45, -4.75), 90.0],
	"lockout_card": [Vector3(-9.6, 1.6, -0.4), -90.0],
	# The plant maintenance desk, facing the panel's end, and what's on it.
	"maint_desk": [Vector3(-6, 0.5, 1.6), 0.0],
	"maint_terminal": [Vector3(-6.5, 1.0, 1.6), 0.0],
	"policy_card": [Vector3(-7.0, 1.002, 1.75), 0.0],  # P5
	"bezel_note": [Vector3(-6.78, 1.12, 1.62), 0.0],  # W4
	"work_order": [Vector3(-5.3, 1.0, 1.6), 0.0],
	# The transformer cage in the south-east corner, and its warning.
	"transformer": [Vector3(7.5, 1.2, 1.5), 0.0],
	"transformer_warning": [Vector3(7.5, 2.0, -0.02), 180.0],
	# The workshop on the hall's east wall: bench, pegboard, the engineer's sticky (U69).
	"workshop": [Vector3(9.55, 0, -6.5), 0.0],
	"workshop_pegboard": [Vector3(9.87, 1.65, -6.5), 0.0],
	"engineers_sticky": [Vector3(9.84, 1.7, -6.2), -90.0],
	# The control room: its signs, the manual release, the controller's desk.
	"ctrl_label": [Vector3(6, 2.75, -9.88), 0.0],
	"ctrl_sign": [Vector3(7.3, 1.5, -9.88), 180.0],
	"manual_release": [Vector3(4.9, 1.2, -10.2), 0.0],
	"control_desk": [Vector3(6, 0.5, -16.6), 0.0],
	"controller": [Vector3(5.4, 1.0, -16.6), 0.0],
	"contractor_clipboard": [Vector3(6.6, 1.0, -16.6), 0.0],
	# The clock over the door, on the room's side: the label, and its face to read (U24).
	"clock": [Vector3(6, 2.75, -10.12), 180.0],
	"clock_face": [Vector3(6, 2.75, -10.1), 0.0],
	# The corkboard by the desk, and the shift's papers on it.
	"corkboard": [Vector3(7.9, 1.6, -17.92), 0.0],
	"facilities_notice": [Vector3(7.85, 1.6, -17.88), 180.0],
	"shift_roster": [Vector3(7.3, 1.8, -17.88), 180.0],
	"early_warning": [Vector3(8.45, 1.55, -17.88), 0.0],
	# Facilities' loaner cart of decks, on the floor in the north-west corner.
	"deck_cart": [Vector3(3.0, 0, -17.35), 0.0],
	# The charging bay: its signs, the cradle and charger, the bay's own panel.
	"bay_label": [Vector3(-5, 3.1, -9.88), 0.0],
	"bay_sign": [Vector3(-3, 1.5, -9.88), 180.0],
	"cradle": [Vector3(-5, 0.2, -17.2), 0.0],
	"charger": [Vector3(-5, 1.6, -17.8), 0.0],
	"bay_desk": [Vector3(-1.2, 0.5, -11.2), 0.0],
	"bay_terminal": [Vector3(-1.2, 1.0, -11.2), 0.0],
	# The night guard it took on Tuesday, behind the cradle, with his note.
	"night_guard": [Vector3(-8.6, 0.15, -16.6), 0.0],
	"night_guard_head": [Vector3(-8.6, 0.2, -15.6), 0.0],
	"guards_warning": [Vector3(-8.2, 0.31, -16.4), 0.0],
	# The Custodian's cradle: where it rests, and where it drags people.
	"custodian_home": [Vector3(-5, 0, -15.8), 0.0],
}

## The lifts' doors on the lobby's south wall (their x), and the wall's face.
const LIFT_X := [-1.5, 1.5]
const LIFT_Z := 7.88
## The breaker panel: boxes along the hall's west wall, two rows of six (level space).
const PANEL_X := -9.85
const PANEL_Z0 := -7.5
const PANEL_PITCH := 1.1
## The cable trays over the hall (their z), clear of the gantry along the north wall.
const CABLE_TRAY_Z := [-6.5, -1.0]
## The lift controller cabinets along the control room's east wall (their z).
const LIFT_CONTROLLER_X := 9.5
const LIFT_CONTROLLER_Z := [-16.5, -14.5, -12.5]
const DECK_CART_SIZE := Vector3(1.2, 0.9, 0.6)

## The gantry arm: its rail along the hall's north wall. Bay positions west to east
## (level space x); the bays are numbered from one end or the other (seeded), so
## the access panel over the east end is bay 4 or bay 1.
const GANTRY_X := [-8.5, -1.5, 3.0, 8.5]
const GANTRY_Z := -9.3
## The platform's top, lowered (a step up) and raised (level with the panel's sill).
const GANTRY_LOW := 0.3
const GANTRY_HIGH := 3.65
## The rail's middle, and the bays' plates on the wall under it (their height).
const GANTRY_RAIL := Vector3(0, 5.85, GANTRY_Z)
const GANTRY_PLATE_Y := 3.0
## Where a paper or plate on the hall's north wall hangs (its z, just off the wall).
const NORTH_WALL_Z := -9.88

## The floor's lights, by their row in the `lights` table: [middle, range].
const LIGHTS := {
	"L10-LOBBY": [[Vector3(0, 3.2, 6), 6.0]],
	"L10-HALL": [[Vector3(-5, 6.0, -7), 9.0], [Vector3(5, 6.0, -7), 9.0], [Vector3(-5, 6.0, 0), 9.0], [Vector3(5, 6.0, 0), 9.0]],
	"L10-CTRL": [[Vector3(6, 5.4, -14), 7.0]],
	"L10-BAY": [[Vector3(-5, 3.5, -14), 7.0]],
}


## A named place's position.
static func at(place: String) -> Vector3:
	return PLACES[place][0]


## A named place's facing, in degrees about +Y.
static func yaw(place: String) -> float:
	return PLACES[place][1]


## Which room a point (level space) is in, or "" if none.
static func room_of(p: Vector3) -> String:
	for k in rooms():
		if (rooms()[k] as Rect2).has_point(Vector2(p.x, p.z)):
			return k
	return ""
