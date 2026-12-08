extends RefCounted
## Floor G on the way out (Level 4: the walk to the front desk and back with the
## Custodian loose): where to hide, the extinguishers on the walls, and Rourke's
## office. And the first night's side of each (Level 0): nothing to hide from yet,
## so nothing offers to hide you and the extinguishers stay on the wall.

var t  # the test runner
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the way out")
	test_spots()
	await test_first_night()
	await test_way_out()
	await test_rourke_killed()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await t.physics_frame
	return cond.call()


## Stand `p` at `at` (the ground floor's own space), facing `yaw`, and let it land.
func _stand(level: Node3D, p: Player, at: Vector3, yaw := 0.0) -> void:
	if p.is_sitting():
		p.stand_up(true)
	p.velocity = Vector3.ZERO
	p.global_position = level.g_geo.global_transform * at
	p.rotation.y = yaw
	await _frames(20)


## The dressing's extinguishers under `root`: how many, and how many have a can.
func _dressed(root: Node) -> Array:
	var all := root.find_children("Extinguisher*", "Node3D", true, false).filter(func(n): return not n is GearPickup)
	var cans := all.filter(func(n): return n.get_children().any(func(c): return c is MeshInstance3D and c.mesh is CylinderMesh))
	return [all.size(), cans.size()]


func test_spots() -> void:
	var clear := true
	var on_wall := true
	for e in G.EXTINGUISHERS:
		var at: Vector3 = e[0]
		on_wall = on_wall and at.y > 0.9 and at.y < 1.4
		for o in G.openings():
			# An opening is ["x", middle x, the wall's z, wide, ...] or ["z", the wall's x, middle z, wide, ...].
			if e[1] == 0.0 and o[0] == "x" and absf(float(o[2]) - (at.z + 0.11)) < 0.2:
				clear = clear and absf(float(o[1]) - at.x) > float(o[3]) / 2.0 + 0.4
			elif e[1] == 90.0 and o[0] == "z" and absf(float(o[1]) - (at.x + 0.11)) < 0.2:
				clear = clear and absf(float(o[2]) - at.z) > float(o[3]) / 2.0 + 0.4
	check(G.EXTINGUISHERS.size() == 4 and on_wall and clear, "four extinguishers hang at hand height, each clear of every door and window in its wall")
	var big := CrewBody.largest()
	check(G.STALL_DOORWAY >= big.radius * 2.0 + 0.2 and minf(G.STALL.x, G.STALL.y) >= big.radius * 2.0 + 0.6, "a stall's doorway and the stall itself fit the biggest of the crew")


func test_first_night() -> void:
	_game().new_run(8)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var leaves: Array = level.find_children("StallDoor_*", "Node3D", true, false)
	check(leaves.size() == 4 and leaves.all(func(d): return d is StallDoor and d.spot == null and d.shut == 0.0 and absf(d.rotation_degrees.y - StallDoor.OPEN_DEG) < 0.1),
		"the first night, the four stalls' doors stand open")
	check(level.find_children("*", "HidingSpot", true, false).is_empty(), "and nothing on the floor offers to hide you: there's nothing to hide from")
	var dressed := _dressed(level)
	var real: Array = level.find_children("*", "GearPickup", true, false).filter(func(g): return g.item == Counterplay.EXTINGUISHER)
	check(dressed == [4, 4] and real.is_empty(), "the extinguishers are on their brackets, and stay there (%s dressed, %d to take)" % [dressed, real.size()])
	level.queue_free()
	await t.process_frame


func test_way_out() -> void:
	_game().new_run(8)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var g: Transform3D = level.g_geo.global_transform
	var p: Player = level.player
	var hides: Array = level.g_hides
	var leaves: Array = level.g_root.find_children("StallDoor_*", "Node3D", true, false)
	check(hides.size() == 5 and leaves.size() == 4 and leaves.all(func(d): return d.spot in hides) and hides.all(func(h): return h.prompt == HidingSpot.HIDE_PROMPT and h.leave_prompt == HidingSpot.LEAVE_PROMPT),
		"on the way out there are five places to hide (the four stalls and the guard's locker), with the approved prompts")
	# Every stall: in from the aisle, the door pushed to behind you, and out again.
	var stalls := []
	for room in [G.MENS, G.WOMENS]:
		for stall in G.stalls(room):
			stalls.append([stall, room])
	var hid := 0
	var shut := 0
	var out := 0
	var unseen := 0
	var latched := 0
	for i in stalls.size():
		var stall: Vector3 = stalls[i][0]
		var room: Rect2 = stalls[i][1]
		var aisle := Vector3(room.end.x - G.STALL.x - 0.7, 0.1, stall.z)
		await _stand(level, p, aisle, -PI / 2.0)
		var spot: HidingSpot = hides[i]
		var near := p.global_position.distance_to(spot.global_position) < 2.4
		spot.interact(p)
		await _frames(40)
		if near and p.is_sitting() and Counterplay.hidden_in(p) == spot:
			hid += 1
		if leaves[i].shut > 0.99 and absf(leaves[i].rotation.y) < 0.02:
			shut += 1
		var heard: Array = leaves[i].get_parent().get_meta("sounds_played", [])
		if heard.filter(func(e): return e["kind"] == "stall_latch" and (e["pos"] as Vector3).is_equal_approx(leaves[i].position)).size() == 1:
			latched += 1
		# The Custodian, in the aisle outside: it doesn't see through a stall's door.
		level.custodian.global_position = g * (aisle + Vector3(-1.5, 0, 0))
		await _frames(2)
		if level.custodian._nearest_visible() == null and not level.custodian._can_chase(p):
			unseen += 1
		level.custodian.global_position = level.CUSTODIAN_HOME
		p.stand_up()
		var left := await _until(func(): return not p.is_sitting(), 120)
		await _frames(40)
		var where: Vector3 = level.g_geo.to_local(p.global_position)
		if left and Counterplay.hidden_in(p) == null and p.is_on_floor() and room.has_point(Vector2(where.x, where.z)) and absf(p._height - p.body.stand) < 0.01 and leaves[i].shut < 0.01:
			out += 1
	check(hid == 4, "each stall hides you, from the aisle outside it (%d of 4)" % hid)
	check(shut == 4, "and its door is pushed to while you're in there (%d of 4)" % shut)
	check(latched == 4, "each door's latch is heard once as it shuts, at that door (%d of 4)" % latched)
	check(unseen == 4, "the Custodian, standing right outside, doesn't find you (%d of 4)" % unseen)
	check(out == 4, "getting out, you're on your feet in the restroom and the door swings open again (%d of 4)" % out)
	# The guard's locker, in the security post.
	var locker: HidingSpot = hides[4]
	await _stand(level, p, G.SECURITY_LOCKER + Vector3(0, 0.1, 1.2), 0.0)
	locker.interact(p)
	await _frames(30)
	check(p.is_sitting() and Counterplay.hidden_in(p) == locker and locker.see_out, "the guard's locker hides you too, and you can see out through its slats")
	p.stand_up()
	var left_locker := await _until(func(): return not p.is_sitting(), 120)
	await _frames(40)
	var at: Vector3 = level.g_geo.to_local(p.global_position)
	check(left_locker and p.is_on_floor() and G.SECURITY.grow(-0.2).has_point(Vector2(at.x, at.z)) and absf(p._height - p.body.stand) < 0.01, "and lets you back out into the room")
	# The extinguishers: real ones, on the brackets, and the dressing's cans are gone.
	var ex: Array = level.g_extinguishers
	var hung := ex.size() == 4
	for i in ex.size():
		var foot: Vector3 = G.EXTINGUISHERS[i][0] + Basis(Vector3.UP, deg_to_rad(G.EXTINGUISHERS[i][1])) * G.EXTINGUISHER_FOOT
		hung = hung and ex[i].item == Counterplay.EXTINGUISHER and level.g_geo.to_local(ex[i].global_position).distance_to(foot) < 0.01
	check(hung and _dressed(level.find_child("GroundDressing", true, false)) == [4, 0], "four real extinguishers hang where the first night's did, on the same brackets")
	var e: Array = G.EXTINGUISHERS[2]
	await _stand(level, p, e[0] + Vector3(-1.2, -1.0, 0), -PI / 2.0)  # facing the wall it hangs on
	var reach := p.global_position + Vector3.UP * 1.5
	check(reach.distance_to(ex[2].global_position) < 2.4, "the one by the hall is in reach from the lobby's floor")
	ex[2].interact(p)
	await _frames(10)
	check(p.inventory.has(Counterplay.EXTINGUISHER) and ex[2].taken, "and comes off the wall into your hands")
	p.inventory.use_slot(p.inventory.hotbar.find(Counterplay.EXTINGUISHER))
	p.rotation.y = PI / 2.0  # and round, to the lobby
	level.custodian.global_position = p.global_position + Vector3(-2.0, 0, 0)
	level.custodian.state = "hunting"
	await _frames(3)
	var cp := Counterplay.of(level)
	check(cp.blast() and await _until(func(): return level.custodian.state == "stunned", 30), "a blast from it stops the Custodian where it stands")
	p.inventory.remove(Counterplay.EXTINGUISHER)
	level.custodian.global_position = level.CUSTODIAN_HOME
	# Rourke's office: he was left alive (or the run never met him), and he's been back.
	var doors := ["FACILITIES", "FACILITIES-MANAGER"].map(func(id): return level.g_root.get_node("Door_G-" + id))
	check(level.rourke_was_here and doors.all(func(d): return not d.locked and d.is_open), "Rourke lived: Facilities and his office behind it stand open")
	var others: Array = G.LOCKED.filter(func(id): return id not in ["FACILITIES", "FACILITIES-MANAGER"])
	check(others.all(func(id): return level.g_root.get_node("Door_G-" + id).locked), "every other staff room is still locked")
	var dressing: Node = level.find_child("GroundDressing", true, false)
	var lamp: Node3D = dressing.find_child("KnockedLamp", true, false)
	check(level.g_geo.find_child("ShovedChair", true, false) != null and dressing.find_child("CashBox", true, false) != null and dressing.find_child("OpenDrawer", true, false) != null
		and lamp != null and absf(lamp.rotation_degrees.z - 90.0) < 0.1 and lamp.find_child("LampLight", true, false) != null,
		"his office was left in a hurry: the chair shoved back, a drawer hanging open, an empty cash box, the lamp on its side and still lit")
	var words: Array = dressing.find_children("*", "Label3D", true, false).filter(func(l): return G.MANAGER.has_point(Vector2(level.g_geo.to_local(l.global_position).x, level.g_geo.to_local(l.global_position).z)))
	check(words.is_empty(), "and nothing in it is written down")
	var map: RID = level.get_world_3d().navigation_map
	var from: Vector3 = g * (level.G_STAIR_AT + Vector3(0, 0, -1.5))
	var to: Vector3 = g * Vector3(G.MANAGER_DOOR.x - 0.8, 0, G.MANAGER_DOOR.y)
	var path := NavigationServer3D.map_get_path(map, from, to, true)
	check(not path.is_empty() and path[path.size() - 1].distance_to(to) < 0.8, "from STAIR 1 the way through Facilities to his office door is open")
	var big := Player.new()
	big.local_control = false
	big.body = CrewBody.largest()
	big.position = level.to_local(g * Vector3(G.MANAGER_DOOR.x - 1.0, 0.1, G.MANAGER_DOOR.y))
	big.rotation.y = -PI / 2.0
	level.add_child(big)
	await _frames(20)
	big.controls.move = Vector2(0, -1)
	var inside := await _until(func(): return level.g_geo.to_local(big.global_position).x > G.MANAGER.position.x + 1.0, 240)
	big.controls.move = Vector2.ZERO
	check(inside, "and the biggest of the crew walks in through it")
	big.queue_free()
	level.queue_free()
	await t.process_frame


func test_rourke_killed() -> void:
	_game().new_run(8)
	_game().rourke_fate = "killed"
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var doors := ["FACILITIES", "FACILITIES-MANAGER"].map(func(id): return level.g_root.get_node("Door_G-" + id))
	check(not level.rourke_was_here and doors.all(func(d): return d.locked and not d.is_open), "Rourke killed: Facilities and his office are locked, as they were the first night")
	var dressing: Node = level.find_child("GroundDressing", true, false)
	check(level.g_geo.find_child("ShovedChair", true, false) == null and dressing.find_child("CashBox", true, false) == null and dressing.find_child("KnockedLamp", true, false) == null and dressing.find_child("OpenDrawer", true, false) == null,
		"and the office is as tidy as he left it that evening")
	check(level.g_hides.size() == 5 and level.g_extinguishers.size() == 4, "the hiding places and the extinguishers are there either way")
	level.queue_free()
	await t.process_frame
	_game().new_run(8)
