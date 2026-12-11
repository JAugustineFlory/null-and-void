extends Control
## SPIKE (not for merge): the whole-building benchmark, as a game anyone can run.
## Opened with no arguments it is the runner: it starts itself again once per
## measurement (each in a fresh process, so memory is that run's own), waits for each,
## and writes every result to a text file it names on screen. Started with
## --spike-child it is one measurement (see spike/whole_building.gd for the modes).

## Round 6: why the background build runs out of Vulkan objects and the census doesn't.
## Every run goes through a small counting Vulkan layer shipped next to the game
## (vkcount/), which says how many memory allocations, buffers and images are live,
## which call failed first and with what, and the driver's allocation limit. The
## census now keeps drawing for a few seconds after building, as the background build
## does. The last run frees each floor's Label3D signs as it's built (are they the lever?).
const RUNS := [
	{"mode": "background", "floor": 0},
	{"mode": "census", "floor": 5},
	{"mode": "background", "floor": 0, "screens": "signs_off"},
]
const LAYER_NAME := "VK_LAYER_NV_count"
## Zone runs measure three steps in a row, each on top of the last. Wall occluders and
## small props drawn near only are in the game now (ArtPerf), and each floor sets its
## own lighting effects (#383), so "mood" should change nothing.
const ZONE_STEPS := ["out", "mood", "rooms"]
const ZONE_STEP_NAMES := {"out": "other floors loaded, out of the tree", "mood": "+ this floor's own lighting (no change now)", "rooms": "+ room zones"}
const SIZES := ["1920x1080"]
const FLOOR_NAMES := {0: "G (ground floor)", 5: "floor 9", 7: "B2"}
const RUN_TIMEOUT_S := 600.0  # a zone run measures three steps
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
			if (r.mode in ["background", "ab"] or r.has("floors") or r.has("shared")) and size != SIZES[-1]:
				continue
			plan.append({"mode": r.mode, "floor": r.floor, "size": size, "at": r.get("at", ""), "floors": r.get("floors", 8), "shared": r.get("shared", false), "screens": r.get("screens", "")})
	var exe := OS.get_executable_path()
	var pre: Array = [] if OS.has_feature("template") else ["--path", ProjectSettings.globalize_path("res://")]
	var cmd := OS.get_cmdline_args()
	var at := cmd.find("--rendering-driver")
	if at >= 0 and at + 1 < cmd.size():  # a driver picked for the runner goes to every run
		pre += ["--rendering-driver", cmd[at + 1]]
	var layer_dir := OS.get_executable_path().get_base_dir().path_join("vkcount")
	var layer := FileAccess.file_exists(layer_dir.path_join("VkLayer_nv_count.json"))
	if layer:  # every run (a child process) inherits these
		OS.set_environment("VK_LAYER_PATH", layer_dir)
		OS.set_environment("VK_INSTANCE_LAYERS", LAYER_NAME)
		OS.set_environment("VK_LOADER_LAYERS_ENABLE", LAYER_NAME)
	var frames := FRAMES
	if "--spike-quick" in OS.get_cmdline_user_args():  # a quick check of the runner itself
		plan = [{"mode": "census", "floor": 5, "size": "640x400", "at": "", "floors": 8, "shared": false, "screens": ""},
			{"mode": "background", "floor": 0, "size": "640x400", "at": "", "floors": 8, "shared": false, "screens": "signs_off"}]
		frames = 20
	for i in plan.size():
		var r: Dictionary = plan[i]
		_say("Run %d of %d: %s, %s%s, %s.\n\nA game window opens for each run and closes by itself. Please leave the computer alone until this says it's done (a few minutes)." % [i + 1, plan.size(), r.mode, FLOOR_NAMES[r.floor], " " + r.at if r.at != "" else "", r.size])
		await get_tree().create_timer(0.5).timeout
		var file := ProjectSettings.globalize_path("user://spike_run_%d.json" % i)
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
		for extra in [".stage", ".log"]:
			if FileAccess.file_exists(file + extra):
				DirAccess.remove_absolute(file + extra)
		if layer:
			OS.set_environment("NV_VKCOUNT_FILE", file + ".vk.json")
			if FileAccess.file_exists(file + ".vk.json"):
				DirAccess.remove_absolute(file + ".vk.json")
		var pid := OS.create_process(exe, pre + ["--log-file", file + ".log", "--resolution", r.size, "--", "--spike-child", "--mode=" + r.mode, "--floor=%d" % r.floor, "--frames=%d" % frames, "--at=" + r.at, "--floors=%d" % r.floors] + (["--shared"] if r.shared else []) + (["--screens-off"] if r.screens == "off" else []) + (["--signs-off"] if r.screens == "signs_off" else []) + ["--out=" + file])
		var waited := 0.0
		while pid > 0 and OS.is_process_running(pid) and waited < RUN_TIMEOUT_S:
			await get_tree().create_timer(0.5).timeout
			waited += 0.5
		if pid > 0 and OS.is_process_running(pid):
			OS.kill(pid)
		var errs := _log_errors(file + ".log")
		var vk_end: Variant = JSON.parse_string(FileAccess.get_file_as_string(file + ".vk.json")) if layer and FileAccess.file_exists(file + ".vk.json") else null
		var got: Variant = null
		if FileAccess.file_exists(file):
			got = JSON.parse_string(FileAccess.get_file_as_string(file))
		if got is Dictionary:
			if got.get("partial", false):  # it stopped partway: what it wrote before then
				var stage := FileAccess.get_file_as_string(file + ".stage") if FileAccess.file_exists(file + ".stage") else "?"
				got["error"] = "stopped partway (pid %d, %.0f s; last step: %s)" % [pid, waited, stage]
				if FileAccess.file_exists(file + ".log"):
					var log_lines := FileAccess.get_file_as_string(file + ".log").split("\n")
					got["log_tail"] = "\n".join(log_lines.slice(maxi(0, log_lines.size() - 40)))
			got["size"] = r.size
			got["screens"] = r.screens
			got["log_errors"] = errs
			got["layer"] = layer
			if vk_end is Dictionary:
				got["vk_end"] = vk_end
			got["at"] = r.at
			got["floors"] = r.floors
			if not got.has("shared"):  # a slimmed run already says how many meshes it shared
				got["shared"] = r.shared
			_results.append(got)
		else:
			var stage := FileAccess.get_file_as_string(file + ".stage") if FileAccess.file_exists(file + ".stage") else "never started"
			var log_tail := ""
			if FileAccess.file_exists(file + ".log"):
				var log_lines := FileAccess.get_file_as_string(file + ".log").split("\n")
				log_tail = "\n".join(log_lines.slice(maxi(0, log_lines.size() - 40)))
			_results.append({"mode": r.mode, "floor_i": r.floor, "at": r.at, "floors": r.floors, "shared": r.shared, "size": r.size, "screens": r.screens, "error": "no result (pid %d, %.0f s; last step: %s)" % [pid, waited, stage], "log_tail": log_tail, "log_errors": errs, "layer": layer, "vk_end": vk_end if vk_end is Dictionary else {}})
	var path := _results_path()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		path = ProjectSettings.globalize_path("user://NullAndVoid-whole-building-results.txt")
		f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(_report())
	f.close()
	_say("Done. The results are saved here:\n\n%s\n\nPlease send that file back. You can close this window now." % path)


## Where a measurement step sits in a run, for the Vulkan table.
func _step_rank(k: String) -> int:
	if k == "mem_before":
		return 0
	if k.begins_with("mem_bg_") or k == "mem_all_built":
		return 1
	if k.begins_with("mem_census_later"):
		return 2
	return 5 if k == "mem_at_exit" else 3


## Every run's log, finished or not: how many engine errors, how many of them were
## Vulkan's "too many objects" (VkResult -10), and the first of those.
func _log_errors(path: String) -> Dictionary:
	var r := {"errors": 0, "too_many": 0, "first_too_many": ""}
	if not FileAccess.file_exists(path):
		return r
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("ERROR:"):
			r.errors += 1
			if "VkResult error -10" in line:
				r.too_many += 1
				if r.first_too_many == "":
					r.first_too_many = line
	return r


## Video memory in MB: the renderer's own count, or the RenderingDevice's when that's 0.
func _video(m: Dictionary) -> String:
	if m.is_empty():
		return "?"
	var v: float = m.get("video_mb", 0.0)
	if v <= 0.0:
		v = m.get("rd_total_mb", 0.0)
	return "%.0f" % v


func _where(r: Dictionary) -> String:
	var name: String = FLOOR_NAMES.get(int(r.get("floor_i", 0)), "?")
	name += " " + str(r.at) if str(r.get("at", "")) != "" else ""
	if r.get("mode", "") == "zones" and int(r.get("floors", 8)) != 8:
		name += " (%d floors)" % int(r.floors)
	if r.get("shared", false):
		name += " slimmed"
	return name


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
	lines.append("FRAME TIME on the current floor, at its spawn, turning once all the way round (ms: median / 95th percentile / worst; draw calls median)")
	for r in _results:
		if r.has("error"):
			lines.append("  %-9s %-10s %-23s ERROR: %s" % [r.size, r.mode, _where(r), r.error])
			continue
		if not r.has("frame_ms"):
			continue
		lines.append("  %-9s %-10s %-23s %7.2f / %7.2f / %7.2f   draws %5d   process %.2f   physics %.2f" % [r.size, r.mode, _where(r),
			r.frame_ms.p50, r.frame_ms.p95, r.frame_ms.max, int(r.draw_calls.p50), r.process_ms.p50, r.physics_ms.p50])
	lines.append("")
	lines.append("MEMORY at the end of each run (MB: process peak / process now / engine static / video)")
	for r in _results:
		if r.has("error") or not r.has("mem_end"):
			continue
		var m: Dictionary = r.mem_end
		lines.append("  %-9s %-10s %-23s %s / %s / %.0f / %.0f   (%d wings loaded, %d nodes)" % [r.size, r.mode, _where(r),
			str(m.get("peak_mb", "?")), str(m.get("now_mb", "?")), m.static_mb, m.video_mb, r.wings_loaded.size(), int(m.nodes)])
	lines.append("")
	lines.append("BUILD TIME of every wing, all built at once (ms: total / build / navmesh / the rest)")
	for r in _results:
		if r.get("mode", "") != "stacked" or not r.has("wing_ms"):
			continue
		lines.append("  %s, %s: world %.0f, the other wings %.0f in all" % [r.size, _where(r), r.world_ms, r.all_wings_ms])
		for k in r.wing_ms:
			var w: Dictionary = r.wing_ms[k]
			var p: Dictionary = w.get("parts", {})
			lines.append("    %-8s %7.0f / %6.0f / %5.0f / %6.0f" % [k, w.total, p.get("build", 0.0), p.get("navmesh", 0.0), p.get("rest", 0.0)])
	for r in _results:
		if r.get("mode", "") == "background" and r.has("background_hitch_ms"):
			lines.append("")
			lines.append("BACKGROUND BUILD%s, one wing per frame while G is played (%s)" % [{"off": ", terminal screens freed as each floor is built", "signs_off": ", every Label3D sign freed as each floor is built (%d)" % int(r.get("signs_freed", 0))}.get(r.get("screens", ""), ""), "stopped partway" if r.has("error") else "finished"])
			lines.append("    the frame each wing freezes (ms), then video memory once it's drawn (MB: engine / Windows dedicated / Windows shared)")
			for k in r.background_hitch_ms:
				var m: Dictionary = r.get("mem_bg_" + k, {})
				lines.append("    %-8s %7.0f   %s / %s / %s" % [k, r.background_hitch_ms[k], _video(m), str(m.get("gpu_dedicated_mb", "?")), str(m.get("gpu_shared_mb", "?"))])
	var zone_rows: Array[String] = []
	for r in _results:
		if r.get("mode", "") != "zones" or not r.has("zones"):
			continue
		var today: Dictionary = {}
		for o in _results:
			if o.get("mode", "") == "today" and o.get("size", "") == r.size and int(o.get("floor_i", -1)) == int(r.floor_i) and o.get("at", "") == r.get("at", "") and o.has("frame_ms"):
				today = o
		zone_rows.append("  %s, %s (%d rooms; %d of %d meshes and lights are in a room)" % [r.size, _where(r), int(r.zone_info.get("rooms", 0)), int(r.zone_info.get("in_rooms", 0)), int(r.zone_info.get("things", 0))])
		if not today.is_empty():
			zone_rows.append("    %-44s %7.2f ms   draws %5d   objects %5d" % ["today (one floor loaded)", today.frame_ms.p50, int(today.draw_calls.p50), int(today.get("objects", {}).get("p50", 0))])
		if not r.get("mood_restored", []).is_empty():
			zone_rows.append("    lighting left on by other floors (should be none): %s" % ", ".join(r.mood_restored))
		for step in ZONE_STEPS:
			var z: Dictionary = r.zones.get(step, {})
			if z.is_empty():
				continue
			zone_rows.append("    %-44s %7.2f ms   draws %5d   objects %5d" % [ZONE_STEP_NAMES[step], z.frame_ms.p50, int(z.draw_calls.p50), int(z.get("objects", {}).get("p50", 0))])
	if not zone_rows.is_empty():
		lines.append("")
		lines.append("ZONES: every floor loaded, each step on top of the last (ms median; draws; objects drawn)")
		lines.append_array(zone_rows)
	var mem_rows: Array[String] = []
	for r in _results:
		if not r.get("mode", "") in ["zones", "census"] or not r.has("mem_all_built"):
			continue
		var m: Dictionary = r.mem_all_built
		var c: Dictionary = r.get("census", {})
		mem_rows.append("  %-9s %-30s video %s MB (buffers %4.0f, textures %4.0f); Windows says dedicated %s MB, shared %s MB (adapter's own memory: %s)" % [r.size, _where(r), _video(m), m.get("rd_buffers_mb", m.get("buffer_mb", 0.0)), m.get("rd_textures_mb", m.get("texture_mb", 0.0)), str(m.get("gpu_dedicated_mb", "?")), str(m.get("gpu_shared_mb", "?")), JSON.stringify(r.get("gpu_ram_mb", {}))])
		var h: Dictionary = r.get("holders", {})
		mem_rows.append("      viewports %d (%.1f megapixels, %d with 3D on), Label3D %d in %d font sizes, other %s" % [int(h.get("viewports", 0)), float(h.get("viewport_mpx", 0.0)), int(h.get("viewports_with_3d", 0)), int(h.get("label3d", 0)), int(h.get("label_font_sizes", 0)), JSON.stringify(h.get("other", {}))])
		mem_rows.append("      textures in materials: %d (%.1f megapixels, %d from files), %s" % [int(c.get("textures", 0)), float(c.get("texture_mpx", 0.0)), int(c.get("texture_files", 0)), JSON.stringify(c.get("texture_classes", {}))])
		mem_rows.append("      meshes: %d instances, %d distinct mesh resources (%d surfaces), %d distinct shapes; %d materials; %s" % [int(c.get("instances", 0)), int(c.get("meshes", 0)), int(c.get("surfaces", 0)), int(c.get("distinct_shapes", 0)), int(c.get("materials", 0)), JSON.stringify(c.get("mesh_classes", {}))])
		if r.has("mem_shared"):
			var ms: Dictionary = r.mem_shared
			var cs: Dictionary = r.get("census_shared", {})
			mem_rows.append("      slimmed (same-size boxes share one mesh: %d swapped; terminal screens on other floors freed: %d)" % [int(r.get("shared", 0)), int(r.get("screens_freed", 0))])
			mem_rows.append("      slimmed: video %4.0f MB (buffers %4.0f), allocations: device %s, driver %s, %d mesh resources" % [ms.video_mb, ms.get("buffer_mb", 0.0), str(ms.get("rd_device_allocs", "?")), str(ms.get("rd_driver_allocs", "?")), int(cs.get("meshes", 0))])
	if not mem_rows.is_empty():
		lines.append("")
		lines.append("VIDEO MEMORY once the floors are built, and what they're made of")
		lines.append_array(mem_rows)
	for r in _results:
		if r.get("mode", "") == "ab" and r.has("ab"):
			if not lines.has("SAME VIEW, other floors hidden and paused vs taken out (ms median; draws)"):
				lines.append("")
				lines.append("SAME VIEW, other floors hidden and paused vs taken out (ms median; draws)")
			lines.append("    %-23s hidden %7.2f (%d draws)   taken out %7.2f (%d draws)" % [_where(r), r.ab.hidden.frame_ms.p50, int(r.ab.hidden.draw_calls.p50), r.ab.out.frame_ms.p50, int(r.ab.out.draw_calls.p50)])
	var vk_rows: Array[String] = []
	for r in _results:
		var title := "%s%s" % [r.get("mode", "?"), {"off": ", terminal screens freed", "signs_off": ", Label3D signs freed"}.get(r.get("screens", ""), "")]
		var le: Dictionary = r.get("log_errors", {})
		vk_rows.append("  %s (%s): %d engine errors, %d of them VkResult -10%s" % [title, "stopped partway" if r.has("error") else "finished", int(le.get("errors", 0)), int(le.get("too_many", 0)), ("; first: " + str(le.first_too_many)) if str(le.get("first_too_many", "")) != "" else ""])
		var steps: Array = []
		for k in r.keys():
			if str(k).begins_with("mem_") and r[k] is Dictionary and r[k].has("vk"):
				steps.append(k)
		if r.get("vk_end", {}) is Dictionary and not r.get("vk_end", {}).is_empty():
			r["mem_at_exit"] = {"vk": r.vk_end}
			steps.append("mem_at_exit")
		steps.sort_custom(func(a, b): return _step_rank(a) < _step_rank(b) or (_step_rank(a) == _step_rank(b) and str(a) < str(b)))
		if steps.is_empty():
			vk_rows.append("      no counts from the layer%s" % ("" if r.get("layer", false) else " (it isn't next to the game)"))
			continue
		var v0: Dictionary = r[steps[0]].vk
		vk_rows.append("      driver limit on memory allocations: %d; memory heaps (MB): %s" % [int(v0.get("max_allocations", 0)), ", ".join(Array(v0.get("heaps_mb", [])).filter(func(h): return h > 0).map(func(h): return str(int(h))))])
		vk_rows.append("      %-16s %16s %10s %10s %8s %8s %10s" % ["live after", "memory allocs", "dedicated", "buffers", "images", "views", "pipelines"])
		for k in steps:
			if k == "mem_at_exit":
				continue  # the layer's last word: everything freed; its peaks and failures count below
			var v: Dictionary = r[k].vk
			vk_rows.append("      %-16s %16s %10s %10s %8s %8s %10s" % [str(k).trim_prefix("mem_"), "%d (peak %d)" % [int(v.memory.live), int(v.memory.peak)], str(int(v.dedicated.live)), str(int(v.buffers.live)), str(int(v.images.live)), str(int(v.views.live)), str(int(v.pipelines.live))])
		var last: Dictionary = r[steps[-1]].vk
		vk_rows.append("      peak while it ran: %d memory allocations (%d dedicated), %d buffers, %d images" % [int(last.memory.peak), int(last.dedicated.peak), int(last.buffers.peak), int(last.images.peak)])
		for kind in ["memory", "dedicated", "buffers", "images", "views", "samplers", "descriptor_pools", "pipelines"]:
			var c: Dictionary = last.get(kind, {})
			if int(c.get("failed", 0)) > 0:
				vk_rows.append("      FAILED: %s, %d times; first with VkResult %d when %d were live" % [kind, int(c.failed), int(c.fail_code), int(c.live_at_fail)])
	if not vk_rows.is_empty():
		lines.append("")
		lines.append("VULKAN OBJECTS (counted by the small layer shipped with this build)")
		lines.append_array(vk_rows)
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
	var at := ""
	var hops := 2
	var floors := 8
	var shared := "--shared" in args
	var screens_off := "--screens-off" in args
	var signs_off := "--signs-off" in args
	var shots := ""
	for a in args:
		var kv := a.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"mode": mode = kv[1]
			"floor": floor_i = int(kv[1])
			"frames": frames = int(kv[1])
			"out": out_path = kv[1]
			"at": at = kv[1]
			"hops": hops = int(kv[1])
			"floors": floors = int(kv[1])
			"shots": shots = kv[1]
	_stage_path = out_path + ".stage" if out_path != "" else ""
	_stage("starting")
	var World = load("res://scripts/world/world.gd")
	var tree := get_tree()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := get_node("/root/Game")
	game.new_run(4242)
	game.open_at_home = false
	game.open_at_wing = floor_i if mode in ["today", "zones", "census"] else 0
	World.stacked = mode != "today"
	if mode == "zones":
		World.wing_paused_on_load = false  # they leave the tree once built instead
		Greybox.spike_rooms = true
	_out["system"] = {"os": OS.get_name() + " " + OS.get_version(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_vendor() + " " + RenderingServer.get_video_adapter_name(),
		"renderer": str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) + " on " + RenderingServer.get_current_rendering_driver_name(),
		"godot": Engine.get_version_info().string}
	_out["mode"] = mode
	_out["floor_i"] = floor_i
	_out["gpu_ram_mb"] = _adapter_ram_mb()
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
			times[World.ROUTE[i].key] = {"total": (Time.get_ticks_usec() - w0) / 1000.0, "parts": w.get_meta("spike_ms", {}), "load": w.get_meta("spike_t_load", 0.0), "signal": w.get_meta("spike_t_signal", 0.0)}
		_out["all_wings_ms"] = (Time.get_ticks_usec() - t1) / 1000.0
		_out["wing_ms"] = times
		if floor_i != 0:
			world.enter_wing(floor_i)
			world.players.place_all(world.current)
		world.focus(key)
	elif mode in ["zones", "census"]:
		# The shared Environment as this floor left it, before other floors' dressing
		# switches on their effects (SSAO, SSIL, SSR) for everyone.
		_env_own = world.environment.duplicate()
		world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
		var t1 := Time.get_ticks_usec()
		var loaded := 1
		for i in World.ROUTE.size():
			if i != floor_i and loaded < floors:
				world.load_wing(i)
				loaded += 1
		_out["all_wings_ms"] = (Time.get_ticks_usec() - t1) / 1000.0
		await _drawn()  # video memory reads 0 until a frame has been drawn
		_mem("all_built")
		_out["census"] = _census(world)
		if OS.get_cmdline_user_args().has("--box-owners"):
			_box_owners(world)
		_out["holders"] = _texture_holders(world)
		if mode == "census":
			# Keep drawing for a while, as the background build does after each floor:
			# does the census fail later too, or only the build that draws as it goes?
			_out["partial"] = true
			_write(out_path)
			for s in 6:
				await _frames(60)
				_mem("census_later_%d" % s)
			_out.erase("partial")
			_out["floor"] = key
			_out["wings_loaded"] = world.wings.keys()
			_write(out_path)
			tree.quit(0)
			return
		if shared:
			await _frames(12)  # papers finish drawing first
			_out["shared"] = _share_meshes(world)
			await _frames(3)
			_mem("shared")
			_out["census_shared"] = _census(world)
		for k in world.wings.keys():  # nobody is on them: out of the tree, state kept
			if k != key:
				world.remove_child(world.wings[k])
		world.current.visible = true
		world.current.process_mode = Node.PROCESS_MODE_INHERIT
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
			if screens_off:  # its terminal screens' render targets go, as a hub build might
				var freed := 0
				for n in world.wings[World.ROUTE[i].key].find_children("Glass*", "SubViewport", true, false):
					n.get_parent().remove_child(n)
					n.queue_free()
					freed += 1
				_out["screens_freed"] = int(_out.get("screens_freed", 0)) + freed
			if signs_off:  # every Label3D on it goes (the signs' text meshes and font atlases)
				var gone := 0
				for n in world.wings[World.ROUTE[i].key].find_children("*", "Label3D", true, false):
					n.get_parent().remove_child(n)
					n.queue_free()
					gone += 1
				_out["signs_freed"] = int(_out.get("signs_freed", 0)) + gone
			await _frames(5)
			await _drawn()
			_mem("bg_" + World.ROUTE[i].key)
			_out["background_hitch_ms"] = hitches
			# Written after every floor, so a run the driver stops still says how far
			# it got and how much video memory it had by then.
			_out["partial"] = true
			_write(out_path)
		_out["background_hitch_ms"] = hitches
		_out.erase("partial")
	if at == "lobby":  # out of the van, in the middle of the lobby
		var p: Node3D = world.player
		world.current._release_camera(p)
		p.global_position = world.current.global_transform * GroundFloor.mid(GroundFloor.LOBBY, 0.1)
		p.rotation.y = 0.0
	_stage("settling")
	await _frames(90)
	# Our own camera where the player's is, so turning it isn't undone by the player's code.
	var pcam := get_viewport().get_camera_3d()
	if pcam:
		_cam = Camera3D.new()
		_cam.fov = pcam.fov
		_cam.near = pcam.near
		_cam.far = pcam.far
		_cam.cull_mask = pcam.cull_mask
		_cam.environment = pcam.environment
		_cam.attributes = pcam.attributes
		world.add_child(_cam)
		_cam.global_transform = pcam.global_transform
		_cam.make_current()
		await _frames(5)
	_mem("loaded")
	_out["wings_loaded"] = world.wings.keys()
	_stage("measuring")
	if OS.get_cmdline_user_args().has("--debug-scene"):
		_debug_scene(world)
	if mode == "zones":
		var zones = load("res://spike/zones.gd").new()
		zones.world = world
		zones.hops = hops
		zones.enabled = false
		world.add_child(zones)
		_out["zones"] = {}
		if shots != "":
			await _shots(shots, "%s_%d%s_before" % [mode, floor_i, at])
		for step in ZONE_STEPS:
			_stage("zones: " + step)
			match step:
				"mood":
					_out["mood_restored"] = _restore_env(world.environment, _env_own)
				"rooms":
					zones.enabled = true
			await _frames(30)
			if shots != "":
				await _shots(shots, "%s_%d%s_%s" % [mode, floor_i, at, step])
			if step == "rooms" and OS.get_cmdline_user_args().has("--debug-zones"):
				zones.debug_hidden()
			_out.zones[step] = await _frame_stats(frames)
		_out["zone_info"] = zones.stats
		_out.merge(_out.zones.rooms)
	else:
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
	if shots != "":
		await _shots(shots, "%s_%d%s_end" % [mode, floor_i, at])
	_mem("end")
	_stage("writing")
	_out["floor"] = key
	_out["window"] = str(DisplayServer.window_get_size())
	_write(out_path)
	print("SPIKE_RESULT ", JSON.stringify(_out))
	tree.quit(0)


func _write(out_path: String) -> void:
	if out_path == "":
		return
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_out))
		f.close()


## Runs a PowerShell script and returns what it printed. The script goes in base64
## (-EncodedCommand), so no quote in it is mangled on its way to PowerShell.
func _ps(script: String) -> String:
	var o: Array = []
	OS.execute("powershell", ["-NoProfile", "-NonInteractive", "-EncodedCommand", Marshalls.raw_to_base64(script.to_utf16_buffer())], o)
	return str(o[0] if o.size() else "").strip_edges()


## Two frames drawn: the renderer's memory numbers are only filled in once it draws.
func _drawn() -> void:
	for i in 2:
		if DisplayServer.get_name() == "headless":  # nothing draws there: frames will do
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw


## How much memory each graphics adapter has of its own (Windows), in MB.
func _adapter_ram_mb() -> Dictionary:
	if OS.get_name() != "Windows":
		return {}
	var r := {}
	for line in _ps("Get-CimInstance Win32_VideoController | ForEach-Object { $_.Name + '=' + [math]::Round($_.AdapterRAM / 1MB) }").split("\n"):
		var kv := line.strip_edges().split("=")
		if kv.size() == 2:
			r[kv[0]] = int(kv[1])
	return r


var _stage_path := ""
var _cam: Camera3D
var _env_own: Environment


## Put back every setting of `env` that differs from `own`; returns what changed.
func _restore_env(env: Environment, own: Environment) -> Array:
	var changed := []
	for p in env.get_property_list():
		if p.usage & PROPERTY_USAGE_STORAGE and env.get(p.name) != own.get(p.name):
			changed.append(p.name)
			env.set(p.name, own.get(p.name))
	return changed


## Four pictures a quarter turn apart, to check nothing that should show is missing.
func _shots(dir: String, tag: String) -> void:
	var yaw0 := _cam.rotation.y
	for q in 4:
		_cam.rotation.y = yaw0 + q * PI / 2
		await _frames(4)
		get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%d.png" % [tag, q]))
	_cam.rotation.y = yaw0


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
	var objects: Array[float] = []
	var cam := _cam
	var yaw0 := cam.rotation.y if cam else 0.0
	var last := Time.get_ticks_usec()
	for i in frames:
		if cam and is_instance_valid(cam):  # turn once all the way round, the same for every run
			cam.rotation.y = yaw0 + TAU * float(i) / frames
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		deltas.append((now - last) / 1000.0)
		last = now
		proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		objects.append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	if cam and is_instance_valid(cam):
		cam.rotation.y = yaw0
	return {"frame_ms": _stats(deltas), "process_ms": _stats(proc), "physics_ms": _stats(phys), "draw_calls": _stats(draws), "objects": _stats(objects)}


## Small props (under 0.6 m across) stop drawing past 12 m and stop casting shadows.
func _range_small_props(wing: Node) -> int:
	var n := 0
	for g in wing.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		var size := (gi.global_transform * gi.get_aabb()).size
		if maxf(size.x, maxf(size.y, size.z)) < 0.6:
			gi.visibility_range_end = 12.0
			gi.visibility_range_end_margin = 1.0
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
	return n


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
			var parts := _ps("$p = Get-Process -Id %d; '' + $p.WorkingSet64 + ' ' + $p.PeakWorkingSet64" % OS.get_process_id()).split(" ")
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
	m["buffer_mb"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0
	m["texture_mb"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0
	var rd := RenderingServer.get_rendering_device()
	if rd:
		m["rd_device_allocs"] = rd.get_device_allocation_count()
		m["rd_device_mb"] = rd.get_device_total_memory() / 1048576.0
		m["rd_driver_allocs"] = rd.get_driver_allocation_count()
		m["rd_buffers_mb"] = rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) / 1048576.0
		m["rd_textures_mb"] = rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) / 1048576.0
		m["rd_total_mb"] = rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL) / 1048576.0
	var vk_file := OS.get_environment("NV_VKCOUNT_FILE")  # a counting Vulkan layer's live counts (local runs)
	if vk_file != "" and FileAccess.file_exists(vk_file):
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(vk_file))
		if got is Dictionary:
			m["vk"] = got
	if OS.get_name() == "Windows":
		# What Windows says this process holds on the GPU: dedicated (the adapter's own,
		# a laptop's carve-out) and shared (system memory the GPU maps). Works on any
		# driver, unlike the engine's allocation counts (0 in a stock build).
		var ps := "$c = (Get-Counter -Counter '\\GPU Process Memory(pid_%d_*)\\Dedicated Usage','\\GPU Process Memory(pid_%d_*)\\Shared Usage' -ErrorAction SilentlyContinue).CounterSamples; '' + ($c | Where-Object Path -like '*dedicated*' | Measure-Object CookedValue -Sum).Sum + ' ' + ($c | Where-Object Path -like '*shared*' | Measure-Object CookedValue -Sum).Sum" % [OS.get_process_id(), OS.get_process_id()]
		var parts := _ps(ps).split(" ")
		if parts.size() == 2 and parts[0] != "":
			m["gpu_dedicated_mb"] = int(float(parts[0]) / 1048576.0)
			m["gpu_shared_mb"] = int(float(parts[1]) / 1048576.0)
	_out["mem_" + tag] = m


func _stats(a: Array[float]) -> Dictionary:
	var s := a.duplicate()
	s.sort()
	var total := 0.0
	for v in s:
		total += v
	return {"mean": snappedf(total / s.size(), 0.01), "p50": snappedf(s[s.size() / 2], 0.01), "p95": snappedf(s[int(s.size() * 0.95)], 0.01), "max": snappedf(s[-1], 0.01)}


## SPIKE debug: what the frame is made of, to compare today with every floor loaded.
func _debug_scene(world: Node) -> void:
	var w3d := get_viewport().world_3d
	var env := w3d.environment
	var cam := get_viewport().get_camera_3d()
	print("DBG cam ", cam.get_path() if cam else "none", " cam_env ", cam.environment if cam else null, " attrs ", cam.attributes if cam else null)
	print("DBG world env ", env, " fallback ", w3d.fallback_environment)
	if env:
		print("DBG env glow ", env.glow_enabled, " fog ", env.fog_enabled, " vfog ", env.volumetric_fog_enabled, " ssao ", env.ssao_enabled, " ssil ", env.ssil_enabled, " ssr ", env.ssr_enabled, " sdfgi ", env.sdfgi_enabled, " bg ", env.background_mode, " tonemap ", env.tonemap_mode)
	var counts := {}
	for n in get_tree().root.find_children("*", "", true, false):
		var c := n.get_class()
		if c in ["WorldEnvironment", "DirectionalLight3D", "OmniLight3D", "SpotLight3D", "SubViewport", "ReflectionProbe", "VoxelGI", "LightmapGI", "GPUParticles3D", "FogVolume", "Camera3D", "Decal"]:
			var vis: bool = not (n is Node3D) or (n as Node3D).is_visible_in_tree()
			var key := c + (" (shown)" if vis else " (hidden)")
			counts[key] = counts.get(key, 0) + 1
	print("DBG counts ", counts)
	for we in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		print("DBG worldenv ", we.get_path())
	for c in world.get_children():
		print("DBG world child ", c.name, " ", c.get_class())
	for sv in get_tree().root.find_children("*", "SubViewport", true, false):
		print("DBG subviewport ", sv.get_path(), " mode ", sv.render_target_update_mode, " size ", sv.size)
	print("DBG root children ", get_tree().root.get_children().map(func(c): return c.name))


## Meshes and materials across every loaded floor (in the tree or not): how many
## instances, how many distinct resources, and how many of those are the same
## box or primitive made again (same class and size).
func _census(world: Node) -> Dictionary:
	var instances := 0
	var meshes := {}
	var shapes := {}
	var surfaces := 0
	var materials := {}
	var by_class := {}
	for k in world.wings:
		var wing: Node = world.wings[k]
		for n in wing.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			instances += 1
			var id := mi.mesh.get_instance_id()
			if not meshes.has(id):
				meshes[id] = true
				surfaces += mi.mesh.get_surface_count()
				var c := mi.mesh.get_class()
				by_class[c] = by_class.get(c, 0) + 1
				shapes[_shape_key(mi.mesh)] = true
				for i in mi.mesh.get_surface_count():
					var sm := mi.mesh.surface_get_material(i)
					if sm:
						materials[sm.get_instance_id()] = true
			if mi.material_override:
				materials[mi.material_override.get_instance_id()] = true
			for i in mi.get_surface_override_material_count():
				var om := mi.get_surface_override_material(i)
				if om:
					materials[om.get_instance_id()] = true
	# Textures the materials use: how many, what kind, and how many pixels.
	var textures := {}
	var tex_classes := {}
	var tex_paths := {}
	var mpx := 0.0
	for mid in materials:
		var mat: Object = instance_from_id(mid)
		if mat == null:
			continue
		for p in mat.get_property_list():
			var v: Variant = mat.get(p.name) if p.type == TYPE_OBJECT else null
			if v is Texture2D and not textures.has(v.get_instance_id()):
				textures[v.get_instance_id()] = true
				tex_classes[v.get_class()] = tex_classes.get(v.get_class(), 0) + 1
				mpx += v.get_width() * v.get_height() / 1000000.0
				if v.resource_path != "":
					tex_paths[v.resource_path] = tex_paths.get(v.resource_path, 0) + 1
	return {"instances": instances, "meshes": meshes.size(), "distinct_shapes": shapes.size(), "surfaces": surfaces, "materials": materials.size(), "mesh_classes": by_class,
		"textures": textures.size(), "texture_mpx": snappedf(mpx, 0.1), "texture_classes": tex_classes, "texture_files": tex_paths.size()}


func _shape_key(m: Mesh) -> String:
	if m is BoxMesh:
		return "Box%s%d%d%d" % [str((m as BoxMesh).size), (m as BoxMesh).subdivide_width, (m as BoxMesh).subdivide_height, (m as BoxMesh).subdivide_depth]
	if m is PrimitiveMesh:
		var parts := [m.get_class()]
		for p in m.get_property_list():
			if p.usage & PROPERTY_USAGE_STORAGE and p.name != "resource_name" and p.name != "material":
				parts.append(str(m.get(p.name)))
		return "|".join(parts)
	return "id%d" % m.get_instance_id()  # an ArrayMesh: counted as its own shape


## SPIKE: every box or primitive mesh made again with the same class and size uses
## one shared copy instead. Returns how many instances changed.
func _share_meshes(world: Node) -> int:
	var first := {}
	var changed := 0
	for k in world.wings:
		for n in world.wings[k].find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not (mi.mesh is PrimitiveMesh):
				continue
			var key := _shape_key(mi.mesh) + "|" + str((mi.mesh as PrimitiveMesh).material.get_instance_id() if (mi.mesh as PrimitiveMesh).material else 0)
			if not first.has(key):
				first[key] = mi.mesh
			elif first[key] != mi.mesh:
				mi.mesh = first[key]
				changed += 1
	# A paper that has finished drawing keeps its picture as a plain texture, and its
	# viewport (a render target per paper) goes.
	var pics := {}
	for k in world.wings:
		for n in world.wings[k].find_children("PaperTexture*", "SubViewport", true, false):
			var vp := n as SubViewport
			if vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
				continue
			var img := vp.get_texture().get_image()
			if img == null:
				continue
			img.generate_mipmaps()
			pics[vp.get_texture().get_instance_id()] = {"tex": ImageTexture.create_from_image(img), "vp": vp}
	var swapped := 0
	for k in world.wings:
		for n in world.wings[k].find_children("*", "GeometryInstance3D", true, false):
			var mats: Array = []
			if n.material_override:
				mats.append(n.material_override)
			if n is MeshInstance3D:
				for i in n.get_surface_override_material_count():
					if n.get_surface_override_material(i):
						mats.append(n.get_surface_override_material(i))
				if n.mesh:
					for i in n.mesh.get_surface_count():
						if n.mesh.surface_get_material(i):
							mats.append(n.mesh.surface_get_material(i))
			for m in mats:
				for p in m.get_property_list():
					if p.type != TYPE_OBJECT:
						continue
					var v: Variant = m.get(p.name)
					if v is ViewportTexture and pics.has(v.get_instance_id()):
						m.set(p.name, pics[v.get_instance_id()].tex)
						swapped += 1
	# Terminal screens on floors nobody is on: their 1280x960 render targets go
	# (the real version would make them again when someone comes back).
	var screens := 0
	for k in world.wings:
		if world.wings[k] == world.current:
			continue
		for n in world.wings[k].find_children("Glass*", "SubViewport", true, false):
			n.get_parent().remove_child(n)
			n.queue_free()
			screens += 1
	_out["screens_freed"] = screens
	var freed := 0
	for id in pics:
		var vp: SubViewport = pics[id].vp
		vp.get_parent().remove_child(vp)
		vp.queue_free()
		freed += 1
	_out["papers_freed"] = freed
	_out["paper_refs_swapped"] = swapped
	return changed


## What else holds textures, across every loaded floor: viewports (papers, screens)
## and their pixels, Label3D text and the font sizes it uses (each size has its own
## glyph pages), and sprites, decals and probes.
func _texture_holders(world: Node) -> Dictionary:
	var vps := 0
	var vp_mpx := 0.0
	var vp_3d := 0
	var labels := 0
	var label_sizes := {}
	var other := {}
	for k in world.wings:
		for n in world.wings[k].find_children("*", "", true, false):
			if n is SubViewport:
				if OS.get_cmdline_user_args().has("--debug-scene"):
					print("DBG vp ", k, " ", n.name, " ", n.size, " mode ", n.render_target_update_mode, " parent ", n.get_parent().name, " ", n.get_parent().get_class())
				vps += 1
				vp_mpx += n.size.x * n.size.y / 1000000.0
				if not n.disable_3d:
					vp_3d += 1
			elif n is Label3D:
				labels += 1
				label_sizes["%s|%d|%d" % [n.font.get_instance_id() if n.font else 0, n.font_size, n.outline_size]] = true
			elif n is Sprite3D or n is Decal or n is ReflectionProbe or n is GPUParticles3D:
				other[n.get_class()] = other.get(n.get_class(), 0) + 1
	return {"viewports": vps, "viewport_mpx": snappedf(vp_mpx, 0.1), "viewports_with_3d": vp_3d, "label3d": labels, "label_font_sizes": label_sizes.size(), "other": other}


## Who made the box meshes that aren't shared: grouped by script and node name.
func _box_owners(world: Node) -> void:
	var seen := {}
	var groups := {}
	for k in world.wings:
		for n in world.wings[k].find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if not (mi.mesh is BoxMesh) or seen.has(mi.mesh.get_instance_id()):
				continue
			seen[mi.mesh.get_instance_id()] = true
			var owner_script := ""
			var a: Node = mi
			while a and owner_script == "":
				if a.get_script():
					owner_script = (a.get_script() as Script).resource_path.get_file()
				a = a.get_parent()
			var key := owner_script + (" | shared-size" if Greybox._box_meshes.has(mi.mesh.size) and Greybox._box_meshes[mi.mesh.size].get_ref() == mi.mesh else " | own")
			groups[key] = groups.get(key, 0) + 1
	var keys := groups.keys()
	keys.sort_custom(func(x, y): return groups[x] > groups[y])
	for key in keys.slice(0, 40):
		print("BOXOWNER %6d  %s" % [groups[key], key])
