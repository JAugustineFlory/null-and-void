class_name PlantFloor
extends RefCounted
## Floor 10, the Power Plant (Level 4), rebuilt as layout C1 v2 (Augustine,
## 2026-12-23; plan/floor-10/c1-v2.md): the engineers' labs in process order off the
## switchgear hall, Design to the demonstration room, jigsaw-shaped, with dead-end
## side rooms. Every room is a set of rectangles on a 1 m grid (a room may change
## height from one rectangle to the next), every doorway sits on a grid line, and
## every named place on the floor (the breaker panel, the desks and terminals, the
## papers, the gantry, the Custodian's cradle, the lights) is here. Level 4 builds
## the rooms with GridShell; Level 4, DressLevel4 and the tests place things from
## here. Floor G's way out, which Level 4 also builds, is GroundFloor's, not this.
##
## Coordinates are Level 4's own: x east, z south (north is -Z). The Custodian's
## passages (TUNNELS) are solid wall mass for now: the shell leaves room for them.

# --- The rooms --------------------------------------------------------------------

## Each room's rectangles as [west x, north z, east x, south z, height], painted in
## this order (a later room takes the cells it covers from an earlier one).
const ROOMS := [
	["lobby", [[-8, 6, 8, 18, 3.6], [8, 4, 14, 8, 3.6], [-4, 2, 4, 6, 3.6]]],
	["demo", [[18, -2, 32, 20, 6.0], [14, 4, 18, 20, 6.0]]],
	["battery", [[14, -2, 18, 4, 3.2]]],
	["bay", [[16, -22, 32, -2, 4.5], [14, -16, 16, -2, 4.5]]],
	["test", [[18, -44, 32, -22, 6.0], [26, -22, 32, -16, 6.0]]],
	["assembly", [[-12, -44, 18, -26, 9.0], [-4, -26, 10, -20, 9.0]]],
	["paint", [[10, -26, 16, -20, 3.2]]],
	["cut", [[-32, -44, -12, -30, 6.0], [-32, -30, -20, -14, 6.0]]],
	["scrap", [[-20, -30, -14, -22, 3.2]]],
	["materials", [[-20, -22, -14, -16, 3.2]]],
	["model", [[-10, -26, -4, -20, 3.2]]],
	["crib", [[-32, -14, -24, -8, 3.2]]],
	["hall", [[-32, -2, -14, 18, 6.0], [-24, -14, -14, -2, 6.0]]],
	## The hallway from the lift lobby to the switchgear hall, north of STAIR 1's shaft.
	["hallway", [[-14, 6, -8, 8, 3.6]]],
	## The way in: a passage-sized stub from the panel in STAIR 1's landing wall, west
	## behind the stairwell to the hall (passages v3). Not part of the web.
	["stub", [[-14, 9, -8, 11, 2.8]]],
	["print", [[-32, -8, -24, -2, 3.2]]],
	## Design, in the middle: its tongue west to the switchgear hall's door (and the
	## short vestibule through the old seam), and the corridor to the materials store.
	["design", [[-10, -18, 4, 2, 6.0], [-12, -16, -10, -6, 6.0], [4, -10, 8, -2, 6.0], [-14, -12, -12, -10, 6.0], [-14, -18, -10, -16, 6.0]]],
	["men", [[4, -18, 12, -15, 3.2]]],
	["women", [[4, -15, 12, -12, 3.2]]],
	["kitchen", [[8, -12, 12, -6, 3.2]]],
	["lockers", [[8, -6, 12, -2, 3.2]]],
	["office", [[4, -2, 12, 2, 3.2]]],
	## Door and lift control: the demonstration room's booth.
	["booth", [[20, 0, 28, 8, 5.4]]],
]
## The Custodian's passages, a web that all leads to its bay: [west x, north z,
## east x, south z]. Each is a 2 m cavity for a 1.6 x 2.8 m passage; until the
## passages are built they're solid, so no room takes these cells.
const TUNNELS := [
	[16, -44, 18, -24], [16, -24, 24, -22],  # north spoke: assembly/test seam, into the bay
	[-12, -20, 14, -18],  # west spoke: along Design's north wall, under assembly
	[12, -20, 14, 4],  # the bay's west feeder
	[-12, -44, -10, -20],  # north-west spoke: cut shop/assembly seam
	[-32, -32, -12, -30],  # a thread across the cut shop
	[-32, -30, -30, 18],  # the west skin thread
	[-14, -6, -12, 4],  # what's left of the Design/hall seam, where the thread over Design comes down
	[-14, 2, 12, 4],  # the lobby spoke
	[30, -2, 32, 20],  # south-east spoke, behind the demo room
]

## The main part of the rooms the old tests and the dressing name: the lift lobby,
## the switchgear hall, door and lift control (the booth) and the charging bay.
const LOBBY := Rect2(-8, 6, 16, 12)
const HALL := Rect2(-32, -2, 18, 20)
const CTRL := Rect2(20, 0, 8, 8)
const BAY := Rect2(16, -22, 10, 20)

static var _cells := {}
static var _heights := {}


## Every cell (its north-west corner) that's in a room, and the room it's in.
static func cells() -> Dictionary:
	if _cells.is_empty():
		for spec in ROOMS:
			for r in spec[1]:
				for x in range(r[0], r[2]):
					for z in range(r[1], r[3]):
						_cells[Vector2i(x, z)] = spec[0]
						_heights[Vector2i(x, z)] = float(r[4])
		for t in TUNNELS:
			for x in range(t[0], t[2]):
				for z in range(t[1], t[3]):
					_cells.erase(Vector2i(x, z))
					_heights.erase(Vector2i(x, z))
	return _cells


## The room a cell is in, or "" for wall mass, a passage or a stairwell.
static func room_at(c: Vector2i) -> String:
	return cells().get(c, "")


## How high a cell's ceiling is (0 outside the rooms).
static func height_at(c: Vector2i) -> float:
	cells()
	return _heights.get(c, 0.0)


## Every cell's ceiling height.
static func heights() -> Dictionary:
	cells()
	return _heights


## Every room's name.
static func room_names() -> Array:
	return ROOMS.map(func(spec): return spec[0])


## A room's rectangles (Rect2s), as painted (a later room may have taken some cells).
static func rects(name: String) -> Array:
	for spec in ROOMS:
		if spec[0] == name:
			return spec[1].map(func(r): return Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]))
	return []


## Every room by name: its main rectangle (the first), for sweeps and tests.
static func rooms() -> Dictionary:
	var out := {}
	for spec in ROOMS:
		out[spec[0]] = rects(spec[0])[0]
	return out


## A room's tallest ceiling.
static func height(name: String) -> float:
	for spec in ROOMS:
		if spec[0] == name:
			return spec[1].map(func(r): return float(r[4])).max()
	return 0.0


## Which room a point (level space) is in, or "" if none.
static func room_of(p: Vector3) -> String:
	return room_at(Vector2i(floori(p.x), floori(p.z)))


## The middle of a rectangle's floor (at height `y`).
static func mid(r: Rect2, y := 0.0) -> Vector3:
	return Vector3(r.position.x + r.size.x / 2.0, y, r.position.y + r.size.y / 2.0)


## A rectangle's box: its size, `h` high.
static func box_size(r: Rect2, h: float) -> Vector3:
	return Vector3(r.size.x, h, r.size.y)


## A rectangle's box from the floor (y -0.5) up to `top`, shrunk by `inset` on every
## side (DressLevel4's material zones stop short of the walls).
static func zone(r: Rect2, top: float, inset := 0.1) -> AABB:
	return AABB(Vector3(r.position.x + inset, -0.5, r.position.y + inset), Vector3(r.size.x - 2 * inset, top + 0.5, r.size.y - 2 * inset))


## Every rectangle of a room as a zone up to its own ceiling (DressLevel4's reskins).
static func zones(name: String) -> Array:
	var out := []
	for spec in ROOMS:
		if spec[0] == name:
			for r in spec[1]:
				out.append(zone(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), float(r[4]) + 0.4))
	return out


# --- Doorways -----------------------------------------------------------------------
# Each doorway joins two rooms (or one room to a stairwell) across a grid line, or
# across a passage's cavity between two lines: "axis" is the way the wall runs ("x"
# for a wall along x, at z = line), "at" is where along it the doorway's middle is,
# "line" the wall's line, or the cavity's two lines. "kind":
#   open    a doorway with no leaf ("bottom" a sill: the test cell's high door)
#   door    a leaf Level 4 hangs, locked for now
#   process a lab's door: a leaf Level 4 hangs, bolted until the job reaches its stage
#   db      a leaf in the building's doors table (add_door), "id" its row
#   stair   STAIR 1's door (Stairwell.build hangs it)
#   hatch   the gantry's access panel, high in the wall ("bottom" its sill)
#   panel   the way in's panel (WayInPanel, in STAIR 1's landing wall: Level 4 hangs it)

## A stair door's gap (Stairwell.DOOR_W x DOOR_H; written out so the tests can load
## this file without the level's scripts).
const STAIR_DOOR := Vector2(1.2, 2.2)

## The stairs, where they meet the lobby's walls: in from 18 (west), down to G (east).
const STAIR_IN_AT := Vector3(-8, 0, 13)
const STAIR_IN_YAW := 90.0
const STAIR_OUT_AT := Vector3(8, 0, 13)
const STAIR_OUT_YAW := -90.0
## The way in: the gap in STAIR 1's landing wall (its +x wall, north here), from
## z_from back to z_to in the stairwell's space, and its height; the panel in it.
const WAY_IN_GAP := Vector2(-0.2, -1.9)
const WAY_IN_H := 2.4
const WAY_IN_PANEL := Vector3(1.66, 2.38, 0.08)
## Door and lift control's door (the booth's, in the demonstration room) and the
## charging bay's roll-up door into the demonstration room (their middles).
const CTRL_DOOR_AT := Vector3(24, 1.2, 8)
const CTRL_DOOR_SIZE := Vector3(1.6, 2.4, 0.12)
const BAY_DOOR_AT := Vector3(20, 1.4, -2)
const BAY_DOOR_SIZE := Vector3(3.0, 2.8, 0.12)
## The gantry's access panel, high in the booth's wall (its middle). Crouch-high:
## you duck through it.
const HATCH_AT := Vector3(26.5, 4.35, 8)
const HATCH_SIZE := Vector3(1.0, 1.4, 0.12)
## The test cell's high door off assembly: its sill over assembly's floor and its middle.
const HIGH_SILL := 3.5
const HIGH_DOOR_Z := -34.0
## The bosses' door, the executive entrance (its middle and size).
const EXEC_DOOR_AT := Vector3(14, 1.2, 6)
const EXEC_DOOR_SIZE := Vector3(0.12, 2.4, 2.0)
## Each lab's door, and the stage the job must reach for it to open (Level4Labs.STAGES:
## 1 is the cut shop, 4 staging). Design's opens with the power; assembly's with the
## guard.
const PROCESS_STAGE := {"design_materials": 1, "hall_cut": 2, "test_bay": 4, "bay_demo": 4}

const DOORWAYS := [
	## The lobby's nook door into Design: bolted until the power is back (passages v3).
	{"name": "lobby_design", "rooms": ["lobby", "design"], "axis": "x", "at": 0.0, "line": [2.0, 4.0], "width": 3.0, "height": 2.4, "kind": "process", "leaf_line": 2.0},
	## The hallway: the lobby to the switchgear hall, the crew's start.
	{"name": "lobby_hallway", "rooms": ["lobby", "hallway"], "axis": "z", "at": 7.0, "line": [-8.0], "width": 1.6, "height": 2.4, "kind": "open"},
	{"name": "hallway_hall", "rooms": ["hallway", "hall"], "axis": "z", "at": 7.0, "line": [-14.0], "width": 1.6, "height": 2.4, "kind": "open"},
	## The way in: the stub's mouth in the hall, and its end at the landing's panel.
	{"name": "stub_hall", "rooms": ["stub", "hall"], "axis": "z", "at": 10.0, "line": [-14.0], "width": 1.8, "height": 2.6, "kind": "open"},
	{"name": "stub_landing", "rooms": ["stub"], "axis": "x", "at": -9.0, "line": [11.0], "width": 1.8, "height": 2.4, "kind": "panel"},
	{"name": "stair_in", "rooms": ["lobby"], "axis": "z", "at": STAIR_IN_AT.z, "line": [STAIR_IN_AT.x], "width": STAIR_DOOR.x, "height": STAIR_DOOR.y, "kind": "stair"},
	{"name": "stair_out", "rooms": ["lobby"], "axis": "z", "at": STAIR_OUT_AT.z, "line": [STAIR_OUT_AT.x], "width": STAIR_DOOR.x, "height": STAIR_DOOR.y, "kind": "stair"},
	## The bosses' own way into the demonstration room: shut at night (its row's
	## actuator has a fault until the lockdown seals it; that comes with the cut-off).
	{"name": "executive", "rooms": ["lobby", "demo"], "axis": "z", "at": 6.0, "line": [14.0], "width": 2.0, "height": 2.4, "kind": "db", "id": "EXEC-10"},
	## The order is forced (passages v3): the hall, Design, the materials store, the cut shop.
	{"name": "hall_design", "rooms": ["hall", "design"], "axis": "z", "at": -11.0, "line": [-14.0], "width": 2.0, "height": 2.4, "kind": "process"},
	{"name": "design_materials", "rooms": ["design", "materials"], "axis": "z", "at": -17.0, "line": [-14.0], "width": 1.6, "height": 2.4, "kind": "process"},
	## The hall's own door to the cut shop opens late, with the guard closed: the way home.
	{"name": "hall_cut", "rooms": ["hall", "cut"], "axis": "x", "at": -22.0, "line": [-14.0], "width": 2.0, "height": 2.4, "kind": "process"},
	{"name": "hall_print", "rooms": ["hall", "print"], "axis": "z", "at": -5.0, "line": [-24.0], "width": 1.0, "height": 2.3, "kind": "door"},
	{"name": "cut_crib", "rooms": ["cut", "crib"], "axis": "x", "at": -28.0, "line": [-14.0], "width": 1.2, "height": 2.3, "kind": "door"},
	{"name": "cut_scrap", "rooms": ["cut", "scrap"], "axis": "z", "at": -26.0, "line": [-20.0], "width": 1.2, "height": 2.3, "kind": "door"},
	## The materials store's door on to the cut shop: the crew's way on from Design.
	{"name": "cut_materials", "rooms": ["cut", "materials"], "axis": "z", "at": -19.0, "line": [-20.0], "width": 1.2, "height": 2.3, "kind": "open"},
	{"name": "cut_inner", "rooms": ["cut", "cut"], "axis": "x", "at": -25.0, "line": [-30.0, -32.0], "width": 2.6, "height": 2.4, "kind": "open"},
	{"name": "cut_assembly", "rooms": ["cut", "assembly"], "axis": "z", "at": -37.0, "line": [-12.0, -10.0], "width": 2.4, "height": 2.4, "kind": "process", "leaf_line": -10.0},
	{"name": "assembly_model", "rooms": ["assembly", "model"], "axis": "x", "at": -7.0, "line": [-26.0], "width": 1.2, "height": 2.3, "kind": "door"},
	{"name": "assembly_paint", "rooms": ["assembly", "paint"], "axis": "x", "at": 13.0, "line": [-26.0], "width": 1.2, "height": 2.3, "kind": "door"},
	## The test cell's high door, up on the mezzanine: its sill is HIGH_SILL over
	## assembly's floor, reached by the work platform, and a gallery on the test
	## cell's side has stairs down.
	{"name": "assembly_test", "rooms": ["assembly", "test"], "axis": "z", "at": HIGH_DOOR_Z, "line": [16.0, 18.0], "width": 2.0, "height": HIGH_SILL + 2.4, "bottom": HIGH_SILL, "kind": "open"},
	## The labs' last two doors, into the bay and out of it: they open with the job
	## released to staging.
	{"name": "test_bay", "rooms": ["test", "bay"], "axis": "x", "at": 29.0, "line": [-16.0], "width": 1.6, "height": 2.4, "kind": "process"},
	{"name": "bay_battery", "rooms": ["bay", "battery"], "axis": "x", "at": 16.0, "line": [-2.0], "width": 1.2, "height": 2.3, "kind": "door"},
	{"name": "bay_demo", "rooms": ["bay", "demo"], "axis": "x", "at": 27.5, "line": [-2.0], "width": 1.2, "height": 2.4, "kind": "process"},
	{"name": "bay_rollup", "rooms": ["bay", "demo"], "axis": "x", "at": BAY_DOOR_AT.x, "line": [BAY_DOOR_AT.z], "width": BAY_DOOR_SIZE.x, "height": BAY_DOOR_SIZE.y, "kind": "db", "id": "PLANT-BAY"},
	{"name": "booth", "rooms": ["booth", "demo"], "axis": "x", "at": CTRL_DOOR_AT.x, "line": [CTRL_DOOR_AT.z], "width": CTRL_DOOR_SIZE.x, "height": CTRL_DOOR_SIZE.y, "kind": "db", "id": "PLANT-CTRL"},
	{"name": "hatch", "rooms": ["booth", "demo"], "axis": "x", "at": HATCH_AT.x, "line": [HATCH_AT.z], "width": HATCH_SIZE.x, "height": HATCH_AT.y + HATCH_SIZE.y / 2, "bottom": HATCH_AT.y - HATCH_SIZE.y / 2, "kind": "hatch"},
	{"name": "men", "rooms": ["design", "men"], "axis": "z", "at": -16.5, "line": [4.0], "width": 1.0, "height": 2.3, "kind": "door"},
	{"name": "women", "rooms": ["design", "women"], "axis": "z", "at": -13.5, "line": [4.0], "width": 1.0, "height": 2.3, "kind": "door"},
	{"name": "kitchen", "rooms": ["design", "kitchen"], "axis": "z", "at": -8.0, "line": [8.0], "width": 1.0, "height": 2.3, "kind": "door"},
	{"name": "lockers", "rooms": ["design", "lockers"], "axis": "z", "at": -4.0, "line": [8.0], "width": 1.0, "height": 2.3, "kind": "door"},
	{"name": "office", "rooms": ["design", "office"], "axis": "z", "at": 0.0, "line": [4.0], "width": 1.0, "height": 2.3, "kind": "door"},
]


## A doorway by name.
static func doorway(name: String) -> Dictionary:
	for d in DOORWAYS:
		if d.name == name:
			return d
	return {}


## A doorway's middle on the floor (level space): across a cavity, its middle.
static func doorway_at(d: Dictionary) -> Vector3:
	var line: float = (d.line[0] + d.line[d.line.size() - 1]) / 2.0
	return Vector3(d.at, 0, line) if d.axis == "x" else Vector3(line, 0, d.at)


## The doorways cut in the wall on `line` that runs along `axis`, for `room`.
static func gaps_on(room: String, axis: String, line: float) -> Array:
	return DOORWAYS.filter(func(d): return d.axis == axis and d.rooms.has(room) and d.line.any(func(l): return absf(l - line) < 0.01))


# --- Signs --------------------------------------------------------------------------
# Each door's sign, word for word as approved (plan/approvals/floor-10-c1-words-draft.md,
# group 1; the reused ones as their floors have them): [text, middle, facing (a
# label's, degrees about +Y)], on the side the crew comes from.

const SIGNS := [
	["1  DESIGN STUDIO", Vector3(-14.12, 2.75, -11), -90.0],
	["2  CUT SHOP", Vector3(-22, 2.75, -13.88), 0.0],
	["3  ASSEMBLY", Vector3(-12.12, 2.75, -37), -90.0],
	["4  TEST CELL", Vector3(15.88, HIGH_SILL + 2.75, -34), -90.0],  # over the high door
	["CHARGING BAY", Vector3(29, 2.75, -16.12), 180.0],
	["5  DEMONSTRATION ROOM", Vector3(27.5, 2.75, -2.12), 180.0],
	["EXECUTIVE ENTRANCE", Vector3(13.88, 2.75, 6), -90.0],
	["SCRAP CAGE", Vector3(-20.12, 2.5, -26), -90.0],
	["MATERIALS STORE", Vector3(-20.12, 2.5, -19), -90.0],
	["MATERIALS STORE", Vector3(-13.88, 2.5, -17), 90.0],  # from Design's corridor
	["TOOL CRIB", Vector3(-28, 2.5, -14.12), 180.0],
	["PRINT ROOM", Vector3(-23.88, 2.5, -5), 90.0],
	["MODEL STORE", Vector3(-7, 2.5, -26.12), 180.0],
	["PAINT BOOTH", Vector3(13, 2.5, -26.12), 180.0],
	["BATTERY ROOM", Vector3(16, 2.5, -2.12), 180.0],
	["MEN", Vector3(3.88, 2.5, -16.5), -90.0],
	["WOMEN", Vector3(3.88, 2.5, -13.5), -90.0],
	["KITCHEN", Vector3(7.88, 2.5, -8), -90.0],
	["LOCKERS", Vector3(7.88, 2.5, -4), -90.0],
	["FACILITIES", Vector3(3.88, 2.6, 0), -90.0],
	["BUILDING ENGINEER", Vector3(3.88, 2.42, 0), -90.0],
]


# --- Named places -------------------------------------------------------------------
# name: [position, facing in degrees about +Y]. A paper's facing is Document.place's,
# a label's Greybox.label's; a block's position is its middle (Greybox.box). The
# booth keeps the old control room's layout, 18 m east and 18 m south; the bay's
# door side keeps the old bay's (25 m east, 8 m south) and its back wall the old
# bay's back wall's (26 m east, 4 m north).

const PLACES := {
	# The lift lobby.
	"floor_sign": [Vector3(0, 2.75, 4.12), 0.0],
	"stair_notice": [STAIR_OUT_AT + Vector3(-0.12, 1.75, 0.9), 90.0],
	# The switchgear hall (bottom-left, the crew's start; passages v3): its sign in the
	# lobby over the hallway, the breaker panel on its north part's west wall and the
	# lockout card beside it.
	"hall_sign": [Vector3(-7.88, 2.95, 7.0), 90.0],
	"panel_back": [Vector3(-23.7, 1.9, -9.25), 0.0],
	"panel_title": [Vector3(-23.6, 3.45, -9.25), 90.0],
	"lockout_card": [Vector3(-23.6, 1.6, -13.3), -90.0],
	# The plant maintenance desk, beside the panel's end, and what's on it.
	"maint_desk": [Vector3(-20, 0.5, -7.2), 0.0],
	"maint_terminal": [Vector3(-20.5, 1.0, -7.2), 0.0],
	"policy_card": [Vector3(-21.0, 1.002, -7.05), 0.0],  # P5
	"bezel_note": [Vector3(-20.78, 1.12, -7.18), 0.0],  # W4
	"work_order": [Vector3(-19.3, 1.0, -7.2), 0.0],
	# The transformer cage in the hall's south-west corner, open to the north, and its warning.
	"transformer": [Vector3(-27.5, 1.2, 16.0), 180.0],
	"transformer_warning": [Vector3(-27.5, 2.0, 14.48), 180.0],
	# The workshop bench in the cut shop's north-east corner: the pegboard and the
	# engineer's sticky (U69).
	"workshop": [Vector3(-12.45, 0, -42.5), 0.0],
	"workshop_pegboard": [Vector3(-12.13, 1.65, -42.5), 0.0],
	"engineers_sticky": [Vector3(-12.16, 1.7, -42.2), -90.0],
	# Door and lift control (the booth): its signs, the manual release, the desk.
	"ctrl_label": [Vector3(24, 2.75, 8.12), 0.0],
	"ctrl_sign": [Vector3(25.3, 1.5, 8.12), 180.0],
	"manual_release": [Vector3(22.9, 1.2, 7.8), 0.0],
	"control_desk": [Vector3(24, 0.5, 1.4), 0.0],
	"controller": [Vector3(23.4, 1.0, 1.4), 0.0],
	"contractor_clipboard": [Vector3(24.6, 1.0, 1.4), 0.0],
	# The clock over the door, on the booth's side: the label, and its face to read (U24).
	"clock": [Vector3(24, 2.75, 7.88), 180.0],
	"clock_face": [Vector3(24, 2.75, 7.9), 0.0],
	# The corkboard by the desk, and the shift's papers on it.
	"corkboard": [Vector3(25.9, 1.6, 0.08), 0.0],
	"facilities_notice": [Vector3(25.85, 1.6, 0.12), 180.0],
	"shift_roster": [Vector3(25.3, 1.8, 0.12), 180.0],
	"early_warning": [Vector3(26.45, 1.55, 0.12), 0.0],
	# Facilities' loaner cart of decks, on the floor in the booth's north-west corner.
	"deck_cart": [Vector3(21.0, 0, 0.65), 0.0],
	# The charging bay's door side: its signs and the bay's own panel.
	"bay_label": [Vector3(20, 3.1, -1.88), 0.0],
	"bay_sign": [Vector3(22, 1.5, -1.88), 180.0],
	# The panel's desk stands against the bay's west wall, round the corner from the
	# roll-up, its screen facing into the bay (more than 8 m from the booth's papers
	# through the wall).
	"bay_desk": [Vector3(14.48, 0.5, -5.0), 90.0],
	"bay_terminal": [Vector3(14.48, 1.0, -5.0), 90.0],
	# Its back wall: the cradle and charger, and the night guard it took on Tuesday.
	"cradle": [Vector3(21, 0.2, -21.2), 0.0],
	"charger": [Vector3(21, 1.6, -21.8), 0.0],
	"night_guard": [Vector3(17.4, 0.15, -20.6), 0.0],
	"night_guard_head": [Vector3(17.4, 0.2, -19.6), 0.0],
	"guards_warning": [Vector3(17.8, 0.31, -20.4), 0.0],
	# The Custodian's cradle: where it rests, and where it drags people.
	"custodian_home": [Vector3(21, 0, -19.8), 0.0],
	# 1 Design (the middle): its desk and terminal on the north wall by the corridor to
	# the materials store, the job ticket beside the screen, the drawing pinned over
	# the drafting board next to it.
	"design_desk": [Vector3(-7.5, 0.5, -17.5), 0.0],
	"design_terminal": [Vector3(-7.9, 1.0, -17.5), 0.0],
	"job_ticket": [Vector3(-7.05, 1.005, -17.45), 0.0],
	"drafting_board": [Vector3(-5.5, 0.45, -17.45), 0.0],
	"drawing": [Vector3(-5.5, 1.65, -17.88), 180.0],
	# 2 The cut shop: the interlock sheet by the door to assembly, the foreman's desk
	# (its terminal and the override log) beside it, the saws along the north wall.
	"interlock_sheet": [Vector3(-12.12, 1.6, -35.0), 90.0],
	"foreman_desk": [Vector3(-12.48, 0.5, -33.2), 90.0],
	"cut_terminal": [Vector3(-12.48, 1.0, -33.5), -90.0],
	"override_log": [Vector3(-12.48, 1.005, -32.8), -90.0],
	# 3 Assembly: its terminal on the north wall, the platform card over the track's
	# north end, where the platform parks.
	"assembly_desk": [Vector3(11, 0.5, -43.52), 0.0],
	"assembly_terminal": [Vector3(11, 1.0, -43.52), 0.0],
	"platform_card": [Vector3(15.0, 1.6, -43.88), 180.0],
	# 4 The test cell: its terminal by the door into the bay, the release card and the
	# run log on the wall beside that door.
	"test_desk": [Vector3(31.52, 0.5, -19.5), -90.0],
	"test_terminal": [Vector3(31.52, 1.0, -19.5), -90.0],
	"release_card": [Vector3(27.6, 1.5, -16.12), 0.0],
	"run_log": [Vector3(26.8, 1.5, -16.12), 0.0],
}

## The cut shop's saws along its north wall (their x) and where they stand (z).
const SAW_X := [-29.5, -26.0, -22.5, -19.0]
const SAW_Z := -43.2
## Assembly's work platform: its track along the east wall (the deck's middle x), its
## bays north to south (z), and its deck's top lowered (under a step) and raised
## (flush with the high door's sill).
const PLATFORM_X := 15.05
const PLATFORM_Z := [-42.0, -38.0, -34.0, -29.0]
const PLATFORM_DECK := Vector3(1.6, 0.2, 1.6)
const PLATFORM_LOW := 0.25
const PLATFORM_HIGH := HIGH_SILL
## The test cell's gallery behind the high door, at the sill's height, and its stair
## down along the west wall to the north: [west x, north z, east x, south z].
const GALLERY := [18.1, -36.0, 20.6, -32.0]
const GALLERY_STAIR := [18.1, -41.3, 19.3, -36.0]
## How far the old control room's, the old bay's door side's and its back wall's
## things moved (the dressing builds them as they were, under a node this far over).
const BOOTH_SHIFT := Vector3(18, 0, 18)
const BAY_DOOR_SHIFT := Vector3(25, 0, 8)
const BAY_BACK_SHIFT := Vector3(26, 0, -4)

## The lifts' doors on the lobby's south wall (their x), and the wall's face.
const LIFT_X := [-1.5, 1.5]
const LIFT_Z := 17.88
## The breaker panel: boxes along the hall's west wall, two rows of six (level space).
const PANEL_X := -23.85
const PANEL_Z0 := -12.0
const PANEL_PITCH := 1.1
## The cable trays over the hall (their z), from west to east across it.
const CABLE_TRAY_Z := [-12.0, -4.0]
const CABLE_TRAY_X := -19.0
const CABLE_TRAY_LEN := 9.0
## The lift controller cabinets along the booth's east wall (their z).
const LIFT_CONTROLLER_X := 27.5
const LIFT_CONTROLLER_Z := [1.5, 3.5, 5.5]
const DECK_CART_SIZE := Vector3(1.2, 0.9, 0.6)

## The gantry arm in the demonstration room: its rail along the booth's south
## wall. Bay positions west to east (level space x); the bays are numbered from one
## end or the other (seeded), so the access panel over the east end is bay 4 or bay 1.
const GANTRY_X := [20.7, 22.1, 25.6, 26.5]
const GANTRY_Z := 8.7
## The platform's top, lowered (a step up) and raised (level with the panel's sill).
const GANTRY_LOW := 0.3
const GANTRY_HIGH := 3.65
## The rail's middle and length, and the bays' plates on the wall beside it (their height).
const GANTRY_RAIL := Vector3(23.6, 5.85, GANTRY_Z)
const GANTRY_RAIL_LEN := 8.2
const GANTRY_PLATE_Y := 3.0
## Where a paper or plate on the booth's south wall hangs (its z, just off the wall).
const GANTRY_WALL_Z := 8.12

## The floor's lights, by their row in the `lights` table: [middle, range]. The labs
## are on the floor's lights with the hall.
const LIGHTS := {
	"L10-LOBBY": [[Vector3(0, 3.6, 12), 7.0]],
	"L10-HALL": [[Vector3(-6.5, 6.0, -13), 9.0], [Vector3(0.5, 6.0, -13), 9.0], [Vector3(-6.5, 6.0, -5), 9.0], [Vector3(0.5, 6.0, -5), 9.0],
		[Vector3(-26, 6.0, 3), 10.0], [Vector3(-18, 6.0, 3), 10.0], [Vector3(-26, 6.0, 13), 10.0], [Vector3(-18, 6.0, 13), 10.0], [Vector3(-19, 6.0, -8), 10.0],  # Design
		[Vector3(-27, 6.0, -38), 10.0], [Vector3(-17, 6.0, -38), 10.0], [Vector3(-25, 6.0, -25), 10.0], [Vector3(-25, 6.0, -18), 10.0],  # the cut shop
		[Vector3(-4, 9.0, -39), 13.0], [Vector3(4, 9.0, -39), 13.0], [Vector3(12, 9.0, -39), 13.0],
		[Vector3(-4, 9.0, -31), 13.0], [Vector3(4, 9.0, -31), 13.0], [Vector3(12, 9.0, -31), 13.0], [Vector3(3, 9.0, -23), 13.0],  # assembly
		[Vector3(21, 6.0, -40), 10.0], [Vector3(28, 6.0, -40), 10.0], [Vector3(25, 6.0, -30), 10.0], [Vector3(29, 6.0, -19), 10.0],  # the test cell
		[Vector3(17, 6.0, 8), 10.0], [Vector3(17, 6.0, 16), 10.0], [Vector3(24, 6.0, 14), 10.0], [Vector3(24, 6.0, -1), 10.0], [Vector3(29, 6.0, 4), 10.0]],  # the demonstration room
	"L10-CTRL": [[Vector3(24, 5.4, 4), 7.0]],
	"L10-BAY": [[Vector3(21, 4.5, -16), 9.0], [Vector3(21, 4.5, -8), 9.0], [Vector3(28, 4.5, -8), 9.0]],
}


## A named place's position.
static func at(place: String) -> Vector3:
	return PLACES[place][0]


## A named place's facing, in degrees about +Y.
static func yaw(place: String) -> float:
	return PLACES[place][1]
