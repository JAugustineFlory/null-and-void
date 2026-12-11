extends SceneTree
## SPIKE: which hidden, never-run wing (and which of its children) still draws?
var out := {}

func _initialize() -> void:
	_main.call_deferred()

func _draws() -> float:
	var best := 0.0
	for i in 6:
		await process_frame
	return Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)

func _main() -> void:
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
	var base := await _draws()
	print("BI base ", base)
	for k in world.wings:
		if k == "level_7":
			continue
		var w: Node = world.wings[k]
		world.remove_child(w)
		var d := await _draws()
		world.add_child(w)
		w.visible = false
		w.process_mode = Node.PROCESS_MODE_DISABLED
		print("BI without ", k, " ", d, " (", base - d, ")")
		if base - d > 5:
			for c in w.get_children():
				if not c is Node3D and not c is CanvasLayer:
					continue
				var idx := c.get_index()
				w.remove_child(c)
				var d2 := await _draws()
				w.add_child(c)
				w.move_child(c, idx)
				if base - d2 > 2:
					print("BI   child ", c.name, " ", c.get_class(), " saves ", base - d2)
	quit(0)
