extends RefCounted
## Floor 10's way in (passages v3): STAIR 1's door onto 10 locked from the stairs,
## the panel in the landing's wall (screwed: a screwdriver held in hand; then it
## sticks and the whole crew pulls), the stub behind it to the hall, the spare
## screwdriver on landing 12, and the hall trigger that starts the night.

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 10: the way in")
	await test_solo()
	await test_six()
	await test_coop()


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


func _level() -> Node3D:
	_game().new_run(31)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	return level


## Stand `p` on the landing at slot `i`, facing `yaw` (0: north, at the panel).
func _on_landing(level: Node3D, p: Player, i: int, yaw := 0.0) -> void:
	p.velocity = Vector3.ZERO
	p.global_position = level.global_transform * Stairwell.landing_slot(PlantFloor.STAIR_IN_AT, PlantFloor.STAIR_IN_YAW, i)
	p.rotation.y = yaw
	await _frames(4)


func _ray(level: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(level.to_global(from), level.to_global(to))
	q.collision_mask = 1
	return level.get_world_3d().direct_space_state.intersect_ray(q)


func _hold(p: Player) -> void:
	var inv := p.inventory
	if not inv.has("screwdriver"):
		inv.add("screwdriver")
	inv.use_slot(inv.hotbar.find("screwdriver"))


func test_solo() -> void:
	var level := await _level()
	var p: Player = level.player
	p.local_control = false  # the test holds its keys
	var w: WayInPanel = level.way_in
	var holder := Stairwell.of(level.stair_in)
	check(w != null and w.screwed and not w.opened, "floor 10 has a way in: a panel in the landing's wall, screwed shut")
	# The door onto 10 is locked from the stairs.
	await _on_landing(level, p, 1, -90.0)
	check(level.stair_in.locked, "STAIR 1's door onto 10 is locked from the stairs")
	level.stair_in.interact(p)
	await _frames(10)
	check(not level.stair_in.is_open, "and it won't open")
	# The gap: straight across the landing at the north wall is the panel's leaf, not concrete.
	var mid := level.to_local(holder.global_transform * Vector3(0, 1.2, -1.05))
	var hit := _ray(level, mid, mid + Vector3(0, 0, -3.0))
	check(not hit.is_empty() and (hit.collider as Node).name == "WayInLeaf", "across the landing, the north wall has the panel in it (%s)" % [hit.get("collider")])
	var leaf_z: float = level.to_local(w.leaf.global_position).z
	check(absf(leaf_z - 11.2) < 0.05, "the panel stands in the stairwell's wall (%.2f)" % leaf_z)
	# Screwed: nothing without a screwdriver; the hint with one in a pocket; W1 in hand.
	for item in ["screwdriver"]:
		p.inventory.remove(item)
	await _on_landing(level, p, 1)
	check(w.get_prompt(p) == "", "without a screwdriver the panel says nothing")
	p.inventory.add("screwdriver")
	p.inventory.use_slot(-1)
	check(p.inventory.active_item() != "screwdriver", "(the screwdriver's in a pocket)")
	check(w.get_prompt(p) == VentGrille.TOOL_HINT % "screwdriver", "with one in a pocket it says a screwdriver would do (%s)" % w.get_prompt(p))
	w.interact(p)
	await _frames(5)
	check(w.screwed, "and E does nothing from a pocket")
	_hold(p)
	check(w.get_prompt(p) == "[E] " + WayInPanel.UNSCREW, "in hand: \"Unscrew the panel\" (%s)" % w.get_prompt(p))
	w.interact(p)
	await _frames(5)
	check(not w.screwed and w.screws.all(func(s): return not s.visible), "the screws come out")
	check(w.get_prompt(p) == WayInPanel.HOLD, "then: \"Hold [E] to pull the panel\" (%s)" % w.get_prompt(p))
	# Holding E but facing away, or off the landing, isn't pulling.
	p.controls.use = true
	p.rotation.y = PI
	await _frames(10)
	check(w.holders.is_empty(), "holding E facing away from it isn't pulling")
	p.rotation.y = 0.0
	await _frames(5)
	check(w.holders.size() == 1 and w.able, "facing it on the landing, a crew of one is pulling, and it's enough")
	check(w.get_prompt(p) == WayInPanel.PULLING, "\"Pull!\" (%s)" % w.get_prompt(p))
	p.controls.use = false
	await _frames(5)
	check(w.holders.is_empty() and not w.opened, "let go and nobody's pulling; it hasn't given")
	p.controls.use = true
	var gave := await _until(func(): return w.opened, int(WayInPanel.PULL_TIME * 60) + 40)
	p.controls.use = false
	check(gave, "pulled for %.0f s, it gives" % WayInPanel.PULL_TIME)
	await _frames(60)
	var far := level.to_local(w.leaf.global_transform * Vector3(-PlantFloor.WAY_IN_PANEL.x / 2.0 + 0.05, 0, 0))
	check(far.z < 10.0 and absf(far.x - (-8.2)) < 0.2, "it swings away from the landing, into the stub (%s)" % far)
	hit = _ray(level, mid, mid + Vector3(0, 0, -3.0))
	check(hit.is_empty(), "the way through is clear (%s)" % [hit.get("collider")])
	# Through the stub to the hall.
	var nav: RID = level.get_world_3d().navigation_map
	var from := level.to_global(Vector3(-9.0, 0.1, 12.2))
	var to := level.to_global(Vector3(-17.0, 0.1, 10.0))
	var path := PackedVector3Array()
	for i in 300:
		path = NavigationServer3D.map_get_path(nav, from, to, true)
		if not path.is_empty() and path[path.size() - 1].distance_to(to) < 0.8:
			break
		await t.physics_frame
	check(not path.is_empty() and path[path.size() - 1].distance_to(to) < 0.8, "from the landing, through the panel and down the stub, into the hall")
	var bend := Array(path).any(func(v): var l := level.to_local(v); return l.z > 9.0 and l.z < 11.0 and l.x > -10.5)
	check(bend, "the path runs down the stub, behind the stairwell")
	# Into the hall: the night starts.
	check(not level.stair_in.is_open and level.stair_in.locked, "(STAIR 1's door still locked until they're in)")
	p.velocity = Vector3.ZERO
	p.global_position = level.to_global(Vector3(-17.0, 0.1, 10.0))
	var started := await _until(func(): return not level.stair_in.locked, 60)
	check(started, "the whole crew in the hall: the night starts, and STAIR 1's door opens from the lobby")
	# The spare: on landing 12, two flights up, and nowhere else.
	var spare: GearPickup = level.way_in_spare
	var at := holder.global_transform.affine_inverse() * spare.global_position
	check(spare.visible and absf(at.y - 2 * Stairwell.STOREY) < 0.05 and Stairwell.landing_for(holder, "12") == 2,
		"a spare screwdriver lies on landing 12, two storeys up (%s)" % at)
	level.queue_free()
	await t.process_frame


## Six of the biggest crew on the landing: all six pull, or it won't give.
func test_six() -> void:
	var level := await _level()
	var w: WayInPanel = level.way_in
	var ps: Array = [level.player]
	level.player.local_control = false
	level.player.body = CrewBody.largest()
	for i in 5:
		var p := Player.new()
		p.local_control = false
		p.body = CrewBody.largest()
		p.position = Stairwell.landing_slot(PlantFloor.STAIR_IN_AT, PlantFloor.STAIR_IN_YAW, i + 1)
		level.add_child(p)
		ps.append(p)
	await _frames(10)
	for i in 6:
		await _on_landing(level, ps[i], i)
	await _frames(30)
	var holder := Stairwell.of(level.stair_in)
	var on := ps.filter(func(p): return w.area.has_point(holder.global_transform.affine_inverse() * p.global_position) and p.is_on_floor())
	check(on.size() == 6, "six of the biggest crew all stand on the landing, on their feet (%d)" % on.size())
	w.test_bodies = ps
	w._unscrew(0)
	check(w.needed() == 6, "six living: it takes all six")
	for i in 5:
		ps[i].controls.use = true
	await _frames(int(WayInPanel.PULL_TIME * 60) + 30)
	check(w.holders.size() == 5 and not w.able and not w.opened, "five pulling, one hanging back: it won't give (%d)" % w.holders.size())
	check(w.get_prompt(ps[0]) == WayInPanel.MORE, "\"It won't give. Everyone grab hold.\" (%s)" % w.get_prompt(ps[0]))
	ps[5].combat.down = true
	await _frames(5)
	check(w.needed() == 5 and w.able, "one goes down: the five still on their feet are everyone")
	ps[5].combat.down = false
	await _frames(5)
	check(not w.able, "back up, they're needed again")
	ps[5].controls.use = true
	var gave := await _until(func(): return w.opened, int(WayInPanel.PULL_TIME * 60) + 40)
	check(gave, "all six pulling, from both rows: it gives")
	for p in ps:
		p.controls.use = false
	# The hall waits for all six.
	for i in 6:
		ps[i].velocity = Vector3.ZERO
		ps[i].global_position = level.to_global(Vector3(-18.0 - i, 0.1, 10.0)) if i < 5 else level.to_global(Vector3(-11.0, 0.1, 10.0))
	await _frames(20)
	check(level.stair_in.locked, "five in the hall and one still in the stub: the night waits")
	ps[5].global_position = level.to_global(Vector3(-20.0, 0.1, 12.0))
	check(await _until(func(): return not level.stair_in.locked, 60), "the sixth comes out of the stub: it starts")
	level.queue_free()
	await t.process_frame


## Two machines: the client unscrews it, pulls alone (not enough: two living), the
## host joins, and it gives on both; both in the hall, the night starts on both.
func test_coop() -> void:
	print("Co-op: the way in with a host and a client")
	_game().new_run(7)
	var worlds: Array = await t._coop_worlds(1)
	var machines: Array = await t._coop_load(worlds, "res://scenes/level_4.tscn")
	var host = machines[0]
	var client = machines[1]
	for i in 2:
		machines[i].player.local_control = false
		await _on_landing(machines[i], machines[i].player, i)
	await _frames(30)
	var cp: Player = client.player
	_hold(cp)
	client.way_in.interact(cp)
	await _frames(20)
	check(machines.all(func(l): return not l.way_in.screwed), "a client's screwdriver takes the screws out on both machines")
	check(machines.all(func(l): return l.way_in.needed() == 2), "two in the crew: it takes both")
	cp.controls.use = true
	await _frames(int(WayInPanel.PULL_TIME * 60) + 30)
	check(machines.all(func(l): return l.way_in.holders.size() == 1 and not l.way_in.able and not l.way_in.opened), "the client pulling alone: it won't give, on either machine")
	check(client.way_in.get_prompt(cp) == WayInPanel.MORE, "the client sees \"It won't give. Everyone grab hold.\"")
	host.player.controls.use = true
	check(await _until(func(): return machines.all(func(l): return l.way_in.opened), int(WayInPanel.PULL_TIME * 60) + 60), "the host grabs hold too: it gives on both machines")
	for i in 2:
		machines[i].player.controls.use = false
		machines[i].player.velocity = Vector3.ZERO
		machines[i].player.global_position = machines[i].to_global(Vector3(-18.0 - i, 0.1, 10.0))
	check(await _until(func(): return machines.all(func(l): return not l.stair_in.locked), 240), "both in the hall: the night starts on both machines")
	await t._coop_close(worlds)
