extends RefCounted
## Floor G's paper airplane (GroundAirplane): it lies on top of the lobby's sign
## wall, to pick up and fly. Thrown from up there it earns the thrower "Cleared
## for Takeoff"; thrown from anywhere else it earns nothing. It lies where it
## lands, on the way out too, and it never leaves the floor.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")
const ITEM: String = GroundAirplane.ITEM
const FLOWN: String = GroundAirplane.FLOWN


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the paper airplane")
	await test_fly_it()
	await test_coop()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _net() -> Node:
	return t.root.get_node("Net")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Stand `p` at `at` (floor G's space, under `floor`), facing `yaw`.
func _stand(floor: Node3D, p: Player, at: Vector3, yaw: float = PI) -> void:
	p.controls.move = Vector2.ZERO
	p.global_position = floor.to_global(at)
	p.rotation.y = yaw
	p.velocity = Vector3.ZERO
	await _frames(20)


## Crouched on top of the sign wall beside the airplane's place, facing the lobby.
func _onto_the_sign(floor: Node3D, p: Player) -> void:
	p.controls.crouch = true
	await _frames(15)
	await _stand(floor, p, Vector3(GroundAirplane.AT.x + 0.7, G.SIGN_WALL_H + 0.03, G.SIGN_WALL.position.y + G.SIGN_WALL.size.y / 2.0), PI)


func _hold(p: Player) -> void:
	if p.inventory.active_item() != ITEM:
		p.inventory.use_slot(p.inventory.hotbar.find(ITEM))


func test_fly_it() -> void:
	_game().new_run(6)
	_net().profile.earned.erase(FLOWN)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()  # the tallest of the crew still has the room to throw from up there
	t._lower_chapters_read([level])
	var air: GroundAirplane = level.airplane
	var plane: GearPickup = air.plane
	var cp := Counterplay.of(level)
	check(Achievements.name_of(FLOWN) == "Cleared for Takeoff" and Achievements.hint(FLOWN) == "Fly the paper airplane off the top of the lobby sign." and Achievements.is_secret(FLOWN),
		"\"Cleared for Takeoff\" is a secret achievement, with the words as approved")
	var at: Vector3 = level.to_local(plane.global_position)
	check(plane.item == ITEM and not plane.taken and is_equal_approx(at.y, G.SIGN_WALL_H) and G.SIGN_WALL.has_point(Vector2(at.x, at.z)) and air.lying() == plane,
		"a paper airplane lies on top of the lobby's sign wall")
	check(level.find_children("PaperAirplane", "MeshInstance3D", true, false).size() == 1 and level.find_child("PaperPlane", true, false) == null,
		"there's the one, and it's the real one: the dressing draws no other")
	var rec: Array = GroundCarry.read(level).get("airplane", {}).get("at", [])
	check(rec.size() == 4 and Vector3(rec[0], rec[1], rec[2]).distance_to(GroundAirplane.AT) < 0.001 and absf(angle_difference(deg_to_rad(rec[3]), deg_to_rad(GroundAirplane.YAW))) < 0.001,
		"untouched, the floor's record has it where it lies")
	# Up on the sign: pick it up.
	await _onto_the_sign(level, p)
	var feet: Vector3 = level.to_local(p.global_position)
	check(GroundAirplane.on_the_sign(feet) and absf(feet.y - G.SIGN_WALL_H) < 0.05, "(crouched on top of the sign wall, %.2f m up)" % feet.y)
	check(plane.get_prompt(p) == "[E] Pick up the paper airplane", "from up there: \"%s\"" % plane.get_prompt(p))
	plane.interact(p)
	await _frames(3)
	check(p.inventory.has(ITEM) and plane.taken and air.lying() == null and GroundCarry.read(level).airplane == {"left": true},
		"it's in your hands; carried off the floor, it would be left by the lift")
	# Fly it from up there, out over the lobby.
	_hold(p)
	check(cp.prompt_for(p) == Counterplay.THROW_PROMPT, "in your hands: \"%s\"" % Counterplay.THROW_PROMPT)
	check(cp.throw_held() and not p.inventory.has(ITEM), "throw it from the top of the sign")
	var earned: bool = await t._until(func(): return _net().profile.earned.has(FLOWN), 2.0)
	check(earned, "and you earn \"Cleared for Takeoff\"")
	var down: bool = await t._until(func(): return air.lying() != null, 8.0)
	var landed: GearPickup = air.lying()
	var where: Vector3 = level.to_local(landed.global_position) if landed else Vector3.ZERO
	check(down and G.LOBBY.has_point(Vector2(where.x, where.z)) and where.y < 0.02 and where.z - G.SIGN_WALL.end.y > 8.0,
		"it glides out over the lobby and comes to rest flat on the floor %.1f m from the wall" % (where.z - G.SIGN_WALL.end.y))
	var was: Dictionary = GroundCarry.read(level).airplane
	check((was.get("at", []) as Array).size() == 4 and Vector3(was.at[0], was.at[1], was.at[2]).distance_to(where) < 0.01, "the floor's record has it where it landed")
	# From the floor it's only a paper airplane.
	_net().profile.earned.erase(FLOWN)
	p.controls.crouch = false
	await _stand(level, p, where + Vector3(0, 0.05, -0.8), PI)
	check(not GroundAirplane.on_the_sign(level.to_local(p.global_position)) and landed.get_prompt(p) == "[E] Pick up the paper airplane", "where it lies, anyone can pick it up")
	landed.interact(p)
	await _frames(3)
	_hold(p)
	check(p.inventory.has(ITEM) and cp.throw_held(), "pick it up and throw it again, from the lobby floor")
	var again: bool = await t._until(func(): return air.lying() != null, 8.0)
	await _frames(20)
	check(again and not _net().profile.earned.has(FLOWN), "it flies, and earns nothing from down here")
	# It never leaves the floor.
	air.lying().interact(p)
	await _frames(3)
	check(p.inventory.has(ITEM), "(in your hands at the lift)")
	level._leave_ground()
	check(not p.inventory.has(ITEM) and _game().ground.get("airplane") == {"left": true}, "as the lift's doors close it stays behind, and the run remembers it was left there")
	level.queue_free()
	await t.process_frame


## Co-op: a client flies it; every machine sees it leave the wall and land in the same place.
func test_coop() -> void:
	print("Floor G: the paper airplane in co-op")
	_game().new_run(6)
	_net().profile.earned.erase(FLOWN)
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
	var throws: Array = []
	Counterplay.of(host).thrown.connect(func(peer: int, item: String, _from: Vector3): throws.append([peer, item]))
	await _onto_the_sign(client, cp)
	client.airplane.plane.interact(cp)
	var took: bool = await t._until(func(): return levels.all(func(l): return l.airplane.plane.taken) and cp.inventory.has(ITEM), 4.0)
	check(took, "a client picks it up: it's gone from the wall on every machine")
	_hold(cp)
	check(Counterplay.of(client).throw_held(), "(the client throws it from the top of the sign)")
	var down: bool = await t._until(func(): return levels.all(func(l): return l.airplane.lying() != null), 10.0)
	var spots: Array = levels.map(func(l): return l.to_local(l.airplane.lying().global_position) if l.airplane.lying() else Vector3.ZERO)
	check(down and spots[0].distance_to(spots[1]) < 0.01 and G.LOBBY.has_point(Vector2(spots[0].x, spots[0].z)), "it lands in the same place on every machine")
	check(throws == [[client.players.id_of(cp), ITEM]], "the host knows who threw it")
	check(await t._until(func(): return _net().profile.earned.has(FLOWN), 2.0), "and the thrower is sent \"Cleared for Takeoff\"")
	_net().profile.earned.erase(FLOWN)
	await t._coop_close(worlds)


## The way out: it lies where the crew left it, and still flies.
func test_way_out() -> void:
	print("Floor G: the paper airplane on the way out")
	_game().new_run(6)
	_net().profile.earned.erase(FLOWN)
	var left_at := Vector3(G.DESK.x - 3.0, 0.0, G.DESK.z + 6.0)
	_game().ground = {"airplane": {"at": [left_at.x, left_at.y, left_at.z, 30.0]}}
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	var air: GroundAirplane = level.g_airplane
	var at: Vector3 = level.g_root.to_local(air.plane.global_position)
	check(air != null and at.distance_to(left_at) < 0.01 and absf(air.plane.rotation_degrees.y - 30.0) < 0.01 and air.lying() == air.plane,
		"on the way out the airplane lies where the crew left it")
	air.start_as({"left": true})
	check(air.plane.position == GroundAirplane.LEFT_AT, "one that went to the lift lies by its doors")
	air.start_as({})
	check(air.plane.position == GroundAirplane.LEFT_AT, "(an empty record moves nothing)")
	# Carried back up the sign wall, it still earns its secret.
	air.plane.interact(p)
	await _frames(3)
	await _onto_the_sign(level.g_root, p)
	_hold(p)
	check(p.inventory.has(ITEM) and GroundAirplane.on_the_sign(level.g_root.to_local(p.global_position)) and Counterplay.of(level).throw_held(), "(picked up, carried up the sign wall and thrown)")
	check(await t._until(func(): return _net().profile.earned.has(FLOWN), 2.0), "thrown from the sign on the way out, it earns \"Cleared for Takeoff\" too")
	_net().profile.earned.erase(FLOWN)
	level.queue_free()
	await t.process_frame
