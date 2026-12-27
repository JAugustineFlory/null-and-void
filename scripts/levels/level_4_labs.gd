class_name Level4Labs
extends RefCounted
## Floor 10's lab chain (layout C1 v2, plan/floor-10/c1-v2.md): the job goes from
## Design to the cut shop, the cut shop's guard interlock, assembly's work platform
## to the test cell's high door, and the test cell's release to staging, which opens
## the charging bay. Every word here is approved (Augustine 2026-12-23 23:40Z,
## plan/approvals/floor-10-c1-words-draft.md, U87 to U133): their numbers are beside them.
##
## Its own tables, each with a source in the room it's used in:
##   job_tickets     the job ticket on Design's desk: each job and the stage it's at
##   machine_guards  the cut shop's machines, a plate with each guard's id
##   work_platforms  assembly's vehicle work platform on its floor track
## Level 4 builds the rooms' pieces and runs the puzzles; this holds what each run
## deals out, the tables, the papers and the puzzles (so the tests can build them).

## A job's stages, in order. Each lab's door opens at its stage or any later one.
const STAGES := ["DESIGN", "CUT", "ASSEMBLY", "TEST", "STAGING"]
## The engineers who sign drawings (U88; Voice checked them).
const ENGINEERS := ["A. Albrecht", "L. Ferreira", "M. Pryce", "S. Keane"]
## The cut shop's machines (the override log names Saw 2), and how many bays the
## work platform's track has.
const MACHINES := ["Saw 1", "Saw 2", "Saw 3", "Saw 4"]
const PLATFORM_BAYS := 4

## The lab chain's case, its steps, and the queries its case page shows (U94 to U99).
const CASE_TITLE := "How do we get through the labs?"
const CASE_DONE := "Job %s went through every stage, Design to staging. Each lab's door let us through behind it."
const STEPS := [
	{"id": "lab_release", "text": "Release tonight's job to the cut shop"},
	{"id": "lab_guard", "text": "Close the guard that's open"},
	{"id": "lab_platform", "text": "Raise the work platform to the high door"},
	{"id": "lab_staging", "text": "Release the job to staging"},
]
const RELEASE_QUERY := "UPDATE {table} SET stage = 'CUT' WHERE id = '{job}';"
const GUARD_QUERY := "UPDATE machine_guards SET guard = 'closed' WHERE id = '{guard}';"
const PLATFORM_QUERY := "UPDATE work_platforms SET bay = {bay} WHERE id = '%s';"
const STAGING_QUERY := "UPDATE {table} SET stage = '{stage}' WHERE id = '{job}';"
## Its pieces (U100 to U104), as label / task / where.
const TABLE_PIECE := {"id": "table", "label": "The job tickets' table", "value": "job_tickets", "task": "Find the table jobs are kept in", "where": "The job ticket on Design's desk", "seen_in": "job_tickets", "blank": "enter_table_name"}
const STAGE_PIECE := {"id": "stage", "label": "The next stage", "value": "STAGING", "task": "Find the stage after testing", "where": "The release card by the bay door", "blank": "enter_stage"}

## Task lines (U105 to U109): the title says how it feels, the details what to do.
const TASKS := {
	"todo_labs": ["Into the labs", "Release tonight's job in Design to open the cut shop"],
	"todo_guard": ["Guards up, doors shut", "Close the open guard in the cut shop"],
	"todo_platform": ["Up there?", "Raise the work platform to assembly's high door"],
	"todo_staging": ["Pass the test", "Release the job to staging in the test cell"],
	"todo_bay": ["Don't wake it", "Cross the charging bay to the demonstration room"],
}

## Notices (U110 to U115).
const RELEASED := "Down the line, the cut shop's door unbolts."
const GUARD_DOWN := "The guard drops. The door to assembly unbolts."
const PLATFORM_UP := "The platform locks level with the high door."
const STAGED := "The door into the charging bay unbolts. Inside, something hums."
const JOBS_PUT_BACK := "Every lab door on the floor bangs open, then slams shut again."
const GUARDS_PUT_BACK := "Every guard in the shop slams down, then springs back up. The interlock buzzes."

## The platform's refusals, in the gantry's style (U116 to U118): the write is rolled back.
const PLATFORM_INTERLOCK := "PLATFORM %s: INTERLOCK. LOWER IT (raised = 0) BEFORE IT TRAVELS."
const PLATFORM_NO_BAY := "PLATFORM %s: NO SUCH POSITION. bay IS 1 TO %d. raised IS 0 (DOWN) OR 1 (UP)."
const PLATFORM_BOLTED := "PLATFORM %s: BOLTED TO ITS TRACK. IT CAN'T BE REMOVED."

## SYSOP's tips (U119 to U121), each once.
const TIPS := {
	"tip_last_week": "that's last week's job: it moved, but the cut shop's door waits on tonight's. tonight's job is at the top of the ticket.",
	"tip_jobs_no_where": "that moved every job, so they've all been put back. move only tonight's: WHERE id = its number.",
	"tip_guards_no_where": "that changed every guard, so the interlock put them all back. look first, then close only the open one.",
	# U243 (Augustine 2026-12-24, the named-blanks sheet): the platform card's example copied.
	"tip_paint_example": "that's the card's example: it went to the paint booth's bay. the high door's bay is on the card too: under the mezzanine door.",
}

## The terminals in the labs, by the names on their doors (U74 to U77).
const TERMINALS := {"design": "DESIGN STUDIO", "cut": "CUT SHOP", "assembly": "ASSEMBLY", "test": "TEST CELL"}


## What this run deals out. `park` and `hatch` are the gantry's parking bay and the
## bay under its hatch: the lockbox and the override key are over the other two.
static func build(run_seed: int, park: int, hatch: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed * 6151 + 10
	var numbers := []
	while numbers.size() < 4:
		var n := rng.randi_range(1000, 1099)
		if not numbers.has(n):
			numbers.append(n)
	var jobs: Array = numbers.map(func(n): return "J-%d" % n)
	# Tonight's is the only job still in Design. Last week's went on to the cut shop
	# and is in testing now; the earlier one passed and went to staging (the run log);
	# the second unit failed its drive test and is back in assembly.
	var tickets := [[jobs[0], "DESIGN"], [jobs[1], "TEST"], [jobs[2], "STAGING"], [jobs[3], "ASSEMBLY"]]
	var guards := []
	var open := rng.randi_range(0, MACHINES.size() - 1)
	for i in MACHINES.size():
		guards.append(["G-%02d" % (i + 1), MACHINES[i], "open" if i == open else "closed"])
	# The platform's bays run along assembly's east wall, north to south: parking,
	# a spare, under the high door, by the paint booth. Numbered from one end or the other.
	var from_north := rng.randi() % 2 == 0
	var bay_of := func(i: int) -> int: return i + 1 if from_north else PLATFORM_BAYS - i
	var others := []
	for b in range(1, 5):
		if b != park and b != hatch:
			others.append(b)
	if rng.randi() % 2 == 0:
		others.reverse()
	return {
		"job": jobs[0], "last_week": jobs[1], "earlier": jobs[2], "second": jobs[3], "tickets": tickets,
		"engineer": ENGINEERS[rng.randi_range(0, ENGINEERS.size() - 1)],
		"guards": guards, "open_guard": guards[open][0],
		"platform": "WP-%d" % rng.randi_range(1, 4), "from_north": from_north,
		"park": bay_of.call(0), "door_bay": bay_of.call(2), "paint_bay": bay_of.call(3),
		"reasons": ["MNT-%d" % rng.randi_range(100, 999), "EGR-%d" % rng.randi_range(100, 999), "DMO-%d" % rng.randi_range(100, 999)],
		"lockbox_bay": others[0], "key_bay": others[1],
	}


## The platform's bay `bay` as a position along the track, 0 (north) to 3 (south).
static func bay_index(d: Dictionary, bay: int) -> int:
	return bay - 1 if d.from_north else PLATFORM_BAYS - bay


static func sql(d: Dictionary) -> String:
	return """
-- The job tickets: every job on the engineering floor and the stage it's at. A job
-- goes DESIGN, CUT, ASSEMBLY, TEST, then STAGING (the charging bay).
CREATE TABLE job_tickets (
	id TEXT PRIMARY KEY,
	stage TEXT
);
INSERT INTO job_tickets VALUES
	%s;

-- The cut shop's machine guards: the door to assembly stays locked while one is open.
CREATE TABLE machine_guards (
	id TEXT PRIMARY KEY,
	machine TEXT,
	guard TEXT
);
INSERT INTO machine_guards VALUES
	%s;

-- Assembly's vehicle work platform on its floor track. It won't travel raised.
CREATE TABLE work_platforms (
	id TEXT PRIMARY KEY,
	bay INTEGER,
	raised INTEGER
);
INSERT INTO work_platforms VALUES
	('%s', %d, 0);
""" % [",\n\t".join(d.tickets.map(Level4Data._values)), ",\n\t".join(d.guards.map(Level4Data._values)), d.platform, d.park]


# --- The papers ---------------------------------------------------------------------

## U87, on Design's desk by its terminal.
static func job_ticket(d: Dictionary) -> Array:
	return [
		"HALCYON ENGINEERING  -  JOB TICKET",
		"Job %s: drive wheel housing, maintenance unit.   Stage: DESIGN" % d.job,
		"Drawings signed off 10/14. Next stage: CUT (the cut shop).",
		{"text": "last week's, sent on to the cut shop:", "hand": true},
		{"text": "UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s';" % d.last_week, "hand": true},
		{"text": "WHERE = this ONE job. no WHERE = every job on the floor moves!", "hand": true},
	]


## U88, pinned over Design's drafting board, beside the ticket: the override's first piece.
static func drawing(d: Dictionary) -> Array:
	return [
		"HALCYON ENGINEERING  -  DRAWING %s-1" % d.job,
		"DRIVE WHEEL HOUSING, MAINTENANCE UNIT.   Sheet 1 of 3",
		"Drawn: K.L.   Engineer: %s   Date: 10/14/97" % d.engineer,
	]


## U89, in the cut shop by the door to assembly.
const INTERLOCK_SHEET := [
	"GUARD INTERLOCK  -  CUT SHOP",
	"The door to assembly stays locked while any machine's guard is open.",
	"Find the open one first: machine_guards (id, machine, guard).",
	"Close only that one: guard = 'closed'.",
	{"text": "look before you close! someone's hands could be in it.", "hand": true},
]


## U90, on the foreman's desk beside the interlock sheet.
static func override_log(d: Dictionary) -> Array:
	return [
		"PLANT 10 ENGINEERING  -  OVERRIDE LOG",
		"Door overrides: log on door and lift control, then turn the key at the interlock box, gantry bay %d." % d.key_bay,
		"09/12  Saw 2, guard off for a blade change. Reason %s. - D.P." % d.reasons[0],
		"09/30  West fire exit, drill. Reason %s. - D.P." % d.reasons[1],
		"10/08  Demonstration, executive visit. Reason %s. - D.P." % d.reasons[2],
	]


## U91, in assembly on the platform's track by where it parks: the gantry's move in small.
static func platform_card(d: Dictionary) -> Array:
	return [
		"WORK PLATFORM %s  -  ASSEMBLY" % d.platform,
		"Vehicle work platform on the floor track. Controlled from the assembly terminal: work_platforms.",
		"Bay %d: parking.   Bay %d: under the mezzanine door." % [d.park, d.door_bay],
		{"text": "to the paint booth's bay: UPDATE work_platforms SET bay = %d WHERE id = '%s';" % [d.paint_bay, d.platform], "hand": true},
		{"text": "raised = 1 takes it up to the door. numbers, no quotes!", "hand": true},
		"Do not ride the platform while it travels.",
	]


## U92, in the test cell by the door into the bay.
const RELEASE_CARD := [
	"TEST CELL  -  RELEASE",
	"Passed? Release the job to staging: stage = 'STAGING'.",
	"Staging is the charging bay. Its door opens for released jobs only.",
	{"text": "same as Design's: change the stage, keep the WHERE.", "hand": true},
]


## U93, beside the release card: the lockbox's bay, for the first gantry ride.
static func run_log(d: Dictionary) -> Array:
	return [
		"TEST CELL  -  RUN LOG",
		"10/13  Job %s: cycle test. PASS. Released to staging." % d.earlier,
		"10/14  Second unit: drive test. FAIL, overheats at the wheel. Back to assembly.",
		"10/15  Override code card is back in the catwalk lockbox, gantry bay %d. Demo Friday. - T.W." % d.lockbox_bay,
	]


# --- The puzzles ---------------------------------------------------------------------

## Tonight's job's stage, by its rank in STAGES (-1 if the row's gone or the stage
## is no stage), as SQL.
static func _rank_sql(job: String) -> String:
	var cases := PackedStringArray()
	for i in STAGES.size():
		cases.append("WHEN '%s' THEN %d" % [STAGES[i], i])
	return "SELECT COALESCE((SELECT CASE upper(trim(stage)) %s ELSE -1 END FROM job_tickets WHERE id = '%s'), -1) AS rank" % [" ".join(cases), job]


## The stage-rank state of tonight's job: at `rank` or later.
static func _at_least(job: String, rank: int) -> String:
	return "SELECT (rank >= %d) AS ok FROM (%s)" % [rank, _rank_sql(job)]


## Step 1 (U122 to U124): tonight's job on to the cut shop, or any later stage.
static func release_puzzle(d: Dictionary) -> StatePuzzle:
	var p := StatePuzzle.new("lab_release", "UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s'" % d.job, _at_least(d.job, 1), "SELECT 1 AS ok", ["ok"], [
		"the shape, with the job left blank:\n" +
		"    [color=#ffffff]UPDATE job_tickets SET stage = 'CUT' WHERE id = 'enter_job_id';[/color]\n" +
		"  UPDATE job_tickets   change rows in the job tickets table\n" +
		"  SET stage = 'CUT'   send it on to the cut shop\n" +
		"  WHERE id = 'enter_job_id'   only that job. replace enter_job_id with tonight's job, at the top of the ticket on Design's desk.",
		"the ticket on Design's desk names tonight's job at the top. its handwritten line is last week's job: copy the shape, not the id. or look:\n" +
		"    [color=#ffffff]SELECT id, stage FROM job_tickets WHERE stage = 'DESIGN';[/color]",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s';[/color]" % d.job,
	])
	p.case_id = "labs"
	return p


## Step 2 (U125 to U127): every guard closed. A write that changes more than one
## guard is put back, so only closing the open one passes.
static func guard_puzzle(d: Dictionary) -> StatePuzzle:
	var p := StatePuzzle.new("lab_guard", "UPDATE machine_guards SET guard = 'closed' WHERE id = '%s'" % d.open_guard,
		"SELECT COUNT(*) = %d AND SUM(lower(trim(guard)) = 'closed') = %d AS ok FROM machine_guards" % [MACHINES.size(), MACHINES.size()], "SELECT 1 AS ok", ["ok"], [
		"look first, then close only the open one:\n" +
		"    [color=#ffffff]SELECT id, guard FROM machine_guards WHERE guard = 'open';[/color]\n" +
		"    [color=#ffffff]UPDATE machine_guards SET guard = 'closed' WHERE id = 'enter_guard_id';[/color]\n" +
		"replace enter_guard_id with the id your SELECT shows.",
		"the interlock sheet by the door says why it's locked: one machine's guard is up. look before you change anything: its id is on the machine's plate, or type\n" +
		"    [color=#ffffff]SELECT id, guard FROM machine_guards WHERE guard = 'open';[/color]",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE machine_guards SET guard = 'closed' WHERE id = '%s';[/color]" % d.open_guard,
	])
	p.case_id = "labs"
	return p


## Step 3 (U128 to U130): the platform under the high door, then raised.
static func platform_puzzle(d: Dictionary) -> StatePuzzle:
	var wp: String = d.platform
	var p := StatePuzzle.new("lab_platform", "UPDATE work_platforms SET bay = %d, raised = 1 WHERE id = '%s'" % [d.door_bay, wp],
		"SELECT bay, raised FROM work_platforms WHERE id = '%s'" % wp, "SELECT %d AS bay, 1 AS raised" % d.door_bay, ["bay", "raised"], [
		"the shape, with the bay left blank:\n" +
		"    [color=#ffffff]UPDATE work_platforms SET bay = enter_bay_number WHERE id = '%s';[/color]\n" % wp +
		"  UPDATE work_platforms   change the platform's row\n" +
		"  SET bay = enter_bay_number   move it to that bay. it's a number: no quotes\n" +
		"  WHERE id = '%s'   only that platform\n" % wp +
		"replace enter_bay_number with the bay under the mezzanine door: the platform card says which. then raise it: SET raised = 1.",
		"read the platform card by where it parks: it numbers the bays and names the one under the door. it has to be down to move:\n" +
		"    [color=#ffffff]SELECT bay, raised FROM work_platforms WHERE id = '%s';[/color]" % wp,
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE work_platforms SET bay = %d WHERE id = '%s';[/color]\n" % [d.door_bay, wp] +
		"then\n" +
		"    [color=#ffffff]UPDATE work_platforms SET raised = 1 WHERE id = '%s';[/color]\n" % wp +
		"and climb up to the door.",
	])
	p.case_id = "labs"
	return p


## Step 4 (U131 to U133): tonight's job released to staging.
static func staging_puzzle(d: Dictionary) -> StatePuzzle:
	var p := StatePuzzle.new("lab_staging", "UPDATE job_tickets SET stage = 'STAGING' WHERE id = '%s'" % d.job, _at_least(d.job, 4), "SELECT 1 AS ok", ["ok"], [
		"Design's shape, with the next stage:\n" +
		"    [color=#ffffff]UPDATE job_tickets SET stage = 'STAGING' WHERE id = 'enter_job_id';[/color]\n" +
		"enter_job_id is tonight's job, the one you sent to the cut shop. it's in your notebook.",
		"the release card by the bay door names the next stage. tonight's job is the one from Design's ticket: it's in your notebook.",
		"type this, then Enter:\n" +
		"    [color=#ffffff]UPDATE job_tickets SET stage = 'STAGING' WHERE id = '%s';[/color]" % d.job,
	])
	p.case_id = "labs"
	return p


## The pieces this run's values make (U100, U102, U103).
static func job_piece(d: Dictionary) -> Dictionary:
	return {"id": "job", "label": "Tonight's job", "value": d.job, "task": "Find tonight's job number", "where": "The job ticket on Design's desk", "blank": "enter_job_id"}


static func guard_piece(d: Dictionary) -> Dictionary:
	return {"id": "guard", "label": "The open guard", "value": d.open_guard, "task": "Find which machine's guard is open", "where": "The machine with its guard up", "blank": "enter_guard_id"}


static func bay_piece(d: Dictionary) -> Dictionary:
	return {"id": "bay", "label": "The high door's bay", "value": str(d.door_bay), "task": "Find the bay under the mezzanine door", "where": "The work platform card", "blank": "enter_bay_number"}


## The refusal for the platform's row as it stands after a write, or "" if it can go.
## `at` is where the platform is now ({"bay", "raised"}).
static func platform_refusal(db: FacilityDB, d: Dictionary, at: Dictionary) -> String:
	var wp: String = d.platform
	var rows := db.run_silent("SELECT bay, raised FROM work_platforms WHERE id = '%s'" % wp)
	if rows.size() != 1 or int(db.run_silent("SELECT COUNT(*) AS n FROM work_platforms")[0]["n"]) != 1:
		return PLATFORM_BOLTED % wp
	var bay = rows[0]["bay"]
	var raised = rows[0]["raised"]
	if typeof(bay) != TYPE_INT or typeof(raised) != TYPE_INT or bay < 1 or bay > PLATFORM_BAYS or raised < 0 or raised > 1:
		return PLATFORM_NO_BAY % [wp, PLATFORM_BAYS]
	if int(at.raised) == 1 and bay != int(at.bay):
		return PLATFORM_INTERLOCK % wp
	return ""
