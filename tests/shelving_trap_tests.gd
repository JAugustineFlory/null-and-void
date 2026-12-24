extends RefCounted
## Floor 18's Y3, the shelving trap: a side room's crank turns both ways. Rolled
## back shut, the units close the aisle; they stop short of anyone in it and roll
## back, they pin the Shredder to the back wall until it shoves free, and nobody in
## Mercer's room is ever shut in: his side has a crank of its own.

const F := preload("res://scripts/world/archive_floor.gd")

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: the shelving trap (Y3)")
	await test_both_ways()
	await test_crew_in_aisle()
	await test_pin()
	await test_mercer_side()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _level(seed: int) -> Node3D:
	t.root.get_node("Game").new_run(seed)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	return level


## A side room that isn't the host's (no door behind its shelving).
func _plain_room(level: Node3D) -> String:
	for room in level.SIDE_ROOMS:
		if room != level.data.host:
			return room
	return ""


func _rest(level: Node3D, room: String) -> bool:
	return await t._until(func(): return level.shelf_moving[room] == "", 6.0)


func _shut_at_home(level: Node3D, room: String) -> bool:
	var ok := true
	for i in level.shelving[room].size():
		ok = ok and level.shelving[room][i].position.is_equal_approx(level.shelf_home[room][i])
	return ok


func _open_at(level: Node3D, room: String) -> bool:
	var back: Vector3 = level.SIDE_ROOMS[room].back
	var ok := true
	for i in level.shelving[room].size():
		ok = ok and level.shelving[room][i].position.distance_to(level.shelf_home[room][i] - back * level.CRANK_TRAVEL) < 0.01
	return ok


## Somewhere in `room`'s open aisle, on the floor (level space).
func _in_aisle(level: Node3D, room: String) -> Vector3:
	var span: Vector2 = level._aisle_span(room)
	var back: Vector3 = level.SIDE_ROOMS[room].back
	var mid: float = (span.x + span.y) / 2.0
	return Vector3(mid * back.x, 0.05, level.shelving[room][0].position.z)


func test_both_ways() -> void:
	var level := await _level(21)
	var p: Player = level.player
	var room := _plain_room(level)
	p.global_position = level.to_global(Vector3(level.SIDE_ROOMS[room].center.x, 0.05, level.SIDE_ROOMS[room].center.z - 6.0))
	level.cranks[room].interact(p)
	await _rest(level, room)
	check(level.cranked[room] and _open_at(level, room) and level.cranks[room].enabled and level.cranks[room].get_prompt(p) == "[E] Turn the crank",
		"cranked open, the units stand off the back wall, and the crank still turns")
	level.cranks[room].interact(p)
	await _frames(5)
	var rolling: bool = level.shelf_moving[room] == "shut"
	await _rest(level, room)
	check(rolling and not level.cranked[room] and _shut_at_home(level, room) and not level.back_aisle_open(room),
		"turned again, they roll back shut over the aisle")
	level.free()


func test_crew_in_aisle() -> void:
	var level := await _level(22)
	var p: Player = level.player
	var room := _plain_room(level)
	level.cranks[room].interact(p)
	await _rest(level, room)
	p.body = CrewBody.largest()
	p.global_position = level.to_global(_in_aisle(level, room))
	await _frames(10)
	var was: Vector3 = level.to_local(p.global_position)
	level.cranks[room].interact(p)
	await _frames(5)
	var tried: bool = level.shelf_moving[room] == "back"
	await _rest(level, room)
	var now: Vector3 = level.to_local(p.global_position)
	check(tried and level.cranked[room] and _open_at(level, room) and Vector2(now.x - was.x, now.z - was.z).length() < 0.1,
		"with someone in the aisle the units only start, and roll back: nobody's crushed or shut in")
	# Someone stepping in while they roll: they stop and go back.
	p.global_position = level.to_global(_in_aisle(level, room) + level.SIDE_ROOMS[room].back * -3.0)
	await _frames(5)
	level.cranks[room].interact(p)
	await _frames(20)
	p.global_position = level.to_global(_in_aisle(level, room) + level.SIDE_ROOMS[room].back * 0.15)
	await _frames(3)
	var turned: bool = await t._until(func(): return level.shelf_moving[room] == "back", 2.0)
	await _rest(level, room)
	check(turned and level.cranked[room] and _open_at(level, room), "someone stepping into the aisle as they roll stops them, and they roll back open")
	level.free()


func test_pin() -> void:
	var level := await _level(23)
	var p: Player = level.player
	var room := _plain_room(level)
	var s: Shredder = level.shredder
	level.cranks[room].interact(p)
	await _rest(level, room)
	p.global_position = level.to_global(level.SIDE_ROOMS[room].center + Vector3(0, 0.05, -6.0))
	s.global_position = level.to_global(_in_aisle(level, room))
	s.velocity = Vector3.ZERO
	s.state = "investigating"
	s.target_point = s.global_position
	await _frames(5)
	level.cranks[room].interact(p)
	var pinned: bool = await t._until(func(): return level.shelf_moving[room] == "pinned", 4.0)
	check(pinned and s.state == "stunned" and not _shut_at_home(level, room) and level.shelf_pinned == room,
		"rolled shut on the Shredder, the units stop on it and pin it to the back wall")
	var held_for := 0.0
	while s.state == "stunned" and held_for < 8.0:
		await t.physics_frame
		held_for += 1.0 / Engine.physics_ticks_per_second
	var back_open: bool = await t._until(func(): return level.shelf_moving[room] == "" and level.cranked[room], 4.0)
	check(held_for > Shredder.PIN_HOLD - 0.5 and held_for < Shredder.PIN_HOLD + 0.5 and back_open and _open_at(level, room) and level.shelf_pinned == "",
		"it's held about %.0f s (%.1f s), then shoves the units open again" % [Shredder.PIN_HOLD, held_for])
	level.free()


func test_mercer_side() -> void:
	var level := await _level(24)
	var p: Player = level.player
	var host: String = level.data.host
	var inner: Interactable = level.inner_crank
	var at: Vector3 = level.to_local(inner.global_position)
	var safe: Rect2 = F.safe_room(host)
	check(inner != null and safe.has_point(Vector2(at.x, at.z)) and inner.collision_layer == 1 << (VentGrille.AIM_LAYER - 1),
		"Mercer's room has a crank of its own for the shelving, by his door (%s)" % at)
	check(inner.enabled and inner.get_prompt(p) == "[E] Turn the crank", "with the aisle shut, his crank turns (\"Turn the crank\")")
	# From his side, it rolls the shelving open: nobody in there is ever shut in.
	inner.interact(p)
	await _rest(level, host)
	check(level.cranked[host] and _open_at(level, host) and not inner.enabled, "turned from his side, the units roll open, and his crank rests")
	# His door standing open into the aisle: the units don't shut on it.
	level.safe_door.locked = false
	level.safe_door.set_open(true, true)
	level.cranks[host].interact(p)
	await _frames(5)
	var balked: bool = level.shelf_moving[host] == "back"
	await _rest(level, host)
	check(balked and level.cranked[host], "with his door standing open, the units only start, and roll back")
	level.safe_door.set_open(false, true)
	level.cranks[host].interact(p)
	await _rest(level, host)
	check(not level.cranked[host] and inner.enabled, "shut again from the room, his side's crank is ready to open them")
	level.free()
