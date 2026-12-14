class_name Level2Floor
extends RefCounted
## The rest of the security floor, around the original wing: the night-desk
## reception off the arrival landing, a long patrol corridor running north, Secure
## Lab B and the rooms either side of it, a service passage behind them that loops
## back round, and the camera room. None of it goes down: the security office and
## SEC-EXIT stay the only way off the floor.
##
## Every room is a Rect2 in SecurityFloor (level space, north is -z): reception west
## of the landing, the patrol corridor, the west block (lockers, briefing, Secure Lab B
## (see Level2Lab), interview), the service passage behind it joined to the patrol
## corridor by halls at both ends, so a chase can go round in a loop, and the camera room.
## The side rooms have ordinary doors that shut. Their doorways are too narrow for
## the Watcher's navigation, so a closed side room is somewhere to hide.

const FLOOR := Color(0.27, 0.27, 0.3)
const WALL := Color(0.52, 0.53, 0.5)
const SIDE_DOOR := 1.0
## Secure Lab B's shell, for Level2Lab to furnish: inset, so its walls sit beside its
## neighbours', not inside them.
static var LAB_CENTER := SecurityFloor.mid(SecurityFloor.LAB_B)
static var LAB_SIZE := SecurityFloor.box_size(SecurityFloor.LAB_B.grow(-SecurityFloor.LAB_INSET))
static var LAB_BOX := SecurityFloor.space(SecurityFloor.LAB_B, 4)


static func build(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var colors := {"floor": FLOOR, "wall": WALL}
	# Night-desk reception, through the landing's west wall.
	Greybox.room(geo, SecurityFloor.mid(SecurityFloor.RECEPTION), SecurityFloor.box_size(SecurityFloor.RECEPTION), colors, [
		{"wall": "e", "at": 0.0, "width": 1.8, "height": 2.4},
		{"wall": "w", "at": 0.0, "width": 1.6, "height": 2.4},
	])
	Greybox.box(geo, Vector3(-3.5, 0.55, 7.2), Vector3(3.6, 1.1, 0.7), Color(0.4, 0.36, 0.3), "NightDesk")
	Greybox.box(geo, Vector3(-3.5, 0.4, 8.6), Vector3(1.0, 0.8, 0.6), Color(0.3, 0.3, 0.32), "NightDeskChair")
	Greybox.label(geo, Vector3(-3.5, 2.6, 6.12), "NIGHT DESK", 48, Color(0.75, 0.75, 0.7))
	# The patrol corridor: long and straight, for a chase.
	Greybox.room(geo, SecurityFloor.mid(SecurityFloor.PATROL), SecurityFloor.box_size(SecurityFloor.PATROL), colors, [
		{"wall": "e", "at": 12.0, "width": 1.6, "height": 2.4},  # reception
		{"wall": "e", "at": -13.0, "width": 1.2, "height": 2.4},  # camera room
		{"wall": "w", "at": 13.0, "width": 1.6, "height": 2.4},  # south hall
		{"wall": "w", "at": 10.0, "width": SIDE_DOOR, "height": 2.3},  # interview room
		{"wall": "w", "at": 4.0, "width": 1.8, "height": 2.4},  # Secure Lab B
		{"wall": "w", "at": -3.0, "width": SIDE_DOOR, "height": 2.3},  # briefing room
		{"wall": "w", "at": -9.0, "width": SIDE_DOOR, "height": 2.3},  # locker room
		{"wall": "w", "at": -13.0, "width": 1.6, "height": 2.4},  # north hall
	])
	_room(level, "Interview", SecurityFloor.INTERVIEW)
	Greybox.box(geo, Vector3(-13.5, 0.38, 6), Vector3(1.6, 0.76, 0.9), Color(0.36, 0.3, 0.25), "InterviewTable")
	for x in [-14.8, -12.2]:
		Greybox.box(geo, Vector3(x, 0.25, 6), Vector3(0.45, 0.5, 0.45), Color(0.25, 0.25, 0.27), "Chair")
	Greybox.panel(geo, Vector3(-13, 1.6, 7.88), Vector3(2.0, 1.0, 0.03), Color(0.08, 0.09, 0.1), 0.2)  # the one-way glass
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
	_room(level, "Briefing", SecurityFloor.BRIEFING)
	Greybox.box(geo, Vector3(-13.2, 0.38, -7), Vector3(1.2, 0.76, 3.6), Color(0.36, 0.3, 0.25), "BriefingTable")
	Greybox.panel(geo, Vector3(-15.88, 1.5, -7), Vector3(0.03, 1.1, 2.2), Color(0.9, 0.9, 0.88))  # whiteboard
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
	_room(level, "Lockers", SecurityFloor.LOCKERS)
	# Two rows of lockers, with room to crouch behind the far row.
	for z in [-14.5, -11.8]:
		Greybox.box(geo, Vector3(-13.6, 1.0, z), Vector3(3.6, 2.0, 0.5), Color(0.3, 0.34, 0.3), "LockerRow")
	Greybox.box(geo, Vector3(-13.6, 0.22, -13.15), Vector3(2.4, 0.44, 0.4), Color(0.4, 0.33, 0.24), "Bench")
	# Lab shell: Level2Lab adds its doors, furniture and the scene of the struggle.
	Greybox.room(geo, LAB_CENTER, LAB_SIZE, {"floor": Color(0.62, 0.63, 0.62), "wall": Color(0.78, 0.8, 0.78)}, [
		{"wall": "e", "at": 0.0, "width": 1.8, "height": 2.4},
		{"wall": "w", "at": 0.0, "width": 1.8, "height": 2.4},
	])
	# The lab sits a little inside its neighbours: floor under its two doorways.
	for x in [-10.1, -15.9]:
		Greybox.box(geo, Vector3(x, -0.1, 0), Vector3(0.2, 0.2, 1.8), FLOOR, "LabSill")
	# The service passage behind the west rooms, and the halls joining it to the patrol corridor.
	Greybox.room(geo, SecurityFloor.mid(SecurityFloor.SERVICE), SecurityFloor.box_size(SecurityFloor.SERVICE), colors, [
		{"wall": "n", "at": 0.0, "width": 1.6, "height": 2.4},
		{"wall": "s", "at": 0.0, "width": 1.6, "height": 2.4},
		{"wall": "e", "at": 4.0, "width": 1.8, "height": 2.4},  # the lab's rear door
	])
	Greybox.room(geo, SecurityFloor.mid(SecurityFloor.SOUTH_HALL), SecurityFloor.box_size(SecurityFloor.SOUTH_HALL), colors, [
		{"wall": "e", "at": 0.0, "width": 1.6, "height": 2.4},
		{"wall": "n", "at": -3.0, "width": 1.6, "height": 2.4},
	])
	Greybox.room(geo, SecurityFloor.mid(SecurityFloor.NORTH_HALL), SecurityFloor.box_size(SecurityFloor.NORTH_HALL), colors, [
		{"wall": "e", "at": 0.0, "width": 1.6, "height": 2.4},
		{"wall": "s", "at": -3.0, "width": 1.6, "height": 2.4},
	])
	# The camera room: the recorders, and the tapes nobody pulled.
	Greybox.room(geo, SecurityFloor.mid(SecurityFloor.CAMERA_ROOM), SecurityFloor.box_size(SecurityFloor.CAMERA_ROOM), colors, [
		{"wall": "w", "at": 0.5, "width": 1.2, "height": 2.3},
	])
	var door := Door.create(level, "CAMERA-ROOM", SecurityFloor.door_at("CAMERA-ROOM", 1.15), Vector3(0.1, 2.3, 1.2)).make_hinged(Vector3(0, 0, -0.6), -90.0)
	door.name = "Door_CameraRoom"
	Greybox.box(geo, Vector3(-3.5, 0.4, -17.5), Vector3(0.8, 0.8, 3.6), Color(0.3, 0.3, 0.32), "RecorderDesk")
	for i in 3:
		Greybox.panel(geo, Vector3(-3.14, 1.5, -18.6 + i * 1.1), Vector3(0.04, 0.6, 0.9), Color(0.1, 0.12, 0.12), 0.3)
	Greybox.box(geo, Vector3(-5.4, 1.0, -19.6), Vector3(3.0, 2.0, 0.5), Color(0.25, 0.25, 0.26), "TapeRack")

	for z in [7.0, 1.0, -5.0, -11.0, -16.5]:
		level.add_light("patrol", Vector3(-9, 3.2, z), 6.0, 0.7)
	level.add_light("reception", Vector3(-3, 3.2, 8), 7.0, 0.9)
	level.add_light("service", Vector3(-17, 3.2, -10), 6.0, 0.4)
	level.add_light("service", Vector3(-17, 3.2, 2), 6.0, 0.4)
	for c in [Vector3(-13, 3.2, 6), Vector3(-13, 3.2, -7), Vector3(-13, 3.2, -13), Vector3(-5.4, 3.2, -17.5)]:
		level.add_light("side_rooms", c, 5.0, 0.7)
	FlickerLight.attach(level.lights["service"][0], 0.3)


## A side room off the patrol corridor, with an ordinary door that shuts: in the
## middle of its east wall (SecurityFloor.DOORS).
static func _room(level: Node3D, room_name: String, r: Rect2) -> void:
	Greybox.room(level.geo, SecurityFloor.mid(r), SecurityFloor.box_size(r), {"floor": FLOOR, "wall": WALL}, [
		{"wall": "e", "at": 0.0, "width": SIDE_DOOR, "height": 2.3},
	])
	var at := SecurityFloor.door_at(room_name.to_upper(), 1.15)
	var door := Door.create(level, room_name.to_upper(), at, Vector3(0.1, 2.3, SIDE_DOOR)).make_hinged(Vector3(0, 0, -SIDE_DOOR / 2), 90.0)
	door.name = "Door_" + room_name
