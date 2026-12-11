extends Control
## SPIKE (not for merge): the whole-building benchmark, as a game anyone can run.
## Opened with no arguments it is the runner: it starts itself again once per
## measurement (each in a fresh process, so memory is that run's own), waits for each,
## and writes every result to a text file it names on screen. Started with
## --spike-child it is one measurement (see spike/whole_building.gd for the modes).

const RUNS := [
	{"mode": "today", "floor": 0}, {"mode": "stacked", "floor": 0},
	{"mode": "today", "floor": 5}, {"mode": "stacked", "floor": 5},
	{"mode": "today", "floor": 7}, {"mode": "stacked", "floor": 7},
	{"mode": "background", "floor": 0},
	{"mode": "ab", "floor": 5}, {"mode": "ab", "floor": 7},
]
const SIZES := ["1280x800", "1920x1080"]
const FLOOR_NAMES := {0: "G (ground floor)", 5: "floor 9", 7: "B2"}
const RUN_TIMEOUT_S := 300.0
const FRAMES := 300

var _label: Label
var _out := {}
var _results: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--spike-child" in args:
		_child.call_deferred(args)
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.offset_left = 40
	_label.offset_top = 40
	_label.offset_right = -40
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 22)
	add_child(_label)
	_runner.call_deferred()


# --- The runner ---------------------------------------------------------------------

func _say(text: String) -> void:
	_label.text = "Null & Void: whole-building measurement\n\n" + text
	print(text)


func _results_path() -> String:
	var desk := OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
	var dir := desk if desk != "" and DirAccess.dir_exists_absolute(desk) else ProjectSettings.globalize_path("user://")
	return dir.path_join("NullAndVoid-whole-building-results.txt")


func _runner() -> void:
	var plan: Array = []
	for size in SIZES:
		for r in RUNS:
			if r.mode in ["background", "ab"] and size != SIZES[0]:
				continue
			plan.append({"mode": r.mode, "floor": r.floor, "size": size})
	var exe := OS.get_executable_path()
	var pre: Array = [] if OS.has_feature("template") else ["--path", ProjectSettings.globalize_path("res://")]
	var cmd := OS.get_cmdline_args()
	var at := cmd.find("--rendering-driver")
	if at >= 0 and at + 1 < cmd.size():  # a driver picked for the runner goes to every run
		pre += ["--rendering-driver", cmd[at + 1]]
	var frames := FRAMES
	if "--spike-quick" in OS.get_cmdline_user_args():  # a quick check of the runner itself
		plan = [plan[2], plan[3]]
		frames = 30
	for i in plan.size():
		var r: Dictionary = plan[i]
		_say("Run %d of %d: %s, %s, %s.\n\nA game window opens for each run and closes by itself. Please leave the computer alone until this says it's done (a few minutes)." % [i + 1, plan.size(), r.mode, FLOOR_NAMES[r.floor], r.size])
		await get_tree().create_timer(0.5).timeout
		var file := ProjectSettings.globalize_path("user://spike_run_%d.json" % i)
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
		for extra in [".stage", ".log"]:
			if FileAccess.file_exists(file + extra):
				DirAccess.remove_absolute(file + extra)
		var pid := OS.create_process(exe, pre + ["--log-file", file + ".log", "--resolution", r.size, "--", "--spike-child", "--mode=" + r.mode, "--floor=%d" % r.floor, "--frames=%d" % frames, "--out=" + file])
		var waited := 0.0
		while pid > 0 and OS.is_process_running(pid) and waited < RUN_TIMEOUT_S:
			await get_tree().create_timer(0.5).timeout
			waited += 0.5
		if pid > 0 and OS.is_process_running(pid):
			OS.kill(pid)
		var got: Variant = null
		if FileAccess.file_exists(file):
			got = JSON.parse_string(FileAccess.get_file_as_string(file))
		if got is Dictionary:
			got["size"] = r.size
			_results.append(got)
		else:
			var stage := FileAccess.get_file_as_string(file + ".stage") if FileAccess.file_exists(file + ".stage") else "never started"
			var log_tail := ""
			if FileAccess.file_exists(file + ".log"):
				var log_lines := FileAccess.get_file_as_string(file + ".log").split("\n")
				log_tail = "\n".join(log_lines.slice(maxi(0, log_lines.size() - 40)))
			_results.append({"mode": r.mode, "floor_i": r.floor, "size": r.size, "error": "no result (pid %d, %.0f s; last step: %s)" % [pid, waited, stage], "log_tail": log_tail})
	var path := _results_path()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		path = ProjectSettings.globalize_path("user://NullAndVoid-whole-building-results.txt")
		f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(_report())
	f.close()
	_say("Done. The results are saved here:\n\n%s\n\nPlease send that file back. You can close this window now." % path)


func _report() -> String:
	var first: Dictionary = {}
	for r in _results:
		if r.has("system"):
			first = r
			break
	var lines: Array[String] = []
	lines.append("Null & Void whole-building spike results (%s)" % Time.get_datetime_string_from_system())
	if first.has("system"):
		for k in first.system:
			lines.append("%s: %s" % [k, first.system[k]])
	lines.append("")
	lines.append("FRAME TIME on the current floor, standing at its spawn (ms: median / 95th percentile / worst; draw calls median)")
	for r in _results:
		if r.has("error"):
			lines.append("  %-9s %-10s %-17s ERROR: %s" % [r.size, r.mode, FLOOR_NAMES.get(int(r.get("floor_i", 0)), "?"), r.error])
			continue
		lines.append("  %-9s %-10s %-17s %7.2f / %7.2f / %7.2f   draws %5d   process %.2f   physics %.2f" % [r.size, r.mode, FLOOR_NAMES.get(int(r.floor_i), "?"),
			r.frame_ms.p50, r.frame_ms.p95, r.frame_ms.max, int(r.draw_calls.p50), r.process_ms.p50, r.physics_ms.p50])
	lines.append("")
	lines.append("MEMORY at the end of each run (MB: process peak / process now / engine static / video)")
	for r in _results:
		if r.has("error"):
			continue
		var m: Dictionary = r.mem_end
		lines.append("  %-9s %-10s %-17s %s / %s / %.0f / %.0f   (%d wings loaded, %d nodes)" % [r.size, r.mode, FLOOR_NAMES.get(int(r.floor_i), "?"),
			str(m.get("peak_mb", "?")), str(m.get("now_mb", "?")), m.static_mb, m.video_mb, r.wings_loaded.size(), int(m.nodes)])
	lines.append("")
	lines.append("BUILD TIME of every wing, all built at once (ms: total / build / navmesh / the rest)")
	for r in _results:
		if r.get("mode", "") != "stacked" or not r.has("wing_ms"):
			continue
		lines.append("  %s, %s: world %.0f, the other wings %.0f in all" % [r.size, FLOOR_NAMES.get(int(r.floor_i), "?"), r.world_ms, r.all_wings_ms])
		for k in r.wing_ms:
			var w: Dictionary = r.wing_ms[k]
			var p: Dictionary = w.get("parts", {})
			lines.append("    %-8s %7.0f / %6.0f / %5.0f / %6.0f" % [k, w.total, p.get("build", 0.0), p.get("navmesh", 0.0), p.get("rest", 0.0)])
	for r in _results:
		if r.get("mode", "") == "background" and r.has("background_hitch_ms"):
			lines.append("")
			lines.append("BACKGROUND BUILD, one wing per frame while G is played: the frame each wing freezes (ms)")
			for k in r.background_hitch_ms:
				lines.append("    %-8s %7.0f" % [k, r.background_hitch_ms[k]])
	for r in _results:
		if r.get("mode", "") == "ab" and r.has("ab"):
			if not lines.has("SAME VIEW, other floors hidden and paused vs taken out (ms median; draws)"):
				lines.append("")
				lines.append("SAME VIEW, other floors hidden and paused vs taken out (ms median; draws)")
			lines.append("    %-17s hidden %7.2f (%d draws)   taken out %7.2f (%d draws)" % [FLOOR_NAMES.get(int(r.floor_i), "?"), r.ab.hidden.frame_ms.p50, int(r.ab.hidden.draw_calls.p50), r.ab.out.frame_ms.p50, int(r.ab.out.draw_calls.p50)])
	for r in _results:
		if r.has("log_tail"):
			lines.append("")
			lines.append("LOG of the failed run (%s, %s): %s" % [r.mode, r.size, r.error])
			lines.append(r.log_tail)
	lines.append("")
	lines.append("RAW")
	for r in _results:
		lines.append(JSON.stringify(r))
	return "\n".join(lines) + "\n"


# --- One measurement (a child process) -----------------------------------------------

func _child(args: PackedStringArray) -> void:
	var mode := "today"
	var floor_i := 0
	var frames := FRAMES
	var out_path := ""
	for a in args:
		var kv := a.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"mode": mode = kv[1]
			"floor": floor_i = int(kv[1])
			"frames": frames = int(kv[1])
			"out": out_path = kv[1]
	_stage_path = out_path + ".stage" if out_path != "" else ""
	_stage("starting")
	var World = load("res://scripts/world/world.gd")
	var tree := get_tree()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := get_node("/root/Game")
	game.new_run(4242)
	game.open_at_home = false
	game.open_at_wing = floor_i if mode == "today" else 0
	World.stacked = mode != "today"
	_out["system"] = {"os": OS.get_name() + " " + OS.get_version(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_vendor() + " " + RenderingServer.get_video_adapter_name(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) + " on " + RenderingServer.get_current_rendering_driver_name(),
		"godot": Engine.get_version_info().string}
	_mem("before")
	var t0 := Time.get_ticks_usec()
	var world = load("res://scenes/world.tscn").instantiate()
	tree.root.add_child(world)
	hide()
	while world.current == null:
		await tree.process_frame
	_out["world_ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	var key: String = World.ROUTE[floor_i].key
	_stage("world built")
	if mode in ["stacked", "ab"]:
		world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
		var times := {}
		var t1 := Time.get_ticks_usec()
		for i in World.ROUTE.size():
			var w0 := Time.get_ticks_usec()
			world.load_wing(i)
			var w = world.wings[World.ROUTE[i].key]
			times[World.ROUTE[i].key] = {"total": (Time.get_ticks_usec() - w0) / 1000.0, "parts": w.get_meta("spike_ms", {})}
		_out["all_wings_ms"] = (Time.get_ticks_usec() - t1) / 1000.0
		_out["wing_ms"] = times
		if floor_i != 0:
			world.enter_wing(floor_i)
			world.players.place_all(world.current)
		world.focus(key)
	elif mode == "background":
		world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
		world.focus(World.ROUTE[0].key)
		await _frames(30)
		var hitches := {}
		for i in World.ROUTE.size():
			if world.wings.has(World.ROUTE[i].key):
				continue
			_stage("background: building " + World.ROUTE[i].key)
			var w0 := Time.get_ticks_usec()
			world.load_wing(i)
			await tree.process_frame
			hitches[World.ROUTE[i].key] = (Time.get_ticks_usec() - w0) / 1000.0
			await _frames(5)
		_out["background_hitch_ms"] = hitches
	_stage("settling")
	await _frames(90)
	_mem("loaded")
	_out["wings_loaded"] = world.wings.keys()
	_stage("measuring")
	_out.merge(await _frame_stats(frames))
	if mode == "ab":
		# The same view, the same story state: the other floors taken out of the tree.
		_out["ab"] = {"hidden": await _frame_stats(frames)}
		_stage("ab: taking the other floors out")
		for k in world.wings.keys():
			if k != key:
				world.remove_child(world.wings[k])
		await _frames(30)
		_out["ab"]["out"] = await _frame_stats(frames)
	_mem("end")
	_stage("writing")
	_out["mode"] = mode
	_out["floor_i"] = floor_i
	_out["floor"] = key
	_out["window"] = str(DisplayServer.window_get_size())
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(_out))
			f.close()
	print("SPIKE_RESULT ", JSON.stringify(_out))
	tree.quit(0)


var _stage_path := ""


## Where the run has got to, for a run that never finishes.
func _stage(what: String) -> void:
	if _stage_path == "":
		return
	var f := FileAccess.open(_stage_path, FileAccess.WRITE)
	if f:
		f.store_string("%s (%.1f s in)" % [what, Time.get_ticks_msec() / 1000.0])
		f.close()


func _frame_stats(frames: int) -> Dictionary:
	var deltas: Array[float] = []
	var proc: Array[float] = []
	var phys: Array[float] = []
	var draws: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		deltas.append((now - last) / 1000.0)
		last = now
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	return {"frame_ms": _stats(deltas), "process_ms": _stats(proc), "physics_ms": _stats(phys), "draw_calls": _stats(draws)}


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The process's own memory, in MB: {now_mb, peak_mb} where the system says.
func _process_mem() -> Dictionary:
	var r := {}
	match OS.get_name():
		"Linux":
			var f := FileAccess.open("/proc/self/status", FileAccess.READ)
			if f:
				while not f.eof_reached():
					var line := f.get_line()
					if line.begins_with("VmRSS:"):
						r["now_mb"] = int(line.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
					elif line.begins_with("VmHWM:"):
						r["peak_mb"] = int(line.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
		"Windows":
			var o: Array = []
			OS.execute("powershell", ["-NoProfile", "-Command", "$p = Get-Process -Id %d; \"$($p.WorkingSet64) $($p.PeakWorkingSet64)\"" % OS.get_process_id()], o)
			var parts := str(o[0] if o.size() else "").strip_edges().split(" ")
			if parts.size() == 2:
				r["now_mb"] = int(parts[0]) / 1048576
				r["peak_mb"] = int(parts[1]) / 1048576
		"macOS":
			var o: Array = []
			OS.execute("ps", ["-o", "rss=", "-p", str(OS.get_process_id())], o)
			if o.size():
				r["now_mb"] = int(str(o[0]).strip_edges()) / 1024
	return r


func _mem(tag: String) -> void:
	var m := _process_mem()
	m["static_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	m["static_peak_mb"] = OS.get_static_memory_peak_usage() / 1048576.0
	m["video_mb"] = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	m["nodes"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	_out["mem_" + tag] = m


func _stats(a: Array[float]) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	return {"mean": snappedf(total / s.size(), 0.01), "p50": snappedf(s[s.size() / 2], 0.01), "p95": snappedf(s[int(s.size() * 0.95)], 0.01), "max": snappedf(s[-1], 0.01)}
