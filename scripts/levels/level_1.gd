extends LevelBase
## Level 1: the server floor. No threat: the crew's real job, done safely. Rourke
## asks them to find the door controller that keeps faulting (WHERE and AND on
## door_controllers) and reset it at its rack, which puts the floor's doors and
## elevator back in service. The controller's log points at Dr. Vale's lab, and
## Rourke rides up with the crew to see it.

var rourke: Rourke
var terminal: Terminal
var answer := ""
var rack_panels := {}
var panels_locked_until := 0.0
## Rourke has asked the crew to find the fault: the terminal and the racks work.
var asked := false
## Built from this run's zone (Level1Data): see build().
var controller_puzzle: Puzzle
## Optional: which of Server Room B's racks is over the vault's fire interlock limit.
var hot_rack_puzzle: Puzzle
## The controller chain's first step: which zone the stuck doors share (WHERE, =).
var stuck_doors_puzzle := stuck_doors_puzzle_for()
## Optional: every light that's dead or flickering (OR), then reset their circuit.
var dark_room_puzzle := dark_room_puzzle_for()
## Before the reset: how many controllers are faulted floor-wide (COUNT), for the
## sign-off form. The rack panels stay unpowered until it's counted.
var count_puzzle := count_puzzle_for()
## Tempting wrong counts, each with SYSOP's reason: every controller, and every one
## that isn't 'ok' (the offline ones are switched off on purpose).
var count_all := Puzzle.new("count_all", "SELECT COUNT(*) FROM door_controllers", ["count(*)"], false)
var count_not_ok := Puzzle.new("count_not_ok", "SELECT COUNT(*) FROM door_controllers WHERE status != 'ok'", ["count(*)"], false)
## The faulted rows listed, not counted: SYSOP points at COUNT(*).
var count_listed := Puzzle.new("count_listed", "SELECT id FROM door_controllers WHERE status = 'fault'", ["id"], false)
## How many controllers are faulted this run (Level1Data).
var faulted := 0
## The break room's lighting circuit reset, by its door.
var light_panel: Interactable
var lights_fixed := false
## The zone the stuck doors share, and the rest of the floor's zone (Level1Data).
var zone := ""
var other_zone := ""
var hot_rack := ""
## Each door's plate light (red: won't release), by door id.
var door_plates := {}
## The cable vault's back door, from the ops room: sealed by its fire interlock
## while any rack runs over Level1Data.INTERLOCK_C.
var vault_back: Door
var fan_trays := {}
var trays_locked_until := 0.0
## The terminal has found the hot rack: until then its tray's latch stays shut.
var hot_rack_found := false
## The way up to Level 2. Out of service until the controller is reset.
var elevator: Elevator
## Where the crew arrives from the ground floor (in the World).
var arrival_lift: Elevator
## Server Room C stays shut while its lock is on the faulted zone.
var room_c_door: Door
## The spare coil of network cable in the cable vault.
var cable_coil: ItemDock
## F3: where a cable ties off at the top of staging's loft, and staging's two crates.
var loft_anchor: CableAnchor
var crates: Array[Crate] = []
## F4: the tape library's jammed robot and the gears on its side.
var tape_robot: TapeRobot
var tape_gears: GearTrain
## The tape library's working cabinets, whose robots go about their swaps.
var tape_cabinets: Array[StaticBody3D] = []
## Its reward: Mercer's second tape in the robot's I/O slot (one copy), and the
## backup operator's DAT deck that plays it (approved 2026-12-17, plan/approvals/
## floor-14-tape-robot-draft.md).
var mercer_tape: ItemDock
var mercer_tape_model: Node3D
var tape_deck: TapeDeck
## In the deck while it plays: the cartridge, and the deck's play light.
var _deck_tape: Node3D
var _deck_light: MeshInstance3D
var _deck_hiss: AudioStreamPlayer3D
## Whose tape is in the deck while it plays (-1: nobody's): it goes back to them.
var _tape_in_deck := -1
## F5: the spare fuses' box in electrical, and the fuse in it.
var spares_box: Openable
var spare_fuse: GearPickup
## The emergency stairs beside the lift up: locked after hours.
var stair_door: Door
## Spare walkie-talkies on the NOC desk, for anyone who left theirs in the lobby.
var spare_walkies: ItemDock
## Who carries cable up to Level 2: peer id -> true, the same on every machine.
var cable_holders := {}
## Host: Easy SQL chapters whose paper has been read: "found" waits until its
## puzzle is ready, "played" has been held (_book_found).
var _books := {}
## The controller case's slot the crew is on: "zone", "controller", "count", or ""
## before Rourke asks and once the count is in (every machine).
var slot := ""
## The right result is on screen (the query matched); the slot waits for the click.
var stuck_listed := false
var controller_listed := false
var counted := false
var hot_listed := false
## The sign-off's count from the stuck doors' zone only (S30), built in build().
var count_zone: Puzzle
## The hot rack's query the wrong way round: the cool ones.
var hot_backwards := Puzzle.new("hot_backwards", "SELECT id FROM racks WHERE temp_c < %d" % Level1Data.INTERLOCK_C, ["id"], false)
var hot_backwards_eq := Puzzle.new("hot_backwards_eq", "SELECT id FROM racks WHERE temp_c <= %d" % Level1Data.INTERLOCK_C, ["id"], false)
## When the last main step or chapter landed (Time ticks, ms; -1 for none). A side
## case's paper read within pace_s of it opens its case when that minute is up (M5).
var _beat_ms := -1
var pace_s := 60.0
var _side_waiting := {}
## Rourke's pivot lines have played (M6), on the walk out through the rear exit.
var _pivot_done := false
## The arrival car's certificate says it was inspected on a day that never
## happened (1997 wasn't a leap year). Whoever points at it earns Leap of Faith.
const LEAP_DATE := "02/29/1997"
## Lift 1's out-of-service sign (S43), taken down once the lift's back in service.
var lift_sign: Document
## The floor's ventilation: the crawlable trunk and the cable trench, their floor
## tiles and hatch, the supply fan and electrical's fuse cabinet (ServerVents).
var vents: ServerVents
## F1: the NOC's spare console, switched off for the night with its keyboard and
## power cord gone (TerminalRig); the same puzzles as Server Room A's terminal.
var spare: Terminal
var spare_rig: TerminalRig
var spare_keyboard: GearPickup
var spare_cord: GearPickup
## The screen the crew last queried at (Server Room A's, or the spare): SYSOP answers
## what a query found there. Every machine follows it (_set_screen).
var screen: Terminal

## What the floor's case is for, the same words on its page, the chip on screen and
## the to-do list once the stuck doors' zone is known.
const OBJ_CONTROLLER := "Find the door controller that keeps faulting, and reset it"
const TODO_ZONE := "Find which zone the stuck doors are in, at the terminal"
## The to-do once the controller is found: the sign-off's count comes first.
const COUNT_TODO := "Count the faulted controllers for the reset sign-off, at the terminal"
## The dark break room's case page (optional), opened by facilities' card.
const DARK_CASE := "Why is the break room dark?"
## The hot rack's case page (optional), opened by the fire interlock plate.
const HOT_CASE := "Why won't the cable vault's back door open?"
## Each case's pieces (Game.set_pieces): what the crew finds on this floor to put
## its query together. Drafts for Augustine's word-for-word OK.
const CONTROLLER_QUERY := "SELECT id FROM {table} WHERE zone = '{zone}' AND status = '{status}';"
## The case's query follows its step (S7, S11): the doors first, then the
## controller's, then the count. Pieces found carry over.
const STUCK_QUERY := "SELECT name, zone FROM {doors} WHERE locked = {locked};"
const COUNT_QUERY := "SELECT {count} FROM {table} WHERE status = '{status}';"
const STUCK_PIECES := [
	{"id": "doors", "label": "The table of doors", "value": "doors", "task": "Find the table that lists every door", "where": "The NOC shift log", "seen_in": "doors", "blank": "enter_table_name"},
	{"id": "locked", "label": "What locked reads for a stuck door", "value": "1", "task": "Find the number a door that won't release shows", "where": "The NOC shift log", "blank": "enter_number"},
]
const COUNT_PIECE := {"id": "count", "label": "How to count rows", "value": "COUNT(*)", "task": "Find how to get one number instead of the rows", "where": "WARDEN's printout, on the printer", "blank": "enter_count_rows", "word": true}
## The case's steps after its pieces, each the notebook page's Next line in its
## turn, with where to do it (Playtest fixes' one-page mock-up; Teaching's walk,
## plan/teaching/guidance-walks.md, adds the count's line, W8). Drafts for
## Augustine's word-for-word OK.
const CONTROLLER_STEPS := [
	{"id": "run_doors", "text": "Type the query at the terminal in Server Room A", "where": "Server Room A"},
	{"id": "zone", "text": "Point at the stuck doors' zone", "where": "The answer list on the screen"},
	{"id": "run", "text": "Type it at the terminal, then point at the controller", "where": "Server Room A"},
	{"id": "count", "text": "Type it at the terminal, then point at the count", "where": "Server Room A"},
	{"id": "reset", "text": "Reset the faulted controller at its rack", "where": "The faulted controller's rack"},
]
const DARK_PIECES := [
	{"id": "table", "label": "The table", "value": "lights", "task": "Find the table the lights are in", "where": "Someone's grumbling, near the break room", "seen_in": "lights", "blank": "enter_table_name"},
	{"id": "dead", "label": "One status to list", "value": "dead", "task": "Find which lights count as out", "where": "Facilities' card", "blank": "enter_status"},
	{"id": "flickering", "label": "The other status", "value": "flickering", "task": "Find the other status that counts", "where": "Facilities' card", "blank": "enter_other_status"},
]
const DARK_QUERY := "SELECT room, status FROM {table} WHERE status = '{dead}' OR status = '{flickering}';"
const HOT_QUERY := "SELECT id, temp_c FROM {table} WHERE temp_c {more} {limit};"
const HOT_STEPS := [
	{"id": "run", "text": "Run it to find the hot rack"},
	{"id": "tray", "text": "Reseat that rack's fan tray"},
]
const DARK_STEPS := [
	{"id": "run", "text": "Run it to list the lights that are out"},
	{"id": "reset", "text": "Reset the circuit by the break room door"},
]
## Answer slots and the pencil notes under them when another cell is pointed at
## (approvals/puzzle-flow-floor-14.md, S13-S28).
const SLOT_ZONE := "The stuck doors' zone:"
const ZONE_ROW := "That's one of the stuck doors. The blank wants their zone."
const ZONE_OTHER_FLOOR := "That's another floor's door. The blank wants the zone of the three on the shift log."
const ZONE_OTHER := "Not that one: the blank wants the zone of the three doors on the shift log."
const SLOT_CONTROLLER := "The controller that keeps faulting:"
const CTRL_ROW := "That's the right row. The blank wants its id."
const CTRL_OFFLINE := "That one's 'offline': switched off on purpose. The blank wants the one that's 'fault'."
const CTRL_ELSEWHERE := "That one's faulted, but in another zone. The blank wants the stuck doors' zone."
const CTRL_OTHER := "Not that one: the blank wants the controller in the stuck doors' zone with status 'fault'."
const SLOT_COUNT := "Units faulted:"
const COUNT_ONE := "That's one unit. The form wants how many there are."
const COUNT_WRONG := "Not that number: the form wants every unit with status 'fault', whichever door it runs."
const SLOT_HOT := "The rack over the limit:"
const HOT_EDGE := "That one reads exactly 40: the limit, not over it."
const HOT_TEMP := "That's its temperature. The blank wants its id."
const HOT_OTHER := "Not that one: the blank wants the rack over the limit."
## No line of a paper answers these slots: only a pointed-at cell does.
const NO_LINE := ["\u0001"]
## .hint's first tier: the spot for the first piece the crew still lacks (S38-S42).
const SPOT_LOG := "Night shift logs every alarm. Their shift log is on a desk in the NOC."
const SPOT_CARD := "There's a reference card on the door controllers. It's in a holder at the end of the controller racks, facing the center aisle."  # W15
const SPOT_REMINDERS := "Someone left handwritten reminders beside this keyboard about what the statuses mean."
const SPOT_PRINTOUT := "WARDEN's diagnostics printout shows how to count rows. It's on the line printer in the print room, across the corridor."  # W16
const SPOT_RACK_CARD := "Server Room B has a monitoring card just inside its door."
## The crew's commentary: the case's first step has the zone's lines, the rest the controller's.
const COMMENTARY_IDS := {"controller": "stuck_doors"}
## Floor 14's rooms and named places (ServerFloor): every position below comes from there.
const F := preload("res://scripts/world/server_floor.gd")
const ROURKE_IN_LIFT := Vector3(-0.75, 0, 1.6)  # across the car from the buttons
## Seconds after Rourke's ask before he tells a slow crew to take their time.
const WAITING_AFTER := 60.0


func build() -> void:
	var data := Level1Data.build(Game.run_seed)
	answer = data.answer
	zone = data.zone
	other_zone = data.other_zone
	hot_rack = data.hot_rack
	faulted = data.faulted
	load_level_seed(data.sql)
	controller_puzzle = controller_puzzle_for(zone)
	hot_rack_puzzle = hot_rack_puzzle_for()
	count_zone = Puzzle.new("count_zone", "SELECT COUNT(*) FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % zone, ["count(*)"], false)
	stuck_doors_puzzle.spots = [{"id": "shift_log", "text": SPOT_LOG, "piece": "locked"}]
	controller_puzzle.spots = [{"id": "controllers_card", "text": SPOT_CARD, "piece": "table"}, {"id": "reminders", "text": SPOT_REMINDERS, "piece": "status"}]
	count_puzzle.spots = [{"id": "warden_printout", "text": SPOT_PRINTOUT, "piece": "count"}]
	hot_rack_puzzle.case_id = "hot_rack"
	hot_rack_puzzle.spots = [{"id": "rack_card", "text": SPOT_RACK_CARD, "piece": "table"}]
	var game := get_node("/root/Game")
	game.set_pieces("hot_rack", hot_pieces(), HOT_QUERY, HOT_STEPS, true)
	game.set_pieces("dark_room", DARK_PIECES, DARK_QUERY, DARK_STEPS, true)
	# The hot rack's slot is set before its case opens: the interlock plate opens it.
	game.set_blank("hot_rack", SLOT_HOT, NO_LINE, hot_rack, {"column": "id", "values": [hot_rack], "rows": [{"id": hot_rack}]})
	game.answer_found.connect(_on_answer_found)
	game.cell_missed.connect(_on_cell_missed)
	game.line_noted.connect(_on_line_noted)

	var floor_c := Color(0.32, 0.33, 0.35)
	var wall_c := Color(0.5, 0.52, 0.55)
	var office := Color(0.95, 0.93, 0.85)
	var c := {"floor": floor_c, "wall": wall_c}
	var machine := {"floor": floor_c, "wall": wall_c, "ceiling": Color(0.4, 0.4, 0.42)}
	var door := {"width": 1.4, "height": 2.2}
	var open_way := {"width": F.OPEN_W, "height": 2.6}
	# Server Room A, the middle of the floor.
	Greybox.room(geo, F.mid(F.SERVER_ROOM_A), F.box_size(F.SERVER_ROOM_A, F.SERVER_ROOM_A_H), machine, [
		{"wall": "s", "at": _along(F.SERVER_ROOM_A, "s", F.door("SRA-ENTRY").x), "width": 1.8, "height": 2.4},
		{"wall": "n", "at": _along(F.SERVER_ROOM_A, "n", F.door("SRA-EXIT").x), "width": 1.8, "height": 2.4},
	])
	# South corridor. The ground floor's elevator arrives here.
	var south := F.SOUTH_CORRIDOR
	var south_gaps := [
		{"wall": "n", "at": _along(south, "n", F.door("SRA-ENTRY").x), "width": 1.8, "height": 2.4},  # Server Room A
		_door_gap(south, "n", "NOC", door), _door_gap(south, "n", "SRB", door),
		_door_gap(south, "s", "ARRIVAL", open_way),
	]
	for k in F.STAFF_ROOMS:
		if F.door(F.STAFF_ROOMS[k][1]).z == F.south(south):
			south_gaps.append(_door_gap(south, "s", F.STAFF_ROOMS[k][1], door))
	Greybox.room(geo, F.mid(south), F.box_size(south, F.CORRIDOR_H), c, south_gaps)
	# The arrival lobby, where the car up from the ground floor opens.
	var lobby_gaps := [_door_gap(F.ARRIVAL_LOBBY, "n", "ARRIVAL", open_way)]
	if world:
		lobby_gaps.append({"wall": "s", "at": _along(F.ARRIVAL_LOBBY, "s", F.at("arrival_lift").x), "width": Elevator.DOORWAY, "height": Elevator.DOOR_H})
	Greybox.room(geo, F.mid(F.ARRIVAL_LOBBY), F.box_size(F.ARRIVAL_LOBBY, F.ROOM_H), c, lobby_gaps)
	add_light("lobby", F.mid(F.ARRIVAL_LOBBY, 3.0), 8.0, 1.0, office)
	if world:
		# The ground floor's elevator links to this car and opens it at the end of the ride.
		arrival_lift = Elevator.create(self, geo, F.at("arrival_lift"), F.yaw("arrival_lift"), "14", ["22", "14", "G", "B1"], "14")
		arrival_lift.name = "ArrivalElevator"
		arrival_lift.button.enabled = false
	# North corridor. The elevator up, and Server Room C.
	var north := F.NORTH_CORRIDOR
	Greybox.room(geo, F.mid(north), F.box_size(north, F.CORRIDOR_H), c, [
		{"wall": "s", "at": _along(north, "s", F.door("SRA-EXIT").x), "width": 1.8, "height": 2.4},  # Server Room A's rear door
		_door_gap(north, "s", "CABLE-VAULT", door), _door_gap(north, "s", "BREAK", door),
		_door_gap(north, "n", "SRC", door), _door_gap(north, "n", "LIFT-HALL", open_way),
		_door_gap(north, "n", "TAPE", door), _door_gap(north, "n", "ELECTRICAL", door), _door_gap(north, "n", "COOLING", door),
	])
	# The lift hall: Lift 1 up to 22, and STAIR 1.
	Greybox.room(geo, F.mid(F.LIFT_HALL), F.box_size(F.LIFT_HALL, F.ROOM_H), c, [
		_door_gap(F.LIFT_HALL, "s", "LIFT-HALL", open_way),
		{"wall": "n", "at": _along(F.LIFT_HALL, "n", F.at("lift_1").x), "width": Elevator.DOORWAY, "height": Elevator.DOOR_H},
		{"wall": "n", "at": _along(F.LIFT_HALL, "n", F.at("stair_1").x), "width": Stairwell.DOOR_W, "height": Stairwell.DOOR_H},  # the stairs
	])
	add_light("lift_hall", F.mid(F.LIFT_HALL, 3.0), 8.0, 1.0, office)
	_build_staff_rooms(c, door)
	stair_door = Stairwell.build(self, geo, F.at("stair_1"), F.yaw("stair_1"), "14")
	elevator = Elevator.create(self, geo, F.at("lift_1"), F.yaw("lift_1"), "14", ["22", "14", "G", "B1"], "22")
	elevator.button.enabled = false
	for x in [-40.0, -30.0, -20.0, -10.0, 0.0, 10.0, 20.0, 30.0, 40.0]:
		add_light("corridor", Vector3(x, 3, F.mid(south).z), 7.0, 1.0, office)
		var l := add_light("corridor", Vector3(x, 3, F.mid(north).z), 7.0, 0.9, office)
		if x == 20.0:  # by the break room's door: the lights table says it flickers
			FlickerLight.attach(l, 0.3)
	add_door("SRA-ENTRY", F.door("SRA-ENTRY") + Vector3(0, 1.2, 0), Vector3(1.8, 2.4, 0.15)).slide_axis = Vector3.UP
	add_door("SRA-EXIT", F.door("SRA-EXIT") + Vector3(0, 1.2, 0), Vector3(1.8, 2.4, 0.15))
	Greybox.label(geo, F.door("SRA-ENTRY") + Vector3(0, 2.75, 0.12), "SERVER ROOM A", 48, Color(0.15, 0.15, 0.2))
	Greybox.label(geo, F.door("SRA-EXIT") + Vector3(0, 2.75, -0.12), "SERVER ROOM A", 48, Color(0.15, 0.15, 0.2), 180)
	_build_floor(c, machine, office)
	# The air: the trunk under the north corridor and the cable trench under Server
	# Room A, with the floors over their openings laid round them.
	ServerVents.build(geo)
	for r: Rect2 in [F.SERVER_ROOM_A, F.SERVER_ROOM_C, F.STAFF_ROOMS.cooling_plant[0]]:
		ServerVents.cut_floor(geo, r)
	vents = ServerVents.fit(self)
	vents.follow_lights(self)
	_build_door_plates()

	# The controller bank: 4 rows x 2 columns, labeled DC-1 .. DC-8 on the center-aisle end.
	var n := 1
	for z in F.BANK_ROWS:
		for side in [-1, 1]:
			var cx: float = F.BANK_AISLE_X + side * 3.8
			Greybox.box(geo, Vector3(cx, 1.05, z), Vector3(4.0, 2.1, 0.9), Color(0.12, 0.12, 0.14), "Rack%d" % n)
			for k in 6:
				# One LED to each sixth of the rack's face, so two never land on one
				# spot (a green and an amber drawn in the same place flicker).
				var led_color := Color(0.2, 1.0, 0.3) if randf() > 0.25 else Color(1.0, 0.6, 0.1)
				Greybox.panel(geo, Vector3(cx - 1.7 + (k + randf_range(0.1, 0.9)) * 3.4 / 6.0, randf_range(0.3, 1.9), z + 0.46), Vector3(0.04, 0.04, 0.01), led_color, 3.0)
			var end_x: float = F.BANK_AISLE_X + side * 1.78
			var face := 90.0 if side == -1 else -90.0
			var id := "DC-%d" % n
			Greybox.label(geo, Vector3(end_x + side * -0.02, 1.75, z), id, 72, Color(1, 1, 1), face)
			var p := Interactable.create(geo, Vector3(end_x + side * -0.04, 1.2, z), Vector3(0.08, 0.35, 0.45), "Reset controller " + id, Color(0.6, 0.55, 0.2))
			p.used.connect(_on_panel.bind(id))
			rack_panels[id] = p
			n += 1

	# The rest of the room: compute racks in the same grid as the bank, with the
	# air-handling units along the side walls. Nothing on them to use.
	for z in F.BANK_ROWS + F.COMPUTE_ROWS:
		for side in [-1, 1]:
			if z in F.COMPUTE_ROWS:
				_compute_rack(Vector3(F.BANK_AISLE_X + side * 3.8, 0, z))
			_compute_rack(Vector3(F.BANK_AISLE_X + side * 9.3, 0, z))
	for z in F.CRAC_ROWS:
		for side in [-1, 1]:
			var wall_x: float = F.SERVER_ROOM_A.position.x if side == -1 else F.SERVER_ROOM_A.end.x
			ArtProps.crac_unit(geo, Vector3(wall_x - side * 0.55, 0, z), 90.0 * side, 2.4)

	# Terminal desk by the entrance, facing into the room. Rourke's maintenance
	# session opens once he has asked the crew to look.
	var desk := F.at("terminal_desk")
	Greybox.box(geo, desk + Vector3(0, 0.45, 0), Vector3(2.2, 0.9, 0.8), Color(0.4, 0.38, 0.35), "TermDesk")
	terminal = Terminal.spawn(geo, desk + Vector3(0, 0.9, 0), F.yaw("terminal_desk"), "SERVER ROOM A", db, terminal_ui)
	stuck_doors_puzzle.case_id = "controller"
	# The shift log names the stuck doors and the Cold Lab; the zone is the answer.
	stuck_doors_puzzle.givens = ["Server Room C", "Cold Lab"]
	# The dark break room is the case itself; the north corridor is what the query finds.
	dark_room_puzzle.givens = ["Break room"]
	count_puzzle.case_id = "controller"
	terminal.puzzles = [stuck_doors_puzzle, controller_puzzle, count_puzzle, hot_rack_puzzle, dark_room_puzzle]
	terminal.boot_lines = _self_test_lines()
	terminal.locked = true
	terminal.locked_message = "MAINTENANCE SESSION ROURKE_D: WAITING FOR ESCORT."
	terminal.queried.connect(_on_query)
	StickyNote.on_monitor(terminal, "where_and")
	screen = terminal
	_build_spare_console()
	# Lift 1's doors, on the way the crew will need: the same fault as the self-test's (S43).
	# The arrival car's inspection certificate, framed beside its doors in the lobby
	# (words approved 2026-12-14, plan/approvals/floor-14-lobby-egg-draft.md).
	Document.place(geo, F.at("lobby_certificate"), F.yaw("lobby_certificate"), "COUNTY ELEVATOR SAFETY BOARD", [
		"CERTIFICATE OF INSPECTION",
		"Car No. 2 (Passenger)",
		"Capacity: 3,500 lb / 23 persons",
		"Last inspected: %s" % LEAP_DATE,
		"Next inspection due: 02/28/1998",
		"Inspector: R. Ostrander, No. 1187",
		"POST IN CAR OR LOBBY",
	], false, "laminated", Vector2(0.3, 0.4))
	lift_sign = Document.place(geo, F.at("lift_sign"), F.yaw("lift_sign"), "OUT OF SERVICE", [
		"OUT OF SERVICE",
		"Controller fault.",
		"- Facilities",
	], false, "paper", Vector2(0.28, 0.2))
	# The bank's laminated reference card, in its holder at the end of the racks
	# (W15), and Mercer's note on what the statuses mean, by the terminal.
	var card := Document.place(geo, _on_rack("bank_card"), F.yaw("bank_card"), "SERVER ROOM A - DOOR CONTROLLERS", [
		"Each rack drives one door lock. Rack ids DC-1 to DC-8 are on the aisle end.",
		{"before": "Every controller is listed in the table ", "filled": "door_controllers", "after": "."},
		"Columns: id, zone, status, location, last_reset, note",
		"Faulted lock? Reset it at its own rack. Never reset a healthy one.",
	], false, "laminated", Vector2(0.28, 0.2))  # read from the aisle: bigger than a desk card
	card.pieces = [{"case": "controller", "piece": "table", "text": "door_controllers", "kind": "table"}]
	card.spot = "controllers_card"
	card.clues = [
		{"case": "controller", "text": "Every controller is listed in the table door_controllers. Columns: id, zone, status, location, last_reset, note."},
		{"case": "controller", "text": "Reset a faulted lock at its own rack. Never reset a healthy one."},
	]
	var reminders := Document.place(geo, F.at("reminders"), F.yaw("reminders"), "Reminders", [
		{"text": "status 'fault' = the lock relay is stuck. Needs a hand reset at the rack.", "hand": true, "author": "mercer"},
		{"text": "status 'offline' = someone switched it off on purpose. Leave it alone.", "hand": true, "author": "mercer"},
		{"text": "Zone first, then status. Plenty of faults in this building aren't yours.", "hand": true, "author": "mercer"},
		{"text": "- H.M.", "hand": true, "author": "mercer"},
	], true, "note", Vector2(0.1, 0.14))
	reminders.pieces = [{"case": "controller", "piece": "status", "text": "fault", "kind": "value"}]
	reminders.spot = "reminders"
	reminders.clues = [
		{"case": "controller", "text": "status 'fault' means the lock relay is stuck. 'offline' means switched off on purpose: leave it alone."},
		{"case": "controller", "text": "Zone first, then status. Plenty of faults in this building aren't yours. - H.M."},
	]
	# COUNT, seen first on another table: WARDEN's diagnostics, still on the print
	# room's line printer (W16). Its numbers come from the racks table, so the paper
	# never goes out of date.
	var racks_all: int = db.run_silent("SELECT COUNT(*) AS n FROM racks")[0]["n"]
	var racks_c: int = db.run_silent("SELECT COUNT(*) AS n FROM racks WHERE room = 'Server Room C'")[0]["n"]
	var printout := Document.place(geo, F.at("print_room_printer"), F.yaw("print_room_printer"), "WARDEN DIAGNOSTICS", [
		"WARDEN DIAGNOSTICS - FLOOR 14 - 23:40",
		"> SELECT COUNT(*) FROM racks;",
		"  COUNT(*): %d" % racks_all,
		"> SELECT COUNT(*) FROM racks WHERE room = 'Server Room C';",
		"  COUNT(*): %d" % racks_c,
		{"text": "How many? COUNT(*). Don't count rows by hand.", "hand": true},
	], true, "paper", Vector2(0.12, 0.16))
	printout.clues = [
		{"case": "controller", "text": "COUNT(*) counts the rows instead of listing them: SELECT COUNT(*) FROM racks WHERE room = 'Server Room C'; gives %d." % racks_c},
	]
	printout.pieces = [{"case": "controller", "piece": "count", "text": "COUNT(*)", "kind": "keyword"}]
	printout.spot = "warden_printout"
	# The "How many?" chapter waits for the counting step (M3).
	printout.read_by.connect(func(_p): _book_found("easy_sql_count"))
	# The reset's paperwork: the count it wants comes from the terminal.
	var signoff := Document.place(geo, _on_rack("bank_clipboard"), F.yaw("bank_clipboard"), "CONTROLLER RESET - SIGN-OFF", [
		"CONTROLLER RESET - SIGN-OFF",
		"Floor 14. No manual reset without this form.",
		"Units faulted (all doors this bank runs): ______",
		"Count every controller with status 'fault', whichever door it runs. Units marked 'offline' are switched off on purpose: they don't count.",
		"The rack reset circuits stay unpowered until the count is logged at the terminal.",
		"Badge: ______  (facilities)",
	], false, "paper", Vector2(0.15, 0.2))
	signoff.clues = [
		{"case": "controller", "text": "The reset sign-off wants the number of controllers with status 'fault', whichever door they run. 'offline' units don't count."},
		{"case": "controller", "text": "The rack reset circuits stay unpowered until the count is logged at the terminal."},
	]
	# Reading it brings back the book's COUNT chapter once the controller's found (M3).
	signoff.read_by.connect(func(_p): _book_found("easy_sql_count"))

	for x in [-8.0, 0.0, 8.0]:
		for z in [-17.0, -9.0, -1.0, 7.0]:
			add_light("room", Vector3(x, F.SERVER_ROOM_A_H, z), 9.0, 1.5 if x == 0.0 else 1.3)

	rourke = Rourke.new()
	rourke.name = "Rourke"
	rourke.position = F.ROURKE_AT_DESK
	# In the World the ground floor's Rourke rides up with the crew and this one takes
	# his place (start()); until then he mustn't be seen standing in the room.
	rourke.visible = world == null
	add_child(rourke)
	spawn = Transform3D(Basis(), F.at("respawn"))
	_build_sounds()
	_mark_surfaces()
	DressLevel1.apply(self)  # furniture and materials (Graphics thread)
	# The crew thinking out loud: floor 14's 13 approved lines (approvals/puzzle-flow-floor-14.md, part 3).
	commentary_ids = COMMENTARY_IDS.duplicate()
	start_commentary()


## The floor's machines, heard where they stand (Sound's kinds, placed here; agreed
## with the Sound thread 2026-12-18): the racks' hum along each row of Server Rooms
## A and B, air handlers 1 and 3 blowing up into the plant's supply header, the
## chillers, electrical's UPS strings and switchgear, and the tape robots' swaps.
## Nothing is synced: every machine plays its own, the same.
func _build_sounds() -> void:
	var hums := Node3D.new()
	hums.name = "MachineSounds"
	add_child(hums)
	for z in F.BANK_ROWS + F.COMPUTE_ROWS:
		Sfx.loop(hums, "server_hum", Vector3(F.BANK_AISLE_X, 1.5, z))
	for z in F.SRB_ROWS:  # B's fans roar: one to each rack
		for x in F.SRB_COLUMNS:
			Sfx.loop(hums, "server_hum", Vector3(x, 1.5, z), 2.0)
	var cp: Rect2 = F.STAFF_ROOMS.cooling_plant[0]
	for z in [-7.0, 7.0]:  # tuned for a duct you crawl past: quieter across a room
		Sfx.loop(hums, "supply_fan", Vector3(cp.end.x - 0.92, 2.4, F.mid(cp).z + z), -8.0)
	for z in [-5.0, 2.5]:  # the two chillers
		Sfx.loop(hums, "chiller", Vector3(F.mid(cp).x - 2.0, 0.9, F.mid(cp).z + z))
	# Electrical: each UPS string and the switchgear line-up buzz.
	var el: Rect2 = F.STAFF_ROOMS.electrical[0]
	for x in [-4.0, 4.0]:
		for z in [el.position.y + 0.1 + 0.27, F.mid(el).z - 3.5]:
			Sfx.loop(hums, "ups_hum", Vector3(F.mid(el).x + x, 1.0, z))
	Sfx.loop(hums, "ups_hum", Vector3(el.end.x - 0.52, 1.1, F.mid(el).z))
	# The tape library's working robots each make a swap now and then (every 20-60 s,
	# from the run's seed, so every machine's crew hears the same room).
	for i in tape_cabinets.size():
		var cab := tape_cabinets[i]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([Game.run_seed, "f14_tape_swaps", i])
		var swaps := Timer.new()
		swaps.name = "TapeSwaps"
		swaps.wait_time = rng.randf_range(F.TAPE_SWAP_EVERY.x, F.TAPE_SWAP_EVERY.y)
		swaps.autostart = true
		swaps.timeout.connect(func():
			Sfx.play(cab, "tape_robot", Vector3(0, 1.0, 0))
			swaps.wait_time = rng.randf_range(F.TAPE_SWAP_EVERY.x, F.TAPE_SWAP_EVERY.y))
		cab.add_child(swaps)


## Floors you can hear (Player.SURFACE_LOUDNESS): the operations room's carpet
## (and the supervisor's office in it) is quiet; the staging loft's deck and the
## plant's air handlers, pipes and ducts are steel.
const METAL_PARTS := ["LoftDeck", "AirHandler", "ChwPipe", "ChwStand", "SupplyDuct", "Chiller", "Pipe"]


func _mark_surfaces() -> void:
	for b in geo.find_children("*", "StaticBody3D", true, false):
		var n := String(b.name)
		if n.begins_with("Floor") and b.get_parent() == geo and F.NOC.has_point(Vector2(b.position.x, b.position.z)):
			b.set_meta("surface", "carpet")
		elif METAL_PARTS.any(func(m: String): return n.begins_with(m)):
			b.set_meta("surface", "metal")


## F1: the NOC's spare console. Its screen is a second way into Rourke's session
## (the same puzzles and blanks, not copies: one hint ladder whichever screen asks),
## once someone finds its keyboard and power cord and switches it on. Until he asks,
## it waits for his escort as Server Room A's does.
func _build_spare_console() -> void:
	spare = Terminal.spawn(geo, F.at("spare_console"), F.yaw("spare_console"), "NOC", db, terminal_ui)
	spare.name = "SpareConsole"
	spare.puzzles = terminal.puzzles
	spare.blanks = terminal.blanks
	spare.boot_lines = terminal.boot_lines
	spare.locked = true
	spare.locked_message = terminal.locked_message
	spare.queried.connect(_on_query.bind(1))
	spare_rig = TerminalRig.attach(spare, ["power", "power_cord", "keyboard"])
	spare_keyboard = GearPickup.place(self, "keyboard", F.SPARE_KEYBOARDS, "f14_keyboard")
	spare_cord = GearPickup.place(self, "power_cord", F.SPARE_CORDS, "f14_power_cord")
	# The night staff's stepped-out rooms (the crew's idle lines).
	var rooms := F.rooms().merged(F.staff_rooms())
	rooms["supervisor_office"] = F.SUPERVISOR_OFFICE
	for k in F.STEPPED_OUT:
		var r: Rect2 = rooms[k]
		idle_spot("14_" + k, F.mid(r, 1.0), Vector3(r.size.x - 0.4, 2.0, r.size.y - 0.4))


## A rack of servers like the bank's, without a controller on its end.
func _compute_rack(at: Vector3) -> void:
	Greybox.box(geo, at + Vector3(0, 1.05, 0), Vector3(4.0, 2.1, 0.9), Color(0.12, 0.12, 0.14), "RackCompute")
	for k in 4:
		Greybox.panel(geo, at + Vector3(randf_range(-1.7, 1.7), randf_range(0.3, 1.9), 0.46), Vector3(0.04, 0.04, 0.01), Color(0.2, 1.0, 0.3), 3.0)


## A plate beside each of the floor's doors (ServerFloor.PLATES) with its id, and a
## light that's red while the lock won't release.
func _build_door_plates() -> void:
	for p in F.PLATES:
		var row: Array = db.run_silent("SELECT zone, locked FROM doors WHERE id = '%s'" % p[0])
		if row.is_empty():
			continue
		var plate := Node3D.new()
		plate.name = "Plate_" + p[0]
		plate.position = p[1]
		plate.rotation_degrees.y = p[2]
		geo.add_child(plate)
		Greybox.panel(plate, Vector3(0, 0, -0.005), Vector3(0.2, 0.16, 0.01), Color(0.78, 0.76, 0.7))
		# The light says a door is stuck; only the doors table says its zone, so
		# walking the floor can't stand in for the query.
		Greybox.label(plate, Vector3(0, 0.025, 0.002), p[0], 30, Color(0.12, 0.12, 0.15))
		var lamp := Greybox.panel(plate, Vector3(0, -0.045, 0.002), Vector3(0.05, 0.025, 0.01), Color.WHITE, 3.0)
		lamp.name = "Lamp"
		door_plates[p[0]] = lamp
		_light_plate(p[0], int(row[0]["locked"]) == 1)
		if int(row[0]["locked"]) == 1:
			ClueSpot.watch(plate, Vector3.ZERO, "controller", "%s door: red light (stuck)." % p[0], "Door plate")


## A paper spot on a rack's face, held 9 mm proud of it: the rack's status LEDs stand
## a centimetre out, and a paper in among them flickers with them.
func _on_rack(spot: String) -> Vector3:
	return F.at(spot) + Basis(Vector3.UP, deg_to_rad(F.yaw(spot))) * Vector3(0, 0, -0.009)


func _rack_card(pos: Vector3, facing: float, flat: bool) -> void:
	var card := Document.place(geo, pos, facing, "SERVER ROOM B - RACK MONITORING", [
		"SERVER ROOM B - RACK MONITORING",
		{"before": "Rack temperatures are logged in the table ", "filled": "racks", "after": "."},
		"Columns: id, room, temp_c, load_pct, note",
		"ALERT if temp_c > %d" % Level1Data.INTERLOCK_C,
		"Running hot? Reseat that rack's fan tray.",
		{"text": "40 on the dot is fine. It's OVER 40 that trips it.", "hand": true},
	], flat, "laminated", Vector2(0.3, 0.21) if not flat else Vector2(0.21, 0.15))
	card.spot = "rack_card"
	card.clues = [
		{"case": "hot_rack", "text": "Rack temperatures are in the table racks. Columns: id, room, temp_c, load_pct, note."},
		{"case": "hot_rack", "text": "ALERT if temp_c > %d. Running hot? Reseat that rack's fan tray." % Level1Data.INTERLOCK_C},
	]
	card.pieces = [{"case": "hot_rack", "piece": "table", "text": "racks", "kind": "table"}, {"case": "hot_rack", "piece": "more", "text": ">", "kind": "keyword"}]
	card.read_by.connect(func(_p): _book_found("easy_sql_7"))  # More than, less than


func _facilities_card(pos: Vector3, facing: float, flat: bool) -> void:
	var card := Document.place(geo, pos, facing, "FACILITIES - LIGHTING CIRCUITS", [
		"FACILITIES - LIGHTING CIRCUITS",
		{"before": "Before a reset, pull every light that's 'dead' OR 'flickering' from the table ", "filled": "lights", "after": "."},
		"Columns: id, room, floor, is_on, status",
		"One reset clears the lot.",
		"Lights marked 'off' are off on purpose. Leave them.",
	], flat, "laminated", Vector2(0.3, 0.21) if not flat else Vector2(0.21, 0.15))
	card.pieces = [{"case": "dark_room", "piece": "table", "text": "lights", "kind": "table"}, {"case": "dark_room", "piece": "dead", "text": "dead", "kind": "value"},
		{"case": "dark_room", "piece": "flickering", "text": "flickering", "kind": "value"}]
	card.read_by.connect(func(_p):
		_book_found("easy_sql_8")  # Either one will do
		_side_case_read("dark_room"))
	card.clues = [
		{"case": "dark_room", "text": "List every light that's 'dead' OR 'flickering' in the lights table (columns: id, room, floor, is_on, status), then reset the circuit by the break room door."},
		{"case": "dark_room", "text": "Lights marked 'off' are off on purpose. Leave them."},
	]


func _light_plate(id: String, stuck: bool) -> void:
	if door_plates.has(id):
		(door_plates[id] as MeshInstance3D).material_override = Greybox.mat(Color(1.0, 0.15, 0.1) if stuck else Color(0.2, 1.0, 0.3), 3.0)


## What's printed on a door's plate ("" if it has none).
func plate_text(id: String) -> String:
	var plate := geo.get_node_or_null("Plate_" + id)
	if plate == null:
		return ""
	for c in plate.get_children():
		if c is Label3D:
			return (c as Label3D).text
	return ""


func _on_noc_entered() -> void:
	hud.line("l1_noc_2")


## The controller case's pieces for a run whose stuck doors are in zone `z`.
static func controller_pieces(z: String) -> Array:
	return [
		{"id": "table", "label": "The table", "value": "door_controllers", "task": "Find the table of door controllers", "where": "The card on the controller racks", "seen_in": "door_controllers", "blank": "enter_table_name"},
		{"id": "zone", "label": "The stuck doors' zone", "value": z, "task": "Find the zone the stuck doors share", "where": "Ask the doors table which doors won't release", "blank": "enter_zone"},
		{"id": "status", "label": "What a stuck lock reads", "value": "fault", "task": "Find the status a stuck lock shows", "where": "Someone's handwritten reminders, by the terminal", "blank": "enter_status"},
	]


## The hot rack's pieces: the limit is the interlock's.
static func hot_pieces() -> Array:
	return [
		{"id": "table", "label": "The table", "value": "racks", "task": "Find where rack temperatures are logged", "where": "Server Room B's monitoring card", "seen_in": "racks", "blank": "enter_table_name"},
		{"id": "more", "label": "More than", "value": ">", "task": "Find how to keep only the hot ones", "where": "Server Room B's monitoring card", "blank": "enter_more_than", "word": true},  # W11
		{"id": "limit", "label": "The limit", "value": str(Level1Data.INTERLOCK_C), "task": "Find how hot is too hot", "where": "The sealed door itself", "blank": "enter_limit"},
	]


## The controller puzzle for a run whose stuck doors are in `z`. Hints follow the
## ladder: the query's shape with enter_zone for the zone, then how to find it, then exact.
static func controller_puzzle_for(z: String) -> Puzzle:
	return Puzzle.new("controller",
		"SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % z, ["id"], false, [
		"The shape of it:\n" +
		"    [color=#ffffff]SELECT id FROM door_controllers WHERE zone = 'enter_zone' AND status = 'fault';[/color]\n" +
		"  SELECT id                 just the controller's id\n" +
		"  FROM door_controllers     from the table of door controllers\n" +
		"  WHERE zone = 'enter_zone' keep only the rows in that zone\n" +
		"  AND status = 'fault'      ...that are ALSO faulted. Both must be true.\n" +
		"Replace enter_zone with the zone the stuck doors share.",
		"Replace enter_zone with the zone your doors query showed for the stuck doors. " +
		"No result yet? Run the doors query first: .hint walks you through it.",
		"Type this exactly and press Enter:\n" +
		"    [color=#ffffff]SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'fault';[/color]\n" % z +
		"Then point at its id and add it to your notebook. Next, count the faulted controllers for the sign-off form on the controller racks, and press E on that rack's panel in Server Room A: its id is on the end facing the center aisle.",
	])


## The first step: the stuck doors, and the zone they share. Hints follow the ladder.
static func stuck_doors_puzzle_for() -> Puzzle:
	return Puzzle.new("stuck_doors", "SELECT name, zone FROM doors WHERE locked = 1", ["name", "zone"], false, [
		"The shape of it:\n" +
		"    [color=#ffffff]SELECT name, zone FROM doors WHERE locked = enter_number;[/color]\n" +
		"  SELECT name, zone           each door's name and zone\n" +
		"  FROM doors                  from the table of doors\n" +
		"  WHERE locked = enter_number keep only the rows where locked is that number\n" +
		"Replace enter_number with the number the doors table uses for a door that won't release. The NOC shift log says which.",
		"The NOC shift log says what locked holds for a door that won't release. Numbers go in without quotes. " +
		"Then find the shift log's three doors in the result: they share one zone.",
		"Type this exactly and press Enter:\n" +
		"    [color=#ffffff]SELECT name, zone FROM doors WHERE locked = 1;[/color]\n" +
		"The shift log's three doors share one zone. Point at it and add it to your notebook.",
	])


## Optional: every light that's out, dead or flickering, for facilities' circuit reset.
static func dark_room_puzzle_for() -> Puzzle:
	return Puzzle.new("dark_room",
		"SELECT room, status FROM lights WHERE status = 'dead' OR status = 'flickering'", ["room", "status"], false, [
		"The shape of it:\n" +
		"    [color=#ffffff]SELECT room, status FROM lights WHERE status = 'enter_status' OR status = 'enter_other_status';[/color]\n" +
		"  SELECT room, status               each light's room and status\n" +
		"  FROM lights                       from the lights table\n" +
		"  WHERE status = 'enter_status'     keep the rows with this status\n" +
		"  OR status = 'enter_other_status'  ...or with this one. Either will do.\n" +
		"Replace enter_status and enter_other_status with the two statuses on facilities' card by the break room door.",
		"Facilities' card in the break room names the two statuses to list. Words go in 'single quotes'. " +
		"With OR, a row stays if either condition is true.",
		"Type this exactly and press Enter:\n" +
		"    [color=#ffffff]SELECT room, status FROM lights WHERE status = 'dead' OR status = 'flickering';[/color]\n" +
		"Then reset the lighting circuit by the break room door.",
	])


## Before the reset: how many controllers are faulted, floor-wide. COUNT(id) and
## AS n give the same value, so they pass too.
static func count_puzzle_for() -> Puzzle:
	return Puzzle.new("faulted_count",
		"SELECT COUNT(*) FROM door_controllers WHERE status = 'fault'", ["count(*)"], false, [
		"The shape of it:\n" +
		"    [color=#ffffff]SELECT COUNT(*) FROM enter_table_name WHERE status = 'fault';[/color]\n" +
		"  SELECT COUNT(*)         how many rows, not the rows themselves\n" +
		"  FROM enter_table_name   from the table that lists the controllers\n" +
		"  WHERE status = 'fault'  count only the faulted ones\n" +
		"Replace enter_table_name with the table you found the faulted controller in.",
		"The DOOR CONTROLLERS card on the controller racks names the table. COUNT(*) counts rows, like WARDEN's printout on the printer. The sign-off form says 'offline' units don't count.",
		"Type this exactly and press Enter:\n" +
		"    [color=#ffffff]SELECT COUNT(*) FROM door_controllers WHERE status = 'fault';[/color]\n" +
		"Then point at the number and add it to your notebook, and reset the faulted controller at its rack.",
	])


## Optional: Server Room B's rack over the vault's fire interlock limit.
static func hot_rack_puzzle_for() -> Puzzle:
	return Puzzle.new("hot_rack",
		"SELECT id FROM racks WHERE temp_c > %d" % Level1Data.INTERLOCK_C, ["id"], false, [
		"The shape of it:\n" +
		"    [color=#ffffff]SELECT id, temp_c FROM racks WHERE temp_c > enter_limit;[/color]\n" +
		"  SELECT id, temp_c            each rack's id and temperature\n" +
		"  FROM racks                   from the rack table\n" +
		"  WHERE temp_c > enter_limit   only rows where temp_c is more than the limit\n" +
		"Replace enter_limit with the limit on the cable vault's back door (a number: no quotes).",
		"The fire interlock plate on the cable vault's back door (in the NOC) gives the limit, in °C.",
		"Type this exactly and press Enter:\n" +
		"    [color=#ffffff]SELECT id, temp_c FROM racks WHERE temp_c > %d;[/color]\n" % Level1Data.INTERLOCK_C +
		"Then point at the rack's id and add it to your notebook, and reseat its fan tray in Server Room B.",
	])


## The staff rooms the rebuild adds (ServerFloor.STAFF_ROOMS): bare and unlit
## behind locked doors until each one's PR furnishes it.
func _build_staff_rooms(c: Dictionary, door: Dictionary) -> void:
	for k in F.STAFF_ROOMS:
		var r: Rect2 = F.STAFF_ROOMS[k][0]
		var id: String = F.STAFF_ROOMS[k][1]
		var d := F.door(id)
		var wall := "s" if is_equal_approx(d.z, F.south(r)) else "n"
		var h: float = {"cooling_plant": F.PLANT_H, "staging": F.STAGING_H}.get(k, F.ROOM_H)
		Greybox.room(geo, F.mid(r), F.box_size(r, h), c, [_door_gap(r, wall, id, door)])
		var leaf := add_door(id, d + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08))
		leaf.make_hinged(Vector3(-0.675, 0, 0), 90.0 if wall == "s" else -90.0)
		leaf.locked = not k in F.OPEN_ROOMS
		# Its sign on the corridor side, over the door.
		var out := -0.12 if wall == "n" else 0.12
		Greybox.label(geo, d + Vector3(0, 2.45, out), F.SIGNS[k], 36, Color(0.15, 0.15, 0.2), 180.0 if wall == "n" else 0.0)
		if k in F.OPEN_ROOMS:  # a fitting every 7 m or so each way
			var nx := ceili(r.size.x / 7.5)
			var nz := ceili(r.size.y / 7.5)
			for i in nx:
				for j in nz:
					var at := Vector3(r.position.x + r.size.x * (i + 0.5) / nx, h - 0.1, r.position.y + r.size.y * (j + 0.5) / nz)
					add_light(k, at, 8.0 if h < 4.0 else 11.0, 1.0 if h < 4.0 else 1.3, Color(0.95, 0.93, 0.85))  # the plant's reach further down
	_build_restrooms()
	_build_print_room()
	_build_engineering()
	_build_machine_rooms()
	_build_supervisor_office()


## MEN and WOMEN: sinks along the west wall, two stalls along the east wall at the
## far end (the ground floor's, turned round), each stall's door standing open.
func _build_restrooms() -> void:
	var panel := Color(0.55, 0.6, 0.62)
	for k in ["men", "women"]:
		var r: Rect2 = F.STAFF_ROOMS[k][0]
		var m := F.mid(r)
		Greybox.box(geo, Vector3(r.position.x + 0.375, 0.45, m.z + 1.5), Vector3(0.5, 0.9, 2.0), Color(0.85, 0.85, 0.82), "Sinks")  # off the tiles
		var front: float = r.end.x - F.STALL.x  # the stalls' fronts
		var jamb := (F.STALL.y - F.STALL_DOORWAY) / 2.0
		var depth: float = F.STALL.x - 0.1  # front to the wall's face
		for stall in F.stalls(r):
			Greybox.box(geo, Vector3(front + depth / 2.0, 1.0, stall.z - F.STALL.y / 2.0), Vector3(depth, 2.0, 0.05), panel, "StallWall")  # its north side
			for side in [-1.0, 1.0]:
				Greybox.box(geo, Vector3(front, 1.0, stall.z + side * (F.STALL.y - jamb) / 2.0), Vector3(0.05, 2.0, jamb - 0.03), panel, "StallWall")
			StallDoor.make(self, Vector3(front, 0, stall.z - F.STALL_DOORWAY / 2.0), F.STALL_DOORWAY)


## The print room: the floor's line printer, where WARDEN's reports come out, a
## work table, pigeonholes for collected printouts and boxes of fanfold paper.
func _build_print_room() -> void:
	var r: Rect2 = F.STAFF_ROOMS.print_room[0]
	var lp := F.at("line_printer")
	for dx in [0.0, -3.5]:  # WARDEN's, and the spare beside it
		ArtProps.line_printer(geo, lp + Vector3(dx, 0, 0), F.yaw("line_printer"))
	Greybox.box(geo, Vector3(r.end.x - 0.5, 0.45, F.mid(r).z), Vector3(0.8, 0.9, 2.6), Color(0.5, 0.48, 0.44), "PrintTable")
	Greybox.box(geo, Vector3(r.position.x + 0.42, 1.0, F.mid(r).z), Vector3(0.6, 2.0, 3.0), Color(0.45, 0.38, 0.28), "Pigeonholes")


## The floor's back rooms: staging (benches, crates and rack carts, its back half
## kept clear under the loft), the tape library (the robot cabinets in a row behind
## glass, shelves of tapes), electrical (two strings of UPS batteries and the power
## distribution units) and the cooling plant (chillers, air handlers, pipework).
func _build_machine_rooms() -> void:
	var grey := Color(0.6, 0.61, 0.6)
	# Staging.
	var st: Rect2 = F.STAFF_ROOMS.staging[0]
	Greybox.box(geo, Vector3(st.position.x + 0.55, 0.45, st.position.y + 4.0), Vector3(0.9, 0.9, 3.0), Color(0.3, 0.45, 0.55), "StagingBench")
	for i in 2:
		Greybox.box(geo, Vector3(st.end.x - 3.5 + i * 1.5, 0.9, st.position.y + 3.5), Vector3(0.7, 1.8, 1.0), Color(0.12, 0.12, 0.14), "RackCart")
	_build_loft()
	# The tape library: six robot cabinets along the north wall, fronts to the room.
	var tl: Rect2 = F.STAFF_ROOMS.tape_library[0]
	var tz: float = tl.position.y + 0.1 + 0.47
	for i in 6:
		var cab := ArtProps.tape_library(geo, Vector3(F.mid(tl).x + (i - 2.5) * 1.24, 0, tz), 180.0, i != F.TAPE_JAMMED)
		if i != F.TAPE_JAMMED:
			tape_cabinets.append(cab)
		if i == F.TAPE_JAMMED:  # F4: stopped mid-swap, a screwdriver in its gears
			tape_robot = TapeRobot.fit(cab)
			tape_gears = GearTrain.make(geo, "f14_tape", F.TAPE_GEARS, 90.0, tape_robot, true)
	_build_mercer_tape()
	for z in [-6.0, -1.0]:
		Greybox.box(geo, Vector3(tl.position.x + 0.37, 1.0, F.mid(tl).z + z + 2.0), Vector3(0.5, 2.0, 4.0), grey, "TapeShelf")
	# Electrical: two battery strings along the north wall, the PDUs along the west.
	var el: Rect2 = F.STAFF_ROOMS.electrical[0]
	for x in [-4.0, 4.0]:
		for z in [el.position.y + 0.1 + 0.27, F.mid(el).z - 3.5]:  # against the wall, and a free-standing pair
			ArtProps.ups_batteries(geo, Vector3(F.mid(el).x + x, 0, z), 180.0, 3.2, 4)
	Greybox.box(geo, Vector3(el.position.x + 1.8, 0.95, el.position.y + 0.1 + 0.46), Vector3(1.2, 1.9, 0.9), Color(0.55, 0.56, 0.52), "UpsModule")
	Greybox.box(geo, Vector3(el.end.x - 0.52, 1.1, F.mid(el).z), Vector3(0.8, 2.2, 7.0), Color(0.5, 0.52, 0.5), "Switchgear")
	for z in [-3.0, 0.0, 3.0]:
		Greybox.box(geo, Vector3(el.position.x + 0.42, 0.95, F.mid(el).z + z), Vector3(0.6, 1.9, 0.8), Color(0.55, 0.56, 0.52), "Pdu")
	_build_spares_box()
	# The cooling plant: two chillers in the middle, air handlers along the east wall
	# and the pipes between them overhead.
	var cp: Rect2 = F.STAFF_ROOMS.cooling_plant[0]
	var cm := F.mid(cp)
	for z in [-5.0, 2.5]:
		Greybox.box(geo, Vector3(cm.x - 2.0, 0.9, cm.z + z), Vector3(2.0, 1.8, 4.0), Color(0.3, 0.42, 0.5), "Chiller")
		var pipe_end: float = cp.end.x - 0.12  # into the wall over the air handlers
		Greybox.box(geo, Vector3((cm.x - 2.0 + pipe_end) / 2.0, 3.0, cm.z + z), Vector3(pipe_end - cm.x + 2.0, 0.3, 0.3), Color(0.25, 0.4, 0.3), "Pipe")
	for z in [-7.0, 0.0, 7.0]:
		Greybox.box(geo, Vector3(cp.end.x - 0.92, 1.3, cm.z + z), Vector3(1.6, 2.6, 3.0), Color(0.78, 0.78, 0.74), "AirHandler")
	# Up in the double height: air handlers 1 and 3 blow up into a supply header along
	# the east wall, high over air handler 2 (standing room under it on that one's top).
	var galv := Color(0.62, 0.64, 0.66)
	var duct_x: float = cp.end.x - 0.12 - 0.005 - 0.6
	for z in [-7.0, 7.0]:
		Greybox.box(geo, Vector3(duct_x, (2.6 + 5.2) / 2.0, cm.z + z), Vector3(1.0, 5.2 - 2.6, 2.0), galv, "SupplyDuct")
	Greybox.box(geo, Vector3(duct_x, 5.5, cm.z), Vector3(1.2, 0.6, 16.0), galv, "SupplyDuctHeader")
	# Chiller 2's chilled water into air handler 2, a lagged pair low on stands: a
	# step up off the floor, and from it onto the air handler's top.
	var run: Array = F.CHW_RUN
	var dia := 0.36
	for dz in [-0.2, 0.2]:
		Greybox.box(geo, Vector3((run[0] + run[1]) / 2.0, run[3] - dia / 2.0, run[2] + dz), Vector3(run[1] - run[0], dia, dia), Color(0.82, 0.83, 0.8), "ChwPipe")
	for x in [run[0] + 0.8, (run[0] + run[1]) / 2.0, run[1] - 0.8]:
		Greybox.box(geo, Vector3(x, (run[3] - dia) / 2.0, run[2]), Vector3(0.12, run[3] - dia, 0.6), Color(0.35, 0.36, 0.34), "ChwStand")
	for z in [-3.0, -1.5]:
		Greybox.box(geo, Vector3(cp.position.x + 0.55, 0.5, cm.z + z), Vector3(0.7, 1.0, 0.9), Color(0.2, 0.35, 0.55), "Pump")
	Greybox.box(geo, Vector3(cp.position.x + 0.25, 1.4, F.south(cp) - 3.0), Vector3(0.3, 1.2, 0.9), Color(0.7, 0.7, 0.66), "ControlPanel")
	# The tape library's other shelves, along its east wall, and the fire safe for the off-site tapes.
	for z in [-5.0, 0.0]:
		Greybox.box(geo, Vector3(tl.end.x - 0.37, 1.0, F.mid(tl).z + z), Vector3(0.5, 2.0, 4.0), grey, "TapeShelf")
	Greybox.box(geo, Vector3(tl.position.x + 0.52, 0.7, F.south(tl) - 3.0), Vector3(0.8, 1.4, 0.9), Color(0.45, 0.46, 0.43), "MediaSafe")
	for x in [-3.0, 3.0]:  # a back-to-back pair of shelves down the middle
		for dz in [-0.26, 0.26]:
			Greybox.box(geo, Vector3(F.mid(tl).x + x, 1.0, F.mid(tl).z + 1.0 + dz), Vector3(4.0, 2.0, 0.5), grey, "TapeShelf")
	Greybox.box(geo, Vector3(el.end.x - 2.2, 0.95, el.position.y + 0.1 + 0.46), Vector3(1.2, 1.9, 0.9), Color(0.55, 0.56, 0.52), "UpsModule")
	var pr: Rect2 = F.STAFF_ROOMS.print_room[0]
	Greybox.box(geo, Vector3(F.mid(pr).x - 3.5, 0.45, F.mid(pr).z - 0.5), Vector3(2.4, 0.9, 1.0), Color(0.5, 0.48, 0.44), "PrintTable")


## The tape robot's reward: Mercer's second tape. Once the robot's swap is done its
## I/O hatch lies open, and on it is a DAT cartridge with his pen on the label: one
## copy, for whoever takes it ("Take the tape"). The backup operator's DAT deck, on
## the desk by the door, plays it for the whole crew; whoever is in the tape
## library while it plays earns Do Not Recycle, and the tape goes back to its holder.
func _build_mercer_tape() -> void:
	var cab := tape_robot.cabinet
	# On the dropped hatch (its inner face up once it's open), hidden until then.
	mercer_tape_model = Node3D.new()
	mercer_tape_model.name = "MercerTape"
	mercer_tape_model.position = Vector3(0, 0.075, 0.006 + 0.0053)
	mercer_tape_model.visible = false
	tape_robot.hatch.add_child(mercer_tape_model)
	_dat_cartridge(mercer_tape_model)
	# Its aim box stands over the open hatch, clear of the cabinet's front.
	mercer_tape = ItemDock.make(cab, Vector3(-0.25, 0.33, -0.56), Vector3(0.3, 0.16, 0.2), "Take the tape", F.MERCER_TAPE)
	mercer_tape.name = "MercerTapeSlot"
	mercer_tape.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)  # aimed at, never bumped into
	mercer_tape.already = ""
	mercer_tape.enabled = false
	mercer_tape.taken.connect(_on_mercer_tape_taken)
	tape_robot.finished.connect(func():
		if mercer_tape.taken_by.is_empty():
			mercer_tape_model.visible = true
			mercer_tape.enabled = true)
	# The deck: a portable DAT recorder, the night operator's own, headphones off the desk's edge.
	var deck := Node3D.new()
	deck.name = "DatDeck"
	deck.position = F.TAPE_DECK
	deck.rotation_degrees.y = 90.0  # its front, local -z, to the operator's chair (west)
	geo.add_child(deck)
	var m := ArtMesh.new()
	var body := Color(0.16, 0.16, 0.17)
	m.box(Vector3(0, 0.03, 0), Vector3(0.22, 0.06, 0.15), body)
	m.box(Vector3(0.04, 0.0605, 0.01), Vector3(0.1, 0.001, 0.08), Color(0.1, 0.1, 0.11))  # the cassette door
	m.box(Vector3(-0.07, 0.0605, -0.04), Vector3(0.05, 0.001, 0.018), Color(0.2, 0.12, 0.04))  # its display, dark
	for i in 4:
		m.box(Vector3(-0.09 + i * 0.022, 0.035, -0.0755), Vector3(0.016, 0.01, 0.001), Color(0.55, 0.56, 0.55))  # play, stop, rewind, record
	m.commit(deck, "Mesh", false, 0.5)
	var phones := ArtMesh.new()  # over the desk's front edge, hung by their cord
	var edge := -0.255  # local z of the desk's front edge (the desk's 0.75 deep, its middle 0.12 east of the deck's)
	var cord := Color(0.08, 0.08, 0.08)
	var hang := Vector3(-0.05, -0.1, edge - 0.025)  # the top of the band
	phones.rod(Vector3(-0.03, 0.03, -0.075), Vector3(-0.05, 0.0, edge + 0.005), 0.0025, cord)
	phones.rod(Vector3(-0.05, 0.0, edge + 0.005), hang, 0.0025, cord)
	for sx in [-1.0, 1.0]:
		var cup := hang + Vector3(sx * 0.07, -0.12, 0)
		phones.rod(cup, cup + Vector3(sx * 0.025, 0, 0), 0.035, Color(0.12, 0.12, 0.13), 10, true)  # an ear cup, facing the other
		phones.rod(cup + Vector3(-sx * 0.004, 0, 0), cup, 0.03, Color(0.3, 0.3, 0.32), 10, true)  # its pad
		phones.rod(hang, cup + Vector3(sx * 0.012, 0.035, 0), 0.006, Color(0.5, 0.5, 0.52))  # the band
	phones.commit(deck, "Headphones", false, 0.6)
	_deck_tape = Node3D.new()
	_deck_tape.name = "DeckTape"
	_deck_tape.position = Vector3(0.04, 0.066, 0.01)
	_deck_tape.rotation_degrees.x = -90.0  # lying in its door, label up
	_deck_tape.visible = false
	deck.add_child(_deck_tape)
	_dat_cartridge(_deck_tape)
	_deck_light = MeshInstance3D.new()
	_deck_light.name = "PlayLight"
	_deck_light.mesh = Greybox.box_mesh(Vector3(0.006, 0.006, 0.002))
	_deck_light.material_override = ArtPalette.glow(Color(0.2, 1.0, 0.3), 1.6)
	_deck_light.position = Vector3(-0.1, 0.045, -0.0765)
	_deck_light.visible = false
	deck.add_child(_deck_light)
	tape_deck = TapeDeck.new()
	tape_deck.name = "TapeDeck"
	tape_deck.prompt = "Play the tape"
	tape_deck.item = F.MERCER_TAPE
	tape_deck.position = Vector3(0, 0.06, 0)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.26, 0.12, 0.2)
	shape.shape = bs
	tape_deck.add_child(shape)
	tape_deck.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)
	deck.add_child(tape_deck)
	tape_deck.add_to_group("interactable")
	tape_deck.used.connect(func(p: Node): sync.event("_on_mercer_tape_play", [sync.peer_of(p)]))


## A DAT cartridge, 73 x 54 x 10.5 mm, lying flat in `parent` (its face +z, its
## label end +y), with Mercer's pen on the label.
static func _dat_cartridge(parent: Node3D) -> void:
	var m := ArtMesh.new()
	m.box(Vector3.ZERO, Vector3(0.073, 0.054, 0.0105), Color(0.1, 0.1, 0.11))
	m.box(Vector3(0, -0.008, 0.0055), Vector3(0.034, 0.012, 0.0006), Color(0.22, 0.22, 0.24))  # its window
	m.box(Vector3(0, 0.0165, 0.00535), Vector3(0.062, 0.014, 0.0003), Color(0.95, 0.94, 0.88))  # the label
	m.commit(parent, "Mesh", false, 0.4)
	var pen := Label3D.new()
	pen.name = "Label"
	pen.text = F.MERCER_TAPE_LABEL
	pen.font = NotebookArt.hand_font()
	pen.font_size = 48
	pen.pixel_size = 0.000048
	pen.modulate = Color(0.08, 0.09, 0.16)
	pen.outline_size = 0
	pen.double_sided = false
	pen.position = Vector3(0, 0.0165, 0.0056)
	parent.add_child(pen)


## Every machine: `peer_id` took the tape out of the robot's slot (one copy).
func _on_mercer_tape_taken(_peer_id: int) -> void:
	mercer_tape.enabled = false
	mercer_tape_model.visible = false


## Every machine: `peer_id`, holding the tape, put it in the deck. Everyone hears
## it; the host gives Do Not Recycle to whoever is in the tape library while it
## plays (as tape 1's closet). It plays once, then goes back to its holder.
func _on_mercer_tape_play(peer_id: int) -> void:
	tape_deck.enabled = false
	_tape_in_deck = peer_id
	if peer_id == players.id_of(player):
		player.inventory.remove(F.MERCER_TAPE)
	_deck_tape.visible = true
	_deck_light.visible = true
	Sfx.play(_deck_tape.get_parent(), "click", _deck_tape.position)
	_deck_hiss = Sfx.loop(_deck_tape.get_parent(), "tape_hiss", _deck_tape.position)  # under his voice
	if sync.is_host():
		var room := F.box(F.STAFF_ROOMS.tape_library[0], F.ROOM_H)
		sync.unlock_for(players.all_ids().filter(func(id):
			var body: Node3D = players.puppet(id)
			return body and room.has_point(to_local(body.global_position))), F.MERCER_TAPE_SECRET)
	await hud.lines(VoiceLines.ids_in_scene("l1_tape"))
	_return_mercer_tape()


## The tape comes out of the deck, back to whoever put it in (also on leaving the
## floor, if the lift goes before it's done).
func _return_mercer_tape() -> void:
	if _tape_in_deck < 0:
		return
	if _tape_in_deck == players.id_of(player):
		player.inventory.add(F.MERCER_TAPE)
	_tape_in_deck = -1
	_deck_tape.visible = false
	_deck_light.visible = false
	Sfx.play(_deck_tape.get_parent(), "click", _deck_light.position)  # stop
	if is_instance_valid(_deck_hiss):
		_deck_hiss.queue_free()


## The DAT deck: only the tape's holder can put it in. A teammate's press reaches
## the host as their puppet, which carries no inventory: their own machine checked.
class TapeDeck extends Interactable:
	var item := ""

	func get_prompt(player: Node) -> String:
		return super.get_prompt(player) if _holds(player) else ""

	func interact(player: Node) -> void:
		if _holds(player):
			super.interact(player)

	func _holds(player: Node) -> bool:
		var inv = player.get("inventory")
		return inv == null or inv.has(item)


## F5: a small steel parts cabinet on electrical's south wall beside the fuse
## cabinet, its one drawer shut, a good fuse in the drawer. Its front faces into
## the room (-z); the drawer slides out past its front, so the fuse comes out with it.
func _build_spares_box() -> void:
	var size: Vector3 = F.SPARES_BOX_SIZE
	var box := Node3D.new()
	box.name = "SparesBox"
	box.position = F.SPARES_BOX
	box.rotation_degrees.y = 180.0  # its front, local +z, into the room
	geo.add_child(box)
	var steel := Color(0.5, 0.52, 0.5)
	var t := 0.01
	KitPiece._box(box, Vector3(0, 0, t / 2.0 + 0.002), Vector3(size.x, size.y, t), steel)  # back, off the wall
	for sx in [-1.0, 1.0]:
		KitPiece._box(box, Vector3(sx * (size.x - t) / 2.0, 0, size.z / 2.0 + 0.001), Vector3(t, size.y, size.z - 0.002), steel)
	for sy in [-1.0, 1.0]:
		KitPiece._box(box, Vector3(0, sy * (size.y - t) / 2.0, size.z / 2.0 + 0.001), Vector3(size.x - 2.0 * t - 0.004, t, size.z - 0.002), steel)
	var front := size.z + 0.006
	spares_box = Openable.make(box, "f14_spares", "drawer", Vector3(0, 0, front - 0.02), Vector3(size.x, size.y, 0.04), Vector3(0, 0, front))
	spares_box.travel = 0.24
	var tray := Color(0.42, 0.44, 0.42)
	var dp := spares_box.part
	KitPiece._box(dp, Vector3(0, 0, 0), Vector3(size.x - 0.03, size.y - 0.03, 0.008), steel.darkened(0.08))  # its front
	KitPiece._box(dp, Vector3(0, 0.0, 0.012), Vector3(0.1, 0.018, 0.014), Color(0.2, 0.2, 0.2))  # its pull
	var floor_y := -size.y / 2.0 + t + 0.012
	KitPiece._box(dp, Vector3(0, floor_y - 0.003, -0.11), Vector3(size.x - 0.05, 0.006, 0.2), tray)  # its tray
	spare_fuse = GearPickup.make(dp, "fuse", Vector3(0, floor_y + 0.003, -0.1), 15.0)
	spare_fuse.name = "Gear_f14_spare_fuse"
	spares_box.inside = spare_fuse
	spare_fuse.enabled = false  # until the drawer's out


## F3: staging's storage loft over its back half, on two posts and the walls, a
## railing along its front but for the gap at the west end where its ladder hung,
## over a boarded bay. The ladder's up on the deck: someone pulled it up after them.
## Up it with a leg-up (braced against the boarding), or alone up two crates, and
## then a network cable tied off at the gap for everyone else.
func _build_loft() -> void:
	var d := F.LOFT
	var top: float = F.LOFT_TOP
	var steel := Color(0.36, 0.38, 0.4)
	Greybox.box(geo, Vector3(d.get_center().x, top - 0.1, d.get_center().y), Vector3(d.size.x, 0.2, d.size.y), Color(0.42, 0.42, 0.4), "LoftDeck")
	for x in [38.4, 41.4]:
		Greybox.box(geo, Vector3(x, (top - 0.2) / 2.0, d.position.y + 0.2), Vector3(0.15, top - 0.2, 0.15), steel, "LoftPost")
	# The boarded bay under the gap: plywood, 1 cm back from the deck's edge.
	var gap: float = F.LOFT_GAP_END
	Greybox.box(geo, Vector3((d.position.x + gap) / 2.0, (top - 0.2) / 2.0, d.position.y + 0.03), Vector3(gap - d.position.x, top - 0.2, 0.04), Color(0.62, 0.52, 0.36), "LoftBoarding")
	# The railing, from the gap to the east wall.
	var rail_z: float = d.position.y + 0.2
	var n := ceili((d.end.x - gap) / 1.6)
	for i in n + 1:
		var x: float = gap + 0.03 + (d.end.x - 0.03 - gap - 0.03) * i / n
		Greybox.box(geo, Vector3(x, top + 0.5, rail_z), Vector3(0.05, 1.0, 0.05), steel, "LoftRailPost")
	for y in [top + 0.5, top + 0.97]:
		Greybox.box(geo, Vector3((gap + d.end.x) / 2.0, y, rail_z - 0.05), Vector3(d.end.x - gap, 0.05, 0.04), steel, "LoftRail")
	# Lights under it, on the deck's underside.
	for x in [37.0, 41.5]:
		add_light("staging", Vector3(x, top - 0.2, d.get_center().y), 6.0, 0.8, Color(0.95, 0.93, 0.85))
	loft_anchor = CableAnchor.make(geo, Vector3((d.position.x + gap) / 2.0, top, d.position.y), Vector3.FORWARD, top)
	loft_anchor.name = "LoftAnchor"
	for i in F.LOFT_CRATES.size():
		var c: Array = F.LOFT_CRATES[i]
		crates.append(Crate.make(self, c[0], deg_to_rad(c[1]), "f14_loft_%d" % (i + 1)))


## The NOC shift supervisor's office: a low wall with glass over it on the two sides
## that face the floor, a doorway in the east side.
func _build_supervisor_office() -> void:
	var o := F.SUPERVISOR_OFFICE
	var wall_c := Color(0.62, 0.63, 0.6)
	var low := 1.0
	var top := 2.4
	var x_w: float = o.position.x + 0.12  # just off the NOC's own wall
	var x_e: float = o.end.x
	var z_n: float = o.position.y
	var z_s: float = o.end.y - 0.12
	var spans := [  # [center x, center z, size x, size z]
		[(x_w + x_e - 0.05) / 2.0, z_n, x_e - 0.05 - x_w, 0.1],
		[x_e, (z_n - 0.05 + F.SUPERVISOR_DOOR_Z - 0.7) / 2.0, 0.1, F.SUPERVISOR_DOOR_Z - 0.7 - z_n + 0.05],
		[x_e, (F.SUPERVISOR_DOOR_Z + 0.7 + z_s) / 2.0, 0.1, z_s - F.SUPERVISOR_DOOR_Z - 0.7],
	]
	for sp in spans:
		Greybox.box(geo, Vector3(sp[0], low / 2.0, sp[1]), Vector3(sp[2], low, sp[3]), wall_c, "OfficePartition")
		var thin := Vector3(sp[2], top - low, 0.04) if sp[3] < 0.2 else Vector3(0.04, top - low, sp[3])
		GroundFloor._see_through(Greybox.box(geo, Vector3(sp[0], (low + top) / 2.0, sp[1]), thin, Color(0.7, 0.8, 0.82), "OfficeGlass"), 0.2, 0.05)
	add_light("noc", F.mid(o, F.ROOM_H - 0.1), 7.0, 0.9, Color(0.95, 0.93, 0.85))  # left on when the supervisor stepped out


## Systems engineering: six cubicles in two rows (back panels to the door), a
## whiteboard, and the engineering manager's office in the far corner. Nobody
## works here at night.
func _build_engineering() -> void:
	var panel := Color(0.5, 0.52, 0.56)
	var half: float = F.CUBICLE_W / 2.0
	for z in F.CUBICLE_ROWS:
		var back: float = z - 0.45  # the panel behind each desk
		Greybox.box(geo, Vector3(F.CUBICLE_X[1], 0.7, back), Vector3(F.CUBICLE_W * 3.0, 1.4, 0.05), panel, "CubiclePanel")
		for i in 4:
			var x: float = F.CUBICLE_X[0] - half + i * F.CUBICLE_W
			Greybox.box(geo, Vector3(x, 0.7, back + 0.025 + 1.3), Vector3(0.05, 1.4, 2.6), panel, "CubiclePanel")
	# The manager's office: two partitions with a doorway, short of the room's walls.
	var o := F.ENG_OFFICE
	var wall_c := Color(0.62, 0.63, 0.6)
	var face_e: float = o.end.x - 0.1  # the room's own walls' faces
	var face_s: float = o.end.y - 0.1
	var x0: float = o.position.x
	var z0: float = o.position.y
	Greybox.box(geo, Vector3((x0 + face_e - 0.02) / 2.0, 1.2, z0), Vector3(face_e - 0.02 - x0, 2.4, 0.1), wall_c, "OfficePartition")
	var door_z: float = z0 + 3.0
	Greybox.box(geo, Vector3(x0, 1.2, (z0 + 0.05 + door_z - 0.7) / 2.0), Vector3(0.1, 2.4, door_z - 0.7 - z0 - 0.05), wall_c, "OfficePartition")
	Greybox.box(geo, Vector3(x0, 1.2, (door_z + 0.7 + face_s - 0.02) / 2.0), Vector3(0.1, 2.4, face_s - 0.02 - door_z - 0.7), wall_c, "OfficePartition")


## Where a world x (a north or south wall) or z (an east or west wall) falls along
## room `r`'s wall, as Greybox.room's gap "at" (from the wall's middle).
func _along(r: Rect2, wall: String, v: float) -> float:
	var m := F.mid(r)
	return v - (m.x if wall == "n" or wall == "s" else m.z)


## A gap in room `r`'s `wall` for door `id` (ServerFloor.DOORS).
func _door_gap(r: Rect2, wall: String, id: String, size: Dictionary) -> Dictionary:
	var d := F.door(id)
	return _gap(wall, _along(r, wall, d.x if wall == "n" or wall == "s" else d.z), size)


func _gap(wall: String, at: float, size: Dictionary) -> Dictionary:
	return {"wall": wall, "at": at, "width": size.width, "height": size.height}


## The rest of the floor, a loop around Server Room A: the network operations room
## and the cable vault to the west, Server Room B and the break room to the east,
## and Server Room C behind a stuck lock off the north corridor.
func _build_floor(c: Dictionary, machine: Dictionary, office: Color) -> void:
	var door := {"width": 1.4, "height": 2.2}
	var sign_c := Color(0.15, 0.15, 0.2)
	var desk_c := Color(0.42, 0.4, 0.37)
	var rack_c := Color(0.12, 0.12, 0.14)

	# Network operations room (NOC). Desks facing a wall of status screens.
	Greybox.room(geo, F.mid(F.NOC), F.box_size(F.NOC, F.ROOM_H), c, [_door_gap(F.NOC, "s", "NOC", door), _door_gap(F.NOC, "n", "VAULT-BACK", door)])
	add_door("NOC", F.door("NOC") + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), 90.0)
	Greybox.label(geo, F.door("NOC") + Vector3(0, 2.45, 0.12), "NETWORK OPERATIONS (NOC)", 36, sign_c)
	var noc := F.mid(F.NOC)
	var status_z := F.north(F.NOC) + 0.15
	Greybox.box(geo, Vector3(noc.x, 1.6, status_z), Vector3(11.2, 2.0, 0.1), Color(0.08, 0.09, 0.1), "StatusWall")
	for i in 5:
		Greybox.panel(geo, Vector3(noc.x - 4.4 + i * 2.2, 1.7, status_z + 0.07), Vector3(1.8, 1.0, 0.02), Color(0.15, 0.45, 0.6), 1.5)
	for row in F.NOC_ROWS:
		Greybox.box(geo, Vector3(noc.x, 0.38, row), Vector3(8, 0.76, 1.0), desk_c, "NocDesk")  # its terminals: DressLevel1._noc
	var shift_log := Document.place(geo, F.at("shift_log"), F.yaw("shift_log"), "NOC SHIFT LOG", [
		"22:40  Alarms: doors on this floor won't release. Server Room A rear exit, Server Room C, Lift 1.",
		"22:41  Facilities (Rourke) informed. Contractor called out.",
		"22:44  doors table: all three show locked = 1.",
		"22:55  Records Archive and Cold Lab faults: not ours, tickets open.",
		{"text": "Contractor: use the terminal in Server Room A.", "hand": true},
	], true, "paper")
	shift_log.clues = [
		{"case": "controller", "text": "The stuck doors on this floor: Server Room A's rear exit, Server Room C, Lift 1."},
		{"case": "controller", "text": "The doors table marks a stuck door as locked = 1."},
		{"case": "controller", "text": "The Records Archive and Cold Lab faults aren't this floor's."},
	]
	shift_log.pieces = [{"case": "controller", "piece": "doors", "text": "doors table", "kind": "table"},
		{"case": "controller", "piece": "locked", "text": "locked = 1", "kind": "value"}]
	shift_log.spot = "shift_log"
	shift_log.read_by.connect(func(_p): _book_found("easy_sql_5"))  # Keeping only some rows: it waits for Rourke (M1)
	# A charger of spare walkie-talkies on the front desk.
	# (drawn only: the dock itself is what you bump into)
	var charger := MeshInstance3D.new()
	charger.name = "ChargingDock"
	charger.mesh = Greybox.box_mesh(Vector3(0.9, 0.04, 0.26))
	charger.material_override = Greybox.mat(Color(0.12, 0.12, 0.13))
	charger.position = F.at("noc_walkies") - Vector3(0, 0.02, 0)
	geo.add_child(charger)
	spare_walkies = ItemDock.walkies(geo, F.at("noc_walkies"))
	spare_walkies.prompt = "Take a spare walkie-talkie"
	spare_walkies.stock(6)
	for x in [-8.0, 0.0, 8.0]:
		for z in [-2.0, 7.0]:
			add_light("noc", noc + Vector3(x, 3, z), 7.0, 1.0, office)
	var in_noc := Trigger.create(self, F.mid(F.NOC, 1.0), Vector3(F.NOC.size.x - 0.4, 2, F.NOC.size.y - 0.4))
	in_noc.entered.connect(func(_b): sync.event("_on_noc_entered"), CONNECT_ONE_SHOT)

	# Cable vault. Shelves of cable, patch panels, a spare coil.
	Greybox.room(geo, F.mid(F.CABLE_VAULT), F.box_size(F.CABLE_VAULT, F.ROOM_H), c, [_door_gap(F.CABLE_VAULT, "s", "VAULT-BACK", door), _door_gap(F.CABLE_VAULT, "n", "CABLE-VAULT", door)])
	add_door("CABLE-VAULT", F.door("CABLE-VAULT") + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), -90.0)
	Greybox.label(geo, F.door("CABLE-VAULT") + Vector3(0, 2.45, -0.12), "CABLE VAULT", 36, sign_c, 180)
	var vault := F.mid(F.CABLE_VAULT)
	for x in F.VAULT_SHELVES:
		Greybox.box(geo, Vector3(x, 1.0, F.north(F.CABLE_VAULT) + 0.6), Vector3(2.4, 2.0, 0.6), Color(0.35, 0.36, 0.38), "CableShelf")
	Greybox.box(geo, Vector3(F.CABLE_VAULT.position.x + 0.4, 1.0, vault.z + 0.5), Vector3(0.6, 2.0, 3.0), Color(0.35, 0.36, 0.38), "CableShelf")
	Greybox.box(geo, vault + Vector3(-3.5, 0.4, 1.0), Vector3(2.0, 0.8, 1.0), Color(0.3, 0.28, 0.25), "Spool")
	# Spare coils on the shelf, one each for whoever wants one.
	cable_coil = ItemDock.make(geo, F.at("cable_coils"), Vector3(2.3, 0.3, 0.5), "Take a coil of network cable", "cable")
	cable_coil.already = "You've already got a coil of cable."
	cable_coil.add_boxes(6, 0.38, Vector3(0.32, 0.28, 0.4), Color(0.15, 0.3, 0.75), -0.15)
	cable_coil.taken.connect(_on_cable_taken)
	for x in [-7.0, 7.0]:
		add_light("vault", vault + Vector3(x, 3, 0), 7.0, 0.7, office)
	# Its back door, into the ops room, is on a fire interlock rather than WARDEN:
	# a room full of cable stays sealed while any rack on the floor runs hot.
	vault_back = add_door("VAULT-BACK", F.door("VAULT-BACK") + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), 90.0)
	vault_back.locked = true
	var interlock := Document.place(geo, F.at("interlock_plate"), F.yaw("interlock_plate"), "Fire interlock", [
		"FIRE INTERLOCK",
		"This door stays sealed while any rack on this floor reads over %d°C." % Level1Data.INTERLOCK_C,
	], false, "laminated", Vector2(0.36, 0.24))
	interlock.clues = [
		{"case": "hot_rack",
			"text": "It stays sealed while any rack on this floor reads over %d°C." % Level1Data.INTERLOCK_C},
	]
	interlock.pieces = [{"case": "hot_rack", "piece": "limit", "text": str(Level1Data.INTERLOCK_C), "kind": "value"}, {"case": "hot_rack", "piece": "more", "text": "over", "kind": "keyword"}]  # "over" it
	interlock.read_by.connect(func(_p):
		_book_found("easy_sql_7")
		_side_case_read("hot_rack"))

	# Server Room B. Racks on another zone; nothing to fix here.
	Greybox.room(geo, F.mid(F.SERVER_ROOM_B), F.box_size(F.SERVER_ROOM_B, F.SERVER_ROOM_A_H), machine, [_door_gap(F.SERVER_ROOM_B, "s", "SRB", door), _door_gap(F.SERVER_ROOM_B, "n", "BREAK-SRB", door)])
	add_door("SRB", F.door("SRB") + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), 90.0)
	Greybox.label(geo, F.door("SRB") + Vector3(0, 2.45, 0.12), "SERVER ROOM B", 36, sign_c)
	# RB-1 .. RB-6, each with a fan tray at the bottom of its front: one runs hot
	# (racks.temp_c), and reseating its tray lets the cable vault's interlock go.
	var rb := 1
	for z in F.SRB_ROWS:
		for x in F.SRB_COLUMNS:
			var id := "RB-%d" % rb
			Greybox.box(geo, Vector3(x, 1.05, z), Vector3(4.0, 2.1, 0.9), rack_c, "RackB")
			for k in 4:
				var led := Color(1.0, 0.45, 0.1) if id == hot_rack and k < 2 else Color(0.2, 1.0, 0.3)
				Greybox.panel(geo, Vector3(x + randf_range(-1.7, 1.7), randf_range(0.6, 1.9), z + 0.46), Vector3(0.04, 0.04, 0.01), led, 3.0)
			Greybox.label(geo, Vector3(x, 1.85, z + 0.47), id, 56, Color(1, 1, 1))
			var tray := Interactable.create(geo, Vector3(x, 0.32, z + 0.47), Vector3(0.9, 0.22, 0.05), "Reseat the fan tray (%s)" % id, Color(0.22, 0.22, 0.24))
			tray.used.connect(_on_tray.bind(id))
			fan_trays[id] = tray
			rb += 1
	# Storage arrays along both side walls.
	for z in [-1.5, 3.5, 8.5]:
		for side in [-1, 1]:
			var wall_x: float = F.SERVER_ROOM_B.position.x if side == -1 else F.SERVER_ROOM_B.end.x
			Greybox.box(geo, Vector3(wall_x - side * 0.5, 1.0, z), Vector3(0.8, 2.0, 3.6), rack_c, "RackStorage")
	for x in [-7.0, 7.0]:
		for z in [-3.0, 6.0]:
			add_light("srb", F.mid(F.SERVER_ROOM_B) + Vector3(x, F.SERVER_ROOM_A_H, z), 8.0, 1.0)
	# Inside the door, the room's monitoring card: where the temperatures live and
	# what counts as too hot (the > the hot rack's query needs, found in the world).
	_rack_card(F.at("rack_card"), F.yaw("rack_card"), false)

	# Break room. Coffee, a fridge, a table.
	Greybox.room(geo, F.mid(F.BREAK_ROOM), F.box_size(F.BREAK_ROOM, F.ROOM_H), c, [_door_gap(F.BREAK_ROOM, "n", "BREAK", door), _door_gap(F.BREAK_ROOM, "s", "BREAK-SRB", door)])
	add_door("BREAK", F.door("BREAK") + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), -90.0)
	Greybox.label(geo, F.door("BREAK") + Vector3(0, 2.45, -0.12), "BREAK ROOM", 36, sign_c, 180)
	var brk := F.mid(F.BREAK_ROOM)
	var east := F.BREAK_ROOM.end.x
	Greybox.box(geo, F.at("break_table") + Vector3(0, 0.38, 0), Vector3(3.0, 0.76, 1.4), desk_c, "BreakTable")
	Greybox.box(geo, F.at("break_table_2") + Vector3(0, 0.38, 0), Vector3(3.0, 0.76, 1.4), desk_c, "BreakTable")
	Greybox.box(geo, Vector3(east - 0.6, 0.45, brk.z), Vector3(0.8, 0.9, 4.0), Color(0.55, 0.55, 0.5), "Counter")
	Greybox.box(geo, Vector3(east - 0.7, 0.95, brk.z + 2.45), Vector3(0.6, 1.9, 0.8), Color(0.85, 0.85, 0.82), "Fridge")  # beside the counter, not in it
	Greybox.box(geo, Vector3(east - 0.5, 1.15, brk.z - 1.0), Vector3(0.4, 0.5, 0.4), Color(0.15, 0.15, 0.15), "CoffeeMachine")
	Document.place(geo, F.at("coffee_fund"), F.yaw("coffee_fund"), "Coffee fund", [
		{"text": "Coffee fund is EMPTY. You know who you are.", "hand": true},
		{"text": "- night shift", "hand": true},
	], true, "note", Vector2(0.1, 0.1))
	var bulb := Document.place(geo, F.at("bulb_sticky"), F.yaw("bulb_sticky"), "Sticky note", [
		{"text": "Bulb's dead AGAIN. It's in the lights table. Nobody reads it.", "hand": true},
		{"text": "- night shift", "hand": true},
	], false, "sticky")
	bulb.pieces = [{"case": "dark_room", "piece": "table"}, {"case": "dark_room", "piece": "dead"}]
	bulb.read_by.connect(func(_p): _book_found("easy_sql_8"))
	# Its row in the lights table says the bulb is dead (Level1Data), so it's dark.
	for x in [-7.0, 7.0]:
		add_light("1-BREAK", brk + Vector3(x, 3, 0), 7.0, 1.0, office)
	# Optional: inside the door, the floor's lighting circuit reset and facilities'
	# card on how to use it. The reset only takes once the terminal has listed the
	# lights that are out: dead OR flickering, not the ones off on purpose.
	light_panel = Interactable.create(geo, F.at("light_reset"), Vector3(0.35, 0.45, 0.08), "Reset the lighting circuit", Color(0.55, 0.56, 0.5))
	light_panel.used.connect(_on_light_panel)
	_facilities_card(F.at("facilities_card"), F.yaw("facilities_card"), false)

	# Server Room C. Its lock is on the faulting controller (seeded zone).
	Greybox.room(geo, F.mid(F.SERVER_ROOM_C), F.box_size(F.SERVER_ROOM_C, F.SERVER_ROOM_A_H), machine, [_door_gap(F.SERVER_ROOM_C, "s", "SRC", door)])
	# Locked by its row in doors: it's one of the stuck doors.
	room_c_door = add_door("SRC", F.door("SRC") + Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), 90.0)
	Greybox.label(geo, F.door("SRC") + Vector3(0, 2.45, 0.12), "SERVER ROOM C", 36, sign_c)
	for x in [-3.0, 3.0]:
		Greybox.box(geo, F.mid(F.SERVER_ROOM_C) + Vector3(x, 1.05, -0.5), Vector3(0.9, 2.1, 6.0), rack_c, "RackC")
	Greybox.box(geo, F.at("syslog_desk") + Vector3(0, 0.38, 0), Vector3(2.0, 0.76, 0.8), desk_c, "PrinterDesk")
	# The floor's syslog printer: the night's events, in-world proof of Vale's override.
	Document.place(geo, F.at("syslog"), F.yaw("syslog"), "SYSLOG PRINTOUT", [
		"SERVER FLOOR  -  SYSLOG  -  15 OCT 1997",
		"23:02  LAB B   badge V-0042 (VALE, I.) door open",
		"23:12  ZONE %s  manual override by user VALE_I, from SECURE LAB B" % zone,
		"23:14  ZONE %s  lock relay stuck" % zone,
		"23:31  LAB B   door forced",
		"23:31  LAB B   camera feed lost",
	], true, "paper")
	add_light("src", F.mid(F.SERVER_ROOM_C, 3.6), 7.0, 0.8)


func net_setup() -> void:
	sync.replicate(rourke, rourke.sync_properties())


func start() -> void:
	cable_coil.stock(players.count())
	if world:
		# The ground floor's Rourke rode up with the crew: this one takes his place,
		# where he stands in the arrival car.
		var lobby: LevelBase = world.wings.get("level_0")
		var guide = lobby.get("rourke") if lobby else null
		if is_instance_valid(guide):
			rourke.global_transform = guide.global_transform
			guide.queue_free()
		else:
			# The building opened on this floor (Levels): nobody rode up, so the
			# arrival car opens with him in it.
			rourke.global_transform = arrival_lift.global_transform * Transform3D(Basis(), ROURKE_IN_LIFT)
			arrival_lift.open(true)
		rourke.visible = true
	hud.todo("Time to look like IT", "Follow Rourke to Server Room A")
	rourke.watch = null
	var led_in := _lead_in()
	await hud.line("l1_noc_1")  # passing the ops room's window
	if world:
		await hud.line("l0_sra")  # off the elevator, at the server room door
	await sync.gate("rourke_at_desk", func():
		if not led_in.finished:
			await led_in.done)
	_watch_nearest()
	await hud.line("l1_terminal")
	_on_asked()


## Rourke has asked: his maintenance session opens on the terminal.
func _on_asked() -> void:
	if asked:
		return
	asked = true
	# Keeping only some rows lands with his ask, always: read earlier, the shift
	# log's chapter waited for him (M1). AND comes with the stuck doors' zone (M2).
	if sync.is_host():
		_books["easy_sql_5"] = "played"
	await _book_huddle("easy_sql_5")
	terminal.locked = false
	spare.locked = false
	_mark_beat()
	if not controller_puzzle.solved:
		var game := get_node("/root/Game")
		hud.todo("Doors that won't open", TODO_ZONE)
		game.open_case("controller", "Which door controller keeps faulting?", ["door_controllers", "doors"], OBJ_CONTROLLER)
		# The case's query follows its step (S7): the doors table first.
		game.set_pieces("controller", STUCK_PIECES, STUCK_QUERY, CONTROLLER_STEPS)
		_set_zone_slot()
	if sync.is_host():
		await get_tree().create_timer(WAITING_AFTER, false).timeout
		if not controller_puzzle.solved:
			sync.event("_on_rourke_waiting")


## The first slot (S13): any stuck door's zone cell answers it.
func _set_zone_slot() -> void:
	slot = "zone"
	var rows := db.run_silent("SELECT id, name FROM doors WHERE id IN ('%s')" % "', '".join(Level1Data.STUCK_DOORS))
	get_node("/root/Game").set_blank("controller", SLOT_ZONE, NO_LINE, zone, {"column": "zone", "values": [zone], "rows": rows})


## A while in and still looking: Rourke tells them to take their time. The crew's
## commentary holds around his line, so the two never overlap.
func _on_rourke_waiting() -> void:
	if controller_puzzle.solved:
		return
	if is_instance_valid(commentary):
		commentary.hold(true)
	await hud.line("l1_waiting")
	if is_instance_valid(commentary):
		commentary.hold(false)


## Rourke leads the crew in: out of the car, along the corridor and through Server
## Room A's door, then to the terminal desk. Straight walks between waypoints, so
## he never depends on a navigation path across the wing's seam.
class LeadIn:
	signal done
	var finished := false


func _lead_in() -> LeadIn:
	var lead := LeadIn.new()
	var walk := func():
		for p in F.steps(F.WALK_IN):
			if p.z > to_local(rourke.global_position).z + 0.3:
				continue  # already past this one
			rourke.walk_to(to_global(p), true)
			await rourke.arrived
		lead.finished = true
		lead.done.emit()
	walk.call()
	return lead


## Host: Rourke turns to whoever is closest when he talks.
func _watch_nearest() -> void:
	if sync.is_host():
		rourke.watch = players.nearest(rourke.global_position)


func _self_test_lines() -> Array:
	return [
		"HALCYON DATA SYSTEMS  -  WARDEN v3.1  -  SERVER ROOM A",
		"Session: ROURKE_D (facilities)  -  maintenance window open until 06:00",
		"[b]WARDEN SELF-TEST[/b]  23:51:07",
		"  [color=#ff6655]FAIL[/color]  doors.server_room_a.exit    expected: unlocked     got: controller fault",
		"  [color=#ff6655]FAIL[/color]  lift.server_floor           expected: in service   got: controller fault",
		"  [color=#ff6655]FAIL[/color]  doors.cold_lab              expected: unlocked     got: controller fault",
		"3 failed, 4 passed.",
		"Stuck? Type [b].hint[/b]",
	]


## Runs on the host; the result plays out on every machine. A result that
## answers a step puts SYSOP's word up at most; the step itself waits for the
## crew to point at the answer in it (case_answered).
## A query ran at screen `at` (0 Server Room A's terminal, 1 the spare console).
func _on_query(_sql: String, result: Dictionary, _ui: TerminalUI, at := 0) -> void:
	if (at == 1) != (screen == spare):
		sync.event("_set_screen", [at])
	if not hot_listed and hot_rack_puzzle.matches(db, result):
		sync.event("_on_hot_rack_listed")
	elif not hot_rack_puzzle.solved and (hot_backwards.matches(db, result) or hot_backwards_eq.matches(db, result)):
		comment_mistake("backwards")
	if not dark_room_puzzle.solved and dark_room_puzzle.matches(db, result):
		sync.event("_on_dark_room_found")
	if not asked:
		return
	if slot == "zone" and not stuck_listed and stuck_doors_puzzle.matches(db, result):
		sync.event("_on_stuck_doors_listed")
	if slot == "controller" and not controller_listed and controller_puzzle.matches(db, result):
		sync.event("_on_controller_listed")
	if not count_puzzle.solved:
		if count_puzzle.matches(db, result):
			if not counted:
				sync.event("_on_counted")
		elif count_all.matches(db, result):
			sync.event("_on_count_wrong", ["all"])
		elif count_not_ok.matches(db, result):
			sync.event("_on_count_wrong", ["not_ok"])
		elif count_zone.matches(db, result):
			sync.event("_on_count_wrong", ["zone"])
		elif controller_puzzle.solved and count_listed.matches(db, result):
			sync.event("_on_count_wrong", ["listed"])


## Every machine: the crew's working at screen `at` now (0 Server Room A's, 1 the
## NOC's spare console).
func _set_screen(at: int) -> void:
	screen = spare if at == 1 else terminal


## The hot rack is on screen: pointing at its id finds it.
func _on_hot_rack_listed() -> void:
	hot_listed = true


## The terminal found the hot rack (its id pointed at): its tray's latch lets go.
func _on_hot_rack_found() -> void:
	if hot_rack_found:
		return
	hot_rack_found = true
	get_node("/root/Game").tick_step("hot_rack", "run")
	screen.print_line("> FAN TRAY LATCH RELEASED: RACK %s RUNNING HOT." % hot_rack)


## The stuck doors are on screen: SYSOP says what they share (S29).
func _on_stuck_doors_listed() -> void:
	if stuck_listed:
		return
	stuck_listed = true
	get_node("/root/Game").tick_step("controller", "run_doors")
	screen.print_line("")
	screen.print_line(TerminalUI.sysop("those are the doors that won't release. the three on the shift log share one zone: the faulting controller is in it."))


func _on_controller_listed() -> void:
	controller_listed = true


func _on_counted() -> void:
	counted = true


## The stuck doors' zone is in the slot: the controller is the next step, and
## the case's query becomes the controller's. AND's chapter lands now (M2).
func _on_stuck_doors_found() -> void:
	if stuck_doors_puzzle.solved:
		return
	stuck_doors_puzzle.solved = true
	var game := get_node("/root/Game")
	game.tick_step("controller", "run_doors")  # pointed at straight from a crewmate's screen
	game.tick_step("controller", "zone")
	game.set_pieces("controller", controller_pieces(zone), CONTROLLER_QUERY, CONTROLLER_STEPS)
	game.collect_piece("controller", "zone", "the doors query")
	slot = "controller"
	game.set_blank("controller", SLOT_CONTROLLER, NO_LINE, answer, {"column": "id", "values": [answer], "rows": [{"id": answer}]})
	if not controller_puzzle.solved:
		hud.todo("The one that keeps breaking", OBJ_CONTROLLER)
	# The crew sees it now: every stuck door in one zone. Then the controller's lines.
	if is_instance_valid(commentary):
		if sync.is_host():
			commentary.solved("stuck_doors")
		commentary_ids["controller"] = "controller"
		commentary.begin("controller")
	_mark_beat()
	_book_huddle("easy_sql_6")


## Optional: the list of lights that are out. The circuit reset takes now.
func _on_dark_room_found() -> void:
	dark_room_puzzle.solved = true
	screen.print_line("")
	screen.print_line(TerminalUI.sysop("that's every light that's out. the reset by the break room door takes now."))
	var game := get_node("/root/Game")
	game.open_case("dark_room", DARK_CASE, ["lights"])
	game.tick_step("dark_room", "run")
	game.add_clue("dark_room", "The lights out are the dead and flickering ones. Reset the circuit by the break room door.", "SYSOP")


## Host: someone pressed the break room's lighting reset.
func _on_light_panel(_p: Node) -> void:
	if lights_fixed:
		return
	sync.event("_on_light_reset" if dark_room_puzzle.solved else "_on_light_refused")


func _on_light_refused() -> void:
	hud.notice("> LIGHTING CIRCUIT: RESET LOCKED.\n> It unlocks once the terminal lists every light that's dead or flickering.", 4.0, ThemeUtil.RED)


## Host: a paper brings back chapter `id` of Easy SQL. Read before its puzzle is
## ready, it waits: reading that paper again once it is plays it.
func _book_found(id: String) -> void:
	if sync.is_host():
		if not _books.has(id):
			_books[id] = "found"
		_book_check(id)


## Host: play chapter `id` if its paper has been read and its puzzle is ready.
func _book_check(id: String) -> void:
	if sync.is_host() and _books.get(id, "") == "found" and _book_ready(id):
		_books[id] = "played"
		sync.event("_book_huddle", [id])


func _book_ready(id: String) -> bool:
	match id:
		"easy_sql_5":
			return asked  # it lands with Rourke's ask (M1)
		"easy_sql_7", "easy_sql_8":
			# After WHERE and AND's chapters, so their WHERE comes first.
			var h := Huddle.of(self)
			return asked and h != null and h.done.has("easy_sql_6")
		"easy_sql_count":
			return controller_puzzle.solved  # counting is the third step (M3)
	return true


## Every machine: a paper brings back its chapter of Easy SQL, into the crew's book
## (once per run), and one of the crew remembers what Maddison said about it. A
## chapter landing is a beat: a side case's paper read just now waits (M5).
func _book_huddle(id: String) -> void:
	if id == "easy_sql_count":
		get_node("/root/Game").collect_piece("controller", "count", "Easy SQL")  # the chapter fills its piece (S12)
	var h := Huddle.of(self)
	if h == null or h.done.has(id):
		return
	_mark_beat()
	await h.run(id, Huddle.REMEMBERED)
	if sync.is_host():
		for k in _books.keys():
			_book_check(k)  # a chapter that waited on this one


## A main step or a chapter landed just now (M5).
func _mark_beat() -> void:
	_beat_ms = Time.get_ticks_msec()


## Host: a side case's paper was read. Within a minute of the last beat its case
## waits for that minute to be up, so it doesn't crowd the main one (M5).
func _side_case_read(id: String) -> void:
	if not sync.is_host() or _side_waiting.has(id) or get_node("/root/Game").case_info(id).get("open", false):
		return
	_side_waiting[id] = true
	if not get_node("/root/Game").case_info("controller").get("solved", false):
		return  # it waits for the floor's case to be done (_open_waiting_side_cases)
	if _beat_ms >= 0:
		var wait := pace_s - (Time.get_ticks_msec() - _beat_ms) / 1000.0
		if wait > 0.0:
			await get_tree().create_timer(wait, false).timeout
	sync.event("_open_side_case", [id])


## Host: the floor's case is done: side cases whose papers were read open now
## (the one-page mock-up: they never open while the main case is on).
func _open_waiting_side_cases() -> void:
	if not sync.is_host():
		return
	for id in _side_waiting:
		if not get_node("/root/Game").case_info(id).get("open", false):
			sync.event("_open_side_case", [id])


## Every machine: a side case opens.
func _open_side_case(id: String) -> void:
	var game := get_node("/root/Game")
	match id:
		"hot_rack":
			game.open_case("hot_rack", HOT_CASE, ["racks"])
		"dark_room":
			game.open_case("dark_room", DARK_CASE, ["lights"])


## This player pointed at a cell that answers one of their cases: tell the host.
func _on_answer_found(id: String) -> void:
	if id in ["controller", "hot_rack"]:
		sync.report_answer(id)


## Host: a player put the answer in a slot. The controller case's slot is the
## step it's on.
func case_answered(id: String, _peer: int) -> void:
	if id == "hot_rack" and not hot_rack_found:
		sync.event("_on_hot_rack_found")
	if id != "controller" or not asked:
		return
	match slot:
		"zone":
			sync.event("_on_stuck_doors_found")
		"controller":
			sync.event("_on_controller_found")
		"count":
			sync.event("_on_count_found")


## This player pointed at a cell that answers no slot: if it's in a row the slot
## is about, a pencil line under the blank says why (S14-S16, S18-S21, S23-S24,
## S26-S28; this player's notebook only).
func _on_cell_missed(column: String, value: String, row: Dictionary) -> void:
	var game := get_node("/root/Game")
	var shown := {}
	for k in row:
		shown[str(k).to_lower()] = str(row[k])
	if not shown.has(column.to_lower()):
		shown[column.to_lower()] = value
	var col := column.to_lower()
	var ctl: Dictionary = game.case_info("controller")
	if asked and ctl.get("open", false) and not ctl.get("solved", false):
		var note := _controller_miss(col, value, shown)
		if note != "":
			game.blank_miss("controller", note)
	var hot: Dictionary = game.case_info("hot_rack")
	if hot.get("open", false) and not hot.get("solved", false) and not hot_rack_found:
		var rows := rows_like("racks", shown)
		if not rows.is_empty():
			var edge := rows.all(func(r): return int(r.temp_c) == Level1Data.INTERLOCK_C)
			if edge:
				game.blank_miss("hot_rack", HOT_EDGE)
			elif col == "temp_c" and rows.all(func(r): return r.id == hot_rack):
				game.blank_miss("hot_rack", HOT_TEMP)
			else:
				game.blank_miss("hot_rack", HOT_OTHER)


## The pencil note for a missed cell on the controller case's current slot, or "".
func _controller_miss(col: String, value: String, shown: Dictionary) -> String:
	match slot:
		"zone":
			var rows := rows_like("doors", shown)
			if rows.is_empty():
				return ""
			if rows.all(func(r): return r.id in Level1Data.STUCK_DOORS):
				return ZONE_ROW
			if col == "zone" and rows.all(func(r): return int(r.locked) == 1 and not r.id in Level1Data.STUCK_DOORS):
				return ZONE_OTHER_FLOOR
			return ZONE_OTHER
		"controller":
			var rows := rows_like("door_controllers", shown)
			if rows.is_empty():
				return ""
			if rows.all(func(r): return r.id == answer):
				return CTRL_ROW
			if rows.all(func(r): return r.zone == zone and r.status == "offline"):
				return CTRL_OFFLINE
			if rows.all(func(r): return r.zone != zone and r.status == "fault"):
				return CTRL_ELSEWHERE
			return CTRL_OTHER
		"count":
			if col == "id" and not rows_like("door_controllers", shown).is_empty():
				return COUNT_ONE
			if shown.size() == 1 and value.is_valid_int():
				return COUNT_WRONG
	return ""


## The rows of `table` that a result row showing `shown` (column -> value, lower-
## case names) could be: every shown column is the table's and holds that value.
## [] if a shown column isn't the table's.
func rows_like(table: String, shown: Dictionary) -> Array:
	var all := db.run_silent("SELECT * FROM %s" % table)
	if all.is_empty():
		return []
	var cols := {}
	for k in all[0]:
		cols[str(k).to_lower()] = k
	for k in shown:
		if not cols.has(k):
			return []
	return all.filter(func(r):
		for k in shown:
			var v = r[cols[k]]
			if ("NULL" if v == null else str(v)).to_lower() != str(shown[k]).to_lower():
				return false
		return true)


## Every machine: the break room lights up and the north corridor stops flickering.
func _on_light_reset() -> void:
	lights_fixed = true
	light_panel.enabled = false
	db.run_silent("UPDATE lights SET is_on = 1, status = 'ok' WHERE floor = 1 AND (status = 'dead' OR status = 'flickering')")
	db.sync_world()
	for l in lights.get("corridor", []):
		for f in l.get_children():
			if f is FlickerLight:
				l.light_energy = f.base_energy
				f.queue_free()
	hud.notice("> LIGHTING CIRCUIT RESET: BREAK ROOM AND NORTH CORRIDOR BACK ON.", 4.0, ThemeUtil.GREEN)
	get_node("/root/Game").solve_case("dark_room", "the break room's bulb was dead and the north corridor flickering. One circuit reset fixed both.")


## The controller's id is in the slot: next, the sign-off's count, and the
## case's query becomes the count's (S11). "How many?" lands now if the sign-off
## or WARDEN's printout has been read (M3).
func _on_controller_found() -> void:
	if controller_puzzle.solved:
		return
	controller_puzzle.solved = true
	var game := get_node("/root/Game")
	game.tick_step("controller", "run")
	screen.print_line("")
	screen.print_line(TerminalUI.sysop("that's the one. %s, zone %s, 'fault'. reset it by hand at its rack." % [answer, zone]))
	game.add_clue("controller", "%s is the one: zone %s, 'fault'. Reset it by hand at its rack." % [answer, zone], "SYSOP")
	game.set_pieces("controller", count_pieces(), COUNT_QUERY, CONTROLLER_STEPS)
	slot = "count"
	game.set_blank("controller", SLOT_COUNT, NO_LINE, str(faulted), {"column": "", "values": [str(faulted)], "only": true})
	_mark_beat()
	_book_check("easy_sql_count")
	screen.print_line(TerminalUI.sysop("the reset wants its sign-off first: how many controllers are faulted, whichever door they run. count them here, not by walking the racks."))
	hud.todo("Paperwork. Even tonight.", COUNT_TODO)


## The count step's pieces (S12): COUNT(*) is new; the table and the status carry over.
func count_pieces() -> Array:
	var out: Array = [COUNT_PIECE]
	for p in controller_pieces(zone):
		if p.id != "zone":
			out.append(p)
	return out


## The sign-off's count is in the slot. Its blank on the job ticket is filled in
## with the number, and the rack reset circuits are powered.
func _on_count_found() -> void:
	if count_puzzle.solved:
		return
	count_puzzle.solved = true
	slot = ""
	_mark_beat()
	screen.print_line("")
	screen.print_line(TerminalUI.sysop("%d faulted, whichever door they run. that's the number for the sign-off. the rack reset circuits are powered now." % faulted))
	var game := get_node("/root/Game")
	game.ticket_fill(COUNT_TODO, "units faulted: %d" % faulted)
	# Counted before the chapter came: the query that counted is where it was found.
	game.collect_piece("controller", "count", str(game.case_info("controller").get("blank", {}).get("query", "")))
	game.tick_step("controller", "count")
	if controller_puzzle.solved:
		hud.todo("Turn it off and on again", "Reset the faulted controller at its rack")


func _on_count_wrong(why: String) -> void:
	if why == "all":
		screen.print_line(TerminalUI.sysop("that counts every controller on the floor, healthy ones too. the sign-off wants only the faulted ones."))
	elif why == "listed":
		screen.print_line(TerminalUI.sysop("that's them. the form wants how many: let COUNT(*) do the counting."))
	elif why == "zone":
		screen.print_line(TerminalUI.sysop("that's only the stuck doors' zone. the sign-off wants every faulted unit, whichever door it runs."))
	else:
		screen.print_line(TerminalUI.sysop("that counts the offline ones too. they're switched off on purpose, not faulted."))


## Runs on the host when anyone presses a rack panel. It decides, then
## everyone sees the outcome, so the lockout timer is the same for all.
func _on_panel(_p: Node, id: String) -> void:
	if not asked:
		sync.event("_on_panel_result", [id, "not_yet", 0.0])
		return
	# The reset circuits stay dead until the terminal has found the controller and
	# counted the faults for the sign-off, so pressing every rack can't stand in for
	# the queries.
	if not controller_puzzle.solved or not count_puzzle.solved:
		sync.event("_on_panel_result", [id, "unpowered", 0.0])
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < panels_locked_until:
		sync.event("_on_panel_result", [id, "locked", panels_locked_until - now])
		return
	if id != answer:
		var row: Dictionary = db.run_silent("SELECT status FROM door_controllers WHERE id = '%s'" % id)[0]
		sync.event("_on_panel_result", [id, "healthy" if row["status"] == "ok" else "wrong", 10.0])
		return
	sync.event("_on_panel_result", [id, "reset", 0.0])


func _on_panel_result(id: String, outcome: String, seconds: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	match outcome:
		"not_yet":
			hud.notice("RESET REFUSED: no maintenance session open.", 2.5, ThemeUtil.RED)
			return
		"unpowered":
			hud.notice("> %s: NO POWER TO THE RESET CIRCUIT.\n> It powers up once the terminal finds the faulted controller and logs the count for the sign-off." % id, 4.0, ThemeUtil.RED)
			return
		"locked":
			panels_locked_until = now + seconds
			hud.notice("PANELS LOCKED: tamper lockout, %d s" % int(seconds), 2.0, ThemeUtil.RED)
			return
		"healthy":
			var zone: String = db.run_silent("SELECT zone FROM door_controllers WHERE id = '%s'" % id)[0]["zone"]
			hud.notice("> CONTROLLER %s: ZONE %s, OK. NOTHING TO RESET." % [id, zone], 4.0)
			terminal.print_line(TerminalUI.sysop("%s is healthy. you want the controller with status 'fault' in the stuck doors' zone." % id))
			hud.line("l1_wrong_panel", false)
			comment_mistake("reset")
			return
		"wrong":
			var row: Dictionary = db.run_silent("SELECT status, zone, note FROM door_controllers WHERE id = '%s'" % id)[0]
			panels_locked_until = now + seconds
			# The rack's own readout shows why, right where the player made the mistake.
			hud.notice("> %s: ZONE %s, '%s': %s\n> RESET REFUSED. PANELS LOCKED: %d s" % [id, row["zone"], row["status"], row["note"], int(seconds)], 6.0, ThemeUtil.RED)
			terminal.print_line(TerminalUI.sysop("not that one. %s is zone %s, '%s': %s" % [id, row["zone"], row["status"], row["note"]]))
			hud.line("l1_wrong_panel", false)
			comment_mistake("reset")
			return
	_on_reset(id)


## The right rack: the floor's stuck doors and the elevator come back, and the
## controller's log shows who caused the fault.
func _on_reset(id: String) -> void:
	controller_puzzle.solved = true
	for p in rack_panels.values():
		p.enabled = false
	# The reset wants a badge: Rourke lends his own.
	if sync.is_host():
		var at := to_local(rack_panels[id].global_position)
		rourke.watch = null
		var aisle := Vector3(F.BANK_AISLE_X, 0, at.z)
		for p in F.steps([to_local(rourke.global_position), F.ROURKE_AISLE, aisle]).slice(1):
			rourke.walk_to(to_global(p), true)
			await rourke.arrived
		rourke.walk_to(to_global(Vector3(F.BANK_AISLE_X + signf(at.x - F.BANK_AISLE_X) * 1.2, 0, at.z)), true)
	await sync.gate("rourke_badges_in", func():
		if rourke.state == Rourke.State.WALK:
			await rourke.arrived)
	await hud.line("l1_badge_help")
	db.run_silent("UPDATE door_controllers SET status = 'ok', last_reset = '1997-10-15 23:58' WHERE id = '%s'" % id)
	db.run_silent("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id IN ('%s')" % "', '".join(Level1Data.STUCK_DOORS))
	db.sync_world()
	for door_id in Level1Data.STUCK_DOORS:
		_light_plate(door_id, false)
	if is_instance_valid(lift_sign):
		lift_sign.queue_free()  # Lift 1's back in service: facilities' sign comes down
	comment("right_rack")
	_mark_beat()
	hud.notice("> CONTROLLER %s: RESET OK\n> ZONE %s DOORS: OK\n> LIFT 1: IN SERVICE" % [id, zone], 4.0, ThemeUtil.GREEN)
	get_node("/root/Game").solve_case("controller", "%s, reset at its rack. Its log says VALE_I kept resetting it from Secure Lab B." % id)
	_open_waiting_side_cases()
	terminal.print_line("")
	for line in _controller_log(id):
		terminal.print_line(line)
	hud.todo("")
	_watch_nearest()
	await hud.lines(["l1_fixed_1", "l1_fixed_2"])
	hud.todo("Job done. Next floor.", "Follow Rourke to the elevator")
	# Vale's login comes up on the walk out, through the rear exit the reset just
	# opened (M6), not at the rack.
	var rear := Trigger.create(self, Vector3(0, 1, F.north(F.SERVER_ROOM_A) - 0.4), Vector3(3.0, 2, 2.0))
	rear.entered.connect(func(_b): sync.event("_on_pivot"), CONNECT_ONE_SHOT)
	rourke.watch = null
	await sync.gate("rourke_at_lift", func():
		for p in F.steps([Vector3(0, 0, to_local(rourke.global_position).z)] + F.WALK_OUT):
			rourke.walk_to(to_global(p), true)
			await rourke.arrived)
	_watch_nearest()
	# The elevator opens once the whole crew is with him in the lift hall.
	var t := Trigger.create(self, F.mid(F.LIFT_HALL, 1.0), Vector3(F.LIFT_HALL.size.x - 0.4, 2, F.LIFT_HALL.size.y - 0.4))
	t.require_all = true
	t.waiting.connect(func(n, total): sync.team_notice("Rourke is waiting at the elevator for everyone (%d/%d)" % [n, total]))
	t.entered.connect(func(_b): sync.event("_on_crew_at_lift"), CONNECT_ONE_SHOT)


func _controller_log(id: String) -> Array:
	return [
		"> %s FAULT LOG" % id,
		"  10/13 22:51  RESET            user VALE_I   from SECURE LAB B",
		"  10/14 23:40  RESET            user VALE_I   from SECURE LAB B",
		"  10/15 23:12  RESET            user VALE_I   from SECURE LAB B",
		"  10/15 23:14  LOCK RELAY STUCK",
		"  10/15 23:58  RESET            at rack, badge R-0117 (ROURKE, D.)",
	]


## Every machine: through Server Room A's rear exit, Rourke works out whose login
## kept resetting the controller (M6).
func _on_pivot() -> void:
	if _pivot_done:
		return
	_pivot_done = true
	await hud.lines(["l1_pivot_1", "l1_pivot_2", "l1_pivot_3"])


## Everyone is with Rourke: the elevator opens and he steps in first.
func _on_crew_at_lift() -> void:
	if not _pivot_done:
		await _on_pivot()  # the crew went round another way: he says it here
	elevator.hud = hud
	elevator.open()
	elevator.closed.connect(_on_elevator_closed, CONNECT_ONE_SHOT)
	elevator.button.enabled = true
	prepare_next()
	rourke.watch = null
	await sync.gate("rourke_in_lift", func():
		await get_tree().create_timer(0.6, false).timeout
		rourke.walk_to(elevator.to_global(Vector3(0, 0, 0.6)), true)
		await rourke.arrived
		rourke.walk_to(elevator.to_global(ROURKE_IN_LIFT), true)
		await rourke.arrived)
	_watch_nearest()
	if not elevator.is_closing and not elevator.riding:
		hud.todo("Up to the labs", "Get everyone into the elevator, then press 22")
		hud.line("l1_lift_button")


## Runs on the host when anyone reseats a fan tray in Server Room B. Only the hot
## rack's tray matters; pulling a healthy one trips its alarm and locks the trays.
func _on_tray(_p: Node, id: String) -> void:
	if not vault_back.locked:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not hot_rack_found:
		sync.event("_on_tray_result", [id, "latched", 0.0])
	elif now < trays_locked_until:
		sync.event("_on_tray_result", [id, "locked", trays_locked_until - now])
	elif id == hot_rack:
		sync.event("_on_tray_result", [id, "fixed", 0.0])
	else:
		sync.event("_on_tray_result", [id, "fine", 15.0])


func _on_tray_result(id: String, outcome: String, seconds: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	match outcome:
		"latched":
			hud.notice("> %s: TRAY LATCH LOCKED.\n> It releases once the terminal finds the rack over the limit." % id, 4.0, ThemeUtil.RED)
		"locked":
			trays_locked_until = now + seconds
			hud.notice("TRAYS LOCKED: %d s" % int(seconds), 2.0, ThemeUtil.RED)
		"fine":
			trays_locked_until = now + seconds
			var t: int = db.run_silent("SELECT temp_c FROM racks WHERE id = '%s'" % id)[0]["temp_c"]
			hud.notice("> %s: fans already fine. %d°C\n> TRAYS LOCKED: %d s" % [id, t, int(seconds)], 5.0, ThemeUtil.RED)
		"fixed":
			hot_rack_puzzle.solved = true
			get_node("/root/Game").solve_case("hot_rack", "%s ran over the limit. Reseating its fan tray let the interlock go." % id)
			db.run_silent("UPDATE racks SET temp_c = 33, note = 'fan tray reseated' WHERE id = '%s'" % id)
			hud.notice("> %s: FANS 100%%. TEMP FALLING" % id, 3.0, ThemeUtil.GREEN)
			await get_tree().create_timer(2.5, false).timeout
			vault_back.locked = false
			hud.notice("> FIRE INTERLOCK RELEASED: CABLE VAULT", 3.0, ThemeUtil.GREEN)


## Someone took a coil of cable (every machine): Level 2 knows who carries one.
func _on_cable_taken(id: int) -> void:
	cable_holders[id] = true
	if id == players.id_of(player):
		hud.notice("You sling the coil of network cable over your shoulder.", 3.0)


## The doors are shut: this is the checkpoint. The next floor loads during the ride,
## and the crew (Rourke too) steps out of its arrival car.
func _on_elevator_closed() -> void:
	get_node("/root/Net").earn("achievement:floor_14", hud)  # floor 14 is done: everyone aboard earns it
	hud.todo("")
	_return_mercer_tape()  # still in the deck: it goes on with whoever put it in
	F.leave_gear(player.inventory)  # what this floor handed out stays on it
	if world:
		db.checkpoint()
	prepare_next()
	var next: Node = world.wings.get("level_2") if world else null
	if next and next.get("arrival_lift") is Elevator:
		elevator.link_to(next.arrival_lift)
	await elevator.ride()
	if elevator.destination:
		var into := elevator.destination.global_transform * elevator.global_transform.affine_inverse()
		rourke.global_transform = into * rourke.global_transform
	Game.completed_level = "level_1"
	Game.next_level = "level_2"
	if not world:
		player.input_locked = true
		await hud.fade(true, 1.2)
	finish_level("field_notes")


func on_player_died() -> void:
	player.respawn(global_transform * Transform3D(Basis(), F.at("respawn")))


## This player pointed at a line (their own notebook, their own machine): the lift
## certificate's impossible date earns Leap of Faith, for them alone.
func _on_line_noted(text: String, _kind: String) -> void:
	if text.contains(LEAP_DATE):
		get_node("/root/Net").earn("secret:leap_of_faith", hud)
