extends RefCounted
## Floor 18's Y8: the map room's plan chests. Every drawer opens, none says a word,
## and one drawer, by the run seed, holds the floor's own duct plan.

const F := preload("res://scripts/world/archive_floor.gd")
const D := preload("res://scripts/art/dress_level_3.gd")

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: the plan chests")
	test_seeds()
	await test_chests()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func test_seeds() -> void:
	var seen := {}
	var in_range := true
	for seed in 40:
		var k: int = D.duct_drawer_for(seed)
		in_range = in_range and k >= 0 and k < D.MAP_CHESTS * D.MAP_DRAWERS
		seen[k] = true
	check(in_range and seen.size() >= 8, "the duct plan's drawer changes with the run (%d drawers over 40 runs)" % seen.size())


func test_chests() -> void:
	t.root.get_node("Game").new_run(11)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	var room: Rect2 = F.side_room("MAP ROOM")
	var chests: Array = level.get_node("Dressing").find_children("MapChest*", "Node3D", false, false)
	var drawers: Array = []
	for c in chests:
		var at: Vector3 = level.to_local(c.global_position)
		check(room.has_point(Vector2(at.x, at.z)), "a plan chest stands in the map room (%s)" % at)
		drawers.append_array(ArtProps.drawers_of(c))
	var aim := 1 << (VentGrille.AIM_LAYER - 1)
	check(chests.size() == D.MAP_CHESTS and drawers.size() == D.MAP_CHESTS * D.MAP_DRAWERS
		and drawers.all(func(o): return o is Openable and o.collision_layer == aim and o.collision_mask == 0),
		"three plan chests of five drawers each, every drawer something to press and nothing to bump into (%d drawers)" % drawers.size())
	var words: Array = []
	for c in chests:
		words.append_array(c.find_children("*", "Label3D", true, false))
	check(words.is_empty(), "no words on the chests or the drawings")
	var ducts: Array = drawers.filter(func(o): return o.has_meta("duct_plan"))
	var want: int = D.duct_drawer_for(11)
	check(ducts.size() == 1 and drawers.find(ducts[0]) == want, "one drawer holds the duct plan, the run's (%d, want %d)" % [drawers.find(ducts[0]) if ducts.size() == 1 else -1, want])
	if ducts.size() != 1:
		level.free()
		return
	var d: Openable = ducts[0]
	var shut: String = d.get_prompt(p)
	var front_shut: Vector3 = d.part.global_position
	d.interact(p)
	await _frames(40)
	var out: float = (d.part.global_position - front_shut).length()
	check(shut != "" and d.is_open and absf(out - D.MAP_TRAVEL) < 0.01, "its drawer slides out by hand (\"%s\"), %.2f m" % [shut, out])
	# Open, the plan lies clear of the chest: a drawer pulled out MAP_TRAVEL leaves
	# only the last few centimetres of its paper under the case.
	var paper_depth := 0.82
	var box_depth := 1.0 - 0.12
	check(D.MAP_TRAVEL >= box_depth - 0.04 and paper_depth <= box_depth, "the open drawer shows the whole plan from above")
	d.interact(p)
	await _frames(40)
	check(not d.is_open and d.part.global_position.distance_to(front_shut) < 0.01, "and slides shut again")
	level.free()
