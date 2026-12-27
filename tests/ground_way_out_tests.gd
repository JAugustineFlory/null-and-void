extends RefCounted
## Floor G on the way out (Level 4: the walk to the front desk and back with the
## Custodian loose): where to hide, the extinguishers on the walls, Rourke's
## office, and the hall's shutter running by itself. And the first night's side of each (Level 0): nothing to hide from yet,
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
	await test_hall_shutter()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


## A path on the navigation map, once the map has caught up with the bake (floor 10's
## navmesh is big and its map is built in the background): asks again each physics
## frame for up to 5 s while the answer is empty or stops short.
func _nav_path(map: RID, from: Vector3, to: Vector3) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in 300:
		path = NavigationServer3D.map_get_path(map, from, to, true)
		if not path.is_empty() and path[path.size() - 1].distance_to(to) < 0.8:
			return path
		await t.physics_frame
	return path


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
	check(level.g_geo.find_child("ShovedChair", true, false) != null and dressing.find_child("CashBox", true, false) != null and level.g_geo.find_children("*", "Openable", true, false).any(func(o): return o.is_open and o.style == "drawer")
		and lamp != null and absf(lamp.rotation_degrees.z - 90.0) < 0.1 and lamp.find_child("LampLight", true, false) != null,
		"his office was left in a hurry: the chair shoved back, a drawer hanging open, an empty cash box, the lamp on its side and still lit")
	var words: Array = dressing.find_children("*", "Label3D", true, false).filter(func(l): return G.MANAGER.has_point(Vector2(level.g_geo.to_local(l.global_position).x, level.g_geo.to_local(l.global_position).z)))
	check(words.is_empty(), "and nothing in it is written down")
	var map: RID = level.get_world_3d().navigation_map
	var from: Vector3 = g * (level.G_STAIR_AT + Vector3(0, 0, -1.5))
	var to: Vector3 = g * Vector3(G.MANAGER_DOOR.x - 0.8, 0, G.MANAGER_DOOR.y)
	var path := await _nav_path(map, from, to)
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


## Walk `p` (not this machine's player) toward `to` (the ground floor's space) for
## up to `frames`, crawling if `low`. True once within 0.3 m.
func _walk(level: Node3D, p: Player, to: Vector3, frames: int, low := false) -> bool:
	var goal: Vector3 = level.g_geo.global_transform * to
	for i in frames:
		var d := goal - p.global_position
		d.y = 0.0
		if d.length() < 0.3:
			break
		p.rotation.y = atan2(-d.x, -d.z)
		p.controls.crouch = low
		p.controls.move = Vector2(0, -1)
		await _frames(1)
	p.controls.move = Vector2.ZERO
	var off := goal - p.global_position
	off.y = 0.0
	return off.length() < 0.3


func test_hall_shutter() -> void:
	# The first night: the shutter is Rourke's to open, and its drive is only there to see.
	_game().new_run(8)
	var l0 = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(l0)
	await _frames(10)
	var idle: GearTrain = l0.shutter_gears
	var turned: float = idle._gears[0].rotation.z
	await _frames(20)
	check(idle != null and not idle.enabled and idle.get_prompt(l0.player) == "" and idle._gears[0].rotation.z == turned and l0.shutter is Door and not l0.shutter.is_open,
		"the first night the shutter's gears are on the hall's wall, standing still, with nothing to press")
	G.run_gears(idle, true)
	await _frames(10)
	check(idle._gears[0].rotation.z != turned and idle.get_prompt(l0.player) == "", "they turn while the shutter goes up for Rourke, and that's all")
	l0.queue_free()
	await t.process_frame
	# The way out.
	_game().new_run(8)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var g: Transform3D = level.g_geo.global_transform
	var p: Player = level.player
	var s: Shutter = level.g_shutter
	var gears: GearTrain = level.g_shutter_gears
	var at: Vector3 = G.SHUTTER_AT
	check(s.is_open() and s.cycle == Vector2.ZERO and gears.gate == s and level.g_geo.to_local(s.global_position).distance_to(at + Vector3.UP * s.gap()) < 0.01 and s.size.x >= G.HALL.size.y - 0.01,
		"on the way out the hall's shutter is up when the crew come down, and fills the hall when it's down")
	var housing: Vector3 = G.SHUTTER_GEARS
	check(housing.x < at.x - 0.45 and housing.x > G.HALL.position.x + 0.5 and absf(housing.z - G.HALL.position.y) < 0.3, "its gears are on the hall's wall, on the lobby's side of it")
	level._on_exit()
	await _frames(30)
	check(s.cycle == G.SHUTTER_CYCLE and s.is_open() and s.target == 1.0, "once the crew step onto G it starts to run by itself: up for a while yet")
	s.cycle = Vector2(1.0, 1.5)  # the same, faster
	s.set_open(true)
	var down := await _until(func(): return s.openness == 0.0, 400)
	var blocked := g * Vector3(at.x, 1.0, G.HALL_Z)
	check(down and absf(s.global_position.y - blocked.y - 0.5) < 0.01, "then it comes down")
	check(await _until(func(): return s.is_open(), 400), "and goes up again, over and over")
	# The gears: nothing in your hands, then the screwdriver from 22.
	await _stand(level, p, Vector3(housing.x, 0.1, housing.z + 1.0), 0.0)
	check(gears.get_prompt(p) == KitWords.say("turning"), "at the gears with empty hands: \"%s\"" % KitWords.say("turning"))
	p.inventory.add("screwdriver")
	check(gears.get_prompt(p) == "[E] " + KitWords.say("jam", ["screwdriver"]), "with the screwdriver: \"[E] %s\"" % KitWords.say("jam", ["screwdriver"]))
	# Jam it shut.
	await _until(func(): return s.openness == 0.0, 400)
	gears.interact(p)
	await _frames(5)
	check(gears.jammed and s.jammed and s.openness == 0.0 and not p.inventory.has("screwdriver"), "jammed while it's down, it stays down, and the screwdriver stays in the teeth")
	await _frames(240)
	check(s.openness == 0.0, "for as long as it's left there")
	# The Custodian on the far side, the crew in the lobby: it can't get through.
	level.custodian.global_position = g * Vector3(at.x + 6.0, 0.1, G.HALL_Z)
	level.custodian.set_bay(g * (level.G_STAIR_AT + Vector3(0, 0, -3)))
	level.custodian.state = "hunting"
	level.custodian.target = p
	await _stand(level, p, Vector3(at.x - 2.2, 0.1, G.HALL_Z), 0.0)
	await _frames(300)
	var c: Vector3 = level.g_geo.to_local(level.custodian.global_position)
	check(c.x > at.x + 0.3 and level.custodian.held == null, "the Custodian, coming down the hall for you, is held on the far side (%.1f m short)" % (c.x - at.x))
	level.custodian.target = null
	level.custodian.global_position = level.CUSTODIAN_HOME
	# The way round is still there: the north corridor, the dark corridor, the passage.
	var map: RID = level.get_world_3d().navigation_map
	var round := [Vector3(10, 0, -12), G.mid(G.CORRIDOR) + Vector3(20, 0, 0), Vector3(G.DARK.get_center().x, 0, G.DARK.get_center().y), Vector3(G.PASSAGE.get_center().x, 0, G.PASSAGE.get_center().y), Vector3(G.PASSAGE.get_center().x, 0, G.HALL_Z)]
	var open_way := true
	for i in round.size() - 1:
		var leg := NavigationServer3D.map_get_path(map, g * round[i], g * round[i + 1], true)
		var straight: float = round[i].distance_to(round[i + 1])
		var walked := 0.0
		for k in leg.size() - 1:
			walked += leg[k].distance_to(leg[k + 1])
		open_way = open_way and not leg.is_empty() and leg[leg.size() - 1].distance_to(g * round[i + 1]) < 0.8 and walked < straight * 1.6 + 2.0
	check(open_way, "and with the shutter down the crew still have the way round by the north corridor and the dark corridor")
	# Pull it out again: it runs on, and you have your screwdriver back.
	await _stand(level, p, Vector3(housing.x, 0.1, housing.z + 1.0), 0.0)
	check(gears.get_prompt(p) == "[E] " + KitWords.say("unjam", ["screwdriver"]), "\"[E] %s\"" % KitWords.say("unjam", ["screwdriver"]))
	gears.interact(p)
	await _frames(5)
	check(not gears.jammed and not s.jammed and p.inventory.has("screwdriver") and await _until(func(): return s.is_open(), 400), "pulled out, the gears turn and the shutter runs on")
	# Jam it part-way: a gap the crew crawl under, and the Custodian can't.
	var low := await _until(func(): return s.target == 0.0 and s.gap() <= 1.3 and s.gap() >= 1.05, 600)
	gears.interact(p)
	await _frames(5)
	check(low and s.jammed and s.gap() >= 1.0 and s.gap() < Custodian.BODY_HEIGHT - 0.5, "jammed on its way down, it hangs with a gap under it (%.2f m): too low for the Custodian" % s.gap())
	var big := Player.new()
	big.local_control = false
	big.body = CrewBody.largest()
	big.position = level.to_local(g * Vector3(at.x - 1.6, 0.1, G.HALL_Z))
	level.add_child(big)
	await _frames(20)
	check(await _walk(level, big, Vector3(at.x + 1.6, 0, G.HALL_Z), 600, true), "and the biggest of the crew crawls under it")
	big.controls.crouch = false
	# Left to run, it never shuts anyone in it: stand under it as it comes down.
	gears.interact(p)
	await _frames(5)
	await _until(func(): return s.is_open(), 400)
	big.global_position = g * Vector3(at.x, 0.1, G.HALL_Z)
	big.velocity = Vector3.ZERO
	await _until(func(): return s.openness == 0.0, 600)
	await _frames(30)
	var b: Vector3 = level.g_geo.to_local(big.global_position)
	check(absf(b.x - at.x) > big.body.radius and b.y > -0.05 and b.y < 0.3 and G.HALL.grow(0.1).has_point(Vector2(b.x, b.z)), "stood under it as it comes down, you're pushed clear to one side, on your feet in the hall (%s)" % b)
	big.queue_free()
	level.queue_free()
	await t.process_frame
	_game().new_run(8)
