extends RefCounted
## Floor 18's Y6: the records workroom's spare terminal. It's dark for the night,
## with no keyboard and no power cord; each is at a spot picked by the run's seed
## (processing, the break room, the archivist's office, and for the cord the
## legal-hold cage too). Put together, it's a second screen on the records desk's
## stations under the same policy, and SYSOP answers on whichever screen asked.

const F := preload("res://scripts/world/archive_floor.gd")

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: the workroom terminal (Y6)")
	test_seeds()
	await test_spots()
	await test_terminal()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _level(seed: int) -> Node3D:
	t.root.get_node("Game").new_run(seed)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	return level


## Over many runs, every spot gets used, and the cord is in the cage on some.
func test_seeds() -> void:
	var game: Node = t.root.get_node("Game")
	var seen_kb := {}
	var seen_cord := {}
	for seed in 60:
		game.new_run(seed + 1)
		seen_kb[KitPiece.seeded("f18_keyboard", F.WORK_KEYBOARDS.size())] = true
		seen_cord[KitPiece.seeded("f18_power_cord", F.WORK_CORDS.size())] = true
	check(seen_kb.size() == F.WORK_KEYBOARDS.size() and seen_cord.size() == F.WORK_CORDS.size(),
		"the run's seed picks the workroom terminal's keyboard and cord spots: over 60 runs every one of them is used")
	var rooms := {}
	for list in [F.WORK_KEYBOARDS, F.WORK_CORDS]:
		for s in list:
			var at: Vector3 = s[0]
			for k in F.STAFF_ROOMS:
				if F.STAFF_ROOMS[k][0].has_point(Vector2(at.x, at.z)):
					rooms[k] = rooms.get(k, 0) + 1
	check(rooms.get("processing", 0) == 2 and rooms.get("break_room", 0) == 2 and rooms.get("archivist", 0) == 2 and rooms.get("legal_hold", 0) == 1,
		"its keyboard and cord are looked for in processing, the break room and the archivist's office, and the cord may be in the legal-hold cage (%s)" % [rooms])
	var cage: Vector3 = F.WORK_CORDS[3][0]
	check(cage.x > F.staff_piece("legal_hold", "LegalCage")[0].x, "the legal-hold spot is inside the cage")


## Every seeded spot has a surface under it and room for its gear, and the largest
## of the crew can stand beside it and reach it.
func test_spots() -> void:
	var level := await _level(3)
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var mine: Array[RID] = [level.work_keyboard.get_rid(), level.work_cord.get_rid(), level.player.get_rid()]
	var bad := []
	for list in [[F.WORK_KEYBOARDS, "keyboard"], [F.WORK_CORDS, "power_cord"]]:
		var size: Vector3 = GearPickup.SIZES[list[1]]
		for s in list[0]:
			var pos: Vector3 = s[0]
			var q := PhysicsShapeQueryParameters3D.new()
			var box := BoxShape3D.new()
			box.size = size - Vector3(0.01, 0.01, 0.01)
			q.shape = box
			q.transform = level.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(s[1])), pos + Vector3(0, size.y / 2.0 + 0.003, 0))
			q.exclude = mine
			q.collision_mask = 1
			var hits: Array = space.intersect_shape(q, 8)
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(pos + Vector3(0, 0.05, 0)), level.to_global(pos - Vector3(0, 0.05, 0)), 1, mine))
			if not hits.is_empty() or under.is_empty() or absf(level.to_local(under.position).y - pos.y) > 0.015:
				bad.append("%s %s (%s)" % [list[1], pos, hits.map(func(h): return str(h.collider.name))])
	check(bad.is_empty(), "every seeded spot for the workroom terminal's keyboard and cord lies on a surface with room for it (%s)" % [bad])
	var where := [level.work_keyboard.position, level.work_cord.position]
	check(F.WORK_KEYBOARDS.any(func(s): return s[0].is_equal_approx(where[0])) and F.WORK_CORDS.any(func(s): return s[0].is_equal_approx(where[1])),
		"this run's keyboard and cord lie at one of their spots")
	var p: Player = level.player
	p.body = CrewBody.largest()
	var unreachable := []
	for list in [F.WORK_KEYBOARDS, F.WORK_CORDS]:
		for s in list:
			var pos: Vector3 = s[0]
			var ok := false
			for i in 24:
				var dir := Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0))
				for d in [0.55, 0.75, 0.95]:
					var at: Vector3 = Vector3(pos.x, 0, pos.z) + dir * d
					var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(at + Vector3.UP * (pos.y + 0.3)), level.to_global(at + Vector3.DOWN * 0.5), 1, mine))
					if ground.is_empty():
						continue
					var gy: float = level.to_local(ground.position).y
					if gy > 0.05 and absf(gy - pos.y) > 0.02:
						continue
					var feet: Vector3 = at + Vector3.UP * (gy + 0.02)
					if not p._fits(level.to_global(feet), p.body.stand):
						continue
					var eye: Vector3 = feet + Vector3.UP * minf(1.5, p.body.stand - 0.2)
					var seen := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(eye), level.to_global(pos + Vector3(0, 0.03, 0)), 1, mine))
					if seen.is_empty() and pos.y - feet.y <= 1.5:
						ok = true
						break
				if ok:
					break
			if not ok:
				unreachable.append(pos)
	check(unreachable.is_empty(), "the largest of the crew can stand beside every spot and reach it (%s)" % [unreachable])
	level.free()


## Dark until it's put together; then the desk's stations, under the policy, with
## SYSOP's lines on the screen that asked; and its parts stay on 18.
func test_terminal() -> void:
	var level := await _level(9)
	var work: Terminal = level.work
	var desk: Terminal = level.desk
	var rig: TerminalRig = level.work_rig
	var at: Vector3 = level.to_local(work.global_position)
	var face: Vector3 = (level.global_transform.basis.inverse() * work.global_transform.basis.z).normalized()
	var stand: Vector3 = level.to_local(work.stand_point.global_position)
	var room: Rect2 = F.STAFF_ROOMS["workroom"][0]
	check(room.has_point(Vector2(at.x, at.z)) and room.has_point(Vector2(stand.x, stand.z)) and face.dot(Vector3.RIGHT) > 0.99,
		"the spare terminal is in the records workroom, its screen toward the folding chairs (%s, faces %s)" % [at, face])
	check(work.terminal_name == "WORKROOM", "its title bar reads WORKROOM, the room's own sign (W1)")
	# The largest of the crew stands up to the table in front of it, within reach.
	var p: Player = level.player
	p.body = CrewBody.largest()
	var table: Array = F.staff_piece("workroom", "WorkTable", 1)
	var feet := Vector3(table[0].x + table[1].x / 2.0 + p.body.radius + 0.02, 0.02, at.z)
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = p.body.radius
	shape.height = p.body.stand - 0.1
	q.shape = shape
	q.collision_mask = 1
	q.exclude = [p.get_rid()]
	q.transform = Transform3D(Basis(), level.to_global(feet + Vector3.UP * (p.body.stand / 2.0 + 0.05)))
	check(level.get_world_3d().direct_space_state.intersect_shape(q, 4).is_empty() and feet.distance_to(Vector3(at.x, 0, at.z)) < 1.2,
		"the largest of the crew stands up to the table in front of it, within reach (%s)" % feet)
	check(rig.missing.has("keyboard") and rig.missing.has("power_cord") and rig.missing.has("power") and not rig.lit(),
		"the workroom terminal is dark: no keyboard, no power cord, switched off")
	check(work.puzzles == desk.puzzles and work.policy and work.boot_lines == desk.boot_lines,
		"it's the records desk's system: the same stations, the same policy, the same boot lines")
	for part in ["keyboard", "power_cord", "power"]:
		rig._fix(part, 1)
	var up: bool = await t._until(func(): return rig.is_assembled, 6.0)
	check(up, "put together and switched on, it boots")
	# SYSOP's first tip comes up where the crew asked: here, not at the desk.
	var desk_was: int = desk.transcript.size()
	var sql := "SELECT COUNT(*) FROM retrieval_slips"
	work.on_query(sql, level.db.execute(sql), level.terminal_ui)
	await _frames(3)
	var first: String = level.TEXT.tip_first.substr(0, 24)
	check(level.screen == work and work.transcript.any(func(l): return l.contains(first)) and desk.transcript.size() == desk_was,
		"a query at the workroom terminal gets SYSOP's answer on its own screen, not the desk's")
	var bad := "SELEC name FROM departments"
	desk.on_query(bad, level.db.execute(bad), level.terminal_ui)
	await _frames(3)
	var err: String = level.TEXT.tip_error.substr(0, 24)
	check(level.screen == desk and desk.transcript.any(func(l): return l.contains(err)) and not work.transcript.any(func(l): return l.contains(err)),
		"back at the records desk, SYSOP's next line comes up there")
	# A station solved at the workroom counts for the floor, and both screens keep one order.
	var depts: Puzzle = level.depts_puzzle
	work.on_query(depts.solution_sql, level.db.execute(depts.solution_sql), level.terminal_ui)
	await t._until(func(): return depts.solved, 4.0)
	check(depts.solved and work.puzzles == desk.puzzles, "a station solved at the workroom terminal is solved for the desk too, and the hints stay in one order")
	# Going down, the keyboard and cord stay on 18; a screwdriver carried down goes on.
	var inv := Inventory.new()
	for item in ["keyboard", "power_cord", VentGrille.SCREWDRIVER]:
		inv.add(item)
	F.leave_work_gear(inv)
	check(not inv.has("keyboard") and not inv.has("power_cord") and inv.has(VentGrille.SCREWDRIVER),
		"the workroom terminal's keyboard and cord stay on floor 18; the screwdriver goes on down")
	level.free()
