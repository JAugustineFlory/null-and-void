extends RefCounted
## Floor 14's spare console (F1): a NOC seat's terminal, switched off with its
## keyboard and power cord gone, found at seeded spots round the floor. Once it's
## put together it's a second screen on Server Room A's session: the same puzzles,
## waiting for Rourke's escort the same way. Also the stepped-out rooms.

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: the spare console (F1)")
	await test_spots()
	await test_console()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Every seeded spot has a surface under it and room for its gear: nothing solid
## where it lies, on any run.
func test_spots() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	t.root.get_node("Game").new_run(3)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var mine: Array[RID] = [level.spare_keyboard.get_rid(), level.spare_cord.get_rid(), level.player.get_rid()]
	var bad := []
	for list in [[F.SPARE_KEYBOARDS, "keyboard"], [F.SPARE_CORDS, "power_cord"]]:
		var size: Vector3 = GearPickup.SIZES[list[1]]
		for s in list[0]:
			var pos: Vector3 = s[0]
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = size - Vector3(0.01, 0.01, 0.01)
			q.shape = box
			q.transform = level.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(s[1])), pos + Vector3(0, size.y / 2.0 + 0.003, 0))
			q.exclude = mine
			var hits: Array = space.intersect_shape(q, 8)
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(pos + Vector3(0, 0.05, 0)), level.to_global(pos - Vector3(0, 0.05, 0)), 0xFFFFFFFF, mine))
			if not hits.is_empty() or under.is_empty() or absf(level.to_local(under.position).y - pos.y) > 0.015:
				bad.append("%s %s (%s)" % [list[1], pos, hits.map(func(h): return str(h.collider.name))])
	check(bad.is_empty(), "every seeded spot for the spare console's keyboard and cord lies on a surface with room for it (%s)" % [bad])
	var where := [level.spare_keyboard.position, level.spare_cord.position]
	check(F.SPARE_KEYBOARDS.any(func(s): return s[0].is_equal_approx(where[0])) and F.SPARE_CORDS.any(func(s): return s[0].is_equal_approx(where[1])),
		"this run's keyboard and cord lie at one of their spots")
	# The largest of the crew can stand beside each one, and reach it from there.
	var p: Player = level.player
	p.body = CrewBody.largest()
	var unreachable := []
	for list in [F.SPARE_KEYBOARDS, F.SPARE_CORDS]:
		for s in list:
			var pos: Vector3 = s[0]
			var ok := false
			for i in 24:
				var dir := Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0))
				for d in [0.55, 0.75, 0.95]:
					var feet: Vector3 = Vector3(pos.x, 0.02, pos.z) + dir * d
					if not p._fits(level.to_global(feet), p.body.stand):
						continue
					var eye: Vector3 = feet + Vector3.UP * minf(1.5, p.body.stand - 0.2)
					var seen := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(eye), level.to_global(pos + Vector3(0, 0.03, 0)), 0xFFFFFFFF, mine))
					if seen.is_empty() and pos.y <= 1.5:
						ok = true
						break
				if ok:
					break
			if not ok:
				unreachable.append(pos)
	check(unreachable.is_empty(), "the largest of the crew can stand beside every spot and reach it (%s)" % [unreachable])
	# Over many runs, every spot gets used.
	var game: Node = t.root.get_node("Game")
	var seen_kb := {}
	var seen_cord := {}
	for seed in 60:
		game.new_run(seed + 1)
		seen_kb[KitPiece.seeded("f14_keyboard", F.SPARE_KEYBOARDS.size())] = true
		seen_cord[KitPiece.seeded("f14_power_cord", F.SPARE_CORDS.size())] = true
	check(seen_kb.size() == F.SPARE_KEYBOARDS.size() and seen_cord.size() == F.SPARE_CORDS.size(), "the run's seed picks the spots: over 60 runs every one of them is used")
	var spots: Array = level.find_children("IdleSpot_14_*", "", true, false)
	check(spots.size() == F.STEPPED_OUT.size(), "the night staff's stepped-out rooms are marked for the crew's idle lines (%d)" % spots.size())
	level.free()


## Put together, switched on, and waiting for Rourke like Server Room A's.
func test_console() -> void:
	t.root.get_node("Game").new_run(9)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var spare: Terminal = level.spare
	var rig: TerminalRig = level.spare_rig
	check(rig.missing.has("keyboard") and rig.missing.has("power_cord") and rig.missing.has("power") and not rig.lit(),
		"the NOC's spare console is dark: no keyboard, no power cord, switched off")
	check(spare.puzzles == level.terminal.puzzles and spare.blanks == level.terminal.blanks and spare.locked,
		"it carries Server Room A's puzzles (the same ones) and waits for Rourke's escort as that one does")
	for part in ["keyboard", "power_cord", "power"]:
		rig._fix(part, 1)
	var up: bool = await t._until(func(): return rig.is_assembled, 6.0)
	check(up and spare.locked, "put together, it boots, and still waits for his session")
	level._on_asked()
	await t._until(func(): return not level.terminal.locked, 20.0)
	check(not level.terminal.locked and not spare.locked, "once he's asked, both screens take queries")
	# Found at the spare, SYSOP answers there; found at Server Room A's, there.
	var stuck: Dictionary = level.db.execute(level.stuck_doors_puzzle.solution_sql)
	var a_was: int = level.terminal.transcript.size()
	spare.on_query(level.stuck_doors_puzzle.solution_sql, stuck, level.terminal_ui)
	await _frames(3)
	var at_spare: bool = spare.transcript.any(func(l): return l.contains("the three on the shift log share one zone")) and level.terminal.transcript.size() == a_was
	check(level.stuck_listed and at_spare and level.screen == spare, "a query that finds the stuck doors at the spare gets SYSOP's answer on the spare's screen, not Server Room A's")
	var count: Dictionary = level.db.execute(level.count_all.solution_sql)
	level.terminal.on_query(level.count_all.solution_sql, count, level.terminal_ui)
	await _frames(3)
	check(level.screen == level.terminal and level.terminal.transcript.any(func(l): return l.contains("healthy ones too")), "back at Server Room A's terminal, its answers come up there")
	level.free()
