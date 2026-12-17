extends RefCounted
## Floor G's ventilation (GroundVents, environment-play E10): the duct trunk under
## the floor, the floor grilles into and out of it, and what's in the way. The
## whole chain crawled by the largest of the crew, the same pieces worked by a
## client in co-op, and the same network under Level 4's ground floor.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: ventilation")
	test_floor_pieces()
	await test_chain()
	await test_coop()
	await test_way_out()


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


## Onto an open grille's hole and down into the duct under it.
func _drop_in(level: Node3D, p: Player, hole: Vector2) -> bool:
	await _crawl_to(level, p, hole, 4.0)
	for i in 120:
		# Landed on the duct's floor, not caught on the rim on the way down.
		if p.is_on_floor() and p.state == Player.Move.WALK and level.to_local(p.global_position).y < GroundVents.Y + 0.1:
			return true
		await _frames(1)
	return false


## From under an open grille, up and out through it.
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


## The floor is cut into pieces round a grille's opening, and nowhere else.
func test_floor_pieces() -> void:
	var room := Rect2(0, 0, 10, 6)
	var whole: Array[Rect2] = GroundFloor.floor_pieces(room, [], 1.0)
	var holed: Array[Rect2] = GroundFloor.floor_pieces(room, [Vector2(3, 2), Vector2(7, 5.5)], 1.0)
	var area := 0.0
	for piece in holed:
		area += piece.get_area()
	var over_a_hole: bool = holed.any(func(piece: Rect2): return piece.grow(-0.01).has_point(Vector2(3, 2)) or piece.grow(-0.01).has_point(Vector2(7, 5.4)))
	check(whole.size() == 1 and whole[0] == room and absf(area - (60.0 - 2.0)) < 0.001 and not over_a_hole and holed[0].get_area() >= holed[-1].get_area(),
		"a room's floor is one slab, or pieces round each grille's opening with the biggest first (%d pieces, %.1f m2)" % [holed.size(), area])
	var rooms: Array = GroundFloor.rooms().map(func(r): return r[0])
	var homeless: Array = GroundVents.GRILLES.filter(func(g): return rooms.filter(func(room: Rect2): return room.grow(-0.6).has_point(g[1])).size() != 1)
	check(homeless.is_empty(), "every grille is in one room's floor, clear of its walls (%s)" % [homeless.map(func(g): return g[0])])
	# The capped spur's hideout: its last metre and a half, in the duct, nowhere else.
	var end: Vector3 = GroundVents.at(GroundVents.SPUR_END)
	var inside: bool = GroundVents.in_hideout(end + Vector3(0, 0.02, -0.4)) and GroundVents.in_hideout(end + Vector3(0.4, 0.02, -GroundVents.HIDEOUT + 0.05))
	var outside: bool = [end + Vector3(0, 0.02, -GroundVents.HIDEOUT - 0.1), GroundVents.at(GroundVents.SPUR_PLATE, GroundVents.Y + 0.02),
		GroundVents.at(Vector2(GroundVents.SPUR_END.x, GroundVents.TRUNK_Z), GroundVents.Y + 0.02), Vector3(end.x, 0.02, end.z - 0.4), end + Vector3(0.9, 0.02, -0.4)].all(
			func(feet: Vector3): return not GroundVents.in_hideout(feet))
	check(inside and outside, "the hideout is the far end of the capped spur: not its mouth, not the trunk, not the lobby floor over it")
	var row: Dictionary = Cosmetics.info("flashlight", "somebodys")
	check(Achievements.name_of(GroundVents.FOUND) == "Dead End" and Achievements.hint(GroundVents.FOUND) == "Open a duct that goes nowhere." and Achievements.is_secret(GroundVents.FOUND),
		"\"Dead End\" is a secret achievement, with its approved name and line")
	check(row.get("name") == "Somebody's flashlight" and row.get("unlock") == GroundVents.FOUND and Cosmetics.is_secret(row) and str(row.get("hint", "")) == ""
		and Cosmetics.drawable("flashlight", "somebodys") and CharacterLooks.tool_skin("flashlight", {"item": "somebodys", "color": Color.RED}) == CharacterLooks.FIXED_COLORS["flashlight/somebodys"],
		"it unlocks \"Somebody's flashlight\", a secret skin in a finish of its own")


## Level 0, alone, as the largest of the crew: in through a corridor grille, the
## fan and the gate in the way, the fuse, the crowbar, and up into the manager's
## office.
func test_chain() -> void:
	_game().new_run(6)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.inventory = Inventory.new()
	var v: GroundVents = level.vents
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var under := func(spot: Vector2) -> String:  # what's underfoot there
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(Vector3(spot.x, 1.0, spot.y)), level.to_global(Vector3(spot.x, -2.0, spot.y)), 0xFFFFFFFF, [p.get_rid()]))
		return "" if hit.is_empty() else str(hit.collider.name)
	var spot := {}
	for g in GroundVents.GRILLES:
		spot[g[0]] = g
	# Shut, a grille is floor; there's room over it and room to stand beside it.
	var holds: Array = GroundVents.GRILLES.filter(func(g): return under.call(g[1]).begins_with("Grille_"))
	var roomy := 0
	for g in GroundVents.GRILLES:
		if p._fits(level.to_global(Vector3(g[1].x, 0.06, g[1].y)), p.body.crouch) and p._fits(level.to_global(Vector3(g[3].x, 0.02, g[3].y)), p.body.stand):
			roomy += 1
	check(v.grilles.size() == 10 and holds.size() == 10 and roomy == 10, "ten floor grilles over the trunk: shut, each is floor underfoot, with room over it and beside it (%d, %d)" % [holds.size(), roomy])
	# A floor in pieces round its grilles is still one room: its small props draw across it.
	var slabs: Array = ArtPerf._floors(level)
	var short := []
	for r in GroundFloor.rooms():
		var room: Rect2 = r[0]
		var want := clampf(room.size.length(), ArtPerf.SMALL_RANGE, ArtPerf.ROOM_RANGE_MAX)
		for i in 5:
			for j in 5:
				var at: Vector3 = level.to_global(Vector3(room.position.x + room.size.x * (i + 0.5) / 5.0, 0.8, room.position.y + room.size.y * (j + 0.5) / 5.0))
				if ArtPerf.range_in(at, slabs) < want - 0.1 and not short.has(room):
					short.append(room)
	check(short.is_empty(), "in every room, a small prop draws as far as the room is across, floor grilles or not (short in %s)" % [short])
	var ribbons: Array = level.find_children("*", "VentRibbon", true, false)
	check(v.fan_runs() and ribbons.size() == GroundVents.REGISTERS.size() + 10 and ribbons.all(func(r): return r.blowing), "the supply fan runs, and a ribbon stands in the air over every floor vent (%d)" % ribbons.size())
	var hum: SfxFan = v.fan.get_node_or_null("FanSound")
	check(hum != null and hum.running and hum.hum.playing, "and it's heard humming in its duct")
	var labels: Array = level.find_children("*", "Label3D", true, false).map(func(l): return l.text.to_upper())
	check(not labels.any(func(text): return text.contains("VENT") or text.contains("DUCT") or text.contains("GRILLE")), "nothing says where the ducts are")

	# In at the corridor.
	var first: VentGrille = v.grilles["corridor-east"]
	p.global_position = level.to_global(Vector3(spot["corridor-east"][3].x, 0.05, spot["corridor-east"][3].y))
	p.rotation.y = 0.0
	await _frames(10)
	# Every floor grille takes a tool from the room, in hand. Without one it says
	# nothing; with one only in a pocket, which tool would do.
	var bare: String = first.get_prompt(p)
	first.interact(p)
	await _frames(3)
	var stays_shut := not first.is_open
	p.inventory.add(VentGrille.CROWBAR)  # say, the one from the dock's gears
	var pocketed: String = first.get_prompt(p)
	p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.CROWBAR))
	var says: String = first.get_prompt(p)
	var hall_says: String = v.grilles["hall"].get_prompt(p)
	first.interact(p)
	v.grilles["hall"].interact(p)
	await _frames(5)
	check(bare == "" and stays_shut and pocketed == VentGrille.TOOL_HINT % "crowbar" and says == "[E] " + GroundVents.PRY_GRILLE and first.is_open
		and hall_says == "" and not v.grilles["hall"].is_open,
		"a corridor grille says nothing with empty hands, \"%s\" with a crowbar in a pocket, and pries up with it in hand; the hall's, screwed down, says nothing to a crowbar" % pocketed)
	# Open, it shuts again (and you can still aim at it, swung up), then opens by hand: it's loose now.
	var close_says: String = first.get_prompt(p)
	var aimed_open := first.collision_layer == 1 << (VentGrille.AIM_LAYER - 1) and p._ray.get_collision_mask_value(VentGrille.AIM_LAYER) and not p.get_collision_mask_value(VentGrille.AIM_LAYER)
	first.interact(p)
	await _frames(3)
	var shut: bool = not first.is_open and first.collision_layer == 1 and not first.climb_out.active and first.get_node("Hinge").basis.is_equal_approx(Basis.IDENTITY)
	p.inventory.remove(VentGrille.CROWBAR)
	var lift_again: String = first.get_prompt(p)
	first.interact(p)
	await _frames(3)
	check(close_says == "[E] " + VentGrille.CLOSE and aimed_open and shut and lift_again == "[E] " + VentGrille.OPEN_LOOSE and first.is_open and first.climb_out.active,
		"an open grille swings shut again (\"%s\"), and once pried it opens by hand" % close_says)
	# Nobody gets shut in a room whose doors don't open from inside: shut again,
	# it still opens with empty hands from the duct side too.
	first._close(0)
	var from_below: bool = first.can_use({"peer": 0, "items": [], "held": "", "below": true})
	first._open(0)
	check(from_below and first.is_open, "a pried grille shut again stays loose: empty hands open it from below as well")
	var hall: VentGrille = v.grilles["hall"]
	hall._open(0)
	hall._close(0)
	check(not hall.is_open and hall.item == "" and hall.get_prompt(p) == "[E] " + VentGrille.OPEN_LOOSE, "an unscrewed grille shut again has no screws in it: it opens by hand")
	var down: bool = await _drop_in(level, p, spot["corridor-east"][1])
	var at_junction: bool = await _crawl_to(level, p, GroundVents.JUNCTION)
	check(down and at_junction and p.crawling, "through it you're down in the trunk, and the largest of the crew crawls it (at %s)" % level.to_local(p.global_position))
	# The fan, running, is a wall. So is the gate, padlocked.
	var past_fan: bool = await _crawl_to(level, p, Vector2(26.0, -23.8), 3.0)
	check(not past_fan and level.to_local(p.global_position).z > GroundVents.FAN.y, "north of the junction the supply fan fills the trunk: nobody passes while it runs")
	await _crawl_to(level, p, GroundVents.JUNCTION)
	await _crawl_to(level, p, Vector2(34.2, GroundVents.TRUNK_Z))
	var past_gate: bool = await _crawl_to(level, p, Vector2(34.2, -18.0), 3.0)
	check(not past_gate and v.gate.get_prompt(p) == GroundVents.PADLOCKED and not v.gate.is_open, "east, then south, the branch is gated: \"%s\"" % v.gate.get_prompt(p))
	v.gate.interact(p)
	await _frames(3)
	check(not v.gate.is_open, "and it stays shut without the crowbar")
	# Up into Facilities, behind its locked door, and the fuse.
	await _crawl_to(level, p, Vector2(34.2, GroundVents.TRUNK_Z))
	await _crawl_to(level, p, GroundVents.JUNCTION)
	var under_facilities: bool = await _crawl_to(level, p, spot["facilities"][1], 20.0)
	var push: String = v.grilles["facilities"].get_prompt(p)
	v.grilles["facilities"].interact(p)
	await _frames(5)
	var up: bool = await _climb_out(level, p)
	var here: Vector3 = level.to_local(p.global_position)
	check(under_facilities and push == "[E] " + GroundVents.PUSH and up and GroundFloor.FACILITIES.has_point(Vector2(here.x, here.z)) and level.doors["FACILITIES"].locked,
		"south under Facilities, its grille pushes up from underneath, and you climb out into a room whose door is still locked (%s)" % here)
	var slot: FuseSlot = v.fuse_box.slot(GroundVents.FAN_CIRCUIT)
	p.global_position = level.to_global(Vector3(GroundVents.PANEL.x, 0.05, GroundVents.PANEL.z - 0.8))
	await _frames(5)
	# The lighting circuits are real, too.
	var lobby_was: float = level.lights["lobby"][0].light_energy
	v.fuse_box.slot("LOBBY LIGHTS").interact(p)
	await _frames(3)
	var lobby_dark: bool = level.lights["lobby"].all(func(l): return l.light_energy == 0.0)
	var one_in_hand: bool = p.inventory.has("fuse")
	slot.interact(p)  # a hand holds one fuse: the fan's stays in
	await _frames(3)
	var fan_kept: bool = v.fan_runs()
	v.fuse_box.slot("LOBBY LIGHTS").interact(p)
	await _frames(3)
	check(lobby_dark and one_in_hand and fan_kept and level.lights["lobby"][0].light_energy == lobby_was and lobby_was > 0.0 and not p.inventory.has("fuse"),
		"pull the lobby lights' fuse and the lobby goes dark; put it back and they come on")
	var hoods: Array = level.find_children("HoodLight", "OmniLight3D", true, false)
	var hood_was: float = hoods[0].light_energy if not hoods.is_empty() else 0.0
	v.fuse_box.slot(GroundVents.HOOD_CIRCUIT).interact(p)
	await _frames(3)
	var hood_dark: bool = hoods.all(func(l): return l.light_energy == 0.0)
	v.fuse_box.slot(GroundVents.HOOD_CIRCUIT).interact(p)
	await _frames(3)
	check(hoods.size() == 1 and hood_dark and hood_was > 0.0 and hoods[0].light_energy == hood_was, "and the kitchen hood's fuse is its lamp")
	var printed: Array = v.fuse_box.find_children("*", "Label3D", false, false).map(func(l): return l.text)
	check(printed == ["SUPPLY\nFAN", "LOBBY\nLIGHTS", "HALL\nLIGHTS", "KITCHEN\nHOOD"], "the panel's four fuses are labelled, two lines each (%s)" % [printed])
	var fuse_says: String = slot.get_prompt(p)
	slot.interact(p)
	await _frames(5)
	var fan_shape: CollisionShape3D = v.fan.get_child(0)
	check(fuse_says.contains(GroundVents.FAN_CIRCUIT) and not v.fan_runs() and p.inventory.has("fuse") and fan_shape.disabled and ribbons.all(func(r): return not r.blowing),
		"on Facilities' panel, pulling the supply fan's fuse stops it, and every ribbon drops (\"%s\")" % fuse_says)
	check(not hum.running, "and its hum winds down")
	# Past the stopped fan into Building Services, for the crowbar.
	p.global_position = level.to_global(Vector3(spot["facilities"][3].x, 0.05, spot["facilities"][3].y))
	await _frames(5)
	down = await _drop_in(level, p, spot["facilities"][1])
	await _crawl_to(level, p, GroundVents.JUNCTION, 20.0)
	past_fan = await _crawl_to(level, p, spot["services"][1])
	v.grilles["services"].interact(p)
	await _frames(5)
	up = await _climb_out(level, p)
	here = level.to_local(p.global_position)
	check(down and past_fan and up and GroundFloor.BUILDING_SERVICES.has_point(Vector2(here.x, here.z)) and level.doors["BUILDING-SERVICES"].locked,
		"with the fan stopped you crawl past it, and come up in Building Services beside the air handler (%s)" % here)
	v.crowbar.interact(p)
	await _frames(3)
	check(p.inventory.has("crowbar") and v.crowbar.taken, "the engineer's crowbar is on his bench")
	# Back down, the gate, and the manager's office.
	p.global_position = level.to_global(Vector3(spot["services"][3].x, 0.05, spot["services"][3].y))
	await _frames(5)
	await _drop_in(level, p, spot["services"][1])
	await _crawl_to(level, p, GroundVents.JUNCTION)
	await _crawl_to(level, p, Vector2(34.2, GroundVents.TRUNK_Z))
	await _crawl_to(level, p, Vector2(34.2, -20.4), 3.0)
	var pry: String = v.gate.get_prompt(p)
	v.gate.interact(p)
	await _frames(5)
	var through: bool = await _crawl_to(level, p, spot["manager"][1])
	v.grilles["manager"].interact(p)
	await _frames(5)
	up = await _climb_out(level, p)
	here = level.to_local(p.global_position)
	check(pry == "[E] " + GroundVents.PRY and v.gate.is_open and through and up and GroundFloor.MANAGER.has_point(Vector2(here.x, here.z)) and level.doors["FACILITIES-MANAGER"].locked,
		"the crowbar takes the padlock off, and the branch comes up in the manager's office, its door still locked (%s)" % here)
	# The capped spur is for somebody with a screwdriver.
	check(v.spur_plate.get_prompt(p) == "" and not v.spur_plate.is_open, "the capped spur's plate is screwed on")
	GroundVents.leave_gear(p.inventory)
	check(not p.inventory.has("crowbar") and not p.inventory.has("fuse"), "what's found on the ground floor stays on it when the crew goes up")
	level.queue_free()
	await t.process_frame


## A client works the pieces: the host decides, and every machine plays it out.
func test_coop() -> void:
	print("Floor G: ventilation in co-op")
	_game().new_run(6)
	var worlds: Array = await t._coop_worlds(1)
	var levels: Array = await t._coop_load(worlds, "res://scenes/level_0.tscn")
	t._lower_chapters_read(levels)
	await t._out_of_van(levels)
	var cp: Player = levels[1].player
	for l in levels:
		l.player.local_control = false
		l.player.velocity = Vector3.ZERO
	var corridor: Array = GroundVents.GRILLES[2]
	cp.global_position = levels[1].to_global(Vector3(corridor[3].x, 0.05, corridor[3].y))
	await _frames(30)
	cp.inventory.add(VentGrille.CROWBAR)
	cp.inventory.use_slot(cp.inventory.hotbar.find(VentGrille.CROWBAR))
	levels[1].vents.grilles[corridor[0]].interact(cp)
	levels[1].vents.fuse_box.slot(GroundVents.FAN_CIRCUIT).interact(cp)
	await _frames(20)
	check(levels.all(func(l): return l.vents.grilles[corridor[0]].is_open), "a client pries up a floor grille, and it's open on every machine")
	cp.inventory.remove(VentGrille.CROWBAR)
	var stopped: bool = levels.all(func(l): return not l.vents.fan_runs() and (l.vents.fan.get_child(0) as CollisionShape3D).disabled)
	var limp: bool = levels.all(func(l): return l.find_children("*", "VentRibbon", true, false).all(func(r): return not r.blowing))
	check(stopped and limp, "a client pulls the fan's fuse, and it stops on every machine")
	levels[1].vents.gate.interact(cp)
	await _frames(20)
	var held: bool = levels.all(func(l): return not l.vents.gate.is_open)
	cp.inventory.add("crowbar")
	cp.inventory.use_slot(cp.inventory.hotbar.find(VentGrille.CROWBAR))
	levels[1].vents.gate.interact(cp)
	await _frames(20)
	check(held and levels.all(func(l): return l.vents.gate.is_open), "the gate holds for a client with empty hands, and gives to their crowbar on every machine")
	cp.inventory.remove("crowbar")
	cp.inventory.remove("fuse")
	# The capped spur. A client with a screwdriver takes its plate off and crawls to
	# the far end: they earn its secret, and the host, up in the corridor, doesn't.
	var net: Node = t.root.get_node("/root/Net")
	var saved: Profile = net.profile
	net.profile = Profile.new()  # the test's machines share one Net (and one save)
	var client_id: int = t.get_multiplayer(worlds[1].get_path()).get_unique_id()
	var end: Vector2 = GroundVents.SPUR_END
	cp.inventory.add(VentGrille.SCREWDRIVER)
	cp.inventory.use_slot(cp.inventory.hotbar.find(VentGrille.SCREWDRIVER))
	levels[1].vents.spur_plate.interact(cp)  # from the corridor over it: its screws are on the trunk's side
	await _frames(20)
	var screwed: bool = levels.all(func(l): return not l.vents.spur_plate.is_open)
	cp.controls.crouch = true
	cp.global_position = levels[1].to_global(GroundVents.at(Vector2(end.x, GroundVents.TRUNK_Z), GroundVents.Y + 0.05))
	await _frames(20)
	levels[1].vents.spur_plate.interact(cp)
	await _frames(20)
	var off: bool = screwed and levels.all(func(l): return l.vents.spur_plate.is_open)
	cp.global_position = levels[1].to_global(GroundVents.at(Vector2(end.x, end.y - GroundVents.HIDEOUT - 0.7), GroundVents.Y + 0.05))
	await _frames(40)
	check(off and not net.profile.earned.has(GroundVents.FOUND), "a client's screwdriver takes the spur's plate off on every machine, and looking in from its mouth earns nothing")
	cp.global_position = levels[1].to_global(GroundVents.at(Vector2(end.x, end.y - 0.6), GroundVents.Y + 0.05))
	var found: bool = await t._until(func(): return net.profile.earned.has(GroundVents.FOUND), 3.0)
	await _frames(10)
	check(found and net.profile.has_item("flashlight/somebodys") and levels[1].hud._notice.text == "Achievement: Dead End\nUnlocked: Somebody's flashlight",
		"the client who crawls to its far end earns \"Dead End\" and Somebody's flashlight (%s)" % [levels[1].hud._notice.text])
	check(levels[0].vents._found.keys() == [client_id] and not levels[0].hud._notice.text.contains("Dead End"), "the host, who stayed in the corridor, doesn't")
	# The host goes too, and earns their own.
	net.profile = Profile.new()
	levels[0].player.controls.crouch = true
	levels[0].player.global_position = levels[0].to_global(GroundVents.at(Vector2(end.x, end.y - 1.2), GroundVents.Y + 0.05))
	found = await t._until(func(): return net.profile.earned.has(GroundVents.FOUND), 3.0)
	check(found and levels[0].hud._notice.text.contains("Dead End") and levels[0].vents._found.size() == 2, "everybody who goes in earns their own, once")
	net.profile = saved
	cp.inventory.remove(VentGrille.SCREWDRIVER)
	for l in levels:
		l.player.controls.crouch = false
		l.player.local_control = true
	await t._coop_close(worlds)


## Level 4's ground floor has the same network under it, and by then the crew
## carries a screwdriver: the hall's grille comes off.
func test_way_out() -> void:
	print("Floor G: ventilation on the way out")
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.inventory = Inventory.new()
	var v: GroundVents = level.g_vents
	var hall: VentGrille = v.grilles["hall"] if v else null
	var out: Vector2 = GroundVents.GRILLES[6][3]
	p.global_position = level.g_root.to_global(Vector3(out.x, 0.05, out.y))
	await _frames(5)
	var shut: String = hall.get_prompt(p) if hall else ""
	p.inventory.add(VentGrille.SCREWDRIVER)
	p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.SCREWDRIVER))
	if hall:
		hall.interact(p)
	await _frames(5)
	var ducts: int = level.g_geo.find_children("*", "MovementVolume", false, false).filter(func(m): return m.kind == MovementVolume.Kind.VENT).size()
	check(hall != null and shut == "" and hall.is_open and ducts >= GroundVents.RUNS.size(), "the same ducts run under Level 4's ground floor, and the screwdriver takes the hall's grille off (%d runs)" % ducts)
	# The capped spur, at last: down a corridor grille, along the trunk to its plate.
	var net: Node = t.root.get_node("/root/Net")
	var saved: Profile = net.profile
	net.profile = Profile.new()
	var g: Node3D = level.g_root
	var left: Node3D = v.hideout
	var things: MeshInstance3D = left.get_node_or_null("Left") if left else null
	var box: AABB = things.get_aabb() if things else AABB()
	var end := GroundVents.SPUR_END
	check(things != null and absf(left.position.x - end.x) < 0.01 and absf(left.position.z - end.y) < 0.01 and box.position.y >= -0.001 and box.end.y < 0.35
		and box.position.x > -GroundVents.INNER.x / 2.0 + 0.005 and box.end.x < GroundVents.INNER.x / 2.0 - 0.005 and box.end.z < -0.005 and box.position.z > -GroundVents.HIDEOUT
		and left.find_children("*", "CollisionShape3D", true, false).is_empty() and left.find_children("*", "Label3D", true, false).is_empty(),
		"somebody's things are at the spur's far end: on the duct's floor, clear of its sides, nothing solid and not a word (%s)" % box)
	var corridor: Array = GroundVents.GRILLES[2]
	v.grilles[corridor[0]].is_open = true
	v.grilles[corridor[0]].opened.emit(0)
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.global_position = g.to_global(Vector3(corridor[3].x, 0.05, corridor[3].y))
	await _frames(5)
	var down: bool = await _drop_in(g, p, corridor[1])
	var at_plate: bool = await _crawl_to(g, p, Vector2(end.x, GroundVents.TRUNK_Z))
	await _frames(30)
	if p.inventory.active_item() != VentGrille.SCREWDRIVER:
		p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.SCREWDRIVER))
	var asks: String = v.spur_plate.get_prompt(p)
	check(down and at_plate and not v.spur_plate.is_open and asks == "[E] " + VentGrille.UNSCREW and not net.profile.earned.has(GroundVents.FOUND),
		"in the trunk by the plate, screwdriver in hand, it asks to be unscrewed, and nothing's earned yet (%s)" % asks)
	v.spur_plate.interact(p)
	await _frames(5)
	var mouth: bool = await _crawl_to(g, p, Vector2(end.x, end.y - GroundVents.HIDEOUT - 0.6))
	await _frames(30)
	var early: bool = net.profile.earned.has(GroundVents.FOUND)
	var deep: bool = await _crawl_to(g, p, Vector2(end.x, end.y - 0.75))
	var found: bool = await t._until(func(): return net.profile.earned.has(GroundVents.FOUND), 2.0)
	check(v.spur_plate.is_open and mouth and not early and deep and found and net.profile.has_item("flashlight/somebodys"),
		"the plate comes off, and crawling to the end of the duct that goes nowhere earns \"Dead End\" and Somebody's flashlight (%s)" % g.to_local(p.global_position))
	check(v.carried().grilles.has("spur"), "and the plate stays off")
	net.profile = saved
	level.queue_free()
	await t.process_frame
