extends RefCounted
## Floor 18's Y1 (ArchiveKey): the archivist's key in the archivist's filing
## cabinet, and the stacks lights' key switch on the records desk.

const F := preload("res://scripts/world/archive_floor.gd")

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: the archivist's key")
	await test_key()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func test_key() -> void:
	t.root.get_node("Game").new_run(5)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	var k: ArchiveKey = level.archivist_key
	var key_at: Vector3 = level.to_local(k.key.global_position)
	var sw: Vector3 = level.to_local(k.switch.global_position)
	var desk: Vector3 = F.at("records_desk")
	check(k.drawer != null and k.drawer.get_parent().is_ancestor_of(k.key) and F.STAFF_ROOMS["archivist"][0].has_point(Vector2(key_at.x, key_at.z)),
		"the archivist's key is in a drawer of the filing cabinet in the archivist's office")
	check(absf(sw.x - desk.x) < 2.0 and sw.z > desk.z and sw.z < desk.z + 0.4 and absf(sw.y - 1.0) < 0.01,
		"its key switch stands on the records desk's top, on the clerk's side (%s)" % sw)
	var stacks: Array = level.lights.get(ArchiveKey.LIGHT, [])
	check(stacks.size() == 6 and stacks.all(func(l): return not l.visible), "the stacks are dark tonight (%d lights)" % stacks.size())

	# The switch says nothing to empty hands; the key's out of sight in its drawer.
	var cold: String = k.switch.get_prompt(p)
	k.switch.interact(p)
	await _frames(3)
	var shut: String = k.key.get_prompt(p)
	check(cold == "" and not k.turned and shut == "", "with no key the switch says nothing, and the key can't be seen in its shut drawer")
	k.drawer.interact(p)
	await _frames(40)
	var take: String = k.key.get_prompt(p)
	k.key.interact(p)
	await _frames(3)
	check(take == "[E] Pick up the archivist's key" and k.taken and p.inventory.has(ArchiveKey.ITEM) and not p.inventory.hotbar.has(ArchiveKey.ITEM) and not k.key.visible,
		"the top drawer slides out, and the key's taken (\"%s\"), worn, not held" % take)

	# At the desk, turned: the stacks lit, on the lights table too, the key left in it.
	var says: String = k.switch.get_prompt(p)
	k.switch.interact(p)
	await _frames(5)
	var row: Array = level.db.run_silent("SELECT is_on FROM lights WHERE id = '%s'" % ArchiveKey.LIGHT)
	check(says == "[E] " + ArchiveKey.TURN and k.turned and stacks.all(func(l): return l.visible) and int(row[0]["is_on"]) == 1 and not p.inventory.has(ArchiveKey.ITEM),
		"with the key: \"%s\", the stacks light up and the lights table says so; the key stays in the switch" % says)
	check(k.switch.get_prompt(p) == "", "and it's done for the night")

	# A key carried off the floor stays on it.
	var inv := Inventory.new()
	inv.add(ArchiveKey.ITEM)
	ArchiveKey.leave(inv)
	check(not inv.has(ArchiveKey.ITEM), "a key carried off floor 18 is left on it")
	level.free()
