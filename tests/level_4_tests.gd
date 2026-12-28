extends RefCounted
## Floor 10, the Power Plant (Level 4): its data across seeds, the breaker panel's
## UPDATE ... WHERE (and what forgetting the WHERE does), the read-back, the
## contractor log's INSERT, the main_doors accident, the Custodian, its bay's
## lockout, and the way down. Run in the floor_10 group.

var t: SceneTree
var _check: Callable
## On the stairwell landing by 10's west-wall door (Level 4 local).
const LANDING_BOX := AABB(Vector3(-11.0, -0.5, 11.0), Vector3(3.2, 2.5, 4.0))


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 10: the Power Plant")
	test_data_every_seed()
	test_doors_past_the_cap()
	await test_scene()
	await test_right_first_time()
	await test_reset_capitals_elsewhere()
	await test_deck_cart()
	await test_accident()
	await test_gantry()
	await test_custodian_follows()
	await test_same_ground_floor()
	await test_world()
	await test_book_huddles()
	await test_coop()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("/root/Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Click every line of `doc` with a piece on it, as a reader does (Document.take_line).
func _take(doc: Node, p: Node) -> void:
	for at in doc.piece_lines():
		if at.line >= 0:
			doc.take_line(p, at.line)


func _doc(level: Node, title_part: String) -> Node:
	for d in level.find_children("*", "Document", true, false):
		if d.title.contains(title_part):
			return d
	return null


## The query the last hint says to type: the white line in it.
func _last_hint_query(p: Puzzle) -> String:
	var h: String = p.hints[-1]
	var from := h.find("[color=#ffffff]") + "[color=#ffffff]".length()
	return h.substr(from, h.find("[/color]") - from).strip_edges()


## Every query a hint says to type (its white lines).
func _hint_queries(h: String) -> Array:
	var out := []
	var at := h.find("[color=#ffffff]")
	while at >= 0:
		var from := at + "[color=#ffffff]".length()
		out.append(h.substr(from, h.find("[/color]", from) - from).strip_edges())
		at = h.find("[color=#ffffff]", from)
	return out


## A level script with its puzzles built for `run_seed`, outside the tree.
func _stations(run_seed: int) -> Node:
	var lvl = load("res://scripts/levels/level_4.gd").new()
	lvl.data = Level4Data.build(run_seed, "WO-%05d" % (run_seed % 100000))
	lvl._make_puzzles()
	return lvl


func _fresh_db(data: Dictionary) -> FacilityDB:
	var db := FacilityDB.new()
	db.load_seed(data.sql)
	return db


func test_data_every_seed() -> void:
	print("Floor 10: data and stations across seeds")
	var ok_shape := true
	var ok_reasons := true
	var ok_reset := true
	var ok_no_where := true
	var ok_wrong_row := true
	var ok_login := true
	var ok_short_names := true
	var ok_wrong_insert := true
	var ok_hints := true
	var ok_doors := true
	var ok_lockout := true
	var ok_gantry := true
	var hatch_bays := {}
	var targets := {}
	for s in range(1, 61):
		var lvl = _stations(s)
		var data: Dictionary = lvl.data
		var db := _fresh_db(data)
		targets[data.target] = true
		var rows := db.run_silent("SELECT * FROM breakers")
		var ids := {}
		for r in rows:
			ids[r["id"]] = true
		var tripped := db.run_silent("SELECT id FROM breakers WHERE circuit = 'PLANT CONTROL' AND state = 'tripped'")
		ok_shape = ok_shape and rows.size() == 12 and ids.size() == 12 and tripped.size() == 1 and tripped[0]["id"] == data.target \
			and db.run_silent("SELECT state FROM breakers WHERE id = 'CB-03' AND circuit = 'RISER FANS'")[0]["state"] == "on"
		# Every other breaker that isn't on says why, so SELECT * rules it out.
		ok_reasons = ok_reasons and db.run_silent("SELECT id FROM breakers WHERE state != 'on' AND id != '%s' AND (note IS NULL OR note = '')" % data.target).is_empty() \
			and db.run_silent("SELECT id FROM breakers WHERE state != 'on'").size() == 4
		# The right UPDATE passes, and so does its last hint.
		var r := db.execute(lvl.reset_puzzle.solution_sql)
		ok_reset = ok_reset and lvl.reset_puzzle.matches(db, r)
		var db2 := _fresh_db(data)
		ok_hints = ok_hints and lvl.reset_puzzle.matches(db2, db2.execute(_last_hint_query(lvl.reset_puzzle)))
		ok_hints = ok_hints and lvl.check_puzzle.matches(db2, db2.execute(_last_hint_query(lvl.check_puzzle)))
		# No WHERE: every breaker goes on. Not the answer, until the others go back.
		var db3 := _fresh_db(data)
		r = db3.execute("UPDATE breakers SET state = 'on'")
		ok_no_where = ok_no_where and r.changes == 12 and not lvl.reset_puzzle.matches(db3, r)
		for row in data.breakers:
			if row[0] != data.target and row[3] != "on":
				r = db3.execute("UPDATE breakers SET state = '%s' WHERE id = '%s'" % [row[3], row[0]])
		ok_no_where = ok_no_where and lvl.reset_puzzle.matches(db3, r)
		# Put back to 'off' rather than the word each had ('tripped'): as back, by the lamps.
		var db3b := _fresh_db(data)
		db3b.execute("UPDATE breakers SET state = 'on'")
		for id in data.decoys:
			r = db3b.execute("UPDATE breakers SET state = 'off' WHERE id = '%s'" % id)
		ok_no_where = ok_no_where and lvl.reset_puzzle.matches(db3b, r)
		# The tempting wrong rows: the bay's tripped breaker, the circuit name in the
		# id's place (matches nothing), and the work order's own example.
		var db4 := _fresh_db(data)
		ok_wrong_row = ok_wrong_row and not lvl.reset_puzzle.matches(db4, db4.execute("UPDATE breakers SET state = 'on' WHERE id = '%s'" % data.bay_breaker))
		ok_wrong_row = ok_wrong_row and db4.execute("UPDATE breakers SET state = 'on' WHERE id = 'PLANT CONTROL'").changes == 0
		ok_wrong_row = ok_wrong_row and not lvl.reset_puzzle.matches(db4, db4.execute("UPDATE breakers SET state = 'on' WHERE id = 'CB-03'"))
		# The contractor log: the right row passes, and so does its last hint.
		var db5 := _fresh_db(data)
		r = db5.execute(lvl.login_puzzle.solution_sql)
		ok_login = ok_login and lvl.login_puzzle.matches(db5, r)
		var db6 := _fresh_db(data)
		ok_login = ok_login and lvl.login_puzzle.matches(db6, db6.execute(_last_hint_query(lvl.login_puzzle)))
		# The name as floor 22's report spells it, or shorter, and the clock's time without its zero.
		for name in ["Byte-Right", "Byte-Right IT", "BYTE-RIGHT IT SERVICES", "Byte-Right Computer Services"]:
			for time in [data.time_in, data.time_in.trim_prefix("0")]:
				var dbn := _fresh_db(data)
				r = dbn.execute("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s')" % [name, data.ticket, time])
				ok_short_names = ok_short_names and r.ok and lvl.login_puzzle.matches(dbn, r) and lvl._reads_login(dbn.execute("SELECT * FROM contractor_log"))
		var dbx := _fresh_db(data)
		r = dbx.execute("INSERT INTO contractor_log (company, job, time_in) VALUES ('Byte', '%s', '%s')" % [data.ticket, data.time_in])
		ok_short_names = ok_short_names and r.ok and not lvl.login_puzzle.matches(dbx, r)
		r = dbx.execute("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '0:%s')" % [data.company, data.ticket, data.time_in])
		ok_short_names = ok_short_names and r.ok and not lvl.login_puzzle.matches(dbx, r)
		# Wrong order, no quotes, the wrong table, the clipboard's example copied, no column list.
		var db7 := _fresh_db(data)
		r = db7.execute("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s')" % [data.ticket, data.company, data.time_in])
		ok_wrong_insert = ok_wrong_insert and r.ok and not lvl.login_puzzle.matches(db7, r)
		r = db7.execute("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', %s, '%s')" % [data.company, data.ticket.replace("-", ""), data.time_in])
		ok_wrong_insert = ok_wrong_insert and not r.ok
		r = db7.execute("INSERT INTO contractors VALUES ('%s', '%s', '%s')" % [data.company, data.ticket, data.time_in])
		ok_wrong_insert = ok_wrong_insert and not r.ok
		r = db7.execute("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s')" % data.example_log)
		ok_wrong_insert = ok_wrong_insert and r.ok and not lvl.login_puzzle.matches(db7, r)
		# The plain VALUES form is a value short: log_no is the fourth column.
		r = db7.execute("INSERT INTO contractor_log VALUES ('%s', '%s', '%s')" % [data.company, data.ticket, data.time_in])
		ok_wrong_insert = ok_wrong_insert and not r.ok
		r = db7.execute("SELECT * FROM contractor_log")
		ok_wrong_insert = ok_wrong_insert and not lvl.login_puzzle.matches(db7, r)
		# main_doors: the night card's door, and its row says what it really is.
		var db8 := _fresh_db(data)
		ok_doors = ok_doors and db8.run_silent("SELECT zone, locked FROM doors WHERE id = 'main_doors'") == [{"zone": "CONTAINMENT", "locked": 1}]
		ok_doors = ok_doors and not lvl.main_doors_puzzle.matches(db8, db8.execute("UPDATE doors SET locked = 0 WHERE id = 'PLANT-CTRL'"))
		ok_doors = ok_doors and not lvl.main_doors_puzzle.matches(db8, db8.execute("SELECT * FROM doors"))
		ok_doors = ok_doors and lvl.main_doors_puzzle.matches(db8, db8.execute(_last_hint_query(lvl.main_doors_puzzle)))
		# The bay's lockout: the right row and the last hint pass; the wrong breaker,
		# the columns swapped and the lift contractor's own row don't.
		var db9 := _fresh_db(data)
		ok_lockout = ok_lockout and not lvl.lockout_puzzle.state_ok(db9) and db9.run_silent("SELECT COUNT(*) AS n FROM lockouts")[0]["n"] == 1
		ok_lockout = ok_lockout and not lvl.lockout_puzzle.matches(db9, db9.execute("INSERT INTO lockouts (breaker, company, job) VALUES ('%s', '%s', '%s')" % [data.target, data.company, data.ticket]))
		ok_lockout = ok_lockout and not lvl.lockout_puzzle.matches(db9, db9.execute("INSERT INTO lockouts (breaker, company, job) VALUES ('%s', '%s', '%s')" % [data.company, data.bay_breaker, data.ticket]))
		ok_lockout = ok_lockout and not lvl.lockout_puzzle.matches(db9, db9.execute("SELECT * FROM lockouts"))
		r = db9.execute(_last_hint_query(lvl.lockout_puzzle))
		ok_lockout = ok_lockout and lvl.lockout_puzzle.matches(db9, r)
		ok_lockout = ok_lockout and lvl.readback_puzzle.matches(db9, db9.execute(_last_hint_query(lvl.readback_puzzle))) \
			and lvl.readback_puzzle.matches(db9, db9.execute("SELECT * FROM lockouts WHERE breaker = '%s'" % data.bay_breaker)) \
			and not lvl.readback_puzzle.matches(db9, db9.execute("SELECT * FROM breakers WHERE id = '%s'" % data.bay_breaker))
		# The gantry: parked at one end, the panel's bay at the other. The parking bay,
		# the card's example bay, a quoted number and a read don't pass; the last hint does.
		hatch_bays[data.hatch_bay] = true
		var db10 := _fresh_db(data)
		ok_gantry = ok_gantry and data.hatch_bay + data.park_bay == 5 and db10.run_silent("SELECT bay, raised FROM gantry WHERE id = 'GA-1'") == [{"bay": data.park_bay, "raised": 0}]
		ok_gantry = ok_gantry and not lvl.gantry_puzzle.matches(db10, db10.execute("UPDATE gantry SET bay = 3 WHERE id = 'GA-1'"))
		ok_gantry = ok_gantry and not lvl.gantry_puzzle.matches(db10, db10.execute("UPDATE gantry SET bay = %d WHERE id = 'GA-1'" % data.park_bay))
		ok_gantry = ok_gantry and not lvl.gantry_puzzle.matches(db10, db10.execute("SELECT * FROM gantry"))
		ok_gantry = ok_gantry and db10.execute("UPDATE gantry SET bay = %d WHERE id = 'GA1'" % data.hatch_bay).changes == 0
		ok_gantry = ok_gantry and lvl.gantry_puzzle.matches(db10, db10.execute(_last_hint_query(lvl.gantry_puzzle)))
		lvl.free()
	check(ok_shape, "twelve breakers every run, one PLANT CONTROL tripped, the work order's example CB-03 always the riser fans")
	check(ok_reasons, "every breaker left off or tripped has a tag saying why (the bay, the lift contractor, floor 11)")
	check(targets.size() >= 6, "tonight's breaker id changes with the seed (%d ids over 60 runs)" % targets.size())
	check(ok_reset and ok_hints, "the right UPDATE and every last hint pass, across 60 seeds")
	check(ok_no_where, "no WHERE flips all twelve and doesn't pass; putting the others back does")
	check(ok_wrong_row, "the bay's breaker, the circuit name as the id, and the example's CB-03 don't pass")
	check(ok_login, "the crew's own log row passes, and so does the last hint, across 60 seeds")
	check(ok_short_names, "the log takes any name starting Byte-Right (floor 22's report's, Maddison's card's, the full one), and the time with or without its leading zero; 'Byte' or a garbled time doesn't")
	check(ok_wrong_insert, "wrong column order, an unquoted value, the wrong table, the clipboard's example, no column list and a plain read don't pass")
	check(ok_doors, "main_doors's row says CONTAINMENT; another door or a read doesn't open it, the last hint does")
	check(ok_gantry and hatch_bays.size() == 2, "the gantry parks at one end and the panel's bay is the other (both ways round over 60 runs); only moving it there passes")
	check(ok_lockout, "the bay's lockout row and its last hint pass, and the read-back reads it; the wrong breaker, swapped columns and a read don't")


## The building's doors and lights by floor 10, every wing in (G, 14, 22, 18, 10):
## main_doors is stored past the policy's 20 rows (why U35 reads it with a WHERE),
## and the lights run past it too (R.O.'s sticky). Floor 10's own tables all fit.
func test_doors_past_the_cap() -> void:
	print("Floor 10: the building's doors and lights past the cap, 200 seeds")
	var ok_doors := true
	var ok_lights := true
	var ok_small := true
	var ok_policy := true
	var at := {}
	for s in range(1, 201):
		var db := FacilityDB.new()
		db.load_seed("")
		for sql in [Level0Data.build(s).sql, Level1Data.build(s).sql, Level2Data.build(s).sql, Level3Data.build(s).sql]:
			db.add_wing("w", sql)
		var data := Level4Data.build(s, "WO-%05d" % (s % 100000))
		db.add_wing("level_4", data.sql)
		var ids := db.run_silent("SELECT id FROM doors").map(func(r): return r["id"])
		var k := ids.find("main_doors")
		at[k] = true
		ok_doors = ok_doors and k >= TerminalPolicy.CAP
		ok_lights = ok_lights and db.run_silent("SELECT id FROM lights").size() > TerminalPolicy.CAP
		for table in ["breakers", "contractor_log", "lockouts", "gantry"]:
			ok_small = ok_small and db.run_silent("SELECT COUNT(*) AS n FROM %s" % table)[0]["n"] < TerminalPolicy.CAP
		ok_policy = ok_policy and db.run_silent("SELECT terminal, max_rows FROM terminal_policy ORDER BY terminal") == [
			{"terminal": "BAY 10 PANEL", "max_rows": 20}, {"terminal": "DOOR & LIFT CONTROL", "max_rows": 20}, {"terminal": "FRONT DESK", "max_rows": 20}, {"terminal": "PLANT MAINT", "max_rows": 20}]
	check(ok_doors, "main_doors is stored past row 20 of the building's doors on every seed (rows %s)" % [at.keys().map(func(k): return k + 1)])
	check(ok_lights and ok_small, "the building's lights run past 20 rows; floor 10's own tables all fit under the cap")
	check(ok_policy, "terminal_policy has a row for each of floor 10's four terminals, each at 20")


func test_scene() -> void:
	print("Floor 10: the switchgear hall and the control room")
	_game().new_run(31)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	_chapters_read([level])
	_plant_floor_places(level)
	var p: Player = level.player
	var data: Dictionary = level.data
	check(LANDING_BOX.has_point(level.to_local(p.global_position)) and p.is_on_floor(), "players start on 10's stair landing (%s)" % level.to_local(p.global_position))
	check(not level.stair_in.is_open and level.stair_in.locked and level.stair_out.locked and not level.stair_out.is_open, "the door in from the stairs is locked from the stairs (the crew come in by the way in); the stairs down are held shut")
	check(_doc(level, "Stair notice") != null and _doc(level, "Stair notice").plain_text().contains("CLOSED BELOW 10"), "a notice by the stairs down says why they're shut")
	check(not level.ctrl_door.is_open and level.lights["L10-CTRL"].all(func(l): return not l.visible), "the control room is dark and its door shut")
	check(level.db.run_silent("SELECT locked, actuator_fault FROM doors WHERE id = 'PLANT-CTRL'")[0] == {"locked": 0, "actuator_fault": 1},
		"the doors table says the control room is unlocked, with its actuator faulted: no power")
	check(level.lamps.size() == 12 and level.find_children("*", "Document", true, false).filter(func(d): return d.title == "Breaker tag").size() == 5,
		"a box with a lamp for every breaker, and a tag on each one with a note")
	check(level.maint.puzzles.all(func(pz): return pz.hints.size() == 3) and level.controller.puzzles.all(func(pz): return pz.hints.size() == (2 if pz.id == "login_read" else 3)) \
		and level.bay_terminal.puzzles.all(func(pz): return pz.hints.size() == 2), "every new write has a three-step hint ladder; the log's and the bay's read-backs, two-step reviews")
	var ui: TerminalUI = level.terminal_ui
	check([level.maint, level.controller, level.bay_terminal, level.front_desk].all(func(term): return term.policy and term.reads_cap and term.boot_text()[1] == TerminalPolicy.BOOT_LINE),
		"all four terminals are under the policy, its line second on each boot screen (P1)")
	check(level.controller.boot_text()[2] == "Contractors log in first: contractor_log. Doors: doors.", "the controller's boot screen reads as the American English sheet has it")
	ui.open(level.maint, p)
	check(level.maint.next_hint() == level.SPOT_WORK_ORDER, "before the work order's read, .hint says it's on this desk (U7)")
	var wo: Node = _doc(level, "Facilities work order")
	check(wo != null and wo.plain_text().contains("UPDATE breakers SET state = 'on' WHERE id = 'CB-03';") and not wo.plain_text().contains(data.target), "the work order shows last month's UPDATE, not tonight's breaker")
	wo.open_reader(p).close()
	_take(wo, p)
	await _frames(3)
	check(_game().case_info("power").get("open", false) and _game().current_todo() == level.TEXT.todo_power, "reading the work order opens the power case and sets the to-do")
	check(level.maint.next_hint().contains("UPDATE breakers SET state = 'on' WHERE id = 'enter_breaker_id'"), "then the first tier is the UPDATE's shape with the breaker left blank")
	check(_game().case_query("power") == "UPDATE breakers SET state = 'on' WHERE id = 'enter_breaker_id';" and _game().has_piece("power", "state"), "the case's query has the work order's table and state in, and the breaker still to find (U3-U5): %s %s" % [_game().case_query("power"), _game().case_info("power").get("pieces", [])])
	var tag: Node = level.find_children("*", "Document", true, false).filter(func(d): return d.title == "Breaker tag" and d.plain_text().contains("power event"))[0]
	tag.report_open(p)
	_take(tag, p)
	await _frames(3)
	check(_game().has_piece("power", "breaker") and _game().case_query("power") == "UPDATE breakers SET state = 'on' WHERE id = '%s';" % data.target, "PLANT CONTROL's tag gives tonight's breaker, and the query's whole (U6)")
	ui.run("UPDATE breakers SET state = 'on' WHERE id = 'CB-03'")
	await _frames(2)
	check(not level.alarm and _said(level.maint, level.TEXT.tip_example), "copying the work order's CB-03 changes a row that was already on, and SYSOP says so")
	ui.run("UPDATE breakers SET state = 'on' WHERE id = 'PLANT CONTROL'")
	await _frames(2)
	check(not level.power_back and Array(level.maint.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_zero)), "the circuit's name in the id's place changes nothing, and SYSOP says to look at the row first")
	check(_said(level.maint, "0 rows changed.") and not _said(level.maint, "(0 rows)"), "a write that matches nothing says 0 rows changed, not an empty read's (0 rows)")
	# One decoy reset on its own (the bay, the likeliest wrong pick): the alarm, said as one.
	ui.run("UPDATE breakers SET state = 'on' WHERE id = '%s'" % data.bay_breaker)
	await _frames(2)
	check(level.alarm and level.alarm_line == level.TEXT.alarm_one and _game().current_todo() == level.TEXT.todo_put_back, "one decoy reset: the alarm says a breaker clunked over, not the whole panel")
	ui.run("UPDATE breakers SET state = 'off' WHERE id = '%s'" % data.bay_breaker)
	await _frames(2)
	check(not level.alarm and _game().current_todo() == level.TEXT.todo_power, "put back, the alarm stops and the to-do is the reset again")
	# No WHERE: loud and costly, never dangerous.
	ui.run("UPDATE breakers SET state = 'on'")
	await _frames(5)
	check(level.alarm and level.bay_powered and not level.reset_puzzle.solved and level.alarm_line == level.TEXT.alarm and _game().current_todo() == level.TEXT.todo_put_back,
		"no WHERE: every breaker flips, the alarm goes, the bay stirs, and the to-do says to put them back")
	check(level.lights["L10-BAY"].all(func(l): return l.visible) and not level.bay_door.is_open and level.db.run_silent("SELECT locked FROM doors WHERE id = 'PLANT-BAY'")[0]["locked"] == 1, "the bay lights up behind its door, which stays shut")
	check(level.power_back and Array(level.maint.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_no_where)), "the control room gets its power anyway, and SYSOP explains what no WHERE did")
	# While the alarm sounds, .hint is the put-back ladder; its last tier stops it.
	var h1: String = level.maint.next_hint()
	level.maint.next_hint()
	var fixes := _hint_queries(level.maint.next_hint())
	check(h1.contains("SET state = 'off' WHERE id = 'enter_breaker_id'") and fixes.size() == data.decoys.size(), "during the alarm the hints are for putting the others back, ending on one UPDATE per breaker (%d)" % fixes.size())
	ui.run(fixes[0])
	await _frames(2)
	check(level.alarm and _hint_queries(level.maint.next_hint()).size() == data.decoys.size() - 1, "one back isn't all: the alarm goes on, and the last hint lists only the rest")
	# The rest back to 'off', not the words they had: the lamps can't tell, nor can the panel.
	for id in data.decoys:
		ui.run("UPDATE breakers SET state = 'off' WHERE id = '%s'" % id)
	await _frames(5)
	check(not level.alarm and not level.bay_powered and level.reset_puzzle.solved and level.put_back_puzzle.solved, "with the others put back one WHERE at a time (to 'off'), the alarm stops and the reset passes")
	check(_game().current_todo() == level.TEXT.todo_check, "the to-do asks for the read-back")
	await _frames(90)
	check(level.ctrl_door.is_open and level.lights["L10-CTRL"].all(func(l): return l.visible), "the control room's lights are on and its door has opened")
	# Read back: the sign-off, pointed at (U10-U15).
	check(_game().case_query("power") == "SELECT state FROM breakers WHERE id = '%s';" % data.target and _game().case_info("power").blank.prompt == level.CHECK_SLOT, "the case moves on to the read-back: its query and its slot (%s)" % _game().case_query("power"))
	ui.run("SELECT * FROM breakers")
	check(_said(level.maint, TerminalPolicy.REFUSAL), "the whole panel on its own is refused (P2)")
	ui.run("SELECT state FROM breakers")
	await _frames(2)
	check(not t._point_at(ui, "state", "on") and not level.check_puzzle.solved and _game().case_info("power").blank.get("miss", "") == level.CHECK_WHOSE, "an 'on' in a list of states with no breaker beside it isn't the sign-off, and the pencil asks whose (U14)")
	ui.run("SELECT id, state FROM breakers")
	await _frames(2)
	check(not t._point_at(ui, "state", "on", "CB-03") and _game().case_info("power").blank.get("miss", "") == level.CHECK_OTHER, "another breaker's state: that's another breaker (U12)")
	check(not t._point_at(ui, "id", data.target) and _game().case_info("power").blank.get("miss", "") == level.CHECK_ROW, "tonight's id: the right row, the sign-off wants its state (U13)")
	check(level.check_listed and t._point_at(ui, "state", "on", data.target), "pointing at tonight's breaker's state writes it in")
	await _frames(2)
	check(level.check_puzzle.solved and _game().case_info("power").get("solved", false) and _game().case_info("power").how.contains(data.target), "tonight's breaker read back as on signs off the work order, and the power case names it")
	ui.close()
	# The control room: the contractor log.
	ui.open(level.controller, p)
	var board: Node = _doc(level, "Contractor log")
	check(board != null and board.plain_text().contains("INSERT INTO contractor_log (company, job, time_in) VALUES") and not board.plain_text().contains(data.ticket), "the clipboard shows another contractor's INSERT, not the crew's")
	check(level.CTRL_ROOM.has_point(level.to_local(board.global_position)) and level.find_children("Clock", "Label3D", true, false).size() == 1, "the clipboard and the clock are in the control room")
	# The clock over the door reads from the controller: it faces the room, in front
	# of the wall, nothing in the way, and its digits big enough to make out.
	var clock: Label3D = level.find_children("Clock", "Label3D", true, false)[0]
	var eye: Vector3 = level.to_global(PlantFloor.BOOTH_SHIFT + Vector3(5.4, 1.6, -15.9))  # standing at the controller
	var to_eye: Vector3 = eye - clock.global_position
	check(clock.global_basis.z.dot(to_eye.normalized()) > 0.5, "the clock over the control room door faces into the room, toward the controller")
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	# The clock's own face (read up close with E) isn't in the way of itself.
	var ray := PhysicsRayQueryParameters3D.create(eye, clock.global_position)
	ray.exclude = [level.find_child("ClockFace", true, false).get_rid()]
	var seen := space.intersect_ray(ray)
	check(seen.is_empty(), "nothing hides it from the controller%s" % ("" if seen.is_empty() else " (%s is in the way)" % seen.collider.name))
	check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(clock.global_position, clock.global_position - clock.global_basis.z * 0.06)).is_empty(), "and it's on the wall over the door, just in front of it")
	check(clock.font_size * clock.pixel_size / to_eye.length() > 0.025, "its digits are big enough to read from there (%.2f m tall at %.1f m)" % [clock.font_size * clock.pixel_size, to_eye.length()])
	board.open_reader(p).close()
	_take(board, p)
	await _frames(3)
	check(_game().current_todo() == level.TEXT.todo_login, "reading the clipboard sets the log-in to-do")
	check(_game().has_piece("login", "company") and _game().has_piece("login", "job") and _game().has_piece("login", "table") and not _game().has_piece("login", "time"), "our company and job number are found from our own work order, the table from the clipboard; the time isn't yet (U21-U23): %s" % [_game().case_info("login").get("pieces", [])])
	var face: Node = level.find_child("ClockFace", true, false)
	face.report_open(p)
	_take(face, p)
	await _frames(3)
	check(_game().has_piece("login", "time") and _game().case_query("login") == "INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s');" % [data.company, data.ticket, data.time_in], "the clock read up close gives the time, and the log-in's query is whole (U20, U24)")
	ui.run("INSERT INTO contractor_log VALUES ('%s', '%s', '%s')" % [data.company, data.ticket, data.time_in])
	check(not level.login_puzzle.solved and Array(level.controller.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_count)), "without the column list it's a value short, and SYSOP says to name the columns")
	ui.run("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s')" % [data.ticket, data.company, data.time_in])
	await _frames(2)
	check(not level.login_puzzle.solved and Array(level.controller.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_order)), "values in the wrong columns go in, don't count, and SYSOP says the column order")
	ui.run("INSERT INTO contractor_log (company, job, time_in) VALUES ('Byte-Right IT Services', %s, '%s')" % [data.ticket.replace("-", ""), data.time_in])
	await _frames(2)
	check(not level.login_puzzle.solved and Array(level.controller.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_quotes)), "an unquoted value is an error, and SYSOP says to quote it")
	ui.run("INSERT INTO contractor_log (company, job, time_in) VALUES ('%s', '%s', '%s')" % data.example_log)
	await _frames(2)
	check(not level.login_puzzle.solved and Array(level.controller.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_example_log)),
		"the clipboard's example copied as it reads goes in twice, doesn't count, and SYSOP says whose row it is and what goes in the crew's")
	ui.run("INSERT INTO visitors VALUES ('%s', '%s', '%s')" % [data.company, data.ticket, data.time_in])
	check(not level.login_puzzle.solved, "the wrong table doesn't count")
	ui.run("insert into contractor_log (company, job, time_in) values ('byte-right it services', '%s', '%s')" % [data.ticket.to_lower(), data.time_in])
	await _frames(2)
	check(level.login_puzzle.solved and not level.logged_in and _game().current_todo() == level.TEXT.todo_login_read, "the crew's own row goes in, whatever the capitals; it counts once it's read back")
	ui.run("UPDATE doors SET locked = 0 WHERE id = 'PLANT-BAY'")
	await _frames(2)
	check(_said(level.controller, level.TEXT.refused_readback) and level.db.run_silent("SELECT locked FROM doors WHERE id = 'PLANT-BAY'")[0]["locked"] == 1, "a door write before the read-back is refused, and says to read it back")
	check(not level.deck_cart.enabled, "the loaner decks stay locked until the log-in's read back (M3)")
	ui.run("SELECT company, job, time_in FROM contractor_log")
	await _frames(2)
	check(not level.logged_in and not t._point_at(ui, "job", data.example_log[1]) and _game().case_info("login").blank.get("miss", "") == level.LOGIN_OTHER, "another contractor's job: that's their row (U30)")
	check(not t._point_at(ui, "company", "byte-right it services") and _game().case_info("login").blank.get("miss", "") == level.LOGIN_ROW, "our row's company: the blank wants its job number (U31)")
	check(level.login_listed and t._point_at(ui, "job", data.ticket.to_lower()), "pointing at our row's job writes it in")
	await _frames(2)
	check(level.logged_in and level.login_read_puzzle.solved and _game().case_info("login").get("solved", false) and _game().current_todo() == "", "the log read back, and our job pointed at, logs the crew in")
	check(level.deck_cart.enabled, "and the loaner decks let go (M3)")
	ui.close()
	check(_doc(level, "Contractor log").plain_text().contains("read it back, or it doesn't count"), "the clipboard says the log-in counts once it's read back")
	check(level.gantry_puzzle.solved, "with the control room's door open, the gantry station is done (.hint doesn't send the crew up the mast)")
	level.queue_free()
	await t.process_frame


## The right UPDATE first time: no alarm, the station passes, and SYSOP nudges the read-back.
## Floor 10's rooms and named places are PlantFloor's: every room's doorways are on
## its walls, every named place is in a room, and the desks, terminals, papers,
## doors, lights and the Custodian stand where PlantFloor says.
func _plant_floor_places(level: Node) -> void:
	# Each doorway joins its rooms across its line (or a passage's cavity between
	# two lines), all along its width, and fits under both rooms' ceilings.
	var bad := []
	for d in PlantFloor.DOORWAYS:
		var lines: Array = d.line.duplicate()
		lines.sort()
		var want: Array = d.rooms.duplicate() if d.rooms.size() == 2 else [d.rooms[0], ""]
		want.sort()
		var t: float = -d.width / 2.0 + 0.05
		while t < d.width / 2.0:
			var along := floori(d.at + t)
			var cell := func(across: int) -> Vector2i: return Vector2i(along, across) if d.axis == "x" else Vector2i(across, along)
			var sides := [PlantFloor.room_at(cell.call(int(lines[0]) - 1)), PlantFloor.room_at(cell.call(int(lines[-1])))]
			sides.sort()
			var cavity := range(int(lines[0]), int(lines[-1])).all(func(i): return PlantFloor.room_at(cell.call(i)) == "")
			var low: float = [cell.call(int(lines[0]) - 1), cell.call(int(lines[-1]))].map(func(c): return PlantFloor.height_at(c)).filter(func(h): return h > 0.0).min()
			if sides != want or not cavity or d.height > low:
				bad.append(d.name)
				break
			t += 0.25
	check(bad.is_empty() and PlantFloor.STAIR_DOOR == Vector2(Stairwell.DOOR_W, Stairwell.DOOR_H), "every doorway on floor 10 joins its rooms through their walls (%s)" % [bad])
	# And every room has a way in, from the lobby.
	var reached := {"lobby": true}
	var grew := true
	while grew:
		grew = false
		for d in PlantFloor.DOORWAYS:
			if d.rooms.size() == 2 and (reached.has(d.rooms[0]) != reached.has(d.rooms[1])):
				reached[d.rooms[0]] = true
				reached[d.rooms[1]] = true
				grew = true
	var shut := PlantFloor.room_names().filter(func(r): return not reached.has(r))
	check(shut.is_empty(), "every room on floor 10 has a doorway in from the lobby's side (%s)" % [shut])
	var lost := PlantFloor.PLACES.keys().filter(func(k): return PlantFloor.room_of(PlantFloor.at(k)) == "")
	check(lost.is_empty(), "every named place on floor 10 is in one of its rooms (%s)" % [lost])
	# Passages v3 (Augustine, 2026-12-26): the crew start in the switchgear hall,
	# bottom-left, off a hallway from the lobby; Design is in the middle; and the way
	# on is forced: the hall, Design, the materials store, the cut shop.
	var v3: bool = PlantFloor.room_of(PlantFloor.at("panel_back") + Vector3(0.5, 0, 0)) == "hall" and PlantFloor.room_of(PlantFloor.at("maint_terminal")) == "hall" \
		and PlantFloor.room_of(PlantFloor.at("transformer")) == "hall" and PlantFloor.room_of(PlantFloor.at("design_terminal")) == "design" \
		and PlantFloor.room_of(Vector3(-20, 0, 10)) == "hall" and PlantFloor.room_of(Vector3(-3, 0, -8)) == "design" \
		and PlantFloor.doorway("lobby_hallway").rooms == ["lobby", "hallway"] and PlantFloor.doorway("hallway_hall").rooms == ["hallway", "hall"]
	check(v3, "the switchgear hall (the panel, its desk, the transformer) is bottom-left, down the hallway from the lobby, and Design is in the middle")
	# With the lab doors still bolted, the hall reaches only the hallway, the lobby and
	# its print room; Design's release opens the way on, through the materials store.
	var from_hall := func(open: Array) -> Dictionary:
		var got := {"hall": true}
		var more := true
		while more:
			more = false
			for d in PlantFloor.DOORWAYS:
				if d.rooms.size() == 2 and (d.kind == "open" or open.has(d.name)) and (got.has(d.rooms[0]) != got.has(d.rooms[1])):
					got[d.rooms[0]] = true
					got[d.rooms[1]] = true
					more = true
		return got
	var at_start: Dictionary = from_hall.call([])
	var powered: Dictionary = from_hall.call(["hall_design", "lobby_design"])
	var released: Dictionary = from_hall.call(["hall_design", "lobby_design", "design_materials"])
	check(at_start.keys().all(func(r): return r in ["hall", "hallway", "lobby", "stub"]) and powered.has("design") and not powered.has("cut") and not powered.has("materials")
		and released.has("materials") and released.has("cut") and PlantFloor.doorway("hall_cut").kind == "process" and PlantFloor.doorway("design_materials").kind == "process",
		"the way on is forced: the hall, then Design (the power), then the materials store and the cut shop (the release); the hall's own cut-shop door waits")
	var off := []
	var near := func(n: Node3D, place: String) -> void:
		if n == null or level.to_local(n.global_position).distance_to(PlantFloor.at(place)) > 0.01:
			off.append(place)
	for pair in [["MaintDesk", "maint_desk"], ["ControlDesk", "control_desk"], ["BayDesk", "bay_desk"], ["Cradle", "cradle"], ["Charger", "charger"],
			["NightGuard", "night_guard"], ["Transformer", "transformer"], ["PanelBack", "panel_back"], ["Corkboard", "corkboard"], ["WorkshopPegboard", "workshop_pegboard"]]:
		var block: Node3D = null
		for b in level.geo.get_children():
			if b is StaticBody3D and String(b.name).begins_with(pair[0]) and (block == null or b.position.distance_to(PlantFloor.at(pair[1])) < block.position.distance_to(PlantFloor.at(pair[1]))):
				block = b
		near.call(block, pair[1])
	near.call(level.maint, "maint_terminal")
	near.call(level.controller, "controller")
	near.call(level.bay_terminal, "bay_terminal")
	for pair in [["Facilities work order", "work_order"], ["Lockout card", "lockout_card"], ["Contractor log", "contractor_clipboard"], ["Facilities notice", "facilities_notice"],
			["Shift roster", "shift_roster"], ["Stair notice", "stair_notice"], ["Control room sign", "ctrl_sign"], ["Bay sign", "bay_sign"]]:
		near.call(_doc(level, pair[0]), pair[1])
	near.call(level.geo.get_node_or_null("ClockFace"), "clock_face")
	near.call(level.geo.get_node_or_null("EarlyWarning"), "early_warning")
	near.call(level.geo.get_node_or_null("EngineersSticky"), "engineers_sticky")
	near.call(level.release, "manual_release")
	check(off.is_empty(), "floor 10's desks, terminals and papers stand on their named places (%s)" % [off])
	check(level.ctrl_door.position.distance_to(PlantFloor.CTRL_DOOR_AT) < 0.01 and level.bay_door.position.distance_to(PlantFloor.BAY_DOOR_AT) < 0.01
		and level.hatch.position.distance_to(PlantFloor.HATCH_AT) < 0.01, "the control room's and the bay's doors and the access panel are where PlantFloor puts them")
	var lights_ok := true
	for id in PlantFloor.LIGHTS:
		var want: Array = PlantFloor.LIGHTS[id].map(func(l): return l[0] + Vector3(0, -0.4, 0))  # Greybox.ceiling_light hangs its lamp 0.4 m down
		var have: Array = level.lights[id].map(func(l): return level.to_local(l.global_position))
		lights_ok = lights_ok and want.size() == have.size() and want.all(func(w): return have.any(func(h): return h.distance_to(w) < 0.01))
	check(lights_ok, "floor 10's lights hang where PlantFloor lists them")
	check(level.to_local(level.custodian.global_position).distance_to(PlantFloor.at("custodian_home")) < 0.5 and level.CUSTODIAN_HOME == PlantFloor.at("custodian_home"),
		"the Custodian rests on its cradle, PlantFloor's custodian_home")
	check(DressLevel4.HALL == PlantFloor.zone(PlantFloor.HALL, 6.0) and DressLevel4.CTRL_DOOR_X == PlantFloor.CTRL_DOOR_AT.x, "the dressing reads the same rooms and doors")


func test_right_first_time() -> void:
	print("Floor 10: the reset done right")
	_game().new_run(8)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	_chapters_read([level])
	var ui: TerminalUI = level.terminal_ui
	ui.open(level.maint, level.player)
	ui.run(_last_hint_query(level.reset_puzzle))
	await _frames(3)
	check(level.reset_puzzle.solved and level.power_back and not level.alarm and not level.bay_powered, "the right breaker, first time: no alarm, the bay stays dark, the power's back")
	check(Array(level.maint.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_verify)) and not level.check_puzzle.solved, "SYSOP asks whether it took; the sign-off is still open")
	ui.run(_last_hint_query(level.check_puzzle))
	await _frames(2)
	check(not level.check_puzzle.solved and level.check_listed, "the last hint's read-back puts it on screen; it isn't signed off until it's pointed at")
	check(t._point_at(ui, "state", "on"), "a one-row read-back's 'on' is the sign-off")
	await _frames(2)
	check(level.check_puzzle.solved, "pointed at, it signs off the work order")
	ui.close()
	level.queue_free()
	await t.process_frame


## The reset as the panel prints it ('ON'), typed at the controller instead: the
## breaker's on, the station passes, and the read-back at the plant terminal signs it off.
func test_reset_capitals_elsewhere() -> void:
	print("Floor 10: the reset in capitals, at the controller")
	_game().new_run(9)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	_chapters_read([level])
	var ui: TerminalUI = level.terminal_ui
	ui.terminal = level.controller
	ui.run("UPDATE breakers SET state = 'ON' WHERE id = '%s';" % level.data.target)
	await _frames(3)
	var state: String = level.db.run_silent("SELECT state FROM breakers WHERE id = '%s'" % level.data.target)[0]["state"]
	check(level.reset_puzzle.solved and level.power_back and not level.alarm and state == "on", "'ON' in capitals, typed at the controller: the breaker's on, the reset passes and the power's back")
	ui.terminal = level.maint
	ui.run(_last_hint_query(level.check_puzzle))
	await _frames(2)
	ui.open(level.controller, level.player)
	ui.run("SELECT circuit, state FROM breakers WHERE id = '%s'" % level.data.target)
	await _frames(2)
	check(t._point_at(ui, "state", "on"), "and read back at the controller, with its circuit beside it, it's pointed at")
	await _frames(2)
	check(level.check_puzzle.solved, "a read-back counts at any terminal on the floor")
	ui.close()
	level.queue_free()
	await t.process_frame


## Facilities' loaner cart: locked until the power's back, then one deck each,
## carried in the inventory and shown in your hands when you take it out.
func test_deck_cart() -> void:
	print("Floor 10: the loaner decks")
	_game().new_run(12)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	_chapters_read([level])
	var p: Player = level.player
	var cart: ItemDock = level.deck_cart
	check(level.CTRL_ROOM.has_point(level.to_local(cart.global_position)) and cart.models.size() == 6, "the loaner cart is in door and lift control, with six decks")
	var cart_box := AABB(level.DECK_CART_AT - Vector3(level.DECK_CART_SIZE.x / 2, 0, level.DECK_CART_SIZE.z / 2), level.DECK_CART_SIZE)
	var booth := PlantFloor.BOOTH_SHIFT
	var desk_box := AABB(booth + Vector3(4.5, 0, -17.0), Vector3(3.0, 1.0, 0.8))
	check(not cart_box.intersects(desk_box) and not cart_box.intersects(AABB(booth + Vector3(4.3, 0, -10.6), Vector3(3.3, 2.4, 0.6))) and cart_box.position.x >= booth.x + 2.0 and cart_box.end.z <= booth.z - 10.0,
		"it stands clear of the desk and the door, inside the room")
	check(not cart.enabled and cart.get_prompt(p) == "", "while the room's dark the decks are locked on the cart")
	cart.interact(p)
	await _frames(2)
	check(not p.inventory.has("deck"), "and pressing it takes nothing")
	var ui: TerminalUI = level.terminal_ui
	ui.terminal = level.maint
	ui.run(_last_hint_query(level.reset_puzzle))
	await _frames(3)
	check(level.power_back and not cart.enabled, "with the power back, the decks stay locked until the crew is logged in (M3)")
	ui.open(level.controller, p)
	ui.run(_last_hint_query(level.login_puzzle))
	ui.run(_last_hint_query(level.login_read_puzzle))
	await _frames(3)
	t._point_at(ui, "job", level.data.ticket)
	await _frames(3)
	ui.close()
	check(level.logged_in and cart.enabled and cart.get_prompt(p).contains(level.TEXT.deck_take), "logged in and read back, the cart lets go of its decks")
	cart.interact(p)
	await _frames(2)
	check(p.inventory.has("deck") and cart.models.filter(func(m): return m.visible).size() == 5, "you take one; five stay for the crew")
	check(cart.get_prompt(p) == level.TEXT.deck_have, "pressing it again says you have one")
	cart.interact(p)
	await _frames(2)
	check(cart.models.filter(func(m): return m.visible).size() == 5, "and takes nothing more")
	var slot := p.inventory.hotbar.find("deck")
	check(slot >= 0 and p.hand_item == null, "the deck goes on the hotbar, not yet in your hands")
	p.inventory.use_slot(slot)
	# The player shows what's in hand in _process, so wait for it rather than a set
	# number of physics frames (a slow first frame can run fewer process frames).
	await _until(func(): return p.hand_item != null and p.hand_item.visible, 120)
	await t.process_frame
	var held: Node3D = p.hand_item
	check(held != null and held.get_parent() == p.camera and held.is_in_group("carried") and held.visible, "taken out, it's in your hands in first person")
	var in_view: bool = p.camera.is_position_in_frustum(held.global_position) if held else false
	check(in_view, "where you can see it")
	p.inventory.use_slot(slot)
	await _frames(3)
	check(p.hand_item == null, "put away again, your hands are empty")
	level.queue_free()
	await t.process_frame


func _said(term: Terminal, line: String) -> bool:
	return Array(term.transcript).any(func(l): return TerminalUI._plain(l).contains(line))


## Floor 10's chapters count as read on these levels: the tests here are about the
## stations. The chapters opening at their papers is test_book_huddles.
func _chapters_read(levels: Array) -> void:
	for l in levels:
		for id in ["easy_sql_update", "easy_sql_insert"]:
			l.get_node("Huddle").done[id] = true


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await t.physics_frame
	return cond.call()


## The bay breaker's state in the table.
func _bay_state(level: Node) -> String:
	return str(level.db.run_silent("SELECT state FROM breakers WHERE id = '%s'" % level.data.bay_breaker)[0]["state"])


## main_doors (refused until the crew logs in), the accident, the Custodian loose,
## its power cut and put back, the bay's lockout (lapsed, then read back), the way down.
func test_accident() -> void:
	print("Floor 10: main_doors, the Custodian and its bay")
	_game().new_run(12)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	_chapters_read([level])
	level.completed.disconnect(level._on_completed)
	var p: Player = level.player
	var data: Dictionary = level.data
	var ui: TerminalUI = level.terminal_ui
	var net: Node = t.root.get_node("/root/Net")
	var had: Array = net.profile.earned.duplicate()
	net.profile.earned.erase("achievement:main_doors_warning")
	ui.terminal = level.maint
	ui.run(_last_hint_query(level.reset_puzzle))
	await _frames(3)
	# The floor's rule: no door writes before a contractor has logged in.
	ui.terminal = level.controller
	ui.run(_last_hint_query(level.main_doors_puzzle))
	await _frames(2)
	check(not level.accident and level.db.run_silent("SELECT locked FROM doors WHERE id = 'main_doors'")[0]["locked"] == 1 and _said(level.controller, level.TEXT.refused_login),
		"before the crew logs in, the controller refuses a door write and says why")
	ui.terminal = level.maint
	ui.run("UPDATE doors SET locked = 0 WHERE id = 'PLANT-BAY'")
	await _frames(2)
	check(level.db.run_silent("SELECT locked FROM doors WHERE id = 'PLANT-BAY'")[0]["locked"] == 1 and not level.bay_door.is_open, "so does the plant terminal: the bay stays shut")
	var card: Node = _doc(level, "Facilities notice")
	check(card != null and card.plain_text().contains("main_doors") and card.plain_text().contains("decommissioned") and level.CTRL_ROOM.has_point(level.to_local(card.global_position)), "Facilities' notice in the control room names main_doors as the fire exit (option A)")
	var sticky: Node = level.find_child("EarlyWarning", true, false)
	check(sticky.global_position.distance_to(card.global_position) < 1.0, "the never-open sticky is pinned right beside the notice, for the careful crew")
	# The observant crew's find: the earlier copy of the warning, read before.
	level.find_child("EarlyWarning", true, false).open_reader(p).close()
	await _frames(3)
	check(net.profile.earned.has("achievement:main_doors_warning"), "reading the warning before the accident earns the observant crew's find")
	# The lockout card, read before the accident: its line waits in Floor notes (M2).
	_doc(level, "Lockout card").open_reader(p).close()
	await _frames(3)
	check(not _game().case_info("seal").get("open", false) and _game().case_info("seal").get("clues", []).size() == 1 and level.lockout_card_read, "the lockout card read early doesn't open its case; its line waits (M2)")
	ui.open(level.controller, p)
	ui.run(_last_hint_query(level.login_puzzle))
	ui.run(_last_hint_query(level.login_read_puzzle))
	await _frames(3)
	t._point_at(ui, "job", data.ticket)
	await _frames(3)
	ui.close()
	check(level.logged_in, "the crew logs in and reads the log back")
	# The accident.
	ui.run(_last_hint_query(level.main_doors_puzzle))
	await _frames(5)
	check(level.accident and level.main_doors_puzzle.solved and _game().case_info("main_doors").get("solved", false), "opening main_doors is the accident, and its case page names what it was")
	check(not level.stair_out.locked and _game().current_todo() == level.TEXT.todo_down, "the stairs down release, and the to-do says everyone down")
	check(level.custodian.is_active() and level.custodian.powered and _bay_state(level) == "on" and level.db.run_silent("SELECT locked FROM doors WHERE id = 'PLANT-BAY'")[0]["locked"] == 0,
		"the bay's breaker comes on, its door unlocks, and the Custodian wakes")
	check(level.db.run_silent("SELECT locked FROM doors WHERE id = 'PLANT-CTRL'")[0]["locked"] == 0, "Epsilon leaves the plant's own doors as they were")
	net.profile.earned.erase("achievement:main_doors_warning")
	level.find_child("GuardsWarning", true, false).open_reader(p).close()
	await _frames(3)
	check(not net.profile.earned.has("achievement:main_doors_warning") and _game().case_info("main_doors").get("clues", []).size() >= 0, "the dead guard's copy, read after, earns nothing")
	check(await _until(func(): return level.bay_door.is_open, 120), "the bay's door rolls up")
	level.reminder_every = 0.3  # Epsilon's PA reminder, every so often from now on (checked below)
	check(await _until(func(): return level.stairs_released, 2400) and _game().case_info("seal").get("open", false), "once the stair door lets go after the lockdown, the card read earlier opens the seal case (M2) (released %s)" % level.stairs_released)
	# Seen, chased, caught.
	var cust: Custodian = level.custodian
	cust.global_position = level.to_global(PlantFloor.BAY_BACK_SHIFT + Vector3(-5, 0, -15))
	p.global_transform = Transform3D(Basis(), level.to_global(PlantFloor.BAY_BACK_SHIFT + Vector3(-5, 0.1, -11.5)))
	check(await _until(func(): return p.combat.grabbed_by == cust, 300), "the Custodian sees a player in the open, follows, and grabs them (state %s)" % cust.state)
	check(cust.state == "dragging" and p.input_locked, "and drags them, helpless")
	var mate := Node3D.new()  # a teammate's strikes (Combat's rule: three while it drags)
	level.add_child(mate)
	for i in cust.STRIKES_TO_FREE:
		cust.take_hit(mate)
	mate.queue_free()
	await _frames(2)
	check(cust.state == "stunned" and p.combat.grabbed_by == null and not p.input_locked, "a teammate's strikes make it let go")
	# Cut its power by code: it drops; WARDEN puts it back.
	level.power_cut_time = 0.5
	check(await _until(func(): return p.combat.grabbed_by == cust, 400), "on its feet again, it grabs them again")
	ui.terminal = level.maint
	ui.run("UPDATE breakers SET state = 'off' WHERE id = '%s'" % data.bay_breaker)
	await _frames(3)
	check(not cust.powered and p.combat.grabbed_by == null, "the CHARGING BAY breaker off: it lets go and stands dead")
	check(await _until(func(): return cust.powered, 120) and _bay_state(level) == "on", "WARDEN puts the bay's power back after a while")
	level.power_cut_time = level.POWER_CUT_TIME
	# Dragged all the way back to its bay: down (solo, back to the landing).
	var docked := [false]
	cust.docked.connect(func(_p): docked[0] = true)
	check(await _until(func(): return docked[0], 900), "left alone, it drags them all the way to its bay (state %s)" % cust.state)
	await _frames(120)
	check(p.combat.grabbed_by == null and p.health > 0.0 and LANDING_BOX.has_point(level.to_local(p.global_position)), "they go down, and come to on the landing")
	check(await _until(func(): return level.adapted, 2400), "out of the control room after the accident, WARDEN's upgrade plays")
	await _frames(60)
	check(not level.tape_played, "the fridge tape waits for the stairs (M1)")
	var loop_text: String = VoiceLines.get_line("l4_epsilon_loop").get("text", "")
	check(await _until(func(): return level.hud._subtitle.text.contains(loop_text), 2400), "Epsilon's reminder comes over the PA every so often")
	level.reminder_every = 1000.0
	# The lockout: logged on the controller, read back at the bay's panel in time.
	check(level.LOCKOUT_WINDOW == 45.0 and _doc(level, "Lockout card").plain_text().contains("within 45 seconds"), "the lockout's clock is 45 seconds, and the card says so (M4)")
	level.lockout_window = 0.5
	ui.open(level.controller, p)
	ui.run("INSERT INTO lockouts VALUES ('%s', '%s', '%s')" % [data.bay_breaker, data.company, data.ticket])
	await _frames(2)
	check(_said(level.controller, level.TEXT.tip_lockout_count) and level.lockout_until == 0, "three values for the lockout log's four columns: SYSOP says which to name (U47)")
	ui.run("INSERT INTO lockouts (breaker, company, job) VALUES ('CHARGING BAY', '%s', '%s')" % [data.company, data.ticket])
	await _frames(2)
	check(_said(level.controller, level.TEXT.tip_circuit) and level.lockout_until == 0, "a lockout under the circuit's name: SYSOP says lockouts go by the box's id (U46)")
	ui.run(_last_hint_query(level.lockout_puzzle))
	await _frames(3)
	check(level.lockout_until > 0 and _game().case_info("seal").get("open", false) and _game().case_info("seal").blank.prompt == level.READBACK_SLOT, "the bay's lockout is logged, its clock starts, and the case wants it read back")
	ui.run("SELECT * FROM lockouts WHERE breaker = '%s'" % data.bay_breaker)
	await _frames(2)
	check(not t._point_at(ui, "breaker", data.bay_breaker) and not level.sealed and _game().case_info("seal").blank.get("miss", "") == level.READBACK_ELSEWHERE, "read back and pointed at the controller, it doesn't count (U51)")
	check(await _until(func(): return level.lockout_until == 0, 120) and not level.lockout_puzzle.state_ok(level.db), "nobody reads it back at the bay in time: it lapses and the row comes out")
	check(not t._point_at(ui, "breaker", data.bay_breaker) and _game().case_info("seal").blank.get("miss", "") == level.READBACK_LATE, "pointed at after it lapsed: too late (U52)")
	level.lockout_window = level.LOCKOUT_WINDOW
	ui.run(_last_hint_query(level.lockout_puzzle))
	await _frames(3)
	ui.close()
	ui.open(level.bay_terminal, p)
	ui.run("SELECT breaker, company FROM lockouts")
	await _frames(2)
	check(not t._point_at(ui, "breaker", level.db.run_silent("SELECT id FROM breakers WHERE circuit = 'LIFT MOTORS'")[0]["id"]) and _game().case_info("seal").blank.get("miss", "") == level.READBACK_COASTLINE, "Coastline's lockout, at the bay: that's theirs (U50)")
	ui.run(_last_hint_query(level.readback_puzzle))
	await _frames(3)
	check(not level.sealed and level.readback_listed and t._point_at(ui, "breaker", data.bay_breaker), "at the bay's panel, our lockout's breaker is pointed at")
	await _frames(3)
	ui.close()
	check(level.sealed and _game().custodian_sealed and not cust.powered and _bay_state(level) == "off" and _game().case_info("seal").get("solved", false), "read back at the bay's panel in time: the breaker's held off and the Custodian is dark for good")
	check(not level.db.run_silent("SELECT 1 FROM lockouts WHERE breaker = '%s' AND read_back IS NOT NULL" % data.bay_breaker).is_empty(), "the lockout row is marked read back")
	ui.terminal = level.maint
	ui.run("UPDATE breakers SET state = 'on' WHERE id = '%s'" % data.bay_breaker)
	await _frames(30)
	check(not cust.powered, "sealed, power on its breaker doesn't wake it")
	# The way down: STAIR 1 to the ground floor, where the crew came in (the walk down
	# is tests/stair_walk_tests.gd's): everyone on G's landing.
	p.global_transform = level.player_spawn_on_ground(0)
	check(await _until(func(): return level.on_ground and not p.input_locked, 300), "everyone down STAIR 1 on G's landing: the crew is on G")
	check(await _until(func(): return level.tape_played, 120), "on the way down, the fridge tape plays (M1)")
	check(level.follow_time == 30.0, "a loose Custodian follows the crew down 30 s after them (M5)")
	await _frames(10)
	var g_stair: Vector3 = level.g_geo.global_transform * level.G_STAIR_AT
	check(p.global_position.distance_to(g_stair) < 3.0 and p.is_on_floor() and not level.g_stair.locked, "by the lifts on G, and G's stair door opens for them (%.1f m from it)" % p.global_position.distance_to(g_stair))
	check(_game().current_todo() == level.TEXT.todo_front and level.db.run_silent("SELECT COUNT(*) AS n FROM gates")[0]["n"] == 4, "the to-do says the front doors, and the lockup's gates are in reach")
	var lockup: Node = _doc(level, "Night lockup card")
	check(lockup != null and lockup.plain_text().contains("main_entrance") and lockup.plain_text().contains("WHERE name = 'loading_dock'"), "the night lockup card names main_entrance and shows the dock's UPDATE")
	# The front desk: writes still work, until the lie.
	level.lie_time = 0.3
	ui.terminal = level.front_desk
	ui.run("UPDATE gates SET unlocked = 1 WHERE name = 'loading_dock'")
	await _frames(3)
	check(not level.db.read_only and level.db.run_silent("SELECT unlocked FROM gates WHERE name = 'loading_dock'")[0]["unlocked"] == 1 and not level.entrance_puzzle.solved, "the dock's gate changes (its motor's seized): not the way out, and nothing else happens")
	check(_said(level.front_desk, level.TEXT.tip_dock), "and SYSOP says it's not the front doors, and where the front doors are")
	check(str(level.db.run_silent("SELECT note FROM gates WHERE name = 'car_park_barrier'")[0]["note"]).contains("through the dock"), "the open car park barrier's note says why it's no way out")
	ui.run("DELETE FROM gates WHERE name = 'main_entrance'")
	await _frames(2)
	check(_said(level.front_desk, level.TEXT.gates_fixed) and level.db.run_silent("SELECT 1 FROM gates WHERE name = 'main_entrance'").size() == 1, "the front doors' row can't be deleted")
	ui.run(_last_hint_query(level.entrance_puzzle))
	await _frames(2)
	check(level.entrance_puzzle.solved and not level.db.read_only and level.db.run_silent("SELECT unlocked FROM gates WHERE name = 'main_entrance'")[0]["unlocked"] == 1,
		"main_entrance: 1 row changed and the latch clicks")
	check(await _until(func(): return level.db.read_only, 120), "then Epsilon steps in")
	check(level.db.run_silent("SELECT unlocked FROM gates WHERE name = 'main_entrance'")[0]["unlocked"] == 0 and level.db.run_silent("SELECT unlocked FROM gates WHERE name = 'loading_dock'")[0]["unlocked"] == 0 and not level.front_doors.is_open,
		"it puts every gate back as it was; the front doors never moved")
	check(_game().current_todo() == level.TEXT.todo_check_front, "the to-do says to check the row")
	ui.run(_last_hint_query(level.entrance_puzzle))
	await _frames(2)
	check(_said(level.front_desk, level.TEXT.write_refused) and level.refusals == 1, "a write now: WRITE REFUSED, read-only under Epsilon")
	ui.terminal = level.controller
	ui.run("UPDATE doors SET locked = 0 WHERE id = 'PLANT-BAY'")
	await _frames(2)
	check(_said(level.controller, level.TEXT.write_refused_again) and level.refusals == 2, "at any terminal, and again: STILL READ-ONLY")
	ui.open(level.front_desk, p)
	var done := [false]
	level.completed.connect(func(): done[0] = true)
	ui.run("SELECT * FROM gates")
	check(_said(level.front_desk, TerminalPolicy.REFUSAL), "the desk's under the policy on the way back: the whole table on its own is refused")
	ui.run("SELECT name, unlocked FROM gates")
	await _frames(2)
	check(not t._point_at(ui, "unlocked", "0", "loading_dock") and _game().case_info("entrance").blank.get("miss", "") == level.VERIFY_OTHER, "another gate's number: that's another gate (U65)")
	check(not t._point_at(ui, "name", "main_entrance") and _game().case_info("entrance").blank.get("miss", "") == level.VERIFY_ROW, "the front doors' name: the blank wants the number under unlocked (U66)")
	check(level.verify_listed and t._point_at(ui, "unlocked", "0", "main_entrance"), "the front doors' 0, pointed at, shows the lie")
	await _frames(2)
	ui.close()
	check(level.verify_puzzle.solved and _game().case_info("entrance").get("solved", false), "the crew's own read-back shows the lie: main_entrance locked again")
	check(await _until(func(): return done[0], 3600) and _game().completed_level == "level_4" and net.profile.earned.has("achievement:floor_10"), "locked in, the floor ends (WARDEN's stairs lines first)")
	net.profile.earned = had
	level.queue_free()
	await t.process_frame


## Host and client: a client's writes go through the floor's rules on the host, and
## the accident, the Custodian and the seal play out on every machine.
## Easy SQL's Ch 17 and 18 come up at their papers: Changing a row on the work order
## or the gantry card (whichever is read first, once), Adding a row on the clipboard.
## Nothing stops for them: the Custodian keeps going.
func test_book_huddles() -> void:
	print("Floor 10: the book's chapters")
	_game().new_run(7)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	var h: Node = t._huddle_of(level)
	_doc(level, "Gantry card").report_open(p)
	check(await t._huddle_opens(level, "easy_sql_update"), "the gantry card, read first, brings back Changing a row")
	check(level.custodian.is_physics_processing(), "the Custodian keeps going while it comes in")
	await t._crew_reads([level])
	await t._until(func(): return not h.is_busy(), 10.0)
	check(h.done.has("easy_sql_update") and level.custodian.is_physics_processing(), "the chapter is in, and the Custodian is still going")
	_doc(level, "Facilities work order").report_open(p)
	await _frames(20)
	check(not h.is_busy() and _game().case_info("power").get("open", false), "the work order read after doesn't bring the chapter back, and still opens the power case")
	_doc(level, "Contractor log").report_open(p)
	check(await t._huddle_opens(level, "easy_sql_insert"), "the contractor clipboard brings back Adding a row")
	await t._crew_reads([level])
	await t._until(func(): return not h.is_busy(), 10.0)
	check(h.done.has("easy_sql_insert") and _game().case_info("login").get("open", false), "the chapter ends, and the clipboard's case is open")
	level.queue_free()
	await t.process_frame


func test_coop() -> void:
	print("Co-op: floor 10 with a host and a client")
	_game().new_run(5)
	var worlds: Array = await t._coop_worlds(1)
	var machines: Array = await t._coop_load(worlds, "res://scenes/level_4.tscn")
	_chapters_read(machines)
	var host = machines[0]
	var client = machines[1]
	check(machines.all(func(l): return l.sync._begun and l.players.count() == 2 and l.data.target == host.data.target), "both machines start floor 10 with the same breaker tripped")
	var cui: TerminalUI = client.terminal_ui
	# The loaner decks: locked until the power's back, then one each, decided by the host.
	for l in machines:  # one process plays every machine: give each its own inventory, as on real machines
		l.player.inventory = Inventory.new()
	client.deck_cart.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.deck_cart.taken_by.is_empty()) and not client.player.inventory.has("deck"), "a client can't take a deck while the power's off")
	cui.terminal = client.maint
	cui.run(_last_hint_query(client.reset_puzzle))
	await _frames(10)
	check(machines.all(func(l): return l.power_back and not l.deck_cart.enabled), "a client's reset brings the power back on every machine; the cart waits for the log-in")
	cui.terminal = client.controller
	cui.run("UPDATE doors SET locked = 0 WHERE id = 'main_doors'")
	await _frames(10)
	check(machines.all(func(l): return not l.accident and l.db.run_silent("SELECT locked FROM doors WHERE id = 'main_doors'")[0]["locked"] == 1), "a client's door write before the log-in is refused on every machine")
	cui.open(client.controller, client.player)
	cui.run(_last_hint_query(client.login_puzzle))
	await _frames(10)
	cui.run(_last_hint_query(client.login_read_puzzle))
	await _frames(10)
	_game().cell_rule = client._cell_counts  # one process plays both machines: the client's own rule
	check(t._point_at(cui, "job", client.data.ticket), "a client points at the crew's job in the log")
	await _frames(10)
	cui.close()
	check(machines.all(func(l): return l.logged_in and l.deck_cart.enabled), "a client's log-in, read back, counts for everyone, and unlocks the cart on every machine")
	client.deck_cart.interact(client.player)
	await _frames(10)
	check(client.player.inventory.has("deck") and not host.player.inventory.has("deck"), "the client takes their own deck; the host's hands stay empty")
	check(machines.all(func(l): return l.deck_cart.models.filter(func(m): return m.visible).size() == 5), "both machines see one gone from the cart")
	host.deck_cart.interact(host.player)
	await _frames(10)
	check(host.player.inventory.has("deck") and machines.all(func(l): return l.deck_cart.taken_by.size() == 2), "the host takes theirs too")
	cui.terminal = client.controller
	cui.run(_last_hint_query(client.main_doors_puzzle))
	await _frames(10)
	check(machines.all(func(l): return l.accident and not l.stair_out.locked), "a client opening main_doors is the accident on every machine")
	check(host.custodian.is_active() and host.custodian.powered, "the host's Custodian wakes")
	host.custodian.global_position = host.to_global(Vector3(0, 0, -1))
	await _frames(20)
	check(client.custodian.is_active() and client.custodian.global_position.distance_to(host.custodian.global_position) < 0.6, "clients see the Custodian where the host has it")
	cui.terminal = client.maint
	cui.run("UPDATE breakers SET state = 'off' WHERE id = '%s'" % client.data.bay_breaker)
	await _frames(10)
	check(not host.custodian.powered and machines.all(func(l): return _bay_state(l) == "off"), "a client cutting the bay's breaker drops the host's Custodian")
	cui.terminal = client.controller
	cui.run(_last_hint_query(client.lockout_puzzle))
	await _frames(10)
	cui.open(client.bay_terminal, client.player)
	cui.run(_last_hint_query(client.readback_puzzle))
	await _frames(10)
	check(t._point_at(cui, "breaker", client.data.bay_breaker), "a client points at the lockout's breaker at the bay")
	await _frames(10)
	cui.close()
	check(machines.all(func(l): return l.sealed and not l.custodian.powered), "a client's lockout, read back at the bay, seals the Custodian everywhere")
	var dump := "SELECT * FROM lockouts ORDER BY breaker"
	check(host.db.run_silent(dump) == client.db.run_silent(dump), "the lockouts table matches on both machines")
	# Down to G together; a client's main-entrance write is the lie for everyone.
	for l in machines:
		l.lie_time = 0.3
		l.completed.disconnect(l._on_completed)
	host.sync.event("_on_exit")  # everyone down on G's landing (tests/stair_walk_tests.gd walks it)
	check(await _until(func(): return machines.all(func(l): return l.on_ground and not l.player.input_locked), 300), "both machines go down to G")
	cui.terminal = client.front_desk
	cui.run(_last_hint_query(client.entrance_puzzle))
	check(await _until(func(): return machines.all(func(l): return l.db.read_only), 300), "a client's main-entrance write clicks the latch and Epsilon goes read-only on every machine")
	check(machines.all(func(l): return l.db.run_silent("SELECT unlocked FROM gates WHERE name = 'main_entrance'")[0]["unlocked"] == 0), "and the row is put back everywhere")
	cui.run("UPDATE gates SET unlocked = 1 WHERE name = 'main_entrance'")
	await _frames(10)
	check(machines.all(func(l): return l.refusals == 1 and l.db.run_silent("SELECT unlocked FROM gates WHERE name = 'main_entrance'")[0]["unlocked"] == 0), "a client's write after that is refused, and WARDEN answers on every machine")
	cui.open(client.front_desk, client.player)
	cui.run(_last_hint_query(client.verify_puzzle))
	await _frames(10)
	check(t._point_at(cui, "unlocked", "0"), "a client points at the front doors' number")
	await _frames(10)
	cui.close()
	check(machines.all(func(l): return l.verify_puzzle.solved), "a client's read-back shows the lie for everyone")
	await t._coop_close(worlds)


## The gantry: moved by UPDATE, refused by its own controller when it can't, docked
## under the access panel; climbed solo when raised; and the control room's manual
## release lets the crew out from inside.
func test_gantry() -> void:
	print("Floor 10: the gantry arm and the access panel")
	_game().new_run(21)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	_chapters_read([level])
	var p: Player = level.player
	var data: Dictionary = level.data
	var ui: TerminalUI = level.terminal_ui
	var g: AnimatableBody3D = level.gantry
	var card: Node = _doc(level, "Gantry card")
	check(card != null and card.plain_text().contains("Bay %d: the access panel" % data.hatch_bay) and card.plain_text().contains("UPDATE gantry SET bay = 3 WHERE id = 'GA-1';"),
		"the gantry card names the panel's bay and shows another bay's UPDATE")
	check(is_equal_approx(g.position.x, level._bay_x(data.park_bay)) and not level.hatch.is_open, "the arm is parked at its end of the rail; the access panel is shut")
	ui.terminal = level.maint
	ui.run("UPDATE gantry SET bay = 7 WHERE id = 'GA-1'")
	await _frames(2)
	check(_said(level.maint, level.TEXT.gantry_no_bay) and level.db.run_silent("SELECT bay FROM gantry")[0]["bay"] == data.park_bay, "a bay that isn't there: the controller refuses it and the row stays as it was")
	ui.run("DELETE FROM gantry")
	await _frames(2)
	check(_said(level.maint, level.TEXT.gantry_bolted) and level.db.run_silent("SELECT COUNT(*) AS n FROM gantry")[0]["n"] == 1, "deleting the arm's row is refused")
	# Raised where it parks, it won't travel: lower it first.
	ui.run("UPDATE gantry SET raised = 1 WHERE id = 'GA-1'")
	check(await _until(func(): return g.position.y > level.GANTRY_HIGH - 0.05, 300), "raised = 1 lifts the platform to the rail")
	ui.run(_last_hint_query(level.gantry_puzzle))
	await _frames(2)
	check(_said(level.maint, level.TEXT.gantry_interlock) and level.db.run_silent("SELECT bay FROM gantry")[0]["bay"] == data.park_bay and not level.gantry_puzzle.solved,
		"raised, it won't travel: the interlock refuses and the row stays put")
	# The advanced coder: lower and travel back is refused, so: down, then across and up in one row change.
	ui.run("UPDATE gantry SET raised = 0 WHERE id = 'GA-1'")
	check(await _until(func(): return g.position.y < level.GANTRY_LOW + 0.05, 300), "lowered, it comes back down")
	ui.run("UPDATE gantry SET bay = %d, raised = 1 WHERE id = 'GA-1'" % data.hatch_bay)
	check(await _until(func(): return level.hatch.is_open, 900), "moved and raised in one row change, it travels, lifts, and docks: the panel opens")
	check(level.gantry_puzzle.solved and is_equal_approx(g.position.x, level._bay_x(data.hatch_bay)) and g.position.y > level.GANTRY_HIGH - 0.05, "the arm is under the panel, at the top")
	# Solo: climb the mast, step off on the platform, through the panel and down into the control room.
	p.local_control = false
	p.global_transform = Transform3D(Basis(), g.global_transform * Vector3(0, -level.GANTRY_HIGH + 0.05, 1.4))
	await _frames(5)
	p.controls.move = Vector2(0, -1)
	var climbed := false
	for i in 900:
		p.controls.jump = not climbed and p.global_position.distance_to(level.to_global(Vector3(g.position.x, 0, level.GANTRY_Z + 0.6))) < 1.2
		await t.physics_frame
		climbed = climbed or p.state == Player.Move.CLIMB
		p.controls.crouch = climbed and p.is_on_floor() and p.global_position.y > level.GANTRY_HIGH - 0.2  # duck through the panel
		if level.CTRL_ROOM.has_point(level.to_local(p.global_position)) and p.is_on_floor():
			break
	p.controls.move = Vector2.ZERO
	p.controls.jump = false
	p.controls.crouch = false
	await _frames(10)
	check(climbed and level.CTRL_ROOM.has_point(level.to_local(p.global_position)), "climb the mast, cross the platform, through the panel and down into the control room (at %s)" % level.to_local(p.global_position))
	check(not level.ctrl_door.is_open and not level.power_back, "in without the power: the room's still dark and its door shut")
	level.release.used.emit(p)
	await _frames(90)
	check(level.ctrl_door.is_open, "the door's manual release lets the crew out from inside")
	# Moving away again shuts the panel.
	ui.run("UPDATE gantry SET raised = 0 WHERE id = 'GA-1'")
	await _frames(5)
	ui.run("UPDATE gantry SET bay = %d WHERE id = 'GA-1'" % data.park_bay)
	check(await _until(func(): return not level.hatch.is_open, 300), "the arm leaving its bay drops the panel shut")
	p.local_control = true
	level.queue_free()
	await t.process_frame


## Not locked out, the Custodian comes down to G after the crew.
func test_custodian_follows() -> void:
	print("Floor 10: the Custodian follows the crew down")
	_game().new_run(40)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	_chapters_read([level])
	level.completed.disconnect(level._on_completed)
	level.follow_time = 0.3
	level.sync.event("_on_solved", ["main_doors"])
	await _frames(5)
	var p: Player = level.player
	p.global_transform = level.player_spawn_on_ground(0)
	check(await _until(func(): return level.on_ground, 300), "down to G")
	var at: Vector3 = level.g_geo.global_transform * level.G_STAIR_AT
	var g: Node3D = Stairwell.of(level.g_stair)
	var seen := [false]
	var watch := func():
		if Stairwell.landing_box().grow(0.3).has_point(g.global_transform.affine_inverse() * level.custodian.global_position):
			seen[0] = true
	t.physics_frame.connect(watch)
	var frames := [0]
	var count := func(): frames[0] += 1
	t.physics_frame.connect(count)
	check(await _until(func(): return level.custodian.global_position.distance_to(at) < 6.0 and level.custodian.bay_point.distance_to(at) < 4.0 and level.custodian.route.is_empty(), 7200), "it comes down STAIR 1, every floor of it (%s), and out on G, and hunts there" % level.custodian.global_position)
	t.physics_frame.disconnect(count)
	print("    the Custodian's walk down from 10: %.1f s" % (frames[0] / float(Engine.physics_ticks_per_second)))
	t.physics_frame.disconnect(watch)
	check(seen[0] and level.g_stair.is_open and level.stair_out.is_open, "down the same stairs: through 10's stair door, onto G's landing and out through G's door")
	level.queue_free()
	await t.process_frame


## The lobby the crew come back down to is the one they walked in through
## (Augustine, v0.8): Level 0's ground floor, built by the same GroundFloor.
func test_same_ground_floor() -> void:
	print("Floor 10: back on G, it's Level 0's ground floor")
	_game().new_run(12)
	var l0 = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(l0)
	await _frames(5)
	var plan0 := _floor_plan(l0.geo)
	l0.reading_layout()  # the monitor turned round to the lobby, as Rourke leaves it (M1)
	var desk0: Transform3D = l0.desk_terminal.transform
	var doors0 := {}
	for d in GroundFloor.DOORS:
		doors0[d[0]] = l0.doors[d[0]].position
	var front0: Vector3 = l0.front_doors.position
	l0.queue_free()
	await t.process_frame
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var plan4 := _floor_plan(level.g_geo)
	# One piece has moved since that night: Rourke lived (this run never met him), and
	# has shoved his chair back from his desk (ground_way_out_tests).
	var his_chair := "Chair %s %s" % [(GroundFloor.MANAGER_DESK + Vector3(0.05, 0, -0.85)).snapped(Vector3.ONE * 0.01), Vector3(0.5, 1.0, 0.5)]
	var missing := plan0.filter(func(x): return x not in plan4 and x != his_chair)
	var extra := plan4.filter(func(x): return x not in plan0)
	check(plan0.size() > 60 and his_chair in plan0 and his_chair not in plan4 and missing.is_empty() and extra.is_empty(), "G has Level 0's floor plan: every floor, wall (so every opening), ceiling, desk, partition and table where Level 0 has it (%d pieces%s%s)" % [plan0.size(), "" if missing.is_empty() else "; missing %s" % [missing], "" if extra.is_empty() else "; extra %s" % [extra]])
	check(level.front_desk.transform.is_equal_approx(desk0) and level.front_desk.get_parent() == level.g_geo, "the front desk terminal stands where Level 0's does, facing the lobby")
	var same_doors := true
	for id in doors0:
		var d: Node3D = level.g_root.get_node_or_null("Door_G-" + id)
		same_doors = same_doors and d != null and (d.get("_closed_pos") as Vector3).is_equal_approx(doors0[id])
	check(same_doors and level.front_doors.position.is_equal_approx(front0), "its doors hang where Level 0's do, the front doors too")
	check(level.g_root.get_node("Door_G-LOBBY-HALL-END").is_open, "and the door from the lift hall to the lobby stands open")
	var lockup: Node3D = _doc(level, "Night lockup card")
	check(lockup != null and level.g_geo.to_local(lockup.global_position).distance_to(desk0.origin) < 1.2, "the night lockup card is on the desk by the terminal")
	# The way from STAIR 1 to the desk and the front doors, for anyone who fits the
	# navmesh's agent (0.5 m round, 2 m tall: bigger than any of the crew).
	var map: RID = level.get_world_3d().navigation_map
	var g: Transform3D = level.g_geo.global_transform
	var from: Vector3 = g * (level.G_STAIR_AT + Vector3(0, 0, -1.5))
	# The map updates on threads, so on a busy machine it can still be a step behind
	# the floor's mesh: give it up to 5 s to catch up before calling a route blocked.
	var routes_ok := false
	for tries in 300:
		routes_ok = true
		for to in [g * (level.G_DESK_AT + Vector3(1.5, 0, 1.2)), g * Vector3(level.G_FRONT_AT.x, 0, level.G_FRONT_AT.z - 0.95)]:
			var path := NavigationServer3D.map_get_path(map, from, to, true)
			routes_ok = routes_ok and not path.is_empty() and path[path.size() - 1].distance_to(to) < 0.8 and path[0].distance_to(from) < 0.8
		if routes_ok:
			break
		await t.physics_frame
	check(routes_ok, "from STAIR 1 the crew can walk to the front desk and the front doors")
	level.queue_free()
	await t.process_frame


## The ground floor's fixed pieces under `geo`: kind, place and size, sorted.
func _floor_plan(geo: Node3D) -> Array:
	var kinds := ["Floor", "Wall", "Ceiling", "Desk", "Partition", "Chair", "Table", "Pigeonholes", "SortingTable", "MailCart", "Sinks", "StallWall", "CafTable", "ServingCounter", "VendingMachine", "SpareShelf", "PatchPanel", "Crate", "Shelf"]
	var indoors: Rect2 = GroundFloor.FOOTPRINT  # not the car park in front of it
	var area := AABB(Vector3(indoors.position.x - 1.0, -1, indoors.position.y - 1.0), Vector3(indoors.size.x + 2.0, 7, indoors.size.y + 1.5))
	var word := RegEx.create_from_string("[A-Za-z_]+")
	var out := []
	for c in geo.get_children():
		if not c is StaticBody3D or not area.has_point(c.position):
			continue
		var kind := word.search(str(c.name)).get_string()
		if not kinds.any(func(k): return kind.begins_with(k)):
			continue
		var size := Vector3.ZERO
		for s in c.get_children():
			if s is CollisionShape3D and s.shape is BoxShape3D:
				size = s.shape.size
		out.append("%s %s %s" % [kind, c.position.snapped(Vector3.ONE * 0.01), size.snapped(Vector3.ONE * 0.01)])
	out.sort()
	return out


## In the World: down the stairs from 18, out on 10's landing; G where Level 0 stands.
func test_world() -> void:
	print("Floor 10 in the World")
	_game().new_run(9)
	var world = load("res://scenes/world.tscn").instantiate()
	t.root.add_child(world)
	await _frames(10)
	world.enter_wing(world.route_index("level_3"))
	var l3 = world.current
	await _frames(20)
	check(not world.wings.has("level_4"), "floor 10 isn't built until 18's stairs open")
	l3.prepare_next()
	var l4 = world.wings.get("level_4")
	check(l4 != null and not l4.active and l4.global_position.distance_to(l3.global_position) > 40.0, "floor 10 builds apart from 18, without starting")
	check(l4.g_geo.global_transform.origin.distance_to(world.ROUTE[0].at.origin) < 0.01, "its ground floor stands where Level 0's lobby does")
	var g_floor: Node3D = l4.g_geo.get_node("Floor")
	check(GroundFloor.LOBBY.has_point(Vector2(g_floor.position.x, g_floor.position.z)) and SfxSteps.surface_of(g_floor) == "carpet", "and its lobby is carpet underfoot, like Level 0's")
	l3.sync.event("_on_exit")  # everyone down on 10's landing (tests/stair_walk_tests.gd walks it)
	for i in 600:
		await t.physics_frame
		if world.current == l4 and l4.active:
			break
	await _frames(10)
	check(world.current == l4 and l4.active, "the stairs hand play to floor 10")
	check(_game().completed_level == "level_3" and _game().next_level == "level_4", "floor 18 is complete, floor 10 is next")
	world.queue_free()
	await t.process_frame
