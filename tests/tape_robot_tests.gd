extends RefCounted
## Floor 14's tape robot (F4): the east end cabinet of the tape library stopped
## mid-swap, a screwdriver in the gear train on its side (E3). Pulled out, the
## gears turn and the robot finishes its swap: the cartridge goes into a drive and
## the I/O station's hatch drops open.

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: the tape robot (F4)")
	await test_robot()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func test_robot() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	t.root.get_node("Game").new_run(8)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(20)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	var robot: TapeRobot = level.tape_robot
	var gears: GearTrain = level.tape_gears
	var beam_y: float = robot.cabinet.get_node("Gantry").position.y
	await _frames(30)
	check(gears.jammed and robot.jammed and robot.openness == 0.0 and is_equal_approx(robot.cabinet.get_node("Gantry").position.y, beam_y) and is_equal_approx(robot.hatch.rotation.x, 0.0),
		"the tape library's end robot is stopped mid-swap, its gears jammed and its hatch shut")
	# Beside the gears, empty-handed: pull the screwdriver out.
	p.global_position = level.to_global(F.TAPE_GEARS + Vector3(0.9, -1.15, 0.3))
	await _frames(5)
	var says: String = gears.get_prompt(p)
	gears.interact(p)
	await _frames(3)
	check(says == "[E] " + KitWords.say("unjam", [KitWords.item("screwdriver")]) and not gears.jammed and p.inventory.has("screwdriver"),
		"empty-handed at its gears: pull the screwdriver out, and it's yours (\"%s\")" % says)
	var heard := []  # a lambda can't set a local; it can fill an array
	robot.finished.connect(func(): heard.append(true))
	for i in 360:
		await _frames(1)
		if not heard.is_empty():
			break
	var done := not heard.is_empty()
	var tape: Node3D = robot.cabinet.get_node_or_null("Cartridge")
	check(done and robot.openness >= 1.0 and tape != null and robot.hatch.rotation_degrees.x < -60.0,
		"the gears turn and it finishes its swap: the cartridge in a drive, the I/O hatch dropped open")
	# Jam it again: it's done, and stays done.
	gears.interact(p)
	await _frames(3)
	check(gears.jammed and robot.openness >= 1.0 and tape.get_parent() == robot.cabinet, "jamming its gears again doesn't undo the swap")
	# Off the floor, the screwdriver stays behind: later floors hand out their own.
	p.inventory.add("tile_lifter")
	p.inventory.add("fuse")
	p.inventory.add("cable")
	F.leave_gear(p.inventory)
	check(not p.inventory.has("screwdriver") and not p.inventory.has("tile_lifter") and not p.inventory.has("fuse") and p.inventory.has("cable"),
		"leaving floor 14, its screwdriver and tile lifter stay on it; the cable vault's cable goes on")
	level.free()
