extends SceneTree
## SPIKE: in the never-run state, which change to the hidden wings removes the cost?
## godot -s res://spike/pristine.gd -- --pre=none|shadows_off|lights_free|lights_hide|meshes_hide|toggle
var pre := "none"

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pre="):
			pre = a.get_slice("=", 1)
	_main.call_deferred()

func _measure() -> Dictionary:
	for i in 30:
		await process_frame
	var d: Array[float] = []
	var draws := 0.0
	var objs := 0.0
	var last := Time.get_ticks_usec()
	for i in 60:
		await process_frame
		var now := Time.get_ticks_usec()
		d.append((now - last) / 1000.0)
		last = now
		draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objs = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	d.sort()
	return {"frame": snappedf(d[30], 0.1), "draws": draws, "objects": objs}

func _main() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var World = load("res://scripts/world/world.gd")
	var game := root.get_node("/root/Game")
	game.new_run(4242)
	World.stacked = true
	World.pause_late = false
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	while world.current == null:
		await process_frame
	world.keep_loaded.assign(World.ROUTE.map(func(e): return e.key))
	for i in World.ROUTE.size():
		world.load_wing(i)
	world.enter_wing(7)
	world.players.place_all(world.current)
	world.focus("level_7")
	var others: Array = world.wings.keys().filter(func(k): return k != "level_7").map(func(k): return world.wings[k])
	var lights: Array = []
	var geoms: Array = []
	for w in others:
		lights.append_array(w.find_children("*", "Light3D", true, false))
		geoms.append_array(w.find_children("*", "GeometryInstance3D", true, false))
	var vps: Array = []
	for w in others:
		vps.append_array(w.find_children("*", "SubViewport", true, false))
	print("PRISTINE subviewports in hidden wings ", vps.size(), ", drawing every frame ", vps.filter(func(v): return v.render_target_update_mode == SubViewport.UPDATE_ALWAYS).size())
	match pre:
		"shadows_off":
			for l in lights: l.shadow_enabled = false
		"lights_free":
			for l in lights: l.free()
		"lights_hide":
			for l in lights: l.visible = false
		"meshes_hide":
			for g in geoms: g.visible = false
		"toggle":
			for w in others:
				w.visible = true
				w.visible = false
		"cast_off":
			for g in geoms: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("PRISTINE drawing every frame after ", vps.filter(func(v): return v.render_target_update_mode == SubViewport.UPDATE_ALWAYS).size())
	print("PRISTINE ", pre, " ", JSON.stringify(await _measure()), " lights ", lights.size(), " geoms ", geoms.size())
	quit(0)
