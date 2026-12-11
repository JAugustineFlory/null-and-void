extends RefCounted
## Floor G's ceiling cable run (set piece S1): up at the IT closet's east wall off
## a teammate's hands, a cable tied off for the rest, a crawl across the ceiling
## void, a drop onto Building Services' air handler, and the same way back.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the ceiling cable run")
	test_shape()
	await test_run()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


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


func _spawn(level: Node3D, body: CrewBody, at: Vector3) -> Player:
	var p := Player.new()
	p.local_control = false
	p.body = body
	p.position = at
	level.add_child(p)
	return p


func test_shape() -> void:
	var edge: float = G.IT_CLOSET_H
	check(edge > Player.SOLO_REACH + 0.1 and edge < Player.LEG_UP_REACH - 0.1 and G.CABLE_RUN_INNER.x >= 1.0 and G.CABLE_RUN_INNER.y >= 1.0,
		"the IT closet's east wall tops out too high to catch alone and in reach of a leg-up, and the crawl beyond it fits everybody (%.1f m)" % edge)
	var room := Rect2(0, 0, 6, 6)
	var cut: Array[Rect2] = G.pieces(room, [Rect2(3.5, 2.6, 2.4, 1.2)])
	var area := 0.0
	for piece in cut:
		area += piece.get_area()
	check(absf(area - (36.0 - 2.88)) < 0.001 and not cut.any(func(piece: Rect2): return piece.grow(-0.01).intersects(Rect2(3.5, 2.6, 2.4, 1.2))),
		"a ceiling is cut round a slot that isn't square, too (%d pieces)" % cut.size())
	var slot: Rect2 = G.CABLE_RUN_SLOT
	check(G.IT_CLOSET.grow(-0.09).encloses(slot) and absf(slot.end.x - (G.IT_CLOSET.end.x - 0.1)) < 0.001 and slot.size.x >= 2.2,
		"the slot runs out from the wall's face, far enough that a leg-up never rises under solid ceiling")


func test_run() -> void:
	_game().new_run(6)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	level._release_camera(level.player)
	level.player.seated = false
	level.player.local_control = false
	var z: float = G.CABLE_RUN_Z
	var wall: float = G.IT_CLOSET.end.x - 0.1  # the east wall's face
	var park := G.mid(G.MAILROOM, 0.05)
	var small := _spawn(level, CrewBody.smallest(), park + Vector3(1, 0, 0))
	var big := _spawn(level, CrewBody.largest(), park + Vector3(3, 0, 0))
	await _frames(10)
	var crew: Array[Player] = [small, big]
	var apart := func() -> void:
		for c in crew:
			c.controls.crouch = false
			c.controls.move = Vector2.ZERO
			c.global_position = level.to_global(park + Vector3(c.body.size * 2.0, 0, 0))
		await _frames(3)
	# Stand `base` braced at the wall under the slot and `climber` behind them.
	var brace := func(base: Player, climber: Player) -> void:
		await apart.call()
		climber.global_position = level.to_global(Vector3(wall - base.body.radius - 1.3, 0.02, z))
		climber.rotation.y = -PI / 2.0
		await _frames(3)
		base.global_position = level.to_global(Vector3(wall - base.body.radius - 0.25, 0.02, z))
		base.rotation.y = -PI / 2.0  # facing east, at the wall
		await _frames(10)
		base.controls.crouch = true
		await _frames(15)
	# Put `who` in the crawl space at `spot`, already down on their belly.
	var into_crawl := func(who: Player, spot: Vector3) -> void:
		who.controls.crouch = true
		who._set_stance(who.body.crawl)
		who.global_position = level.to_global(spot)
		await _frames(20)
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var over := func(spot: Vector3, down: float) -> String:  # what's first under `spot`
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(spot), level.to_global(spot + Vector3.DOWN * down)))
		return "" if hit.is_empty() else str(hit.collider.name)

	# The panel's still in place: nobody goes up through it.
	var hatch: Interactable = level.ceiling_hatch
	await brace.call(small, big)
	var shut: bool = not big.can_leg_up(small) and hatch.enabled and hatch.prompt == "Push the ceiling panel"
	var reach: float = level.to_global(G.IT_HATCH).distance_to(big.global_position + Vector3.UP * 1.5)
	check(shut and reach < 2.3 and not level.cable_run.tied, "with its ceiling panel in place there's no way up, and the panel is in reach to push (%.1f m)" % reach)
	# Rourke's leg-up shifts it (the approved beat, on its own lines); then the slot's open.
	level._on_boost()
	for i in 1800:
		if level.find_children("*", "Document", true, false).any(func(d): return d.title == "Old sticker"):
			break
		await _frames(1)
	await _frames(5)
	var open: bool = over.call(Vector3(G.IT_HATCH.x, G.CABLE_RUN_Y + 1.0, z), 4.4).begins_with("Floor") and not hatch.enabled
	check(open and level.find_children("*", "Document", true, false).any(func(d): return d.title == "Old sticker"),
		"shoved up and aside, it leaves the slot open over the closet's floor, and the old sticker still drops out (under the slot: %s)" % over.call(Vector3(G.IT_HATCH.x, G.CABLE_RUN_Y + 1.0, z), 4.4))

	# Up off a teammate's hands, either way round.
	var lifted := 0
	for pair in [[small, big], [big, small]]:
		var base: Player = pair[0]
		var climber: Player = pair[1]
		await apart.call()
		climber.global_position = level.to_global(Vector3(wall - climber.body.radius - 0.12, 0.02, z))
		await _frames(5)
		var alone: bool = climber._ledge_probe(Vector3.RIGHT).is_empty()
		await brace.call(base, climber)
		if alone and climber.can_leg_up(base):
			base.interact(climber)
			for i in 180:
				await _frames(1)
				if climber.state == Player.Move.WALK and climber.is_on_floor() and level.to_local(climber.global_position).y > G.CABLE_RUN_Y - 0.1:
					lifted += 1
					break
		base.controls.crouch = false
		await _frames(10)
	await _frames(20)
	var up_top: Vector3 = level.to_local(small.global_position)
	check(lifted == 2 and up_top.x > wall and absf(up_top.y - G.CABLE_RUN_Y) < 0.1 and small._height <= G.CABLE_RUN_INNER.y,
		"from the closet's floor the edge is out of reach alone; off a braced teammate's hands you're up and into the crawl space, whoever lifts whom (%d of 2, at %s, %.2f m tall there)" % [lifted, up_top, small._height])

	# The one up top ties the cable off; the one below climbs it.
	var anchor: CableAnchor = level.cable_run
	await apart.call()
	big.global_position = level.to_global(Vector3(wall - big.body.radius - 0.15, 0.02, z))
	big.rotation.y = -PI / 2.0
	await into_crawl.call(small, Vector3(wall + 0.6, G.CABLE_RUN_Y + 0.03, z))
	# From the closet's floor, even at the top of a jump, it's out of sight or out of reach (2.4 m).
	var in_reach := 0
	for back in [0.4, 0.7, 1.0, 1.4, 1.8, 2.3]:
		var eye: Vector3 = level.to_global(Vector3(wall - back, big.body.stand + 0.9, z))
		var q := PhysicsRayQueryParameters3D.create(eye, anchor.global_position)
		q.exclude = [big.get_rid(), small.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and hit.collider == anchor and eye.distance_to(hit.position) <= 2.4:
			in_reach += 1
	var says: String = anchor.get_prompt(small)
	var near: float = anchor.global_position.distance_to(small.global_position + Vector3.UP * 0.6)
	anchor.interact(small)
	await _frames(5)
	check(says == "[E] " + CableAnchor.TIE and anchor.tied and anchor.fixed and in_reach == 0 and near < 2.0 and not small.inventory.has(CableAnchor.ITEM),
		"up there is the run's own cable: tie it off (it never leaves its anchor); from the closet's floor it's out of reach, even at the top of a jump (%d spots, %.1f m from the one up top)" % [in_reach, near])
	await _crawl_to(level, small, Vector2(wall + 2.5, z), 5.0)
	big.controls.move = Vector2(0, -1)
	big.controls.jump = true
	var climbed := false
	var on_cable := false
	for i in 600:
		await _frames(1)
		big.controls.jump = false
		on_cable = on_cable or big.state == Player.Move.CLIMB
		if big.state == Player.Move.WALK and big.is_on_floor() and level.to_local(big.global_position).y > G.CABLE_RUN_Y - 0.1:
			climbed = true
			break
	big.controls.move = Vector2.ZERO
	check(on_cable and climbed, "the largest of the crew climbs the cable and pulls over the edge into the crawl space (at %s)" % level.to_local(big.global_position))

	# Across the void, round the turn, and down onto the air handler.
	await apart.call()
	await into_crawl.call(big, Vector3(wall + 0.8, G.CABLE_RUN_Y + 0.03, z))
	var turned: bool = await _crawl_to(level, big, Vector2(G.CABLE_RUN_DROP.x, z), 20.0)
	var in_run: bool = big.crawling and absf(level.to_local(big.global_position).y - G.CABLE_RUN_Y) < 0.1
	await _crawl_to(level, big, G.CABLE_RUN_DROP, 6.0)
	var landed := false
	for i in 120:
		await _frames(1)
		if big.is_on_floor() and big.state == Player.Move.WALK and absf(level.to_local(big.global_position).y - G.AIR_HANDLER_H) < 0.1:
			landed = true
			break
	var here: Vector3 = level.to_local(big.global_position)
	check(turned and in_run and landed and G.BUILDING_SERVICES.has_point(Vector2(here.x, here.z)) and level.doors["BUILDING-SERVICES"].locked,
		"the crawl crosses the ceiling void and comes down onto the air handler, inside Building Services' locked door (%s)" % here)
	# Off the air handler to the floor and back up onto it.
	var ah: Rect2 = G.AIR_HANDLER
	var clear_x: float = ah.position.x + 0.25  # west of the plenum
	await _crawl_to(level, big, Vector2(clear_x, ah.end.y - 0.6), 8.0)
	await _crawl_to(level, big, Vector2(clear_x, ah.end.y + 0.9), 8.0)
	big.controls.crouch = false
	for i in 90:
		await _frames(1)
		if big.is_on_floor() and level.to_local(big.global_position).y < 0.1:
			break
	var down: bool = level.to_local(big.global_position).y < 0.1
	big.global_position = level.to_global(Vector3(clear_x, 0.02, ah.end.y + big.body.radius + 0.12))
	await _frames(5)
	var up: Dictionary = big._ledge_probe(Vector3.FORWARD)
	check(down and not up.is_empty() and absf(up.top - G.AIR_HANDLER_H) < 0.03 and up.height <= Player.HANG_REACH, "from its top you drop to the floor, and from the floor you catch its top and pull back up (down %s, %s)" % [down, up])
	# And back up into the crawl space from the air handler's top.
	big.global_position = level.to_global(Vector3(G.CABLE_RUN_DROP.x, G.AIR_HANDLER_H + 0.03, G.CABLE_RUN_DROP.y))
	await _frames(10)
	big.controls.jump = true
	var back := false
	for i in 180:
		await _frames(1)
		if big.state == Player.Move.WALK and level.to_local(big.global_position).y > G.CABLE_RUN_Y - 0.05:
			back = true
			break
	big.controls.jump = false
	check(back, "under the opening, Space climbs you back up into the crawl space (at %s)" % level.to_local(big.global_position))
	# Home: back to the closet's edge, and down the cable.
	var home: bool = await _crawl_to(level, big, Vector2(wall + 0.7, z), 20.0)
	check(home and anchor.volume != null and anchor.volume.active, "and the cable is still there to climb down")
	level.queue_free()
	await t.process_frame


## Level 4's ground floor has the same run (the panel's already gone by then).
func test_way_out() -> void:
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var anchor: CableAnchor = level.g_cable_run
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var from: Vector3 = level.g_root.to_global(Vector3(G.IT_HATCH.x, G.CABLE_RUN_Y + 1.0, G.CABLE_RUN_Z))
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.6))
	check(anchor != null and anchor.fixed and not hit.is_empty() and str(hit.collider.name).begins_with("Floor"),
		"on the way out the slot stands open over the IT closet and the cable waits on its anchor")
	level.queue_free()
	await t.process_frame
