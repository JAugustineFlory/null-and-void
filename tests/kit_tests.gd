extends RefCounted
## The environment kit (scripts/world/kit/): gear and the 4-piece carry limit, gear
## trains jamming shutters, fuse boxes, patch panels, crowbar locks and terminals that
## start switched off or missing parts. Each piece's right use and its tempting wrong
## ones, seeded spots across many runs, and the same in co-op.

var t: SceneTree
var _check: Callable
const BENCH := "res://tests/kit/kit_bench.tscn"


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Environment kit")
	test_gear_limit()
	test_seeded_spots()
	await test_pickups()
	await test_gears_and_shutter()
	await test_fuses()
	await test_patch_panel()
	await test_terminal_rig()
	await test_item_lock()
	await test_rollup_door()
	await test_elevator_stall()
	await test_elevator_landing()
	await test_openable()
	await test_prop_use()
	await test_every_piece_sounds()
	await test_coop()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _bench(run_seed := 3) -> Node:
	_game().new_run(run_seed)
	var level = load(BENCH).instantiate()
	t.root.add_child(level)
	await _frames(3)
	level.player.inventory = Inventory.new()
	return level


func _free(level: Node) -> void:
	level.queue_free()
	await t.process_frame


func _press(level: Node, piece: Node) -> void:
	piece.interact(level.player)
	await _frames(2)


func test_gear_limit() -> void:
	var inv := Inventory.new()
	for item in ["radio", "screwdriver", "cable", "deck"]:
		inv.add(item)
	check(not inv.hotbar.has(""), "four small things fill the hotbar")
	check(inv.add("keyboard") and inv.hotbar.has("keyboard") and inv.items.has("deck") and inv.stowed().size() == 1,
		"gear always gets a hotbar slot: a small thing moves to the bag, still carried")
	for item in ["power_cord", "fuse", "crowbar"]:
		inv.add(item)
	check(inv.hotbar.all(func(i): return Inventory.GEAR.has(i)) and Inventory.gear_count(inv.items) == 4, "four pieces of gear fill your hands")
	check(not inv.room_for("fire_extinguisher") and not inv.add("fire_extinguisher") and not inv.has("fire_extinguisher"),
		"a fifth piece of gear doesn't fit: carrying gear is a choice")
	check(inv.room_for("first_aid_kit") and inv.add("first_aid_kit"), "small things still go in the bag with your hands full")
	inv.remove("fuse")
	check(inv.room_for("fire_extinguisher") and inv.add("fire_extinguisher"), "put one down and there's room again")
	check(Inventory.GEAR.all(func(i): return Inventory.ITEMS.has(i)), "every piece of gear has a name and a line about it")


func test_seeded_spots() -> void:
	var spots := [Vector3(1, 0, 0), Vector3(2, 0, 0), Vector3(3, 0, 0)]
	var seen := {}
	var all_ok := true
	var holder := Node3D.new()
	t.root.add_child(holder)
	for s in 40:
		_game().run_seed = s
		var g := GearPickup.place(holder, "fuse", spots, "test_fuse")
		all_ok = all_ok and spots.has(g.position)
		seen[g.position] = true
		var again := GearPickup.place(holder, "fuse", spots, "test_fuse")
		all_ok = all_ok and again.position == g.position
		g.free()
		again.free()
	holder.free()
	check(all_ok and seen.size() == 3, "seeded gear lands on one of its spots, the same for a seed every time, and every spot gets used across 40 runs (%d)" % seen.size())
	var blown := {}
	var orders := {}
	var shuffled_ok := true
	var labels := ["RM 101", "RM 102", "RM 103", "LOBBY"]
	for s in 40:
		_game().run_seed = s
		blown[FuseBox.seeded_blown("bench", 4)] = true
		var order := PatchPanel.shuffled(labels, "bench")
		shuffled_ok = shuffled_ok and order != labels and order.size() == 4 and labels.all(func(l): return order.has(l))
		orders[str(order)] = true
	check(blown.size() >= 3 and blown.keys().all(func(i): return i >= 0 and i < 4), "the blown fuse moves between runs (%d slots seen)" % blown.size())
	check(shuffled_ok and orders.size() >= 5, "patch-panel jacks are shuffled each run, never in the ports' own order (%d orders)" % orders.size())


func test_pickups() -> void:
	var level = await _bench()
	var inv: Inventory = level.player.inventory
	var kb: GearPickup = level.gear["keyboard"]
	check(kb.get_prompt(level.player) == "[E] Pick up the keyboard", "gear on the floor offers itself by name")
	await _press(level, kb)
	check(inv.has("keyboard") and inv.hotbar.has("keyboard") and kb.taken and not kb.visible and kb.get_prompt(level.player) == "",
		"taking it puts it in your hands, and it's gone from the floor")
	for item in ["power_cord", "fuse", "crowbar"]:
		await _press(level, level.gear[item])
	var ext: GearPickup = level.gear["fire_extinguisher"]
	check(ext.get_prompt(level.player).begins_with("Your hands are full"), "with four pieces of gear, a fifth says your hands are full (no [E])")
	await _press(level, ext)
	check(not inv.has("fire_extinguisher") and not ext.taken, "and pressing it takes nothing")
	inv.use_slot(inv.hotbar.find("crowbar"))
	check(ext.get_prompt(level.player) == "[E] Swap your crowbar for the fire extinguisher", "holding a piece of gear (1-4), it offers a swap")
	await _press(level, ext)
	check(inv.has("fire_extinguisher") and not inv.has("crowbar") and ext.item == "crowbar" and ext.visible and not ext.taken,
		"swapping leaves the crowbar where the extinguisher was")
	inv.use_slot(inv.hotbar.find("fire_extinguisher"))
	await _press(level, ext)
	check(inv.has("crowbar") and ext.item == "fire_extinguisher", "and you can swap straight back")
	await _free(level)


func test_gears_and_shutter() -> void:
	var level = await _bench()
	var inv: Inventory = level.player.inventory
	var gears: GearTrain = level.gears
	var shutter: Shutter = level.shutter
	check(not gears.jammed and gears.get_prompt(level.player).begins_with("The gears are turning") and not gears.can_use(KitPiece.hand_of(level.player)),
		"turning gears say so, and with nothing to jam them you can't")
	var opened := false
	for i in 200:
		await t.physics_frame
		if shutter.openness > 0.6 and shutter.target == 1.0:
			opened = true
			break
	check(opened, "the shutter opens and shuts on its own cycle")
	inv.add("screwdriver")
	check(gears.get_prompt(level.player) == "[E] Jam the gears with your screwdriver", "with a screwdriver, you can jam them")
	await _press(level, gears)
	var held := shutter.openness
	await _frames(90)
	check(gears.jammed and not inv.has("screwdriver") and shutter.jammed and is_equal_approx(shutter.openness, held) and shutter.gap() > 1.0,
		"jammed open: the screwdriver stays in the teeth and the shutter stops dead, with room to get under (%.2f m)" % shutter.gap())
	check(gears.get_prompt(level.player) == "[E] Pull the screwdriver out of the gears", "and it can be pulled back out")
	await _press(level, gears)
	check(not gears.jammed and inv.has("screwdriver") and not shutter.jammed, "pulling it out frees the gears and gives the screwdriver back")
	# The tempting wrong one: jam it while it's shut.
	var shut := false
	for i in 200:
		await t.physics_frame
		if shutter.openness == 0.0:
			shut = true
			break
	await _press(level, gears)
	await _frames(90)
	check(shut and gears.jammed and shutter.gap() == 0.0, "jammed while shut, it stays shut: timing matters")
	await _press(level, gears)
	# A train that starts with a screwdriver stuck in it.
	var stuck: GearTrain = level.stuck_gears
	check(stuck.jammed and stuck.get_prompt(level.player) == "Something's jammed in the gears: a screwdriver.", "a train can start jammed; carrying a screwdriver, you've no hand for a second")
	inv.remove("screwdriver")
	await _press(level, stuck)
	check(not stuck.jammed and inv.has("screwdriver"), "without one, pulling it out gives you a screwdriver and the gears run")
	await _free(level)


func test_fuses() -> void:
	var level = await _bench()
	var inv: Inventory = level.player.inventory
	var box: FuseBox = level.fuses
	var changes := []
	box.circuit_changed.connect(func(c, live, _p): changes.append([c, live]))
	var lights := box.slot("LIGHTS")
	var terms := box.slot("TERMINALS")
	check(box.is_live("LIGHTS") and not box.is_live("TERMINALS") and terms.state == "blown", "a blown fuse kills its circuit")
	check(terms.get_prompt(level.player) == "The TERMINALS fuse has blown." and not terms.can_use(KitPiece.hand_of(level.player)), "with no fuse, a blown one only says so")
	check(lights.get_prompt(level.player) == "[E] Pull the LIGHTS fuse", "a working fuse can be pulled")
	await _press(level, lights)
	check(inv.has("fuse") and not box.is_live("LIGHTS") and changes == [["LIGHTS", false]], "pulling it: you carry the fuse, its circuit dies")
	check(lights.get_prompt(level.player) == "[E] Fit your fuse in LIGHTS" and terms.get_prompt(level.player) == "[E] Swap your fuse for the blown TERMINALS fuse",
		"carrying it, you choose where it goes")
	await _press(level, lights)
	check(box.is_live("LIGHTS") and not box.is_live("TERMINALS") and not inv.has("fuse"), "the wrong slot: putting it back only brings the lights back")
	await _press(level, lights)
	await _press(level, terms)
	check(box.is_live("TERMINALS") and not box.is_live("LIGHTS") and not inv.has("fuse") and terms.state == "good", "in the blown slot, it brings TERMINALS back (the blown one is spent)")
	await _free(level)


func test_patch_panel() -> void:
	var level = await _bench()
	var p: PatchPanel = level.patch
	var me: int = level.players.id_of(level.player)
	# Tempting wrong: each lead into the jack right below it.
	for i in p.labels.size():
		await _press(level, p.ports[i])
		await _press(level, p.jacks[i])
	check(p.plugged.size() == 4 and not p.is_solved, "every lead into the jack below it doesn't work: the jacks are in another order")
	check(p.jacks[0].get_prompt(level.player) == "[E] Unplug the %s lead" % p.labels[0], "a plugged jack offers to unplug its lead")
	# The right way: match the labels.
	var solved := []
	p.solved.connect(func(): solved.append(true))
	for i in p.labels.size():
		await _press(level, p.ports[i])
		check(p.holding.get(me, -1) == i and p.ports[i].get_prompt(level.player) == "[E] Let go of the %s lead" % p.labels[i], "taking a lead puts it in your hand (%s)" % p.labels[i])
		await _press(level, p.jacks[p.jack_labels.find(p.labels[i])])
	check(p.is_solved and solved.size() == 1 and p.labels.all(func(l): return p.is_linked(l)), "each lead into the jack with its own label: every line works")
	await _press(level, p.jacks[p.jack_labels.find("LOBBY")])
	check(not p.is_solved and not p.is_linked("LOBBY") and p.holding.get(me, -1) == p.labels.find("LOBBY"), "unplugging one breaks it again, and the lead is in your hand")
	await _press(level, p.ports[p.labels.find("LOBBY")])
	check(not p.holding.has(me), "pressing its port again lets go of it")
	await _free(level)


func test_terminal_rig() -> void:
	var level = await _bench()
	var inv: Inventory = level.player.inventory
	var term: Terminal = level.terminal
	var rig: TerminalRig = level.rig
	var opens := []
	term.used.connect(func(_p): opens.append(true))
	check(rig.blocks() and not term.screen.glass.visible and term.get_prompt(level.player) == "[E] Press the power button", "a terminal off for the night is dark, and offers its power button")
	check(not term.screen.led.visible, "off for the night, its power light is out")
	await _press(level, term)
	check(rig.missing.has("power") and opens.is_empty(), "with no power behind it, the button only clicks")
	# Power: a cord at the back, and the TERMINALS fuse.
	var cord: RigPart = rig.parts["power_cord"]
	check(cord.get_prompt(level.player) == "The power cord is missing.", "no cord: the socket says so")
	await _press(level, level.gear["power_cord"])
	await _press(level, cord)
	check(not rig.missing.has("power_cord") and not inv.has("power_cord") and not rig.has_power(), "the cord plugged in, but its circuit's still dead")
	await _press(level, level.fuses.slot("VENDING"))
	await _press(level, level.fuses.slot("TERMINALS"))
	check(rig.has_power(), "a fuse from VENDING brings it power")
	check(not term.screen.led.visible, "power at the socket, but it's still switched off: no power light")
	await _press(level, term)
	check(not rig.missing.has("power") and not term.screen.glass.visible and term.get_prompt(level.player) == "The power light's on, but there's no picture.",
		"switched on, it's still dark: the monitor cable")
	check(term.screen.led.visible, "switched on with power, its power light comes on (no picture yet)")
	await _press(level, rig.parts["monitor_cable"])
	check(rig.booting and term.get_prompt(level.player) == "" and term.transcript.is_empty(), "a picture at last: it warms up first, the screen still blank")
	check(term.get_meta("sounds_played", []).any(func(s): return s.kind == "crt_on"), "it comes on with the relay's click and the tube's thrum")
	await _until(func(): return not rig.booting, 240)
	check(term.transcript == term.boot_text(), "then its boot lines come up, one at a time")
	check(rig.lit() and term.screen.glass.visible and term.get_prompt(level.player) == "There's no keyboard." and rig.blocks(), "booted: a picture, but no keyboard")
	var kb: RigPart = rig.parts["keyboard"]
	check(not kb.can_use(KitPiece.hand_of(level.player)) and not term.screen.keyboard.visible, "no keyboard to plug in yet")
	await _press(level, level.gear["keyboard"])
	var done := []
	rig.assembled.connect(func(): done.append(true))
	await _press(level, kb)
	check(not rig.blocks() and done.size() == 1 and not inv.has("keyboard") and term.screen.keyboard.visible and term.get_prompt(level.player).contains("Use terminal"),
		"keyboard plugged in: it's a terminal again (its query is still the gate)")
	await _press(level, level.fuses.slot("TERMINALS"))
	check(rig.blocks() and not term.screen.glass.visible and term.get_prompt(level.player) == "Nothing. It isn't getting any power.", "pull its fuse and it goes dark again")
	check(not term.screen.led.visible, "a dead circuit puts its power light out too")
	await _free(level)


func test_item_lock() -> void:
	var level = await _bench()
	var hatch: ItemLock = level.hatch
	check(hatch.get_prompt(level.player) == "The hatch is stuck." and not hatch.can_use(KitPiece.hand_of(level.player)), "a stuck hatch says so")
	await _press(level, hatch)
	check(not hatch.is_open, "and won't open bare-handed")
	await _press(level, level.gear["crowbar"])
	check(hatch.get_prompt(level.player) == "[E] Pry the hatch open", "with the crowbar it offers to pry")
	await _press(level, hatch)
	check(hatch.is_open and level.player.inventory.has("crowbar") and hatch.get_prompt(level.player) == "", "it opens, and you keep the crowbar")
	await _free(level)


## Floor G's receiving door: a crowbar left in its chain gear; pull it out, then the
## hand chain lifts the door to a 1.0 m gap, the least every body fits under.
func test_rollup_door() -> void:
	var level = await _bench()
	var gears: GearTrain = level.rollup_gears
	var door: Shutter = level.rollup
	check(gears.jammed and door.jammed and not level.chain.enabled and door.gap() == 0.0, "the roll-up door's gear starts jammed, and its chain does nothing")
	await _press(level, level.chain)
	check(not level.chain.is_open, "pulling the chain while it's jammed does nothing")
	check(gears.get_prompt(level.player) == "[E] Pull the crowbar out of the gears", "something other than a screwdriver can jam a gear")
	await _press(level, gears)
	check(not gears.jammed and level.player.inventory.has("crowbar") and level.chain.enabled, "pulling it out frees the chain, and you keep the crowbar")
	await _press(level, level.chain)
	await _frames(120)
	check(level.chain.is_open and absf(door.gap() - 1.0) < 0.01 and not door.is_open(), "the chain lifts the door to exactly 1.0 m (%.2f): crawl under" % door.gap())
	await _free(level)


## E9: a stuck elevator. Out through the roof hatch and the landing door's release,
## or by prying the doors (Movement's, which calls release("pry")).
func test_elevator_stall() -> void:
	var level = await _bench()
	var lift: Elevator = level.lift
	var stall: ElevatorStall = level.stall
	var p: Player = level.player
	check(stall.stop_at >= 0.3 and stall.stop_at <= 0.7, "the seed picks where between floors it sticks (%.2f)" % stall.stop_at)
	var hole := ElevatorStall.HATCH.size
	check(hole.x >= 1.0 and hole.y >= 1.0 and ElevatorStall.TO_LANDING + 0.1 < ElevatorStall.SHAFT_H - Elevator.DOOR_H + 1.0, "the hatch is at least 1.0 m square, room for every body")
	# Unarmed, a ride is a ride.
	p.global_position = lift.to_global(Vector3(0, 0.1, 1.0))
	lift.open(true)
	await _frames(2)
	level._ride()
	await _until(func(): return level.rides == 1, 600)
	check(level.rides == 1 and lift_contains(level.lift_to, p) and not stall.stalled, "unarmed, the lift rides to its floor as always")
	# Armed: it sticks.
	p.global_position = lift.to_global(Vector3(0, 0.1, 1.0))
	lift.riding = false
	lift.open(true)
	level._arm_stall()
	await _frames(2)
	level._ride()
	await _until(func(): return stall.stalled, 600)
	await _frames(240)
	check(stall.stalled and level.rides == 1 and lift.contains(p.global_position), "armed, it jolts to a stop between floors and stays there")
	check(not lift.press(p) and lift.refusal == "The buttons do nothing.", "the buttons do nothing")
	check(stall.hatch.enabled and stall.hatch.get_prompt(p) == "[E] Push the hatch open", "the roof hatch can be pushed open")
	await _press(level, stall.hatch)
	check(stall.hatch.is_open and stall.hatch.get_children().filter(func(c): return c is CollisionShape3D and not c.disabled).is_empty(), "pushed open, the hatch is a way out")
	# Up through it (Movement's boost or climb), up the ladder, to the release.
	p.global_position = lift.to_global(Vector3(-1.0, stall.roof_y() + 0.1, 1.0))
	await _frames(10)
	check(lift.to_local(p.global_position).y > Elevator.SIZE.y, "the car's roof holds you")
	p.global_position = lift.to_global(Vector3(-1.0, stall.roof_y() + ElevatorStall.TO_LANDING - 0.4, 0.45))
	check(stall.door_release.get_prompt(p) == "[E] Pull the door release", "at the top of the ladder: the landing door's release")
	await _press(level, stall.door_release)
	await _frames(12)
	var foot := stall.door_release.to_local(stall.release_handle.to_global(Vector3(0, -0.22, 0)))
	check(stall.release_handle.rotation_degrees.x < -30.0 and foot.z > 0.1, "the release is a pull: its handle swings out toward you")
	await _until(func(): return level.rides == 2, 300)
	check(level.rides == 2 and not stall.stalled and lift_contains(level.lift_to, p), "pulling it ends the ride: everyone, even up in the shaft, steps out at the floor")
	# Once only: the next ride runs.
	check(not stall.should_stall(), "it stalls once, then rides normally")
	await _until(func(): return is_zero_approx(stall.release_handle.rotation_degrees.x), 120)
	check(is_zero_approx(stall.release_handle.rotation_degrees.x), "let go, the handle springs back")
	# The pry: Movement's PryDoors, stood in by a stub with its signal and `enabled`.
	var pry := PryStub.new()
	var climb := ClimbStub.new()
	stall.link_pry(pry)
	stall.link_hatch_climb(climb)
	check(not pry.enabled and not climb.active, "Movement's pry and hatch climb are off while the lift isn't stuck")
	stall.arm()
	lift.riding = false
	p.global_position = lift.to_global(Vector3(0, 0.1, 1.0))
	lift.open(true)
	await _frames(2)
	var hows := []
	stall.released_by.connect(func(how): hows.append(how))
	level._ride()
	await _until(func(): return stall.stalled, 600)
	check(pry.enabled and climb.active, "stuck: the pry is on, and the hatch (still open from before) can be climbed")
	pry.pried_open.emit()
	await _until(func(): return level.rides == 3, 300)
	check(level.rides == 3 and hows == ["pry"] and lift_contains(level.lift_to, p), "prying the doors open ends it the same way")
	check(not pry.enabled and not climb.active, "and the pry and climb switch off again")
	pry.free()
	climb.free()
	# A condition from the run's choices: its fuse pulled for another puzzle.
	stall.when(func(): return not level.fuses.is_live("VENDING"))
	check(not stall.should_stall(), "a condition stalls it only when the run's choices say so")
	await _press(level, level.fuses.slot("VENDING"))
	check(stall.should_stall(), "pull that fuse, and the next ride sticks")
	await _free(level)


## E9 at the landing: the car sticks a metre above its sill, no jump cut.
func test_elevator_landing() -> void:
	print("A lift that sticks at its own landing: the crew drops out, or climbs down the shaft bay")
	var level = await _bench()
	var a: Elevator = level.lift_a
	var b: Elevator = level.lift_b
	var st: ElevatorStall = level.landing
	var p: Player = level.player
	var sill: float = b.global_position.y
	var big := CrewBody.largest()
	check(ElevatorStall.OPENING_TOP - ElevatorStall.RISE >= big.crouch and Elevator.DOORWAY >= big.radius * 2.0 + 0.1,
		"the gap between the raised car and the lobby opening fits the largest crew body (%.2f m)" % (ElevatorStall.OPENING_TOP - ElevatorStall.RISE))
	check(ElevatorStall.BAY >= big.radius * 2.0 + 0.1 and ElevatorStall.ACCESS_DOOR.x >= big.radius * 2.0 + 0.1 and ElevatorStall.ACCESS_DOOR.y >= big.stand,
		"the shaft bay and its access door fit the largest crew body")
	# Unarmed, a ride is a ride, into the car on its sill.
	p.global_position = a.to_global(Vector3(0, 0.1, 1.0))
	a.open(true)
	await _frames(2)
	level._ride_landing()
	await _until(func(): return level.landing_rides == 1, 600)
	check(level.landing_rides == 1 and b.contains(p.global_position) and not st.raised and not st.stalled, "unarmed, it arrives at the landing as always")
	# Armed: the crew is handed over into the raised car, doors shut, and it sticks.
	await _until(func(): return b.open_amount >= 1.0, 120)
	p.global_position = a.to_global(Vector3(0, 0.1, 1.0))
	a.riding = false
	a.open(true)
	level._arm_landing()
	await _frames(2)
	var hows := []
	st.released_by.connect(func(how): hows.append(how))
	level._ride_landing()
	await _until(func(): return st.stalled, 600)
	await _frames(30)
	check(st.raised and is_equal_approx(b.global_position.y, sill + ElevatorStall.RISE) and b.contains(p.global_position) and b.open_amount == 0.0,
		"armed, the crew arrives in the car stuck a metre above the sill, its doors shut")
	check(p.global_position.y > sill + ElevatorStall.RISE - 0.2, "and the car's floor holds them up there")
	check(not b.press(p) and b.refusal == "The buttons do nothing.", "the buttons do nothing")
	check(st.hatch.enabled and st.hatch.get_prompt(p) == "[E] Push the hatch open", "the roof hatch can be pushed open")
	# The pry: Movement's PryDoors (stood in by a stub) opens the doors on the gap.
	var pry := PryStub.new()
	st.link_pry(pry)
	check(pry.enabled, "stuck, the pry is on")
	pry.pried_open.emit()
	await _until(func(): return b.open_amount >= 1.0, 120)
	check(hows == ["pry"] and b.open_amount >= 1.0 and not st.stalled and st.raised, "prying them, the doors open on the gap and the car stays stuck")
	p.global_position = b.to_global(Vector3(0, 0.1, -0.5))
	await _frames(60)
	check(p.global_position.y < sill + 0.3, "out of the doorway, you drop into the lobby")
	pry.free()
	await _free(level)
	# The hatch route, on a fresh bench.
	level = await _bench()
	a = level.lift_a
	b = level.lift_b
	st = level.landing
	p = level.player
	p.global_position = a.to_global(Vector3(0, 0.1, 1.0))
	a.open(true)
	level._arm_landing()
	await _frames(2)
	# Movement's hatch climb (stood in by a stub), fitted while the car sits at its sill.
	var climb := ClimbStub.new()
	climb.a = st.hatch_rim()
	climb.b = st.roof_spot()
	var rim0: Vector3 = climb.a
	st.link_hatch_climb(climb)
	var ways := []
	st.released_by.connect(func(how): ways.append(how))
	level._ride_landing()
	await _until(func(): return st.stalled, 600)
	check(climb.a.is_equal_approx(st.hatch_rim()) and climb.b.is_equal_approx(st.roof_spot()) and is_equal_approx(climb.a.y - rim0.y, ElevatorStall.RISE),
		"stuck a metre up, the hatch climb's ends rise with the car")
	await _press(level, st.hatch)
	check(st.hatch.is_open and climb.active, "pushed open, the hatch is a way out")
	p.global_position = b.to_global(Vector3(-0.6, st.roof_y() + 0.1, 1.0))
	await _frames(10)
	check(b.to_local(p.global_position).y > Elevator.SIZE.y, "the car's roof holds you")
	var bay := st.bay_rect()
	var foot := st._shaft.to_global(Vector3(bay.get_center().x, 0.1, 0.5))
	p.global_position = foot
	await _frames(10)
	check(p.global_position.y < sill + 0.3 and absf(p.global_position.x - foot.x) < 0.3, "down the ladder: the bay's floor is the lobby's")
	check(st.door_release.get_prompt(p) == "[E] Pull the door release", "at its foot: the access door's release")
	await _press(level, st.door_release)
	await _frames(45)
	check(absf(st.access_door.rotation_degrees.y) > 80.0 and ways == ["hatch"] and not st.stalled, "pulling it swings the access door open, and the stall is over")
	var leaf_tip: Vector3 = st.access_door.get_child(0).global_position
	check(leaf_tip.z < st._shaft.global_position.z - 0.2, "it swings out into the lobby, not into the shaft")
	var space: PhysicsDirectSpaceState3D = p.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(big.radius * 2.0, big.stand - 0.1, 0.3)
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, st._shaft.to_global(Vector3(bay.get_center().x, big.stand / 2.0 + 0.05, -0.05)))
	q.exclude = [p.get_rid()]
	check(space.intersect_shape(q).is_empty(), "and the doorway is clear for the largest body: step out")
	climb.free()
	await _free(level)


class PryStub extends Node:
	signal pried_open
	var enabled := true


class ClimbStub extends Node:
	var active := true
	var a := Vector3.ZERO
	var b := Vector3.ZERO


func lift_contains(e: Elevator, p: Node3D) -> bool:
	return e.contains(p.global_position)


func _until(cond: Callable, frames: int) -> bool:
	for i in frames:
		if cond.call():
			return true
		await t.physics_frame
	return cond.call()


func test_openable() -> void:
	print("Cabinets: every drawer opens and shuts, a locked one stays quiet, what's in it is reached only while it's open")
	var level = await _bench()
	var p: Node = level.player
	var drawers := ArtProps.drawers_of(level.filing)
	check(drawers.size() == 4, "a filing cabinet has four drawers")
	var top: Openable = drawers[0]
	check(top.get_prompt(p) == "[E] Open the drawer" and not top.is_open, "a shut drawer offers to open")
	var shut_at := top.part.position
	level.filing.set_meta("sounds_played", [])
	await _press(level, top)
	await _frames(30)
	check(top.is_open and top.get_prompt(p) == "[E] Close the drawer", "E opens it, and it offers to close")
	check(top.part.position.z < shut_at.z - 0.3 and is_equal_approx(top.part.position.y, shut_at.y), "it slides out of the cabinet's front")
	check(level.filing.get_meta("sounds_played", []).any(func(s): return s.kind == "cabinet"), "it sounds where it is")
	await _press(level, top)
	await _frames(30)
	check(not top.is_open and top.part.position.is_equal_approx(shut_at), "E again shuts it")
	check(top.get_children().all(func(c): return not (c is CollisionShape3D) or c.shape is BoxShape3D)
		and top.part.find_children("*", "CollisionShape3D", true, false).is_empty(), "nothing that moves collides: an open drawer blocks no one")
	var low: Openable = drawers[3]
	low.locked = true
	check(low.get_prompt(p) == "", "a locked drawer offers nothing (no words saying you can't)")
	level.filing.set_meta("sounds_played", [])
	await _press(level, low)
	check(not low.is_open and level.filing.get_meta("sounds_played", []).any(func(s): return s.kind == "rattle"), "pressed anyway, it only rattles, and stays shut")
	var mid: Openable = drawers[1]
	var paper := Interactable.new()
	paper.prompt = "Read"
	mid.part.add_child(paper)
	mid.inside = paper
	mid.set_open(false, true)
	paper.enabled = false
	await _press(level, mid)
	check(mid.is_open and paper.enabled, "what's kept in it can be reached once it's open")
	await _press(level, mid)
	check(not mid.is_open and not paper.enabled, "and not once it's shut")
	# Fronts on a greybox block: lockers swing out toward you, drawers slide out.
	var block := Greybox.box(level.geo, Vector3(-8, 1.0, 4.5), Vector3(1.8, 2.0, 0.5), Color.GRAY, "LockerBlock")
	var doors := ArtProps.door_fronts(block, Vector3(0, 0, -0.25), Vector2(1.8, 1.9), 0.0, 4)
	await _press(level, doors[0])
	await _frames(30)
	var tip: Vector3 = doors[0].part.to_global(Vector3(-0.4, 0, 0))
	check(doors.size() == 4 and doors[0].is_open and tip.z < block.global_position.z - 0.5, "a locker door on a block swings out toward whoever opened it")
	var fronts := ArtProps.drawer_fronts(block, Vector3(0, 0, 0.25), Vector2(1.8, 1.9), 180.0, 3, 2)
	await _press(level, fronts[0])
	await _frames(30)
	check(fronts.size() == 6 and fronts[0].part.global_position.z > block.global_position.z + 0.5, "a drawer on a block's other face slides out of that face")
	# Every chair these helpers build is sittable, once.
	var chair := ArtProps.office_chair(level.geo, Vector3(8, 0, 2), 180)
	ArtProps.sittable(chair, ArtProps.OFFICE_SEAT)
	check(chair.get_children().filter(func(c): return c is Seat).size() == 1 and ArtProps.seat_of(chair).get_prompt(p) == "[E] Sit down",
		"an office chair is sittable without asking, and asking again adds no second seat")
	ArtProps.not_sittable(chair)
	await _frames(1)
	check(ArtProps.seat_of(chair) == null, "a knocked-over chair can be made unsittable")
	await _free(level)


func test_prop_use() -> void:
	print("Props with a use: each character reacts their own way, once, some refuse, and the one who drinks earns it")
	var level = await _bench()
	var p: Node = level.player
	var net := t.root.get_node("Net")
	var ach := "secret:boss_coffee"
	net.profile.earned.erase(ach)
	var cup := PropUse.make(level.kit, "cup", "coffee", Vector3(8, 0.9, 2), Vector3(0.3, 0.4, 0.3)).serves(3)
	var seen := []
	cup.used_by.connect(func(peer, crew, took): seen.append([crew, took]))
	check(PropUses.TYPES.keys().all(func(k): return str(VoiceLines.PROPS.get(k, PropUses.TYPES[k]).get("prompt", "")) != ""), "every prop with a use has an approved prompt")
	check(cup.get_prompt(p) == "[E] Have a cup", "the boss's coffee offers a cup")
	check(Achievements.name_of(ach) == "Drink the Boss's Coffee" and Achievements.is_secret(ach), "its achievement is a named secret")
	p.crew = "sam"
	await _press(level, cup)
	check(cup.last_line == "Nah. I don't want coffee." and seen == [["sam", false]] and cup.left == 3, "a character who won't drink it says so in their own words, and uses no cup")
	check(not net.profile.earned.has(ach), "refusing earns nothing")
	p.crew = "dana"
	await _press(level, cup)
	check(cup.last_line == "Cold and burnt. Still counts, chief." and seen[-1] == ["dana", true], "a character who drinks it reacts their way")
	check(net.profile.earned.has(ach), "and drinking it earns the secret for the one who did")
	await _press(level, cup)
	check(cup.last_line == "" and seen.size() == 3 and cup.left == 1 and cup.get_prompt(p) == "[E] Have a cup", "the second cup is only the pour, no line; the pot holds three for the crew")
	var radio := PropUse.make(level.kit, "radio", "radio", Vector3(8.5, 0.9, 2), Vector3(0.3, 0.3, 0.3))
	await _press(level, radio)
	check(radio.last_line == "" and (level.kit.get_meta("sounds_played", []) as Array).any(func(x): return x.kind == "switch"), "a prop a character has no line for is just its sound")
	p.crew = "walt"
	await _press(level, radio)
	check(radio.last_line == "Hear that buzz? Ground's bad on this outlet.", "and its specialist has something to say")
	# Food and drink: a source's count is the crew's, and it's empty for everyone.
	# (Health and stamina mend a little each frame, so the checks allow for it.)
	var game := t.root.get_node("Game")
	var was_hard: bool = game.hard_mode
	game.hard_mode = false
	p.crew = "priya"
	var water := PropUse.make(level.kit, "water", "water_cooler", Vector3(9, 0.9, 2), Vector3(0.3, 0.4, 0.3)).serves(2)
	check(water.get_prompt(p) == "[E] Have some water", "a water cooler offers a drink")
	p.health = 50.0
	p.stamina = 10.0
	p.winded = true
	await _press(level, water)
	check(p.stamina == Player.STAMINA_MAX and not p.winded and absf(p.health - 50.0 - PropUse.DRINK_HEALTH) < 2.0 and water.left == 1,
		"on Normal a drink fills your stamina and mends 25 health, and the cooler has one less")
	check(p.inventory.has("paper_cup"), "and you keep the paper cup")
	game.hard_mode = true
	p.health = 50.0
	p.stamina = 10.0
	await _press(level, water)
	check(p.stamina == Player.STAMINA_MAX and p.health < 52.0 and water.left == 0, "on Hard a drink fills only your stamina")
	check(level.kit.get_node_or_null("Use_water_paper_cup_1") is GearPickup and Inventory.gear_count(p.inventory.items) == 1,
		"already holding a cup, the next one is left on the cooler for anyone")
	check(water.get_prompt(p) == "" and water.left == 0, "once it's empty it offers nothing, for anyone, and no words say so")
	await _press(level, water)
	check(water.left == 0 and p.stamina == Player.STAMINA_MAX, "pressing an empty one does nothing")
	game.hard_mode = false
	var snack := PropUse.make(level.kit, "snack", "snack_machine", Vector3(9.5, 0.9, 2), Vector3(0.3, 0.4, 0.3)).serves(1, true)
	ArtProps._piece(snack, Vector3(0.1, 0.1, 0.05), Vector3(9.5, 0.9, 2), ArtPalette.flat(Color.RED))
	p.health = 50.0
	p.stamina = 10.0
	await _press(level, snack)
	check(absf(p.stamina - 10.0 - PropUse.SNACK_STAMINA) < 3.0 and p.health < 52.0, "a snack gives back a quarter of your stamina, and no health")
	check(snack.find_children("*", "MeshInstance3D", true, false).all(func(m): return not m.visible) and snack.get_prompt(p) == "",
		"a single one is gone once it's taken")
	var counts := range(40).map(func(i): return PropUse.seeded_count("vend_%d" % i, 0, 5))
	check(counts.all(func(c): return c >= 0 and c <= 5) and counts.has(0) and counts.has(5), "a vending machine holds 0 to 5 by the run's seed (%s)" % [counts.slice(0, 10)])
	# The boss's coffee does nothing to you, and its third cup is the last.
	p.crew = "dana"
	p.stamina = 10.0
	await _press(level, cup)
	check(cup.left == 0 and p.stamina < 15.0 and cup.get_prompt(p) == "", "the boss's cold coffee does nothing to your stats, and after three cups it's gone")
	game.hard_mode = was_hard
	p.health = 100.0
	p.stamina = Player.STAMINA_MAX
	net.profile.earned.erase(ach)
	p.crew = ""
	await _free(level)


func test_every_piece_sounds() -> void:
	var level = await _bench()
	var bad := []
	var count := 0
	for n in level.find_children("*", "", true, false):
		if n is KitPiece:
			count += 1
			var sound := SfxTouch.sound_of(SfxTouch.kind_of(n))
			if sound == "" or not Sfx.KINDS.has(sound) or Sfx.stream(sound) == null:
				bad.append(n.name)
	check(count >= 20 and bad.is_empty(), "all %d kit pieces have a sound (none: %s)" % [count, bad])
	level.player.inventory.add("screwdriver")
	level.kit.set_meta("sounds_played", [])
	await _press(level, level.gears)
	var played: Array = level.kit.get_meta("sounds_played", [])
	check(played.any(func(s): return s.kind == "gear_jam"), "jamming gears clatters, where they are")
	check(level.gears.get_node_or_null("Loop_gears") != null and Sfx.stream("gears") != null, "turning gears grind")
	await _free(level)


func test_coop() -> void:
	print("Co-op: the kit with a host and a client")
	_game().new_run(11)
	var worlds: Array = await t._coop_worlds(1)
	var machines: Array = await t._coop_load(worlds, BENCH)
	var host = machines[0]
	var client = machines[1]
	for l in machines:  # one process plays every machine: give each its own inventory, as on real machines
		l.player.inventory = Inventory.new()
	check(machines.all(func(l): return l.sync._begun and l.players.count() == 2 and l.patch.jack_labels == host.patch.jack_labels),
		"both machines start the bench with the same jack order")
	client.gear["keyboard"].interact(client.player)
	await _frames(10)
	check(client.player.inventory.has("keyboard") and not host.player.inventory.has("keyboard") and machines.all(func(l): return l.gear["keyboard"].taken),
		"a client takes the keyboard: it's theirs, and gone on every machine")
	host.gear["keyboard"].interact(host.player)
	await _frames(10)
	check(not host.player.inventory.has("keyboard"), "and nobody else can take it")
	client.player.inventory.add("screwdriver")
	await _frames(30)
	client.gears.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.gears.jammed and l.shutter.jammed) and not client.player.inventory.has("screwdriver")
		and is_equal_approx(host.shutter.openness, client.shutter.openness), "a client jams the gears: the shutter stops at the same height everywhere")
	host.gears.interact(host.player)
	await _frames(10)
	check(machines.all(func(l): return not l.gears.jammed) and host.player.inventory.has("screwdriver") and not client.player.inventory.has("screwdriver"),
		"the host pulls the screwdriver out and it's the host's")
	await _frames(60)
	check(host.shutter.target == client.shutter.target, "the shutter's cycle follows the host on every machine")
	var cid: int = client.players.id_of(client.player)
	client.patch.ports[0].interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.patch.holding.get(cid, -1) == 0), "a client takes a lead, seen on every machine")
	client.patch.jacks[client.patch.jack_labels.find(client.patch.labels[0])].interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.patch.is_linked(l.patch.labels[0])), "and plugs it in everywhere")
	client.fuses.slot("VENDING").interact(client.player)
	await _frames(10)
	client.fuses.slot("TERMINALS").interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.fuses.is_live("TERMINALS") and not l.fuses.is_live("VENDING")) and not client.player.inventory.has("fuse"),
		"a client moves a fuse, and every machine's circuits follow")
	client.terminal.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.rig.missing.has("power")), "the power button does nothing anywhere without a cord")
	client.gear["power_cord"].interact(client.player)
	await _frames(10)
	client.rig.parts["power_cord"].interact(client.player)
	await _frames(10)
	client.terminal.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return not l.rig.missing.has("power") and not l.rig.missing.has("power_cord")), "a client plugs in the cord and switches it on, for everyone")
	# The stuck lift: the host arms it, a client gets everyone out by the roof.
	for i in machines.size():
		var l = machines[i]
		l.player.global_position = l.lift.to_global(Vector3(-0.6 + 1.2 * i, 0.1, 1.0))
		l.lift.open(true)
	await _frames(5)
	host.sync.event("_arm_stall")
	host.sync.event("_ride")
	check(await _until(func(): return machines.all(func(l): return l.stall.stalled), 600), "the lift sticks on every machine")
	client.stall.hatch.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.stall.hatch.is_open), "a client pushes the hatch open for everyone")
	client.player.global_position = client.lift.to_global(Vector3(-1.0, client.stall.roof_y() + ElevatorStall.TO_LANDING - 0.4, 0.45))
	await _frames(5)
	client.stall.door_release.interact(client.player)
	check(await _until(func(): return machines.all(func(l): return l.rides == 1 and not l.stall.stalled), 300)
		and machines.all(func(l): return l.lift_to.contains(l.player.global_position)), "the client pulls the release: the ride ends on every machine, with each player at the floor")
	for l in machines:
		l.set_meta("cup", PropUse.make(l.kit, "coopcup", "coffee", Vector3(9, 0.9, 2), Vector3(0.3, 0.4, 0.3)).serves(3))
	client.player.crew = "priya"
	host.player.crew = "sam"
	(client.get_meta("cup") as PropUse).interact(client.player)
	check(await _until(func(): return machines.all(func(l): return l.get_meta("cup").last_line == "Free coffee! Cold, but free!"), 60),
		"a client's character drinks the coffee: on every machine it's their reaction")
	check(machines.all(func(l): return l.get_meta("cup").left == 2), "and the pot has a cup less on every machine")
	for l in machines:
		l.set_meta("water", PropUse.make(l.kit, "coopwater", "water_cooler", Vector3(9.5, 0.9, 2), Vector3(0.3, 0.4, 0.3)).serves(1))
	host.player.stamina = 10.0
	client.player.stamina = 10.0
	(client.get_meta("water") as PropUse).interact(client.player)
	check(await _until(func(): return machines.all(func(l): return l.get_meta("water").left == 0), 60) and client.player.stamina > 95.0 and host.player.stamina < 50.0,
		"a client drinks the last cup: it's gone on every machine, and only the drinker is refreshed")
	check(client.player.inventory.has("paper_cup") and not host.player.inventory.has("paper_cup"), "and only the drinker keeps the paper cup")
	# The lift that sticks at its landing: the host arms it, a client climbs down the bay.
	# Side by side (two bodies on one spot push each other out of the car).
	for i in machines.size():
		var l = machines[i]
		l.player.global_position = l.lift_a.to_global(Vector3(-0.6 + 1.2 * i, 0.1, 1.0))
		l.player.velocity = Vector3.ZERO
		l.lift_a.open(true)
	await _frames(5)
	host.sync.event("_arm_landing")
	host.sync.event("_ride_landing")
	check(await _until(func(): return machines.all(func(l): return l.landing.stalled and l.landing.raised and l.lift_b.contains(l.player.global_position)), 600),
		"the lift sticks a metre above its landing on every machine, with everyone in it")
	client.landing.hatch.interact(client.player)
	check(await _until(func(): return machines.all(func(l): return l.landing.hatch.is_open), 60), "a client pushes the hatch open for everyone")
	var bay: AABB = client.landing.bay_rect()
	client.player.global_position = client.landing._shaft.to_global(Vector3(bay.get_center().x, 0.1, 0.5))
	await _frames(5)
	client.landing.door_release.interact(client.player)
	check(await _until(func(): return machines.all(func(l): return not l.landing.stalled and absf(l.landing.access_door.rotation_degrees.y) > 80.0), 120),
		"the client pulls the release at the bay's foot: the access door swings open on every machine")
	ArtProps.drawers_of(client.filing)[2].interact(client.player)
	check(await _until(func(): return machines.all(func(l): return ArtProps.drawers_of(l.filing)[2].is_open), 60), "a client opens a drawer, and it's open on every machine")
	await t._coop_close(worlds)
