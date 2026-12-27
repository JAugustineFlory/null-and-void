extends RefCounted
## Floor 18's legal-hold cage gate: locked for the night, its key on the key board
## by the archivist's office door; taking the key unlocks it for the crew, and the
## key stays on 18. Until its words are OK'd (K1, K2) the key offers nothing.

const F := preload("res://scripts/world/archive_floor.gd")

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 18: the legal-hold cage gate")
	await test_gate()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func test_gate() -> void:
	t.root.get_node("Game").new_run(5)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	var c: ArchiveCage = level.cage
	var gate: Door = c.gate
	var runs := [F.staff_piece("legal_hold", "LegalCage", 0), F.staff_piece("legal_hold", "LegalCage", 1)]
	var gap := Vector2(runs[0][0].z + runs[0][1].z / 2.0, runs[1][0].z - runs[1][1].z / 2.0)
	var at: Vector3 = level.to_local(gate.global_position)
	check(level.doors.get(ArchiveCage.GATE_ID) == gate and absf(at.x - runs[0][0].x) < 0.01
		and at.z - gate.size.z / 2.0 > gap.x and at.z + gate.size.z / 2.0 < gap.y and gap.y - gap.x - gate.size.z < 0.05,
		"a gate fills the gap in the cage's front (z %.2f..%.2f)" % [gap.x, gap.y])
	check(gate.is_hinged() and gate.locked and gate.get_prompt(p) == "Locked", "the cage's gate is locked tonight")
	check(gate.find_children("*", "MeshInstance3D", false, false).all(func(m): return not m.visible or m.name == "GateModel") and gate.has_node("GateModel"),
		"it looks like the cage: a steel frame and mesh, not a plain door slab")
	var key_at: Vector3 = level.to_local(c.key.global_position)
	var office: Rect2 = F.STAFF_ROOMS["archivist"][0]
	var door: Array = F.DOORWAYS["archivist"][0]
	check(office.has_point(Vector2(key_at.x, key_at.z)) and key_at.x - office.position.x < 0.3 and absf(key_at.z - door[1]) < 1.5 and absf(key_at.y - 1.5) < 0.2,
		"its key hangs on a key board by the archivist's office door (%s)" % key_at)
	var aim := 1 << (VentGrille.AIM_LAYER - 1)
	check(c.key.collision_layer == aim and c.key.collision_mask == 0, "the key is something to press, nothing to bump into")
	# Its words aren't OK'd yet: the key offers nothing to pick up until they are.
	var blank := Inventory.item_name(ArchiveCage.ITEM) == ""
	if blank:
		check(c.key.get_prompt(p) == "" and not c.key.enabled, "until its name is approved, the key offers nothing to pick up")
	else:
		check(c.key.get_prompt(p) == "[E] " + KitWords.say("pick_up", [KitWords.item(ArchiveCage.ITEM)]), "the key offers itself by its name")
	# Taken (as the host plays it out on every machine): the gate's an ordinary door.
	var me: int = level.players.id_of(p) if level.players else 0
	c._take(me)
	await _frames(3)
	check(c.taken and not c.key.visible and not gate.locked and gate.get_prompt(p) == "[E] Open the door" and p.inventory.has(ArchiveCage.ITEM)
		and not p.inventory.hotbar.has(ArchiveCage.ITEM),
		"whoever takes the key wears it, and the gate opens for the whole crew")
	gate.interact(p)
	await t._until(func(): return gate.is_open, 4.0)
	check(gate.is_open, "and it swings open")
	# A key carried off the floor stays on it.
	ArchiveCage.leave(p.inventory)
	check(not p.inventory.has(ArchiveCage.ITEM), "a cage key carried off floor 18 is left on it")
	level.free()
