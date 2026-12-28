extends RefCounted
## Graphics and animation tests: the character rig animates from movement and
## actions, props and moods build, materials are shared, and the budgets in
## docs/art/style-guide.md hold.

var t: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Art")
	test_materials_are_shared()
	test_moods()
	await test_rig_walks_from_movement()
	await test_rig_actions()
	test_rig_steps_through_turns()
	test_first_person_body()
	await test_first_person_hands()
	test_first_person_parkour()
	await test_first_person_notebook_and_vents()
	await test_byte_right_van()
	await test_rig_budget()
	await test_skinned_body()
	test_outfits()
	await test_crew_bodies()
	await test_feet()
	test_unlockable_items()
	test_hard_way_outfit()
	await test_badge_skin()
	await test_props()
	await test_machine_room_props()
	await test_pedestal_desk()
	test_lab_props()
	await test_watcher_look()
	await test_stair_scare()
	test_kits()
	await test_held_items()
	await test_gallery()
	await test_dressed_level_0()
	await test_dressed_level_1()
	await test_dressed_level_2()
	await test_dressed_level_3()
	await test_dressed_level_4()
	test_prop_models()
	test_skyline_heights()
	await test_dressed_home_base()
	test_sticky_notes()
	test_elevator()
	await test_notebook()
	test_document_props()
	await test_document_view()
	await test_held_notebook()
	await test_terminal_screen()
	test_tool_skins()
	await test_door_motion()
	await test_door_hardware()
	await test_elevator_motion()
	test_graphics_quality()
	await test_perf_limits()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func test_materials_are_shared() -> void:
	var a := ArtPalette.surface("carpet")
	check(a == ArtPalette.surface("carpet"), "the same surface returns one shared material")
	check(ArtPalette.surface("drywall", Color(1.3, 1.3, 1.3)) != ArtPalette.surface("drywall"), "a tint brighter than white is its own material, not plain white's")
	check(a.albedo_texture != null and a.uv1_world_triplanar, "surfaces are textured in world space")
	check(ArtPalette.flat(Color.RED) == ArtPalette.flat(Color.RED), "flat materials are shared")
	var tex := ArtPalette.texture("tiles")
	var img := tex.get_image()
	check(img.get_width() == ArtPalette.TEX_SIZE and img.get_pixel(0, 0).r < img.get_pixel(64, 64).r, "ceiling tiles have darker grout at the edges")
	var hues := {}
	for c in ArtPalette.CREW_COLORS:
		hues[snappedf(c.h, 0.05)] = true
	check(ArtPalette.CREW_COLORS.size() == 6 and hues.size() == 6, "six crew colors with six different hues")


func test_moods() -> void:
	var env := ArtMood.environment("office")
	var office_ambient := env.ambient_light_energy
	ArtMood.apply(env, "dark")
	check(env.ambient_light_energy < office_ambient * 0.2, "the dark mood is much darker than the office")
	check(ArtMood.get_mood("office").vhs < 0.15, "the office (Level 0) keeps the VHS look faint")
	var l := OmniLight3D.new()
	l.light_energy = 1.5
	ArtMood.apply_to_lights([l], "lockdown")
	check(l.light_color == ArtPalette.LIGHT_EMERGENCY, "lockdown turns ceiling lights red")
	ArtMood.apply_to_lights([l], "office")
	check(is_equal_approx(l.light_energy, 1.5), "going back to the office restores each light's own energy")
	l.free()


func _stage() -> Node3D:
	var n := Node3D.new()
	t.root.add_child(n)
	return n


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


func test_rig_walks_from_movement() -> void:
	var stage := _stage()
	var holder := Node3D.new()
	stage.add_child(holder)
	var rig := CharacterRig.build(holder, CharacterLooks.rourke())
	rig.set_process(false)
	for i in 30:
		rig.animate(1.0 / 60.0)
	var still_leg: float = rig.joints["r_hip"].rotation.x
	check(absf(still_leg) < 0.05 and rig.current_speed() < 0.05, "standing still, the legs stay together")
	var max_swing := 0.0
	for i in 90:
		holder.position.z -= 1.9 / 60.0
		rig.animate(1.0 / 60.0)
		max_swing = maxf(max_swing, absf(rig.joints["r_hip"].rotation.x))
	check(rig.current_speed() > 1.6 and rig.current_speed() < 2.2, "the rig measures walking speed from its movement (%.2f m/s)" % rig.current_speed())
	check(max_swing > 0.3, "walking swings the legs")
	holder.position.z -= 50.0
	rig.animate(1.0 / 60.0)
	check(rig.current_speed() < 2.5, "a teleport is not read as a sprint")
	stage.free()


func test_rig_steps_through_turns() -> void:
	# Ground floor playtest: Rourke turned on the spot with his legs still.
	var stage := _stage()
	var holder := Node3D.new()
	stage.add_child(holder)
	var rig := CharacterRig.build(holder, CharacterLooks.rourke())
	rig.set_process(false)
	var swing := func(rate: float) -> float:
		var most := 0.0
		for i in 90:
			holder.rotation.y += rate / 60.0
			rig.animate(1.0 / 60.0)
			if i > 30:
				most = maxf(most, absf(rig.joints["r_hip"].rotation.x))
		return most
	var drift: float = swing.call(0.3)
	var turning: float = swing.call(3.0)
	check(turning > 0.15 and rig.current_speed() > 0.3, "turning on the spot steps the legs round (hip swing %.2f)" % turning)
	check(drift < 0.05, "while a slow drift of the head and shoulders leaves the feet planted (%.2f)" % drift)
	for i in 120:
		rig.animate(1.0 / 60.0)
	check(rig.current_speed() < 0.05, "and once the turn ends, the feet stop")
	stage.free()


func test_rig_actions() -> void:
	var stage := _stage()
	var holder := Node3D.new()
	stage.add_child(holder)
	var rig := CharacterRig.build(holder, CharacterLooks.crew(0))
	rig.set_process(false)
	rig.play("wave")
	for i in 40:
		rig.animate(1.0 / 60.0)
	check(rig.joints["r_shoulder"].rotation.z > 2.0, "wave raises the right arm")
	rig.play("down")
	for i in 90:
		rig.animate(1.0 / 60.0)
	check(rig.rotation.x > 1.4 and rig.position.y < 0.3, "down lays the body flat")
	check(rig.is_full_body(), "down is a full-body action")
	rig.play("talk")
	rig.speed_override = 1.9
	for i in 90:
		rig.animate(1.0 / 60.0)
	check(absf(rig.rotation.x) < 0.1, "getting up stands the body back up")
	var swing := 0.0
	for i in 60:
		rig.animate(1.0 / 60.0)
		swing = maxf(swing, absf(rig.joints["l_hip"].rotation.x))
	check(swing > 0.3, "upper-body actions keep the legs walking")
	rig.play("idle")
	rig.speed_override = 0.0
	rig.crouching = true
	for i in 90:
		rig.animate(1.0 / 60.0)
	var crouch_top: float = rig.joints["head"].global_position.y + 0.25 * rig.scale.y
	check(absf(crouch_top - 1.25) < 0.12, "crouching stands 1.25 m tall, like the player (%.2f m)" % crouch_top)
	var feet: float = rig.joints["r_knee"].to_global(Vector3(0, -0.44, 0)).y
	check(absf(feet) < 0.1, "and keeps the feet on the floor (%.2f m)" % feet)
	rig.crouching = false
	rig.crawling = true
	for i in 90:
		rig.animate(1.0 / 60.0)
	var head_y: float = rig.joints["head"].global_position.y
	check(head_y < 0.9 and rig.joints["r_elbow"].to_global(Vector3(0, -0.3, 0)).y < 0.15, "crawling puts him on hands and knees, low enough for a vent (head %.2f m)" % head_y)
	rig.crawling = false
	# Movement's crouch height follows the clearance overhead: the pose follows it smoothly.
	var tops: Array[float] = []
	var lowest := 0.0
	for h in [1.8, 1.6, 1.4, 1.25, 1.15, 1.05, 0.95, 0.85]:
		rig.stance_height = h
		for i in 120:
			rig.animate(1.0 / 60.0)
		var top := -INF
		for j in rig.joints:
			var n: Node3D = rig.joints[j]
			top = maxf(top, n.global_position.y)
			lowest = minf(lowest, n.global_position.y)
		top = maxf(top, rig.joints["head"].to_global(Vector3(0, 0.25, 0)).y)
		tops.append(top)
	var shrinking := true
	for i in range(1, tops.size()):
		shrinking = shrinking and tops[i] <= tops[i - 1] + 0.03
	check(shrinking, "as the gap gets lower, the body gets lower, with no pop between crouch and crawl")
	var fits := true
	for i in tops.size():
		fits = fits and tops[i] <= [1.8, 1.6, 1.4, 1.25, 1.15, 1.05, 0.95, 0.85][i] + 0.15
	check(fits, "at every height in between, the body fits the space it's under")
	check(lowest > -0.12, "and never sinks into the floor (%.2f m)" % lowest)
	rig.stance_height = -1.0
	rig.play("sit_floor")
	for i in 120:
		rig.animate(1.0 / 60.0)
	var seat_y: float = rig.joints["r_hip"].global_position.y
	var floor_feet: float = rig.joints["r_knee"].to_global(Vector3(0, -0.44, 0)).y
	var floor_hand: float = rig.joints["r_elbow"].to_global(Vector3(0, -0.3, 0)).y
	check(seat_y < 0.25 and seat_y > 0.05, "sitting on the floor puts the seat on the floor (%.2f m)" % seat_y)
	check(absf(floor_feet) < 0.12 and absf(floor_hand) < 0.12, "with the feet out in front and the hands behind, both on the floor (feet %.2f, hands %.2f)" % [floor_feet, floor_hand])
	check(rig.joints["r_knee"].global_position.z < holder.global_position.z - 0.25, "the legs stretch out the way the body faces")
	# Lobby poses (Co-op's pre-game lobby): an arm around whoever stands 0.6 m
	# to the right, leaning back with the arms crossed, and a hero stance.
	rig.play("shoulder")
	for i in 120:
		rig.animate(1.0 / 60.0)
	var reach: Vector3 = holder.to_local(rig.joints["r_elbow"].to_global(Vector3(0, -0.3, 0)))
	check(reach.x > 0.55 and reach.x < 0.9 and absf(reach.y - 1.42) < 0.15 and reach.z > -0.1, "an arm around the shoulder reaches over the next person's far shoulder, not in front of them (%.2f m out, %.2f m up, %.2f m back)" % [reach.x, reach.y, reach.z])
	rig.play("lean")
	for i in 120:
		rig.animate(1.0 / 60.0)
	var r_hand: Vector3 = holder.to_local(rig.joints["r_elbow"].to_global(Vector3(0, -0.3, 0)))
	var l_hand: Vector3 = holder.to_local(rig.joints["l_elbow"].to_global(Vector3(0, -0.3, 0)))
	var lean_feet: float = rig.joints["r_knee"].to_global(Vector3(0, -0.44, 0)).y
	check(rig.is_full_body() and rig.rotation.x > 0.05 and absf(lean_feet) < 0.1, "leaning tips the body back with a foot on the floor (%.2f m)" % lean_feet)
	check(r_hand.x < 0.05 and l_hand.x > -0.05 and r_hand.z < 0.0, "and crosses the arms in front of the chest")
	rig.play("pose")
	for i in 120:
		rig.animate(1.0 / 60.0)
	r_hand = holder.to_local(rig.joints["r_elbow"].to_global(Vector3(0, -0.3, 0)))
	var r_elbow: Vector3 = holder.to_local(rig.joints["r_elbow"].global_position)
	check(absf(r_hand.y - 1.0) < 0.2 and r_elbow.x > r_hand.x + 0.05, "the hero stance puts the hands on the hips, elbows out (hand %.2f m up)" % r_hand.y)
	rig.play("not_a_thing")
	check(rig.action == "idle", "unknown actions fall back to idle")
	rig.play("idle")
	rig.speed_override = 0.0
	rig.look_target = holder.global_position + Vector3(3, 1.6, 0)
	for i in 60:
		rig.animate(1.0 / 60.0)
	check(rig.joints["head"].rotation.y < -0.5, "the head turns toward a look target")
	stage.free()


func test_first_person_body() -> void:
	# Garage playtest: your own arms when you swing and block; ground floor: see
	# yourself from your own eyes.
	var stage := _stage()
	var you := _FakeFighter.new()
	stage.add_child(you)
	var fp := FirstPersonBody.attach(you, CharacterLooks.rourke())
	fp.set_process(false)
	fp.rig.set_process(false)
	var step := func(seconds: float) -> void:
		for i in int(seconds * 60):
			fp._process(1.0 / 60.0)
			fp.rig.animate(1.0 / 60.0)
	step.call(0.2)
	check(fp.rig.hide_head and fp.visible and fp.current_action() == "idle", "your own body stands under the camera with its head hidden")
	var skin: SkinnedBody = fp.rig._skin
	var head := skin.skeleton.find_bone("Head")
	check(skin.skeleton.get_bone_pose_scale(head).x < 0.01, "the head is shrunk away so the camera isn't inside it")
	you.combat.swung.emit()
	step.call(0.1)
	check(fp.current_action() == "jab" and skin.player.current_animation == "Punch_Jab", "a swing throws a jab from the pack's punch clip")
	check(fp.position.z < FirstPersonBody.BACK - 0.1, "throwing a punch leans in behind the fists so they come into view")
	you.combat.swung.emit()
	step.call(0.1)
	check(fp.current_action() == "cross" and skin.player.current_animation == "Punch_Cross", "a quick second swing is a cross")
	step.call(FirstPersonBody.JAB_TIME + 0.5)
	you.combat.swung.emit()
	check(fp.current_action() == "jab", "after a pause the next swing starts with a jab again")
	step.call(FirstPersonBody.JAB_TIME + 0.1)
	you.combat.guarding = true
	step.call(0.2)
	check(fp.current_action() == "guard" and skin.player.speed_scale == 0.0, "holding block holds the guard up")
	you.combat.blocked.emit("swing")
	check(fp.current_action() == "recoil", "a blocked hit jolts the guard back")
	you.combat.guarding = false
	step.call(FirstPersonBody.RECOIL_TIME + 0.1)
	you.combat.hurt.emit(10.0, "swing")
	check(fp.current_action() == "flinch", "taking a hit flinches")
	step.call(FirstPersonBody.FLINCH_TIME + 0.1)
	check(fp.current_action() == "idle" and skin._action_playing == "", "then the body goes back to standing")
	you.notebook_raised.emit()
	you.combat.swung.emit()
	check(fp.current_action() == "idle", "with the notebook up the arms stay down")
	you.notebook_lowered.emit()
	# On the couch (garage playtest): looking round turns the upper body; the hips
	# and legs stay facing the way the seat does, on it rather than through it.
	var seat := Node3D.new()
	stage.add_child(seat)
	seat.rotation.y = 0.4
	you.seat = seat
	you.sitting = true
	you.rotation.y = 0.4 + PI / 2  # looking 90 degrees left of the seat
	step.call(0.5)
	check(fp.current_action() == "sit" and absf(angle_difference(fp.global_rotation.y, 0.4)) < 0.01,
		"sitting on a seat and looking round, your hips and legs keep facing the way the seat does")
	check(absf(fp.rig.twist - PI / 2) < 0.01 and fp.rig._pose["spine"].y > 1.0, "and the upper body turns to look")
	check((Basis(Vector3.UP, -fp.rotation.y) * fp.position).z > FirstPersonBody.BACK + 0.1, "seated, the body sits further back, so looking down shows your lap, not your collar")
	you.sitting = false
	you.seat = null
	step.call(0.2)
	check(is_zero_approx(fp.rotation.y) and fp.rig.twist == 0.0, "standing up, the body turns with you again")
	# Looking down standing, walking or running (playtest): the body slides back so
	# the neck stays behind the camera and you see your chest, legs and feet.
	you.head.rotation.x = -1.45
	for speed in [0.0, CharacterRig.WALK_SPEED, 6.5]:
		you.velocity = Vector3(0, 0, -speed)
		step.call(0.6)
		check(fp.position.z + fp.neck_z() > FirstPersonBody.BACK + FirstPersonBody.DOWN_BACK - 0.03,
			"looking straight down at %.1f m/s, your neck is behind the camera, not under it (%.2f m)" % [speed, fp.position.z + fp.neck_z()])
	you.velocity = Vector3.ZERO
	you.head.rotation.x = 0.0
	step.call(0.3)
	check(absf(fp.position.z - FirstPersonBody.BACK) < 0.01, "looking ahead, the body stands where it always did")
	# Standing still and looking round (playtest: "always walking, even when
	# standing still"): the legs stand; they walk when you do.
	for i in 60:
		you.rotation.y += 0.05  # three radians a second of looking round
		step.call(1.0 / 60.0)
	check(skin._clip == "Idle_Loop" and fp.rig.current_speed() < 0.05, "standing still and looking round, your legs stand still (%s)" % skin._clip)
	you.velocity = Vector3(3.0, 0, 0)
	step.call(0.5)
	check(skin._clip == "Jog_Fwd_Loop", "moving, they jog (%s)" % skin._clip)
	you.velocity = Vector3.ZERO
	you.rotation.y = 0.0
	step.call(0.5)
	you.downed = true
	step.call(0.1)
	check(not fp.visible, "lying down, the camera is inside the body, so it's left out")
	stage.queue_free()


func test_first_person_hands() -> void:
	# Playtest 2026-10-22: the neck showed when punching; on the couch the legs
	# went through the cushion and the hands floated; papers and books were held
	# by a second, boxy pair of hands.
	var stage := _stage()
	var you := _FakeFighter.new()
	stage.add_child(you)
	you.add_child(you.head)
	you.head.position.y = 1.68
	var cam := Camera3D.new()
	cam.fov = 78
	you.head.add_child(cam)
	you.camera = cam
	var fp := FirstPersonBody.attach(you, CharacterLooks.rourke())
	fp.set_process(false)
	fp.rig.set_process(false)
	var skin: SkinnedBody = fp.rig._skin
	var sk := skin.skeleton
	var bone_at := func(bone: String) -> Vector3:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
	var step := func(seconds: float, also: Callable = Callable()) -> void:
		for i in maxi(1, int(seconds * 60)):
			if also.is_valid():
				also.call()
			fp._process(1.0 / 60.0)
			fp.rig.animate(1.0 / 60.0)
	step.call(0.3)
	for pitch in [0.0, -0.6, -1.0]:
		you.head.rotation.x = pitch
		step.call(0.5)
		var worst := -INF
		var fist_seen := false
		you.combat.swung.emit()
		for i in 36:
			step.call(1.0 / 60.0)
			worst = maxf(worst, fp._neck_needs(fp.position))
			fist_seen = fist_seen or cam.is_position_in_frustum(bone_at.call("hand_r")) or cam.is_position_in_frustum(bone_at.call("hand_l"))
		check(worst < 0.06, "throwing a punch looking %.1f rad down, your neck never comes into view (%.2f m in)" % [-pitch, maxf(worst, 0.0)])
		if pitch == 0.0:
			check(fist_seen, "and you see your fist go out")
	you.head.rotation.x = 0.0
	step.call(FirstPersonBody.JAB_TIME + 0.3)

	# A deep couch: a seat in the middle of a 0.9 m cushion.
	var couch := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 0.44, 0.9)
	shape.shape = box
	couch.add_child(shape)
	couch.position = Vector3(0, 0.22, -3.0)
	stage.add_child(couch)
	var seat := Node3D.new()
	seat.position = Vector3(0, 0.44, -3.0)  # facing -Z: its front edge is 0.45 m ahead
	stage.add_child(seat)
	await _frames(2)
	you.global_position = seat.global_position
	you.seat = seat
	you.sitting = true
	you.head.position.y = 0.83  # seated eye height (Player.SIT_HEIGHT)
	step.call(1.5)
	var knees := maxf((bone_at.call("calf_r") - seat.global_position).dot(Vector3.FORWARD), (bone_at.call("calf_l") - seat.global_position).dot(Vector3.FORWARD))
	check(absf(knees - (0.45 + FirstPersonBody.KNEE_OVER)) < 0.04, "on a deep couch your knees come to its front edge, so your shins hang in front of it (%.2f m ahead)" % knees)
	var resting := 0
	var gaps := []
	for side in ["r", "l"]:
		gaps.append(bone_at.call("hand_" + side).distance_to(bone_at.call("calf_" + side)))
		if gaps[-1] < 0.3 and bone_at.call("hand_" + side).y > bone_at.call("calf_" + side).y:
			resting += 1
	check(resting == 2 and fp.rig.reach_weight("r") > 0.99, "and your hands rest on your thighs (%d of 2, %s m from the knees)" % [resting, gaps])
	you.head.rotation.x = -1.2
	step.call(1.0)
	check(fp._neck_needs(fp.position) < 0.06 and fp.rig.lean_back > 0.0, "looking down at your lap you lean back into it, and don't see your neck (%.2f m in, %.2f rad back)" % [fp._neck_needs(fp.position), fp.rig.lean_back])
	you.sitting = false
	you.seat = null
	you.head.rotation.x = 0.0
	you.head.position.y = 1.68
	you.global_position = Vector3.ZERO
	step.call(1.0)
	check(fp.rig.reach_weight("r") == 0.0 and fp.rig.lean_back == 0.0, "standing up, the arms and back are your own again")

	# A paper up to read: these hands hold it, round its bottom corners.
	var held := HeldPaper.attach(cam, CharacterLooks.rourke())
	var paper := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.21, 0.28, 0.003)
	paper.mesh = pm
	paper.position = Vector3(0, -0.01, -0.22)  # where Player.read_pose holds it
	cam.add_child(paper)
	held.hold(paper, Vector2(0.21, 0.28))
	step.call(1.0, func(): held._process(1.0 / 60.0))
	var drawn: Array = held.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.is_visible_in_tree() and g != held.page)
	var grip: Transform3D = fp.rig.reach.get("r", Transform3D())
	check(drawn.is_empty() and fp.rig.reach.has("l") and bone_at.call("hand_r").distance_to(grip.origin) < 0.02,
		"holding a paper, your own hands hold it and the old boxy ones aren't drawn (%d boxy parts, %s, %.3f m off)" % [drawn.size(), fp.rig.reach.keys(), bone_at.call("hand_r").distance_to(grip.origin)])
	var palm_in: float = (sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone("hand_r")).basis).x.normalized().dot(Vector3.RIGHT)
	check(palm_in > 0.3, "the right palm faces in towards the page, fingers behind it (%.2f)" % palm_in)
	held.release()
	paper.queue_free()
	step.call(1.0, func(): held._process(1.0 / 60.0))
	check(fp.rig.reach.is_empty() and fp.rig.reach_weight("r") == 0.0, "put down, the hands go back to your sides")
	# Something carried in front of you (the Easy SQL book): by its bottom corners too.
	var book := Node3D.new()
	book.add_to_group("carried")
	var cover := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.19, 0.03, 0.25)
	cover.mesh = cm
	book.add_child(cover)
	book.transform = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.1, -0.2, -0.42))
	cam.add_child(book)
	step.call(1.0)
	var low: Vector3 = cam.global_transform.affine_inverse() * bone_at.call("hand_r")
	check(fp.rig.reach.has("r") and fp.rig.reach.has("l") and low.y < -0.25 and low.z < -0.2, "a carried book is held in both hands, under it (%s, %s)" % [fp.rig.reach.keys(), low])
	stage.queue_free()


class _FakeFighter extends Node3D:
	signal notebook_raised
	signal notebook_lowered
	var combat := _FakeCombat.new()
	var downed := false
	var seat: Node3D = null
	var sitting := false
	var head := Node3D.new()
	var velocity := Vector3.ZERO
	var camera: Camera3D = null
	var stance_height := -1.0

	func is_sitting() -> bool:
		return sitting


## A player in the middle of a parkour move (Player.move_name, parkour_grip,
## parkour_progress), as Movement reports it.
class _FakeRunner extends _FakeFighter:
	var move := "walk"
	var grip := {}
	var progress := 0.0

	func move_name() -> String:
		return move

	func parkour_grip() -> Dictionary:
		return grip

	func parkour_progress() -> float:
		return progress


class _FakeCombat extends RefCounted:
	signal swung
	signal blocked(cause: String)
	signal hurt(amount: float, cause: String)
	var guarding := false

	func guard_up() -> bool:
		return guarding


## Playtest 2026-10-31: the thumbs still lay over the writing. They run up the
## outer margins: no part of either page's writing is under a thumb, a thumb's
## width (0.009 m) around its bones included. Returns the bits of thumb on it.
func _thumbs_on_writing(held: HeldNotebook, book: NotebookView, bone_at: Callable) -> Array:
	var thumb_px := 0.009 / HeldNotebook.BOOK_WIDTH * NotebookView.BOOK_SIZE.x
	var covered := []
	for side in ["l", "r"]:
		var half: Node3D = held.left_half if side == "l" else held.right_half
		var text: Rect2 = (book.left if side == "l" else book.right).get_global_rect().grow(thumb_px)
		var bones := ["thumb_02_" + side, "thumb_03_" + side, "thumb_04_leaf_" + side]
		for k in bones.size() - 1:
			for i in 6:
				var at: Vector3 = (bone_at.call(bones[k]) as Vector3).lerp(bone_at.call(bones[k + 1]), i / 5.0)
				if half.to_local(at).z > -0.005 and text.has_point(held.world_to_page(at)):
					covered.append("%s %.0f%%" % [bones[k], i * 20.0])
	return covered


## The notebook held up in first person by `look`'s body: [held, book, bone_at, body].
func _hold_notebook(stage: Node3D, look: Dictionary) -> Array:
	var you := _FakeFighter.new()
	stage.add_child(you)
	you.add_child(you.head)
	you.head.position.y = 1.68
	var cam := Camera3D.new()
	cam.fov = 78
	you.head.add_child(cam)
	you.camera = cam
	var fp := FirstPersonBody.attach(you, look)
	fp.set_process(false)
	fp.rig.set_process(false)
	var sk: Skeleton3D = fp.rig._skin.skeleton
	var bone_at := func(bone: String) -> Vector3:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
	var held := HeldNotebook.attach(cam, look)
	var book := NotebookView.new()
	for tab in ["Work order", "Cases", "Tables", "Book"]:
		book.add_tab(tab)
	held.set_content(book)
	held.set_process(false)
	held.open_book().custom_step(5.0)
	you.notebook_raised.emit()
	await _frames(3)  # the tabs lay themselves out
	for i in 90:
		fp._process(1.0 / 60.0)
		fp.rig.animate(1.0 / 60.0)
	return [held, book, bone_at, you]


func test_first_person_notebook_and_vents() -> void:
	# Playtest 2026-10-26: the hands were way bigger than the notebook and the
	# thumb covered its tabs; seated, a hand stayed up in the air after putting it
	# away; crawling through a vent showed your own neck and back.
	var stage := _stage()
	var you := _FakeFighter.new()
	stage.add_child(you)
	you.add_child(you.head)
	you.head.position.y = 1.68
	var cam := Camera3D.new()
	cam.fov = 78
	you.head.add_child(cam)
	you.camera = cam
	var fp := FirstPersonBody.attach(you, CharacterLooks.crew(0))
	fp.set_process(false)
	fp.rig.set_process(false)
	var sk: Skeleton3D = fp.rig._skin.skeleton
	var bone_at := func(bone: String) -> Vector3:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin
	var step := func(seconds: float) -> void:
		for i in maxi(1, int(seconds * 60)):
			fp._process(1.0 / 60.0)
			fp.rig.animate(1.0 / 60.0)
	var held := HeldNotebook.attach(cam, CharacterLooks.crew(0))
	var book := NotebookView.new()
	for tab in ["Work order", "Cases", "Tables", "Book"]:
		book.add_tab(tab)
	held.set_content(book)
	held.set_process(false)
	held.open_book().custom_step(5.0)
	you.notebook_raised.emit()
	await _frames(3)  # the tabs lay themselves out
	step.call(1.5)

	var page := held.right_half
	var tip := func(bone: String) -> Vector3:
		return page.to_local(bone_at.call(bone))
	var page_h: float = held.page_size().y
	var hand_long: float = bone_at.call("hand_r").distance_to(bone_at.call("middle_04_leaf_r"))
	check(hand_long < page_h * 1.1, "the hand holding the notebook is no longer than a page is tall, give or take a fingertip (%.2f m hand, %.2f m page)" % [hand_long, page_h])
	var lowest := INF
	for b: Button in book._tab_buttons.values():
		lowest = minf(lowest, page.to_local(held.page_to_world(b.get_global_rect().end)).y)
	var thumb: Vector3 = tip.call("thumb_04_leaf_r")
	check(lowest < INF and thumb.y < lowest - 0.02 and thumb.z > 0.0,
		"the thumb holds the front of the page, under the tabs (%.3f m under the lowest)" % (lowest - thumb.y))
	var covered := _thumbs_on_writing(held, book, bone_at)
	check(covered.is_empty(), "the thumbs hold the book by its outer margins, off the writing on both pages (%s)" % [covered])
	# The Cases tab's bookmarks run down the left page's margin: clear of that thumb.
	var marks := []
	for i in 6:
		marks.append({"id": "c%d" % i, "label": "Who signed in last at the desk?", "state": "open"})
	marks.append({"id": "floor_notes", "label": "Floor notes", "state": "notes"})
	book.set_bookmarks(marks, "c0")
	await _frames(2)
	var thumb_px := 0.009 / HeldNotebook.BOOK_WIDTH * NotebookView.BOOK_SIZE.x
	var under := []
	for b: Button in book.bookmarks.get_children():
		var r := b.get_global_rect().grow(thumb_px)
		for bone in ["thumb_02_l", "thumb_03_l", "thumb_04_leaf_l"]:
			var at: Vector3 = bone_at.call(bone)
			if held.left_half.to_local(at).z > -0.005 and r.has_point(held.world_to_page(at)):
				under.append("%s on %s" % [bone, b.name])
	var bottom: float = book.bookmarks.get_global_rect().end.y
	print("    bookmarks: 7 run down to %.0f px of %.0f; left thumb at %s px" % [bottom, NotebookView.BOOK_SIZE.y, held.world_to_page(bone_at.call("thumb_04_leaf_l"))])
	check(under.is_empty(), "the left thumb stays off the Cases tab's bookmarks, seven of them (%s)" % [under])
	book.set_bookmarks([], "")
	var poking := []
	for finger in ["index", "middle", "ring", "pinky"]:
		for side in ["r", "l"]:
			var at: Vector3 = (held.right_half if side == "r" else held.left_half).to_local(bone_at.call(finger + "_04_leaf_" + side))
			if at.z > -0.01:
				poking.append(finger + "_" + side)
	check(poking.is_empty(), "the fingers stay behind the book, none poking through the pages (%s)" % [poking])
	# Everyone's hands are a different size: the slightest build, the broadest, and the other body.
	for pick in [[5, 1], [3, 1], [2, 2]]:
		var other: Array = await _hold_notebook(stage, CharacterLooks.crew(pick[0], {"body": pick[1]}))
		var on_text := _thumbs_on_writing(other[0], other[1], other[2])
		check(on_text.is_empty(), "crew %d on body %d: the thumbs stay off the writing too (%s)" % [pick[0], pick[1], on_text])
		(other[3] as Node).queue_free()

	# Seated: put it away and both hands come down to your thighs.
	held.close_book().custom_step(5.0)
	you.notebook_lowered.emit()
	step.call(0.5)
	var seat := Node3D.new()
	stage.add_child(seat)
	seat.global_position = Vector3(0, 0.46, -3.0)
	you.global_position = seat.global_position
	you.seat = seat
	you.sitting = true
	you.head.position.y = 0.83
	step.call(1.5)
	held.open_book().custom_step(5.0)
	you.notebook_raised.emit()
	step.call(1.5)
	check(fp.rig.reach_point("r") is Transform3D, "seated, your hands hold the notebook up")
	held.close_book().custom_step(5.0)
	you.notebook_lowered.emit()
	step.call(2.0)
	var resting := 0
	for side in ["r", "l"]:
		var hand: Vector3 = bone_at.call("hand_" + side)
		if fp.rig.reach_point(side) == null and hand.distance_to(bone_at.call("calf_" + side)) < 0.3 and not cam.is_position_in_frustum(hand):
			resting += 1
	check(resting == 2, "put away, both hands go back down to your thighs, out of sight (%d of 2)" % resting)
	you.sitting = false
	you.seat = null
	held.queue_free()

	# Crawling through a vent, looking ahead, up, round and down.
	you.global_position = Vector3(0, 0, 3.0)
	you.stance_height = CharacterRig.CRAWL_HEIGHT
	you.head.position.y = CharacterRig.CRAWL_HEIGHT - 0.12
	for pitch in [0.0, 0.4, -0.6, -1.2]:
		you.head.rotation.x = pitch
		step.call(1.0)
		var seen := []
		for b in ["neck_01", "spine_03", "spine_02", "clavicle_r", "clavicle_l"]:
			if cam.is_position_in_frustum(bone_at.call(b)):
				seen.append(b)
		check(seen.is_empty() and fp._neck_needs(fp.position) < FirstPersonBody.NECK_CLEAR,
			"crawling and looking %.1f rad up, you don't see your own neck or back (%s)" % [pitch, seen])
	you.head.rotation.x = -1.2
	step.call(1.0)
	check(cam.is_position_in_frustum(bone_at.call("hand_r")) or cam.is_position_in_frustum(bone_at.call("hand_l")),
		"looking down while crawling, you see your hands on the floor")
	stage.queue_free()


func test_first_person_parkour() -> void:
	# Playtest 2026-10-22: "the first-person parkour animations seem to be
	# non-existent". Movement moves the camera; these are your hands and body.
	var stage := _stage()
	var you := _FakeRunner.new()
	stage.add_child(you)
	you.add_child(you.head)
	you.head.position.y = 1.68
	var cam := Camera3D.new()
	cam.fov = 78
	you.head.add_child(cam)
	you.camera = cam
	var fp := FirstPersonBody.attach(you, CharacterLooks.rourke())
	fp.set_process(false)
	fp.rig.set_process(false)
	var sk := fp.rig._skin.skeleton
	var bone := func(b: String) -> Transform3D:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))
	var step := func(seconds: float, also: Callable = Callable()) -> void:
		for i in maxi(1, int(seconds * 60)):
			if also.is_valid():
				also.call()
			fp._process(1.0 / 60.0)
			fp.rig.animate(1.0 / 60.0)
	var on_grips := func(within: float) -> bool:
		for side in ["r", "l"]:
			var want = fp.rig.reach.get(side)
			if not want is Transform3D or (bone.call("hand_" + side) as Transform3D).origin.distance_to((want as Transform3D).origin) > within:
				return false
		return true
	step.call(0.3)

	# Hanging from an edge (Player hangs you with your eyes 0.47 m under it).
	you.move = "hang"
	you.grip = {"point": Vector3(0, 1.68 + 0.47, -0.33), "normal": Vector3.BACK}
	you.head.rotation.x = 0.6
	step.call(0.6)
	var seen := cam.is_position_in_frustum(bone.call("hand_r").origin) and cam.is_position_in_frustum(bone.call("hand_l").origin)
	var over: float = (bone.call("hand_r") as Transform3D).basis.y.normalized().dot((Vector3.UP + Vector3.FORWARD).normalized())
	check(fp.rig.action == "hang" and on_grips.call(0.06) and seen and over > 0.7,
		"hanging, looking up you see both hands on the edge, fingers curled over it (%s, over %.2f)" % [on_grips.call(0.06), over])
	var body_mat: ShaderMaterial = sk.get_node("Body").material_override
	var other := CharacterRig.build(stage, CharacterLooks.rourke())
	var theirs = (other._skin.skeleton.get_node("Body") as MeshInstance3D).material_override.get_shader_parameter("near_cut")
	check(fp._pull.length() <= FirstPersonBody.PULL_MAX + 0.001 and body_mat.get_shader_parameter("near_cut") > 0.0 and (theirs == null or theirs == 0.0),
		"you pull yourself up to it, and your collar isn't drawn in front of your eyes (only yours: %s)" % [theirs])
	# Playtest 2026-11-01: "why are the arms floating?" With the view lifted and
	# in at the wall as Player has it hanging, each arm shows whole: no part of
	# it nearer than what's left out is in view (16:9), so nothing cut off floats.
	var eye_was := cam.position
	cam.position = Vector3(0, 0.3, -0.15)
	var whole := []
	for yaw in [0.0, 0.8, 1.3]:
		you.rotation.y = yaw
		step.call(0.6)
		var cut: float = body_mat.get_shader_parameter("near_cut")
		var cut_off := 0
		for side in ["r", "l"]:
			var joints := [bone.call("upperarm_" + side).origin, bone.call("lowerarm_" + side).origin, bone.call("hand_" + side).origin]
			for j in 2:
				for i in 9:
					var at: Vector3 = cam.global_transform.affine_inverse() * (joints[j] as Vector3).lerp(joints[j + 1], i / 8.0)
					var shown := at.z < 0.0 and atan2(absf(at.x), -at.z) < deg_to_rad(52.0) and atan2(absf(at.y), -at.z) < deg_to_rad(cam.fov / 2.0)
					if shown and at.length() < cut:
						cut_off += 1
		whole.append([yaw, cut_off, snappedf(cut, 0.01)])
		check(on_grips.call(0.06) and cut <= FirstPersonBody.HANG_CUT + 0.01 and cut_off == 0,
			"hanging with your view lifted, looking %.1f rad round, both arms show whole up to your hands (cut %.2f m, %d bits left out in view)" % [yaw, cut, cut_off])
	# Playtest 2026-11-01 (his photo of a cat hang): your feet are braced on
	# the wall below you, knees bent and hips out from it; your arms near
	# straight up to the edge, so your chest and head hang back off the wall.
	var wall_z: float = you.grip.point.z
	var top_y: float = you.grip.point.y
	var feet := []
	for side in ["r", "l"]:
		var foot: Vector3 = bone.call("foot_" + side).origin
		var knee: Vector3 = bone.call("calf_" + side).origin
		var hip: Vector3 = bone.call("thigh_" + side).origin
		var bend := rad_to_deg((hip - knee).angle_to(foot - knee))
		feet.append([snappedf(foot.z - wall_z, 0.01), snappedf(top_y - foot.y, 0.01), snappedf(bend, 1.0), snappedf(hip.z - wall_z, 0.01)])
	var braced := feet.all(func(f: Array) -> bool: return f[0] < 0.2 and f[1] > 0.6 and f[2] < 120.0 and f[3] > 0.4)
	check(braced, "hanging, your feet are braced on the wall below you, knees bent and hips out from it (out, down, knee, hips out: %s)" % [feet])
	var sh_out: float = ((bone.call("upperarm_r").origin + bone.call("upperarm_l").origin) / 2.0).z - wall_z
	var head_out: float = (bone.call("Head").origin as Vector3).z - wall_z
	var elbow: float = rad_to_deg((bone.call("upperarm_r").origin - bone.call("lowerarm_r").origin).angle_to(bone.call("hand_r").origin - bone.call("lowerarm_r").origin))
	check(sh_out > 0.25 and head_out > 0.15 and elbow > 140.0,
		"and you hang back off it on near-straight arms: shoulders %.2f m and head %.2f m out from the wall, elbows %.0f°" % [sh_out, head_out, elbow])
	# ...and your hands sit on top of the edge: no bone of either hand is in
	# the wall (behind its face and below its top).
	var in_wall := func() -> Array:
		var inside := []
		for i in sk.get_bone_count():
			var name := sk.get_bone_name(i)
			if name.begins_with("hand_") or name.get_slice("_", 0) in SkinnedBody.FINGERS:
				var at: Vector3 = (bone.call(name) as Transform3D).origin
				if at.z < wall_z - 0.005 and at.y < top_y - 0.005:
					inside.append(name)
		return inside
	for yaw in [0.0, 0.8, -1.3]:
		you.rotation.y = yaw
		step.call(0.4)
		check(on_grips.call(0.06) and in_wall.call().is_empty(),
			"hanging, looking %.1f rad round, your hands sit on top of the edge, none of them in the wall (%s)" % [yaw, in_wall.call()])
	cam.position = eye_was
	you.rotation.y = 0.0
	step.call(0.6)
	# Playtest 2026-10-31: looking round while hanging, your hips stay square to
	# the wall and both hands stay on the edge; your shoulders turn only a little.
	var hips_on := (bone.call("pelvis") as Transform3D).basis.z.normalized()
	for yaw in [1.0, -1.0, 1.3]:
		you.rotation.y = yaw
		step.call(0.5)
		var hips := (bone.call("pelvis") as Transform3D).basis.z.normalized()
		var square := Vector3(hips.x, 0, hips.z).normalized().dot(Vector3(hips_on.x, 0, hips_on.z).normalized())
		check(on_grips.call(0.06) and square > 0.97,
			"hanging and looking round (%.1f rad), both hands stay on the edge and your hips square to the wall (%s, %.2f)" % [yaw, on_grips.call(0.06), square])
	# Looking further round, behind you, the Player has you hold on with one
	# hand: you pivot on it, coiled, hips side on to the wall and shoulders
	# facing away, and the other hand swings out ahead of you where you can see it.
	you.grip["hands"] = ["r"]
	you.rotation.y = 2.6
	you.head.rotation.x = 0.0  # looking out, where you'd jump
	step.call(0.8)
	var hips_now := (bone.call("pelvis") as Transform3D).basis.z.normalized()
	var turned_round := Vector3(hips_now.x, 0, hips_now.z).normalized().dot(Vector3(hips_on.x, 0, hips_on.z).normalized())
	var chest := (bone.call("spine_03") as Transform3D).basis.z.normalized()
	var chest_round := Vector3(chest.x, 0, chest.z).normalized().dot(Vector3(hips_on.x, 0, hips_on.z).normalized())
	var swung: Vector3 = bone.call("hand_l").origin
	var holds = fp.rig.reach.get("r")
	check(holds is Transform3D and (holds as Transform3D).origin.distance_to(you.grip.point) < 0.3
			and (bone.call("hand_r") as Transform3D).origin.distance_to((holds as Transform3D).origin) < 0.08,
		"looking behind you while hanging, your right hand keeps hold of the edge")
	check(absf(turned_round) < 0.35 and chest_round < -0.5 and cam.is_position_in_frustum(swung) and swung.distance_to(you.grip.point) > 0.5,
		"you pivot on it, hips side on (%.2f) and shoulders facing away (%.2f), your left hand out ahead of you where you can see it (%s, %.2f m from the edge)" % [turned_round, chest_round, cam.is_position_in_frustum(swung), swung.distance_to(you.grip.point)])
	# Turned right round, you hang off that hand: it's up over its own shoulder
	# (not across behind your head), and you tip under it, so the free shoulder
	# drops and its sleeve keeps out of your face.
	you.rotation.y = 3.0
	step.call(0.8)
	var sh_r: Vector3 = bone.call("upperarm_r").origin
	var sh_l: Vector3 = bone.call("upperarm_l").origin
	var held: Vector3 = bone.call("hand_r").origin
	var across := Vector2(held.x - sh_r.x, held.z - sh_r.z).length()
	holds = fp.rig.reach.get("r")
	check(holds is Transform3D and held.distance_to((holds as Transform3D).origin) < 0.08 and across < 0.3,
		"looking right behind you, your right hand still holds on, up over that shoulder (%.2f m across)" % across)
	check(in_wall.call().is_empty(), "and it's still on top of the edge, not in the wall (%s)" % [in_wall.call()])
	# (in view on a 16:9 screen: this test's window is square)
	var free_at: Vector3 = cam.global_transform.affine_inverse() * (bone.call("hand_l").origin as Vector3)
	var in_view := free_at.z < 0.0 and atan2(absf(free_at.x), -free_at.z) < deg_to_rad(52.0) and atan2(absf(free_at.y), -free_at.z) < deg_to_rad(cam.fov / 2.0)
	check(sh_l.y < sh_r.y - 0.05 and in_view,
		"you hang off it, your free shoulder lower (%.2f m), that hand still in view (%s)" % [sh_r.y - sh_l.y, free_at])
	you.grip.erase("hands")
	you.rotation.y = 0.0
	you.head.rotation.x = 0.6
	step.call(0.6)
	check(on_grips.call(0.06), "facing the wall again, both hands are back on the edge")

	# Climbing a pipe, hand over hand (Player reaches 1.7 m up it).
	you.move = "climb"
	you.head.rotation.x = 0.2
	var climb := func() -> void:
		you.position.y += 0.5 / 60.0
		you.grip = {"point": Vector3(0, you.position.y + 1.7, -0.5), "normal": Vector3.BACK}
	step.call(0.5, climb)
	var start := [bone.call("hand_r").origin.y, bone.call("hand_l").origin.y]
	var moving_together := 0
	var last := start.duplicate()
	for i in 120:
		step.call(1.0 / 60.0, climb)
		var now := [bone.call("hand_r").origin.y, bone.call("hand_l").origin.y]
		if now[0] - last[0] > 0.001 and now[1] - last[1] > 0.001:
			moving_together += 1
		last = now
	check(on_grips.call(0.08) and last[0] - start[0] > 0.5 and last[1] - start[1] > 0.5 and absf(last[0] - last[1]) > 0.15,
		"climbing, your hands go up the pipe one over the other (%.2f, %.2f m)" % [last[0] - start[0], last[1] - start[1]])
	check(moving_together < 40, "one holds on while the other reaches (both moving %d of 120 frames)" % moving_together)
	you.position = Vector3.ZERO

	# Edging along a ledge, facing the wall: hands flat on it.
	you.move = "ledge"
	you.grip = {"point": Vector3(0, 1.2, -0.35), "normal": Vector3.BACK}
	you.head.rotation.x = 0.0
	step.call(0.6)
	var palm := -(bone.call("hand_r") as Transform3D).basis.x.normalized()
	check(on_grips.call(0.06) and palm.dot(Vector3.FORWARD) > 0.8, "on a ledge facing the wall, your palms are flat on it (%.2f)" % palm.dot(Vector3.FORWARD))
	# Looking round, you're still chest to the wall: palms flat on it, each hand
	# on its own side.
	for yaw in [1.2, -1.2]:
		you.rotation.y = yaw
		step.call(0.4)
		var flat := -(bone.call("hand_r") as Transform3D).basis.x.normalized()
		var both := fp.rig.reach.has("r") and fp.rig.reach.has("l")
		var r_side: float = (fp.rig.reach["r"] as Transform3D).origin.x - (fp.rig.reach["l"] as Transform3D).origin.x if both else 0.0
		check(flat.dot(Vector3.FORWARD) > 0.8 and r_side > 0.3,
			"on a ledge looking round (%.1f rad), your palms stay on the wall, right hand on the right (%.2f, %.2f m)" % [yaw, flat.dot(Vector3.FORWARD), r_side])
	you.rotation.y = 0.0
	step.call(0.4)

	# Mantling: hands on the edge as you go up, letting go once you're over it.
	you.move = "mantle"
	you.progress = 0.1
	you.grip = {"point": Vector3(0, 1.2, -0.3), "normal": Vector3.BACK}  # up against the crate
	you.head.rotation.x = -0.3
	step.call(0.3)
	check(on_grips.call(0.1), "mantling, your hands go onto the edge")
	you.progress = 0.9
	step.call(0.1)
	check(fp.rig.reach.is_empty(), "and let go once you're up")

	# Vaulting: one hand planted, the other free.
	you.move = "vault"
	you.progress = 0.02
	you.position = Vector3(0, 0.05, 0.3)  # going up at a desk, its face at z = 0
	you.grip = {"point": Vector3(0, 0.9, -0.1), "normal": Vector3.BACK}
	step.call(0.3)
	check(fp.rig.reach.has("l") and not fp.rig.reach.has("r"), "vaulting, you plant your left hand and swing over (%s)" % [fp.rig.reach.keys()])
	you.position = Vector3.ZERO

	# Sliding: feet first, low.
	you.move = "slide"
	you.grip = {}
	you.head.position.y = 0.73  # Player slides at crawl height
	step.call(0.6)
	var ahead := -minf(fp.to_local(bone.call("calf_r").origin).z, fp.to_local(bone.call("calf_l").origin).z)
	var hips: float = bone.call("thigh_r").origin.y
	check(fp.rig.action == "slide" and ahead > 0.3 and hips < 0.45, "sliding, your legs go out in front of you, low (knee %.2f m ahead, hips %.2f m up)" % [ahead, hips])

	# Rolling: tucked, you turn over with your view.
	you.move = "roll"
	you.progress = 0.5
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -PI), Vector3.ZERO)  # Player turns the view over
	step.call(0.2)
	check(fp.global_basis.y.dot(Vector3.UP) < -0.9 and body_mat.get_shader_parameter("near_cut") > 0.0, "rolling, your body turns over with your view")

	you.move = "walk"
	you.progress = 0.0
	cam.transform = Transform3D.IDENTITY
	you.head.position.y = 1.68
	step.call(1.0)
	check(fp.rig.reach.is_empty() and fp.rig.reach_weight("r") == 0.0 and fp._pull.length() < 0.01 and body_mat.get_shader_parameter("near_cut") == 0.0
		and fp.global_basis.y.dot(Vector3.UP) > 0.99 and fp.rig.reach_rate == CharacterRig.REACH_RATE,
		"back on your feet, the body and arms are your own again (%s, %.2f, %.2f, %s, %.2f, %.1f)" % [fp.rig.reach.keys(), fp.rig.reach_weight("r"), fp._pull.length(),
			body_mat.get_shader_parameter("near_cut"), fp.global_basis.y.dot(Vector3.UP), fp.rig.reach_rate])
	stage.queue_free()


func test_byte_right_van() -> void:
	# The van as one moving node, for the drive up to Halcyon (Playtest fixes).
	var stage := _stage()
	Greybox.box(stage, Vector3(0, -0.1, 0), Vector3(40, 0.2, 40), Color.GRAY, "Floor")
	var van := ByteRightVan.build(stage, Transform3D(Basis(), Vector3(0, 0, 0)))
	var inside := AABB(Vector3(-1.3, ByteRightVan.FLOOR, -2.2), ByteRightVan.SIZE)
	var seated := 0
	for i in 6:
		var s := van.seat(i)
		if s.name == "Seat%d" % i and inside.has_point(s.position) and s.global_basis.z.is_equal_approx(Vector3.BACK):
			seated += 1
	check(seated == 6 and van.seat(0).position.x < 0 and van.seat(0).position.z < van.seat(2).position.z,
		"the van has six seats facing forward, Seat0 the driver's on the left at the front")
	check(van.get_node_or_null("Wheel3") != null and van.find_children("Headlight*", "SpotLight3D", false, false).size() == 2,
		"it carries its own wheels and headlights")
	var slide: Node3D = van.doors["slide"]
	await van.open_door("slide", 0.05).finished
	check(slide.position.z > 1.3 and absf(slide.position.x) > 1.4, "the side door slides back along the outside")
	await van.open_door("driver", 0.05).finished
	check(van.doors["driver"].rotation.y < -1.0, "the driver's door swings out")
	var w: Node3D = van.get_node("Wheel0")
	van.roll(1.0)
	check(is_equal_approx(w.rotation.x, -1.0 / ByteRightVan.WHEEL_RADIUS), "rolling forward a metre turns the wheels a metre's worth")
	# Somebody standing in the back rides along when it drives off.
	var rider := _Rider.new()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.25
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	rider.add_child(shape)
	rider.position = Vector3(0, ByteRightVan.FLOOR + 0.05, 0.1)
	stage.add_child(rider)
	await _frames(20)
	var start := rider.global_position
	for i in 60:
		van.global_position.z -= 3.0 / 60.0
		await t.physics_frame
	await _frames(5)
	var moved := start.z - rider.global_position.z
	check(moved > 2.5 and moved < 3.2, "someone standing in the van rides along when it moves (%.2f m of 3)" % moved)
	stage.queue_free()


class _Rider extends CharacterBody3D:
	func _physics_process(delta: float) -> void:
		velocity.y -= 9.8 * delta
		if is_on_floor():
			velocity.y = 0.0
		move_and_slide()


func test_skinned_body() -> void:
	var stage := _stage()
	var holder := Node3D.new()
	stage.add_child(holder)
	var rig := CharacterRig.build(holder, CharacterLooks.rourke())
	rig.set_process(false)
	var skel: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	for j in rig.joints:
		check(skel.find_bone(SkinnedBody.JOINT_BONES.get(j, "")) >= 0, "the body model has a bone for the rig's %s joint" % j)
	var at := func(bone: String) -> Vector3:
		return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))).origin
	# A limb points the way the rig's joints say: compare the bone running from one
	# joint to the next with the line between those joints.
	var limb_error := func(joint: String, next: String) -> float:
		var want: Vector3 = rig.joints[next].global_position - rig.joints[joint].global_position
		var got: Vector3 = at.call(SkinnedBody.JOINT_BONES[next]) - at.call(SkinnedBody.JOINT_BONES[joint])
		return rad_to_deg(want.angle_to(got))
	var worst := 0.0
	for act in ["wave", "sit", "crawl", "sit_floor", "down", "lean", "pose", "shoulder"]:
		rig.crawling = act == "crawl"
		rig.play("idle" if act == "crawl" else act)
		for i in 90:
			rig.animate(1.0 / 60.0)
		var limbs := [["r_hip", "r_knee"], ["l_hip", "l_knee"]] if not act in ["wave", "shoulder"] else []
		if act != "sit":  # seated, the hands go to the knees instead (CharacterRig.reach)
			limbs.append(["r_shoulder", "r_elbow"])
		for l in limbs:
			worst = maxf(worst, limb_error.call(l[0], l[1]))
		if act == "wave":
			check(at.call("hand_r").y > at.call("Head").y, "a wave raises the hand above the head")
		if act in ["sit", "crawl"]:
			var feet := minf(at.call("foot_r").y, at.call("foot_l").y)
			check(absf(feet - 0.08) < 0.1, "%s keeps the feet on the floor (%.2f m)" % [act, feet])
	check(worst < 12.0, "the body's limbs follow the rig's joints through each action (worst %.1f degrees)" % worst)
	# Walking and running play the pack's clips; anything game-specific is ours.
	rig.crawling = false
	rig.play("idle")
	var clips: AnimationPlayer = rig.find_child("Clips", true, false)
	for want in [[0.0, "Idle_Loop"], [1.9, "Walk_Loop"], [4.4, "Jog_Fwd_Loop"], [6.5, "Sprint_Loop"]]:
		rig.speed_override = want[0]
		for i in 10:
			rig.animate(1.0 / 60.0)
		check(clips and clips.current_animation == want[1], "moving at %.1f m/s plays %s" % want)
	rig.speed_override = -1.0
	# Standing still, the chest is upright over the hips (Augustine's garage
	# playtest: everyone stooped forward), and the arms still hang at the sides.
	rig.play("idle")
	for i in 60:
		rig.animate(1.0 / 60.0)
	var chest: Vector3 = at.call("neck_01") - at.call("spine_02")
	var facing: Vector3 = -rig.global_basis.z
	var stoop := rad_to_deg(atan2(chest.dot(facing), chest.y))
	var arm: Vector3 = at.call("hand_r") - at.call("upperarm_r")
	check(stoop < 5.0 and absf(rad_to_deg(atan2(arm.dot(facing), -arm.y))) < 25.0,
		"standing, the chest is upright (%.1f degrees forward) and the arms hang at the sides" % stoop)
	var plain := CharacterRig.build(Node3D.new(), CharacterLooks.crew(0))
	var wide_body: MeshInstance3D = rig.find_child("Body", true, false)
	var plain_body: MeshInstance3D = plain.find_child("Body", true, false)
	check(wide_body.mesh.get_aabb().size.x > plain_body.mesh.get_aabb().size.x * 1.08, "a heavier build widens the body model")
	plain.get_parent().free()
	# Every piece any outfit or character asks for is in the body model.
	var names := {}
	for body in [1, 2]:
		var model: Node3D = ArtModels.scene(SkinnedBody.MODELS[body]).instantiate()
		names[body] = model.find_children("*", "MeshInstance3D", true, false).map(func(m): return String(m.name))
		model.free()
	var looks: Array = [CharacterLooks.rourke(), CharacterLooks.vale(), CharacterLooks.mercer(), CharacterLooks.night_guard(), CharacterLooks.maddison(), CharacterLooks.maddison(50)]
	for slot in CharacterLooks.SLOTS:
		for item in CharacterLooks.SLOTS[slot]:
			for body in CharacterLooks.BODY_TYPES:
				looks.append(CharacterLooks.outfit({"body": body, slot: {"item": item}}))
	var missing := {}
	for look in looks:
		var full := CharacterLooks.base()
		full.merge(look, true)
		for part in SkinnedBody.wears(full):
			if not part in names[2 if int(full.body) == 2 else 1]:
				missing[part] = true
	check(missing.is_empty(), "every outfit piece has a mesh in the body models (missing: %s)" % [missing.keys()])
	CharacterRig.skinned = false
	var old := CharacterRig.build(Node3D.new(), CharacterLooks.crew(0))
	CharacterRig.skinned = true
	check(old.part_count() > 10 and old.find_children("*", "Skeleton3D", true, false).is_empty(), "the primitive body still builds when the skinned one is off")
	old.get_parent().free()
	stage.free()


func test_outfits() -> void:
	var most := 0
	for body in CharacterLooks.BODY_TYPES:
		for hair in CharacterLooks.SLOTS.hair:
			for head in CharacterLooks.SLOTS.head:
				for jacket in CharacterLooks.SLOTS.jacket:
					for face in CharacterLooks.SLOTS.face:
						for feet in CharacterLooks.SLOTS.feet:
							var loadout := {"body": body, "hair": {"item": hair}, "head": {"item": head}, "jacket": {"item": jacket},
								"top": {"item": "polo"}, "face": {"item": face}, "feet": {"item": feet}, "ears": {"item": "studs"}, "belt": {"item": "radio"}}
							var rig := CharacterRig.build(Node3D.new(), CharacterLooks.outfit(loadout))
							most = maxi(most, rig.part_count())
							rig.get_parent().free()
	check(most <= 32, "every outfit combination stays within 32 mesh pieces (most: %d)" % most)
	var plain := CharacterLooks.outfit({})
	check(plain.body == 1 and plain.hair_style == "short" and plain.headwear == null and plain.jacket == null and plain.belt_radio, "an empty loadout is a plain crew member with a radio")
	check(CharacterLooks.outfit({"top": {"item": "gold_suit"}}).collar, "an unknown item falls back to the slot's default")
	var red := Color(0.8, 0.1, 0.1)
	var look := CharacterLooks.outfit({"name": "Sam", "body": 2, "skin": 7, "top": {"item": "tee", "color": red},
		"jacket": {"item": "blazer", "color": red}, "head": {"item": "beanie", "color": red}, "face": {"item": "glasses", "color": red}})
	check(look.name == "Sam" and look.body == 2 and look.skin == CharacterLooks.SKIN_TONES[7], "name, body and skin come from the loadout")
	check(look.shirt == red and look.jacket == red and look.shoulder_pads and look.headwear == "beanie" and look.headwear_color == red and look.glasses == red, "each item takes the color the player picked")
	var hatted := CharacterRig.build(Node3D.new(), CharacterLooks.outfit({"hair": {"item": "long"}, "head": {"item": "cap"}}))
	var bare := CharacterRig.build(Node3D.new(), CharacterLooks.outfit({"hair": {"item": "long"}}))
	check(hatted.part_count() == bare.part_count() + 1, "a cap covers the top of the hair, and long hair still shows below it")
	hatted.get_parent().free()
	bare.get_parent().free()
	# Every item looks different from its slot's default, so an unlock is worth wearing.
	var same: Array[String] = []
	for slot in CharacterLooks.SLOTS:
		var plain_look := CharacterLooks.outfit({slot: {"item": CharacterLooks.SLOTS[slot][0]}})
		for item in CharacterLooks.SLOTS[slot].slice(1):
			if CharacterLooks.outfit({slot: {"item": item}}) == plain_look:
				same.append("%s/%s" % [slot, item])
	check(same.is_empty(), "every item changes how the player looks (same as the default: %s)" % [same])


## The Hard Way's reward (finish the game on Hard, alive): a knight's helmet and
## torn clothes, on every body.
func test_hard_way_outfit() -> void:
	var steel := Color(0.5, 0.52, 0.55)
	var knight := CharacterLooks.outfit({"hair": {"item": "long"}, "face": {"item": "glasses"}, "ears": {"item": "studs"},
		"head": {"item": "knight_helm", "color": steel}})
	var worn := SkinnedBody.wears(knight)
	check(knight.headwear == "knight_helm" and worn.get("Head_knight_helm") == steel, "the knight's helmet is a hat of its own, in the picked color")
	check(not worn.has("Hair_long") and not worn.has("Face_glasses") and not worn.has("Ears_studs") and worn.has("Hair_buzzed"),
		"it's a closed helm: no long hair, glasses or earrings poke out of it (%s)" % [worn.keys()])
	var red := Color(0.7, 0.15, 0.1)
	var torn := CharacterLooks.outfit({"top": {"item": "torn_clothes", "color": red}, "legs": {"item": "pants", "color": steel}})
	var body: Dictionary = SkinnedBody.wears(torn).Body
	check(torn.torn and torn.shirt == red and torn.pants == steel and torn.logo == null and body.get("torn") == 1.0,
		"torn clothes rip the shirt and trousers, each still in its picked color, with no logo left")
	check(not SkinnedBody.wears(CharacterLooks.outfit({})).Body.has("torn"), "other clothes are whole")
	for b in CharacterLooks.BODY_TYPES:
		var model: Node3D = ArtModels.scene(SkinnedBody.MODELS[b]).instantiate()
		var mesh_of := func(part: String) -> MeshInstance3D:
			return model.find_child(part, true, false) as MeshInstance3D
		# The helm closes over the head: the hair and the glasses' frames are inside it.
		var helm: AABB = mesh_of.call("Head_knight_helm").get_aabb()
		var inside := ["Hair_buzzed", "Face_glasses", "Face_mustache", "Face_reading_glasses"].filter(func(part): return not helm.encloses(mesh_of.call(part).get_aabb()))
		check(inside.is_empty(), "body %d: the knight's helmet covers the whole head (sticking out: %s)" % [b, inside])
		# Ripped, but still clothes: some of the shirt is gone, most of it isn't, and the
		# sleeves are still on at the shoulder.
		var arrays: Array = (mesh_of.call("Body") as MeshInstance3D).mesh.surface_get_arrays(0)
		var shirt := 0
		var holes := 0
		var shoulders_bare := 0
		for i in arrays[Mesh.ARRAY_TEX_UV].size():
			var place: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
			place.y = 1.0 - place.y
			var rip: float = arrays[Mesh.ARRAY_COLOR][i].b
			if place.y < 0.01 and place.x > 0.92 and place.x < 1.42:
				shirt += 1
				holes += 1 if rip > 0.5 else 0
			elif place.y > 0.0 and place.y < 0.08 and rip > 0.5:
				shoulders_bare += 1
		var share := float(holes) / maxi(shirt, 1)
		check(share > 0.01 and share < 0.25 and shoulders_bare == 0,
			"body %d: torn clothes are ripped through in places (%.1f%% of the shirt), the sleeves still on at the shoulders" % [b, share * 100.0])
		model.free()


func test_badge_skin() -> void:
	# The badge slot's torn VIS-07 card (floor 22's Lost Property), in place of the drawn card.
	var worn := CharacterLooks.outfit({"badge": {"item": "vis07_torn"}})
	check(worn.badge and worn.badge_skin == "vis07_torn" and SkinnedBody.wears(worn).has("Badge"),
		"the badge slot clips a card on, where a badge goes")
	var bare := CharacterLooks.outfit({"badge": {"item": "nonsense"}})
	check(not bare.badge and bare.badge_skin == "" and not CharacterLooks.outfit({}).badge, "with no badge picked, none is worn")
	check("badge" in Cosmetics.WORN_SLOTS and Cosmetics.SLOT_NAMES.has("badge") and Cosmetics.default_loadout(0).badge.item == "none"
		and Cosmetics.fixed_color("badge", "vis07_torn"), "the picker has a Badge row, empty to start, and the card has no color to pick")
	var shape := Vis07Badge.outline()
	check(not Geometry2D.is_point_in_polygon(Vector2(0.022, -0.032), shape) and Geometry2D.is_point_in_polygon(Vector2(-0.022, -0.032), shape)
		and Geometry2D.is_point_in_polygon(Vector2(0.022, 0.032), shape), "it's torn across its lower corner, the rest whole")
	for b in CharacterLooks.BODY_TYPES:
		var model: Node3D = ArtModels.scene(SkinnedBody.MODELS[b]).instantiate()
		for part in ["Badge", "Badge_jacket", "Lanyard_badge", "Lanyard_badge_jacket"]:
			var src: Mesh = (model.find_child(part, true, false) as MeshInstance3D).mesh
			var card := Vis07Badge.mesh(src)
			var arrays: Array = card.surface_get_arrays(0) if card else []
			var src_arrays := src.surface_get_arrays(0)
			var near: AABB = src.get_aabb().grow(0.02)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] if card else PackedVector3Array()
			var ink := Vector3.ZERO
			var ink_n := 0
			var ink_out := true
			for v in verts.size():
				var c: Color = arrays[Mesh.ARRAY_COLOR][v]
				if Vector3(c.r, c.g, c.b).distance_to(Vector3(Vis07Badge.INK.r, Vis07Badge.INK.g, Vis07Badge.INK.b)) < 0.02:
					ink += verts[v]
					ink_n += 1
					ink_out = ink_out and (arrays[Mesh.ARRAY_NORMAL][v] as Vector3).z < -0.5
			check(card != null and verts.size() > 200 and Array(verts).all(func(p): return near.has_point(p))
				and arrays[Mesh.ARRAY_BONES].slice(0, 4) == src_arrays[Mesh.ARRAY_BONES].slice(0, 4),
				"body %d, %s: the torn card is where the plain one was, on the same bone" % [b, part])
			check(ink_n > 0 and ink_out and ink.y / ink_n > src.get_aabb().get_center().y,
				"body %d, %s: VIS-07 is printed on the front, facing out, up under the band" % [b, part])
		# Every crew member's build skews the card a little: it still fits, facing out.
		var plain := model.find_child("Badge", true, false) as MeshInstance3D
		var body_mi := model.find_child("Body", true, false) as MeshInstance3D
		var skewed := []
		for crew in CharacterLooks.CREW_BODIES:
			var look := CharacterLooks.outfit({"crew": crew, "body": b})
			var fitted: Array = SkinnedBody._shaped(b, look.build, look.get("shape", {}), "Badge", plain.mesh, plain.skin)
			var chest: Mesh = SkinnedBody._shaped(b, look.build, look.get("shape", {}), "Body", body_mi.mesh, body_mi.skin)[0]
			var torn := Vis07Badge.mesh(fitted[0], [chest])
			var normals: PackedVector3Array = torn.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] if torn else PackedVector3Array()
			# Its back stands clear of the chest under it, a belly or a broad chest included.
			var probe := Vis07Badge.new()
			probe._fit(fitted[0].surface_get_arrays(0))
			var under_top := probe._clear([chest])
			var to_card := Basis(probe._x, probe._y, probe._z).inverse()
			var back := INF
			var clip_back := INF
			for p: Vector3 in (torn.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] if torn else PackedVector3Array()):
				var q := to_card * (p - probe._o)
				if q.y < Vis07Badge.CARD_SIZE.y / 2.0:
					back = minf(back, q.z)
				else:
					clip_back = minf(clip_back, q.z)  # the strap and the clip
			if not torn or normals[0].z > -0.5 or back < under_top + Vis07Badge.CLEAR - 0.001 or clip_back < probe._seat + Vis07Badge.CLIP_GAP - 0.001:
				skewed.append(crew)
		check(skewed.is_empty(), "body %d: the torn card fits every crew member's build, it and its clip clear of their chest (not: %s)" % [b, skewed])
		model.free()
	# On a body, widened or not, it takes the card's place, and a badge photo doesn't print over it.
	for loadout in [{"crew": "sam", "badge": {"item": "vis07_torn"}}, {"body": 2, "crew": "mei", "badge": {"item": "vis07_torn"},
			"jacket": {"item": "jacket"}}]:
		var look := CharacterLooks.outfit(loadout)
		look.badge_photo = true
		var holder := Node3D.new()
		t.root.add_child(holder)
		var rig := CharacterRig.build(holder, look)
		await t.process_frame
		var cards: Array = rig.find_children("Badge*", "MeshInstance3D", true, false)
		check(cards.size() == 1 and (cards[0] as MeshInstance3D).mesh.surface_get_array_len(0) > 200,
			"%s wears the torn card in place of the badge they were given" % loadout.crew)
		holder.free()


func test_unlockable_items() -> void:
	# The first ten unlocks (plan/approvals/unlocks.md): Graphics can draw every one.
	for key in ["notebook/easy_sql", "face/reading_glasses", "top/byte_right_polo", "feet/high_tops", "head/hard_hat",
			"terminal/amber", "jacket/security", "head/mercer_cap", "walkie/gold", "jacket/press"]:
		var parts: PackedStringArray = key.split("/")
		var drawn: Array = CharacterLooks.SLOTS.get(parts[0], CharacterLooks.TOOL_ITEMS.get(parts[0], []))
		check(parts[1] in drawn, "%s can be drawn" % key)
	var red := Color(0.8, 0.1, 0.1)
	var readers := CharacterLooks.outfit({"face": {"item": "reading_glasses", "color": red}})
	check(readers.readers == red and not readers.glasses, "reading glasses are their own half-moon pair, in the picked color")
	var polo := CharacterLooks.outfit({"top": {"item": "byte_right_polo"}})
	check(polo.collar and polo.logo == ArtPalette.BYTERIGHT_BLUE, "the Byte-Right polo has a collar and the company's blue logo")
	check(CharacterLooks.outfit({"feet": {"item": "high_tops"}}).high_tops, "high-tops come up over the ankle")
	var guard := CharacterLooks.outfit({"jacket": {"item": "security", "color": red}})
	check(guard.jacket == red and guard.jacket_closed and guard.jacket_badge is Color, "the security jacket is zipped, takes the picked color, and wears a metal badge")
	var press := CharacterLooks.outfit({"jacket": {"item": "press"}})
	check(press.jacket_closed and press.badge and press.logo == null, "the press jacket is zipped with a press pass clipped on")
	check(CharacterLooks.outfit({"head": {"item": "mercer_cap"}}).headwear == "mercer_cap", "Mercer's cap is a hat of its own")
	var zipped := CharacterRig.build(Node3D.new(), guard)
	var open_jacket := CharacterRig.build(Node3D.new(), CharacterLooks.outfit({"jacket": {"item": "jacket", "color": red}}))
	check(zipped.part_count() <= open_jacket.part_count() + 1, "a zipped jacket and its badge cost at most one piece more than an open jacket")
	zipped.get_parent().free()
	open_jacket.get_parent().free()
	# Tool finishes: gold, Easy SQL and amber draw in their own color, whatever was picked.
	var look := CharacterLooks.outfit({})
	look.tools = {"walkie": {"item": "gold", "color": red}, "notebook": {"item": "easy_sql", "color": red},
		"terminal": {"item": "amber", "color": red}, "flashlight": {"item": "standard", "color": red}}
	check(CharacterLooks.tool_color(look, "walkie") == CharacterLooks.FIXED_COLORS["walkie/gold"], "a gold walkie is gold, not the picked color")
	check(CharacterLooks.tool_color(look, "flashlight") == red, "tintable tools still take the picked color")
	check(CharacterLooks.terminal_skin(look.tools.terminal) == CharacterLooks.FIXED_COLORS["terminal/amber"], "an amber terminal draws in amber")
	check(CharacterLooks.terminal_skin({"item": "phosphor"}) == TerminalScreen.PHOSPHOR and CharacterLooks.terminal_skin(null) == TerminalScreen.PHOSPHOR, "with no pick the terminal stays green")
	check(CharacterLooks.tool_item(look, "notebook") == "easy_sql" and CharacterLooks.tool_item({"tools": {"walkie": {"item": "diamond"}}}, "walkie") == "standard", "an unknown tool item falls back to the standard one")
	var stage := _stage()
	var cam := Camera3D.new()
	stage.add_child(cam)
	var held := HeldItems.attach(cam, look)
	var shell := held.walkie.shell.material_override as StandardMaterial3D
	check(shell.albedo_color == CharacterLooks.FIXED_COLORS["walkie/gold"] and shell.metallic > 0.0, "the held gold walkie has a polished finish")
	var book := HeldNotebook.attach(cam, look)
	var view := NotebookView.new()
	book.set_content(view)
	check(view.cover_art == "easy_sql" and view.cover == CharacterLooks.FIXED_COLORS["notebook/easy_sql"], "the Easy SQL notebook wears the book's teal cover and its art")
	var spiral := HeldNotebook.attach(cam, CharacterLooks.outfit({}))
	var plain_view := NotebookView.new()
	spiral.set_content(plain_view)
	check(plain_view.cover_art == "", "a standard notebook has no printed cover")
	# The cover add-ons go on any cover, in the picked color, and only when picked.
	check(spiral.left_half.get_node_or_null("Sticker") == null and spiral.right_half.get_node_or_null("Clip") == null,
		"a notebook starts with no sticker and no clip")
	look.tools["sticker"] = {"item": "archive_label", "color": red}
	look.tools["clip"] = {"item": "mercer_floppy"}
	var dressed := HeldNotebook.attach(cam, look)
	var label: Node3D = dressed.left_half.get_node_or_null("Sticker")
	var disk: Node3D = dressed.right_half.get_node_or_null("Clip")
	check(label != null and (label.get_child(0) as MeshInstance3D).material_override.albedo_color == red,
		"the archive box label sticks on the Easy SQL cover too, in the picked color")
	check(disk != null and (disk.get_child(0) as MeshInstance3D).material_override.albedo_color == HeldNotebook.DISK
		and dressed.right_half.get_node_or_null("BinderClip") != null, "Mercer's floppy is clipped on, a black disk when no color is picked")
	var cover_top := -INF
	for c in dressed.right_half.get_children():
		if c is MeshInstance3D and c.mesh is BoxMesh and c.name != "Page":
			cover_top = maxf(cover_top, c.position.y + (c.mesh as BoxMesh).size.y / 2.0)
	check(disk != null and disk.position.y + 0.047 > cover_top + 0.01 and disk.position.y - 0.047 < cover_top,
		"the disk's shutter end peeks over the book's top edge, the rest behind the cover")
	check(label != null and label.position.y + 0.015 > cover_top + 0.01 and label.position.z < 0.0,
		"the label sticks up over the top edge like an index tab, from behind the cover")
	# B2's night shift (plan/approvals/l7-text.md): every item draws, in its own finish.
	for key in ["terminal/microfiche", "terminal/greenbar", "terminal/night_shift", "flashlight/night_shift", "walkie/night_shift",
			"notebook/ledger", "sticker/records_tab", "clip/pay_stub", "notebook/haunted_past"]:
		var parts: PackedStringArray = key.split("/")
		check(parts[1] in CharacterLooks.TOOL_ITEMS.get(parts[0], []) and CharacterLooks.FIXED_COLORS.has(key), "%s can be drawn, as a finish of its own" % key)
	var shift := CharacterLooks.outfit({})
	shift.tools = {"walkie": {"item": "night_shift", "color": red}, "flashlight": {"item": "night_shift", "color": red},
		"notebook": {"item": "ledger", "color": red}, "sticker": {"item": "records_tab"}, "clip": {"item": "pay_stub"},
		"terminal": {"item": "night_shift", "color": red}}
	check(CharacterLooks.terminal_skin(shift.tools.terminal) == CharacterLooks.FIXED_COLORS["terminal/night_shift"]
		and CharacterLooks.terminal_skin({"item": "microfiche"}) == CharacterLooks.FIXED_COLORS["terminal/microfiche"]
		and CharacterLooks.terminal_skin({"item": "greenbar"}) == CharacterLooks.FIXED_COLORS["terminal/greenbar"], "the night shift's terminals draw in their own phosphor")
	var shift_held := HeldItems.attach(cam, shift)
	check(shift_held.walkie.get_node_or_null("Band") != null and (shift_held.walkie.shell.material_override as StandardMaterial3D).albedo_color == CharacterLooks.FIXED_COLORS["walkie/night_shift"]
		and (shift_held.flashlight._shell[0].material_override as StandardMaterial3D).albedo_color == CharacterLooks.FIXED_COLORS["flashlight/night_shift"],
		"the night-shift handset wears a band and its slate, the torch their blue, whatever was picked")
	var ledger := HeldNotebook.attach(cam, shift)
	var ledger_view := NotebookView.new()
	ledger.set_content(ledger_view)
	check(ledger_view.cover_art == "ledger" and ledger_view.cover == CharacterLooks.FIXED_COLORS["notebook/ledger"], "the payroll ledger wears its green and its cover art")
	var tab: Node3D = ledger.left_half.get_node_or_null("Sticker")
	var stub: Node3D = ledger.right_half.get_node_or_null("Clip")
	check(tab != null and tab.find_children("*", "Label3D", true, false).any(func(l): return l.text.contains("Oyelaran")), "Ines's records tab is an index tab with her name on it")
	check(stub != null and stub.find_children("*", "Label3D", true, false).any(func(l): return l.text.contains("Lindqvist")) and ledger.right_half.get_node_or_null("BinderClip") != null,
		"Tomas's pay stub is clipped to the back cover")
	var haunted := HeldNotebook.attach(cam, {"tools": {"notebook": {"item": "haunted_past", "color": red}}})
	var haunted_view := NotebookView.new()
	haunted.set_content(haunted_view)
	check(haunted_view.cover_art == "haunted_past" and haunted_view.cover == CharacterLooks.FIXED_COLORS["notebook/haunted_past"], "Haunted Past is a black cover with its own art, whatever was picked")
	stage.free()


func test_rig_budget() -> void:
	var stage := _stage()
	var looks := [CharacterLooks.rourke(), CharacterLooks.vale(), CharacterLooks.mercer(), CharacterLooks.night_guard(), CharacterLooks.maddison(), CharacterLooks.maddison(50)]
	for i in 6:
		looks.append(CharacterLooks.crew(i))
		looks.append(CharacterLooks.crew(i, {"body": 2, "skin": i}))
	var most := 0
	var shadow_parts := 0
	for look in looks:
		var n := Node3D.new()
		stage.add_child(n)
		var rig := CharacterRig.build(n, look)
		most = maxi(most, rig.part_count())
		for mi in rig.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadow_parts += 1
	check(most <= 32, "every character stays within 32 mesh pieces (most: %d)" % most)
	check(shadow_parts <= looks.size() * 12, "only the big body parts cast shadows")
	var one := CharacterRig.build(Node3D.new(), CharacterLooks.crew(0, {"body": 1}))
	var two := CharacterRig.build(Node3D.new(), CharacterLooks.crew(0, {"body": 2}))
	check(two.joints["r_shoulder"].position.x < one.joints["r_shoulder"].position.x and two.joints["r_hip"].position.x > one.joints["r_hip"].position.x, "body type 2 has narrower shoulders and fuller hips than type 1")
	check(CharacterLooks.crew(3, {"skin": 0}).skin == CharacterLooks.SKIN_TONES[0] and CharacterLooks.crew(3, {"skin": 99}).skin == CharacterLooks.SKIN_TONES[-1], "players pick their skin tone, and an out-of-range pick clamps")
	check(CharacterLooks.crew(2) == CharacterLooks.crew(2, {}), "with no picks, a crew look is unchanged")
	one.get_parent().free()
	two.get_parent().free()
	var a := CharacterRig.build(Node3D.new(), CharacterLooks.crew(0))
	var b := CharacterRig.build(Node3D.new(), CharacterLooks.crew(0))
	var ma: MeshInstance3D = a.find_child("Body", true, false)
	var mb: MeshInstance3D = b.find_child("Body", true, false)
	check(ma.mesh == mb.mesh and ma.material_override == mb.material_override, "rigs share meshes and materials")
	a.get_parent().free()
	b.get_parent().free()
	stage.free()


func test_feet() -> void:
	# Augustine 2026-10-30: everyone's feet turned inward and looked small and
	# pointed. Standing, the toes point straight ahead; the bare feet are shod.
	var stage := _stage()
	for look in [{"body": 1}, {"body": 2}, CharacterLooks.outfit(Cosmetics.clean({"crew": "marcus"}, 0))]:
		var n := Node3D.new()
		stage.add_child(n)
		var full: Dictionary = CharacterLooks.base()
		full.merge(look, true)
		var rig := CharacterRig.build(n, full)
		for i in 10:
			rig.animate(0.1)
		var sk: Skeleton3D = rig._skin.skeleton
		var at := func(bone: String) -> Vector3:
			return rig.to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin)
		var turns := []
		for side in ["r", "l"]:
			var toes: Vector3 = (at.call("ball_" + side) - at.call("foot_" + side)) * Vector3(1, 0, 1)
			turns.append(snappedf(rad_to_deg(atan2(toes.x, -toes.z)), 0.1))
		check(absf(turns[0]) < 5.0 and absf(turns[1]) < 5.0, "standing, body %d's toes point straight ahead, not turned in (%s degrees)" % [full.body, turns])
		var bare: Node3D = ArtModels.scene(SkinnedBody.MODELS[2 if int(full.body) == 2 else 1]).instantiate()
		var raw: MeshInstance3D = bare.find_child("Body", true, false)
		var shod: MeshInstance3D = rig.find_child("Body", true, false)
		var foot := func(mesh: Mesh) -> AABB:
			var box := AABB()
			var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var first := true
			for v in verts:
				if v.y < 0.04 and v.x > 0.0:  # the right foot, at the floor
					box = AABB(v, Vector3.ZERO) if first else box.expand(v)
					first = false
			return box
		var was: AABB = foot.call(raw.mesh)
		var now: AABB = foot.call(shod.mesh)
		check(now.size.z > was.size.z * 1.1 and now.size.x > was.size.x * 1.2 and now.position.y > -0.001,
			"body %d wears shoes: longer and wider than the bare foot, the sole on the floor (%.2f x %.2f m, was %.2f x %.2f)" % [full.body, now.size.z, now.size.x, was.size.z, was.size.x])
		bare.free()
	stage.queue_free()


func test_crew_bodies() -> void:
	# v0.8 (Augustine 2026-10-26, plan/crew-attributes.md): each of the twelve
	# playable crew has their own build. Clothes, colours and names stay the player's.
	var slugs := PlayableCrew.slugs()
	var missing := slugs.filter(func(c): return not CharacterLooks.CREW_BODIES.has(c))
	check(missing.is_empty() and CharacterLooks.CREW_BODIES.size() == slugs.size(), "every playable crew member has a build of their own (missing: %s)" % [missing])
	var seen := {}
	var heights := {}
	for c in slugs:
		var b: Dictionary = CharacterLooks.CREW_BODIES[c]
		seen[JSON.stringify([PlayableCrew.info(c).body, b], "", true)] = c
		heights[c] = (1.81 if PlayableCrew.info(c).body == 1 else 1.77) * float(b.height)
	check(seen.size() == slugs.size(), "no two crew members share a build")
	var tall: Array = heights.values().filter(func(h): return h < 1.5 or h > 1.95)
	check(tall.is_empty() and heights.priya < heights.kit and heights.sam == heights.values().max(), "heights stay between 1.5 and 1.95 m: Priya small, Sam the tallest (%s)" % [heights])

	var dressed := func(crew: String, extra := {}) -> Dictionary:
		var choice := {"crew": crew, "top": {"item": "polo", "color": Color.RED}}
		choice.merge(extra, true)
		return CharacterLooks.outfit(Cosmetics.clean(choice, 0))
	var marcus: Dictionary = dressed.call("marcus")
	check(is_equal_approx(marcus.height, CharacterLooks.CREW_BODIES.marcus.height) and marcus.shape.has("belly") and marcus.shirt == Color.RED,
		"picking a crew member gives you their build, still in the colours you picked")
	check(CharacterLooks.outfit({}).shape.is_empty() and is_equal_approx(CharacterLooks.outfit({}).height, 1.0), "a loadout with no crew member is the stock body")

	var stage := _stage()
	var build := func(look: Dictionary) -> CharacterRig:
		var n := Node3D.new()
		stage.add_child(n)
		return CharacterRig.build(n, look)
	var box_of := func(rig: CharacterRig, part: String) -> AABB:
		var mi: MeshInstance3D = rig.find_child(part, true, false)
		return mi.mesh.get_aabb() if mi else AABB()
	# Fully dressed, every build stays in the rig's budgets.
	var worst_tris := 0
	var worst_parts := 0
	var all_on := {"hair": {"item": "long"}, "head": {"item": "cap"}, "jacket": {"item": "coat"}, "face": {"item": "glasses"},
		"ears": {"item": "studs"}, "feet": {"item": "high_tops"}, "belt": {"item": "radio"}}
	for c in slugs:
		var rig: CharacterRig = build.call(dressed.call(c, all_on))
		var tris := 0
		for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
			for k in mi.mesh.get_surface_count():
				var idx = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx else mi.mesh.surface_get_array_len(k)) / 3
		worst_tris = maxi(worst_tris, tris)
		worst_parts = maxi(worst_parts, rig.part_count())
	check(worst_tris <= 10500 and worst_parts <= 32, "every crew member, fully dressed, stays within about 10k triangles and 32 pieces (%d, %d)" % [worst_tris, worst_parts])

	# Builds show: a mover is broader than the kiosk tech; a guard's gut comes
	# forward, and the jacket over it comes with it.
	var sam: CharacterRig = build.call(dressed.call("sam"))
	var priya: CharacterRig = build.call(dressed.call("priya"))
	var wide := func(rig: CharacterRig) -> float:
		return box_of.call(rig, "Body").size.z * rig.scale.x
	check(wide.call(sam) > wide.call(priya) * 1.3 and sam.scale.y > priya.scale.y * 1.15, "Sam is bigger and taller than Priya")
	var plain_look: Dictionary = dressed.call("marcus", {"jacket": {"item": "security"}})
	plain_look.merge({"shape": {}, "build": 1.0}, true)
	var plain: CharacterRig = build.call(plain_look)
	var guard: CharacterRig = build.call(dressed.call("marcus", {"jacket": {"item": "security"}}))
	var gut := -(box_of.call(guard, "Body") as AABB).position.z
	var flat := -(box_of.call(plain, "Body") as AABB).position.z
	var coat := -(box_of.call(guard, "Jacket_closed") as AABB).position.z
	check(gut > flat + 0.03 and coat >= gut, "Marcus's belly comes forward, and his jacket comes with it (%.3f m out, jacket %.3f m)" % [gut - flat, coat - gut])
	var again: CharacterRig = build.call(dressed.call("marcus", {"jacket": {"item": "security"}, "top": {"item": "tee", "color": Color.BLUE}}))
	var ma: MeshInstance3D = guard.find_child("Body", true, false)
	var mb: MeshInstance3D = again.find_child("Body", true, false)
	check(ma.mesh == mb.mesh, "two players on the same crew member share one shaped body, whatever they wear")
	# June's shoulders round forward; her head stays level.
	var june: CharacterRig = build.call(dressed.call("june"))
	var june_flat_look: Dictionary = dressed.call("june")
	june_flat_look.stoop = 0.0
	var june_flat: CharacterRig = build.call(june_flat_look)
	for r in [june, june_flat]:
		for i in 10:
			r.animate(0.1)
	var bone_in := func(rig: CharacterRig, bone: String) -> Vector3:
		var sk: Skeleton3D = rig._skin.skeleton
		return rig.to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone)).origin)
	var ahead: Vector3 = (bone_in.call(june, "ball_r") - bone_in.call(june, "foot_r")) * Vector3(1, 0, 1)  # the way her toes point
	var rounded: float = (bone_in.call(june, "neck_01") - bone_in.call(june_flat, "neck_01")).dot(ahead.normalized())
	check(rounded > 0.03, "June's upper back rounds forward with age (neck %.3f m further forward)" % rounded)
	stage.queue_free()

	# In first person, on any crew member's body, you don't see your own neck.
	var fp_stage := _stage()
	var worst := -INF
	var worst_who := ""
	for c in slugs:
		var you := _FakeFighter.new()
		fp_stage.add_child(you)
		you.add_child(you.head)
		you.head.position.y = 1.68
		var cam := Camera3D.new()
		cam.fov = 78
		you.head.add_child(cam)
		you.camera = cam
		var fp := FirstPersonBody.attach(you, dressed.call(c))
		fp.set_process(false)
		fp.rig.set_process(false)
		for pitch in [0.0, -0.7, -1.3]:
			you.head.rotation.x = pitch
			for i in 40:
				fp._process(1.0 / 60.0)
				fp.rig.animate(1.0 / 60.0)
			var need := fp._neck_needs(fp.position)
			if need > worst:
				worst = need
				worst_who = "%s at %.1f" % [c, pitch]
		you.queue_free()
	check(worst < FirstPersonBody.NECK_CLEAR, "on every crew member's body, looking ahead or down, your own neck stays out of view (worst %.3f m, %s)" % [worst, worst_who])
	fp_stage.queue_free()


func test_kits() -> void:
	var stage := _stage()
	var rail := ArtKit.stair_rail(stage, Vector3.ZERO, Vector3(0, 1.8, 3.0))
	var sign0 := ArtKit.landing_number(stage, Vector3(2, 1.5, 0), 0, 0)
	var sign22 := ArtKit.landing_number(stage, Vector3(3, 1.5, 0), 0, 22)
	var lamp := ArtKit.emergency_light(stage, Vector3(0, 2.4, 0), 0)
	var shapes := 0
	for n in [rail, sign0, sign22, lamp]:
		shapes += n.find_children("*", "CollisionObject3D", true, false).size()
	check(shapes == 0, "stairwell dressing is visual only: nothing for the Watcher's raycasts to hit")
	var numbers := []
	for sgn in [sign0, sign22]:
		for l in sgn.find_children("*", "Label3D", true, false):
			numbers.append(l.text)
	check("G" in numbers and "22" in numbers, "landing numbers match the tower floors (G, 22)")
	check(lamp.get_node_or_null("Lamp") is SpotLight3D and ArtKit.emergency_light(stage, Vector3.ZERO, 0, false).get_node_or_null("Lamp") == null, "a lit emergency light lights the stairs, a dead one doesn't")
	var top_rail: MeshInstance3D = rail.get_child(0)
	check(rail.get_child_count() >= 5 and is_equal_approx(top_rail.position.y, 0.9 + 0.9), "a handrail runs up the flight on posts, 0.9 m over the treads")
	var table := ArtKit.folding_table(stage, Vector3(5, 0, 0))
	var chair := ArtKit.folding_chair(stage, Vector3(5, 0, 1))
	check(table.get_meta("art_prop", false) and chair.get_meta("art_prop", false), "garage tables and chairs are solid props the route checks know about")
	var board := ArtKit.whiteboard(stage, Vector3(7, 1.4, 0), 0, "CLIENTS\n- Halcyon (after hours)")
	var banner := ArtKit.banner(stage, Vector3(7, 2.4, 0), 0)
	check(board.find_children("*", "Label3D", true, false).size() == 1 and "BYTE-RIGHT" in banner.find_children("*", "Label3D", true, false)[0].text, "the whiteboard has writing and the banner names the company")
	check(ArtKit.pizza_box(stage, Vector3(5, 0.76, 0), 0, false, 3).get_child_count() == 3, "shut pizza boxes stack")
	stage.free()


func test_props() -> void:
	var stage := _stage()
	var desk := ArtProps.desk(stage, Vector3.ZERO)
	check(desk is StaticBody3D and desk.get_child_count() > 1, "a desk is solid")
	var rack := ArtProps.server_rack(stage, Vector3(2, 0, 0), 90)
	check(is_equal_approx(rack.rotation_degrees.y, 90.0), "props turn to face the way they're placed")
	var light := ArtProps.troffer(stage, Vector3(0, 3, 0))
	var diffuser: MeshInstance3D = light.get_node("Diffuser")
	ArtMood.apply_to_lights([light], "dark")
	check(not (diffuser.material_override as StandardMaterial3D).emission_enabled, "in the dark mood, light panels stop glowing")
	ArtMood.apply_to_lights([light], "office")
	light.visible = false
	check(not diffuser.is_visible_in_tree(), "a troffer's glow goes dark with its light")
	var f := PropFlashlight.create(stage)
	check(f.light.visible and not f.light.shadow_enabled, "teammates' flashlights skip shadows")
	f.toggle()
	check(not f.light.visible, "the flashlight switches off")
	var w := PropWalkie.create(stage)
	w.set_transmitting(true)
	check((w.led.material_override as StandardMaterial3D).emission_enabled, "the walkie's LED lights while talking")
	stage.free()


## Floor 14's machine room: a line printer, a tape library, an air unit and a
## battery string, each solid with one box, turned the way it's placed, cheap
## to draw, and the tape library's picker at work.
func test_machine_room_props() -> void:
	var stage := _stage()
	var made: Array[StaticBody3D] = [
		ArtProps.line_printer(stage, Vector3(0, 0, 0), 90),
		ArtProps.tape_library(stage, Vector3(3, 0, 0), 90),
		ArtProps.crac_unit(stage, Vector3(6, 0, 0), 90),
		ArtProps.ups_batteries(stage, Vector3(9, 0, 0), 90),
	]
	for body in made:
		var shapes := body.find_children("*", "CollisionShape3D", true, false)
		var meshes := body.find_children("*", "MeshInstance3D", true, false)
		check(shapes.size() == 1 and body.has_meta("art_prop") and is_equal_approx(body.rotation_degrees.y, 90.0),
			"the %s is solid with one box and faces the way it's placed" % body.name)
		check(meshes.size() <= 10, "the %s is at most ten meshes (%d)" % [body.name, meshes.size()])
	var lib: StaticBody3D = made[1]
	var gantry: Node3D = lib.get_node("Gantry")
	var picker: Node3D = gantry.get_node("Picker")
	var start := Vector2(gantry.position.y, picker.position.x)
	for i in 120:
		await t.process_frame
	check(Vector2(gantry.position.y, picker.position.x).distance_to(start) > 0.05, "the tape library's picker moves between the racks")
	check(absf(picker.position.x) <= 0.31 and gantry.position.y > 0.5 and gantry.position.y < 1.7, "and stays inside the cabinet")
	var row := [ArtProps.tape_library(stage, Vector3(3, 0, 2)), ArtProps.tape_library(stage, Vector3(4.3, 0, 2))]
	for i in 90:
		await t.process_frame
	var ys := row.map(func(b): return Vector2(b.get_node("Gantry").position.y, b.get_node("Gantry/Picker").position.x))
	check(ys[0].distance_to(ys[1]) > 0.01, "two libraries side by side don't move in step")
	var still := ArtProps.tape_library(stage, Vector3(12, 0, 0), 0, false)
	var y0: float = still.get_node("Gantry").position.y
	for i in 30:
		await t.process_frame
	check(is_equal_approx(still.get_node("Gantry").position.y, y0), "with the power off, the picker stays put")
	stage.free()


## The pedestal desk floor 22 hides people under: a kneehole at least 0.8 m
## wide, 0.6 m deep and 0.70 m high with nothing solid in it, open to the front,
## and its marker on the floor in the middle of it, facing out.
func test_pedestal_desk() -> void:
	var stage := _stage()
	var desk := ArtProps.desk(stage, Vector3(3, 0, 1), 90.0, 1.5, true)
	await _frames(2)
	var mark: Node3D = desk.get_node_or_null("Kneehole")
	check(desk.name.begins_with("PedestalDesk") and mark != null, "desk(kneehole) builds a pedestal desk with a Kneehole marker")
	var local := desk.to_local(mark.global_position)
	check(absf(mark.global_position.y) < 0.001 and absf(local.x) < 0.001 and is_equal_approx(mark.global_rotation_degrees.y, 90.0), "the marker is on the floor, mid-desk, facing the way the desk does")
	var space := desk.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.79, 0.69, 0.6)
	q.shape = box
	q.transform = Transform3D(desk.global_basis, mark.global_position + Vector3(0, 0.355, 0))
	check(space.intersect_shape(q).is_empty(), "nothing solid in the kneehole (0.79 x 0.69 x 0.6 m)")
	q.transform = Transform3D(desk.global_basis, mark.global_position + desk.global_basis.z * -0.45 + Vector3(0, 0.355, 0))
	check(space.intersect_shape(q).is_empty(), "and it's open to the front, where you crawl in")
	q.transform = Transform3D(desk.global_basis, mark.global_position + Vector3(0, 0.75, 0))
	check(not space.intersect_shape(q).is_empty(), "but the top is solid")
	var meshes := desk.find_children("*", "MeshInstance3D", true, false).size()
	check(meshes <= 3, "a pedestal desk is %d meshes" % meshes)
	stage.free()


## Floor 22's props: each solid, facing the way it's placed, a handful of
## meshes; the ones that can be switched off stop glowing when they are.
func test_lab_props() -> void:
	var stage := _stage()
	var made: Array[StaticBody3D] = [
		ArtProps.lab_bench(stage, Vector3(0, 0, 0), 90),
		ArtProps.fume_hood(stage, Vector3(3, 0, 0), 90),
		ArtProps.biosafety_cabinet(stage, Vector3(6, 0, 0), 90),
		ArtProps.upright_freezer(stage, Vector3(9, 0, 0), 90),
		ArtProps.autoclave(stage, Vector3(12, 0, 0), 90),
		ArtProps.vcr_rack(stage, Vector3(15, 0, 0), 90, 8),
		ArtProps.badge_camera(stage, Vector3(18, 0, 0), 90),
		ArtProps.dispatch_console(stage, Vector3(21, 0, 0), 90),
	]
	for body in made:
		var meshes := body.find_children("*", "MeshInstance3D", true, false)
		check(body.find_children("*", "CollisionShape3D", true, false).size() >= 1 and body.has_meta("art_prop") and is_equal_approx(body.rotation_degrees.y, 90.0),
			"the %s is solid and faces the way it's placed" % body.name)
		check(meshes.size() <= 10, "the %s is at most ten meshes (%d)" % [body.name, meshes.size()])
	var glowing := func(n: Node) -> int:
		return n.find_children("*", "MeshInstance3D", true, false).filter(func(mi):
			var mat := (mi as MeshInstance3D).material_override as StandardMaterial3D
			return mat != null and mat.emission_enabled and mat.emission_energy_multiplier > 0.0).size()
	var off: Array[Node] = [ArtProps.fume_hood(stage, Vector3(0, 0, 4), 0, false), ArtProps.biosafety_cabinet(stage, Vector3(3, 0, 4), 0, false),
		ArtProps.upright_freezer(stage, Vector3(6, 0, 4), 0, false), ArtProps.autoclave(stage, Vector3(9, 0, 4), 0, false),
		ArtProps.vcr_rack(stage, Vector3(12, 0, 4), 0, 6, false), ArtProps.dispatch_console(stage, Vector3(15, 0, 4), 0, 2.4, false)]
	check(glowing.call(made[4]) > 0 and glowing.call(made[5]) > 0, "switched on, the autoclave's and the recorders' displays glow")
	var lit := off.filter(func(n): return glowing.call(n) > (1 if n.name.begins_with("FumeHood") else 0))
	check(lit.is_empty(), "switched off, nothing glows but an offline hood's red alarm (%s)" % ", ".join(lit.map(func(n): return n.name)))
	var lam := ArtProps.laminator(stage, Vector3(0, 0.76, 8), 0)
	check(lam.find_children("*", "CollisionShape3D", true, false).is_empty() and absf(lam.position.y - 0.76) < 0.001, "the laminator sits on a desk top and isn't solid")
	stage.free()


## The Watcher breaking out (WatcherLook): each burst makes it stutter for a
## moment and leave a pale copy behind, then it stands as it was. It never
## writes what co-op syncs (its transform, Body:rotation, the arm pivots'
## rotation) or its collision shape, so every machine can play it.
func test_watcher_look() -> void:
	var stage := _stage()
	var w := Watcher.new()
	w.position = Vector3(2, 0, 3)
	stage.add_child(w)
	var look := WatcherLook.attach(w)
	await _frames(2)
	w.set_physics_process(false)  # no floor here: keep its own hunting out of the way
	check(WatcherLook.attach(w) == look and w.get_node_or_null("Body/Shell") != null and w.get_node_or_null("Body/ArmL/Twitch") != null,
		"attached once, it puts a Shell under Body and a Twitch under each arm")
	var meshes_before := w.find_children("*", "MeshInstance3D", true, false).size()
	var body: Node3D = w.get_node("Body")
	var shape: CollisionShape3D = w.find_children("*", "CollisionShape3D", false, false)[0]
	var synced := [w.transform, body.rotation, (w.get_node("Body/ArmL") as Node3D).rotation, (w.get_node("Body/ArmR") as Node3D).rotation, shape.transform]
	w.burst.emit(1.0)
	var moved := false
	var ghost := false
	for i in 6:
		await t.process_frame
		moved = moved or body.position.length() > 0.001 or not (w.get_node("Body/Shell") as Node3D).scale.is_equal_approx(Vector3.ONE)
		ghost = ghost or stage.get_node_or_null("WatcherGhost") != null
	check(moved and look.is_stuttering(), "a burst makes it stutter")
	check(ghost, "and leaves a pale copy of it behind")
	var now := [w.transform, body.rotation, (w.get_node("Body/ArmL") as Node3D).rotation, (w.get_node("Body/ArmR") as Node3D).rotation, shape.transform]
	check(now == synced, "without touching what co-op syncs, or its collision shape")
	var until := Time.get_ticks_msec() + int((WatcherLook.LONG + WatcherLook.GHOST_FADE + 0.3) * 1000.0)
	while Time.get_ticks_msec() < until:  # frames run as fast as they can here: wait real time
		await t.process_frame
	await t.process_frame  # the ghost's queue_free
	check(not look.is_stuttering() and body.position == Vector3.ZERO and (w.get_node("Body/Shell") as Node3D).scale == Vector3.ONE
		and stage.get_node_or_null("WatcherGhost") == null and w.find_children("*", "MeshInstance3D", true, false).size() == meshes_before,
		"then it stands as it was, and the copy is gone")
	stage.free()


func test_stair_scare() -> void:
	# Floor 10's staged scare on landing 14 (plan/floor-10/passages-v2.md): eyes, then an axe.
	var holder := Node3D.new()
	t.root.add_child(holder)
	var at := Vector3(-1.35, 0.0, -1.6)
	var axe := StairScare.play(holder, at)
	await t.process_frame
	var eyes := holder.get_node_or_null("StairEyes") as Node3D
	var solid := func(n: Node) -> bool: return not n.find_children("*", "CollisionObject3D", true, false).is_empty() or not n.find_children("*", "CollisionShape3D", true, false).is_empty()
	check(eyes != null and eyes.global_position.y > at.y + 3.0 and not axe.visible and axe.get_parent() == holder,
		"the eyes show first, up in the flight above, and the axe isn't there yet")
	check(not solid.call(eyes) and not solid.call(axe), "nothing in the scare is solid")
	var until := Time.get_ticks_msec() + int((StairScare.BITE_AT + StairScare.QUIVER + 0.3) * 1000.0)
	while Time.get_ticks_msec() < until:  # tweens run on real time; headless frames run fast
		await t.process_frame
	var edge := axe.to_global(Vector3.ZERO)
	var grip := axe.to_global(Vector3(0, 0.15, StairScare.HANDLE))
	var toward := StairScare.default_eyes(at) - at
	var lean := Vector2(grip.x - edge.x, grip.z - edge.z).normalized().dot(Vector2(toward.x, toward.z).normalized())
	check(not is_instance_valid(eyes) and axe.visible and edge.distance_to(at) < 0.05 and edge.y < at.y - 0.02 and grip.y > at.y + 0.3 and lean > 0.95,
		"then the eyes are gone and the axe stays stuck where the recorder lay, blade in, its handle back toward the dark (edge %s, grip %s)" % [edge, grip])
	holder.free()


func test_held_items() -> void:
	var stage := _stage()
	var cam := Camera3D.new()
	stage.add_child(cam)
	var held := HeldItems.attach(cam, CharacterLooks.crew(1))
	check(held.flashlight.light.shadow_enabled, "your own flashlight casts shadows")
	held.raise_walkie(true)
	for i in 30:
		await t.process_frame
	check(held.left_hand.visible and held.left_hand.position.y > -0.2, "the walkie comes up while you talk")
	held.raise_walkie(false)
	for i in 30:
		await t.process_frame
	check(not held.left_hand.visible, "and goes back down after")
	stage.free()


func test_gallery() -> void:
	var g: Node3D = load("res://scenes/art_gallery.tscn").instantiate()
	t.root.add_child(g)
	await _frames(5)
	check(g.rigs.size() == 11, "the art gallery shows the whole cast")
	g.set_mood("lockdown")
	check(is_equal_approx(g.vhs.intensity, ArtMood.get_mood("lockdown").vhs), "gallery moods drive the VHS overlay")
	g.vhs.intensity = 0.0
	check(not g.vhs.rect.visible, "a VHS intensity of 0 turns the overlay off entirely")
	g.free()


## Every prop the dressing added, as world-space boxes.
## The shapes among `shapes` that something can bump into or see through: a
## dressing chair's Seat or a drawer stays to aim at and press, on the aim layer
## only (ArtDress.visual_only), which no body or sight line meets.
func _solid(shapes: Array) -> Array:
	var aim_only := 1 << (VentGrille.AIM_LAYER - 1)
	return shapes.filter(func(c): return not (c.get_parent() is Interactable and (c.get_parent() as CollisionObject3D).collision_layer == aim_only))


func _prop_boxes(level: Node) -> Array[AABB]:
	var out: Array[AABB] = []
	for body in level.geo.get_children():
		if not body.has_meta("art_prop"):
			continue
		for c in body.get_children():
			if c is CollisionShape3D:
				var size: Vector3 = (c.shape as BoxShape3D).size
				var xf: Transform3D = c.global_transform
				out.append(xf * AABB(-size / 2.0, size))
	return out


## Points (level-local) that must stay clear of props, with room to stand.
func _blocked(level: Node, boxes: Array[AABB], points: Array) -> Array:
	var hits := []
	for p in points:
		var gp: Vector3 = level.to_global(p)
		var probe := AABB(gp - Vector3(0.45, 0, 0.45), Vector3(0.9, 1.6, 0.9))
		for b in boxes:
			if b.intersects(probe):
				hits.append(p)
				break
	return hits


func test_dressed_level_0() -> void:
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var unexplained := ArtDress.unexplained_dark(level, DressLevel0.dark_check())
	check(unexplained.is_empty(), "Level 0: every dark patch has a cause you can see, a dead fitting (%s)" % str(unexplained.slice(0, 6)))
	var boxes := _prop_boxes(level)
	check(boxes.size() >= 10, "Level 0 is furnished (%d solid props)" % boxes.size())
	var van_at: Vector3 = level.VAN_AT
	var tables_z: float = (GroundFloor.CAFE_TABLES_Z[0] + GroundFloor.CAFE_TABLES_Z[1]) / 2.0
	var keep_clear := [
		level.ROURKE_OUTSIDE, level.DESK_SPOT, Vector3(GroundFloor.SHUTTER_AT.x - 0.8, 0, GroundFloor.HALL_Z), Vector3(GroundFloor.FRONT_AT.x, 0, GroundFloor.LOBBY.end.y - 1.4),  # Rourke's stops, respawn
		GroundFloor.by_desk(1.5, 0.8), GroundFloor.by_desk(-1.5, 0.8),  # in front of the terminal and visitor log
		Vector3(GroundFloor.CHARGER_TABLE.x, 0, GroundFloor.CHARGER_TABLE.z + 0.8), GroundFloor.by_desk(0, -1.2),  # walkies, and landing over the desk
		Vector3(GroundFloor.LOBBY.position.x + 0.6, 0, GroundFloor.VENT_Z), Vector3(GroundFloor.CLOSET.end.x - 0.6, 0, GroundFloor.VENT_Z), GroundFloor.at(GroundFloor.CLOSET, 1.4, 0, 3.5),  # vent mouth, closet side, the tape
		van_at + Vector3(-2.3, 0, -1.8), van_at + Vector3(2.3, 0, -1.8), van_at + Vector3(2.3, 0, -1.1), van_at + Vector3(2.3, 0, 1.3), GroundFloor.FRONT_AT + Vector3(0, -1.3, 4.55),  # out of the van (front doors, side door), to the doors
		level.ROUND_THE_DESK[2], level.TO_CAFETERIA[3], level.TO_IT_CLOSET[3], level.TO_CAFETERIA[4],  # Rourke's walks along the back corridor
		level.TO_CAFETERIA[5], level.TO_CAFETERIA[6], level.TO_CAFETERIA[6] + GroundFloor.VENDING_NEXT,  # to the vending machines
		level.TO_IT_CLOSET[4], Vector3(GroundFloor.IT_HATCH.x, 0, GroundFloor.IT_HATCH.z),  # into the IT closet, under the ceiling panel
		GroundFloor.at(GroundFloor.MENS, 1.5, 0, 2.8), GroundFloor.at(GroundFloor.WOMENS, 1.5, 0, 1.1),  # into the restroom stalls
		Vector3(-2.0, 0, tables_z), Vector3(2.0, 0, tables_z),  # between the cafeteria tables
		GroundFloor.mid(GroundFloor.DARK), GroundFloor.at(GroundFloor.PASSAGE, 1.0, 0, 4.5),  # the dark corridor
		level.HOLD_DOOR_AT, Vector3(GroundFloor.LIFT_AT.x - 1.5, 0, GroundFloor.LIFT_AT.z),  # holding the elevator, the car's doors
	]
	var blocked := _blocked(level, boxes, keep_clear)
	check(blocked.is_empty(), "props keep Level 0's routes and puzzles clear %s" % [blocked])
	# A room's floor is one slab, or pieces round its floor grilles' openings: all of them.
	var lobby_floor: Array = []
	var corridor_floor: Array = []
	var bare_tables := 0
	for b in level.geo.get_children():
		if b.name.begins_with("Floor") and GroundFloor.LOBBY.has_point(Vector2(b.position.x, b.position.z)):
			lobby_floor.append(b)
		if b.name.begins_with("Floor") and GroundFloor.CORRIDOR.has_point(Vector2(b.position.x, b.position.z)):
			corridor_floor.append(b)
		if b.name.begins_with("CafTable") and b.get_node_or_null("TableLook") == null:
			bare_tables += 1
	check(not lobby_floor.is_empty() and lobby_floor.all(func(b): return b.get_child(0).material_override == ArtPalette.surface("carpet")), "the lobby floor is carpeted")
	check(not corridor_floor.is_empty() and corridor_floor.all(func(b): return b.get_child(0).material_override != Greybox.mat(Color(0.3, 0.31, 0.3))), "the north corridor's floor is dressed too, not just the first room's")
	check(bare_tables == 0, "every cafeteria table has a top and legs")
	var look: NpcLook = level.rourke.get_node_or_null("Look")
	check(look != null and not level.rourke._body.visible, "Rourke wears his character model")
	check(look.pick_action() == "idle", "Rourke stands at ease before the turn")
	var lit := 0
	for l in level.lights["lobby"]:
		if l.get_node_or_null("PanelLink"):
			lit += 1
	check(lit == level.lights["lobby"].size(), "every lobby light panel follows its light")
	_check_polish(level, "Level 0")
	var van: Node3D = level.get_node("Dressing/Van")
	check(van.find_children("Seat*", "Node3D", false, false).size() == 3, "the van has two front seats and a rear bench")
	check(van.find_child("SteeringWheel", true, false) != null, "and a steering wheel")
	var round := 0
	for w in DressVan.wheels(level.geo, level.VAN_AT):
		round += 1 if not (w.get_child(0) as MeshInstance3D).visible else 0
	check(round == 4, "the van's wheels are round, not greybox blocks")
	for seat in level.van_seats:
		check((seat.buckle as Node3D).visible, "seat-belt buckles stay visible to ready up")
		break
	level.rourke._body.position.y = -0.45  # ducking under the hall's cable tray
	look._process(0.016)
	check(look.rig.stance_height < 1.4, "Rourke's model crouches when he ducks")
	_check_skyline(level, "level_0")
	_check_chairs_sittable(level, "Level 0")
	level.free()


func test_dressed_level_1() -> void:
	t.root.get_node("Game").new_run(7)
	var level = load("res://scenes/level_1.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var unexplained := ArtDress.unexplained_dark(level, DressLevel1.dark_check())
	check(unexplained.is_empty(), "Level 1: every dark patch has a cause you can see, a dead fitting (%s)" % str(unexplained.slice(0, 6)))
	var break_dead := 0
	for c in t.get_nodes_in_group("dark_cause"):
		var at: Vector3 = ArtDress._in(level.get_node("Dressing"), c)
		if level.is_ancestor_of(c) and DressLevel1.zones().break_room.has_point(Vector3(at.x, 1.0, at.z)):
			break_dead += 1
	check(break_dead > 0, "the break room's dark end has a fitting with a dead tube")
	var facing_table := 0
	var chairs := 0
	for b in level.geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("CafeChair") and DressLevel1.zones().break_room.has_point(b.position + Vector3(0, 0.5, 0)):
			chairs += 1
			var sf14 = load("res://scripts/world/server_floor.gd")
			var table: Vector3 = sf14.at("break_table")
			if b.position.distance_to(sf14.at("break_table_2")) < b.position.distance_to(table):
				table = sf14.at("break_table_2")
			var to_table: Vector3 = table - b.position
			if (-b.transform.basis.z).dot(to_table.normalized()) > 0.5:
				facing_table += 1
	check(chairs == 8 and facing_table == 7, "break room chairs face their tables, one pushed back askew (%d of %d)" % [facing_table, chairs])
	var sf = load("res://scripts/world/server_floor.gd")  # ServerFloor: floor 14's rooms and named places
	var flat := func(v: Vector3) -> Vector3: return Vector3(v.x, 0, v.z)
	var keep_clear := [sf.at("arrival_lift") + Vector3(0, 0, -0.4), sf.ROURKE_AISLE + Vector3(0, 0, 1), sf.at("terminal_desk") + Vector3(0, 0, -1),
		sf.door("SRA-EXIT") + Vector3(0, 0, 1), sf.door("SRA-ENTRY") + Vector3(0, 0, 1.5)]
	keep_clear.append_array([
		sf.ROURKE_AT_DESK, sf.mid(sf.NORTH_CORRIDOR), sf.at("lift_1") + Vector3(0, 0, 0.6),  # Rourke's lead-in, the way to the elevator
		sf.door("NOC") + Vector3(0, 0, -0.6), flat.call(sf.at("shift_log")) + Vector3(0, 0, 1),  # into the NOC, reading its shift log
		Vector3(sf.door("CABLE-VAULT").x, 0, sf.mid(sf.CABLE_VAULT).z), flat.call(sf.at("cable_coils")) + Vector3(0, 0, 0.9),  # through the cable vault, to the spare coil
		Vector3(sf.door("BREAK").x, 0, sf.mid(sf.BREAK_ROOM).z), flat.call(sf.at("coffee_fund")) + Vector3(-0.7, 0, 0),  # through the break room, to the coffee-fund note
		sf.door("SRC") + Vector3(0, 0, -1), flat.call(sf.at("syslog")) + Vector3(0, 0, 0.7),  # into Server Room C, to the syslog printout
		sf.door("SRB") + Vector3(0, 0, -0.6), sf.mid(sf.SERVER_ROOM_B) + Vector3(0, 0, 0.5),  # Server Room B's door and aisle
	])
	for z in sf.BANK_ROWS:
		for side in [-1, 1]:
			keep_clear.append(Vector3(sf.BANK_AISLE_X + side * 1.3, 0, z))  # in front of every reset panel
	var blocked := _blocked(level, _prop_boxes(level), keep_clear)
	check(blocked.is_empty(), "props keep Server Room A's aisles, panels and terminal clear %s" % [blocked])
	var light: OmniLight3D = level.lights["room"][0]
	var panel: MeshInstance3D = light.get_node("PanelLink").panel
	level.set_all_lights_color(Color(1.0, 0.18, 0.12))
	light.get_node("PanelLink").refresh()
	var m := panel.material_override as StandardMaterial3D
	check(m.emission_enabled and m.emission.r > 0.9 and m.emission.g < 0.3, "light panels turn red with the lockdown")
	light.visible = false
	light.get_node("PanelLink").refresh()
	check(not (panel.material_override as StandardMaterial3D).emission_enabled, "a light switched off in the lights table goes dark")
	var look: NpcLook = level.rourke.get_node("Look")
	level.rourke.state = Rourke.State.CHASE
	level.rourke._go_down()
	check(look.pick_action() == "down", "Rourke's model falls when he goes down")
	level.rourke.state = Rourke.State.TIED
	check(look.pick_action() == "tied", "and shows him tied up")
	_check_polish(level, "Level 1")
	_check_skyline(level, "level_1")
	_check_chairs_sittable(level, "Level 1")
	level.free()


func test_dressed_level_2() -> void:
	t.root.get_node("Game").new_run(5)
	var level = load("res://scenes/level_2.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var unexplained := ArtDress.unexplained_dark(level, DressLevel2.DARK_CHECK)
	check(unexplained.is_empty(), "Level 2: every dark patch has a cause you can see, a dead fitting (%s)" % str(unexplained.slice(0, 6)))
	var dressing: Node = level.get_node("Dressing")
	check(dressing.get_child_count() > 20, "the security floor is furnished")
	check(_prop_boxes(level).is_empty() and _solid(dressing.find_children("*", "CollisionShape3D", true, false)).is_empty(),
		"nothing the security floor's dressing adds collides: the Watcher's sight lines and paths are unchanged")
	var chair: Node = level.geo.get_node("NightDeskChair")
	check(not (chair.get_child(0) as MeshInstance3D).visible and chair.find_children("*", "CollisionShape3D", false, false).size() == 1,
		"the night desk's chair block shows a chair, and still collides as before")
	var lab_wall: MeshInstance3D = null
	for b in level.geo.get_children():
		if b.name.begins_with("Wall_") and Level2Floor.LAB_BOX.has_point(b.position) and DressLevel2.LAB.has_point(b.position):
			lab_wall = b.get_child(0)
			break
	check(lab_wall != null and (lab_wall.material_override as StandardMaterial3D).albedo_color.b > 0.9, "Secure Lab B is clean and white")
	check(level.lab.rourke.get_node_or_null("Look") != null, "Rourke wears his character model on the security floor too")
	_check_polish(level, "Level 2")
	_check_skyline(level, "level_2")
	level.free()


## Floor 18, the Records Archive: dressed without moving anything the Shredder,
## the climbs or the puzzles depend on.
func test_dressed_level_3() -> void:
	t.root.get_node("Game").new_run(5)
	var level = load("res://scenes/level_3.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var unexplained := ArtDress.unexplained_dark(level, DressLevel3.DARK_CHECK)
	check(unexplained.is_empty(), "Level 3: every dark patch has a cause you can see, a dead fitting (%s)" % str(unexplained.slice(0, 6)))
	var dressing: Node = level.get_node("Dressing")
	check(dressing.get_child_count() > 40, "the records archive is furnished")
	var shapes: Array = dressing.find_children("*", "CollisionShape3D", true, false)
	for unit in level.shelving.values().reduce(func(a, b): return a + b, []):
		for look in unit.find_children("Look", "MeshInstance3D", false, false):
			shapes.append_array(look.find_children("*", "CollisionShape3D", true, false))
	check(_prop_boxes(level).is_empty() and _solid(shapes).is_empty(),
		"nothing the archive's dressing adds collides: the Shredder's paths and reach are unchanged")
	var kept := []
	for block in ["Shredder", "Conveyor", "Bin", "PaperBale", "FicheDesk", "FicheReader", "Generator", "Battery", "Cot", "MercerDesk", "RecordsCart", "SupplyShelf", "Climbable"]:
		for b in level.geo.get_children():
			if b is StaticBody3D and String(b.name).begins_with(block):
				var shown: Array = b.get_children().filter(func(c): return c is MeshInstance3D and c.visible)
				if shown.is_empty() and b.find_children("*", "CollisionShape3D", false, false).size() == 1:
					kept.append(block)
				break
	check(kept.size() == 13, "every block the dressing draws over still collides as before (%s)" % [kept])
	# The stacks: one mesh per unit, the placeholder pieces gone, still climbable at both ends.
	var units: Array = dressing.find_children("StackUnit*", "MeshInstance3D", false, false)
	var leftovers: Array = level.geo.get_children().filter(func(c): return c is MeshInstance3D and DressLevel3.STACKS.has_point(c.position) and c.position.y < 3.7)
	check(units.size() == 10 and leftovers.is_empty(), "the ten stack ranges are ten meshes, boxes and all (%d left over)" % leftovers.size())
	var climbs: Array = level.find_children("*", "MovementVolume", true, false).filter(func(v): return v.kind == MovementVolume.Kind.CLIMB)
	check(climbs.size() == 20 and level.stack_units.all(func(u): return u.find_children("*", "CollisionShape3D", false, false).size() == 1),
		"the shelf units still stand solid and climbable at both ends")
	# The rolling shelving carries its look with it when cranked.
	var looks := 0
	for room in level.shelving:
		for unit in level.shelving[room]:
			if unit.get_node_or_null("Look"):
				looks += 1
	check(looks == 18, "every rolling unit wears its shelving and rolls with it (%d of 18)" % looks)
	_check_polish(level, "Level 3")
	level.free()


## Floor 10, the Power Plant: dressed without moving anything the Custodian, the
## gantry or the puzzles depend on; the Custodian itself in its own look.
func test_dressed_level_4() -> void:
	t.root.get_node("Game").new_run(5)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	check(level.GANTRY_Z == DressLevel4.GANTRY_Z and level.GANTRY_HIGH == DressLevel4.GANTRY_HIGH and level.CUSTODIAN_HOME == DressLevel4.CUSTODIAN_HOME
		and level.CTRL_DOOR_AT.x == DressLevel4.CTRL_DOOR_X and level.BAY_DOOR_AT.x == DressLevel4.BAY_DOOR_X and level.G_FRONT_AT == DressLevel4.G_FRONT_AT,
		"the plant's dressing knows where the level put the gantry, the doors and the Custodian's bay")
	var unexplained := ArtDress.unexplained_dark(level, DressLevel4.DARK_CHECK)
	check(unexplained.is_empty(), "Level 4: every dark patch has a cause you can see, a dead fitting (%s)" % str(unexplained.slice(0, 6)))
	var dressing: Node = level.get_node("Dressing")
	check(dressing.get_child_count() > 20, "the power plant is furnished")
	var gantry_look: Node = level.gantry.get_node_or_null("Look")
	var robot: Node = level.custodian
	var shapes: Array = dressing.find_children("*", "CollisionShape3D", true, false)
	for look in [gantry_look, robot.get_node_or_null("Body/Shell")]:
		if look:
			shapes.append_array(look.find_children("*", "CollisionShape3D", true, false))
	check(_prop_boxes(level).is_empty() and _solid(shapes).is_empty(),
		"nothing the plant's dressing adds collides: the Custodian's paths and the gantry's ride are unchanged")
	var kept := []
	for block in ["Transformer", "CableTray", "MaintDesk", "PanelBack", "Breaker", "GantryRail", "LiftController", "Corkboard", "Cradle", "Charger", "BayDesk", "NightGuard"]:
		for b in level.geo.get_children():
			if b is StaticBody3D and String(b.name).begins_with(block):
				var shown: Array = b.get_children().filter(func(c): return c is MeshInstance3D and c.visible)
				if shown.is_empty() and b.find_children("*", "CollisionShape3D", false, false).size() == 1:
					kept.append(block)
				break
	check(kept.size() == 12, "every block the dressing draws over still collides as before (%s)" % [kept])
	var lamps_shown: Array = level.lamps.values().filter(func(l): return l.visible)
	check(lamps_shown.size() == level.lamps.size(), "the breaker lamps still show which breakers are on")
	check(gantry_look != null and level.gantry.get_children().filter(func(c): return c is MeshInstance3D and c != gantry_look and c.visible).is_empty(),
		"the gantry wears its deck and rails, and carries them as it travels")
	# The Custodian: its shell in place of the boxes, arms that still pose, a lamp that still says it's on.
	var body: Node3D = robot.get("_body")
	var lamp: MeshInstance3D = robot.get("_lamp")
	var boxes: Array = body.get_children().filter(func(c): return c is MeshInstance3D and c != lamp and c.name != "Shell" and c.visible)
	check(body.get_node_or_null("Shell") != null and boxes.is_empty(), "the Custodian wears its own look in place of the greybox")
	check(body.get_node("ArmL/Arm") != null and body.get_node("ArmR/Arm") != null, "its arms are hydraulic arms on the pivots that pose them")
	robot.set_powered(false)
	var dark_when_off := not lamp.visible
	robot.set_powered(true)
	check(dark_when_off and lamp.visible, "its visor lights when it has power and goes dark without")
	var guard: Node = dressing.find_child("NightGuard", true, false)
	check(guard != null and guard.find_children("*", "Skeleton3D", true, false).size() + guard.find_children("*", "MeshInstance3D", true, false).size() > 0,
		"the night guard lies where the bay's greybox had him, as a person")
	_check_polish(level, "Level 4")
	level.free()


func test_prop_models() -> void:
	var bad := []
	for id in ArtModels.FREE:
		if not String(id).begins_with("prop/"):
			continue
		var mesh := ArtModels.load_resource(id) as Mesh
		if mesh == null or mesh.get_surface_count() != 1:
			bad.append(id)
			continue
		var arrays := mesh.surface_get_arrays(0)
		var tris: int = (arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] else arrays[Mesh.ARRAY_VERTEX].size()) / 3
		var top := mesh.get_aabb()
		if arrays[Mesh.ARRAY_COLOR] == null or tris > 1500 or absf(top.position.y) > 0.01 or FileAccess.get_file_as_bytes(ArtModels.path(id)).size() > 64 * 1024:
			bad.append(id)
	check(bad.is_empty(), "every pack prop is one small vertex-coloured mesh standing on the floor (not: %s)" % [bad])


## Halcyon Tower: every wing sees the sky and the campus at its own storey's height,
## and nothing outside collides or shows through into a wing next door.
## The quality pass: ceiling lights cast soft shadows up close and drop them with
## distance, fittings glow through louvres, and the room gets AO and reflections.
func test_dressed_home_base() -> void:
	var level = load("res://scenes/home_base.tscn").instantiate()
	t.root.add_child(level)
	await _frames(10)
	var boxes := _prop_boxes(level)
	check(boxes.size() >= 5, "the garage is furnished (%d solid props)" % boxes.size())
	var blocked := _blocked(level, boxes, DressHomeBase.KEEP_CLEAR)
	check(blocked.is_empty(), "props keep the garage's walk from the door to the fax, the back corner, the bench and the van clear %s" % [blocked])
	var walk := []
	var m: Dictionary = HomeBase.MADDISON_MARKS
	var legs := []
	for pair in [["door", "board"], ["board", "side"], ["side", "board"], ["board", "van"]]:  # the opening's walks
		var a: Vector3 = m[pair[0]][0]
		for b in level.maddison_route(a, m[pair[1]][0]):
			legs.append([a, b])
			a = b
	for leg in legs:
		var steps := ceili(leg[0].distance_to(leg[1]) / 0.5)
		for i in steps + 1:
			walk.append(leg[0].lerp(leg[1], float(i) / steps))
	var in_her_way := _blocked(level, boxes, walk)
	check(in_her_way.is_empty(), "props keep Maddison's walk between her marks clear %s" % [in_her_way])
	var cover: Node = level.bench_book.get_node_or_null("EasySQL")
	check(cover != null, "the bench copy of Easy SQL wears the real cover")
	var reach := 0.0
	for id in level.lights:
		for l in level.lights[id]:
			reach = maxf(reach, l.omni_range - l.global_position.distance_to(level.book_bag.global_position))
	check(reach > 1.5, "the back corner is well lit too")
	var banners: Array = level.find_children("Banner*", "Node3D", true, false)
	check(banners.size() == 1, "one Byte-Right banner hangs on the wall")
	var shadowed := true
	for id in level.lights:
		for l in level.lights[id]:
			shadowed = shadowed and l.shadow_enabled and l.get_node_or_null("Hang/Bulb") != null
	check(shadowed and level.environment.ssao_enabled, "the garage hangs bare bulbs that cast shadows, with the floors' polish")
	var chairs: Array = level.find_children("FoldingChair*", "StaticBody3D", true, false)
	var seated := 0
	for chair in chairs:
		for seat in level.find_children("*", "Seat", true, false):
			var off: Vector3 = seat.global_position - chair.global_position
			if Vector2(off.x, off.z).length() < 0.05 and absf(off.y - ArtKit.CHAIR_SEAT) < 0.02 and absf(angle_difference(seat.global_rotation.y, chair.global_rotation.y)) < 0.01:
				seated += 1
	check(chairs.size() >= 3 and seated == chairs.size(), "every garage folding chair can be sat on, facing the way it faces (%d of %d)" % [seated, chairs.size()])
	# Augustine's garage playtest: a real fax machine, and the same van as at Halcyon.
	var fax: Node3D = level.fax
	check(fax.find_child("FaxMachine", false, false) != null and fax.get_children().all(func(c): return not (c is MeshInstance3D) or not c.visible)
		and fax.find_children("*", "CollisionShape3D", false, false).size() == 1, "the fax is a fax machine, not a box, and still takes the press")
	var van: Node3D = ArtDress.dressing_root(level).get_node_or_null("Van")
	check(van != null and van.find_children("*", "MeshInstance3D", true, false).filter(func(mi): return mi.mesh is CylinderMesh).size() == 8,
		"the garage's van is dressed like the van at Halcyon, wheels and all")
	# Home base's ask: the briefing corner and the garage front, dressed.
	var dressing := ArtDress.dressing_root(level)
	var plain := ["Couch", "CouchBack", "Counter", "Stool3", "Stool4", "Stool5"].filter(func(n):
		return level.geo.get_node(n).get_children().any(func(c): return c is MeshInstance3D and c.visible))
	check(plain.is_empty() and dressing.get_node_or_null("Sofa") != null and dressing.get_node_or_null("KitchenCounter") != null,
		"the briefing corner is a real couch and a counter run, not blocks %s" % [plain])
	var stools: Array = dressing.find_children("BarStool*", "Node3D", false, false)
	var under := 0
	for i in range(3, 6):
		var seat: Node3D = level.crew_seats[i]
		for stool in stools:
			var off: Vector3 = seat.global_position - stool.global_position
			if Vector2(off.x, off.z).length() < 0.05 and absf(off.y - HomeBase.CREW_SEATS[i].y) < 0.02:
				under += 1
	check(stools.size() == 3 and under == 3, "a diner stool stands under each counter seat, its top where you sit (%d of 3)" % under)
	var stand: Array = level.geo.get_children().filter(func(b): return b is StaticBody3D and String(b.name).begins_with("BagStand"))
	var kept: Array = stand.filter(func(b): return b.get_children().all(func(c): return not (c is MeshInstance3D) or not c.visible) \
		and b.find_children("*", "CollisionShape3D", false, false).size() == 1)
	check(stand.size() == 5 and kept.size() == 5 and level.get_node_or_null("Dressing/BagStand") != null,
		"the punch bag hangs from a real steel stand, still as solid as its greybox (%d of 5)" % kept.size())
	# Playtest 2026-10-22: the shop bag was a plain white box.
	var bag: Node3D = level.book_bag
	var shown: Array = bag.get_children().filter(func(c): return c is GeometryInstance3D and c.visible)
	check(bag.get_node_or_null("ShopBag") != null and bag.get_node_or_null("Print") != null and not shown.any(func(c): return c is MeshInstance3D and c.mesh is BoxMesh)
		and bag.find_children("*", "CollisionShape3D", false, false).size() == 1,
		"the shop bag is a printed paper bag with handles and the book in it, still where E finds it")
	var shelf: Node3D = level.geo.get_node("Shelf")
	check(level.get_node_or_null("Dressing/Shelf") != null and shelf.get_children().all(func(c): return not (c is MeshInstance3D) or not c.visible),
		"the shelf it sits on is steel shelving, still as solid as its greybox")
	# Seated on the couch, your knees reach its front edge (FirstPersonBody brings
	# them there; from the middle of its deep cushion they couldn't).
	var lip := HomeBase.COUCH.x - 0.45
	var reach_ok := 0
	for i in 3:
		if absf(lip - HomeBase.CREW_SEATS[i].x) > 0.2 and absf(lip - HomeBase.CREW_SEATS[i].x) < 0.4:
			reach_ok += 1
	check(reach_ok == 3, "each couch seat sits a thigh's length back from its front edge (%d of 3)" % reach_ok)
	var stage := _stage()
	var front := HomeBase.build_front(stage)
	var door: Node3D = front.get_node("RollUpDoor")
	var bulbs := front.find_children("LampBulb*", "MeshInstance3D", true, false)
	check(front.get_node_or_null("Dressing/Front") != null and door.get_node_or_null("DoorSkin") != null and bulbs.size() == 2,
		"the garage front is dressed for the lobby too: the door's steel rolls with it, and both lamps have fixtures")
	stage.free()
	level.free()


## Every chair Graphics dressed in can be sat on, facing the way it faces.
func _check_chairs_sittable(level: Node3D, label: String) -> void:
	var chairs := 0
	var missing: Array[String] = []
	for b in level.find_children("*", "StaticBody3D", true, false):
		if not b.has_meta("art_prop") or not (String(b.name).begins_with("Chair") or String(b.name).begins_with("CafeChair")):
			continue
		chairs += 1
		var seats: Array = b.find_children("*", "Seat", false, false)
		var top := ArtProps.OFFICE_SEAT if String(b.name).begins_with("Chair") else ArtProps.CAFE_SEAT
		if seats.size() != 1 or not seats[0].position.is_equal_approx(Vector3(0, top, 0)) or seats[0].rotation != Vector3.ZERO:
			missing.append(String(b.name))
	check(chairs > 0 and missing.is_empty(), "%s: all %d dressed chairs can be sat on, facing the way they face (not: %s)" % [label, chairs, missing])


func _check_polish(level: Node3D, label: String) -> void:
	var spill := []
	for poster in level.find_children("Poster*", "Node3D", true, false):
		var paper := ((poster.get_child(1) as MeshInstance3D).mesh as BoxMesh).size
		var l: Label3D = poster.find_children("*", "Label3D", false, false)[0]
		var font: Font = l.font if l.font else ThemeDB.fallback_font
		var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		var text := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.width, l.font_size, -1, flags) * l.pixel_size
		if text.x > paper.x or text.y > paper.y or l.font_size < 16:
			spill.append(l.text.get_slice("\n", 0))
	check(spill.is_empty(), "%s: every poster's text fits on its paper %s" % [label, spill])
	for holder in level.geo.get_children():
		if holder.name.begins_with("Stairwell"):
			var plate: Node = holder.get_node_or_null("LandingNumber")
			var lamp: Node = holder.get_node_or_null("EmergencyLight")
			var colliders: Array = holder.find_children("*", "CollisionObject3D", true, false)
			var ours := 0
			for c in colliders:
				if plate and plate.is_ancestor_of(c) or lamp and lamp.is_ancestor_of(c):
					ours += 1
			check(plate != null and lamp != null and holder.get_node_or_null("Handrail") != null and ours == 0, "%s: the fire stairs have their floor plate, emergency light and handrail, all visual only" % label)
	var lights := 0
	var unshadowed := []
	for id in level.lights:
		for l in level.lights[id]:
			var omni := l as OmniLight3D
			if not omni:
				continue
			lights += 1
			if not (omni.shadow_enabled and omni.distance_fade_enabled and omni.distance_fade_shadow <= ArtDress.SHADOW_NEAR):
				unshadowed.append(str(omni.name))
	check(lights > 0 and unshadowed.is_empty(), "%s: ceiling lights cast shadows that fade out with distance %s" % [label, unshadowed.slice(0, 6)])
	var env: Environment = level.environment
	check(env.ssao_enabled and env.ssr_enabled, "%s: corners get ambient occlusion and polished floors reflect" % label)
	var panel: MeshInstance3D = null
	for id in level.lights:
		for l in level.lights[id]:
			var link = l.get_node_or_null("PanelLink")
			if link and l.visible and l.light_energy > 0.05 and is_instance_valid(link.panel):
				panel = link.panel
	check(panel != null and panel.material_override.emission_texture == ArtPalette.texture("louvre"), "%s: lit fittings show their louvres" % label)


func _check_skyline(level: Node3D, wing: String) -> void:
	var sky: Node3D = level.get_node_or_null("Dressing/Skyline")
	check(sky != null and sky.get_meta("storey") == ArtSkyline.FLOORS[wing], "%s looks out on the campus from storey %d" % [wing, ArtSkyline.FLOORS[wing]])
	if sky == null:
		return
	check(sky.find_children("*", "CollisionObject3D", true, false).is_empty() and sky.find_children("*", "CollisionShape3D", true, false).is_empty(),
		"%s: nothing outside the windows collides, so the Watcher sees and walks as before" % wing)
	var placed := true
	for mat in sky.get_meta("materials"):
		placed = placed and (mat as ShaderMaterial).get_shader_parameter("view_center") == sky.global_position
	check(placed, "%s: every outside piece knows where its view is" % wing)
	var radius: float = sky.get_meta("radius")
	var inside := true
	var clear := true
	var at: Transform3D = World.ROUTE[World.ROUTE.map(func(r): return r.key).find(wing)].at
	for b in level.geo.get_children():
		if not b is StaticBody3D:
			continue
		var p: Vector3 = b.position
		inside = inside and Vector2(p.x - sky.position.x, p.z - sky.position.z).length() < radius
		for r in World.ROUTE:
			if r.key == wing or r.key == "level_0" or not ArtSkyline.VIEWS.has(r.key):
				continue  # a basement (B1) has no sky
			var v: Dictionary = ArtSkyline.VIEWS[r.key]
			var c: Vector3 = r.at * Vector3(v.center.x, 0, v.center.y)
			var w: Vector3 = at * p
			clear = clear and Vector2(w.x - c.x, w.z - c.z).length() > v.radius
	check(inside, "%s: the whole floor sits inside its own sky" % wing)
	check(clear, "%s: no other floor's sky reaches into this one in the World" % wing)


func test_skyline_heights() -> void:
	check(is_equal_approx(ArtSkyline.floor_height(0), 0.0) and is_equal_approx(ArtSkyline.floor_height(14), 55.4) and is_equal_approx(ArtSkyline.floor_height(22), 85.8),
		"the server floor is 55 m up and the security floor 86 m")
	check(ArtSkyline.roof_height() > 110.0, "the tower's roof is over 110 m up")


func test_sticky_notes() -> void:
	var stage := _stage()
	var a := ArtProps.sticky_note(stage, Vector3.ZERO, 0, "WHERE")
	var b := ArtProps.sticky_note(stage, Vector3(1, 0, 0), 0, "ORDER BY", ArtProps.STICKY_YELLOW, true)
	var paper: MeshInstance3D = a.find_child("Paper", true, false)
	check(paper != null and (paper.mesh as BoxMesh).size.x < 0.08, "a sticky note is sticky-note sized")
	check(paper.material_override == (b.find_child("Paper", true, false) as MeshInstance3D).material_override, "sticky notes of one color share a material")
	check((paper.material_override as StandardMaterial3D).emission_enabled, "sticky notes glow faintly so they can be spotted")
	var label: Label3D = b.find_child("Text", true, false)
	check(label.text == "ORDER BY" and label.font != null, "a sticky note shows its keyword in handwriting")
	var up := (label.global_transform.basis * Vector3(0, 0, 1)).normalized()
	check(up.y > 0.9, "a note laid on a desk faces up")
	stage.free()


func test_elevator() -> void:
	var stage := _stage()
	var lift := ArtElevator.build(stage, Vector3.ZERO, 0.0, Vector3(2.6, 2.5, 2.2), ["2", "1", "B1"])
	var shut := lift.door_offsets()
	check(shut.size() == 2 and absf(shut[0] - shut[1]) < 0.7, "the elevator doors meet in the middle when shut")
	lift.open_amount = 1.0
	var open := lift.door_offsets()
	check(absf(open[0]) > 0.8 and absf(open[1]) > 0.8, "open, both doors slide clear of the 1.2 m doorway")
	lift.open_amount = 3.0
	check(lift.open_amount == 1.0, "open_amount stays between 0 and 1")
	lift.set_floor("B1")
	lift.set_direction(-1)
	check(lift.get_floor() == "B1", "the floor indicator shows the floor")
	lift.light_button("B1")
	check(lift.is_button_lit("B1") and not lift.is_button_lit("2"), "pressing a floor lights only its button")
	var pieces := 0
	for n in lift.find_children("*", "MeshInstance3D", true, false):
		pieces += 1
	check(pieces <= 48, "the elevator stays within its piece budget (%d)" % pieces)
	check(lift.find_children("*", "CollisionShape3D", true, false).is_empty(), "the elevator model adds no collision (mechanics own it)")
	var call: Node3D = lift.get_node("CallPanel")
	check(call.position.z < -0.1, "the call button sits in front of a Greybox wall centered on the doorway")
	# Inside the car, nothing above the doorway may sit in that wall either, or it flickers through it.
	var inside_ok := true
	for mi: MeshInstance3D in lift.find_children("*", "MeshInstance3D", true, false):
		var p := lift.to_local(mi.global_position)
		var depth: float = (mi.mesh as BoxMesh).size.z if mi.mesh is BoxMesh else 0.0
		if p.y > 2.1 and p.z > 0.0 and depth < 0.2 and p.z - depth / 2.0 < 0.1 - 0.001:
			inside_ok = false
	for l: Label3D in lift.find_children("*", "Label3D", true, false):
		var p := lift.to_local(l.global_position)
		if p.z > 0.0 and p.z < 0.1:
			inside_ok = false
	check(inside_ok, "the inside floor indicator and car front wall stand clear of the landing wall")
	lift.set_car_light(0.0)
	check(not (lift.get_node("CarLight") as OmniLight3D).visible, "the car light can be cut")
	stage.free()


func test_notebook() -> void:
	check(NotebookArt.hand_font() is Font and NotebookArt.type_font() is Font, "the notebook fonts load")
	check(NotebookArt.hand_font() is FontFile, "the handwriting font ships with the game, not the system")
	var layer := CanvasLayer.new()
	t.root.add_child(layer)
	var book := NotebookView.new()
	layer.add_child(book)
	var pressed := []
	book.tab_pressed.connect(func(n): pressed.append(n))
	book.add_tab("Notes")
	var tables := book.add_tab("Tables")
	tables.pressed.emit()
	check(pressed == ["Tables"], "notebook tabs report which one was clicked")
	book.left.add_child(NotebookArt.sticky("SELECT", "SELECT columns FROM table;", "SELECT name FROM rooms;"))
	book.right.add_child(NotebookArt.table_card("doors", ["door_id", "locked"]))
	var copied := NotebookArt.note_line("SEC-EXIT | locked | badge 3", "the way out?")
	book.right.add_child(copied)
	var labels := copied.find_children("*", "Label", true, false)
	check(labels.size() == 2 and (labels[0] as Label).text == "the way out?", "a copied terminal line keeps the player's label")
	var pen := NotebookArt.write_button()
	check(pen is Button and pen.focus_mode == Control.FOCUS_NONE, "the write-it-down button never steals the terminal's focus")
	pen.free()
	book.show_book()
	await t.create_timer(0.4).timeout
	check(book.visible and book.modulate.a > 0.99, "the notebook opens")
	check(book.book.get_global_rect().size.x <= book.get_viewport_rect().size.x + 1, "the open book fits on screen")
	book.clear_pages()
	await t.process_frame
	check(book.left.get_child_count() == 0 and book.right.get_child_count() == 0, "pages clear for the next section")
	book.hide_book()
	await t.create_timer(0.3).timeout
	check(not book.visible, "the notebook closes")
	layer.free()


func test_document_props() -> void:
	var stage := _stage()
	var docs := [
		ArtProps.binder(stage, Vector3(0, 0, 0), 0, "FACILITIES MANUAL"),
		ArtProps.binder(stage, Vector3(1, 0, 0), 0, "FACILITIES MANUAL", false),
		ArtProps.desk_card(stage, Vector3(2, 0, 0), 0, "GUARD CLOCK-IN"),
		ArtProps.brochure(stage, Vector3(3, 0, 0), 0, "WELCOME TO HALCYON"),
		ArtProps.brochure(stage, Vector3(4, 0, 0), 0, "WELCOME TO HALCYON", false),
		ArtProps.memo(stage, Vector3(5, 1, 0), 0, "MEMO: badge audit"),
		ArtProps.memo(stage, Vector3(6, 0, 0), 0, "MEMO: badge audit", true),
		ArtProps.corkboard(stage, Vector3(7, 1.4, 0), 0),
		ArtProps.clipboard(stage, Vector3(8, 0, 0), 0, "NIGHT ROSTER"),
		ArtProps.clipboard(stage, Vector3(9, 1.2, 0), 0, "NIGHT ROSTER", false),
	]
	for d in docs:
		check(d.get_meta("doc_size", null) is Vector3, "%s has a footprint for its collider" % d.name)
		check(d.find_children("*", "CollisionShape3D", true, false).is_empty(), "%s adds no collision (mechanics own it)" % d.name)
	for d in [docs[0], docs[3], docs[6], docs[8]]:
		var title: Label3D = d.find_child("Title", true, false)
		var up := (title.global_transform.basis * Vector3(0, 0, 1)).normalized()
		check(title != null and up.y > 0.9, "a %s lying on a desk reads facing up" % d.name)
		var low := INF
		for mi in d.find_children("*", "MeshInstance3D", true, false):
			low = minf(low, _lowest(mi))
		check(low > -0.002, "a %s rests on the desk, not in it (%.3f)" % [d.name, low])
	var memo_title: Label3D = docs[5].find_child("Title", true, false)
	check(memo_title.text == "MEMO: badge audit" and (memo_title.global_transform.basis * Vector3(0, 0, 1)).z < -0.9, "a memo on a wall faces out of it, like a poster")
	var hm: Label3D = docs[0].find_child("Margin", true, false)
	check(hm.font == NotebookArt.old_hand_font() and hm.text.ends_with("- H.M."), "Mercer signs his margin notes in his own hand")
	check(NotebookArt.old_hand_font() is FontFile and NotebookArt.old_hand_font() != NotebookArt.hand_font(), "Mercer's handwriting ships with the game and differs from the players'")
	var front: Node3D = docs[2].get_node("Front")
	check(front.rotation_degrees.x > 10, "the desk card leans back")
	stage.free()


func _lowest(mi: MeshInstance3D) -> float:
	var box := mi.get_aabb()
	var low := INF
	for i in 8:
		low = minf(low, (mi.global_transform * box.get_endpoint(i)).y)
	return low


func test_document_view() -> void:
	var layer := CanvasLayer.new()
	t.root.add_child(layer)
	var doc := DocumentView.new()
	layer.add_child(doc)
	var copied := []
	doc.copy_requested.connect(func(text): copied.append(text))
	var was_closed := [false]
	doc.closed.connect(func(): was_closed[0] = true)
	doc.set_paper("manual")
	doc.set_title("FACILITIES MANUAL - 4.2")
	var line := doc.add_line("Every door has a row in the doors table.")
	var chip: Button = line.find_child("AddChip", true, false)
	check(chip != null and not chip.visible and line.find_child("WriteNote", true, false) == null, "document lines have no buttons until you point at one")
	line.call("set_hovered", true)
	check(chip.visible and chip.text == "+ add to notebook" and line.get("hovered"), "pointing at a line highlights it and offers to add it to the notebook")
	chip.pressed.emit()
	check(copied == ["Every door has a row in the doors table."], "adding a document line copies that line")
	var note := doc.add_margin_note("check the timestamps! - H.M.")
	check(note.get_theme_font("font") == NotebookArt.old_hand_font(), "Mercer's margin notes are in his handwriting")
	check(line.is_ancestor_of(note), "a margin note sits beside the line it's about")
	var mine := doc.add_margin_note("ask Dee", "player")
	check(mine.get_theme_font("font") == NotebookArt.hand_font(), "a player's margin note is in the crew's handwriting")
	var blank := doc.add_blank("Clock-in times are stored in a table of ", "guards", " choice.")
	var filled: Label = blank.find_child("Filled", true, false)
	check(filled.text.strip_edges() == "guards" and filled.get_theme_font("font") == NotebookArt.old_hand_font(), "the blank is filled in by hand")
	(blank.find_child("AddChip", true, false) as Button).pressed.emit()
	check(copied.back() == "Clock-in times are stored in a table of guards choice.", "adding a filled-in line copies the whole sentence")
	doc.show_doc()
	await t.create_timer(0.35).timeout
	check(doc.visible and doc.modulate.a > 0.99, "the document opens")
	for k in DocumentView.KINDS:
		doc.set_paper(k)
		var r := doc.paper.get_global_rect()
		var screen := doc.get_viewport_rect()
		check(r.size.x <= screen.size.x + 1 and r.size.y <= screen.size.y + 1, "a %s fits on screen" % k)
	(doc.get_node("Paper/Close") as Button).pressed.emit()
	check(was_closed[0], "the close button asks to put the document down")
	doc.clear()
	await t.process_frame
	check(doc.body.get_child_count() == 1 and not doc.get_node("Paper/Body/Title").visible, "clear leaves a blank page")
	# A printed form, filled in by hand, as a Document's lines.
	doc.set_paper("clipboard")
	doc.add_lines([
		{"columns": ["NAME", "BADGE #", "IN"], "widths": [3, 2, 1]},
		{"row": ["PIKE, H.", "", ""], "over": "NO SHOW", "text": "PIKE, H.  no show"},
		{"row": ["Har", "", "22:00"], "stain": "coffee", "stain_at": 0, "text": "Har... (coffee stain)  22:00"},
		{"row": ["", "", ""]},
		"",
		"Guard PINs are kept on file.",
		{"text": "guards", "hand": true},
		{"before": "Date: ", "filled": "10/15", "after": ""},
		{"stamp": "RECEIVED"},
	])
	await t.process_frame
	await t.process_frame
	var rows := doc.body.get_children().filter(func(c): return c.get("copy_text") != null)
	check(rows.size() == 6, "every line of a form that can be read becomes a row (%d)" % rows.size())
	var head: Control = doc.body.get_node("TableHead")
	check(head != null and head.find_children("*", "Label", true, false).size() == 3, "a table starts with its printed column names")
	var pike: Control = rows[0]
	check(pike.find_child("Over", true, false) is Label and (pike.find_child("Over", true, false) as Label).get_theme_color("font_color") == NotebookArt.RED_PEN, "NO SHOW is written across Pike's row in red pen")
	var widths := []
	for c in head.get_child(0).get_children():
		widths.append(roundi(c.size.x))
	var row_widths := []
	for c in pike.get_child(0).get_children():
		row_widths.append(roundi(c.size.x))
	check(widths == row_widths and absf(widths[0] - widths[1] * 1.5) < 2, "the rows' cells line up under the column names at their widths")
	var har: Control = rows[1]
	var stain: Control = null
	for c in har.find_children("*", "Control", true, false):
		if c.get("seed_text") != null:
			stain = c
	check(stain != null and stain.z_index > 0, "the coffee stain lies over the Har row's writing")
	var har_name: Label = har.get_child(0).get_child(0).get_child(0)
	check(har_name.text == "Har", "only the first letters of the stained name are written out")
	(har.find_child("AddChip", true, false) as Button).pressed.emit()
	check(copied.back() == "Har... (coffee stain)  22:00", "adding the stained row copies what can be read")
	var empty: Control = rows[2]
	empty.call("_process", 0.0)
	empty.call("set_hovered", false)
	check(not (empty.find_child("AddChip", true, false) as Button).visible, "an empty row has nothing to add")
	check(doc.body.get_node("Stamp") != null, "a rubber stamp goes on the page")
	doc.clear()
	await t.process_frame
	check(doc.get("_columns").is_empty(), "clear forgets the last table")
	# The same page as a texture, for a sheet on a wall.
	var holder := Node.new()
	layer.add_child(holder)
	var tex := DocumentView.paper_texture(holder, [{"columns": ["NAME", "IN"]}, {"row": ["Har", "22:00"], "stain": "coffee", "stain_at": 0, "text": "Har...  22:00"}], "clipboard", "NIGHT SHIFT SIGN-IN")
	var vp: SubViewport = holder.get_node("PaperTexture")
	var drawn: DocumentView = vp.get_child(0)
	check(tex is ViewportTexture and vp.size == Vector2i(DocumentView.PAPERS.clipboard.size), "a paper drawn to a texture is its design size")
	check(drawn.flat and not drawn.get_node("Dim").visible and drawn.paper.position == Vector2.ZERO, "drawn flat: just the paper, no dimming")
	check(drawn.plain_text() == "NIGHT SHIFT SIGN-IN\nNAME  IN\nHar...  22:00", "what's on it can be read back (%s)" % drawn.plain_text().c_escape())
	for i in 10:
		await t.process_frame
	check(vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS, "once drawn, it stops redrawing")
	# One drawn inside something paused (a loaded wing nobody is on) stops too.
	var paused := Node.new()
	paused.process_mode = Node.PROCESS_MODE_DISABLED
	layer.add_child(paused)
	DocumentView.paper_texture(paused, ["Lights out at 22:00."], "memo", "NOTICE")
	for i in 10:
		await t.process_frame
	check((paused.get_node("PaperTexture") as SubViewport).render_target_update_mode != SubViewport.UPDATE_ALWAYS, "a paper drawn inside a paused wing stops redrawing too")
	doc.hide_doc()
	await t.create_timer(0.3).timeout
	check(not doc.visible, "the document closes")
	layer.free()


func test_held_notebook() -> void:
	var stage := _stage()
	var cam := Camera3D.new()
	cam.fov = 75
	stage.add_child(cam)
	cam.make_current()
	var held := HeldNotebook.attach(cam, CharacterLooks.crew(1))
	var book := NotebookView.new()
	held.set_content(book)
	book.add_tab("Notes")
	check(held.view == book and book.embedded and not book.get_node("Dim").visible, "the notebook in your hands draws the pages without dimming the screen")
	check(not held.visible and held.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "a put-away notebook costs nothing to draw")
	held.open_book()
	await t.create_timer(0.6).timeout
	check(held.is_open() and held.visible and held.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "the notebook comes out and opens")
	var screen := t.root.get_visible_rect().size
	var spine := cam.unproject_position(held.book_root.global_position)
	check(absf(spine.x - screen.x / 2.0) < 4.0 and spine.y > screen.y * 0.5, "it's held centred, low in the view (%s)" % spine)
	var top := cam.unproject_position(held.book_root.global_transform * Vector3(0, held.page_size().y / 2.0, 0))
	check(top.y > screen.y * 0.3, "the top of the room stays in view above the book")
	# A pixel on the right page, found again from where it shows on the screen.
	var quad: MeshInstance3D = held.halves[1]
	var full := Vector2(NotebookView.EMBED_SIZE)
	var px := Vector2(1000, 300)
	var qs: Vector2 = (quad.mesh as QuadMesh).size
	var mat := quad.material_override as ShaderMaterial
	var uv: Vector2 = (px / full - (mat.get_shader_parameter("uv_offset") as Vector2)) / (mat.get_shader_parameter("uv_scale") as Vector2)
	var world := quad.global_transform * Vector3((uv.x - 0.5) * qs.x, (0.5 - uv.y) * qs.y, 0)
	var back := held.page_point(cam.unproject_position(world))
	check(back.distance_to(px) < 3.0, "clicks on the pages land on the right spot of the page (%s)" % back)
	check(held.page_point(Vector2(screen.x / 2.0, 5)).x < 0, "clicks above the book don't reach it")
	for i in 2:
		var page: MeshInstance3D = held.halves[i]
		var thumb: MeshInstance3D = page.get_parent().get_node("LeftHand" if i == 0 else "RightHand").get_node("Thumb")
		var pad := page.global_transform.affine_inverse() * thumb.global_transform * thumb.get_aabb()
		check(pad.position.z > 0.0, "%s: the thumb lies on the open page, not through it" % thumb.get_parent().name)
	var line := NotebookArt.hand("B1-04 storeroom")
	book.right.add_child(line)
	held.write_in(line, 0.3)
	await t.create_timer(0.15).timeout
	check(book.book.get_node_or_null("Unwritten") != null and book.book.get_node_or_null("Pen") != null, "a new line is written in with a pen")
	await t.create_timer(0.3).timeout
	check(book.book.get_node_or_null("Unwritten") == null, "and is all there once written")
	check(held.page_to_world(px).distance_to(world) < 0.002, "a spot on the page image has its place in the world")
	# A sticky note being filed (Movement moves it): your free hand carries it in.
	var filer := _FakePlayer.new()
	stage.add_child(filer)
	held.follow(filer)
	var note := ArtProps.sticky_note(cam, Vector3(0.05, -0.1, -0.3), 0, "LIKE")
	filer.note = note
	filer.t = 0.5
	await t.process_frame
	await t.process_frame
	check(held.get_node("ReachHand").visible and not held.right_half.get_node("RightHand").visible, "your free hand carries a sticky note in while the other holds the book")
	check(held.get_node("ReachHand").global_position.distance_to(note.global_position) < 0.05, "the hand is on the note")
	filer.note = null
	await t.process_frame
	check(not held.get_node("ReachHand").visible and held.right_half.get_node("RightHand").visible, "filed, the hand goes back to the book")
	held.close_book()
	await t.create_timer(0.45).timeout
	check(not held.is_open() and not held.visible and held.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the notebook goes back in the pocket")
	stage.free()


func test_held_paper() -> void:
	var stage := _stage()
	var cam := Camera3D.new()
	cam.fov = 75
	stage.add_child(cam)
	cam.make_current()
	var held := HeldPaper.attach(cam, CharacterLooks.crew(2))
	var player := _FakePlayer.new()
	stage.add_child(player)
	held.follow(player)
	await t.process_frame
	check(not held.right_hand.visible and not held.left_hand.visible, "empty hands stay out of view")
	var doc := _FakeDocument.new()
	doc.position = Vector3(0.3, -0.4, -1.5)
	stage.add_child(doc)
	ArtProps.clipboard(doc, Vector3.ZERO, 180.0, doc.title, false)
	player.held_prop = doc
	held.hold(doc, Vector2(0.23, 0.32), Vector3.BACK, doc)
	for i in 30:
		await t.process_frame
	check(held.right_hand.visible and held.right_hand.global_position.distance_to(cam.global_position) <= HeldPaper.REACH + 0.01, "the right hand reaches out for the paper, only as far as an arm goes")
	check(not held.left_hand.visible, "the other hand waits until the paper is close")
	var page_view: DocumentView = held.find_child("PaperTexture", true, false).get_child(0)
	check(held.page != null and doc.is_ancestor_of(held.page) and page_view.plain_text().contains("PIKE, H."), "the document's real page lies over the prop you picked up")
	# Movement brings it up to read; the hands hold its bottom corners.
	doc.reparent(cam, false)
	doc.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.01, -0.3))
	for i in 40:
		await t.process_frame
	var corner := doc.global_transform * Vector3(0.23 / 2.0, -0.32 / 2.0 + 0.03, held.page.position.z)
	check(held.right_hand.global_position.distance_to(corner) < 0.01 and held.left_hand.visible, "held up to read, both hands hold it by the bottom corners, on its face at the edge")
	# Thumbs on the page, never through it; palms and sleeves behind the board, never above the hands.
	var to_doc := doc.global_transform.affine_inverse()
	var back_z := INF
	for n in doc.find_children("*", "MeshInstance3D", true, false):
		if n != held.page:
			back_z = minf(back_z, (to_doc * (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()).position.z)
	for hand in [held.right_hand, held.left_hand]:
		var thumb: MeshInstance3D = hand.get_node("Thumb")
		var palm: MeshInstance3D = hand.get_node("Palm")
		var sleeve: MeshInstance3D = hand.get_node("Sleeve")
		var tb := to_doc * thumb.global_transform * thumb.get_aabb()
		var pb := to_doc * palm.global_transform * palm.get_aabb()
		var sb := to_doc * sleeve.global_transform * sleeve.get_aabb()
		check(tb.position.z > held.page.position.z, "%s: the thumb lies on the page, not through it" % hand.name)
		check(pb.end.z < back_z, "%s: the palm stays behind the clipboard" % hand.name)
		check(sb.end.y < pb.end.y, "%s: the sleeve hangs below the hand, not past it" % hand.name)
	player.prop_lowered.emit(doc)
	player.held_prop = null
	for i in 60:
		await t.process_frame
	check(held.page == null and not held.right_hand.visible and not held.left_hand.visible, "put back, the page comes off and the hands go down")
	stage.free()


## Stands in for a Document (scripts/world), which the art tests don't load.
class _FakeDocument extends Node3D:
	var title := "NIGHT SHIFT SIGN-IN"

	func paper_kind() -> String:
		return "clipboard"

	func lines() -> Array:
		return [{"columns": ["NAME", "IN"]}, {"row": ["PIKE, H.", ""], "over": "NO SHOW", "text": "PIKE, H.  no show"}]


## Stands in for the Player's pick-up and filing state (scripts/player).
class _FakePlayer extends Node3D:
	signal prop_lowered(prop: Node3D)
	var held_prop: Node3D
	var note: Node3D  # the sticky note being filed
	var t := 0.0

	func filing_note() -> Node3D:
		return note

	func filing_progress() -> float:
		return t if note else 0.0


func test_terminal_screen() -> void:
	var stage := _stage()
	var cam := Camera3D.new()
	cam.fov = 75
	stage.add_child(cam)
	cam.make_current()
	var term := Node3D.new()
	term.position = Vector3(2, 0.9, -1)
	term.rotation_degrees.y = 180
	var grey := MeshInstance3D.new()
	grey.mesh = BoxMesh.new()
	term.add_child(grey)
	var shape := CollisionShape3D.new()
	term.add_child(shape)
	stage.add_child(term)
	var screen := TerminalScreen.attach(term)
	check(not grey.visible and shape.get_parent() == term, "the CRT replaces the greybox monitor's look and keeps its collider")
	check(screen.keyboard != null and screen.keyboard.global_position.distance_to(screen.glass.global_position) < 0.5, "every terminal gets a keyboard in front of it")
	var kb_front := (screen.keyboard.global_transform.basis * Vector3(0, 0, 1)).dot(screen.glass.global_transform.basis * Vector3(0, 0, 1))
	check(kb_front > 0.9, "the keyboard faces the same way as the screen")
	for i in 230:
		screen.add_line("row %d" % i)
	check(screen.display.text.text.contains("row 229") and not screen.display.text.text.contains("row 5\n"), "the screen keeps the latest lines")
	screen.set_typing("SELECT")
	check(screen.display.prompt.text.begins_with("> SELECT"), "teammates see what's being typed")
	cam.global_transform = screen.focus_transform(cam.fov)
	var screen_size := t.root.get_visible_rect().size
	var mid := cam.unproject_position(screen.glass.global_position)
	check(mid.distance_to(screen_size / 2.0) < 3.0, "the focused camera looks straight at the screen")
	var top := cam.unproject_position(screen.glass.global_transform * Vector3(0, TerminalScreen.SCREEN_SIZE.y / 2.0, 0))
	check(absf((mid.y - top.y) * 2.0 / screen_size.y - 0.85) < 0.03, "focused, the screen fills most of the view")
	var px := screen.screen_point(cam, screen_size / 2.0)
	check(px.distance_to(Vector2(TerminalScreen.SCREEN_PX) / 2.0) < 3.0, "a click in the middle of the view lands in the middle of the glass")
	# Following a Terminal: its transcript and everyone's half-typed lines.
	var source := _FakeTerminal.new()
	stage.add_child(source)
	screen.follow(source)
	source.transcript = ["BOOT", "> SELECT 1;"]
	source.seated = [1]
	source.typing = {1: "SELECT * FROM do"}
	source.screen_changed.emit()
	check(screen.display.text.text.ends_with("> SELECT 1;") and screen.display.prompt.text.contains("SELECT * FROM do_"), "the glass follows its terminal's text and what's being typed")
	var amber := Color(1.0, 0.7, 0.2)
	source.transcript = ["[color=#7dff8c]3 rows[/color]", "[color=#ff6655]ERROR[/color]", "plain"]
	source.skin_color = amber
	source.screen_changed.emit()
	var shown := screen.display.text.text
	check(screen.display.skin == amber and screen.display.text.get_theme_color("default_color").is_equal_approx(amber), "a terminal skin recolors the phosphor")
	check(not shown.contains("7dff8c") and shown.contains("ff6655") and shown.contains("3 rows"), "green highlights take the skin's color, red errors stay red")
	source.skin_color = null
	source.screen_changed.emit()
	check(screen.display.text.text.contains("7dff8c") and screen.display.text.get_theme_color("default_color") == TerminalScreen.PHOSPHOR, "with nobody's skin the screen is green phosphor again")
	source.look = TerminalLook.of({"item": "highlighter"}, {"item": "deep_blue"})
	source.transcript = ["[color=#ffcc59]SELECT[/color] 1;"]
	source.screen_changed.emit()
	check(screen.display.text.text.contains("ff6ac1") and screen.display._bg.color == TerminalLook.SCREENS.deep_blue, "a terminal's look draws its text theme on its screen")
	source.look = {}
	source.screen_changed.emit()
	var ui := CanvasLayer.new()
	screen.host(ui)
	check(ui.get_parent() == screen.viewport and not screen.display.visible and screen.viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "the terminal UI can be put on the glass")
	check(screen.release() == ui and screen.display.visible and ui.get_parent() == null, "and taken off again")
	ui.free()
	stage.free()


func test_tool_skins() -> void:
	var amber := Color(1.0, 0.7, 0.2)
	var red := Color(1.0, 0.4, 0.33)
	check(TerminalScreen.reskin(TerminalScreen.PHOSPHOR, amber).is_equal_approx(amber), "the phosphor green becomes the skin color")
	check(TerminalScreen.reskin(red, amber) == red and TerminalScreen.reskin(Color.WHITE, amber) == Color.WHITE, "red and white text keep their color on any skin")
	check(TerminalScreen.TerminalDisplay.colored("> a[1]_", red).contains("a[lb]1]"), "a typed [ shows as typed, not as bbcode")
	var pink := Color(0.9, 0.3, 0.6)
	var teal := Color(0.1, 0.6, 0.6)
	var navy := Color(0.1, 0.1, 0.4)
	var look := CharacterLooks.outfit({})
	look.tools = {"flashlight": {"item": "standard", "color": pink}, "walkie": {"item": "standard", "color": teal}, "notebook": {"item": "spiral", "color": navy}}
	var stage := _stage()
	var cam := Camera3D.new()
	stage.add_child(cam)
	var held := HeldItems.attach(cam, look)
	var lamp: MeshInstance3D = held.flashlight._shell[0]
	check((lamp.material_override as StandardMaterial3D).albedo_color == pink and (held.walkie.shell.material_override as StandardMaterial3D).albedo_color == teal, "the flashlight and walkie wear the player's skins")
	var plain := HeldItems.attach(cam, CharacterLooks.outfit({}))
	check((plain.walkie.shell.material_override as StandardMaterial3D).albedo_color == ArtPalette.SAFETY_YELLOW, "with no skin the walkie is safety yellow")
	var book := HeldNotebook.attach(cam, look)
	var view := NotebookView.new()
	book.set_content(view)
	check(book.cover_color == navy and view.cover == navy, "the notebook's cover is the player's pick, on the board and the drawn book")
	var bare := NotebookView.new()
	check(bare.cover == NotebookView.COVER, "a notebook with no skin keeps the navy cover")
	bare.free()
	stage.free()


## Stands in for a Terminal's screen fields (co-op keeps them the same on every machine).
class _FakeTerminal extends Node:
	signal screen_changed
	var transcript: Array[String] = []
	var seated: Array[int] = []
	var typing := {}
	var skin_color: Variant = null
	var look := {}


## Doors move in steps others can follow (`Door.moved`): a hand on the handle,
## the swing, the stop, the latch; a motor's lurch, run and thud. Quick enough
## that nobody waits on a door.
func test_graphics_quality() -> void:
	var had := FileAccess.file_exists(ArtQuality.SETTINGS)
	var kept := FileAccess.get_file_as_string(ArtQuality.SETTINGS) if had else ""
	check(ArtQuality.LEVELS.has(ArtQuality.current()), "the graphics quality is always one of Low, Medium and High")
	var env := ArtMood.environment("office")
	ArtMood.polish(env)
	var plain := ArtMood.environment("office")
	plain.ssao_enabled = true  # a scene's own choice, not ArtMood's polish
	ArtQuality.set_level("low", t)
	ArtQuality.tune(env)
	ArtQuality.tune(plain)
	check(not env.ssao_enabled and not env.ssil_enabled and not env.ssr_enabled and not env.glow_enabled, "Low turns off a polished floor's ambient occlusion, bounce light, reflections and glow")
	check(t.root.scaling_3d_scale < 1.0 and t.root.msaa_3d == Viewport.MSAA_DISABLED, "and draws the game smaller and sharpens it, without anti-aliasing")
	check(plain.ssao_enabled, "an Environment ArtMood didn't polish is left alone")
	ArtQuality.set_level("medium", t)
	ArtQuality.tune(env)
	check(env.ssao_enabled and env.glow_enabled and not env.ssil_enabled and not env.ssr_enabled and t.root.scaling_3d_scale > 0.7 and t.root.scaling_3d_scale < 1.0, "Medium brings back the shading in corners and the glow, drawn a little smaller")
	ArtQuality.set_level("high", t)
	ArtQuality.tune(env)
	check(env.ssao_enabled and env.ssil_enabled and env.ssr_enabled and t.root.msaa_3d == Viewport.MSAA_2X and t.root.scaling_3d_scale == 1.0, "High has everything on, at full size")
	var stage := _stage()
	var we := WorldEnvironment.new()
	we.environment = ArtMood.environment("office")
	ArtMood.polish(we.environment)
	stage.add_child(we)
	ArtQuality.set_level("low", t)
	check(not we.environment.ssao_enabled, "changing the setting in the menu changes the floor in play straight away")
	stage.free()
	ArtQuality.set_level("high", t)
	ArtQuality.set_level("ultra", t)
	check(ArtQuality.current() == "high", "a level that doesn't exist changes nothing")
	var cfg := ConfigFile.new()
	check(cfg.load(ArtQuality.SETTINGS) == OK and cfg.get_value("graphics", "quality") == "high", "the choice is saved on this computer")
	ArtMood.unpolish(env)
	ArtQuality.set_level("low", t)
	check(not env.ssao_enabled and env.glow_enabled, "an unpolished floor stays as plain floors are, whatever the setting")
	# Put this machine's own choice back.
	if had:
		var f := FileAccess.open(ArtQuality.SETTINGS, FileAccess.WRITE)
		f.store_string(kept)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ArtQuality.SETTINGS))
	ArtQuality.forget()
	ArtQuality.apply(t)


func test_elevator_motion() -> void:
	var stage := _stage()
	var lift := Elevator.create(stage, stage, Vector3.ZERO, 0.0, "1", ["2", "1", "B1"], "B1")
	var art := lift.art as ArtElevator
	await _frames(2)
	# The leaves' speed profile: a slow start, a steady run and a cushioned end.
	var c := func(x: float) -> float: return Elevator.door_curve(x, 0.15, 0.2)
	var smooth := true
	var last := 0.0
	for i in 101:
		var now: float = c.call(i / 100.0)
		smooth = smooth and now >= last - 0.0001 and now - last < 0.016
		last = now
	check(c.call(0.0) == 0.0 and is_equal_approx(c.call(1.0), 1.0) and smooth, "elevator doors move smoothly from start to end")
	check(c.call(0.05) < 0.02 and c.call(0.95) > 0.985, "they start slowly and ease in at the end (%.3f, %.3f)" % [c.call(0.05), c.call(0.95)])
	var phases: Array[StringName] = []
	lift.moved.connect(func(p): phases.append(p))
	lift.open()
	check(phases == [&"part"] and art.is_lantern_lit(-1) and not art.is_lantern_lit(1), "the doors part, and the hall lantern shows the way the car goes (down)")
	await lift.opened
	check(lift.open_amount == 1.0 and art.open_amount == 1.0, "the doors open fully")
	lift.close()
	check(phases == [&"part", &"close"] and not art.is_lantern_lit(-1), "closing puts the lantern out")
	await lift.closed
	check(phases == [&"part", &"close", &"shut"] and lift.open_amount == 0.0, "the leaves meet: shut")
	await t.create_timer(0.05).timeout
	var gap := absf(art.door_offsets()[0] - art.door_offsets()[1])
	await t.create_timer(0.4).timeout
	var shut_gap := absf(art.door_offsets()[0] - art.door_offsets()[1])
	check(gap > shut_gap + 0.01 and lift.open_amount == 0.0, "they bounce a little apart as they meet, then settle (%.3f > %.3f)" % [gap, shut_gap])
	phases.clear()
	lift.close()
	await lift.closed
	check(phases.is_empty(), "shut doors that are told to close don't move")
	stage.queue_free()
	await t.process_frame


func test_door_motion() -> void:
	var stage := _stage()
	var hinged := Door.create(stage, "T-HINGED", Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 0.08)).make_hinged(Vector3(-0.6, 0, 0), 90.0)
	var slid := Door.create(stage, "T-SLID", Vector3(4, 1.2, 0), Vector3(1.6, 2.4, 0.2))
	await _frames(2)
	var seen := {"h": [], "s": []}
	hinged.moved.connect(func(p): seen.h.append(p))
	slid.moved.connect(func(p): seen.s.append(p))
	hinged.set_open(true)
	check(hinged.is_open and seen.h == [&"unlatch"], "opening a door: the hand goes to the handle first (and it's open at once, for co-op)")
	await t.create_timer(Door.HOLD * 0.6).timeout
	check(hinged.swing == 0.0, "the leaf holds while the latch draws")
	await t.create_timer(0.95).timeout
	check(seen.h == [&"unlatch", &"swing", &"stop"] and hinged.swing > 0.95, "then it swings round to its stop inside a second")
	var widest := 0.0
	for k in 20:
		widest = maxf(widest, hinged.swing)
		await t.process_frame
	check(is_equal_approx(hinged.swing, 1.0) and widest <= 1.0, "it settles fully open, never swinging past it into a wall")
	hinged.set_open(false)
	await t.create_timer(0.75).timeout
	check(seen.h.slice(3) == [&"close", &"latch"] and hinged.swing == 0.0, "shut, the closer sweeps it home and the latch catches")
	hinged.locked = true
	hinged.interact(null)
	check(seen.h.back() == &"rattle" and not hinged.is_open, "trying it locked: the handle rattles, it stays shut")
	hinged.locked = false
	seen.h.clear()
	hinged.set_open(true, false, 0.0, true)
	check(seen.h == [&"swing"], "a shove skips the handle and moves the leaf at once")
	await t.create_timer(0.05).timeout
	check(hinged.swing > 0.0, "a shoved door is already moving")
	slid.set_open(true)
	await t.create_timer(1.2).timeout
	check(seen.s == [&"unlock", &"run", &"stop"] and slid.position.distance_to(Vector3(4, 1.2, 0) + Vector3.UP * 2.25) < 0.001, "a security door unlocks, runs up and stops")
	slid.set_open(false)
	await t.create_timer(0.5).timeout
	check(seen.s.slice(3) == [&"close", &"thud"] and slid.position.distance_to(Vector3(4, 1.2, 0)) < 0.001, "and it runs down, thuds and comes to rest shut")
	seen.s.clear()
	slid.set_open(true, true)
	check(seen.s.is_empty(), "a door set at once (loading in) moves without steps")
	stage.free()


## Hinged doors wear hardware on the leaf: levers that go down under a hand, and a
## stair door's push bar, kick plates and closer, whose arm stays on the frame.
func test_door_hardware() -> void:
	var stage := _stage()
	var office := Door.create(stage, "T-OFFICE", Vector3(0, 1.1, 0), Vector3(1.35, 2.2, 0.08)).make_hinged(Vector3(-0.675, 0, 0), 90.0)
	var side := Door.create(stage, "T-SIDE", Vector3(4, 1.15, 0), Vector3(0.1, 2.3, 1.0)).make_hinged(Vector3(0, 0, -0.5), -90.0)
	var stair := Door.create(stage, "T-STAIR", Vector3(8, 1.1, 0), Vector3(Stairwell.DOOR_W, Stairwell.DOOR_H, 0.08))
	stair.rotation_degrees.y = 90.0
	stair.make_hinged(Vector3(-Stairwell.DOOR_W / 2.0, 0, 0), Stairwell.DOOR_SWING)
	stair.one_way = true
	stair.set_meta("stairwell", stage)
	var slid := Door.create(stage, "T-SLID", Vector3(12, 1.2, 0), Vector3(1.6, 2.4, 0.2))
	for k in 3:  # past the long frame that builds them, so the timings below hold
		await t.process_frame
	var hw: ArtDoor = office.get_node_or_null("Hardware")
	check(hw != null and hw.levers.size() == 2 and hw.push_bar == null and (side.get_node("Hardware") as ArtDoor).levers.size() == 2,
		"an office door has a lever on each face, whichever way it's built")
	check(slid.get_node_or_null("Hardware") == null, "a security door keeps its plain slab")
	check(office.find_children("*", "CollisionObject3D", true, false).is_empty() and office.get_child_count() > 3, "door hardware is visual only")
	var stripe_shown := false
	for c in office.get_children():
		if c is MeshInstance3D and c.mesh is BoxMesh and is_equal_approx(c.mesh.size.y, 0.12):
			stripe_shown = c.visible
	check(not stripe_shown, "the greybox stripe goes once the door has its handles")
	# A hand on the handle: the lever's end goes down, then springs back.
	var lever_end := func(): return hw.levers[0].global_transform * (Vector3.LEFT * 0.12)  # it points to the hinge, at -x
	var rest_y: float = lever_end.call().y
	office.set_open(true, false, 1.0)
	await t.create_timer(Door.HOLD).timeout
	check(lever_end.call().y < rest_y - 0.04, "opening it, the lever goes down under the hand")
	await t.create_timer(0.8).timeout
	check(absf(hw.press) < 0.05, "and springs back up once the door's moving")
	# The stair door: push bar on the stairwell side (away from where it swings),
	# a lever on the lobby side, and a closer.
	var shw: ArtDoor = stair.get_node("Hardware")
	check(shw.push_bar != null and shw.levers.size() == 1, "a stair door has a push bar inside and a lever outside")
	var swing_side: Vector3 = stair.to_global(stair.hinge + Basis(Vector3.UP, deg_to_rad(stair.swing_deg)) * -stair.hinge) - stair.global_position
	check((shw.push_bar.global_position - stair.global_position).dot(swing_side) < 0.0, "the push bar is on the side you push from")
	var shoe: Node3D = shw.get_node("Shoe")
	var shoe_at := shoe.global_position
	var main: Node3D = shw.get_node("MainArm")
	var fore: Node3D = shw.get_node("Forearm")
	stair.set_open(true)
	var drift := 0.0
	var stretch := 0.0
	var until := Time.get_ticks_msec() + 3000
	while (stair._tween.is_running() or stair.swing < 1.0) and Time.get_ticks_msec() < until:
		await t.process_frame
		drift = maxf(drift, shoe.global_position.distance_to(shoe_at))
		var elbow: Vector3 = main.global_transform * Vector3(ArtDoor.MAIN_ARM, 0, 0)
		var fore_end: Vector3 = fore.global_transform * Vector3(ArtDoor.FOREARM, 0, 0)
		stretch = maxf(stretch, Vector2(elbow.x - fore.global_position.x, elbow.z - fore.global_position.z).length() + Vector2(fore_end.x - shoe.global_position.x, fore_end.z - shoe.global_position.z).length())
	check(stair.swing == 1.0 and drift < 0.002, "the closer's shoe stays on the frame as the door swings")
	check(stretch < 0.003, "and its two arms stay joined, spindle to elbow to shoe")
	check((ArtDoor.furnish_copy(Greybox.box(stage, Vector3(16, 1.1, 0), Vector3(1.2, 2.2, 0.08), Color.GRAY, "CopyDoor"), Vector3(1.2, 2.2, 0.08), Vector3(-0.6, 0, 0), Stairwell.DOOR_SWING)).push_bar != null,
		"a stairwell's painted copy of its door looks the same")
	stage.free()


## Small props draw only nearby and cast no shadow; walls hide what's behind them
## (ArtPerf). People, held things and lit-up bits are left alone.
func test_perf_limits() -> void:
	var stage := _stage()
	Greybox.room(stage, Vector3.ZERO, Vector3(6, 3, 6), {}, [{"wall": "n", "at": 0.0, "width": 1.2, "height": 2.2}])
	var mug := MeshInstance3D.new()
	mug.mesh = BoxMesh.new()
	(mug.mesh as BoxMesh).size = Vector3(0.1, 0.12, 0.1)
	stage.add_child(mug)
	var lamp := MeshInstance3D.new()
	lamp.mesh = BoxMesh.new()
	(lamp.mesh as BoxMesh).size = Vector3(0.05, 0.05, 0.05)
	lamp.material_override = ArtPalette.glow(Color.RED)
	stage.add_child(lamp)
	var desk := MeshInstance3D.new()
	desk.mesh = BoxMesh.new()
	(desk.mesh as BoxMesh).size = Vector3(1.6, 0.05, 0.8)
	stage.add_child(desk)
	var body := CharacterBody3D.new()
	stage.add_child(body)
	var held := MeshInstance3D.new()
	held.mesh = BoxMesh.new()
	(held.mesh as BoxMesh).size = Vector3(0.1, 0.1, 0.1)
	body.add_child(held)
	var glass := Greybox.box(stage, Vector3(10, 1.5, 0), Vector3(3, 3, 0.1), Color.WHITE, "Wall_glass")
	(glass.get_child(0) as MeshInstance3D).material_override = ArtPalette.glass()
	var counts := ArtPerf.apply(stage)
	check(mug.visibility_range_end == ArtPerf.SMALL_RANGE and mug.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"a mug draws only nearby and casts no shadow")
	check(desk.visibility_range_end == 0.0 and lamp.visibility_range_end == 0.0 and held.visibility_range_end == 0.0,
		"a desk, a lit-up lamp and anything a person carries draw from anywhere")
	var walls := stage.find_children("Wall_*", "StaticBody3D", true, false).filter(func(w): return w.has_node("Occluder"))
	check(counts.occluders == walls.size() and walls.size() >= 4 and not glass.has_node("Occluder"),
		"solid walls hide what's behind them; glass doesn't")
	check(ArtPerf.apply(stage).small == 0 and ArtPerf.apply(stage).occluders == 0, "running it twice changes nothing")
	check(ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling"), "occlusion culling is on")
	# A big hall keeps its props across the room; the range follows the floor they stand on.
	Greybox.room(stage, Vector3(40, 0, 0), Vector3(32, 4, 26), {}, [])
	var far_mug := MeshInstance3D.new()
	far_mug.mesh = BoxMesh.new()
	(far_mug.mesh as BoxMesh).size = Vector3(0.1, 0.12, 0.1)
	far_mug.position = Vector3(50, 0.8, 8)
	stage.add_child(far_mug)
	ArtPerf.apply(stage)
	check(far_mug.visibility_range_end > 40.0 and far_mug.visibility_range_end <= ArtPerf.ROOM_RANGE_MAX,
		"in a 32 x 26 m lobby a mug draws right across the room (%.0f m)" % far_mug.visibility_range_end)
	check(ArtPerf.range_in(Vector3(0, 0.8, 0), ArtPerf._floors(stage)) == ArtPerf.SMALL_RANGE and ArtPerf.range_in(Vector3(0, 9, 0), ArtPerf._floors(stage)) == ArtPerf.SMALL_RANGE, "in a small room, or off any floor, the short range")
	# A floor laid in pieces (round a floor grille) is still one room's floor.
	var laid := Node3D.new()
	laid.position = Vector3(100, 0, 0)
	stage.add_child(laid)
	for x in [-8.5, 8.5]:
		Greybox.box(laid, Vector3(x, -0.05, 0), Vector3(15, 0.1, 26), Color.GRAY, "Floor").set_meta("room", Rect2(-16, -13, 32, 26))
	var across: float = ArtPerf.range_in(Vector3(92, 0.8, 5), ArtPerf._floors(stage))
	check(across > 40.0 and ArtPerf.range_in(Vector3(100, 0.8, 0), ArtPerf._floors(stage)) == across,
		"a floor laid in pieces that name their room draws its props across the whole room, over the gap too (%.0f m)" % across)
	stage.free()
