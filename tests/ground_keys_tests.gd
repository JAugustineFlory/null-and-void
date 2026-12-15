extends RefCounted
## Floor G's staff keys (GroundKeys): a ring of three tagged keys in the security
## post's key cabinet. Taken, it makes ordinary doors of three staff rooms nobody
## could get into (visitor badges, the janitor's closet, the kitchen), for the
## whole crew, in co-op and on the way back. It says nothing new: the kit's own
## pick-up line, the doors' own signs on its tags, the doors' own prompts.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the staff keys")
	await test_first_night()
	await test_coop()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Level 0 with its player out of the van, hands empty.
func _level(run_seed: int) -> Node:
	_game().new_run(run_seed)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	t._lower_chapters_read([level])
	return level


## How often sound `kind` has played anywhere on `level`.
func _heard(level: Node, kind: String) -> int:
	var n := 0
	for node in [level] + level.find_children("*", "", true, false):
		for s in node.get_meta("sounds_played", []):
			if s.kind == kind:
				n += 1
	return n


## Walk `p` from `from` towards `to` (floor G's space under `g`): true once inside `room`.
func _walk_in(g: Node3D, p: Player, from: Vector3, to: Vector3, room: Rect2, seconds := 5.0) -> bool:
	p.controls.crouch = false
	p.global_position = g.to_global(from + Vector3(0, 0.05, 0))
	p.velocity = Vector3.ZERO
	await _frames(10)
	var goal := g.to_global(to)
	for i in int(seconds * 60):
		var here := g.to_local(p.global_position)
		if room.grow(-0.5).has_point(Vector2(here.x, here.z)):
			p.controls.move = Vector2.ZERO
			return true
		var d := goal - p.global_position
		p.rotation.y = atan2(-d.x, -d.z)
		p.controls.move = Vector2(0, -1)
		await _frames(1)
	p.controls.move = Vector2.ZERO
	return false


## Each of the ring's doors: [id, a spot 1.2 m outside it, a spot well inside, its room].
func _ways_in() -> Array:
	var badges := Vector3(G.VISITOR_DOOR.x, 0, G.VISITOR_DOOR.y)
	var janitor := Vector3(G.JANITOR_DOOR_X, 0, G.JANITOR.end.y)
	var kitchen := Vector3(G.KITCHEN_DOOR.x, 0, G.KITCHEN_DOOR.y)
	return [
		["VISITOR-BADGES", badges + Vector3(1.2, 0, 0), badges + Vector3(-2.5, 0, 0), G.VISITOR_BADGES],
		["JANITOR", janitor + Vector3(0, 0, 1.2), janitor + Vector3(0, 0, -2.0), G.JANITOR],
		["KITCHEN", kitchen + Vector3(0, 0, 1.2), kitchen + Vector3(0, 0, -2.5), G.KITCHEN],
	]


func test_first_night() -> void:
	var level = await _level(6)
	var p: Player = level.player
	var keys: GroundKeys = level.keys
	var ring: Interactable = keys.ring
	check(GroundKeys.DOORS.all(func(id): return G.LOCKED.has(id) and level.doors[id].locked and level.doors[id].get_prompt(p) == "Locked"),
		"visitor badges, the janitor's closet and the kitchen are locked for the night")
	check(G.SECURITY.has_point(Vector2(G.KEY_CABINET.x, G.KEY_CABINET.z)) and keys.cabinet != null and not keys.cabinet.is_open and not keys.cabinet.locked,
		"the security post's key cabinet is on its wall, shut, and opens like any cabinet")
	check(not keys.taken and ring.visible and ring.get_prompt(p) == "" and keys.ring.aim.disabled,
		"its ring of staff keys can't be reached, or even aimed at, while the cabinet is shut")
	# Nothing inside shows through the shut door: every hook, key and tag is behind it.
	var face: float = G.KEY_CABINET.x - 0.1
	var model: MeshInstance3D = ring.find_child("KeyRingModel", true, false)
	var reach: AABB = level.global_transform.affine_inverse() * (model.global_transform * model.get_aabb())
	check(reach.position.x > face + 0.02 and reach.end.x < G.KEY_CABINET.x, "the ring hangs inside the cabinet, clear of its door (%.3f behind it)" % (reach.position.x - face))
	keys.cabinet.interact(p)
	await _frames(30)
	check(keys.cabinet.is_open and ring.get_prompt(p) == "[E] Pick up the key ring" and not keys.ring.aim.disabled,
		"open the cabinet and the ring is there to take: \"%s\"" % ring.get_prompt(p))
	check(ring.get_prompt(p) == "[E] " + KitWords.say("pick_up", [Inventory.item_name("stair_key").to_lower()]),
		"in words the game already has: the kit's pick-up line and floor 18's key ring")
	var tags: Array = ring.find_children("KeyTag_*", "Label3D", true, false).map(func(l): return l.text)
	var signs: Array = level.find_children("*", "Label3D", true, false).map(func(l): return l.text)
	check(tags == ["VISITOR BADGES", "JANITOR", "KITCHEN"] and tags.all(func(w): return signs.count(w) >= 2),
		"its three tags are the three doors' own signs, word for word %s" % [tags])
	keys.cabinet.interact(p)
	await _frames(30)
	check(not keys.cabinet.is_open and ring.get_prompt(p) == "" and keys.ring.aim.disabled, "shut the cabinet again and the ring is out of reach again")
	keys.cabinet.interact(p)
	await _frames(30)
	var carried_before: Array = Array(p.inventory.items).duplicate()
	var hotbar_before: Array = Array(p.inventory.hotbar).duplicate()
	ring.interact(p)
	await _frames(10)
	check(keys.taken and not ring.visible and ring.get_prompt(p) == "" and keys.ring.aim.disabled and _heard(level, "keys") == 1,
		"E takes the ring off its hook, with a jingle, and it's gone from the cabinet")
	check(Array(p.inventory.items) == carried_before + ["staff_keys"] and Inventory.WORN.has("staff_keys") and Array(p.inventory.hotbar) == hotbar_before and not Inventory.GEAR.has("staff_keys"),
		"whoever takes it carries it, worn like the visitor badge: it takes up no hand and no hotbar slot %s" % [Array(p.inventory.items)])
	check(Inventory.item_name("staff_keys") == "Staff keys" and Inventory.ITEMS["staff_keys"].about == "Three keys on a ring, tagged VISITOR BADGES, JANITOR and KITCHEN.",
		"the inventory names it as approved: \"%s  -  %s\"" % [Inventory.item_name("staff_keys"), Inventory.ITEMS["staff_keys"].about])
	check(GroundKeys.DOORS.all(func(id): return not level.doors[id].locked and level.doors[id].get_prompt(p) == "[E] Open the door"),
		"and the three doors on its tags are ordinary doors now: \"Open the door\"")
	var others: Array = G.LOCKED.filter(func(id): return not GroundKeys.DOORS.has(id))
	check(others.size() == 5 and others.all(func(id): return level.doors[id].locked and level.doors[id].get_prompt(p) == "Locked"), "every other staff room is as locked as it was")
	check(level.keys.carried() == {"taken": true, "open": []}, "taken, with no door opened yet, is what the floor remembers")
	# Each door opens, a key turning in it the first time only, and the room behind is walked into.
	for way in _ways_in():
		var door: Door = level.doors[way[0]]
		var heard := _heard(level, "keys")
		p.global_position = level.to_global(way[1] + Vector3(0, 0.05, 0))
		await _frames(5)
		door.interact(p)
		await _frames(50)
		var first := _heard(level, "keys") - heard
		var inside: bool = await _walk_in(level, p, way[1], way[2], way[3])
		check(door.is_open and first == 1 and inside, "%s: a key turns, the door opens, and the crew walks in" % way[0])
		door.interact(p)
		await _frames(50)
		door.interact(p)
		await _frames(50)
		check(door.is_open and _heard(level, "keys") - heard == 1, "%s: shut and opened again from inside, with no key this time" % way[0])
	level.doors["KITCHEN"].interact(p)
	await _frames(50)
	var was: Dictionary = GroundCarry.read(level)
	check(was.get("keys") == {"taken": true, "open": ["VISITOR-BADGES", "JANITOR"]}, "the floor's record for the way back: the ring taken, two doors left open, the kitchen's shut (%s)" % [was.get("keys")])
	level.queue_free()
	await t.process_frame


func test_coop() -> void:
	print("Floor G: the staff keys in co-op")
	_game().new_run(6)
	var worlds: Array = await t._coop_worlds(1)
	var levels: Array = await t._coop_load(worlds, "res://scenes/level_0.tscn")
	t._lower_chapters_read(levels)
	await t._out_of_van(levels)
	var host = levels[0]
	var client = levels[1]
	for l in levels:
		l.player.local_control = false
		l.player.velocity = Vector3.ZERO
	client.keys.ring.interact(client.player)
	await _frames(20)
	check(levels.all(func(l): return not l.keys.taken), "in co-op a client can't take the ring through the shut cabinet")
	client.keys.cabinet.interact(client.player)
	var opened: bool = await t._until(func(): return levels.all(func(l): return l.keys.cabinet.is_open and not l.keys.ring.aim.disabled), 4.0)
	client.keys.ring.interact(client.player)
	var took: bool = await t._until(func(): return levels.all(func(l): return l.keys.taken), 4.0)
	check(opened and took and levels.all(func(l): return not l.keys.ring.visible and GroundKeys.DOORS.all(func(id): return not l.doors[id].locked)),
		"a client opens the cabinet and takes the ring: it's gone, and the three doors are unlocked, on every machine")
	check(host.doors["KITCHEN"].get_prompt(host.player) == "[E] Open the door" and client.doors["KITCHEN"].get_prompt(client.player) == "[E] Open the door",
		"so the host, who never touched the ring, can open the kitchen too")
	host.doors["JANITOR"].interact(host.player)
	var swung: bool = await t._until(func(): return levels.all(func(l): return l.doors["JANITOR"].is_open), 4.0)
	await _frames(20)
	check(swung and GroundCarry.read(host) == GroundCarry.read(client) and GroundCarry.read(host).keys == {"taken": true, "open": ["JANITOR"]},
		"the host opens the janitor's closet, and both machines read the same floor")
	await t._coop_close(worlds)


func test_way_out() -> void:
	print("Floor G: the staff keys on the way out")
	# Nobody took the ring on the way in: it still hangs there, and still works.
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	p.inventory = Inventory.new()
	var keys: GroundKeys = level.g_keys
	var door := func(id: String) -> Door: return level.g_root.get_node("Door_G-" + id)
	check(not keys.taken and keys.ring.visible and keys.cabinet != null and GroundKeys.DOORS.all(func(id): return door.call(id).locked),
		"with no record, the ring hangs in its cabinet and its three doors are locked")
	keys.cabinet.interact(p)
	await _frames(30)
	keys.ring.interact(p)
	await _frames(10)
	check(keys.taken and GroundKeys.DOORS.all(func(id): return not door.call(id).locked and door.call(id).get_prompt(p) == "[E] Open the door"),
		"taken on the way out instead, it opens the same three rooms")
	level.queue_free()
	await t.process_frame

	# A crew that took it on the way in, and left the janitor's closet standing open.
	_game().new_run(6)
	_game().ground = {"keys": {"taken": true, "open": ["JANITOR"]}}
	level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	p = level.player
	p.local_control = false
	keys = level.g_keys
	door = func(id: String) -> Door: return level.g_root.get_node("Door_G-" + id)
	check(keys.taken and not keys.ring.visible and keys.ring.get_prompt(p) == "" and _heard(level, "keys") == 0, "taken on the way in: the hook is bare on the way out, and nothing jingles")
	check(GroundKeys.DOORS.all(func(id): return not door.call(id).locked) and door.call("JANITOR").is_open and not door.call("KITCHEN").is_open and not door.call("VISITOR-BADGES").is_open,
		"the three rooms are still unlocked, and the closet's door still stands open as they left it")
	var others: Array = G.LOCKED.filter(func(id): return not GroundKeys.DOORS.has(id) and id not in ["FACILITIES", "FACILITIES-MANAGER"])
	check(others.all(func(id): return door.call(id).locked), "every other staff room is still locked")
	# Somewhere to shut the Custodian out: it can't open a door.
	var kitchen: Door = door.call("KITCHEN")
	p.global_position = level.g_root.to_global(Vector3(G.KITCHEN_DOOR.x, 0.05, G.KITCHEN_DOOR.y + 1.2))
	await _frames(5)
	kitchen.interact(p)
	await _frames(50)
	var inside: bool = await _walk_in(level.g_root, p, Vector3(G.KITCHEN_DOOR.x, 0, G.KITCHEN_DOOR.y + 1.2), Vector3(G.KITCHEN_DOOR.x, 0, G.KITCHEN_DOOR.y - 2.5), G.KITCHEN)
	kitchen.interact(p)
	await _frames(50)
	check(inside and not kitchen.is_open and kitchen.get_prompt(p) == "[E] Open the door", "the crew can walk into the kitchen and shut its door behind them")
	level.queue_free()
	await t.process_frame
