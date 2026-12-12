extends RefCounted
## Floor G on the way back is the floor the crew left (8d): what they opened,
## pulled, pried, lifted, patched, tied and fitted on Level 0 stands that way on
## Level 4, gear they carried into the lift lies beside its doors, and the spare
## terminal on Facilities' counter is a second front desk there too. A floor
## nobody has been through (a run started later) is untouched.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")
## Every sound a kit piece makes when it's worked.
const WORKED := ["clatter", "chain_hoist", "rattle", "fuse_pull", "fuse_fit", "fuse_pop", "gear_free", "gear_jam", "item", "clunk", "door_motor", "patch_plug", "click", "crt_on", "power_button", "plug_in"]


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the first night's work, on the way back")
	test_left()
	test_record_keeps()
	await test_untouched()
	await test_round_trip()
	await test_second_desk()
	await test_coop()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _said(term: Terminal, line: String) -> bool:
	return Array(term.transcript).any(func(l): return TerminalUI._plain(l).contains(line))


## The query the last hint says to type: the white line in it.
func _last_hint_query(p: Puzzle) -> String:
	var h: String = p.hints[-1]
	var from := h.find("[color=#ffffff]") + "[color=#ffffff]".length()
	return h.substr(from, h.find("[/color]") - from).strip_edges()


## Level 0 with its player out of the van, hands empty.
func _level_0(run_seed: int) -> Node:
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


## Level 4 in the run as it stands (its floor G reads Game.ground).
func _level_4() -> Node:
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	level.player.local_control = false
	level.player.inventory = Inventory.new()
	return level


## How often each of the kit's sounds has played anywhere on `level`.
func _worked(level: Node) -> Dictionary:
	var n := {}
	for node in [level] + level.find_children("*", "", true, false):
		for s in node.get_meta("sounds_played", []):
			if WORKED.has(s.kind):
				n[s.kind] = n.get(s.kind, 0) + 1
	return n


## What lies at the lift, sorted.
func _left(was: Dictionary) -> Array:
	var out: Array = GroundCarry.left(was)
	out.sort()
	return out


## The record alone: what went to the lift is what the floor no longer has.
func test_left() -> void:
	check(_left({}) == [] and _left({"vents": {"bench": "crowbar", "fuses": []}, "dock": {"freed": false}, "spare": ["power", "power_cord", "keyboard"], "keyboard": "keyboard", "power_cord": "power_cord"}) == [],
		"a floor nobody touched leaves nothing at the lift")
	check(_left({"vents": {"bench": ""}}) == ["crowbar"], "the bench's crowbar, carried off, is left at the lift")
	check(_left({"dock": {"freed": true}}) == ["crowbar"] and _left({"vents": {"bench": ""}, "dock": {"freed": true}}) == ["crowbar"],
		"so is the one out of the dock's gears, and with both gone it's still one: nobody carries two")
	check(_left({"vents": {"fuses": ["SUPPLY FAN"]}}) == ["fuse"] and _left({"vents": {"fuses": ["SUPPLY FAN", "LOBBY LIGHTS"]}}) == ["fuse", "fuse"], "a fuse for each empty slot")
	check(_left({"vents": {"bench": "fuse", "fuses": ["SUPPLY FAN"]}}) == ["crowbar"], "a fuse swapped onto the bench for the crowbar is on the bench, not at the lift")
	check(_left({"keyboard": "", "spare": ["power", "power_cord", "keyboard"]}) == ["keyboard"] and _left({"keyboard": "", "spare": ["power", "power_cord"]}) == [],
		"a keyboard picked up and never fitted is left there; fitted, it's on the terminal")
	check(_left({"power_cord": "", "keyboard": "", "spare": []}) == [] and _left({"power_cord": "", "spare": ["keyboard"]}) == [], "and the cord the same")
	check(_left({"keyboard": "crowbar", "vents": {"bench": ""}, "spare": ["power", "power_cord", "keyboard"]}) == ["keyboard"], "a crowbar swapped for the keyboard lies where the keyboard was")
	check(GroundCarry.LEFT_SPOTS.size() >= 7 and GroundCarry.LEFT_SPOTS.all(func(s): return G.LIFT_HALL.grow(-0.1).has_point(Vector2(s[0].x, s[0].z)) and s[0].x > G.LIFT_AT.x - 1.0 and absf(s[0].z - G.LIFT_AT.z) > Elevator.DOORWAY / 2.0 + 0.2),
		"there is a place by the lift for all of it (2 crowbars' worth, 4 fuses, a keyboard, a cord), on the lift hall's floor by the wall, clear of the lift's doorway")


## The record is the run's: a new run clears it, and a floor restarted starts from
## the same one.
func test_record_keeps() -> void:
	var game := _game()
	game.new_run(3)
	check(game.ground == {}, "a new run has no record of floor G")
	game.ground = {"cable": true, "vents": {"grilles": ["it"]}}
	game.mark_floor_start("level_4")
	game.ground["cable"] = false
	(game.ground["vents"]["grilles"] as Array).append("hall")
	game.restore_floor_start()
	check(game.ground == {"cable": true, "vents": {"grilles": ["it"]}}, "floor 10 restarted from its checkpoint reads the same record")
	game.new_run(4)
	check(game.ground == {}, "and the next run starts clean")


## A run with no record (started after Level 0): the floor as it has always been.
func test_untouched() -> void:
	print("Floor G on the way back: nobody was here")
	_game().new_run(6)
	var level = await _level_4()
	var v: GroundVents = level.g_vents
	check(v.carried() == {"grilles": [], "fuses": [], "gate": false, "bench": "crowbar"} and v.fan_runs() and level.find_children("*", "VentRibbon", true, false).all(func(r): return r.blowing),
		"with no record, every grille is down, every fuse in, the gate shut, the crowbar on the bench, the fan turning")
	check(level.g_dock.carried() == {"freed": false, "lifted": false} and level.g_cameras.carried() == {} and not level.g_cable_run.tied, "the roll-up door is down and jammed, no lead is patched, the cable is coiled")
	check(level.g_left.is_empty() and level.g_root.find_children("Gear_G-left*", "", true, false).is_empty(), "and nothing lies by the lift")
	var rig: TerminalRig = level.g_spare_rig
	check(rig.missing.has("power") and rig.missing.has("power_cord") and rig.missing.has("keyboard") and not rig.lit() and not level.g_spare_keyboard.taken and not level.g_spare_cord.taken,
		"the spare terminal is dark, its keyboard and cord somewhere on the floor")
	level.queue_free()
	await t.process_frame


## One night's work on Level 0, the lift, and the same floor under Level 4.
func test_round_trip() -> void:
	print("Floor G on the way back: as the crew left it")
	# What an untouched Level 4 sounds like at its start, to hear nothing more later.
	_game().new_run(11)
	var plain = await _level_4()
	var plain_heard := _worked(plain)
	plain.queue_free()
	await t.process_frame

	var level = await _level_0(11)
	var p: Player = level.player
	var me: int = level.players.id_of(p)
	var v: GroundVents = level.vents
	var cord_at: Vector3 = level.to_local(level.spare_cord.global_position)
	# The ducts: two grilles lifted, the fan's fuse and the lobby lights' pulled
	# (one put down on the bench for the crowbar), the gate pried.
	v.grilles["it"]._open(me)
	v.grilles["security"]._open(me)
	v.fuse_box.slot(GroundVents.FAN_CIRCUIT)._set_state(me, "empty")
	v.crowbar._picked(me, "fuse")
	v.fuse_box.slot("LOBBY LIGHTS")._set_state(me, "empty")
	v.gate._open(me)
	# The dock: the gears freed (hands full of crowbar already) and the door lifted.
	level.dock.gears._jam(me, false, 0.0)
	level.dock.chain._open(me)
	var lifted: bool = await t._until(func(): return level.dock.is_lifted(), 8.0)
	# The cameras: one lead to its own jack, one to the wrong one.
	var panel: PatchPanel = level.cameras.panel
	panel._hold(me, panel.labels.find("LOBBY"))
	panel._plug(me, panel.jack_labels.find("LOBBY"))
	panel._hold(me, panel.labels.find("HALL"))
	panel._plug(me, panel.jack_labels.find("DOCK"))
	# The cable tied, and the spare's keyboard found and fitted (its cord never).
	level.cable_run.tie(me, p)
	level.spare_keyboard._picked(me, "")
	level.spare_rig._fix("keyboard", me)
	p.inventory.remove("keyboard")
	await _frames(5)
	check(lifted and p.inventory.has("crowbar") and p.inventory.has("fuse") and not v.fan_runs(), "the first night: the crew work floor G over, and go to the lift with a crowbar and a fuse")
	level._leave_ground()
	var was: Dictionary = _game().ground
	check(not p.inventory.has("crowbar") and not p.inventory.has("fuse"), "as the lift's doors close the floor's gear leaves their hands, as before")
	var grilles: Array = was.vents.grilles
	check(grilles.size() == 2 and grilles.has("it") and grilles.has("security") and was.vents.fuses.size() == 2 and was.vents.gate and was.vents.bench == "fuse",
		"the run remembers the ducts: two grilles, two empty slots, the gate, a fuse on the bench (%s)" % [was.vents])
	check(was.dock == {"freed": true, "lifted": true} and was.cameras == {"LOBBY": "LOBBY", "DOCK": "HALL"} and was.cable and was.spare.has("power_cord") and not was.spare.has("keyboard") and was.keyboard == "" and was.power_cord == "power_cord",
		"and the dock, the two leads, the cable and the spare terminal's keyboard")
	var gone: Array = (was.left as Array).duplicate()
	gone.sort()
	check(gone == ["crowbar", "fuse"], "what went to the lift: a crowbar and a fuse (%s)" % [was.left])
	level.queue_free()
	await t.process_frame

	# The same run, hours later: floor 10's stairs come down onto the same floor.
	level = await _level_4()
	p = level.player
	v = level.g_vents
	var heard := _worked(level)
	check(WORKED.all(func(kind): return heard.get(kind, 0) <= plain_heard.get(kind, 0)), "on the way back the floor is built that way without a sound (%s, untouched %s)" % [heard, plain_heard])
	check(v.grilles["it"].is_open and v.grilles["security"].is_open and not v.grilles["office"].is_open and v.grilles["it"].get_prompt(p) == "[E] " + VentGrille.CLOSE and v.grilles["it"].climb_out != null,
		"the two grilles stand open, the rest are down")
	var ribbons: Array = level.find_children("*", "VentRibbon", true, false)
	var hum: SfxFan = v.fan.get_node_or_null("FanSound")
	check(not v.fan_runs() and v.fuse_box.slot(GroundVents.FAN_CIRCUIT).state == "empty" and not ribbons.is_empty() and ribbons.all(func(r): return not r.blowing) and v._spin == 0.0 and (hum == null or not hum.running),
		"the fan's fuse is still out: the fan is still, silent, and every ribbon hangs (%d)" % ribbons.size())
	var lobby: Array = level.lights.get("G-LOBBY", [])
	check(not v.fuse_box.is_live("LOBBY LIGHTS") and not lobby.is_empty() and lobby.all(func(l): return l.light_energy == 0.0) and v.fuse_box.is_live("HALL LIGHTS"),
		"so is the lobby lights': the lobby is dark, the hall is not")
	check(v.gate.is_open and v.gate.get_prompt(p) == "" and not v.crowbar.taken and v.crowbar.item == "fuse" and v.crowbar.get_prompt(p) == "[E] " + KitWords.say("pick_up", [KitWords.item("fuse")]),
		"the gate hangs open, and on the engineer's bench lies the fuse they put down")
	var dock: GroundDock = level.g_dock
	check(not dock.gears.jammed and dock.is_lifted() and absf(dock.door.gap() - GroundDock.LIFT) < 0.005 and dock.chain.get_prompt(p) == "",
		"the roll-up door stands a metre up, its gears free, nothing left to pull")
	var cams: GroundCameras = level.g_cameras
	check(cams.showing(GroundCameras.MONITORS.find("LOBBY")) == "LOBBY" and cams.showing(GroundCameras.MONITORS.find("DOCK")) == "HALL" and cams.showing(GroundCameras.MONITORS.find("HALL")) == "" and cams.panel.plugged.size() == 2,
		"the monitors show what was patched, the wrong lead too")
	check(level.g_cable_run.tied and level.g_cable_run.rope.visible, "the cable hangs where they tied it")
	var rig: TerminalRig = level.g_spare_rig
	var cord_now: Vector3 = level.g_root.to_local(level.g_spare_cord.global_position)
	check(rig.missing.has("power") and rig.missing.has("power_cord") and not rig.missing.has("keyboard") and level.g_spare.screen.keyboard.visible and level.g_spare_keyboard.taken and not level.g_spare_keyboard.visible,
		"the spare terminal has its keyboard, and the keyboard is gone from where it lay")
	check(not level.g_spare_cord.taken and cord_now.distance_to(cord_at) < 0.01, "its cord still lies where this run put it (%s)" % cord_now)
	# By the lift: the crowbar and the fuse.
	var left: Array = level.g_left
	var items: Array = left.map(func(g): return g.item)
	items.sort()
	var hall: Rect2 = G.LIFT_HALL
	check(items == ["crowbar", "fuse"] and left.all(func(g): var at: Vector3 = level.g_root.to_local(g.global_position); return hall.has_point(Vector2(at.x, at.z)) and absf(at.y) < 0.01 and g.get_parent() == level.g_root),
		"by the lift's doors, on the floor: the crowbar and the fuse they carried in")
	var bar: GearPickup = left.filter(func(g): return g.item == "crowbar")[0]
	var says: String = bar.get_prompt(p)
	bar.interact(p)
	await _frames(5)
	check(says == "[E] " + KitWords.say("pick_up", [KitWords.item("crowbar")]) and p.inventory.has("crowbar") and bar.taken, "picked up like any gear (\"%s\")" % says)
	var fuse: GearPickup = left.filter(func(g): return g.item == "fuse")[0]
	p.inventory.remove("crowbar")
	fuse.interact(p)
	await _frames(5)
	v.fuse_box.slot(GroundVents.FAN_CIRCUIT).interact(p)
	await _frames(5)
	check(v.fan_runs() and not p.inventory.has("fuse") and ribbons.all(func(r): return r.blowing), "and the fuse goes back in the fan's slot: it turns again, and the ribbons lift")
	level.queue_free()
	await t.process_frame


## The spare terminal on the way back: once it has its parts and is switched on,
## a second front desk under the same policy.
func test_second_desk() -> void:
	print("Floor G on the way back: the spare terminal is a second front desk")
	_game().new_run(6)
	_game().ground = {"spare": ["power"], "keyboard": "", "power_cord": ""}  # both fitted the first night
	var level = await _level_4()
	var p: Player = level.player
	var ui: TerminalUI = level.terminal_ui
	var spare: Terminal = level.g_spare
	var rig: TerminalRig = level.g_spare_rig
	var desk0: Transform3D = Transform3D(Basis.from_euler(Vector3(0, PI, 0)), G.SPARE_TERMINAL)
	check(spare.get_parent() == level.g_geo and spare.position.distance_to(desk0.origin) < 0.001 and level.find_children("CRT*", "Node3D", true, false).filter(func(n: Node3D): return n.global_position.distance_to(spare.global_position) < 0.1).size() <= 1,
		"it stands on Facilities' counter where Level 0's stood, and there's one screen there, not two")
	check(rig.missing == ["power"] and not rig.lit() and level.g_spare_keyboard.taken and level.g_spare_cord.taken and level.g_left.is_empty(), "fitted the first night, it has its keyboard and cord, and it's off for the night")
	check(spare.puzzles == level.front_desk.puzzles and spare.policy and spare.reads_cap and spare.policy_cap() == TerminalPolicy.CAP
			and level.db.run_silent("SELECT 1 FROM %s WHERE terminal = 'FACILITIES'" % TerminalPolicy.TABLE).is_empty(),
		"the front desk's own two puzzles are behind it, and it's under the policy with no row of its own: the default cap")
	level._on_exit()  # the crew is down on G: the lockup's gates are in reach
	var power_says: String = spare.get_prompt(p)
	spare.interact(p)
	var up: bool = await t._until(func(): return rig.is_assembled, 6.0)
	var shown: Array = Array(spare.transcript).map(func(l): return TerminalUI._plain(l))
	check(power_says == "[E] " + KitWords.say("power_on") and up and shown == ["HALCYON DATA SYSTEMS  -  WARDEN v3.1  -  FACILITIES", TerminalPolicy.BOOT_LINE, "Night lockup: gates."],
		"\"%s\" brings it on, and it boots with approved lines only (%s)" % [power_says, shown])
	ui.open(spare, p)
	ui.run("SELECT * FROM gates")
	await _frames(2)
	check(_said(spare, TerminalPolicy.REFUSAL), "the whole table on its own is refused here as at the desk")
	level.lie_time = 600.0
	ui.run("UPDATE gates SET unlocked = 1 WHERE name = 'loading_dock'")
	await _frames(3)
	check(_said(spare, level.TEXT.tip_dock) and not _said(level.front_desk, level.TEXT.tip_dock) and not level.entrance_puzzle.solved, "the card's dock UPDATE, copied here, gets SYSOP's why on this screen")
	ui.run(_last_hint_query(level.entrance_puzzle))
	await _frames(3)
	check(level.entrance_puzzle.solved and level.db.run_silent("SELECT unlocked FROM gates WHERE name = 'main_entrance'")[0]["unlocked"] == 1, "and the front doors' UPDATE typed here counts: the latch clicks")
	ui.close()
	level.queue_free()
	await t.process_frame


## Co-op: both machines read the same record off Level 0, and both build the
## same floor from it, the left gear in the same places.
func test_coop() -> void:
	print("Floor G on the way back: in co-op")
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
		l.player.inventory.remove("crowbar")
		l.player.inventory.remove("fuse")
	client.dock.gears.interact(client.player)
	await _frames(20)
	host.dock.chain.interact(host.player)
	var lifted: bool = await t._until(func(): return levels.all(func(l): return l.dock.is_lifted()), 8.0)
	client.player.inventory.remove("crowbar")
	client.vents.fuse_box.slot(GroundVents.FAN_CIRCUIT).interact(client.player)
	await _frames(20)
	var at_host: Dictionary = GroundCarry.read(host)
	var at_client: Dictionary = GroundCarry.read(client)
	check(lifted and at_host == at_client and at_host.dock == {"freed": true, "lifted": true} and at_host.vents.fuses == [GroundVents.FAN_CIRCUIT] and (at_host.left as Array).has("crowbar") and (at_host.left as Array).has("fuse"),
		"a client frees the gears and pulls the fan's fuse, the host lifts the door: both machines read the same floor (%s)" % [at_host.left])
	for l in levels:
		l._leave_ground()
	check(not client.player.inventory.has("fuse") and _game().ground == at_host, "and as the doors close, that is the run's record")
	await t._coop_close(worlds)

	_game().ground = at_host
	worlds = await t._coop_worlds(1)
	levels = await t._coop_load(worlds, "res://scenes/level_4.tscn")
	host = levels[0]
	client = levels[1]
	for l in levels:
		l.player.local_control = false
		l.player.inventory.remove("crowbar")
		l.player.inventory.remove("fuse")
	var places := func(l): return l.g_left.map(func(g): return [g.item, l.g_root.to_local(g.global_position).snapped(Vector3.ONE * 0.01), String(g.name)])
	check(host.g_left.size() == 2 and places.call(host) == places.call(client) and levels.all(func(l): return l.g_dock.is_lifted() and not l.g_vents.fan_runs()),
		"on the way back both machines build the same floor, the gear by the lift in the same places (%s)" % [places.call(host)])
	var bar: GearPickup = client.g_left.filter(func(g): return g.item == "crowbar")[0]
	bar.interact(client.player)
	await _frames(20)
	check(levels.all(func(l): return l.g_left.filter(func(g): return g.item == "crowbar")[0].taken) and client.player.inventory.has("crowbar"), "a client takes the crowbar from the lift hall: it's gone on every machine, and the client's")
	await t._coop_close(worlds)
