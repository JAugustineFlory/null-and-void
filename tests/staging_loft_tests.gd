extends RefCounted
## Floor 14's staging loft (F3): 3.4 m up in a double-height room, its ladder gone.
## The first one up takes a leg-up off a teammate braced at the boarded bay, or
## stacks staging's two crates alone; then a network cable tied off at the gap for
## everyone else. Every body size, both ways round.

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: the staging loft (F3)")
	await test_loft()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _spawn(level: Node3D, pos: Vector3, body: CrewBody) -> Player:
	var p := Player.new()
	p.local_control = false
	p.body = body
	p.position = pos
	p.rotation.y = PI  # facing south, at the loft
	level.add_child(p)
	return p


func _on_top(level: Node3D, p: Player) -> bool:
	return p.state == Player.Move.WALK and p.is_on_floor() and absf(level.to_local(p.global_position).y - ServerFloor.LOFT_TOP) < 0.1


func test_loft() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	t.root.get_node("Game").new_run(6)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	level.player.seated = false
	level.player.local_control = false
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var mid := Vector3(F.LOFT.get_center().x, F.LOFT_TOP + 0.1, F.LOFT.get_center().y)
	var lid := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(mid), level.to_global(mid + Vector3.UP * 8.0)))
	var room: float = (level.to_local(lid.position).y if not lid.is_empty() else 99.0) - F.LOFT_TOP
	check(room >= CrewBody.largest().stand + 0.5, "staging is double height: %.1f m of standing room on the loft" % room)
	check(level.loft_anchor != null and not level.loft_anchor.fixed and level.crates.size() == 2,
		"a cable ties off at the loft's gap (anyone's from the cable vault), and staging has two crates")
	var face: float = F.LOFT.position.y + 0.01  # the boarded bay's face
	var x: float = (F.LOFT.position.x + F.LOFT_GAP_END) / 2.0

	# The leg-up, both ways round.
	var bodies := [CrewBody.largest(), CrewBody.smallest()]
	var report := []
	for pair in [[bodies[0], bodies[1]], [bodies[1], bodies[0]]]:
		var base := _spawn(level, Vector3(x, 0.05, face - pair[0].radius - 0.12), pair[0])
		var climber := _spawn(level, Vector3(x, 0.05, face - 1.4), pair[1])
		base.controls.crouch = true
		await _frames(15)
		var offered: bool = base.get_prompt(climber) == Player.LEG_UP_PROMPT and climber.can_leg_up(base)
		var up := false
		if offered:
			base.interact(climber)
			for i in 150:
				await _frames(1)
				if _on_top(level, climber):
					up = true
					break
		report.append([offered, up])
		base.free()
		climber.free()
		await _frames(2)
	check(report.all(func(r): return r[0] and r[1]), "braced at the boarded bay, a teammate gives a leg-up onto the loft, the largest and the smallest either way round (%s)" % [report])

	# Up there with a cable: tie it off, and the rest climb it.
	var up_top := _spawn(level, Vector3(x + 1.2, F.LOFT_TOP + 0.05, face + 1.6), bodies[0])
	var below := _spawn(level, Vector3(x, 0.05, face - 0.9), bodies[0])
	await _frames(15)
	var anchor: CableAnchor = level.loft_anchor
	up_top.inventory.add("cable")
	var tie_says: String = anchor.get_prompt(up_top)
	anchor.tie(0, up_top)  # a test's own player: no co-op id to tie it by
	await _frames(2)
	var spent: bool = not up_top.inventory.has("cable")
	below.controls.move = Vector2(0, -1)
	below.controls.jump = true
	var climbed := false
	for i in 360:
		await _frames(1)
		if _on_top(level, below):
			climbed = true
			break
	below.controls.move = Vector2.ZERO
	below.controls.jump = false
	check(tie_says == "[E] " + CableAnchor.TIE and anchor.tied and spent and climbed, "up there with the cable vault's cable, it ties off at the gap, and the largest of the crew climbs it (\"%s\")" % tie_says)
	var untie_says: String = anchor.get_prompt(up_top)
	anchor.untie(0, up_top)
	await _frames(2)
	check(untie_says == "[E] " + CableAnchor.UNTIE and not anchor.tied and up_top.inventory.has("cable"), "untied, the cable's back with whoever untied it")
	up_top.free()
	below.free()
	await _frames(2)

	# Alone, no running jump reaches it: it takes a teammate, or the crates.
	var reached := []
	for b in bodies:
		var alone := _spawn(level, Vector3(x, 0.05, face - 2.0), b)
		await _frames(8)
		var best := 0.0
		for i in 3:
			alone.position = Vector3(x, 0.05, face - 2.0)
			await _frames(3)

			alone.controls.move = Vector2(0, -1)
			alone.controls.sprint = true
			await _frames(20)
			alone.controls.jump = true
			for f in 70:
				await _frames(1)
				var yy: float = level.to_local(alone.global_position).y
				best = maxf(best, yy)
			alone.controls.jump = false
		alone.controls.move = Vector2.ZERO
		reached.append(snappedf(best, 0.01))
		alone.free()
		await _frames(2)
	check(reached.all(func(y): return y < 1.0), "alone, no running jump gets anyone onto the loft (highest %s)" % [reached])

	# Alone: carry both crates over, stack them at the bay, and climb.
	var solo := _spawn(level, Vector3.ZERO, bodies[1])
	var stacked := true
	for c: Crate in level.crates:
		var at: Vector3 = level.to_local(c.global_position)
		solo.position = Vector3(at.x, 0.05, at.z - 0.9)
		solo.rotation.y = PI
		await _frames(8)
		c.pick_up(0, solo)  # a test's own player: no co-op id to pick it up by
		await _frames(2)
		solo.position = Vector3(x, 0.05, face - 0.6 - Crate.SET_AHEAD - 0.02)
		solo.rotation.y = PI
		await _frames(5)
		stacked = stacked and solo.carrying == c and c.set_down(solo)
		await _frames(3)
	var high: float = level.to_local(level.crates[1].global_position).y + Crate.SIZE / 2.0
	solo.position = Vector3(x, 0.05, face - 1.3)
	await _frames(10)
	var made_it := false
	for i in 4:
		solo.controls.move = Vector2(0, -1)
		solo.controls.jump = true
		for f in 80:
			await _frames(1)
			if solo.state == Player.Move.HANG:
				solo.controls.jump = true
			if _on_top(level, solo):
				made_it = true
				break
		if made_it:
			break
	solo.controls.move = Vector2.ZERO
	check(stacked and absf(high - Crate.SIZE * 2.0) < 0.03 and made_it,
		"alone, the smallest of the crew stacks staging's two crates at the bay and climbs onto the loft (stack %.2f m, y %.2f)" % [high, level.to_local(solo.global_position).y])
	solo.free()
	level.free()
