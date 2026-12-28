extends RefCounted
## Lost-player walkthroughs. A "lost player" knows no SQL. It remembers everything it
## was taught, and never guesses. It may use only:
##   - the cumulative taught set: every terminal line and sticky note it has seen in
##     earlier puzzles and levels (each one a line it could have saved with "write note"),
##   - what is on the terminal screen and in the world around it right now.
## It types only queries written out in full on the screen, and asks .hint when it runs
## out of those. tests/curriculum.gd declares what each puzzle teaches and needs: a
## puzzle fails if it needs something outside the taught set before any hint, or if
## something it teaches never appears on a terminal line or sticky note. Physical steps
## (a rack, a PIN, a breaker) must be readable off the screen. Plays the floors in order
## so the taught set carries between levels. Owned by the Teaching and UX thread.
##
## Known teaching gaps are reported as GAP lines instead of failures, so the suite
## stays green while the owning thread fixes them. When a gap is fixed, its check
## prints FIXED: move it to a normal check() then.

## Journey through JavaScript's words (B1 on), and the calls a script makes.
const JS_KEYWORDS := ["let", "const", "if", "while", "for", "await sleep", "console.log", "db.query", "api.get", "api.post", "api.patch", "!=="]
const KEYWORDS := ["SELECT", "FROM", "WHERE", "AND", "OR", "ORDER BY", "DESC", "LIKE", "LIMIT", "COUNT", "GET", ">", "COLUMNS", "DISTINCT", "GROUP BY", "IS NULL", "UPDATE", "SET", "INSERT INTO", "VALUES", "PATCH", "POST"] + JS_KEYWORDS
## Concepts that aren't one capitalised word: comparing a column with a value, and
## picking columns instead of *. Script words match only as code ("let key =",
## "if ("), so prose like "if you're stuck" never counts as having shown one.
const KEYWORD_PATTERNS := {
	">": "\\w\\s*>=?\\s*(['\\d?]|enter_)",
	"COLUMNS": "\\bSELECT\\s+\\w+\\s*,",
	"let": "\\blet\\s+\\w+\\s*=",
	"const": "\\bconst\\s+\\w+",
	"if": "\\bif\\s*\\(",
	"while": "\\bwhile\\s*\\(",
	"for": "\\bfor\\s*\\(",
	"await sleep": "\\bawait\\s+sleep\\s*\\(",
	"console.log": "\\bconsole\\.log\\s*\\(",
	"db.query": "\\bdb\\.query\\s*\\(",
	"api.get": "\\bapi\\.get\\s*\\(",
	"api.post": "\\bapi\\.post\\s*\\(",
	"api.patch": "\\bapi\\.patch\\s*\\(",
	"!==": "!==",
}

var t: SceneTree
var _check: Callable
var gaps := 0
const Curriculum := preload("res://tests/curriculum.gd")
## How far from a terminal a sign or paper still counts as in its room, in metres.
const ROOM_REACH := 8.0
## The same, on the floor being walked: a doubled floor's rooms are bigger (floor
## 18's reading room holds the desk's papers within 16.5 m, the tally beyond them).
var room_reach := ROOM_REACH

## Everything the player has been shown so far on terminals and sticky notes: the
## lines it could have written into its notebook. It remembers all of it.
var taught := ""
## keyword -> "safe" or "threat": how the player was placed when it first had to use it.
var first_use := {}
## keyword -> the puzzle that first needed it.
var first_use_by := {}
## The puzzles this part walked (a stale marker is only stale on a walked puzzle).
var walked := {}
var used_under_threat := {}


## `part` splits the walks across CI groups, since the paced walks are slow: "main"
## walks every floor up to 10 with lab seed 11 and runs the whole-game checks; "lab"
## walks Levels 0-1 again (the lab needs what they taught) and then lab seed 42; "api"
## walks floor 9, whose services teach everything their stations need on the floor;
## "desks" walks floor G's two front desks, the first night and on the way out;
## "scripts" walks B1, where the crew writes its first scripts; "garage" walks the
## lab's two practice cases at home base, before the crew's first query at Halcyon.
func run(tree: SceneTree, check: Callable, part := "main") -> void:
	t = tree
	_check = check
	print("Teaching: lost-player walkthroughs (%s)" % part)
	taught = ""
	_jot_docs.clear()
	first_use.clear()
	walked.clear()
	used_under_threat.clear()
	if part == "scripts":
		await walk_level_6(4242, true)
		await walk_level_6(17, false)
		check_teaching_order()
		if gaps > 0:
			print("  (%d known teaching gap%s, see tests/curriculum.gd)" % [gaps, "" if gaps == 1 else "s"])
		return
	if part == "garage":
		await walk_garage(47)
		return
	if part == "api":
		await walk_level_5(31, true)
		await walk_level_5(12, false)
		for b2_seed in [4242, 77]:
			await check_b2_pieces(b2_seed)
		check_teaching_order()
		if gaps > 0:
			print("  (%d known teaching gap%s, see tests/curriculum.gd)" % [gaps, "" if gaps == 1 else "s"])
		return
	await walk_level_0()
	if part == "lab":
		await walk_level_1(7)
		await walk_lab(42)
		return
	if part == "desks":
		await walk_second_desk(9, true)
		await walk_second_desk(30, false)
		await walk_spare_way_out(6, true)
		await walk_spare_way_out(21, false)
		return
	for s in [7, 23]:
		await walk_level_1(s)
	await walk_lab(11)
	for s in [11, 42]:
		await walk_level_2(s)
	for run in [[3, "visits"], [23, "catalogue"]]:
		await walk_level_3(run[0], run[1])
	await walk_level_4(31, true)
	await walk_level_4(12, false)
	await check_limit_lift()
	check_teaching_order()
	check_jot_rules()
	if gaps > 0:
		print("  (%d known teaching gap%s, see docs/teaching/audit-levels-0-2.md)" % [gaps, "" if gaps == 1 else "s"])


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


## A known gap: printed, not failed, until the owning thread fixes it.
func gap(ok: bool, name: String) -> void:
	if ok:
		print("  FIXED ", name, "  (promote this to a normal check)")
	else:
		gaps += 1
		print("  GAP   ", name)


func _game() -> Node:
	return t.root.get_node("/root/Game")


# --- What the player can see ------------------------------------------------

func screen(ui: TerminalUI) -> String:
	return ui._output.get_parsed_text()


## Text written in the world: signs, sticky notes, labels, documents (read with E),
## plus the to-do. With `at`, only what's in the same room as that terminal: on a
## whole floor, a paper three rooms away isn't something the player has found.
func world_text(level: Node, at: Node3D = null) -> String:
	var parts := PackedStringArray()
	for n in level.find_children("*", "Label3D", true, false):
		if in_room(n, at):
			parts.append(n.text)
	for d in level.find_children("*", "Document", true, false):
		if in_room(d, at):
			parts.append(d.plain_text())
	# A sticky note shows its label; read (E), the rest of it, tip and all.
	for n in level.find_children("*", "StickyNote", true, false):
		if in_room(n, at):
			var note: Dictionary = StickyNotes.get_note(n.note_id)
			for k in ["what", "syntax", "example", "tip"]:
				if note.has(k):
					parts.append(str(note[k]))
	parts.append(level.hud.current_todo())
	return "\n".join(parts)


## Full queries written out on screen (or on a paper in the room), in order: a SELECT,
## UPDATE or INSERT line up to its ;, or a GET line's verb and path. Lines that explain
## a keyword ("SELECT *   every column") have no ; and aren't typed.
func queries_in(text: String) -> Array[String]:
	var out: Array[String] = []
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		var upper := line.to_upper()
		if (upper.begins_with("SELECT ") or upper.begins_with("UPDATE ") or upper.begins_with("INSERT INTO ")) and line.contains(";"):
			out.append(line.substr(0, line.find(";") + 1))
		elif upper.begins_with("GET /"):
			out.append(" ".join(line.split(" ", false).slice(0, 2)))
	return out


## Is this sign or paper within reach of the terminal `at` (null: anywhere)?
func in_room(n: Node3D, at: Node3D) -> bool:
	return at == null or n.global_position.distance_to(at.global_position) <= room_reach


## A query on screen with a blank in it ("SELECT * FROM table_name;") is filled in
## from what's handwritten on a document in the room, like the brochure's blank.
func fill_blanks(level: Node, query: String, at: Node3D = null) -> Array[String]:
	if has_blank(query):
		return []  # a hint's shape: filling in the value is the thinking step
	if not query.contains("table_name"):
		return [query]
	var out: Array[String] = []
	for d in level.find_children("*", "Document", true, false):
		if not in_room(d, at):
			continue
		for l in d.lines():
			var word: String = str(l.get("filled", l.text if l.get("hand", false) else "")).strip_edges()
			if RegEx.create_from_string("^[a-z_]+$").search(word):
				out.append(query.replace("table_name", word))
	return out


func keywords_in(text: String) -> Array:
	# Case-sensitive on purpose: screens write SQL in capitals, so prose like "and"
	# or "from" doesn't count as having shown the keyword.
	var found := []
	for k in KEYWORDS:
		var pattern: String = KEYWORD_PATTERNS.get(k, "\\b" + k.replace(" ", "\\s+") + "\\b")
		if RegEx.create_from_string(pattern).search(text):
			found.append(k)
	return found


## Remember every line on this screen and every sign in view (write-note candidates).
## Returns how many characters were new: what the player had to read.
func remember(level: Node, ui: TerminalUI) -> int:
	var read := 0
	# The case's query under the case chip is on screen too (v0.10): its words are read.
	var case_line: String = ui._case_line.get_parsed_text() if ui._case_line and ui._case_line.visible else ""
	for line in (screen(ui) + "\n" + case_line + "\n" + world_text(level, ui.terminal)).split("\n"):
		if line.strip_edges() != "" and not taught.contains(line):
			taught += line + "\n"
			read += line.length()
	return read


## Is this curriculum item in the text? Keywords match as capitalised words.
func has_item(text: String, item: String) -> bool:
	if KEYWORDS.has(item):
		return keywords_in(text).has(item)
	return text.contains(item)


## Parse the last result table printed on screen into rows of {column: text}.
func last_table(text: String) -> Array:
	var lines := text.split("\n")
	var rule := -1
	for i in range(lines.size() - 1, 0, -1):
		if RegEx.create_from_string("^-[-+]*$").search(lines[i].strip_edges()):
			rule = i
			break
	if rule < 1:
		return []
	var cols: Array = Array(lines[rule - 1].split("|")).map(func(c): return c.strip_edges())
	var rows := []
	for i in range(rule + 1, lines.size()):
		if lines[i].begins_with("("):
			break
		var cells: Array = Array(lines[i].split("|")).map(func(c): return c.strip_edges())
		var row := {}
		for c in cols.size():
			row[cols[c]] = cells[c] if c < cells.size() else ""
		rows.append(row)
	return rows


func find_interactable(level: Node, prompt_part: String) -> Interactable:
	for n in level.find_children("*", "", true, false):
		if n is Interactable and n.prompt.contains(prompt_part):
			return n
	return null


func has_world_label(level: Node, text: String) -> bool:
	for n in level.find_children("*", "Label3D", true, false):
		if n.text.strip_edges() == text:
			return true
	return false


# --- The lost player -------------------------------------------------------

## Try every full query written on this screen, then ask for hints, until the
## puzzle is solved. Returns how many hints it needed (-1: stuck). Before the first
## hint, everything the puzzle needs must be taught already or on screen now; after
## it's solved, everything it teaches must have been on a terminal line or sticky note.
## `pressure_gap` names a known gap: a pressure mismatch prints as GAP, not a failure.
## With `pace`, game time passes as a first-time player would take: reading what's
## new, thinking, typing (see PACE_* below). `paced` adds up those seconds. `done`
## ends it early for a puzzle finished by a physical step: the query only finds the
## thing to press.
func solve(level: Node, ui: TerminalUI, puzzle: Puzzle, threat: bool, max_hints: int = 3, pressure_gap: String = "", pace := false, done := Callable()) -> int:
	var tried := {}
	var hints := 0
	check_ladder(ui, puzzle)
	var spec: Dictionary = Curriculum.PUZZLES.get(puzzle.id, {})
	check(not spec.is_empty(), "%s: tests/curriculum.gd says what it teaches and needs" % puzzle.id)
	var needed: Array = spec.get("needs", [])
	var missing := []
	for k in keywords_in(_answer_query(puzzle)):
		if not needed.has(k):
			missing.append(k)
	check(missing.is_empty(), "%s: its curriculum needs list covers every keyword in the answer%s" % [puzzle.id, "" if missing.is_empty() else " (add %s)" % ", ".join(missing)])
	var board := board_solves(level, puzzle)
	if board != "" and not spec.get("teaches", []).is_empty():
		_board_flag("%s's board already solves it before the player starts (%s)" % [puzzle.id, board])
	if spec.has("pressure"):
		var said := "%s: %s while it's typed, as tests/curriculum.gd says" % [puzzle.id, "something can hunt the player" if spec.pressure else "nothing can hurt the player"]
		if pressure_gap != "":
			gap(threat == spec.pressure, "%s (%s)" % [said, pressure_gap])
		else:
			check(threat == spec.pressure, said)
	var outside := []
	var stuck := false
	var copies := 0
	var silent := []
	var asking := puzzle is RequestPuzzle
	var hints_from: int = ui.terminal.transcript.size()
	while not puzzle.solved and not (done.is_valid() and done.call()):
		var read := remember(level, ui)
		check_board(level, ui, puzzle, threat)
		if pace:
			await _spend(read / PACE_READ_CPS)
		var text := screen(ui)
		var on_screen := queries_in(text)
		var fresh: Array[String] = []
		# The notebook is reference, not a script: old queries name other levels'
		# tables, so the player only types what this screen shows, or what's written
		# in full on a paper in this room (a clerk's crib by the terminal).
		for shown in queries_in(text + "\n" + world_text(level, ui.terminal)):
			for q in fill_blanks(level, shown, ui.terminal):
				if not tried.has(q) and not fresh.has(q) and not (asking and q.contains("<")):
					fresh.append(q)
		# A request is copied off a paper in the room, or typed as a hint shows it in white.
		var papers: Array[String] = paper_requests(level, ui.terminal) if asking else ([] as Array[String])
		if asking:
			# A paper's request already sent on this floor isn't sent again: its answer said why.
			for q in papers.filter(func(q): return not _copied.has(q)) + hint_requests(ui.terminal, hints_from):
				if not tried.has(q) and not fresh.has(q):
					fresh.append(q)
		if fresh.is_empty():
			if hints == 0:
				for k in needed:
					if not has_item(taught, k):
						outside.append(k)
			if puzzle.hints.is_empty() and spec.get("ladder", "") == "held":
				# No ladder to climb yet: stuck at once, as a known gap (check_ladder said why).
				gap(false, "%s: a lost player is stuck until its hint ladder is built" % puzzle.id)
				stuck = true
				break
			if await follow_spot(level, ui, puzzle, pace):
				continue  # .hint sent them somewhere in the building first: no tier used
			if hints >= max_hints:
				check(false, "%s: a lost player gets stuck even after %d hints" % [puzzle.id, hints])
				return -1
			hints += 1
			if pace:
				await _spend(PACE_THINK + ".hint".length() / PACE_TYPE_CPS)
			ui.run(".hint")
			continue
		for q in fresh:
			tried[q] = true
			if pace:
				await _spend(PACE_THINK + q.length() / PACE_TYPE_CPS)
			# A write copied off a paper is a beginner's first move. When it changes
			# rows and isn't the answer, a SYSOP line or something in the world must
			# say why (judged the first time it's typed).
			var copy := (papers.has(q) if asking else FacilityDB.is_write(q) and not on_screen.has(q)) and not _copied.has(q)
			var said_from: int = ui.terminal.transcript.size()
			var notice: String = level.hud._notice.text
			ui.run(q)
			if asking:
				await t.physics_frame
				await t.physics_frame
			if copy:
				_copied[q] = true
				copies += 1
				if not asking:
					await t.physics_frame
					await t.physics_frame
				if not puzzle.solved and (_silent_request(ui.terminal, said_from) if asking else _silent(ui.terminal, said_from)) and level.hud._notice.text == notice:
					silent.append(q.replace("\n", " / "))
			if (done.is_valid() and done.call()) or puzzle.solved:
				break
	var read_last := remember(level, ui)
	check_board(level, ui)
	if pace:
		await _spend(read_last / PACE_READ_CPS)
	walked[puzzle.id] = true
	for k in needed:
		if not KEYWORDS.has(k):
			continue
		if not first_use.has(k):
			first_use[k] = "threat" if threat else "safe"
			first_use_by[k] = puzzle.id
		if threat:
			used_under_threat[k] = true
	var said_taught := "%s: everything it needs was taught before any hint%s" % [puzzle.id, "" if outside.is_empty() else " (never shown: %s)" % ", ".join(outside)]
	if spec.has("known_gap"):
		gap(outside.is_empty(), "%s (%s)" % [said_taught, spec.known_gap])
	else:
		check(outside.is_empty(), said_taught)
	var unoffered := []
	for k in spec.get("teaches", []):
		if not has_item(taught, k):
			unoffered.append(k)
	check(unoffered.is_empty(), "%s: everything it teaches is on a terminal line or sticky note, ready to write down%s" % [puzzle.id, "" if unoffered.is_empty() else " (missing %s)" % ", ".join(unoffered)])
	if copies > 0:
		var said_why := "%s: a paper's %s, copied when it isn't the answer, gets a reason%s" % [puzzle.id, "request" if asking else "write", "" if silent.is_empty() else " (nothing said after %s)" % "; ".join(silent)]
		if spec.has("silent_copy"):
			gap(silent.is_empty(), "%s (%s)" % [said_why, spec.silent_copy])
		else:
			check(silent.is_empty(), said_why)
	return -1 if stuck else hints


## Writes the lost player has copied off papers this floor: each is judged once.
var _copied := {}
## Each puzzle's hint 1, checked: the keywords it has a line for.
var _keyword_lines := {}


## Since line `from` of a terminal's screen: rows changed, and no SYSOP line said why.
func _silent(term: Node, from: int) -> bool:
	var lines := Array(term.transcript).slice(from)
	var changed := RegEx.create_from_string("OK\\. [1-9]\\d* row\\(s\\) changed")
	return lines.any(func(l): return changed.search(str(l)) != null) and not lines.any(func(l): return str(l).contains("SYSOP"))


## Since line `from`: the service took a copied request (2xx) and no SYSOP line said why
## it isn't the answer. An error's own body is its reason.
func _silent_request(term: Node, from: int) -> bool:
	var lines := Array(term.transcript).slice(from)
	return lines.any(func(l): return TerminalUI._plain(str(l)).begins_with("HTTP/1.0 2")) and not lines.any(func(l): return str(l).contains("SYSOP"))


## The player read a paper where it lies (a card in another room, say): its lines
## join the taught set, as lines it could have written down.
func read_paper(level: Node, title: String) -> void:
	for d in level.find_children("*", "Document", true, false):
		if d.title == title:
			for line in d.plain_text().split("\n"):
				if line.strip_edges() != "" and not taught.contains(line):
					taught += line + "\n"
			return
	check(false, "the paper '%s' is in the level" % title)


# --- Pacing: how long a first-time player takes ----------------------------

## A non-coder reading a terminal: about 180 words a minute.
const PACE_READ_CPS := 15.0
## Hunt-and-peck typing of SQL, symbols included.
const PACE_TYPE_CPS := 2.5
## Deciding what to type next.
const PACE_THINK := 4.0
var paced := 0.0


## Let `seconds` of game time pass (time_scale-aware, counted in physics steps).
func _spend(seconds: float) -> void:
	paced += seconds
	var left := seconds
	while left > 0.0:
		await t.physics_frame
		left -= Engine.time_scale / float(Engine.physics_ticks_per_second)


# --- The hint ladder ----------------------------------------------------------

func _plain(hint: String) -> String:
	return hint.replace("[color=#ffffff]", "").replace("[/color]", "")


## A hint's shape names each value to fill in: enter_column_name, enter_zone...
const BLANK := "\\benter_[a-z_]+"


func has_blank(query: String) -> bool:
	return RegEx.create_from_string(BLANK).search(query) != null


## Hint 1's query with the value left as a named blank, or "" (the old ladder: hint 1 is exact).
func _shape(p: Puzzle) -> String:
	if p.hints.is_empty():
		return ""
	if p is RequestPuzzle:
		for b in white_blocks(p.hints[0]):
			if has_blank(b):
				return b
		return ""
	for q in queries_in(_plain(p.hints[0])):
		if has_blank(q):
			return q
	return ""


## The exact query the hints end on: the last hint under ladder A, else the first.
func _answer_query(p: Puzzle) -> String:
	if p.hints.is_empty():
		return p.solution_sql
	if p is RequestPuzzle:
		var exact := _exact_requests(p)
		return "\n\n".join(exact) if not exact.is_empty() else p.solution_sql
	var from: String = p.hints[-1] if _shape(p) != "" else p.hints[0]
	for q in queries_in(_plain(from)):
		if not has_blank(q):
			return q
	return p.solution_sql


## Every statement of the exact-query tier, in order, when the answer takes more
## than one (UPDATE the platform's bay, then raise it); else just the answer.
func _answer_queries(p: Puzzle) -> Array:
	var q := _answer_query(p)
	if p.hints.is_empty() or p is RequestPuzzle or _shape(p) == "":
		return [q]
	var all: Array = queries_in(_plain(p.hints[-1])).filter(func(x): return not has_blank(x))
	return all if all.size() > 1 and all[0] == q else [q]


## How many hints a player who only copies needs at most: the tier with the exact query.
## `.hint` names a spot in the building before its tiers (Puzzle.spots): a lost
## player asks, then goes where it says, reading the paper there or running
## .schema. False when the hint has no spot left to send them to.
func follow_spot(level: Node, ui: TerminalUI, puzzle: Puzzle, pace := false) -> bool:
	var game := _game()
	var text := puzzle.spot_hint(game)
	if text == "":
		return false
	var id := ""
	for s in puzzle.spots:
		if str(s.text) == text and not game.spot_found(str(s.id)):
			id = str(s.id)
			break
	if pace:
		await _spend(PACE_THINK + ".hint".length() / PACE_TYPE_CPS)
	ui.run(".hint")
	check(TerminalUI._plain(ui.terminal.transcript[-1]).contains(text), "%s: .hint names the spot %s first" % [puzzle.id, id])
	if id.begins_with("schema:"):
		ui.run(".schema " + id.trim_prefix("schema:"))
	else:
		var paper: Document = null
		for d in level.find_children("*", "Document", true, false):
			if d.spot == id:
				paper = d
				break
		check(paper != null, "%s: the spot %s .hint names is a paper in the building" % [puzzle.id, id])
		if paper == null:
			game.find_spot(id)
		else:
			if pace:
				await _spend(PACE_THINK)  # over to it
			paper.report_open(level.player)
	check(game.spot_found(id), "%s: going where .hint said finds the spot %s" % [puzzle.id, id])
	if not game.spot_found(id):
		game.find_spot(id)
	return true


## Point at the newest cell on screen in `column` (any, if "") holding `value`,
## in a row whose text has `row_has` (click to solve). True if it filled a slot.
func point_cell(ui: TerminalUI, column: String, value: String, row_has: String = "") -> bool:
	var lines: Array = ui.noteable_lines()
	for i in range(lines.size() - 1, -1, -1):
		if row_has != "" and not str(lines[i].text).contains(row_has):
			continue
		var cells: Array = lines[i].get("cells", [])
		for j in cells.size():
			if (column == "" or str(cells[j].column).to_lower() == column.to_lower()) and str(cells[j].value) == value:
				return ui.use_cell(i, j)
	return false


## B2's pieces found by pointing (the approved package, X4, X10, X21 and X22), read as a
## new player would: every other cell in the same answer is pointed at first, and
## none may find the piece. Then the one the package names finds it.
func tempt_piece(ui: TerminalUI, case_id: String, piece_id: String, on: String, want: Callable, where: String) -> void:
	var lines: Array = ui.noteable_lines()
	var tried := 0
	var wrong := []
	var answer := []
	for i in lines.size():
		if not str(lines[i].get("query", "")).contains(on):
			continue
		var cells: Array = lines[i].get("cells", [])
		for j in cells.size():
			if want.call(str(cells[j].column), str(cells[j].value), ui._row_of(i)):
				answer.append([i, j])
				continue
			ui.use_cell(i, j)
			tried += 1
			await t.physics_frame
			if _game().has_piece(case_id, piece_id):
				wrong.append("%s %s" % [cells[j].column, cells[j].value])
				_game().forget(case_id, [piece_id])
	ui._cancel_note()
	check(tried > 0 and wrong.is_empty(), "%s: no other cell in the answer (%d tried) finds %s%s" % [where, tried, piece_id, "" if wrong.is_empty() else " (" + ", ".join(wrong.slice(0, 4)) + ")"])
	var found := false
	if not answer.is_empty():
		ui.use_cell(answer[0][0], answer[0][1])
		await t.physics_frame
		await t.physics_frame
		found = _game().has_piece(case_id, piece_id)
	ui._cancel_note()
	check(found, "%s: pointing at the cell the package names finds %s" % [where, piece_id])


## B2 (Level 7): the crew's token in B2's answer (X4), a zone's id and the ring's in
## GET /lights (X10, X21), and WARDEN's token in the auth log once he's logged in
## (X22), each found by pointing, on the admin terminal's screen.
func check_b2_pieces(seed_value: int) -> void:
	_game().new_run(seed_value)
	var level = load("res://scenes/level_7.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 10:
		await t.physics_frame
	var where := "machine room B2 (seed %d)" % seed_value
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false
	ui.open(level.admin_terminal, p)
	var key: String = level.data.key
	ui.run("POST /auth/token {\"key\": \"%s\"}" % key)
	await t.physics_frame
	await t.physics_frame
	var tok := ""
	for l in ui.noteable_lines():
		for c in l.get("cells", []):
			if str(c.column) == "token":
				tok = str(c.value)
	var token_line := func(col: String, _v: String, row: Dictionary) -> bool:
		return col == "token" and row.has("expires_in")  # X4: the token's line in B2's answer
	await tempt_piece(ui, "token", "token", "/auth/token", token_line, where)
	ui.run("GET /lights\nAuthorization: Bearer %s" % tok)
	await t.physics_frame
	await t.physics_frame
	var ids: Array = level.data.zones.map(func(z): return str(z.id))
	var is_id := func(col: String, v: String, row: Dictionary) -> bool:
		return col == "id" and row.has("circuit") and (ids.has(v) or v == str(level.data.emergency.id))
	await tempt_piece(ui, "restore", "zone", "/lights", is_id, where)  # X10: any circuit's id, the emergency one too
	_game().forget("restore", ["zone"])
	_game().forget("zones", ["zones"])  # a ring id finds both: start the ring's sweep clean
	var ring_id := func(col: String, v: String, row: Dictionary) -> bool:
		return col == "id" and row.has("circuit") and ids.has(v)  # X21: a ring zone's
	await tempt_piece(ui, "zones", "zones", "/lights", ring_id, where)
	# He fights back: logged in, his token is in the auth log (X22).
	level.fight_stage = 1
	level._begin_stage2()
	ui.run("GET /auth/log\nAuthorization: Bearer %s" % tok)
	await t.physics_frame
	await t.physics_frame
	var his := func(col: String, _v: String, row: Dictionary) -> bool:
		return col == "token" and str(row.get("holder", "")) == "WARDEN"  # X22: his entry's token line
	await tempt_piece(ui, "warden", "warden_token", "/auth/log", his, where)
	ui.close()
	level.queue_free()
	for i in 3:
		await t.physics_frame


## Floor 9's finds, from the approved package (plan/approvals/puzzle-flow-floor-9.md),
## read as a new player would: every cell on the screen that isn't the answer is
## pointed at in turn. None may fill the slot, and each must leave the pencil line the
## package gives it, so no wrong click goes unanswered. `on` picks the answers to sweep
## by their request; `want` reads a cell (column, value, record) as the package does and
## gives "answer" or the pencil line.
func tempt_cells(ui: TerminalUI, case_id: String, on: String, want: Callable, where: String) -> void:
	var lines: Array = ui.noteable_lines()
	var tried := 0
	var wrong := []
	for i in lines.size():
		if not str(lines[i].get("query", "")).contains(on):
			continue
		var cells: Array = lines[i].get("cells", [])
		for j in cells.size():
			var col := str(cells[j].column)
			var value := str(cells[j].value)
			var w: String = want.call(col, value, ui._row_of(i))
			if w == "answer":
				continue
			var blank: Dictionary = _game().case_info(case_id).get("blank", {})
			blank["miss"] = ""
			ui.use_cell(i, j)
			tried += 1
			var c: Dictionary = _game().case_info(case_id)
			var got := str(c.get("blank", {}).get("miss", ""))
			if c.get("solved", false) or str(c.get("blank", {}).get("filled", "")) != "":
				wrong.append("%s %s fills the slot" % [col, value])
			elif got != w:
				wrong.append("%s %s: \"%s\"" % [col, value, got if got != "" else "no pencil line"])
	ui._cancel_note()
	check(tried > 0 and wrong.is_empty(), "%s: every wrong cell at the %s case (%d tried) leaves the package's pencil line, and none fills the slot%s" % [where, case_id, tried, "" if wrong.is_empty() else " (" + "; ".join(wrong.slice(0, 4)) + ")"])


func rescue_tier(p: Puzzle) -> int:
	if p.hints.is_empty():
		return 0
	if p is RequestPuzzle:
		return p.hints.size()  # both request ladders end on what to type
	return p.hints.size() if _shape(p) != "" else 1


func _escape(text: String) -> String:
	var out := ""
	for c in text:
		out += ("\\" + c) if "\\.^$*+?()[]{}|/".contains(c) else c
	return out


## Augustine's hint ladder (option A, 2026-10-18). Hint 1 is the query's shape with
## the value as a named blank (enter_...), a line per keyword, and where to find the value; hint 2 says how
## to find it, without the query; the last hint is the exact query, and it solves the
## puzzle. Every hint uses the real tables. A puzzle with no value to find is marked
## "ladder": "exact" in tests/curriculum.gd: its first hint is the exact query.
func check_ladder(ui: TerminalUI, p: Puzzle) -> void:
	if p is RequestPuzzle:
		check_request_ladder(p)
		return
	if Curriculum.PUZZLES.get(p.id, {}).get("ladder", "") == "held":
		# Drafted, not built: the floor's ladders wait on an approval (see the row).
		gap(not p.hints.is_empty(), "%s: a hint ladder is built (drafted in plan/approvals/l3-text.md, held for approval)" % p.id)
		return
	var first := _plain(p.hints[0])
	var q := _answer_query(p)
	var shape := _shape(p)
	var mode: String = Curriculum.PUZZLES.get(p.id, {}).get("ladder", "")
	if mode == "exact":
		check(shape == "", "%s: no value to find, so hint 1 is the exact query" % p.id)
	elif mode == "review":
		check(shape != "" and p.hints.size() == 2, "%s: review: a reminder with the shape, then the exact query (two tiers)" % p.id)
	else:
		check(shape != "", "%s: hint 1 is the query's shape with the value as a named blank (ladder A)" % p.id)
	if FacilityAPI.is_request(q):
		check(q.begins_with("GET /"), "%s: the exact-query hint is a request the player can type (%s)" % [p.id, q])
	else:
		# An answer in two statements (move the platform, then raise it) is typed in order.
		var all := _answer_queries(p)
		var on: FacilityDB = _scratch(ui.terminal.db) if FacilityDB.is_write(q) else ui.terminal.db
		var res := {}
		for each in all:
			res = on.execute(each)
		check(p.matches(on, res), "%s: the exact-query hint solves it (%s)" % [p.id, " ".join(all)])
	var missing := []
	var lined: Array = []
	for k in keywords_in(q):
		var has_line := false
		for line in first.split("\n"):
			var l := line.strip_edges()
			if not l.contains(";") and l != q and l != shape and keywords_in(l).has(k):
				has_line = true
		if has_line:
			lined.append(k)
		else:
			missing.append(k)
	_keyword_lines[p.id] = lined
	# The guidance ramp: a repeat of the floor's first write may show only the shape, if
	# that write's hint 1 (walked first) has a line for each of its keywords.
	var earlier: String = Curriculum.PUZZLES.get(p.id, {}).get("keywords_explained_in", "")
	if earlier != "":
		var before: Array = _keyword_lines.get(earlier, [])
		missing = missing.filter(func(k): return not before.has(k))
	if mode != "review":
		check(missing.is_empty(), "%s: hint 1 has a line for each keyword%s%s" % [p.id, "" if earlier == "" else " (or %s's hint 1 had it)" % earlier, "" if missing.is_empty() else " (missing %s)" % ", ".join(missing)])
	if shape != "":
		var m := RegEx.create_from_string("^" + RegEx.create_from_string(BLANK).sub(_escape(shape), "(.+?)", true) + "$").search(q)
		check(m != null, "%s: hint 1's shape is the last hint's query with the value blanked (%s vs %s)" % [p.id, shape, q])
		if m:
			for i in range(1, m.get_group_count() + 1):
				var v := m.get_string(i).strip_edges()
				var given := RegEx.create_from_string("(?i)(?<![A-Za-z0-9_])" + _escape(v) + "(?![A-Za-z0-9_])").search(first) != null
				check(not given, "%s: hint 1 doesn't give the value away (%s)" % [p.id, v])
		if mode != "review":
			# A spot tier (.hint names where in the building to look) counts as the
			# tier on how to find the value (floor G's rule, v0.10).
			check(p.hints.size() + mini(p.spots.size(), 1) >= 3, "%s: three tiers: shape, how to find the value, exact query" % p.id)
		for h in p.hints.slice(1, p.hints.size() - 1):
			check(not _plain(h).contains(q), "%s: the middle hints say how to find the value, not the query" % p.id)
	var real := true
	for h in p.hints:
		real = real and not RegEx.create_from_string("(?i)\\b(employees|customers|users|students|orders)\\b").search(h)
	check(real, "%s: hints use the real tables, never an example one" % p.id)


# --- Requests (floor 9's services) -------------------------------------------

## What a hint shows in white, to type as it is: each block's plain text. On screen
## the keywords inside are coloured too, so a block ends at the tag that closes it.
func white_blocks(bbcode: String) -> Array[String]:
	var out: Array[String] = []
	var opened: Array[bool] = []  # each open colour tag: did it start a white block?
	var start := -1
	for m in RegEx.create_from_string("\\[(/?)color[^\\]]*\\]").search_all(bbcode):
		if m.get_string(1) == "":
			var starts := start < 0 and m.get_string() == "[color=#ffffff]"
			if starts:
				start = m.get_end()
			opened.append(starts)
		elif not opened.is_empty() and opened.pop_back():
			out.append(TerminalUI._plain(bbcode.substr(start, m.get_start() - start)).strip_edges())
			start = -1
	return out


## The requests a station's last hint says to type, with no blank left in them.
func _exact_requests(p: Puzzle) -> Array[String]:
	var out: Array[String] = []
	if not p.hints.is_empty():
		for b in white_blocks(p.hints[-1]):
			if not has_blank(b):
				out.append(b)
	return out


## The first of `exact` that `shape` matches with its blanks filled in: the match's
## groups are the values (null: none).
func _shape_match(shape: String, exact: Array) -> RegExMatch:
	if shape == "":
		return null
	var re := RegEx.create_from_string("^" + RegEx.create_from_string(BLANK).sub(_escape(shape), "(.+?)", true) + "$")
	for q in exact:
		var m := re.search(q)
		if m:
			return m
	return null


## The requests the hints since line `from` showed in white, ready to send (no blank).
func hint_requests(term: Node, from: int) -> Array[String]:
	var out: Array[String] = []
	for i in range(from, term.transcript.size()):
		if i < term.transcript_kinds.size() and term.transcript_kinds[i] != "hint":
			continue
		for b in white_blocks(term.transcript[i]):
			if not has_blank(b) and FacilityAPI.is_request(b) and not out.has(b):
				out.append(b)
	return out


## Requests written out on papers in the room, as a beginner copies them: the request
## line, its header lines and its JSON body. Once the player has the HR key (it's in
## what they've read), it goes in a <key> blank; a request with any other blank
## (<badge>, <door>) can't be sent as it is.
func paper_requests(level: Node, at: Node3D) -> Array[String]:
	var data = level.get("data")
	var key: String = str(data.get("keys", {}).get("hr", "")) if data is Dictionary else ""
	var header := RegEx.create_from_string("^[A-Za-z][A-Za-z0-9-]*: \\S")
	var out: Array[String] = []
	for d in level.find_children("*", "Document", true, false):
		if not in_room(d, at):
			continue
		var lines: Array = Array(d.plain_text().split("\n")).map(func(l): return l.strip_edges())
		var i := 0
		while i < lines.size():
			var line: String = lines[i]
			i += 1
			var verb := line.get_slice(" ", 0)
			if not FacilityAPI.is_request(line) or verb != verb.to_upper():
				continue
			var req := [line]
			while i < lines.size() and header.search(lines[i]):
				req.append(lines[i])
				i += 1
			var j := i
			while j < lines.size() and lines[j] == "":
				j += 1
			if j < lines.size() and str(lines[j]).begins_with("{"):
				req.append_array(["", lines[j]])
				i = j + 1
			var typed := "\n".join(req)
			if key != "" and taught.contains(key):
				typed = RegEx.create_from_string("<[^>]*key>").sub(typed, key, true)
			if not typed.contains("<") and not out.has(typed):
				out.append(typed)
	return out


## The request ladders, as a query's but in white blocks. Hint 1 is the request's shape
## with the value as a named blank (enter_...); under ladder A it explains each part on
## a line of its own (the request line, the header, the body) and a middle tier says
## where the value is; the last tier is exactly what to type, every block ready to send
## (the walk sends them: that they solve it is the walk's own check). A "ladder" meta
## on the station overrides its curriculum row: floor 9's passes take ladder A when
## POST wasn't practised at the work order.
func check_request_ladder(p: Puzzle) -> void:
	var spec: Dictionary = Curriculum.PUZZLES.get(p.id, {})
	var mode: String = p.get_meta("ladder", spec.get("ladder", ""))
	var shape := _shape(p)
	var exact := _exact_requests(p)
	check(shape != "", "%s: hint 1 is the request's shape with the value as a named blank (%s)" % [p.id, "review" if mode == "review" else "ladder A"])
	if mode == "review":
		check(p.hints.size() == 2, "%s: review: a reminder with the shape, then exactly what to type (two tiers)" % p.id)
	else:
		check(p.hints.size() >= 3, "%s: three tiers: shape, where the value is, exactly what to type" % p.id)
	check(not exact.is_empty() and exact.all(func(q): return FacilityAPI.is_request(q) and not q.contains("<")), "%s: the last hint is requests to send as they are (%s)" % [p.id, " | ".join(exact).replace("\n", " / ")])
	var m := _shape_match(shape, exact)
	check(m != null, "%s: hint 1's shape is one of the last hint's requests with the value blanked" % p.id)
	if m:
		var first := _plain(p.hints[0])
		for i in range(1, m.get_group_count() + 1):
			var v := m.get_string(i).strip_edges()
			var given := RegEx.create_from_string("(?i)(?<![A-Za-z0-9_])" + _escape(v) + "(?![A-Za-z0-9_])").search(first) != null
			var said := "%s: hint 1 doesn't give the value away (%s)" % [p.id, v]
			if spec.has("shape_gap"):
				gap(not given, "%s (%s)" % [said, spec.shape_gap])
			else:
				check(not given, said)
	if mode != "review" and shape != "":
		var parts := [shape.get_slice(" ", 0) + " /", "X-Api-Key"]
		if shape.contains("{"):
			parts.append("{")
		var shown := shape.split("\n")
		var lines := Array(_plain(p.hints[0]).split("\n")).map(func(l): return l.strip_edges()).filter(func(l): return not shown.has(l))
		var missing := parts.filter(func(part): return not lines.any(func(l): return l.begins_with(part)))
		check(missing.is_empty(), "%s: hint 1 explains each part of the request on a line of its own (the request, the header, the body)%s" % [p.id, "" if missing.is_empty() else " (missing %s)" % ", ".join(missing)])
	for h in p.hints.slice(1, p.hints.size() - 1):
		check(not exact.any(func(q): return white_blocks(h).has(q) or _plain(h).contains(q)), "%s: the middle hints say where the value is, not what to type" % p.id)
	var real := true
	for h in p.hints:
		real = real and not RegEx.create_from_string("(?i)\\b(employees|customers|users|students|orders)\\b").search(h)
	check(real, "%s: hints use the real services, never an example one" % p.id)


## The walks time the queries, so every chapter of every book is already in:
## coming in, its lines would only add time here, and the walks never lean on the
## book (ladder A explains each word). The chapters have their own tests.
func skip_chapters(level: Node) -> void:
	var h := Huddle.of(level)
	for id in Books.chapter_ids():
		h.done[id] = true


# --- Level 0: the lobby -----------------------------------------------------

func walk_level_0() -> void:
	_game().new_run(5)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	check_case_clues(level, "lobby")
	check_jots(level, "lobby")
	var ui: TerminalUI = level.terminal_ui
	ui.open(level.desk_terminal, level.player)
	var h := await solve(level, ui, level.peek_puzzle, false)
	check(h == 0, "lobby: the boot screen alone gets a new player through the first query (hints %d)" % h)
	# Reading the scraps closes that case and opens the next one: putting them in
	# order, whose column is still the hint's own blank (tests/case_board_tests.gd).
	var order_board: String = _game().case_query("memo_order")
	check(_game().case_info("memo").solved and _game().current_case() == "memo_order" and order_board.contains("ORDER BY enter_column_name"),
		"lobby: reading the scraps files that case and opens the sort, whose column stays the hint's blank (%s)" % order_board)
	h = await solve(level, ui, level.memo_puzzle, false)
	check(h >= 0 and h <= rescue_tier(level.memo_puzzle), "lobby: a lost player sorts the memo once a hint gives the query (hints %d)" % h)
	var memo: Array = level.db.run_silent("SELECT text FROM memo_fragments ORDER BY piece_no")
	var shown := screen(ui)
	check(shown.rfind(memo[0].text) < shown.rfind(memo[1].text) and shown.rfind(memo[1].text) < shown.rfind(memo[-1].text), "lobby: the sorted result on screen reads as the memo, in order")
	check(not shown.contains("RECONSTRUCTED"), "lobby: the memo isn't printed a second time under the result")
	# Who called: Rourke's question, answered with named columns (the depth pass).
	level._ask_caller()
	var tier := rescue_tier(level.caller_puzzle)  # once the row shows, .hint moves on to adding it
	h = await solve(level, ui, level.caller_puzzle, false, 3, "", false, func(): return level.caller_listed)
	check(h >= 0 and h <= tier, "lobby: a lost player finds the caller once a hint gives the query (hints %d)" % h)
	check(last_table(screen(ui)).any(func(r): return r.get("extension", "") == str(level.data.extension) and r.get("name", "") == "Harold Mercer"), "lobby: the result shows the work order's extension beside Harold Mercer")
	# The answer is theirs to pick out: the row with the work order's extension.
	var lines: Array = ui.noteable_lines()
	var mercer := -1
	for i in lines.size():
		if lines[i].kind == "row" and lines[i].text.contains(str(level.data.extension)):
			mercer = i
	# Clicking the name in that row fills the case page's blank (click to solve).
	var name_at: int = lines[mercer].get("cells", []).map(func(x): return x.column).find("name") if mercer >= 0 else -1
	check(mercer >= 0 and ui.use_cell(mercer, name_at), "lobby: the name in the row with the work order's extension goes in the case page's blank")
	for i in 30:
		if level.caller_puzzle.solved:
			break
		await t.physics_frame
	check(level.caller_puzzle.solved, "lobby: and that answers who called")
	ui.open(level.desk_terminal, level.player)
	# Optional: the visitor log newest first. Vale signed in and never left.
	# The visitor book, read once the caller's solved, opens its case (M3).
	for d in level.find_children("*", "Document", true, false):
		if d.title == "Visitor book":
			d.report_open(level.player)
	check(_game().case_info("last_visitor").get("open", false), "lobby: the visitor book, read after the caller, opens its case")
	h = await solve(level, ui, level.visitor_puzzle, false, 3, "", false, func(): return level.visitor_listed)
	check(h >= 0 and h <= rescue_tier(level.visitor_puzzle), "lobby: a lost player reads the visitor log newest first once a hint gives the query (hints %d)" % h)
	check(screen(ui).contains("VALE, I."), "lobby: the newest visitors on screen include Vale")
	# The answer is the name in the row below the crew's own (G15, G25).
	var vale := [-1, -1]
	var shown_lines: Array = ui.noteable_lines()
	for i in shown_lines.size():
		var cells: Array = shown_lines[i].get("cells", [])
		for j in cells.size():
			if cells[j].column == "name" and cells[j].value == "VALE, I.":
				vale = [i, j]
	check(vale[0] >= 0 and ui.use_cell(vale[0], vale[1]), "lobby: pointing at Vale's name goes in the visitor case's blank")
	for i in 30:
		if level.visitor_puzzle.solved:
			break
		await t.physics_frame
	check(level.visitor_puzzle.solved, "lobby: and that answers who signed in before the crew")
	ui.close()
	board_verdict("lobby")
	level.queue_free()
	await t.process_frame


## The way out (Level 4), floor G's spare terminal plugged in again: a second front
## desk under the policy, with the desk's own two puzzles (Augustine's "Works again",
## 2026-12-11 04:28Z). A lost crew takes turns at it and the front desk, as on the
## first night: `.hint` answers the front doors' case at either screen, each rung once
## wherever it's asked; a refusal at one screen is explained there; SYSOP's tips come
## up on the screen they were typed at, never upstairs; the lockup counts once though
## both screens type it; and the spare has no row in terminal_policy, so it keeps 20.
func walk_spare_way_out(seed_value: int, spare_first: bool) -> void:
	var game := _game()
	game.new_run(seed_value)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	level.completed.disconnect(level._on_completed)  # the walk ends on G, not in the next scene
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false
	var desk: Terminal = level.front_desk
	var spare: Terminal = level.g_spare
	var where := "way out's second desk (seed %d, %s asks first)" % [seed_value, "the spare" if spare_first else "the front desk"]
	# Down STAIR 1 to G (the walk itself is tests/stair_walk_tests.gd's), and the
	# spare plugged in and switched on (finding its parts is tests/ground_carry_tests.gd's).
	p.global_transform = level.player_spawn_on_ground(0)
	var down: bool = await _until(func(): return level.on_ground and not p.input_locked, 10.0)
	for part in level.g_spare_rig.missing.duplicate():
		level.g_spare_rig._fix(part, 1)
	check(down and await _until(func(): return level.g_spare_rig.is_assembled, 6.0), "%s: on G, the spare comes on" % where)
	level.lie_time = 3.0  # long enough for the other screen to type the same UPDATE before Epsilon's lie
	var upstairs := {}  # floor 10's screens: nothing typed on G may speak there
	for term in [level.maint, level.controller, level.bay_terminal]:
		upstairs[term] = term.transcript.size()
	var found := {}
	var on_piece := func(c: String, pc: String): found[c + "/" + pc] = found.get(c + "/" + pc, 0) + 1
	var on_answer := func(c: String): found[c] = found.get(c, 0) + 1
	game.piece_found.connect(on_piece)
	game.answer_found.connect(on_answer)
	var a: Terminal = spare if spare_first else desk
	var b: Terminal = desk if spare_first else spare
	read_paper(level, "Night lockup card")  # its pieces: the table, and the front doors' gate

	# A bare SELECT * at one screen: refused there, and its next .hint says why there.
	var rung: int = level.entrance_puzzle.hint_index
	_again_at(level, ui, a, "SELECT * FROM gates;")
	var refused: bool = TerminalUI._plain(a.transcript[-1]) == TerminalPolicy.REFUSAL
	var why := _hint_at(level, ui, a)
	check(refused and why != "" and (why.contains(TerminalUI._plain(TerminalPolicy.HINT_UNREAD)) or why.contains(TerminalUI._plain(TerminalPolicy.HINT_READ))) and level.entrance_puzzle.hint_index == rung,
		"%s: a bare SELECT * refused at one screen gets the policy's hint at that screen, using no rung (%s)" % [where, why])
	# The card's own example copied at one screen: SYSOP's why there, once.
	var dock := "UPDATE gates SET unlocked = 1 WHERE name = 'loading_dock';"
	_again_at(level, ui, a, dock)
	await _frames_of(3)
	var tip := TerminalUI._plain(level.TEXT.tip_dock)
	var here := _lines_with(a, tip) == 1 and _lines_with(b, tip) == 0
	_again_at(level, ui, b, dock)
	await _frames_of(3)
	check(here and _lines_with(a, tip) + _lines_with(b, tip) == 1, "%s: the card's dock UPDATE gets SYSOP's why at the screen it was typed at, and copied again at the other, not twice" % where)

	# The front doors' UPDATE, the hints asked in turns; then the same UPDATE at the other screen.
	var at: Terminal = await _hints_in_turns(level, ui, level.entrance_puzzle, a, b, {}, where)
	check(level.entrance_puzzle.solved and not level.db.read_only, "%s: the front doors' row is changed at the screen that didn't give the last rung" % where)
	var other: Terminal = _other_g(level, at)
	_again_at(level, ui, other, _answer_query(level.entrance_puzzle))
	await _frames_of(3)
	var lied: bool = await _until(func(): return level.db.read_only, 8.0)
	check(lied and level.entrance_puzzle.solved and not level.verify_puzzle.solved, "%s: typed again at the other screen, it's still one lockup: Epsilon puts the row back once" % where)

	# Check it took: the read-back, asked in turns the other way round.
	at = await _hints_in_turns(level, ui, level.verify_puzzle, b, a, {}, where)
	check(level.verify_listed, "%s: the row is read back at the screen that didn't give the last rung" % where)
	other = _other_g(level, at)
	_again_at(level, ui, other, _answer_query(level.verify_puzzle))
	await _frames_of(3)
	check(point_cell(ui, "unlocked", "0") and await _until(func(): return game.case_info("entrance").get("solved", false), 2.0),
		"%s: its 0, pointed at on the other screen, shows the lie" % where)
	ui.open(at, p)
	point_cell(ui, "unlocked", "0")
	await _frames_of(4)
	ui.close()
	game.piece_found.disconnect(on_piece)
	game.answer_found.disconnect(on_answer)
	var twice: Array = found.keys().filter(func(k): return found[k] != 1)
	check(twice.is_empty() and found.get("entrance", 0) == 1, "%s: each piece and the answer are found once, though both screens typed and pointed (%d finds%s)" % [where, found.size(), "" if twice.is_empty() else ", more than once: %s" % ", ".join(twice)])
	var spoke: Array = upstairs.keys().filter(func(term): return term.transcript.size() != upstairs[term]).map(func(term): return term.terminal_name)
	check(spoke.is_empty(), "%s: nothing typed on G came up on floor 10's screens%s" % [where, "" if spoke.is_empty() else " (it did on %s)" % ", ".join(spoke)])
	check(spare.policy_cap() == TerminalPolicy.CAP and level.db.run_silent("SELECT 1 FROM %s WHERE terminal = '%s'" % [TerminalPolicy.TABLE, spare.terminal_name]).is_empty(),
		"%s: the spare has no row of its own in %s: it keeps 20" % [where, TerminalPolicy.TABLE])
	level.queue_free()
	await t.process_frame


func _other_g(level: Node, term: Terminal) -> Terminal:
	return level.front_desk if term == level.g_spare else level.g_spare


## What a case page says once every word of its query is in, on floor G, whichever
## screen takes it (Augustine 2026-12-06 16:54Z, approvals/floor-g-second-desk-case-page.md).
const WHOLE_AT_ANY_SCREEN := "That's the whole query. Type it at the terminal exactly as it reads here."


## Floor G's spare terminal (S4), a second front desk, played by a lost crew that
## takes turns at the two screens: `.hint` at one, then the other; each answer typed
## at the screen that didn't give the last rung, then typed again at the other.
## Nothing they get may depend on the screen: `.hint` answers the open case at
## either, a spot sends them out from either without using a rung, a rung used at
## one is used at both, everything found counts once, and no case page names one
## screen. `spare_first`: the spare asks first.
func walk_second_desk(seed_value: int, spare_first: bool) -> void:
	var game := _game()
	game.new_run(seed_value)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	var ui: TerminalUI = level.terminal_ui
	var desk: Terminal = level.desk_terminal
	var spare: Terminal = level.spare_terminal
	var where := "second desk (seed %d, %s asks first)" % [seed_value, "the spare" if spare_first else "the front desk"]
	var opened: bool = await _to_the_desk(level)
	for part in ["keyboard", "power_cord", "power"]:  # finding them is the floor's own test
		level.spare_rig._fix(part, 1)
	check(opened and await _until(func(): return level.spare_rig.is_assembled, 6.0), "%s: with the memo's case open, the spare comes on" % where)
	# Every find, counted: a case's piece, and the answer in a case's blank.
	var found := {}
	var on_piece := func(c: String, p: String): found[c + "/" + p] = found.get(c + "/" + p, 0) + 1
	var on_answer := func(c: String): found[c] = found.get(c, 0) + 1
	game.piece_found.connect(on_piece)
	game.answer_found.connect(on_answer)
	var pages := {}  # case id -> its page said WHOLE_AT_ANY_SCREEN once every word was in
	var a: Terminal = spare if spare_first else desk
	var b: Terminal = desk if spare_first else spare

	# The memo, peeked at; then the same query at the other screen.
	var at: Terminal = await _hints_in_turns(level, ui, level.peek_puzzle, a, b, pages, where)
	var nudge := "the scraps are out of order."
	check(level.peek_puzzle.solved and await _until(func(): return _lines_with(at, nudge) == 1, 8.0), "%s: the memo, peeked at from one screen, gets SYSOP's nudge there" % where)
	_again_at(level, ui, _other(level, at), "SELECT * FROM memo_fragments;")
	await _frames_of(4)
	check(_lines_with(desk, nudge) + _lines_with(spare, nudge) == 1 and game.case_info("memo").get("solved", false) and game.current_case() == "memo_order",
		"%s: peeked at again from the other screen, the case isn't filed twice and SYSOP doesn't nudge again" % where)

	# Its scraps, sorted (the other screen asks first this time).
	at = await _hints_in_turns(level, ui, level.memo_puzzle, b, a, pages, where)
	check(level.memo_puzzle.solved and game.case_info("memo_order").get("solved", false), "%s: the memo is sorted, typed at the screen that didn't give the last rung" % where)
	_again_at(level, ui, _other(level, at), _answer_query(level.memo_puzzle))
	await _frames_of(4)

	# Who called: once nobody is at either screen, Rourke asks.
	ui.close()
	var speed := Engine.time_scale
	Engine.time_scale = 8.0
	var asked: bool = await _until(func(): return level.caller_asked, 60.0)
	Engine.time_scale = speed
	check(asked, "%s: with the crew stepped back from both screens, Rourke asks who called" % where)
	at = await _hints_in_turns(level, ui, level.caller_puzzle, a, b, pages, where)
	var listed := "there it is."
	check(level.caller_listed and _lines_with(at, listed) == 1, "%s: the caller's row, listed at one screen, gets SYSOP's \"there it is\" there" % where)
	var then: Terminal = _other(level, at)
	_again_at(level, ui, then, _answer_query(level.caller_puzzle))
	await _frames_of(4)
	check(_lines_with(desk, listed) + _lines_with(spare, listed) == 1, "%s: listed again at the other screen, it isn't said twice" % where)
	var step_a := _hint_at(level, ui, a)
	var step_b := _hint_at(level, ui, b)
	check(step_a != "" and step_a == step_b and step_a.contains("add to notebook"), "%s: with the row on screen, .hint gives the same step at either screen (%s)" % [where, step_a])
	ui.open(then, level.player)
	check(point_cell(ui, "name", "Harold Mercer", str(level.data.extension)) and await _until(func(): return level.caller_puzzle.solved, 1.0),
		"%s: Mercer's name, pointed at on the other screen, answers who called" % where)
	ui.open(at, level.player)
	point_cell(ui, "name", "Harold Mercer", str(level.data.extension))
	await _frames_of(4)

	# Who signed in before the crew: the visitor book, read now, opens the case (M3).
	for d in level.find_children("*", "Document", true, false):
		if d.title == "Visitor book":
			d.report_open(level.player)
	check(game.case_info("last_visitor").get("open", false), "%s: the visitor book, read after the caller, opens its case" % where)
	at = await _hints_in_turns(level, ui, level.visitor_puzzle, b, a, pages, where)
	check(level.visitor_listed, "%s: the visitor log, typed at the screen that didn't give the last rung, lists Vale" % where)
	then = _other(level, at)
	_again_at(level, ui, then, _answer_query(level.visitor_puzzle))
	await _frames_of(4)
	check(point_cell(ui, "name", "VALE, I.") and await _until(func(): return level.visitor_puzzle.solved, 1.0), "%s: Vale's name, pointed at on the other screen, answers it" % where)
	ui.open(at, level.player)
	point_cell(ui, "name", "VALE, I.")
	await _frames_of(4)
	ui.close()

	game.piece_found.disconnect(on_piece)
	game.answer_found.disconnect(on_answer)
	var twice: Array = found.keys().filter(func(k): return found[k] != 1)
	check(twice.is_empty() and found.has("caller") and found.has("last_visitor"),
		"%s: with every query typed at both screens and every answer pointed at on both, each piece and each answer is found once (%d finds%s)" % [where, found.size(), "" if twice.is_empty() else ", more than once: %s" % ", ".join(twice)])
	var unsaid: Array = pages.keys().filter(func(k): return not pages[k])
	check(pages.has("memo") and unsaid.is_empty(),
		"%s: every case page with its query whole (%s) says \"%s\", naming no one screen%s" % [where, ", ".join(pages.keys()), WHOLE_AT_ANY_SCREEN, "" if unsaid.is_empty() else " (not: %s)" % ", ".join(unsaid)])
	level.queue_free()
	await t.process_frame


## Level 0 from the van to the front desk as a crew of one gets there: unbuckled,
## in behind Rourke, the log signed and a badge taken. Sped up; true once the
## memo's case is open (start() is where its page is written).
func _to_the_desk(level: Node) -> bool:
	var p: Player = level.player
	var speed := Engine.time_scale
	Engine.time_scale = 8.0
	level.van_seats[level.seat_for(0)].buckle.interact(p)
	var out: bool = await _until(func(): return level._intro_started and not p.input_locked, 60.0)
	for at in [Vector3(0, 0.1, 11.5), Vector3(0, 0.1, 4.5), Vector3(0, 0.1, 1.8)]:
		p.global_position = level.to_global(at)
		p.velocity = Vector3.ZERO
		await _frames_of(20)
	var inside: bool = await _until(func(): return level.sync._gates.has("crew_in_lobby"), 90.0)
	level.visitor_log.interact(p)
	level.badges.interact(p)
	var memo: bool = await _until(func(): return _game().case_info("memo").get("open", false) and level.desk_terminal.enabled, 60.0)
	Engine.time_scale = speed
	return out and inside and memo


## One case's `.hint`, asked in turns at `first` and `second`: while the case has
## somewhere in the building to look, both send the crew there and neither uses a
## rung; then each rung comes once, in order, wherever it's asked. The answer the
## last rung shows is typed at the screen that didn't give it. Returns that screen.
## (The way out's front doors are a step before they're a case: the case opens with
## Epsilon's lie, so there may be no case open yet.)
func _hints_in_turns(level: Node, ui: TerminalUI, p: Puzzle, first: Terminal, second: Terminal, pages: Dictionary, where: String) -> Terminal:
	var game := _game()
	var open: String = game.current_case()
	check((open == p.case_id or open == "") and first.hint_case() == p.case_id and second.hint_case() == p.case_id,
		"%s: %s: .hint answers the case in hand (%s) at either screen (%s, %s)" % [where, p.id, p.case_id if open == "" else open, first.hint_case(), second.hint_case()])
	var rung := p.hint_index
	var same := true
	var spots := 0
	while p.spot_hint(game) != "" and spots < p.spots.size():
		spots += 1
		var spot := TerminalUI._plain(TerminalUI.sysop(p.spot_hint(game)))
		same = same and _hint_at(level, ui, second) == spot and p.hint_index == rung
		ui.open(first, level.player)
		await follow_spot(level, ui, p)  # asked again at this screen, and gone to
		same = same and p.hint_index == rung
	check(same, "%s: %s: while there's somewhere to look (%d spot%s), both screens send the crew there and neither uses a rung" % [where, p.id, spots, "" if spots == 1 else "s"])
	_page_line(p.case_id, pages)
	var ladder: Array = p.hints.map(func(h): return TerminalUI._plain(TerminalUI.sysop(h)))
	var asked: Array = []
	var turns := [first, second]
	for i in ladder.size():
		asked.append(_hint_at(level, ui, turns[i % 2]))
	check(asked == ladder, "%s: %s: asked in turns at the two screens, each of its %d rungs comes once, in order" % [where, p.id, ladder.size()])
	_page_line(p.case_id, pages)
	var typed: Terminal = turns[ladder.size() % 2]
	ui.open(typed, level.player)
	ui.run(_answer_query(p))
	await _frames_of(3)
	return typed


## `.hint` at `term`: SYSOP's answer there, as plain text ("" if none came).
func _hint_at(level: Node, ui: TerminalUI, term: Terminal) -> String:
	ui.open(term, level.player)
	ui.run(".hint")
	return TerminalUI._plain(term.transcript[-1]) if term.transcript_kinds[-1] == "hint" else ""


## Type `sql` at `term`, as a crewmate at that screen does.
func _again_at(level: Node, ui: TerminalUI, term: Terminal, sql: String) -> void:
	ui.open(term, level.player)
	ui.run(sql)


func _other(level: Node, term: Terminal) -> Terminal:
	return level.desk_terminal if term == level.spare_terminal else level.spare_terminal


## How many lines on `term`'s screen hold `text`.
func _lines_with(term: Terminal, text: String) -> int:
	return Array(term.transcript).filter(func(l): return TerminalUI._plain(str(l)).contains(text)).size()


func _frames_of(n: int) -> void:
	for i in n:
		await t.physics_frame


## Case `id`'s page, once every word of its query is in: what it says (`pages`).
func _page_line(id: String, pages: Dictionary) -> void:
	var game := _game()
	var c: Dictionary = game.case_info(id)
	if c.get("solved", false) or not c.get("assemble", true) or game.pieces_total(id) == 0 or game.pieces_found(id) < game.pieces_total(id):
		return
	var notebook := NotebookPages.new()
	if c.get("optional", false):
		notebook.mark = id  # a side case's page: picked from its line under the case in hand
	var items := notebook._case_items(game)
	var text := NotebookPages.text_of(items)
	for i in items:
		i.free()
	notebook.free()
	pages[id] = text.contains(WHOLE_AT_ANY_SCREEN) and not text.contains("front desk terminal")


## The garage lab's two practice cases (GarageTutorial), solo, as a player who has
## never typed a query: they ask .hint, go where it says, type only what it shows
## in white, and point at cells. Every wrong cell they try first pencils why
## (plan/teaching/garage-lab-cases-draft.md, L11, L12 and L25 to L27).
func walk_garage(seed_value: int) -> void:
	var net := t.root.get_node("/root/Net")
	var real_profile = net.profile
	net.profile = Profile.new()  # in memory, so the walk never touches a real save
	var game := _game()
	game.new_run(seed_value)
	game.open_at_home = true
	var world = load("res://scenes/world.tscn").instantiate()
	t.root.add_child(world)
	Engine.time_scale = 4.0
	for i in 30:
		await t.physics_frame
	var home = world.home
	var tut: GarageTutorial = home.lab.tutorial
	var p: Player = world.player
	check(await _until(func(): return home.hud.current_todo() == "Read the work order in your notebook", 400.0), "garage: the work order comes first")
	home.notebook.open()
	await t.physics_frame
	home.notebook.close()
	check(await _until(func(): return home.book_bag.enabled, 400.0), "garage: then the book on the shelf")
	p.stand_up(true)
	p.global_position = home.to_global(home.SHELF + Vector3(0, 0.1, -1.2))
	await t.physics_frame
	home.book_bag.interact(p)
	check(await _until(func(): return tut.running and home.hud.current_todo() == GarageTutorial.SIT, 320.0), "garage: after chapter zero, the practice sends them to a lab computer")
	var pc: Terminal = home.lab.computers[0]
	var ui: TerminalUI = home.terminal_ui
	p.global_position = pc.stand_point.global_position
	pc.interact(p)
	check(await _until(func(): return game.case_info("lab_kit").get("open", false), 40.0), "garage: sitting down opens the kit's case")
	# "Open your notebook": at the lab computer that's Tab, and it's the notebook's
	# own page for the case, the step to do now marked. They keep it open while lost.
	check(await _look_down(ui, true), "garage: Tab at the lab computer looks down at the notebook")
	await check_case_page(ui, "garage, the kit's case just open")

	# The kit: the crate's label, then the shape, which is already the answer's query.
	var hints := await _garage_lost(home, ui, tut.kit_puzzle, "item", "duct tape")
	check(await _until(func(): return game.case_next("lab_kit") == GarageTutorial.KIT_STEPS[1].text, 60.0),
		"garage: with the kit on screen, the step to do now is pointing at the answer (%s)" % game.case_next("lab_kit"))
	await check_case_page(ui, "garage, the kit on screen")
	await _look_down(ui, false)
	check(hints >= 0 and hints <= 2, "garage: a new player finds the van's kit with the label and one shape (hints %d)" % hints)
	check(not point_cell(ui, "qty", "0", "duct tape") and game.case_info("lab_kit").blank.get("miss", "") == GarageTutorial.KIT_ROW_MISS,
		"garage: the right row's qty doesn't answer it, and the page says the blank wants the item's name")
	check(not point_cell(ui, "item", "ladder") and game.case_info("lab_kit").blank.get("miss", "") == GarageTutorial.KIT_MISS,
		"garage: an item there's some of doesn't, and the page says which one it wants")
	check(point_cell(ui, "item", "duct tape", "duct tape"), "garage: pointing at duct tape, on screen, answers the kit's case")
	check(await _until(func(): return game.case_info("lab_kit").get("solved", false), 40.0), "garage: the kit's case is solved")

	# The jobs: the board, then a shape with a blank, then exactly what to type.
	check(await _until(func(): return game.case_info("lab_jobs").get("open", false), 160.0), "garage: then the jobs' case opens")
	if not ui.visible:
		pc.interact(p)
		await t.physics_frame
	check(await _look_down(ui, true), "garage: Tab looks down at the jobs' case")
	await check_case_page(ui, "garage, the jobs' case just open")
	hints = await _garage_lost(home, ui, tut.jobs_puzzle, "client", GarageTutorial.OPEN_JOB)
	check(await _until(func(): return game.case_next("lab_jobs") == GarageTutorial.JOBS_STEPS[1].text, 60.0),
		"garage: with the jobs on screen, the step to do now is pointing at the answer (%s)" % game.case_next("lab_jobs"))
	await check_case_page(ui, "garage, the jobs on screen")
	await _look_down(ui, false)
	check(hints >= 0 and hints <= 3, "garage: a new player finds the open job with the board and the hints (hints %d)" % hints)
	check(not point_cell(ui, "status", "open", GarageTutorial.OPEN_JOB) and game.case_info("lab_jobs").blank.get("miss", "") == GarageTutorial.JOBS_ROW_MISS,
		"garage: the open job's status doesn't answer it, and the page says the blank wants the client's name")
	check(not point_cell(ui, "client", "Kemp Dental") and game.case_info("lab_jobs").blank.get("miss", "") == GarageTutorial.JOBS_DONE_MISS,
		"garage: a finished job's client doesn't, and the page says that one's done")
	ui.run("SELECT town FROM jobs;")
	await t.physics_frame
	check(not point_cell(ui, "town", "Bexley") and game.case_info("lab_jobs").blank.get("miss", "") == GarageTutorial.JOBS_MISS,
		"garage: a cell with no client in its row doesn't either, and the page says what the blank wants")
	ui.run(white_blocks(tut.jobs_puzzle.hints[-1])[0])
	await t.physics_frame
	check(point_cell(ui, "client", GarageTutorial.OPEN_JOB, "open"), "garage: pointing at the open job's client answers the jobs' case")
	check(await _until(func(): return game.case_info("lab_jobs").get("solved", false), 40.0), "garage: the jobs' case is solved")
	check(await _until(func(): return tut.finished and not tut.running, 160.0), "garage: and the practice is over")
	ui.close()
	Engine.time_scale = 1.0
	tut.forget_tables()
	world.queue_free()
	await t.process_frame
	net.profile = real_profile


## Tab at a terminal: look down at the notebook held under the screen (`on`), or
## back up at the screen. False if there's no notebook to look at.
func _look_down(ui: TerminalUI, on: bool) -> bool:
	var book: TerminalNotebook = ui.book
	if book == null or not book.is_open():
		return false
	if book.down != on:
		var tab := InputEventKey.new()
		tab.keycode = KEY_TAB
		tab.pressed = true
		ui._on_input_key(tab)
	return await _until(func(): return book.down == on and (book.amount >= 1.0 if on else book.amount <= 0.0), 4.0)


## Looked down at a terminal, the notebook shows the page the full notebook has
## for the case being worked on (guidance ramp R1, plan/teaching/guidance-ramp.md):
## the left page of its spread (the question, the pieces, the query so far, the
## blank) and its checklist, and nothing else. The step to do now, the first one
## not done, is marked (R2), and only it. Checked while it's open, so a page that
## stops following the case as it moves on shows here too.
func check_case_page(ui: TerminalUI, where: String) -> void:
	var game := _game()
	var book: TerminalNotebook = ui.book
	await _frames_of(2)
	check(book != null and book.is_open() and book.down, "%s: the notebook is open, looked down at" % where)
	if book == null:
		return
	var full := NotebookPages.new()
	var id: String = full.shown_case(game)
	var items := full._case_items(game)
	var want: Array[String] = []
	var left := true
	for item in items:
		if item.has_meta("break") and item.get_meta("break") == "page":
			left = false
		elif left or item.name in ["Check", "Details"]:
			want.append_array(_lines_of(item))
		item.free()
	full.free()
	var held: Array[String] = []
	var page: Node = book.view.left.find_child("CasePage", true, false)
	if page:
		held = _lines_of(page)
	var missing := want.filter(func(l): return not held.has(l))
	var extra := held.filter(func(l): return not want.has(l))
	check(id != "" and game.pieces_total(id) > 0 and page != null and missing.is_empty() and extra.is_empty() and held.size() == want.size(),
		"%s: the notebook at the terminal is the case's own page (%s; missing %s, extra %s)" % [where, id, missing, extra])
	var next: String = game.case_next(id)
	var now: Array = book.view.left.find_children("*", "Label", true, false).filter(func(l): return l.has_meta("now"))
	check(next != "" and now.size() == 1 and (now[0] as Label).text.ends_with(next),
		"%s: the step to do now is marked, and no other (%s; marked %s)" % [where, next, now.map(func(l): return l.text)])


## Every line of writing in `n` and under it, in order.
func _lines_of(n: Node) -> Array[String]:
	var out: Array[String] = []
	var labels: Array = n.find_children("*", "Label", true, false)
	if n is Label:
		labels.push_front(n)
	for l in labels:
		if (l as Label).text.strip_edges() != "":
			out.append((l as Label).text)
	return out


## The lost player at a lab computer, until `column` holding `value` is on screen:
## .hint, then the paper it names (read) or the white query it shows (typed, if it
## has no blank left). The hints used (a spot counts), or -1 if they're stuck.
func _garage_lost(home, ui: TerminalUI, puzzle: Puzzle, column: String, value: String) -> int:
	var game := _game()
	var hints := 0
	var typed := {}
	while hints < 4:
		var lines: Array = ui.noteable_lines()
		if lines.any(func(l): return l.get("cells", []).any(func(c): return str(c.column).to_lower() == column and str(c.value) == value)):
			return hints
		hints += 1
		ui.run(".hint")
		await t.physics_frame
		var said: String = ui.terminal.transcript[-1]
		var spot := ""
		for s in puzzle.spots:
			if TerminalUI._plain(said).contains(str(s.text)):
				spot = str(s.id)
		if spot != "":
			var paper: Document = null
			for d in home.find_children("*", "Document", true, false):
				if d.spot == spot:
					paper = d
			check(paper != null, "garage: %s's first hint names a paper in the lab (%s)" % [puzzle.id, spot])
			if paper:
				paper.report_open(home.player)
			check(game.spot_found(spot), "garage: reading the paper %s's hint names finds its spot" % puzzle.id)
			continue
		for q in white_blocks(said):
			if not has_blank(q) and not typed.has(q):
				typed[q] = true
				ui.run(q)
				await t.physics_frame
	check(false, "garage: %s: a new player is still stuck after %d hints" % [puzzle.id, hints])
	return -1


## Case pages collect clues as they're read (papers, plates), so a clue must never
## carry a puzzle's answer: a value its query returns that the query itself doesn't
## type. Numbers are left out (extensions and temperatures are inputs, read off
## papers), and so are a puzzle's `givens`, values the player knew before the query.
## The answer reaches the page only through solve_case, after the solve.
func check_case_clues(level: Node, where: String) -> void:
	var clues := PackedStringArray()
	for d in level.find_children("*", "Document", true, false):
		for k in d.clues:
			clues.append(str(k.get("text", "")) + "\n" + str(k.get("opens", "")))
	for s in level.find_children("*", "ClueSpot", true, false):
		clues.append(s.text)
	var text := "\n".join(clues).to_lower()
	var leaks := []
	var world := world_text(level).to_lower()
	for p in _puzzles(level):
		for g in p.givens:
			check(world.contains(str(g).to_lower()), "%s: given '%s' is found in the world" % [p.id, g])
		for value in _answer_values(level, p):
			if _has_word(text, value) and not leaks.has("%s: %s" % [p.id, value]):
				leaks.append("%s: %s" % [p.id, value])
	check(leaks.is_empty() and not clues.is_empty(), "%s: no case-page clue gives away a query's answer (%d clues; %s)" % [where, clues.size(), ", ".join(leaks) if leaks else "none"])


## Every puzzle on the level's terminals.
func _puzzles(level: Node) -> Array:
	var out := []
	for term in level.find_children("*", "Terminal", true, false):
		out.append_array(term.puzzles)
	return out


## A puzzle's answer: the values its query returns that the query doesn't type and
## the player didn't already know (givens), lower case. Numbers and values under 3
## characters are left out: extensions, temperatures and one-letter zones are inputs.
func _answer_values(level: Node, p: Puzzle) -> Array:
	var out := []
	if p.solution_sql == "" or FacilityDB.is_write(p.solution_sql) or p is RequestPuzzle:
		return out  # an API puzzle's answer comes back as JSON, and a write's isn't rows
	for row in level.db.run_silent(p.solution_sql):
		for v in row.values():
			var value := str(v).to_lower()
			if value.length() < 3 or value.is_valid_float() or p.solution_sql.to_lower().contains(value) \
					or p.givens.any(func(g): return str(g).to_lower() == value) or out.has(value):
				continue
			out.append(value)
	return out


## The values hint 1's shape leaves blank, read off the exact query (lower case).
func _blanks(p: Puzzle) -> Array:
	var shape := _shape(p)
	var out := []
	if shape == "":
		return out
	var m := _shape_match(shape, _exact_requests(p)) if p is RequestPuzzle else RegEx.create_from_string("^" + RegEx.create_from_string(BLANK).sub(_escape(shape), "(.+?)", true) + "$").search(_answer_query(p))
	if m:
		var names := RegEx.create_from_string(BLANK).search_all(shape)
		for i in range(1, m.get_group_count() + 1):
			if i <= names.size() and names[i - 1].get_string() == "enter_service":
				continue  # a service's name is on every boot screen: no secret
			out.append(m.get_string(i).strip_edges().trim_prefix("'").trim_suffix("'").to_lower())
	return out


func _has_word(text: String, word: String) -> bool:
	return RegEx.create_from_string("(?i)(?<![\\w-])" + _escape(word) + "(?![\\w-])").search(text) != null


# --- The case board ------------------------------------------------------------

## Columns the Tables page may find though they aren't tables (case id -> piece ids).
## The caller's: the work order says "ext.", and no other column could hold it
## (Teaching audit of PR #206).
const TABLES_PAGE_COLUMNS := {"caller": ["column"], "last_visitor": ["column"]}
## What the case board showed this floor that the world hadn't: judged once a floor.
var _board_bad: Array[String] = []
## Steps at which some case had pieces: 0 on a floor with no board yet.
var _board_steps := 0
## Where this floor starts in `taught`: a value shown on an earlier floor isn't
## found here (a word from the book is: the player knows it).
var _board_from := 0


## The case board never shows the lost player more than the world has (rubric, "Case
## board"). At every step of solve(), on every unsolved case with pieces:
##   - a found piece's value is on a screen it has read on this floor, on a paper or
##     sign in a room it has worked in, in the to-do or in the book: the board writes
##     down only what the player was shown (a paper three rooms away hasn't been),
##   - the Tables page finds only tables: a column picked from several stays the
##     hint's enter_ blank,
##   - a missing piece reads as a named enter_ blank: a value as its hint names it, a
##     word by what it does (enter_sort_words); never ? (Augustine, 2026-12-24),
##   - a puzzle typed under threat doesn't write its pieces in (Game.set_assemble).
func check_board(level: Node, ui: TerminalUI, p: Puzzle = null, threat := false) -> void:
	var game := _game()
	var here := "\n".join([taught.substr(_board_from), screen(ui), world_text(level, ui.terminal), _book_text()])
	var any := false
	for c in game.notebook_cases:
		if c.get("solved", false) or c.get("pieces", []).is_empty():
			continue
		any = true
		for piece in c.pieces:
			var value := str(piece.value)
			var said := ""
			if piece.found and not game.hint_shows(here if not _is_word(value) else taught + here, value):
				said = "shows %s, which the world hasn't (from: %s)" % [value, piece.get("from", "")]
			elif piece.found and piece.get("from", "") == "Tables page" and not level.db.table_names().has(value) \
					and not TABLES_PAGE_COLUMNS.get(c.id, []).has(piece.id):
				said = "takes %s from the Tables page, but only tables are found there" % value
			elif not piece.found and str(c.get("query", "")).contains("{%s}" % piece.id) and not str(piece.get("blank", "")).begins_with("enter_"):
				said = "writes its missing piece %s as %s, not as a named enter_ blank" % [value, piece.get("blank", game.PIECE_MISSING)]
			if said != "":
				_board_flag("%s/%s %s" % [c.id, piece.id, said])
	if p != null and threat:
		var c: Dictionary = game.case_info(p.case_id)
		if not c.get("pieces", []).is_empty() and not c.get("solved", false) and c.get("assemble", true):
			_board_flag("%s is typed under threat, but its board writes the pieces in" % p.id)
	if any:
		_board_steps += 1


func _board_flag(said: String) -> void:
	if not _board_bad.has(said):
		_board_bad.append(said)


## Puzzle `p`'s case board, if its query so far is complete and typing it would
## solve `p` (""). A practice puzzle's board mustn't be, before the player starts:
## then the board has done the thinking step.
func board_solves(level: Node, p: Puzzle) -> String:
	var game := _game()
	var c: Dictionary = game.case_info(p.case_id)
	if c.get("pieces", []).is_empty() or c.get("solved", false):
		return ""
	var q: String = game.case_query(p.case_id)
	if has_blank(q) or q.contains(game.PIECE_MISSING):
		return ""
	var res: Dictionary = level.db.execute(q)
	return q if res.ok and p.matches(level.db, res) else ""


## A piece that is a word from the book (ORDER BY, DESC, LIMIT 5, >), not a value.
func _is_word(value: String) -> bool:
	return not keywords_in(value).is_empty() or ["<", ">", "<=", ">=", "=", "!="].has(value)


## The chapters in the book so far: the board may name a word they show.
func _book_text() -> String:
	return "\n".join(_game().book_chapters.map(func(id): return JSON.stringify(Books.chapter(id))))


## The floor's verdict on its case board, once it's walked (nothing on a floor with
## no board yet). Starts the next floor's count.
func board_verdict(where: String) -> void:
	if _board_steps > 0:
		check(_board_bad.is_empty(), "%s: the case board never shows more than the world has (%s)" % [where, "; ".join(_board_bad) if _board_bad else "%d steps" % _board_steps])
	_board_bad.clear()
	_board_steps = 0
	_board_from = taught.length()


# --- The crew's auto-jots ---------------------------------------------------------

## Titles of found_in papers seen on some floor, so check_jot_rules can tell a typo.
var _jot_docs := {}


## Augustine's rule for the crew's auto-jots (2026-10-20): "No auto-jot will contain
## clues players need to find. If it was in the dialogue, but can be found in the level,
## the auto-jot will be more vague." A jot whose fact is on a paper (found_in) must not
## name what that paper gives: a table, a snake_case column, a filled-in blank, a quoted
## value, an id or a number. And no jot may hold any of this floor's puzzle answers or
## hint-1 blanks.
func check_jots(level: Node, where: String) -> void:
	var docs := {}
	for d in level.find_children("*", "Document", true, false):
		docs[d.title] = d
	var names: Array = level.db.table_names()
	for tb in level.db.table_names():
		for c in level.db.table_schema(tb):
			if str(c["name"]).contains("_"):
				names.append(str(c["name"]))
	var bad := []
	var jots := []
	for id in VoiceLines.LINES:
		var l: Dictionary = VoiceLines.LINES[id]
		var jot := str(l.get("jot", ""))
		if jot == "":
			continue
		jots.append(jot)
		for title in l.get("found_in", []):
			if not docs.has(title):
				continue
			_jot_docs[title] = true
			var d = docs[title]
			var text: String = d.plain_text() + "\n" + "\n".join(d.clues.map(func(k): return str(k.get("text", ""))))
			var given := []
			for line in d.lines():
				if line.has("filled"):
					given.append(str(line.filled))
			for n in names:
				if _has_word(text, n):
					given.append(n)
			for m in RegEx.create_from_string("'([^']+)'|\\b[A-Z]+-\\d+\\b|\\b\\d{2,}\\b").search_all(text):
				given.append(m.get_string(1) if m.get_string(1) != "" else m.get_string())
			for g in given:
				if _has_word(jot, g):
					bad.append("%s names '%s' from %s" % [id, g, title])
	var all_jots := "\n".join(PackedStringArray(jots))
	for p in _puzzles(level):
		for v in _answer_values(level, p) + _blanks(p):
			if v.length() >= 3 and _has_word(all_jots, v):
				bad.append("a jot holds %s's %s" % [p.id, v])
	check(bad.is_empty(), "%s: the crew's jots stay vague about the papers and hold no answer or hint-1 blank (%s)" % [where, "; ".join(bad) if bad else "%d jots" % jots.size()])


## Once every floor is walked: secret lines carry no jot, and every found_in names a
## paper that's really in the game.
func check_jot_rules() -> void:
	var secret := []
	var missing := []
	for id in VoiceLines.LINES:
		var l: Dictionary = VoiceLines.LINES[id]
		if l.get("secret", false) and l.has("jot"):
			secret.append(id)
		for title in l.get("found_in", []):
			if not _jot_docs.has(title):
				missing.append("%s: %s" % [id, title])
	check(secret.is_empty(), "jots: lines that hide a secret are never jotted (%s)" % (", ".join(secret) if secret else "none"))
	check(missing.is_empty(), "jots: every found_in names a paper that's in the level (%s)" % (", ".join(missing) if missing else "all found"))


# --- Level 1: the server floor -------------------------------------------------

func walk_level_1(seed_value: int) -> void:
	_game().new_run(seed_value)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	level.pace_s = 0.0  # a side case's paper opens it at once (M5's minute is tested in hints)
	level._on_asked()  # Rourke has asked the crew to find the fault
	check_case_clues(level, "server floor (seed %d)" % seed_value)
	check_jots(level, "server floor (seed %d)" % seed_value)
	var todo: String = _game().current_todo()
	check(todo != "" and not todo.contains(level.answer), "server floor: the to-do names the job, never the controller (%s)" % todo)
	var ui: TerminalUI = level.terminal_ui
	# The reference card is on the controller racks (W15), read on the way to the terminal.
	read_paper(level, "SERVER ROOM A - DOOR CONTROLLERS")
	ui.open(level.terminal, level.player)
	check(_doc(level, "SERVER ROOM A - DOOR CONTROLLERS").plain_text().contains("door_controllers") and world_text(level, level.terminal).contains("'fault'") and not screen(ui).contains("zone %s" % level.zone), "server room: the rack card names the table, the desk papers 'fault', and the zone comes from the doors query, not the boot screen")
	# First step: the stuck doors, and the zone they share (only the doors table has it).
	# The case's query is the doors query until their zone is pointed at (S7).
	check(_game().case_query("controller").begins_with("SELECT name, zone FROM") and not _game().case_query("controller").contains("door_controllers"), "server room: the case's first query is the doors one (%s)" % _game().case_query("controller"))
	var h := await solve(level, ui, level.stuck_doors_puzzle, false, 3, "", false, func(): return level.stuck_listed)
	check(h >= 0 and h <= rescue_tier(level.stuck_doors_puzzle), "server room: a lost player lists the stuck doors once a hint gives the query (hints %d)" % h)
	var stuck := last_table(screen(ui)).filter(func(r): return ["Server Room A rear exit", "Server Room C", "Lift 1, server floor"].has(r.get("name", "")))
	check(stuck.size() == 3 and stuck.all(func(r): return r.get("zone", "") == level.zone), "server room: the shift log's stuck doors share one zone in the result")
	check(point_cell(ui, "zone", level.zone, "Server Room C") and await _until(func(): return level.stuck_doors_puzzle.solved, 2.0), "server room: pointing at a stuck door's zone answers the first step")
	check(_game().case_query("controller").contains("zone = '%s'" % level.zone), "server room: with the zone found, the controller's query writes it in (%s)" % _game().case_query("controller"))
	h = await solve(level, ui, level.controller_puzzle, false, 3, "", false, func(): return level.controller_listed)
	check(h >= 0 and h <= rescue_tier(level.controller_puzzle), "server room: a lost player finds the controller once a hint gives the query (hints %d)" % h)
	# Read the answer off the result table, then find that rack in the room.
	var rows := last_table(screen(ui))
	var id: String = rows[0].get("id", "") if rows.size() == 1 else ""
	check(id != "" and has_world_label(level, id), "server room: the result names one controller, and a rack is labelled %s" % id)
	check(point_cell(ui, "id", id) and await _until(func(): return level.controller_puzzle.solved, 2.0), "server room: pointing at its id answers the controller's step")
	# Then the reset's sign-off: how many controllers are faulted, floor-wide.
	check(_game().current_todo() == level.COUNT_TODO, "server room: once the controller is found, the to-do asks for the sign-off's count")
	# WARDEN's printout is on the print room's line printer (W16): read where it lies.
	read_paper(level, "WARDEN DIAGNOSTICS")
	h = await solve(level, ui, level.count_puzzle, false, 3, "", false, func(): return level.counted)
	check(h >= 0 and h <= rescue_tier(level.count_puzzle), "server room: a lost player counts the faulted controllers once a hint gives the query (hints %d)" % h)
	check(point_cell(ui, "", str(level.faulted)) and await _until(func(): return level.count_puzzle.solved, 2.0), "server room: pointing at the number logs the count")
	ui.close()
	var panel := find_interactable(level, "Reset controller " + id)
	check(panel != null, "server room: that rack has a reset panel the player can press")
	if panel:
		panel.interact(level.player)
	for i in 1500:  # Rourke walks over to badge the reset
		if level.doors["SRA-EXIT"].is_open:
			break
		await t.physics_frame
	check(level.doors["SRA-EXIT"].is_open and not level.room_c_door.locked, "server room: resetting the controller read off the screen frees the floor's stuck doors")
	# Optional: the overheating rack, comparison with > practised safely. The query
	# only finds the rack; reseating its fan tray in Server Room B solves it.
	# The sealed back door's plate opens the case.
	for d in level.find_children("*", "Document", true, false):
		if d.title == "Fire interlock":
			d.report_open(level.player)
	check(await _until(func(): return _game().case_info("hot_rack").get("open", false), 2.0), "server floor: the fire interlock plate opens the hot rack's case")
	# What counts as too hot is on the monitoring card in Server Room B, by the trays (M4).
	read_paper(level, "SERVER ROOM B - RACK MONITORING")
	ui.open(level.terminal, level.player)
	var hot: String = level.hot_rack
	h = await solve(level, ui, level.hot_rack_puzzle, false, 3, "", false, func():
		var r := last_table(screen(ui))
		return r.size() == 1 and r[0].get("id", "") == hot)
	check(h >= 0 and h <= rescue_tier(level.hot_rack_puzzle), "server floor: a lost player finds the hot rack once a hint gives the query (hints %d)" % h)
	check(point_cell(ui, "id", hot) and await _until(func(): return level.hot_rack_found, 2.0), "server floor: pointing at the hot rack's id finds it")
	ui.close()
	var tray := find_interactable(level, "Reseat the fan tray (%s)" % hot)
	check(tray != null, "server floor: the rack the query names has a fan tray to reseat")
	if tray:
		tray.interact(level.player)
	check(await _until(func(): return not level.vault_back.locked, 6.0), "server floor: reseating the hot rack's tray releases the cable vault's back door")
	# Optional: the dark break room, OR practised safely. The query lists the lights
	# that are out; the circuit reset by the break room door fixes them. Facilities'
	# card by the break room opens the case and names the two statuses (M4).
	for d in level.find_children("*", "Document", true, false):
		if d.title == "FACILITIES - LIGHTING CIRCUITS":
			d.report_open(level.player)
	read_paper(level, "FACILITIES - LIGHTING CIRCUITS")
	check(await _until(func(): return _game().case_info("dark_room").get("open", false), 2.0), "server floor: facilities' card opens the dark room's case")
	ui.open(level.terminal, level.player)
	h = await solve(level, ui, level.dark_room_puzzle, false)
	check(h >= 0 and h <= rescue_tier(level.dark_room_puzzle), "server floor: a lost player lists the lights that are out once a hint gives the query (hints %d)" % h)
	ui.close()
	var reset := find_interactable(level, "Reset the lighting circuit")
	check(reset != null, "server floor: the break room has a circuit reset to press")
	if reset:
		reset.interact(level.player)
	check(await _until(func(): return level.lights["1-BREAK"][0].visible, 6.0), "server floor: the reset lights the break room")
	board_verdict("server floor (seed %d)" % seed_value)
	level.queue_free()
	await t.process_frame


# --- Level 2: Security Office -----------------------------------------------

# --- Level 2: Secure Lab B (Rourke turns) -------------------------------------

## Wait up to `seconds` of game time for `cond`.
func _until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0 / Engine.time_scale)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await t.physics_frame
	return true


## Locked in Vale's lab after the fight, the lost player gets out with Level 1's
## WHERE / AND on this lab's zone, read off the room, and may read the frame in
## badge_log with ORDER BY. Rourke is left untied: the case with the most going on.
func walk_lab(seed_value: int) -> void:
	_game().new_run(seed_value)
	var level = load("res://scenes/level_2.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	Engine.time_scale = 4.0
	for i in 20:
		await t.physics_frame
	level.watcher.active = false
	var lab = level.lab
	var p: Player = level.player
	var ui: TerminalUI = level.terminal_ui
	check(await _until(func(): return lab.phase == "badge", 90.0), "lab: Rourke leads the crew to the lab door")
	check(world_text(level).contains("CTRL ZONE " + level.data.lab_zone), "lab: the door plate shows the lab's controller zone before anyone goes in")
	lab.reader.interact(p)
	await _until(func(): return level.doors["SECLAB-B"].is_open, 10.0)
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-21.5, 0.1, -10.5)))
	await _until(func(): return lab.phase == "fight", 100.0)
	p.health = 100000.0
	for i in 30:
		if lab.rourke.state == Rourke.State.DOWN:
			break
		lab.rourke.take_hit(p)
		await t.physics_frame
		await t.physics_frame
	check(await _until(func(): return lab.switches.values().all(func(s): return s.enabled) and not lab.terminal.locked, 60.0), "lab: after the fight, her terminal opens and the switches wake")
	ui.open(lab.terminal, p)
	var near: String = world_text(level, lab.terminal)
	check(near.contains("zone " + level.data.lab_zone) or near.contains("ZONE " + level.data.lab_zone), "lab: a card inside the lab gives its controller zone (the door plate is outside the locked door)")
	# The response clock starts at the first query (M2): from then on it's under pressure.
	var hunted: bool = level.watcher.active or (lab.rourke.visible and lab.rourke.state != Rourke.State.DOWN) or lab.response_left > 0.0 or lab.clock_waiting
	# The response clock, measured: game time passes as a first-time player reads,
	# thinks and types (PACE_*), so the clock and any re-key run for real.
	paced = 0.0
	var clock_from: float = Level2Lab.RESPONSE_TIME
	var zone: String = level.data.lab_zone
	var h := await solve(level, ui, lab.door_puzzle, hunted, 3, "", true, func(): return lab.door_listed)
	check(h >= 0 and h <= rescue_tier(lab.door_puzzle), "lab: a lost player lists the lab door's controller once a hint gives the query (hints %d)" % h)
	var shown := last_table(screen(ui))
	var id: String = shown[0].get("id", "") if shown.size() == 1 else ""
	check(point_cell(ui, "id", id) and await _until(func(): return lab.door_puzzle.solved and lab.powered, 2.0), "lab: pointing at the id it gives finds the controller, and the switches get power")
	check(not _game().current_todo().contains(level.data.lab_answer), "lab: the to-do doesn't name the controller")
	await _spend(10.0)  # across the lab to the switch wall
	var used: float = clock_from - lab.response_left
	print("  INFO  lab clock (seed %d): a first-time player reaches the switch after %d s of %d (%d hint%s)" % [seed_value, used, Level2Lab.RESPONSE_TIME, h, "" if h == 1 else "s"])
	check(lab.response_left > 0.0 and level.data.lab_zone == zone, "lab: a first-time player who reads the hints reaches the switch before the security response re-keys the zone (%d s left)" % lab.response_left)
	ui.close()
	var sw: Interactable = find_interactable(level, "Reset " + level.data.lab_answer)
	check(sw != null, "lab: a switch on the wall carries the id the query gave")
	if sw:
		sw.interact(p)
	check(await _until(func(): return level.doors["SECLAB-B"].is_open, 5.0), "lab: resetting the controller read off the screen opens the lab door")
	Engine.time_scale = 1.0
	board_verdict("lab (seed %d)" % seed_value)
	level.queue_free()
	await t.process_frame


func walk_level_2(seed_value: int) -> void:
	_game().new_run(seed_value)
	_game().rourke_fate = "killed"  # the security section; the lab has its own walk
	var level = load("res://scenes/level_2.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	check_case_clues(level, "security floor (seed %d)" % seed_value)
	check_jots(level, "security floor (seed %d)" % seed_value)
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 0.1, 8.6))  # at the booth
	await _until(func(): return _game().case_info("cameras").has("blank"), 30.0)  # the crew's arrival lines first
	ui.open(level.booth, p)
	var h := await solve(level, ui, level.cameras_puzzle, level.loose, 3, "", false, func(): return level.cams_listed)
	check(h == 0, "security: the boot screen gets a new player through GET /cameras (hints %d)" % h)
	check(point_cell(ui, "motion", "true") and await _until(func(): return level.cameras_puzzle.solved, 2.0), "security: pointing at the camera whose motion is true answers it")
	h = await solve(level, ui, level.pike_puzzle, level.loose, 3, "", false, func(): return level.pike_listed)
	check(h >= 0 and h <= rescue_tier(level.pike_puzzle), "security: LIKE is practised on Pike, safely, from the case's query and the papers (hints %d)" % h)
	var pike_rows := last_table(screen(ui)).filter(func(r): return r.get("name", "").begins_with("PIKE"))
	check(pike_rows.size() == 1 and point_cell(ui, "pin", pike_rows[0].get("pin", "")) and await _until(func(): return level.pike_puzzle.solved, 2.0), "security: pointing at Pike's PIN finds him")
	check(not level.loose, "security: Pike's PIN doesn't wake it yet (M7)")
	# Step 2, calmly: the last guard badge through SEC-EXIT, from the sorted log.
	h = await solve(level, ui, level.last_puzzle, level.loose, 3, "", false, func(): return level.last_listed)
	check(h >= 0 and h <= rescue_tier(level.last_puzzle), "security: a lost player lists the SEC-EXIT swipes in time order once a hint gives the query (hints %d)" % h)
	var swipes := last_table(screen(ui)).filter(func(r): return r.get("badge_id", "").begins_with("G-"))
	var badge: String = swipes[-1].get("badge_id", "") if not swipes.is_empty() else ""
	check(point_cell(ui, "badge_id", badge) and await _until(func(): return level.last_puzzle.solved, 2.0), "security: pointing at the last G- badge in the list answers step 2")
	check(level.loose, "security: the night lead's badge found, CAM-2 freezes (the pressure starts)")
	# Pressure means the Watcher can actually hunt.
	var hunting: bool = level.watcher.active
	level.watcher.active = false  # keep the walkthrough deterministic from here
	# Step 3: the case's query names the badge already. A lost player who can't
	# build it gets it from the hint that gives the query.
	h = await solve(level, ui, level.har_puzzle, hunting, 3, "", false, func(): return level.lead_listed)
	check(h >= 0 and h <= rescue_tier(level.har_puzzle), "security: a lost player lists the night lead's PIN once a hint gives the query (hints %d)" % h)
	var rows := last_table(screen(ui))
	var pin: String = rows[0].get("pin", "") if rows.size() == 1 else ""
	check(pin.length() == 4 and point_cell(ui, "pin", pin) and await _until(func(): return level.har_puzzle.solved, 2.0), "security: the result shows one guard, and pointing at their PIN finds it")
	ui.close()

	# Curious players check the door panel before the PIN: its boot text invites it.
	ui.open(level.panel, p)
	ui.run("GET /doors/SEC-EXIT")
	remember(level, ui)
	ui.close()

	# The main path: the PIN opens the office door, then the stairwell keypad past the Watcher.
	check(level.office_pad.screen.text.contains("GUARD PIN"), "security: the office door's wall keypad asks for a guard PIN")
	level.type_pin("office", pin, p)
	check(level.office_open, "security: the PIN read off the screen opens the Security Office")
	hunting = level.watcher.active
	level.watcher.active = false
	check(level.exit_pad.screen.text.contains("GUARD PIN"), "security: the stairwell's wall keypad asks for a guard PIN")
	level.type_pin("exit", pin, p)
	check(level.pin_entered and not level.door_open, "security: the PIN read off the screen is accepted, and the door lies")

	# The door didn't open. The player goes back to the panel and asks for help.
	ui.open(level.panel, p)
	ui.run(".hint")
	var hint_text := screen(ui).get_slice("[SYSOP]:", screen(ui).count("[SYSOP]:"))
	check(hint_text.contains("B-") or hint_text.to_lower().contains("breaker"),
		"security: .hint at the panel still helps after the door lies, even if the player checked the door earlier (says: %s)" % hint_text.strip_edges().left(60))
	var before := screen(ui).length()
	for q in queries_in(screen(ui)):
		ui.run(q)
		if level.door_checked:
			break
	var after := screen(ui).substr(before)
	var m := RegEx.create_from_string("B-(\\d)").search(after)
	check(m != null, "security: re-checking the door shows which breaker tripped")
	ui.close()
	var breaker := find_interactable(level, "Reset breaker " + (m.get_string() if m else "?"))
	check(breaker != null, "security: that breaker is labelled in the box")
	if breaker:
		breaker.interact(p)
	for i in 5:
		await t.physics_frame
	check(level.doors["SEC-EXIT"].is_open, "security: the breaker read off the screen opens SEC-EXIT")
	# The door puzzle counts as solved once the door really opens: check what it taught.
	ui.open(level.panel, p)
	await solve(level, ui, level.door_puzzle, hunting)
	ui.close()

	# Dying to the Watcher should tell you why it could move.
	level.loose = true
	level.hud._notice.text = ""
	level.on_player_died()
	# The HUD only points at the terminals; the reason is a terminal line you can note.
	var said: String = level.hud._notice.text.to_lower()
	var lines: String = "\n".join(Array(level.booth.transcript) + level.booth.boot_lines).to_lower()
	check(said.contains("message") and (lines.contains("froze") or lines.contains("last_frame")),
		"security: after the Watcher gets you, the screen points to a terminal that says why it could move (a camera froze)")
	board_verdict("security floor (seed %d)" % seed_value)
	level.queue_free()
	await t.process_frame


# --- Level 3: the Records Archive on 18 ---------------------------------------

## The floor's pacing (plan/teaching/v0.10-floor-18.md): arrive quiet and practise at
## the desk (COUNT from the sticky, DISTINCT from the memo, GROUP BY from the tally by
## the stacks doors); Security's sheet in the north corridor asks which room, and the
## night's count (or Mercer's boxes in the catalogue) names it, still calm; the crank
## wakes the Shredder, and the keyholder's badge from the readers' log is the code on
## Mercer's lock; his room is the breather, where the card and his battery PC teach
## IS NULL safely; back at the desk under threat, the slips name the box on the
## returns cart with the stair key in it. Every station has its ladder (COUNT's is the
## short review one: it was practised on 14). Each answer is pointed at.
func walk_level_3(seed_value: int, route: String) -> void:
	_game().new_run(seed_value)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	var where := "records archive (seed %d, %s route)" % [seed_value, route]
	room_reach = 16.5  # the desk's papers are on the reading room's walls; the tally by the stacks doors is beyond
	check_case_clues(level, where)
	check_jots(level, where)
	check_no_copy_under_pressure(level, where)
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), level.to_global(Vector3(-0.8, 0.1, 2.6)))
	ui.open(level.desk, p)
	var seen := screen(ui) + "\n" + world_text(level, level.desk)
	check(seen.contains("retrieval_slips") and seen.contains("access_log") and seen.contains("catalogue"), "%s: the desk's papers and boot screen name the three tables" % where)
	check(seen.contains(Level3Data.NIGHT), "%s: the night's date is written on the desk the way the readers log it" % where)
	check(seen.contains("COUNT") and seen.contains("DISTINCT") and not seen.contains("GROUP BY") and _doc(level, "Reader tally").plain_text().contains("GROUP BY"), "%s: COUNT and DISTINCT are found on papers in the desk's reading room; GROUP BY on the tally by the stacks doors (M4)" % where)
	check(not seen.contains("IS NULL"), "%s: IS NULL is not on the desk: it's the word the crew looks up in Mercer's room" % where)
	# The desk's chores, asked by the clipboard, the memo and the note by the spike.
	var asks := world_text(level, level.desk)
	check(asks.contains("OPEN AT END OF SHIFT") and asks.contains("every department") and asks.contains("never checked back in"), "%s: each practice station is asked for on a paper at the desk" % where)
	_doc(level, "Retrieval slips").open_reader(p).close()
	check(_game().case_info("duties").get("open", false) and not _game().case_info("duties").get("solved", false), "%s: reading the clipboard opens the night clerk's list as a case" % where)
	# Quiet: COUNT as review (its short ladder), then the two new words, each found on
	# a paper that shows it (and practised at once). Each answer is pointed at, or is
	# the whole result.
	var h := await solve(level, ui, level.slips_puzzle, level.shredder_awake, 3, "", false, func(): return level.slips_listed)
	check(h <= rescue_tier(level.slips_puzzle), "%s: the slips count is built from the sticky's shape; a lost player waits on its ladder (hints %d)" % [where, h])
	if not level.slips_listed:
		ui.run(level.slips_puzzle.solution_sql)
	check(point_cell(ui, "", str(level.data.open_slips)) and await _until(func(): return level.slips_puzzle.solved, 2.0), "%s: pointing at the open slips' count fills the clipboard's blank" % where)
	# The memo's query covers every room: copying it shows DISTINCT at work (the
	# practice) but the station wants the stacks only, so the WHERE is the player's
	# (or its ladder's).
	ui.run("SELECT DISTINCT dept FROM catalogue")
	remember(level, ui)
	var every := last_table(screen(ui)).size()
	check(not level.depts_puzzle.solved and taught.contains("SELECT DISTINCT dept FROM catalogue;") and _said(level.desk, level.DEPTS_EVERY), "%s: DISTINCT is practised by copying the memo, safely; SYSOP says the stacks station still needs the player's WHERE" % where)
	h = await solve(level, ui, level.depts_puzzle, level.shredder_awake)
	check(h <= rescue_tier(level.depts_puzzle) and level.depts_puzzle.solved and last_table(screen(ui)).size() < every, "%s: the memo's list has more departments than the stacks: the WHERE narrows it, from the player or the ladder (hints %d)" % [where, h])
	# The clipboard says September's tally is up by the stacks doors: the player goes
	# and reads it (M4), then types its count at the desk.
	read_paper(level, "Reader tally")
	_doc(level, "Reader tally").report_open(p)
	h = await solve(level, ui, level.tally_puzzle, level.shredder_awake)
	check(h <= rescue_tier(level.tally_puzzle) and level.tally_puzzle.solved and _game().spot_found("reader_tally"), "%s: GROUP BY is practised from the reader tally by the stacks doors, safely (hints %d)" % [where, h])
	check(_game().case_info("duties").get("solved", false), "%s: the night clerk's three chores close the clerk's case" % where)
	ui.run(level.tally_puzzle.solution_sql)
	var top := ""
	var most := -1
	for r in last_table(screen(ui)):
		for k in r:
			if str(k).to_lower() == "count(*)" and int(r[k]) > most:
				most = int(r[k])
				top = r.get("room", "")
	check(top == "READING ROOM", "%s: the whole log puts the reading room first (the decoy)" % where)
	ui.close()

	# North: Security's sheet by the shredding room's reader asks which room. Nothing
	# wakes on the way (M1): the question is read, and answered, calmly.
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-9.5, 0.1, -23.5)))
	for i in 10:
		await t.physics_frame
	var sheet = _doc(level, "Reader exceptions")
	check(sheet != null and level.to_local(sheet.global_position).z < -22.0 and not level.shredder_awake, "%s: Security's sheet hangs in the north corridor, and walking there wakes nothing" % where)
	sheet.open_reader(p).close()
	for i in 3:
		await t.physics_frame
	check(level.room_asked and _game().case_info("room").get("open", false) and not _game().case_info("room").get("solved", false), "%s: reading it opens the room case, unsolved" % where)
	var host: String = level.data.host
	check(level.safe_door.locked, "%s: Mercer's door is locked whichever room it's behind: a crank alone opens nothing" % where)

	# Still calm: the room, by one of two routes. The night's count isn't a copy job:
	# the player adds the date (on every reader's screen) and the sort (from Level 0)
	# to the tally's query. Or Mercer's own boxes in the catalogue name it.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), level.to_global(Vector3(-0.8, 0.1, 2.6)))
	ui.open(level.desk, p)
	if route == "visits":
		h = await solve(level, ui, level.visits_puzzle, level.shredder_awake, 3, "", false, func(): return level.room_listed)
		check(h <= rescue_tier(level.visits_puzzle), "%s: the night's count is built, not copied; a lost player waits on its ladder (hints %d)" % [where, h])
		if not level.room_listed:
			ui.run(level.visits_puzzle.solution_sql)  # the player who built it from the papers
		var ranked := last_table(screen(ui))
		check(ranked.size() > 0 and ranked[0].get("room", "") == host, "%s: the top row of the result is the room to look in" % where)
	else:
		# The archivist's own drawer names his boxes' department: the player who reads
		# it lists where they're filed (no paper writes the query out).
		read_paper(level, level.DRAWERS_TITLE)
		check(taught.contains("EXECUTIVE") and not queries_in(world_text(level)).any(func(q): return level.mercer_puzzle.matches(level.db, level.db.execute(q))), "%s: the catalogue route is built, not copied: the archivist's drawer names EXECUTIVE, and no paper writes the query" % where)
		ui.run("SELECT room, title FROM catalogue WHERE dept = 'EXECUTIVE'")
		check(level.room_listed, "%s: Mercer's boxes, listed with their room, answer the room's question" % where)
	check(point_cell(ui, "room", host) and await _until(func(): return level.room_slot == "badge", 2.0) and (level.visits_puzzle.solved if route == "visits" else level.mercer_puzzle.solved), "%s: pointing at the room (%s route) fills the room case's first slot" % [where, route])
	ui.close()
	# The crank: the floor's first loud act, and the hunt starts (M1).
	level.cranks[host].interact(p)
	for i in 5:
		await t.physics_frame
	check(level.shredder_awake, "%s: cranking the room's shelving wakes the Shredder" % where)
	level.shredder.active = false  # keep the walkthrough deterministic from here; the threat is still on
	# The code on the lock, under threat: the notice by the elevators says whose
	# badge; the readers' log says which.
	check(_doc(level, "Push-button locks").plain_text().contains("badge number"), "%s: facilities' notice says the code is the keyholder's badge number" % where)
	ui.open(level.desk, p)
	h = await solve(level, ui, level.keyholder_puzzle, level.shredder_awake, 3, "", false, func(): return level.badge_listed)
	check(h <= rescue_tier(level.keyholder_puzzle), "%s: the keyholder's badge is built, not copied; a lost player waits on its ladder (hints %d)" % [where, h])
	ui.run("SELECT badge_id, holder FROM access_log WHERE room = '%s'" % host)
	remember(level, ui)
	var badges := {}
	for r in last_table(screen(ui)):
		badges[r.get("badge_id", "")] = true
	check(badges.size() == 1 and badges.has(level.data.visitor_badge), "%s: one badge used that room's reader, and its digits are the code" % where)
	check(point_cell(ui, "badge_id", level.data.visitor_badge) and await _until(func(): return level.keyholder_puzzle.solved and level.room_slot == "", 2.0), "%s: pointing at it fills the room case's second slot" % where)
	ui.close()
	var code: String = level.data.visitor_badge.get_slice("-", 1)
	level.type_code(code, p)
	check(level.safe_unlocked and not level.safe_door.locked and _game().case_info("room").get("solved", false), "%s: the badge number read off the screen opens Mercer's lock, and closes the room case" % where)

	# The breather: Mercer's room. The card shows IS NULL on another table; his PC
	# practises it on his own list, safely: the Shredder doesn't fit through side doors.
	var c: Vector3 = level.safe_room_box.get_center()
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(c.x, 0.1, c.z)))
	for i in 5:
		await t.physics_frame
	read_paper(level, "SQL pocket reference")
	var card: String = _doc(level, "SQL pocket reference").plain_text()
	check(has_item(card, "IS NULL") and card.contains("= NULL") and not card.contains("returned_at"), "%s: Mercer's card shows IS NULL on a table that isn't the puzzle's, and warns off = NULL" % where)
	_doc(level, "Mercer's note").open_reader(p).close()
	for i in 3:
		await t.physics_frame
	check(_game().case_info("key").get("open", false) and _game().current_todo() == level.TEXT.todo_key_box and level.key_slot == "pc", "%s: Mercer's note says where the key is and opens the key case, on his own question first" % where)
	ui.open(level.pc, p)
	h = await solve(level, ui, level.pc_puzzle, false, 3, "", false, func(): return level.pc_listed)
	check(h == 0 and level.pc_listed, "%s: IS NULL is practised on Mercer's PC, in the safe room, from the query on its screen (hints %d)" % [where, h])
	var named_pc := true
	for b in level.data.mercer_out:
		named_pc = point_cell(ui, "box_id", b) and named_pc
	check(named_pc and await _until(func(): return level.pc_puzzle.solved and level.key_slot == "cart" and level.floppy.enabled, 2.0), "%s: pointing at both boxes he never put back answers it, and the floppy comes out of the drive" % where)
	ui.close()
	# The cart's boxes are taped: the note alone opens nothing.
	level.cart_boxes[level.data.key_box].interact(p)
	for i in 3:
		await t.physics_frame
	check(not level.key_taken and level.stair_out.locked and level.cart_boxes[level.data.key_box].get_prompt(p) == level.TEXT.box_taped, "%s: with the note read but no query, the key box is still taped: the desk has to name it" % where)
	# Back at the desk, under threat: the box nobody checked back in. SELECT * won't
	# run here, so the player asks for the columns the way the workers' note says.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), level.to_global(Vector3(-0.8, 0.1, 2.6)))
	ui.open(level.desk, p)
	check(world_text(level, level.desk).contains(".schema"), "%s: the workers' note on the desk says how to see a table's columns" % where)
	ui.run(".schema retrieval_slips")
	remember(level, ui)
	check(taught.contains("returned_at") and taught.contains("filled"), "%s: the slips' schema shows the return-time column, and Mercer's PC the 'filled' status" % where)
	# The tempting wrong turn first: = NULL, which the card warns off.
	var before := screen(ui).length()
	ui.run("SELECT box_id FROM retrieval_slips WHERE returned_at = NULL")
	check(not level.unreturned_puzzle.solved and screen(ui).substr(before).contains("(0 rows)"), "%s: = NULL finds nothing, as the card warns" % where)
	h = await solve(level, ui, level.unreturned_puzzle, level.shredder_awake, 3, "", false, func(): return level.cart_listed)
	check(h <= rescue_tier(level.unreturned_puzzle), "%s: the box with the key is built from the card and the PC, or its ladder (hints %d)" % [where, h])
	if not level.cart_listed:
		ui.run(level.unreturned_puzzle.solution_sql)
	var named := last_table(screen(ui)).map(func(r): return r.get("box_id", ""))
	check(named.has(level.data.key_box) and named.size() <= 2, "%s: the result names the key's box (one or two to open, not the whole cart)" % where)
	for b in level.data.unreturned:
		point_cell(ui, "box_id", b)
	check(await _until(func(): return level.unreturned_puzzle.solved and _game().case_info("key").get("solved", false), 2.0), "%s: pointing at each box nobody checked back in closes the key case" % where)
	ui.close()
	# The box on the cart the result named has the key; the stairs open.
	level.cart_boxes[level.data.key_box].interact(p)
	for i in 3:
		await t.physics_frame
	check(level.key_taken and not level.stair_out.locked, "%s: the key is in the box the query named, and it unlocks the stairs down" % where)
	board_verdict(where)
	room_reach = ROOM_REACH
	level.queue_free()
	await t.process_frame


# --- Level 4: the Power Plant on 10, and the way down to G -------------------

## Floor 10's new SQL: UPDATE, INSERT, and checking that a write took. The lost player
## types the writes it finds written out in full (the work order's, the clipboard's,
## the lockup card's) and climbs the ladders for its own values. With `seal`, the crew
## locks the Custodian in its bay (INSERT under pressure), and the read-back at the
## bay's panel runs on its 30-second clock, paced as a first-time player; the ground
## floor is quiet then. Without it, the Custodian is loose all the way down, and the
## front doors' UPDATE and its read-back are typed with it coming.
func walk_level_4(seed_value: int, seal: bool) -> void:
	_game().new_run(seed_value)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	level.completed.disconnect(level._on_completed)  # the walk ends with the floor, not in the next scene
	var net: Node = t.root.get_node("/root/Net")
	var earned: Array = net.profile.earned.duplicate()
	_copied.clear()
	var where := "power plant (seed %d, %s)" % [seed_value, "sealed" if seal else "loose"]
	check_no_copy_under_pressure(level, where)
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false
	# The hall's papers, seen on the way in: the doors' signs. (The gantry card is in
	# the demonstration room, at the end of the labs.)
	for title in ["Control room sign", "Bay sign"]:
		read_paper(level, title)

	# Quiet: the work order at the plant desk. Its UPDATE is last month's breaker, so
	# copying it practises the shape and changes nothing; tonight's id is the
	# player's own step, or its ladder's.
	_doc(level, "Facilities work order").open_reader(p).close()
	ui.open(level.maint, p)
	var h := await solve(level, ui, level.reset_puzzle, _hunted(level))
	check(h <= rescue_tier(level.reset_puzzle) and level.reset_puzzle.solved and not level.alarm, "%s: tonight's breaker is reset from the work order's shape and the panel, with no alarm (hints %d)" % [where, h])
	check(_said(level.maint, level.TEXT.tip_example), "%s: the work order's own UPDATE, copied, gets SYSOP's why" % where)
	h = await solve(level, ui, level.check_puzzle, _hunted(level), 3, "", false, func(): return level.check_listed)
	check(h <= rescue_tier(level.check_puzzle) and level.check_listed, "%s: SYSOP asks whether it took, and the read-back is on the screen, from the case's query or the ladder (hints %d)" % [where, h])
	check(point_cell(ui, "state", "on") and await _until(func(): return level.check_puzzle.solved and _game().case_info("power").get("solved", false), 2.0), "%s: pointing at tonight's breaker's state signs off the work order" % where)
	ui.close()
	# A query's answer is what the panel shows now, with tonight's breaker on.
	check_case_clues(level, where)
	check_jots(level, where)

	# The labs (Level4Labs), one door on from the last, with the Custodian docked: each
	# lab's papers by its terminal, then its write. Design's ticket first.
	check(await _until(func(): return not level.room_doors.hall_design.locked, 10.0), "%s: with the power back, Design's door opens" % where)
	_doc(level, "Job ticket").open_reader(p).close()
	read_paper(level, "Drawing")
	ui.open(level.design_terminal, p)
	h = await solve(level, ui, level.release_puzzle, _hunted(level))
	check(h <= rescue_tier(level.release_puzzle) and level.release_puzzle.solved and level.room_doors.design_materials.is_open, "%s: tonight's job goes on, through the materials store to the cut shop, from the ticket's shape and its top line, or the ladder (hints %d)" % [where, h])
	check(_said(level.design_terminal, Level4Labs.TIPS.tip_last_week), "%s: the ticket's own UPDATE, copied, gets SYSOP's why" % where)
	ui.close()
	# The cut shop: the interlock sheet names the table; look first, then close one.
	for title in ["Interlock sheet", "Override log"]:
		read_paper(level, title)
	ui.open(level.cut_terminal, p)
	h = await solve(level, ui, level.guard_puzzle, _hunted(level))
	check(h <= rescue_tier(level.guard_puzzle) and level.guard_puzzle.solved and level.room_doors.cut_assembly.is_open, "%s: the open guard is found and closed, from the interlock sheet, or the ladder (hints %d)" % [where, h])
	ui.close()
	# Assembly: the platform card numbers the bays. Move it, then raise it.
	_doc(level, "Platform card").open_reader(p).close()
	ui.open(level.assembly_terminal, p)
	h = await solve(level, ui, level.platform_puzzle, _hunted(level))
	check(h <= rescue_tier(level.platform_puzzle) and level.platform_puzzle.solved, "%s: the work platform goes to the high door's bay and up, from the card, or the ladder (hints %d)" % [where, h])
	ui.close()
	# The test cell: the release card names the next stage; Design's write again.
	_doc(level, "Release card").open_reader(p).close()
	read_paper(level, "Run log")
	ui.open(level.test_terminal, p)
	h = await solve(level, ui, level.staging_puzzle, _hunted(level))
	check(h <= rescue_tier(level.staging_puzzle) and level.staging_puzzle.solved and level.room_doors.test_bay.is_open and _game().case_info("labs").get("solved", false), "%s: tonight's job goes to staging, from the release card and the notebook, or the ladder, and the labs' case is solved (hints %d)" % [where, h])
	ui.close()
	check_case_clues(level, where)
	check_jots(level, where)
	# Across the bay, into the demonstration room: the gantry card on its wall.
	read_paper(level, "Gantry card")

	# The control room, open with the power back: the clipboard's rule, then the
	# crew's own row in the log, read back. The clerk's crib is another contractor's.
	check(await _until(func(): return level.ctrl_door.is_open, 10.0), "%s: with the power back, the control room's door opens" % where)
	_doc(level, "Contractor log").open_reader(p).close()
	ui.open(level.controller, p)
	h = await solve(level, ui, level.login_puzzle, _hunted(level))
	check(h <= rescue_tier(level.login_puzzle) and level.login_puzzle.solved and not level.logged_in, "%s: the crew's own row goes in, from the crib's shape, the notebook's number and the clock, or the ladder (hints %d)" % [where, h])
	h = await solve(level, ui, level.login_read_puzzle, _hunted(level), 3, "", false, func(): return level.login_listed)
	check(h <= rescue_tier(level.login_read_puzzle) and level.login_listed, "%s: the log is read back (hints %d)" % [where, h])
	check(point_cell(ui, "job", level.data.ticket) and await _until(func(): return level.logged_in, 2.0), "%s: pointing at our own job number in it, the log-in counts" % where)
	# Facilities' notice names the fire exit. Its row would have said CONTAINMENT.
	h = await solve(level, ui, level.main_doors_puzzle, _hunted(level))
	check(h <= rescue_tier(level.main_doors_puzzle) and level.accident, "%s: main_doors, opened by the notice's name, is the accident (hints %d)" % [where, h])
	level.custodian.process_mode = Node.PROCESS_MODE_DISABLED  # keep the walk deterministic: it's loose, but stands still
	check(_hunted(level), "%s: the Custodian is loose" % where)

	if seal:
		# The lockout, with the Custodian loose. The card by the panel (in view of the
		# plant desk) names the table and its columns; the row is the player's to build.
		h = await solve(level, ui, level.lockout_puzzle, _hunted(level))
		check(h <= rescue_tier(level.lockout_puzzle) and level.lockout_until > 0, "%s: the bay's lockout is logged, built from the card and the panel, or the ladder (hints %d)" % [where, h])
		ui.close()
		var tries := 0
		while not level.sealed and tries < 2:
			tries += 1
			if level.lockout_until == 0:
				# It lapsed: the row came out. Log it again (its query is on the screen now).
				ui.open(level.controller, p)
				await solve(level, ui, level.lockout_puzzle, _hunted(level))
				ui.close()
			# The clock, measured: across to the bay's panel at a run, then the read-back
			# as a first-time player reads, thinks and types (PACE_*).
			Engine.time_scale = 4.0
			paced = 0.0
			var ended := [-1.0]
			await _spend(_bay_run(level) / Player.SPRINT_SPEED)
			ui.open(level.bay_terminal, p)
			h = await solve(level, ui, level.readback_puzzle, _hunted(level), 3, "", true, func():
				if ended[0] < 0.0 and (level.sealed or level.lockout_until == 0):
					ended[0] = paced
				return ended[0] >= 0.0 or level.readback_listed)
			if level.readback_listed and level.lockout_until > 0:
				# Found it on the screen: a moment to find the breaker and click it.
				await _spend(PACE_THINK)
				point_cell(ui, "breaker", level.data.bay_breaker)
				await _until(func(): return level.sealed or level.lockout_until == 0, 2.0)
			if ended[0] < 0.0:
				ended[0] = paced
			ui.close()
			Engine.time_scale = 1.0
			print("  INFO  lockout read-back (seed %d, try %d): %s %d s after the lockout went in, of %d (%d hint%s)" % [seed_value, tries, "sealed" if level.sealed else "lapsed", ended[0], level.LOCKOUT_WINDOW, h, "" if h == 1 else "s"])
		check(level.sealed and _game().case_info("seal").get("solved", false), "%s: a first-time player seals the bay within two tries of the read-back clock" % where)
	else:
		ui.close()

	# Down STAIR 1 to the ground floor, where the crew came in (the walk itself is
	# tests/stair_walk_tests.gd's): everyone on G's landing.
	p.global_transform = level.player_spawn_on_ground(0)
	check(await _until(func(): return level.on_ground and not p.input_locked, 10.0), "%s: everyone down the stairs, on G" % where)
	level.lie_time = 0.3
	check_no_copy_under_pressure(level, where + ", on G")
	# The front doors: the lockup card shows the dock's UPDATE and names main_entrance.
	# Sealed, nothing hunts the crew down here (the architect knows; no fix asked).
	var calm := "" if _hunted(level) else "sealed, nothing hunts on G: told the architect 2026-10-21, no fix asked"
	ui.open(level.front_desk, p)
	h = await solve(level, ui, level.entrance_puzzle, _hunted(level), 3, calm)
	check(h <= rescue_tier(level.entrance_puzzle) and level.entrance_puzzle.solved, "%s: the front doors' row is changed, from the card's shape and its last line, or the ladder (hints %d)" % [where, h])
	check(_said(level.front_desk, level.TEXT.tip_dock), "%s: the card's dock UPDATE, copied, gets SYSOP's why" % where)
	check(await _until(func(): return level.db.read_only, 5.0), "%s: then Epsilon puts the row back" % where)
	var done := [false]
	level.completed.connect(func(): done[0] = true)
	h = await solve(level, ui, level.verify_puzzle, _hunted(level), 3, calm, false, func(): return level.verify_listed)
	check(h <= rescue_tier(level.verify_puzzle) and level.verify_listed, "%s: the front doors' row is read back (hints %d)" % [where, h])
	check(point_cell(ui, "unlocked", "0", "main_entrance") or point_cell(ui, "unlocked", "0"), "%s: its unlocked is pointed at" % where)
	check(await _until(func(): return _game().case_info("entrance").get("solved", false), 2.0), "%s: reading the row back shows the lie" % where)
	ui.close()
	Engine.time_scale = 4.0
	check(await _until(func(): return done[0], 120.0), "%s: locked in, the floor ends" % where)
	Engine.time_scale = 1.0
	net.profile.earned = earned
	board_verdict(where)
	level.queue_free()
	await t.process_frame


## Floor 10's hidden secret: an UPDATE on terminal_policy lifts a terminal's row
## cap, with a WHERE on one, without one on all four. It stops there: floors 9, B1
## and B2 keep 20, a bare SELECT * is still refused, and only whoever typed it
## gets the secret.
func check_limit_lift() -> void:
	_game().new_run(5)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	var net: Node = t.root.get_node("/root/Net")
	var earned: Array = net.profile.earned.duplicate()
	net.profile.earned.erase(level.LIFT_SECRET)
	level.db.execute("CREATE TABLE big_log (n INTEGER)")
	for i in 70:
		level.db.execute("INSERT INTO big_log VALUES (%d)" % i)
	# A crewmate on another machine lifts the bay's: the secret's theirs, not ours.
	level.db.execute("UPDATE terminal_policy SET max_rows = 30 WHERE terminal = 'BAY 10 PANEL'")
	level.bay_terminal.last_peer = 99
	level._policy_changed(1, "bay")
	await t.physics_frame
	check(level.bay_terminal.policy_cap() == 30 and _said(level.bay_terminal, level.TEXT.tip_lifted) and not net.profile.earned.has(level.LIFT_SECRET),
		"limit lift: raised past 20 by a crewmate, the bay's panel shows 30 rows and SYSOP says so (U70), but the secret goes to them, not us")
	var ui: TerminalUI = level.terminal_ui
	ui.open(level.maint, level.player)
	ui.run("UPDATE terminal_policy SET max_rows = 500 WHERE terminal = 'PLANT MAINT'")
	await t.physics_frame
	check(net.profile.earned.has(level.LIFT_SECRET), "limit lift: typed with a WHERE on one listed terminal, the typer gets Security Through Obscurity")
	ui.run("SELECT n FROM big_log")
	check(level.maint.policy_cap() == TerminalPolicy.MOST and level.maint.query("SELECT n FROM big_log").rows.size() == TerminalPolicy.MOST and _said(level.maint, TerminalPolicy.capped_line(TerminalPolicy.MOST)),
		"limit lift: set past 60, the plant terminal shows 60 rows and its footer says 60")
	check(level.controller.query("SELECT n FROM big_log").rows.size() == TerminalPolicy.CAP and level.front_desk.policy_cap() == TerminalPolicy.CAP, "limit lift: the terminals it didn't name keep 20")
	ui.run("SELECT * FROM big_log")
	check(TerminalUI._plain(level.maint.transcript[-1]) == TerminalPolicy.REFUSAL, "limit lift: a bare SELECT * is still refused")
	ui.run("UPDATE terminal_policy SET max_rows = 0 WHERE terminal = 'FRONT DESK'")
	check(level.front_desk.policy_cap() == TerminalPolicy.CAP, "limit lift: a cap of 0 is refused by the table's CHECK")
	ui.run("UPDATE terminal_policy SET max_rows = 40")
	await t.physics_frame
	check(_said(level.maint, level.TEXT.tip_lifted_all % 4) and [level.maint, level.controller, level.bay_terminal, level.front_desk].all(func(term): return term.policy_cap() == 40),
		"limit lift: with no WHERE all four terminals lift, and SYSOP says what no WHERE did (U71)")
	check(level.g_spare.policy_cap() == TerminalPolicy.CAP and level.g_spare.query("SELECT n FROM big_log").rows.size() == TerminalPolicy.CAP,
		"limit lift: G's spare terminal has no row of its own to lift, so it keeps 20 and U71's four stays true")
	ui.close()
	level.queue_free()
	await t.process_frame
	for scene in ["level_5", "level_6", "level_7"]:
		_game().new_run(5)
		var floor_level = load("res://scenes/%s.tscn" % scene).instantiate()
		t.root.add_child(floor_level)
		for i in 10:
			await t.physics_frame
		var terms: Array = floor_level.find_children("*", "Terminal", true, false)
		if floor_level.db.table_names().has(TerminalPolicy.TABLE):
			floor_level.db.execute("UPDATE terminal_policy SET max_rows = 60")
		check(not terms.is_empty() and terms.all(func(term): return not term.reads_cap and term.policy_cap() == TerminalPolicy.CAP), "limit lift: no terminal on %s reads terminal_policy; each keeps 20" % scene)
		floor_level.queue_free()
		await t.process_frame
	net.profile.earned = earned


## Something can hunt the crew on floor 10: the Custodian, from the accident until
## its bay is sealed.
func _hunted(level: Node) -> bool:
	return level.accident and not level.sealed


## How far a player runs from the controller to the bay's panel: out of the control
## room, along the hall and into the bay (metres, on the floor plan).
func _bay_run(level: Node) -> float:
	var way: Array = [level.controller.global_position, level.to_global(level.CTRL_DOOR_AT), level.to_global(level.BAY_DOOR_AT), level.bay_terminal.global_position]
	var metres := 0.0
	for i in way.size() - 1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		metres += Vector2(a.x - b.x, a.z - b.z).length()
	return metres


# --- Level 5: the Personnel Wing, floor 9 ---------------------------------------

## Floor 9 through the building's services: requests with the HR key in a header and a
## JSON body, typed as the hints show them in white or copied off the papers. Sealed on
## 10 (`seal`), the crew logs the work order, so POST is practised before the passes,
## and its stretch is paced as a first-time player against the air's grace; nothing
## hunts the passes and the lockup then (a known gap). Loose, the crew props the stair
## door instead: POST is new at the passes (ladder A), and the Custodian is up the dock
## stairs before them. The voice on the radio comes as soon as the service answers, so
## the crew checks it at the desk.
func walk_level_5(seed_value: int, seal: bool) -> void:
	_game().new_run(seed_value)
	_game().custodian_sealed = seal
	var level = load("res://scenes/level_5.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	level.completed.disconnect(level._on_completed)  # the walk ends with the floor, not in the next scene
	var net: Node = t.root.get_node("/root/Net")
	var earned: Array = net.profile.earned.duplicate()
	_copied.clear()
	var where := "personnel wing (seed %d, %s)" % [seed_value, "sealed, work order" if seal else "loose, stair door propped"]
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false
	level.lure_delay = 0.3

	# The HR front desk: the desk sheet's request carries the HR key in a header.
	check(_game().case_info("frame").get("open", false), "%s: arriving, the frame case is open" % where)
	_doc(level, "Personnel request sheet").open_reader(p).close()
	ui.open(level.hr, p)
	var h := await solve(level, ui, level.key_puzzle, _hunted_9(level))
	check(h <= rescue_tier(level.key_puzzle) and level.key_puzzle.solved, "%s: the HR service answers to the manager's key, from the desk sheet or the ladder (hints %d)" % [where, h])
	check(_said(level.hr, level.TEXT.tip_header), "%s: the sheet's request, sent without a key, gets 401 and SYSOP's word on where a key goes" % where)
	# The frame, practised safely on our own badge: its log, then the lab swipe's time.
	h = await solve(level, ui, level.frame_puzzle, _hunted_9(level), 3, "", false, func(): return level.frame_listed)
	check(h <= rescue_tier(level.frame_puzzle) and level.frame_listed, "%s: our own badge's log is on the screen, from the pass list and the poster or the ladder (hints %d)" % [where, h])
	var lab: Array = level.swipes.filter(func(w): return w.badge == level._my_badge() and w.reader == "LAB-B")
	# The tempting wrong cells first, on our badge's log and on the whole log.
	ui.run("GET /swipes\nX-Api-Key: %s" % level.data.keys.hr)
	await t.physics_frame
	await t.physics_frame
	var crew: Array = level.issued
	var frame_want := func(col: String, _v: String, row: Dictionary) -> String:
		var swipe := row.has("reader") and row.has("time")
		var ours := swipe and crew.has(str(row.get("badge", "")).to_upper()) and str(row.reader) == "LAB-B"
		if ours and col == "time":
			return "answer"  # N11
		if ours:
			return "That's the lab swipe. The blank wants its time."  # N12
		if swipe and col == "time":
			return "That's a swipe at another reader. The blank wants the one at LAB-B, Vale's lab."  # N13
		return "Not that one: the blank wants when our badges were swiped into Vale's lab."  # N14
	tempt_cells(ui, "frame", "/swipes", frame_want, where)
	check(point_cell(ui, "time", lab[0].time) and await _until(func(): return level.frame_puzzle.solved and _game().case_info("frame").get("solved", false), 2.0), "%s: pointing at the lab swipe's time solves the frame" % where)
	check(_game().case_info("panel_power").get("open", false), "%s: and opens the power case" % where)
	ui.close()
	check_case_clues(level, where)
	check_jots(level, where)

	# Payroll's panel. The clipboard's crib is another panel's circuit and the carbon
	# copy another floor's order: copied, each gets SYSOP's why.
	_doc(level, "Facilities clipboard").open_reader(p).close()
	_doc(level, "Carbon copy").open_reader(p).close()
	ui.open(level.panel, p)
	h = await solve(level, ui, level.circuits_puzzle, _hunted_9(level))
	check(h <= rescue_tier(level.circuits_puzzle) and level.power_back, "%s: payroll's lights and the cage lock come back, the copiers off first, from the clipboard or the ladder (hints %d)" % [where, h])
	check(_said(level.panel, level.TEXT.tip_example), "%s: the clipboard's crib, copied, answers 404 and SYSOP says it's another panel's" % where)
	check(_game().case_info("air").get("open", false) and not _game().case_info("panel_power").get("solved", false), "%s: the power back opens the air case; the power's waits for its read-back" % where)
	_game().selected_case = "panel_power"  # the crew picks the power's page to finish it
	if seal:
		# From the power on, the air counts (once the crew asks anything): the
		# read-back and the work order, at a first-timer's pace, inside the grace.
		Engine.time_scale = 4.0
		paced = 0.0
		h = await solve(level, ui, level.check_circuits_puzzle, _hunted_9(level), 3, "", true)
		check(h <= rescue_tier(level.check_circuits_puzzle) and level.check_circuits_puzzle.solved and _game().case_info("panel_power").get("solved", false), "%s: the panel read back solves the power case (hints %d)" % [where, h])
		var read_back := paced
		h = await solve(level, ui, level.air_puzzle, _hunted_9(level), 3, "", true)
		Engine.time_scale = 1.0
		print("  INFO  work order (seed %d): logged %d s after the power came back (the panel's read-back %d s, then the order), of the air's %d s grace (%d hint%s)" % [seed_value, paced, read_back, level.air_grace, h, "" if h == 1 else "s"])
		check(h <= rescue_tier(level.air_puzzle) and level.air_on, "%s: the work order logged for this floor's unit, from the carbon copy's shape and the grille's tag, or the ladder (hints %d)" % [where, h])
		check(level._air_ticks == 0, "%s: a first-time player reads the panel back and logs the work order before the air hurts (%d s of %d: the grace starts at the first request after the air case opens)" % [where, paced, level.air_grace])
		check(_said(level.panel, level.TEXT.tip_unit), "%s: the carbon copy's order, copied, goes in for floor 14's unit and SYSOP says so" % where)
		_game().selected_case = "air"  # the radio may already be open: the crew stays on the air's page
		h = await solve(level, ui, level.check_air_puzzle, _hunted_9(level))
		check(h <= rescue_tier(level.check_air_puzzle) and level.check_air_puzzle.solved and _game().case_info("air").get("solved", false), "%s: the work order read back solves the air case (hints %d)" % [where, h])
	else:
		h = await solve(level, ui, level.check_circuits_puzzle, _hunted_9(level))
		check(h <= rescue_tier(level.check_circuits_puzzle) and level.check_circuits_puzzle.solved, "%s: the panel read back (hints %d)" % [where, h])
		level.prop_time = 0.3
		level.lure_delay_propped = 0.3
		level.prop.used.emit(p)  # the stair door propped: the floor clears without a work order
		check(await _until(func(): return level.air_cleared, 5.0), "%s: the stair door propped, the air clears" % where)

	# The radio lies once the air is back or clear: the voice's badge's log, pointed at.
	check(await _until(func(): return level.lures == 1, 5.0), "%s: then a voice on the radio wants the loading door" % where)
	check(_said(level.panel, level.TEXT.tip_lure), "%s: SYSOP's word on it is on the screen the crew last typed at" % where)
	h = await solve(level, ui, level.swipes_puzzle, _hunted_9(level), 3, "", false, func(): return level.radio_listed)
	check(h <= rescue_tier(level.swipes_puzzle) and level.radio_listed and not level.dock_opened, "%s: the voice's badge's log is on the screen, and the loading door stays shut (hints %d)" % [where, h])
	_game().selected_case = "radio"
	for q in ["GET /swipes/%s" % level._my_badge(), "GET /swipes"]:
		ui.run("%s\nX-Api-Key: %s" % [q, level.data.keys.hr])
		await t.physics_frame
		await t.physics_frame
	var mine: String = level._my_badge()
	var exposed := "No visitor badge %s was issued tonight." % level.lure_badge
	var radio_want := func(col: String, value: String, row: Dictionary) -> String:
		if col == "error" and value == exposed:
			return "answer"  # N27, solo
		if str(row.get("badge", "")).to_upper() == mine:
			return "That's your own badge. The voice said it had the next one in the book."  # N29
		return "Not that one: the blank wants what the log says about the voice's badge."  # N30
	tempt_cells(ui, "radio", "/swipes", radio_want, where)
	check(point_cell(ui, "error", level._no_badge(level.lure_badge)) and await _until(func(): return level.swipes_puzzle.solved and _game().case_info("radio").get("solved", false), 2.0),
		"%s: pointing at what the log says about it: it isn't who it sounds like" % where)
	check(_game().case_info("people").get("open", false), "%s: the radio done opens the people case" % where)
	if not seal:
		check(level.custodian_timed and not _hunted_9(level), "%s: with the people case open, the Custodian starts up the dock stairs" % where)
		level._custodian_arrives()  # its climb, cut short
		level.custodian.process_mode = Node.PROCESS_MODE_DISABLED  # keep the walk deterministic: it's loose, but stands still
		check(_hunted_9(level), "%s: the Custodian is loose on the floor" % where)
	ui.close()

	# The night-shifters, then the lockup, at the desk. The procedure's requests have
	# blanks (<their badge>, <door>): there's nothing on it to copy whole.
	_doc(level, "Escort procedure").open_reader(p).close()
	var ladder: String = "review" if seal else "a"
	check(level.passes_ladder == ladder, "%s: the passes take %s" % [where, "the review ladder: POST was practised at the work order" if seal else "ladder A: POST is new here"])
	level.passes_puzzle.set_meta("ladder", "review" if level.passes_ladder == "review" else "")
	var calm := "" if _hunted_9(level) else "sealed, nothing hunts the passes and the lockup: the architect put it to Augustine with plan/approvals/l5-text.md"
	ui.open(level.hr, p)
	h = await solve(level, ui, level.passes_puzzle, _hunted_9(level), 3, calm)
	check(h <= rescue_tier(level.passes_puzzle) and level.passes_puzzle.solved and level.out.size() == 2, "%s: both night-shifters passed and out, their doors opened through the service (hints %d)" % [where, h])
	h = await solve(level, ui, level.lockup_puzzle, _hunted_9(level), 3, calm)
	check(h <= rescue_tier(level.lockup_puzzle) and level.lockup_puzzle.solved, "%s: every door opened tonight locked again%s (hints %d)" % [where, "" if seal else ", the loading door too", h])
	h = await solve(level, ui, level.check_lockup_puzzle, _hunted_9(level), 3, calm)
	check(h <= rescue_tier(level.check_lockup_puzzle) and level.released, "%s: read back, STAIR 2 releases (hints %d)" % [where, h])
	if seal:
		# Optional, and safe here: Vale's own record (the review ladder, once the rest is
		# done), and who last edited it, pointed at.
		if not _game().case_info("vale").get("open", false):
			# The key was first answered by the desk sheet's own record: the staff
			# list is what has Vale's row in it.
			ui.run("GET /staff\nX-Api-Key: %s" % level.data.keys.hr)
			await t.physics_frame
			await t.physics_frame
		check(_game().case_info("vale").get("open", false), "%s: the staff list opens Vale's case" % where)
		_game().selected_case = "vale"
		var on_screen := func() -> bool:
			return ui.noteable_lines().any(func(l): return l.get("cells", []).any(func(c): return c.column == "edited_by"))
		h = await solve(level, ui, level.vale_puzzle, _hunted_9(level), 3, "", false, on_screen)
		check(h <= rescue_tier(level.vale_puzzle) and on_screen.call(), "%s: Vale's record, by her badge from the staff list (hints %d)" % [where, h])
		for q in ["GET /staff", "GET /staff/ST-0077"]:
			ui.run("%s\nX-Api-Key: %s" % [q, level.data.keys.hr])
			await t.physics_frame
			await t.physics_frame
		var vale_want := func(col: String, _v: String, row: Dictionary) -> String:
			var hers := str(row.get("id", "")).to_upper() == "ST-0077"
			if hers and col == "edited_by":
				return "answer"  # N40
			if hers and col == "last_edited":
				return "That's when it was edited. The blank wants who by."  # N41
			if hers:
				return "That's Vale's record. The blank wants who edited it last."  # N42
			return "Not that one: the blank wants who last edited Vale's record."  # N43
		tempt_cells(ui, "vale", "/staff", vale_want, where)
		check(point_cell(ui, "edited_by", Level5Data.VALE.edited_by) and await _until(func(): return _game().case_info("vale").get("solved", false), 2.0), "%s: pointing at who last edited it solves her case" % where)
	ui.close()

	var done := [false]
	level.completed.connect(func(): done[0] = true)
	p.global_transform = Transform3D(Basis(), level.to_global(level.STAIR_OUT_AT + Vector3(-2.4, 0.1, 0)))
	Engine.time_scale = 4.0
	check(await _until(func(): return done[0], 40.0), "%s: everyone on STAIR 2, the floor ends" % where)
	Engine.time_scale = 1.0
	net.profile.earned = earned
	board_verdict(where)
	level.queue_free()
	await t.process_frame


## Something can hurt the crew on floor 9 while they type: the Custodian loose on the
## floor, or the air past its grace. The Mimics never attack (Augustine's call).
func _hunted_9(level: Node) -> bool:
	var air: bool = level.air_armed and level.power_back and not (level.air_on or level.air_cleared or level.released) and level._air_time >= level.air_grace
	return (level.custodian_here and not level.released) or air


## A pressure puzzle is built, not copied: no full query written on a paper within
## reach of a terminal (or on its boot screen) may pass a `pressure: true` puzzle.
## Writes are tried on a copy of the building, so the floor stays as it is.
func check_no_copy_under_pressure(level: Node, where: String) -> void:
	var copied := []
	for term in level.find_children("*", "Terminal", true, false):
		var on: FacilityDB = term.db
		var text := world_text(level, term) + "\n" + "\n".join(term.boot_lines)
		for q in queries_in(text):
			for shown in fill_blanks(level, q, term):
				var into: FacilityDB = _scratch(on) if FacilityDB.is_write(shown) else on
				var result: Dictionary = into.execute(shown)
				for p in _puzzles(level):
					# A write passes a state puzzle only if the rows weren't right already.
					if Curriculum.PUZZLES.get(p.id, {}).get("pressure", false) and p.matches(into, result) and not (p is StatePuzzle and p.state_ok(on)):
						copied.append("%s solves %s" % [shown, p.id])
	check(copied.is_empty(), "%s: no query written on a paper or boot screen passes a pressure puzzle (%s)" % [where, "; ".join(copied) if copied else "built, not copied"])


## A copy of the building to try a write on: what the query would do, with the
## floor left as it is.
func _scratch(of: FacilityDB) -> FacilityDB:
	var copy := FacilityDB.new()
	copy.db.query(of.dump())
	return copy


func _said(term: Node, line: String) -> bool:
	return Array(term.transcript).any(func(l): return TerminalUI._plain(l).contains(line))


func _doc(level: Node, title: String) -> Node:
	for d in level.find_children("*", "Document", true, false):
		if d.title == title:
			return d
	return null


# --- B1: the first scripts (Journey through JavaScript) ----------------------

## How long a script may run before the lost player gives up on it, in game seconds.
const SCRIPT_WAIT := 90.0
## A paper's stand-in for a value ("<the IT key>"), which a beginner can't run as it is.
## A bare < is the less-than in a loop's test.
const PLACEHOLDER := "<[A-Za-z][^<>\\n]*>"


## The B1 walk: the open visits (SQL, the review), then the floor's scripts in order:
## the earpieces and the names in the warm IT cage, the watchdog practised at the
## anteroom, the deep freeze held from a deck in the cold, the release from inside
## Vault C (at a first-timer's pace), and leaving it tidy. `paced` walks the release
## at a first-timer's speed and prints how long the crew spends in Vault C.
func walk_level_6(seed_value: int, paced_release: bool) -> void:
	# Each seed is a new crew arriving on B1: what the last one read doesn't carry over.
	taught = ""
	_game().new_run(seed_value)
	_game().custodian_sealed = true
	var level = load("res://scenes/level_6.tscn").instantiate()
	t.root.add_child(level)
	skip_chapters(level)
	for i in 20:
		await t.physics_frame
	var net: Node = t.root.get_node("/root/Net")
	var earned: Array = net.profile.earned.duplicate()
	_copied.clear()
	var where := "cold store B1 (seed %d)" % seed_value
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	p.local_control = false

	# Who's been in there longest: IS NULL, reviewed at the time office, then the
	# name pointed at (click to solve).
	# The sign on the time clock is read first, as an arriving crew reads the desk's
	# papers: it opens the case, whose query on screen names the columns (V1).
	_b1_at(level, Vector3(-8.6, 0.1, 0.0))
	_doc(level, "Time clock sign").open_reader(p).close()
	check(_game().case_info("open").get("open", false), "%s: the time clock's sign opens the open case" % where)
	ui.open(level.office, p)
	var longest: String = str(level.data.echoes[0].name)
	var on_screen := func() -> bool:
		return level.open_puzzle.solved or ui.noteable_lines().any(func(l): return l.get("cells", []).any(func(c): return str(c.column) == "name" and str(c.value) == longest))
	var h := await solve(level, ui, level.open_puzzle, _cold_b1(level), 3, "", false, on_screen)
	# The tempting wrong cells first (V7-V11): on the open visits, on all of them, and
	# down the whole log in clock_in order (the allowed route, curriculum.gd).
	for q in ["SELECT * FROM freezer_log WHERE clock_out IS NULL;", "SELECT * FROM freezer_log ORDER BY clock_in;"]:
		ui.run(q)
		await t.physics_frame
		await t.physics_frame
	var first: Dictionary = level.db.run_silent("SELECT card, name FROM freezer_log WHERE clock_out IS NULL ORDER BY clock_in LIMIT 1")[0]
	var open_want := func(col: String, value: String, row: Dictionary) -> String:
		var shown := {}
		for k in row:
			shown[str(k).to_lower()] = str(row[k])
		var c := col.to_lower()
		shown[c] = value
		var by := ""
		if shown.has("card") and shown.card != "" and shown.card != "<null>":
			by = "card = '%s'" % shown.card
		elif shown.has("name") and shown.has("clock_in"):
			by = "name = '%s' AND clock_in = '%s'" % [shown.name.replace("'", "''"), shown.clock_in]
		elif shown.has("name"):
			by = "name = '%s'" % shown.name.replace("'", "''")
		var visits: Array = level.db.run_silent("SELECT card, name, clock_out FROM freezer_log WHERE " + by) if by != "" else []
		var theirs := visits.size() == 1 and str(visits[0].card) == str(first.card)
		if theirs and c == "name":
			return "answer"  # V5
		if theirs:
			return "That's the right visit. The blank wants the name on it."  # V10
		var who: String = shown.get("name", str(visits[0].name) if visits.size() == 1 else "")
		if who == "VISITOR":
			return "That's us. We punched in at the landing tonight."  # V8, on any line of our own visit
		if c == "name" and not visits.is_empty():
			if visits.all(func(v): return v.clock_out != null):
				return "That visit clocked out. The blank wants someone who never did."  # V7
			return "Still in there, but not the longest. Who went in first?"  # V9
		return "Not that one: the blank wants who's been in there the longest."  # V11
	tempt_cells(ui, "open", "freezer_log", open_want, where)
	check(point_cell(ui, "name", longest), "%s: the longest-inside name is on the screen to point at" % where)
	check(h <= rescue_tier(level.open_puzzle) and await _until(func(): return level.open_puzzle.solved, 2.0), "%s: who's been in there longest, found at the time office and pointed at (hints %d)" % [where, h])
	ui.close()

	# The IT cage, warm: the try with one set, the loop for everyone, then the names.
	_b1_at(level, Vector3(5.2, 0.1, -5.5))
	level.listing_after = 0.5
	ui.open(level.it_terminal, p)
	h = await solve_script(level, ui, level.try_puzzle, _cold_b1(level))
	check(h <= rescue_tier(level.try_puzzle) and level.try_puzzle.solved and not level.pair_puzzle.solved, "%s: the cradle tested with one set, from the label and the ladder (hints %d)" % [where, h])
	h = await solve_script(level, ui, level.pair_puzzle, _cold_b1(level))
	check(h <= rescue_tier(level.pair_puzzle) and level.pair_puzzle.solved and level.earpieces, "%s: an earpiece set each, and one each for Ines and Tomas, from the card's script and the ladder (hints %d)" % [where, h])
	check(await _until(func(): return _game().case_info("list").get("open", false), 10.0), "%s: after the voice in the ear, the listing opens" % where)
	var key_said := "%s: the card's script, copied, gets the dock cradle's 403 and SYSOP says whose key it is" % where
	var pair_spec: Dictionary = Curriculum.PUZZLES.get("pair", {})
	if pair_spec.has("silent_copy"):
		gap(_said(level.it_terminal, level.TEXT.tip_pair_key), "%s (%s)" % [key_said, pair_spec.silent_copy])
	else:
		check(_said(level.it_terminal, level.TEXT.tip_pair_key), key_said)
	h = await solve_script(level, ui, level.list_puzzle, _cold_b1(level))
	check(h <= rescue_tier(level.list_puzzle) and level.list_puzzle.solved, "%s: every open name logged, one a line (hints %d)" % [where, h])
	ui.close()

	# The anteroom, warm: the watchdog and its if, held through the sweeps.
	_b1_at(level, Vector3(-1.0, 0.1, -6.0))
	ui.open(level.ante_terminal, p)
	Engine.time_scale = 4.0
	h = await solve_script(level, ui, level.practice_puzzle, _cold_b1(level))
	Engine.time_scale = 1.0
	check(h <= rescue_tier(level.practice_puzzle) and level.practice_puzzle.solved and not level.guarded.has(level.data.doors.ante), "%s: the anteroom held through the sweeps, and the relay guard stays quiet (hints %d)" % [where, h])
	ui.close()

	# The deep freeze, from a deck fitted at the bench, in the cold corridor.
	level._bench_used(1)
	_b1_at(level, Vector3(10.0, 0.1, -14.0))
	for i in 5:
		await t.physics_frame
	var deck: Terminal = level.decks[0]
	check(level.deck_net.get(0, "") == "vault", "%s: a fitted deck in the corridor is on the vaults' network" % where)
	ui.open(deck, p)
	var c_door: String = level.data.doors.vault_c
	var across := func():
		if await _until(func(): return not level._door_locked(c_door), 15.0):
			_b1_at(level, Vector3(25.0, 0.1, -14.0))
			await _until(func(): return level.crossed, 15.0)
	Engine.time_scale = 4.0
	h = await solve_script(level, ui, level.hold_puzzle, _cold_b1(level), across)
	Engine.time_scale = 1.0
	check(h <= rescue_tier(level.hold_puzzle) and level.hold_puzzle.solved and level.crossed, "%s: the deep freeze held open from the deck, and the crew across into Vault C (hints %d)" % [where, h])

	# The release, from inside Vault C: every echo clocked out, the crew's own entry kept.
	Engine.time_scale = 4.0
	paced = 0.0
	var started := Time.get_ticks_msec()
	# Each slip waits out the clock: a whole release is several slips long.
	var release_wait: float = level.punch_interval * 10 + 60.0
	h = await solve_script(level, ui, level.release_puzzle, _cold_b1(level), Callable(), 3, paced_release, release_wait)
	var seconds := (Time.get_ticks_msec() - started) / 1000.0 * Engine.time_scale
	Engine.time_scale = 1.0
	if paced_release:
		print("  INFO  release (seed %d): about %d s in Vault C at a first-timer's pace (%d s reading and typing, %d hint%s; slips %d s each)" % [seed_value, seconds, paced, h, "" if h == 1 else "s", level.punch_interval])
	check(h <= rescue_tier(level.release_puzzle) and level.all_free and not level.unoccupied.has("C"), "%s: every echo clocked out, and the crew's own entry kept, so Vault C stays lit (hints %d)" % [where, h])
	ui.close()

	# Leave it tidy (optional): its to-do says stop every script first (^T in each
	# runner), then the doors, from the deck back in the warm, where it opens.
	for term in level._script_terminals():
		var rt = term.get_meta("script_runtime") if term.has_meta("script_runtime") else null
		if rt and rt.is_running():
			rt.stop()
	_b1_at(level, Vector3(5.2, 0.1, -5.5))
	check(await _until(func(): return _game().case_info("stop").get("open", false), 5.0), "%s: back in the warm, leaving it tidy opens" % where)
	ui.open(deck, p)
	h = await solve(level, ui, level.stop_puzzle, _cold_b1(level))
	check(h <= rescue_tier(level.stop_puzzle) and level.stop_puzzle.solved, "%s: every script stopped and both vault doors locked and read back (hints %d)" % [where, h])
	ui.close()

	var done := [false]
	for c in level.completed.get_connections():
		if c.callable.get_method() == "_on_completed":
			level.completed.disconnect(c.callable)
	level.completed.connect(func(): done[0] = true)
	var holder: Node3D = Stairwell.of(level.stair_in)
	Engine.time_scale = 4.0
	await _until(func(): return level.stair_gate.is_open, 20.0)
	p.global_position = holder.global_transform * (Stairwell.landing_box().get_center() - Vector3(0, Stairwell.STOREY - 0.2, 0))
	check(await _until(func(): return done[0], 60.0), "%s: everyone a storey down STAIR 2, the floor ends" % where)
	Engine.time_scale = 1.0
	net.profile.earned = earned
	board_verdict(where)
	level.queue_free()
	await t.process_frame


## Puts the walk's player at `at` (B1's level space), standing still.
func _b1_at(level: Node, at: Vector3) -> void:
	level.player.global_position = level.to_global(at)
	level.player.velocity = Vector3.ZERO


## The cold is B1's threat: it drains stamina, then health (never below a floor). The
## corridor and the vaults are cold; every other room is warm.
func _cold_b1(level: Node) -> bool:
	var at: Vector3 = level.to_local(level.player.global_position)
	return [level.CORRIDOR, level.VAULT_A, level.VAULT_B, level.VAULT_C].any(func(r): return r.has_point(at))


## Whole scripts written out on a paper or a screen, as a beginner copies them: from a
## line that starts one (let, const, for, while) through the lines of code after it,
## if its braces close. One line on its own ("let fee = 80;") isn't a script.
func scripts_in(text: String) -> Array[String]:
	var out: Array[String] = []
	var lines := text.split("\n")
	var opens := RegEx.create_from_string("^(let |const |for \\(|while \\()")
	var code := RegEx.create_from_string("^\\s*(let |const |for \\(|while \\(|if \\(|await |console\\.log|\\}|[a-z_]+ = )")
	var i := 0
	while i < lines.size():
		if not opens.search(lines[i].strip_edges()):
			i += 1
			continue
		var block := []
		var depth := 0
		var j := i
		while j < lines.size() and code.search(lines[j]):
			block.append(lines[j])
			depth += lines[j].count("{") - lines[j].count("}")
			j += 1
		if block.size() > 1 and depth == 0:
			out.append("\n".join(block).strip_edges())
		i = maxi(j, i + 1)
	return out


func _is_script(text: String) -> bool:
	return text.contains("\n") and RegEx.create_from_string("^(let |const |for \\(|while \\()").search(text.strip_edges()) != null


## The scripts the hints (and SYSOP's tips) have shown in white since line `from`.
func hint_scripts(term: Node, from: int) -> Array[String]:
	var out: Array[String] = []
	for i in range(from, term.transcript.size()):
		if i < term.transcript_kinds.size() and term.transcript_kinds[i] != "hint":
			continue
		for b in white_blocks(term.transcript[i]):
			if not has_blank(b) and _is_script(b) and not out.has(b):
				out.append(b)
	return out


## The whole script a station's last hint says to run.
func _exact_script(p: Puzzle) -> String:
	for b in white_blocks(p.hints[-1]):
		if not has_blank(b) and _is_script(b):
			return b
	return ""


## Runs `code` on `term`, as ^R does in its runner: a runner runs one script at a
## time, so whatever it was running stops first (^T). The level ticks it from there.
func run_script(term: Node, code: String) -> ScriptRuntime:
	var old = term.get_meta("script_runtime") if term.has_meta("script_runtime") else null
	if old and old.is_running():
		old.stop()
	var rt := ScriptRuntime.for_language("javascript")
	term.set_meta("script_runtime", rt)
	if rt.compile(code).ok:
		rt.start(BuildingLibrary.new(term.api, term.db), 1)
	return rt


## A script station's ladder (option A or the review), like a query's: hint 1 is the
## script's shape with each value a named blank and, under ladder A, a line for each
## script word in it; the middle hints say where the values are; the last is the
## whole script, and the walk runs it.
func check_script_ladder(p: Puzzle) -> void:
	var spec: Dictionary = Curriculum.PUZZLES.get(p.id, {})
	var mode: String = spec.get("ladder", "")
	var shape := ""
	for b in white_blocks(p.hints[0]):
		if has_blank(b) and _is_script(b):
			shape = b
	var exact := _exact_script(p)
	check(shape != "", "%s: hint 1 is the script's shape with each value as a named blank (%s)" % [p.id, "review" if mode == "review" else "ladder A"])
	check(exact != "", "%s: the last hint is a whole script to run as it is" % p.id)
	if mode == "review":
		check(p.hints.size() == 2, "%s: review: a reminder with the shape, then the whole script (two tiers)" % p.id)
	elif spec.has("tiers"):
		# A row may say its ladder is shorter, as approved ("tiers"): the try's shape
		# says where its one value is, and its first tier is a place (Puzzle.spots).
		check(p.hints.size() == int(spec.tiers), "%s: %d tiers, as approved: the shape (it says where the value is), then the whole script" % [p.id, int(spec.tiers)])
	else:
		check(p.hints.size() >= 3, "%s: three tiers: shape, where the values are, the whole script" % p.id)
	var m := _shape_match(shape, [exact])
	check(m != null, "%s: hint 1's shape is the last hint's script with the values blanked" % p.id)
	var first := _plain(p.hints[0])
	if m:
		for i in range(1, m.get_group_count() + 1):
			var v := m.get_string(i).strip_edges()
			if v.length() <= 1:
				continue  # a one-digit count can't be told from the hint's other numbers
			var given := RegEx.create_from_string("(?<![A-Za-z0-9_])" + _escape(v) + "(?![A-Za-z0-9_])").search(first) != null
			check(not given, "%s: hint 1 doesn't give the value away (%s)" % [p.id, v])
	if mode != "review" and shape != "":
		# The words this station teaches each get a line; words a station before it
		# taught were explained in that station's hint 1.
		var shown := Array(shape.split("\n")).map(func(l): return l.strip_edges())
		var lines := Array(first.split("\n")).map(func(l): return l.strip_edges()).filter(func(l): return not shown.has(l))
		var teaches: Array = spec.get("teaches", [])
		var missing := []
		for k in keywords_in(shape):
			if JS_KEYWORDS.has(k) and teaches.has(k) and not lines.any(func(l): return keywords_in(l).has(k)):
				missing.append(k)
		var said := "%s: hint 1 explains each new script word on a line of its own%s" % [p.id, "" if missing.is_empty() else " (missing %s)" % ", ".join(missing)]
		# A row may own up to a line that's drafted but waits on approval ("hint_gap": why).
		if spec.has("hint_gap"):
			gap(missing.is_empty(), "%s (%s)" % [said, spec.hint_gap])
		else:
			check(missing.is_empty(), said)
	for h in p.hints.slice(1, p.hints.size() - 1):
		check(exact == "" or not _plain(h).contains(exact), "%s: the middle hints say where the values are, not the whole script" % p.id)


## A script station as a lost player meets it. It runs a script written out in full on a
## paper in the room (a beginner copies it), else asks .hint until a hint shows the whole
## script in white, and runs that. `then` is what the player does while it runs (walk
## through the door it holds open). Returns how many hints it took, or -1 if stuck.
func solve_script(level: Node, ui: TerminalUI, p: Puzzle, threat: bool, then := Callable(), max_hints := 3, pace := false, wait := SCRIPT_WAIT) -> int:
	check_script_ladder(p)
	var spec: Dictionary = Curriculum.PUZZLES.get(p.id, {})
	check(not spec.is_empty(), "%s: tests/curriculum.gd says what it teaches and needs" % p.id)
	var needed: Array = spec.get("needs", [])
	var missing := []
	for k in keywords_in(_exact_script(p)):
		if not needed.has(k):
			missing.append(k)
	check(missing.is_empty(), "%s: its curriculum needs list covers every keyword in the answer%s" % [p.id, "" if missing.is_empty() else " (add %s)" % ", ".join(missing)])
	if spec.has("pressure"):
		check(threat == spec.pressure, "%s: %s while it's typed, as tests/curriculum.gd says" % [p.id, "something can hurt the player" if spec.pressure else "nothing can hurt the player"])
	var term: Terminal = ui.terminal
	var hints_from: int = term.transcript.size()
	var tried := {}
	var hints := 0
	var outside := []
	var silent := []
	var copies := 0
	while not p.solved:
		var read := remember(level, ui)
		if pace:
			await _spend(read / PACE_READ_CPS)
		var papers := scripts_in(world_text(level, term))
		var fresh: Array[String] = []
		for s in papers + hint_scripts(term, hints_from):
			if not tried.has(s) and not fresh.has(s) and RegEx.create_from_string(PLACEHOLDER).search(s) == null:
				fresh.append(s)
		if fresh.is_empty():
			if hints == 0:
				for k in needed:
					if not has_item(taught, k):
						outside.append(k)
			if await follow_spot(level, ui, p, pace):
				continue  # .hint sent them somewhere in the building first: no tier used
			if hints >= max_hints:
				check(false, "%s: a lost player gets stuck even after %d hints" % [p.id, hints])
				return -1
			hints += 1
			if pace:
				await _spend(PACE_THINK + ".hint".length() / PACE_TYPE_CPS)
			ui.run(".hint")
			continue
		for s in fresh:
			tried[s] = true
			if pace:
				# Typed into the runner a character at a time, then ^S and ^R.
				await _spend(PACE_THINK + s.length() / PACE_TYPE_CPS)
			var from: int = term.transcript.size()
			var rt := run_script(term, s)
			if then.is_valid():
				await then.call()
			await _until(func(): return p.solved or not rt.is_running(), wait)
			if papers.has(s) and not _copied.has(s):
				_copied[s] = true
				copies += 1
				# A copied script that isn't the answer says why: a SYSOP line, or the
				# runner's own error.
				if not p.solved and not Array(term.transcript).slice(from).any(func(l): return str(l).contains("SYSOP")) and rt.state != ScriptRuntime.State.FAILED:
					silent.append(s.get_slice("\n", 0) + " ...")
			if p.solved:
				break
			if rt.is_running():
				rt.stop()
	remember(level, ui)
	walked[p.id] = true
	for k in needed:
		if not KEYWORDS.has(k):
			continue
		if not first_use.has(k):
			first_use[k] = "threat" if threat else "safe"
			first_use_by[k] = p.id
		if threat:
			used_under_threat[k] = true
	var said_taught := "%s: everything it needs was taught before any hint%s" % [p.id, "" if outside.is_empty() else " (never shown: %s)" % ", ".join(outside)]
	if spec.has("known_gap"):
		gap(outside.is_empty(), "%s (%s)" % [said_taught, spec.known_gap])
	else:
		check(outside.is_empty(), said_taught)
	var unoffered := []
	for k in spec.get("teaches", []):
		if not has_item(taught, k):
			unoffered.append(k)
	check(unoffered.is_empty(), "%s: everything it teaches is on a terminal line or a paper, ready to write down%s" % [p.id, "" if unoffered.is_empty() else " (missing %s)" % ", ".join(unoffered)])
	if copies > 0:
		var said_why := "%s: a paper's script, copied when it isn't the answer, gets a reason%s" % [p.id, "" if silent.is_empty() else " (nothing said after %s)" % "; ".join(silent)]
		if spec.has("silent_copy"):
			gap(silent.is_empty(), "%s (%s)" % [said_why, spec.silent_copy])
		else:
			check(silent.is_empty(), said_why)
	return hints


# --- Found, practised safely, then used under pressure -----------------------

func check_teaching_order() -> void:
	var threat_first := []
	var owned_up := {}
	for k in first_use:
		if first_use[k] != "threat":
			continue
		# A puzzle row may own up to this ("threat_first": why); it prints as a gap.
		var spec: Dictionary = Curriculum.PUZZLES.get(first_use_by.get(k, ""), {})
		if spec.has("threat_first"):
			owned_up[first_use_by[k]] = true
			gap(false, "%s is first needed under threat, in %s (%s)" % [k, first_use_by[k], spec.threat_first])
		else:
			threat_first.append(k)
	check(threat_first.is_empty(), "every keyword is first needed somewhere safe, never first under threat%s" % ("" if threat_first.is_empty() else " (%s)" % ", ".join(threat_first)))
	# A row still owning up to a threat-first keyword that is now first used safely:
	# the marker is stale, so it prints FIXED until the row drops it.
	for id in Curriculum.PUZZLES:
		if Curriculum.PUZZLES[id].has("threat_first") and walked.has(id) and not owned_up.has(id):
			gap(true, "%s: its threat_first marker is stale (nothing it needs is first used under threat any more)" % id)
	var never := []
	for k in first_use:
		if not used_under_threat.has(k):
			never.append(k)
	# Not a failure in Levels 0-2: later levels must bring these back under pressure.
	print("  INFO  taught but not yet used under pressure: %s" % (", ".join(never) if not never.is_empty() else "none"))
