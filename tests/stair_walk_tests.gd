extends RefCounted
## Walking the stairs between floors (Augustine, v0.9: "I would like to see players
## actually having to walk down the stairs, and open the door"): a real player body,
## on the keys, opens each floor's stair door, walks the flights down (or up) past
## every floor in between (Augustine, 2026-11-05: "the actual number of stairs") to
## the next floor's landing and out through its door, with no fade and nobody placed.
## Solo in the World for every trip (22 to 18, 18 to 10, 10 to G, G up to 9); in
## co-op, two machines walk 22 to 18, and on 10 to G one goes down on the stairs and
## the other walks back up from G to help them, since a downed player mustn't strand the crew.

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	await test_world_trips()
	await test_coop_world()
	await test_coop_downed()
	await test_mantle_round_the_turn()
	await test_landing_extras()
	await test_first_aid_coop()


func _game() -> Node:
	return _tree.root.get_node("/root/Game")


func _frames(n: int) -> void:
	for i in n:
		await _tree.physics_frame


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await _tree.physics_frame
	return cond.call()


## Every trip in one World, as the crew makes them: each floor's way down opened
## the way its story opens it, then walked.
func test_world_trips() -> void:
	print("Stairs: walking every trip between floors in the World, no fade")
	_game().new_run(21)
	_game().rourke_fate = "killed"  # 22 without Rourke's scenes: just the stairs
	var world = load("res://scenes/world.tscn").instantiate()
	_tree.root.add_child(world)
	await _frames(10)
	var p: Player = world.player
	_tree._lower_chapters_read([world])  # about the stairs: no huddle cuts in
	_tree._books_read([world])
	var times := []
	# 22 down to 18: the door's PIN goes through, floor 18 builds at the foot of the stairs.
	world.enter_wing(world.route_index("level_2"))
	var l2 = world.current
	await _frames(20)
	world.db.run_silent("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'SEC-EXIT'")
	l2._update_door()
	var l3 = world.wings.get("level_3")
	_check.call(l3 != null and world.stairs.is_linked(Stairwell.of(l2.stair_door)), "once 22's stairs open, floor 18 builds and its stairs join 22's")
	_check.call(_plate(l2.stair_door, -1) == "21" and _plate(l3.stair_in, 1) == "19", "the landings round them are the real floors: 21 below 22, 19 above 18 (%s, %s)" % [_plate(l2.stair_door, -1), _plate(l3.stair_in, 1)])
	_check.call(Stairwell.of(l2.stair_door).find_children("BadgeReader*", "", false, false).size() >= 2, "every other floor's stair door has a badge reader beside it, lit red")
	var r: Dictionary = await _trip(world, p, l2.stair_door, l3.stair_in, true)
	_check.call(r.ok, "22 to 18: a real body opens 22's stair door, walks down the flights and out through 18's door %s" % [r])
	_check.call(r.passed == ["21", "20", "19"], "on the way it walks past 21, 20 and 19, each landing numbered (%s)" % [r.passed])
	_check.call(r.extras == ["TourCard on 20"], "on 20, a night guard's tour card lies on the landing (%s)" % [r.extras])
	times.append(["22", "18", 4, r.secs])
	_check.call(r.fade == 0.0 and r.handed and world.current == l3 and l3.active, "nothing fades, and the floor hands over once everyone's on 18's landing")
	_check.call(_game().completed_level == "level_2" and _game().next_level == "level_3" and root_net().profile.earned.has("achievement:floor_22"), "floor 22 is complete and earns its unlock")
	_check.call(not world.stairs.is_linked(Stairwell.of(l3.stair_in)) or not _crew_rides(world, Stairwell.of(l3.stair_in)), "and the stairs back up to 22 end at its shut door now")
	# 18 down to 10: Mercer's key.
	l3._on_key_taken(world.players.id_of(p))
	var l4 = world.wings.get("level_4")
	_check.call(l4 != null and world.stairs.is_linked(Stairwell.of(l3.stair_out)), "the key opens 18's stairs down, to 10")
	# 10's door stays locked from the stairs: the crew come in by the way in (way_in_tests).
	r = await _trip(world, p, l3.stair_out, l4.stair_in, true, false)
	await _until(func(): return world.current == l4, 300)
	_check.call(r.landed and r.fade == 0.0 and world.current == l4 and l4.active and l4.stair_in.locked, "18 to 10: down the stairs to 10's landing, no fade, and its door locked from the stairs %s" % [r])
	_check.call(r.passed == ["17", "16", "15", "14", "13", "12", "11"], "past every floor from 17 to 11 (%s)" % [r.passed])
	_check.call(r.extras == ["Tape12A on 13"], "on 13, the plate's number is taped over, with 12A in marker, and on no other landing (%s)" % [r.extras])
	times.append(["18", "10", 8, r.secs])
	_check.call(_game().completed_level == "level_3" and _game().next_level == "level_4", "floor 18 is complete, floor 10 is next")
	# 10 down to G: STAIR 1 opens at the accident.
	l4.stair_out.locked = false
	_check.call(_plate(l4.stair_out, -1) == "9" and _plate(l4.g_stair, 1) == "1", "10's stairs go down past 9, and G's up to 1")
	r = await _trip(world, p, l4.stair_out, l4.g_stair, true)
	_check.call(r.ok and r.fade == 0.0 and l4.on_ground and world.current == l4, "10 to G: down the stairs and out by the lifts on G, no fade %s" % [r])
	_check.call(r.passed == ["9", "8", "7", "6", "5", "4", "3", "2", "1"], "past every floor from 9 to 1 (%s)" % [r.passed])
	_check.call(r.extras == ["FirstAidCabinet on 5", "MercerSticky on 4"], "the first-aid cabinet on 5, and a sticky under 4's plate (%s)" % [r.extras])
	times.append(["10", "G", 10, r.secs])
	# G up to 9: locked in at the front, back up STAIR 1.
	l4.prepare_next()
	var l5 = world.wings.get("level_5")
	l4.sync.event("_finish")
	_check.call(await _until(func(): return world.stairs.is_linked(Stairwell.of(l5.stair_in)) and not p.input_locked, 1800), "after WARDEN's lines, STAIR 1 goes up to 9 and the crew can move")
	_check.call(_plate(l4.g_stair, 1) == "1" and _plate(l5.stair_in, -1) == "8", "G's stairs go up past 1, and 9's down to 8")
	r = await _trip(world, p, l4.g_stair, l5.stair_in, false)
	_check.call(r.ok and r.fade == 0.0 and world.current == l5 and l5.active, "G up to 9: up the stairs and out on 9, no fade %s" % [r])
	_check.call(r.passed == ["1", "2", "3", "4", "5", "6", "7", "8"], "past every floor from 1 to 8 (%s)" % [r.passed])
	_check.call(r.extras == ["MercerSticky on 4", "FirstAidCabinet on 5"], "back up STAIR 1, the same sticky on 4 and cabinet on 5 (%s)" % [r.extras])
	times.append(["G", "9", 9, r.secs])
	_check.call(_game().completed_level == "level_4" and _game().next_level == "level_5", "floor 10 is complete, floor 9 is next")
	# 9 down to B1: once 9 is locked up, B1 builds at the foot of STAIR 2.
	for pz in [l5.passes_puzzle, l5.lockup_puzzle, l5.check_lockup_puzzle]:
		pz.solved = true
	l5._check_done()
	await _frames(10)
	var l6 = world.wings.get("level_6")
	_check.call(l6 != null and world.stairs.is_linked(Stairwell.of(l5.stair_out)), "once 9 is locked up, B1 builds and STAIR 2 goes down to it")
	_check.call(_plate(l5.stair_out, -1) == "8" and _plate(l6.stair_in, 1) == "G", "9's stairs go down past 8, and B1's up to G")
	r = await _trip(world, p, l5.stair_out, l6.stair_in, true)
	_check.call(r.ok and r.fade == 0.0 and world.current == l6 and l6.active, "9 down to B1: down the stairs and out into the cold store, no fade %s" % [r])
	_check.call(r.passed == ["8", "7", "6", "5", "4", "3", "2", "1", "G"], "past every floor from 8 to G (%s)" % [r.passed])
	times.append(["9", "B1", 10, r.secs])
	_check.call(_game().completed_level == "level_5" and _game().next_level == "level_6" and root_net().profile.earned.has("achievement:floor_9"), "floor 9 is complete and earns its unlock, B1 is next")
	# B1 down to B2: once every entry's closed, STAIR 2's gate opens and B2 builds below.
	l6.all_free = true
	l6._on_all_free()
	await _frames(10)
	var l7 = world.wings.get("level_7")
	_check.call(l7 != null and world.stairs.is_linked(Stairwell.of(l6.stair_in)) and l6.stair_gate.is_open, "once B1's echoes are free, its gate opens, B2 builds and STAIR 2 goes on down to it")
	_check.call(_plate(l6.stair_in, -1) == "B2" and _plate(l7.stair_in, 1) == "B1", "B1's stairs go down to B2, and B2's up to B1")
	r = await _trip(world, p, l6.stair_in, l7.stair_in, true)
	_check.call(r.ok and r.fade == 0.0 and world.current == l7 and l7.active, "B1 down to B2: down the last flight and out into the machine room, no fade %s" % [r])
	_check.call(r.passed.is_empty(), "no floors in between (%s)" % [r.passed])
	times.append(["B1", "B2", 1, r.secs])
	_check.call(_game().completed_level == "level_6" and _game().next_level == "level_7" and root_net().profile.earned.has("achievement:floor_b1"), "B1 is complete and earns its unlock, B2 is next")
	_check.call(not l6.active and l7.active, "B1 stands down once the crew's on B2 (its deck, clocks and cold stay behind)")
	for t in times:
		print("    stairs %s to %s: %d storeys, %.1f s from the first step to the landing at walking pace" % t)
	world.queue_free()
	await _tree.process_frame


## Co-op in the World: host and client both walk from 22 down to 18. Play moves to
## 18 on both machines once both are on its landing, not before.
func test_coop_world() -> void:
	print("Stairs: co-op, two machines walk 22 down to 18")
	_game().new_run(22)
	_game().rourke_fate = "killed"
	var worlds: Array = await _tree._coop_worlds(1)
	var machines: Array = await _tree._coop_load(worlds, "res://scenes/world.tscn")
	_tree._lower_chapters_read(machines)
	_tree._books_read(machines)
	var host = machines[0]
	var client = machines[1]
	for w in machines:
		w.enter_wing(w.route_index("level_2"))
	await _frames(20)
	for w in machines:
		w.db.run_silent("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'SEC-EXIT'")
		w.current._update_door()
	var l2: Array = machines.map(func(w): return w.wings["level_2"])
	var l3: Array = machines.map(func(w): return w.wings["level_3"])
	# The host goes first, all the way to 18's landing: play stays on 22 for both.
	var r: Dictionary = await _trip(host, host.player, l2[0].stair_door, l3[0].stair_in, true, false, Vector3(-0.8, 0, -0.9))
	await _frames(20)
	_check.call(r.landed and machines.all(func(w): return w.current.wing_id == "level_2"), "the host alone on 18's landing: play stays on 22 until everyone's down %s" % [r])
	_check.call(not l3[0].stair_in.is_open and l3[0].stair_in.locked, "18's stair door won't open for the first one down")
	r = await _trip(client, client.player, l2[1].stair_door, l3[1].stair_in, true, false, Vector3(0.6, 0, -0.7))
	_check.call(r.landed, "the client walks down too %s" % [r])
	_check.call(await _until(func(): return machines.all(func(w): return w.current.wing_id == "level_3" and w.current.active), 300), "with both on 18's landing, play moves to 18 on both machines")
	var client_id: int = _tree.get_multiplayer(worlds[1].get_path()).get_unique_id()
	var puppet: Node3D = host.players.puppet(client_id)
	_check.call(puppet != null and puppet.global_position.distance_to(client.player.global_position) < 0.6, "the host sees the client on 18's landing, where they are")
	await _tree._coop_close(worlds)


## Co-op on 10 (its G floor is part of it): the host is first down to G's landing;
## the client, following, goes down on the stairs a floor and a half above it. The
## host walks back up off G's stairs onto 10's, past the floor numbered 1, helps
## them up, and both go down; only then is the crew on G.
func test_coop_downed() -> void:
	print("Stairs: co-op, a player downed on the stairs is reached and revived")
	_game().new_run(23)
	var worlds: Array = await _tree._coop_worlds(1)
	var machines: Array = await _tree._coop_load(worlds, "res://scenes/level_4.tscn")
	for l in machines:
		for id in ["easy_sql_update", "easy_sql_insert"]:
			l.get_node("Huddle").done[id] = true
		l.stair_out.locked = false
	var host = machines[0]
	var client = machines[1]
	var client_id: int = _tree.get_multiplayer(worlds[1].get_path()).get_unique_id()
	var up: Node3D = Stairwell.of(host.stair_out)
	var n := Stairwell.storeys_between("10", "G")
	var route := _route(n, -1, Vector3(-0.8, 0, -0.9))
	# Where the client goes down: the half-landing two flights above G's landing, on
	# the side the flight from the floor numbered 2 comes down.
	var downed_at := Vector3(-0.9, -(n - 2) * Stairwell.STOREY - Stairwell.HALF, -5.0)
	var turn := Vector3(0.9, downed_at.y, -5.0)
	# The host walks all the way down to G's landing.
	var r: Dictionary = await _trip(host, host.player, host.stair_out, host.g_stair, true, false, Vector3(-0.8, 0, -0.9))
	await _frames(20)
	_check.call(r.landed and machines.all(func(l): return not l.on_ground), "the host on G's landing, alone: the crew isn't on G yet %s" % [r])
	var cp: Player = client.player
	await _open_from_lobby(client, cp, client.stair_out)
	var ok := true
	for w in route.slice(0, route.find(downed_at) + 1):
		ok = ok and await _walk(cp, func(): return client.stairs.place(cp, Stairwell.of(client.stair_out), w))
	cp.combat.go_down("test")
	await _frames(20)
	_check.call(ok and CrewVitals.is_down(cp) and client.stairs.progress(cp, Stairwell.of(client.stair_out)).e == n - 3, "the client goes down on the stairs, between the landings numbered 2 and 1 (%s)" % [client.stairs.progress(cp, Stairwell.of(client.stair_out))])
	await _frames(20)
	_check.call(machines.all(func(l): return not l.on_ground), "with someone down on the stairs, the crew still isn't on G")
	# Back up past the turn, off G's stairs and onto 10's, to the one who's down.
	var hp: Player = host.player
	var back := true
	var climb: Array = route.slice(route.find(turn), -1)
	climb.reverse()
	climb.append(Vector3(-0.5, downed_at.y, -4.9))
	var puppet: Node3D = host.players.puppet(client_id)
	for w in climb:
		# They lie on the half-landing's turn: where their body is in the way, up
		# against them will do.
		var got: bool = await _walk(hp, func(): return host.stairs.place(hp, up, w))
		back = back and (got or hp.global_position.distance_to(puppet.global_position) < 1.0)
	_check.call(back and hp.global_position.distance_to(puppet.global_position) < 1.6, "the host walks back up onto 10's stairs, counting back up past 1, and reaches them (%.1f m, %s)" % [hp.global_position.distance_to(puppet.global_position), host.stairs.progress(hp, up)])
	hp.inventory.add(FirstAidCabinet.ITEM)
	_hold(hp, FirstAidCabinet.ITEM)
	puppet.interact(hp)
	_check.call(await _until(func(): return not CrewVitals.is_down(cp) and cp.health > 0.0, int((CrewVitals.KIT_TIME + 1.0) * 60)), "and patches them up with a first-aid kit")
	# Both down to G's landing.
	var done := [false, false]
	var where := ["", ""]
	var walkers := [[host, hp, 0, Vector3(-0.8, 0, -0.9)], [client, cp, 1, Vector3(0.6, 0, -0.7)]]
	for wk in walkers:
		var w_level = wk[0]
		var w_p: Player = wk[1]
		var i: int = wk[2]
		var walk := func():
			var good := true
			for w in _route(n, -1, wk[3]).slice(route.find(turn)):
				good = good and await _walk(w_p, func(): return w_level.stairs.place(w_p, Stairwell.of(w_level.stair_out), w))
				if not good and where[i] == "":
					where[i] = "short of %s at %s" % [w, Stairwell.of(w_level.g_stair).global_transform.affine_inverse() * w_p.global_position]
			done[i] = good
		walk.call()
	_check.call(await _until(func(): return done[0] and done[1], 1800), "both walk down to G's landing %s" % [where])
	_check.call(await _until(func(): return machines.all(func(l): return l.on_ground), 300), "and with everyone there, the crew is on G on both machines")
	await _tree._coop_close(worlds)


func root_net() -> Node:
	return _tree.root.get_node("/root/Net")


## What a copied landing's plate says (Stairwell.relabel).
func _plate(door: Door, k: int) -> String:
	var l: Label3D = Stairwell.of(door).get_node_or_null("FloorLabel_%s" % (str(k) if k >= 0 else "m%d" % -k))
	return l.text.get_slice("FLOOR ", 1).strip_edges() if l else "?"


func _crew_rides(world: Node, holder: Node3D) -> bool:
	for l in world.stairs._links:
		if (l.upper == holder or l.lower == holder) and l.crew:
			return true
	return false


## One trip, as a player makes it: in the lobby, open `from`'s door, walk onto the
## landing and down (or up) every flight, past each floor's landing, to `to`'s
## landing; then (with `out`) open `to`'s door once it unlocks and walk out into its
## lobby. Reports how far it got, how dark the screen got, whether play handed
## over, the landings walked past (by their numbers), and how long the stairs took.
func _trip(world: Node, p: Player, from: Door, to: Door, down: bool, out := true, spot := Vector3(0, 0, -0.8)) -> Dictionary:
	var a := Stairwell.of(from)
	var b := Stairwell.of(to)
	var start := a  # where the floors in between are walked past
	var n := Stairwell.storeys_between(a.get_meta("floor"), b.get_meta("floor"))
	var r := {"ok": false, "landed": false, "fade": 0.0, "handed": false, "at": "", "end": Vector3.ZERO, "passed": [], "extras": [], "secs": 0.0}
	var wing: Node = world.get("current")
	var fade := [0.0]
	var s := -1 if down else 1
	var stairs: StairLinks = world.stairs
	var watch := func():
		var hud = world.hud
		fade[0] = maxf(fade[0], hud._fade.color.a)
		# On the next landing in the start's stairwell: what it's numbered.
		var local := start.global_transform.affine_inverse() * p.global_position - Vector3(0, s * Stairwell.STOREY, 0)
		if not stairs.progress(p, start).dest and absf(local.y) < 0.3 and local.z < -0.3 and local.z > Stairwell.LANDING_Z:
			var label: Label3D = start.get_node("FloorLabel_%s" % ("m1" if down else "1"))
			var floor_name := label.text.get_slice("FLOOR ", 1).strip_edges()
			if r.passed.is_empty() or r.passed.back() != floor_name:
				r.passed.append(floor_name)
				# What's on that landing (Stairwell.add_extra), where you are.
				for x in start.get_meta("extras", []):
					var on := Stairwell.landing_box().grow(0.5).has_point(start.global_transform.affine_inverse() * x.global_position - Vector3(0, s * Stairwell.STOREY, 0) - Vector3(0, x.get_meta("extra_y"), 0))
					if x.visible and on:
						r.extras.append("%s on %s" % [x.name, floor_name])
	_tree.physics_frame.connect(watch)
	p.input_locked = false
	await _open_from_lobby(world, p, from)
	var ok := true
	var frames := [0]
	var count := func(): frames[0] += 1
	_tree.physics_frame.connect(count)
	for w in _route(n, s, spot):
		ok = ok and await _walk(p, func(): return stairs.place(p, start, w))
		if not ok:
			r.at = "stuck short of %s at %s, %s" % [w, start.global_transform.affine_inverse() * p.global_position, stairs.progress(p, start)]
			break
	_tree.physics_frame.disconnect(count)
	r.secs = frames[0] / float(Engine.physics_ticks_per_second)
	r.end = b.global_transform.affine_inverse() * p.global_position
	r.landed = ok and Stairwell.landing_box().has_point(r.end)
	if r.landed and out:
		ok = await _until(func(): return not to.locked, 300)
		r.handed = ok and world.get("current") != wing or (world.get("current") == wing and wing.get("on_ground") == true)
		if ok:
			to.interact(p)
			await _frames(60)
			ok = to.is_open and await _walk(p, func(): return b.global_transform * Vector3(0.3, 0, 1.6))
			if not ok:
				r.at = "couldn't get out through %s's door (open %s)" % [b.get_meta("floor"), to.is_open]
	r.ok = r.landed and ok
	r.fade = fade[0]
	_tree.physics_frame.disconnect(watch)
	return r


## The way from a stairwell's landing (just inside the door) `n` storeys down
## (`s` -1) or up, to `spot` on the last landing, in the start's space as if the
## stairs were stacked (StairLinks.place puts each point where it is now): each
## storey, along the landing to the flight, down it, across the half-landing,
## down the next to the landing below.
func _route(n: int, s: int, spot: Vector3) -> Array:
	var side := 0.9 * s
	var out := [Vector3(0, 0, -0.9)]
	for m in n:
		var y := m * s * Stairwell.STOREY
		if m > 0:
			out.append(Vector3(side, y, -1.3))
		out.append_array([Vector3(side, y, -2.1), Vector3(side, y + s * Stairwell.HALF, -5.0), Vector3(-side, y + s * Stairwell.HALF, -5.0),
			Vector3(-side, y + s * Stairwell.STOREY, -1.5)])
	out.append(spot + Vector3(0, n * s * Stairwell.STOREY, 0))
	return out


## In `from`'s lobby, clear of the leaf's swing, open the stair door.
func _open_from_lobby(world: Node, p: Player, door: Door) -> void:
	var h := Stairwell.of(door)
	p.global_transform = Transform3D(h.global_basis, h.global_transform * Vector3(0.5, 0.1, 1.6))
	p.velocity = Vector3.ZERO
	await _frames(10)
	if not door.is_open:
		door.interact(p)
		await _frames(60)


## On the keys toward wherever `goal` says (it can move), as a hand would (the
## test's hand: the keyboard's left alone).
func _walk(p: Player, goal: Callable, max_frames := 360, near := 0.3) -> bool:
	p.local_control = false
	for i in max_frames:
		var d: Vector3 = goal.call() - p.global_position
		d.y = 0.0
		if d.length() <= near:
			p.controls.move = Vector2.ZERO
			return true
		p.rotation.y = atan2(-d.x, -d.z)
		p.controls.move = Vector2(0, -1)
		await _tree.physics_frame
	p.controls.move = Vector2.ZERO
	return false


## A mantle (or vault) that takes you past a turn is carried a storey with you, and
## finishes there: it doesn't pull you back to where it started, a storey at a time
## (seen on CI: a teammate mantled onto their helper at the turn and ended up on 10).
func test_mantle_round_the_turn() -> void:
	print("Stairs: a mantle past a turn is carried with you")
	_game().new_run(24)
	var level = load("res://scenes/level_4.tscn").instantiate()
	_tree.root.add_child(level)
	await _frames(20)
	var p: Player = level.player
	p.local_control = false
	var well: Node3D = Stairwell.of(level.stair_out)
	var floor_y := -Stairwell.STOREY - Stairwell.HALF  # the half-landing below 10's
	var before: Dictionary = level.stairs.progress(p, well)
	# Just past the turn and already climbing, before the stairs have counted it.
	p.global_position = well.to_global(Vector3(0.3, floor_y + 0.02, -5.1))
	p.velocity = Vector3.ZERO
	p._start_mantle(well.to_global(Vector3(0.6, floor_y + 0.9, -5.1)))
	await _frames(90)
	var after: Dictionary = level.stairs.progress(p, well)
	var at: Vector3 = well.to_local(p.global_position)
	_check.call(before.e == 0 and after.e == 1 and not after.dest, "over the turn, the stairs count one storey down, once (%s to %s)" % [before, after])
	_check.call(p.state == p.Move.WALK and absf(at.x - 0.6) < 0.2 and absf(at.z + 5.1) < 0.2 and absf(at.y - (floor_y + Stairwell.STOREY)) < 0.2, "and the mantle ends where it was going, on the same step a storey round (%s)" % at)
	level.queue_free()
	await _frames(5)



## What's on landings 20, 5 and 4, word for word (plan/approvals/stair-landings.md),
## and the first-aid cabinet: opened, the kit taken, empty on the next trip past,
## and the kit patching up whoever holds it.
func test_landing_extras() -> void:
	print("Stairs: the tour card on 20, the first-aid cabinet on 5, the sticky on 4")
	_game().new_run(25)
	var level = load("res://scenes/level_4.tscn").instantiate()
	_tree.root.add_child(level)
	await _frames(20)
	var p: Player = level.player
	p.local_control = false
	var well: Node3D = Stairwell.of(level.stair_out)
	var card: Document = well.get_node("TourCard")
	var text := card.plain_text()
	var card_ok := true
	for line in ["HALCYON TOWER SECURITY - NIGHT TOUR CARD",
			"Punch the station clock at every stop on your round. Every stop, every hour. No punch, no round.",
			"Officer: R. Devlin", "Badge: G-0127", "Date: WED 10/15", "Shift: nights",
			"22  Lab corridor  19:02  20:01  21:03  22:04", "18  Stacks  19:21  20:22  21:24  ",
			"IF FOUND, RETURN TO THE guards DESK, GROUND FLOOR.", "turn the radio DOWN in the stacks. trust me."]:
		card_ok = card_ok and text.contains(line)
	var hand: Array = card.lines().filter(func(l): return l.hand or l.has("filled")).map(func(l): return l.get("filled", l.text))
	_check.call(card_ok and card.flat and hand == ["R. Devlin", "G-0127", "WED 10/15", "nights", "guards", "turn the radio DOWN in the stacks. trust me."], "the tour card reads as approved, printed with the blanks and the scribble in hand (%s)" % [hand])
	var sticky: Document = well.get_node("MercerSticky")
	_check.call(sticky.look == "sticky" and sticky.plain_text() == "MON 10/13. Stairs again. The lifts keep a log.\n- H.M." and sticky.lines().all(func(l): return l.hand), "Mercer's sticky: dated, signed H.M., in his hand")
	# Landing 5: the landing below 10's, counted as 5.
	var cab: FirstAidCabinet = well.get_node("FirstAidCabinet")
	Stairwell.count_storeys(well, -4)
	await _frames(2)
	_check.call(cab.visible and Stairwell.landing_for(well, "5") == -1, "counted down to 5, the cabinet is on that landing")
	_check.call(cab.get_prompt(p) == "[E] Open the first-aid cabinet" and cab._seal.visible and cab.find_child("Sticker", true, false).text == "FIRST AID.\nBREAK SEAL IN AN EMERGENCY.", "sealed, with its sticker: E opens it")
	cab.interact(p)
	await _frames(2)
	_check.call(cab.get_prompt(p) == "[E] Take the first-aid kit" and not cab._seal.visible and cab._kit.visible and not p.inventory.has(FirstAidCabinet.ITEM), "open: the seal's broken and the kit's on the shelf")
	cab.interact(p)
	await _frames(2)
	_check.call(p.inventory.has(FirstAidCabinet.ITEM) and Inventory.item_name(FirstAidCabinet.ITEM) == "First-aid kit" and Inventory.ITEMS[FirstAidCabinet.ITEM].about == "Bandages, gauze, smelling salts. One use: you, or a teammate who's down.", "E again takes the first-aid kit")
	_check.call(cab.get_prompt(p) == "[E] " + FirstAidCabinet.CLOSE_PROMPT and not cab._kit.visible, "and then it's empty, and stands open to be shut")
	# The way back up from G passes the same cabinet, on G's stairs.
	var g_well: Node3D = Stairwell.of(level.g_stair)
	var g_cab: FirstAidCabinet = g_well.get_node("FirstAidCabinet")
	Stairwell.count_storeys(g_well, 4)
	await _frames(2)
	_check.call(g_cab.visible and g_cab.get_prompt(p) == "[E] " + FirstAidCabinet.CLOSE_PROMPT and not g_cab._kit.visible and not g_cab._seal.visible, "on the way back up from G, it's the same cabinet: open and empty")
	# The kit in your hands: attack patches you up, once.
	_hold(p, FirstAidCabinet.ITEM)
	p.health = PlayerCombat.MAX_HEALTH
	_check.call(FirstAidCabinet.use_on_self(p) and p.inventory.has(FirstAidCabinet.ITEM), "unhurt, the kit stays in the bag")
	p.health = 35.0
	_check.call(FirstAidCabinet.use_on_self(p) and p.combat.patch_left > 0.0, "hurt, you start patching yourself up")
	_check.call(await _until(func(): return p.health == PlayerCombat.MAX_HEALTH, int((CrewVitals.KIT_TIME + 1.0) * 60)) and not p.inventory.has(FirstAidCabinet.ITEM) and p.inventory.active_item() == "", "a few seconds later you're at full health, and the kit's gone")
	_check.call(level.hud._notice.text == "Patched up. The kit's used up.", "\"Patched up. The kit's used up.\"")
	_check.call(not FirstAidCabinet.use_on_self(p), "with empty hands, attack is a punch again")
	level.queue_free()
	await _frames(5)


## Co-op: E on a downed teammate with the kit in your hands brings them round in
## CrewVitals.KIT_TIME, to full health, even passed out; both hear who patched up whom.
func test_first_aid_coop() -> void:
	print("Stairs: co-op, the first-aid kit on a teammate who's down")
	_game().new_run(26)
	var worlds: Array = await _tree._coop_worlds(1)
	var machines: Array = await _tree._coop_load(worlds, "res://scenes/level_4.tscn")
	var host = machines[0]
	var client = machines[1]
	var client_id: int = _tree.get_multiplayer(worlds[1].get_path()).get_unique_id()
	var hp: Player = host.player
	var cp: Player = client.player
	var crew: CrewVitals = CrewVitals.of(host)
	await _frames(20)
	# The client takes the kit (their press goes to the host).
	var cab: FirstAidCabinet = Stairwell.of(client.stair_out).get_node("FirstAidCabinet")
	cab.interact(cp)
	_check.call(await _until(func(): return FirstAidCabinet.state() == FirstAidCabinet.OPENED, 120), "a client opens the cabinet, through the host")
	cab.interact(cp)
	_check.call(await _until(func(): return FirstAidCabinet.state() == FirstAidCabinet.TAKEN, 120), "and takes the kit")
	var puppet: Node3D = host.players.puppet(client_id)
	var downed := func():
		cp.combat.go_down("test")
		return await _until(func(): return crew.downed.has(client_id), 120)
	_check.call(await downed.call(), "the client goes down")
	hp.inventory.add(FirstAidCabinet.ITEM)
	_hold(hp, "")
	var usual: String = puppet.get_prompt(hp)
	_hold(hp, FirstAidCabinet.ITEM)
	_check.call(usual == "" and puppet.get_prompt(hp) == "[E] Patch them up with the first-aid kit", "no hand up with empty hands; with the kit in your hands, patch them up (%s)" % usual)
	hp.global_position = puppet.global_position + Vector3(-0.8, 0.1, 0)
	await _frames(5)
	puppet.interact(hp)
	_check.call(await _until(func(): return not CrewVitals.is_down(cp) and cp.health == PlayerCombat.MAX_HEALTH, int((CrewVitals.KIT_TIME + 1.0) * 60)), "standing by them a few seconds, they're up, at full health")
	var them: String = root_net().display_name(client_id)
	var me: String = root_net().display_name(1)
	_check.call(host.hud._notice.text == "You patched up %s. The kit's used up." % them and client.hud._notice.text == "%s patched you up." % me, "\"You patched up %s...\" for the host, \"%s patched you up.\" for them (%s / %s)" % [them, me, host.hud._notice.text, client.hud._notice.text])
	_check.call(not hp.inventory.has(FirstAidCabinet.ITEM), "the kit's used up")
	# Passed out: the kit brings them round at once, not after a long hand up.
	_check.call(await downed.call(), "down again")
	client.get_node("Crew").report_unconscious()
	_check.call(await _until(func(): return crew.unconscious.has(client_id), 120), "and passed out")
	hp.inventory.add(FirstAidCabinet.ITEM)
	_hold(hp, FirstAidCabinet.ITEM)
	hp.global_position = puppet.global_position + Vector3(-0.8, 0.1, 0)
	await _frames(5)
	puppet.interact(hp)
	_check.call(await _until(func(): return not CrewVitals.is_down(cp) and cp.health == PlayerCombat.MAX_HEALTH, int((CrewVitals.KIT_TIME + 1.0) * 60)), "the kit brings them round too, to full health")
	await _tree._coop_close(worlds)


## Put `item` in `p`'s hands ("" for empty hands).
func _hold(p: Player, item: String) -> void:
	if p.inventory.active_item() != item:
		p.inventory.use_slot(p.inventory.hotbar.find(item) if item != "" else p.inventory.active)
