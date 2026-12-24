class_name Level2Floor
extends RefCounted
## Every room, wall and side door of the security floor, from SecurityFloor's room
## table: the arrival lobby and the night-desk reception, the booth corridor, the
## security office, the vestibule and the exit lobby down the east side; the guards'
## rooms along the patrol corridor; the west block (lockers, briefing, Secure Lab B (see
## Level2Lab), interview, observation, the restrooms, the janitor's closet); the lab
## corridor behind it, joined to the patrol corridor by halls at both ends so a chase
## can go round in a loop; and the lab wing beyond. None of it goes down: SEC-EXIT is
## still the only way off the floor.
##
## The side rooms have ordinary doors that shut. Their doorways are too narrow for the
## Watcher's navigation, so a closed side room is somewhere to hide. The rooms the
## rebuild adds stand bare and locked until each one's own PR furnishes it.

const FLOOR := Color(0.27, 0.27, 0.3)
const WALL := Color(0.52, 0.53, 0.5)
const SIDE_DOOR := SecurityFloor.SIDE_DOOR
## Secure Lab B's shell, for Level2Lab and the checks of who's inside.
static var LAB_CENTER := SecurityFloor.mid(SecurityFloor.LAB_B)
static var LAB_SIZE := SecurityFloor.box_size(SecurityFloor.LAB_B)
static var LAB_BOX := SecurityFloor.space(SecurityFloor.LAB_B, 4)
## Each room's own colours, where they aren't FLOOR and WALL.
const COLORS := {
	"office": {"floor": Color(0.2, 0.22, 0.26), "wall": Color(0.46, 0.48, 0.5)},
	"lab_b": {"floor": Color(0.62, 0.63, 0.62), "wall": Color(0.78, 0.8, 0.78)},
}
## The side doors that were there before the rebuild keep their names.
const DOOR_NAMES := {"CAMERA-ROOM": "Door_CameraRoom", "INTERVIEW": "Door_Interview", "BRIEFING": "Door_Briefing", "LOCKERS": "Door_Lockers"}

## The furniture the shell carries across from today's rooms (each room's own PR
## furnishes it properly). DressLevel2 dresses round these.
const NIGHT_DESK := Vector3(-5, 0.55, 11.2)
const INTERVIEW_TABLE := Vector3(-24.5, 0.38, -2)
const BRIEFING_TABLE := Vector3(-24.5, 0.38, -23)
const WHITEBOARD := Vector3(-28.88, 1.5, -23)
const LOCKER_ROWS := [Vector3(-25, 1.0, -33.35), Vector3(-25, 1.0, -30.65)]
const RECORDER_DESK := Vector3(-6.5, 0.4, -27)
const TAPE_RACK := Vector3(-11, 1.0, -31.6)


static func build(level: Node3D) -> void:
	var geo: Node3D = level.geo
	# The lifts' and the stairs' doorways, which only their own rooms have.
	var extra := {
		"landing": [[SecurityFloor.at("arrival_lift"), "z", SecurityFloor.LIFT_DOOR.x, SecurityFloor.LIFT_DOOR.y, 0.0]],
		"exit_lobby": [[SecurityFloor.at("exit_lift"), "x", SecurityFloor.LIFT_DOOR.x, SecurityFloor.LIFT_DOOR.y, 0.0],
			[SecurityFloor.at("stair_1"), "z", SecurityFloor.STAIR_DOOR.x, SecurityFloor.STAIR_DOOR.y, 0.0]],
	}
	var rooms := SecurityFloor.all_rooms()
	for k in rooms:
		var r: Rect2 = rooms[k]
		Greybox.room(geo, SecurityFloor.mid(r), SecurityFloor.box_size(r, SecurityFloor.height(k)), COLORS.get(k, {"floor": FLOOR, "wall": WALL}),
			SecurityFloor.gaps(r, extra.get(k, [])))
	_side_doors(level)
	_furniture(level)
	_badge_office(level)
	_vestibule_cupboard(level)
	_booth_cupboard(level)
	_office(level)
	_kept_rooms(level)
	_staff_rooms(level)
	_equipment_rooms(level)
	Level2Wing.build(level)
	Level2Finds.build(level)
	_lights(level)


## Every side room's door, hinged on its north edge and swinging out into the corridor,
## with its sign over it on the corridor side. The new rooms' doors are locked tonight.
static func _side_doors(level: Node3D) -> void:
	var staff_doors := {}
	for k in SecurityFloor.STAFF_ROOMS:
		staff_doors[SecurityFloor.STAFF_ROOMS[k][1]] = k
	for id in SecurityFloor.DOORS:
		if id in SecurityFloor.DB_DOORS or id == SecurityFloor.BACK_DOOR:
			continue  # the facility's own doors and the office's back door: Level 2 and Level2Lab hang those
		var at: Vector3 = SecurityFloor.DOORS[id]
		var room: Rect2 = SecurityFloor.all_rooms()[SecurityFloor.DOOR_ROOMS[id]]
		var west := SecurityFloor.mid(room).x < at.x  # the room is west of its door
		var door := Door.create(level, id, at + Vector3(0, 1.15, 0), Vector3(0.1, 2.3, SIDE_DOOR)).make_hinged(Vector3(0, 0, -SIDE_DOOR / 2), 90.0 if west else -90.0)
		door.name = DOOR_NAMES.get(id, "Door_" + id)
		door.locked = staff_doors.has(id) and not staff_doors[id] in SecurityFloor.OPEN_ROOMS
		var out := 0.12 if west else -0.12
		var sign := Greybox.label(level.geo, at + Vector3(out, 2.62, 0), SecurityFloor.SIGNS[id], 36, Color(0.15, 0.15, 0.2), 90.0 if west else -90.0)
		sign.name = "Sign_" + id


## Today's furniture in the rooms that kept it.
static func _furniture(level: Node3D) -> void:
	var geo: Node3D = level.geo
	# The night desk, facing whoever comes in from the lifts.
	Greybox.box(geo, NIGHT_DESK, Vector3(3.6, 1.1, 0.7), Color(0.4, 0.36, 0.3), "NightDesk")
	Greybox.box(geo, NIGHT_DESK + Vector3(0, -0.15, 1.4), Vector3(1.0, 0.8, 0.6), Color(0.3, 0.3, 0.32), "NightDeskChair")
	Greybox.label(geo, Vector3(NIGHT_DESK.x, 2.6, SecurityFloor.RECEPTION.position.y + 0.12), "NIGHT DESK", 48, Color(0.75, 0.75, 0.7))
	# The interview room: a table, two chairs, and the one-way glass in its south wall.
	Greybox.box(geo, INTERVIEW_TABLE, Vector3(1.6, 0.76, 0.9), Color(0.36, 0.3, 0.25), "InterviewTable")
	for dx in [-1.3, 1.3]:
		Greybox.box(geo, Vector3(INTERVIEW_TABLE.x + dx, 0.25, INTERVIEW_TABLE.z), Vector3(0.45, 0.5, 0.45), Color(0.25, 0.25, 0.27), "Chair")
	Greybox.panel(geo, Vector3(SecurityFloor.mid(SecurityFloor.INTERVIEW).x, 1.6, SecurityFloor.INTERVIEW.end.y - 0.12), Vector3(2.0, 1.0, 0.03), Color(0.08, 0.09, 0.1), 0.2)
	# Rourke wrote his statement before the crew had even badged in: the time is blank.
	# badge_log fills it in, and says where he really was at 23:40.
	var statement := Document.place(geo, SecurityFloor.at("incident_statement"), SecurityFloor.yaw("incident_statement"), "Incident statement", [
		"HALCYON DATA SYSTEMS  -  SECURITY INCIDENT STATEMENT",
		"Reporting officer: ROURKE, D.   Badge R-0117",
		"Location: Secure Lab B",
		{"text": "Dr. Vale found injured in her lab.", "hand": true},
		{"text": "Contractors (Byte-Right IT) entered SECLAB-B at __:__.", "hand": true},
		{"text": "I was at the night desk all evening.", "hand": true},
		"Signed: ____________",
	], true, "clipboard")
	# His badge number is a piece of his statement's own case (M5), which opens
	# once the lab door is open.
	statement.pieces = [{"case": "statement", "piece": "badge", "text": "R-0117", "kind": "value"}]
	if level.has_method("_on_statement_read"):
		statement.read_by.connect(level._on_statement_read)
	# The briefing room: a long table, and the whiteboard on its west wall.
	Greybox.box(geo, BRIEFING_TABLE, Vector3(1.2, 0.76, 4.0), Color(0.36, 0.3, 0.25), "BriefingTable")
	Greybox.panel(geo, WHITEBOARD, Vector3(0.03, 1.1, 2.2), Color(0.9, 0.9, 0.88))
	# Tonight's night shift, with badge numbers: another way to the night lead's name.
	var roster: Array = [
		"NIGHT SHIFT  -  THU 10/15",
		{"columns": ["NAME", "BADGE", ""], "widths": [3.2, 1.6, 1.6], "text": "NAME  BADGE"},
	]
	for r in level.data.get("roster", []):
		# The lead is marked; a red pen goes through the rest.
		var row := {"row": [r[0], r[1], "LEAD"], "text": "%s  %s  %s" % r, "hand": true}
		if r[2] != "LEAD":
			row = {"row": [r[0], r[1], ""], "over": r[2], "text": "%s  %s  %s" % r, "hand": true}
		roster.append(row)
	Document.place(geo, SecurityFloor.at("night_roster"), SecurityFloor.yaw("night_roster"), "Night shift roster", roster, false, "paper", Vector2(1.6, 0.9)).clues = [
		{"case": "pin", "text": "The briefing room roster lists tonight's night shift, with badge numbers. The lead is marked LEAD."},
	]
	# The locker room: two rows of lockers, with room to crouch behind the far row.
	for at in LOCKER_ROWS:
		Greybox.box(geo, at, Vector3(3.6, 2.0, 0.5), Color(0.3, 0.34, 0.3), "LockerRow")
	Greybox.box(geo, Vector3(LOCKER_ROWS[0].x, 0.22, (LOCKER_ROWS[0].z + LOCKER_ROWS[1].z) / 2.0), Vector3(2.4, 0.44, 0.4), Color(0.4, 0.33, 0.24), "Bench")
	# The CCTV room: the recorders on the east wall, and the tapes nobody pulled.
	for i in 3:
		Greybox.panel(geo, Vector3(RECORDER_DESK.x + 0.36, 1.5, RECORDER_DESK.z - 1.1 + i * 1.1), Vector3(0.04, 0.6, 0.9), Color(0.1, 0.12, 0.12), 0.3)
	Greybox.box(geo, TAPE_RACK, Vector3(3.0, 2.0, 0.5), Color(0.25, 0.25, 0.26), "TapeRack")


static func _lights(level: Node3D) -> void:
	var p := SecurityFloor.PATROL
	var z := p.position.y + 4.0
	while z < p.end.y:
		level.add_light("patrol", Vector3(p.position.x + p.size.x / 2.0, 3.2, z), 6.0, 0.7)
		z += 7.0
	for x in [-11.0, -3.0]:
		level.add_light("reception", Vector3(x, 3.2, 14), 7.0, 0.9)
	var s := SecurityFloor.SERVICE
	for sz in [-30.0, -17.0, -4.0, 9.0]:
		level.add_light("service", Vector3(s.position.x + s.size.x / 2.0, 3.2, sz), 6.0, 0.4)
	for hall in [SecurityFloor.NORTH_HALL, SecurityFloor.SOUTH_HALL]:
		level.add_light("service", SecurityFloor.mid(hall, 3.2), 6.0, 0.4)
	for r in [SecurityFloor.INTERVIEW, SecurityFloor.BRIEFING, SecurityFloor.LOCKERS, SecurityFloor.CAMERA_ROOM, SecurityFloor.BADGE,
			SecurityFloor.BREAK, SecurityFloor.MEN, SecurityFloor.WOMEN, SecurityFloor.JANITOR, SecurityFloor.EQUIPMENT, SecurityFloor.SERVER]:
		level.add_light("side_rooms", SecurityFloor.mid(r, 3.2), 7.0, 0.7)
	# The lab wing's rooms, each its own group: the wing's lighting panel (Level2LabPower,
	# X3) puts them on its fuses, and Lab A's is missing tonight. The long ones get two;
	# the labs' over each aisle, so both faces of an island catch one.
	for r in [SecurityFloor.RESEARCH, SecurityFloor.LAB_STORES]:
		level.add_light("wing_" + _room_key(r), SecurityFloor.mid(r, 3.2), 7.0, 0.7)
	for dz in [-3.0, 3.0]:
		level.add_light("wing_lab_support", SecurityFloor.mid(SecurityFloor.LAB_SUPPORT, 3.2) + Vector3(0, 0, dz), 7.0, 0.7)
	for r in [SecurityFloor.LAB_A, SecurityFloor.LAB_C]:
		for off in [Vector3(2.2, 0, -2.5), Vector3(-2.2, 0, 2.5)]:
			level.add_light("wing_" + _room_key(r), SecurityFloor.mid(r, 3.2) + off, 7.0, 0.7)
	FlickerLight.attach(level.lights["service"][0], 0.3)


## The badge office, where guards' badges are made and the readers' log is kept: its
## counter (somewhere to hide, under it) and a filing cabinet. The reader, its card and
## the shift notice come here from the booth (badge_office_* places, Playtest fixes).
static func _badge_office(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var at := SecurityFloor.at("badge_counter")
	var turn := Basis(Vector3.UP, deg_to_rad(SecurityFloor.yaw("badge_counter")))
	var wood := Color(0.42, 0.36, 0.3)
	# Built facing -Z, turned to face the room: a top on two ends, a modesty panel behind.
	Greybox.box(geo, at + turn * Vector3(0, 0.98, 0), (turn * Vector3(2.4, 0.04, 0.8)).abs(), wood.lightened(0.15), "CounterTop")
	for x in [-1.18, 1.18]:
		Greybox.box(geo, at + turn * Vector3(x, 0.48, 0), (turn * Vector3(0.04, 0.96, 0.8)).abs(), wood, "CounterEnd")
	Greybox.box(geo, at + turn * Vector3(0, 0.48, 0.37), (turn * Vector3(2.28, 0.96, 0.04)).abs(), wood.darkened(0.1), "CounterBack")
	var hide := HidingSpot.make(level, at, deg_to_rad(SecurityFloor.yaw("badge_counter")), "desk", Vector3(1.0, 0.9, 0.7))
	hide.name = "Hide_badge_counter"
	var r := SecurityFloor.BADGE
	# A filing cabinet, drawers facing the room (a block: the floor's dressing adds no solids).
	var cab := Greybox.box(geo, Vector3(r.end.x - 0.4, 0.66, r.end.y - 0.45), Vector3(0.47, 1.32, 0.62), Color(0.55, 0.56, 0.52), "FilingCabinet")
	ArtProps.drawer_fronts(cab, Vector3(0, 0, -0.31), Vector2(0.45, 1.3), 0.0, 4)
	level.idle_spot("badge", SecurityFloor.mid(r, 1.0), Vector3(r.size.x - 0.4, 2.0, r.size.y - 0.4))


## A tall supply cupboard on the vestibule's west wall: somewhere to hide within 12 m of
## the panel and SEC-EXIT (watcher.md's rule).
static func _vestibule_cupboard(level: Node3D) -> void:
	cupboard(level, "vestibule_cupboard")


## The tall supply cupboard by the booth: the first place to hide once the Watcher wakes
## at M7, and the first hiding spot on its floor, so it has the approved scratch inside
## its door (Augustine 2026-12-14): somebody hid here before the crew.
static func _booth_cupboard(level: Node3D) -> void:
	var hide := cupboard(level, "booth_cupboard")
	var at := SecurityFloor.at("booth_cupboard")
	var yaw := SecurityFloor.yaw("booth_cupboard")
	var inside := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, SCRATCH_Y, -CUPBOARD.z / 2.0 + DOOR_T + 0.002)
	var s := Scratch.make(level.geo, at + inside, yaw, BOOTH_SCRATCH, CUPBOARD.z + 0.3)
	s.name = "Scratch_booth_cupboard"
	hide.set_meta("scratch", s)


## The first hiding spot's scratch, word for word as Augustine wrote it (approved
## 2026-12-14, plan/approvals/hiding-spot-scratches.md).
const BOOTH_SCRATCH := "If you're looking at it, it won't go away!"
## Low on the inside of the doors: where a crouched arm reaches across the body.
const SCRATCH_Y := 1.05
## A tall supply cupboard: wide, tall, deep (facing -Z before it's turned).
const CUPBOARD := Vector3(0.9, 2.0, 0.6)
const PANEL_T := 0.02
const DOOR_T := 0.02


## A tall two-door supply cupboard at a named place (the floor under its middle, its
## doors' facing), built hollow so whoever hides inside sees the backs of its doors,
## with a cabinet hide in it named Hide_<place>. Returns the hide.
static func cupboard(level: Node3D, place: String, paint := Color(0.5, 0.52, 0.5), prefix := "SupplyCupboard") -> HidingSpot:
	var geo: Node3D = level.geo
	var at := SecurityFloor.at(place)
	var yaw := deg_to_rad(SecurityFloor.yaw(place))
	var turn := Basis(Vector3.UP, yaw)
	var c := CUPBOARD
	var put := func(center: Vector3, size: Vector3, color: Color, part: String) -> void:
		Greybox.box(geo, at + turn * center, (turn * size).abs(), color, prefix + part)
	# Sides the full depth; the top, back and plinth between them, none overlapping.
	for sx in [-1.0, 1.0]:
		put.call(Vector3(sx * (c.x / 2.0 - PANEL_T / 2.0), c.y / 2.0, 0), Vector3(PANEL_T, c.y, c.z), paint, "Side")
	var inner := c.x - 2.0 * PANEL_T
	put.call(Vector3(0, c.y - PANEL_T / 2.0, 0), Vector3(inner, PANEL_T, c.z), paint, "Top")
	put.call(Vector3(0, (c.y - PANEL_T + 0.08) / 2.0, c.z / 2.0 - PANEL_T / 2.0), Vector3(inner, c.y - PANEL_T - 0.08, PANEL_T), paint, "Back")
	put.call(Vector3(0, 0.04, 0), Vector3(inner, 0.08, c.z), paint.darkened(0.3), "Plinth")
	# Two doors between the sides, a hair proud of them, with a gap between, and handles.
	var door_w := (inner - 0.004) / 2.0
	for sx in [-1.0, 1.0]:
		var dx: float = sx * (door_w / 2.0 + 0.002)
		put.call(Vector3(dx, (c.y - PANEL_T + 0.08) / 2.0, -c.z / 2.0 + DOOR_T / 2.0 - 0.006), Vector3(door_w, c.y - PANEL_T - 0.08 - 0.004, DOOR_T), paint.lightened(0.08), "Door")
		put.call(Vector3(sx * 0.03, 1.05, -c.z / 2.0 - 0.02), Vector3(0.02, 0.14, 0.02), Color(0.7, 0.7, 0.68), "Handle")
	var hide := HidingSpot.make(level, at, yaw, "cabinet", c)
	hide.name = "Hide_" + place
	return hide


# --- The security office's night shift ---------------------------------------------
## The office's chairs (the floor under each, its facing: a chair faces its desk) and
## what they're pulled up to: the two operators at the monitor wall, the shift lead's
## desk in the middle of the floor, the night desk and the back desk. Each is a block
## the dressing swaps for a real chair (sittable), so bodies still bump into them.
const OFFICE_CHAIRS := [
	[Vector3(-9.2, 0, -1.6), 90.0], [Vector3(-9.2, 0, 0.6), 90.0],  # the monitor wall
	[Vector3(4.45, 0, -4.5), 90.0],  # the shift lead, facing the monitor wall over the desk
	[Vector3(-5.2, 0, 0.0), 90.0], [Vector3(-5.2, 0, 2.4), 90.0],  # the dispatchers, behind the operators
	[Vector3(8.5, 0, 4.0), 0.0],  # the night desk
	[Vector3(-6.6, 0, -9.6), 0.0],  # the back desk
	# The day shift's two pods of desks, two seats a side.
	[Vector3(5.75, 0, -7.8), -90.0], [Vector3(5.75, 0, -6.2), -90.0], [Vector3(8.25, 0, -7.8), 90.0], [Vector3(8.25, 0, -6.2), 90.0],
	[Vector3(5.75, 0, -1.8), -90.0], [Vector3(5.75, 0, -0.2), -90.0], [Vector3(8.25, 0, -1.8), 90.0], [Vector3(8.25, 0, -0.2), 90.0],
]
const CHAIR_BLOCK := Vector3(0.5, 0.9, 0.5)
## The shift lead's desk, long side to the room, a monitor on it facing the chair.
const LEAD_DESK := Vector3(3.5, 0.4, -4.5)
const LEAD_DESK_SIZE := Vector3(0.9, 0.8, 1.8)
## The dispatchers' two desks, a row behind the monitor wall's operators, each with
## a monitor facing its chair. Low, so the booth's window still sees past them.
const OPERATOR_DESKS := [Vector3(-6.0, 0.4, 0.0), Vector3(-6.0, 0.4, 2.4)]
const OPERATOR_DESK_SIZE := Vector3(0.8, 0.8, 1.6)
## The day shift's pods in the east half of the floor: two desks back to back, a
## monitor on each side facing its chair; empty at night, the lane to the east wall
## (where the Watcher waits behind the gear lockers) left clear.
const PODS := [Vector3(7.0, 0.4, -7.0), Vector3(7.0, 0.4, -1.0)]
const POD_SIZE := Vector3(1.6, 0.8, 3.2)
## The printer table against the south wall, the printer and the fax on it.
const PRINTER_TABLE := Vector3(6.0, 0.375, -12.14)
const PRINTER_TABLE_SIZE := Vector3(1.6, 0.75, 0.7)
## Two filing cabinets against the east wall, drawers to the room.
const OFFICE_CABINETS := [Vector3(11.58, 0.66, -0.2), Vector3(11.58, 0.66, -0.7)]
## The coffee counter in the north-east corner, by the night desk.
const COFFEE_COUNTER := Vector3(11.58, 0.45, 4.9)
const COFFEE_COUNTER_SIZE := Vector3(0.6, 0.9, 1.2)


## The office furnished as the night shift left it: chairs at every desk, the shift
## lead's desk, the day shift's pods, the printer table, filing cabinets that open,
## and the coffee counter.
static func _office(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var seat := Color(0.16, 0.17, 0.2)
	for c in OFFICE_CHAIRS:
		Greybox.box(geo, c[0] + Vector3(0, CHAIR_BLOCK.y / 2.0, 0), CHAIR_BLOCK, seat, "OfficeSeat")
	Greybox.box(geo, LEAD_DESK, LEAD_DESK_SIZE, Color(0.36, 0.3, 0.25), "ShiftLeadDesk")
	for at in OPERATOR_DESKS:
		Greybox.box(geo, at, OPERATOR_DESK_SIZE, Color(0.36, 0.3, 0.25), "OperatorDesk")
	for at in PODS:
		Greybox.box(geo, at, POD_SIZE, Color(0.36, 0.3, 0.25), "PodDesk")
	Greybox.box(geo, PRINTER_TABLE, PRINTER_TABLE_SIZE, Color(0.36, 0.3, 0.25), "PrinterTable")
	for at in OFFICE_CABINETS:
		var cab := Greybox.box(geo, at, Vector3(0.62, 1.32, 0.47), Color(0.55, 0.56, 0.52), "FilingCabinet")
		ArtProps.drawer_fronts(cab, Vector3(-0.31, 0, 0), Vector2(0.45, 1.3), 90.0, 4)
	Greybox.box(geo, COFFEE_COUNTER, COFFEE_COUNTER_SIZE, Color(0.58, 0.42, 0.27), "CoffeeCounter")


# --- The kept rooms furnished --------------------------------------------------------
## Chairs in the kept rooms, as in the office: [the floor under it, its facing].
## The CCTV room's guard at the recorder desk; two in the dark behind the glass.
const KEPT_CHAIRS := [
	[Vector3(-7.6, 0, -27.9), -90.0],  # the CCTV room, at the recorder desk
	[Vector3(-24.8, 0, 2.2), 0.0], [Vector3(-23.2, 0, 2.2), 0.0],  # the observation room, at the glass
]
## The CCTV room's recorder desk, its two pedestals and the kneehole between them
## (somewhere to hide, under it).
const RECORDER_PEDESTAL := 1.2
## The time-lapse recorders' racks along the CCTV room's south wall.
const RECORDER_RACKS := [Vector3(-13.0, 0, -22.41), Vector3(-12.2, 0, -22.41), Vector3(-11.4, 0, -22.41)]
const RACK_SIZE := Vector3(0.6, 1.8, 0.6)
## The locker room's wall lockers (west wall), one of them a hide you see out of; the
## two showers in its south-east corner.
const WALL_LOCKERS := Vector3(-28.64, 1.0, -32.0)
const WALL_LOCKERS_SIZE := Vector3(0.5, 2.0, 7.2)
const LOCKER_HIDE_Z := -29.8
const SHOWERS := [Vector3(-20.9, 0, -27.7), Vector3(-19.7, 0, -27.7)]
const SHOWER := Vector3(1.2, 2.0, 1.2)
## The briefing room's lectern, by the roster board.
const LECTERN := Vector3(-27.9, 0.55, -25.8)
## The interview room's filing cabinet (north-west corner).
const INTERVIEW_CABINET := Vector3(-28.58, 0.66, -4.4)
## The observation room: the shelf under the glass, the recorder on its east end.
const OBSERVATION_SHELF := Vector3(-24.0, 0.45, 1.36)
const OBSERVATION_SHELF_SIZE := Vector3(4.0, 0.9, 0.5)
const OBSERVATION_RECORDER := Vector3(-19.7, 0, 1.41)


## The rooms the floor kept, furnished: the CCTV room, the locker room, briefing,
## interview and observation (Secure Lab B is Level2Lab's). Solids are blocks here;
## the dressing draws them.
static func _kept_rooms(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var seat := Color(0.16, 0.17, 0.2)
	for c in KEPT_CHAIRS:
		Greybox.box(geo, c[0] + Vector3(0, CHAIR_BLOCK.y / 2.0, 0), CHAIR_BLOCK, seat, "OfficeSeat")
	# CCTV: the recorder desk with a kneehole, its racks, and its guard's empty chair.
	var d := RECORDER_DESK
	var grey := Color(0.3, 0.3, 0.32)
	Greybox.box(geo, Vector3(d.x, 0.78, d.z), Vector3(0.8, 0.04, 3.6), grey, "RecorderDesk")
	for sz in [-1.0, 1.0]:
		Greybox.box(geo, Vector3(d.x, 0.38, d.z + sz * (1.8 - RECORDER_PEDESTAL / 2.0)), Vector3(0.8, 0.76, RECORDER_PEDESTAL), grey, "RecorderDeskEnd")
	var hole := 3.6 - 2.0 * RECORDER_PEDESTAL
	Greybox.box(geo, Vector3(d.x + 0.37, 0.38, d.z), Vector3(0.04, 0.76, hole), grey.darkened(0.1), "RecorderDeskBack")
	var under := HidingSpot.make(level, Vector3(d.x - 0.05, 0, d.z), PI / 2.0, "desk", Vector3(hole - 0.1, 0.74, 0.7))
	under.name = "Hide_cctv_desk"
	for at in RECORDER_RACKS:
		Greybox.box(geo, at + Vector3(0, RACK_SIZE.y / 2.0, 0), RACK_SIZE, Color(0.1, 0.1, 0.11), "RecorderRack")
	var cctv := SecurityFloor.CAMERA_ROOM
	level.idle_spot("cctv", SecurityFloor.mid(cctv, 1.0), Vector3(cctv.size.x - 0.4, 2.0, cctv.size.y - 0.4))
	var office := SecurityFloor.OFFICE
	level.idle_spot("office", SecurityFloor.mid(office, 1.0), Vector3(office.size.x - 0.4, 2.0, office.size.y - 0.4))
	# Lockers: a wall of them on the west wall, one you can get into and see out of,
	# and two showers with half-drawn curtains to hide behind.
	Greybox.box(geo, WALL_LOCKERS, WALL_LOCKERS_SIZE, Color(0.3, 0.34, 0.3), "LockerWall")
	var locker := HidingSpot.make(level, Vector3(WALL_LOCKERS.x, 0, LOCKER_HIDE_Z), -PI / 2.0, "locker", Vector3(0.5, 1.8, 0.4))
	locker.name = "Hide_locker_room"
	var tile := Color(0.82, 0.84, 0.84)
	for i in SHOWERS.size():
		var at: Vector3 = SHOWERS[i]
		Greybox.box(geo, Vector3(at.x - SHOWER.x / 2.0, SHOWER.y / 2.0, at.z), Vector3(0.05, SHOWER.y, SHOWER.z - 0.1), tile, "ShowerWall")
		var h := HidingSpot.make(level, at, 0.0, "cabinet", Vector3(SHOWER.x - 0.2, 1.9, SHOWER.z - 0.2))
		h.name = "Hide_shower_%d" % (i + 1)
	# Briefing: the lectern beside the roster board.
	Greybox.box(geo, LECTERN, Vector3(0.6, 1.1, 0.5), Color(0.36, 0.3, 0.25), "Lectern")
	# Interview: a filing cabinet in the corner, drawers to the room.
	var cab := Greybox.box(geo, INTERVIEW_CABINET, Vector3(0.62, 1.32, 0.47), Color(0.55, 0.56, 0.52), "FilingCabinet")
	ArtProps.drawer_fronts(cab, Vector3(0.31, 0, 0), Vector2(0.45, 1.3), -90.0, 4)
	# Observation: the shelf under the glass, the glass from this side, the recorder.
	Greybox.box(geo, OBSERVATION_SHELF, OBSERVATION_SHELF_SIZE, Color(0.36, 0.3, 0.25), "ObservationShelf")
	Greybox.panel(geo, Vector3(SecurityFloor.mid(SecurityFloor.OBSERVATION).x, 1.6, SecurityFloor.OBSERVATION.position.y + 0.12), Vector3(2.0, 1.0, 0.03), Color(0.08, 0.09, 0.1), 0.2)
	Greybox.box(geo, OBSERVATION_RECORDER + Vector3(0, RACK_SIZE.y / 2.0, 0), RACK_SIZE, Color(0.1, 0.1, 0.11), "RecorderRack")
# --- The new staff rooms: the break room, the restrooms, the janitor's closet ------
## A restroom stall (deep along x, wide along z, as on floor G) and its doorway.
const STALL := Vector2(1.6, 1.7)
const STALL_DOORWAY := 1.0
## The break room: the kitchenette on its east wall (counter, fridge), the table in
## the middle you can hide under, its four chairs, the TV on a cart.
const BREAK_COUNTER := Vector3(-6.41, 0.45, -17.6)
const BREAK_COUNTER_SIZE := Vector3(0.6, 0.9, 3.0)
const BREAK_FRIDGE := Vector3(-6.46, 0.9, -20.3)
const BREAK_FRIDGE_SIZE := Vector3(0.7, 1.8, 0.75)
const BREAK_TABLE := Vector3(-11.0, 0, -18.0)
const BREAK_TABLE_SIZE := Vector3(1.8, 0.76, 0.9)
const BREAK_CHAIRS := [[Vector3(-11.5, 0, -18.75), 180.0], [Vector3(-10.5, 0, -18.75), 180.0], [Vector3(-11.5, 0, -17.25), 0.0], [Vector3(-10.5, 0, -17.25), 0.0]]
const CAFE_BLOCK := Vector3(0.45, 0.85, 0.45)
const TV_CART := Vector3(-15.55, 0.4, -21.55)
const TV_CART_SIZE := Vector3(0.6, 0.8, 0.5)
## The janitor's closet: shelves along its north wall, the mop sink in the west
## corner, the cart.
const JANITOR_SHELF := Vector3(-24.0, 1.0, 11.36)
const JANITOR_SHELF_SIZE := Vector3(3.0, 2.0, 0.5)
const MOP_SINK := Vector3(-28.5, 0.15, 11.5)
const JANITOR_CART := Vector3(-21.5, 0.5, 14.4)
const JANITOR_CART_SIZE := Vector3(1.0, 1.0, 0.55)


## Where a point in a restroom built east-side-stalls goes: as built (the men's), or
## turned half round about the room's middle (the women's, whose door is on the east).
static func _turned(room: Rect2, p: Vector3, turn: bool) -> Vector3:
	if not turn:
		return p
	var c := room.get_center()
	return Vector3(2.0 * c.x - p.x, p.y, 2.0 * c.y - p.z)


## The restroom's two stalls (the floor under each toilet's stall middle), as built.
static func stalls(room: Rect2) -> Array:
	var ex := room.end.x - 0.1  # the east wall's inner face
	var out := []
	for k in 2:
		out.append(Vector3(ex - STALL.x / 2.0, 0, room.position.y + 0.15 + STALL.y * (k + 0.5)))
	return out


## A restroom: two stalls with doors that shut while you hide in them (StallDoor), the
## sinks on the far wall. Built with the stalls on the east wall and, for the women's,
## turned half round so the stalls sit away from its door.
static func _restroom(level: Node3D, room: Rect2, turn: bool, slug: String) -> void:
	var geo: Node3D = level.geo
	var panel := Color(0.55, 0.6, 0.62)
	var ex := room.end.x - 0.1
	var front := ex - STALL.x
	var jamb := (STALL.y - STALL_DOORWAY) / 2.0
	var put := func(center: Vector3, size: Vector3, color: Color, part: String) -> void:
		Greybox.box(geo, _turned(room, center, turn), size, color, part)
	var pivot := Node3D.new()
	pivot.name = "StallDoors_" + slug
	pivot.position = Vector3(room.get_center().x, 0, room.get_center().y) if turn else Vector3.ZERO
	pivot.rotation.y = PI if turn else 0.0
	level.add_child(pivot)
	var origin := pivot.position if turn else Vector3.ZERO
	var list: Array = stalls(room)
	for k in list.size():
		var stall: Vector3 = list[k]
		put.call(Vector3(stall.x + 0.005, 1.0, stall.z + STALL.y / 2.0), Vector3(STALL.x - 0.01, 2.0, 0.05), panel, "StallWall")  # its south side
		for side in [-1.0, 1.0]:
			put.call(Vector3(front, 1.0, stall.z + side * (STALL.y - jamb) / 2.0), Vector3(0.05, 2.0, jamb), panel, "StallWall")
		var door := StallDoor.make(pivot, Vector3(front, 0, stall.z - STALL_DOORWAY / 2.0) - origin, STALL_DOORWAY)
		door.name = "StallDoor_%s_%d" % [slug, k + 1]
		var seat := _turned(room, Vector3(ex - 0.57, 0.46, stall.z), turn)
		var hide := HidingSpot.make(level, seat, PI / 2.0 + (PI if turn else 0.0), "cabinet", Vector3(0.7, 1.1, 0.8))
		hide.name = "Hide_%s_stall_%d" % [slug, k + 1]
		door.spot = hide
	# The sinks on the west wall, at the far end from the stalls.
	put.call(Vector3(room.position.x + 0.1 + 0.26, 0.45, room.end.y - 0.1 - 1.01), Vector3(0.5, 0.9, 2.0), Color(0.85, 0.85, 0.82), "Sinks")


static func _staff_rooms(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var wood := Color(0.36, 0.3, 0.25)
	# The guard break room.
	Greybox.box(geo, BREAK_COUNTER, BREAK_COUNTER_SIZE, Color(0.58, 0.42, 0.27), "BreakCounter")
	var fridge := Greybox.box(geo, BREAK_FRIDGE, BREAK_FRIDGE_SIZE, Color(0.88, 0.88, 0.86), "BreakFridge")
	ArtProps.door_fronts(fridge, Vector3(-BREAK_FRIDGE_SIZE.x / 2.0, 0.15, 0), Vector2(BREAK_FRIDGE_SIZE.z - 0.04, BREAK_FRIDGE_SIZE.y - 0.4), 90.0, 1, Color(0.86, 0.86, 0.84), "cabinet")
	var t := BREAK_TABLE
	var ts := BREAK_TABLE_SIZE
	Greybox.box(geo, t + Vector3(0, ts.y - 0.02, 0), Vector3(ts.x, 0.04, ts.z), wood, "BreakTable")
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Greybox.box(geo, t + Vector3(sx * (ts.x / 2.0 - 0.05), (ts.y - 0.04) / 2.0, sz * (ts.z / 2.0 - 0.05)), Vector3(0.05, ts.y - 0.04, 0.05), Color(0.3, 0.3, 0.31), "BreakTableLeg")
	var under := HidingSpot.make(level, t, 0.0, "desk", Vector3(1.2, 0.7, 0.6))
	under.name = "Hide_break_table"
	for c in BREAK_CHAIRS:
		Greybox.box(geo, c[0] + Vector3(0, CAFE_BLOCK.y / 2.0, 0), CAFE_BLOCK, Color(0.6, 0.4, 0.2), "CafeSeat")
	Greybox.box(geo, TV_CART, TV_CART_SIZE, Color(0.25, 0.25, 0.27), "TvCart")
	var br := SecurityFloor.BREAK
	level.idle_spot("break", SecurityFloor.mid(br, 1.0), Vector3(br.size.x - 0.4, 2.0, br.size.y - 0.4))
	# The restrooms.
	_restroom(level, SecurityFloor.MEN, false, "men")
	_restroom(level, SecurityFloor.WOMEN, true, "women")
	# The janitor's closet.
	Greybox.box(geo, JANITOR_SHELF, JANITOR_SHELF_SIZE, Color(0.45, 0.45, 0.47), "JanitorShelf")
	Greybox.box(geo, MOP_SINK, Vector3(0.7, 0.3, 0.7), Color(0.8, 0.8, 0.76), "MopSink")
	Greybox.box(geo, JANITOR_CART, JANITOR_CART_SIZE, Color(0.2, 0.3, 0.55), "JanitorCart")


# --- The equipment room and the security systems room -------------------------------
## The equipment room, where guards sign out radios, torches and keys: the charging
## rack on its east wall, the key cabinet (it opens), the sign-out counter.
const CHARGER_RACK := Vector3(-12.335, 1.0, -11.6)
const CHARGER_RACK_SIZE := Vector3(0.45, 2.0, 3.0)
const KEY_CABINET := Vector3(-12.17, 1.5, -7.6)
const KEY_CABINET_SIZE := Vector3(0.12, 0.7, 0.55)
const SIGN_OUT_COUNTER := Vector3(-14.0, 0.45, -13.59)
const SIGN_OUT_COUNTER_SIZE := Vector3(2.4, 0.9, 0.6)
## The security systems room: the camera server's racks along its east wall (the last
## is WARDEN's floor node), the patch panel, the badge readers' controller, a table
## with a monitor and its chair.
const SYSTEM_RACKS := [Vector3(-6.61, 0, -38.9), Vector3(-6.61, 0, -38.28), Vector3(-6.61, 0, -37.66), Vector3(-6.61, 0, -37.04), Vector3(-6.61, 0, -36.42)]
const SYS_PATCH_PANEL := Vector3(-11.0, 1.5, -39.84)
const SYS_PATCH_PANEL_SIZE := Vector3(1.2, 0.6, 0.1)
const READER_CONTROLLER := Vector3(-10.0, 1.4, -32.21)
const READER_CONTROLLER_SIZE := Vector3(0.6, 0.8, 0.2)
const SYS_TABLE := Vector3(-13.0, 0.38, -32.46)
const SYS_TABLE_SIZE := Vector3(1.4, 0.76, 0.7)
const SYS_CHAIRS := [[Vector3(-13.0, 0, -33.3), 180.0]]


static func _equipment_rooms(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var grey := Color(0.4, 0.41, 0.43)
	Greybox.box(geo, CHARGER_RACK, CHARGER_RACK_SIZE, grey, "ChargerRack")
	var keys := Greybox.box(geo, KEY_CABINET, KEY_CABINET_SIZE, Color(0.5, 0.52, 0.5), "KeyCabinet")
	ArtProps.door_fronts(keys, Vector3(-KEY_CABINET_SIZE.x / 2.0, 0, 0), Vector2(KEY_CABINET_SIZE.z - 0.02, KEY_CABINET_SIZE.y - 0.02), 90.0, 1, Color(0.5, 0.52, 0.5), "cabinet")
	Greybox.box(geo, SIGN_OUT_COUNTER, SIGN_OUT_COUNTER_SIZE, Color(0.36, 0.3, 0.25), "SignOutCounter")
	var eq := SecurityFloor.EQUIPMENT
	level.idle_spot("equipment", SecurityFloor.mid(eq, 1.0), Vector3(eq.size.x - 0.4, 2.0, eq.size.y - 0.4))
	for at in SYSTEM_RACKS:
		Greybox.box(geo, at + Vector3(0, 1.0, 0), Vector3(1.0, 2.0, 0.6), Color(0.15, 0.15, 0.16), "SysRack")
	Greybox.box(geo, SYS_PATCH_PANEL, SYS_PATCH_PANEL_SIZE, Color(0.12, 0.12, 0.14), "SysPatchPanel")
	Greybox.box(geo, READER_CONTROLLER, READER_CONTROLLER_SIZE, Color(0.55, 0.56, 0.52), "ReaderController")
	Greybox.box(geo, SYS_TABLE, SYS_TABLE_SIZE, Color(0.36, 0.3, 0.25), "SysTable")
	for c in SYS_CHAIRS:
		Greybox.box(geo, c[0] + Vector3(0, CHAIR_BLOCK.y / 2.0, 0), CHAIR_BLOCK, Color(0.16, 0.17, 0.2), "OfficeSeat")


## A staff room's name in STAFF_ROOMS, from its rectangle.
static func _room_key(r: Rect2) -> String:
	for k in SecurityFloor.STAFF_ROOMS:
		if SecurityFloor.STAFF_ROOMS[k][0] == r:
			return k
	return ""
