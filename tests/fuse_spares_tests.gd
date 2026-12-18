extends RefCounted
## Floor 14's spare fuses (F5): a parts cabinet on electrical's south wall beside
## the fuse cabinet, its drawer shut, a good fuse in it. Out comes the drawer, the
## fuse goes in ENGINEERING LIGHTS' blown slot, and engineering lights up.

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: the spare fuses (F5)")
	await test_spares()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func test_spares() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	t.root.get_node("Game").new_run(11)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	var box: Openable = level.spares_box
	var fuse: GearPickup = level.spare_fuse
	var v: ServerVents = level.vents
	var eng: Array = level.lights.get(ServerVents.LIGHT_GROUP, [])
	p.global_position = level.to_global(Vector3(F.SPARES_BOX.x, 0.05, F.SPARES_BOX.z - 0.9))
	p.rotation.y = PI  # facing the wall (south)
	await _frames(5)
	var shut_says: String = fuse.get_prompt(p)
	var box_says: String = box.get_prompt(p)
	check(not box.is_open and shut_says == "" and box_says != "" and not eng.is_empty() and eng.all(func(l): return l.light_energy == 0.0),
		"electrical's spares cabinet is shut, nothing to take through its drawer, and engineering is dark (\"%s\")" % box_says)
	box.interact(p)
	await _frames(30)
	var at: Vector3 = level.to_local(fuse.global_position)
	var out: bool = at.z < F.SPARES_BOX.z - F.SPARES_BOX_SIZE.z - 0.02
	# Looking at the open drawer, the fuse is what you aim at, not the cabinet.
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var eye: Vector3 = level.to_global(Vector3(F.SPARES_BOX.x, 1.65, F.SPARES_BOX.z - 0.8))
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, fuse.global_position + Vector3.UP * 0.04, 0xFFFFFFFF, [p.get_rid()]))
	var aimed: bool = not hit.is_empty() and hit.collider == fuse
	var take_says: String = fuse.get_prompt(p)
	fuse.interact(p)
	await _frames(3)
	check(box.is_open and out and aimed and take_says != "" and p.inventory.has("fuse"),
		"its drawer slides out with the fuse in it, in reach, and you take it (\"%s\", %s)" % [take_says, hit.get("collider")])
	var slot: FuseSlot = v.fuse_box.slot(ServerVents.LIGHTS_CIRCUIT)
	p.global_position = level.to_global(Vector3(ServerVents.PANEL.x, 0.05, ServerVents.PANEL.z - 0.8))
	await _frames(5)
	var fix_says: String = slot.get_prompt(p)
	slot.interact(p)
	await _frames(5)
	check(v.fuse_box.is_live(ServerVents.LIGHTS_CIRCUIT) and v.fuse_box.is_live(ServerVents.FAN_CIRCUIT) and eng.all(func(l): return l.light_energy > 0.0),
		"in ENGINEERING LIGHTS' blown slot it lights engineering, and the air handler runs on (\"%s\")" % fix_says)
	level.free()
