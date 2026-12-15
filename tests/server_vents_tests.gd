extends RefCounted
## Floor 14's ventilation (ServerVents, environment-play E10): the trunk under the
## north corridor, the cable trench under Server Room A, the floor tiles and the
## filter hatch over them, the supply fan and its fuse. Both ways into Server Room C
## before the reset, crawled by the largest of the crew.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: ventilation")
	test_layout()
	await test_routes()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Crawl `p` toward `to` (level space, flat), face first; true once there.
func _crawl_to(level: Node3D, p: Player, to: Vector2, seconds: float = 12.0) -> bool:
	var goal := level.to_global(Vector3(to.x, 0, to.y))
	for i in int(seconds * 60):
		var d := goal - p.global_position
		d.y = 0.0
		if d.length() < 0.2:
			p.controls.move = Vector2.ZERO
			return true
		p.rotation.y = atan2(-d.x, -d.z)
		p.controls.crouch = true
		p.controls.move = Vector2(0, -1)
		await _frames(1)
	p.controls.move = Vector2.ZERO
	return false


## Onto an open opening and down into the duct under it.
func _drop_in(level: Node3D, p: Player, hole: Vector2) -> bool:
	await _crawl_to(level, p, hole, 4.0)
	for i in 120:
		if p.is_on_floor() and p.state == Player.Move.WALK and level.to_local(p.global_position).y < ServerVents.Y + 0.1:
			return true
		await _frames(1)
	return false


## From under an open opening, up and out through it.
func _climb_out(level: Node3D, p: Player) -> bool:
	p.controls.crouch = false
	for i in 3:
		p.controls.jump = true
		for f in 90:
			await _frames(1)
			if p.state == Player.Move.WALK and level.to_local(p.global_position).y > -0.05:
				p.controls.jump = false
				return true
	p.controls.jump = false
	return false


## Every opening is in one room's floor, clear of its walls; the runs are level and
## joined; the trench's scratch is under the trench.
func test_layout() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	var rooms: Array = F.rooms().values() + F.staff_rooms().values()
	var homeless: Array = ServerVents.OPENINGS.filter(func(o): return rooms.filter(func(room: Rect2): return room.grow(-0.6).has_point(o[1])).size() != 1)
	check(homeless.is_empty(), "floor 14: every opening is in one room's floor, clear of its walls (%s)" % [homeless.map(func(o): return o[0])])
	var outs_in_room: bool = ServerVents.OPENINGS.all(func(o): return rooms.any(func(room: Rect2): return room.grow(-0.4).has_point(o[1]) and room.grow(-0.4).has_point(o[3])))
	check(outs_in_room, "floor 14: you climb out of each opening into the same room")
	check(ServerVents.Y + ServerVents.INNER.y + 0.08 <= -0.2 + 0.0001 and ServerVents.INNER.y >= CrewBody.largest().crawl + 0.05,
		"the ducts lie under the rooms' 0.2 m floor slab, and the largest of the crew crawls them")
	var trench: Array = ServerVents.RUNS[3]
	check(F.SERVER_ROOM_A.has_point(ServerVents.SCRATCH) and is_equal_approx(ServerVents.SCRATCH.x, trench[0].x), "the scratch is down in the cable trench, under Server Room A")


## Level 1, alone, as the largest of the crew: the tile in Server Room A needs the
## tile lifter, the trench and the trunk to Server Room C, then the long way round
## from the cooling plant: the fan in the way, its fuse in electrical.
func test_routes() -> void:
	_game().new_run(5)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.inventory = Inventory.new()
	var v: ServerVents = level.vents
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var under := func(spot: Vector2) -> String:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(Vector3(spot.x, 1.0, spot.y)), level.to_global(Vector3(spot.x, -2.0, spot.y)), 0xFFFFFFFF, [p.get_rid()]))
		return "" if hit.is_empty() else str(hit.collider.name)
	var spot := {}
	for o in ServerVents.OPENINGS:
		spot[o[0]] = o
	var holds: Array = ServerVents.OPENINGS.filter(func(o): return under.call(o[1]).begins_with("Grille_"))
	var roomy := 0
	for o in ServerVents.OPENINGS:
		if p._fits(level.to_global(Vector3(o[1].x, 0.06, o[1].y)), p.body.crouch) and p._fits(level.to_global(Vector3(o[3].x, 0.02, o[3].y)), p.body.stand):
			roomy += 1
	check(v.openings.size() == 3 and holds.size() == 3 and roomy == 3, "floor 14: three openings over the ducts, each floor underfoot while shut, with room over it and beside it (%d, %d)" % [holds.size(), roomy])
	var ribbons: Array = level.find_children("*", "VentRibbon", true, false)
	check(v.fan_runs() and ribbons.size() > 3 and ribbons.all(func(r): return r.blowing), "the supply fan runs, and a ribbon stands in the air over every vent it feeds (%d)" % ribbons.size())
	var labels: Array = level.find_children("*", "Label3D", true, false).map(func(l): return l.text.to_upper())
	check(not labels.any(func(text): return text.contains("VENT") or text.contains("DUCT") or text.contains("GRILLE") or text.contains("TRENCH")), "nothing says where the ducts are")
	var eng: Array = level.lights.get(ServerVents.LIGHT_GROUP, [])
	check(not eng.is_empty() and eng.all(func(l): return l.light_energy == 0.0) and not v.fuse_box.is_live(ServerVents.LIGHTS_CIRCUIT), "engineering is dark tonight: its lights' fuse in electrical is blown")
	var printed: Array = v.fuse_box.find_children("*", "Label3D", false, false).map(func(l): return l.text)
	check(printed == ["AIR\nHANDLER", "ENGINEERING\nLIGHTS"], "electrical's cabinet: two fuses, labelled (%s)" % [printed])

	# Server Room A's tile: nothing without the lifter, a hint with it in a pocket.
	var t1: VentGrille = v.openings["room_a"]
	p.global_position = level.to_global(Vector3(spot["room_a"][3].x, 0.05, spot["room_a"][3].y))
	p.rotation.y = PI / 2.0
	await _frames(10)
	var bare: String = t1.get_prompt(p)
	t1.interact(p)
	await _frames(3)
	var stays := not t1.is_open
	# The lifter's on the janitor's cart.
	p.global_position = level.to_global(v.lifter.position + Vector3(0.9, -0.95, 0))
	await _frames(5)
	var take_says: String = v.lifter.get_prompt(p)
	v.lifter.interact(p)
	await _frames(3)
	check(bare == "" and stays and p.inventory.has(ServerVents.TILE_LIFTER) and v.lifter.taken and take_says != "",
		"Server Room A's tile says nothing and stays down with empty hands; the tile lifter is on the janitor's cart (\"%s\")" % take_says)
	p.global_position = level.to_global(Vector3(spot["room_a"][3].x, 0.05, spot["room_a"][3].y))
	await _frames(5)
	var pocketed: String = t1.get_prompt(p)
	p.inventory.use_slot(p.inventory.hotbar.find(ServerVents.TILE_LIFTER))
	var says: String = t1.get_prompt(p)
	t1.interact(p)
	await _frames(5)
	check(pocketed == VentGrille.TOOL_HINT % "tile lifter" and says == "[E] " + ServerVents.LIFT_TILE and t1.is_open and t1.climb_out.active,
		"with the lifter in a pocket: \"%s\"; in hand: \"%s\", and the tile comes up" % [pocketed, says])
	var down: bool = await _drop_in(level, p, spot["room_a"][1])
	var at_scratch: bool = await _crawl_to(level, p, ServerVents.SCRATCH, 20.0)
	var tee: bool = await _crawl_to(level, p, Vector2(ServerVents.TRENCH_X, ServerVents.TRUNK_Z), 20.0)
	check(down and at_scratch and tee and p.crawling, "down through it the largest of the crew crawls the cable trench north, under the scratch, to the trunk (at %s)" % level.to_local(p.global_position))
	var west: bool = await _crawl_to(level, p, Vector2(ServerVents.ROOM_C_X, ServerVents.TRUNK_Z), 30.0)
	var under_c: bool = await _crawl_to(level, p, spot["room_c"][1], 12.0)
	var push: String = v.openings["room_c"].get_prompt(p)
	v.openings["room_c"].interact(p)
	await _frames(5)
	var up: bool = await _climb_out(level, p)
	var here: Vector3 = level.to_local(p.global_position)
	var F := preload("res://scripts/world/server_floor.gd")
	check(west and under_c and push == "[E] " + ServerVents.PUSH and up and F.SERVER_ROOM_C.has_point(Vector2(here.x, here.z)) and level.room_c_door.locked,
		"west under the corridor and north, Server Room C's tile pushes up from below, and you're in the room behind the stuck door (%s)" % here)

	# The long way: from the cooling plant, past the fan.
	p.inventory = Inventory.new()
	p.global_position = level.to_global(Vector3(spot["plant"][3].x, 0.05, spot["plant"][3].y))
	await _frames(10)
	var g1: VentGrille = v.openings["plant"]
	var lift_says: String = g1.get_prompt(p)
	g1.interact(p)
	await _frames(5)
	down = await _drop_in(level, p, spot["plant"][1])
	await _crawl_to(level, p, Vector2(ServerVents.PLANT_X, ServerVents.TRUNK_Z))
	var past_fan: bool = await _crawl_to(level, p, Vector2(ServerVents.FAN.x - 1.5, ServerVents.TRUNK_Z), 8.0)
	check(lift_says == "[E] " + ServerVents.LIFT and g1.is_open and down and not past_fan and level.to_local(p.global_position).x > ServerVents.FAN.x,
		"the cooling plant's filter hatch lifts out by hand (\"%s\"), but in the trunk the running fan is a wall" % lift_says)
	await _crawl_to(level, p, Vector2(ServerVents.PLANT_X, ServerVents.TRUNK_Z))
	await _crawl_to(level, p, spot["plant"][1])
	up = await _climb_out(level, p)
	# Pull the fan's fuse in electrical.
	p.global_position = level.to_global(Vector3(ServerVents.PANEL.x, 0.05, ServerVents.PANEL.z - 0.8))
	p.rotation.y = 0.0
	await _frames(5)
	var slot: FuseSlot = v.fuse_box.slot(ServerVents.FAN_CIRCUIT)
	var fuse_says: String = slot.get_prompt(p)
	slot.interact(p)
	await _frames(5)
	var fan_shape: CollisionShape3D = v.fan.get_child(0)
	check(up and fuse_says.contains(ServerVents.FAN_CIRCUIT) and not v.fan_runs() and p.inventory.has("fuse") and fan_shape.disabled and ribbons.all(func(r): return not r.blowing),
		"in electrical, pulling the air handler's fuse stops the fan, and every ribbon drops (\"%s\")" % fuse_says)
	# The fuse fixes engineering's lights instead.
	slot = v.fuse_box.slot(ServerVents.LIGHTS_CIRCUIT)
	slot.interact(p)
	await _frames(5)
	check(eng.all(func(l): return l.light_energy > 0.0) and not p.inventory.has("fuse"), "and in the blown slot, it puts engineering's lights back on")
	p.global_position = level.to_global(Vector3(spot["plant"][3].x, 0.05, spot["plant"][3].y))
	await _frames(5)
	down = await _drop_in(level, p, spot["plant"][1])
	await _crawl_to(level, p, Vector2(ServerVents.PLANT_X, ServerVents.TRUNK_Z))
	past_fan = await _crawl_to(level, p, Vector2(ServerVents.FAN.x - 3.0, ServerVents.TRUNK_Z), 20.0)
	check(down and past_fan, "with the fan stopped you crawl past it, west along the trunk (at %s)" % level.to_local(p.global_position))
	level.free()
