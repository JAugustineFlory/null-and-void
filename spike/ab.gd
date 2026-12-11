extends SceneTree
## SPIKE: where do hidden floors' frame costs go? One process, one camera, the same story
## state: build every wing stacked, enter one floor, then measure the same view with the
## other wings (a) hidden and paused, (b) taken out of the tree, (c) hidden and paused
## again, (d) out of the tree via process only, and so on.
## godot -s res://spike/ab.gd -- --floor=5 --frames=120

var floor_i := 5
var frames := 120
var out := {}
var late := true


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		match kv[0]:
			"floor": floor_i = int(kv[1])
			"frames": frames = int(kv[1])
			"late": late = kv[1] == "1"
	_main.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _measure(tag: String) -> void:
	await _frames(30)
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var d: Array[float] = []
	var setup: Array[float] = []
	var cpu: Array[float] = []
	var gpu: Array[float] = []
	var proc: Array[float] = []
	var draws: Array[float] = []
	var objs: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		d.append((now - last) / 1000.0)
		last = now
		setup.append(RenderingServer.get_frame_setup_time_cpu())
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		objs.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	out[tag] = {"frame": _p50(d), "setup_cpu": _p50(setup), "render_cpu": _p50(cpu), "render_gpu": _p50(gpu), "process": _p50(proc), "draws": _p50(draws), "objects": _p50(objs)}
	print("AB ", tag, " ", JSON.stringify(out[tag]))


func _main() -> void:
	var World = load("res://scripts/world/world.gd")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := root.get_node("/root/Game")
	game.new_run(4242)
	game.open_at_home = false
	game.open_at_wing = 0
	World.stacked = true
	World.pause_late = late
	World.wing_paused_on_load = true
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	while world.current == null:
		await process_frame
	world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
	for i in World.ROUTE.size():
		world.load_wing(i)
	var key: String = World.ROUTE[floor_i].key
	if floor_i != 0:
		world.enter_wing(floor_i)
		world.players.place_all(world.current)
	world.focus(key)
	var others: Array = world.wings.keys().filter(func(k): return k != key).map(func(k): return world.wings[k])
	await _measure("a_hidden_paused")
	var before := _snap(others)
	for w in others:
		w.process_mode = Node.PROCESS_MODE_INHERIT
	await _measure("d_hidden_running")
	var after := _snap(others)
	var changed := {}
	for k in before:
		if after.get(k) != before[k]:
			var cls := str(before[k][0])
			changed[cls] = int(changed.get(cls, 0)) + 1
			if changed[cls] <= 3:
				print("AB changed ", k, " ", before[k], " -> ", after.get(k))
	print("AB changed_by_class ", changed)
	for w in others:
		w.process_mode = Node.PROCESS_MODE_DISABLED
	await _measure("d2_paused_after_running")
	var lights: Array = []
	for w in others:
		lights.append_array(w.find_children("*", "Light3D", true, false))
	var shadowed := lights.filter(func(l): return l.shadow_enabled)
	out["hidden_lights"] = {"all": lights.size(), "shadowed": shadowed.size(), "omni": lights.filter(func(l): return l is OmniLight3D).size(), "spot": lights.filter(func(l): return l is SpotLight3D).size(), "directional": lights.filter(func(l): return l is DirectionalLight3D).size()}
	print("AB lights ", out["hidden_lights"])
	for l in shadowed:
		l.shadow_enabled = false
	await _measure("g_paused_hidden_shadows_off")
	for l in shadowed:
		l.shadow_enabled = true
	await _measure("g2_shadows_back")
	for l in lights:
		l.visible = false
	await _measure("h_paused_lights_hidden_too")
	for w in others:
		world.remove_child(w)
	await _measure("b_out_of_tree")
	print("AB_RESULT ", JSON.stringify(out))
	quit(0)


func _snap(ws: Array) -> Dictionary:
	var d := {}
	for w in ws:
		for n in w.find_children("*", "Node3D", true, false):
			var row := [n.get_class(), n.visible, n.is_inside_tree(), str(n.get_parent().name)]
			if n is Light3D:
				row.append_array([n.shadow_enabled, snappedf(n.light_energy, 0.01)])
			if n is GeometryInstance3D:
				row.append_array([n.cast_shadow, n.visibility_range_end])
			d[str(w.get_path_to(n)) + "@" + str(w.name)] = row
		d["#count@" + str(w.name)] = [w.find_children("*", "Node3D", true, false).size()]
	return d


func _lights_off(w: Node) -> void:
	for l in w.find_children("*", "Light3D", true, false):
		l.queue_free()


func _p50(a: Array[float]) -> float:
	var s := a.duplicate()
	s.sort()
	return snappedf(s[s.size() / 2], 0.01)
