extends RefCounted
## Floor G's spare terminal (S4): the clerk's screen on Facilities' counter, with
## no keyboard and no power cord the first night. Found, plugged in and switched
## on, it's a second front desk: the same cases, one hint ladder, and SYSOP
## answers on the screen that asked. Dark until Rourke has turned the front desk's
## screen to the crew. The same pieces worked by a client in co-op.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the spare terminal")
	test_seeds()
	await test_first_night()
	await test_second_desk()
	await test_coop()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _plain(lines: Array) -> Array:
	return lines.map(func(l): return TerminalUI._plain(l))


func _says(term: Terminal, text: String) -> bool:
	return _plain(term.transcript).any(func(l: String): return l.contains(text))


## Level 0 with its player out of the van, as the largest of the crew, hands empty.
func _level(run_seed: int) -> Node:
	_game().new_run(run_seed)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.inventory = Inventory.new()
	t._lower_chapters_read([level])
	return level


## Stand `p` at `at` (level space), looking along -Z turned by `yaw`.
func _stand(level: Node3D, p: Player, at: Vector3, yaw: float = 0.0) -> void:
	p.global_position = level.to_global(Vector3(at.x, 0.05, at.z))
	p.rotation.y = yaw
	p.velocity = Vector3.ZERO
	await _frames(6)


## Across runs each part turns up in every one of its places, and not always as
## the same pair.
func test_seeds() -> void:
	var keys := {}
	var cords := {}
	var pairs := {}
	for s in range(1, 61):
		_game().new_run(s)
		var k: int = KitPiece.seeded("g_keyboard", GroundFloor.SPARE_KEYBOARDS.size())
		var c: int = KitPiece.seeded("g_power_cord", GroundFloor.SPARE_CORDS.size())
		keys[k] = true
		cords[c] = true
		pairs[[k, c]] = true
	check(keys.size() == GroundFloor.SPARE_KEYBOARDS.size() and cords.size() == GroundFloor.SPARE_CORDS.size() and pairs.size() >= 9,
		"over 60 runs the keyboard turns up in each of its %d places and the cord in each of its %d (%d different pairs)" % [keys.size(), cords.size(), pairs.size()])


## Alone, as the largest of the crew: where it stands, what it says while it's
## dead, both parts found and fitted, and when it will switch on.
func test_first_night() -> void:
	var level = await _level(6)
	var p: Player = level.player
	var spare: Terminal = level.spare_terminal
	var rig: TerminalRig = level.spare_rig
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var under := func(at: Vector3, skip: Array) -> Dictionary:  # what's under a point (level space)
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(at + Vector3(0, 0.25, 0)), level.to_global(at + Vector3(0, -0.4, 0)), 0xFFFFFFFF, skip))

	# Where it stands.
	var at: Vector3 = level.to_local(spare.global_position)
	var on: Dictionary = under.call(at, [spare.get_rid()])
	var on_counter: bool = not on.is_empty() and str(on.collider.name) == "FacilitiesCounter" and absf(level.to_local(on.position).y - at.y) < 0.03
	var faces: Vector3 = spare.global_basis.z  # the screen's side
	var stand: Vector3 = level.to_local(spare.stand_point.global_position)
	var room := GroundFloor.FACILITIES
	check(on_counter and room.has_point(Vector2(at.x, at.z)) and faces.dot(level.global_basis * Vector3(0, 0, -1)) > 0.99,
		"the spare terminal stands on Facilities' counter, its screen to the staff side (at %s, on %s)" % [at, on.get("collider", null)])
	check(stand.z < GroundFloor.FACILITIES_COUNTER.z - GroundFloor.FACILITIES_COUNTER_DEEP / 2.0 and p._fits(level.to_global(Vector3(stand.x, 0.02, stand.z)), p.body.stand),
		"and the largest of the crew has room to stand at it, behind the counter (%s)" % stand)
	var dead: Array = level.find_children("CRT*", "Node3D", true, false).filter(func(n: Node3D): return not spare.is_ancestor_of(n) and n.global_position.distance_to(spare.global_position) < 0.6)
	check(dead.is_empty() and level.doors["FACILITIES"].locked, "it is the counter's only screen, and Facilities' door is still locked")

	# Dead: no keyboard, no cord, no light. Its front says nothing yet.
	var glow: Array = spare.get_children().filter(func(c): return c is OmniLight3D)
	var kb: RigPart = rig.parts["keyboard"]
	var socket: RigPart = rig.parts["power_cord"]
	await _stand(level, p, Vector3(stand.x, 0, stand.z), PI)
	check(not rig.lit() and not spare.screen.glass.visible and not spare.screen.keyboard.visible and glow.all(func(l): return not l.visible) and not spare.enabled,
		"the first night its screen is dark and there's no keyboard on the counter")
	check(spare.get_prompt(p) == "" and kb.get_prompt(p) == KitWords.say("no_keyboard") and socket.get_prompt(p) == KitWords.say("no_cord"),
		"its front says nothing; the empty place says \"%s\", the socket \"%s\"" % [kb.get_prompt(p), socket.get_prompt(p)])

	# Every place a part can lie: on something, clear of everything else, in a room
	# the crew can get into the first night.
	var open_rooms := [GroundFloor.IT_CLOSET, GroundFloor.BUILDING_SERVICES, GroundFloor.RECEIVING, GroundFloor.DOCK_BAY, GroundFloor.MAILROOM]
	var bad: Array = []
	for pair in [["keyboard", GroundFloor.SPARE_KEYBOARDS], ["power_cord", GroundFloor.SPARE_CORDS]]:
		var size: Vector3 = GearPickup.SIZES[pair[0]]
		for spot in pair[1]:
			var where: Vector3 = spot[0]
			var hit: Dictionary = under.call(where, [level.spare_keyboard.get_rid(), level.spare_cord.get_rid()])
			var rests: bool = not hit.is_empty() and absf(level.to_local(hit.position).y - where.y) < 0.04
			var box := BoxShape3D.new()
			box.size = size - Vector3(0.02, 0.02, 0.02)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = box
			q.transform = level.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(spot[1])), where + Vector3(0, size.y / 2.0 + 0.02, 0))
			q.exclude = [level.spare_keyboard.get_rid(), level.spare_cord.get_rid()]
			var clear: bool = space.intersect_shape(q, 4).is_empty()
			var inside: bool = open_rooms.any(func(r: Rect2): return r.grow(-0.2).has_point(Vector2(where.x, where.z)))
			if not (rests and clear and inside):
				bad.append("%s at %s (rests %s, clear %s, in an open room %s)" % [pair[0], where, rests, clear, inside])
	check(bad.is_empty(), "every place the keyboard or the cord can lie is on something, clear, and in a room the crew can reach (%s)" % [bad])
	# A cord on the racking's top deck lies back from its edge: hands still catch
	# the edge right where it is.
	var deck_spot: Array = GroundFloor.SPARE_CORDS[1]
	var extra: GearPickup = null
	if level.to_local(level.spare_cord.global_position).distance_to(deck_spot[0]) > 0.01:
		extra = GearPickup.make(level, "power_cord", deck_spot[0], deck_spot[1])
	p.global_position = level.to_global(Vector3(GroundFloor.RACKING.end.x + p.body.radius + 0.12, 0.02, deck_spot[0].z))
	p.velocity = Vector3.ZERO
	await _frames(4)
	var catch: Dictionary = p._ledge_probe(level.global_basis * Vector3.LEFT)
	check(not catch.is_empty() and absf(level.to_local(Vector3(0, catch.top, 0)).y - GroundFloor.RACK_DECKS[1]) < 0.03,
		"with the cord on the racking's top deck, the largest of the crew still catches the deck's edge right in front of it")
	if extra:
		extra.queue_free()
		await _frames(2)
	check(not GroundFloor.LOCKED.has("IT-CLOSET") and not GroundFloor.LOCKED.has("RECEIVING") and GroundFloor.LOCKED.has("BUILDING-SERVICES"),
		"the IT closet and receiving open by their doors; Building Services is the ducts' or the cable run's")

	# This run's two, picked up.
	var key_at: Vector3 = level.to_local(level.spare_keyboard.global_position)
	var cord_at: Vector3 = level.to_local(level.spare_cord.global_position)
	check(GroundFloor.SPARE_KEYBOARDS.any(func(s): return s[0].distance_to(key_at) < 0.01) and GroundFloor.SPARE_CORDS.any(func(s): return s[0].distance_to(cord_at) < 0.01),
		"this run's keyboard and cord lie in one of their places each (%s, %s)" % [key_at, cord_at])
	var key_says: String = level.spare_keyboard.get_prompt(p)
	level.spare_keyboard.interact(p)
	level.spare_cord.interact(p)
	await _frames(5)
	check(key_says == "[E] " + KitWords.say("pick_up", [KitWords.item("keyboard")]) and p.inventory.has("keyboard") and p.inventory.has("power_cord") and level.spare_keyboard.taken and level.spare_cord.taken,
		"both are picked up like any gear (\"%s\")" % key_says)

	# Fitted before the session is open: it takes them, and stays dark.
	var fit_says: String = kb.get_prompt(p)
	kb.interact(p)
	socket.interact(p)
	await _frames(5)
	check(fit_says == "[E] " + KitWords.say("fit_keyboard") and rig.missing == ["power"] and spare.screen.keyboard.visible and not p.inventory.has("keyboard") and not p.inventory.has("power_cord"),
		"the keyboard and the cord plug in, and leave your hands (\"%s\")" % fit_says)
	spare.interact(p)
	await _frames(5)
	check(spare.get_prompt(p) == "" and not rig.lit() and rig.missing == ["power"], "but before Rourke has turned the front desk's screen to the crew, its power button does nothing")

	# The session's open: now it switches on, warms up and boots.
	level._turn_monitor()
	await _frames(2)
	var power_says: String = spare.get_prompt(p)
	spare.interact(p)
	await _frames(3)
	var warming: bool = rig.lit() and rig.booting and spare.get_prompt(p) == ""
	var up: bool = await t._until(func(): return rig.is_assembled, 6.0)
	var shown: Array = _plain(spare.transcript)
	check(power_says == "[E] " + KitWords.say("power_on") and warming and up and spare.screen.glass.visible and glow.all(func(l): return l.visible),
		"once he has, \"%s\" brings it on: the tube warms up, then it boots" % power_says)
	check(shown == _plain(spare.boot_lines) and shown[0].ends_with("FACILITIES") and shown[1].contains("FRONT DESK") and shown.size() == _plain(level.desk_terminal.boot_lines).size(),
		"its boot screen is the front desk's, under its own name (%s)" % [shown.slice(0, 2)])
	check(shown.has("Scans go in the table named on the ScanRight card, on the front desk."),
		"its ScanRight line reads as Augustine settled it, sending the crew to the front desk's card")
	check(spare.get_prompt(p).contains("Use terminal") and spare.puzzles == level.desk_terminal.puzzles and spare.blanks == level.desk_terminal.blanks,
		"and then it's a terminal like the front desk's, with the same cases behind it")
	level.queue_free()
	await t.process_frame


## The spare as a second front desk: the case moves on from either screen, the
## hint ladder is one, and SYSOP answers where it was asked.
func test_second_desk() -> void:
	print("Floor G: the spare terminal as a second front desk")
	var level = await _level(6)
	var p: Player = level.player
	var spare: Terminal = level.spare_terminal
	var desk: Terminal = level.desk_terminal
	var ui: TerminalUI = level.terminal_ui
	var game := _game()
	# Switched on (the parts fitted by hand here; test_first_night finds them).
	desk.enabled = true
	level._turn_monitor()
	for part in ["keyboard", "power_cord", "power"]:
		level.spare_rig._fix(part, 1)
	check(await t._until(func(): return level.spare_rig.is_assembled, 6.0), "the spare is on")
	check(level.MEMO_PEEK_STEPS[0].text == "Run it at a terminal" and level.ORDER_STEPS[0].text == "Run it at a terminal" and level.OBJ_MEMO.ends_with("on a terminal"),
		"the memo's steps say \"a terminal\", not the front desk's")

	# A blank typed literally: the same answer, on the spare.
	ui.terminal = spare
	ui.run("SELECT * FROM table_name;")
	await _frames(3)
	check(_plain(spare.transcript)[-1].contains("table_name is a blank. the real name is handwritten on the ScanRight card.") and not _says(desk, "table_name is a blank"),
		"a blank typed as it is gets SYSOP's answer on the spare, not at the front desk")

	# One hint ladder: the spot hint from either screen, then the next rung wherever it's asked.
	var first_spare: String = spare.next_hint()
	var first_desk: String = desk.next_hint()
	game.collect_piece("memo", "table", "test")
	var rung_a: String = spare.next_hint()
	var rung_b: String = desk.next_hint()
	check(first_spare == level.SPOT_CARD and first_desk == level.SPOT_CARD and spare.hint_case() == "memo" and desk.hint_case() == "memo",
		".hint follows the case at either screen, and still sends you to the front desk's card first")
	check(rung_a == level.peek_puzzle.hints[0] and rung_b == level.peek_puzzle.hints[1], "the two screens share one hint ladder: the next rung comes wherever it's asked")
	ui.run(".hint")
	await _frames(2)
	check(spare.transcript_kinds[-1] == "hint" and _plain(spare.transcript)[-1].begins_with("[SYSOP]: ") and not desk.transcript_kinds.has("hint"), "a .hint typed at the spare is answered on the spare, by SYSOP")

	# The peek, from the spare: the case moves on for the crew, and the nudge comes here.
	ui.run("SELECT * FROM memo_fragments;")
	check(level.peek_puzzle.solved and await t._until(func(): return _says(spare, "add ORDER BY"), 8.0) and not _says(desk, "add ORDER BY") and game.case_info("memo").get("solved", false),
		"the memo peeked at from the spare solves its case, and SYSOP's nudge toward ORDER BY comes on the spare")
	ui.run("SELECT * FROM memo_fragments ORDER BY piece_no DESC;")
	await _frames(3)
	ui.run("SELECT * FROM memo_fragments ORDER BY scanned_at;")
	await _frames(3)
	check(_says(spare, "memo backwards") and _says(spare, TerminalUI._plain(level.MEMO_BY_SCAN)) and not _says(desk, "memo backwards") and not level.memo_puzzle.solved,
		"the tempting wrong sorts get their answers on the spare too")
	# Rourke waits for both screens to be left before he speaks.
	var me: int = t.root.multiplayer.get_unique_id()
	var left := [false]
	spare.seated.append(me)
	var wait := func():
		await level._crew_off_desk_terminal()
		left[0] = true
	wait.call()
	await t.create_timer(0.8).timeout
	var waits: bool = not left[0]
	spare.seated.erase(me)
	check(waits and await t._until(func(): return left[0], 2.0), "Rourke waits while someone is still at the spare, as he does for the front desk")
	# Then the memo, from the front desk: either screen carries the case on.
	ui.terminal = desk
	ui.run("SELECT * FROM memo_fragments ORDER BY piece_no;")
	check(level.memo_puzzle.solved and game.case_info("memo_order").get("solved", false), "and the memo is put straight from the front desk: the two take turns on one case")
	check(game.case_info("memo").get("terminal", "x") == "" and game.case_info("memo_order").get("terminal", "x") == "" and NotebookPages.QUERY_READY % "terminal" == "That's the whole query. Type it at the terminal exactly as it reads here.",
		"the memo's two case pages end \"Type it at the terminal exactly as it reads here.\": no page names one screen")
	# He asks who called: SYSOP's opening lines for it come up on both screens.
	level._ask_caller()
	await _frames(3)
	check(_says(desk, "the phone list is wide") and _says(spare, "the phone list is wide") and _says(spare, ".schema"), "when Rourke asks who called, SYSOP's lines for the case come up on both screens")

	# The caller's row listed at the spare: "there it is" comes there.
	ui.terminal = spare
	ui.run("SELECT name, extension FROM staff_directory;")
	await _frames(3)
	check(level.caller_listed and _says(spare, "there it is") and not _says(desk, "there it is"), "the directory listed at the spare gets its \"there it is\" on the spare")
	# A wrong row noted by someone at the spare: SYSOP says why there.
	spare.seated.append(me)
	level.case_missed("caller", me, "9999")
	await _frames(3)
	spare.seated.erase(me)
	check(_says(spare, "that's ext. 9999's row") and not _says(desk, "that's ext. 9999's row"), "and a wrong row noted from the spare is answered on the spare")
	ui.run("SELECT * FROM visitors ORDER BY signed_in DESC LIMIT 1;")
	await _frames(3)
	check(_says(spare, "one row further down") and not _says(desk, "one row further down"), "the visitor log cut to one row gets its answer on the spare")
	check(not _plain(spare.transcript).any(func(l: String): return l.strip_edges().begins_with("WARDEN:")), "no tips from WARDEN on the spare either")
	# Carried upstairs, the parts would be left behind (here they're fitted: nothing to leave).
	p.inventory.add("keyboard")
	p.inventory.add("power_cord")
	GroundFloor.leave_spare_parts(p.inventory)
	check(not p.inventory.has("keyboard") and not p.inventory.has("power_cord"), "a keyboard or a cord still in someone's hands stays on the ground floor")
	level.queue_free()
	await t.process_frame

	# Switched on late, with the caller's case already open: SYSOP's lines for it
	# come up after the boot screen.
	level = await _level(7)
	level.desk_terminal.enabled = true
	level._turn_monitor()
	level._ask_caller()
	await _frames(3)
	var quiet: bool = not _says(level.spare_terminal, "the phone list is wide") and level.spare_terminal.transcript.is_empty()
	for part in ["keyboard", "power_cord", "power"]:
		level.spare_rig._fix(part, 1)
	var up: bool = await t._until(func(): return level.spare_rig.is_assembled, 6.0)
	var lines: Array = _plain(level.spare_terminal.transcript)
	check(quiet and up and lines.slice(0, 10) == _plain(level.spare_terminal.boot_lines) and lines.size() == 14 and lines[11].contains("the phone list is wide"),
		"switched on after Rourke has asked, the spare boots and then says what SYSOP said at the front desk (%d lines)" % lines.size())
	level.queue_free()
	await t.process_frame


## A client finds, fits and switches on; every machine sees it, and a query from
## the client's spare moves the case on for everyone.
func test_coop() -> void:
	print("Floor G: the spare terminal in co-op")
	_game().new_run(6)
	var worlds: Array = await t._coop_worlds(1)
	var levels: Array = await t._coop_load(worlds, "res://scenes/level_0.tscn")
	t._lower_chapters_read(levels)
	await t._out_of_van(levels)
	var host = levels[0]
	var client = levels[1]
	var cp: Player = client.player
	for l in levels:
		l.player.local_control = false
		l.player.velocity = Vector3.ZERO
	var same: bool = host.spare_keyboard.position.is_equal_approx(client.spare_keyboard.position) and host.spare_cord.position.is_equal_approx(client.spare_cord.position)
	client.spare_keyboard.interact(cp)
	client.spare_cord.interact(cp)
	await _frames(20)
	check(same and levels.all(func(l): return l.spare_keyboard.taken and l.spare_cord.taken) and cp.inventory.has("keyboard") and cp.inventory.has("power_cord"),
		"the parts lie in the same places on every machine; a client takes them, and they're gone for everyone")
	client.spare_rig.parts["keyboard"].interact(cp)
	client.spare_rig.parts["power_cord"].interact(cp)
	await _frames(20)
	client.spare_terminal.interact(cp)
	await _frames(20)
	check(levels.all(func(l): return l.spare_rig.missing == ["power"] and not l.spare_rig.lit()) and not cp.inventory.has("keyboard"),
		"the client plugs both in on every machine, and the power button still does nothing for anyone")
	for l in levels:
		l.desk_terminal.enabled = true
		l._turn_monitor()
	client.spare_terminal.interact(cp)
	check(await t._until(func(): return levels.all(func(l): return l.spare_rig.is_assembled), 8.0) and host.spare_terminal.transcript == client.spare_terminal.transcript and not host.spare_terminal.transcript.is_empty(),
		"once the desk's been turned the client switches it on, and it boots the same on every machine")
	client.terminal_ui.terminal = client.spare_terminal
	client.terminal_ui.run("SELECT * FROM memo_fragments;")
	check(await t._until(func(): return levels.all(func(l): return l.peek_puzzle.solved and _says(l.spare_terminal, "add ORDER BY")), 8.0) and levels.all(func(l): return not _says(l.desk_terminal, "add ORDER BY") and _says(l.spare_terminal, "SELECT * FROM memo_fragments")),
		"the client's query at the spare solves the peek for everyone, and SYSOP's nudge shows on every copy of the spare, not the front desk")
	for l in levels:
		l.player.local_control = true
	await t._coop_close(worlds)


## Level 4's ground floor: the same counter and the same terminal on it, off for the
## night, its parts where this run hid them (what it is once it's on, and what the
## first night leaves of it, is tests/ground_carry_tests.gd's).
func test_way_out() -> void:
	print("Floor G: the spare terminal on the way out")
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var at: Vector3 = level.g_root.to_global(GroundFloor.SPARE_TERMINAL)
	var screens: Array = level.find_children("CRT*", "Node3D", true, false).filter(func(n: Node3D): return n.global_position.distance_to(at) < 0.1)
	var terminals: Array = level.find_children("*", "", true, false).filter(func(n): return n is Terminal and n.global_position.distance_to(at) < 1.0)
	check(screens.size() <= 1 and terminals == [level.g_spare] and not level.g_spare_rig.lit() and level.g_spare.get_prompt(level.player) != "[E] Use terminal",
		"on the way out the spare terminal stands on the counter, dark, and no dead screen stands in it (%d)" % screens.size())
	var key_at: Vector3 = level.g_root.to_local(level.g_spare_keyboard.global_position)
	var cord_at: Vector3 = level.g_root.to_local(level.g_spare_cord.global_position)
	check(GroundFloor.SPARE_KEYBOARDS.any(func(s): return s[0].distance_to(key_at) < 0.01) and GroundFloor.SPARE_CORDS.any(func(s): return s[0].distance_to(cord_at) < 0.01),
		"its keyboard and cord lie in one of their places each, as on the first night (%s, %s)" % [key_at, cord_at])
	level.queue_free()
	await t.process_frame
