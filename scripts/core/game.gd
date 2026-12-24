extends Node
## Global game state and input setup. Autoloaded as `Game`.

## The notebook gained a sticky note or a table.
signal notebook_changed
## This player added the line that answers a case's blank (add_answer).
signal answer_found(case_id: String)
## A line went into the notebook as a plain note (it answered no blank): a
## terminal row (kind "row") or a paper's line ("document").
signal line_noted(text: String, kind: String)
## One of a case's pieces was found (collect_piece): the HUD shows it.
signal piece_found(case_id: String, piece_id: String)
## A crewmate's answer just went into this player's slot for case `case_id` too
## (LevelBase._crew_answered): `by` is their name. The HUD slides it up.
signal answer_shared(case_id: String, by: String)
## This player pointed at a result cell that answers no case's slot (add_cell):
## a level can say why under the blank (blank_miss).
signal cell_missed(column: String, value: String, row: Dictionary)

const LEVELS := {
	"world": "res://scenes/world.tscn",
	"level_0": "res://scenes/level_0.tscn",
	"level_1": "res://scenes/level_1.tscn",
	"level_2": "res://scenes/level_2.tscn",
	"level_3": "res://scenes/level_3.tscn",
	"level_4": "res://scenes/level_4.tscn",
	"level_5": "res://scenes/level_5.tscn",
	"level_6": "res://scenes/level_6.tscn",
	"level_7": "res://scenes/level_7.tscn",
	"movement_gym": "res://scenes/movement_gym.tscn",
	"field_notes": "res://scenes/field_notes.tscn",
	"menu": "res://scenes/main_menu.tscn",
	"lobby": "res://scenes/lobby.tscn",
}
## The building's floors in play order: World.ROUTE's keys.
const WINGS := ["level_0", "level_1", "level_2", "level_3", "level_4", "level_5", "level_6", "level_7"]

## How the escort's story went: "unknown", "killed", "tied".
var rourke_fate := "unknown"
var has_walkie := false
## This machine's player's visitor badge, "VIS-01".."VIS-06" ("" before the front desk).
var visitor_badge_no := ""
## This player's inventory and hotbar. Each machine keeps its own (see Inventory).
var inventory := Inventory.new()
## Floor G as the crew left it the first night, for the way back through it
## (GroundCarry.read, written as Level 0's lift doors close; {} for a floor nobody
## has been through, as in a run started later).
var ground := {}
## Peer ids of the crew who have sat for a badge photo this run (GroundBadgeCam):
## their visitor badge shows it (NetPlayers.look_for).
var badge_photos: Array = []
## Did the players lock the Watcher in behind them in Level 2?
var watcher_sealed := false
## Did the players lock the Custodian out in its bay on floor 10 (Level 4)? If not,
## it can come back on later floors.
var custodian_sealed := false
## Hard mode (plan/hard-mode.md; Augustine 2026-11-18), set by the host in the lobby
## for the whole run: left down too long you die and watch; if everyone's down, the
## floor starts over. `dead_watch_only`: the dead can't talk (an extra reward).
## `wipe_new_run`: a wipe starts the whole run over with a new seed instead.
var hard_mode := false
var dead_watch_only := false
var wipe_new_run := false
## STAIR 1's first-aid cabinet on landing 5 (FirstAidCabinet): "", "open", "taken" or "taken_shut".
var first_aid := ""
## Each floor's own first-aid cabinets (KitCabinets): cabinet id -> "", "open", "taken" or "taken_shut" (FirstAidCabinet).
var first_aid_kits := {}
## Did the players learn (or get told) that CAM-2's 'live' picture was frozen?
var cam_lie_learned := false
## B2 (Level 7): how the crew beat WARDEN ("lockout", "revoke", "watchdog"; "" not
## yet), which sets his later rules and lines; and which night-shifters lived.
var warden_route := ""
var night_shift_alive: Array[String] = []
## The level the Field Notes screen is summarizing, and where "Continue" goes.
var completed_level := ""
var next_level := ""
## Every successful query the players ran, for the Field Notes screen.
var query_log: Array[String] = []
## Concepts the players have used, in the order they first used them.
var concepts_learned: Array[String] = []
## Seed for this run's randomized data (replay scenarios).
var run_seed := 0
## Who got into the van at home base, in the order they climbed in (peer ids):
## the n-th one took seat n, and arrives at Halcyon in that same seat.
var van_seating: Array[int] = []
## A new game opens in the crew's garage before the van (the World reads this).
var open_at_home := false
## Otherwise the World opens at this floor of its route (World.ROUTE): a floor picked
## from Levels is played inside the building, so its stairs lead on to the next one.
var open_at_wing := 0
## Words the crew has learned from its books, in order (see Huddle).
var book_words: Array[String] = []
## The crew hasn't got the book yet this run (the garage, before the shop bag):
## chapters earned on earlier runs stay out of the notebook until they have.
var before_book := false
## This run's crew did the garage lab's practice cases (GarageTutorial): the
## ground floor's first case page then skips how a case works.
var practiced := false
## The chapters the crew has read this run, in order: they're in the notebook's book.
var book_chapters: Array[String] = []
## Words learned off a paper this run rather than from a chapter (IS NULL, off
## Mercer's card): the terminal's buttons offer them (KeywordHelp).
var learned_words: Array[String] = []
## Queries this player's buttons have counted this run (KeywordHelp.same_query):
## the exact same query again doesn't count.
var counted_queries: Array[String] = []
## Words that reached their uses at a terminal while its puzzle was open: word ->
## that puzzle's case ("" none). Each comes off once its case is solved.
var words_waiting := {}
## The notebook is held in your hands and terminals are used on their own screens.
## Off: both open full-screen over the view, as before (a setting in the pause menu).
var diegetic_ui := true
## This player's notebook. Each machine keeps its own, so in co-op a note belongs to
## whoever picked it up. Sticky note ids, in the order found (see StickyNotes).
var notebook_notes: Array[String] = []
## Tables this player has discovered: name -> column names.
var notebook_tables := {}
## Lines this player wrote down from a terminal: {label, text, kind}.
var notebook_written: Array[Dictionary] = []
## The crew's Byte-Right work order, clipped in the notebook: the call-out they
## were hired for, as dispatch printed it (WorkOrderForm draws it). The scope is
## the job they think they're doing; the tasks are written in by hand below it.
const TICKET := {
	"company": "BYTE-RIGHT IT SERVICES",
	"tagline": "Networks - Databases - 24 hr call-outs",
	"priority": "AFTER HOURS",
	"customer": "Halcyon Data Systems",
	"site": "Halcyon main building, front entrance",
	"contact": "D. Rourke, facilities (will escort)",
	"problem": "\"database problem\", night call-out",
	"billing": "Hourly, 2 hr minimum",
	"scope": [
		"Sign in at reception. Wait for site contact.",
		"Diagnose the reported database problem.",
		"Housekeeping: tidy/reorganise tables as directed on site.",
		"Test, write up, get client sign-off.",
	],
}
## Printed lines of the work order the crew marked up in the garage briefing, as
## Maddison talked them through it (WorkOrderForm keys: "contact", "problem",
## "scope_0"...). The same on every copy.
var ticket_marks: Array[String] = []
## The ticket's task list, in the character's hand as tasks come up:
## {text, done, filled}. `filled` is what was written in once it was done.
var notebook_todo: Array[Dictionary] = []
## Case pages: one per puzzle, so everything found about it is in one place.
## {id, title, open, solved, how, tables, clues: [{text, from}]}. Clues read before
## the case opens are kept and show once it does.
var notebook_cases: Array[Dictionary] = []
## Voice line ids already jotted down this run, so a replayed line isn't jotted twice.
var notebook_jotted: Array[String] = []
## Every result cell pointed at on this floor, newest last: {column, value, row,
## query}. One that answers a case's slot before the case opens fills it when the
## slot is set (set_blank). A new floor starts it empty (mark_floor_start).
var found_cells: Array = []
## The found cell that last filled a slot (add_cell reads it after a miss).
var _filled_by: Dictionary = {}
## A level's own say on a cell its slot's rule matched (floor 10: a read-back
## counts only in a result of one row, or at the bay's panel): called with the
## case's id and the found cell {column, value, row, query, source}; false keeps
## it out of the slot, and cell_missed fires instead. Unset, every match counts.
var cell_rule: Callable
## The case this player picked in the notebook ("" for the main one): see
## case_selected. The query on screen and the typing line's example follow it.
var selected_case := ""
## Hint spots someone in the crew has found this run (find_spot): a paper read, a
## .schema run. `.hint` sends the crew to the first spot not found yet before its
## own tiers (Puzzle.spots, Terminal.next_hint).
var spots_found: Array = []
## The floor (floor_start's key) where SYSOP last explained the security policy
## after a refusal (P9b): once a floor.
var policy_explained := ""
## The job the crew was hired for is over (end_job): the work order is void, and
## tasks from then on go on the case they're for.
var job_over := false
## What a missing piece with no blank of its own would show. Every piece names
## its blank (enter_table_name, enter_sort_words), so the crew never sees this:
## a "?" reads as code elsewhere (Augustine, 2026-12-24).
const PIECE_MISSING := "????"
## Where the crew last walked onto a floor (a LEVELS key; "world" is the garage),
## and the run as it stood then: {"key", "state"}. Restarting the floor puts it
## back (restore_floor_start, Net.restart_floor).
var floor_start := {}
## Where this run started (a LEVELS key: "world" from the garage, or a floor
## picked from Levels), for starting the whole run over (Net.restart_run).
var run_start := "world"
var _run_fresh := true
## The notebook's pages: kept through a floor restart that keeps the notebook.
const NOTEBOOK_STATE := ["notebook_notes", "notebook_tables", "notebook_written", "notebook_todo", "notebook_cases", "notebook_jotted", "ticket_marks"]
## Not part of a run's progress, so a floor restart leaves them alone.
const _KEPT_ON_RESTART := ["run_seed", "open_at_home", "open_at_wing", "diegetic_ui", "floor_start", "run_start", "_run_fresh", "hard_mode", "dead_watch_only", "wipe_new_run"]


func _ready() -> void:
	_setup_input()
	ArtQuality.apply(get_tree())  # this machine's graphics quality
	new_run()


func new_run(seed_value: int = -1) -> void:
	run_seed = seed_value if seed_value >= 0 else randi()
	spots_found.clear()
	hinted_pieces.clear()
	cell_rule = Callable()
	policy_explained = ""
	open_at_home = false
	open_at_wing = 0
	floor_start = {}
	_run_fresh = true
	book_words.clear()
	book_chapters.clear()
	learned_words.clear()
	counted_queries.clear()
	words_waiting.clear()
	before_book = false
	practiced = false
	rourke_fate = "unknown"
	has_walkie = false
	visitor_badge_no = ""
	ground = {}
	badge_photos = []
	watcher_sealed = false
	custodian_sealed = false
	first_aid = ""
	first_aid_kits.clear()
	cam_lie_learned = false
	warden_route = ""
	night_shift_alive.clear()
	completed_level = ""
	next_level = ""
	query_log.clear()
	concepts_learned.clear()
	notebook_notes.clear()
	notebook_tables.clear()
	notebook_written.clear()
	notebook_todo.clear()
	ticket_marks.clear()
	notebook_cases.clear()
	notebook_jotted.clear()
	found_cells.clear()
	selected_case = ""
	job_over = false
	inventory.clear()
	van_seating.clear()


## The crew has just walked onto floor `key` (World.enter_wing, or the garage):
## remember the run as it stands, for a restart of this floor.
func mark_floor_start(key: String) -> void:
	found_cells.clear()
	selected_case = ""
	var state := {}
	for p in get_script().get_script_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not _KEPT_ON_RESTART.has(p.name):
			var v = get(p.name)
			state[p.name] = v.to_dict() if v is Inventory else (v.duplicate(true) if v is Array or v is Dictionary else v)
	floor_start = {"key": key, "state": state}


## The run back to how it was when the crew walked onto the floor they're on
## (mark_floor_start). Returns that floor's key ("" if none was marked).
## `keep_notebook`: the notebook keeps what was written in it since (hard mode's
## wipe: the floor starts over, your notes don't).
func restore_floor_start(keep_notebook := false) -> String:
	var state: Dictionary = floor_start.get("state", {})
	for name in state:
		if keep_notebook and NOTEBOOK_STATE.has(name):
			continue
		if name == "inventory":
			inventory.load_dict(state[name])
		elif state[name] is Array or state[name] is Dictionary:
			set(name, state[name].duplicate(true))
		else:
			set(name, state[name])
	return floor_start.get("key", "")


func goto(level_key: String) -> void:
	if _run_fresh and (level_key == "world" or WINGS.has(level_key)):
		run_start = level_key  # the first place a new run opens
		_run_fresh = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(LEVELS[open_for(level_key)])


## The scene `level_key` opens in. A floor of the building opens the World at that
## floor (open_at_wing), so it carries on into the next one like a full run does.
func open_for(level_key: String) -> String:
	var wing := WINGS.find(level_key)
	if wing < 0:
		return level_key
	open_at_home = false
	open_at_wing = wing
	return "world"


func log_query(sql: String) -> void:
	query_log.append(sql.strip_edges())
	var upper := sql.to_upper()
	for concept in ["SELECT", "FROM", "ORDER BY", "WHERE", "AND", "OR", "LIKE", "LIMIT", "COUNT", "GET"]:
		var pattern := RegEx.create_from_string("\\b" + concept.replace(" ", "\\s+") + "\\b")
		if pattern.search(upper) and not concepts_learned.has(concept):
			concepts_learned.append(concept)


## Add a sticky note to the notebook. False if it was already there.
func add_note(id: String) -> bool:
	if notebook_notes.has(id):
		return false
	notebook_notes.append(id)
	notebook_changed.emit()
	return true


## Learn a word off a paper (KeywordHelp.PAPER_TOKENS): the terminal's buttons
## offer it from now on, this run. True if it's new.
func learn_word(word: String) -> bool:
	if learned_words.has(word):
		return false
	learned_words.append(word)
	return true


## Record a table on the notebook's Tables page, and the columns seen so far
## (all of them after .schema or SELECT *, a query's own result columns after
## any other): `columns` adds to those already written down, never wipes them,
## and empty lists only the table's name.
func discover_table(table: String, columns: Array) -> void:
	var had: Array = notebook_tables.get(table, [])
	var merged: Array = columns.duplicate() if had.all(func(c): return columns.has(c)) else had.duplicate()
	for c in columns:
		if not merged.has(c):
			merged.append(c)
	if notebook_tables.has(table) and had == merged:
		return
	notebook_tables[table] = merged
	_seen_tables()
	notebook_changed.emit()


## Write a terminal line into the notebook, under the player's own label. It goes
## on `case_id`'s page (at a terminal: the case its hints are for), else on the
## case this player has selected in the notebook, else the case being worked on
## (current_case), or on Floor notes.
func write_note(label: String, text: String, kind: String, case_id: String = "") -> void:
	if case_id == "" or not case_info(case_id).get("open", false):
		var picked := case_info(selected_case)
		case_id = selected_case if picked.get("open", false) and not picked.get("solved", false) else current_case()
	notebook_written.append({"label": label, "text": text, "kind": kind, "case": case_id})
	notebook_changed.emit()
	line_noted.emit(text, kind)


## This player pointed at line `text` (`kind`: "document", "row", ...) and it
## answers nothing the page needs: nothing is written down (Augustine, 2026-12-12:
## "the only things that will actually be added to the notebook should be things
## that will matter"), but a level listening to line_noted can still say why it
## isn't the one (blank_miss). Returns that pencil note, or "" if none was given.
func point_at(text: String, kind: String) -> String:
	var b: Dictionary = case_info(page_case()).get("blank", {})
	b.erase("miss")  # a new point: the last one's note no longer applies
	line_noted.emit(text, kind)
	return str(b.get("miss", ""))


## Keep a note under Other notes on the Cases page, whatever case is open: a fact
## with no case of its own, or (with `case_id`) for a case that isn't open yet,
## whose page it moves to once it opens.
func note_aside(label: String, text: String, kind: String, case_id: String = "") -> void:
	notebook_written.append({"label": label, "text": text, "kind": kind, "case": case_id})
	notebook_changed.emit()


## The case being worked on, and the only one the notebook shows: the newest open,
## unsolved case, a real one before a side case. "" when there's nothing open.
func current_case() -> String:
	for c in notebook_cases:
		if c.open and not c.solved and not c.get("optional", false):
			return c.id
	for c in notebook_cases:
		if c.open and not c.solved:
			return c.id
	return ""


## The case this player has selected: the one they picked in the notebook while
## it's open and unsolved, else the main case (main_case). "" for none.
func case_selected() -> String:
	if selected_case != "":
		var c := case_info(selected_case)
		if c.get("open", false) and not c.get("solved", false):
			return selected_case
	return main_case()


## Side cases open alongside the current one, newest first: optional ones the crew
## can look into, which never take the page from the case they're on.
func side_cases() -> Array:
	var on := current_case()
	return notebook_cases.filter(func(c): return c.open and not c.solved and c.id != on)


## A line under the case's question, in pencil: how the case board itself works,
## for the floor that teaches it. Rare: most cases explain themselves. `hunt` goes
## under its pieces until one is found; `terminal` names where the finished query
## is typed ("the terminal" if not given).
func set_case_note(id: String, text: String, hunt := "", terminal := "") -> void:
	var c := _case(id)
	c["note"] = text
	c["hunt"] = hunt
	c["terminal"] = terminal
	notebook_changed.emit()


## What to do about case `id`, in the imperative, or "" if it was never said.
func case_objective(id: String) -> String:
	return str(case_info(id).get("objective", ""))


## A new task on the job ticket; the one before it is ticked off. "" ticks off
## the current task and adds nothing. False if nothing changed. Once the job is
## over (end_job), a task is the current case's: it goes on that case's
## checklist, not the void work order. `text` is what to do (the task's details);
## `title`, if it has one, how the crew feels about it (HUD.todo).
func set_todo(text: String, title := "") -> bool:
	if text != "" and current_todo() == text:
		return false
	var changed := false
	for t in notebook_todo:
		if not t.done:
			t.done = true
			changed = true
	if text != "":
		notebook_todo.append({"text": text, "title": title, "done": false, "filled": "", "case": current_case() if job_over else ""})
		changed = true
	if changed:
		notebook_changed.emit()
	return changed


## Write something in beside a task once it's done ("used memo_fragments"), so
## later levels can read back what the crew did. False if there's no such task.
func ticket_fill(task: String, filled: String) -> bool:
	for i in range(notebook_todo.size() - 1, -1, -1):
		if notebook_todo[i].text == task:
			notebook_todo[i].filled = filled
			notebook_changed.emit()
			return true
	return false


## The whole job ticket as data: the printed lines, its work order number and the
## tasks. For later levels to reverse-engineer.
func ticket() -> Dictionary:
	var t := TICKET.duplicate()
	t["order"] = ticket_number()
	t["caller"] = Level0Data.caller_line(run_seed)  # who placed the call: not the contact
	t["tasks"] = notebook_todo.duplicate(true)
	t["void"] = job_over
	t["marks"] = ticket_marks.duplicate()
	return t


## Mark a printed line of the work order (a ticket_marks key). False if it already was.
func mark_ticket(key: String) -> bool:
	if ticket_marks.has(key):
		return false
	ticket_marks.append(key)
	notebook_changed.emit()
	return true


## The work order number, the same all run.
func ticket_number() -> String:
	return "WO-%05d" % (run_seed % 100000)


## Everything a case page can have, for a case made before it could (an old save).
const CASE_DEFAULTS := {"pieces": [], "query": "", "steps": [], "optional": false, "early": {}, "endings": [], "ending": "", "routes": [], "assemble": true, "objective": "", "note": "", "hunt": "", "terminal": ""}


func _case(id: String) -> Dictionary:
	for c in notebook_cases:
		if c.id == id:
			for k in CASE_DEFAULTS:
				if not c.has(k):
					c[k] = CASE_DEFAULTS[k].duplicate() if CASE_DEFAULTS[k] is Array or CASE_DEFAULTS[k] is Dictionary else CASE_DEFAULTS[k]
			return c
	var c := {"id": id, "title": "", "open": false, "solved": false, "how": "", "tables": [], "clues": [],
		"pieces": [], "query": "", "steps": [], "optional": false, "early": {}, "endings": [], "ending": "", "routes": [], "assemble": true,
		"objective": "", "note": "", "hunt": "", "terminal": ""}
	notebook_cases.append(c)
	return c


## Open a case page: `title` is the question, never its answer; `tables` are the
## ones that matter (the page only names those this player has found); `objective`
## is the one thing to do about it, in the imperative, which the HUD and the top of
## the case page both show. True if new.
func open_case(id: String, title: String, tables: Array = [], objective: String = "") -> bool:
	var c := _case(id)
	if c.open:
		return false
	c.title = title
	c.open = true
	c.objective = objective
	c["floor"] = str(floor_start.get("key", ""))  # its bookmark is on this floor's Cases tab
	c.tables = tables.duplicate()
	# The newest open case goes on top.
	notebook_cases.erase(c)
	notebook_cases.insert(0, c)
	notebook_changed.emit()
	# Its slot was set before it opened: a cell pointed at earlier answers it now.
	var b: Dictionary = c.get("blank", {})
	if b.has("cell") and b.filled == "":
		for f in found_cells:
			if _cell_counts(id, b.cell, f):
				_fill_from_cell(id, f)
				break
	return true


## Someone in the crew found hint spot `id` (LevelBase.found_spot keeps every
## machine the same). True if new.
func find_spot(id: String) -> bool:
	if id == "" or spots_found.has(id):
		return false
	spots_found.append(id)
	return true


func spot_found(id: String) -> bool:
	return spots_found.has(id)


## Note a clue on a case page (once). `from` says where it was read. True if new.
func add_clue(id: String, text: String, from: String) -> bool:
	var c := _case(id)
	for k in c.clues:
		if k.text == text:
			return false
	c.clues.append({"text": text, "from": from})
	notebook_changed.emit()  # an unopened case's clue waits in Floor notes
	return c.open


## Close a case: solved, with what was found written in.
func solve_case(id: String, how: String) -> void:
	var c := _case(id)
	if c.solved:
		return
	c.solved = true
	c.how = how
	# However they got there, the board is complete: what they didn't pick up on
	# the way, they knew.
	for p in c.get("pieces", []):
		p.found = true
	for st in c.get("steps", []):
		st.done = true
	c["fresh_solve"] = true  # the notebook shows it solved, once, before filing it
	notebook_changed.emit()
	var net := get_node_or_null("/root/Net")
	if net and net.profile:
		net.profile.close_case(id, c.title, how)  # for the garage's back-office PC


## Give case `id` a blank for its answer, under its question: "Ext. 4815 belongs
## to: ______". It's filled by adding the line that answers it to the notebook (a
## line on a paper, or an old-style terminal line) with every one of `needles` in
## it; `value` is what's written in.
## `cell` makes it a find step solved by pointing at a result cell (add_cell):
## {column, values, rows}, as Puzzle.answer_slot builds it. The cell must be in
## `column` and hold one of `values` (whole, any case); if its row also shows a
## naming column that `rows` has (an id, a name), the row must be an answer row.
## A count is {column "" (any name: COUNT(*), n), values, only: true}: the cell
## must be its result's only one. `also` lists values one of the row's other cells
## must hold (a room with its count beside it). A slot with more than one value
## writes in the one pointed at (Mercer's two boxes, a line each).
## A cell pointed at before this (on this floor) fills it now.
## A case whose steps each have an answer sets its next slot once the last is
## filled: the filled one is kept (case "answered") and still shows on its page.
func set_blank(id: String, prompt: String, needles: Array, value: String, cell: Dictionary = {}) -> void:
	var c := _case(id)
	var was: Dictionary = c.get("blank", {})
	if not was.is_empty() and str(was.filled) != "":
		if not c.has("answered"):
			c["answered"] = []
		c.answered.append(was)
	c["blank"] = {"prompt": prompt, "needles": needles.map(func(n): return str(n).to_lower()), "value": value, "filled": "", "fresh": false}
	if not cell.is_empty():
		c.blank["cell"] = {
			"column": str(cell.get("column", "")).to_lower(),
			"only": cell.get("only", false),
			"values": cell.get("values", [value]).map(func(v): return _norm(v)),
			"also": cell.get("also", []).map(func(v): return _norm(v)),
			"rows": cell.get("rows", []).map(func(r: Dictionary):
				var out := {}
				for k in r:
					out[str(k).to_lower()] = _norm(r[k])
				return out),
		}
	if c.open:
		notebook_changed.emit()
	if c.blank.has("cell"):
		for f in found_cells:
			if _cell_counts(id, c.blank.cell, f):
				_fill_from_cell(id, f)
				break


static func _norm(v: Variant) -> String:
	return ("NULL" if v == null else str(v)).strip_edges().to_lower()


## Whether a cell in `column` holding `value`, in a row showing `row` (column ->
## value), answers slot `cell` (set_blank).
static func _fills_cell(cell: Dictionary, column: String, value: String, row: Dictionary) -> bool:
	if (cell.column != "" and _norm(column) != cell.column) or not cell.values.has(_norm(value)):
		return false
	if cell.get("only", false) and row.size() > 1:
		return false  # a count: the result's only cell, not a number in a wider row
	var also: Array = cell.get("also", [])
	if not also.is_empty() and not row.keys().any(func(k): return _norm(k) != _norm(column) and also.has(_norm(row[k]))):
		return false
	if cell.rows.is_empty():
		return true
	var shown := {}
	for k in row:
		shown[_norm(k)] = _norm(row[k])
	# Only the naming columns this row shows count: SELECT zone FROM doors names none.
	var names: Array = cell.rows[0].keys().filter(func(k): return shown.has(k))
	if names.is_empty():
		return true
	return cell.rows.any(func(r: Dictionary): return names.all(func(k): return r.get(k) == shown[k]))


## Found cell `f` answers case `id`'s slot `cell`: its rule matches, and the
## level's cell_rule (if any) agrees.
func _cell_counts(id: String, cell: Dictionary, f: Dictionary) -> bool:
	if not _fills_cell(cell, f.column, f.value, f.row):
		return false
	return not cell_rule.is_valid() or cell_rule.call(id, f)


## The crew points at a result cell: `value`, in `column`, in a row showing `row`
## (column -> value), put on screen by `query`. If it answers an open case's slot,
## it's written in there and answer_found fires (true). Either way it's kept for
## this floor: a case whose slot it answers that opens later takes it then.
func add_cell(column: String, value: String, row: Dictionary = {}, query: String = "", source: String = "terminal") -> bool:
	var f := {"column": column, "value": value, "row": row.duplicate(), "query": query.strip_edges(), "source": source}
	found_cells.append(f)
	for c in notebook_cases:
		var b: Dictionary = c.get("blank", {})
		if c.open and not c.solved and b.has("cell") and b.filled == "" and _cell_counts(c.id, b.cell, f):
			return _fill_from_cell(c.id, f)
	# A level may take a cell no slot's rule matches as its answer after all
	# (floor 18: a room in a list of Mercer's boxes): then it's in.
	_filled_by = {}
	cell_missed.emit(column, value, row)
	return is_same(_filled_by, f)


## The open, unsolved case `id`'s slot is answered by found cell `f`: write the
## value in, with the query that found it, and fire answer_found.
func _fill_from_cell(id: String, f: Dictionary) -> bool:
	var c := case_info(id)
	var b: Dictionary = c.get("blank", {})
	if b.get("cell", {}).get("values", []).size() > 1 and str(b.get("filled", "x")) == "":
		b.value = str(f.value)  # whichever of them was pointed at
	if not c.get("open", false) or c.get("solved", false) or not fill_blank(id):
		return false
	c.blank["source"] = f.source
	if f.query != "":
		c.blank["query"] = f.query
	answer_found.emit(id)
	_filled_by = f  # after: a next step's slot filled meanwhile doesn't count
	return true


## Whether `value` in `column` (in a row showing `row`) is the answer to an open
## case's slot: the screen nudges a crew that leaves it there (TerminalUI).
func answers_cell(column: String, value: String, row: Dictionary = {}) -> String:
	for c in notebook_cases:
		var b: Dictionary = c.get("blank", {})
		if c.open and not c.solved and b.has("cell") and b.filled == "" and _fills_cell(b.cell, column, value, row):
			return c.id
	return ""


## The open, unsolved case whose empty blank `text` answers, or "". A slot solved
## by pointing at a cell (set_blank's `cell`) isn't answered by a whole terminal
## line (`source` "terminal"): the cell is the answer, not the row around it.
func answers(text: String, source: String = "") -> String:
	var low := text.to_lower()
	for c in notebook_cases:
		var b: Dictionary = c.get("blank", {})
		if source == "terminal" and b.has("cell"):
			continue
		if c.open and not c.solved and not b.is_empty() and b.filled == "" and b.needles.all(func(n): return low.contains(n)):
			return c.id
	return ""


## Write case `id`'s answer into its blank. `fresh`: the notebook writes it in
## before your eyes the next time it shows the page. True if it was empty.
func fill_blank(id: String, fresh := true) -> bool:
	var b: Dictionary = case_info(id).get("blank", {})
	if b.is_empty() or b.filled != "":
		return false
	b.filled = b.value
	b.fresh = fresh
	notebook_changed.emit()
	return true


## Pencil `text` under case `id`'s empty blank: why the line just added didn't
## fill it, in place of any earlier one. False if it's already what's written
## there, or the blank is filled.
func blank_miss(id: String, text: String) -> bool:
	var b: Dictionary = case_info(id).get("blank", {})
	if b.is_empty() or b.filled != "" or b.get("miss", "") == text:
		return false
	b["miss"] = text
	notebook_changed.emit()
	return true


## The player is adding `text` to their notebook: if it answers a case's blank,
## it goes in that blank instead, and answer_found fires. True if it did.
## `source` says where the line was ("document", "terminal"): a level can tell
## which way the crew found it (find_route).
func add_answer(text: String, source: String = "") -> bool:
	var id := answers(text, source)
	if id == "" or not fill_blank(id):
		return false
	case_info(id).blank["source"] = source
	answer_found.emit(id)
	return true


## Case `id` starts a step over: pieces `piece_ids` are missing again, and its
## slot is empty (not kept as answered). Floor 22's re-keyed lab.
func forget(id: String, piece_ids: Array) -> void:
	var c := _case(id)
	for p in c.get("pieces", []):
		if piece_ids.has(p.id):
			p.found = false
			p.erase("from")
			p.erase("by")
	for k in piece_ids:
		c.get("early", {}).erase(k)
	var b: Dictionary = c.get("blank", {})
	if not b.is_empty():
		b.filled = ""
		b.erase("miss")
	notebook_changed.emit()


## Case `id`'s slot answered last: its slot now if that's filled, else the one
## before it (set_blank moved on). {} if none is.
func last_answer(id: String) -> Dictionary:
	var c := case_info(id)
	var b: Dictionary = c.get("blank", {})
	if not b.is_empty() and str(b.filled) != "":
		return b
	var done: Array = c.get("answered", [])
	return done[-1] if not done.is_empty() else {}


func case_info(id: String) -> Dictionary:
	for c in notebook_cases:
		if c.id == id:
			return c
	return {}


## The crew jots down a spoken line that sets a task or states a needed fact, so a
## player who missed it can read it back (plan/teaching/dialogue-notes-and-commentary.md).
## `line` is its VoiceLines entry: "jot" is the paraphrase; "todo": true puts it on the
## work order, "case" on that case page if it's open, otherwise under Other notes.
## Secret lines are never jotted, and each line only once a run. True if jotted.
func jot(id: String, line: Dictionary) -> bool:
	var text := str(line.get("jot", ""))
	if text == "" or line.get("secret", false) or id in notebook_jotted:
		return false
	notebook_jotted.append(id)
	var who := str(line.get("speaker", ""))
	if not who in ["PA", "WARDEN"]:
		who = who.capitalize()  # as the subtitle names them, never the cast list's "who"
	if line.get("todo", false):
		set_todo(text)
	elif case_info(str(line.get("case", ""))).get("open", false):
		add_clue(line["case"], text, who)
	else:
		# A fact with no case of its own, or whose case isn't open (yet, or on a floor
		# that opens none), goes under Other notes, whatever case is open.
		note_aside(who, text, "jot")
	return true


# --- Case pieces ------------------------------------------------------------
# A case says up front which pieces its main route needs (a table, a column, a
# value, a word from the book), each found somewhere on the floor. Found ones
# fill in on its page and in its query; the HUD counts them. Other ways in
# (routes) and endings are listed but hidden until found.

## Give case `id` its pieces: [{id, label, value, task, where, seen_in?}].
## `task` is its line on the case's checklist, `where` the vague nudge shown
## while it's missing, `seen_in` a table whose columns (on the Tables page) show
## it. `query` is the query with {piece_id} where each piece goes. `steps` are
## the checklist's lines after the pieces: [{id, text}], ticked by tick_step
## and all ticked when it's solved. An `optional` case is a side case: the HUD
## counts only the main one. Calling it again (a case that grows) keeps the
## pieces and steps already found or ticked, and so do pieces found before it.
## A piece's `blank` names its slot while it's missing, as the hint does
## (enter_column_name). A word from the book (`word`: true, such as ORDER BY)
## names its slot by what it does (enter_sort_words).
func set_pieces(id: String, pieces: Array, query: String = "", steps: Array = [], optional: bool = false) -> void:
	var c := _case(id)
	var old: Array = c.pieces
	c.pieces = []
	for p in pieces:
		var piece: Dictionary = p.duplicate()
		var was := {}
		for o in old:
			if o.id == piece.id and o.found:
				was = o
		piece["found"] = c.solved or c.early.has(piece.id) or not was.is_empty()
		piece["from"] = str(was.from) if not was.is_empty() else str(c.early.get(piece.id, ""))
		c.pieces.append(piece)
	c.query = query
	var ticked: Array = c.steps.filter(func(st): return st.done).map(func(st): return st.id)
	c.steps = steps.map(func(st): return {"id": st.id, "text": st.text, "where": str(st.get("where", "")), "done": c.solved or ticked.has(st.id)})
	c.optional = optional
	_seen_tables()
	notebook_changed.emit()


## Case `id`'s piece `piece_id` is found; `from` says where, and `by` names the
## crewmate who found it (co-op; "" for this player or no one). One found before
## its case says what pieces it has is kept for then. True if it's newly found.
func collect_piece(id: String, piece_id: String, from: String = "", by: String = "") -> bool:
	var c := _case(id)
	var p := _piece(c, piece_id)
	if p.is_empty():
		if c.early.has(piece_id):
			return false
		c.early[piece_id] = from
		return true
	if p.found:
		return false
	p.found = true
	p.from = from
	p.by = by
	notebook_changed.emit()
	piece_found.emit(id, piece_id)
	return true


func _piece(c: Dictionary, piece_id: String) -> Dictionary:
	for p in c.get("pieces", []):
		if p.id == piece_id:
			return p
	return {}


## Is case `id`'s piece `piece_id` found (or was it found before the case said)?
func has_piece(id: String, piece_id: String) -> bool:
	var c := case_info(id)
	if c.is_empty():
		return false
	var p := _piece(c, piece_id)
	return p.found if not p.is_empty() else c.get("early", {}).has(piece_id)


## Pieces whose table has turned up on the Tables page are found: a table piece
## once its name is there, a column piece once that table's columns are.
func _seen_tables() -> void:
	for c in notebook_cases:
		for p in c.get("pieces", []):
			var t := str(p.get("seen_in", ""))
			if p.found or not notebook_tables.has(t):
				continue
			if str(p.get("value", "")) == t or notebook_tables[t].has(p.get("value", "")):
				collect_piece(c.id, p.id, "Tables page")


## A crewmate's query read `table`: pieces seen in it are found for this player
## too (it's one crew), without it going on this player's Tables page.
func see_table_pieces(table: String, from: String) -> void:
	for c in notebook_cases:
		for p in c.get("pieces", []):
			if not p.found and p.get("seen_in", "") == table:
				collect_piece(c.id, p.id, from)


func pieces_found(id: String) -> int:
	return case_info(id).get("pieces", []).filter(func(p): return p.found).size()


func pieces_total(id: String) -> int:
	return case_info(id).get("pieces", []).size()


## Tick a step on case `id`'s checklist. True if it was unticked.
func tick_step(id: String, step_id: String) -> bool:
	for st in case_info(id).get("steps", []):
		if st.id == step_id and not st.done:
			st.done = true
			notebook_changed.emit()
			return true
	return false


## Case `id`'s query so far: each found piece written in, each missing one
## named by its blank (enter_column_name, enter_sort_words). A case
## that doesn't assemble (see set_assemble) stays the bare shape.
func case_query(id: String) -> String:
	var c := case_info(id)
	var q: String = c.get("query", "")
	var assemble: bool = c.get("assemble", true)
	for p in c.get("pieces", []):
		q = q.replace("{%s}" % p.id, str(p.value) if p.found and assemble else str(p.get("blank", PIECE_MISSING)))
	return q


## A puzzle under pressure is put together by the crew, not the notebook: with
## `on` false, case `id`'s page still lists the pieces found, but its query so
## far never writes them in.
func set_assemble(id: String, on: bool) -> void:
	_case(id).assemble = on
	notebook_changed.emit()


## A hint for case `id` just printed `text`: each piece whose value the query
## in it shows (white on the screen) is found, from SYSOP. Prose doesn't count.
func note_hint(id: String, text: String) -> void:
	var c := case_info(id)
	if not c.get("open", false) or c.solved:
		return
	var shown := ""
	for m in RegEx.create_from_string("\\[color=#ffffff\\]([\\s\\S]*?)\\[/color\\]").search_all(text):
		shown += m.get_string(1) + "\n"
	for p in c.get("pieces", []):
		if not p.found and hint_shows(shown, str(p.value)):
			collect_piece(id, p.id, "SYSOP")


## Does `text` show `value`? Names match as whole words, any case; signs (>) as is.
static func hint_shows(text: String, value: String) -> bool:
	if value == "":
		return false
	var low := text.to_lower()
	var v := value.to_lower()
	if not v.substr(0, 1).is_valid_identifier() and not v.substr(0, 1).is_valid_int():
		return low.contains(v)
	var re := RegEx.create_from_string("(?<![A-Za-z0-9_])" + _regex_escape(v) + "(?![A-Za-z0-9_])")
	return re.search(low) != null


static func _regex_escape(s: String) -> String:
	var out := ""
	for ch in s:
		out += ("\\" + ch) if "\\.^$|?*+()[]{}'".contains(ch) else ch
	return out


## Case `id`'s checklist, in order: [{text, done}]. Its pieces' tasks, then its
## steps, then (once the job is over) the tasks set while on it.
func case_checklist(id: String) -> Array:
	var c := case_info(id)
	var out: Array = []
	for p in c.get("pieces", []):
		out.append({"text": str(p.get("task", p.label)), "done": p.found})
	for st in c.get("steps", []):
		out.append({"text": st.text, "done": st.done})
	for t in notebook_todo:
		if t.get("case", "") == id and id != "":
			out.append({"text": t.text, "title": t.get("title", ""), "done": t.done or c.get("solved", false)})
	return out


## What to do next on case `id`: the first unticked line of its checklist, or "".
func case_next(id: String) -> String:
	for line in case_checklist(id):
		if not line.done:
			return line.get("title", "") if line.get("title", "") != "" else line.text
	return ""


## The one thing to do now on case `id`, as its page's Next line says it: the
## first piece not found yet (its task, and where to look), else the first step
## not ticked, else (once the job is over) its task. {text, where, piece | step}.
## {} when there's nothing left to do on it.
func case_step(id: String) -> Dictionary:
	var c := case_info(id)
	if c.is_empty() or c.get("solved", false):
		return {}
	for p in c.get("pieces", []):
		if not p.found:
			return {"text": str(p.get("task", p.label)), "where": str(p.get("where", "")), "piece": str(p.id)}
	for st in c.get("steps", []):
		if not st.done:
			return {"text": str(st.text), "where": str(st.get("where", "")), "step": str(st.id)}
	for t in notebook_todo:
		if t.get("case", "") == id and not t.done:
			return {"text": str(t.text), "where": ""}
	return {}


## The case the notebook's page is on: the one the player picked (selected_case)
## while it's open and unsolved, else the newest open, unsolved main case. A side
## case never takes the page by itself: with only side cases open, the page is
## the work order, with a line for each. "" for none.
func page_case() -> String:
	var picked := case_info(selected_case) if selected_case != "" else {}
	if picked.get("open", false) and not picked.get("solved", false):
		return selected_case
	for c in notebook_cases:
		if c.open and not c.solved and not c.get("optional", false):
			return c.id
	return ""


## Floors where the Next line keeps where to look to itself until .hint has said
## it (the guidance ramp's "On your own" stage: floors 9, B1 and B2).
const WHERE_UNTIL_HINTED := ["level_5", "level_6", "level_7"]
## Pieces whose place .hint has given ("case:piece"): their where shows from then on.
var hinted_pieces: Array = []


## .hint has just pointed at the place for case `id`'s piece `piece_id`.
func hint_given(id: String, piece_id: String) -> void:
	var key := "%s:%s" % [id, piece_id]
	if piece_id != "" and not hinted_pieces.has(key):
		hinted_pieces.append(key)
		notebook_changed.emit()


## What the notebook's page and the case chip say to do now (Augustine, 2026-12-11:
## "they should be told what to find, what their next step is"): the page case's
## step, under the task's title (how the crew feels about it), or with no case the
## task on the work order. {text, where, title, case, piece | step}; {} for nothing.
## `where` is "" on a floor that keeps it until .hint has given it.
func next_line() -> Dictionary:
	var todo: Dictionary = notebook_todo[-1] if not notebook_todo.is_empty() and not notebook_todo[-1].done else {}
	var id := page_case()
	var out := case_step(id) if id != "" else {}
	if out.is_empty():
		if id != "" or todo.is_empty():
			return {}
		out = {"text": str(todo.text), "where": ""}
	else:
		out["case"] = id
	out["title"] = str(todo.get("title", ""))
	if out.has("piece") and WHERE_UNTIL_HINTED.has(str(floor_start.get("key", ""))) \
			and not hinted_pieces.has("%s:%s" % [id, out.piece]):
		out.where = ""
	return out


## The main case being worked on: the newest open, unsolved, not optional one
## with pieces to find, or failing that the newest open, unsolved, not optional
## one (floors whose cases have no pieces). "" if none. The HUD shows it in the
## corner, counting its pieces if it has any.
func main_case() -> String:
	var plain := ""
	for c in notebook_cases:
		if c.open and not c.solved and not c.get("optional", false):
			if not c.get("pieces", []).is_empty():
				return c.id
			if plain == "":
				plain = c.id
	return plain


## Solved cases, newest first: the notebook keeps them under Completed cases.
func completed_cases() -> Array:
	return notebook_cases.filter(func(c): return c.open and c.solved)


## The endings case `id` can have: [{id, name, hint}]. `hint` is the vague line
## shown for one not found yet.
func set_endings(id: String, endings: Array) -> void:
	_case(id).endings = endings.duplicate(true)
	notebook_changed.emit()


## How case `id` ended this time. Each ending found is kept on the player's
## profile ("ending:<case>:<ending>"), so the case shows it as found on later runs.
func reach_ending(id: String, ending_id: String) -> void:
	_case(id).ending = ending_id
	_earn("ending:%s:%s" % [id, ending_id])
	notebook_changed.emit()


## The other ways into case `id` (besides its main route): [{id, name}].
func set_routes(id: String, routes: Array) -> void:
	var c := _case(id)
	c.routes = routes.map(func(r): return {"id": r.id, "name": r.name, "found": c.get("routes_found", []).has(r.id)})
	notebook_changed.emit()


## This player found another way into case `id`. Kept on their profile like an
## ending. True if it's new this run.
func find_route(id: String, route_id: String) -> bool:
	var c := _case(id)
	var found: Array = c.get("routes_found", [])
	if found.has(route_id):
		return false
	found.append(route_id)
	c["routes_found"] = found
	for r in c.routes:
		if r.id == route_id:
			r.found = true
	_earn("route:%s:%s" % [id, route_id])
	notebook_changed.emit()
	return true


## Has this player ever found `source` ("ending:..."/"route:..."), this run or an earlier one?
func ever_found(source: String) -> bool:
	var net := get_node_or_null("/root/Net")
	return net != null and net.get("profile") != null and net.profile.earned.has(source)


func _earn(source: String) -> void:
	var net := get_node_or_null("/root/Net")
	if net and net.get("profile") != null:
		net.earn(source)


## The job the crew was hired for is over: the work order is void from now on
## and Tab opens on the case instead.
func end_job() -> void:
	if job_over:
		return
	job_over = true
	notebook_changed.emit()


## The task the player is on now, or "".
func current_todo() -> String:
	return notebook_todo[-1].text if not notebook_todo.is_empty() and not notebook_todo[-1].done else ""


## The notebook as plain data, for saving.
func notebook_data() -> Dictionary:
	return {"notes": notebook_notes.duplicate(), "tables": notebook_tables.duplicate(true), "written": notebook_written.duplicate(true), "todo": notebook_todo.duplicate(true), "cases": notebook_cases.duplicate(true), "jotted": notebook_jotted.duplicate(), "job_over": job_over}


func load_notebook(data: Dictionary) -> void:
	notebook_notes.assign(data.get("notes", []))
	notebook_tables = data.get("tables", {}).duplicate(true)
	notebook_written.assign(data.get("written", []))
	notebook_todo.assign(data.get("todo", []))
	notebook_cases.assign(data.get("cases", []))
	notebook_jotted.assign(data.get("jotted", []))
	job_over = data.get("job_over", false)
	notebook_changed.emit()


func _setup_input() -> void:
	_bind_keys("move_forward", [KEY_W, KEY_UP])
	_bind_keys("move_back", [KEY_S, KEY_DOWN])
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("sprint", [KEY_SHIFT])
	_bind_keys("crouch", [KEY_CTRL, KEY_C])
	_bind_keys("jump", [KEY_SPACE])
	_bind_keys("interact", [KEY_E])
	_bind_keys("alt_interact", [KEY_X])
	_bind_keys("flashlight", [KEY_F])
	_bind_keys("pause", [KEY_ESCAPE])
	_bind_keys("notebook", [KEY_TAB])
	_bind_keys("inventory", [KEY_I])
	_bind_keys("sit", [KEY_Z])
	_bind_keys("throw", [KEY_G])
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", click)
	if not InputMap.has_action("block"):
		InputMap.add_action("block")
		var right := InputEventMouseButton.new()
		right.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("block", right)
	PadInput.bind()  # gamepad buttons for all of the above
	InputGlyphs.watch(self)  # prompts follow the keyboard or pad, whichever was used last


func _bind_keys(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
