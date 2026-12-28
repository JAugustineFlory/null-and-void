extends LevelBase
## Level 4: Power Plant, floor 10 ("Don't Forget the WHERE"). Act 2 opens.
## The crew comes down STAIR 1 from 18 and finds the stairs closed below 10 for the
## night. Floor 10 is the tower's mid-height mechanical floor: a switchgear hall with
## the breaker panel, the door and lift control room (dark since Tuesday's power
## event), and the Custodian's charging bay behind a sealed door.
##
## Puzzles (curriculum option B: UPDATE ... WHERE and INSERT are the last new SQL):
##   1. reset    Facilities' work order: reset the tripped PLANT CONTROL breaker with
##               an UPDATE ... WHERE (practised safely). Forget the WHERE and every
##               breaker flips: alarms, and the crew puts the others back.
##      check    the work order's sign-off: read the breaker back with a SELECT
##               (verify after write, practised safely).
##   2. login    the clipboard by the controller: contractors log in before touching
##               anything. The crew INSERTs its own job (practised safely). Until it
##               has, no terminal on 10 takes a write to the doors table.
##   labs     the way on, lab by lab (Level4Labs; layout C1 v2): Design's job ticket
##            (UPDATE job_tickets, tonight's job to CUT), the cut shop's guard
##            interlock (look first, then close only the open guard), assembly's
##            work platform moved and raised to the test cell's high door (the
##            gantry's move in small), and the test cell's release to STAGING, which
##            opens the charging bay. Each lab's door opens at its stage and stays
##            open; a write that changes more than one row there is put back.
##   3. main_doors  Facilities' notice on the corkboard says the containment wing was
##               decommissioned and main_doors is now the east fire exit. Its row says
##               zone CONTAINMENT, and a sticky beside the notice says never open it,
##               for a crew that looks first: the typed notice outranks a scribble, and
##               it's wrong (the wing was quietly put back into use). Opening it is
##               the accident: the entities get out, the Custodian leaves its bay,
##               WARDEN announces Containment protocol Epsilon, and STAIR 1 releases.
##      gantry   the control room's second way in: the gantry arm on the demonstration
##               room's ceiling rail, moved by UPDATE to the bay under the high access panel. Then a
##               teammate's shoulders from its platform (fast), or raise it and climb
##               its mast (solo), or move and raise in one row change (advanced).
##   4. lockout  optional, under pressure: lock out the charging bay's breaker
##               (INSERT) and read it back at the bay's own panel within 45 seconds
##               (the two-terminal teaser). The Custodian goes dark for good.
##   5. entrance  the ground floor, down STAIR 1: the front desk's terminal, and the
##               main entrance's row in `gates`. The UPDATE says 1 row changed and the
##               latch clicks, then Epsilon puts it back and makes the database
##               read-only (the approved lines). The crew's own SELECT shows the lie:
##               verify after write, under pressure. Every write after that is refused.
## Why a careful crew still opens main_doors is Voice's option A, "Decommissioned"
## (script/drafts/level-4-warden-and-accident.md), the architect's working default
## while Augustine chooses between A, B and C.
## Write stations are StatePuzzles: checked by the table's state after the write,
## as a result set, never by the query's text. Each read-back is answered by
## pointing at its cell (v0.10: plan/approvals/puzzle-flow-floor-10.md).
## All four terminals are under the security policy; each reads its own cap from
## terminal_policy, which a crew that finds it can lift (a secret).
## Every line players read is a draft in plan/approvals/l4-text.md until Augustine
## approves it word for word.
##
## Layout (level space, north is -z): layout C1 v2 (plan/floor-10/c1-v2.md), its rooms,
## doorways and named places in PlantFloor, built by GridShell:
##   lift lobby       x -8..8,   z 6..18    stairs in (west wall), stairs down (east wall),
##                                          the bosses' door into the demonstration room
##   switchgear hall  x -10..4,  z -18..2   breaker panel on the west wall, the plant
##                                          maintenance terminal, a 6 m ceiling; the
##                                          restrooms, kitchen, lockers and office off it
##   the labs         Design, the cut shop, assembly and the test cell, round the
##                    west and north, each a door on from the last, with side rooms
##   charging bay     x 16..32,  z -22..-2  the Custodian's, behind a sealed roll-up door;
##                                          its own panel terminal, and the night guard
##   demonstration    x 14..30,  z -2..20   the gantry's rail along the control booth's
##   room                                   south wall, the access panel high in it
##   control booth    x 20..28,  z 0..8     door and lift control: the controller, its
##                                          clipboard (the old control room, moved whole)
## The Custodian's passages run between the rooms; until they're built their cavities
## are solid.
##
## The ground floor is rebuilt here, in this wing, where Level 0's lobby stands in the
## World (Level 0's own wing is long unloaded by now): its lift hall, the corridor and
## the lobby, as the crew saw them coming in. Run on its own, it sits under floor 10.
##
## Co-op: the host decides (puzzle checks, what a write sets off) and every machine
## plays it out through sync.event.

## Fired once the crew is on the stairs down: the floor is done.
signal completed

## Player-facing lines, drafted for Augustine's approval: plan/approvals/l4-text.md.
const TEXT := {
	"todo_arrive": "The stairs are shut below 10. Find another way down",
	"todo_power": "Get the power back on in door and lift control",
	"todo_login": "Log the crew in before touching the controller",
	"todo_put_back": "Put the other breakers back the way they were",
	"todo_check": "Read the breaker back for the work order's sign-off",
	"case_power": "Why is door and lift control dark?",
	"case_login": "How do contractors get onto the controller?",
	"power_done": "Facilities' work order: the PLANT CONTROL breaker, %s, was tripped. Reset, and read back as on.",
	"login_done": "Logged in on the controller as %s, %s, at %s.",
	"alarm": "Every breaker on the panel slams over at once. An alarm starts somewhere in the walls.",
	"alarm_few": "Breakers clunk over. An alarm starts somewhere in the walls.",
	"alarm_one": "A breaker clunks over. An alarm starts somewhere in the walls.",
	"alarm_over": "The alarm stops.",
	"bay_stirs": "Behind the charging bay's door, something powers up.",
	"bay_quiet": "Behind the bay door, the hum winds down.",
	"power_back": "In the control room, the lights come on. Its door clunks open.",
	"todo_down": "Take STAIR 1 down, everyone together",
	"todo_up": "Exit through Stair 1",
	"case_main_doors": "What did main_doors open?",
	"main_doors_done": "main_doors was never a fire exit. The notice was wrong, and the row said so: zone CONTAINMENT. Look at a row before you write to it.",
	"accident": "Far below, something heavy unlocks. Then every light on the floor goes red.",
	"bay_opens": "The charging bay's door rolls up on its own.",
	"stairs_release": "Out by the lifts, the stair door's lock clacks open.",
	"case_seal": "Can the Custodian be shut in its bay?",
	"seal_done": "The CHARGING BAY breaker, %s, is locked out and read back. The Custodian is dark for good.",
	"lockout_logged": "Lockout logged. Read it back at the bay's panel within %d seconds.",
	"lockout_lapsed": "The lockout lapsed: nobody read it back at the bay's panel in time.",
	"sealed": "The Custodian's light goes out. It doesn't move again.",
	"power_cut": "The Custodian's light dies. It sags where it stands.",
	"power_returns": "The bay breaker snaps back on. Its light comes back.",
	"refused_login": "DOOR AND LIFT CONTROL: NO CONTRACTOR LOGGED IN. LOG IN FIRST (contractor_log).",
	"refused_readback": "DOOR AND LIFT CONTROL: LOG-IN NOT READ BACK. READ IT BACK FIRST (contractor_log).",
	"todo_login_read": "Read the log back, or the log-in doesn't count",
	"stairs_wait": "Waiting for everyone on the stairs (%d/%d)",
	"gantry_moves": "Overhead, the gantry hums along its rail.",
	"gantry_docks": "The gantry docks under the access panel. Its latch lets go and the panel slides up.",
	"gantry_undocks": "The access panel drops shut behind the gantry.",
	"gantry_interlock": "GANTRY 10: INTERLOCK. LOWER THE ARM (raised = 0) BEFORE IT TRAVELS.",
	"gantry_no_bay": "GANTRY 10: NO SUCH POSITION. bay IS 1 TO 4. raised IS 0 (DOWN) OR 1 (UP).",
	"gantry_bolted": "GANTRY 10: GA-1 IS BOLTED TO THE RAIL. IT CAN'T BE REMOVED.",
	"manual_release": "Pull the manual release",
	"deck_take": "Take a portable deck",
	"deck_have": "You already have a deck.",
	"deck_cart": "FACILITIES  -  LOANER DECKS",
	"released": "The door's manual release gives. It shoves open.",
	"todo_front": "Leave the way you came in, through the front doors",
	"todo_check_front": "Check the main entrance's row at the front desk terminal",
	"case_entrance": "Why didn't the front doors open?",
	"entrance_done": "The terminal said 1 row changed and the latch clicked. Then the row said locked again: Epsilon put it back. Check it took.",
	"latch": "At the front doors, the latch clicks.",
	"latch_again": "It clicks again. The doors don't move.",
	"custodian_follows": "Up the stairwell, something heavy is coming down.",
	"write_refused": "WRITE REFUSED. THE DATABASE IS READ-ONLY UNDER PROTOCOL EPSILON.",
	"write_refused_again": "STILL READ-ONLY.",
	"gates_fixed": "FRONT DESK: main_entrance IS A FIXED GATE. IT CAN'T BE REMOVED.",
	# SYSOP tips (text only, never lies; each fires once per run).
	"tip_first": "the breakers are rows. the work order names a circuit. find its row first, then change only that one.",
	"tip_no_where": "that changed more than one row: with no WHERE, or a WHERE that matches several, UPDATE changes them all. put them back one WHERE at a time: breakers whose tags say to leave them off go back to 'off', the rest to 'on'.",
	"tip_example": "that's CB-03, last month's job for the riser fans. it was already on, so nothing you'd see changed. tonight's breaker is the circuit the work order names.",
	"tip_zero": "0 rows changed: your WHERE matched nothing. look at the ids first: SELECT id, circuit FROM breakers;",
	"tip_verify": "the terminal said it changed. did it? read it back.",
	"tip_order": "that row went in, but its values are in the wrong columns. they line up with the columns you named: company, job, time_in.",
	"tip_count": "the log has four columns and log_no fills itself in. name the three you're filling: (company, job, time_in).",
	"tip_quotes": "a word without 'quotes' reads as a column name. text goes in single quotes, like the clipboard says.",
	"tip_example_log": "that's the clerk's example: another contractor's job, so it's in the log twice now. your row is Byte-Right's: your own work order's number, and the time on the clock over the door.",
	"tip_dock": "that's not the front doors, and its note says why it can't let you out: SELECT name, note FROM gates; the front doors are on the card's last line.",
	# v0.10 (plan/approvals/puzzle-flow-floor-10.md, U46, U47, U70, U71).
	"tip_circuit": "that lockout went in under the circuit's name. lockouts go by the breaker's id: the CB- number on its box.",
	"tip_lockout_count": "the lockout log has four columns, and read_back is filled in at the bay. name the three you're filling: (breaker, company, job).",
	"tip_lifted": "that was security's setting, not a breaker. that terminal shows more than 20 rows now.",
	"tip_lifted_all": "%d rows changed: every terminal on the list, not just one. that's what no WHERE does. they all show more than 20 rows now.",
}

## Each case's steps, the query for each step (its pieces in {braces}), and the
## slot a read-back's cell is pointed into, with the pencil notes for a cell that
## isn't it (Augustine, 2026-11-21: plan/approvals/puzzle-flow-floor-10.md, U1-U68).
const NO_LINE := ["\u0001"]
const POWER_STEPS := [
	{"id": "reset", "text": "Reset the breaker the work order names"},
	{"id": "check", "text": "Read it back for the sign-off"},
]
const RESET_QUERY := "UPDATE {table} SET state = '{state}' WHERE id = '{breaker}';"
const CHECK_QUERY := "SELECT state FROM {table} WHERE id = '{breaker}';"
const BREAKERS_PIECE := {"id": "table", "label": "The breaker panel's table", "value": "breakers", "task": "Find the table the breakers are kept in", "where": "The plant terminal's screen", "seen_in": "breakers", "blank": "enter_table_name"}
const STATE_PIECE := {"id": "state", "label": "A reset breaker's state", "value": "on", "task": "Find the state a reset breaker should read", "where": "Facilities' work order", "blank": "enter_state"}
const CHECK_SLOT := "Read back as:"
const CHECK_OTHER := "That's another breaker. The sign-off wants tonight's: the one you reset."
const CHECK_ROW := "That's the right row. The sign-off wants its state."
const CHECK_WHOSE := "Whose state is that? Read back only tonight's breaker, or show its id beside it."
const CHECK_MISS := "Not that one: the sign-off wants tonight's breaker's state, read back."
const SPOT_WORK_ORDER := "facilities' work order is on this desk. it says which breaker to reset, and shows how."
const LOGIN_STEPS := [
	{"id": "login", "text": "Log the crew in on the controller"},
	{"id": "login_read", "text": "Read our row back, or it doesn't count"},
]
const LOGIN_QUERY := "INSERT INTO {table} (company, job, time_in) VALUES ('{company}', '{job}', '{time}');"
const LOGIN_READ_QUERY := "SELECT company, job, time_in FROM {table};"
const LOG_PIECE := {"id": "table", "label": "The contractor log", "value": "contractor_log", "task": "Find the table contractors log in to", "where": "The clipboard by the controller", "seen_in": "contractor_log", "blank": "enter_table_name"}
const LOGIN_SLOT := "Our log-in, read back:"
const LOGIN_OTHER := "That's another contractor's row. Ours is Byte-Right's, with our own work order's number."
const LOGIN_ROW := "That's our row. The blank wants its job number."
const LOGIN_MISS := "Not that one: the blank wants our job number, from our own row in the log."
const SPOT_CLIPBOARD := "the clipboard by the controller says how contractors log in."
const SEAL_STEPS := [
	{"id": "lockout", "text": "Lock out the charging bay's breaker"},
	{"id": "readback", "text": "Read it back at the bay's panel in time"},
]
const LOCKOUT_QUERY := "INSERT INTO {table} (breaker, company, job) VALUES ('{breaker}', '{company}', '{job}');"
const READBACK_QUERY := "SELECT * FROM {table} WHERE breaker = '{breaker}';"
const LOCKOUTS_PIECE := {"id": "table", "label": "The lockout log", "value": "lockouts", "task": "Find the table lockouts are logged in", "where": "The lockout card by the breaker panel", "seen_in": "lockouts", "blank": "enter_table_name"}
const READBACK_SLOT := "Our lockout, read back at the bay:"
const READBACK_COASTLINE := "That's Coastline's lockout, on the lift motors. Ours is the charging bay's."
const READBACK_ELSEWHERE := "Not at this terminal: the lockout card says to read it back at the panel it covers, the bay's."
const READBACK_LATE := "Too late: the lockout lapsed. Log it again, then read it back at the bay in time."
const READBACK_MISS := "Not that one: the blank wants the breaker on our lockout."
const SPOT_LOCKOUT_CARD := "the lockout card by the breaker panel says how to lock a breaker out."
const ENTRANCE_STEPS := [
	{"id": "entrance", "text": "Unlock the front doors from the desk"},
	{"id": "verify", "text": "Check it took"},
]
const ENTRANCE_QUERY := "UPDATE {table} SET unlocked = 1 WHERE name = '{gate}';"
const VERIFY_QUERY := "SELECT unlocked FROM {table} WHERE name = '{gate}';"
const GATES_PIECE := {"id": "table", "label": "The night lockup's table", "value": "gates", "task": "Find the table that holds the building's gates", "where": "The night lockup card on the front desk", "seen_in": "gates", "blank": "enter_table_name"}
const GATE_PIECE := {"id": "gate", "label": "The front doors' gate", "value": "main_entrance", "task": "Find what the lockup calls the front doors", "where": "The night lockup card on the front desk", "blank": "enter_gate_name"}
const VERIFY_SLOT := "The front doors, read back (1 = open):"
const VERIFY_OTHER := "That's another gate. The blank wants the front doors'."
const VERIFY_ROW := "That's the front doors' row. The blank wants the number under unlocked."
const VERIFY_MISS := "Not that one: the blank wants the front doors' number under unlocked, read back."
## The workers' notes on the plant terminal's and the front desk's monitors
## (v0.10-policy.md, W4 and W5).
const W4 := ["Policy card left these off. Still work:", "  .tables    what's on here", "  .schema    what's in it", "     - maint."]
const W5 := ["42501?? That's the new policy.", "No more SELECT * on its own.", "Name the columns!   - N.F."]
## The building engineer's sticky over the plant workshop's bench, off the route
## (U69): the cap is a setting in a table. Nothing else points at it.
const RO_STICKY := ["After hours, Security caps our", "terminals at 20 rows. Can't check", "the whole building's lights like that.", "It's just a setting, in a table", "they forgot to hide.", "Put it back before you leave!   - R.O."]
## The plant workshop's bench, in the cut shop (level space).
const WORKSHOP_AT: Vector3 = PlantFloor.PLACES["workshop"][0]
## Lifting a terminal's cap past 20 (U72): a secret, for whoever typed it.
const LIFT_SECRET := "secret:security_through_obscurity"

## Each task's title: how the crew feels and what's going on (Augustine, approved
## 2026-11-05: plan/approvals/task-titles.md). Its details are TEXT under the same key.
const TASK_TITLES := {
	"todo_arrive": "Stairs shut. Again.",
	"todo_power": "No power, no doors, no lift",
	"todo_login": "Do it by the book",
	"todo_login_read": "Did it stick?",
	"todo_put_back": "Alarm! Undo it.",
	"todo_check": "Trust, but check",
	"todo_down": "Finally, a way down!",
	"todo_front": "Home free. Almost.",
	"todo_check_front": "Why won't they open?!",
	"todo_up": "Locked In!! The only way out is up!",
}

## Facilities' work order on the maintenance desk: where UPDATE ... SET ... WHERE is
## found. Its example is last month's job on another breaker, so copying it practises
## the shape without answering tonight's (the id is the player's own step).
const WORK_ORDER_LINES := [
	"HALCYON DATA SYSTEMS  -  FACILITIES WORK ORDER",
	"PLANT 10  -  OPENED 10/15",
	"Tuesday's power event tripped the PLANT CONTROL breaker.",
	"Door and lift control has had no power since. Reset it from the plant terminal.",
	{"text": "last month's, for the riser fans:", "hand": true},
	{"text": "UPDATE breakers SET state = 'on' WHERE id = 'CB-03';", "hand": true},
	{"text": "WHERE = that ONE breaker. no WHERE = every breaker on the panel!", "hand": true},
	"Check it took: read its state back and write it here: ________",
	{"text": "- R. Okonkwo, Building Engineer", "hand": true},
]
## The sign by the control room's door: why it won't open.
const CTRL_SIGN_LINES := [
	"DOOR AND LIFT CONTROL",
	"Powered door. With no power it stays shut.",
	"Authorized staff and logged-in contractors only.",
]
## The sign on the charging bay's door.
const BAY_SIGN_LINES := [
	"CHARGING BAY",
	"Maintenance unit inside. Keep this door shut.",
	"Facilities only.",
]
## The placard at the top of the stairs down: why the crew stops on 10.
const STAIR_CLOSED_LINES := [
	"STAIR 1  -  CLOSED BELOW 10",
	"After 19:00 the stairs below this floor are held shut.",
	"Night release: PLANT 10, door and lift control.",
]
## The level's case pages in the notebook (Cases tab), by id.
## Facilities' notice on the control room's corkboard, beside the sticky: the papers'
## name for the way out (Voice's option A). It is wrong, and the row it names says so
## (zone CONTAINMENT) to anyone who reads it.
const NOTICE_LINES := [
	"HALCYON DATA SYSTEMS  -  FACILITIES",
	"NOTICE",
	"Containment wing decommissioned 03/96. Cells empty.",
	"Doors now serve as the east fire exit.",
	{"text": "doors table: main_doors. locked = 0 is open", "hand": true},
]
## The earlier copy of the warning, pinned in the control room among the shift's
## papers: an observant crew reads it before the accident.
const WARNING := "Note for security: Never open main_doors."
## The lockout/tagout card by the breaker panel: where the bay's seal is found.
const LOCKOUT_LINES := [
	"LOCKOUT / TAGOUT  -  PLANT 10",
	"Working on anything a breaker feeds? Lock it out first.",
	"1. Log it on the controller: lockouts (breaker, company, job).",
	"2. A second person reads it back at the panel it covers within 45 seconds, or it lapses.",
	"A locked-out breaker stays off until Facilities clears it.",
]
## The gantry arm: its rail runs along the control booth's south wall. Bay positions west to
## east (level space x); the bays are numbered from one end or the other (seeded),
## so the access panel over the east end is bay 4 or bay 1.
const GANTRY_X := PlantFloor.GANTRY_X
const GANTRY_Z := PlantFloor.GANTRY_Z
## The platform's top, lowered (a step up) and raised (level with the panel's sill).
const GANTRY_LOW := PlantFloor.GANTRY_LOW
const GANTRY_HIGH := PlantFloor.GANTRY_HIGH
## The high access panel, through the wall into the control room (its centre).
## Crouch-high: you duck through it.
const HATCH_AT := PlantFloor.HATCH_AT
const HATCH_SIZE := PlantFloor.HATCH_SIZE
## The gantry card, on the wall by where it parks: where the second route is found.
const GANTRY_CARD := [
	"GANTRY ARM GA-1  -  PLANT 10",
	"Service platform on the ceiling rail. Controlled from the plant terminal: gantry.",
	"Bay %d: parking.   Bay %d: the access panel to door and lift control.",
	{"text": "to the riser fans' bay: UPDATE gantry SET bay = 3 WHERE id = 'GA-1';", "hand": true},
	{"text": "raised = 1 takes the platform up to the panel. numbers, no quotes!", "hand": true},
	"Do not ride the platform while it travels.",
]
## How long a lockout waits to be read back at the bay's panel.
const LOCKOUT_WINDOW := 45.0
## How long the bay's breaker stays off before WARDEN puts it back (unless locked out).
const POWER_CUT_TIME := 10.0
const CASES := {"power": TEXT.case_power, "login": TEXT.case_login, "main_doors": TEXT.case_main_doors, "seal": TEXT.case_seal, "entrance": TEXT.case_entrance}
## The ground floor, in Level 0's coordinates: STAIR 1's door into the lift hall, the
## corridor to the lobby, and the front doors (as Level 0 builds them).
const G_STAIR_AT := GroundFloor.STAIR_AT
const G_FRONT_AT := GroundFloor.FRONT_AT
## The reception desk's middle, at floor level.
const G_DESK_AT := Vector3(GroundFloor.DESK.x, 0, GroundFloor.DESK.z)
const G_LOBBY := AABB(Vector3(GroundFloor.LOBBY.position.x, -0.5, GroundFloor.LOBBY.position.y), Vector3(GroundFloor.LOBBY.size.x, GroundFloor.LOBBY_H + 0.5, GroundFloor.LOBBY.size.y))
## Run on its own, the ground floor sits this far under floor 10 (level space).
const G_OFFSET := Vector3(0, -40, 0)
## The night lockup card at the front desk: where the gates table is found.
const GATES_CARD := [
	"NIGHT LOCKUP  -  GROUND FLOOR",
	"After 19:00 the exterior gates are held by the building: gates.",
	"Let a late delivery in at the dock, then lock it again:",
	{"text": "UPDATE gates SET unlocked = 1 WHERE name = 'loading_dock';", "hand": true},
	{"text": "1 = open, 0 = locked. and check it took!", "hand": true},
	"Front doors: main_entrance.",
]
## How long the latch stays open before Epsilon puts the row back, and how long after
## the read-back the floor ends (vars, so tests can shorten them).
const LIE_TIME := 2.0

## Floor 10's rooms and named places are PlantFloor's (the rebuild moves them
## there); these stay as aliases so other code and the tests read the same names.
## Where the stairs meet the lobby's walls.
const STAIR_IN_AT := PlantFloor.STAIR_IN_AT
const STAIR_OUT_AT := PlantFloor.STAIR_OUT_AT
## The breaker panel: boxes along the hall's west wall, two rows (level space).
const PANEL_X := PlantFloor.PANEL_X
const PANEL_Z0 := PlantFloor.PANEL_Z0
const PANEL_PITCH := PlantFloor.PANEL_PITCH
## The control booth's door and the bay's, both on the demonstration room.
const CTRL_DOOR_AT := PlantFloor.CTRL_DOOR_AT
const BAY_DOOR_AT := PlantFloor.BAY_DOOR_AT
## The control room and the bay, for tests and the art pass.
const CTRL_ROOM := AABB(Vector3(PlantFloor.CTRL.position.x, -0.5, PlantFloor.CTRL.position.y), Vector3(PlantFloor.CTRL.size.x, 3.5, PlantFloor.CTRL.size.y))
const BAY_ROOM := AABB(Vector3(PlantFloor.BAY.position.x, -0.5, PlantFloor.BAY.position.y), Vector3(PlantFloor.BAY.size.x, 4, PlantFloor.BAY.size.y))
## Facilities' loaner cart in the control room's north-west corner (level space, on
## the floor): a portable deck for each of the crew, locked on its charger until
## PLANT CONTROL has power again. B1's IT bench fits them for scripts (Level 6).
const DECK_CART_AT: Vector3 = PlantFloor.PLACES["deck_cart"][0]
const DECK_CART_SIZE := PlantFloor.DECK_CART_SIZE
## The Custodian's cradle in the bay (level space): where it drags people.
const CUSTODIAN_HOME: Vector3 = PlantFloor.PLACES["custodian_home"][0]

var data: Dictionary
var maint: Terminal
var controller: Terminal
var stair_in: Door
## The way in (passages v3): STAIR 1's door onto 10 stays locked from the stairs, so
## the crew come in through this panel in the landing's wall, down the stub to the
## hall. `through` fires once the whole crew is in the hall (_through).
var way_in: WayInPanel
var through: Trigger
var way_in_spare: GearPickup
## The leaves in the labs' and side rooms' doors (PlantFloor.DOORWAYS), by doorway.
var room_doors := {}
## A layer no body collides with or looks along: what navigation alone bakes from.
const NAV_ONLY_LAYER := 1 << 31
## How much narrower navigation sees each doorway the Custodian can use, at each jamb.
const NAV_COLLAR := 0.25
var stair_out: Door
var ctrl_door: Door
var bay_door: Door
## The breaker boxes on the panel, by id: their state lamps follow the table.
var lamps := {}
## The loaner cart's decks, one each (enabled once the power's back), and the
## charge lamp over each slot.
var deck_cart: ItemDock
var _deck_lamps: Array[MeshInstance3D] = []
## The alarm is going: some breaker other than tonight's is not as the panel had it.
var alarm := false
## The charging bay's breaker is on: the thing inside is awake behind its door.
var bay_powered := false
var power_back := false
var logged_in := false
## What the alarm said when it last started (the lot, several, or one breaker).
var alarm_line := ""
var bay_terminal: Terminal
var custodian: Custodian
var exit_trigger: Trigger
## main_doors is open: the accident has happened.
var accident := false
## Someone read the earlier warning before the accident (peer ids).
var warned_early := {}
## A lockout row for the bay is waiting to be read back, until this (msec, host).
var lockout_until := 0
var sealed := false
## LOCKOUT_WINDOW and POWER_CUT_TIME, here so tests can shorten the wait.
var lockout_window := LOCKOUT_WINDOW
var power_cut_time := POWER_CUT_TIME
## Bumped each time the bay's power is cut, so a stale restore does nothing.
var _cut := 0
var gantry: AnimatableBody3D
var gantry_mast: MovementVolume
var hatch: Door
var release: Interactable
## Where the gantry is, as the world has it (every machine): what its interlock goes by.
var gantry_at := {"bay": 0, "raised": 0}
var _gantry_tween: Tween
## The ground floor: its root (doors, the front desk), its geometry (under geo, so the
## navigation bakes from it), and whether play has moved down there.
var g_root: Node3D
var g_geo: Node3D
## The way out's counterplay on G: where to hide, and the wall extinguishers.
var g_hides: Array[HidingSpot] = []
var g_extinguishers: Array[GearPickup] = []
## Rourke was left alive on 22, and has been through Facilities to his office since
## (Augustine 2026-11-22): both doors stand open. Killed, they're locked as before.
var rourke_was_here := false
## The hall's shutter and its gear train. Up when the crew come down; once they're
## on G it runs by itself (GroundFloor.SHUTTER_CYCLE), and nobody says why. Gears
## jammed, it stops where it is: shut, or part-way with a gap to slide under.
var g_shutter: Shutter
var g_shutter_gears: GearTrain
var g_vents: GroundVents
var g_dock: GroundDock
var g_cameras: GroundCameras
var g_keys: GroundKeys
var g_finds: GroundFinds
var g_badge_cam: GroundBadgeCam
var g_papers := {}
## The cafeteria's coffee machine, as on Level 0.
var g_vending: Interactable
var g_parcel_scale: GroundScale
var g_airplane: GroundAirplane
var g_cable_run: CableAnchor
## The spare terminal on Facilities' counter, with the parts the crew fitted the
## first night; where its keyboard and cord lie, if they never took them; and
## the gear they left at the lift (GroundCarry).
var g_spare: Terminal
var g_spare_rig: TerminalRig
var g_spare_keyboard: GearPickup
var g_spare_cord: GearPickup
var g_left: Array[GearPickup] = []
var on_ground := false
var g_stair: Door
var front_doors: Door
var front_desk: Terminal
## Writes refused since Epsilon made the building read-only (FacilityDB.read_only).
var refusals := 0
var lie_time := LIE_TIME
## How long after the crew the Custodian comes down, if it isn't locked out.
var follow_time := 30.0
var entrance_puzzle: StatePuzzle
var verify_puzzle: Puzzle
## The SYSOP tips that have fired this run (every machine).
var tips_sent := {}
## WARDEN's upgrade has played (the first time out of the control room after the accident).
var adapted := false
## Seconds between Epsilon's PA reminders after the accident (tests shorten it).
var reminder_every := 75.0
## WARDEN's "I have adapted" is playing: the fridge tape waits for it (M1).
var _adapting := false
## The fridge tape has played (M1: once the first of the crew is on STAIR 1 below 10).
var tape_played := false
## The stair door has let go after the lockdown announcement, and someone has read
## the lockout card: the seal case opens once both are so (M2).
var stairs_released := false
var lockout_card_read := false
## The terminals whose cap the crew has lifted past 20 (terminal_policy), by name.
var lifted := {}
## A read-back's answer is on this machine's screen (tests and the teaching walk):
## the breaker's, the log's, the lockout's at the bay, the front doors'.
var check_listed := false
var login_listed := false
var readback_listed := false
var verify_listed := false

## Puzzle stations. Built with the data (the breaker and the job vary per run).
## Ladder A for each: the shape with the value as ?, how to find it, the exact query.
var reset_puzzle: StatePuzzle
var put_back_puzzle: StatePuzzle
var check_puzzle: Puzzle
var login_puzzle: StatePuzzle
var login_read_puzzle: Puzzle
var main_doors_puzzle: StatePuzzle
var lockout_puzzle: StatePuzzle
var readback_puzzle: Puzzle
var gantry_puzzle: StatePuzzle
## The lab chain (Level4Labs): this run's jobs, guards and platform, the labs'
## terminals and stations, and how far tonight's job has got (its stage's rank in
## Level4Labs.STAGES; the labs' doors stay open behind it).
var labs: Dictionary
var design_terminal: Terminal
var cut_terminal: Terminal
var assembly_terminal: Terminal
var test_terminal: Terminal
var release_puzzle: StatePuzzle
var guard_puzzle: StatePuzzle
var platform_puzzle: StatePuzzle
var staging_puzzle: StatePuzzle
var job_rank := 0
## The cut shop's guards (their meshes), by id.
var guards := {}
## Assembly's work platform, its column, and where it is as the world has it.
var work_platform: AnimatableBody3D
var platform_column: MeshInstance3D
var platform_at := {"bay": 0, "raised": 0}
var _platform_tween: Tween
## The executive entrance, shut for the night.
var exec_door: Door
## Someone has been through the high door, or into the demonstration room.
var through_high_door := false
var reached_demo := false


func build() -> void:
	data = Level4Data.build(Game.run_seed, Game.ticket_number())
	load_level_seed(data.sql)
	_make_puzzles()

	var colors := {"floor": Color(0.3, 0.31, 0.3), "wall": Color(0.55, 0.56, 0.52)}
	_build_shell(colors)
	# Lift lobby: the dead lifts on the south wall, stairs either side.
	Greybox.label(geo, PlantFloor.at("floor_sign"), "10   PLANT", 56, Color(0.75, 0.75, 0.7), PlantFloor.yaw("floor_sign"))
	for x in PlantFloor.LIFT_X:
		# Its back runs just into the wall, so it never shares a face with the skirting.
		Greybox.panel(geo, Vector3(x, 1.1, PlantFloor.LIFT_Z), Vector3(1.3, 2.2, 0.05), Color(0.5, 0.52, 0.55), 0.0)
		Greybox.label(geo, Vector3(x, 2.5, PlantFloor.LIFT_Z - 0.03), "ELEVATOR  10", 32, Color(1.0, 0.45, 0.1), 180)
	# Stairs in from 18, on the west wall: the crew comes down them to a door that's
	# locked from the stairs, and comes in by the way in's panel instead.
	stair_in = Stairwell.build(self, geo, STAIR_IN_AT, PlantFloor.STAIR_IN_YAW, "10")
	stair_in.name = "Door_STAIR-IN"
	_build_way_in()
	# Stairs down toward G, on the east wall: held shut for the night.
	stair_out = Stairwell.build(self, geo, STAIR_OUT_AT, PlantFloor.STAIR_OUT_YAW, "10")
	stair_out.name = "Door_STAIR-OUT"
	exit_door = stair_out
	Document.place(geo, PlantFloor.at("stair_notice"), PlantFloor.yaw("stair_notice"), "Stair notice", STAIR_CLOSED_LINES, false, "laminated", Vector2(0.26, 0.2))

	_build_hall(colors)
	_build_control_room(colors)
	_build_bay(colors)
	_build_labs()
	_build_gantry()
	_build_ground()

	# Lights follow the `lights` table (sync_world): control room and bay are dark.
	var plain := Color(0.92, 0.95, 1.0)  # add_light's own
	var looks := {"L10-LOBBY": [0.9, plain], "L10-HALL": [0.9, Color(0.95, 0.95, 0.85)], "L10-CTRL": [0.9, plain], "L10-BAY": [0.6, Color(0.6, 0.8, 1.0)]}
	for id in PlantFloor.LIGHTS:
		for l in PlantFloor.LIGHTS[id]:
			add_light(id, l[0], l[1], looks[id][0], looks[id][1])

	spawn = _stair_landing(STAIR_IN_AT, PlantFloor.STAIR_IN_YAW)
	# STAIR 1 down to G is one flight of stairs with G's (both floors are this level's):
	# once everyone's down on G's landing, _on_exit.
	exit_trigger = walk_stairs(stair_out, g_stair, true, "_on_exit", TEXT.stairs_wait)

	custodian = Custodian.new()
	custodian.name = "Custodian"
	custodian.position = CUSTODIAN_HOME  # before add_child: a body at the origin for a step can set off triggers
	add_child(custodian)
	custodian.rotation_degrees.y = 0.0
	custodian.set_bay(to_global(CUSTODIAN_HOME))
	# Every terminal on 10 sees the building's database through the floor's rules.
	var guarded := GuardedDB.over(db, _guard, _write_check)
	for term in [maint, controller, bay_terminal, front_desk, g_spare, design_terminal, cut_terminal, assembly_terminal, test_terminal]:
		term.db = guarded
	# Read-only (from the lie on): the host's database refuses, and WARDEN answers on
	# every machine.
	db.write_refused.connect(func(_sql): if sync.is_host(): sync.event("_write_refused"))
	# Each case's steps and pieces, and the read-backs answered by pointing at a cell.
	_power_step("reset")
	_labs_step("lab_release")
	_login_step("login")
	_seal_step("lockout")
	_entrance_step("entrance")
	Game.answer_found.connect(_on_answer_found)
	Game.cell_missed.connect(_on_cell_missed)
	Game.cell_rule = _cell_counts
	DressLevel4.apply(self)  # furniture and materials (Graphics thread)
	# What the crew did on G the first night is still done (its lights and ribbons
	# are there now, and they follow the fuses).
	g_left = GroundCarry.apply(self, g_root, get_node("/root/Game").ground)


func _make_puzzles() -> void:
	var t: String = data.target
	var expected := PackedStringArray()
	for r in data.breakers:
		expected.append("('%s', %d)" % [r[0], 1 if r[0] == t or r[3] == "on" else 0])
	# Compared as the lamps show it, on or not on: a tagged breaker put back to 'off'
	# is as back as one put back to 'tripped' (the crew can't see the word it had).
	reset_puzzle = StatePuzzle.new("reset", "UPDATE breakers SET state = 'on' WHERE id = '%s'" % t,
		"SELECT id, (state = 'on') AS lit FROM breakers",
		"SELECT column1 AS id, column2 AS lit FROM (VALUES %s)" % ", ".join(expected), ["id", "lit"], [
		"the shape, with the breaker left blank:\n" +
		"    [color=#ffffff]UPDATE breakers SET state = 'on' WHERE id = 'enter_breaker_id';[/color]\n" +
		"  UPDATE breakers   change rows in the breakers table\n" +
		"  SET state = 'on'   what to change: the state column becomes 'on'\n" +
		"  WHERE id = 'enter_breaker_id'   only that one row. replace enter_breaker_id with the id of the breaker the work order names. without WHERE, every row changes",
		"type\n" +
		"    [color=#ffffff]SELECT id, circuit FROM breakers;[/color]\n" +
		"the work order names a circuit, not an id. find the PLANT CONTROL row: its id is in the first column.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE breakers SET state = 'on' WHERE id = '%s';[/color]\n" % t +
		"then check it took.",
	])
	reset_puzzle.case_id = "power"
	reset_puzzle.spots = [{"id": "work_order", "text": SPOT_WORK_ORDER}]
	labs = data.labs
	release_puzzle = Level4Labs.release_puzzle(labs)
	guard_puzzle = Level4Labs.guard_puzzle(labs)
	platform_puzzle = Level4Labs.platform_puzzle(labs)
	staging_puzzle = Level4Labs.staging_puzzle(labs)
	# While the alarm sounds: put the others back. Listed first at the plant terminal,
	# solved whenever no breaker but tonight's differs from the panel's (on or not on).
	var lit_before := PackedStringArray()
	for r in data.breakers:
		if r[0] != t:
			lit_before.append("('%s', %d)" % [r[0], int(r[3] == "on")])
	put_back_puzzle = StatePuzzle.new("put_back", "",
		"SELECT id, (state = 'on') AS lit FROM breakers WHERE id != '%s'" % t,
		"SELECT column1 AS id, column2 AS lit FROM (VALUES %s)" % ", ".join(lit_before), ["id", "lit"], [])
	put_back_puzzle.solved = true
	put_back_puzzle.case_id = "power"
	_put_back_hints()
	# Verify after write, practised: the breaker read back, once it's been reset.
	# The whole panel read back (its id and state shown) answers it too.
	check_puzzle = Puzzle.new("check", "SELECT state FROM breakers WHERE id = '%s'" % t, ["state"], false, [
		"the shape, with the breaker left blank:\n" +
		"    [color=#ffffff]SELECT state FROM breakers WHERE id = 'enter_breaker_id';[/color]\n" +
		"  SELECT state   just the state column\n" +
		"  FROM breakers   the breaker panel\n" +
		"  WHERE id = 'enter_breaker_id'   only that breaker. replace enter_breaker_id with the one you just reset",
		"the work order's sign-off wants the state you read, not the one you typed. replace enter_breaker_id with the id from your UPDATE.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]SELECT state FROM breakers WHERE id = '%s';[/color]\n" % t +
		"it should say on. point at it and add it to your notebook: that's the read-back the sign-off wants.",
	])
	check_puzzle.accept_also("SELECT id, state FROM breakers WHERE id = '%s'" % t, ["id", "state"], false)
	check_puzzle.case_id = "power"
	var who := "('%s', '%s', '%s')" % [data.company, data.ticket, data.time_in]
	login_puzzle = StatePuzzle.new("login", "INSERT INTO contractor_log (company, job, time_in) VALUES %s" % who,
		"SELECT COUNT(*) > 0 AS logged FROM contractor_log WHERE %s AND upper(trim(job)) = '%s' AND trim(time_in) IN ('%s', '%s')" % [_company_is(), data.ticket, data.time_in, data.time_in.trim_prefix("0")],
		"SELECT 1 AS logged", ["logged"], [
		"the shape, with your job and the time left blank:\n" +
		"    [color=#ffffff]INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', 'enter_job_number', 'enter_time');[/color]\n" % data.company +
		"  INSERT INTO contractor_log   add a new row to the contractor log\n" +
		"  (company, job, time_in)   the columns you're filling. log_no fills itself in\n" +
		"  VALUES (...)   the new row's values, in the same order as those columns\n" +
		"  '...'   each value here is text, so it goes in single quotes\n" +
		"replace enter_job_number with your own work order's number (Byte-Right's, in your notebook), and enter_time with the time on the clock over this room's door.",
		"open your notebook (Tab) to its Work order tab: the number is printed at the top, WO- and five digits. the clock over the door reads hours:minutes.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]INSERT INTO contractor_log (company, job, time_in) VALUES %s;[/color]\n" % who +
		"then read the log back: SELECT company, job, time_in FROM contractor_log;",
	])
	login_puzzle.case_id = "login"
	login_puzzle.spots = [{"id": "contractor_clipboard", "text": SPOT_CLIPBOARD}]
	# The log-in counts once it's read back (verify after write, practised safely on
	# every route). Any read of the log that shows the crew's row answers it.
	login_read_puzzle = Puzzle.new("login_read", "SELECT company, job, time_in FROM contractor_log", ["company", "job", "time_in"], false, [
		"the shape: read the log back, with the table left blank:\n" +
		"    [color=#ffffff]SELECT company, job, time_in FROM enter_table_name;[/color]\n" +
		"the same three columns you filled. replace enter_table_name with the table you just added your row to.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]SELECT company, job, time_in FROM contractor_log;[/color]\n" +
		"then point at your row's job and add it to your notebook.",
	])
	login_read_puzzle.case_id = "login"
	main_doors_puzzle = StatePuzzle.new("main_doors", "UPDATE doors SET locked = 0 WHERE id = 'main_doors'",
		"SELECT locked FROM doors WHERE id = 'main_doors'", "SELECT 0 AS locked", ["locked"], [
		"the shape, with the door left blank:\n" +
		"    [color=#ffffff]UPDATE doors SET locked = 0 WHERE id = 'enter_door_id';[/color]\n" +
		"  UPDATE doors   change rows in the doors table\n" +
		"  SET locked = 0   0 is open, 1 is locked\n" +
		"  WHERE id = 'enter_door_id'   only that door. replace enter_door_id with the fire exit Facilities' notice names",
		"Facilities' notice on the corkboard here names the east fire exit's door. read its row first: SELECT * FROM doors WHERE id = 'enter_door_id';",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE doors SET locked = 0 WHERE id = 'main_doors';[/color]\n",
	])
	main_doors_puzzle.case_id = "main_doors"
	var lock_row := "('%s', '%s', '%s')" % [data.bay_breaker, data.company, data.ticket]
	lockout_puzzle = StatePuzzle.new("lockout", "INSERT INTO lockouts (breaker, company, job) VALUES %s" % lock_row,
		"SELECT COUNT(*) > 0 AS locked_out FROM lockouts WHERE upper(trim(breaker)) = '%s' AND %s AND upper(trim(job)) = '%s'" % [data.bay_breaker, _company_is(), data.ticket],
		"SELECT 1 AS locked_out", ["locked_out"], [
		"the shape, with the breaker and your job left blank:\n" +
		"    [color=#ffffff]INSERT INTO lockouts (breaker, company, job) VALUES ('enter_breaker_id', '%s', 'enter_job_number');[/color]\n" % data.company +
		"  INSERT INTO lockouts   add a lockout\n" +
		"  (breaker, company, job)   the columns you're filling\n" +
		"  VALUES (...)   the values, in the same order\n" +
		"replace enter_breaker_id with the charging bay's breaker id, and enter_job_number with your own work order's number (Byte-Right's, in your notebook).",
		"type\n" +
		"    [color=#ffffff]SELECT id, circuit FROM breakers;[/color]\n" +
		"the CHARGING BAY row's id goes in place of enter_breaker_id. then someone reads the lockout back at the bay's own panel, fast.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]INSERT INTO lockouts (breaker, company, job) VALUES %s;[/color]\n" % lock_row +
		"then, at the panel in the bay, within 45 seconds: SELECT * FROM lockouts WHERE breaker = '%s';" % data.bay_breaker,
	])
	lockout_puzzle.case_id = "seal"
	lockout_puzzle.spots = [{"id": "lockout_card", "text": SPOT_LOCKOUT_CARD}]
	# The read-back at the bay's panel: the lockouts table, or the bay's own row.
	# SELECT * is long practised: the review ladder (the shape with a blank, then the query).
	readback_puzzle = Puzzle.new("readback", "SELECT breaker, company, job FROM lockouts", ["breaker", "company", "job"], false, [
		"the shape, with the table and the breaker left blank:\n" +
		"    [color=#ffffff]SELECT * FROM enter_table_name WHERE breaker = 'enter_breaker_id';[/color]\n" +
		"replace enter_table_name with the lockout log's table: its name is on the lockout card by the breaker panel. enter_breaker_id is the breaker you locked out.",
		"type this, then Enter, within 45 seconds of logging the lockout:\n" +
		"    [color=#ffffff]SELECT * FROM lockouts WHERE breaker = '%s';[/color]\n" % data.bay_breaker +
		"then point at its breaker and add it to your notebook.",
	])
	readback_puzzle.accept_also("SELECT breaker, company, job FROM lockouts WHERE breaker = '%s'" % data.bay_breaker, ["breaker", "company", "job"], false)
	readback_puzzle.case_id = "seal"
	# The ground floor: the main entrance's row. The write is the lie (it says 1 row
	# changed); the read-back is the lesson. Neither is a ladder the crew can get wrong
	# into a way out: Epsilon undoes any write here.
	# (In the World, Level 0's own row for the front doors, unlocked, is the same lie.)
	entrance_puzzle = StatePuzzle.new("entrance", "UPDATE gates SET unlocked = 1 WHERE name = 'main_entrance'",
		"SELECT MAX(u) AS unlocked FROM (SELECT unlocked AS u FROM gates WHERE name = 'main_entrance' UNION ALL SELECT 1 - locked FROM doors WHERE id = 'LOBBY-FRONT')",
		"SELECT 1 AS unlocked", ["unlocked"], [
		"the shape, with the gate left blank:\n" +
		"    [color=#ffffff]UPDATE gates SET unlocked = 1 WHERE name = 'enter_gate_name';[/color]\n" +
		"  UPDATE gates   change a row in the gates table\n" +
		"  SET unlocked = 1   1 is open, 0 is locked\n" +
		"  WHERE name = 'enter_gate_name'   only that gate. replace enter_gate_name with the front doors' name on the night lockup card",
		"the night lockup card on the front desk names the front doors' gate on its last line.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE gates SET unlocked = 1 WHERE name = 'main_entrance';[/color]\n" +
		"then check it took.",
	])
	entrance_puzzle.case_id = "entrance"
	verify_puzzle = Puzzle.new("verify", "SELECT unlocked FROM gates WHERE name = 'main_entrance'", ["unlocked"], false, [
		"the shape: read the row back, with the gate left blank:\n" +
		"    [color=#ffffff]SELECT unlocked FROM gates WHERE name = 'enter_gate_name';[/color]\n" +
		"replace enter_gate_name with the gate you just changed.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]SELECT unlocked FROM gates WHERE name = 'main_entrance';[/color]\n" +
		"point at the number and add it to your notebook.",
	])
	verify_puzzle.accept_also("SELECT name, unlocked FROM gates WHERE name = 'main_entrance'", ["name", "unlocked"], false)
	verify_puzzle.case_id = "entrance"
	var hb: int = data.hatch_bay
	gantry_puzzle = StatePuzzle.new("gantry", "UPDATE gantry SET bay = %d WHERE id = 'GA-1'" % hb,
		"SELECT bay FROM gantry WHERE id = 'GA-1'", "SELECT %d AS bay" % hb, ["bay"], [
		"the shape, with the bay left blank:\n" +
		"    [color=#ffffff]UPDATE gantry SET bay = enter_bay_number WHERE id = 'GA-1';[/color]\n" +
		"  UPDATE gantry   change the gantry arm's row\n" +
		"  SET bay = enter_bay_number   move it to that bay. it's a number: no quotes\n" +
		"  WHERE id = 'GA-1'   only the arm GA-1\n" +
		"replace enter_bay_number with the bay under the access panel: the gantry card on the north wall says which.",
		"read the gantry card by where the arm parks: it numbers the bays and names the one under the access panel. or type\n" +
		"    [color=#ffffff]SELECT * FROM gantry WHERE id = 'GA-1';[/color]\n" +
		"to see where the arm is now.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE gantry SET bay = %d WHERE id = 'GA-1';[/color]\n" % hb +
		"then get a teammate onto your shoulders from its platform, or raise it and climb: UPDATE gantry SET raised = 1 WHERE id = 'GA-1';",
	])


## A spot on a stairwell's landing, clear of the flight, facing its door.
func _stair_landing(at: Vector3, yaw_deg: float) -> Transform3D:
	var holder := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), at)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg + 180.0)), holder * Vector3(-0.8, 0.1, -1.3))


## Where player `index` stands on G's stair landing, as on_ground spawns them.
func player_spawn_on_ground(index: int) -> Transform3D:
	var at := g_geo.transform * _stair_landing(G_STAIR_AT, 180.0)
	return global_transform * Transform3D(at.basis, g_geo.transform * Stairwell.landing_slot(G_STAIR_AT, 180.0, index))


func player_spawn(index: int) -> Transform3D:
	if on_ground:
		return player_spawn_on_ground(index)
	# Six people fit on the landing, three abreast in two rows, clear of the door.
	return global_transform * Transform3D(spawn.basis, Stairwell.landing_slot(STAIR_IN_AT, PlantFloor.STAIR_IN_YAW, index))


## Floor 10's rooms (PlantFloor, layout C1 v2), their doorways and door signs, and
## a leaf in each side room's and lab's door. The doors in the building's doors
## table (the booth's, the bay's) and STAIR 1's are hung where they're built.
func _build_shell(colors: Dictionary) -> void:
	var looks := {}
	for room in PlantFloor.room_names():
		looks[room] = colors
	looks["hall"] = {"floor": colors.floor, "wall": colors.wall, "ceiling": Color(0.32, 0.33, 0.33)}
	looks["booth"] = {"floor": Color(0.25, 0.26, 0.28), "wall": colors.wall}
	looks["bay"] = {"floor": Color(0.22, 0.23, 0.25), "wall": colors.wall.darkened(0.2)}
	looks["stub"] = {"floor": Color(0.2, 0.2, 0.2), "wall": Color(0.3, 0.3, 0.29), "ceiling": Color(0.24, 0.24, 0.24)}
	GridShell.build(geo, PlantFloor.cells(), PlantFloor.heights(), PlantFloor.DOORWAYS, looks)
	for s in PlantFloor.SIGNS:
		Greybox.label(geo, s[1], s[0], 40 if s[1].y > 2.6 else 28, Color(0.85, 0.85, 0.8), s[2]).name = "DoorSign"
	for d in PlantFloor.DOORWAYS:
		var along_x: bool = d.axis == "x"
		var at := PlantFloor.doorway_at(d) + Vector3(0, d.height / 2.0, 0)
		var size := Vector3(d.width, d.height, 0.08) if along_x else Vector3(0.08, d.height, d.width)
		# The Custodian can't open a door, so its way round doesn't run through one
		# that stays shut: a block only navigation sees (it's on a layer nothing
		# collides with). The doors it can use, it sees a little narrower.
		if (d.kind == "open" and d.get("bottom", 0.0) == 0.0) or d.kind in ["db", "process"]:
			_nav_collars(d)
		if d.kind != "door" and d.kind != "process":
			continue
		# A lab's door through a passage's cavity hangs on the next lab's side of it.
		if d.has("leaf_line"):
			at = Vector3(d.at, at.y, d.leaf_line) if along_x else Vector3(d.leaf_line, at.y, d.at)
		var leaf := Door.create(self, "PLANT-" + d.name.to_upper(), at, size, Color(0.45, 0.46, 0.48))
		leaf.make_hinged(Vector3(-d.width / 2.0, 0, 0) if along_x else Vector3(0, 0, -d.width / 2.0), 90.0)
		# The side rooms are bare until they're furnished. The labs' doors are bolted
		# until the job reaches them, and they're all open before the Custodian is
		# ever loose (the chain is the only way to door and lift control), so
		# navigation goes through them.
		leaf.locked = true
		room_doors[d.name] = leaf
		if d.kind == "door":
			_nav_stop(at, size, along_x)


## A block only navigation sees, in a doorway whose door stays shut.
func _nav_stop(at: Vector3, size: Vector3, along_x: bool) -> void:
	var stop := Greybox.box(geo, at, size + (Vector3(0, 0, 0.6) if along_x else Vector3(0.6, 0, 0)), Color.BLACK, "DoorNavStop")
	stop.collision_layer = NAV_ONLY_LAYER
	stop.collision_mask = 0
	ArtDress.hide_block(stop)


## The Custodian is a box, and it turns as it goes: rounding a doorway's jamb on the
## line navigation gives it (half its width off the wall), its corner catches the
## jamb and it sticks there. So navigation sees each doorway it can use a little
## narrower than it is: a post at each jamb, on a layer nothing collides with.
func _nav_collars(d: Dictionary) -> void:
	var lines: Array = d.line.duplicate()
	lines.sort()
	var deep: float = lines[-1] - lines[0] + 2 * GridShell.T
	var across: float = (lines[0] + lines[-1]) / 2.0
	for side in [-1.0, 1.0]:
		var along: float = d.at + side * (d.width / 2.0 - NAV_COLLAR / 2.0)
		var at := Vector3(along, 1.0, across) if d.axis == "x" else Vector3(across, 1.0, along)
		var size := Vector3(NAV_COLLAR, 2.0, deep) if d.axis == "x" else Vector3(deep, 2.0, NAV_COLLAR)
		var post := Greybox.box(geo, at, size, Color.BLACK, "DoorNavCollar")
		post.collision_layer = NAV_ONLY_LAYER
		post.collision_mask = 0
		ArtDress.hide_block(post)


func _build_hall(colors: Dictionary) -> void:
	# A tall plant room: ducts and cable trays above, the panel along the west wall.
	Greybox.label(geo, PlantFloor.at("hall_sign"), "PLANT 10  -  SWITCHGEAR", 48, Color(0.8, 0.8, 0.72), PlantFloor.yaw("hall_sign"))
	# The breaker panel: one box per row of `breakers`, its label and a lamp on the
	# front, and a paper tag hanging off any breaker with a note.
	Greybox.box(geo, PlantFloor.at("panel_back"), Vector3(0.1, 2.6, 7.0), Color(0.36, 0.38, 0.4), "PanelBack")
	Greybox.label(geo, PlantFloor.at("panel_title"), "MAIN DISTRIBUTION  -  FLOOR 10", 32, Color(0.9, 0.9, 0.85), PlantFloor.yaw("panel_title"))
	var rows: Array = data.breakers
	for i in rows.size():
		var r: Array = rows[i]
		var at := Vector3(PANEL_X + 0.25, 2.5 if i < 6 else 1.3, PANEL_Z0 + (i % 6) * PANEL_PITCH)
		Greybox.box(geo, at, Vector3(0.25, 0.8, 0.8), Color(0.55, 0.56, 0.58), "Breaker")
		Greybox.label(geo, at + Vector3(0.13, 0.25, 0), "%s\n%s" % [r[0], r[1]], 16, Color(0.1, 0.1, 0.1), 90)
		var lamp := Greybox.panel(geo, at + Vector3(0.13, -0.1, 0), Vector3(0.02, 0.1, 0.1), Color(0.2, 0.2, 0.2), 0.0)
		lamp.name = "Lamp_" + r[0]
		lamps[r[0]] = lamp
		if str(r[4]) != "":
			var tag := Document.place(geo, at + Vector3(0.14, -0.3, 0.2), -90.0, "Breaker tag", [r[0], {"text": r[4], "hand": true}], false, "note", Vector2(0.12, 0.09))
			# Tonight's tag and the bay's: marking the id on it finds the breaker (U6, U42).
			if r[0] == data.target:
				tag.pieces = [{"case": "power", "piece": "breaker", "text": r[0], "kind": "value"}]
			elif r[0] == data.bay_breaker:
				tag.pieces = [{"case": "seal", "piece": "breaker", "text": r[0], "kind": "value"}]
	# The lockout card: its line waits in Floor notes until the stair door lets go
	# after the lockdown (M2), and then it opens the seal case.
	var card := Document.place(geo, PlantFloor.at("lockout_card"), PlantFloor.yaw("lockout_card"), "Lockout card", LOCKOUT_LINES, false, "laminated", Vector2(0.3, 0.3))
	card.clues = [{"case": "seal", "tables": ["lockouts", "breakers"], "text": "The lockout card: a locked-out breaker stays off. Log it on the controller, then read it back at the panel it covers within 45 seconds."}]
	card.pieces = [{"case": "seal", "piece": "table", "text": "lockouts", "kind": "table"}]
	card.spot = "lockout_card"
	card.read_by.connect(func(_p): sync.event("_lockout_card_read"))
	# The plant maintenance desk, facing the panel's end: its terminal and the work order.
	Greybox.box(geo, PlantFloor.at("maint_desk"), Vector3(2.4, 1.0, 0.8), Color(0.4, 0.38, 0.34), "MaintDesk")
	maint = Terminal.spawn(geo, PlantFloor.at("maint_terminal"), PlantFloor.yaw("maint_terminal"), "PLANT MAINT", db, terminal_ui)
	maint.name = "MaintTerminal"
	maint.puzzles = [put_back_puzzle, reset_puzzle, check_puzzle, gantry_puzzle]
	maint.boot_lines = [
		"HALCYON FACILITIES  -  PLANT 10  -  MAINTENANCE",
		"Breaker panel: breakers. One row per breaker box.",
	]
	_policy_terminal(maint, "maint")
	# Floor 10's first policy terminal: the card beside it (P5), and an engineer's
	# note on its monitor's bezel (W4).
	TerminalPolicy.place_card(geo, PlantFloor.at("policy_card"), PlantFloor.yaw("policy_card"), true).name = "PolicyCard"
	Document.place(geo, PlantFloor.at("bezel_note"), PlantFloor.yaw("bezel_note"), "Sticky note", W4.map(func(l): return {"text": l, "hand": true}), false, "sticky").name = "BezelNote"
	var wo := Document.place(geo, PlantFloor.at("work_order"), PlantFloor.yaw("work_order"), "Facilities work order", WORK_ORDER_LINES, true, "clipboard")
	wo.clues = [{"case": "power", "opens": TEXT.case_power, "tables": ["breakers"], "text": "Facilities' work order: Tuesday's power event tripped the PLANT CONTROL breaker. Reset it, then check it took."}]
	wo.pieces = [{"case": "power", "piece": "table", "text": "breakers", "kind": "table"}, {"case": "power", "piece": "state", "text": "on", "kind": "value"}]
	wo.spot = "work_order"
	wo.read_by.connect(func(_p):
		sync.event("_ask_power")
		sync.event("_book_huddle", ["easy_sql_update"]))
	# Cable trays and ducts overhead, a transformer cage in the south-west corner.
	for z in PlantFloor.CABLE_TRAY_Z:
		Greybox.box(geo, Vector3(PlantFloor.CABLE_TRAY_X, 4.6, z), Vector3(PlantFloor.CABLE_TRAY_LEN, 0.15, 0.6), Color(0.45, 0.45, 0.42), "CableTray")
	Greybox.box(geo, PlantFloor.at("transformer"), Vector3(3.0, 2.4, 3.0), Color(0.3, 0.34, 0.32), "Transformer")
	Greybox.label(geo, PlantFloor.at("transformer_warning"), "DANGER  480V", 36, Color(0.9, 0.75, 0.1), PlantFloor.yaw("transformer_warning"))
	_build_workshop()


## The plant workshop, in the cut shop's north-east corner (the WORKSHOP breaker
## feeds its sockets): a bench, a pegboard over it, and
## on the pegboard the building engineer's sticky about the cap (U69).
func _build_workshop() -> void:
	var at := WORKSHOP_AT
	# Pulled a few millimetres off the wall, clear of the skirting's face.
	Greybox.box(geo, at + Vector3(-0.025, 0.45, 0), Vector3(0.65, 0.9, 1.8), Color(0.4, 0.38, 0.34), "WorkshopBench")
	Greybox.box(geo, PlantFloor.at("workshop_pegboard"), Vector3(0.03, 0.8, 1.4), Color(0.45, 0.34, 0.22), "WorkshopPegboard")
	Document.place(geo, PlantFloor.at("engineers_sticky"), PlantFloor.yaw("engineers_sticky"), "Sticky note", RO_STICKY.map(func(l): return {"text": l, "hand": true}), false, "sticky").name = "EngineersSticky"

func _build_control_room(colors: Dictionary) -> void:
	Greybox.label(geo, PlantFloor.at("ctrl_label"), "DOOR AND LIFT CONTROL", 32, Color(0.8, 0.8, 0.72), PlantFloor.yaw("ctrl_label"))
	Document.place(geo, PlantFloor.at("ctrl_sign"), PlantFloor.yaw("ctrl_sign"), "Control room sign", CTRL_SIGN_LINES, false, "laminated", Vector2(0.3, 0.2))
	# A powered sliding door: unlocked in the doors table, but no power to its actuator.
	ctrl_door = add_door("PLANT-CTRL", CTRL_DOOR_AT, PlantFloor.CTRL_DOOR_SIZE)
	# Inside, by the door: its manual release. A powered door always lets you out.
	release = Interactable.create(self, PlantFloor.at("manual_release"), Vector3(0.12, 0.3, 0.1), TEXT.manual_release, Color(0.75, 0.15, 0.1))
	release.name = "ManualRelease"
	release.used.connect(func(_p): sync.event("_manual_release"))
	# The controller on its desk, with the contractor clipboard beside it.
	Greybox.box(geo, PlantFloor.at("control_desk"), Vector3(3.0, 1.0, 0.8), Color(0.38, 0.38, 0.4), "ControlDesk")
	controller = Terminal.spawn(geo, PlantFloor.at("controller"), PlantFloor.yaw("controller"), "DOOR & LIFT CONTROL", db, terminal_ui)
	controller.name = "ControlTerminal"
	controller.puzzles = [login_puzzle, login_read_puzzle, main_doors_puzzle, lockout_puzzle]
	controller.boot_lines = [
		"HALCYON DOOR AND LIFT CONTROL  -  PLANT 10",
		"Contractors log in first: contractor_log. Doors: doors.",
	]
	_policy_terminal(controller, "controller")
	# A value typed without its quotes reads as a column name: SYSOP says why, in
	# place of the usual "that column isn't in the table".
	# And the plain VALUES form, without the column list, is a value short.
	controller.blanks = {"WO": TEXT.tip_quotes, data.ticket.replace("-", ""): TEXT.tip_quotes, "Byte": TEXT.tip_quotes,
		"contractor_log": TEXT.tip_count}
	var board := Document.place(geo, PlantFloor.at("contractor_clipboard"), PlantFloor.yaw("contractor_clipboard"), "Contractor log", _clipboard_lines(), true, "clipboard")
	board.clues = [{"case": "login", "opens": TEXT.case_login, "tables": ["contractor_log"], "text": "The clipboard by the controller: all contractors log in on the controller before touching anything."}]
	board.pieces = [{"case": "login", "piece": "table", "text": "contractor_log", "kind": "table"}]
	board.spot = "contractor_clipboard"
	board.read_by.connect(func(_p):
		sync.event("_ask_login")
		sync.event("_book_huddle", ["easy_sql_insert"]))
	# The clock over the door, on the room's side and facing into it (a label reads
	# from its +Z side): the time the crew logs in with, big enough to read from the desk.
	Greybox.label(geo, PlantFloor.at("clock"), data.time_in, 96, Color(1.0, 0.25, 0.15), PlantFloor.yaw("clock")).name = "Clock"
	# Read up close (E), it's the time and nothing else: the log-in's time (U24).
	var face := Document.place(geo, PlantFloor.at("clock_face"), PlantFloor.yaw("clock_face"), "Clock", [data.time_in], false, "laminated", Vector2(0.62, 0.26))
	face.name = "ClockFace"
	face.pieces = [{"case": "login", "piece": "time", "text": data.time_in, "kind": "value"}]
	# The shift's papers pinned on a corkboard by the desk: Facilities' notice, and
	# beside it the earlier copy of the warning.
	Greybox.box(geo, PlantFloor.at("corkboard"), Vector3(1.8, 1.0, 0.04), Color(0.55, 0.42, 0.28), "Corkboard")
	Document.place(geo, PlantFloor.at("facilities_notice"), PlantFloor.yaw("facilities_notice"), "Facilities notice", NOTICE_LINES, false, "paper", Vector2(0.21, 0.28))
	Document.place(geo, PlantFloor.at("shift_roster"), PlantFloor.yaw("shift_roster"), "Shift roster", ["PLANT 10  -  ON CALL", "Mon-Wed: R. Okonkwo, ext. 4410", "Thu-Sun: Facilities desk, ext. 2200"], false, "paper", Vector2(0.21, 0.15))
	var warning := Document.place(geo, PlantFloor.at("early_warning"), PlantFloor.yaw("early_warning"), "Sticky note", [{"text": WARNING, "hand": true}], false, "sticky")
	warning.name = "EarlyWarning"
	warning.read_by.connect(func(p): sync.event("_warning_read", [players.id_of(p)]))
	# Lift controller cabinets along the east wall.
	for z in PlantFloor.LIFT_CONTROLLER_Z:
		Greybox.box(geo, Vector3(PlantFloor.LIFT_CONTROLLER_X, 1.1, z), Vector3(0.8, 2.2, 1.6), Color(0.32, 0.34, 0.38), "LiftController")
	_build_deck_cart()


## Facilities' loaner cart: six decks on edge in their charging slots, each slot's
## lamp red while PLANT CONTROL is dark. Once the power's back, each of the crew
## takes their own (ItemDock: the host decides, every machine plays it out).
func _build_deck_cart() -> void:
	var at := DECK_CART_AT
	var top := at.y + DECK_CART_SIZE.y
	Greybox.box(geo, at + Vector3(0, DECK_CART_SIZE.y / 2, 0), DECK_CART_SIZE, Color(0.3, 0.32, 0.36), "DeckCart")
	Greybox.label(geo, Vector3(at.x, at.y + 0.68, at.z + DECK_CART_SIZE.z / 2 + 0.01), TEXT.deck_cart, 24, Color(0.85, 0.85, 0.8), 0).name = "DeckCartLabel"
	deck_cart = ItemDock.make(self, Vector3(at.x, top + 0.16, at.z), Vector3(1.1, 0.32, 0.5), TEXT.deck_take, "deck")
	deck_cart.name = "DeckCartDecks"
	deck_cart.already = TEXT.deck_have
	for i in 6:
		var x := (i - 2.5) * 0.15
		var d := HandItem.deck()
		d.rotation = Vector3(0, 0, PI / 2)  # on edge, in its slot
		d.position = Vector3(x, 0.0, 0.0)
		d.name = "Deck%d" % (i + 1)
		deck_cart.add_child(d)
		deck_cart.add_model(d)
		var lamp := MeshInstance3D.new()
		var bm := Greybox.box_mesh(Vector3(0.03, 0.015, 0.015))
		lamp.mesh = bm
		lamp.position = Vector3(x, -0.15, DECK_CART_SIZE.z / 2 - 0.02)
		deck_cart.add_child(lamp)
		_deck_lamps.append(lamp)
	_deck_cart_power(logged_in)


## Every machine: the cart's locks follow PLANT CONTROL's power.
func _deck_cart_power(on: bool) -> void:
	deck_cart.enabled = on
	for lamp in _deck_lamps:
		lamp.material_override = Greybox.mat(Color(0.2, 1.0, 0.3) if on else Color(1.0, 0.25, 0.1), 2.0)


## The clipboard by the controller: the log's columns, the earlier jobs in a clerk's
## hand, and the clerk's crib for typing one in (another contractor's, so it shows
## the shape without the crew's own values).
func _clipboard_lines() -> Array:
	var lines: Array = [
		"CONTRACTOR LOG  -  PLANT 10",
		"ALL CONTRACTORS LOG IN BEFORE TOUCHING ANYTHING.  - Facilities",
		{"columns": ["NO.", "COMPANY", "JOB", "TIME IN"], "widths": [0.6, 2.4, 1.5, 1.0]},
	]
	for i in data.log.size():
		lines.append({"row": [str(i + 1)] + data.log[i], "hand": true})
	var ex: Array = data.example_log
	lines.append({"text": "on the controller now, not on paper:", "hand": true})
	lines.append({"text": "INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s');" % ex, "hand": true})
	lines.append({"text": "text goes in 'quotes'. values in the same order as the columns. the log no. fills itself in.", "hand": true})
	lines.append({"text": "then read it back, or it doesn't count.", "hand": true})
	return lines


func _build_bay(colors: Dictionary) -> void:
	Greybox.label(geo, PlantFloor.at("bay_label"), "CHARGING BAY", 40, Color(0.85, 0.7, 0.2), PlantFloor.yaw("bay_label"))
	Document.place(geo, PlantFloor.at("bay_sign"), PlantFloor.yaw("bay_sign"), "Bay sign", BAY_SIGN_LINES, false, "laminated", Vector2(0.3, 0.2))
	bay_door = add_door("PLANT-BAY", BAY_DOOR_AT, PlantFloor.BAY_DOOR_SIZE)
	# The charging cradle against the back wall.
	Greybox.box(geo, PlantFloor.at("cradle"), Vector3(2.4, 0.4, 1.2), Color(0.2, 0.2, 0.22), "Cradle")
	Greybox.box(geo, PlantFloor.at("charger"), Vector3(1.6, 2.4, 0.3), Color(0.25, 0.25, 0.28), "Charger")
	# The bay's own panel, just inside the door: where a lockout is read back.
	Greybox.box(geo, PlantFloor.at("bay_desk"), Vector3(0.7, 1.0, 1.2), Color(0.38, 0.38, 0.4), "BayDesk")
	bay_terminal = Terminal.spawn(geo, PlantFloor.at("bay_terminal"), PlantFloor.yaw("bay_terminal"), "BAY 10 PANEL", db, terminal_ui)
	bay_terminal.name = "BayTerminal"
	bay_terminal.puzzles = [readback_puzzle]
	bay_terminal.boot_lines = [
		"HALCYON FACILITIES  -  CHARGING BAY 10",
		"Lockouts: lockouts. Read a new lockout back here to make it count.",
	]
	_policy_terminal(bay_terminal, "bay")
	# The night guard it took on Tuesday, in the corner behind the cradle. His copy of
	# the note is still in his hand.
	Greybox.box(geo, PlantFloor.at("night_guard"), Vector3(0.5, 0.3, 1.7), Color(0.12, 0.15, 0.25), "NightGuard")
	Greybox.box(geo, PlantFloor.at("night_guard_head"), Vector3(0.3, 0.25, 0.3), Color(0.55, 0.45, 0.4), "NightGuardHead")
	var his := Document.place(geo, PlantFloor.at("guards_warning"), PlantFloor.yaw("guards_warning"), "Sticky note", [{"text": WARNING, "hand": true}], true, "sticky")
	his.name = "GuardsWarning"
	his.clues = [{"case": "main_doors", "text": "On the dead guard in the bay: \"%s\"" % WARNING}]


func net_setup() -> void:
	custodian.crew = crew
	sync.replicate(custodian, custodian.sync_properties())


func apply_environment(env: Environment) -> void:
	env.ambient_light_energy = 0.07
	env.fog_density = 0.035


## The crew are all on 10's landing (the stairs from 18 brought them). Its door
## stays locked from the stairs: they come in by the way in (_through).
func start() -> void:
	maint.ensure_booted()
	controller.ensure_booted()
	bay_terminal.ensure_booted()
	for term in [design_terminal, cut_terminal, assembly_terminal, test_terminal]:
		term.ensure_booted()
	front_desk.ensure_booted()
	_show_lamps()
	if completed.get_connections().is_empty():
		completed.connect(_on_completed)


## Every machine: the whole crew is through the way in and in the hall. STAIR 1's
## door opens from the lobby now (the way home at the end), and the night on 10 starts.
func _through() -> void:
	stair_in.locked = false
	_todo("todo_arrive")
	# The PA's tape, then WARDEN, who still waits politely for it to finish (2.4).
	_warden(["l4_arrive_pa", "l4_arrive"], 0.5)


## The way in (passages v3, approved 2026-12-26): a gap in the landing's north wall,
## the panel in it (screwed, then jammed: WayInPanel), the frame between the
## stairwell's wall and the stub's, a spare screwdriver on landing 12 for a crew
## without one (it's 10's gear), and the trigger in the hall that starts the night.
func _build_way_in() -> void:
	var holder := Stairwell.of(stair_in)
	var gap := Stairwell.open_side(holder, 1, PlantFloor.WAY_IN_GAP.x, PlantFloor.WAY_IN_GAP.y, PlantFloor.WAY_IN_H)
	var mid := to_local(holder.global_transform * gap)
	var out := (global_basis.inverse() * (holder.global_basis * Vector3.LEFT)).normalized()  # onto the landing, in the level's space
	way_in = WayInPanel.make(self, self, mid, PlantFloor.WAY_IN_PANEL, out, 1)
	way_in.area_space = holder
	# Built into the stairwell's wall on purpose (the stairwell sweep lets them be).
	way_in.set_meta("stairwell_wall", true)
	way_in.leaf.set_meta("stairwell_wall", true)
	way_in.area = AABB(Vector3(-Stairwell.INNER, -0.6, Stairwell.LANDING_Z - 0.5), Vector3(2 * Stairwell.INNER, 2.6, -Stairwell.LANDING_Z + 0.3))
	# The stairwell's wall stands 0.1 m off the stub's: close the crack round the gap
	# (a sill, a head and two jambs). The leaf turns on the east jamb's edge.
	var d: Dictionary = PlantFloor.DOORWAYS.filter(func(x): return x.name == "stub_landing")[0]
	var z0: float = d.line[0]
	var z1 := (mid - out * 0.1).z  # the stairwell wall's face on the stub side
	var zc := (z0 + z1) / 2.0
	var deep := z1 - z0
	var west: float = d.at - d.width / 2.0 - 0.2
	var hinge_x := mid.x + PlantFloor.WAY_IN_PANEL.x / 2.0 + 0.04  # the open leaf's far face
	var east := STAIR_IN_AT.x  # the lobby's wall line
	var concrete := Color(0.5, 0.5, 0.48)
	var h: float = d.height
	Greybox.box(geo, Vector3((west + east) / 2.0, -0.1, zc), Vector3(east - west, 0.2, deep), concrete, "WayInFrame")
	Greybox.box(geo, Vector3((west + east) / 2.0, (h + 2.8) / 2.0, zc), Vector3(east - west, 2.8 - h, deep), concrete, "WayInFrame")
	Greybox.box(geo, Vector3(west + 0.1, h / 2.0, zc), Vector3(0.2, h, deep), concrete, "WayInFrame")
	Greybox.box(geo, Vector3((hinge_x + east) / 2.0, h / 2.0, zc), Vector3(east - hinge_x, h, deep), concrete, "WayInFrame")
	# The panel at the stub's other end is already off, lying on the hall's floor.
	Greybox.panel(geo, Vector3(-15.3, 0.023, 12.7), Vector3(PlantFloor.WAY_IN_PANEL.x, 0.04, PlantFloor.WAY_IN_PANEL.y), WayInPanel.COLOR).name = "WayInOffPanel"
	# The spare, by the wall on landing 12.
	way_in_spare = GearPickup.make(holder, "screwdriver", Vector3(-1.35, 0.0, -1.25), 35.0)
	way_in_spare.name = "Gear_way_in_spare"
	Stairwell.add_extra(holder, "12", way_in_spare)
	# The hall: once the whole crew is in it, they're through.
	var hall := PlantFloor.HALL
	through = Trigger.create(self, Vector3(hall.get_center().x, 1.5, hall.get_center().y), Vector3(hall.size.x, 3.0, hall.size.y))
	through.name = "WayInThrough"
	through.require_all = true
	through.entered.connect(func(_b): sync.event("_through"), CONNECT_ONE_SHOT)


## WARDEN's floor 10 lines and the PA's tapes, in order, with a pause between them
## (the announcement, then his own voice). Voice's drafts
## (script/drafts/level-4-warden-and-accident.md, Part 1): a line that isn't in
## VoiceLines yet is skipped, so they play as soon as Voice adds them.
func _warden(ids: Array, pause := 1.0) -> void:
	var first := true
	for id in ids:
		if VoiceLines.get_line(id).is_empty():
			continue
		if not first:
			await get_tree().create_timer(pause, false).timeout
			if not is_inside_tree():
				return
		first = false
		await hud.line(id)


# --- Terminals -------------------------------------------------------------------

func puzzles() -> Array:
	return [put_back_puzzle, reset_puzzle, check_puzzle, release_puzzle, guard_puzzle, platform_puzzle, staging_puzzle, login_puzzle, login_read_puzzle, main_doors_puzzle, lockout_puzzle, readback_puzzle, gantry_puzzle, entrance_puzzle, verify_puzzle]


## The floor's rule in front of every write (GuardedDB): no door writes before a
## contractor has logged in. (Read-only, after the lie, is the building's own:
## FacilityDB.read_only.)
func _guard(sql: String) -> String:
	if not FacilityDB.is_write(sql):
		return ""
	if not logged_in and sql.to_lower().contains("doors"):
		return TEXT.refused_readback if login_puzzle.solved else TEXT.refused_login
	return ""


func _on_query(sql: String, result: Dictionary, _ui: TerminalUI, which: String) -> void:
	var lower := sql.to_lower()
	var changed := int(result.get("changes", 0))
	if which == "maint":
		if not reset_puzzle.solved and reset_puzzle.matches(db, result):
			sync.event("_on_solved", ["reset"])
	elif which == "controller":
		if not login_puzzle.solved and login_puzzle.matches(db, result):
			sync.event("_on_solved", ["login"])
	# The read-backs are answered by pointing at the cell (case_answered): a query
	# that puts one on screen, at any terminal on the floor (the lockout's at the
	# bay's panel), only says so here.
	_note_listed(result, which, changed)
	_find_pieces(result)
	var at_desk := which == "desk" or which == "spare"  # Facilities' spare is a second front desk (S4)
	if at_desk:
		if not entrance_puzzle.solved and changed > 0 and entrance_puzzle.state_ok(db):
			sync.event("_on_solved", ["entrance"])
	# Any terminal: a breaker write lights the lamps (and, loose, cuts the Custodian's
	# power); a write that leaves main_doors open is the accident; one that logs the
	# bay's lockout starts its read-back clock.
	if changed > 0 and lower.contains("breakers"):
		sync.event("_breakers_changed")
	# The labs' tables: a job, a guard, the platform.
	if changed > 0 and lower.contains("job_tickets"):
		_jobs_written(changed, lower, which)
	if changed > 0 and lower.contains("machine_guards"):
		_guards_written(changed, which)
	if changed > 0 and lower.contains("work_platforms"):
		if not platform_puzzle.solved and platform_puzzle.matches(db, result):
			sync.event("_on_solved", ["lab_platform"])
		# The card's own example drives it to the paint booth's bay (U243).
		var rows := db.run_silent("SELECT bay FROM work_platforms WHERE id = '%s'" % labs.platform)
		_tip_if(not platform_puzzle.solved and rows.size() == 1 and int(rows[0]["bay"]) == int(labs.paint_bay), "paint_example", which)
		sync.event("_platform_changed")
	if changed > 0 and lower.contains("gantry"):
		if not gantry_puzzle.solved and gantry_puzzle.matches(db, result):
			sync.event("_on_solved", ["gantry"])
		sync.event("_gantry_changed")
	if changed > 0 and not accident and main_doors_puzzle.state_ok(db):
		sync.event("_on_solved", ["main_doors"])
	if changed > 0 and lower.contains("lockouts") and not sealed and lockout_until == 0 and _has_lockout():
		sync.event("_lockout_logged")
	# SYSOP's tips, each once: text only, and never the answer.
	_tip_if(which == "maint", "first", which)
	var is_update := lower.strip_edges().begins_with("update")
	var is_insert := lower.strip_edges().begins_with("insert")
	var on_breakers := is_update and lower.contains("breakers")
	_tip_if(on_breakers and changed == 0 and result.get("ok", false), "zero", which)
	_tip_if(on_breakers and changed > 1, "no_where", which)
	if on_breakers and changed > 1 and not tips_sent.has("all_circuits") and changed == int(db.run_silent("SELECT COUNT(*) AS n FROM breakers")[0]["n"]):
		sync.event("_all_circuits")
	_tip_if(on_breakers and changed == 1 and lower.contains("cb-03") and data.target != "CB-03", "example", which)
	_tip_if(which == "maint" and reset_puzzle.solved and not check_puzzle.solved and changed > 0, "verify", which)
	_tip_if(is_insert and lower.contains("contractor_log") and changed > 0 and not login_puzzle.solved and _ticket_in_wrong_column(), "order", which)
	_tip_if(is_insert and lower.contains("contractor_log") and changed > 0 and not login_puzzle.solved and _example_logged_twice(), "example_log", which)
	# A lockout under the circuit's name in place of its box's id (U46).
	_tip_if(is_insert and lower.contains("lockouts") and changed > 0 and not sealed and _lockout_by_circuit(), "circuit", which)
	# The lockup card's own example copied at the desk: another gate changed, not the front.
	_tip_if(at_desk and is_update and lower.contains("gates") and changed > 0 and not entrance_puzzle.state_ok(db), "dock", which)
	if is_update and changed > 0 and lower.contains(TerminalPolicy.TABLE):
		_policy_changed(changed, which)


## Every policy terminal on 10 and G: queries reach the floor's handler, and a
## failed one can earn a tip (U47). Each reads its own cap (terminal_policy).
func _policy_terminal(term: Terminal, which: String) -> void:
	term.policy = true
	term.reads_cap = true
	term.queried.connect(_on_query.bind(which))
	term.query_failed.connect(_on_failed.bind(which))


## A query failed at one of the floor's terminals (every machine that shows it).
## A lockout's VALUES a column short: SYSOP says which three to name (U47).
func _on_failed(sql: String, result: Dictionary, which: String) -> void:
	if not sync.is_host():
		return
	var lower := sql.to_lower()
	_tip_if(lower.strip_edges().begins_with("insert") and lower.contains("lockouts") and str(result.get("error", "")).contains("has 4 columns but 3 values"), "lockout_count", which)


## A lockout row that names a circuit (CHARGING BAY, say) where its box's id goes.
func _lockout_by_circuit() -> bool:
	return not db.run_silent("SELECT 1 FROM lockouts WHERE upper(trim(breaker)) IN (SELECT upper(circuit) FROM breakers)").is_empty()


## Host: an UPDATE changed terminal_policy. Each terminal raised past 20 for the
## first time shows more rows from now on; SYSOP says so once (U70, or U71 when no
## WHERE changed the lot), and whoever typed it has found the secret (U72).
func _policy_changed(changed: int, which: String) -> void:
	var over := {}
	for r in db.run_silent("SELECT terminal FROM %s WHERE max_rows > %d" % [TerminalPolicy.TABLE, TerminalPolicy.CAP]):
		over[str(r["terminal"])] = true
	var fresh := over.keys().filter(func(k): return not lifted.has(k))
	lifted = over
	if fresh.is_empty():
		return
	var every := int(db.run_silent("SELECT COUNT(*) AS n FROM %s" % TerminalPolicy.TABLE)[0]["n"])
	if changed > 1 and changed >= every:
		if not tips_sent.has("lifted_all"):
			sync.event("_tip", ["lifted_all", which, changed])
	else:
		_tip_if(true, "lifted", which)
	sync.unlock_for([_terminal(which).last_peer], LIFT_SECRET)


## This machine's screen now shows a read-back's answer (for the teaching walk:
## a first-time player who sees it there points at it).
func _note_listed(result: Dictionary, which: String, changed: int) -> void:
	if not result.get("ok", false) or changed > 0:
		return
	if reset_puzzle.solved and (check_puzzle.matches(db, result) or _reads_target_on(result)):
		check_listed = true
	if login_puzzle.solved and (login_read_puzzle.matches(db, result) or _reads_login(result)):
		login_listed = true
	if which == "bay" and lockout_until > 0 and readback_puzzle.matches(db, result):
		readback_listed = true
	if db.read_only and (verify_puzzle.matches(db, result) or _reads_entrance(result)):
		verify_listed = true


## A result that shows tonight's breaker or the bay's by its id, beside its circuit
## (or as the only row): the piece is found, as marking its tag finds it (U6, U42).
func _find_pieces(result: Dictionary) -> void:
	var rows: Array = result.get("rows", [])
	for row in rows:
		var id := str(row.get("id", ""))
		var circuit := str(row.get("circuit", ""))
		if id == data.target and (circuit == Level4Data.TARGET[0] or rows.size() == 1) and not Game.has_piece("power", "breaker"):
			sync.event("_piece", ["power", "breaker", "The breaker panel"])
		if id == data.bay_breaker and (circuit == Level4Data.DECOYS[0][0] or rows.size() == 1) and not Game.has_piece("seal", "breaker"):
			sync.event("_piece", ["seal", "breaker", "The breaker panel"])
		# Tonight's job, shown still in Design (or on its own): the labs' job piece.
		if id == labs.job and (str(row.get("stage", "")).strip_edges().to_upper() == "DESIGN" or rows.size() == 1) and not Game.has_piece("labs", "job"):
			sync.event("_piece", ["labs", "job", "The job ticket on Design's desk"])
		# The open guard, shown open (or on its own): the labs' guard piece.
		if id == labs.open_guard and (str(row.get("guard", "")) == "open" or rows.size() == 1) and not Game.has_piece("labs", "guard"):
			sync.event("_piece", ["labs", "guard", "The machine with its guard up"])


## Every machine: a piece of case `id` is found, from `from`.
func _piece(id: String, piece: String, from: String) -> void:
	Game.collect_piece(id, piece, from)


## A read of the panel that shows tonight's breaker on (the whole panel, say): that's
## reading it back, as much as a one-row SELECT is.
func _reads_target_on(result: Dictionary) -> bool:
	if not result.get("ok", false):
		return false
	for row in result.get("rows", []):
		if str(row.get("id", "")) == data.target and str(row.get("state", "")) == "on":
			return true
	return false


## SQL: the row's company is the crew's, by any name the log takes for it.
static func _company_is() -> String:
	return "lower(trim(company)) LIKE '%s%%'" % Level4Data.COMPANY_STARTS


## A read of the log that shows the crew's own row: the log-in read back.
func _reads_login(result: Dictionary) -> bool:
	if not result.get("ok", false):
		return false
	for row in result.get("rows", []):
		if str(row.get("job", "")).strip_edges().to_upper() == data.ticket and str(row.get("company", "")).strip_edges().to_lower().begins_with(Level4Data.COMPANY_STARTS):
			return true
	return false


## A read of the gates that shows the front doors' row with its unlocked column (the
## whole table, say): that's reading it back, as the whole panel was upstairs.
func _reads_entrance(result: Dictionary) -> bool:
	if not result.get("ok", false):
		return false
	for row in result.get("rows", []):
		if str(row.get("name", "")) == "main_entrance" and row.has("unlocked"):
			return true
	return false


## A ticket number in the log's company or time column: the values went in out of order.
func _ticket_in_wrong_column() -> bool:
	return not db.run_silent("SELECT 1 FROM contractor_log WHERE upper(company) = '%s' OR upper(time_in) = '%s'" % [data.ticket, data.ticket]).is_empty()


## The clipboard's example row copied as it reads: that contractor's job is in the log twice.
func _example_logged_twice() -> bool:
	var job: String = str(data.example_log[1]).to_upper()
	return int(db.run_silent("SELECT COUNT(*) AS n FROM contractor_log WHERE upper(trim(job)) = '%s'" % job)[0]["n"]) > 1


func _tip_if(when: bool, id: String, which: String) -> void:
	if when and not tips_sent.has(id):
		sync.event("_tip", [id, which])


## Every machine: a write changed every breaker on the floor (no WHERE). WARDEN notices.
func _all_circuits() -> void:
	if tips_sent.has("all_circuits"):
		return
	tips_sent["all_circuits"] = true
	_warden(["l4_all_circuits", "l4_all_circuits_tease"], 1.5)


## Every machine: a line from SYSOP on the screen the query was typed at (once per
## tip); `n`, when it's 0 or more, fills in the line's number.
func _tip(id: String, which: String, n := -1) -> void:
	if tips_sent.has(id):
		return
	tips_sent[id] = true
	var line: String = TEXT.get("tip_" + id, Level4Labs.TIPS.get("tip_" + id, ""))
	_terminal(which).print_line(TerminalUI.sysop(line % n if n >= 0 else line))


func _terminal(which: String) -> Terminal:
	return {"maint": maint, "controller": controller, "bay": bay_terminal, "desk": front_desk, "spare": g_spare,
		"design": design_terminal, "cut": cut_terminal, "assembly": assembly_terminal, "test": test_terminal}.get(which, controller)


## Every machine: a station's check passed.
func _on_solved(id: String) -> void:
	for p in puzzles():
		if p.id == id:
			p.solved = true
	match id:
		"reset":
			_restore_power()
			_power_step("check")
		"check":
			Game.open_case("power", CASES.power, ["breakers"])
			Game.solve_case("power", TEXT.power_done % data.target)
			# With the power back, the way on is through the labs.
			if not reached_demo:
				Game.open_case("labs", Level4Labs.CASE_TITLE, ["job_tickets"])
			_next_todo()
		"lab_release", "lab_guard", "lab_platform", "lab_staging":
			_lab_solved(id)
		"login":
			Game.open_case("login", CASES.login, ["contractor_log"])
			_login_step("login_read")
			_todo("todo_login_read")
			_warden(["l4_signed_in"])
		"login_read":
			logged_in = true
			Game.solve_case("login", TEXT.login_done % [data.company, data.ticket, data.time_in])
			hud.todo("")
			_deck_cart_power(true)  # the decks are for logged-in contractors (M3)
		"main_doors":
			_accident()
		"entrance":
			_lie()
		"verify":
			Game.solve_case("entrance", TEXT.entrance_done)
			hud.todo("")
			if sync.is_host():
				_end_after(lie_time * 2.0)


## Every machine: the work order has been read. The power case is open.
func _ask_power() -> void:
	Game.open_case("power", CASES.power, ["breakers"])
	if not power_back and not alarm:
		_todo("todo_power")


## Every machine: the contractor clipboard has been read. Our company and our job
## number are on our own work order, in the notebook (U22, U23).
func _ask_login() -> void:
	reached_demo = true  # the clipboard's by the controller, in the booth
	Game.open_case("login", CASES.login, ["contractor_log"])
	for case_id in ["login", "seal"]:
		for piece in ["company", "job"]:
			Game.collect_piece(case_id, piece, "Work order")
	if not logged_in and not alarm:
		_todo("todo_login_read" if login_puzzle.solved else "todo_login")


# --- The cases' steps (v0.10-floor-10.md, U1-U68) ------------------------------------

## The pieces this run's values make: tonight's breaker, the bay's, our company,
## our job and the clock's time.
func _breaker_piece() -> Dictionary:
	return {"id": "breaker", "label": "Tonight's breaker", "value": data.target, "task": "Find the id of the breaker the work order names", "where": "The breaker panel", "blank": "enter_breaker_id"}


func _bay_piece() -> Dictionary:
	return {"id": "breaker", "label": "The charging bay's breaker", "value": data.bay_breaker, "task": "Find the id of the breaker that feeds the charging bay", "where": "The breaker panel", "blank": "enter_breaker_id"}


func _company_piece() -> Dictionary:
	return {"id": "company", "label": "Our company", "value": data.company, "task": "Find our company's name as our work order prints it", "where": "The Work order tab in your notebook", "blank": "enter_company"}


func _job_piece() -> Dictionary:
	return {"id": "job", "label": "Our job number", "value": data.ticket, "task": "Find our own work order's number", "where": "The Work order tab in your notebook", "blank": "enter_job_number"}


func _time_piece() -> Dictionary:
	return {"id": "time", "label": "The time now", "value": data.time_in, "task": "Find the time to log in with", "where": "The clock over the control room's door", "blank": "enter_time"}


## Every machine: the power case's step. The reset is proved by the lamps; the
## read-back by pointing at tonight's breaker's state.
func _power_step(step: String) -> void:
	match step:
		"reset":
			Game.set_pieces("power", [BREAKERS_PIECE, STATE_PIECE, _breaker_piece()], RESET_QUERY, POWER_STEPS)
		"check":
			# Reset without the work order read: the read-back is still its case's.
			Game.open_case("power", TEXT.case_power, ["breakers"])
			Game.tick_step("power", "reset")
			Game.set_pieces("power", [BREAKERS_PIECE, _breaker_piece()], CHECK_QUERY, POWER_STEPS)
			Game.set_blank("power", CHECK_SLOT, NO_LINE, "on", {"column": "state", "values": ["on"], "rows": [{"id": data.target, "circuit": Level4Data.TARGET[0]}]})


## Every machine: the log-in case's step.
func _login_step(step: String) -> void:
	match step:
		"login":
			Game.set_pieces("login", [LOG_PIECE, _company_piece(), _job_piece(), _time_piece()], LOGIN_QUERY, LOGIN_STEPS)
		"login_read":
			Game.open_case("login", TEXT.case_login, ["contractor_log"])
			Game.tick_step("login", "login")
			Game.set_pieces("login", [LOG_PIECE], LOGIN_READ_QUERY, LOGIN_STEPS)
			Game.set_blank("login", LOGIN_SLOT, NO_LINE, data.ticket, {"column": "job", "values": [data.ticket]})


## Every machine: the seal case's step. Under pressure, the screen shows the bare
## shape (the case page keeps the pieces).
func _seal_step(step: String) -> void:
	match step:
		"lockout":
			var c: Dictionary = Game.case_info("seal")
			for st in c.get("steps", []):
				if st.id == "lockout":
					st.done = false  # it lapsed: log it again
			Game.set_pieces("seal", [LOCKOUTS_PIECE, _bay_piece(), _company_piece(), _job_piece()], LOCKOUT_QUERY, SEAL_STEPS)
			Game.set_assemble("seal", false)
		"readback":
			Game.tick_step("seal", "lockout")
			Game.set_pieces("seal", [LOCKOUTS_PIECE, _bay_piece()], READBACK_QUERY, SEAL_STEPS)
			Game.set_blank("seal", READBACK_SLOT, NO_LINE, data.bay_breaker, {"column": "breaker", "values": [data.bay_breaker]})


## Every machine: the front doors' case's step, under the Custodian: bare shapes.
func _entrance_step(step: String) -> void:
	match step:
		"entrance":
			Game.set_pieces("entrance", [GATES_PIECE, GATE_PIECE], ENTRANCE_QUERY, ENTRANCE_STEPS)
			Game.set_assemble("entrance", false)
		"verify":
			Game.tick_step("entrance", "entrance")
			Game.set_pieces("entrance", [GATES_PIECE, GATE_PIECE], VERIFY_QUERY, ENTRANCE_STEPS)
			Game.set_blank("entrance", VERIFY_SLOT, NO_LINE, "0", {"column": "unlocked", "values": ["0"], "rows": [{"name": "main_entrance"}]})


## Every machine: someone read the lockout card. Once the stair door has let go
## after the lockdown, it opens the seal case; until then its line waits (M2).
func _lockout_card_read() -> void:
	lockout_card_read = true
	if stairs_released:
		_open_seal()


## Every machine: the stair door let go after the lockdown announcement (M2).
func _stairs_released() -> void:
	stairs_released = true
	if lockout_card_read:
		_open_seal()


func _open_seal() -> void:
	Game.open_case("seal", CASES.seal, ["lockouts", "breakers"])


# --- Pointing at cells ------------------------------------------------------------

## Game.cell_rule: a cell that matches a floor 10 slot still counts only if
## it's this one's. A read-back that names no breaker (or gate) counts in a
## result of one row; the lockout's, only at the bay's panel while it waits, in
## our own row; the log-in's, in our own row.
func _cell_counts(case_id: String, f: Dictionary) -> bool:
	var shown := _shown(f.row)
	match case_id:
		"power":
			return shown.has("id") or shown.has("circuit") or _one_row(str(f.query))
		"login":
			return not shown.has("company") or shown.company.begins_with(Level4Data.COMPANY_STARTS)
		"seal":
			return is_instance_valid(terminal_ui) and terminal_ui.terminal == bay_terminal and lockout_until > 0 and not sealed \
				and (not shown.has("company") or shown.company.begins_with(Level4Data.COMPANY_STARTS)) and (not shown.has("job") or shown.job == data.ticket.to_lower())
		"entrance":
			return db.read_only and (shown.has("name") or _one_row(str(f.query)))
	return true


## A result row's cells, column -> value, both lower case (NULL as "null").
static func _shown(row: Dictionary) -> Dictionary:
	var out := {}
	for k in row:
		out[str(k).to_lower()] = ("NULL" if row[k] == null else str(row[k])).strip_edges().to_lower()
	return out


## Does `query` read back exactly one row?
func _one_row(query: String) -> bool:
	if query == "" or FacilityDB.is_write(query):
		return false
	var res := db.execute(query)
	return res.get("ok", false) and res.rows.size() == 1


## This player pointed at a cell that answers one of the floor's slots: tell the host.
func _on_answer_found(id: String) -> void:
	match id:
		"power":
			sync.report_answer("power@check")
		"login":
			sync.report_answer("login@login_read")
		"seal":
			sync.report_answer("seal@readback")
		"entrance":
			sync.report_answer("entrance@verify")


## Every machine: a crewmate's answer goes in everyone's slot, if it's still the
## step it answers.
func _crew_answered(id: String, peer: int) -> void:
	var case_id := id.get_slice("@", 0)
	var step := id.get_slice("@", 1)
	var now := {"power": "check" if reset_puzzle.solved and not check_puzzle.solved else "",
		"login": "login_read" if login_puzzle.solved and not login_read_puzzle.solved else "",
		"seal": "readback" if lockout_until > 0 and not sealed else "",
		"entrance": "verify" if db.read_only and not verify_puzzle.solved else ""}
	if id.contains("@") and now.get(case_id, "") != step:
		return
	super._crew_answered(case_id, peer)


## Host: a player put a read-back's answer in its slot.
func case_answered(answer: String, _peer: int) -> void:
	match answer:
		"power@check":
			if reset_puzzle.solved and not check_puzzle.solved:
				sync.event("_on_solved", ["check"])
		"login@login_read":
			if login_puzzle.solved and not login_read_puzzle.solved:
				sync.event("_on_solved", ["login_read"])
		"seal@readback":
			if lockout_until > 0 and not sealed and _has_lockout():
				sync.event("_seal")
		"entrance@verify":
			if entrance_puzzle.solved and db.read_only and not verify_puzzle.solved:
				sync.event("_on_solved", ["verify"])


## This player pointed at a cell that answers no slot: if it's in a row the slot is
## about, a pencil line under the blank says why (this player's notebook only).
func _on_cell_missed(column: String, value: String, row: Dictionary) -> void:
	var shown := _shown(row)
	var col := column.to_lower()
	if not shown.has(col):
		shown[col] = value.strip_edges().to_lower()
	var target: String = str(data.target).to_lower()
	if _open_unsolved("power") and reset_puzzle.solved and not rows_like("breakers", shown).is_empty():
		var named := shown.has("id") or shown.has("circuit")
		var ours: bool = shown.get("id", target) == target and shown.get("circuit", Level4Data.TARGET[0].to_lower()) == Level4Data.TARGET[0].to_lower()
		var note := CHECK_MISS
		if col == "state" and named and not ours:
			note = CHECK_OTHER
		elif col == "state" and not named:
			note = CHECK_WHOSE
		elif named and ours:
			note = CHECK_ROW
		Game.blank_miss("power", note)
	if _open_unsolved("login") and login_puzzle.solved and not rows_like("contractor_log", shown).is_empty():
		var note := LOGIN_MISS
		if shown.has("company") and not shown.company.begins_with(Level4Data.COMPANY_STARTS):
			note = LOGIN_OTHER
		elif shown.has("company") and col != "job":
			note = LOGIN_ROW
		Game.blank_miss("login", note)
	if _open_unsolved("seal") and not Game.case_info("seal").get("blank", {}).is_empty() and _is_lockout_row(shown):
		var note := READBACK_MISS
		var crews: bool = shown.get("breaker", "") == data.bay_breaker.to_lower() or shown.get("company", "").begins_with(Level4Data.COMPANY_STARTS)
		if shown.get("company", "").begins_with("coastline"):
			note = READBACK_COASTLINE
		elif crews and col == "breaker" and lockout_until == 0:
			note = READBACK_LATE
		elif crews and col == "breaker" and not (is_instance_valid(terminal_ui) and terminal_ui.terminal == bay_terminal):
			note = READBACK_ELSEWHERE
		Game.blank_miss("seal", note)
	if _open_unsolved("entrance") and db.read_only and not rows_like("gates", shown).is_empty():
		var note := VERIFY_MISS
		if shown.has("name") and shown.name != "main_entrance":
			note = VERIFY_OTHER
		elif shown.has("name") and col != "unlocked":
			note = VERIFY_ROW
		Game.blank_miss("entrance", note)


## Is `shown` a row of the lockout log: its columns are the log's, with a breaker
## or a company? (A lapsed lockout's row is out of the table, but still on screen.)
func _is_lockout_row(shown: Dictionary) -> bool:
	var cols := ["breaker", "company", "job", "read_back"]
	return shown.keys().all(func(k): return cols.has(k)) and (shown.has("breaker") or shown.has("company"))


func _open_unsolved(id: String) -> bool:
	var c: Dictionary = Game.case_info(id)
	return c.get("open", false) and not c.get("solved", false)


## The rows of `table` that a result row showing `shown` (column -> value, lower
## case) could be: every shown column is the table's and holds that value. [] if a
## shown column isn't the table's.
func rows_like(table: String, shown: Dictionary) -> Array:
	if not db.table_names().has(table):
		return []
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
			if ("NULL" if v == null else str(v)).strip_edges().to_lower() != str(shown[k]):
				return false
		return true)


## Every machine: a paper brings back its chapter of Easy SQL, into the crew's book
## (once per run). Nothing stops: the Custodian keeps going.
func _book_huddle(id: String) -> void:
	await Huddle.of(self).run(id, Huddle.REMEMBERED)


# --- The ground floor ------------------------------------------------------------------

## The spare terminal on Facilities' counter, where Level 0's stood, with the parts
## the crew fitted then (none, on a floor nobody has been through). It's off for
## the night like every terminal nobody is using: plugged in and switched on, it's
## a second front desk under the same policy (no row in terminal_policy: the
## default cap), with the desk's own two puzzles. Its keyboard and cord lie where
## this run put them until GroundCarry says they were taken.
func _build_g_spare() -> void:
	var was: Dictionary = get_node("/root/Game").ground
	g_spare = Terminal.spawn(g_geo, GroundFloor.SPARE_TERMINAL, 180, "FACILITIES", db, terminal_ui)
	g_spare.name = "SpareTerminal"
	g_spare.boot_lines = [
		"HALCYON DATA SYSTEMS  -  WARDEN v3.1  -  FACILITIES",
		"Night lockup: gates.",
	]
	# The same puzzles, not copies: one hint ladder each, whichever screen asks.
	g_spare.puzzles = front_desk.puzzles
	_policy_terminal(g_spare, "spare")
	var wants: Array = ["power"]
	for part in was.get("spare", ["power_cord", "keyboard"]):
		if not wants.has(part):
			wants.append(part)
	g_spare_rig = TerminalRig.attach(g_spare, wants)
	g_spare_keyboard = GearPickup.place(g_root, "keyboard", GroundFloor.SPARE_KEYBOARDS, "g_keyboard")
	g_spare_keyboard.name = "Gear_G-g_keyboard"
	g_spare_cord = GearPickup.place(g_root, "power_cord", GroundFloor.SPARE_CORDS, "g_power_cord")
	g_spare_cord.name = "Gear_G-g_power_cord"


## The ground floor as Level 0 built it, where Level 0 stands: the lift hall by STAIR 1,
## the corridor and the lobby with its front doors (and, after hours, the night grille).
func _build_ground() -> void:
	var at := Transform3D(Basis(), G_OFFSET)
	if world:
		at = global_transform.affine_inverse() * world.ROUTE[0].at
	g_root = Node3D.new()
	g_root.name = "Ground"
	g_root.transform = at
	add_child(g_root)
	g_geo = Node3D.new()
	g_geo.name = "GroundGeometry"
	g_geo.transform = at
	geo.add_child(g_geo)
	# The same rooms Level 0 built: the lobby the crew walked in through.
	GroundFloor.build(g_geo)
	for room in GroundFloor.shut_rooms():
		shut_rooms.append(g_geo.transform * room)
	Greybox.label(g_geo, Vector3(GroundFloor.mid(GroundFloor.LIFT_HALL).x, 2.75, GroundFloor.LIFT_HALL.position.y + 0.12), "G   LOBBY", 56, Color(0.75, 0.75, 0.7))
	g_stair = Stairwell.build(g_root, g_geo, G_STAIR_AT, 180.0, "G", "STAIR 1", 0)
	g_stair.name = "Door_STAIR-G"
	# The lift's doors, shut for the night.
	Greybox.box(g_geo, GroundFloor.LIFT_AT + Vector3(0, Elevator.DOOR_H / 2.0, 0), Vector3(0.12, Elevator.DOOR_H, Elevator.DOORWAY), Color(0.55, 0.56, 0.58), "LiftDoors")
	# The ordinary doors, as on Level 0; the one into the lift hall stands open.
	var g_doors := GroundFloor.doors(g_root, "G-")
	g_vents = GroundVents.fit(g_root, "G-", {"LOBBY LIGHTS": "G-LOBBY", "HALL LIGHTS": "G-HALL"})
	g_dock = GroundDock.fit(g_root, "G-")
	g_cameras = GroundCameras.fit(g_root, "G-")
	g_keys = GroundKeys.fit(g_root, g_doors, "G-")
	g_finds = GroundFinds.fit(g_root, "G-")
	g_badge_cam = GroundBadgeCam.fit(g_root, "G-")
	g_papers = GroundPapers.fit(g_geo, g_doors)
	g_vending = Interactable.create(g_geo, GroundFloor.VENDING_AT + Vector3(0, 0.1, -GroundFloor.VENDING_SIZE.z / 2.0 - 0.03), Vector3(0.6, 0.6, 0.06), "Buy a coffee", Color.WHITE, false)
	g_vending.name = "G-Vending"
	g_vending.used.connect(_on_g_vending)
	g_parcel_scale = GroundScale.fit(g_root)
	g_airplane = GroundAirplane.fit(g_root, "G-")
	g_cable_run = GroundFloor.cable_anchor(g_geo)
	g_doors["LOBBY-HALL-END"].set_open.call_deferred(true, true)
	rourke_was_here = get_node("/root/Game").rourke_fate != "killed"
	if rourke_was_here:
		for id in ["FACILITIES", "FACILITIES-MANAGER"]:
			g_doors[id].locked = false
			g_doors[id].set_open.call_deferred(true, true)
	# Something hunts on this floor now: the stalls and the guard's locker are places
	# to hide, and the extinguishers come off the wall.
	g_hides = GroundFloor.hides(g_root, GroundFloor.stall_doors(g_root))
	g_extinguishers = GroundFloor.extinguishers(g_root)
	var hall_shutter := GroundFloor.hall_shutter(g_root)
	g_shutter = hall_shutter[0]
	g_shutter_gears = hall_shutter[1]
	# The front doors, and the night grille down behind the glass.
	front_doors = GroundFloor.front_doors(g_root, "G-FRONT")
	Greybox.box(g_geo, G_FRONT_AT + Vector3(0, 0, 0.25), Vector3(3.4, 2.7, 0.05), Color(0.2, 0.2, 0.22), "NightGrille")
	# The front desk's terminal, where Level 0's was, and the night lockup card.
	front_desk = Terminal.spawn(g_geo, G_DESK_AT + Vector3(1.5, 1.1, 0), 0, "FRONT DESK", db, terminal_ui)
	front_desk.name = "FrontDeskTerminal"
	front_desk.puzzles = [entrance_puzzle, verify_puzzle]
	front_desk.boot_lines = [
		"HALCYON DATA SYSTEMS  -  FRONT DESK",
		"Night lockup: gates.",
	]
	# On the way in Rourke was the crew's escort; on the way back it's under the policy.
	_policy_terminal(front_desk, "desk")
	_build_g_spare()
	var card := Document.place(g_geo, G_DESK_AT + Vector3(0.6, 1.102, 0.15), 0, "Night lockup card", GATES_CARD, true, "laminated", Vector2(0.24, 0.3))
	card.clues = [{"case": "entrance", "opens": TEXT.case_entrance, "tables": ["gates"], "text": "The night lockup card: the front doors are main_entrance in gates. 1 = open."}]
	card.pieces = [{"case": "entrance", "piece": "table", "text": "gates", "kind": "table"}, {"case": "entrance", "piece": "gate", "text": "main_entrance", "kind": "value"}]
	# Beside the night lockup card, the policy card (P5); on the monitor's bezel, N.F.'s note (W5).
	TerminalPolicy.place_card(g_geo, G_DESK_AT + Vector3(0.25, 1.102, 0.15), 0, true).name = "PolicyCard"
	Document.place(g_geo, G_DESK_AT + Vector3(1.22, 1.22, 0.02), 0, "Sticky note", W5.map(func(l): return {"text": l, "hand": true}), false, "sticky").name = "BezelNote"
	# After hours: every other fitting is on along the crew's way out (the lift hall,
	# the hall, the lobby), and the rest of the floor is lit low.
	var way_out := {"lobby": "G-LOBBY", "hall": "G-HALL", "elevators": "G-LIFTS"}
	var nth := {}
	for l in GroundFloor.LIGHTS:
		if way_out.has(l[0]):
			nth[l[0]] = nth.get(l[0], 0) + 1
			if nth[l[0]] % 2 == 1:
				add_light(way_out[l[0]], g_geo.transform * l[1], l[2], 0.8)
		else:
			add_light("G-" + str(l[0]).to_upper(), g_geo.transform * l[1], l[2], l[3] * 0.5)


# --- The gantry arm -------------------------------------------------------------------

func _build_gantry() -> void:
	# The rail along the demonstration room's ceiling, the bays' plates on the booth's
	# wall under it.
	Greybox.box(geo, PlantFloor.GANTRY_RAIL, Vector3(PlantFloor.GANTRY_RAIL_LEN, 0.2, 0.35), Color(0.5, 0.45, 0.2), "GantryRail")
	for bay in range(1, 5):
		Greybox.label(geo, Vector3(_bay_x(bay), PlantFloor.GANTRY_PLATE_Y, PlantFloor.GANTRY_WALL_Z), "BAY %d" % bay, 40, Color(0.9, 0.75, 0.1), 0)
	var park_x := _bay_x(data.park_bay)
	var lines := GANTRY_CARD.duplicate()
	lines[2] = GANTRY_CARD[2] % [data.park_bay, data.hatch_bay]
	var card := Document.place(geo, Vector3(park_x + (1.2 if park_x < PlantFloor.GANTRY_RAIL.x else -1.2), 1.6, PlantFloor.GANTRY_WALL_Z), 180, "Gantry card", lines, false, "laminated", Vector2(0.3, 0.24))
	card.read_by.connect(func(_p): sync.event("_book_huddle", ["easy_sql_update"]))  # its UPDATE may be the first one read
	# The carriage: a platform hung from the rail, with a mast to climb on its open side.
	gantry = AnimatableBody3D.new()
	gantry.name = "Gantry"
	gantry.sync_to_physics = true
	gantry.position = Vector3(park_x, GANTRY_LOW, GANTRY_Z)
	add_child(gantry)
	var deck := Vector3(1.2, 0.2, 1.2)
	var mesh := MeshInstance3D.new()
	var bm := Greybox.box_mesh(deck)
	mesh.mesh = bm
	mesh.position.y = -deck.y / 2
	mesh.material_override = Greybox.mat(Color(0.75, 0.6, 0.15), 0.0, 0.6)
	gantry.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = deck
	shape.shape = bs
	shape.position.y = -deck.y / 2
	gantry.add_child(shape)
	var hanger := MeshInstance3D.new()
	var hm := Greybox.box_mesh(Vector3(0.12, 6.0, 0.12))
	hanger.mesh = hm
	hanger.position = Vector3(-0.5, 3.0, -0.5)
	hanger.material_override = Greybox.mat(Color(0.3, 0.3, 0.32))
	gantry.add_child(hanger)
	gantry_mast = Traversal.climbable(gantry, Vector3(0, -GANTRY_HIGH, deck.z / 2), Vector3(0, 0, deck.z / 2), Vector3(0, 0, 1), 0.6)
	gantry_mast.name = "GantryMast"
	# The panel, latched shut until the carriage docks under it (not a doors row: it's
	# the gantry's own service hatch).
	hatch = Door.create(self, "PLANT-HATCH", HATCH_AT, HATCH_SIZE, Color(0.4, 0.42, 0.45))
	Greybox.label(geo, HATCH_AT + Vector3(0, HATCH_SIZE.y / 2 + 0.2, 0.12), "ACCESS PANEL", 24, Color(0.85, 0.85, 0.8), 0)
	gantry_at = {"bay": data.park_bay, "raised": 0}
	_place_gantry(gantry.position)


## Level-space x of a bay: numbered from the west end or the east, as the card says.
func _bay_x(bay: int) -> float:
	return GANTRY_X[bay - 1] if data.park_bay == 1 else GANTRY_X[4 - bay]


func _place_gantry(at: Vector3) -> void:
	gantry.position = at
	# The mast's line, in world space, for whoever climbs it.
	gantry_mast.a = gantry.global_transform * Vector3(0, -at.y, 0.6)
	gantry_mast.b = gantry.global_transform * Vector3(0, 0, 0.6)


## GuardedDB's check after a write: the gantry's own controller refuses what it can't
## do, and the write is rolled back. It goes by where the arm really is.
func _write_check() -> String:
	if on_ground and db.run_silent("SELECT 1 FROM gates WHERE name = 'main_entrance'").is_empty():
		return TEXT.gates_fixed
	var refused := _gantry_check()
	if refused != "":
		return refused
	return Level4Labs.platform_refusal(db, labs, platform_at)


func _gantry_check() -> String:
	var rows := db.run_silent("SELECT bay, raised FROM gantry WHERE id = 'GA-1'")
	if rows.size() != 1:
		return TEXT.gantry_bolted
	var bay = rows[0]["bay"]
	var raised = rows[0]["raised"]
	if typeof(bay) != TYPE_INT or typeof(raised) != TYPE_INT or bay < 1 or bay > 4 or raised < 0 or raised > 1:
		return TEXT.gantry_no_bay
	if int(gantry_at.raised) == 1 and bay != int(gantry_at.bay):
		return TEXT.gantry_interlock
	return ""


## Every machine: the gantry's row changed. It travels first, then lifts (or lowers
## first, then stays: it can't travel raised). Docked at the panel's bay, it unlatches.
func _gantry_changed() -> void:
	var rows := db.run_silent("SELECT bay, raised FROM gantry WHERE id = 'GA-1'")
	if rows.is_empty():
		return
	var bay := int(rows[0]["bay"])
	var raised := int(rows[0]["raised"])
	if bay == int(gantry_at.bay) and raised == int(gantry_at.raised):
		return
	gantry_at = {"bay": bay, "raised": raised}
	if _gantry_tween:
		_gantry_tween.kill()
	_gantry_tween = create_tween()
	_gantry_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var from := gantry.position
	var over := Vector3(_bay_x(bay), from.y, GANTRY_Z)
	var to := Vector3(over.x, GANTRY_HIGH if raised == 1 else GANTRY_LOW, GANTRY_Z)
	if hatch.is_open and bay != data.hatch_bay:
		hatch.set_open(false)
		hud.notice(TEXT.gantry_undocks, 3.0)
	hud.notice(TEXT.gantry_moves, 3.0)
	if not over.is_equal_approx(from):
		_gantry_tween.tween_method(_place_gantry, from, over, maxf(0.5, from.distance_to(over) / 1.5))
	if not to.is_equal_approx(over):
		_gantry_tween.tween_method(_place_gantry, over, to, maxf(0.5, over.distance_to(to) / 1.0))
	_gantry_tween.tween_callback(_gantry_arrived.bind(bay))


func _gantry_arrived(bay: int) -> void:
	if bay == data.hatch_bay and not hatch.is_open:
		hatch.set_open(true)
		hud.notice(TEXT.gantry_docks, 4.0)


## Every machine: someone inside the control room pulled its door's manual release.
func _manual_release() -> void:
	if not ctrl_door.is_open:
		ctrl_door.set_open(true)
		gantry_puzzle.solved = true
		hud.notice(TEXT.released, 3.0)


# --- The labs: Design, the cut shop, assembly and the test cell (Level4Labs) -----------

func _build_labs() -> void:
	# The bosses' door off the lobby: shut all night (its row's actuator has a fault).
	exec_door = add_door("EXEC-10", PlantFloor.EXEC_DOOR_AT, PlantFloor.EXEC_DOOR_SIZE)
	# 1 Design: the job ticket on the desk by its terminal, the drawing pinned over the
	# drafting board beside it.
	Greybox.box(geo, PlantFloor.at("design_desk"), Vector3(1.6, 1.0, 0.7), Color(0.4, 0.38, 0.34), "DesignDesk")
	design_terminal = _lab_terminal("design", "design_terminal", [release_puzzle, staging_puzzle])
	var ticket := Document.place(geo, PlantFloor.at("job_ticket"), PlantFloor.yaw("job_ticket"), "Job ticket", Level4Labs.job_ticket(labs), true)
	ticket.pieces = [{"case": "labs", "piece": "table", "text": "job_tickets", "kind": "table"}, {"case": "labs", "piece": "job", "text": labs.job, "kind": "value"}]
	ticket.read_by.connect(func(_p): sync.event("_ask_labs"))
	Greybox.box(geo, PlantFloor.at("drafting_board"), Vector3(1.2, 0.9, 0.8), Color(0.5, 0.48, 0.42), "DraftingBoard")
	Document.place(geo, PlantFloor.at("drawing"), PlantFloor.yaw("drawing"), "Drawing", Level4Labs.drawing(labs), false, "paper", Vector2(0.42, 0.3))
	# 2 The cut shop: its saws along the north wall, each guard's id on its plate; the
	# interlock sheet by the door to assembly and the foreman's desk beside it.
	for i in Level4Labs.MACHINES.size():
		var g: Array = labs.guards[i]
		var at := Vector3(PlantFloor.SAW_X[i], 0.5, PlantFloor.SAW_Z)
		Greybox.box(geo, at, Vector3(1.6, 1.0, 1.2), Color(0.42, 0.45, 0.4), "SawBase")
		Greybox.label(geo, at + Vector3(0, 0.15, 0.611), str(g[0]), 32, Color(0.95, 0.95, 0.9), 0).name = "SawPlate"
		# Its guard, over the blade: down when it's closed, swung up when it's open
		# (it follows the table; nothing to stand on).
		var guard := MeshInstance3D.new()
		guard.name = "SawGuard"
		guard.mesh = Greybox.box_mesh(Vector3(0.9, 0.4, 0.7))
		guard.material_override = Greybox.mat(Color(0.95, 0.6, 0.1))
		add_child(guard)
		guards[str(g[0])] = guard
	_show_guards()
	Document.place(geo, PlantFloor.at("interlock_sheet"), PlantFloor.yaw("interlock_sheet"), "Interlock sheet", Level4Labs.INTERLOCK_SHEET, false, "laminated", Vector2(0.3, 0.24))
	Greybox.box(geo, PlantFloor.at("foreman_desk"), Vector3(0.7, 1.0, 1.4), Color(0.4, 0.38, 0.34), "ForemanDesk")
	cut_terminal = _lab_terminal("cut", "cut_terminal", [guard_puzzle])
	Document.place(geo, PlantFloor.at("override_log"), PlantFloor.yaw("override_log"), "Override log", Level4Labs.override_log(labs), true, "clipboard")
	# 3 Assembly: its terminal, the platform card over the track's north end, and the
	# platform itself.
	Greybox.box(geo, PlantFloor.at("assembly_desk"), Vector3(1.2, 1.0, 0.7), Color(0.4, 0.38, 0.34), "AssemblyDesk")
	assembly_terminal = _lab_terminal("assembly", "assembly_terminal", [platform_puzzle])
	var card := Document.place(geo, PlantFloor.at("platform_card"), PlantFloor.yaw("platform_card"), "Platform card", Level4Labs.platform_card(labs), false, "laminated", Vector2(0.3, 0.24))
	card.read_by.connect(func(_p): sync.event("_piece", ["labs", "bay", "The work platform card"]))
	_build_platform()
	# 4 The test cell: the gallery behind the high door and its stair down, the
	# terminal by the door into the bay, the release card and the run log beside it.
	_build_gallery()
	Greybox.box(geo, PlantFloor.at("test_desk"), Vector3(0.7, 1.0, 1.2), Color(0.4, 0.38, 0.34), "TestDesk")
	test_terminal = _lab_terminal("test", "test_terminal", [staging_puzzle])
	var release_card := Document.place(geo, PlantFloor.at("release_card"), PlantFloor.yaw("release_card"), "Release card", Level4Labs.RELEASE_CARD, false, "laminated", Vector2(0.3, 0.2))
	release_card.read_by.connect(func(_p): sync.event("_piece", ["labs", "stage", "The release card by the bay door"]))
	Document.place(geo, PlantFloor.at("run_log"), PlantFloor.yaw("run_log"), "Run log", Level4Labs.run_log(labs), false, "paper", Vector2(0.3, 0.24))
	# Through the high door (on the gallery), and into the demonstration room: the
	# next task each time.
	var g0: Array = PlantFloor.GALLERY
	var through := Trigger.create(self, Vector3((g0[0] + g0[2]) / 2.0, PlantFloor.HIGH_SILL + 1.0, (g0[1] + g0[3]) / 2.0), Vector3(g0[2] - g0[0], 2.0, g0[3] - g0[1]))
	through.entered.connect(func(_b): sync.event("_through_high_door"))
	var demo := Trigger.create(self, Vector3(25, 1.5, 9), Vector3(13.6, 3.0, 21.6))
	demo.entered.connect(func(_b): sync.event("_reached_demo"))


## A lab's terminal, under the policy, on the floor's own cap (not a terminal_policy row).
func _lab_terminal(which: String, place: String, stations: Array) -> Terminal:
	var term := Terminal.spawn(geo, PlantFloor.at(place), PlantFloor.yaw(place), Level4Labs.TERMINALS[which], db, terminal_ui)
	term.name = which.capitalize() + "Terminal"
	term.puzzles = stations
	_policy_terminal(term, which)
	term.reads_cap = false
	return term


## The test cell's gallery at the high door's sill, railed, with its stair down along
## the west wall: visible treads, and one hidden ramp under them to walk on.
func _build_gallery() -> void:
	var g: Array = PlantFloor.GALLERY
	var top := PlantFloor.HIGH_SILL
	var grey := Color(0.4, 0.42, 0.44)
	Greybox.box(geo, Vector3((g[0] + g[2]) / 2.0, top - 0.1, (g[1] + g[3]) / 2.0), Vector3(g[2] - g[0], 0.2, g[3] - g[1]), grey, "GalleryDeck")
	var s: Array = PlantFloor.GALLERY_STAIR
	# The rails: along the open east and south edges, and the north edge past the stair.
	var rail := Color(0.85, 0.7, 0.15)
	Greybox.box(geo, Vector3(g[2] - 0.025, top + 0.5, (g[1] + g[3]) / 2.0), Vector3(0.05, 1.0, g[3] - g[1]), rail, "GalleryRail")
	Greybox.box(geo, Vector3((g[0] + g[2] - 0.05) / 2.0, top + 0.5, g[3] - 0.025), Vector3(g[2] - g[0] - 0.05, 1.0, 0.05), rail, "GalleryRail")
	Greybox.box(geo, Vector3((s[2] + g[2] - 0.05) / 2.0, top + 0.5, g[1] + 0.025), Vector3(g[2] - s[2] - 0.05, 1.0, 0.05), rail, "GalleryRail")
	# Clear of the skirting along the wall's foot.
	var x0: float = s[0] + 0.04
	var width: float = s[2] - x0
	var run: float = s[3] - s[1]
	var risers := 19
	for i in risers - 1:
		var tread_top := top * float(i + 1) / risers
		var z: float = s[1] + run * (1.0 - (i + 0.5) / risers)
		var deep := minf(0.4, tread_top)  # the lowest stop on the floor, not in it
		var tread := Greybox.box(geo, Vector3(x0 + width / 2.0, tread_top - deep / 2.0, z), Vector3(width, deep, run / risers), grey.darkened(0.15), "GalleryStair")
		for c in tread.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = true
	var foot := Vector3(x0 + width / 2.0, 0.0, s[1])
	var head := Vector3(x0 + width / 2.0, top, s[3])
	var along := (head - foot).normalized()
	var up := along.cross(Vector3.RIGHT)
	if up.y < 0.0:
		up = -up
	var ramp := StaticBody3D.new()
	ramp.name = "GalleryStairRamp"
	ramp.transform = Transform3D(Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)), (foot + head) / 2.0 - up * 0.05)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.1, foot.distance_to(head))
	shape.shape = box
	ramp.add_child(shape)
	geo.add_child(ramp, true)


## Assembly's work platform: a deck on a lifting column, on its track along the east
## wall. Lowered, it's under a step; raised, it's flush with the high door's sill.
func _build_platform() -> void:
	work_platform = AnimatableBody3D.new()
	work_platform.name = "WorkPlatform"
	work_platform.sync_to_physics = true
	platform_at = {"bay": labs.park, "raised": 0}
	work_platform.position = _platform_spot(labs.park, 0)
	add_child(work_platform)
	var deck: Vector3 = PlantFloor.PLATFORM_DECK
	var mesh := MeshInstance3D.new()
	mesh.name = "PlatformDeck"
	mesh.mesh = Greybox.box_mesh(deck)
	mesh.position.y = -deck.y / 2
	mesh.material_override = Greybox.mat(Color(0.85, 0.65, 0.15), 0.0, 0.6)
	work_platform.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = deck
	shape.shape = bs
	shape.position.y = -deck.y / 2
	work_platform.add_child(shape)
	platform_column = MeshInstance3D.new()
	platform_column.name = "PlatformColumn"
	platform_column.mesh = Greybox.box_mesh(Vector3(0.5, 1.0, 0.5))
	platform_column.material_override = Greybox.mat(Color(0.3, 0.3, 0.32))
	work_platform.add_child(platform_column)
	_place_platform(work_platform.position)


## Where the platform's deck top is, at `bay`, lowered or raised.
func _platform_spot(bay: int, raised: int) -> Vector3:
	return Vector3(PlantFloor.PLATFORM_X, PlantFloor.PLATFORM_HIGH if raised == 1 else PlantFloor.PLATFORM_LOW, PlantFloor.PLATFORM_Z[Level4Labs.bay_index(labs, bay)])


func _place_platform(at: Vector3) -> void:
	work_platform.position = at
	# The column reaches from the floor to the deck's underside.
	var under := maxf(at.y - PlantFloor.PLATFORM_DECK.y - 0.01, 0.01)
	platform_column.scale = Vector3(1, under, 1)
	platform_column.position = Vector3(0, -PlantFloor.PLATFORM_DECK.y - under / 2.0 - 0.005, 0)


## Every machine: the platform's row changed. Like the gantry, it travels first, then
## lifts (or lowers first: it can't travel raised).
func _platform_changed() -> void:
	var rows := db.run_silent("SELECT bay, raised FROM work_platforms WHERE id = '%s'" % labs.platform)
	if rows.is_empty():
		return
	var bay := int(rows[0]["bay"])
	var raised := int(rows[0]["raised"])
	if bay == int(platform_at.bay) and raised == int(platform_at.raised):
		return
	platform_at = {"bay": bay, "raised": raised}
	if _platform_tween:
		_platform_tween.kill()
	_platform_tween = create_tween()
	_platform_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var from := work_platform.position
	var over := Vector3(from.x, from.y, _platform_spot(bay, raised).z)
	var to := _platform_spot(bay, raised)
	if not over.is_equal_approx(from):
		_platform_tween.tween_method(_place_platform, from, over, maxf(0.5, from.distance_to(over) / 1.5))
	if not to.is_equal_approx(over):
		_platform_tween.tween_method(_place_platform, over, to, maxf(0.5, over.distance_to(to) / 1.0))
	_platform_tween.tween_callback(_platform_arrived.bind(bay, raised))


func _platform_arrived(bay: int, raised: int) -> void:
	if bay == int(labs.door_bay) and raised == 1:
		hud.notice(Level4Labs.PLATFORM_UP, 4.0)


## Every machine: the guards follow the table: an open one stands up off its blade.
func _show_guards() -> void:
	for row in db.run_silent("SELECT id, guard FROM machine_guards"):
		var guard: MeshInstance3D = guards.get(str(row["id"]))
		if guard == null:
			continue
		var i := Level4Labs.MACHINES.size() - 1
		for k in labs.guards.size():
			if labs.guards[k][0] == str(row["id"]):
				i = k
		var at := Vector3(PlantFloor.SAW_X[i], 1.2, PlantFloor.SAW_Z)
		var up := str(row["guard"]).strip_edges().to_lower() != "closed"
		guard.position = at + (Vector3(0, 0.45, -0.1) if up else Vector3.ZERO)
		guard.rotation_degrees.x = -35.0 if up else 0.0


## Every machine: a lab's door unbolts and swings open into the next lab, and stays
## open (each opens at its stage or any later one).
func _open_lab_door(doorway: String) -> void:
	var leaf: Door = room_doors.get(doorway)
	if leaf == null or not leaf.locked:
		return
	leaf.locked = false
	leaf.set_open(true, false, _swing_away(doorway, leaf))


## Which way a lab's door swings to open into the room it leads to: away from the
## room it's entered from (the doorway's first room).
func _swing_away(doorway: String, leaf: Door) -> float:
	var d := PlantFloor.doorway(doorway)
	var across := Vector3(0, 0, 1) if d.axis == "x" else Vector3(1, 0, 0)
	for side in [1.5, -1.5]:
		var p: Vector3 = to_local(leaf.global_position) + across * side
		if PlantFloor.room_of(p) == d.rooms[0]:
			var mark := Node3D.new()
			add_child(mark)
			mark.position = p
			var away := leaf.away_from(mark)
			mark.queue_free()
			return away
	return 0.0


## Host: a write on the job tickets. One that moved more than one job is put back,
## and so is one that leaves the jobs not as dealt (tonight's deleted or renamed, or
## one added: no WHERE wasn't the trouble, so no tip); otherwise tonight's job may
## have reached a lab's stage.
func _jobs_written(changed: int, lower: String, which: String) -> void:
	if changed > 1:
		sync.event("_jobs_put_back", [which])
		return
	if not _same_ids("job_tickets", labs.tickets):
		sync.event("_jobs_put_back", [which, false])
		return
	_tip_if(lower.contains(str(labs.last_week).to_lower()) and not release_puzzle.solved, "last_week", which)
	if not release_puzzle.solved and release_puzzle.state_ok(db):
		sync.event("_on_solved", ["lab_release"])
	if not staging_puzzle.solved and staging_puzzle.state_ok(db):
		sync.event("_on_solved", ["lab_staging"])


## Every machine: a job write with no WHERE is put back, every job as it was (and
## tonight's at the stage it had reached). The lab doors bang open and slam again.
func _jobs_put_back(which: String, tip: bool = true) -> void:
	db.run_silent("DELETE FROM job_tickets")
	for t in labs.tickets:
		var stage: String = Level4Labs.STAGES[job_rank] if t[0] == labs.job else t[1]
		db.run_silent("INSERT INTO job_tickets VALUES ('%s', '%s')" % [t[0], stage])
	hud.notice(Level4Labs.JOBS_PUT_BACK, 5.0, ThemeUtil.RED)
	for d in PlantFloor.DOORWAYS:
		var leaf: Door = room_doors.get(d.name)
		if d.kind == "process" and leaf and leaf.locked and not leaf.is_open:
			leaf.set_open(true, false, _swing_away(d.name, leaf))
			get_tree().create_timer(0.9, false).timeout.connect(func(): if is_instance_valid(leaf) and leaf.locked: leaf.set_open(false))
	if tip:
		_tip("jobs_no_where", which)


## Host: a write on the machine guards. One that changed more than one guard is put back.
func _guards_written(changed: int, which: String) -> void:
	if changed > 1:
		sync.event("_guards_put_back", [which])
		return
	if not _same_ids("machine_guards", labs.guards):
		sync.event("_guards_put_back", [which, false])
		return
	sync.event("_show_guards")
	if not guard_puzzle.solved and guard_puzzle.state_ok(db):
		sync.event("_on_solved", ["lab_guard"])


## Every machine: every guard as it was (all closed, once the open one has been).
func _guards_put_back(which: String, tip: bool = true) -> void:
	db.run_silent("DELETE FROM machine_guards")
	for g in labs.guards:
		var state: String = "closed" if guard_puzzle.solved else str(g[2])
		db.run_silent("INSERT INTO machine_guards VALUES ('%s', '%s', '%s')" % [g[0], g[1], state])
	_show_guards()
	hud.notice(Level4Labs.GUARDS_PUT_BACK, 5.0, ThemeUtil.RED)
	if tip:
		_tip("guards_no_where", which)


## Does `table` hold exactly the rows dealt (by id, each once)? A delete, a rename
## or an extra row would leave a lab's check unpassable.
func _same_ids(table: String, dealt: Array) -> bool:
	var want := dealt.map(func(r): return str(r[0]))
	want.sort()
	var have := db.run_silent("SELECT id FROM %s" % table).map(func(r): return str(r["id"]))
	have.sort()
	return have == want


## Every machine: the job ticket has been read. The labs' case is open, with the
## table; tonight's job is the crew's to pick out (its top line, not last week's).
func _ask_labs() -> void:
	Game.open_case("labs", Level4Labs.CASE_TITLE, ["job_tickets"])
	Game.collect_piece("labs", "table", "The job ticket on Design's desk")


## Every machine: someone came through the high door onto the test cell's gallery.
## The platform's step counts as done however they got up (a leg-up, say), so the
## case moves on to staging.
func _through_high_door() -> void:
	through_high_door = true
	if platform_puzzle and not platform_puzzle.solved:
		_on_solved("lab_platform")
	_next_todo()


## Every machine: someone is in the demonstration room.
func _reached_demo() -> void:
	reached_demo = true
	_next_todo()


## Every machine: the labs' case's step, and its pieces.
func _labs_step(step: String) -> void:
	var job := Level4Labs.job_piece(labs)
	match step:
		"lab_release":
			Game.set_pieces("labs", [Level4Labs.TABLE_PIECE, job], Level4Labs.RELEASE_QUERY, Level4Labs.STEPS)
		"lab_guard":
			Game.set_pieces("labs", [Level4Labs.guard_piece(labs)], Level4Labs.GUARD_QUERY, Level4Labs.STEPS)
		"lab_platform":
			Game.set_pieces("labs", [Level4Labs.bay_piece(labs)], Level4Labs.PLATFORM_QUERY % labs.platform, Level4Labs.STEPS)
		"lab_staging":
			Game.set_pieces("labs", [Level4Labs.TABLE_PIECE, job, Level4Labs.STAGE_PIECE], Level4Labs.STAGING_QUERY, Level4Labs.STEPS)


## Every machine: a lab station passed. Its door opens, and the case moves on.
func _lab_solved(id: String) -> void:
	Game.open_case("labs", Level4Labs.CASE_TITLE, ["job_tickets"])
	Game.tick_step("labs", id)
	match id:
		"lab_release":
			job_rank = maxi(job_rank, 1)
			_open_lab_door("design_materials")  # on through the materials store (passages v3)
			hud.notice(Level4Labs.RELEASED, 4.0)
		"lab_guard":
			_open_lab_door("cut_assembly")
			_open_lab_door("hall_cut")  # the hall's own door to the cut shop: the way home
			hud.notice(Level4Labs.GUARD_DOWN, 4.0)
		"lab_staging":
			job_rank = 4
			_open_lab_door("test_bay")
			_open_lab_door("bay_demo")
			hud.notice(Level4Labs.STAGED, 5.0)
	var next := ""
	for st in Level4Labs.STEPS:
		if next == "" and not _lab_station(st.id).solved:
			next = st.id
	if next == "":
		Game.solve_case("labs", Level4Labs.CASE_DONE % labs.job)
	else:
		_labs_step(next)
	_next_todo()


func _lab_station(id: String) -> Puzzle:
	return {"lab_release": release_puzzle, "lab_guard": guard_puzzle, "lab_platform": platform_puzzle, "lab_staging": staging_puzzle}[id]


## Every machine: the task line for where the crew is now, once the alarm's quiet.
func _next_todo() -> void:
	if alarm:
		_todo("todo_put_back")
	elif not reset_puzzle.solved:
		_todo("todo_power")
	elif not check_puzzle.solved:
		_todo("todo_check")
	elif not reached_demo and not logged_in:
		if not release_puzzle.solved:
			_todo("todo_labs")
		elif not guard_puzzle.solved:
			_todo("todo_guard")
		elif not (platform_puzzle.solved or through_high_door):
			_todo("todo_platform")
		elif not staging_puzzle.solved:
			_todo("todo_staging")
		else:
			_todo("todo_bay")
	elif not logged_in:
		_todo("todo_login_read" if login_puzzle.solved else "todo_login")
	elif not accident:
		hud.todo("")


# --- The breaker panel -------------------------------------------------------------

## The crew's lockout row for the bay is in the table.
func _has_lockout() -> bool:
	return lockout_puzzle.state_ok(db)


# --- The accident --------------------------------------------------------------------

## Every machine: someone read the earlier warning. Before the accident, only that
## reader earns the observant crew's find (draft unlock, held for Augustine).
func _warning_read(peer_id: int) -> void:
	if accident or warned_early.has(peer_id):
		return
	warned_early[peer_id] = true
	sync.unlock_for([peer_id], "achievement:main_doors_warning")


## Every machine: main_doors is open. It was never a fire exit: the containment doors
## release, the charging bay's door rolls up and its breaker comes on, and the
## Custodian leaves its cradle. WARDEN seals the building (Containment protocol
## Epsilon; the approved lines, without the read-only one), and STAIR 1 lets go for
## the evacuation (only the stairs: the lifts stay suspended).
func _accident() -> void:
	if accident:
		return
	accident = true
	main_doors_puzzle.solved = true
	alarm = false
	db.run_silent("UPDATE doors SET locked = 0 WHERE id = 'PLANT-BAY'")
	# The executive entrance lets go too, the crew's way back to the lobby and STAIR 1
	# (until the cut-off: the lockdown that seals it comes with the gantry's hatch).
	db.run_silent("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'EXEC-10'")
	db.run_silent("UPDATE breakers SET state = 'on' WHERE id = '%s'" % data.bay_breaker)
	# Epsilon: every door outside the plant locks; containment and the plant stay as they are.
	db.run_silent("UPDATE doors SET locked = 1 WHERE zone NOT IN ('CONTAINMENT', 'P')")
	db.run_silent("UPDATE lights SET is_on = 1, status = 'ok' WHERE id = 'L10-BAY'")
	db.sync_world()
	db.checkpoint()  # a backup tape can't undo it
	_show_lamps()
	bay_powered = true
	set_all_lights_color(Color(1.0, 0.35, 0.3))
	stair_out.locked = false
	Game.open_case("main_doors", CASES.main_doors, ["doors"])
	Game.solve_case("main_doors", TEXT.main_doors_done)
	hud.notice(TEXT.accident, 6.0, ThemeUtil.RED)
	custodian.activate()
	_todo("todo_down")
	_epsilon()


## The lockdown announcement over every speaker, then the stair door.
func _epsilon() -> void:
	await get_tree().create_timer(1.5, false).timeout
	hud.notice(TEXT.bay_opens, 4.0)
	for id in ["l4_epsilon_1", "l4_epsilon_2", "l4_epsilon_3"]:
		if VoiceLines.get_line(id).is_empty():
			await get_tree().create_timer(2.0, false).timeout
		else:
			await hud.line(id)
	if is_inside_tree():
		hud.notice(TEXT.stairs_release, 4.0)
		_stairs_released()
		if sync.is_host():
			_adapt_when_out()
			_tape_when_down()
			_remind()


## Host: Epsilon's PA reminder every so often until the floor ends (the approved
## loop lines); once the database is read-only, the reminder says so instead.
func _remind() -> void:
	while is_inside_tree() and Game.completed_level != "level_4":
		await get_tree().create_timer(reminder_every, false).timeout
		if is_inside_tree() and Game.completed_level != "level_4":
			sync.event("_reminder", ["l4_epsilon_loop_2" if db.read_only else "l4_epsilon_loop"])


## Every machine: one of Epsilon's reminders over the PA.
func _reminder(id: String) -> void:
	if not VoiceLines.get_line(id).is_empty():
		hud.line(id)


## Host: WARDEN's upgrade plays the first time anyone leaves the control room after
## the accident (his first formal "I"), and then he talks over the PA for the first time.
func _adapt_when_out() -> void:
	while is_inside_tree() and not players.all_players().any(func(p): return not CTRL_ROOM.has_point(to_local(p.global_position))):
		await get_tree().create_timer(0.5, false).timeout
	if is_inside_tree():
		sync.event("_adapted")


## Every machine: "I HAVE ADAPTED."
func _adapted() -> void:
	adapted = true
	_adapting = true
	await _warden(["l4_upgrade_1", "l4_upgrade_2"], 2.5)
	_adapting = false


## Host: the fridge tape plays once the first of the crew is on STAIR 1 below 10,
## on the walk down: the floor's longest quiet (M1).
func _tape_when_down() -> void:
	while is_inside_tree() and not on_ground and not players.all_players().any(_below_10):
		await get_tree().create_timer(0.5, false).timeout
	if is_inside_tree():
		sync.event("_fridge_tape")


## Is `p` on STAIR 1 below floor 10's landing (or on G's stairs)?
func _below_10(p: Node3D) -> bool:
	for door in [stair_out, g_stair]:
		var holder := Stairwell.of(door)
		var at := holder.global_transform.affine_inverse() * p.global_position
		if Stairwell._in_shaft(at) and (door == g_stair or at.y < -1.0):
			return true
	return false


## Every machine: the PA's fridge tape, with WARDEN over it. If "I have adapted"
## is still playing, it waits for it.
func _fridge_tape() -> void:
	if tape_played:
		return
	tape_played = true
	while is_inside_tree() and (not adapted or _adapting):
		await get_tree().create_timer(0.25, false).timeout
	if not is_inside_tree():
		return
	if not VoiceLines.get_line("l4_pa_fridge").is_empty():
		hud.line("l4_pa_fridge")  # not awaited: the tape keeps playing underneath
		await get_tree().create_timer(1.5, false).timeout
	_warden(["l4_over_pa_1", "l4_over_pa_2"])


# --- The Custodian's bay ---------------------------------------------------------------

## Every machine: the crew's lockout for the bay is logged. It counts once someone
## reads it back at the bay's panel (the two-terminal teaser); it lapses otherwise.
func _lockout_logged() -> void:
	lockout_until = Time.get_ticks_msec() + int(lockout_window * 1000.0)
	Game.open_case("seal", CASES.seal, ["lockouts", "breakers"])
	lockout_puzzle.solved = true
	_seal_step("readback")
	hud.notice(TEXT.lockout_logged % int(lockout_window), 5.0)
	if sync.is_host():
		_lapse_after(lockout_until)


func _lapse_after(until: int) -> void:
	await get_tree().create_timer(lockout_window, false).timeout
	if is_inside_tree() and not sealed and lockout_until == until:
		sync.event("_lockout_lapsed")


## Every machine: nobody read it back in time. The row comes out; try again.
func _lockout_lapsed() -> void:
	lockout_until = 0
	lockout_puzzle.solved = false
	readback_listed = false
	db.run_silent("DELETE FROM lockouts WHERE upper(trim(breaker)) = '%s' AND read_back IS NULL" % data.bay_breaker)
	_seal_step("lockout")
	hud.notice(TEXT.lockout_lapsed, 4.0)


## Every machine: read back in time. The bay's breaker is held off and the
## Custodian goes dark for good, wherever it is.
func _seal() -> void:
	if sealed:
		return
	sealed = true
	readback_puzzle.solved = true
	lockout_until = 0
	db.run_silent("UPDATE lockouts SET read_back = '%s' WHERE upper(trim(breaker)) = '%s' AND read_back IS NULL" % [data.time_in, data.bay_breaker])
	db.run_silent("UPDATE breakers SET state = 'off' WHERE id = '%s'" % data.bay_breaker)
	_show_lamps()
	custodian.set_powered(false)  # and never again: _bay_power ignores the breaker now
	Game.custodian_sealed = true
	Game.solve_case("seal", TEXT.seal_done % data.bay_breaker)
	hud.notice(TEXT.sealed, 5.0)
	_warden(["l4_bay_sealed", "l4_bay_sealed_tease"])


## Every machine: the bay's breaker went off by a crew's write. It drops whoever it
## holds; WARDEN puts the power back after a while, unless the bay is locked out.
func _bay_power(on: bool) -> void:
	if sealed:
		return
	custodian.set_powered(on)
	if on:
		hud.notice(TEXT.power_returns, 3.0)
		return
	_cut += 1
	hud.notice(TEXT.power_cut, 3.0)
	if sync.is_host():
		_restore_after(_cut)


func _restore_after(cut: int) -> void:
	await get_tree().create_timer(power_cut_time, false).timeout
	if is_inside_tree() and not sealed and cut == _cut and not custodian.powered:
		sync.event("_restore_bay")


func _restore_bay() -> void:
	if sealed:
		return
	db.run_silent("UPDATE breakers SET state = 'on' WHERE id = '%s'" % data.bay_breaker)
	_show_lamps()
	_bay_power(true)


# --- The way down ----------------------------------------------------------------------

## Every machine: everyone is down STAIR 1 on G's landing, by the lifts, where the
## crew came in. The door up to 10 locks behind them, as stair doors do at night.
func _on_exit() -> void:
	if on_ground:
		return
	on_ground = true
	stairs.seal(Stairwell.of(stair_out))
	# The ground floor's lockup system comes into reach at the front desk.
	db.run_silent(data.gates_sql)
	spawn = g_geo.transform * _stair_landing(G_STAIR_AT, 180.0)
	g_stair.locked = false
	# The hall's shutter starts to run by itself: up for a while yet, then down.
	g_shutter.cycle = GroundFloor.SHUTTER_CYCLE
	g_shutter.set_open(true)
	_todo("todo_front")
	if sync.is_host() and not sealed and custodian.is_active():
		_custodian_follows()


## Host: not locked out, the Custodian comes down the stairs after them.
func _custodian_follows() -> void:
	await get_tree().create_timer(follow_time, false).timeout
	if is_inside_tree() and not sealed:
		sync.event("_custodian_down")


## Every machine: it shoulders 10's stair door open and comes down STAIR 1, the
## way the crew went: down every flight and round every turn, past each floor's
## landing, to G's (StairLinks carries it storey by storey, then onto G's stairs),
## then out.
func _custodian_down() -> void:
	hud.notice(TEXT.custodian_follows, 4.0)
	stair_out.set_open(true)
	if not sync.is_host():
		return
	var up := Stairwell.of(stair_out).global_transform
	var flight := Stairwell.HALF_Z - 0.6
	# Through each doorway square on, on the open side of the leaf (hung at -x): it
	# is barely wider than the Custodian.
	var door := Stairwell.DOOR_W / 2.0 - Stairwell.CORE / 2.0 - 0.5
	var route := [up * Vector3(door, 0, 2.2), up * Vector3(door, 0, 1.2), up * Vector3(door, 0, -0.9)]
	# Each storey: down a flight, round the half-landing, down the next to a landing.
	# The points are where they'd be if the stairs were stacked: StairLinks moves
	# the ones still ahead as it carries the Custodian.
	var storeys := Stairwell.storeys_between("10", "G")
	for m in storeys:
		var y := -m * Stairwell.STOREY
		if m > 0:
			route.append(up * Vector3(-0.9, y, -1.0))  # across the landing, clear of the middle wall's end
		var foot := -1.7 if m == storeys - 1 else -1.0
		route.append_array([up * Vector3(-0.9, y, -1.7), up * Vector3(-0.9, y, flight), up * Vector3(0.9, y, flight),
			up * Vector3(0.9, y - Stairwell.STOREY, foot)])
	var bottom := -storeys * Stairwell.STOREY
	route.append_array([up * Vector3(door, bottom, -0.9), up * Vector3(door, bottom, 1.4)])  # out through G's door
	custodian.route = route
	stairs.carry(custodian)
	if not stairs.carried.is_connected(_on_carried):
		stairs.carried.connect(_on_carried)


## Host: the Custodian's on G's stairs.
func _on_carried(body: Node3D, to: Node3D) -> void:
	if body == custodian and to == Stairwell.of(g_stair):
		sync.event("_custodian_on_ground")


## Every machine: it's on G's stairs, and out through the door; G is its floor now.
func _custodian_on_ground() -> void:
	g_stair.set_open(true)
	if sync.is_host():
		custodian.set_bay(g_geo.global_transform * (G_STAIR_AT + Vector3(0, 0, -3)))


## Every machine: the main entrance's row says open. The latch clicks; a moment later
## Epsilon puts the row back and suspends every write (the approved line plays).
func _lie() -> void:
	entrance_puzzle.solved = true
	Game.open_case("entrance", CASES.entrance, ["gates"])
	hud.notice(TEXT.latch, 3.0)
	await get_tree().create_timer(lie_time, false).timeout
	if not is_inside_tree():
		return
	for row in data.gates:
		db.run_silent("UPDATE gates SET unlocked = %d WHERE name = '%s'" % [row[3], row[0]])
	db.run_silent("UPDATE doors SET locked = 1 WHERE id = 'LOBBY-FRONT'")
	db.sync_world()
	db.read_only = true  # for the rest of the game: the building's flag, not the floor's
	_entrance_step("verify")
	prepare_next()  # floor 9 builds now, below the stairwell
	hud.notice(TEXT.latch_again, 4.0)
	_todo("todo_check_front")
	if not VoiceLines.get_line("l4_epsilon_db").is_empty():
		hud.line("l4_epsilon_db")


## Every machine: a write was refused under Epsilon. The PA, then (the first time)
## WARDEN himself; later, clipped short.
func _write_refused() -> void:
	refusals += 1
	db.read_only_error = TEXT.write_refused_again
	if refusals == 1:
		await hud.line("l4_write_refused")
		await get_tree().create_timer(1.0, false).timeout
		if is_inside_tree():
			hud.line("l4_write_refused_tease")
	else:
		hud.line("l4_write_refused_again")


## Host: the crew has seen the lie for what it is. Locked in, the floor ends.
func _end_after(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
	if is_inside_tree():
		sync.event("_finish")


func _finish() -> void:
	get_node("/root/Net").earn("achievement:floor_10", hud)
	if not player:
		return
	var was_locked := player.input_locked
	player.input_locked = true
	# Locked in at the front, the crew turns back for the stairs.
	await _warden(["l4_stairs", "l4_stairs_tease"])
	if not is_inside_tree():
		return
	var next: Node = world.wings.get("level_5") if world else null
	if next:
		# Back up STAIR 1, which goes up to 9 now: once everyone's on 9's landing,
		# play moves there.
		walk_stairs(g_stair, next.stair_in, false, "_up_to_9", TEXT.stairs_wait)
		player.input_locked = was_locked or player.health <= 0.0
		_todo("todo_up")
		return
	Game.completed_level = "level_4"
	Game.next_level = "level_5"  # Field Notes' Continue: the next floor, in the building
	completed.emit()


## Every machine: everyone is up STAIR 1 on 9's landing.
func _up_to_9() -> void:
	stairs.seal(Stairwell.of(g_stair))
	Game.completed_level = "level_4"
	Game.next_level = "level_5"
	finish_level("level_5")


func _on_completed() -> void:
	await hud.fade(true, 1.2)
	finish_level("field_notes")


## Every machine: the breakers table changed. Each lamp follows its row; anything
## other than tonight's breaker that isn't as the panel had it sets the alarm off
## (no WHERE flips the lot), and the charging bay's breaker wakes what's in the bay.
func _breakers_changed() -> void:
	# The panel prints states in capitals: a breaker set to 'ON' is on.
	db.run_silent("UPDATE breakers SET state = lower(trim(state)) WHERE state != lower(trim(state))")
	_show_lamps()
	if accident:
		# Loose, the Custodian runs on the bay's circuit: cutting it drops it.
		var on := not db.run_silent("SELECT 1 FROM breakers WHERE id = '%s' AND state = 'on'" % data.bay_breaker).is_empty()
		if on != custodian.powered and not sealed:
			_bay_power(on)
		return
	var wrong := 0
	var all_on := true
	var bay_on := false
	for row in db.run_silent("SELECT id, state FROM breakers"):
		var id := str(row["id"])
		if id != data.target and (str(row["state"]) == "on") != (str(data.start_states.get(id, "")) == "on"):
			wrong += 1
		if str(row["state"]) != "on":
			all_on = false
		if id == data.bay_breaker and str(row["state"]) == "on":
			bay_on = true
	_put_back_hints()
	if (wrong > 0) != alarm:
		alarm = wrong > 0
		put_back_puzzle.solved = not alarm
		put_back_puzzle.hint_index = 0
		# The line says how much flipped: the lot (no WHERE), several, or one decoy.
		var line: String = TEXT.alarm_over
		if alarm:
			line = TEXT.alarm if all_on else (TEXT.alarm_few if wrong > 1 else TEXT.alarm_one)
			alarm_line = line
		hud.notice(line, 5.0, ThemeUtil.RED if alarm else ThemeUtil.AMBER)
		_next_todo()
	if bay_on != bay_powered:
		bay_powered = bay_on
		db.run_silent("UPDATE lights SET is_on = %d WHERE id = 'L10-BAY'" % int(bay_on))
		db.sync_world()
		hud.notice(TEXT.bay_stirs if bay_on else TEXT.bay_quiet, 5.0)
	# Tonight's breaker on by any route (the lot flipped, say) still restores the
	# power; the station passes once the rest are back as well.
	if not power_back and not db.run_silent("SELECT 1 FROM breakers WHERE id = '%s' AND state = 'on'" % data.target).is_empty():
		_restore_power()
	# Reset from any terminal (the controller's too), the station passes, so the
	# read-back that follows it counts.
	if not reset_puzzle.solved and reset_puzzle.state_ok(db):
		_on_solved("reset")


## The put-back station's ladder, kept up to date with the panel: its last tier is the
## exact UPDATE for each breaker that's still not as it was (on, or not on).
func _put_back_hints() -> void:
	var fixes := PackedStringArray()
	if db:  # (none yet when tests build the stations outside the tree)
		for row in db.run_silent("SELECT id, state FROM breakers"):
			var id := str(row["id"])
			var was_on: bool = str(data.start_states.get(id, "")) == "on"
			if id != data.target and (str(row["state"]) == "on") != was_on:
				fixes.append("    [color=#ffffff]UPDATE breakers SET state = '%s' WHERE id = '%s';[/color]" % ["on" if was_on else "off", id])
	put_back_puzzle.hints = [
		"the shape, with the breaker left blank:\n" +
		"    [color=#ffffff]UPDATE breakers SET state = 'off' WHERE id = 'enter_breaker_id';[/color]\n" +
		"  UPDATE breakers   change rows in the breakers table\n" +
		"  SET state = 'off'   the state column becomes 'off'\n" +
		"  WHERE id = 'enter_breaker_id'   only that one breaker\n" +
		"replace enter_breaker_id with each breaker whose tag says to leave it off, one at a time.",
		"type\n" +
		"    [color=#ffffff]SELECT id, state, note FROM breakers;[/color]\n" +
		"and read the note column: the tags say which ones stay off. tonight's breaker stays on.",
		"type these, one at a time, then Enter after each:\n" + "\n".join(fixes),
	]


func _show_lamps() -> void:
	for row in db.run_silent("SELECT id, state FROM breakers"):
		var lamp: MeshInstance3D = lamps.get(str(row["id"]))
		if lamp:
			var on := str(row["state"]) == "on"
			lamp.material_override = Greybox.mat(Color(0.2, 1.0, 0.3) if on else Color(1.0, 0.25, 0.1), 2.0)


## Every machine: PLANT CONTROL has power again. The control room's lights come on
## and its door's actuator works: unlocked in the table, it opens.
func _restore_power() -> void:
	if power_back:
		return
	power_back = true
	db.run_silent("UPDATE lights SET is_on = 1, status = 'ok' WHERE id = 'L10-CTRL'")
	db.run_silent("UPDATE doors SET actuator_fault = 0 WHERE id = 'PLANT-CTRL'")
	db.sync_world()
	hud.notice(TEXT.power_back, 5.0)
	_open_lab_door("hall_design")  # the labs' first door has its power too
	_open_lab_door("lobby_design")  # and the lobby's nook door into Design
	gantry_puzzle.solved = true  # the door's open: the second way in isn't needed
	if not alarm and not check_puzzle.solved:
		_todo("todo_check")


func on_player_died() -> void:
	player.respawn(spawn_point())


## Put task `key` (a TEXT key) on the job: its title and its details. "" ticks off the current one.
func _todo(key: String) -> void:
	if key == "":
		hud.todo("")
	elif Level4Labs.TASKS.has(key):
		hud.todo(Level4Labs.TASKS[key][0], Level4Labs.TASKS[key][1])
	else:
		hud.todo(TASK_TITLES[key], TEXT[key])


## Host: floor G's coffee machine, as on the first night (Level 0's _on_vending):
## it keeps a lone quarter, and pays out for change found about the floor.
func _on_g_vending(p: Node) -> void:
	if g_finds.change > 0:
		sync.event("_on_g_vending_pays", [players.id_of(p if p else player)])
	else:
		sync.event("_on_g_vending_eats")


func _on_g_vending_eats() -> void:
	hud.notice(GroundFinds.EATS, 2.5)


func _on_g_vending_pays(peer: int) -> void:
	g_finds.pour(self, g_vending, peer)
