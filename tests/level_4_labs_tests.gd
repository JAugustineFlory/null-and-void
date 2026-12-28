extends RefCounted
## Floor 10's lab chain (Level4Labs, layout C1 v2): Design's job ticket, the cut
## shop's guard interlock, assembly's work platform to the test cell's high door, and
## the release to staging that opens the charging bay. Each station's correct
## answer and the tempting wrong ones, across seeds; the chain played through in the
## level, doors and all; and a client's writes, decided by the host. Run in the
## floor_10 group.

var t: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 10: the lab chain")
	test_every_seed()
	await test_chain()
	await test_coop()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("/root/Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await t.physics_frame
	return cond.call()


## Every query a hint says to type (its white lines).
func _hint_queries(h: String) -> Array:
	var out := []
	var at := h.find("[color=#ffffff]")
	while at >= 0:
		var from := at + "[color=#ffffff]".length()
		out.append(h.substr(from, h.find("[/color]", from) - from).strip_edges())
		at = h.find("[color=#ffffff]", from)
	return out


func _said(term: Terminal, line: String) -> bool:
	return Array(term.transcript).any(func(l): return TerminalUI._plain(l).contains(line))


func _doc(level: Node, title_part: String) -> Node:
	for d in level.find_children("*", "Document", true, false):
		if d.title.contains(title_part):
			return d
	return null


func _stage(db: FacilityDB, job: String) -> String:
	var rows := db.run_silent("SELECT stage FROM job_tickets WHERE id = '%s'" % job)
	return str(rows[0]["stage"]) if rows.size() == 1 else ""


func _write(db: FacilityDB, sql: String) -> void:
	db.run_silent(sql)


## Each station, on a fresh building per seed: its last hint solves it, and the
## tempting wrong ones don't. (A write that changes more than one row is put back by
## the level: test_chain.)
func test_every_seed() -> void:
	var bad := {}
	for s in range(1, 61):
		var data := Level4Data.build(s, "WO-%05d" % s)
		var d: Dictionary = data.labs
		var ids: Array = d.tickets.map(func(r): return r[0])
		var in_design: Array = d.tickets.filter(func(r): return r[1] == "DESIGN")
		var seen := {}
		for i in ids:
			seen[i] = true
		if seen.size() != 4 or in_design.size() != 1 or in_design[0][0] != d.job:
			bad["jobs"] = s
		if d.guards.filter(func(g): return g[2] == "open").size() != 1:
			bad["guards"] = s
		var bays := [d.park, d.door_bay, d.paint_bay]
		if bays.any(func(b): return b < 1 or b > 4) or d.park == d.door_bay or d.door_bay == d.paint_bay or d.park == d.paint_bay:
			bad["platform bays"] = s
		if d.lockbox_bay == d.key_bay or [d.lockbox_bay, d.key_bay].any(func(b): return b == data.park_bay or b == data.hatch_bay):
			bad["gantry bays"] = s
		# The papers carry this run's values.
		if not "\n".join(Level4Labs.job_ticket(d).map(func(l): return l if l is String else l.text)).contains(d.job):
			bad["ticket"] = s
		var db := FacilityDB.new()
		db.load_seed(data.sql)
		var release := Level4Labs.release_puzzle(d)
		var staging := Level4Labs.staging_puzzle(d)
		# Last week's example, copied: it moves last week's job, not tonight's.
		_write(db, "UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s'" % d.last_week)
		if release.state_ok(db):
			bad["last week's example passes"] = s
		for q in _hint_queries(release.hints[-1]):
			_write(db, q)
		if not release.state_ok(db) or staging.state_ok(db) or _stage(db, d.job) != "CUT":
			bad["release"] = s
		# The stage typed in lower case still reads as the stage.
		_write(db, "UPDATE job_tickets SET stage = 'staging' WHERE id = '%s'" % d.job)
		if not staging.state_ok(db):
			bad["staging, lower case"] = s
		_write(db, "UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s'" % d.job)
		for q in _hint_queries(staging.hints[-1]):
			_write(db, q)
		if not staging.state_ok(db) or not release.state_ok(db):
			bad["staging"] = s
		# The guards: a closed one closed again does nothing; the open one passes.
		var guard := Level4Labs.guard_puzzle(d)
		var shut: Array = d.guards.filter(func(g): return g[2] == "closed")
		_write(db, "UPDATE machine_guards SET guard = 'closed' WHERE id = '%s'" % shut[0][0])
		if guard.state_ok(db):
			bad["the wrong guard passes"] = s
		for q in _hint_queries(guard.hints[-1]):
			_write(db, q)
		if not guard.state_ok(db):
			bad["guard"] = s
		# The platform: moved but not raised, or raised where it parks, isn't up at the door.
		var platform := Level4Labs.platform_puzzle(d)
		var at := {"bay": d.park, "raised": 0}
		_write(db, "UPDATE work_platforms SET raised = 1 WHERE id = '%s'" % d.platform)
		if platform.state_ok(db):
			bad["raised at parking passes"] = s
		at = {"bay": d.park, "raised": 1}
		_write(db, "UPDATE work_platforms SET bay = %d WHERE id = '%s'" % [d.door_bay, d.platform])
		if Level4Labs.platform_refusal(db, d, at) != Level4Labs.PLATFORM_INTERLOCK % d.platform:
			bad["raised, it travels"] = s
		_write(db, "UPDATE work_platforms SET bay = %d, raised = 0 WHERE id = '%s'" % [d.park, d.platform])
		at = {"bay": d.park, "raised": 0}
		var qs := _hint_queries(platform.hints[-1])
		_write(db, qs[0])
		if platform.state_ok(db) or Level4Labs.platform_refusal(db, d, at) != "":
			bad["moved but not raised"] = s
		at = {"bay": d.door_bay, "raised": 0}
		_write(db, qs[1])
		if not platform.state_ok(db) or Level4Labs.platform_refusal(db, d, at) != "":
			bad["platform"] = s
		# Its solution in one write, from where it parks, lowered: moved and raised together.
		_write(db, "UPDATE work_platforms SET bay = %d, raised = 0 WHERE id = '%s'" % [d.park, d.platform])
		_write(db, platform.solution_sql)
		if not platform.state_ok(db) or Level4Labs.platform_refusal(db, d, {"bay": d.park, "raised": 0}) != "":
			bad["platform in one write"] = s
		_write(db, "UPDATE work_platforms SET bay = 9 WHERE id = '%s'" % d.platform)
		if Level4Labs.platform_refusal(db, d, {"bay": d.door_bay, "raised": 1}) != Level4Labs.PLATFORM_NO_BAY % [d.platform, 4]:
			bad["no such bay"] = s
	check(bad.is_empty(), "60 seeds: one job in Design, one open guard, the bays apart; each station's last hint solves it, and last week's job, the wrong guard, a platform not raised or raised where it parks don't (%s)" % bad)


## The chain in the level: the power opens Design's door; the ticket's own example
## and a forgotten WHERE don't open the cut shop's; tonight's job does. Then the
## guards (all closed at once is put back), the platform (refused while raised, up at
## the door's bay), and the release to staging, which opens the bay's doors.
func test_chain() -> void:
	for s in [31, 8]:
		await _chain(s)


func _chain(run_seed: int) -> void:
	_game().new_run(run_seed)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	for id in ["easy_sql_update", "easy_sql_insert"]:
		level.get_node("Huddle").done[id] = true
	var d: Dictionary = level.labs
	var ui: TerminalUI = level.terminal_ui
	var doors: Dictionary = level.room_doors
	var where := "seed %d" % run_seed
	check(doors.hall_design.locked and doors.lobby_design.locked and doors.hall_cut.locked and doors.design_materials.locked and doors.cut_assembly.locked and doors.test_bay.locked and doors.bay_demo.locked and not level.exec_door.is_open,
		"%s: every lab door is bolted and the executive entrance is shut before the power" % where)
	ui.terminal = level.maint
	ui.run("UPDATE breakers SET state = 'on' WHERE id = '%s'" % level.data.target)
	ui.run("SELECT state FROM breakers WHERE id = '%s'" % level.data.target)
	level.sync.event("_on_solved", ["check"])
	await _frames(40)
	check(not doors.hall_design.locked and doors.hall_design.is_open and doors.design_materials.locked, "%s: with the power back, Design's door opens; the cut shop's stays bolted" % where)
	check(not doors.lobby_design.locked and doors.lobby_design.is_open and doors.hall_cut.locked, "%s: the lobby's nook door into Design opens with the power too; the hall's own door to the cut shop doesn't" % where)
	check(_game().case_info("labs").get("open", false) and _game().current_todo() == Level4Labs.TASKS.todo_labs[1], "%s: the labs' case is open, and the task is Design's" % where)
	# The executive entrance's actuator is faulted: no write of the crew's opens it early.
	for term in [level.controller, level.design_terminal]:
		ui.terminal = term
		ui.run("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'EXEC-10';")
		ui.run("UPDATE doors SET locked = 0 WHERE id = 'EXEC-10';")
	level.db.sync_world()
	await _frames(20)
	check(not level.exec_door.is_open and level.db.run_silent("SELECT locked FROM doors WHERE id = 'EXEC-10'")[0]["locked"] == 1,
		"%s: the crew can't open the executive entrance early, from any terminal" % where)
	var ticket: Document = _doc(level, "Job ticket")
	ticket.open_reader(level.player).close()
	await _frames(5)
	check(_game().has_piece("labs", "table") and not _game().has_piece("labs", "job"), "%s: reading the ticket gives the table, not tonight's job (that's the crew's to pick out)" % where)
	if run_seed % 2 == 1:
		var top := -1
		for at in ticket.piece_lines():
			if at.piece == "job":
				top = at.line
		check(top == 1, "%s: tonight's job is on the ticket's top line (got line %d)" % [where, top])
		ticket.take_line(level.player, top)
		await _frames(5)
		check(_game().has_piece("labs", "job"), "%s: pointing at the ticket's top line gives tonight's job" % where)
	else:
		ui.terminal = level.design_terminal
		ui.run("SELECT id, stage FROM job_tickets;")
		await _frames(5)
		check(_game().has_piece("labs", "job"), "%s: looking at the jobs finds tonight's, still in Design" % where)
	# Design: last week's line copied, then no WHERE, then tonight's.
	ui.terminal = level.design_terminal
	ui.run("UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s';" % d.last_week)
	await _frames(5)
	check(doors.design_materials.locked and not level.release_puzzle.solved and _said(level.design_terminal, Level4Labs.TIPS.tip_last_week),
		"%s: the ticket's own example moves last week's job; the door waits, and SYSOP says why" % where)
	# Deleting or renaming tonight's job, or adding one, would leave the door bolted
	# for good: they're put back too, without the no-WHERE tip.
	for q in ["DELETE FROM job_tickets WHERE id = '%s';" % d.job, "UPDATE job_tickets SET id = 'J-1' WHERE id = '%s';" % d.job, "INSERT INTO job_tickets VALUES ('J-2', 'CUT');"]:
		ui.run(q)
		await _frames(5)
		var back: bool = d.tickets.all(func(r): return _stage(level.db, r[0]) == r[1]) and int(level.db.run_silent("SELECT COUNT(*) AS n FROM job_tickets")[0]["n"]) == d.tickets.size()
		check(back and doors.design_materials.locked and not level.tips_sent.has("jobs_no_where"),
			"%s: %s is put back, with no tip about WHERE" % [where, q.split(" ")[0]])
	ui.run("UPDATE job_tickets SET stage = 'CUT';")
	await _frames(5)
	var as_dealt: bool = d.tickets.all(func(r): return _stage(level.db, r[0]) == r[1])
	check(as_dealt and doors.design_materials.locked and not level.release_puzzle.solved and _said(level.design_terminal, Level4Labs.TIPS.tip_jobs_no_where),
		"%s: with no WHERE every job moves, so they're all put back, and the cut shop's door stays bolted" % where)
	ui.run(_hint_queries(level.release_puzzle.hints[-1])[0])
	await _frames(40)
	check(level.release_puzzle.solved and not doors.design_materials.locked and doors.design_materials.is_open and _game().current_todo() == Level4Labs.TASKS.todo_guard[1],
		"%s: tonight's job to CUT opens the door on through the materials store; the task moves on" % where)
	check(doors.hall_cut.locked, "%s: the hall's own door to the cut shop stays bolted: the way is through Design" % where)
	# The cut shop: look, all at once (put back), the wrong one, the open one.
	ui.terminal = level.cut_terminal
	ui.run("SELECT id, guard FROM machine_guards WHERE guard = 'open';")
	await _frames(5)
	check(_game().has_piece("labs", "guard"), "%s: looking first finds the open guard" % where)
	for q in ["DELETE FROM machine_guards WHERE id = '%s';" % d.open_guard, "INSERT INTO machine_guards VALUES ('G-05', 'Saw 5', 'closed');", "UPDATE machine_guards SET id = 'G-09' WHERE id = '%s';" % d.open_guard]:
		ui.run(q)
		await _frames(5)
		var back: bool = d.guards.all(func(g): return level.db.run_silent("SELECT guard FROM machine_guards WHERE id = '%s'" % g[0]).size() == 1) and int(level.db.run_silent("SELECT COUNT(*) AS n FROM machine_guards")[0]["n"]) == d.guards.size()
		check(back and not level.guard_puzzle.solved and doors.cut_assembly.locked and not level.tips_sent.has("guards_no_where"),
			"%s: guards %s is put back, with no tip about WHERE" % [where, q.split(" ")[0]])
	ui.run("UPDATE machine_guards SET guard = 'closed';")
	await _frames(5)
	check(not level.guard_puzzle.solved and doors.cut_assembly.locked and level.db.run_silent("SELECT guard FROM machine_guards WHERE id = '%s'" % d.open_guard)[0]["guard"] == "open"
		and _said(level.cut_terminal, Level4Labs.TIPS.tip_guards_no_where), "%s: every guard closed at once is put back, the open one up again, and the door stays bolted" % where)
	var guard: MeshInstance3D = level.guards[d.open_guard]
	check(guard.position.y > 1.5, "%s: the open guard stands up off its blade" % where)
	var other: String = d.guards.filter(func(g): return g[0] != d.open_guard)[0][0]
	ui.run("UPDATE machine_guards SET guard = 'closed' WHERE id = '%s';" % other)
	await _frames(5)
	check(not level.guard_puzzle.solved and doors.cut_assembly.locked, "%s: closing a guard that was already closed changes nothing" % where)
	ui.run(_hint_queries(level.guard_puzzle.hints[-1])[0])
	await _frames(40)
	check(level.guard_puzzle.solved and not doors.cut_assembly.locked and guard.position.y < 1.5 and _game().current_todo() == Level4Labs.TASKS.todo_platform[1],
		"%s: the open guard closed, it drops and the door to assembly opens" % where)
	check(not doors.hall_cut.locked and doors.hall_cut.is_open, "%s: with the guard closed, the hall's own door to the cut shop opens: the way home" % where)
	# Assembly: raised at parking it won't travel; moved, then raised, it's up at the door.
	ui.terminal = level.assembly_terminal
	var wp: String = d.platform
	ui.run("UPDATE work_platforms SET raised = 1 WHERE id = '%s';" % wp)
	check(await _until(func(): return level.work_platform.position.y > PlantFloor.PLATFORM_HIGH - 0.05, 600), "%s: raised = 1 lifts the platform where it parks" % where)
	ui.run("UPDATE work_platforms SET bay = %d WHERE id = '%s';" % [d.door_bay, wp])
	await _frames(5)
	check(_said(level.assembly_terminal, Level4Labs.PLATFORM_INTERLOCK % wp) and int(level.db.run_silent("SELECT bay FROM work_platforms")[0]["bay"]) == d.park,
		"%s: raised, it won't travel: refused, and the row stays put" % where)
	ui.run("DELETE FROM work_platforms;")
	await _frames(5)
	check(_said(level.assembly_terminal, Level4Labs.PLATFORM_BOLTED % wp) and int(level.db.run_silent("SELECT COUNT(*) AS n FROM work_platforms")[0]["n"]) == 1, "%s: deleting it is refused" % where)
	ui.run("UPDATE work_platforms SET raised = 0 WHERE id = '%s';" % wp)
	check(await _until(func(): return level.work_platform.position.y < PlantFloor.PLATFORM_LOW + 0.05, 600), "%s: lowered, it comes back down" % where)
	# The card's own example: the platform drives to the paint booth's bay, and SYSOP says so.
	ui.run("UPDATE work_platforms SET bay = %d WHERE id = '%s';" % [d.paint_bay, wp])
	await _frames(5)
	check(not level.platform_puzzle.solved and int(level.db.run_silent("SELECT bay FROM work_platforms")[0]["bay"]) == d.paint_bay and _said(level.assembly_terminal, Level4Labs.TIPS.tip_paint_example),
		"%s: the platform card's example sends it to the paint booth's bay, and SYSOP says that was the example" % where)
	check(level.platform_puzzle.hints.all(func(h): return not h.contains("?")) and Level4Labs.bay_piece(d).blank == "enter_bay_number",
		"%s: the platform's hints and its case blank name the bay (enter_bay_number), never a ?" % where)
	var door_z: float = PlantFloor.HIGH_DOOR_Z
	if run_seed % 2 == 1:
		for q in _hint_queries(level.platform_puzzle.hints[-1]):
			ui.run(q)
			await _frames(2)
		check(await _until(func(): return level.work_platform.position.y > PlantFloor.PLATFORM_HIGH - 0.01 and absf(level.work_platform.position.z - door_z) < 0.01, 900) and level.platform_puzzle.solved,
			"%s: moved to the door's bay and raised, the platform is level with the high door's sill" % where)
	# Through the high door: the task is the test cell's. Up some other way (a
	# leg-up, on even seeds), the platform's step counts and the case moves on too.
	level.player.global_position = level.to_global(Vector3(19.3, PlantFloor.HIGH_SILL + 0.1, door_z))
	check(await _until(func(): return level.through_high_door, 120) and _game().current_todo() == Level4Labs.TASKS.todo_staging[1], "%s: on the gallery through the high door, the task is the release" % where)
	check(level.platform_puzzle.solved and _game().case_info("labs").get("query", "") == Level4Labs.STAGING_QUERY, "%s: through the high door, the case's step is staging" % where)
	ui.terminal = level.test_terminal
	ui.run("UPDATE job_tickets SET stage = 'TEST' WHERE id = '%s';" % d.job)
	await _frames(5)
	check(not level.staging_puzzle.solved and doors.test_bay.locked, "%s: a stage short of staging leaves the bay's door bolted" % where)
	ui.run(_hint_queries(level.staging_puzzle.hints[-1])[0])
	await _frames(40)
	check(level.staging_puzzle.solved and not doors.test_bay.locked and not doors.bay_demo.locked and _game().case_info("labs").get("solved", false) and _game().current_todo() == Level4Labs.TASKS.todo_bay[1],
		"%s: released to staging, the bay's doors open, the case is solved, and the task is to cross the bay" % where)
	# A forgotten WHERE now puts every job back, but the doors stay open behind the crew.
	ui.run("UPDATE job_tickets SET stage = 'DESIGN';")
	await _frames(60)
	check(_stage(level.db, d.job) == "STAGING" and doors.test_bay.is_open and doors.design_materials.is_open, "%s: put back after that, tonight's job stays at staging and every lab door stays open" % where)
	level.player.global_position = level.to_global(Vector3(24, 0.1, -0.5))
	check(await _until(func(): return level.reached_demo, 120) and _game().current_todo() == level.TEXT.todo_login, "%s: in the demonstration room, the task is the log-in" % where)
	level.queue_free()
	await t.process_frame


## A client's writes in the labs: the host decides, and every machine opens the doors.
func test_coop() -> void:
	print("Co-op: the lab chain with a host and a client")
	_game().new_run(5)
	var worlds: Array = await t._coop_worlds(1)
	var machines: Array = await t._coop_load(worlds, "res://scenes/level_4.tscn")
	for l in machines:
		for id in ["easy_sql_update", "easy_sql_insert"]:
			l.get_node("Huddle").done[id] = true
	var host = machines[0]
	var client = machines[1]
	var d: Dictionary = client.labs
	var cui: TerminalUI = client.terminal_ui
	check(machines.all(func(l): return l.labs.job == d.job and l.labs.open_guard == d.open_guard), "both machines deal the same job and the same open guard")
	cui.terminal = client.maint
	cui.run("UPDATE breakers SET state = 'on' WHERE id = '%s'" % client.data.target)
	await _frames(20)
	cui.terminal = client.design_terminal
	cui.run("UPDATE job_tickets SET stage = 'CUT';")
	await _frames(20)
	var dump := "SELECT * FROM job_tickets ORDER BY id"
	check(host.db.run_silent(dump) == client.db.run_silent(dump) and machines.all(func(l): return l.room_doors.design_materials.locked), "a client's forgotten WHERE is put back on every machine")
	cui.run("UPDATE job_tickets SET stage = 'CUT' WHERE id = '%s';" % d.job)
	await _frames(40)
	check(machines.all(func(l): return l.release_puzzle.solved and l.room_doors.design_materials.is_open), "a client's release opens the cut shop's door on every machine")
	cui.terminal = client.cut_terminal
	cui.run("UPDATE machine_guards SET guard = 'closed' WHERE id = '%s';" % d.open_guard)
	await _frames(40)
	check(machines.all(func(l): return l.guard_puzzle.solved and l.room_doors.cut_assembly.is_open and l.guards[d.open_guard].position.y < 1.5), "a client's guard closes and the door to assembly opens on every machine")
	cui.terminal = client.assembly_terminal
	cui.run("UPDATE work_platforms SET bay = %d, raised = 1 WHERE id = '%s';" % [d.door_bay, d.platform])
	check(await _until(func(): return machines.all(func(l): return l.platform_puzzle.solved and l.work_platform.position.y > PlantFloor.PLATFORM_HIGH - 0.01), 900), "a client's platform travels and rises on every machine")
	cui.terminal = client.test_terminal
	cui.run("UPDATE job_tickets SET stage = 'STAGING' WHERE id = '%s';" % d.job)
	await _frames(40)
	check(machines.all(func(l): return l.staging_puzzle.solved and l.room_doors.test_bay.is_open and l.room_doors.bay_demo.is_open), "a client's release to staging opens the bay's doors on every machine")
	await t._coop_close(worlds)
