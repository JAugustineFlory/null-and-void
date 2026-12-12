extends RefCounted
## Receiving's platform scale works: step onto its deck and the needle swings to
## what your character weighs, in pounds. Everybody on it adds up, the host
## weighs and every machine reads the same, and it stands on the way out too.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")
const AT: Vector3 = GroundScale.AT


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: receiving's scale")
	test_weights()
	await test_step_on()
	await test_coop()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Stand `p` at `at` (floor G's space, under `floor`).
func _stand(floor: Node3D, p: Player, at: Vector3, yaw: float = PI) -> void:
	p.controls.move = Vector2.ZERO
	p.global_position = floor.to_global(at)
	p.rotation.y = yaw
	p.velocity = Vector3.ZERO
	await _frames(20)


func _settled(scale: GroundScale) -> bool:
	return await t._until(func(): return is_equal_approx(scale.needle.rotation.z, GroundScale.angle_for(scale.reading)), 6.0)


## What each character weighs comes from their body: height, type, build, flesh.
func test_weights() -> void:
	var pounds := {}
	for slug in PlayableCrew.slugs():
		pounds[slug] = CrewBody.of_crew(slug).pounds
	var all: Array = pounds.values()
	check(all.size() == 12 and all.min() >= 90 and all.max() <= 280 and pounds["priya"] == all.min() and pounds["sam"] == all.max(),
		"every character has a weight of their own, from the smallest (%d lb) to the biggest (%d lb)" % [all.min(), all.max()])
	var look := {"body": 1, "height": 1.0, "build": 1.0}
	var base: int = CrewBody.from_look(look).pounds
	check(CrewBody.from_look({"body": 1, "height": 1.05, "build": 1.0}).pounds > base
			and CrewBody.from_look({"body": 1, "height": 1.0, "build": 1.1}).pounds > base
			and CrewBody.from_look({"body": 1, "height": 1.0, "build": 1.0, "shape": {"belly": 1.3}}).pounds > base
			and CrewBody.from_look({"body": 1, "height": 1.0, "build": 1.0, "shape": {"belly": 0.9}}).pounds < base
			and CrewBody.from_look({"body": 2, "height": 1.0, "build": 1.0}).pounds < base,
		"taller, wider and fuller weigh more, and body type 2 a little less")
	check(all.reduce(func(a, b): return a + b) / 2 > GroundScale.PIN / 2 and pounds["sam"] * 6 > GroundScale.PIN
			and all.slice(0).filter(func(w): return w < GroundScale.ROUND / 4).size() == 12,
		"one of anybody is in the dial's first quarter; only a deck full of the biggest reaches the pin")
	check(GroundScale.angle_for(0) == 0.0 and is_equal_approx(GroundScale.angle_for(600), PI) and GroundScale.angle_for(300) < GroundScale.angle_for(301)
			and GroundScale.angle_for(5000) == GroundScale.angle_for(GroundScale.PIN) and GroundScale.angle_for(GroundScale.PIN) < TAU,
		"the needle goes clockwise with the load, half way round at 600 lb, and stops at the pin short of all the way")


## Alone on Level 0: the dial reads nothing, then you.
func test_step_on() -> void:
	_game().new_run(6)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	t._lower_chapters_read([level])
	var scale: GroundScale = level.parcel_scale
	var prop: Node3D = level.geo.get_node_or_null("ParcelScale")
	check(scale != null and prop != null and level.to_local(prop.global_position).distance_to(AT) < 0.001 and G.RECEIVING.has_point(Vector2(AT.x, AT.z))
			and prop.get_child_count() >= 4,
		"receiving's scale has a working dial, on the deck that was always there, and the column and dial are solid")
	var numbers: Array = scale.find_children("*", "Label3D", true, false)
	var in_place := true
	for i in numbers.size():
		var l: Label3D = numbers[i]
		var want := GroundScale.mark(i * 100.0, 0.128)
		in_place = in_place and l.text == str(i * 100) and absf(l.position.x - want.x) < 0.001 and absf(l.position.y - want.y) < 0.001 \
				and l.global_transform.basis.z.dot(level.global_transform.basis * Vector3.FORWARD) > 0.99
	check(numbers.size() == 12 and in_place and numbers.all(func(l): return l.text.is_valid_int()) and numbers[1].position.x < numbers[0].position.x,
		"its face has a number at every hundred pounds, 0 to 1100, clockwise to somebody on the deck, and no words")
	check(scale.reading == 0 and scale.needle.rotation.z == 0.0 and scale.weigh() == 0, "with nobody on it the needle is at 0")
	# Walk onto it from the north: no jump needed, whoever you are.
	await _stand(level, p, AT + Vector3(0, 0.02, -1.3))
	check(scale.reading == 0, "beside it is not on it")
	var mine: CrewBody = p.body
	for body in [CrewBody.smallest(), CrewBody.largest(), mine]:
		p.body = body
		await _stand(level, p, AT + Vector3(0, 0.02, -1.3))
		p.controls.move = Vector2(0, -1)
		var on: bool = await t._until(func(): return level.to_local(p.global_position).z > AT.z - 0.25, 4.0)
		p.controls.move = Vector2.ZERO
		await _frames(20)
		var feet: Vector3 = level.to_local(p.global_position) - AT
		check(on and absf(feet.y - GroundScale.DECK.y) < 0.02 and absf(feet.z) < GroundScale.DECK.z / 2.0 and scale.reading == body.pounds,
			"a %.2f m body walks straight onto the deck (feet %.2f m up) and reads %d lb" % [body.stand, feet.y, scale.reading])
	check(scale.reading == p.body.pounds and p.body.pounds > 90, "and it reads your weight: %d lb" % scale.reading)
	check(level.get_meta("sounds_played", []).any(func(x): return x.kind == GroundScale.SOUND and x.pos.distance_to(AT) < 0.2), "the deck is heard taking the load")
	var swung: bool = await _settled(scale)
	check(swung and is_equal_approx(scale.needle.rotation.z, TAU * p.body.pounds / GroundScale.ROUND), "the needle swings round to it and settles there")
	# The column and the dial's head stop you: you read it, you don't stand in it.
	p.controls.move = Vector2(0, -1)
	await _frames(60)
	p.controls.move = Vector2.ZERO
	check(level.to_local(p.global_position).z < AT.z + GroundScale.DIAL.z - p.body.radius + 0.05 and scale.reading == p.body.pounds, "the column stops you short of the dial, still on the deck")
	# Somebody else's body reads differently.
	for slug in ["priya", "sam"]:
		p.body = CrewBody.of_crew(slug)
		await _frames(5)
		check(scale.reading == CrewBody.of_crew(slug).pounds, "%s reads %d lb" % [slug, scale.reading])
	# In the air over it is not on it.
	p.global_position += Vector3.UP * 0.6
	await _frames(2)
	check(scale.reading == 0, "jump, and for as long as you're in the air it reads nothing")
	await _frames(40)
	check(scale.reading == p.body.pounds, "land, and it reads you again")
	await _stand(level, p, AT + Vector3(1.5, 0.02, -0.5))
	var back: bool = await _settled(scale)
	check(scale.reading == 0 and back and scale.needle.rotation.z == 0.0, "step off and the needle comes back to 0")
	# A crowd, as the host sees it: everybody on the deck adds up, with anybody on
	# their shoulders; one beside the deck or hanging over it alone doesn't count.
	var one: int = CrewBody.new().pounds
	var crowd: Array = []
	var top: float = GroundScale.DECK.y
	for at in [Vector3(-0.2, top, -0.3), Vector3(0.2, top, 0.1), Vector3(0.2, top + 1.85, 0.1), Vector3(-0.2, top + 0.8, 0.3), Vector3(0.6, 0.0, 0.0)]:
		var body := Node3D.new()
		body.position = AT + at
		body.add_to_group("player")
		level.add_child(body)
		crowd.append(body)
	await _frames(3)
	check(scale.reading == one * 3, "two on the deck and one on a pair of shoulders add up (%d lb)" % scale.reading)
	scale.set_physics_process(false)
	scale._read(5000)
	var pinned: bool = await t._until(func(): return is_equal_approx(scale.needle.rotation.z, GroundScale.angle_for(GroundScale.PIN)), 6.0)
	check(pinned and scale.needle.rotation.z < TAU, "more than the dial holds and the needle stops against the pin")
	for body in crowd:
		body.queue_free()
	level.queue_free()
	await t.process_frame


## Co-op: the host weighs, a client's needle reads the same, and a client's
## character weighs what they weigh on their own machine.
func test_coop() -> void:
	print("Floor G: the scale in co-op")
	_game().new_run(6)
	var worlds: Array = await t._coop_worlds(1)
	var levels: Array = await t._coop_load(worlds, "res://scenes/level_0.tscn")
	t._lower_chapters_read(levels)
	await t._out_of_van(levels)
	var host = levels[0]
	var client = levels[1]
	var hp: Player = host.player
	var cp: Player = client.player
	for l in levels:
		l.player.local_control = false
		l.player.velocity = Vector3.ZERO
	await _stand(client, cp, AT + Vector3(-0.2, 0.12, -0.3))
	var read: bool = await t._until(func(): return levels.all(func(l): return l.parcel_scale.reading == cp.body.pounds), 4.0)
	check(read and cp.body.pounds > 90, "a client steps on: every machine reads what the client's character weighs (%d lb)" % client.parcel_scale.reading)
	await _stand(host, hp, AT + Vector3(0.2, 0.12, 0.2))
	var both: bool = await t._until(func(): return levels.all(func(l): return l.parcel_scale.reading == cp.body.pounds + hp.body.pounds), 4.0)
	check(both, "the host steps on too: the two add up on every machine (%d lb)" % host.parcel_scale.reading)
	var settled: bool = await t._until(func(): return levels.all(func(l): return is_equal_approx(l.parcel_scale.needle.rotation.z, GroundScale.angle_for(l.parcel_scale.reading))), 6.0)
	check(settled and is_equal_approx(client.parcel_scale.needle.rotation.z, host.parcel_scale.needle.rotation.z), "and both needles settle on the same mark")
	await _stand(client, cp, AT + Vector3(-1.5, 0.02, -0.5))
	var off: bool = await t._until(func(): return levels.all(func(l): return l.parcel_scale.reading == hp.body.pounds), 4.0)
	check(off, "the client steps off and it reads the host alone, everywhere")
	await t._coop_close(worlds)


## The way out: the scale stands where it stood, and still works.
func test_way_out() -> void:
	print("Floor G: the scale on the way out")
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	var scale: GroundScale = level.g_parcel_scale
	check(scale != null and scale.reading == 0 and level.g_root.to_local(scale.needle.global_position).distance_to(AT + GroundScale.DIAL) < 0.02
			and level.g_geo.has_node("ParcelScale"),
		"on the way out receiving's scale stands where it stood, reading nothing")
	await _stand(level.g_root, p, AT + Vector3(0, 0.12, -0.1))
	var read: bool = await t._until(func(): return scale.reading == p.body.pounds, 4.0)
	check(read and scale.reading > 90, "and weighs you the same (%d lb)" % scale.reading)
	level.queue_free()
	await t.process_frame
