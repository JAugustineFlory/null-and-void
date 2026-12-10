extends SceneTree
## SPIKE (not for merge): how much does keeping the whole building loaded cost?
## godot -s res://spike/whole_building.gd -- --mode=today|stacked|background --floor=<route index> --frames=300
## today: the World as it is, opened on that floor (it and whatever it loads ahead).
## stacked: every wing built at once at its storey, all but that floor hidden and paused.
## background: like stacked, but one wing built per frame while the floor is played.

var mode := "today"
var floor_i := 0
var frames := 300
var out := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		match kv[0]:
			"mode": mode = kv[1]
			"floor": floor_i = int(kv[1])
			"frames": frames = int(kv[1])
	_main.call_deferred()


func _rss() -> Dictionary:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	var r := {}
	if f:
		while not f.eof_reached():
			var line := f.get_line()
			if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"):
				r[line.get_slice(":", 0)] = int(line.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
	return r


func _mem(tag: String) -> void:
	var m := _rss()
	m["static_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	m["video_mb"] = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	m["nodes"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	out["mem_" + tag] = m


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _main() -> void:
	var World = load("res://scripts/world/world.gd")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := root.get_node("/root/Game")
	game.new_run(4242)
	game.open_at_home = false
	game.open_at_wing = floor_i if mode == "today" else 0
	World.stacked = mode != "today"
	_mem("before")
	var t0 := Time.get_ticks_usec()
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	while world.current == null:
		await process_frame
	out["world_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	var key: String = World.ROUTE[floor_i].key
	if mode == "stacked":
		world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
		var times := {}
		var t1 := Time.get_ticks_usec()
		for i in World.ROUTE.size():
			var w0 := Time.get_ticks_usec()
			world.load_wing(i)
			var w = world.wings[World.ROUTE[i].key]
			times[World.ROUTE[i].key] = {"total": (Time.get_ticks_usec() - w0) / 1000.0, "parts": w.get_meta("spike_ms", {})}
		out["all_wings_ms"] = (Time.get_ticks_usec() - t1) / 1000.0
		out["wing_ms"] = times
		if floor_i != 0:
			world.enter_wing(floor_i)
			world.players.place_all(world.current)
		world.focus(key)
		if "--census" in OS.get_cmdline_user_args():
			await _frames(5)
			var by := {}
			for n in world.find_children("*", "VisualInstance3D", true, false):
				if not n.is_visible_in_tree():
					continue
				var top: Node = n
				while top.get_parent() != world and top.get_parent() != root and top.get_parent() != null:
					top = top.get_parent()
				var k := str(top.name) + ("(wing)" if world.wings.values().has(top) else "")
				by[k] = int(by.get(k, 0)) + 1
			out["visible_by_top"] = by
	elif mode == "background":
		world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
		world.focus(World.ROUTE[0].key)
		await _frames(30)
		var worst := 0.0
		var hitches := {}
		for i in World.ROUTE.size():
			if world.wings.has(World.ROUTE[i].key):
				continue
			var w0 := Time.get_ticks_usec()
			world.load_wing(i)
			await process_frame
			var ms := (Time.get_ticks_usec() - w0) / 1000.0
			hitches[World.ROUTE[i].key] = ms
			worst = maxf(worst, ms)
			await _frames(5)
		out["background_hitch_ms"] = hitches
		out["background_worst_ms"] = worst
	await _frames(60)
	_mem("loaded")
	out["wings_loaded"] = world.wings.keys()
	# Frame time on the current floor, standing at its spawn.
	var deltas: Array[float] = []
	var proc: Array[float] = []
	var phys: Array[float] = []
	var draws: Array[float] = []
	var objs: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in frames:
		await process_frame
		var now := Time.get_ticks_usec()
		deltas.append((now - last) / 1000.0)
		last = now
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		objs.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	out["frame_ms"] = _stats(deltas)
	out["process_ms"] = _stats(proc)
	out["physics_ms"] = _stats(phys)
	out["draw_calls"] = _stats(draws)
	out["objects_drawn"] = _stats(objs)
	_mem("end")
	out["mode"] = mode
	out["floor"] = key
	out["window"] = DisplayServer.window_get_size() if DisplayServer.get_name() != "headless" else "headless"
	print("SPIKE_RESULT ", JSON.stringify(out))
	quit(0)


func _stats(a: Array[float]) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	return {"mean": snappedf(total / s.size(), 0.01), "p50": snappedf(s[s.size() / 2], 0.01), "p95": snappedf(s[int(s.size() * 0.95)], 0.01), "max": snappedf(s[-1], 0.01)}
