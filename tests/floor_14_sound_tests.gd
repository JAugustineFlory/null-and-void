extends RefCounted
## Floor 14's sound pass (agreed with the Sound thread 2026-12-18): the machines
## heard where they stand, the tape robot and the DAT deck, and floors you can hear
## (Player.SURFACE_LOUDNESS).

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: the sound pass")
	await test_sounds()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _kinds_at(node: Node) -> Array:
	return node.get_meta("sounds_played", []).map(func(s): return s.kind)


func test_sounds() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	t.root.get_node("Game").new_run(8)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	# The machines.
	var hums: Node = level.get_node_or_null("MachineSounds")
	var loops: Array = hums.get_children().filter(func(c): return c is AudioStreamPlayer3D) if hums else []
	var kinds := {}
	for l in loops:
		for k in ["server_hum", "supply_fan", "chiller", "ups_hum"]:
			if l.stream == Sfx.stream(k):
				kinds[k] = kinds.get(k, 0) + 1
	var racks: int = F.BANK_ROWS.size() + F.COMPUTE_ROWS.size() + F.SRB_ROWS.size() * F.SRB_COLUMNS.size()
	check(kinds.get("server_hum", 0) == racks, "the racks hum: one along each of Server Room A's rows, one to each of B's racks (%s)" % [kinds])
	check(kinds.get("supply_fan", 0) == 2, "air handlers 1 and 3 blow into the plant's supply header")
	check(kinds.get("chiller", 0) == 2, "both chillers drone")
	check(kinds.get("ups_hum", 0) == 5, "electrical's four UPS strings and its switchgear buzz")
	check(loops.all(func(l): return l.playing or not l.is_inside_tree()), "every machine sound runs from the start")
	var room_a := F.box(F.SERVER_ROOM_A, F.SERVER_ROOM_A_H)
	var room_b := F.box(F.SERVER_ROOM_B, F.ROOM_H)
	var plant := F.box(F.STAFF_ROOMS.cooling_plant[0], F.PLANT_H)
	var elec := F.box(F.STAFF_ROOMS.electrical[0], F.ROOM_H)
	check(loops.all(func(l): return room_a.has_point(l.position) or room_b.has_point(l.position) or plant.has_point(l.position) or elec.has_point(l.position)),
		"each one stands in its own machine room")
	# Floors you can hear.
	var bodies: Array = level.geo.find_children("*", "StaticBody3D", true, false)
	var noc_floor: Array = bodies.filter(func(b): return String(b.name).begins_with("Floor") and b.get_parent() == level.geo and F.NOC.has_point(Vector2(b.position.x, b.position.z)))
	check(not noc_floor.is_empty() and noc_floor.all(func(b): return SfxSteps.surface_of(b) == "carpet"), "the operations room's carpet is quiet underfoot")
	var steel: Array = bodies.filter(func(b): return String(b.name).begins_with("LoftDeck") or String(b.name).begins_with("AirHandler") or String(b.name).begins_with("ChwPipe"))
	check(steel.size() >= 3 and steel.all(func(b): return SfxSteps.surface_of(b) == "metal"), "the loft's deck and the plant's air handlers and pipes ring like steel")
	var others: Array = bodies.filter(func(b): return String(b.name).begins_with("Floor") and b.get_parent() == level.geo and not F.NOC.has_point(Vector2(b.position.x, b.position.z)))
	check(not others.is_empty() and others.all(func(b): return SfxSteps.surface_of(b) != "carpet"), "nowhere else on the floor is carpet")
	# The tape library's five working robots each make a swap now and then.
	var cabs: Array = level.tape_cabinets
	var timers: Array = cabs.map(func(c): return c.get_node_or_null("TapeSwaps"))
	check(cabs.size() == 5 and timers.all(func(tm): return tm != null and tm.wait_time >= F.TAPE_SWAP_EVERY.x and tm.wait_time <= F.TAPE_SWAP_EVERY.y),
		"each working tape robot swaps a tape every 20 to 60 seconds")
	check(timers.map(func(tm): return tm.wait_time).reduce(func(a, b): return a if is_equal_approx(a, b) else -1.0) == -1.0, "not all at once")
	timers[0].timeout.emit()
	check(_kinds_at(cabs[0]) == ["tape_robot"] and timers[0].wait_time >= F.TAPE_SWAP_EVERY.x, "a swap whirs and clacks, then it waits again")
	# The freed tape robot whirs through its swap; its hatch drops open with a clunk.
	var robot: TapeRobot = level.tape_robot
	robot.set_jammed(false, 0.95)
	var done := []
	robot.finished.connect(func(): done.append(true))
	for i in 600:
		await _frames(1)
		if not done.is_empty():
			break
	check(_kinds_at(robot.cabinet) == ["tape_robot", "clunk"], "the freed robot whirs through its swap, and its I/O hatch drops open with a clunk %s" % [_kinds_at(robot.cabinet)])
	# The DAT deck clicks as the tape goes in, and as it stops.
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	p.inventory.add("mercer_tape")
	var deck: Node = level._deck_tape.get_parent()
	level._on_mercer_tape_play(level.players.id_of(p))
	await _frames(2)
	var hiss: Array = deck.get_children().filter(func(c): return c is AudioStreamPlayer3D and c.stream == Sfx.stream("tape_hiss"))
	check(_kinds_at(deck) == ["click"] and hiss.size() == 1, "the deck clicks as the tape goes in, and the tape hisses under him")
	level._return_mercer_tape()
	await _frames(2)
	hiss = deck.get_children().filter(func(c): return c is AudioStreamPlayer3D and c.stream == Sfx.stream("tape_hiss"))
	check(_kinds_at(deck) == ["click", "click"] and hiss.is_empty(), "it clicks again as it stops, and the hiss stops")
	level.free()
	await _frames(2)
