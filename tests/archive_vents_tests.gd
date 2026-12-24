extends RefCounted
## Floor 18's ventilation (ArchiveVents, environment-play E10): the trunk under the
## north corridor, the stacks spur, the gated east branch to the legal-hold cage, the
## darkroom's stub, the supply fan and its fuse. Crawled by the largest of the crew.

const F := preload("res://scripts/world/archive_floor.gd")

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: ventilation")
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
		if p.is_on_floor() and p.state == Player.Move.WALK and level.to_local(p.global_position).y < ArchiveVents.Y + 0.1:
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


## Stand `p` in the room at `at` (level space, flat), facing `yaw`.
func _stand(level: Node3D, p: Player, at: Vector2, yaw := 0.0) -> void:
	p.controls.crouch = false
	p.velocity = Vector3.ZERO
	p.global_position = level.to_global(Vector3(at.x, 0.05, at.y))
	p.rotation.y = yaw
	await _frames(10)


## Take `pickup` standing `off` from it, and hold it.
func _take(level: Node3D, p: Player, pickup: GearPickup, off: Vector2) -> bool:
	var at: Vector3 = level.to_local(pickup.global_position)
	await _stand(level, p, Vector2(at.x, at.z) + off)
	pickup.interact(p)
	await _frames(3)
	var item: String = pickup.item
	if p.inventory.has(item):
		p.inventory.use_slot(p.inventory.hotbar.find(item))
	return pickup.taken and p.inventory.has(item)


## Every opening is in one room's floor, clear of its walls, and you climb out into
## the same room; the ducts lie under the slab and the largest crawls them; the fan
## stands between the plant room and the rest, the gate on the east branch, and the
## cage's opening inside its wire.
func test_layout() -> void:
	var rooms: Array = F.rooms().values()
	var homeless: Array = ArchiveVents.OPENINGS.filter(func(o): return rooms.filter(func(room: Rect2): return room.grow(-0.6).has_point(o[1])).size() != 1)
	check(homeless.is_empty(), "floor 18: every opening is in one room's floor, clear of its walls (%s)" % [homeless.map(func(o): return o[0])])
	var outs_in_room: bool = ArchiveVents.OPENINGS.all(func(o): return rooms.any(func(room: Rect2): return room.grow(-0.4).has_point(o[1]) and room.grow(-0.4).has_point(o[3])))
	check(outs_in_room, "floor 18: you climb out of each opening into the same room")
	check(ArchiveVents.Y + ArchiveVents.INNER.y + 0.08 <= -0.2 + 0.0001 and ArchiveVents.INNER.y >= CrewBody.largest().crawl + 0.05,
		"the ducts lie under the rooms' 0.2 m floor slab, and the largest of the crew crawls them")
	var cage: Vector2 = ArchiveVents.OPENINGS.filter(func(o): return o[0] == "cage")[0][1]
	var wire: Vector3 = F.staff_piece("legal_hold", "LegalCage")[0]
	check(ArchiveVents.EAST_X < ArchiveVents.FAN.x and ArchiveVents.FAN.x < ArchiveVents.PLANT_X and is_equal_approx(ArchiveVents.GATE.x, ArchiveVents.EAST_X)
		and ArchiveVents.GATE.y > ArchiveVents.TRUNK_Z and ArchiveVents.GATE.y < ArchiveVents.CAGE_Z and cage.x - ArchiveVents.INNER.x / 2.0 > wire.x + 0.03,
		"the fan's between the plant room and the rest of the trunk, the gate's across the east branch, and its end comes up inside the legal-hold cage's wire")
	var lone: Array = ArchiveVents.OPENINGS.filter(func(o): return not ["hand", "crowbar", "screwdriver"].has(o[2]))
	check(lone.is_empty() and ArchiveVents.OPENINGS.filter(func(o): return o[2] == "hand").map(func(o): return o[0]) == ["plant"],
		"only the air handler's filter hatch lifts by hand; the floor grilles take the crowbar, the darkroom's the screwdriver")


## Level 3, alone, as the largest of the crew.
func test_routes() -> void:
	_game().new_run(5)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.inventory = Inventory.new()
	var v: ArchiveVents = level.vents
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var under := func(spot: Vector2) -> String:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(Vector3(spot.x, 1.0, spot.y)), level.to_global(Vector3(spot.x, -2.0, spot.y)), 0xFFFFFFFF, [p.get_rid()]))
		return "" if hit.is_empty() else str(hit.collider.name)
	var spot := {}
	for o in ArchiveVents.OPENINGS:
		spot[o[0]] = o
	var holds: Array = ArchiveVents.OPENINGS.filter(func(o): return under.call(o[1]).begins_with("Grille_"))
	var roomy := 0
	for o in ArchiveVents.OPENINGS:
		if p._fits(level.to_global(Vector3(o[1].x, 0.06, o[1].y)), p.body.crouch) and p._fits(level.to_global(Vector3(o[3].x, 0.02, o[3].y)), p.body.stand):
			roomy += 1
	var n: int = ArchiveVents.OPENINGS.size()
	check(v.openings.size() == n and holds.size() == n and roomy == n, "floor 18: six openings over the ducts, each floor underfoot while shut, with room over it and beside it (%d, %d)" % [holds.size(), roomy])
	var ribbons: Array = level.find_children("*", "VentRibbon", true, false)
	check(v.fan_runs() and ribbons.size() == n and ribbons.all(func(r): return r.blowing), "the supply fan runs, and a ribbon flutters by every opening (%d)" % ribbons.size())
	var hum: SfxFan = v.fan.get_node_or_null("FanSound")
	check(hum != null and hum.running, "and it's heard humming in its duct")
	var words := RegEx.create_from_string("\\b(VENTS?|DUCTS?|GRILLES?)\\b")  # whole words: the memo's power "event" isn't one
	var telltale: Array = level.find_children("*", "Label3D", true, false).filter(func(l): return words.search(l.text.to_upper()) != null).map(func(l): return l.text)
	check(telltale.is_empty(), "nothing says where the ducts are (%s)" % [telltale])
	var printed: Array = v.fuse_box.find_children("*", "Label3D", false, false).map(func(l): return l.text)
	var conveyor := ArchiveConveyor.LABEL.replace(" ", "\n")
	check(printed == ["AIR\nHANDLER", conveyor], "the plant room's panel: the air handler's fuse and the box conveyor's slot, labelled (%s)" % [printed])

	# The stacks' grille: nothing with empty hands; the crowbar's in processing.
	var s: VentGrille = v.openings["stacks"]
	await _stand(level, p, spot["stacks"][3])
	var bare: String = s.get_prompt(p)
	s.interact(p)
	await _frames(3)
	var stays := not s.is_open
	var took: bool = await _take(level, p, v.crowbar, Vector2(0, 0.9))
	var at_bar: Vector3 = level.to_local(v.crowbar.global_position)
	check(bare == "" and stays and took and F.STAFF_ROOMS["processing"][0].has_point(Vector2(at_bar.x, at_bar.z)),
		"the stacks' floor grille says nothing and stays down with empty hands; the crowbar's in processing")
	p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.CROWBAR))  # back in a pocket
	await _stand(level, p, spot["stacks"][3])
	var pocketed: String = s.get_prompt(p)
	p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.CROWBAR))
	var says: String = s.get_prompt(p)
	s.interact(p)
	await _frames(5)
	check(pocketed == VentGrille.TOOL_HINT % "crowbar" and says == "[E] " + ArchiveVents.PRY_GRILLE and s.is_open and s.climb_out.active,
		"with the crowbar in a pocket: \"%s\"; in hand: \"%s\", and the grille comes up" % [pocketed, says])

	# Down, north under the range, west along the trunk, up into the north corridor.
	var down: bool = await _drop_in(level, p, spot["stacks"][1])
	var tee: bool = await _crawl_to(level, p, Vector2(ArchiveVents.SPUR_X, ArchiveVents.TRUNK_Z), 25.0)
	var under_n: bool = await _crawl_to(level, p, spot["north"][1], 8.0)
	var n1: VentGrille = v.openings["north"]
	var push: String = n1.get_prompt(p)
	n1.interact(p)
	await _frames(5)
	var up: bool = await _climb_out(level, p)
	var here: Vector3 = level.to_local(p.global_position)
	check(down and tee and under_n and push == "[E] " + ArchiveVents.PUSH and up and F.NORTH.has_point(Vector2(here.x, here.z)),
		"down through it the largest crawls north to the trunk, and the north corridor's grille pushes up from below (%s)" % here)

	# The east branch: padlocked without the crowbar, pried with it, up in the cage.
	p.inventory = Inventory.new()
	down = await _drop_in(level, p, spot["north"][1])
	await _crawl_to(level, p, Vector2(ArchiveVents.EAST_X, ArchiveVents.TRUNK_Z), 30.0)
	var past_gate: bool = await _crawl_to(level, p, Vector2(ArchiveVents.EAST_X, ArchiveVents.GATE.y + 1.5), 15.0)
	var locked_says: String = v.gate.get_prompt(p)
	v.gate.interact(p)
	await _frames(5)
	check(down and not past_gate and locked_says == ArchiveVents.PADLOCKED and not v.gate.is_open and level.to_local(p.global_position).z < ArchiveVents.GATE.y,
		"east along the trunk and south, the branch is gated: \"%s\", and stays shut with empty hands" % locked_says)
	p.inventory.add(VentGrille.CROWBAR)
	p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.CROWBAR))
	var pry: String = v.gate.get_prompt(p)
	v.gate.interact(p)
	await _frames(10)
	var through: bool = await _crawl_to(level, p, Vector2(ArchiveVents.EAST_X, ArchiveVents.CAGE_Z), 25.0)
	var under_l: bool = await _crawl_to(level, p, spot["cage"][1], 15.0)
	var l: VentGrille = v.openings["cage"]
	l.interact(p)
	await _frames(5)
	up = await _climb_out(level, p)
	here = level.to_local(p.global_position)
	var wire: Vector3 = F.staff_piece("legal_hold", "LegalCage")[0]
	check(pry == "[E] " + ArchiveVents.PRY_GATE and v.gate.is_open and through and under_l and up and F.STAFF_ROOMS["legal_hold"][0].has_point(Vector2(here.x, here.z)) and here.x > wire.x + 0.03,
		"the crowbar takes the padlock off, and the branch comes up inside the legal-hold cage (%s)" % here)

	# The long way, from the plant room: the running fan's a wall.
	p.inventory = Inventory.new()
	await _stand(level, p, spot["plant"][3])
	var g1: VentGrille = v.openings["plant"]
	var lift_says: String = g1.get_prompt(p)
	g1.interact(p)
	await _frames(5)
	down = await _drop_in(level, p, spot["plant"][1])
	await _crawl_to(level, p, Vector2(ArchiveVents.PLANT_X, ArchiveVents.TRUNK_Z), 10.0)
	var past_fan: bool = await _crawl_to(level, p, Vector2(ArchiveVents.FAN.x - 1.5, ArchiveVents.TRUNK_Z), 8.0)
	check(lift_says == "[E] " + ArchiveVents.LIFT and g1.is_open and down and not past_fan and level.to_local(p.global_position).x > ArchiveVents.FAN.x,
		"the air handler's filter hatch lifts out by hand (\"%s\"), but in the trunk the running fan is a wall" % lift_says)

	# The darkroom's stub, north: its grille's screwed down, nothing from below.
	var under_x: bool = await _crawl_to(level, p, Vector2(ArchiveVents.PLANT_X, ArchiveVents.TRUNK_Z), 10.0)
	under_x = await _crawl_to(level, p, spot["darkroom"][1], 15.0) and under_x
	var x: VentGrille = v.openings["darkroom"]
	var from_below: String = x.get_prompt(p)
	x.interact(p)
	await _frames(5)
	check(under_x and from_below == "" and not x.is_open, "north under the darkroom, its grille gives nothing from below")
	await _crawl_to(level, p, Vector2(ArchiveVents.PLANT_X, ArchiveVents.TRUNK_Z), 15.0)
	await _crawl_to(level, p, spot["plant"][1], 10.0)
	up = await _climb_out(level, p)

	# Pull the fan's fuse in the plant room's panel.
	await _stand(level, p, Vector2(ArchiveVents.PANEL.x, ArchiveVents.PANEL.z + 0.8))
	var slot: FuseSlot = v.fuse_box.slot(ArchiveVents.FAN_CIRCUIT)
	var fuse_says: String = slot.get_prompt(p)
	slot.interact(p)
	await _frames(5)
	var fan_shape: CollisionShape3D = v.fan.get_child(0)
	check(up and fuse_says.contains(ArchiveVents.FAN_CIRCUIT) and not v.fan_runs() and p.inventory.has("fuse") and fan_shape.disabled and ribbons.all(func(r): return not r.blowing),
		"by the plant room's door, pulling the air handler's fuse stops the fan, and every ribbon drops (\"%s\")" % fuse_says)
	down = await _drop_in(level, p, spot["plant"][1])
	await _crawl_to(level, p, Vector2(ArchiveVents.PLANT_X, ArchiveVents.TRUNK_Z), 10.0)
	past_fan = await _crawl_to(level, p, Vector2(ArchiveVents.FAN.x - 3.0, ArchiveVents.TRUNK_Z), 20.0)
	check(down and past_fan, "with the fan stopped you crawl past it, west along the trunk (at %s)" % level.to_local(p.global_position))

	# The darkroom from the room: the screwdriver's on the janitor's shelf.
	p.inventory = Inventory.new()
	took = await _take(level, p, v.screwdriver, Vector2(-0.9, 0))
	var at_sd: Vector3 = level.to_local(v.screwdriver.global_position)
	await _stand(level, p, spot["darkroom"][3], PI / 2.0)
	var unscrew: String = x.get_prompt(p)
	x.interact(p)
	await _frames(5)
	check(took and F.STAFF_ROOMS["janitor"][0].has_point(Vector2(at_sd.x, at_sd.z)) and unscrew == "[E] " + VentGrille.UNSCREW and x.is_open,
		"the screwdriver's in the janitor's closet, and in hand it takes the darkroom's grille off (\"%s\")" % unscrew)

	# What's found on 18 stays on 18, but a screwdriver goes on down (floor G's way
	# out needs one: 22's, or this one).
	p.inventory = Inventory.new()
	p.inventory.add(VentGrille.SCREWDRIVER)  # floor 22's, brought down
	p.inventory.add(VentGrille.CROWBAR)
	p.inventory.add("fuse")
	ArchiveVents.leave_gear(p.inventory)  # what level_3._on_exit runs on every machine
	check(not p.inventory.has(VentGrille.CROWBAR) and not p.inventory.has("fuse") and p.inventory.has(VentGrille.SCREWDRIVER),
		"the crowbar and the fuse stay on floor 18 when the crew goes down; a screwdriver they arrived with goes with them")
	level.free()
