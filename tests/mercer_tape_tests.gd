extends RefCounted
## Floor 14: the tape robot's reward, Mercer's second tape (approved by Augustine
## 2026-12-17 15:16Z, plan/approvals/floor-14-tape-robot-draft.md). Once the freed
## robot's swap is done, its open I/O hatch holds one cartridge ("Take the tape").
## Its holder plays it on the backup operator's DAT deck ("Play the tape"): everyone
## hears Mercer, whoever is in the tape library earns Do Not Recycle (and the
## cartridge as a clip on the notebook), and the tape goes back to its holder.

var t  # the test runner
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor 14: Mercer's second tape (the tape robot's reward)")
	test_words()
	await test_take_and_play()
	await test_outside_the_room()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func _until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0 / Engine.time_scale)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await t.physics_frame
	return true


func _level() -> Node:
	t.root.get_node("Game").new_run(8)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	var huddle: Node = level.get_node_or_null("Huddle")
	if huddle:  # about something else: no chapter cuts in
		for id in ["easy_sql_2", "easy_sql_3", "easy_sql_4", "easy_sql_5", "easy_sql_6", "easy_sql_7", "easy_sql_8"]:
			huddle.done[id] = true
	return level


## The sheet's words, word for word, and where each is kept.
func test_words() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	check(Inventory.item_name("mercer_tape") == "Tape marked H.M."
		and Inventory.ITEMS.mercer_tape.about == "A backup cartridge with a pen label: KEEP. DO NOT RECYCLE. It wasn't in the rotation.",
		"the tape's name and about line, as approved")
	check(not Inventory.GEAR.has("mercer_tape") and not F.LEAVE_ON_14.has("mercer_tape"), "it isn't gear, and it doesn't stay on floor 14")
	check(F.MERCER_TAPE_LABEL == "H.M. - KEEP - DO NOT RECYCLE", "the label in his pen, as approved")
	check(Achievements.name_of("secret:mercer_robot_tape") == "Do Not Recycle"
		and Achievements.hint("secret:mercer_robot_tape") == "Get a tape back that the robot was never going to give up.",
		"the secret's name and its earned line, as approved")
	var clip := Cosmetics.info("clip", "mercer_tape")
	check(clip.get("unlock") == "secret:mercer_robot_tape" and clip.get("name") == "Tape marked H.M." and Cosmetics.is_secret(clip)
		and "mercer_tape" in CharacterLooks.TOOL_ITEMS.clip, "the secret unlocks the cartridge as a clip item, which Graphics can draw")
	check(VoiceLines.scene("l1_tape").get("wired", false) and VoiceLines.ids_in_scene("l1_tape").size() == 5, "Mercer's five lines are in the game")
	# Clipped on the notebook, label and all.
	var cam := Camera3D.new()
	t.root.add_child(cam)
	var look := CharacterLooks.outfit({})
	look["tools"] = {"clip": {"item": "mercer_tape"}}
	var book := HeldNotebook.attach(cam, look)
	var clipped: Node3D = book.right_half.get_node_or_null("Clip")
	var words: Array = clipped.find_children("*", "Label3D", true, false).map(func(l): return l.text) if clipped else []
	check(clipped != null and words.has(F.MERCER_TAPE_LABEL) and book.right_half.get_node_or_null("BinderClip") != null,
		"the cartridge clips on the notebook's back cover, his label on it")
	cam.free()


func test_take_and_play() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	var net: Node = t.root.get_node("/root/Net")
	var was = net.profile
	net.profile = Profile.new()
	var game: Node = t.root.get_node("Game")
	var level = _level()
	await _frames(20)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	var slot: ItemDock = level.mercer_tape
	var deck: Interactable = level.tape_deck
	var model: Node3D = level.mercer_tape_model
	check(slot.get_prompt(p) == "" and not model.visible, "while the robot's jammed, its I/O slot is shut and empty-looking")
	check(deck.get_prompt(p) == "", "the deck offers nothing to someone without the tape")
	# Free the robot; it finishes its swap and the hatch drops open.
	var robot: TapeRobot = level.tape_robot
	var done := []
	robot.finished.connect(func(): done.append(true))
	robot.set_jammed(false, 0.95)
	check(await _until(func(): return not done.is_empty(), 10.0), "freed, the robot finishes its swap")
	check(model.visible and model.get_parent() == robot.hatch and slot.get_prompt(p) == "[E] Take the tape",
		"the cartridge lies on the open hatch: \"Take the tape\" (\"%s\")" % slot.get_prompt(p))
	var label: Label3D = model.get_node_or_null("Label")
	check(label != null and label.text == F.MERCER_TAPE_LABEL, "its label reads %s" % F.MERCER_TAPE_LABEL)
	var hatch_y: float = model.global_position.y - level.global_position.y
	check(hatch_y > 0.2 and hatch_y < 0.45, "it's low on the cabinet's front, where you stoop for it (%.2f m)" % hatch_y)
	slot.interact(p)
	await _frames(3)
	check(p.inventory.has("mercer_tape") and not model.visible and slot.get_prompt(p) == "" and not slot.enabled,
		"taken: it's in the taker's inventory, and the slot is empty (one copy)")
	# On leaving the floor it goes with its holder.
	var keep := Inventory.new()
	keep.add("mercer_tape")
	F.leave_gear(keep)
	check(keep.has("mercer_tape"), "leaving floor 14, the tape goes on with its holder")
	# At the deck, in the tape library: play it.
	p.global_position = level.to_global(F.TAPE_DECK + Vector3(-0.9, -0.76, 0))
	check(deck.get_prompt(p) == "[E] Play the tape", "its holder can play it at the deck (\"%s\")" % deck.get_prompt(p))
	Engine.time_scale = 8.0
	deck.interact(p)
	await _frames(3)
	check(not p.inventory.has("mercer_tape") and level._deck_tape.visible and level._deck_light.visible and deck.get_prompt(p) == "",
		"in the deck while it plays, its light on")
	check(net.profile.earned.has("secret:mercer_robot_tape"), "whoever's in the tape library while it plays earns Do Not Recycle")
	var heard: Array = level.hud.heard
	check(await _until(func(): return heard.has("l1_tape_5"), 150.0), "the tape plays to the end")
	await _until(func(): return level._tape_in_deck == -1, 60.0)
	Engine.time_scale = 1.0
	check(heard.filter(func(id): return id.begins_with("l1_tape")) == Array(VoiceLines.ids_in_scene("l1_tape")), "every line of it, in order %s" % [heard])
	check(game.notebook_written.any(func(w): return w.text == "Mercer's tape: his plans are on paper, filed where nobody reads."),
		"line 3's jot goes in the notebook")
	check(p.inventory.has("mercer_tape") and not level._deck_tape.visible and not level._deck_light.visible,
		"then the tape comes out of the deck, back to its holder")
	check(deck.get_prompt(p) == "", "it plays once")
	check(net.profile.has_item("clip/mercer_tape"), "and the cartridge is theirs to clip on the notebook")
	level.free()
	await _frames(2)
	net.profile = was


## Played with nobody in the tape library: everyone hears it, nobody earns it. A
## lift leaving before it ends still gives the tape back.
func test_outside_the_room() -> void:
	var F := preload("res://scripts/world/server_floor.gd")
	var net: Node = t.root.get_node("/root/Net")
	var was = net.profile
	net.profile = Profile.new()
	var level = _level()
	await _frames(20)
	var p: Player = level.player
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	p.inventory.add("mercer_tape")
	var tl: Rect2 = F.STAFF_ROOMS.tape_library[0]
	p.global_position = level.to_global(Vector3(F.door("TAPE").x, 0.1, F.south(tl) + 2.0))  # out in the corridor
	await _frames(3)
	level._on_mercer_tape_play(level.players.id_of(p))
	await _frames(3)
	check(not net.profile.earned.has("secret:mercer_robot_tape"), "nobody outside the tape library earns it")
	level._return_mercer_tape()  # the lift closing on floor 14
	check(p.inventory.has("mercer_tape") and level._tape_in_deck == -1, "a lift that leaves mid-tape still gives the tape back")
	level.free()
	await _frames(2)
	net.profile = was
