extends RefCounted
## Floor G's loading dock (S3): receiving's roll-up door is down, a crowbar left
## in its gears. Pull it out and the hand chain lifts the door a metre: a crawl
## under it, into the dock bay. The same pieces worked by a client in co-op, and
## standing on the way out.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the roll-up door and the dock bay")
	test_shape()
	await test_first_night()
	await test_hands_full()
	await test_coop()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Level 0 with its player out of the van, as `body`, hands empty.
func _level(run_seed: int, body: CrewBody) -> Node:
	_game().new_run(run_seed)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.body = body
	p.inventory = Inventory.new()
	t._lower_chapters_read([level])
	return level


## Stand `p` at `at` (level space), looking along -Z turned by `yaw`.
func _stand(level: Node3D, p: Player, at: Vector2, yaw: float = 0.0) -> void:
	p.controls.crouch = false
	p.controls.move = Vector2.ZERO
	p.global_position = level.to_global(Vector3(at.x, 0.05, at.y))
	p.rotation.y = yaw
	p.velocity = Vector3.ZERO
	await _frames(20)


## Hold crouch and head for `to` (level space): true once there.
func _crawl_to(level: Node3D, p: Player, to: Vector2, seconds: float = 8.0) -> bool:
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


func test_shape() -> void:
	var bay: Rect2 = G.DOCK_BAY
	var door: Vector3 = G.ROLLUP_DOOR
	var leaf: Vector3 = G.ROLLUP_DOOR_SIZE
	var hole: Vector2 = G.ROLLUP_OPENING
	var others: Array = G.rooms().map(func(r): return r[0]).filter(func(r: Rect2): return r != bay)
	check(is_equal_approx(bay.end.y, G.RECEIVING.position.y) and bay.position.x > G.RECEIVING.position.x and bay.end.x < G.RECEIVING.end.x
			and not others.any(func(r: Rect2): return r.intersects(bay)) and bay.size.x >= 6.0 and bay.size.y >= 4.0,
		"the dock bay lies behind receiving's north wall, on nobody else's ground (%.0f x %.0f m)" % [bay.size.x, bay.size.y])
	check(leaf.x >= hole.x + 0.19 and leaf.y >= hole.y + 0.09 and absf(door.y - leaf.y / 2.0) < 0.001 and door.x - hole.x / 2.0 > bay.position.x + 1.0 and door.x + hole.x / 2.0 < bay.end.x - 1.0,
		"the roll-up door stands on the floor and laps its opening at both sides and over its head")
	var crawl: float = CrewBody.largest().crawl
	check(GroundDock.LIFT >= 1.0 and GroundDock.LIFT > crawl + 0.05 and GroundDock.LIFT < CrewBody.smallest().crouch,
		"the chain lifts it %.1f m: a crawl for the largest of the crew (%.2f m down), and nobody walks under" % [GroundDock.LIFT, crawl])
	var guide: float = door.x + leaf.x / 2.0 + 0.09
	var cage: float = G.PARCEL_CAGE.position.x
	var gears: Vector3 = GroundDock.GEARS
	var chain: Vector3 = GroundDock.CHAIN
	check(chain.x - GroundDock.CHAIN_SIZE.x / 2.0 > guide and chain.x + GroundDock.CHAIN_SIZE.x / 2.0 < gears.x - 0.4 - 0.05 and gears.x + 0.4 < cage - 0.3
			and gears.y > 1.0 and gears.y < 1.6 and chain.y - GroundDock.CHAIN_SIZE.y / 2.0 >= 0.4 and chain.y + GroundDock.CHAIN_SIZE.y / 2.0 <= 2.05,
		"the chain hangs by the door's guide and the gears are on the wall beside it, each in reach and clear of the other and of the cage")
	var cord: Vector3 = G.SPARE_CORDS[-1][0]
	var bin := Rect2(GroundDock.BIN.x - GroundDock.BIN_SIZE.x / 2.0, GroundDock.BIN.z - GroundDock.BIN_SIZE.z / 2.0, GroundDock.BIN_SIZE.x, GroundDock.BIN_SIZE.z)
	check(G.SPARE_CORDS.size() == 4 and bay.grow(-0.2).has_point(Vector2(cord.x, cord.z)) and not bin.grow(0.15).has_point(Vector2(cord.x, cord.z)) and cord.z < bin.position.y,
		"one of the spare terminal's cord places is out in the bay, beyond the bin")


## Alone, as the largest of the crew: the door down, the chain held, the crowbar
## out, the chain pulled, under the door and back.
func test_first_night() -> void:
	var level = await _level(6, CrewBody.largest())
	var p: Player = level.player
	var dock: GroundDock = level.dock
	var door: Shutter = dock.door
	var inside := Vector2(G.ROLLUP_DOOR.x, G.RECEIVING.position.y + 1.6)
	var outside := Vector2(G.ROLLUP_DOOR.x, G.DOCK_BAY.end.y - 1.6)

	# Down, and nobody gets by it.
	var at: Vector3 = level.to_local(door.global_position)
	check(door.gap() == 0.0 and door.jammed and dock.gears.jammed and at.distance_to(G.ROLLUP_DOOR) < 0.001 and not level.geo.has_node("RollUpDoor") and not level.geo.is_ancestor_of(door),
		"the first night receiving's roll-up door is down, and it's a door that can move (not one of the floor's fixed pieces)")
	check(level.geo.has_node("TruckDoor") and level.geo.has_node("DockBin") and level.geo.has_node("DockLamp") and not level.doors["RECEIVING"].locked,
		"behind it the dock bay has its truck door (down), a bin and one lamp; receiving's own door isn't locked")
	await _stand(level, p, inside)
	var blocked: bool = not await _crawl_to(level, p, outside, 3.0)
	check(blocked and level.to_local(p.global_position).z > G.RECEIVING.position.y, "down, nobody gets under it")

	# The chain won't move; the gears say why to anyone who looks.
	await _stand(level, p, inside)
	var held: String = dock.chain.get_prompt(p)
	dock.chain.interact(p)
	await _frames(10)
	check(held == GroundDock.WONT_MOVE and not dock.chain.is_open and door.gap() == 0.0, "its hand chain says \"%s\" and pulling does nothing" % held)
	var stuck: Node3D = dock.gears.get_node("Stuck")
	var pull: String = dock.gears.get_prompt(p)
	check(stuck.visible and stuck.get_child_count() > 0 and pull == "[E] " + KitWords.say("unjam", [KitWords.item("crowbar")]) and dock.gears.turn_speed == 0.0,
		"there's a crowbar stuck in its gears, which stand still: \"%s\"" % pull)

	# Out it comes: a crowbar in hand, the gears free, the chain ready.
	dock.gears.interact(p)
	await _frames(10)
	check(not dock.gears.jammed and not door.jammed and not stuck.visible and p.inventory.has("crowbar") and door.gap() == 0.0,
		"pulled out, the crowbar is yours and the door hasn't moved yet")
	var ready: String = dock.chain.get_prompt(p)
	check(dock.gears.get_prompt(p) == "" and dock.gears.turn_speed == 0.0 and ready == "[E] " + GroundDock.PULL,
		"the freed gears say nothing more and stand still; the chain now says \"%s\"" % ready)
	check(level.vents.gate.get_prompt(p) == "[E] " + GroundVents.PRY, "and that crowbar is one that opens the padlocked gate in the ducts: a second way to it")

	# The chain: hand over hand, the gears turning, up to a metre and no further.
	dock.chain.interact(p)
	await _frames(30)
	var rising: bool = door.gap() > 0.05 and door.gap() < GroundDock.LIFT and dock.gears.turn_speed > 0.0 and not dock.is_lifted()
	var took := 0.5
	while not dock.is_lifted() and took < 8.0:
		await _frames(6)
		took += 0.1
	await _frames(10)
	check(rising and dock.is_lifted() and absf(door.gap() - GroundDock.LIFT) < 0.005 and took > 2.0 and took < 5.0 and dock.gears.turn_speed == 0.0,
		"pulled, the chain lifts the door hand over hand, the gears turning, to %.2f m in %.1f s, and there it stays" % [door.gap(), took])
	check(door.get_meta("sounds_played", []).any(func(x): return x.kind == "chain_hoist") and not door.get_meta("sounds_played", []).any(func(x): return x.kind == "door_motor"),
		"it rattles up on its chain, not a motor")
	check(dock.chain.get_prompt(p) == "" and dock.gears.get_prompt(p) == "" and not door.is_open(), "the chain has no more to give: the door is up as far as it goes")

	# Under it, as the largest of the crew, and back.
	await _stand(level, p, inside)
	var walked: bool = not await _walk_to(level, p, outside, 2.0)
	await _stand(level, p, inside)
	var through: bool = await _crawl_to(level, p, outside)
	var low: bool = p.crawling
	p.controls.crouch = false
	await _frames(40)
	var up: bool = not p.crouching and G.DOCK_BAY.grow(-0.3).has_point(Vector2(level.to_local(p.global_position).x, level.to_local(p.global_position).z))
	check(walked and through and up, "nobody walks under it; the largest of the crew crawls under into the dock bay and stands up there (crawling %s)" % low)
	var back: bool = await _crawl_to(level, p, inside)
	p.controls.crouch = false
	await _frames(40)
	check(back and not p.crouching, "and crawls back out into receiving")

	# The cord's place out there: on the floor, clear, where a hand reaches it.
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var spot: Array = G.SPARE_CORDS[-1]
	var size: Vector3 = GearPickup.SIZES["power_cord"]
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(spot[0] + Vector3(0, 0.25, 0)), level.to_global(spot[0] + Vector3(0, -0.4, 0)), 0xFFFFFFFF, [level.spare_cord.get_rid()]))
	var box := BoxShape3D.new()
	box.size = size - Vector3(0.02, 0.02, 0.02)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.transform = level.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(spot[1])), spot[0] + Vector3(0, size.y / 2.0 + 0.02, 0))
	q.exclude = [level.spare_cord.get_rid()]
	check(not hit.is_empty() and absf(level.to_local(hit.position).y) < 0.04 and space.intersect_shape(q, 4).is_empty()
			and p._fits(level.to_global(spot[0] + Vector3(0.7, 0.02, 0.0)), p.body.stand),
		"the cord's place in the bay is on its floor, clear, with room to stand beside it")

	# What's found on this floor stays on it.
	GroundVents.leave_gear(p.inventory)
	check(not p.inventory.has("crowbar"), "the crowbar from the gears stays on the ground floor when the crew ride up")
	level.queue_free()
	await t.process_frame


## Walk (no crouch) toward `to`: true once there.
func _walk_to(level: Node3D, p: Player, to: Vector2, seconds: float) -> bool:
	var goal := level.to_global(Vector3(to.x, 0, to.y))
	for i in int(seconds * 60):
		var d := goal - p.global_position
		d.y = 0.0
		if d.length() < 0.2:
			p.controls.move = Vector2.ZERO
			return true
		p.rotation.y = atan2(-d.x, -d.z)
		p.controls.crouch = false
		p.controls.move = Vector2(0, -1)
		await _frames(1)
	p.controls.move = Vector2.ZERO
	return false


## Somebody who already carries the bench's crowbar can still free the gears, and
## the smallest of the crew gets under the door too.
func test_hands_full() -> void:
	var level = await _level(9, CrewBody.smallest())
	var p: Player = level.player
	var dock: GroundDock = level.dock
	level.vents.crowbar.interact(p)
	await _frames(10)
	var mine: bool = p.inventory.has("crowbar") and level.vents.crowbar.taken
	var says: String = dock.gears.get_prompt(p)
	dock.gears.interact(p)
	await _frames(10)
	check(mine and says == "[E] " + KitWords.say("unjam", [KitWords.item("crowbar")]) and not dock.gears.jammed and p.inventory.has("crowbar")
			and p.inventory.items.count("crowbar") == 1 and dock.chain.get_prompt(p) == "[E] " + GroundDock.PULL,
		"someone already carrying the bench's crowbar can still pull this one out (and carries one crowbar, not two)")
	dock.chain.interact(p)
	var lifted: bool = await t._until(func(): return dock.is_lifted(), 8.0)
	await _stand(level, p, Vector2(G.ROLLUP_DOOR.x - 1.0, G.RECEIVING.position.y + 1.6))
	var through: bool = await _crawl_to(level, p, Vector2(G.ROLLUP_DOOR.x - 1.0, G.DOCK_BAY.end.y - 1.6))
	p.controls.crouch = false
	await _frames(40)
	check(lifted and through and not p.crouching, "the smallest of the crew crawls under too, and stands up in the bay")
	level.queue_free()
	await t.process_frame


## A client pulls the crowbar out and the host pulls the chain: every machine has
## the same door.
func test_coop() -> void:
	print("Floor G: the roll-up door in co-op")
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
		l.player.inventory.remove("crowbar")
	client.dock.chain.interact(cp)
	await _frames(20)
	check(levels.all(func(l): return l.dock.gears.jammed and not l.dock.chain.is_open and l.dock.door.gap() == 0.0), "in co-op the chain is held for everyone while the gears are jammed")
	client.dock.gears.interact(cp)
	await _frames(20)
	check(levels.all(func(l): return not l.dock.gears.jammed and not l.dock.door.jammed and not l.dock.chain.stuck and not l.dock.gears.enabled) and cp.inventory.has("crowbar"),
		"a client pulls the crowbar out: the gears are free on every machine, and the crowbar is the client's")
	check(host.dock.chain.get_prompt(hp) == "[E] " + GroundDock.PULL and client.dock.chain.get_prompt(cp) == "[E] " + GroundDock.PULL, "then anyone can pull the chain")
	host.dock.chain.interact(hp)
	var lifted: bool = await t._until(func(): return levels.all(func(l): return l.dock.is_lifted()), 8.0)
	check(lifted and levels.all(func(l): return absf(l.dock.door.gap() - GroundDock.LIFT) < 0.005 and l.dock.chain.is_open),
		"the host pulls it, and the door is up a metre on every machine")
	client.dock.chain.interact(cp)
	await _frames(20)
	check(levels.all(func(l): return absf(l.dock.door.gap() - GroundDock.LIFT) < 0.005), "a second pull changes nothing")
	await t._coop_close(worlds)


## On the way out the dock is as nobody touched it: the door down, the crowbar in
## its gears, and the same way under once it's freed.
func test_way_out() -> void:
	print("Floor G: the roll-up door on the way out")
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	p.inventory = Inventory.new()
	var dock: GroundDock = level.g_dock
	var at: Vector3 = level.g_root.to_local(dock.door.global_position)
	check(dock != null and at.distance_to(G.ROLLUP_DOOR) < 0.001 and dock.gears.jammed and dock.door.gap() == 0.0 and dock.chain.get_prompt(p) == GroundDock.WONT_MOVE
			and level.g_geo.has_node("TruckDoor") and str(dock.door.name).contains("G-"),
		"on the way out receiving's roll-up door stands where it stood, down, a crowbar in its gears")
	dock.gears.interact(p)
	await _frames(10)
	dock.chain.interact(p)
	var lifted: bool = await t._until(func(): return dock.is_lifted(), 8.0)
	check(lifted and p.inventory.has("crowbar") and absf(dock.door.gap() - GroundDock.LIFT) < 0.005, "and it frees and lifts the same way")
	level.queue_free()
	await t.process_frame
