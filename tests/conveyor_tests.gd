extends RefCounted
## Floor 18's Y2: the box conveyor from processing to the records desk. A tunnel the
## largest of the crew crawls, shafts down through two ceilings, an open hatch onto
## a range top; its fuse is out of the plant panel's second circuit. Powered and
## switched on, its bed carries crawlers toward the desk on every machine, it's
## loud, it trips its cutout after RUN_MAX and pulling the fuse stops it at once.

const F := preload("res://scripts/world/archive_floor.gd")
const CV := preload("res://scripts/world/archive_conveyor.gd")

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: the box conveyor")
	await test_conveyor()
	await test_coop_ride()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _load() -> Node3D:
	t.root.get_node("Game").new_run(5)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	return level


## Lay `p` crouched on the tunnel floor at `at` (plan), still.
func _in_tunnel(level: Node3D, p: Player, at: Vector2) -> void:
	p.controls.move = Vector2.ZERO
	p.controls.crouch = true
	p.velocity = Vector3.ZERO
	p._set_stance(p.body.crawl)  # already down: dropped in standing, it'd be pushed out through the floor
	p.global_position = level.to_global(Vector3(at.x, CV.Y + 0.03, at.y))
	await _frames(20)


## Crawl `p` toward `to` (plan), face first; true once there.
func _crawl_to(level: Node3D, p: Player, to: Vector2, seconds := 6.0) -> bool:
	for i in int(seconds * 60):
		var d := to - _plan(level, p)
		if d.length() < 0.2:
			p.controls.move = Vector2.ZERO
			return true
		p.rotation.y = atan2(-d.x, -d.y)
		p.controls.crouch = true
		p.controls.move = Vector2(0, -1)
		await _frames(1)
	p.controls.move = Vector2.ZERO
	return false


func _plan(level: Node3D, p: Node3D) -> Vector2:
	var at: Vector3 = level.to_local(p.global_position)
	return Vector2(at.x, at.z)


func test_conveyor() -> void:
	var level := await _load()
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.inventory = Inventory.new()
	var cv: ArchiveConveyor = level.conveyor
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var down := func(at: Vector2, from: float, to: float) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(Vector3(at.x, from, at.y)), level.to_global(Vector3(at.x, to, at.y)), 0xFFFFFFFF, [p.get_rid()]))

	# The tunnel: over every room's ceiling, and the largest of the crew crawls it end to end.
	check(CV.Y - 0.07 > F.ROOM_H + 0.2 and CV.INNER.y >= CrewBody.largest().crawl + 0.05,
		"the conveyor's tunnel lies over the rooms' ceiling slabs, and the largest of the crew crawls it")
	var tight := []
	for r in CV.RUNS:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var n := maxi(2, int(a.distance_to(b) / 0.5))
		for i in n + 1:
			var at: Vector2 = a.lerp(b, float(i) / n)
			if r[2] != Vector3.ZERO and (i == 0 or i == n) and at.distance_to(CV.RISER) > 0.1 and at.distance_to(CV.CHUTE) > 0.1:
				at = at.move_toward(a.lerp(b, 0.5), 0.45)  # a run's capped end: crawl up to its end cap
			if not p._fits(level.to_global(Vector3(at.x, CV.Y + 0.02, at.y)), p.body.crawl):
				tight.append(at)
	check(tight.is_empty(), "the largest of the crew fits all along it (tight at %s)" % [tight])
	var flowing := CV.RUNS.filter(func(r): return r[2] != Vector3.ZERO)
	var bare := flowing.filter(func(r): return not cv.floors.any(func(b): return CV._on_run(Vector2(b.position.x, b.position.z), r)))
	check(cv.floors.size() >= flowing.size() and bare.is_empty() and cv.floors.all(func(b): return b.constant_linear_velocity == Vector3.ZERO),
		"every run toward the desk has a bed under it, standing still while it's off")
	# The shafts: through processing's and the reading room's ceilings, with rungs.
	var rungs: Array = level.find_children("ShaftRungs*", "MovementVolume", true, false)
	check(rungs.size() >= 2 and rungs.all(func(v): return v.kind == MovementVolume.Kind.CLIMB), "both shafts have rungs to climb")
	for hole in [["processing", CV.RISER], ["reading", CV.CHUTE]]:
		var room: Rect2 = F.rooms()[hole[0]]
		var hit: Dictionary = down.call(hole[1], CV.Y - 0.2, -0.5)
		check(room.grow(-0.6).has_point(hole[1]) and not hit.is_empty() and level.to_local(hit.position).y < 0.05,
			"the %s shaft comes down through its ceiling, inside the room, onto open floor" % hole[0])
		var floor_hit: Dictionary = down.call(hole[1] + Vector2(-2.0, 0), F.ROOM_H + 0.5, 0.0)
		check(not floor_hit.is_empty() and String(floor_hit.collider.name).begins_with("Ceiling"), "the %s ceiling is still there round the shaft" % hole[0])
	# Up each shaft from the room's floor, by its rungs, and into the tunnel.
	for sh in CV.SHAFTS:
		var on: Vector3 = sh[1]
		p.controls.crouch = false
		p._set_stance(p.body.stand)
		p.velocity = Vector3.ZERO
		p.global_position = level.to_global(Vector3(sh[0].x, 0.05, sh[0].y) - on * 0.1)
		p.rotation.y = atan2(-on.x, -on.z)  # facing the rungs
		await _frames(10)
		var climbed := false
		var up := false
		for i in 600:
			p.controls.move = Vector2(0, -1)
			p.controls.jump = not climbed
			climbed = climbed or p.state == Player.Move.CLIMB
			if climbed and p.state == Player.Move.WALK and level.to_local(p.global_position).y > CV.Y - 0.05:
				up = true
				break
			await _frames(1)
		p.controls.move = Vector2.ZERO
		p.controls.jump = false
		check(climbed and up, "the largest of the crew climbs the %s's rungs from the room's floor into the tunnel" % ("riser" if sh[0] == CV.RISER else "chute"))
	# The stacks: the tunnel runs through their walls and its hatch opens onto a range top.
	var range_top: Dictionary = down.call(Vector2(CV.HATCH_X + 0.5, CV.HATCH_Z), CV.Y + 0.5, 3.0)
	check(not range_top.is_empty() and absf(level.to_local(range_top.position).y - 3.6) < 0.05
		and p._fits(level.to_global(Vector3(CV.HATCH_X + 0.5, 3.62, CV.HATCH_Z)), p.body.crouch),
		"its maintenance hatch stands open onto the east range's top, and you climb onto it")
	# Crawl out of the hatch onto the range, and back in.
	await _in_tunnel(level, p, Vector2(CV.RUN_X, CV.HATCH_Z))
	var out_on := await _crawl_to(level, p, Vector2(12.0, CV.HATCH_Z))
	var on_top := level.to_local(p.global_position).y
	var back_in := await _crawl_to(level, p, Vector2(CV.RUN_X, CV.HATCH_Z))
	check(out_on and absf(on_top - 3.6) < 0.05 and back_in and absf(level.to_local(p.global_position).y - CV.Y) < 0.05,
		"the largest of the crew crawls out of the hatch onto the range top (y %.2f), and back in" % on_top)

	# Power: the plant panel's second circuit, its fuse out; a spare lies on the shelf below.
	var box: FuseBox = level.vents.fuse_box
	var slot: FuseSlot = box.slot(CV.CIRCUIT)
	check(slot != null and slot.state == "empty" and not cv.powered() and box.is_live(ArchiveVents.FAN_CIRCUIT),
		"the conveyor's fuse is out of the plant panel; the fan's still in")
	var spare: GearPickup = cv.get_node("Gear_f18_conveyor_fuse")
	check(spare.item == "fuse" and level.to_local(spare.global_position).distance_to(CV.SPARE_FUSE) < 0.05
		and absf(level.to_local(spare.global_position).y - (CV.SPARE_SHELF[0].y + CV.SPARE_SHELF[1].y / 2.0)) < 0.03,
		"a spare fuse lies on the shelf under the panel")
	check(cv.switch.collision_layer == 1 << (VentGrille.AIM_LAYER - 1) and cv.switch.collision_mask == 0, "its switch is something to press, nothing to bump into")
	var label: Array = box.find_children("*", "Label3D", false, false).map(func(l): return l.text.replace("\n", " "))
	check(slot.enabled and CV.LABEL in label and not cv.switch.enabled and cv.switch.get_prompt(p) == "",
		"its slot on the panel is labelled %s; with no fuse in, the switch offers nothing" % CV.LABEL)
	slot._set_state(1, "good")
	await _frames(2)
	check(cv.powered() and cv.can_start() and not cv.running and cv.switch.enabled and cv.switch.get_prompt(p).ends_with(CV.START),
		"with a fuse in, its switch offers to start it (%s)" % cv.switch.get_prompt(p))

	# Running: the bed carries a crawler toward the desk, and the motor's loud.
	var heard := []
	level.noise.connect(func(at, loud): heard.append([level.to_local(at), loud]))
	var start := Vector2(CV.RISER.x + 0.8, CV.CORRIDOR_Z)
	await _in_tunnel(level, p, start)
	var before := _plan(level, p)
	cv._switched()  # (pressed from the loading end; this player's in the tunnel)
	await _frames(60)
	var moved := _plan(level, p) - before
	check(cv.running and moved.x > 0.7 and absf(moved.y) < 0.2,
		"switched on, the bed carries a crawler along the corridor run toward the stacks (%.2f m in 1 s)" % moved.x)
	var motor: AudioStreamPlayer3D = cv.get_node_or_null("Loop_conveyor_motor")
	check(motor != null and motor.stream != null and Sfx.stream("conveyor_motor") != null, "its motor runs, heard at the loading end")
	check(heard.size() >= 1 and heard.all(func(h): return h[0].distance_to(CV.SWITCH_AT) < 0.05 and is_equal_approx(h[1], CV.NOISE_LOUD)),
		"the motor's loud while it runs (%d pulses)" % heard.size())
	# Down the stacks run, the same way.
	await _in_tunnel(level, p, Vector2(CV.RUN_X, -40.0))
	before = _plan(level, p)
	await _frames(60)
	moved = _plan(level, p) - before
	check(moved.y > 0.7 and absf(moved.x) < 0.2, "over the stacks it carries you south, toward the reading room (%.2f m)" % moved.y)
	# Pulling the fuse stops it at once.
	slot._set_state(1, "empty")
	await _frames(2)
	before = _plan(level, p)
	await _frames(40)
	check(not cv.running and not cv.tripped and cv.floors.all(func(b): return b.constant_linear_velocity == Vector3.ZERO)
		and _plan(level, p).distance_to(before) < 0.1 and not is_instance_valid(cv._motor), "pulling its fuse stops the bed and its motor at once, mid-ride")
	check(not cv.can_start(), "with no fuse it won't start")
	cv._switched()
	await _frames(2)
	check(not cv.running, "the switch does nothing without power")

	# The thermal cutout: it trips after RUN_MAX and won't start again for COOL_DOWN.
	slot._set_state(1, "good")
	cv._off = CV.COOL_DOWN
	cv.switch.interact(p)
	await _frames(2)
	check(cv.running and cv.switch.get_prompt(p).ends_with(CV.STOP), "pressed, it runs, and the switch offers to stop it (%s)" % cv.switch.get_prompt(p))
	cv._ran = CV.RUN_MAX - 0.05
	await _frames(10)
	check(not cv.running and cv.tripped, "after %d s it trips its thermal cutout and stops" % CV.RUN_MAX)
	cv._switched()
	await _frames(2)
	check(not cv.running and not cv.can_start(), "tripped, it won't start again straight away")
	cv._off = CV.COOL_DOWN
	check(cv.can_start(), "cooled for %d s, it starts again" % CV.COOL_DOWN)
	# Stopped by hand, the motor's still hot: it cools the same before it runs again.
	cv._switched()
	await _frames(2)
	cv._switched()
	await _frames(2)
	check(not cv.running and not cv.tripped and not cv.can_start(), "switched off by hand, it still has to cool before it runs again")
	level.queue_free()
	await _frames(2)


## Two machines, two crawlers on the bed: the host starts it, and on each machine
## the bed carries that machine's own player toward the desk.
func test_coop_ride() -> void:
	t.root.get_node("Game").new_run(5)
	var worlds: Array = await t._coop_worlds(1)
	var machines: Array = await t._coop_load(worlds, "res://scenes/level_3.tscn")
	var host = machines[0]
	var spots := [Vector2(CV.RUN_X, -44.0), Vector2(CV.RUN_X, -38.0)]
	for i in machines.size():
		var l = machines[i]
		l.player.seated = false
		l.player.local_control = false
		await _in_tunnel(l, l.player, spots[i])
	host.vents.fuse_box.slot(CV.CIRCUIT)._set_state(1, "good")
	for l in machines:
		if l != host:
			l.vents.fuse_box.slot(CV.CIRCUIT)._set_state(1, "good")
	host.conveyor._switched()
	var before: Array = machines.map(func(l): return _plan(l, l.player))
	await _frames(60)
	check(machines.all(func(l): return l.conveyor.running), "the host's switch runs the bed on every machine")
	var moved: Array = []
	for i in machines.size():
		moved.append(_plan(machines[i], machines[i].player).y - before[i].y)
	check(moved.all(func(m): return m > 0.7), "on each machine the bed carries that machine's own crawler toward the desk (%s)" % [moved])
	host.vents.fuse_box.slot(CV.CIRCUIT)._set_state(1, "empty")
	for l in machines:
		if l != host:
			l.vents.fuse_box.slot(CV.CIRCUIT)._set_state(1, "empty")
	await _frames(5)
	check(machines.all(func(l): return not l.conveyor.running), "the fuse out, it stops on every machine")
	await t._coop_close(worlds)
