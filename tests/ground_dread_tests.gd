extends RefCounted
## Floor G's dread pass (GroundDread, Level 0): the hall's lights come on a
## section ahead of the crew, and the lift's counter counts down as they walk to it.

var t  # the test runner
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the hall's lights and the lift's counter")
	await test_hall_lights()
	await test_lift_counter()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _level() -> Node:
	_game().new_run(5)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	return level


## Someone from the crew, standing at `at` (the floor's space).
func _crew(level: Node3D, at: Vector3) -> Player:
	var p := Player.new()
	p.local_control = false
	p.position = at
	level.add_child(p)
	return p


func _on(d: GroundDread) -> Array:
	var out := []
	for i in d.hall_lights.size():
		out.append(d.hall_lights[i].visible)
	return out


func test_hall_lights() -> void:
	var level = await _level()
	var d: GroundDread = level.dread
	var z: float = G.HALL_Z
	var xs := d.hall_lights.map(func(l): return l.position.x)
	check(d.hall_lights.size() == 4 and xs == [20.0, 28.0, 36.0, 44.0] and d.hall_on, "the hall has four fittings, west to east")
	var links := d.hall_lights.filter(func(l): return l.get_children().any(func(c): return c is LightPanelLink and c.panel != null))
	check(_on(d) == [false, false, false, false] and links.size() == 4, "nobody in the hall: it's dark, and each fitting's panel goes dark with its light")
	# Rourke alone doesn't set them off, nor does a crew standing in the lobby.
	level.rourke.global_position = level.geo.to_global(Vector3(30, 0.1, z))
	var p := _crew(level, Vector3(10, 0.1, z))
	await _frames(20)
	check(_on(d) == [false, false, false, false], "Rourke in the hall doesn't light it, and neither does a crew still in the lobby")
	level.rourke.global_position = level.geo.to_global(G.DESK + Vector3(0, 0, 3))
	var came_on := []
	d.hall_light_on.connect(func(i, _at): came_on.append(i))
	# Down the hall from the lobby: each comes on a section ahead.
	var steps := [[18.0, [true, false, false, false]], [19.5, [true, true, false, false]], [26.5, [true, true, false, false]], [27.5, [true, true, true, false]], [35.5, [true, true, true, true]]]
	var ahead := true
	for s in steps:
		p.global_position = level.geo.to_global(Vector3(s[0], 0.1, z))
		await _frames(4)
		ahead = ahead and _on(d) == s[1]
	check(ahead and came_on == [0, 1, 2, 3], "walking down it, each fitting comes on as the crew come within %.0f m: always one lit section ahead of them (%s)" % [GroundDread.AHEAD, came_on])
	p.global_position = level.geo.to_global(Vector3(10, 0.1, z))
	await _frames(10)
	check(_on(d) == [true, true, true, true], "they stay on behind the crew")
	var sounds: SfxDread = d.get_node_or_null("Sounds")
	check(sounds != null and sounds.heard.count("tube_strike") == 4, "and each one is heard striking as it comes on (%d of 4)" % (sounds.heard.count("tube_strike") if sounds else 0))
	# A lights-table row for the hall would still rule it (it has none tonight).
	level.db.light_changed.emit("hall", false)
	await _frames(2)
	check(_on(d) == [false, false, false, false], "switched off by the lights table, the hall is dark whoever is in it")
	level.db.light_changed.emit("hall", true)
	await _frames(2)
	check(_on(d) == [true, true, true, true], "and switched back on, the fittings the crew have reached are lit")
	level.queue_free()
	await t.process_frame
	# In from the dark passage instead: the lit part spreads both ways from where they come in.
	level = await _level()
	d = level.dread
	p = _crew(level, Vector3(G.PASSAGE_X, 0.1, z))
	await _frames(6)
	check(_on(d) == [false, true, true, true], "coming in by the dark passage lights the hall round them, and not the far end")
	level.db.run_silent("UPDATE lights SET is_on = 0 WHERE id = 'lobby'")
	level.db.sync_world()
	await _frames(2)
	check(_on(d) == [false, true, true, true], "another room's switch leaves the hall as it is")
	level.queue_free()
	await t.process_frame


func test_lift_counter() -> void:
	var level = await _level()
	var d: GroundDread = level.dread
	var z: float = G.HALL_Z
	var art = level.elevator.art
	var shown := func(): return art.get_floor() if art else Elevator.label_of(d.lift_floor)
	var p := _crew(level, Vector3(G.SHUTTER_AT.x - 1.0, 0.1, z))
	await _frames(10)
	check(d.lift_floor > GroundDread.TOP_FLOOR and shown.call() == "G", "until the crew step past the shutter the lift's indicator just says G")
	var labels := []
	d.lift_floor_changed.connect(func(l): labels.append(l))
	p.global_position = level.geo.to_global(Vector3(G.SHUTTER_AT.x + 0.5, 0.1, z))
	await _frames(4)
	check(d.lift_floor == 22 and shown.call() == "22", "one step into the hall and it reads 22: the lift has started down, and nobody called it")
	var x := G.SHUTTER_AT.x + 0.5
	var falling := true
	var last := 22
	while x < G.LIFT_HALL.position.x:
		x += 0.5
		p.global_position = level.geo.to_global(Vector3(x, 0.1, z))
		await _frames(8)  # a walk
		falling = falling and d.lift_floor <= last and last - d.lift_floor <= 1
		last = d.lift_floor
	check(falling and last >= 4 and last <= 6, "it counts down a floor at a time as they walk the hall, and reads %d as the door at the end opens" % last)
	await _frames(90)
	check(d.lift_floor == last, "stand still, and it stops")
	p.global_position = level.geo.to_global(Vector3(30, 0.1, z))
	await _frames(20)
	check(d.lift_floor == last, "walk back, and it waits where it was")
	p.global_position = level.geo.to_global(Vector3(GroundDread.COUNT_TO_X + 1.0, 0.1, z))
	await _frames(4)
	var stepped: bool = d.lift_floor >= last - 1
	await _frames(90)
	check(stepped and d.lift_floor == 1 and shown.call() == "1", "across the lift hall it's down to 1, a floor at a time however fast they went")
	var arrived := [false]
	d.lift_arrived.connect(func(): arrived[0] = true)
	var frames := [0]
	var count := func(): frames[0] += 1
	t.physics_frame.connect(count)
	await d.arrive()
	t.physics_frame.disconnect(count)
	check(arrived[0] and d.lift_floor == 0 and shown.call() == "G" and labels[0] == "22" and labels[labels.size() - 1] == "G" and labels.size() == 23,
		"and with everyone there it reads G: every floor from 22 was shown once (%d)" % labels.size())
	var heard: Array[String] = (d.get_node("Sounds") as SfxDread).heard
	check(heard.has("floor_tick") and heard.back() == "lift_thunk", "the counter's relay ticks as it drops, and the car is heard arriving last")
	level.queue_free()
	await t.process_frame
	# The crew race ahead of the count: it still comes all the way down before the doors open.
	level = await _level()
	d = level.dread
	p = _crew(level, Vector3(G.SHUTTER_AT.x + 3.0, 0.1, z))
	await _frames(6)
	var before: int = d.lift_floor
	level._on_crew_at_elevators()
	await _frames(20)
	var mid: int = d.lift_floor
	var open_early: bool = level.elevator.open_amount > 0.0
	var done := false
	for i in 240:
		await _frames(1)
		if level.elevator.open_amount > 0.0:
			done = true
			break
	check(before >= 20 and mid < before and mid > 0 and not open_early and done and d.lift_floor == 0, "the lift's doors open only once it reads G (it was at %d, then %d)" % [before, mid])
	level.queue_free()
	await t.process_frame
	_game().new_run(5)
