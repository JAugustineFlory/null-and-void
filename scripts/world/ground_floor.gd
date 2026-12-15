class_name GroundFloor
extends RefCounted
## Floor G, as the crew walk in: the lobby with its front desk, the hall to the
## lift hall, the north corridor and the rooms off it, the dark east corridor, the
## forgotten closet behind the air return, and the staff's rooms, locked for the
## night, with what stands in the back of house (the kitchen's walk-in, the air
## handler, receiving's racking and cage). Level 0 builds it where it stands;
## Level 4 builds it again for the walk out at the end, so it's the same lobby
## (Augustine, v0.8). Static geometry only, in Level 0's coordinates, under `geo`
## (navigation bakes from it). Each level adds its own doors' states, lights,
## terminals, papers and story on top.
##
## Every room is one Rect2 below, and everything on the floor is placed from the
## rooms and the named places after them (`at`, `mid`, `on_desk`), in this file
## and in whatever stands on the floor (Level 0, Level 4, DressLevel0, the
## tests). Resize a room here and what's in it moves with it.

const WALL := Color(0.62, 0.58, 0.5)
const CARPET := Color(0.22, 0.2, 0.24)
const LINO := Color(0.3, 0.31, 0.3)
const TILE := Color(0.75, 0.76, 0.74)
const STEEL := Color(0.6, 0.6, 0.62)

# --- The rooms --------------------------------------------------------------------
# Each is Rect2(its west wall's x, its north wall's z, how wide east, how deep
# south), with its ceiling height. North is -Z: the car park is south, at +Z.

## The lobby, with the front desk across it and the front doors in its south wall.
## Behind the desk, between its partitions, is the front office.
const LOBBY := Rect2(-16, -19, 32, 26)
const LOBBY_H := 5.0
## The hall east from the lobby to the lift hall. Near its far end, an unlit
## passage turns north into the dark east corridor.
const HALL := Rect2(16, -3, 32, 3)
const HALL_H := 3.0
## The north corridor behind the lobby, and the rooms along its north side.
const CORRIDOR := Rect2(-40, -22, 64, 3)
const CORRIDOR_Z := CORRIDOR.position.y + CORRIDOR.size.y / 2.0  # its centre line
const MAILROOM := Rect2(-40, -31, 12.5, 9)
const MENS := Rect2(-27.5, -30, 5.5, 8)
const WOMENS := Rect2(-19.5, -30, 5.5, 8)
const CAFETERIA := Rect2(-14, -33, 28, 11)
const CAFETERIA_H := 3.5
const IT_CLOSET := Rect2(14, -28, 6, 6)
const BACK_H := 3.0
## How thick the rooms' floor slabs are: thin enough to lie on the ducts under them.
const FLOOR_T := 0.1
## The dark east corridor, on from the north corridor's east end, and the passage
## from it south to the hall. No working lights.
const DARK := Rect2(24, -22, 14, 3)
const PASSAGE := Rect2(35, -19, 3, 16)
## The lift hall, through the door at the end of the hall: STAIR 1 in its south
## wall, three lifts in its east wall (one runs).
const LIFT_HALL := Rect2(48, -11, 10, 12)
const LIFT_HALL_H := 3.2
## The forgotten storage closet behind the lobby's air return.
const CLOSET := Rect2(-38, -3, 8, 8)
const CLOSET_H := 2.6
## Where Halcyon's ground-floor staff work. Built as bare rooms behind shut doors
## until each is furnished: visitor badges (off the lobby), the security post and
## the conference room (south of the hall), Facilities with its manager's office in
## the corner (north of the hall), Building Services (off the dark corridor), the
## janitor's closet (between the restrooms), the kitchen (behind the cafeteria) and
## receiving (behind the mailroom).
const VISITOR_BADGES := Rect2(-26, -14, 10, 10)
const SECURITY := Rect2(16, 0, 10, 7)
const CONFERENCE := Rect2(28, 0, 14, 7)
const FACILITIES := Rect2(16, -19, 19, 16)
const MANAGER := Rect2(29, -19, 6, 6)
const BUILDING_SERVICES := Rect2(24, -34, 14, 12)
const JANITOR := Rect2(-22, -26, 2.5, 4)
const KITCHEN := Rect2(-14, -40, 28, 7)
const RECEIVING := Rect2(-40, -40, 12.5, 9)
## Everything indoors, as one rectangle (the building's footprint, bar the lifts'
## shafts east of the lift hall).
const FOOTPRINT := Rect2(-40, -40, 98, 47)
## The building from outside: the footprint with its outside walls, and the lifts'
## shafts east of the lift hall. Its south edge is the front wall.
const OUTSIDE := Rect2(FOOTPRINT.position.x - 0.6, FOOTPRINT.position.y - 0.4, FOOTPRINT.size.x + 3.0, FOOTPRINT.size.y + 0.4)

# --- Named places -----------------------------------------------------------------

## The lobby's openings: the hall (east wall, at this z), the front doors (south
## wall), the two ways round the desk to the north corridor (north wall, at -x and
## +x), and the air return (west wall, at this z, flush with the floor so you can
## crawl in).
const HALL_Z := -1.5
const AISLE_X := 11.0
const VENT_Z := 1.0
const VENT_SIZE := Vector2(0.9, 1.0)
## The reception desk: the only way behind it is over it. Partitions run back
## from its ends (at -x and +x) to the lobby's north wall.
const DESK := Vector3(0, 0.55, -9.0)
const DESK_SIZE := Vector3(12, 1.1, 0.8)
const PARTITION_X := 6.0
## Along the desk, east of its middle: the receptionist's terminal, and the phone.
const TERMINAL_ALONG := 1.5
const PHONE_ALONG := 3.4
## The front office: behind the desk, between its partitions, back to the lobby's
## north wall. No door and no gate: the only way in is over the desk.
const FRONT_OFFICE := Rect2(DESK.x - PARTITION_X, LOBBY.position.y, PARTITION_X * 2.0, DESK.z - DESK_SIZE.z / 2.0 - LOBBY.position.y)
## The sign wall: the panelled wall behind the front office that carries the
## company's name, built out from the lobby's north wall and stopping well short
## of the ceiling. Its top (SIGN_WALL_H) is a ledge: too high to catch from the
## floor alone (Player.SOLO_REACH), in reach from a teammate's leg-up or off the
## top of the filing cabinets that stand against it (SIGN_WALL_CABINETS, along
## the desk from its middle).
const SIGN_WALL := Rect2(DESK.x - 5.0, LOBBY.position.y + 0.1, 10.0, 0.8)
const SIGN_WALL_H := 3.4
const SIGN_WALL_CABINETS := [3.4, 3.9, 4.4]
## The side table behind the desk (Level 0 keeps the walkie-talkies' dock on it).
const CHARGER_TABLE := Vector3(-2.5, 0.68, -13.5)
## The front office's two back desks (whoever sits at one faces the counter), and
## the table for its machines, against the east partition.
const BACK_DESKS := [Vector3(FRONT_OFFICE.position.x + 3.0, 0, FRONT_OFFICE.position.y + 3.2), Vector3(FRONT_OFFICE.position.x + 7.0, 0, FRONT_OFFICE.position.y + 3.2)]
const MACHINES_TABLE := Vector3(FRONT_OFFICE.end.x - 0.5, 0, FRONT_OFFICE.position.y + 5.8)
## The front doors (glass, sliding), in the lobby's south wall.
const FRONT_AT := Vector3(0, 1.3, 6.95)
const FRONT_SIZE := Vector3(3.2, 2.6, 0.12)
const FRONT_COLOR := Color(0.25, 0.35, 0.4)
## The hall's roller shutter, just in from the lobby.
const SHUTTER_AT := Vector3(19, 1.5, HALL_Z)
const SHUTTER_SIZE := Vector3(0.15, 3.0, 3.0)
## The shutter's drive: a gear train in an open housing on the hall's north wall,
## on the lobby's side of the shutter, facing south (the housing's middle).
const SHUTTER_GEARS := Vector3(SHUTTER_AT.x - 0.8, 1.3, HALL.position.y + 0.18)
## How the shutter runs once the building works it by itself (the way out):
## seconds open, seconds shut.
const SHUTTER_CYCLE := Vector2(9.0, 5.0)
## Where the dark passage meets the hall and the dark corridor (its centre line).
const PASSAGE_X := 36.5
## STAIR 1's door, in the lift hall's south wall, and the working lift's, in its
## east wall. The other two lifts' doors (shut) are along from it, at these z.
const STAIR_AT := Vector3(53, 0, 1)
const LIFT_AT := Vector3(58, 0, HALL_Z)
## The wall extinguishers: [where one hangs (ArtProps.fire_extinguisher's own
## point, on the wall's face), which way it faces]. Two on the north corridor, one
## in the lobby by the hall, one in the lift hall by the stair door.
const EXTINGUISHERS := [
	[Vector3(LOBBY.position.x - 6.0, 1.1, CORRIDOR.position.y + CORRIDOR.size.y - 0.11), 0.0],
	[Vector3(LOBBY.position.x + LOBBY.size.x, 1.1, CORRIDOR.position.y + CORRIDOR.size.y - 0.11), 0.0],
	[Vector3(LOBBY.position.x + LOBBY.size.x - 0.11, 1.1, HALL_Z - 2.7), 90.0],
	[Vector3(STAIR_AT.x + 2.0, 1.1, LIFT_HALL.position.y + LIFT_HALL.size.y - 0.11), 0.0],
]
## Where the can hangs from that point (the prop's own space), to its foot.
const EXTINGUISHER_FOOT := Vector3(0, -0.25, -0.09)
## The security post's locker, in the corner past its door (the floor under it;
## its door is to the south).
## Visitor badges' photo corner: the foot of the ID camera's stand, and the top
## of the stool it looks at (DressGroundRooms.visitor_badges, GroundBadgeCam).
const ID_CAMERA := Vector3(VISITOR_BADGES.position.x + 7.9, 0, VISITOR_BADGES.position.y + 2.7)
const PHOTO_STOOL := Vector3(ID_CAMERA.x, 0.6, VISITOR_BADGES.position.y + 0.8)
## The key cabinet on the security post's east wall: the middle of its back, 1 cm
## off the wall (the dressing hangs it, GroundKeys hangs the staff keys in it).
const KEY_CABINET := Vector3(SECURITY.position.x + SECURITY.size.x - 0.11, 1.55, SECURITY.position.y + 3.4)
const SECURITY_LOCKER := Vector3(SECURITY.position.x + SECURITY.size.x - 0.5, 0, SECURITY.position.y + 0.4)
const SPARE_LIFTS_Z := [-5.0, -8.5]
## The doorways off the north corridor's north side, by their middle's x.
const MAILROOM_DOOR_X := -34.0
const MENS_DOOR_X := -24.75
const JANITOR_DOOR_X := -20.75
const WOMENS_DOOR_X := -16.75
const CAFETERIA_DOOR_X := 0.0
const IT_DOOR_X := 17.0
## The other rooms' doorways: [x, z] of each one's middle, on its wall's line.
const VISITOR_DOOR := Vector2(-16, -9)
const SECURITY_DOOR := Vector2(23, 0)
const CONFERENCE_DOOR := Vector2(31, 0)
const FACILITIES_DOOR := Vector2(22, -3)
const MANAGER_DOOR := Vector2(29, -15)
const BUILDING_SERVICES_DOOR := Vector2(31, -22)
const KITCHEN_DOOR := Vector2(11, -33)
const RECEIVING_DOOR := Vector2(-34, -31)
## Windows, glazed from the sill up: [x, z] of each one's middle, on its wall's
## line. Onto the lobby: visitor badges has one beside its door, and the security
## post's is the guard's view of the front doors. Along the hall: Facilities on
## its north side, the conference room on its south. And the manager's office
## looks out over Facilities through its south partition.
const VISITOR_WINDOW := Vector2(-16, -6.1)
const SECURITY_WINDOW := Vector2(16, 3.0)
const FACILITIES_WINDOW := Vector2(27.5, -3)
const CONFERENCE_WINDOW := Vector2(37, 0)
const MANAGER_WINDOW := Vector2(32, -13)
const WINDOW_SILL := 0.9
const WINDOW_HEAD := 2.2
## A door's sign: over it, at this height, in this ink.
const SIGN_Y := 2.45
const SIGN_INK := Color(0.15, 0.15, 0.2)
## Ordinary doors, on hinges: [id, centre, size, hinge edge, swing]. A door in an
## east-west wall is DOOR_X; one in a north-south wall is DOOR_Z.
const DOOR_X := Vector3(1.35, 2.2, 0.08)
const DOOR_Z := Vector3(0.08, 2.2, 1.35)
const HINGE_X := Vector3(-0.675, 0, 0)
const HINGE_Z := Vector3(0, 0, -0.675)
const DOORS := [
	["MAILROOM", Vector3(MAILROOM_DOOR_X, 1.1, CORRIDOR.position.y), DOOR_X, HINGE_X, 90.0],
	["MENS", Vector3(MENS_DOOR_X, 1.1, CORRIDOR.position.y), DOOR_X, HINGE_X, 90.0],
	["WOMENS", Vector3(WOMENS_DOOR_X, 1.1, CORRIDOR.position.y), DOOR_X, HINGE_X, 90.0],
	["IT-CLOSET", Vector3(IT_DOOR_X, 1.1, CORRIDOR.position.y), DOOR_X, HINGE_X, 90.0],
	["LOBBY-HALL-END", Vector3(HALL.end.x - 0.1, 1.2, HALL_Z), Vector3(0.15, 2.4, 1.8), Vector3(0, 0, -0.9), 90.0],  # into the lift hall
	["JANITOR", Vector3(JANITOR_DOOR_X, 1.1, CORRIDOR.position.y), Vector3(1.05, 2.2, 0.08), Vector3(-0.525, 0, 0), 90.0],
	["VISITOR-BADGES", Vector3(VISITOR_DOOR.x, 1.1, VISITOR_DOOR.y), DOOR_Z, HINGE_Z, 90.0],
	["SECURITY", Vector3(SECURITY_DOOR.x, 1.1, SECURITY_DOOR.y), DOOR_X, HINGE_X, 90.0],
	["CONFERENCE", Vector3(CONFERENCE_DOOR.x, 1.1, CONFERENCE_DOOR.y), DOOR_X, HINGE_X, 90.0],
	["FACILITIES", Vector3(FACILITIES_DOOR.x, 1.1, FACILITIES_DOOR.y), DOOR_X, HINGE_X, 90.0],
	["FACILITIES-MANAGER", Vector3(MANAGER_DOOR.x, 1.1, MANAGER_DOOR.y), Vector3(0.08, 2.2, 1.15), Vector3(0, 0, -0.575), 90.0],
	["BUILDING-SERVICES", Vector3(BUILDING_SERVICES_DOOR.x, 1.1, BUILDING_SERVICES_DOOR.y), DOOR_X, HINGE_X, 90.0],
	["KITCHEN", Vector3(KITCHEN_DOOR.x, 1.1, KITCHEN_DOOR.y), DOOR_X, HINGE_X, 90.0],
	["RECEIVING", Vector3(RECEIVING_DOOR.x, 1.1, RECEIVING_DOOR.y), DOOR_X, HINGE_X, 90.0],
]
## The doors that are locked for the night: the staff's rooms and the manager's
## office. Receiving, behind the mailroom, is left open like the mailroom is.
const LOCKED := ["JANITOR", "VISITOR-BADGES", "SECURITY", "CONFERENCE", "FACILITIES", "FACILITIES-MANAGER", "BUILDING-SERVICES", "KITCHEN"]
## Its ceiling lights: [room, position, range, energy] (Level 0's lights table names the rooms).
const LIGHTS := [
	["lobby", Vector3(-10.5, 5, -15), 11.0, 1.5], ["lobby", Vector3(0, 5, -15), 11.0, 1.5], ["lobby", Vector3(10.5, 5, -15), 11.0, 1.5],
	["lobby", Vector3(-10.5, 5, -6), 11.0, 1.5], ["lobby", Vector3(0, 5, -6), 11.0, 1.5], ["lobby", Vector3(10.5, 5, -6), 11.0, 1.5],
	["lobby", Vector3(-10.5, 5, 3), 11.0, 1.5], ["lobby", Vector3(0, 5, 3), 11.0, 1.5], ["lobby", Vector3(10.5, 5, 3), 11.0, 1.5],
	["hall", Vector3(20, 3, HALL_Z), 6.0, 1.1], ["hall", Vector3(28, 3, HALL_Z), 6.0, 1.1],
	["hall", Vector3(36, 3, HALL_Z), 6.0, 1.1], ["hall", Vector3(44, 3, HALL_Z), 6.0, 1.1],
	["corridor", Vector3(-36, 3, CORRIDOR_Z), 6.0, 1.0], ["corridor", Vector3(-28, 3, CORRIDOR_Z), 6.0, 1.0],
	["corridor", Vector3(-20, 3, CORRIDOR_Z), 6.0, 1.0], ["corridor", Vector3(-12, 3, CORRIDOR_Z), 6.0, 1.0],
	["corridor", Vector3(-4, 3, CORRIDOR_Z), 6.0, 1.0], ["corridor", Vector3(4, 3, CORRIDOR_Z), 6.0, 1.0],
	["corridor", Vector3(12, 3, CORRIDOR_Z), 6.0, 1.0], ["corridor", Vector3(20, 3, CORRIDOR_Z), 6.0, 1.0],
	["mailroom", Vector3(-36.75, 3, -26.5), 6.5, 1.0], ["mailroom", Vector3(-30.75, 3, -26.5), 6.5, 1.0],
	["mailroom", Vector3(-36.75, 3, -35.5), 6.5, 1.0], ["mailroom", Vector3(-30.75, 3, -35.5), 6.5, 1.0],  # receiving, on the mailroom's switch
	["restrooms", Vector3(-24.75, 3, -26), 5.5, 0.8], ["restrooms", Vector3(-16.75, 3, -26), 5.5, 0.8],
	["cafeteria", Vector3(-9, 3.5, -25), 8.0, 1.1], ["cafeteria", Vector3(0, 3.5, -25), 8.0, 1.1], ["cafeteria", Vector3(9, 3.5, -25), 8.0, 1.1],
	["cafeteria", Vector3(-9, 3.5, -30), 8.0, 1.1], ["cafeteria", Vector3(0, 3.5, -30), 8.0, 1.1], ["cafeteria", Vector3(9, 3.5, -30), 8.0, 1.1],
	["it_closet", Vector3(17, 3, -25), 5.0, 0.7],
	["elevators", Vector3(53, 3.2, -2), 7.0, 1.1], ["elevators", Vector3(53, 3.2, -8), 7.0, 1.1],
]
## The dead fitting in the dark east corridor.
const DEAD_LIGHT := Vector3(31, 2.97, CORRIDOR_Z)

## Furniture other things are placed against (Level 0's papers, DressLevel0's
## props): the mailroom's pigeonholes, sorting table and cart, the cafeteria's
## tables (two rows of five), serving counter and the coffee machine of its two
## vending machines, the IT closet's crate and ceiling access panel (Level 0's
## leg-up), and the forgotten closet's shelf.
const PIGEONHOLES := Vector3(MAILROOM.position.x + 9.6, 1.1, MAILROOM.position.y + 0.4)
const SORTING_TABLE := Vector3(MAILROOM.position.x + 9.2, 0.45, MAILROOM.position.y + 4.5)
const MAIL_CART := Vector3(MAILROOM.position.x + 1.0, 0.5, MAILROOM.position.y + 7.0)
const CAFE_TABLES_X := [-10.0, -5.0, 0.0, 5.0, 10.0]
const CAFE_TABLES_Z := [-25.5, -29.0]
const SERVING_COUNTER := Vector3(0, 0.5, CAFETERIA.position.y + 0.6)
const SERVING_COUNTER_SIZE := Vector3(16.0, 1.0, 0.9)
## The two vending machines stand against the cafeteria's south wall, just east of
## its door, facing the room: the coffee machine, then the snack machine beside it.
const VENDING_AT := Vector3(CAFETERIA_DOOR_X + 2.2, 0.9, CAFETERIA.end.y - 0.6)
const VENDING_NEXT := Vector3(1.2, 0, 0)
const VENDING_SIZE := Vector3(0.8, 1.8, 0.9)
## Facilities: the counter inside its door where work orders are handed in (its
## public side faces the door), six cubicles in two rows of three, back to back
## along a spine (CUBICLES is the spine's west end; each cubicle is CUBICLE wide
## and deep), and the plan table, in view of the hall's glass.
const FACILITIES_COUNTER := Vector3(FACILITIES_DOOR.x, 0, FACILITIES.end.y - 4.2)
const FACILITIES_COUNTER_LONG := 5.0
const FACILITIES_COUNTER_DEEP := 0.8
const FACILITIES_COUNTER_TOP := 1.05
## S4, the spare terminal: the clerk's screen on Facilities' counter (SPARE_TERMINAL
## is on the counter's top; it faces the staff side, north). The first night it has
## no keyboard and no power cord. Each lies in one of a few places, picked by the
## run's seed: [where it rests, which way it's turned].
const SPARE_TERMINAL := Vector3(FACILITIES_COUNTER.x - 1.5, FACILITIES_COUNTER_TOP, FACILITIES_COUNTER.z)
const CUBICLES := Vector3(FACILITIES.position.x + 1.2, 0, FACILITIES.position.y + 5.0)
const CUBICLE := Vector2(2.6, 2.4)
const PLAN_TABLE := Vector3(FACILITIES_WINDOW.x + 2.0, 0, FACILITIES.end.y - 6.0)
## The manager's desk (whoever sits at it faces the office's glass), and the
## conference room's table.
const MANAGER_DESK := Vector3(MANAGER.position.x + 3.3, 0, MANAGER.position.y + 2.4)
const CONFERENCE_TABLE := Vector3(CONFERENCE.position.x + 7.5, 0, CONFERENCE.position.y + 3.7)
const CONFERENCE_TABLE_SIZE := Vector3(6.0, 0.74, 1.4)
## The kitchen. Its serving hatch is over the cafeteria's serving counter (the
## counter's top is its sill), shut for the night by a roller grille you can see
## through; the pass counter is under it on the kitchen's side. The walk-in cold
## room fills the north-east corner, its door in its west side. The dish station
## is along the east wall (DISH_STATION is on its top).
const SERVING_HATCH := Vector2(SERVING_COUNTER.x, CAFETERIA.position.y)
const SERVING_HATCH_WIDE := 8.0
const SERVING_HATCH_HEAD := 2.3
const PASS_COUNTER_SIZE := Vector3(SERVING_HATCH_WIDE, 0.9, 0.7)
const PASS_COUNTER := Vector3(SERVING_HATCH.x, PASS_COUNTER_SIZE.y / 2.0, KITCHEN.end.y - 0.1 - PASS_COUNTER_SIZE.z / 2.0)
const WALK_IN := Rect2(KITCHEN.end.x - 3.0, KITCHEN.position.y, 3.0, 3.0)
const WALK_IN_DOOR := Vector3(WALK_IN.position.x, 1.0, WALK_IN.position.y + 1.6)
const WALK_IN_DOOR_SIZE := Vector3(0.08, 2.0, 1.0)
const DISH_STATION := Vector3(KITCHEN.end.x - 0.5, 0.9, KITCHEN.end.y - 2.3)
## The janitor's closet: the shelves on its north wall (the floor under their middle).
const JANITOR_SHELVES := Vector3(JANITOR.position.x + 1.7, 0, JANITOR.position.y + 0.3)
## Building Services. The air handler stands against the west wall, its top flat
## and clear of the ceiling by more than a crawl; its supply drops into the floor
## through the plenum on its south end, and the floor south of that is kept clear.
## The engineer's bench is along the east wall (ENGINEERS_BENCH is on its top).
const AIR_HANDLER := Rect2(BUILDING_SERVICES.position.x + 0.5, BUILDING_SERVICES.position.y + 3.5, 3.4, 4.6)
const AIR_HANDLER_H := 1.9
const PLENUM := Vector3(AIR_HANDLER.position.x + 1.5, 0.6, AIR_HANDLER.end.y + 0.45)
const PLENUM_SIZE := Vector3(1.2, 1.2, 0.9)
const ENGINEERS_BENCH := Vector3(BUILDING_SERVICES.end.x - 0.5, 0.9, BUILDING_SERVICES.end.y - 3.2)
const ENGINEERS_BENCH_LONG := 4.0
## An older desk nobody uses, in the south-west corner against the south wall
## (its feet), and the one phone on it (the middle of the phone's foot, on the
## desk's top). Its user sat on the north side.
const OLD_DESK := Vector3(BUILDING_SERVICES.position.x + 1.15, 0, BUILDING_SERVICES.end.y - 0.52)
const OLD_DESK_SIZE := Vector3(1.4, 0.74, 0.72)
const OLD_PHONE := OLD_DESK + Vector3(0.36, OLD_DESK_SIZE.y, 0.02)
const OLD_PHONE_SIZE := Vector3(0.22, 0.06, 0.24)
## Receiving. The roll-up door to the dock is in the north wall, shut. Pallet
## racking runs along the west wall, three upright frames and two decks
## (RACK_DECKS are their tops), a beam under each deck's front edge (RACK_BEAMS
## tall). It's there to be climbed: the beams are what your hands find, the top
## deck is a catch and a pull-up from the floor (or a mantle from a crate at the
## racking's south end), and it's clear of the ceiling by more than a crawl.
## Pallets go on the floor under the lower deck, where everyone can crawl; the
## lower deck is stacked too close under the top one for anybody to get in. The
## parcel cage fills the north-east corner, mesh to the ceiling, its gate in its
## west side.
const ROLLUP_DOOR := Vector3(RECEIVING_DOOR.x, 1.3, RECEIVING.position.y + 0.14)
const ROLLUP_DOOR_SIZE := Vector3(3.0, 2.6, 0.08)
## The hole it shuts, in receiving's north wall (wide, tall): the door laps it by
## 0.1 m at each side and over its head. Beyond it, the dock bay (GroundDock).
const ROLLUP_OPENING := Vector2(2.8, 2.5)
const DOCK_BAY := Rect2(RECEIVING_DOOR.x - 3.0, RECEIVING.position.y - 4.0, 6.0, 4.0)
const RACKING := Rect2(RECEIVING.position.x + 0.1, RECEIVING.position.y + 0.6, 1.1, 7.2)
const RACK_DECKS := [1.2, 1.9]
const RACK_BEAMS := [0.16, 0.24]
const PARCEL_CAGE := Rect2(RECEIVING.end.x - 3.0, RECEIVING.position.y, 3.0, 4.0)
const CAGE_GATE := Vector3(PARCEL_CAGE.position.x, 1.05, PARCEL_CAGE.end.y - 1.0)
const CAGE_GATE_SIZE := Vector3(0.04, 2.1, 1.1)
const IT_CRATE := Vector3(IT_CLOSET.position.x + 4.8, 0.3, IT_CLOSET.position.y + 0.6)
## The spare terminal's keyboard: on the IT closet's crate (along its back edge,
## clear of what drops onto its middle), on the engineer's bench, between the
## pump he's stripped down and his toolbox, or on the east end of the mailroom's
## sorting table. Three places to the cord's four: the kit picks each from the
## low end of a hash, so two even counts would always pair off the same way.
const SPARE_KEYBOARDS := [
	[Vector3(IT_CRATE.x, IT_CRATE.y + 0.3, IT_CRATE.z - 0.18), 4.0],
	[Vector3(ENGINEERS_BENCH.x - 0.05, ENGINEERS_BENCH.y, ENGINEERS_BENCH.z - 0.2), 97.0],
	[Vector3(SORTING_TABLE.x + 0.95, SORTING_TABLE.y + 0.45, SORTING_TABLE.z - 0.32), -8.0],
]
## Its power cord, somewhere in receiving: on the parcel cage's floor, at the back
## of the racking's top deck past the carton at its north end (back from the
## edge: hands catch that edge anywhere along it), on the floor under the lower
## deck, in the first bay's gap, or out in the dock bay, beyond its bin.
const SPARE_CORDS := [
	[Vector3(PARCEL_CAGE.position.x + 1.3, 0.0, PARCEL_CAGE.position.y + 2.0), 30.0],
	[Vector3(RACKING.position.x + 0.22, 1.9, RACKING.position.y + 1.3), -20.0],
	[Vector3(RACKING.position.x + 0.55, 0.0, RACKING.position.y + 2.2), 65.0],
	[Vector3(DOCK_BAY.position.x + 0.5, 0.0, DOCK_BAY.position.y + 1.75), 50.0],
]
## S1, the ceiling cable run (a way over the top for a crew: a leg-up at the IT
## closet's east wall, a cable tied off for the rest, a crawl across the ceiling
## void and a drop onto Building Services' air handler). The closet's ceiling is
## 3.4 m up, so its east wall's top is an edge only a friend's hands reach
## (Player.SOLO_REACH 3.2, LEG_UP_REACH 3.75). The panels missing from that
## ceiling are a slot out from the wall, long enough that a leg-up never rises
## under solid ceiling. The crawl's floor is the wall's top.
const IT_CLOSET_H := 3.4
const CABLE_RUN_Y := IT_CLOSET_H
const CABLE_RUN_INNER := Vector2(1.2, 1.1)
const CABLE_RUN_Z := IT_CLOSET.position.y + 3.2
const CABLE_RUN_SLOT := Rect2(IT_CLOSET.end.x - 0.1 - 2.4, CABLE_RUN_Z - 0.6, 2.4, 1.2)
## Where it comes down: a duct-wide square over the clear end of the air handler's top.
const CABLE_RUN_DROP := Vector2(AIR_HANDLER.position.x + 0.6, AIR_HANDLER.end.y - 0.7)
## Where the cable's tied: inside the crawl, behind the wall's top, on its south side
## (out of sight and out of reach from the closet's floor).
const CABLE_TIE := Vector3(IT_CLOSET.end.x + 1.3, CABLE_RUN_Y + 0.75, CABLE_RUN_Z + 0.6)
## The ceiling panel that covers the slot until it's shoved up (Level 0).
const IT_HATCH := Vector3(CABLE_RUN_SLOT.position.x + CABLE_RUN_SLOT.size.x / 2.0, IT_CLOSET_H - 0.03, CABLE_RUN_Z)
const IT_HATCH_SIZE := Vector3(CABLE_RUN_SLOT.size.x, 0.04, CABLE_RUN_SLOT.size.y)
const CLOSET_SHELF := Vector3(CLOSET.position.x + 0.5, 0.9, VENT_Z)
## A restroom's two stalls: along its east wall from the north end, each this
## wide (east-west) and deep (north-south), with a doorway this wide in its front.
const STALL := Vector2(1.6, 1.7)
const STALL_DOORWAY := 1.0


# --- Placing things ---------------------------------------------------------------

## The middle of `room`'s floor, at height `y`.
static func mid(room: Rect2, y: float = 0.0) -> Vector3:
	var c := room.get_center()
	return Vector3(c.x, y, c.y)


## `room`'s size as a box `height` tall.
static func span(room: Rect2, height: float) -> Vector3:
	return Vector3(room.size.x, height, room.size.y)


## A point in `room`: `east` metres in from its west wall and `south` metres in
## from its north wall, at height `y`.
static func at(room: Rect2, east: float, y: float, south: float) -> Vector3:
	return Vector3(room.position.x + east, y, room.position.y + south)


## A point by the front desk: `along` metres east of its middle, `toward` metres
## toward the front doors from its centre line (minus is behind it), at height `y`.
static func by_desk(along: float, toward: float, y: float = 0.0) -> Vector3:
	return Vector3(DESK.x + along, y, DESK.z + toward)


## The spare terminal's keyboard and cord stay on this floor: whoever still
## carries one when the crew goes up leaves it behind (run it on every machine).
static func leave_spare_parts(inventory: Inventory) -> void:
	if inventory == null:
		return
	for item in ["keyboard", "power_cord"]:
		if inventory.has(item):
			inventory.remove(item)


## A point on the front desk's top: the same, `lift` above the top.
static func on_desk(along: float, toward: float = 0.0, lift: float = 0.0) -> Vector3:
	return by_desk(along, toward, DESK_SIZE.y + lift)


## `room` as a box from `below` its floor to `above` its ceiling, grown by
## `grow` on every side (for zones and triggers).
static func box(room: Rect2, height: float, grow: float = 0.0, below: float = 0.0, above: float = 0.0) -> AABB:
	return AABB(Vector3(room.position.x - grow, -below, room.position.y - grow), Vector3(room.size.x + grow * 2.0, height + below + above, room.size.y + grow * 2.0))


## An opening in one of `room`'s walls, for Greybox.room: `where` is its middle's
## place in the world, x along a north or south wall, z along an east or west one.
static func gap(room: Rect2, wall: String, where: float, width: float, height: float, sill: float = 0.0) -> Dictionary:
	var c := room.get_center()
	var out := {"wall": wall, "at": where - (c.x if wall == "n" or wall == "s" else c.y), "width": width, "height": height}
	if sill > 0.0:
		out["bottom"] = sill
	return out


## Every opening on the floor, each listed once: [the way its wall runs ("x" for
## an east-west wall, "z" for a north-south one), its middle's x, its middle's z,
## width, height, and for a window or a hatch the height of its sill; a hatch
## then says what shuts it]. A room gets a gap wherever one lies on its walls
## (gaps_of), so the rooms either side of a wall always agree. A window is glazed
## (build): seen through, never climbed through. The kitchen's serving hatch has
## its roller grille down.
static func openings() -> Array:
	var north := CORRIDOR.position.y
	return [
		["x", FRONT_AT.x, LOBBY.end.y, FRONT_SIZE.x, FRONT_SIZE.y],  # the front doors
		["x", -AISLE_X, LOBBY.position.y, 2.0, 2.6], ["x", AISLE_X, LOBBY.position.y, 2.0, 2.6],  # round the desk
		["z", LOBBY.end.x, HALL_Z, 2.6, 3.0],  # lobby to hall
		["z", LOBBY.position.x, VENT_Z, VENT_SIZE.x, VENT_SIZE.y], ["z", CLOSET.end.x, VENT_Z, VENT_SIZE.x, VENT_SIZE.y],  # the air return
		["z", VISITOR_DOOR.x, VISITOR_DOOR.y, 1.4, 2.2],
		["z", VISITOR_WINDOW.x, VISITOR_WINDOW.y, 2.6, WINDOW_HEAD, WINDOW_SILL],
		["z", SECURITY_WINDOW.x, SECURITY_WINDOW.y, 3.6, WINDOW_HEAD, WINDOW_SILL],
		["x", FACILITIES_WINDOW.x, FACILITIES_WINDOW.y, 6.0, WINDOW_HEAD, WINDOW_SILL],
		["x", CONFERENCE_WINDOW.x, CONFERENCE_WINDOW.y, 6.0, WINDOW_HEAD, WINDOW_SILL],
		["x", SECURITY_DOOR.x, SECURITY_DOOR.y, 1.4, 2.2], ["x", CONFERENCE_DOOR.x, CONFERENCE_DOOR.y, 1.4, 2.2],
		["x", FACILITIES_DOOR.x, FACILITIES_DOOR.y, 1.4, 2.2],
		["x", PASSAGE_X, PASSAGE.end.y, 2.6, 2.6], ["x", PASSAGE_X, PASSAGE.position.y, 2.6, 2.6],  # the dark passage's two ends
		["z", CORRIDOR.end.x, CORRIDOR_Z, 2.8, 3.0],  # north corridor into the dark
		["x", BUILDING_SERVICES_DOOR.x, BUILDING_SERVICES_DOOR.y, 1.4, 2.2],
		["x", MAILROOM_DOOR_X, north, 1.4, 2.2], ["x", MENS_DOOR_X, north, 1.4, 2.2], ["x", JANITOR_DOOR_X, north, 1.1, 2.2],
		["x", WOMENS_DOOR_X, north, 1.4, 2.2], ["x", CAFETERIA_DOOR_X, north, 2.4, 2.6], ["x", IT_DOOR_X, north, 1.4, 2.2],
		["x", KITCHEN_DOOR.x, KITCHEN_DOOR.y, 1.4, 2.2], ["x", RECEIVING_DOOR.x, RECEIVING_DOOR.y, 1.4, 2.2],
		["x", ROLLUP_DOOR.x, RECEIVING.position.y, ROLLUP_OPENING.x, ROLLUP_OPENING.y],  # receiving's roll-up door, out to the dock bay
		["x", SERVING_HATCH.x, SERVING_HATCH.y, SERVING_HATCH_WIDE, SERVING_HATCH_HEAD, SERVING_COUNTER_SIZE.y, "grille"],
		["z", HALL.end.x, HALL_Z, 1.8, 2.4],  # into the lift hall
		["z", LIFT_AT.x, LIFT_AT.z, Elevator.DOORWAY, Elevator.DOOR_H],
		["x", STAIR_AT.x, STAIR_AT.z, Stairwell.DOOR_W, Stairwell.DOOR_H],
	]


## Every window on the floor, as openings() lists one: the rooms' own, and the
## one in the manager's office's partition.
static func windows() -> Array:
	var out := openings().filter(func(o): return o.size() == 6)
	out.append(["x", MANAGER_WINDOW.x, MANAGER_WINDOW.y, 3.0, WINDOW_HEAD, WINDOW_SILL])
	return out


## `room`'s openings, as Greybox.room's gaps.
static func gaps_of(room: Rect2) -> Array:
	var out := []
	for o in openings():
		var x: float = o[1]
		var z: float = o[2]
		var sill: float = o[5] if o.size() > 5 else 0.0
		if o[0] == "x" and x > room.position.x and x < room.end.x:
			if is_equal_approx(z, room.position.y):
				out.append(gap(room, "n", x, o[3], o[4], sill))
			elif is_equal_approx(z, room.end.y):
				out.append(gap(room, "s", x, o[3], o[4], sill))
		elif o[0] == "z" and z > room.position.y and z < room.end.y:
			if is_equal_approx(x, room.position.x):
				out.append(gap(room, "w", z, o[3], o[4], sill))
			elif is_equal_approx(x, room.end.x):
				out.append(gap(room, "e", z, o[3], o[4], sill))
	return out


## Every room on the floor: [its rectangle, its ceiling height, its floor's colour,
## its walls' colour, and any walls it leaves to its neighbours]. The lobby is first
## (its floor is the node named "Floor"). Facilities has no north wall of its own:
## the north corridor's and the dark corridor's south walls stand there, each with
## its own look.
static func rooms() -> Array:
	var dim := LINO.darkened(0.2)
	var dim_wall := WALL.darkened(0.3)
	return [
		[LOBBY, LOBBY_H, CARPET, WALL], [HALL, HALL_H, Color(0.3, 0.3, 0.3), WALL],
		[CORRIDOR, BACK_H, LINO, WALL], [MAILROOM, BACK_H, LINO, WALL],
		[MENS, BACK_H, TILE, TILE.darkened(0.1)], [WOMENS, BACK_H, TILE, TILE.darkened(0.1)],
		[CAFETERIA, CAFETERIA_H, LINO, WALL], [IT_CLOSET, IT_CLOSET_H, LINO, WALL],
		[DARK, BACK_H, dim, dim_wall], [PASSAGE, BACK_H, dim, dim_wall],
		[LIFT_HALL, LIFT_HALL_H, Color(0.35, 0.33, 0.3), WALL],
		[CLOSET, CLOSET_H, Color(0.2, 0.2, 0.2), Color(0.4, 0.38, 0.33)],
		[VISITOR_BADGES, BACK_H, LINO, WALL], [SECURITY, BACK_H, LINO, WALL], [CONFERENCE, BACK_H, LINO, WALL],
		[FACILITIES, BACK_H, LINO, WALL, ["n"]], [BUILDING_SERVICES, BACK_H, LINO, WALL], [JANITOR, BACK_H, TILE, WALL],
		[KITCHEN, BACK_H, TILE, WALL], [RECEIVING, BACK_H, LINO, WALL],
		[DOCK_BAY, BACK_H, Color(0.42, 0.42, 0.4), Color(0.5, 0.5, 0.47)],
	]


## The rooms nobody can get into, behind LOCKED doors, as boxes (a level's
## `shut_rooms`). The manager's office is inside Facilities. The dock bay counts
## as one: its door is down until a crew works out how to lift it, so nothing a
## floor shares out by its area (first-aid cabinets) hangs out there.
static func shut_rooms() -> Array[AABB]:
	var out: Array[AABB] = []
	for room in [VISITOR_BADGES, SECURITY, CONFERENCE, FACILITIES, BUILDING_SERVICES, JANITOR, KITCHEN, DOCK_BAY]:
		out.append(box(room, BACK_H, 0.0, 0.5, 0.5))  # its roof too
	return out


## Facilities' cubicles: [the middle of its floor, which way it opens (-1 north,
## +1 south)], the north row first, west to east.
static func cubicles() -> Array:
	var out := []
	for side in [-1.0, 1.0]:
		for k in 3:
			out.append([CUBICLES + Vector3(CUBICLE.x * (k + 0.5), 0, side * CUBICLE.y / 2.0), side])
	return out


## The floor centre of each of `room`'s stalls (a restroom), north one first.
static func stalls(room: Rect2) -> Array:
	var out := []
	for k in 2:
		out.append(Vector3(room.end.x - STALL.x / 2.0, 0, room.position.y + 0.1 + STALL.y * (k + 0.5)))
	return out


## Each restroom stall's door, standing open, under `parent` (they move, so not
## under the geometry): the men's two, then the women's, north one first.
static func stall_doors(parent: Node3D) -> Array[StallDoor]:
	var out: Array[StallDoor] = []
	for room in [MENS, WOMENS]:
		for stall in stalls(room):
			var d := StallDoor.make(parent, Vector3(room.end.x - STALL.x, 0, stall.z - STALL_DOORWAY / 2.0), STALL_DOORWAY)
			d.name = "StallDoor_%d" % out.size()
			out.append(d)
	return out


## Somewhere to hide, for a floor with something to hide from (the way out; the
## first night there is nothing, so Level 0 makes none and no prompt shows): on
## the seat in each stall, whose door (`leaves`, from stall_doors) is pushed to
## while someone's in there, and in the security post's locker.
static func hides(parent: Node3D, leaves: Array[StallDoor]) -> Array[HidingSpot]:
	var out: Array[HidingSpot] = []
	for room in [MENS, WOMENS]:
		for stall in stalls(room):
			var h := HidingSpot.make(parent, Vector3(room.end.x - 0.57, 0.46, stall.z), PI / 2.0, "cabinet", Vector3(0.7, 1.1, 0.8))
			h.name = "Hide_stall_%d" % out.size()
			if out.size() < leaves.size():
				leaves[out.size()].spot = h
			out.append(h)
	var locker := HidingSpot.make(parent, SECURITY_LOCKER, PI, "locker", Vector3(0.5, 1.8, 0.56))
	locker.name = "Hide_locker"
	out.append(locker)
	# The locker's own door (Openable) gives way to hiding in it: E hides you.
	if locker.is_inside_tree():
		Openable.retire_near(locker, locker.global_position)
	else:
		locker.ready.connect(func(): Openable.retire_near(locker, locker.global_position), CONNECT_ONE_SHOT)
	return out


## The hall shutter's gear train (SHUTTER_GEARS), under `parent`. It drives `gate`
## (a Shutter): jammed, the shutter stops where it is. With no gate it's the drive
## on a night nobody has a reason to touch it: standing still (run_gears), and not
## something to press.
static func shutter_gears(parent: Node3D, gate: Node = null) -> GearTrain:
	var g := GearTrain.make(parent, "hall_shutter", SHUTTER_GEARS, 0.0, gate)
	if gate == null:
		g.enabled = false
		run_gears(g, false)
	return g


## Start or stop a gear train that drives nothing: its gears and its hum.
static func run_gears(g: GearTrain, on: bool) -> void:
	g.set_process(on)
	for c in g.get_children():
		if c is AudioStreamPlayer3D and str(c.name).begins_with("Loop_"):
			c.stream_paused = not on


## The hall's shutter as the motor-driven roller it is (the kit's Shutter) with
## its gear train, under `parent`: up, and still until it's given a cycle.
## Returns [the Shutter, its GearTrain].
static func hall_shutter(parent: Node3D) -> Array:
	var s := Shutter.make(parent, "hall", SHUTTER_AT, Vector3(SHUTTER_SIZE.z, SHUTTER_SIZE.y, SHUTTER_SIZE.x), 90.0, true)
	return [s, shutter_gears(parent, s)]


## Real extinguishers on the wall brackets (EXTINGUISHERS), to take down and use.
## Where these hang, the dressing leaves its own cans off.
static func extinguishers(parent: Node3D) -> Array[GearPickup]:
	var out: Array[GearPickup] = []
	for e in EXTINGUISHERS:
		var g := GearPickup.make(parent, Counterplay.EXTINGUISHER, e[0] + Basis(Vector3.UP, deg_to_rad(e[1])) * EXTINGUISHER_FOOT, e[1])
		g.name = "Extinguisher_%d" % out.size()
		out.append(g)
	return out


## Build the floor under `geo`.
static func build(geo: Node3D) -> void:
	for r in rooms():
		var gaps := gaps_of(r[0])
		for wall in (r[4] if r.size() > 4 else []):
			gaps.append({"wall": wall, "at": 0.0, "width": maxf(r[0].size.x, r[0].size.y), "height": r[1]})
		_room(geo, r[0], r[1], r[2], r[3], gaps)
	GroundVents.build(geo)
	GroundDock.build(geo)
	_cable_run(geo)
	for o in windows():
		_window(geo, o)
	for o in openings():
		if o.size() > 6:
			_see_through(Greybox.box(geo, Vector3(o[1], (o[4] + o[5]) / 2.0, o[2]), Vector3(o[3], o[4] - o[5], 0.05), STEEL, "ServingGrille"), 0.5)
	_lobby(geo)
	_hall(geo)
	_back(geo)
	_back_of_house(geo)
	_lift_hall(geo)
	_closet(geo)
	# The manager's office: two partitions across Facilities' north-east corner.
	Greybox._wall(geo, mid(MANAGER), span(MANAGER, BACK_H), "w", WALL, [gap(MANAGER, "w", MANAGER_DOOR.y, 1.2, 2.2)], 0.2)
	Greybox._wall(geo, mid(MANAGER), span(MANAGER, BACK_H), "s", WALL, [gap(MANAGER, "s", MANAGER_WINDOW.x, 3.0, WINDOW_HEAD, WINDOW_SILL)], 0.2)


## A room, as Greybox.room builds one, but for its floor: a thin slab (FLOOR_T)
## that lies on the ducts under it, in pieces round the openings its floor grilles
## cover (GroundVents.holes_in). The lobby's pieces come first, the biggest named
## "Floor".
static func _room(geo: Node3D, room: Rect2, height: float, floor_color: Color, wall_color: Color, gaps: Array) -> void:
	for piece in floor_pieces(room, GroundVents.holes_in(room), GroundVents.INNER.x):
		var slab := Greybox.box(geo, Vector3(piece.get_center().x, -FLOOR_T / 2.0, piece.get_center().y), Vector3(piece.size.x, FLOOR_T, piece.size.y), floor_color, "Floor")
		slab.set_meta("room", room)  # one room's floor, however many pieces (ArtPerf: props draw across the room)
		if room == LOBBY:
			Sfx.mark_surface(slab, "carpet")
	var c := mid(room)
	var size := span(room, height)
	for piece in pieces(room, ceiling_holes(room)):
		Greybox.box(geo, Vector3(piece.get_center().x, height + 0.1, piece.get_center().y), Vector3(piece.size.x, 0.2, piece.size.y), Color(0.6, 0.6, 0.58), "Ceiling")
	for wall in ["n", "s", "e", "w"]:
		Greybox._wall(geo, c, size, wall, wall_color, gaps.filter(func(g): return g.wall == wall), 0.2)


## `room` cut into rectangles round square `holes` (their middles, each `wide`
## across): strips west to east, the biggest piece first.
static func floor_pieces(room: Rect2, holes: Array, wide: float) -> Array[Rect2]:
	var squares: Array = holes.map(func(h: Vector2): return Rect2(h.x - wide / 2.0, h.y - wide / 2.0, wide, wide))
	return pieces(room, squares)


## `room` cut into rectangles round the `holes` (Rect2s) in it: strips west to
## east, the biggest piece first.
static func pieces(room: Rect2, holes: Array) -> Array[Rect2]:
	var cuts := [room.position.x, room.end.x]
	for h: Rect2 in holes:
		for x in [h.position.x, h.end.x]:
			if x > room.position.x + 0.01 and x < room.end.x - 0.01:
				cuts.append(x)
	cuts.sort()
	var out: Array[Rect2] = []
	for i in cuts.size() - 1:
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.01:
			continue
		var taken := []
		for h: Rect2 in holes:
			if h.position.x < (x0 + x1) / 2.0 and h.end.x > (x0 + x1) / 2.0:
				taken.append(Vector2(h.position.y, h.end.y))
		for z: Vector2 in Traversal._minus(Vector2(room.position.y, room.end.y), taken):
			out.append(Rect2(x0, z.x, x1 - x0, z.y - z.x))
	out.sort_custom(func(p: Rect2, q: Rect2): return p.get_area() > q.get_area())
	return out


## The openings in a room's ceiling: the cable run's slot over the IT closet, and
## its way down into Building Services.
static func ceiling_holes(room: Rect2) -> Array:
	if room == IT_CLOSET:
		return [Rect2(CABLE_RUN_SLOT.position, CABLE_RUN_SLOT.size + Vector2(0.1, 0))]  # and over the wall's top
	if room == BUILDING_SERVICES:
		var w: float = CABLE_RUN_INNER.x
		return [Rect2(CABLE_RUN_DROP.x - w / 2.0, CABLE_RUN_DROP.y - w / 2.0, w, w)]
	return []


## The cable run's crawl space (see IT_CLOSET_H): a duct from over the slot, east
## across the void and over Building Services' ceiling, a turn north and a hole
## down onto the air handler; a collar closes the gap between that ceiling and
## the duct, and from the air handler's top Space climbs back up into it.
static func _cable_run(geo: Node3D) -> Array[MovementVolume]:
	var y := CABLE_RUN_Y
	var w: float = CABLE_RUN_INNER.x
	var slot := CABLE_RUN_SLOT
	var turn := Vector3(CABLE_RUN_DROP.x, y, CABLE_RUN_Z)
	var runs := [
		[Vector3(slot.position.x, y, CABLE_RUN_Z), turn],
		[turn, Vector3(CABLE_RUN_DROP.x, y, CABLE_RUN_DROP.y - w / 2.0)],
	]
	var holes := [Vector3(CABLE_RUN_DROP.x, y, CABLE_RUN_DROP.y)]
	for i in int(round(slot.size.x / w)):
		holes.append(Vector3(slot.position.x + w * (i + 0.5), y, CABLE_RUN_Z))
	var vols := Traversal.ducts(geo, runs, CABLE_RUN_INNER, [], holes)
	var top: float = BACK_H + 0.2  # Building Services' ceiling, its top
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var along_x: bool = side.x == 0.0
		Greybox.box(geo, Vector3(CABLE_RUN_DROP.x, (top + y) / 2.0, CABLE_RUN_DROP.y) + side * (w / 2.0 + 0.04),
			Vector3(w + 0.16 if along_x else 0.08, y - top, 0.08 if along_x else w + 0.16), Color(0.33, 0.35, 0.38), "DropCollar")
	var up := Traversal.hatch(geo, Vector3(CABLE_RUN_DROP.x, y, CABLE_RUN_DROP.y), Vector2(w, w), Vector3(CABLE_RUN_DROP.x, y, CABLE_RUN_DROP.y + w))
	up.name = "CableRunClimbOut"
	vols.append(up)
	return vols


## The cable run's own cable and where it's tied (Level 0 and Level 4 each make
## theirs: it moves). It stays on its anchor: floor G's gear never leaves the floor.
static func cable_anchor(geo: Node3D) -> CableAnchor:
	var edge := Vector3(IT_CLOSET.end.x - 0.1, CABLE_RUN_Y, CABLE_RUN_Z)
	var anchor := CableAnchor.make(geo, edge, Vector3.LEFT, CABLE_RUN_Y, true, CABLE_TIE)
	anchor.name = "CableRunAnchor"
	Greybox.panel(anchor, Vector3(0, 0.09, -0.03), Vector3(0.1, 0.48, 0.06), Color(0.32, 0.33, 0.34))  # a bracket on the duct's wall, on its inside face
	# The tie is on the duct's wall, not in it: what you reach for stops at the
	# wall's face, and the spare coil hangs on the bracket.
	for c in anchor.get_children():
		if c is CollisionShape3D:
			(c.shape as BoxShape3D).size = Vector3(0.25, 0.6, 0.12)
			c.position.z = -0.06
	if anchor.coil:
		anchor.coil.rotation_degrees.x = 90.0
		anchor.coil.position = Vector3(0, -0.12, -0.085)
	return anchor


## The pane in a window (an opening with a sill): solid, and seen through.
static func _window(geo: Node3D, o: Array) -> void:
	var tall: float = o[4] - o[5]
	var size := Vector3(o[3], tall, 0.04) if o[0] == "x" else Vector3(0.04, tall, o[3])
	_see_through(Greybox.box(geo, Vector3(o[1], o[5] + tall / 2.0, o[2]), size, Color(0.7, 0.8, 0.82), "Window"), 0.2, 0.05)


## Make a Greybox piece one you see through (glass, a grille, mesh): it stays solid.
static func _see_through(body: StaticBody3D, alpha: float, roughness := 0.6) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			var mat := StandardMaterial3D.new()
			var tint: Color = ((c as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
			mat.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = roughness
			(c as MeshInstance3D).material_override = mat
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The ordinary doors (DOORS), under `parent`, named `prefix` + id. Returns them by
## id. The staff rooms' (LOCKED) are locked.
static func doors(parent: Node3D, prefix: String = "") -> Dictionary:
	var made := {}
	for d in DOORS:
		var door := Door.create(parent, prefix + d[0], d[1], d[2]).make_hinged(d[3], d[4])
		door.locked = d[0] in LOCKED
		made[d[0]] = door
	return made


## The front doors, under `parent`: they slide aside.
static func front_doors(parent: Node3D, id: String) -> Door:
	var d := Door.create(parent, id, FRONT_AT, FRONT_SIZE, FRONT_COLOR)
	d.slide_axis = Vector3.RIGHT
	return d


static func _lobby(geo: Node3D) -> void:
	var north := LOBBY.position.y
	var south := LOBBY.end.y
	# The sign wall behind the front office, the company's name on it.
	Greybox.box(geo, mid(SIGN_WALL, SIGN_WALL_H / 2.0), span(SIGN_WALL, SIGN_WALL_H), Color(0.5, 0.38, 0.26), "SignWall")
	Greybox.label(geo, Vector3(DESK.x, 3.0, SIGN_WALL.end.y + 0.02), "HALCYON DATA SYSTEMS", 160, Color(0.15, 0.2, 0.35))
	Greybox.label(geo, Vector3(DESK.x, 2.55, SIGN_WALL.end.y + 0.02), "Data you can trust.", 64, Color(0.25, 0.25, 0.3))
	Greybox.label(geo, Vector3(FRONT_AT.x, 2.8, south - 0.15), "EXIT", 72, Color(0.8, 0.15, 0.1), 180)
	# Reception desk with side partitions: the only way behind it is over the desk.
	Greybox.box(geo, DESK, DESK_SIZE, Color(0.42, 0.3, 0.22), "Desk")
	var behind := (DESK.z - DESK_SIZE.z / 2.0) - north  # from the desk's back edge to the north wall
	var partition_z := north + behind / 2.0
	Greybox.box(geo, Vector3(DESK.x - PARTITION_X, 1.1, partition_z), Vector3(0.15, 2.2, behind), Color(0.5, 0.55, 0.6), "PartitionW")
	Greybox.box(geo, Vector3(DESK.x + PARTITION_X, 1.1, partition_z), Vector3(0.15, 2.2, behind), Color(0.5, 0.55, 0.6), "PartitionE")
	Greybox.label(geo, Vector3(DESK.x, 1.3, DESK.z + DESK_SIZE.z / 2.0 + 0.02), "FRONT DESK", 64, Color(0.85, 0.8, 0.6))
	Greybox.label(geo, Vector3(VISITOR_DOOR.x + 0.12, SIGN_Y, VISITOR_DOOR.y), "VISITOR BADGES", 36, SIGN_INK, 90)
	# A side table behind the desk (Level 0 keeps the walkie-talkies' dock on it).
	Greybox.box(geo, CHARGER_TABLE, Vector3(1.2, 0.04, 0.6), Color(0.45, 0.35, 0.2), "TableCharger")
	for leg in [Vector3(-0.55, 0, -0.25), Vector3(0.55, 0, -0.25), Vector3(-0.55, 0, 0.25), Vector3(0.55, 0, 0.25)]:
		Greybox.box(geo, Vector3(CHARGER_TABLE.x, 0.33, CHARGER_TABLE.z) + leg, Vector3(0.05, 0.66, 0.05), Color(0.3, 0.3, 0.32), "TableChargerLeg")
	# Waiting area chairs by the front doors (cover, atmosphere), facing the coffee table.
	for x in [-6.0, -4.8, 4.8, 6.0]:
		Greybox.box(geo, Vector3(FRONT_AT.x + x, 0.25, south - 2.5), Vector3(0.9, 0.5, 0.9), Color(0.3, 0.12, 0.12), "Chair")
		Seat.create_at(geo, Vector3(FRONT_AT.x + x, 0.5, south - 2.5), 0.0, Vector2(0.8, 0.8))
	Greybox.box(geo, Vector3(FRONT_AT.x - 5.4, 0.2, south - 4.2), Vector3(2.0, 0.4, 0.8), Color(0.35, 0.28, 0.2), "Table")


## The hall east to the lift hall.
static func _hall(geo: Node3D) -> void:
	Greybox.label(geo, Vector3(HALL.end.x - 0.12, 2.72, HALL_Z), "ELEVATORS  >", 64, Color(0.7, 0.1, 0.1), -90)
	# Over the staff rooms' doors, on the hall's side of each.
	Greybox.label(geo, Vector3(SECURITY_DOOR.x, SIGN_Y, SECURITY_DOOR.y - 0.12), "SECURITY", 36, SIGN_INK, 180)
	Greybox.label(geo, Vector3(CONFERENCE_DOOR.x, SIGN_Y, CONFERENCE_DOOR.y - 0.12), "CONFERENCE ROOM", 36, SIGN_INK, 180)
	Greybox.label(geo, Vector3(FACILITIES_DOOR.x, SIGN_Y, FACILITIES_DOOR.y + 0.12), "FACILITIES", 36, SIGN_INK)
	Greybox.label(geo, Vector3(MANAGER_DOOR.x - 0.12, SIGN_Y, MANAGER_DOOR.y), "FACILITIES MANAGER", 36, SIGN_INK, -90)  # inside Facilities


## The north corridor behind the lobby and the rooms off it, and the dark east corridor.
static func _back(geo: Node3D) -> void:
	var sign_z := CORRIDOR.position.y + 0.12  # on the corridor's north wall
	Greybox.label(geo, Vector3(MAILROOM_DOOR_X, SIGN_Y, sign_z), "MAILROOM", 36, SIGN_INK)
	Greybox.label(geo, Vector3(MENS_DOOR_X, SIGN_Y, sign_z), "MEN", 36, SIGN_INK)
	Greybox.label(geo, Vector3(JANITOR_DOOR_X, SIGN_Y, sign_z), "JANITOR", 36, SIGN_INK)
	Greybox.label(geo, Vector3(WOMENS_DOOR_X, SIGN_Y, sign_z), "WOMEN", 36, SIGN_INK)
	Greybox.label(geo, Vector3(CAFETERIA_DOOR_X, 2.8, sign_z), "CAFETERIA", 48, SIGN_INK)
	Greybox.label(geo, Vector3(IT_DOOR_X, SIGN_Y, sign_z), "IT", 36, SIGN_INK)
	# The rooms behind rooms: receiving off the mailroom, the kitchen off the
	# cafeteria, Building Services off the dark corridor.
	Greybox.label(geo, Vector3(RECEIVING_DOOR.x, SIGN_Y, RECEIVING_DOOR.y + 0.12), "RECEIVING", 36, SIGN_INK)
	Greybox.label(geo, Vector3(KITCHEN_DOOR.x, SIGN_Y, KITCHEN_DOOR.y + 0.12), "KITCHEN", 36, SIGN_INK)
	Greybox.label(geo, Vector3(BUILDING_SERVICES_DOOR.x, SIGN_Y, BUILDING_SERVICES_DOOR.y + 0.12), "BUILDING SERVICES", 36, SIGN_INK)

	# Mailroom. Pigeonholes, a sorting table, a cart.
	Greybox.box(geo, PIGEONHOLES, Vector3(5.5, 2.2, 0.6), Color(0.45, 0.38, 0.28), "Pigeonholes")
	Greybox.box(geo, SORTING_TABLE, Vector3(3.0, 0.9, 1.2), Color(0.5, 0.45, 0.38), "SortingTable")
	Greybox.box(geo, MAIL_CART, Vector3(1.0, 1.0, 1.4), Color(0.35, 0.35, 0.38), "MailCart")

	# Restrooms: sinks along the west wall, and two stalls along the east wall with
	# a wide aisle in front of them.
	var panel := Color(0.55, 0.6, 0.62)
	for room in [MENS, WOMENS]:
		Greybox.box(geo, at(room, 0.37, 0.45, 5.0), Vector3(0.5, 0.9, 2.0), Color(0.85, 0.85, 0.82), "Sinks")  # against the wall's tiles, not in the wall
		var front: float = room.end.x - STALL.x  # the stalls' fronts
		var jamb := (STALL.y - STALL_DOORWAY) / 2.0  # the panel either side of a stall's doorway
		for stall in stalls(room):
			Greybox.box(geo, Vector3(stall.x, 1.0, stall.z + STALL.y / 2.0), Vector3(STALL.x, 2.0, 0.05), panel, "StallWall")  # its south side
			for side in [-1.0, 1.0]:
				Greybox.box(geo, Vector3(front, 1.0, stall.z + side * (STALL.y - jamb) / 2.0), Vector3(0.05, 2.0, jamb), panel, "StallWall")

	# Cafeteria. Tables to hop, a serving counter, vending machines.
	for tx in CAFE_TABLES_X:
		for tz in CAFE_TABLES_Z:
			Greybox.box(geo, Vector3(tx, 0.375, tz), Vector3(2.0, 0.75, 1.0), Color(0.55, 0.42, 0.3), "CafTable")
	Greybox.box(geo, SERVING_COUNTER, SERVING_COUNTER_SIZE, Color(0.6, 0.6, 0.62), "ServingCounter")
	Greybox.box(geo, VENDING_AT, VENDING_SIZE, Color(0.25, 0.3, 0.5), "VendingMachine")
	Greybox.box(geo, VENDING_AT + VENDING_NEXT, VENDING_SIZE, Color(0.6, 0.15, 0.12), "VendingMachine")

	# IT closet. Shelves of spares and a patch panel.
	Greybox.box(geo, at(IT_CLOSET, 0.4, 1.0, 3.0), Vector3(0.6, 2.0, 3.4), Color(0.4, 0.4, 0.42), "SpareShelf")
	Greybox.box(geo, at(IT_CLOSET, IT_CLOSET.size.x - 0.3, 1.3, 1.5), Vector3(0.3, 1.2, 1.6), Color(0.12, 0.12, 0.14), "PatchPanel")
	Greybox.box(geo, IT_CRATE, Vector3(0.8, 0.6, 0.6), Color(0.45, 0.35, 0.2), "Crate")

	# The dark east corridor and its passage south to the hall. No working lights.
	Greybox.panel(geo, DEAD_LIGHT, Vector3(1.2, 0.05, 0.3), Color(0.3, 0.3, 0.3))  # a dead light


## What stands in the back of house, behind the staff's locked doors: the
## kitchen's pass counter and walk-in, Building Services' air handler, and
## receiving's roll-up door, racking and parcel cage. Their furniture is
## DressGroundBack's.
static func _back_of_house(geo: Node3D) -> void:
	# The kitchen: the pass under the hatch, and the walk-in, panelled to the ceiling.
	Greybox.box(geo, PASS_COUNTER, PASS_COUNTER_SIZE, STEEL, "PassCounter")
	var panel := Color(0.8, 0.81, 0.8)
	var t := 0.1
	var wi := WALK_IN
	Greybox.box(geo, Vector3(wi.get_center().x, BACK_H / 2.0, wi.end.y - t / 2.0), Vector3(wi.size.x, BACK_H, t), panel, "WalkIn")  # its south side
	_side_with_doorway(geo, wi.position.x + t / 2.0, wi.position.y, wi.end.y, WALK_IN_DOOR.z, WALK_IN_DOOR_SIZE.z, WALK_IN_DOOR_SIZE.y, t, panel, "WalkIn")
	Greybox.box(geo, WALK_IN_DOOR + Vector3(t / 2.0, 0, 0), WALK_IN_DOOR_SIZE, panel.darkened(0.12), "WalkInDoor")  # shut

	# Building Services: the air handler, the plenum that takes its supply down
	# into the floor, and the return duct into its top.
	var unit := Color(0.55, 0.6, 0.62)
	var ah := AIR_HANDLER
	Greybox.box(geo, mid(ah, AIR_HANDLER_H / 2.0), span(ah, AIR_HANDLER_H), unit, "AirHandler")
	Greybox.box(geo, PLENUM, PLENUM_SIZE, unit, "Plenum")
	Greybox.box(geo, Vector3(ah.get_center().x, (AIR_HANDLER_H + BACK_H) / 2.0, ah.position.y + 0.8), Vector3(1.2, BACK_H - AIR_HANDLER_H, 1.2), unit, "ReturnDuct")

	# Receiving: the racking; the parcel cage, its gate swung right back against
	# it. Its roll-up door moves, so it isn't here: GroundDock.fit hangs it.
	var rk := RACKING
	var top_deck: float = RACK_DECKS[1]
	for i in RACK_DECKS.size():
		var top: float = RACK_DECKS[i]
		var beam: float = RACK_BEAMS[i]
		Greybox.box(geo, Vector3(rk.get_center().x, top - 0.04, rk.get_center().y), Vector3(rk.size.x, 0.08, rk.size.y), Color(0.7, 0.55, 0.35), "RackDeck")
		Greybox.box(geo, Vector3(rk.end.x - 0.03, top - beam / 2.0, rk.get_center().y), Vector3(0.06, beam, rk.size.y), Color(0.85, 0.42, 0.1), "RackBeam")
	for k in 3:
		var z: float = rk.position.y + 0.04 + k * (rk.size.y - 0.08) / 2.0
		for x in [rk.position.x + 0.04, rk.end.x - 0.04]:
			Greybox.box(geo, Vector3(x, top_deck / 2.0, z), Vector3(0.08, top_deck, 0.08), Color(0.2, 0.3, 0.55), "RackPost")
		# An upright frame is braced corner to corner: nobody gets through one.
		Greybox.box(geo, Vector3(rk.get_center().x, top_deck / 2.0, z), Vector3(rk.size.x - 0.16, top_deck, 0.04), Color(0.2, 0.3, 0.55), "RackFrame")
	var mesh := Color(0.45, 0.47, 0.5)
	var cg := PARCEL_CAGE
	_see_through(Greybox.box(geo, Vector3(cg.get_center().x, BACK_H / 2.0, cg.end.y), Vector3(cg.size.x, BACK_H, 0.06), mesh, "CagePanel"), 0.4)  # its south side
	for piece in _side_with_doorway(geo, cg.position.x, cg.position.y, cg.end.y, CAGE_GATE.z, CAGE_GATE_SIZE.z, CAGE_GATE_SIZE.y, 0.06, mesh, "CagePanel"):
		_see_through(piece, 0.4)
	_see_through(Greybox.box(geo, CAGE_GATE + Vector3(-0.06, 0, -CAGE_GATE_SIZE.z), CAGE_GATE_SIZE, mesh, "CageGate"), 0.4)


## A north-south partition to the ceiling at `x`, from z `north` to `south`, with a
## doorway `wide` and `tall` whose middle is at z `door`. Returns its pieces.
static func _side_with_doorway(geo: Node3D, x: float, north: float, south: float, door: float, wide: float, tall: float, t: float, color: Color, piece_name: String) -> Array:
	var out := []
	var jambs := [[north, door - wide / 2.0, 0.0], [door + wide / 2.0, south, 0.0], [door - wide / 2.0, door + wide / 2.0, tall]]
	for j in jambs:
		out.append(Greybox.box(geo, Vector3(x, (j[2] + BACK_H) / 2.0, (j[0] + j[1]) / 2.0), Vector3(t, BACK_H - j[2], j[1] - j[0]), color, piece_name))
	return out


## The lift hall, through the door at the end of the hall. Two of its three
## lifts are out of service: their doors stay shut.
static func _lift_hall(geo: Node3D) -> void:
	for z in SPARE_LIFTS_Z:
		# Proud of the wall (its face is 0.1 this side of LIFT_AT.x): a door set in the
		# wall with its face on the wall's face flickers.
		Greybox.box(geo, Vector3(LIFT_AT.x - 0.135, Elevator.DOOR_H / 2.0, z), Vector3(0.06, Elevator.DOOR_H, Elevator.DOORWAY), Color(0.55, 0.56, 0.58), "LiftDoorsShut")


## The forgotten storage closet behind the lobby's air return, and the duct to it.
static func _closet(geo: Node3D) -> void:
	Traversal.vent(geo, Vector3(LOBBY.position.x, 0.0, VENT_Z), Vector3(CLOSET.end.x, 0.0, VENT_Z), VENT_SIZE)
	Greybox.box(geo, CLOSET_SHELF, Vector3(0.8, 1.8, 3), Color(0.35, 0.35, 0.35), "Shelf")
