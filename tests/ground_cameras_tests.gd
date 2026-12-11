extends RefCounted
## Floor G's camera patch panel (S5): the security post's monitors show stale
## pictures until a camera's lead is plugged into a monitor's jack; then that
## monitor shows what the camera sees. The right jack puts each picture on its
## own screen; a wrong one still works, on the wrong screen. The same panel worked
## by a client in co-op, and standing on the way out.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the camera patch panel")
	test_shape()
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


## Level 0 with its player out of the van, as the largest of the crew, hands empty.
func _level(run_seed: int) -> Node:
	_game().new_run(run_seed)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.body = CrewBody.largest()
	p.inventory = Inventory.new()
	t._lower_chapters_read([level])
	return level


## `p` takes the lead of camera `line` and plugs it into the jack labelled `jack`.
func _patch(cams: GroundCameras, p: Player, line: String, jack: String) -> void:
	cams.panel.ports[cams.panel.labels.find(line)].interact(p)
	await _frames(6)
	cams.panel.jacks[cams.panel.jack_labels.find(jack)].interact(p)
	await _frames(6)


func test_shape() -> void:
	var post: Rect2 = G.SECURITY
	var panel: Vector3 = GroundCameras.PANEL
	var bank: Vector3 = GroundCameras.BANK
	var half: float = GroundCameras.LABELS.size() * PatchPanel.GAP / 2.0 + 0.05
	check(GroundCameras.LABELS == ["LOBBY", "HALL", "ELEVATORS", "DOCK"], "the four camera lines are LOBBY, HALL, ELEVATORS and DOCK, as approved")
	var monitors: Array = GroundCameras.MONITORS.duplicate()
	monitors.sort()
	var lines: Array = GroundCameras.LABELS.duplicate()
	lines.sort()
	check(monitors == lines and GroundCameras.MONITORS[3] == "LOBBY" and GroundCameras.MONITORS[0] == "DOCK",
		"each monitor is one camera's: read from the chair, LOBBY and HALL on top, ELEVATORS and DOCK under them")
	check(post.grow(-0.1).has_point(Vector2(panel.x, panel.z)) and absf(panel.z - (post.end.y - 0.15)) < 0.001 and panel.y > 1.1 and panel.y < 1.7
			and panel.x - half > bank.x + GroundCameras.SHELL.x + 0.3 and panel.x + half < post.end.x - 1.0,
		"the patch panel hangs on the security post's south wall beside the monitors, at a hand's height")
	var screens: Array = range(4).map(func(n): return GroundCameras.screen(n))
	check(screens.all(func(s: Vector3): return post.has_point(Vector2(s.x, s.z)) and s.y > bank.y and s.y < 1.8) and screens[2].y > screens[0].y and screens[1].x > screens[0].x,
		"the four monitors stand on their desk, two over two")
	var rooms := {"LOBBY": [G.LOBBY, G.LOBBY_H], "HALL": [G.HALL, G.HALL_H], "ELEVATORS": [G.LIFT_HALL, G.LIFT_HALL_H], "DOCK": [G.DOCK_BAY, G.BACK_H]}
	var bad: Array = []
	for line in GroundCameras.LABELS:
		var eye: Vector3 = GroundCameras.VIEWS[line][0]
		var looks: Vector3 = GroundCameras.VIEWS[line][1]
		var room: Rect2 = rooms[line][0]
		if not (room.grow(-0.3).has_point(Vector2(eye.x, eye.z)) and eye.y > 2.5 and eye.y < rooms[line][1] - 0.1 and room.has_point(Vector2(looks.x, looks.z)) and looks.y < 1.2):
			bad.append(line)
	check(bad.is_empty(), "each camera hangs high in its own room, out of reach, looking down into it (%s)" % [bad])
	check(G.LOCKED.has("SECURITY") and GroundVents.GRILLES.any(func(g): return g[0] == "security" and post.has_point(g[1])),
		"the security post's door is locked: the way in is the ducts' grille in its floor")


## Alone: stale pictures, one lead to its own jack, one to the wrong jack, all
## four right, and one pulled out again.
func test_first_night() -> void:
	var level = await _level(6)
	var p: Player = level.player
	var cams: GroundCameras = level.cameras
	var panel: PatchPanel = cams.panel
	var at: Vector3 = level.to_local(panel.global_position)
	check(at.distance_to(GroundCameras.PANEL) < 0.001 and panel.global_basis.z.dot(level.global_basis * Vector3(0, 0, -1)) > 0.99 and panel.labels == GroundCameras.LABELS,
		"the first night the patch panel is on the security post's wall, facing the room")
	# Each camera is there to be noticed: its housing draws from anywhere in its room
	# (the lobby's hangs higher than the draw limit looks for a floor under a prop).
	var housings: Array = cams.get_children().filter(func(n): return n is Node3D and not n is MeshInstance3D and n != panel)
	var short: Array = []
	for i in housings.size():
		var room: Rect2 = GroundCameras.ROOMS[GroundCameras.LABELS[i]]
		var reach: float = minf(room.size.length(), ArtPerf.ROOM_RANGE_MAX)
		for part in housings[i].find_children("*", "MeshInstance3D", true, false):
			if part.visibility_range_end > 0.0 and part.visibility_range_end < reach - 0.01:
				short.append([GroundCameras.LABELS[i], part.visibility_range_end])
	check(housings.size() == 4 and short.is_empty(), "each camera's housing is seen from across its own room, the lobby's too (%s)" % [short])
	check(panel.jack_labels != panel.labels and panel.plugged.is_empty() and cams.pictures.size() == 4 and cams.pictures.all(func(m): return not m.visible),
		"no lead is plugged in, the jacks are in another order (%s), and no monitor has a live picture" % [panel.jack_labels])
	check(cams.eyes.size() == 4 and cams.eyes.values().all(func(v: SubViewport): return v.render_target_update_mode == SubViewport.UPDATE_DISABLED and v.size == GroundCameras.STILL),
		"and with nothing patched no camera takes a picture")
	var stale: Array = level.find_children("CameraMonitors", "Node3D", true, false)
	var over: bool = true
	for n in 4:
		var pic: Vector3 = level.to_local(cams.pictures[n].global_position)
		var shell: Vector3 = GroundCameras.screen(n)
		over = over and absf(pic.x - shell.x) < 0.001 and absf(pic.y - shell.y - 0.01) < 0.001 and pic.z < shell.z - 0.2 and pic.z > shell.z - 0.22
	check(stale.size() == 1 and level.to_local(stale[0].global_position).distance_to(GroundCameras.BANK) < 0.001 and over,
		"each live picture lies just over its monitor's stale one, facing the chair")
	# Room to stand at the panel.
	check(p._fits(level.to_global(Vector3(GroundCameras.PANEL.x, 0.02, GroundCameras.PANEL.z - 0.75)), p.body.stand), "the largest of the crew has room to stand at the panel")

	# One lead, to its own jack.
	var port: PatchPoint = panel.ports[panel.labels.find("LOBBY")]
	var jack: PatchPoint = panel.jacks[panel.jack_labels.find("LOBBY")]
	var take: String = port.get_prompt(p)
	var empty: String = jack.get_prompt(p)
	port.interact(p)
	await _frames(6)
	var plug: String = jack.get_prompt(p)
	jack.interact(p)
	await _frames(6)
	check(take == "[E] " + KitWords.say("lead_take", ["LOBBY"]) and empty == "LOBBY" and plug == "[E] " + KitWords.say("lead_plug", ["LOBBY"]),
		"a lead says \"%s\", a jack its name, and with the lead in hand \"%s\"" % [take, plug])
	var lobby: int = GroundCameras.MONITORS.find("LOBBY")
	check(panel.is_linked("LOBBY") and cams.showing(lobby) == "LOBBY" and cams.is_right(lobby) and cams.pictures[lobby].visible
			and range(4).filter(func(n): return cams.pictures[n].visible).size() == 1 and not panel.is_solved,
		"plugged into the LOBBY jack, the lobby's camera comes up on the LOBBY monitor and on no other")
	var view: SubViewport = cams.eyes["LOBBY"]
	var eye: Camera3D = view.get_child(0)
	var want: Vector3 = level.to_global(GroundCameras.VIEWS["LOBBY"][0])
	var aimed: bool = await t._until(func(): return eye.global_position.distance_to(want) < 0.01, 2.0)
	var to: Vector3 = (level.to_global(GroundCameras.VIEWS["LOBBY"][1]) - want).normalized()
	check(aimed and (-eye.global_basis.z).dot(to) > 0.999 and (cams.pictures[lobby].material_override as ShaderMaterial).get_shader_parameter("feed") == view.get_texture(),
		"within a moment its camera, high in the lobby, takes the picture that monitor shows")
	var idle: Camera3D = (cams.eyes["DOCK"] as SubViewport).get_child(0)
	check(idle.global_position.distance_to(level.to_global(GroundCameras.VIEWS["DOCK"][0])) > 1.0, "a camera nobody has patched takes none")

	# A lead in the wrong jack still works: the wrong screen shows it.
	await _patch(cams, p, "HALL", "DOCK")
	var dock: int = GroundCameras.MONITORS.find("DOCK")
	var hall: int = GroundCameras.MONITORS.find("HALL")
	check(not panel.is_linked("HALL") and cams.showing(dock) == "HALL" and not cams.is_right(dock) and cams.pictures[dock].visible and not cams.pictures[hall].visible
			and (cams.pictures[dock].material_override as ShaderMaterial).get_shader_parameter("feed") == (cams.eyes["HALL"] as SubViewport).get_texture(),
		"the HALL lead in the DOCK jack puts the hall's camera on the DOCK monitor: a picture, on the wrong screen")
	var unplug: String = panel.jacks[panel.jack_labels.find("DOCK")].get_prompt(p)
	check(unplug == "[E] " + KitWords.say("lead_unplug", ["HALL"]), "that jack then says \"%s\"" % unplug)

	# All four where they belong.
	for line in ["HALL", "ELEVATORS", "DOCK"]:
		await _patch(cams, p, line, line)
	check(panel.is_solved and range(4).all(func(n): return cams.is_right(n) and cams.pictures[n].visible),
		"with every lead in its own jack, all four monitors show their own cameras")
	var eyes_up: bool = await t._until(func(): return GroundCameras.LABELS.all(func(l): return ((cams.eyes[l] as SubViewport).get_child(0) as Camera3D).global_position.distance_to(level.to_global(GroundCameras.VIEWS[l][0])) < 0.01), 2.0)
	check(eyes_up, "and every camera is taking pictures from its own wall")

	# Pulled out again, the picture goes.
	panel.jacks[panel.jack_labels.find("ELEVATORS")].interact(p)
	await _frames(6)
	var lifts: int = GroundCameras.MONITORS.find("ELEVATORS")
	check(not cams.pictures[lifts].visible and cams.showing(lifts) == "" and not panel.is_solved and panel.held_by(panel.labels.find("ELEVATORS")) != -1,
		"a lead pulled out takes its picture with it: that monitor is back to its stale one")
	level.queue_free()
	await t.process_frame

	# Another run, another order of jacks.
	var orders := {}
	for s in range(1, 21):
		_game().new_run(s)
		orders[PatchPanel.shuffled(GroundCameras.LABELS, "g_cameras")] = true
	check(orders.size() >= 4 and not orders.has(GroundCameras.LABELS), "over 20 runs the jacks come in %d different orders, never the leads' own" % orders.size())


## A client patches two leads; every machine shows the same pictures.
func test_coop() -> void:
	print("Floor G: the camera patch panel in co-op")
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
	check(host.cameras.panel.jack_labels == client.cameras.panel.jack_labels, "in co-op every machine has the jacks in the same order")
	await _patch(client.cameras, client.player, "DOCK", "DOCK")
	await _frames(14)
	var dock: int = GroundCameras.MONITORS.find("DOCK")
	check(levels.all(func(l): return l.cameras.panel.is_linked("DOCK") and l.cameras.pictures[dock].visible and l.cameras.is_right(dock)),
		"a client plugs the DOCK lead in, and the dock's picture comes up on every machine")
	await _patch(host.cameras, host.player, "LOBBY", "HALL")
	await _frames(14)
	var hall: int = GroundCameras.MONITORS.find("HALL")
	check(levels.all(func(l): return l.cameras.showing(hall) == "LOBBY" and l.cameras.pictures[hall].visible and not l.cameras.panel.is_solved),
		"the host's wrong patch shows the same wrong picture to everyone")
	await t._coop_close(worlds)


## On the way out the panel is as nobody touched it, and works the same from
## where floor G stands under floor 10.
func test_way_out() -> void:
	print("Floor G: the camera patch panel on the way out")
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	var cams: GroundCameras = level.g_cameras
	var at: Vector3 = level.g_root.to_local(cams.panel.global_position)
	check(cams != null and at.distance_to(GroundCameras.PANEL) < 0.001 and cams.panel.plugged.is_empty() and cams.pictures.all(func(m): return not m.visible)
			and str(cams.panel.name).contains("G-"),
		"on the way out the panel hangs where it hung, nothing patched")
	await _patch(cams, p, "ELEVATORS", "ELEVATORS")
	var lifts: int = GroundCameras.MONITORS.find("ELEVATORS")
	var eye: Camera3D = (cams.eyes["ELEVATORS"] as SubViewport).get_child(0)
	var want: Vector3 = level.g_root.to_global(GroundCameras.VIEWS["ELEVATORS"][0])
	var aimed: bool = await t._until(func(): return eye.global_position.distance_to(want) < 0.01, 2.0)
	check(cams.is_right(lifts) and cams.pictures[lifts].visible and aimed, "and a lead patched there brings up the lift hall as it is now, from the ground floor's own place under floor 10")
	level.queue_free()
	await t.process_frame
