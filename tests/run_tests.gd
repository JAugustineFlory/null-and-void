extends SceneTree
## Headless test runner. Usage:
##   godot --headless -s tests/run_tests.gd                     every group
##   godot --headless -s tests/run_tests.gd -- --group=floor_22  one group (or a,b,c)
## Exits with code 1 if any test fails. CI runs each group as its own job, side by side,
## so add a new test to the group it belongs to and keep each group under ~3 minutes.

var passed := 0
var failed := 0
## Counts SCRIPT ERRORs (parse errors, bad calls): Godot prints them and carries on, so a
## test script that fails to parse, or a test that dies halfway, would otherwise go green.
var _errors := ScriptErrors.new()
## Inside the floor 22 stairwell, past the lift lobby's stair door (Level 2 local).
const STAIRS := Vector3(8.5, 0.1, -26.5)  # on the landing, clear of the flight


func _initialize() -> void:
	OS.add_logger(_errors)
	_run.call_deferred()


class ScriptErrors extends Logger:
	var count := 0
	var _lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			_lock.lock()
			count += 1
			_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


## Each group is a _group_<name>() function below. CI runs one job per entry here.
const GROUPS := ["core", "floor_g", "floor_14", "floor_22", "floor_22_lab", "floor_18", "floor_18_sets", "floor_10", "floor_9", "floor_b1", "floor_b2", "coop", "combat", "movement", "movement_hands", "stairs", "bodies", "pad", "teaching", "teaching_lab", "teaching_api", "teaching_scripts", "teaching_garage", "teaching_desks", "scripting", "chapters", "sound", "papers", "garage", "keywords", "levels", "route_data", "coop_runs", "hard", "hints", "policy", "kit", "counterplay", "floor_g_vents", "floor_g_carry", "clipping"]


## Floor G's rooms and named places (GroundFloor), loaded when a test asks: naming
## the class in this file would compile the game's scripts before the Game
## autoload exists.
func _ground_floor() -> GDScript:
	return load("res://scripts/world/ground_floor.gd")


func _run() -> void:
	# The full-screen notebook and terminal; test_in_world_ui covers the held and on-screen ones.
	_game().diegetic_ui = false
	# Huddles, pickups and finished floors earn unlocks: keep them off this computer's real save.
	root.get_node("Net").profile = Profile.new()
	KeywordHelp.counting = false  # no test's queries take a word's button off in another (keyword_tests turns it on)
	var only := _groups_from_args()
	for g in only:
		if g not in GROUPS:
			check(false, "unknown test group '%s' (groups: %s)" % [g, ", ".join(GROUPS)])
	for g in GROUPS:
		if only.is_empty() or g in only:
			print("\n=== group: %s ===" % g)
			await _run_group(g)
	if passed + failed == 0:
		check(false, "no tests ran")
	check(_errors.count == 0, "no SCRIPT ERRORs while testing (found %d; search the log for SCRIPT ERROR)" % _errors.count)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _groups_from_args() -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):
			return Array(arg.trim_prefix("--group=").split(",", false))
	return []


func _run_group(g: String) -> void:
	match g:
		"core": await _group_core()
		"floor_g": await _group_floor_g()
		"floor_14": await _group_floor_14()
		"floor_22": await _group_floor_22()
		"floor_22_lab": await _group_floor_22_lab()
		"floor_18": await _group_floor_18()
		"floor_18_sets":  # floor 18's ducts and set pieces, apart: floor_18 is long already
			await _run_file("res://tests/archive_vents_tests.gd")
			await _run_file("res://tests/archive_key_tests.gd")
			await _run_file("res://tests/map_chest_tests.gd")
			await _run_file("res://tests/workroom_terminal_tests.gd")
			await _run_file("res://tests/archive_cage_tests.gd")
			await _run_file("res://tests/shelving_trap_tests.gd")
			await _run_file("res://tests/conveyor_tests.gd")
		"floor_10": await _group_floor_10()
		"floor_9": await _group_floor_9()
		"floor_b1": await _group_floor_b1()
		"floor_b2": await _group_floor_b2()
		"coop": await _group_coop()
		"combat": await _group_combat()
		"movement": await _group_movement()
		"movement_hands": await _group_movement_hands()
		"stairs": await _group_stairs()
		"bodies": await _group_bodies()
		"pad": await _group_pad()
		"teaching": await _group_teaching()
		"teaching_lab": await _group_teaching_lab()
		"teaching_api": await _group_teaching_api()
		"teaching_scripts": await _group_teaching_scripts()
		"teaching_garage": await _group_teaching_garage()
		"teaching_desks": await _group_teaching_desks()
		"scripting": await _group_scripting()
		"chapters": await _group_chapters()
		"sound": await _group_sound()
		"papers": await _group_papers()
		"garage": await _group_garage()
		"keywords": await _group_keywords()
		"levels": await _group_levels()
		"route_data": await _run_file("res://tests/route_data_tests.gd")
		"coop_runs": await _group_coop_runs()
		"hard": await _group_hard()
		"hints": await _group_hints()
		"policy": await _run_file("res://tests/policy_tests.gd")
		"kit": await _run_file("res://tests/kit_tests.gd")
		"counterplay": await _run_file("res://tests/counterplay_tests.gd")
		"floor_g_vents":
			await _run_file("res://tests/ground_vents_tests.gd")
			await _run_file("res://tests/ground_cable_run_tests.gd")
			await _run_file("res://tests/ground_spare_terminal_tests.gd")
			await _run_file("res://tests/ground_dock_tests.gd")
			await _run_file("res://tests/ground_cameras_tests.gd")
		"floor_g_carry":
			await _run_file("res://tests/ground_carry_tests.gd")
			await _run_file("res://tests/ground_scale_tests.gd")
			await _run_file("res://tests/ground_airplane_tests.gd")
			await _run_file("res://tests/ground_keys_tests.gd")
			await _run_file("res://tests/ground_finds_tests.gd")
			await _run_file("res://tests/ground_rooms_tests.gd")
		"clipping": await _run_file("res://tests/clipping_tests.gd")


## A run as a whole: its rules, restarting a floor or the run, and joining one
## that's already going.
func _group_coop_runs() -> void:
	test_run_rules()
	await test_lobby_rules()
	await test_restart_floor()
	await test_coop_late_join()
	await test_hard_dead_watch()


## The terminal's next-word buttons and the notebook you look down at below a terminal.
func _group_keywords() -> void:
	await _run_file("res://tests/keyword_tests.gd")


## The garage: the corner door, its key and the back office's PC; the driveway and van; the lab.
func _group_garage() -> void:
	await _run_file("res://tests/garage_office_tests.gd")
	await _run_file("res://tests/garage_bounds_tests.gd")
	await _run_file("res://tests/garage_lab_tests.gd")


## Shared systems: database, voice, notebook, world streaming, UI, combat, art, garage huddles.
## Greybox boxes and panels the same size draw from one mesh, at their real size.
func test_greybox_shares_meshes() -> void:
	print("Greybox shares one mesh per size")
	var holder := Node3D.new()
	var a := Greybox.box(holder, Vector3.ZERO, Vector3(2, 3, 0.2), Color.GRAY, "Wall_a")
	var b := Greybox.box(holder, Vector3(5, 0, 0), Vector3(2, 3, 0.2), Color.RED, "Wall_b")
	var c := Greybox.box(holder, Vector3(9, 0, 0), Vector3(2, 3.5, 0.2), Color.GRAY, "Wall_c")
	var p := Greybox.panel(holder, Vector3.ZERO, Vector3(2, 3, 0.2), Color.WHITE, 2.0)
	var mesh_of := func(body: Node) -> Mesh: return (body.get_child(0) as MeshInstance3D).mesh
	check(mesh_of.call(a) == mesh_of.call(b) and p.mesh == mesh_of.call(a), "boxes and panels the same size share one mesh")
	check(mesh_of.call(c) != mesh_of.call(a) and (mesh_of.call(c) as BoxMesh).size == Vector3(2, 3.5, 0.2), "a different size gets its own mesh, at its size")
	check((a.get_child(0) as MeshInstance3D).material_override != (b.get_child(0) as MeshInstance3D).material_override, "each keeps its own colour")
	holder.free()


func _group_core() -> void:
	test_greybox_shares_meshes()
	test_facility_db()
	test_facility_db_read_only()
	test_facility_api()
	test_voice_codec()
	test_terminal_looks()
	await test_voice_mic_bus()
	test_radio_rules()
	test_voice_script()
	await test_voice_playback()
	test_voice_split()
	await test_commentary()
	await test_pause_holds_subtitles()
	await test_lines_take_turns()
	await test_notices_take_turns()
	await test_screens_fill_window()
	await test_pause_menu()
	await test_level_select()
	test_wing_seeds_in_order()
	test_reset_keeps_earlier_wings()
	await test_world()
	await test_floor_polish()
	await test_world_prefetch()
	await test_world_staged_build()
	test_sticky_notes_never_give_answers()
	test_visitor_badge()
	await test_elevator()
	await test_notebook()
	await test_case_pages()
	await _run_file("res://tests/case_board_tests.gd")
	test_sysop_colors()
	test_dialogue_jots()
	await test_stairwells()
	await test_in_world_ui()
	await test_pick_up_papers()
	await _run_file("res://tests/art_tests.gd")
	await _run_file("res://tests/huddle_tests.gd")
	await _run_file("res://tests/pad_menu_tests.gd")


## Ground floor (Level 0) and Rourke's tour.
func _group_floor_g() -> void:
	test_level_0_puzzles()
	await test_mercer_tape_secret()
	await test_mercer_back_doors()
	test_first_hints_show_working_queries()
	await test_level_0_scene()
	await test_ground_floor()
	# The hall's lights and the lift's counter, working by themselves.
	await _run_file("res://tests/ground_dread_tests.gd")
	await test_rourke_leads_in()
	await test_rourke_never_stuck()
	await test_caller_answer()
	await test_clue_papers_shine()


## Floor 14, the server floor (Level 1).
func _group_floor_14() -> void:
	test_level_1_data_every_seed()
	await test_server_floor_places()
	await test_level_1_scene()
	await test_level_1_leap_of_faith()
	await test_level_1_book_huddle()
	# The trunk and the cable trench under the floor (ServerVents).
	await _run_file("res://tests/server_vents_tests.gd")
	# F1: the NOC's spare console and its seeded keyboard and cord.
	await _run_file("res://tests/spare_console_tests.gd")
	# F3: staging's loft: the leg-up, the cable rope and the crates.
	await _run_file("res://tests/staging_loft_tests.gd")
	# F4: the tape library's jammed robot.
	await _run_file("res://tests/tape_robot_tests.gd")
	# F5: electrical's spare fuses.
	await _run_file("res://tests/fuse_spares_tests.gd")
	await _run_file("res://tests/mercer_tape_tests.gd")
	await _run_file("res://tests/floor_14_sound_tests.gd")
	# The case in the corner on every floor, solo and with two players on floor 14.
	await _run_file("res://tests/case_floor_tests.gd")


## Easy SQL's chapters at their moments on the ground floor and floor 14.
func _group_chapters() -> void:
	await test_level_0_book_huddles()
	await test_level_1_book_huddles()


## Sound effects, buses and ambience.
func _group_sound() -> void:
	await _run_file("res://tests/sound_tests.gd")
	await test_coop_touch_sounds()
	await test_coop_stepped_out()


## Co-op: a teammate using something is heard on every machine, and every machine is
## told who used it (Interactable.touched), so their hands can move too.
func test_coop_touch_sounds() -> void:
	_game().new_run(3)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	var host = levels[0]
	var client = levels[1]
	var heard := [[], []]
	var lockers := []
	for i in 2:
		var it := Interactable.create(levels[i], Vector3(3, 1, 3), Vector3(0.5, 1.8, 0.5), "Open your locker")
		it.name = "TouchTestLocker"
		it.touched.connect(func(id): heard[i].append(id))
		lockers.append(it)
	await _frames(2)
	var kinds := func(l): return l.get_meta("sounds_played", []).filter(func(x): return x.kind == "locker").size()
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	lockers[1].interact(client.player)
	await _until(func(): return heard[0].size() == 1 and heard[1].size() == 1, 3.0)
	check(heard[0] == [client_id] and heard[1] == [client_id] and kinds.call(host) == 1 and kinds.call(client) == 1,
		"a teammate opens a locker: both machines hear it once, and know who (%s, %s)" % [heard[0], heard[1]])
	lockers[0].interact(host.player)
	await _until(func(): return heard[1].size() == 2, 3.0)
	check(heard[1].size() == 2 and heard[1][1] == 1 and kinds.call(client) == 2, "and the host's, on the client")
	lockers[1].sound_everywhere("reader_no")  # decided on the client's machine alone
	var blats := func(l): return l.get_meta("sounds_played", []).filter(func(x): return x.kind == "reader_no").size()
	await _until(func(): return blats.call(host) == 1, 3.0)
	check(blats.call(host) == 1 and blats.call(client) == 1, "a sound only one machine could decide (a reader turning them down) plays on every machine")
	await _coop_close(worlds)


## Co-op: a floor marks a stepped-out room (LevelBase.idle_spot), and the line the
## host decides on is said on every machine, as the same crew member.
func test_coop_stepped_out() -> void:
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	var room := ""
	for r in 60:
		if SteppedOut.picked("test_office_%d" % r, 5):
			room = "test_office_%d" % r
			break
	var said := []
	var spots := []
	for i in 2:
		var stub := SaidStub.new()
		levels[i].add_child(stub)
		said.append(stub.said)
		spots.append(levels[i].idle_spot(room, Vector3(300, 1, 300), Vector3(4, 2, 4)))
		levels[i].stepped_out.hud = stub
	check(spots.all(func(sp): return sp.name == "IdleSpot_" + room) and levels[0].stepped_out.run_seed == 5,
		"a floor marks a stepped-out room with an IdleSpot_<room> trigger, for this run")
	levels[0].stepped_out.slug_of = func(_peer: int) -> String: return "june"
	SteppedOut.reset(5)
	levels[0].stepped_out.entered(room, levels[0].player)
	await _until(func(): return said[0].size() == 1 and said[1].size() == 1, 3.0)
	var june: Array = VoiceLines.idle_lines("june", "stepped_out").map(func(l): return l["text"])
	check(said[0].size() == 1 and said[1].size() == 1 and said[0][0] == said[1][0] and said[0][0] in june,
		"walking into it, the host's pick plays on every machine, in June's words (%s)" % [said])
	SteppedOut.reset()
	await _coop_close(worlds)


## Stands in for the HUD: notes the text of each line it's asked to say.
class SaidStub extends Node:
	var said := []

	func say(_speaker: String, text: String, _seconds: float = -1.0, _turn: int = 0, _start: Callable = Callable()) -> void:
		said.append(text)


## Floor 22, the security floor (Level 2), outside the lab.
func _group_floor_22() -> void:
	test_level_2_data_every_seed()
	test_level_2_hints()
	test_level_2_badge_route()
	await test_security_floor_places()
	await test_level_2_scene()
	await test_level_2_routes()
	await test_level_2_wall_controls()
	await test_level_2_main_route()
	await test_level_2_exit_lift()
	await test_level_2_climbs_and_back_hall()
	await test_level_2_cases()
	await test_level_2_book_huddles()
	await test_level_2_lab_doors()  # here, not floor_22_lab, to keep that group under 3 minutes
	await test_level_2_lab_power()
	await test_level_2_badge_terminal()
	await test_level_2_leave_gear()
	await test_level_2_camera_patch()
	await test_level_2_cage()
	await test_level_2_incubator_alarm()
	await test_level_2_cold_room()
	await test_level_2_room_finds()


## Floor 22's Secure Lab B, once per way the Rourke fight can end.
func _group_floor_22_lab() -> void:
	test_level_2_lab_data_every_seed()
	for outcome in ["killed", "tied", "untied"]:
		await test_level_2_lab(outcome)
	await test_news_ending_lines()


## Floor 18, the Records Archive (Level 3): its data, the floor, Mercer's room, the
## stairs down from 22, and co-op.

func _group_floor_18() -> void:
	test_level_3_data_every_seed()
	test_level_3_rows_past_cap()
	await test_stack_labels_apart()
	await test_level_3_scene()
	await test_archive_floor_places()
	await test_level_3_side_rooms_walkable()
	await test_level_3_safe_room()
	await test_level_3_shredder()
	await test_level_3_hides()
	await test_level_3_stuck_lift()
	await test_level_3_book_huddles()
	await test_level_3_stairs_from_22()
	await test_coop_level_3()


## Floor 10, the Power Plant (Level 4).
func _group_floor_10() -> void:
	await _run_file("res://tests/level_4_tests.gd")
	# The lab chain: Design, the cut shop, assembly's platform, the test cell.
	await _run_file("res://tests/level_4_labs_tests.gd")
	# The ground floor on the way out: hiding, the extinguishers, Rourke's office.
	await _run_file("res://tests/ground_way_out_tests.gd")
	# Every floor's signs, here because floor 10's clock was the one reported.
	await _run_file("res://tests/sign_tests.gd")


func _group_floor_9() -> void:
	await _run_file("res://tests/level_5_tests.gd")


## B1, the cold store (Level 6).
func _group_floor_b1() -> void:
	await _run_file("res://tests/level_6_tests.gd")


func _group_floor_b2() -> void:
	await _run_file("res://tests/level_7_tests.gd")
	await _run_file("res://tests/level_7_fight_tests.gd")


## Papers: how they read in your hands, and that every floor's face their readers.
## `.hint` starting in the world, and the crew's commentary hook.
func _group_hints() -> void:
	await _run_file("res://tests/hint_gate_tests.gd")


func _group_papers() -> void:
	await _run_file("res://tests/paper_fit_tests.gd")
	await _run_file("res://tests/paper_facing_tests.gd")
	await _run_file("res://tests/facing_tests.gd")


## Co-op: several machines in one process.
func _group_coop() -> void:
	await test_coop_level_0()
	await test_coop_level_1()
	await test_coop_six_players()
	await test_coop_terminal_screens()
	await test_coop_shared_history()
	await test_coop_notes_huddle()
	await test_coop_leg_up()
	await test_coop_crate()
	await test_coop_grille()
	await test_coop_pry()
	await test_coop_looks()
	await test_coop_sitting()
	await test_coop_unlocks()
	await test_coop_achievements()
	await test_coop_scripts()
	await test_coop_pregame_lobby()
	await test_coop_back_to_lobby()
	await test_coop_tape_secret()
	await test_coop_world()
	await test_coop_lobby_walk_in()
	await test_coop_lobby_names()
	await test_front_end()
	await test_coop_patience()
	await test_coop_level_2()
	await test_coop_level_2_lab()


## Fights: health, blocking, the entities' grabs and throws, solo and co-op.
func _group_hard() -> void:
	await _run_file("res://tests/hard_mode_tests.gd")


func _group_combat() -> void:
	await _run_file("res://tests/combat_tests.gd")
	await _run_file("res://tests/custodian_tests.gd")
	await test_coop_combat()
	await test_coop_custodian()
	await test_coop_npcs_unshoved()


## Parkour: walking, sliding, mantling, vaulting, hanging, climbing, vents, ledges, shoulders.
## Gamepad / Steam Deck: buttons, prompts, sticks, every crew member's moves on a pad.
func _group_pad() -> void:
	await _run_file("res://tests/pad_tests.gd")
	await _run_file("res://tests/pad_screen_tests.gd")


func _group_movement() -> void:
	await _run_file("res://tests/movement_tests.gd", "moves")


## The rest of the player: notebook, terminals, pickups, inventory, sitting, stamina, knocks, gym;
## and the fire stairs on every floor.
func _group_movement_hands() -> void:
	await _run_file("res://tests/movement_tests.gd", "hands")
	await _run_file("res://tests/stairwell_tests.gd")


## Walking the stairs from floor to floor, solo and co-op (StairLinks).
## Floors picked from Levels play inside the building and carry on to the next.
func _group_levels() -> void:
	await _run_file("res://tests/levels_route_tests.gd")


func _group_stairs() -> void:
	await _run_file("res://tests/stair_walk_tests.gd")


## Every crew body, smallest to largest, against every move and every floor.
func _group_bodies() -> void:
	await _run_file("res://tests/body_tests.gd")


## Teaching walkthroughs and audits across every floor.
func _group_teaching() -> void:
	await _run_file("res://tests/teaching_tests.gd")
	await _run_file("res://tests/teaching_voice_tests.gd")


## The second lab seed's paced walk, on its own so neither teaching group runs long.
func _group_teaching_lab() -> void:
	await _run_file("res://tests/teaching_tests.gd", "lab")


## Floor 9's lost-player walks: its services' requests, sealed and loose.
func _group_teaching_api() -> void:
	await _run_file("res://tests/teaching_tests.gd", "api")


## B1's lost-player walks: the crew's first scripts, warm, then in the cold.
func _group_teaching_scripts() -> void:
	await _run_file("res://tests/teaching_tests.gd", "scripts")


## The garage lab's practice cases, walked by a player who's never typed a query.
func _group_teaching_garage() -> void:
	await _run_file("res://tests/teaching_tests.gd", "garage")


## Floor G's two front desks, the first night and on the way out, walked by a crew
## taking turns at them.
func _group_teaching_desks() -> void:
	await _run_file("res://tests/teaching_tests.gd", "desks")


## Scripting and services: the facility API's writes, and deck scripts.
func _group_scripting() -> void:
	await _run_file("res://tests/scripting_tests.gd")
	await _run_file("res://tests/script_runtime_tests.gd")
	await _run_file("res://tests/script_editor_tests.gd")


## Runs a test file's run(tree, check, ...). One that fails to parse is a failed test, not a skip.
func _run_file(path: String, part := "") -> void:
	var script: GDScript = load(path)
	if script == null or not script.can_instantiate():
		check(false, "%s loads (it has a parse error: see SCRIPT ERROR above)" % path)
		return
	var tests = script.new()
	if part.is_empty():
		await tests.run(self, check)
	else:
		await tests.run(self, check, part)


func check(cond: bool, name: String) -> void:
	if cond:
		passed += 1
		print("  PASS  ", name)
	else:
		failed += 1
		print("  FAIL  ", name)


func test_facility_db() -> void:
	print("FacilityDB")
	var db := FacilityDB.new()
	db.load_seed("INSERT INTO doors (id, locked, actuator_fault) VALUES ('A', 1, 0), ('B', 1, 1);")
	var events := []
	db.door_changed.connect(func(id, locked, fault): events.append([id, locked, fault]))
	var r := db.execute("SELECT id, locked, actuator_fault FROM doors WHERE locked = 1")
	check(r.ok and r.rows.size() == 2 and r.columns == ["id", "locked", "actuator_fault"], "select returns rows and ordered columns")
	r = db.execute("SELEC * FROM doors")
	check(not r.ok and r.error.contains("syntax"), "syntax error is reported")
	check(FacilityDB.explain_error(r.error).contains("parse"), "syntax error gets a plain-English translation")
	r = db.execute("UPDATE doors SET locked = 0 WHERE id = 'A'")
	check(r.ok and r.changes == 1, "update reports rows changed")
	check(events.has(["A", false, false]), "door change is pushed to the world")
	r = db.execute("UPDATE doors SET locked = 0")
	check(r.changes == 2, "update without WHERE changes every row")
	r = db.execute("ATTACH DATABASE 'x.db' AS x")
	check(not r.ok, "ATTACH is blocked")
	db.reset()
	check(int(db.run_silent("SELECT locked FROM doors WHERE id = 'A'")[0]["locked"]) == 1, "reset restores seed data")


## Protocol Epsilon's read-only building: direct writes refused, reads and game logic
## untouched, and it outlasts a checkpoint reload.
func test_facility_db_read_only() -> void:
	print("FacilityDB: read-only")
	var db := FacilityDB.new()
	db.load_seed("INSERT INTO doors (id, locked, actuator_fault) VALUES ('A', 1, 0), ('B', 1, 0);")
	var refused := []
	db.write_refused.connect(func(sql): refused.append(sql))
	db.read_only = true
	var r := db.execute("UPDATE doors SET locked = 0 WHERE id = 'A'")
	check(not r.ok and r.error == db.read_only_error and r.changes == 0 and refused.size() == 1, "an UPDATE is refused with the read-only error, and write_refused fires")
	check(db.run_silent("SELECT locked FROM doors WHERE id = 'A'")[0]["locked"] == 1, "and nothing changed")
	for sql in ["insert into doors (id) values ('C')", "DELETE FROM doors", "  DROP TABLE doors", "CREATE TABLE x (a)", "\nUPDATE doors SET locked = 0"]:
		check(not db.execute(sql).ok, "refused: %s" % sql.strip_edges())
	r = db.execute("WITH t AS (SELECT 1) UPDATE doors SET locked = 0")
	check(not r.ok and db.run_silent("SELECT COUNT(*) AS n FROM doors WHERE locked = 1")[0]["n"] == 2, "a write behind a WITH is rolled back and refused")
	r = db.execute("WITH t AS (SELECT id FROM doors) SELECT id FROM t")
	check(r.ok and r.rows.size() == 2, "a read behind a WITH still works")
	r = db.execute("SELECT id, locked FROM doors ORDER BY id")
	check(r.ok and r.rows.size() == 2 and r.columns == ["id", "locked"], "reads still work")
	db.run_silent("UPDATE doors SET locked = 0 WHERE id = 'B'")
	check(db.run_silent("SELECT locked FROM doors WHERE id = 'B'")[0]["locked"] == 0, "game logic (run_silent) still writes")
	db.reset()
	check(db.read_only and not db.execute("UPDATE doors SET locked = 0").ok, "a checkpoint reload keeps it read-only")
	db.read_only = false
	check(db.execute("UPDATE doors SET locked = 0 WHERE id = 'A'").changes == 1, "off again, writes work")


func test_level_0_puzzles() -> void:
	print("Level 0 puzzles")
	var db := FacilityDB.new()
	db.load_seed(Level0Data.build(1).sql)
	var peek := Puzzle.new("peek", "SELECT text FROM memo_fragments", ["text"], false)
	var memo := Puzzle.new("memo", "SELECT text FROM memo_fragments ORDER BY piece_no", ["text"], true)
	check(peek.matches(db, db.execute("SELECT * FROM memo_fragments;")), "SELECT * solves the peek")
	check(not memo.matches(db, db.execute("SELECT * FROM memo_fragments")), "unsorted rows don't solve the memo")
	check(memo.matches(db, db.execute("SELECT * FROM memo_fragments ORDER BY piece_no")), "ORDER BY piece_no solves the memo")
	check(memo.matches(db, db.execute("select TEXT from memo_fragments order by piece_no asc")), "lowercase and ASC also work")
	check(not memo.matches(db, db.execute("SELECT * FROM memo_fragments ORDER BY piece_no DESC")), "reverse order doesn't solve the memo")
	check(not memo.matches(db, db.execute("SELECT piece_no FROM memo_fragments ORDER BY piece_no")), "missing the text column doesn't count")
	var memo_text := db.run_silent("SELECT text FROM memo_fragments ORDER BY piece_no")
	check(str(memo_text[0]["text"]).begins_with("If you are reading this") and str(memo_text[-1]["text"]) == "-- I.V.", "memo reads in the right order")
	# Who called: the work order's extension, looked up in the staff directory.
	var l0 = load("res://scripts/levels/level_0.gd")
	var exts := {}
	var caller_ok := true
	var visitor_ok := true
	var front_ok := true
	for seed_value in 30:
		var data := Level0Data.build(seed_value)
		var d := FacilityDB.new()
		d.load_seed(data.sql)
		exts[data.extension] = true
		var caller: Puzzle = l0.caller_puzzle_for(data.extension)
		var rows := d.run_silent("SELECT name, dept, status FROM staff_directory WHERE extension = %d" % data.extension)
		caller_ok = caller_ok and rows.size() == 1 and rows[0]["name"] == "Harold Mercer" and str(rows[0]["status"]).begins_with("LEFT")
		caller_ok = caller_ok and d.run_silent("SELECT name FROM staff_directory WHERE dept = 'Building Services'").size() > 1
		caller_ok = caller_ok and caller.matches(d, d.execute("SELECT name, extension, dept FROM staff_directory;"))
		caller_ok = caller_ok and caller.matches(d, d.execute("SELECT * FROM staff_directory"))
		caller_ok = caller_ok and not caller.matches(d, d.execute("SELECT name, dept FROM staff_directory"))
		caller_ok = caller_ok and not caller.matches(d, d.execute("SELECT name, extension FROM staff_directory WHERE dept = 'Research'"))
		var visitor: Puzzle = l0.visitor_puzzle_for()
		var newest := d.run_silent("SELECT name, signed_out FROM visitors ORDER BY signed_in DESC")
		visitor_ok = visitor_ok and newest[1]["name"] == "VALE, I." and newest[1]["signed_out"] == null and str(data.vale_in).begins_with("1997-10-15 21:")
		visitor_ok = visitor_ok and visitor.matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in DESC"))
		visitor_ok = visitor_ok and not visitor.matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in"))
		visitor_ok = visitor_ok and not visitor.matches(d, d.execute("SELECT * FROM visitors"))
		for n in [2, 3, 5, 10, 100]:
			visitor_ok = visitor_ok and visitor.matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in DESC LIMIT %d" % n))
		var top_one := d.execute("SELECT name, signed_in FROM visitors ORDER BY signed_in DESC LIMIT 1")
		visitor_ok = visitor_ok and not visitor.matches(d, top_one) and l0.visitor_top_one_for().matches(d, top_one)
		visitor_ok = visitor_ok and not l0.visitor_top_one_for().matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in DESC LIMIT 2"))
		visitor_ok = visitor_ok and not visitor.matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in ASC LIMIT 5"))
		visitor_ok = visitor_ok and not visitor.matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in ASC LIMIT 2"))
		# Stored oldest first, so these hold Vale's row too, but not at the top of the newest-first list.
		visitor_ok = visitor_ok and not visitor.matches(d, d.execute("SELECT * FROM visitors LIMIT 5;"))
		visitor_ok = visitor_ok and not visitor.matches(d, d.execute("SELECT * FROM visitors ORDER BY signed_in LIMIT 5;"))
		# About a month of sign-ins, stored oldest first: the newest are off the first screen.
		var ins: Array = d.run_silent("SELECT signed_in FROM visitors").map(func(r): return r.signed_in)
		var sorted_ins := ins.duplicate()
		sorted_ins.sort()
		visitor_ok = visitor_ok and ins.size() > 60 and ins == sorted_ins and not d.run_silent("SELECT name FROM visitors LIMIT 20").any(func(r): return r["name"] == "VALE, I.")
		visitor_ok = visitor_ok and d.run_silent("SELECT name FROM visitors WHERE signed_out IS NULL").size() == 2
		front_ok = front_ok and data.front_desk != 1000 and d.run_silent("SELECT name FROM staff_directory WHERE extension = %d" % data.front_desk).size() == 1
	check(caller_ok, "the caller's extension is Harold Mercer's, gone since '94; listing names beside extensions finds it, the department alone doesn't")
	check(visitor_ok, "the visitor log is a month of sign-ins; newest first shows the crew, then Vale, never signed out; only DESC finds it, the whole list or any LIMIT of 2 or more; LIMIT 1 is the near miss")
	check(front_ok, "the front desk's extension, on its phone, is never the Director's 1000, and only the front desk has it")
	check(exts.size() >= 10, "the caller's extension varies between runs (%d different)" % exts.size())


func test_level_1_data_every_seed() -> void:
	print("Level 1 data, 50 seeds")
	var all_ok := true
	var doors_ok := true
	var racks_ok := true
	var zones := {}
	var never_guessable := true
	var all_explained := true
	var answers := {}
	var count_ok := true
	var counts := {}
	var l1 = load("res://scripts/levels/level_1.gd")
	var l1i = l1.new()
	for s in 50:
		var data := Level1Data.build(s)
		var db := FacilityDB.new()
		db.load_seed(data.sql)
		var z: String = data.zone
		zones[z] = true
		var puzzle: Puzzle = load("res://scripts/levels/level_1.gd").controller_puzzle_for(z)
		var rows := db.run_silent(puzzle.solution_sql)
		var n := int(str(data.answer).trim_prefix("DC-"))
		if rows.size() != 1 or rows[0]["id"] != data.answer or n < 1 or n > 8:
			all_ok = false
		if not puzzle.matches(db, db.execute("SELECT * FROM door_controllers WHERE status = 'fault' AND zone = '%s';" % z)):
			all_ok = false
		if puzzle.matches(db, db.execute("SELECT * FROM door_controllers WHERE zone = '%s'" % z)) or puzzle.matches(db, db.execute("SELECT * FROM door_controllers WHERE status = 'fault'")):
			never_guessable = false
		# The stuck doors the NOC log names all share the zone; no other zone's fault is on this floor.
		var stuck := db.run_silent("SELECT id, zone FROM doors WHERE locked = 1 AND id IN ('SRA-EXIT', 'SRC', 'LIFT-1')")
		doors_ok = doors_ok and stuck.size() == 3 and stuck.all(func(r): return r["zone"] == z)
		doors_ok = doors_ok and db.run_silent("SELECT id FROM doors WHERE locked = 0 AND zone = '%s'" % z).size() == 1  # the entrance
		# One rack is over the interlock limit; another sits right on it, so >= finds two.
		var hot := db.run_silent("SELECT id FROM racks WHERE temp_c > %d" % Level1Data.INTERLOCK_C)
		racks_ok = racks_ok and hot.size() == 1 and hot[0]["id"] == data.hot_rack
		racks_ok = racks_ok and db.run_silent("SELECT id FROM racks WHERE temp_c >= %d" % Level1Data.INTERLOCK_C).size() == 2
		racks_ok = racks_ok and db.run_silent("SELECT status FROM lights WHERE room = 'Break room' AND floor = 1")[0]["status"] == "dead"
		if not db.run_silent("SELECT id FROM door_controllers WHERE status != 'ok' AND id != '%s' AND note = 'normal'" % data.answer).is_empty():
			all_explained = false
		answers[data.answer] = true
		# The reset sign-off's count: 3, 5 or 6 faults, never a tempting wrong count.
		var faults: int = data.faulted
		counts[faults] = true
		var count: Puzzle = l1.count_puzzle_for()
		count_ok = count_ok and faults >= 2 and db.run_silent("SELECT COUNT(*) AS n FROM door_controllers WHERE status = 'fault'")[0]["n"] == faults
		for right in ["SELECT COUNT(*) FROM door_controllers WHERE status = 'fault';", "SELECT COUNT(id) FROM door_controllers WHERE status = 'fault'",
				"SELECT COUNT(*) AS n FROM door_controllers WHERE status = 'fault'"]:
			count_ok = count_ok and count.matches(db, db.execute(right))
		for wrong in ["SELECT COUNT(*) FROM door_controllers", "SELECT COUNT(*) FROM door_controllers WHERE status != 'ok'",
				"SELECT COUNT(*) FROM door_controllers WHERE status = 'offline'", "SELECT COUNT(*) FROM door_controllers WHERE status = 'ok'",
				"SELECT COUNT(*) FROM door_controllers WHERE zone = '%s'" % z, "SELECT COUNT(*) FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % z,
				"SELECT COUNT(*) FROM door_controllers WHERE location LIKE 'Server Room A%'", "SELECT COUNT(*) FROM door_controllers WHERE location = 'Records Archive'",
				"SELECT * FROM door_controllers WHERE status = 'fault'"]:
			count_ok = count_ok and not count.matches(db, db.execute(wrong))
		count_ok = count_ok and l1i.count_all.matches(db, db.execute("SELECT COUNT(*) FROM door_controllers"))
		count_ok = count_ok and l1i.count_not_ok.matches(db, db.execute("SELECT COUNT(*) FROM door_controllers WHERE status != 'ok'"))
	l1i.free()
	check(count_ok, "the sign-off count is the 'fault' rows, as COUNT(*), COUNT(id) or AS n; no WHERE, != 'ok', a zone or a room never gives it")
	check(counts.size() == 3, "how many controllers are faulted varies between runs (%s)" % ", ".join(counts.keys().map(func(k): return str(k))))
	check(all_explained, "every other faulted or offline controller has a note saying why")
	check(all_ok, "exactly one zone-A fault on a physical rack, and AND finds it")
	check(never_guessable, "a single condition is never enough")
	check(answers.size() >= 5, "the answer varies between runs (%d different racks)" % answers.size())
	check(doors_ok, "the doors the NOC log names are all locked, and all in the faulted zone")
	check(zones.size() >= 4, "the zone varies between runs (%d different)" % zones.size())
	check(racks_ok, "exactly one Server Room B rack is over 40°C, one sits on it, and the break room's light is dead")


func _hint_query(hint: String) -> String:
	var start := hint.find("[color=#ffffff]") + "[color=#ffffff]".length()
	return hint.substr(start, hint.find("[/color]", start) - start)


## The exact query a last hint gives, on its own line.
func _exact_query(hint: String) -> String:
	for line in hint.replace("[color=#ffffff]", "").replace("[/color]", "").split("\n"):
		var l := line.strip_edges()
		if l.to_upper().begins_with("SELECT ") and l.ends_with(";") and not l.contains("?") and not l.contains("enter_"):
			return l
	return ""


## The hint ladder (Augustine, 2026-10-18): hint 1 is the query's shape with a named
## blank (enter_..., Augustine 2026-10-22) for the value and doesn't give `secret` away; the last hint's exact query solves it.
func _check_hint_ladder(p: Puzzle, db: FacilityDB, secret: String) -> bool:
	if p.hints.size() < 3 or not p.hints[0].contains("enter_"):
		return false
	# Whole words only: "phone extensions" says what to look for, not the column's name.
	if secret != "" and RegEx.create_from_string("(?<![\\w'])%s(?![\\w'])" % secret).search(p.hints[0]):
		return false
	var q := _exact_query(p.hints[-1])
	return q != "" and p.matches(db, db.execute(q))


func test_first_hints_show_working_queries() -> void:
	print("Hint ladder")
	var l0 = load("res://scripts/levels/level_0.gd")
	var l0i = l0.new()
	var l1 = load("res://scripts/levels/level_1.gd")
	var ok := {"peek": true, "memo": true, "caller": true, "last_visitor": true, "controller": true, "hot_rack": true, "stuck_doors": true, "dark_room": true, "faulted_count": true}
	for seed_value in 20:
		var d0 := FacilityDB.new()
		var data0 := Level0Data.build(seed_value)
		d0.load_seed(data0.sql)
		ok.peek = ok.peek and _check_hint_ladder(l0i.peek_puzzle, d0, "memo_fragments")
		ok.memo = ok.memo and _check_hint_ladder(l0i.memo_puzzle, d0, "piece_no")
		ok.caller = ok.caller and _check_hint_ladder(l0.caller_puzzle_for(data0.extension), d0, "extension")
		ok.last_visitor = ok.last_visitor and _check_hint_ladder(l0.visitor_puzzle_for(), d0, "signed_in")
		var d1 := FacilityDB.new()
		var data1 := Level1Data.build(seed_value)
		d1.load_seed(data1.sql)
		ok.controller = ok.controller and _check_hint_ladder(l1.controller_puzzle_for(data1.zone), d1, "'%s'" % data1.zone)
		ok.hot_rack = ok.hot_rack and _check_hint_ladder(l1.hot_rack_puzzle_for(), d1, str(Level1Data.INTERLOCK_C))
		ok.stuck_doors = ok.stuck_doors and _check_hint_ladder(l1.stuck_doors_puzzle_for(), d1, "1")
		ok.faulted_count = ok.faulted_count and _check_hint_ladder(l1.count_puzzle_for(), d1, "door_controllers")
		ok.dark_room = ok.dark_room and _check_hint_ladder(l1.dark_room_puzzle_for(), d1, "'dead'") and not l1.dark_room_puzzle_for().hints[0].contains("flickering")
	for id in ok:
		check(ok[id], "%s: hint 1 is the query's shape with ?, and the last hint's query solves it, on every seed" % id)
	check(not l0i.memo_puzzle.hints[1].contains("visitors"), "memo: hints never use an example table")
	l0i.free()


func _tone(n: int, rate: float, amp: float) -> PackedVector2Array:
	var f := PackedVector2Array()
	for i in n:
		var v := sin(TAU * 440.0 * i / rate) * amp
		f.append(Vector2(v, v))
	return f


## A terminal's look: a text theme that colors each kind of word, and the screen behind.
func test_terminal_looks() -> void:
	print("Terminal looks")
	var plain := TerminalLook.standard()
	check(plain.text == TerminalScreen.PHOSPHOR and plain.keyword == Color.html(TerminalUI.KEYWORD) and plain.bg == TerminalLook.SCREENS.black,
		"with no picks, a terminal is the phosphor green on black it always was")
	var line := "[color=#ffcc59]SELECT[/color] [color=#ff6655]ERROR[/color] [color=#7dff8c]ok[/color]"
	check(TerminalLook.recolor(line, plain).contains("ffcc59") and TerminalLook.recolor(line, plain).contains("7dff8c"), "and draws its text unchanged")
	var hi := TerminalLook.of({"item": "highlighter"}, {"item": "graphite"})
	var shown := TerminalLook.recolor(line, hi)
	check(shown.contains("ff6ac1") and not shown.contains("ffcc59") and hi.bg == TerminalLook.SCREENS.graphite, "a text theme colors keywords its own way, on the screen picked")
	check(TerminalLook.recolor("[color=#ffd27f]id[/color]", hi).contains(hi.head.to_html(false)), "and a result's header too")
	var amber := TerminalLook.of({"item": "amber"})
	check(amber.text == CharacterLooks.FIXED_COLORS["terminal/amber"] and amber.error == Color.html(TerminalLook.STANDARD.error), "older terminal skins are text themes now, errors still red")
	var tinted := TerminalLook.of({"item": "phosphor", "color": Color(0.3, 0.6, 1.0)})
	check(tinted.text == Color(0.3, 0.6, 1.0) and tinted.keyword == plain.keyword, "the phosphor takes the player's own color, with the rest as they were")
	var paper := TerminalLook.of({"item": "paper_white"}, {"item": "paper"})
	check(paper.bg.get_luminance() > 0.5 and paper.text.get_luminance() < 0.3 and paper.keyword.get_luminance() < 0.3, "on a light screen the text goes dark, to stay readable")
	check(TerminalLook.of({"item": "nonsense"}, {"item": "nope"}) == plain, "anything unknown is the standard look")
	var echo := TerminalLook.highlight_sql("SELECT name FROM staff WHERE id = 7 AND role = 'it'", TerminalUI.KEYWORDS)
	check(echo.contains("[color=#ffcc59]SELECT[/color]") and echo.contains("[color=#b3d9ff]7[/color]") and echo.contains("[color=#99ffff]'it'[/color]") and echo.contains(" name "),
		"a typed query echoes with keywords, numbers and quoted text each in their own color")
	check(TerminalUI._plain(echo) == "SELECT name FROM staff WHERE id = 7 AND role = 'it'", "and reads the same as typed")
	var echoed := TerminalLook.recolor("[color=#ffffff]Ana> SELECT * FROM staff;[/color]", hi)
	check(echoed.contains("[color=#ff6ac1]SELECT[/color]") and TerminalUI._plain(echoed) == "Ana> SELECT * FROM staff;", "every screen colors the queries typed at it, in its own theme")
	check(Cosmetics.items_in("screen").size() == TerminalLook.SCREENS.size() and Cosmetics.items_in("terminal").all(func(it): return TerminalLook.THEMES.has(it.item)),
		"every screen and text theme can be picked in the lobby")
	check(Cosmetics.clean({}, 0).screen.item == "black" and Cosmetics.clean({}, 0).terminal.item == "phosphor", "everyone starts on phosphor and black")


func test_voice_codec() -> void:
	print("Voice codec")
	var tone := _tone(4800, 48000.0, 0.5)
	var packet := VoiceCodec.encode(tone, 48000.0)
	check(packet.size() == 1600, "48 kHz audio is cut to 16 kHz, one byte a sample (%d bytes)" % packet.size())
	var back := VoiceCodec.decode(packet)
	var worst := 0.0
	for i in back.size():
		worst = maxf(worst, absf(back[i].x - tone[i * 3].x))
	check(worst < 0.03, "mu-law keeps the voice close to the original (worst error %.3f)" % worst)
	check(VoiceCodec.rms(back) > 0.3 and VoiceCodec.rms(_tone(100, 48000.0, 0.0)) == 0.0, "loudness tells talking from silence")
	check(VoiceCodec.mulaw_decode(VoiceCodec.mulaw_encode(-0.25)) < 0.0, "negative samples stay negative")
	# A microphone at 44.1 kHz, sent in frame-sized chunks, must come out as one
	# smooth wave: no jumps where one packet ends and the next begins.
	var mic := _tone(44100, 44100.0, 0.5)
	var enc := VoiceCodec.Encoder.new()
	var stream := PackedVector2Array()
	var at := 0
	while at < mic.size():
		var chunk := mic.slice(at, mini(at + 735, mic.size()))
		stream.append_array(VoiceCodec.decode(enc.encode(chunk, 44100.0)))
		at += 735
	var jump := 0.0
	var off := 0.0
	for i in range(1, stream.size()):
		jump = maxf(jump, absf(stream[i].x - stream[i - 1].x))
		off = maxf(off, absf(stream[i].x - sin(TAU * 440.0 * i / 16000.0) * 0.5))
	check(absi(stream.size() - 16000) <= 2 and jump < 0.1, "a 44.1 kHz mic sent in chunks stays one smooth 16 kHz wave (%d samples, biggest step %.3f)" % [stream.size(), jump])
	check(off < 0.03, "and each sample lands at its exact time, so it doesn't wobble (worst error %.3f)" % off)

	var lev := VoiceCodec.Leveler.new()
	var quiet := PackedVector2Array()
	for i in 20:
		quiet = lev.process(_tone(800, 48000.0, 0.02), 48000.0, true)
	check(VoiceCodec.rms(quiet) > 0.1, "a quiet mic is brought up to speaking level (%.3f)" % VoiceCodec.rms(quiet))
	var peak := 0.0
	for f in lev.process(_tone(4800, 48000.0, 0.95), 48000.0, true):
		peak = maxf(peak, absf(f.x))
	check(peak <= VoiceCodec.Leveler.CEILING + 0.001, "a shout right after it never clips (peak %.2f)" % peak)
	var plain := VoiceCodec.Leveler.new()
	var level_out := VoiceCodec.rms(plain.process(_tone(4800, 48000.0, 0.3), 48000.0, true))
	check(is_equal_approx(plain.gain, 1.0) and absf(level_out - 0.3 / sqrt(2.0)) < 0.01, "a voice already loud enough is left as it is")
	var glide := VoiceCodec.Leveler.new()
	var hum := func(v: float) -> PackedVector2Array:
		var f := PackedVector2Array()
		f.resize(800)
		f.fill(Vector2(v, v))
		return f
	for i in 20:
		glide.process(hum.call(0.02), 48000.0, true)
	var before_gain := glide.gain
	var ramp := glide.process(hum.call(0.04), 48000.0, true)
	var biggest := 0.0
	for i in range(1, ramp.size()):
		biggest = maxf(biggest, absf(ramp[i].x - ramp[i - 1].x))
	check(glide.gain < before_gain - 0.5 and absf(ramp[0].x - ramp[-1].x) > 0.02 and biggest < 0.001,
		"when the gain changes it glides across the block, no click (gain %.1f to %.1f, biggest step %.4f)" % [before_gain, glide.gain, biggest])

	var gate := VoiceCodec.Gate.new()
	for i in 60:
		gate.update(0.001, 1.0 / 60.0)  # a quiet room
	check(gate.update(0.01, 1.0 / 60.0), "in a quiet room, soft speech opens the mic")
	for i in 20:
		gate.update(0.001, 1.0 / 60.0)
	check(gate.open, "and it stays open through the gap between words")
	for i in 20:
		gate.update(0.001, 1.0 / 60.0)
	check(not gate.open, "then closes")
	var fan := VoiceCodec.Gate.new()
	for i in 60 * 30:
		fan.update(0.03, 1.0 / 60.0)  # a loud fan, all the time
	check(not fan.open, "a noisy room alone doesn't hold the mic open (threshold %.3f)" % fan.threshold())
	check(fan.update(0.12, 1.0 / 60.0), "but talking over it does")
	var talker := VoiceCodec.Gate.new()
	for i in 60 * 10:
		talker.update(0.1 if i % 30 < 20 else 0.002, 1.0 / 60.0)  # ten seconds of talking, with pauses
	check(talker.threshold() < 0.02, "talking for a while doesn't teach it that speech is noise (threshold %.3f)" % talker.threshold())
	var vc := VoiceChat.new()
	var sent := 0
	for i in 30:
		sent += vc.mic_block(_tone(735, 44100.0, 0.0005), 44100.0).size()
	var first := vc.mic_block(_tone(735, 44100.0, 0.1), 44100.0)
	check(sent == 0 and first.size() == 735 + int(44100 * VoiceCodec.Gate.PREROLL), "silence isn't sent, and when you start talking the moment before comes too, so the first sound isn't cut (%d frames)" % first.size())
	check(vc.mic_block(_tone(735, 44100.0, 0.1), 44100.0).size() == 735, "then it's just what you say")
	vc.free()


## The microphone's bus cleans the voice before it's encoded: hiss the codec
## can't carry is taken out instead of folding back down as noise.
func test_voice_mic_bus() -> void:
	print("Voice mic bus")
	var fx := VoiceChat.mic_effects()
	check(fx.back() is AudioEffectCapture, "the capture comes last, after the filters")
	var loss := {}
	for hz in [3000.0, 6000.0, 10000.0]:
		var effects := VoiceChat.mic_effects()
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_mute(idx, true)
		for e in effects:
			AudioServer.add_bus_effect(idx, e)
		var cap: AudioEffectCapture = effects.back()
		var p := AudioStreamPlayer.new()
		var g := AudioStreamGenerator.new()
		g.mix_rate = AudioServer.get_mix_rate()
		g.buffer_length = 0.5
		p.stream = g
		p.bus = AudioServer.get_bus_name(idx)
		get_root().add_child(p)
		p.play()
		await process_frame
		var tone := PackedVector2Array()
		for i in int(g.mix_rate * 0.3):
			var v := sin(TAU * hz * i / g.mix_rate) * 0.2
			tone.append(Vector2(v, v))
		cap.clear_buffer()
		p.get_stream_playback().push_buffer(tone)
		var got := PackedVector2Array()
		for i in 60:
			await process_frame
			got.append_array(cap.get_buffer(cap.get_frames_available()))
			if got.size() > tone.size():
				break
		loss[hz] = 20.0 * log(maxf(VoiceCodec.rms(got.slice(2000)), 1e-6) / VoiceCodec.rms(tone)) / log(10.0)
		p.queue_free()
		AudioServer.remove_bus(idx)
	check(absf(loss[3000.0]) < 2.0 and loss[6000.0] > -3.0, "speech up to 6 kHz goes through (3 kHz %.1f dB, 6 kHz %.1f dB)" % [loss[3000.0], loss[6000.0]])
	check(loss[10000.0] < -25.0, "hiss at 10 kHz is taken out (%.1f dB)" % loss[10000.0])


func test_radio_rules() -> void:
	print("Radio rules")
	check(Radio.signal_quality(10.0, 0.0) == 1.0 and Radio.signal_quality(55.0, 0.0) == 1.0, "clear at close range, and across a whole floor")
	check(Radio.signal_quality(90.0, 0.0) < 1.0 and Radio.signal_quality(90.0, 0.0) > 0.0, "fades with distance")
	check(Radio.signal_quality(Radio.MAX_RANGE + 1.0, 0.0) == 0.0, "nothing but static out of range")
	var near_entity := Radio.interference_at(Vector3.ZERO, [Vector3(2, 0, 0)])
	check(near_entity > 0.5 and Radio.interference_at(Vector3.ZERO, [Vector3(30, 0, 0)]) == 0.0, "entities nearby cause static, far ones don't")
	check(Radio.signal_quality(10.0, near_entity) < 0.5, "static near an entity drowns out a close teammate")
	var r := Radio.new()
	r.tick(Radio.TALK_TIME / 2.0, true)
	check(is_equal_approx(r.battery, 0.5) and r.transmitting, "talking drains the battery")
	r.tick(10.0, false)
	check(is_equal_approx(r.battery, 0.5), "listening doesn't")
	r.tick(Radio.TALK_TIME, true)
	check(not r.can_transmit() and not r.transmitting, "a dead battery can't transmit")
	r.recharge()
	check(r.can_transmit(), "fresh batteries bring it back")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var clean := Radio.degrade(_tone(600, 12000.0, 0.5), 1.0, rng)
	var noisy := Radio.degrade(_tone(600, 12000.0, 0.0), 0.0, rng)
	check(VoiceCodec.rms(clean) > 0.3 and VoiceCodec.rms(noisy) > 0.1, "a good signal carries the voice, a dead one is only static")
	var hiss := Radio.degrade(_tone(600, 12000.0, 0.0), 1.0, rng)
	check(VoiceCodec.rms(clean) > 15.0 * VoiceCodec.rms(hiss), "close up, the static is faint under the voice (voice %.3f, hiss %.3f)" % [VoiceCodec.rms(clean), VoiceCodec.rms(hiss)])


func test_voice_script() -> void:
	print("Voice script")
	var speakers_ok := true
	var scenes_ok := true
	for id in VoiceLines.LINES:
		var l: Dictionary = VoiceLines.LINES[id]
		if not VoiceLines.CHARACTERS.has(l["speaker"]):
			speakers_ok = false
		if VoiceLines.scene(l["scene"]).is_empty():
			scenes_ok = false
	check(speakers_ok, "every line's speaker has a character entry")
	var no_note := VoiceLines.LINES.keys().filter(func(id): return VoiceLines.LINES[id]["note"] == "")
	check(no_note.is_empty(), "every line has an acting note %s" % [no_note])
	# A line that runs straight on from the one before is cued by it.
	var unstaged := VoiceLines.LINES.keys().filter(func(id): return (VoiceLines.LINES[id].get("cue", "") == "") != VoiceLines.LINES[id].get("with_previous", false) or VoiceLines.LINES[id].get("action", "") == "")
	check(unstaged.is_empty(), "every line says what makes it play and what the speaker is doing %s" % [unstaged])
	var blocks: Array[Dictionary] = []
	for sc in VoiceLines.SCENES:
		blocks.append_array(VoiceLines.blocks(sc["id"]))
	var unjoined := []
	var block_ids := {}
	for b in blocks:
		for i in b["lines"].size():
			if VoiceLines.LINES[b["lines"][i]].get("with_previous", false) != (i > 0):
				unjoined.append(b["lines"][i])
		if block_ids.has(b["id"]):
			unjoined.append(b["id"])
		block_ids[b["id"]] = true
	check(unjoined.is_empty(), "a speech is one recording: each line that runs on joins its speaker's line before it %s" % [unjoined])
	var l0_tour := VoiceLines.blocks("l0_tour").map(func(b): return b["lines"])
	check(l0_tour.any(func(ls): return ls.has("l0_tour_1") and ls.has("l0_tour_2")), "the tour opens with one speech, not two recordings")
	var unset := VoiceLines.SCENES.filter(func(sc): return sc.get("setting", "") == "" or sc.get("setup", "") == "").map(func(sc): return sc["id"])
	check(unset.is_empty(), "every scene says where and when it is, and what's going on %s" % [unset])
	var thin := VoiceLines.CHARACTERS.keys().filter(func(sp): return VoiceLines.CHARACTERS[sp].get("background", "") == "" or VoiceLines.CHARACTERS[sp].get("tonight", "") == "")
	thin.append_array(VoiceLines.CREW.keys().filter(func(slug): return VoiceLines.CREW[slug].get("background", "") == "" or VoiceLines.CREW[slug].get("with_crew", "") == ""))
	check(thin.is_empty(), "every character has a background and a night for the actor %s" % [thin])
	check(scenes_ok, "every line belongs to a scene")

	var used := {}
	var unknown := []
	var unvoiced := []
	var id_re := RegEx.create_from_string("\"(l\\d+_[a-z0-9_]+)\"")
	var scene_re := RegEx.create_from_string("ids_in_scene\\(\"([a-z0-9_]+)\"\\)")
	var say_re := RegEx.create_from_string("say\\(\"(ROURKE|WARDEN|VALE|MERCER)\"")
	var sources := []
	for dir in ["res://scripts/levels/", "res://scripts/huddle/", "res://scripts/combat/"]:  # huddle: the book's chapter lines; combat: the news ending
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				sources.append(dir + f)
	for path in sources:
		var f: String = path.get_file()
		var src := FileAccess.get_file_as_string(path)
		for m in scene_re.search_all(src):
			if VoiceLines.scene(m.get_string(1)).is_empty():
				unknown.append(m.get_string(1))
			for id in VoiceLines.ids_in_scene(m.get_string(1)):
				used[id] = true
		for m in id_re.search_all(src):
			if VoiceLines.has_line(m.get_string(1)):
				used[VoiceLines.resolve(m.get_string(1))] = true
			elif VoiceLines.scene(m.get_string(1)).is_empty():
				unknown.append(m.get_string(1))
		for m in say_re.search_all(src):
			unvoiced.append("%s: %s" % [f, m.get_string(1)])
	check(unknown.is_empty(), "levels only play lines that are in the script %s" % [unknown])
	check(unvoiced.is_empty(), "character lines go through hud.line so recordings play %s" % [unvoiced])
	var unused := []
	for id in VoiceLines.LINES:
		if VoiceLines.scene(VoiceLines.LINES[id]["scene"]).get("wired", false) and not used.has(id) and not VoiceLines.LINES[id].has("cut"):
			unused.append(id)
	check(unused.is_empty(), "every line marked as in the game is played by a level %s" % [unused])
	# Every recording Augustine made has somewhere in the game that plays it.
	var unplayed := []
	for dir in DirAccess.get_directories_at(Voice.folder):
		for f in DirAccess.get_files_at(Voice.folder.path_join(dir)):
			if f.ends_with(".wav"):
				var id := f.get_basename()
				if VoiceLines.has_line(id) and not used.has(VoiceLines.resolve(id)) and not VoiceLines.LINES[VoiceLines.resolve(id)].has("cut"):
					unplayed.append(id)
	check(unplayed.is_empty(), "every recorded line has a play site %s" % [unplayed])

	var in_sync := FileAccess.get_file_as_string(ScriptDocs.SCRIPT_PATH) == ScriptDocs.script_markdown() \
		and FileAccess.get_file_as_string(ScriptDocs.RECORDING_LIST_PATH) == ScriptDocs.recording_list_markdown()
	check(in_sync, "docs/script/ matches voice_lines.gd (run tools/write_script_docs.gd)")
	var listed := true
	var recording_list := ScriptDocs.recording_list_markdown()
	for b in blocks:
		if not recording_list.contains("`%s`" % b["id"]):
			listed = false
	check(listed, "every recording is on the recording list")

	var docs := ScriptDocs.character_docs()
	var on_disk := {}
	for f in DirAccess.get_files_at(ScriptDocs.CHARACTERS_DIR):
		if f.ends_with(".md"):
			on_disk[ScriptDocs.CHARACTERS_DIR.path_join(f)] = true
	var chars_in_sync := on_disk.size() == docs.size()
	for path in docs:
		if FileAccess.get_file_as_string(path) != docs[path]:
			chars_in_sync = false
	check(chars_in_sync, "docs/script/characters/ matches voice_lines.gd (run tools/write_script_docs.gd)")
	var placed_once := []
	var wrong_file := []
	for b in blocks:
		var hits := 0
		var slug: String = VoiceLines.CHARACTERS[b["speaker"]]["slug"]
		for path in docs:
			if docs[path].contains("`%s.wav`" % b["id"]):
				hits += 1
				if not path.get_file().begins_with(slug):
					wrong_file.append(b["id"])
			for id in b["lines"]:
				if docs[path].contains("\"%s\"" % VoiceLines.LINES[id]["text"]) and not path.get_file().begins_with(slug) and not docs[path].contains(": \"%s\"" % VoiceLines.LINES[id]["text"]):
					wrong_file.append(id)
		# The shared crew lines are in every playable crew member's script.
		if hits != (VoiceLines.CREW.size() if b["speaker"] == "CREW" else 1):
			placed_once.append(b["id"])
	check(placed_once.is_empty(), "every recording is in exactly one character's script %s" % [placed_once])
	var bodies := {}
	var missing_barks := []
	var named := []
	for slug in VoiceLines.CREW:
		var m: Dictionary = VoiceLines.CREW[slug]
		bodies[m["body"]] = bodies.get(m["body"], 0) + 1
		if m["barks"].keys() != VoiceLines.BARKS.keys():
			missing_barks.append(slug)
		if not docs.has(ScriptDocs.CHARACTERS_DIR.path_join(VoiceLines.crew_dir(slug) + ".md")):
			missing_barks.append(slug + " (no script)")
	var crew_text: Array = VoiceLines.LINES.values().filter(func(l): return l["speaker"] == "CREW").map(func(l): return l["text"])
	for slug in VoiceLines.CREW:
		crew_text.append_array(VoiceLines.CREW[slug]["barks"].values())
		crew_text.append_array(VoiceLines.CREW[slug].get("props", {}).values().map(func(pl): return pl["text"]))
		for kind in VoiceLines.CREW[slug].get("idle", {}):
			crew_text.append_array(VoiceLines.idle_lines(slug, kind).map(func(il): return il["text"]))
	for slug in VoiceLines.CREW:
		var first: String = VoiceLines.CREW[slug]["name"].get_slice(" ", 0)
		for t in crew_text:
			if RegEx.create_from_string("\\b%s\\b" % first).search(t):
				named.append(first)
	check(bodies == {"woman": 6, "man": 6}, "six women and six men to play %s" % [bodies])
	check(missing_barks.is_empty(), "every crew member has every bark, and a script %s" % [missing_barks])
	check(named.is_empty(), "no crew line names a crew member: players type their own names %s" % [named])
	# Prop lines (Augustine 2026-12-14, approvals/prop-reactions-draft.md): the coffee
	# and the phone are everyone's, the radio June's and Walt's, the punch clock Marcus's.
	var speakers := {}
	for prop in VoiceLines.PROPS:
		speakers[prop] = VoiceLines.CREW.keys().filter(func(slug): return not VoiceLines.prop_line(slug, prop).is_empty())
	check(speakers.coffee.size() == 12 and speakers.phone.size() == 12 and speakers.radio == ["june", "walt"] and speakers.punch_clock == ["marcus"] and speakers.snack_jam == ["dana", "sam"] and speakers.scale == ["sam", "luis", "walt"],
		"every crew member reacts to the coffee and the phone; only June and Walt to the radio, only Marcus to the punch clock, only Dana and Sam to a jammed snack machine, only Sam, Luis and Walt to the receiving scale %s" % [speakers])
	check(VoiceLines.CREW.values().all(func(m): return m.get("props", {}).keys().all(func(k): return VoiceLines.PROPS.has(k))), "every prop line is for a known prop")
	var refusers: Array = VoiceLines.CREW.keys().filter(func(slug): return VoiceLines.prop_line(slug, "coffee").get("refuses", false))
	refusers.sort()
	check(refusers == ["june", "marcus", "mei", "rosa", "sam"], "five won't drink the boss's coffee, seven will %s" % [refusers])
	check(VoiceLines.prop_line("sam", "coffee")["text"] == "Nah. I don't want coffee." and VoiceLines.prop_line("rosa", "coffee")["text"] == "I'm not going to drink that. Neither are you.",
		"the coffee lines are word for word as approved")
	var crew_doc: String = docs[ScriptDocs.CHARACTERS_DIR.path_join(VoiceLines.crew_dir("marcus") + ".md")]
	check(crew_doc.contains("prop_punch_clock.wav") and crew_doc.contains("\"Ten years of these. Didn't miss it.\"") and not crew_doc.contains("prop_radio.wav"),
		"each crew member's script has their own prop lines and no one else's")
	# Stepped-out idle lines (Augustine 2026-12-14 22:16Z, approvals/stepped-out-lines-draft.md):
	# two each, his own three words for Priya, Mei and Marcus.
	check(VoiceLines.CREW.values().all(func(m): return m.get("idle", {}).keys().all(func(k): return VoiceLines.IDLE.has(k)))
		and VoiceLines.CREW.keys().all(func(slug): return VoiceLines.idle_lines(slug, "stepped_out").size() == 2),
		"every crew member has two stepped-out idle lines, and every idle line is a known kind")
	# Mercer's second tape (Augustine 2026-12-17 15:16Z, approvals/floor-14-tape-robot-draft.md).
	var tape2: Array = VoiceLines.ids_in_scene("l1_tape").map(func(id): return VoiceLines.get_line(id)["text"])
	check(tape2 == ["Harold Mercer. Again. I don't work here anymore. The robot doesn't know that.",
		"Every night this building copies itself onto tape. Every door, every badge, every name. Nothing it does is ever really gone.",
		"That's why my plans aren't on any of these. They're on paper, filed with the things nobody reads.",
		"If you got this out of that robot, you're good with your hands. You'll need that more than a badge.",
		"If I'm still around, I'll leave you another. If I'm not... you know where to look."]
		and docs.get(ScriptDocs.CHARACTERS_DIR.path_join("mercer.md"), "").contains("You'll need that more than a badge."),
		"Mercer's second tape is word for word as approved, and in his script")
	# WARDEN and the Custodian's short-circuit (Augustine 2026-12-23 23:40Z, approvals/floor-10-custodian-reboot-draft.md).
	check(VoiceLines.get_line("l4_custodian_down")["text"] == "POWER FAULT IN THE CHARGING BAY. CUSTODIAN OFFLINE. AUTOMATIC REBOOT SCHEDULED."
		and VoiceLines.get_line("l4_custodian_reboot")["text"] == "CUSTODIAN FAULT CLEARED. REBOOT COMPLETE. NORMAL DUTIES RESUMED."
		and VoiceLines.get_line("l4_custodian_reboot")["turn"] == "urgent"
		and VoiceLines.get_line("l4_custodian_reboot_tease")["text"] == "THE DAMAGE HAS BEEN BILLED TO YOUR EMPLOYER."
		and docs.get(ScriptDocs.CHARACTERS_DIR.path_join("warden.md"), "").contains("BILLED TO YOUR EMPLOYER"),
		"WARDEN's Custodian reboot lines are word for word as approved, and in its script")
	# Mercer's tape on the stairs above floor 10 (Augustine 2026-12-26 01:53Z, approvals/floor-10-stair-tape-draft.md).
	var tape3: Array = VoiceLines.ids_in_scene("l4_stair_tape").map(func(id): return VoiceLines.get_line(id)["text"])
	check(tape3 == ["Harold Mercer. If you climbed this far for a tape, you're either very curious or very lost.",
		"I take the stairs now. It runs the lifts, and it listens in them.",
		"Downstairs they're building it a pair of hands. They call it a custodian. Nobody's asked what it'll be told to tidy up.",
		"If you hear someone on the stairs behind you, don't stop to see who it is.",
		"Still here, for now. Keep moving."]
		and docs.get(ScriptDocs.CHARACTERS_DIR.path_join("mercer.md"), "").contains("Still here, for now. Keep moving."),
		"Mercer's stair tape is word for word as approved, and in his script")
	check(VoiceLines.idle_lines("priya", "stepped_out")[0]["text"] == "Hello...!" and VoiceLines.idle_lines("mei", "stepped_out")[0]["text"] == "Creepy."
		and VoiceLines.idle_lines("marcus", "stepped_out")[0]["text"] == "It looks like someone was just here.",
		"Augustine's own three stepped-out lines are word for word, with Priya, Mei and Marcus")
	check(crew_doc.contains("idle_stepped_out_1.wav") and crew_doc.contains("\"Nobody walks off a night shift and leaves the lamp on.\"") and not crew_doc.contains("\"Creepy.\""),
		"each crew member's script has their own idle lines and no one else's")
	check(ScriptDocs.recording_list_markdown().contains("`crew_mei/idle_stepped_out_1.wav`"), "the recording list has the idle lines")
	test_stepped_out_rules()
	check(wrong_file.is_empty(), "lines are only in their own character's script %s" % [wrong_file])
	var leaks := []
	for path in docs:
		for c in VoiceLines.CHARACTERS.values():
			if docs[path].contains(c["who"]):
				leaks.append("%s: who %s" % [path.get_file(), c["slug"]])
		for sc in VoiceLines.SCENES:
			if docs[path].contains(sc["context"]):
				leaks.append("%s: context %s" % [path.get_file(), sc["id"]])
	check(leaks.is_empty(), "actors' scripts leave out the team-only character notes %s" % [leaks])
	var sysop_voiced: bool = VoiceLines.CHARACTERS.has("SYSOP") or VoiceLines.LINES.values().any(func(l): return l["speaker"] == "SYSOP")
	# The crew can say the name on the screen; nobody voices or describes SYSOP.
	var sysop_named: Array = docs.keys().filter(func(path): return not path.get_file().begins_with("crew") and docs[path].to_upper().contains("SYSOP"))
	var warden_l0: Array = VoiceLines.LINES.keys().filter(func(id): return VoiceLines.LINES[id]["speaker"] == "WARDEN" and VoiceLines.scene(VoiceLines.LINES[id]["scene"])["level"] == 0)
	var cut: String = VoiceLines.get_line("l2_contain_1")["text"].trim_suffix("--")
	check(VoiceLines.get_line("l2_contain_2")["text"].begins_with(cut), "after its PA tape interrupts, WARDEN repeats its warning word for word")
	var renamed_ok := VoiceLines.RENAMED.keys().all(func(old): return not VoiceLines.LINES.has(old) and VoiceLines.LINES.has(VoiceLines.RENAMED[old]) and VoiceLines.get_line(old) == VoiceLines.LINES[VoiceLines.RENAMED[old]])
	check(renamed_ok, "old ids of moved lines still find the line under its new id")
	check(VoiceLines.CUT.all(func(id): return VoiceLines.has_line(id) and VoiceLines.get_line(id).is_empty()), "cut lines are known but play nothing")
	check(warden_l0.is_empty(), "WARDEN says nothing in Level 0 %s" % [warden_l0])
	check(not sysop_voiced and sysop_named.is_empty(), "SYSOP stays text-only and out of every actor's script %s" % [sysop_named])
	check(VoiceLines.held_back({"level": VoiceLines.REVEAL_LEVEL}) and VoiceLines.held_back({"level": 2, "reveal": true}) \
		and not VoiceLines.held_back({"level": 2}), "reveal scenes and late levels are held back for a later session")


class FakeHud extends Node:
	var said: Array = []

	func say(speaker: String, text: String, _seconds: float = -1.0, _turn: int = 0, start: Callable = Callable()) -> void:
		if start.is_valid():
			start.call()
		said.append([speaker, text])


func test_commentary() -> void:
	print("Crew commentary")
	var levels_src := ""
	for f in DirAccess.get_files_at("res://scripts/levels"):
		if f.ends_with(".gd"):
			levels_src += FileAccess.get_file_as_string("res://scripts/levels/" + f)
	var bad_ids := []
	var bad_docs := []
	var bad_puzzles := []
	var used := {Commentary.NUDGE2_FIRST: true, Commentary.NUDGE2: true, TerminalUI.NUDGE_LINE: true}  # (the screen plays that one)
	for pid in Commentary.NUDGES:
		var d: Dictionary = Commentary.NUDGES[pid]
		if not levels_src.contains('Puzzle.new("%s"' % pid):
			bad_puzzles.append(pid)
		var ids: Array = d.get("disc", {}).values() + d.get("errors", {}).values() + d.get("pay", [])
		var n1: Dictionary = d.get("n1", {})
		for k in ["seen", "unseen"]:
			if n1.has(k):
				ids.append(n1[k])
		var titles: Array = []
		if n1.has("doc"):
			titles.append(n1["doc"])
		for ev in d.get("disc", {}):
			if ev.begins_with("read:"):
				titles.append(ev.trim_prefix("read:"))
		for t in titles:
			if not levels_src.contains('"%s"' % t):
				bad_docs.append(t)
		for id in ids:
			used[id] = true
			if VoiceLines.get_line(id).get("speaker", "") != "CREW":
				bad_ids.append(id)
	check(bad_puzzles.is_empty(), "commentary only covers puzzles the levels have %s" % [bad_puzzles])
	check(bad_ids.is_empty(), "every commentary line is a crew line in the script %s" % [bad_ids])
	check(bad_docs.is_empty(), "commentary only points at papers that are in the levels %s" % [bad_docs])
	# Crew lines in a commentary scene ("l0_crew" and so on); the crew's book huddles are played elsewhere.
	var unused := VoiceLines.LINES.keys().filter(func(id): return VoiceLines.LINES[id]["scene"].ends_with("_crew") and not used.has(id))
	check(unused.is_empty(), "every crew commentary line has a moment to play %s" % [unused])

	var hud := FakeHud.new()
	var cc := Commentary.new()
	cc.hud = hud
	root.add_child(hud)
	root.add_child(cc)
	await process_frame
	var last := func() -> String: return hud.said[-1][1] if not hud.said.is_empty() else ""
	var text := func(id: String) -> String: return VoiceLines.get_line(id)["text"]

	cc.begin("controller")
	cc.mistake("reset")
	cc.mistake("")
	cc.tick(Commentary.QUIET_START_S - 1.0)
	check(hud.said.size() == 0, "no nudge in a puzzle's first seconds, even after two fails")
	cc.mistake("reset")
	check(last.call() == text.call("l1_cc_err_reset"), "the same mistake twice plays its error line")
	cc.mistake("reset")
	check(hud.said.size() == 1, "an error line plays once")
	cc.pause(true)
	cc.tick(100.0)
	cc.pause(false)
	cc.typing(true)
	cc.tick(100.0)
	cc.typing(false)
	check(hud.said.size() == 1 and cc.clock < Commentary.NUDGE1_S, "the nudge clock stops in cut-scenes and while someone types")

	cc.begin("stuck_doors")  # floor 14's first step: its Nudge 1 is about the zone
	cc.since_line = INF
	cc.tick(Commentary.NUDGE1_S)
	check(last.call() == text.call("l1_cc_nudge1_a"), "Nudge 1 points at the room before the paper is found")
	cc.tick(Commentary.COOLDOWN_S - 1.0)
	cc.mistake()
	cc.mistake()
	cc.tick(0.5)
	check(last.call() == text.call("l1_cc_nudge1_a"), "nothing plays inside the cooldown")
	cc.tick(1.0)
	check(last.call() == text.call(Commentary.NUDGE2_FIRST), "after two fails Nudge 2 points at SYSOP")
	var count: int = hud.said.size()
	cc.tick(1000.0)
	check(hud.said.size() == count and cc.nudges == Commentary.MAX_NUDGES, "at most two nudges per puzzle")

	cc.read("NOC SHIFT LOG")
	check(last.call() == text.call("l1_cc_log"), "reading a paper plays its discovery line")
	cc.read("NOC SHIFT LOG")
	check(hud.said.size() == count + 1, "a discovery plays once")
	cc.begin("stuck_doors")  # floor 14's first step: its Nudge 1 is about the zone
	cc.since_line = INF
	cc.tick(Commentary.NUDGE1_S)
	check(last.call() == text.call("l1_cc_nudge1_b"), "once the paper is found, Nudge 1 points at it")

	cc.begin("lab_door", true)
	cc.since_line = INF
	cc.tick(Commentary.NUDGE2_TIMED_S)
	check(last.call() == text.call(Commentary.NUDGE2), "under a timer Nudge 1 is skipped, and later Nudge 2s don't repeat the first one")
	cc.solved()
	check(last.call() == text.call("l2_cc_door_pay") and cc.case_id == "", "solving plays the payoff and stops the nudges")

	cc.hold(true)
	cc.read("Fire interlock")
	check(last.call() != text.call("l1_cc_hot_plate"), "commentary waits while other dialogue plays")
	cc.hold(false)
	check(last.call() == text.call("l1_cc_hot_plate"), "a waiting discovery plays once the dialogue is over")
	check(Commentary.kind_of({"ok": false, "error": "no such table: door"}) == "table" \
		and Commentary.kind_of({"ok": false, "error": "no such column: ext"}) == "column", "failed queries are sorted into mistakes")
	cc.queue_free()
	hud.queue_free()


## A 16-bit mono WAV of tone bursts and silences, as [seconds, loud] pairs.
func _speech_wav(path: String, parts: Array) -> void:
	var rate := 8000
	var data := PackedByteArray()
	for p in parts:
		var at := data.size()
		var n := int(p[0] * rate)
		data.resize(at + n * 2)
		for i in n:
			data.encode_s16(at + i * 2, int(sin(TAU * 220.0 * i / rate) * 12000.0) if p[1] else 0)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.save_to_wav(path)


func _wav_seconds(path: String) -> float:
	var bytes := FileAccess.get_file_as_bytes(path)
	return 0.0 if bytes.size() < 44 else (bytes.size() - 44) / 2.0 / 8000.0


func test_voice_split() -> void:
	print("Voice block splitting")
	var dir := "user://voice_split_test"
	DirAccess.make_dir_recursive_absolute(dir)
	var take := dir.path_join("take.wav")
	# Two lines, the first with a short gap between its words, a long pause between them.
	_speech_wav(take, [[0.3, false], [0.5, true], [0.15, false], [0.4, true], [1.0, false], [0.6, true], [0.3, false]])
	var outs := [dir.path_join("a.wav"), dir.path_join("b.wav")]
	var err := VoiceSplit.split_file(take, outs)
	var a := _wav_seconds(outs[0])
	var b := _wav_seconds(outs[1])
	check(err == "" and absf(a - 1.85) < 0.05 and absf(b - 1.4) < 0.05, "a take is cut at its long pause, not between words (%s %.2f s, %.2f s)" % [err, a, b])
	check(VoiceSplit.split_file(take, [outs[0], outs[1], dir.path_join("c.wav"), dir.path_join("d.wav")]) != "", "a take with too few pauses for its lines isn't cut")
	# The tool finds an actor's block recording by its file name and cuts it into the lines.
	var block: Dictionary = VoiceLines.blocks("l0_tour").filter(func(bl): return bl["lines"].has("l0_tour_1"))[0]
	DirAccess.make_dir_recursive_absolute(dir.path_join("rourke"))
	var parts := [[0.3, false]]
	for i in block["lines"].size():
		parts.append_array([[0.6, true], [1.0, false]])
	_speech_wav(dir.path_join("rourke").path_join(block["id"] + ".wav"), parts)
	var log := VoiceSplit.split_all(dir)
	var cut: bool = block["lines"].all(func(id): return FileAccess.file_exists(dir.path_join("rourke").path_join(id + ".wav")))
	check(log.size() == 1 and cut, "the split tool cuts a block recording into one file per line %s" % [log])
	check(not FileAccess.file_exists(dir.path_join("rourke").path_join(block["id"] + ".wav")) and FileAccess.file_exists(dir + "_takes/rourke/%s.wav" % block["id"]) and FileAccess.file_exists(dir + "_takes/.gdignore"), "the whole take is kept out of the game once it's cut")
	DirAccess.remove_absolute(dir + "_takes/.gdignore")
	for d in [dir.path_join("rourke"), dir + "_takes/rourke", dir + "_takes", dir]:
		for f in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(f))
		DirAccess.remove_absolute(d)


func test_voice_playback() -> void:
	print("Voice playback")
	var real_folder := Voice.folder
	Voice.folder = "user://voice_test/"
	DirAccess.make_dir_recursive_absolute(Voice.folder)
	var wav_path := Voice.folder.path_join("l0_greet_1.wav")
	if FileAccess.file_exists(wav_path):
		DirAccess.remove_absolute(wav_path)
	var voice := Voice.new()
	root.add_child(voice)
	await process_frame
	check(Voice.path_for("l0_greet_1") == "" and voice.play("l0_greet_1") == 0.0, "a line with no recording stays silent")
	# Half a second of 16-bit mono silence stands in for a recording.
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050)
	wav.data = data
	wav.save_to_wav(wav_path)
	check(Voice.path_for("l0_greet_1") == wav_path, "a dropped-in recording is found by its line id")
	var wait := voice.play("l0_greet_1")
	check(absf(wait - (0.5 + Voice.TAIL)) < 0.05, "the line lasts as long as its recording (%.2f s)" % wait)
	check(voice.is_playing(), "the recording plays")
	check(voice._player.bus == Sfx.VOICE, "Rourke plays on the Voice bus, without the PA filter")
	DirAccess.remove_absolute(wav_path)
	DirAccess.make_dir_recursive_absolute(Voice.folder.path_join("rourke"))
	var take2 := Voice.folder.path_join("rourke/l0_greet_1_take2.wav")
	wav.save_to_wav(take2)
	check(Voice.path_for("l0_greet_1") == "", "a second take alone isn't played")
	var actor_path := Voice.folder.path_join("rourke/l0_greet_1.wav")
	wav.save_to_wav(actor_path)
	check(Voice.path_for("l0_greet_1") == actor_path, "an actor's file in the character's folder is found")
	DirAccess.remove_absolute(take2)
	DirAccess.remove_absolute(actor_path)
	wav.save_to_wav(wav_path)
	var warden_path := Voice.folder.path_join("l2_sealed.wav")
	wav.save_to_wav(warden_path)
	voice.play("l2_sealed")
	check(voice._player.bus == Voice.PA_BUS and AudioServer.get_bus_index(Voice.PA_BUS) >= 0, "WARDEN plays through the PA speaker sound")
	var pa_path := Voice.folder.path_join("l0_pa_1.wav")
	wav.save_to_wav(pa_path)
	voice._player.bus = &"Master"
	voice.play("l0_pa_1")
	check(voice._player.bus == Voice.PA_BUS, "the building's announcements play through the PA speaker sound too")
	var pa_bus := AudioServer.get_bus_index(Voice.PA_BUS)
	var voice_bus := AudioServer.get_bus_index(Sfx.VOICE)
	check(AudioServer.get_bus_send(pa_bus) == Sfx.VOICE and voice_bus != -1 and voice_bus < pa_bus, "the PA feeds the Voice bus, so the Voices slider covers WARDEN too")
	var hall: AudioEffectReverb = null
	for i in AudioServer.get_bus_effect_count(pa_bus):
		if AudioServer.get_bus_effect(pa_bus, i) is AudioEffectReverb:
			hall = AudioServer.get_bus_effect(pa_bus, i)
	check(hall != null and hall.room_size >= 0.8 and hall.predelay_msec > 0.0 and hall.dry >= 1.0, "the PA echoes like a big empty hall without burying the voice")
	voice.queue_free()
	DirAccess.remove_absolute(wav_path)
	DirAccess.remove_absolute(warden_path)
	DirAccess.remove_absolute(pa_path)
	Voice.folder = real_folder


func test_pause_holds_subtitles() -> void:
	print("Pause holds subtitles")
	var hud := HUD.new()
	root.add_child(hud)
	await process_frame
	hud.say("ROURKE", "Front desk is this way.", 0.3)
	paused = true
	await create_timer(0.6).timeout  # this wait runs through the pause
	check(hud._subtitle.text != "", "a subtitle stays up while the game is paused")
	paused = false
	await create_timer(0.6).timeout
	check(hud._subtitle.text == "", "and clears once its time has run after unpausing")
	hud.queue_free()


## Augustine's v0.9-beta2 note: lines must not pile on top of each other
## (plan/text-spacing-proposal.md).
func test_lines_take_turns() -> void:
	print("Lines take turns")
	var hud := HUD.new()
	root.add_child(hud)
	await process_frame
	hud.say("ROURKE", "First.", 0.4)
	hud.say("INES", "Second.", 0.4)
	await create_timer(0.1).timeout
	check(hud._subtitle.text == "ROURKE: First.", "the first line plays")
	await create_timer(0.6).timeout  # 0.7 s: the first ended at 0.4, and the next speaker waits 1.2 s
	check(hud._subtitle.text == "", "a breath between two speakers, nothing on top")
	await create_timer(1.1).timeout  # 1.8 s
	check(hud._subtitle.text == "INES: Second.", "then the second line, in order")
	await create_timer(0.5).timeout
	check(hud.quiet(), "and the queue is empty after")

	await create_timer(1.3).timeout
	hud.say("ROURKE", "A long speech about the front desk.", 1.0)
	await create_timer(0.2).timeout
	hud.say("WARDEN", "LOCKDOWN.", 0.4, HUD.Turn.URGENT)
	await process_frame
	check(hud._subtitle.text == "WARDEN: LOCKDOWN.", "a threat starting cuts across")
	await create_timer(1.6).timeout

	hud.stale_after = 0.3
	hud.say("ROURKE", "Still talking.", 1.0)
	var said := [false]
	var bark := func():
		await hud.say("CREW", "Nice.", 0.3, HUD.Turn.CAN_WAIT, func() -> float:
			said[0] = true
			return 0.0)
	bark.call()
	await create_timer(1.5).timeout
	check(not said[0] and hud._subtitle.text != "CREW: Nice.", "a line that can wait is dropped rather than played late")
	await create_timer(1.3).timeout
	hud.say("CREW", "Quiet now.", 0.3, HUD.Turn.CAN_WAIT)
	await create_timer(0.1).timeout
	check(hud._subtitle.text == "CREW: Quiet now.", "and plays at once when it's quiet")
	check(Voice.read_time("x".repeat(150)) == 11.0 and Voice.read_time("Hi.") == 2.0,
		"unvoiced lines stay up at 15 characters a second")
	hud.queue_free()


## Notices take turns too: one at a time, no repeats, "Notebook updated" last and
## folded in (plan/text-spacing-proposal.md).
func test_notices_take_turns() -> void:
	print("Notices take turns")
	var hud := HUD.new()
	root.add_child(hud)
	await process_frame
	hud.notice("CS-41 locks.", 2.5, ThemeUtil.AMBER, HUD.Turn.NORMAL)
	hud.notice("Down the hall, a lock drops.", 2.5, ThemeUtil.AMBER, HUD.Turn.NORMAL)
	await process_frame
	check(hud._notice.text == "CS-41 locks.", "the first notice goes up")
	await create_timer(0.8).timeout
	check(hud._notice.text == "CS-41 locks.", "the level's next news doesn't wipe it straight away")
	await create_timer(1.0).timeout  # 1.8 s
	check(hud._notice.text == "Down the hall, a lock drops.", "it gets its turn after")
	hud.notice("CS-41 locks.", 2.5, ThemeUtil.AMBER, HUD.Turn.NORMAL)
	await create_timer(1.8).timeout
	check(hud._notice.text == "Down the hall, a lock drops.", "the same news again within 20 seconds is dropped")
	hud.notice("Locked.", 2.0)
	await process_frame
	check(hud._notice.text == "Locked.", "the answer to something the player just did goes up at once")
	hud.notice("A lock drops.", 2.0, ThemeUtil.AMBER, HUD.Turn.NORMAL)
	hud.notice(HUD.NOTEBOOK_NOTICE, 3.0)
	await process_frame
	check(hud._notice.text == "Locked." and not hud._notebook_tag.visible, "\"Notebook updated\" waits behind the other notices")
	await create_timer(1.7).timeout
	check(hud._notice.text == "A lock drops." and hud._notebook_tag.visible, "then folds in under the last one instead of wiping it")
	hud.notice(HUD.NOTEBOOK_NOTICE, 3.0)
	await create_timer(0.1).timeout
	check(hud._notice.text == "A lock drops.", "and says it at most once every 10 seconds")
	hud._notice.modulate.a = 0.0
	hud._notebook_last = -1000.0
	hud.notice(HUD.NOTEBOOK_NOTICE, 3.0)
	await process_frame
	check(hud._notice.text == InputGlyphs.text(HUD.NOTEBOOK_NOTICE), "with nothing else up, it goes up on its own")
	hud.stale_after = 0.5
	hud.notice("Someone's at the door.", 3.0)
	hud.notice("The lights hum.", 2.0, ThemeUtil.AMBER, HUD.Turn.CAN_WAIT)
	await create_timer(1.8).timeout
	check(hud._notice.text == "Someone's at the door.", "news that can wait is dropped once it's stale")
	hud.queue_free()


func test_screens_fill_window() -> void:
	print("Menu screens")
	var win := root.get_visible_rect().size
	for path in ["res://scenes/main_menu.tscn", "res://scenes/field_notes.tscn", "res://scenes/lobby.tscn"]:
		var screen: Control = load(path).instantiate()
		root.add_child(screen)
		await process_frame
		await process_frame
		check(screen.size.is_equal_approx(win), "%s fills the window (%s vs %s)" % [path.get_file(), screen.size, win])
		var inside := true
		for b in screen.find_children("*", "Button", true, false):
			var r: Rect2 = b.get_global_rect()
			if r.position.x < 0 or r.position.y < 0 or r.end.x > win.x or r.end.y > win.y:
				inside = false
		check(inside, "%s buttons are fully on screen" % path.get_file())
		if path.ends_with("lobby.tscn"):
			var tag: Label = screen.find_child("Version", true, false)
			var want := "v%s" % ProjectSettings.get_setting("application/config/version", "")
			check(tag != null and want.length() > 1 and tag.text == want and tag.is_visible_in_tree() and Rect2(Vector2.ZERO, win).encloses(tag.get_global_rect()), "the lobby shows the game's version (%s) on screen" % want)
		screen.queue_free()
		await process_frame


## The ground floor's lesson in reading the room: whatever carries a word the case
## in hand needs shines until this player has read it.
func test_clue_papers_shine() -> void:
	print("Floor G: clues shine until they're read")
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])
	for i in 20:
		await physics_frame
	var card := _doc(level, "ScanRight")
	var order_note: Node = level.find_children("*", "Document", true, false).filter(func(d): return d.plain_text().contains("ORDER matters."))[0]
	check(level._clue_papers.any(func(pair): return pair[0] == card and pair[1] == "memo"), "the scanner card is registered as the first case's clue")
	check(not card.shining(), "nothing shines before there's a case")
	_game().open_case("memo", "What does Dr. Vale's shredded memo say?", ["memo_fragments"], level.OBJ_MEMO)
	level._shine_clue_papers()
	check(card.shining() and card.find_child("Shine", true, false) is MeshInstance3D, "with the case open, the paper it needs shines")
	check(not order_note.shining(), "a paper for a later case stays as it is")
	order_note.get_prompt(level.player)
	check(not level._shine_told, "looking at a paper that isn't shining says nothing")
	card.get_prompt(level.player)
	check(level._shine_told, "the first shining paper looked at puts the line about pressing E to read it on screen")
	card._on_used(level.player)
	await process_frame
	check(not card.shining() and card.find_child("Shine", true, false) == null, "reading it takes the shine away")
	level._shine_clue_papers()
	check(not card.shining(), "and it never comes back")
	level.queue_free()
	await process_frame


## The pause menu: five buttons and nothing else on its first page, so the way out
## can't end up below the bottom of a short window, with audio and controls behind
## their own buttons.
func test_pause_menu() -> void:
	print("Pause menu")
	var level = load("res://scenes/movement_gym.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var main: VBoxContainer = level._pause_pages["main"]
	var names := []
	for b in main.get_children():
		names.append((b as Button).text)
	check(names == ["Resume", "Restart", "Audio", "Controls", "Graphics", "Exit"], "the pause menu is resume, restart, audio, controls, graphics, exit (%s)" % [names])
	check(main.get_combined_minimum_size().y < 400.0 and level._pause.find_children("*", "ScrollContainer", true, false).size() == 1,
		"its first page is short enough for a small window, and scrolls if it isn't (%s px)" % main.get_combined_minimum_size().y)
	level._toggle_pause()
	await process_frame
	await process_frame
	var win := root.get_visible_rect().size
	var inside := true
	for b in level._pause.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not Rect2(Vector2.ZERO, win).encloses(b.get_global_rect()):
			inside = false
	check(inside, "every button on it is fully on screen")
	var pages: Control = level._pause.find_child("Pages", true, false)
	check(absf(pages.get_global_rect().get_center().x - win.x / 2.0) < 2.0, "it sits in the middle of the window, not against the left edge (%s)" % pages.get_global_rect())
	check(level._pause_at == "main" and not level._pause_pages["audio"].visible, "it opens on that first page")
	level._show_pause_page("audio")
	await process_frame
	var faders: Node = level._pause_pages["audio"].find_child("Volume", true, false)
	check(faders != null and faders.is_visible_in_tree() and level._pause_pages["audio"].find_child("Back", true, false) != null,
		"Audio opens the volume sliders, with a way back")
	level._show_pause_page("controls")
	await process_frame
	var keys: Label = level._pause_pages["controls"].find_child("ControlSettings", true, false).get_child(2)
	check(keys.text == SettingsPanel.CONTROLS and not level._pause_pages["audio"].visible, "Controls opens the key list instead")
	level._show_pause_page("graphics")
	await process_frame
	var levels: Node = level._pause_pages["graphics"].find_child("Levels", true, false)
	check(levels != null and levels.is_visible_in_tree() and levels.get_child_count() == 3 and level._pause_pages["graphics"].find_child("Back", true, false) != null,
		"Graphics opens the quality setting (Low, Medium, High), with a way back")
	level._show_pause_page("main")
	level._toggle_pause()
	paused = false
	level.queue_free()
	await process_frame


## The Levels screen: floors the crew has reached, and a way into the rest while the
## game is still in development.
func test_level_select() -> void:
	print("Levels screen")
	check(LevelSelect.reached([]) == 1, "a new player can only start on the ground floor")
	check(LevelSelect.reached(["achievement:floor_g"]) == 2, "finishing the ground floor opens floor 14")
	check(LevelSelect.reached(["achievement:floor_g", "achievement:floor_14", "achievement:floor_22"]) == 4, "and so on up the building")
	check(LevelSelect.testing() and ProjectSettings.get_setting("game/levels_any_floor") == true, "in a playtest build, the levels_any_floor setting lets playtesters open any floor")
	ProjectSettings.set_setting("game/levels_any_floor", false)
	check(not LevelSelect.testing(), "with the setting off, only reached floors open")
	ProjectSettings.set_setting("game/levels_any_floor", true)
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	check(menu.find_child("Settings", true, false) is Button, "the title screen has a Settings button")
	var mid := root.get_visible_rect().size.x / 2.0
	var column: Control = menu.find_child("Menu", true, false)
	check(absf(column.get_global_rect().get_center().x - mid) < 2.0, "the title screen's buttons sit in the middle of the window, not against the left edge (%s)" % column.get_global_rect())
	var panel: MenuModal = LevelSelect.open(menu)
	await process_frame
	await process_frame
	check(absf(panel.box.get_global_rect().get_center().x - mid) < 2.0, "and so does the Levels list (%s)" % panel.box.get_global_rect())
	var rows := panel.box.find_children("*", "Button", true, false)
	check(rows.size() == LevelSelect.FLOORS.size() + 2, "it lists every floor, the movement gym and a way back (%d rows)" % rows.size())
	check(rows[0].text == "Ground floor" and rows[1].text.ends_with("(not reached yet)") and not rows[1].disabled,
		"the floors nobody has reached say so, and still open in a development build")
	# The garage's nav bar opens the same screen and takes the floor picked (lobby.gd).
	var picked := []
	var handed: MenuModal = LevelSelect.open(menu, func(key): picked.append(key))
	handed.box.find_children("*", "Button", true, false)[0].pressed.emit()
	check(picked == ["level_0"], "opened with somewhere to send it, it hands over the floor instead of starting there")
	menu.find_child("Settings", true, false).pressed.emit()
	await process_frame
	check(menu.find_child("Volume", true, false) != null and menu.find_child("InWorldUI", true, false) != null, "and Settings has the same audio and controls pages as the pause menu")
	menu.queue_free()
	await process_frame


func test_level_0_scene() -> void:
	var G = _ground_floor()
	print("Level 0 scene")
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	check(level.player != null and level.player.is_inside_tree(), "level 0 loads with a player")
	var version: Label = level._pause.find_child("Version", true, false)
	var want_version := "v%s" % ProjectSettings.get_setting("application/config/version", "")
	check(want_version.length() > 1 and version != null and version.text == want_version, "the pause menu shows the game's version (%s)" % want_version)
	check(level.player.global_position.z > 14.0 and level.player.global_position.y > 0.3, "player starts inside the van")
	check(level.player.is_sitting() and level.player.sit_held, "sitting in their seat, belted in: Space and Z don't stand them up")
	for i in 30:
		await physics_frame  # done settling onto the cushion
	var van_seat: Node3D = level.player.seat
	check(van_seat is Seat and van_seat.name == "VanSeat" and absf(level.player.global_position.y - van_seat.global_position.y) < 0.1,
		"sat up on the seat's cushion, as on the garage couch, not down on the van floor (%.2f m above the floor)" % (level.player.global_position.y - level.player._sit_from.origin.y if level.player.get("_sit_from") else 0.0))
	var lobby_floor: Node3D = level.geo.get_node("Floor")
	check(G.LOBBY.has_point(Vector2(lobby_floor.position.x, lobby_floor.position.z)) and SfxSteps.surface_of(lobby_floor) == "carpet", "the lobby is carpet underfoot")
	var flickering := 0
	for id in ["lobby", "hall"]:
		for l in level.lights[id]:
			for c in l.get_children():
				if c is FlickerLight:
					flickering += 1
	check(flickering == 0 and level.lights["lobby"].size() >= 6, "lobby and hall lights are steady")
	check(not level.front_doors.is_open, "front doors start closed")
	check(level.van_seats.size() == 6, "the van seats six")
	check(level.player.seat == level.van_seats[0].seat, "solo play starts in the driver's seat, where you got in at home base")
	_game().van_seating.assign([7, level.multiplayer.get_unique_id()])
	check(level.seat_for(0) == 1, "each player arrives in the seat they took at home base")
	_game().van_seating.clear()
	level.player.global_transform = level.seat_spawn(1)  # the rest climbs out of the passenger side
	check(level.player.seated and level.find_children("Windscreen", "", true, false).size() == 1, "players start belted in, behind a solid windscreen")
	check(level.rourke.global_position.distance_to(level.ROURKE_OUTSIDE) < 0.3 and level.rourke.visible, "Rourke is already waiting outside the front doors")
	var exits: Array = level.van_seats.map(func(s): return s.exit)
	check(exits.count("side") == 4 and exits.has("w") and exits.has("e"), "two front doors and a side door for the rear bench")
	level.players_needed = 2
	var mate := Player.new()
	level.add_child(mate)
	mate.global_transform = level.seat_spawn(4)
	level.ready_up(level.player, 1)
	check(not level._intro_started, "one of two ready players doesn't start the intro")
	level.ready_up(mate, 1)
	check(not level.ready_players.has(mate), "a seat can only be readied once")
	level.van_seats[4].buckle.interact(mate)
	check(level._intro_started and level.ready_players[mate] == 4, "the second player's buckle starts the intro")
	await create_timer(0.55).timeout
	# Sitting in the seat, the handle is about level with your eyes, not below them.
	check(level.player.rotation.y < -1.0 and level.player.head.rotation.x < 0.2 and level.player.head.rotation.x > -0.6,
		"climbing out, the camera turns to the door handle beside them (yaw %.2f, pitch %.2f)" % [level.player.rotation.y, level.player.head.rotation.x])
	var look := InputEventMouseMotion.new()
	look.relative = Vector2(-5000, 0)
	var held_yaw: float = level.player.rotation.y
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	level._unhandled_input(look)
	var turned: float = level.player.rotation.y - held_yaw
	check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or absf(turned - level.LOOK_YAW) < 0.01, "the mouse can look around a little while climbing out, no further (%.2f)" % turned)
	await create_timer(2.95).timeout
	var pos: Vector3 = level.player.global_position
	check(pos.x > 3.5 and pos.y < 0.3 and not level.player.input_locked, "readying up climbs the player out of the van (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z])
	check(not level.player.seated and not level.player.sit_held and not level.player.is_sitting(), "out of the van, the player is on their feet and can walk again")
	var mpos: Vector3 = mate.global_position
	check(mpos.x > 3.5 and mpos.y < 0.3 and not mate.input_locked, "a rear-bench player climbs out of the side door (%.1f, %.1f, %.1f)" % [mpos.x, mpos.y, mpos.z])
	mate.queue_free()
	level.player.global_position = G.FRONT_AT + Vector3(0, -1.2, 4.55)  # on the path to the front doors
	await create_timer(3.5).timeout
	check(level.front_doors.is_open and level.rourke.global_position.z > 7.5, "Rourke comes out to meet the crew")
	level.desk_terminal.enabled = true
	level.terminal_ui.terminal = level.desk_terminal
	level.terminal_ui.run("SELECT * FROM table_name;")
	check(not level.peek_puzzle.solved and TerminalUI._plain(level.desk_terminal.transcript[-1]).contains("table_name is a blank. the real name is handwritten on the ScanRight card."), "typing table_name literally gets SYSOP pointing at the ScanRight card")
	level.terminal_ui.run("SELECT * FROM nonsense")
	check(not TerminalUI._plain(level.desk_terminal.transcript[-1]).contains("ScanRight"), "other missing tables get the usual explanation")
	level.terminal_ui.run("SELECT * FROM memo_fragments")
	check(level.peek_puzzle.solved, "terminal run solves the peek")
	var nudge: Array = Array(level.desk_terminal.transcript).filter(func(l): return l.contains("ORDER BY"))
	check(not nudge.is_empty() and nudge.all(func(l): return not l.contains("piece_no")), "SYSOP's nudge points at the numbering column without naming it")
	level.terminal_ui.run("SELECT * FROM memo_fragments ORDER BY piece_no DESC")
	check(not level.memo_puzzle.solved and Array(level.desk_terminal.transcript).any(func(l): return l.contains("memo backwards")), "a memo sorted DESC doesn't count, and SYSOP says why")
	level.terminal_ui.run("SELECT * FROM memo_fragments ORDER BY piece_no")
	check(level.memo_puzzle.solved, "terminal run solves the memo")
	level.terminal_ui.run("SELECT * FROM visitors ORDER BY signed_in DESC LIMIT 1")
	check(not level.visitor_puzzle.solved and TerminalUI._plain(level.desk_terminal.transcript[-1]).contains("one row further down"), "the visitor log cut to LIMIT 1 shows only the crew, and SYSOP says Vale is one row down")
	level.terminal_ui.run("SELECT * FROM visitors ORDER BY signed_in DESC LIMIT 3")
	check(not level.visitor_puzzle.solved and level.visitor_puzzle.matches(level.db, level.db.execute("SELECT * FROM visitors ORDER BY signed_in DESC LIMIT 3")), "LIMIT 3 reaches Vale's row; pointing at her name is what answers it (G15)")
	check(_game().query_log.size() >= 2 and _game().concepts_learned.has("ORDER BY"), "queries are logged for Field Notes")
	_check_l0_documents(level)
	# Walking into the west end of the counter vaults you over it, and back again.
	level.rourke.walk_to(level.DESK_SPOT)
	var lp: Player = level.player
	lp.local_control = false  # driven by the test, not the keyboard
	lp.global_position = G.by_desk(-3.6, 1.4, 0.05)
	lp.rotation.y = 0.0
	await create_timer(0.3).timeout
	lp.controls.move = Vector2(0, -1)
	var vaulted := false
	for i in 120:
		lp.controls.jump = not vaulted and lp.global_position.z < G.DESK.z + 0.9  # W + Space at the counter
		await physics_frame
		vaulted = vaulted or lp.state == Player.Move.VAULT
	pos = lp.global_position
	check(vaulted and pos.z < G.DESK.z - 0.6 and pos.y < 0.3, "W + Space at the counter vaults you over to the back (%.1f, %.1f, %.1f)" % [pos.x, pos.y, pos.z])
	lp.rotation.y = PI
	lp.global_position.z = G.DESK.z - 1.6
	vaulted = false
	for i in 120:
		lp.controls.jump = not vaulted and lp.global_position.z > G.DESK.z - 0.9
		await physics_frame
		vaulted = vaulted or lp.state == Player.Move.VAULT
	check(vaulted and lp.global_position.z > G.DESK.z + 0.6, "and back to the lobby side")
	lp.controls.move = Vector2.ZERO
	lp.local_control = true
	# Let the greeting on the steps finish and the crew come inside first, as in play.
	for i in 1800:
		if level.sync._gates.has("inside"):
			break
		await physics_frame
	check(level.sync._gates.has("inside"), "Rourke greets the crew outside, then they all come in")
	# Rourke walks the crew down the hall himself; nothing blocks the way.
	level._leave_lobby()
	await process_frame
	check(is_instance_valid(level.walkies) and not level.player.inventory.has("radio"), "the story moves on without anyone taking a walkie-talkie: they're optional")
	level.walkies.enabled = true
	level.walkies.stock(1)
	level.walkies.interact(level.player)
	await process_frame
	check(level.player.inventory.has("radio") and level.player.inventory.hotbar.has("radio"), "your walkie-talkie goes on the hotbar")
	check(level.walkies.models.all(func(m): return not m.visible) and level.geo.get_node_or_null("ChargingDock") != null, "and leaves its charger empty on the table")
	check(level.walkies.get_prompt(level.player) == "You already have a walkie-talkie.", "and you can't take a second")
	var panel: Node3D = level.elevator.art.get_node("ButtonPanel") if level.elevator.art else null
	check(panel == null or level.elevator.button.global_position.distance_to(panel.global_position) < 0.35, "the elevator's button is pressed where its panel is drawn")
	for i in 4000:  # the PA's escort tape and Rourke's cover come first, after any lines still waiting their turn
		if level.shutter.is_open:
			break
		await physics_frame
	check(level.shutter.is_open, "Rourke opens the hall shutter all the way (Rourke at %s)" % level.rourke.global_position)
	level.player.global_position = Vector3(G.HALL.position.x + 0.2, 0.1, G.HALL_Z)
	for i in 60:
		await physics_frame
	check(level.rourke.state == Rourke.State.WALK and level.rourke._walk_target.x > 20.0, "Rourke leads the way down the hall to Server Room A")
	# No pipes in the hall any more: it's a plain walk to the room.
	check(level.find_children("CableTray", "", true, false).is_empty(), "the hall to Server Room A is clear")
	# The air return: the grate comes off by hand, then it's a crawl to the closet.
	check(level.vent_grate.enabled, "the air return has a grate on it")
	level._on_vent_grate()
	check(not level.vent_grate.enabled and level.find_children("*", "MovementVolume", true, false).any(func(v): return v.kind == MovementVolume.Kind.VENT), "the grate comes off, and the duct behind it is a crawlspace")
	var crawler: Player = level.player
	var was_seated := crawler.seated
	crawler.seated = false
	crawler.local_control = false
	crawler.global_position = Vector3(G.LOBBY.position.x + 1.0, 0.1, G.VENT_Z)
	crawler.rotation.y = PI / 2  # facing the air return
	crawler.controls.crouch = true
	crawler.controls.move = Vector2(0, -1)
	for i in 360:
		await physics_frame
	check(crawler.global_position.x < -14.0, "holding crouch and walking in crawls all the way through to the closet (x %.1f)" % crawler.global_position.x)
	crawler.controls.crouch = false
	crawler.controls.move = Vector2.ZERO
	crawler.seated = was_seated
	crawler.local_control = true
	# Ordinary hinged doors open and shut with E; Server Room A's is a badge door.
	check(level.exit_door.get_prompt(crawler) == "Locked", "Server Room A's door says it's locked")
	level.exit_door.interact(crawler)
	check(not level.exit_door.is_open, "and E doesn't open it: only Rourke's badge does")
	var plain := Door.create(level, "TEST-PLAIN", Vector3(30, 1.2, 30), Vector3(0.1, 2.4, 0.9)).make_hinged(Vector3(0, 0, -0.45))
	await process_frame
	check(plain.get_prompt(crawler).contains("Open"), "an ordinary door offers to open")
	plain.interact(crawler)
	check(plain.is_open and plain.get_prompt(crawler).contains("Close"), "E opens it, and then offers to close it")
	plain.interact(crawler)
	check(not plain.is_open, "E again shuts it")
	# A door moved and turned after Door.create (a stairwell's) still swings on its own hinge.
	var rotated_door := Door.create(level, "TEST-TURNED", Vector3(30, 1.2, 34), Vector3(0.9, 2.4, 0.1))
	rotated_door.position = Vector3(32, 1.2, 36)
	rotated_door.rotation_degrees.y = 90.0
	rotated_door.make_hinged(Vector3(-0.45, 0, 0), 90.0)
	var hinge_at := rotated_door.to_global(rotated_door.hinge)
	rotated_door.set_open(true, true)
	check(rotated_door.to_global(rotated_door.hinge).distance_to(hinge_at) < 0.01 and is_equal_approx(rotated_door.rotation_degrees.y, 180.0),
		"a door turned after it's built swings round its own hinge")
	rotated_door.set_open(false, true)
	check(rotated_door.position.distance_to(Vector3(32, 1.2, 36)) < 0.01 and is_equal_approx(rotated_door.rotation_degrees.y, 90.0), "and shuts back where it was put")
	var slid := Door.create(level, "TEST-SLID", Vector3(30, 1.2, 38), Vector3(1.6, 2.4, 0.2))
	slid.position = Vector3(34, 1.2, 38)
	slid.set_open(true, true)
	slid.set_open(false, true)
	check(slid.position.distance_to(Vector3(34, 1.2, 38)) < 0.01, "a sliding door moved after it's built shuts where it was put")
	level.queue_free()
	await process_frame


## Who called: the crew pick the answer out themselves. Adding Mercer's row (or
## his line on the mailroom printout) to the notebook writes him into the blank
## on the case page, and that's what moves the story on; listing the directory
## alone doesn't.
func test_caller_answer() -> void:
	var G = _ground_floor()
	print("Who called: the answer goes in the case page's blank")
	for route in ["terminal", "printout"]:
		_game().new_run(8)
		var level = load("res://scenes/level_0.tscn").instantiate()
		root.add_child(level)
		for i in 20:
			await physics_frame
		var p: Player = level.player
		level._release_camera(p)
		p.seated = false
		p.global_position = G.by_desk(1.0, -0.9, 0.1)
		for i in 10:
			await physics_frame
		level.peek_puzzle.solved = true  # the memo comes first: .hint is the caller's from here
		level.memo_puzzle.solved = true
		level._ask_caller()
		var ext := str(level.data.extension)
		var c: Dictionary = _game().case_info("caller")
		check(c.has("blank") and c.blank.filled == "" and c.blank.prompt.contains(ext), "%s: the caller's case page has a blank for the name beside ext. %s" % [route, ext])
		var page: String = level.notebook.pages.section_text(NotebookPages.Page.CASES)
		check(not page.contains("Ext. %s belongs to:" % ext) and page.contains(NotebookPages.EVIDENCE), "%s: the empty blank isn't on the page yet: Evidence holds only what's found" % route)
		check(_game().main_case() == "caller" and _game().pieces_found("caller") == 1 and not _game().has_piece("caller", "table") and page.contains("A note by the front desk phone"), "%s: only the work order's number is in: the table's on a note by the front desk phone (G4)" % route)
		level.phone_note.report_open(p)  # the night desk's sticky by the phone (G2)
		page = level.notebook.pages.section_text(NotebookPages.Page.CASES)
		check(_game().main_case() == "caller" and _game().pieces_found("caller") == 2 and _game().pieces_total("caller") == 3 and not _game().has_piece("caller", "column"), "%s: the phone's sticky brings the table: 2 of 3 pieces, the column still to find" % route)
		check(page.contains(NotebookPages.NEXT % "Find the column that holds extensions") and page.contains(NotebookPages.LOOK_AT % "Type .schema and the table's name at the terminal") and page.contains(NotebookPages.THE_QUERY) and page.contains("column") and not page.contains("enter_column_name") and _game().case_query("caller") == "SELECT name, enter_column_name FROM staff_directory;", "%s: the case page says what's next and where, and the query so far with the missing column a blank named column" % route)
		var chip: CaseChip = level.hud.case_chip
		check(chip.chip.visible and not chip.count.visible and chip.next.text == CaseChip.NEXT % "Find the column that holds extensions", "%s: the HUD says what's next, with no count" % route)
		if route == "terminal":
			var ui: TerminalUI = level.terminal_ui
			ui.open(level.desk_terminal, p)
			check(screen_text(ui).contains("type .schema, a space and the table's name") and screen_text(ui).contains("the phone list is wide"), "terminal: SYSOP says how to see a table's column names (G6, G7)")
			ui.run("SELECT name, enter_column_name FROM staff_directory;")
			await process_frame
			check(screen_text(ui).contains("enter_column_name is the blank from the hint"), "terminal: the hint's blank typed in as it is gets SYSOP's answer")
			ui.run("SELECT name FROM staff_directory WHERE name = 'enter_name';")
			await process_frame
			check(screen_text(ui).contains("enter_name is the blank from the hint"), "terminal: and so does a quoted one, which finds nothing")
			ui.run("SELECT name FROM staff_directory WHERE name = ?;")
			await process_frame
			check(screen_text(ui).contains('near "?": syntax error') and screen_text(ui).contains(FacilityDB.explain_error("syntax error")) and not screen_text(ui).contains("? is the blank"), "terminal: a typed ? gets the ordinary error, no tip: no hint uses one (Augustine, 2026-12-24)")
			ui.run("SELECT name, extension FROM staff_directory WHERE extension != %s;" % ext)
			await process_frame
			check(_game().has_piece("caller", "column") and _game().case_query("caller") == "SELECT name, extension FROM staff_directory;" and chip.toast.visible, "terminal: the directory's columns turn up, so the column piece is found and the query whole (%s)" % _game().case_query("caller"))
			check(chip.toast.visible, "terminal: and it slides up, with the terminal still open")
			check(not level.caller_listed and not screen_text(ui).contains("there it is"), "terminal: a list without the caller's row gets no \"there it is\" from SYSOP")
			ui.run("SELECT name, extension FROM staff_directory;")
			await process_frame
			check(not level.caller_puzzle.solved and level.caller_listed and screen_text(ui).contains("point at the row with ext. %s" % ext), "terminal: listing the directory doesn't answer it for you: SYSOP says to pick out the row")
			var rows: Array = ui.noteable_lines().filter(func(l): return l.kind == "row")
			var shown: int = level.db.run_silent("SELECT name FROM staff_directory").size() + level.db.run_silent("SELECT name FROM staff_directory WHERE extension != %s" % ext).size()  # both lists
			check(rows.size() == shown and rows.all(func(r): return r.text.begins_with("name")), "terminal: every row of a result is a line of its own, copied with its header")
			var lines: Array = ui.noteable_lines()
			var wrong := -1
			var right := -1
			for i in lines.size():
				if lines[i].kind != "row":
					continue
				if lines[i].text.contains("Harold Mercer"):
					right = i
				elif wrong < 0:
					wrong = i
			var probe: float = ui._para_top(lines[right].from) + 2.0 - ui._output.get_v_scroll_bar().value
			check(ui._line_at(probe) == right, "terminal: the pointer finds Mercer's row on its own")
			ui.run(".hint")
			check(TerminalUI._plain(level.desk_terminal.transcript[-1]).contains("point at the row with ext. %s and click + add to notebook" % ext), "terminal: once the row has shown, .hint gives the add step, not the query again")
			ui._start_note(wrong)
			check(not ui._note_label.visible and not level.caller_puzzle.solved, "terminal: someone else's row isn't it, and asks for no name")
			await process_frame
			var wrong_ext: String = Array(lines[wrong].text.split("\n")[1].split("|"))[1].strip_edges()
			check(screen_text(ui).contains("that's ext. %s's row. the blank wants whoever has ext. %s." % [wrong_ext, ext]), "terminal: SYSOP says why the blank stayed empty, without naming the answer")
			ui._start_note(wrong + 1 if wrong + 1 != right else wrong + 2)
			await process_frame
			check(screen_text(ui).count("the blank wants whoever") == 1, "terminal: once per run")
			# Click to solve: the name cell in Mercer's row is the answer; the row's
			# other cells, and a name in another row, are ordinary notes.
			var cells: Array = lines[right].cells
			var name_at: int = cells.map(func(x): return x.column).find("name")
			var ext_at: int = cells.map(func(x): return x.column).find("extension")
			check(name_at >= 0 and ext_at >= 0 and cells[name_at].value == "Harold Mercer" and cells[ext_at].value == ext, "terminal: Mercer's row is read as cells, by its header's columns")
			ui._start_note(right)
			check(not ui._note_label.visible and _game().case_info("caller").blank.filled == "", "terminal: the whole row isn't the answer")
			ui._cancel_note()
			check(not ui.use_cell(right, ext_at) and _game().case_info("caller").blank.filled == "", "terminal: nor is the row's extension")
			ui._cancel_note()
			check(not ui.use_cell(wrong, lines[wrong].cells.map(func(x): return x.column).find("name")) and _game().case_info("caller").blank.filled == "", "terminal: nor someone else's name")
			ui._cancel_note()
			# Clicking the cell itself: a hand that moves a few pixels while it clicks
			# still clicks; a real drag selects text, and a double-click selects a word.
			var at := Vector2(ui._text_left() + (cells[name_at].start + 0.5) * ui._char_width(), ui._para_top(lines[right].from) + ui._line_height() * 0.5 - ui._output.get_v_scroll_bar().value)
			var click := func(from: Vector2, to: Vector2, twice := false) -> void:
				var down := InputEventMouseButton.new()
				down.button_index = MOUSE_BUTTON_LEFT
				down.pressed = true
				down.position = from
				down.double_click = twice
				ui._on_output_input(down)
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.position = to
				ui._on_output_input(up)
			check(ui._cell_at(right, at.x) == name_at and ui._line_at(at.y) == right, "terminal: the pointer finds Mercer's name cell")
			click.call(at + Vector2(-60, 0), at)
			click.call(at, at, true)
			check(_game().case_info("caller").blank.filled == "" and not ui._note_label.visible, "terminal: dragging across it, or double-clicking it, only selects the text")
			click.call(at, at + Vector2(4, 3))
			check(_game().case_info("caller").blank.filled == "Harold Mercer", "terminal: Mercer's name, in his row, is: a click goes in even if the hand moves a little")
			check(ui.visible and not ui._note_label.visible and level.hud.case_chip.toast.visible and level.hud.case_chip.toast_value.get_parsed_text() == "Harold Mercer", "terminal: Mercer's name goes straight in and slides up, and you stay at the screen")
			check(c.blank.get("query", "") == "SELECT name, extension FROM staff_directory;", "terminal: the case keeps the query that found it (%s)" % c.blank.get("query", ""))
		else:
			var reader: DocumentReader = level.directory_printout.open_reader(p)
			var at: int = level.directory_printout.lines().map(func(l): return l.text).find(level.directory_printout.lines().filter(func(l): return l.text.contains("Harold Mercer"))[0].text)
			var others: Array = []
			for i in level.directory_printout.lines().size():
				var l: Dictionary = level.directory_printout.lines()[i]
				if l.has("row") and i != at:
					others.append(i)
			var miss := "Not that one: the blank wants whoever has ext. %s." % ext
			reader.write_note(others[0])
			page = level.notebook.pages.section_text(NotebookPages.Page.CASES)
			check(page.contains(miss) and _game().case_info("caller").blank.filled == "", "printout: someone else's line leaves the blank empty, and a pencil line under it says why")
			reader.write_note(others[1])
			page = level.notebook.pages.section_text(NotebookPages.Page.CASES)
			check(page.count(miss) == 1, "printout: once")
			reader._start_note(at)
			await physics_frame
			check(is_instance_valid(reader) and level.hud.case_chip.toast.visible, "printout: adding Mercer's line slides it up, and the printout stays in your hands")
			reader.close()
		for i in 30:
			if level.caller_puzzle.solved:
				break
			await physics_frame
		c = _game().case_info("caller")
		check(level.caller_puzzle.solved and c.solved and c.blank.filled == "Harold Mercer", "%s: Mercer is written into the blank, and that solves the case" % route)
		check(_game().pieces_found("caller") == 3 and _game().main_case() == "" and level.hud.case_chip.case_id == "" and level.hud.case_chip.next.text == CaseChip.NEXT % level.GET_WALKIES, "%s: solved, the board is complete, and the HUD lets it go for Rourke's next ask (W13)" % route)
		var other_way: bool = c.routes.any(func(r): return r.id == "printout" and r.found)
		check(other_way == (route == "printout"), "%s: the mailroom's printout counts as another way in only when it's what answered it" % route)
		for i in 30:
			await physics_frame
		check(not level.notebook.is_open(), "%s: no look-down: the notebook stays put away" % route)
		if level.terminal_ui.visible:
			level.terminal_ui.close()
		for i in 60:
			if level.notebook.open(NotebookPages.Page.CASES) or level.notebook.is_open():
				break
			await physics_frame
		check(level.notebook.is_open() and not c.blank.fresh and level.notebook.pages.book.book.get_node_or_null("Pen") != null, "%s: opened at the case page, the pen writes the name in as you watch" % route)
		check(not _game().notebook_written.any(func(w): return w.text.contains("Harold Mercer")), "%s: the answer goes in the blank, not as a loose note too" % route)
		level.queue_free()
		await process_frame


## All the text on a terminal's screen.
func screen_text(ui: TerminalUI) -> String:
	return ui._output.get_parsed_text()


func test_ground_floor() -> void:
	var G = _ground_floor()
	print("Ground floor")
	_game().new_run(6)
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	# Every room off the lobby can be walked to, and the dark corridor loops back to the hall.
	var map: RID = p.get_world_3d().navigation_map
	var lobby: Vector3 = G.mid(G.LOBBY) + Vector3(0, 0, 3)
	var by_passage := Vector3(G.PASSAGE_X, 0, G.HALL_Z)
	var east_aisle := Vector3(G.AISLE_X, 0, G.CORRIDOR_Z)
	for room in [["mailroom", G.mid(G.MAILROOM)], ["men's", G.at(G.MENS, 1.5, 0, 5.0)], ["women's", G.at(G.WOMENS, 1.5, 0, 5.0)],
			["cafeteria", Vector3(G.CAFETERIA_DOOR_X, 0, G.mid(G.CAFETERIA).z)], ["IT closet", G.mid(G.IT_CLOSET)], ["dark corridor", G.mid(G.DARK)],
			["hall, by the dark passage", by_passage], ["elevator bank", G.mid(G.LIFT_HALL)]]:
		var path := NavigationServer3D.map_get_path(map, lobby, room[1], true)
		check(path.size() > 1 and path[path.size() - 1].distance_to(room[1]) < 1.0, "the %s can be reached from the lobby" % room[0])
	var loop := NavigationServer3D.map_get_path(map, by_passage, east_aisle, true)
	check(loop.size() > 1 and loop[loop.size() - 1].distance_to(east_aisle) < 1.0 and Array(loop).all(func(q): return q.x < G.HALL.end.x - 1.0), "from the hall, the dark corridor leads back round to the lobby without the elevator bank")
	for id in ["MAILROOM", "RECEIVING", "MENS", "WOMENS", "IT-CLOSET"]:
		var d: Door = level.doors[id]
		check(d.is_hinged() and not d.locked and d.get_prompt(p).contains("Open"), "the %s door is an ordinary door you can open" % id)
	# The staff's rooms are shut for the night: locked doors, with nobody's kit behind them.
	check(G.LOCKED.all(func(id): return level.doors[id].is_hinged() and level.doors[id].locked and level.doors[id].get_prompt(p) == "Locked"), "the staff rooms' doors are locked for the night (%d)" % G.LOCKED.size())
	var shut: Array = level.shut_rooms
	var kits: Array = level.find_children("KitCabinet*", "FirstAidCabinet", false, false)
	check(shut.size() == 8 and not kits.is_empty() and kits.all(func(k): return not shut.any(func(room): return room.has_point(k.position))), "and no first-aid cabinet hangs in a room nobody can get into")
	check(not level.lights.values().any(func(ls): return ls.any(func(l): return shut.any(func(room): return room.has_point(l.position)))), "and no light burns in one")
	# Every opening is one hole in the wall: the rooms either side of it agree.
	var outside := 0
	var odd := []
	for o in G.openings():
		var sides := 0
		for r in G.rooms():
			for g in G.gaps_of(r[0]):
				var along: float = (o[1] if g.wall in ["n", "s"] else o[2]) - (r[0].get_center().x if g.wall in ["n", "s"] else r[0].get_center().y)
				var on_line: float = {"n": r[0].position.y, "s": r[0].end.y, "w": r[0].position.x, "e": r[0].end.x}[g.wall]
				if is_equal_approx(g.at, along) and is_equal_approx(on_line, o[2] if g.wall in ["n", "s"] else o[1]) and is_equal_approx(g.width, o[3]):
					sides += 1
		if sides == 1:
			outside += 1
		elif sides != 2:
			odd.append(o)
	check(odd.is_empty() and outside == 5, "every doorway is cut through both rooms it joins; only the front doors, the lift, STAIR 1 and the air return's two ends open onto something else (%d; odd ones %s)" % [outside, odd])
	# Two stalls in each restroom, with a doorway and a floor the biggest of the crew fits.
	var wide: float = CrewBody.largest().radius * 2.0
	check([G.MENS, G.WOMENS].all(func(room): return G.stalls(room).size() == 2) and G.STALL_DOORWAY > wide + 0.2 and minf(G.STALL.x, G.STALL.y) > wide + 0.6, "each restroom has two stalls the biggest of the crew fits into (%.2f m across)" % wide)
	# The front office, behind the desk: places to work, and still no way in but over the counter.
	var office: AABB = G.box(G.FRONT_OFFICE, 2.0)
	var seats: Array = level.find_children("*", "Seat", true, false).filter(func(s): return office.has_point(level.to_local(s.global_position)))
	var at_counter: int = seats.filter(func(s): return level.to_local(s.global_position).z > G.FRONT_OFFICE.end.y - 1.5).size()
	check(seats.size() == 4 and at_counter == 2, "the front office has a chair at the terminal, one at the phones and one at each back desk (%d, %d at the counter)" % [seats.size(), at_counter])
	var screens: Array = level.find_children("CRT*", "Node3D", true, false).filter(func(m): return office.has_point(level.to_local(m.global_position)) and not m.get_parent() is Terminal)
	check(screens.size() == G.BACK_DESKS.size(), "and each back desk has a screen (%d)" % screens.size())
	var in_office: Vector3 = G.mid(G.FRONT_OFFICE)
	var over := NavigationServer3D.map_get_path(map, lobby, in_office, true)
	check(over.is_empty() or over[over.size() - 1].distance_to(in_office) > 1.5, "and nobody walks into it: the only way behind the desk is over it")
	# Front of house: visitor badges and the security post are furnished, seen through
	# their windows from the lobby, and still shut for the night (their doors are
	# among the locked ones above).
	var all_seats: Array = level.find_children("*", "Seat", true, false)
	var badges: AABB = G.box(G.VISITOR_BADGES, 2.5)
	var post: AABB = G.box(G.SECURITY, 2.5)
	var badge_seats: Array = all_seats.filter(func(s): return badges.has_point(level.to_local(s.global_position)))
	var waiting: int = badge_seats.filter(func(s): return s.get_parent().name.begins_with("CafeChair")).size()
	check(badge_seats.size() == 8 and waiting == 5 and level.geo.has_node("BadgeCounter") and level.geo.has_node("IdCamera"),
		"visitor badges has its counter, the ID camera and its stool, the clerk's two chairs and five to wait on (%d seats, %d waiting)" % [badge_seats.size(), waiting])
	var post_seats: Array = all_seats.filter(func(s): return post.has_point(level.to_local(s.global_position)))
	var monitors: Array = level.find_children("CameraMonitors", "Node3D", true, false)
	check(post_seats.size() == 1 and post_seats[0].get_parent().has_node("Jacket"), "the security post has one chair, empty, a jacket over its back (%d)" % post_seats.size())
	check(monitors.size() == 1 and post.has_point(level.to_local(monitors[0].global_position)) and monitors[0].get_node("MonitorGlow").visible
			and (-monitors[0].global_basis.z).dot(post_seats[0].global_position - monitors[0].global_position) > 0.0,
		"and its camera monitors are on, their screens toward that chair")
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	for w in [["visitor badges", G.VISITOR_WINDOW, -1.0], ["the security post", G.SECURITY_WINDOW, 1.0]]:
		var eye: Vector3 = level.to_global(Vector3(w[1].x - w[2] * 1.5, 1.6, w[1].y))  # in the lobby, at the glass
		var into: Vector3 = eye + Vector3(w[2] * 4.0, 0, 0)
		var q := PhysicsRayQueryParameters3D.create(eye, into)
		var pane := space.intersect_ray(q)
		var is_pane: bool = not pane.is_empty() and str(pane.collider.name).begins_with("Window")
		if is_pane:
			q.exclude = [pane.rid]
		check(is_pane and space.intersect_ray(q).is_empty(), "from the lobby you look through a window into %s, and the glass is solid" % w[0])
	# The hall's rooms: Facilities with its counter and six cubicles, the manager's
	# office with the lamp left on, and the conference room, seen through the hall's glass.
	var screens_g: Array = level.find_children("CRT*", "Node3D", true, false).filter(func(m): return not m.get_parent() is Terminal)
	var kept := 0
	for c in G.cubicles():
		var here := func(n: Node3D) -> bool: return Vector2(level.to_local(n.global_position).x - c[0].x, level.to_local(n.global_position).z - c[0].z).length() < 1.3
		if all_seats.filter(here).size() == 1 and screens_g.filter(here).size() == 1:
			kept += 1
	check(kept == 6 and level.geo.has_node("FacilitiesCounter") and level.geo.has_node("PlanTable"), "Facilities has its counter, its plan table and six cubicles, each with a desk's screen and a chair (%d)" % kept)
	var boss: AABB = G.box(G.MANAGER, 2.5)
	var boss_seats: int = all_seats.filter(func(s): return boss.has_point(level.to_local(s.global_position))).size()
	var lamps: Array = level.find_children("DeskLamp", "Node3D", true, false).filter(func(l): return boss.has_point(level.to_local(l.global_position)))
	check(boss_seats == 3 and lamps.size() == 1 and lamps[0].has_node("LampLight") and level.doors["FACILITIES-MANAGER"].locked, "the manager's office is locked, tidy, and its desk lamp is on (%d seats)" % boss_seats)
	var meet: AABB = G.box(G.CONFERENCE, 2.5)
	var meet_seats: int = all_seats.filter(func(s): return meet.has_point(level.to_local(s.global_position))).size()
	check(meet_seats == 10 and level.geo.has_node("ConferenceTable"), "the conference room has its table and ten chairs (%d)" % meet_seats)
	# From the hall you see the lamp: through Facilities' glass, across the room, through the office's.
	var from_hall: Vector3 = level.to_global(Vector3(G.FACILITIES_WINDOW.x, 1.6, G.HALL_Z))
	var lamp_q := PhysicsRayQueryParameters3D.create(from_hall, lamps[0].global_position + Vector3.UP * 0.3 if lamps.size() == 1 else from_hall)
	var panes := 0
	var other := ""
	for i in 4:
		var hit := space.intersect_ray(lamp_q)
		if hit.is_empty():
			break
		if str(hit.collider.name).begins_with("Window"):
			panes += 1
		else:
			other = str(hit.collider.name)
		lamp_q.exclude = lamp_q.exclude + [hit.rid]
	check(panes == 2 and other == "", "from the hall the office's lamp shows through two panes of glass, nothing in the way (%d panes, %s)" % [panes, other])
	var into_meet := PhysicsRayQueryParameters3D.create(level.to_global(Vector3(G.CONFERENCE_WINDOW.x, 1.6, G.HALL_Z)), level.to_global(Vector3(G.CONFERENCE_WINDOW.x, 1.6, G.CONFERENCE_WINDOW.y + 3.0)))
	var meet_pane := space.intersect_ray(into_meet)
	check(not meet_pane.is_empty() and str(meet_pane.collider.name).begins_with("Window"), "and the conference room is behind glass on the hall's other side")
	# The back of house, behind its locked doors. The kitchen shows from the cafeteria
	# through the serving hatch, whose grille is down for the night.
	var hatch_x: float = G.SERVING_HATCH.x + 1.0
	var into_kitchen := PhysicsRayQueryParameters3D.create(level.to_global(Vector3(hatch_x, 1.6, G.SERVING_HATCH.y + 2.5)), level.to_global(Vector3(hatch_x, 1.6, G.SERVING_HATCH.y - 3.0)))
	var grille := space.intersect_ray(into_kitchen)
	var is_grille: bool = not grille.is_empty() and str(grille.collider.name) == "ServingGrille"
	if is_grille:
		into_kitchen.exclude = [grille.rid]
	check(is_grille and space.intersect_ray(into_kitchen).is_empty(), "from the cafeteria you look into the kitchen through the serving hatch, and its grille is down")
	var hood: Array = level.find_children("HoodLight", "OmniLight3D", true, false)
	check(hood.size() == 1 and G.box(G.KITCHEN, 3.0).has_point(level.to_local(hood[0].global_position))
			and ["PassCounter", "KitchenRange", "Fryer", "Fridge", "PrepTable", "DryShelves", "DishStation"].all(func(n): return level.geo.has_node(n)),
		"the kitchen has its pass, its line under the hood (the hood's light left on), prep tables, the dry store and the dish station")
	var room_for := func(at: Vector3, size: Vector3) -> bool:  # nothing solid in a box of `size` centred on `at`
		var probe := PhysicsShapeQueryParameters3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		probe.shape = shape
		probe.transform = Transform3D(Basis.IDENTITY, level.to_global(at))
		return space.intersect_shape(probe, 1).is_empty()
	var first_hit := func(from: Vector3, to: Vector3) -> String:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(from), level.to_global(to)))
		return "" if hit.is_empty() else str(hit.collider.name)
	var cold: Vector3 = G.mid(G.WALK_IN, 1.0)
	check(room_for.call(cold, Vector3(1.4, 1.6, 1.4)) and first_hit.call(cold, cold + Vector3(-3.0, 0, 0)) == "WalkInDoor"
			and first_hit.call(cold, cold + Vector3(0, 0, 3.0)).begins_with("WalkIn"),
		"the walk-in is a room of its own in the kitchen's corner, its door shut")
	check(["MopSink", "JanitorShelves", "JanitorCart", "MopBucket"].all(func(n): return level.geo.has_node(n))
			and room_for.call(Vector3(G.JANITOR_DOOR_X, 0.9, G.JANITOR.end.y - 0.8), Vector3(0.8, 1.6, 0.8)),
		"the janitor's closet has its sink, shelves, cart and bucket, and room to step inside the door")
	var plant: AABB = G.box(G.BUILDING_SERVICES, 2.5)
	var plant_seats: int = all_seats.filter(func(s): return plant.has_point(level.to_local(s.global_position))).size()
	check(plant_seats == 2 and ["AirHandler", "Plenum", "WaterTank", "EngineersBench", "PartsRack", "PipeRack"].all(func(n): return level.geo.has_node(n)),
		"Building Services has the air handler, the engineer's bench and stool, his racks and his desk (%d seats)" % plant_seats)
	var handler: Rect2 = G.AIR_HANDLER
	check(room_for.call(Vector3(handler.position.x + 0.6, G.AIR_HANDLER_H + 0.52, handler.end.y - 0.7), Vector3(1.0, 1.0, 1.0))
			and room_for.call(Vector3(G.PLENUM.x, 0.9, G.PLENUM.z + G.PLENUM_SIZE.z / 2.0 + 0.6), Vector3(1.0, 1.6, 1.0)),
		"the air handler's top is clear to crawl onto, and the floor south of its plenum is clear")
	var dock: AABB = G.box(G.RECEIVING, 2.5)
	var dock_seats: int = all_seats.filter(func(s): return dock.has_point(level.to_local(s.global_position))).size()
	var decks: Array = level.geo.find_children("RackDeck*", "StaticBody3D", false, false)
	var rack: Rect2 = G.RACKING
	check(dock_seats == 1 and decks.size() == 2 and level.dock.door.gap() == 0.0 and level.geo.has_node("ParcelScale")
			and room_for.call(Vector3(rack.get_center().x, G.RACK_DECKS[1] + 0.53, rack.get_center().y), Vector3(0.9, 1.0, 0.9)),
		"receiving has its roll-up door (down), the receiving desk, the scale, and racking with a top deck clear to crawl along")
	# What's stored on the racking: on the floor or on a board, inside the beams,
	# lower than the beam over it, and clear of the upright frames.
	var levels: Array = [0.0] + G.RACK_DECKS
	var stored: Array = level.geo.get_children().filter(func(n): return n is StaticBody3D and (str(n.name).begins_with("Boxes") or str(n.name).begins_with("WoodCrate")) and rack.has_point(Vector2(n.position.x, n.position.z)))
	var badly: Array = []
	for s in stored:
		var shape: CollisionShape3D = s.find_children("*", "CollisionShape3D", false, false)[0]
		var half: Vector3 = (shape.shape as BoxShape3D).size / 2.0
		var across: float = absf(cos(s.rotation.y)) * half.x + absf(sin(s.rotation.y)) * half.z
		var along: float = absf(sin(s.rotation.y)) * half.x + absf(cos(s.rotation.y)) * half.z
		var on := -1
		for i in levels.size():
			if absf(s.position.y - levels[i]) < 0.002:
				on = i
		var under: float = INF if on < 0 or on == G.RACK_DECKS.size() else G.RACK_DECKS[on] - G.RACK_BEAMS[on]
		var from_frame: float = INF
		for k in 3:
			from_frame = minf(from_frame, absf(s.position.z - (rack.position.y + 0.04 + k * (rack.size.y - 0.08) / 2.0)) - along)
		if on < 0 or s.position.y + half.y * 2.0 > under - 0.02 or absf(s.position.x - rack.get_center().x) + across > rack.size.x / 2.0 - 0.1 or from_frame < 0.1:
			badly.append("%s at %s" % [s.name, s.position])
	check(stored.size() >= 14 and badly.is_empty(), "everything on the racking (%d) stands on a board or the floor, inside the beams, under the beam above and clear of the uprights %s" % [stored.size(), badly])
	var dock_lit: int = level.lights["mailroom"].filter(func(l): return dock.has_point(level.to_local(l.global_position) - Vector3(0, 1.0, 0))).size()
	check(dock_lit == 2 and not shut.any(func(room): return room.has_point(G.mid(G.RECEIVING, 1.0))), "it's open like the mailroom in front of it, and lit off the mailroom's switch (%d lights)" % dock_lit)
	var cage: Rect2 = G.PARCEL_CAGE
	check(first_hit.call(Vector3(cage.position.x - 1.0, 1.0, G.CAGE_GATE.z), Vector3(cage.position.x + 1.0, 1.0, G.CAGE_GATE.z)) == ""
			and first_hit.call(Vector3(cage.position.x - 1.0, 1.0, cage.position.y + 0.3), Vector3(cage.position.x + 1.0, 1.0, cage.position.y + 0.3)).begins_with("CagePanel")
			and first_hit.call(Vector3(cage.get_center().x, 1.0, cage.end.y + 1.0), Vector3(cage.get_center().x, 1.0, cage.end.y - 1.0)).begins_with("CagePanel"),
		"and the parcel cage: mesh on two sides, its gate standing open")
	# Nothing discoverable is labelled.
	var labels: Array = level.find_children("*", "Label3D", true, false).map(func(l): return l.text.to_upper())
	check(not labels.any(func(t): return t.contains("VENT") or t.contains("AIR RETURN")), "vents carry no labels")
	# The staff rooms' doors carry their signs, word for word as approved (2026-11-22), once each
	# (the staff keys' tags repeat three of them: GroundKeys).
	var signs := ["VISITOR BADGES", "SECURITY", "FACILITIES", "FACILITIES MANAGER", "CONFERENCE ROOM", "BUILDING SERVICES", "JANITOR", "KITCHEN", "RECEIVING"]
	var on_doors: Array = level.find_children("*", "Label3D", true, false).filter(func(l): return not String(l.name).begins_with("KeyTag_")).map(func(l): return l.text.to_upper())
	var missing: Array = signs.filter(func(s): return on_doors.count(s) != 1)
	check(missing.is_empty(), "each staff room's door has its sign (not right: %s)" % [missing])
	check(not labels.any(func(t): return t.contains("LOST")), "and the lost property shelf carries no label")
	# The Hum: it grows while you stand in the dark corridor, and fades with your flashlight on.
	var hum: Hum = level.hum
	p.flashlight.visible = false
	p.global_position = G.mid(G.DARK, 0.1)
	await create_timer(2.0).timeout
	var grown: float = hum.intensity
	check(grown > 0.1 and hum.is_humming(), "standing in the dark corridor, the Hum grows (%.2f)" % grown)
	p.flashlight.visible = true
	await create_timer(1.5).timeout
	check(hum.intensity < grown - 0.2, "with the flashlight on, it fades (%.2f)" % hum.intensity)
	p.flashlight.visible = false
	p.global_position = lobby + Vector3(0, 0.1, 0)
	await create_timer(3.0).timeout
	check(not hum.is_humming(), "back in the lit lobby, it's gone")
	check(level.elevator.button.enabled == false, "the elevator won't go anywhere until Rourke takes the crew up")
	# Trust beats while the crew works on the memo: Rourke wanders over to help.
	level.rourke.global_position = level.DESK_SPOT
	level._on_hatch(null)
	await process_frame
	check(level.hud._notice.text.contains("stuck"), "the ceiling panel in the IT closet is stuck and too high alone")
	var coffee_walk := 0.0
	var walk_from: Vector3 = level.DESK_SPOT
	for spot in level.TO_CAFETERIA:
		coffee_walk += walk_from.distance_to(spot)
		walk_from = spot
	check(coffee_walk < 42.0, "the vending machines stand by the cafeteria's door, so Rourke's coffee walk isn't the whole floor (%.0f m)" % coffee_walk)
	level._rourke_free = true
	level._on_vending(null)
	for i in 3600:  # it's a walk: round the desk, along the north corridor, in at the cafeteria's door
		if level.geo.has_node("CoffeeCup"):
			break
		await physics_frame
	check(level.geo.has_node("CoffeeCup") and level.rourke.global_position.distance_to(level.TO_CAFETERIA.back()) < 1.0, "at the vending machine, Rourke knows the trick and gets a coffee out (he's at %s)" % level.rourke.global_position)
	var cup: Node3D = level.geo.get_node_or_null("CoffeeCup")
	var ledge: MeshInstance3D = level.geo.get_node_or_null("CoffeeLedge")
	var gf: GDScript = load("res://scripts/world/ground_floor.gd")  # by path: GroundFloor by name pulls in the Game autoload
	var machine_front: float = gf.VENDING_AT.z - gf.VENDING_SIZE.z / 2.0
	check(cup != null and ledge != null and absf((cup.position.y - 0.05) - (ledge.position.y + (ledge.mesh as BoxMesh).size.y / 2.0)) < 0.003
		and absf(ledge.position.z + (ledge.mesh as BoxMesh).size.z / 2.0 - machine_front) < 0.06,
		"his cup stands on the machine's cup ledge, not in the air in front of it")
	level._on_vending(null)
	await process_frame
	check(not level.vending.enabled or level.hud._notice.text.contains("keeps it"), "only once")
	for i in 3600:
		if level._rourke_can_help():
			break
		await physics_frame
	check(level._rourke_can_help(), "he walks back to the front desk")
	level._on_hatch(null)
	for i in 1800:
		if level.find_children("*", "Document", true, false).any(func(d): return d.title == "Old sticker"):
			break
		await physics_frame
	check(not level.ceiling_hatch.enabled and level.rourke.global_position.distance_to(level.TO_IT_CLOSET.back()) < 1.0, "in the IT closet, he gives a leg up to the stuck ceiling panel")
	for i in 1800:
		if level.rourke.global_position.distance_to(level.DESK_SPOT) < 0.5:
			break
		await physics_frame
	check(level.rourke.global_position.distance_to(level.DESK_SPOT) < 0.5, "then goes back to the front desk")
	await _ground_floor_climbs(level, G)
	level.queue_free()
	await process_frame


## The ground floor's two climbs that need no key and no code, tried by the
## smallest and the largest of the crew: receiving's racking, and the ledge on top
## of the sign wall behind the front office.
func _ground_floor_climbs(level: Node3D, G) -> void:
	var crew: Array[Player] = []
	for body in [CrewBody.smallest(), CrewBody.largest()]:
		var c := Player.new()
		c.local_control = false
		c.body = body
		c.position = G.mid(G.RECEIVING, 0.05)
		level.add_child(c)
		crew.append(c)
	var settle := func(n: int) -> void:
		for i in n:
			await physics_frame
	await settle.call(10)
	var small: Player = crew[0]
	var big: Player = crew[1]
	var apart := func() -> void:  # each out of the other's way: a body is something to bump into and to climb, too
		for c in crew:
			c.global_position = level.to_global(G.mid(G.MAILROOM, 0.05) + Vector3(c.body.size * 2.0, 0, 0))
		for i in 3:
			await physics_frame
	# Receiving's racking. From the floor in front of it anyone catches the top deck's
	# beam and pulls up; from the crate at its south end it's a mantle.
	var rack: Rect2 = G.RACKING
	var top: float = G.RACK_DECKS[1]
	var crate := level.to_global(Vector3(rack.get_center().x, 0.62, rack.end.y + 0.55))
	var caught := 0
	var stepped := 0
	var between := 0
	var under := 0
	for c in crew:
		await apart.call()
		for south in [1.2, 2.2, 3.6, 5.6, 6.9]:  # along its front: at loads, at empty bays, at a frame
			c.global_position = level.to_global(Vector3(rack.end.x + c.body.radius + 0.12, 0.02, rack.position.y + south))
			await settle.call(2)
			var up: Dictionary = c._ledge_probe(Vector3.LEFT)
			if not up.is_empty() and absf(up.top - top) < 0.03 and up.height > Player.MANTLE_MAX and up.height <= Player.HANG_REACH:
				caught += 1
		var step: Dictionary = c._ledge_probe(Vector3.FORWARD, crate)
		if not step.is_empty() and absf(step.top - top) < 0.03 and step.height <= Player.MANTLE_MAX:
			stepped += 1
		for south in [2.0, 3.4, 5.2]:
			if c._fits(level.to_global(Vector3(rack.get_center().x, G.RACK_DECKS[0] + 0.02, rack.position.y + south)), c.body.crawl):
				between += 1
		for south in [2.2, 5.6]:
			if c._fits(level.to_global(Vector3(rack.get_center().x, 0.02, rack.position.y + south)), c.body.crawl):
				under += 1
	check(caught == 10 and stepped == 2, "receiving's racking is a climb: anywhere along its front the smallest and the largest catch the top deck from the floor, and mantle it from the crate at its end (%d of 10, %d of 2)" % [caught, stepped])
	check(between == 0 and under == 4, "nobody gets in between its decks, and everybody can crawl under them (%d, %d of 4)" % [between, under])
	await apart.call()
	big.global_position = level.to_global(Vector3(rack.end.x + big.body.radius + 0.12, 0.02, rack.position.y + 2.2))
	await settle.call(2)
	var hung: bool = big._try_ledge(true, Vector3.LEFT) and big.state == Player.Move.HANG
	big.controls.jump = true
	for i in 120:
		await physics_frame
		if big.state == Player.Move.WALK and big.is_on_floor():
			break
	big.controls.jump = false
	var on_deck: Vector3 = level.to_local(big.global_position)
	check(hung and absf(on_deck.y - top) < 0.1 and rack.grow(0.05).has_point(Vector2(on_deck.x, on_deck.z)), "the largest of the crew hangs from the top deck and pulls up onto it (at %s)" % on_deck)

	# The sign wall. Its top is out of reach alone from the floor, in reach from a
	# teammate's leg-up (the smallest lifting the largest, and the other way round).
	var wall: Rect2 = G.SIGN_WALL
	var ledge: float = G.SIGN_WALL_H
	var lane := -1.0  # between the back desks
	check(ledge > Player.SOLO_REACH + 0.1 and ledge < Player.LEG_UP_REACH - 0.1 and G.LOBBY_H - ledge >= 1.4,
		"the sign wall's top is a ledge too high to catch alone and in reach of a leg-up, with room to crouch on it (%.1f m)" % ledge)
	var lifted := 0
	for pair in [[small, big], [big, small]]:
		var base: Player = pair[0]
		var climber: Player = pair[1]
		await apart.call()
		climber.global_position = level.to_global(Vector3(G.DESK.x + lane, 0.02, wall.end.y + climber.body.radius + 0.12))
		await settle.call(5)
		var alone: bool = climber._ledge_probe(Vector3.FORWARD).is_empty()
		climber.global_position = level.to_global(Vector3(G.DESK.x + lane, 0.02, wall.end.y + base.body.radius + 1.3))
		await settle.call(3)
		base.global_position = level.to_global(Vector3(G.DESK.x + lane, 0.02, wall.end.y + base.body.radius + 0.25))
		base.rotation.y = 0.0
		await settle.call(10)
		base.controls.crouch = true
		await settle.call(15)
		if alone and climber.can_leg_up(base):
			base.interact(climber)
			for i in 150:
				await physics_frame
				if climber.state == Player.Move.WALK and climber.is_on_floor() and climber.global_position.y > ledge - 0.1:
					lifted += 1
					break
		base.controls.crouch = false
		await settle.call(10)
	check(lifted == 2, "off a braced teammate's hands you go up and over its edge, whoever lifts whom (%d of 2)" % lifted)
	# Alone: onto the filing cabinets against it, then a catch and a pull-up.
	var cabinet := Vector3(G.DESK.x + G.SIGN_WALL_CABINETS[1], 0.0, wall.end.y + 0.33)
	var solo := 0
	for c in crew:
		await apart.call()
		c.global_position = level.to_global(cabinet + Vector3(0, 0.02, 0.31 + c.body.radius + 0.12))
		await settle.call(3)
		var onto: Dictionary = c._ledge_probe(Vector3.FORWARD)
		var from_top: Dictionary = c._ledge_probe(Vector3.FORWARD, level.to_global(cabinet + Vector3(0, 1.34, 0)))
		if not onto.is_empty() and onto.height <= Player.MANTLE_MAX and not from_top.is_empty() and absf(from_top.top - ledge) < 0.03 and from_top.height <= Player.HANG_REACH:
			solo += 1
	var along := 0
	for x in [-4.4, -2.0, 0.0, 2.0, 4.4]:
		if big._fits(level.to_global(Vector3(G.DESK.x + x, ledge + 0.02, wall.get_center().y)), big.body.crouch):
			along += 1
	check(solo == 2 and along == 5, "alone, the filing cabinets against it are the step: up onto them, then a catch and a pull-up; and the ledge is clear from end to end (%d of 2, %d of 5)" % [solo, along])


## ServerFloor holds floor 14's rooms and named places, and the floor is built from
## them: every paper lies on its named place, and every door stands in its doorway.
func test_server_floor_places() -> void:
	print("Floor 14: rooms and named places (ServerFloor)")
	var sf = load("res://scripts/world/server_floor.gd")
	_game().new_run(7)
	var level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var papers := {"NOC SHIFT LOG": "shift_log", "SERVER ROOM A - DOOR CONTROLLERS": "bank_card", "Reminders": "reminders",
		"WARDEN DIAGNOSTICS": "print_room_printer", "CONTROLLER RESET - SIGN-OFF": "bank_clipboard", "Fire interlock": "interlock_plate",
		"SERVER ROOM B - RACK MONITORING": "rack_card", "FACILITIES - LIGHTING CIRCUITS": "facilities_card", "Coffee fund": "coffee_fund",
		"SYSLOG PRINTOUT": "syslog", "OUT OF SERVICE": "lift_sign", "COUNTY ELEVATOR SAFETY BOARD": "lobby_certificate"}
	var docs: Array = level.find_children("*", "Document", true, false)
	for title in papers:
		var name: String = papers[title]
		var found: Array = docs.filter(func(d): return d.title == title)
		check(found.size() == 1 and level.to_local(found[0].global_position).distance_to(sf.at(name)) < 0.01 \
			and absf(wrapf(found[0].rotation_degrees.y - sf.yaw(name), -180.0, 180.0)) < 0.01, "%s lies on its named place, %s" % [title, name])
		check(sf.anchor(name).origin == sf.at(name), "%s's anchor is a transform at the same place" % name)
	var sticky: Array = docs.filter(func(d): return d.title == "Sticky note" and level.to_local(d.global_position).distance_to(sf.at("bulb_sticky")) < 0.01)
	check(sticky.size() == 1, "the bulb sticky is on its named place")
	for id in sf.DOORS:
		var door = level.doors.get(id)
		if door == null:
			continue  # an open doorway, with no door in it
		var at: Vector3 = level.to_local(door.global_position)
		check(Vector2(at.x, at.z).distance_to(Vector2(sf.door(id).x, sf.door(id).z)) < 0.8, "door %s stands in its doorway" % id)
	check(level.to_local(level.terminal.global_position).distance_to(sf.at("terminal_desk") + Vector3(0, 0.9, 0)) < 0.01, "the terminal is on its desk's named place")
	for rid in sf.rooms():
		var r: Rect2 = sf.rooms()[rid]
		check(r.size.x > 0 and r.size.y > 0, "room %s has a size" % rid)
	var labels: Array = level.geo.find_children("*", "Label3D", true, false).map(func(l): return l.text)
	for k in sf.STAFF_ROOMS:
		var leaf = level.doors.get(sf.STAFF_ROOMS[k][1])
		check(leaf != null and leaf.locked == not (k in sf.OPEN_ROOMS) and labels.has(sf.SIGNS[k]),
			"%s: its door is %s, under its sign %s" % [k, "open" if k in sf.OPEN_ROOMS else "locked for the night", sf.SIGNS[k]])
	var spot: Vector3 = sf.at("print_room_printer")
	var printer: Array = level.geo.find_children("LinePrinter*", "StaticBody3D", false, false).filter(func(b):
		return absf(b.position.x - spot.x) < 0.3 and absf(b.position.z - spot.z) < 0.5 and absf(b.position.y) < 0.01)
	# The paper spot is on the printer's lid (ArtProps.line_printer: its top is about 1.01 m up).
	check(spot.y > 1.01 and spot.y < 1.015, "the paper spot sits on the line printer's lid (top 1.01 m), clear of it but not floating (%.3f)" % spot.y)
	check(printer.size() == 1, "the print room's line printer stands under its paper spot")
	for name in ["bank_card", "bank_clipboard", "print_room_printer"]:
		var at: Vector3 = sf.at(name)
		var inside := false
		for r in sf.rooms().values() + sf.staff_rooms().values():
			inside = inside or (r as Rect2).has_point(Vector2(at.x, at.z))
		check(inside and sf.anchor(name).origin == at, "the spot %s, waiting for its paper, is inside a room" % name)
	level.free()


## Floor 22's rooms and named places (SecurityFloor): every paper, terminal, keypad and
## door is built where SecurityFloor says, so the rebuild can move them all from there.
## X3: the lab wing's lighting panel. Lab A's fuse is missing, so Lab A is dark and its
## bench note can't be read; a fuse fitted (the spare, or another room's pulled) lights it.
func test_level_2_lab_power() -> void:
	print("Floor 22: X3, Lab A's lights")
	_game().new_run(5)
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var lp: Level2LabPower = level.lab_power
	var sf = load("res://scripts/world/security_floor.gd")
	var energy := func(door: String) -> float:
		var e := 0.0
		for l in level.lights.get(Level2LabPower.group_of(door), []):
			e += l.light_energy
		return e
	var labels: Array = lp.fuse_box.slots.map(func(sl): return sl.circuit)
	check(labels == ["SECURE LAB A", "LAB SUPPORT", "RESEARCH OFFICE", "SECURE LAB C", "LAB STORES"], "the wing's panel has a fuse per room, labelled with its door sign (%s)" % [labels])
	check(sf.box(sf.SERVICE, 3).has_point(level.to_local(lp.fuse_box.global_position)), "the panel hangs in the lab corridor")
	check(not lp.lit("LAB-A") and energy.call("LAB-A") == 0.0 and level.lights.get("wing_lab_a", []).size() == 2, "Lab A's two lights are off: its fuse is missing")
	for d in ["LAB-SUPPORT", "RESEARCH", "LAB-C", "LAB-STORES"]:
		check(lp.lit(d) and energy.call(d) > 0.0, "%s's lights are on" % d)
	check(not lp.note.enabled and sf.box(sf.LAB_A, 2).has_point(level.to_local(lp.note.global_position)), "Lab A's bench note is on its bench, unreadable in the dark")
	check(lp.note.plain_text().contains("Don't trust the chart.") and lp.note.title == "BENCH RESERVED: BATCH 7 RE-TEST", "the bench note is room find F3, word for word")
	check(sf.box(sf.EQUIPMENT, 2).has_point(level.to_local(lp.spare_fuse.global_position)) and lp.spare_fuse.item == "fuse", "a spare fuse lies in the equipment room")
	# Pull Lab C's fuse and fit it in Lab A's slot: Lab C goes dark, Lab A lights.
	var me: int = level.players.id_of(level.player)
	lp.fuse_box.slot("SECURE LAB C")._set_state(me, "empty")
	check(energy.call("LAB-C") == 0.0 and level.player.inventory.has("fuse"), "pulling SECURE LAB C's fuse darkens Lab C and hands over the fuse")
	lp.fuse_box.slot("SECURE LAB A")._set_state(me, "good")
	check(lp.lit("LAB-A") and energy.call("LAB-A") > 0.0 and lp.note.enabled and not level.player.inventory.has("fuse"), "fitted in SECURE LAB A, the fuse lights Lab A and the note can be read")
	level.queue_free()
	await process_frame


## X2: the badge office's spare terminal. Dead until its keyboard and power cord are
## found (seeded spots in the break room, the research office and the lab stores) and
## it's switched on; then it is the booth again: the same puzzles, judged by result
## sets, answered on its own screen, under its own name (W31).
func test_level_2_badge_terminal() -> void:
	print("Floor 22: X2, the badge office terminal")
	var sf = load("res://scripts/world/security_floor.gd")
	# Every seed: one place each, in its rooms, the two never in the same room twice over.
	var seen_keys := {}
	var seen_cords := {}
	for seed in 60:
		_game().new_run(seed)
		seen_keys[KitPiece.seeded("f22_keyboard", 3)] = true
		seen_cords[KitPiece.seeded("f22_power_cord", 3)] = true
	check(seen_keys.size() == 3 and seen_cords.size() == 3, "across 60 seeds the keyboard and the cord each turn up in all three of their places")
	for seed in [5, 23]:
		_game().new_run(seed)
		_game().rourke_fate = "killed"  # just the security section
		var level = load("res://scenes/level_2.tscn").instantiate()
		root.add_child(level)
		_books_read([level])
		for i in 10:
			await physics_frame
		var t: Terminal = level.badge_term
		var rig: TerminalRig = level.badge_rig
		var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
		var under := func(at: Vector3, skip: Array) -> Dictionary:
			return space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(at + Vector3(0, 0.25, 0)), level.to_global(at + Vector3(0, -0.4, 0)), 0xFFFFFFFF, skip))
		var at: Vector3 = level.to_local(t.global_position)
		var on: Dictionary = under.call(at, [t.get_rid()])
		check(sf.box(sf.BADGE, 3).has_point(at) and not on.is_empty() and str(on.collider.name) == "CounterTop" and absf(level.to_local(on.position).y - at.y) < 0.03,
			"the spare terminal stands on the badge office's counter (%s)" % at)
		check(t.puzzles == level.booth.puzzles and t.policy and t.api == level.booth.api, "it carries the booth's own puzzles (not copies), its policy and its server")
		check(t.terminal_name == "BADGE OFFICE" and t.boot_lines[0] == "HALCYON DATA SYSTEMS  -  WARDEN v3.1  -  BADGE OFFICE" and t.boot_lines.slice(1) == level.booth.boot_lines.slice(1),
			"its name is BADGE OFFICE and its boot lines are the booth's under its own header, word for word (W31)")
		check(rig.missing.has("power") and rig.missing.has("power_cord") and rig.missing.has("keyboard") and not rig.lit(), "it starts dead: no keyboard, no cord, switched off")
		# Every place a part can lie: resting on something, clear, in its rooms, whose doors open.
		var bad: Array = []
		var skip: Array = [level.badge_keyboard.get_rid(), level.badge_cord.get_rid()]
		var rooms := [sf.BREAK, sf.RESEARCH, sf.LAB_STORES]
		for pair in [["keyboard", level.BADGE_KEYBOARDS], ["power_cord", level.BADGE_CORDS]]:
			var size: Vector3 = GearPickup.SIZES[pair[0]]
			for n in pair[1].size():
				var where: Vector3 = pair[1][n][0]
				var hit: Dictionary = under.call(where, skip)
				var rests: bool = not hit.is_empty() and absf(level.to_local(hit.position).y - where.y) < 0.04
				var box := BoxShape3D.new()
				box.size = size - Vector3(0.02, 0.02, 0.02)
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = box
				q.transform = level.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(pair[1][n][1])), where + Vector3(0, size.y / 2.0 + 0.02, 0))
				q.exclude = skip
				var clear: bool = space.intersect_shape(q, 4).is_empty()
				var inside: bool = rooms[n].grow(-0.2).has_point(Vector2(where.x, where.z))
				if not (rests and clear and inside):
					bad.append("%s at %s (rests %s, clear %s, in its room %s)" % [pair[0], where, rests, clear, inside])
		check(bad.is_empty(), "every place the keyboard or the cord can lie is on something, clear, and in the break room, the research office or the lab stores (%s)" % [bad])
		var room_doors: Array = level.find_children("*", "Door", true, false)
		var shut: Array = ["BADGE", "BREAK", "RESEARCH", "LAB-STORES"].filter(func(id): return not room_doors.any(func(d: Door): return d.door_id == id and not d.locked))
		check(shut.is_empty(), "the badge office and the rooms the parts lie in open by their doors (%s)" % [shut])
		# Found, fitted and switched on.
		var me: int = level.players.id_of(level.player)
		for part in ["keyboard", "power_cord", "power"]:
			rig._fix(part, me)
		check(rig.lit() and rig.missing.is_empty(), "with its keyboard and cord fitted and its power on, it lights")
		var g := _game()
		var ui: TerminalUI = level.terminal_ui
		var p: Player = level.player
		var miss := func(id: String) -> String: return str(g.case_info(id).get("blank", {}).get("miss", ""))
		check(await _until(func(): return g.case_info("cameras").has("blank"), 30.0), "the cameras' case opens as the crew arrives")
		p.global_transform = Transform3D(Basis(), t.stand_point.global_position + Vector3(0, 0.1, 0))
		while rig.booting:
			await physics_frame
		ui.open(t, p)
		# The cameras: listed here, a wrong line refused, the right one answers it, and SYSOP says so here.
		ui.run("GET /cameras")
		check(not level.cameras_puzzle.solved and level._cams_at == "badge", "listing the cameras here doesn't answer it, and the click will answer on this screen")
		check(not _point_at(ui, "motion", "false") and miss.call("cameras") == level.CAM_OTHER and not level.cameras_puzzle.solved, "another camera's motion: not that one, here too")
		check(not _point_at(ui, "id", "CAM-2") and miss.call("cameras") == level.CAM_LINE, "CAM-2's id: the blank wants its motion line")
		check(_point_at(ui, "motion", "true") and level.cameras_puzzle.solved, "pointing at the motion line that's true solves it from the badge office")
		var here := "\n".join(Array(t.transcript))
		check(here.contains("cam-2 says motion in the security office") and not "\n".join(Array(level.booth.transcript)).contains("cam-2 says motion"), "SYSOP answers on the screen that asked, not the booth's")
		# Pike: the whole roster refused, a misspelt search finds nobody, the right one does.
		ui.run("SELECT * FROM guards")
		check(t.transcript[-1].contains("42501") and not level.pike_puzzle.solved, "the whole roster is refused here too: ERROR 42501")
		ui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike'")
		check(not level.pike_listed and not level.pike_puzzle.solved, "LIKE without the % finds nobody: not listed")
		ui.run("SELECT name, pin FROM guards WHERE shift = 'night'")
		check(not level.pike_listed, "every night guard isn't Pike's row on its own")
		ui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike%'")
		check(level.pike_listed and level._last_at == "badge" and not level.pike_puzzle.solved, "the right search lists Pike's row at this terminal")
		check(not _point_at(ui, "name", "PIKE, H.") and miss.call("pin") == level.PIKE_ROW, "his name: the blank wants his PIN")
		check(_point_at(ui, "pin", level.data.pike_pin) and level.pike_puzzle.solved and level.pin_slot == "last", "pointing at his PIN finds Pike, and the PIN case moves on (seed %d)" % seed)
		check("\n".join(Array(t.transcript)).contains("Officer Pike's PIN is suspended"), "WARDEN's answer prints on the badge office's screen")
		ui.close()
		level.queue_free()
		await process_frame
		await process_frame


## What floor 22 hands out stays on floor 22: X2's keyboard and cord and X3's fuses are
## left behind at either way out (floor 18 has its own to find); the break-glass
## screwdriver goes on down, for floor G's way out.
func test_level_2_leave_gear() -> void:
	print("Floor 22: its gear stays on the floor")
	var inv := Inventory.new()
	for item in ["keyboard", "power_cord", "fuse", "fuse", VentGrille.SCREWDRIVER, "walkie"]:
		inv.add(item)
	SecurityFloor.leave_gear(inv)
	check(not inv.has("keyboard") and not inv.has("power_cord") and not inv.has("fuse") and inv.has(VentGrille.SCREWDRIVER),
		"the keyboard, the cord and every fuse stay on floor 22; the screwdriver goes on down")
	check(not SecurityFloor.LEAVE_ON_22.has(VentGrille.SCREWDRIVER), "the screwdriver is never on floor 22's leave list")
	SecurityFloor.leave_gear(null)  # a machine with no player yet: nothing to drop
	# Both ways out drop it, on every machine: the exit lift and the stairs.
	var src: String = FileAccess.get_file_as_string("res://scripts/levels/level_2.gd")
	var body := func(fn: String) -> String:
		var at := src.find("func %s(" % fn)
		var end := src.find("\nfunc ", at + 1)
		return src.substr(at, end - at) if at >= 0 else ""
	check(body.call("_on_exit_lift_closed").contains("SecurityFloor.leave_gear(player.inventory)") and body.call("_on_exit").contains("SecurityFloor.leave_gear(player.inventory)"),
		"the exit lift and the stairs both leave floor 22's gear behind")


## X6: the camera lines' patch panel in the security systems room. CAM-4's lead hangs
## loose; plugged into its own jack, CAM-4's row reads live and it holds the Watcher in
## the break room. While the cameras' case is open it never reads motion, so CAM-2's is
## still the one line that answers it (Teaching's T31 and hint 2), before and after.
func test_level_2_camera_patch() -> void:
	print("Floor 22: X6, the camera re-patch")
	var sf = load("res://scripts/world/security_floor.gd")
	for seed in [5, 23, 41]:
		_game().new_run(seed)
		_game().rourke_fate = "killed"  # just the security section
		var level = load("res://scenes/level_2.tscn").instantiate()
		root.add_child(level)
		_books_read([level])
		for i in 10:
			await physics_frame
		var cp: Level2Patch = level.camera_patch
		var panel: PatchPanel = cp.panel
		var me: int = level.players.id_of(level.player)
		var row := func(id: String) -> Dictionary: return level.db.run_silent("SELECT * FROM cameras WHERE id = '%s'" % id)[0]
		var cams := func() -> Array: return JSON.parse_string(level.booth.api.request("GET /cameras").text)["cameras"]
		var moving := func() -> Array: return cams.call().filter(func(c): return c["motion"] == true).map(func(c): return c["id"])
		var port := func(label: String) -> PatchPoint: return panel.ports[panel.labels.find(label)]
		var jack := func(label: String) -> PatchPoint: return panel.jacks[panel.jack_labels.find(label)]
		var plug := func(lead: String, into: String) -> void:
			port.call(lead)._act(me, "hold") if not panel.plugged.has(panel.labels.find(lead)) else jack.call(panel.jack_labels[panel.plugged[panel.labels.find(lead)]])._act(me, "unplug")
			jack.call(into)._act(me, "plug")
		check(sf.box(sf.SERVER, 3).has_point(level.to_local(panel.global_position)) and panel.labels == Level2Patch.LABELS, "the camera lines' patch panel hangs in the security systems room, a port per camera")
		check(not panel.plugged.has(panel.labels.find("CAM-4")) and ["CAM-1", "CAM-2", "CAM-3", "CAM-5"].all(func(l): return panel.is_linked(l)), "CAM-4's lead hangs loose; the others are in their own jacks (seed %d)" % seed)
		check(["CAM-2", "CAM-3", "CAM-5"].all(func(l): return not port.call(l).enabled and not jack.call(l).enabled) and port.call("CAM-4").enabled and port.call("CAM-1").enabled,
			"the working cameras' leads are tied in (no prompt); CAM-4's and CAM-1's can be taken")
		check(row.call("CAM-4").status == "offline" and not level.cam4_live and not cp.light.visible and not level.cam_zones.has("CAM-4"), "CAM-4 starts offline, its red light dark")
		# CAM-4's lead in CAM-1's jack: still offline. CAM-1's lead out and back: still a smashed lens.
		plug.call("CAM-4", "CAM-1")
		check(not level.cam4_live and row.call("CAM-4").status == "offline" and row.call("CAM-1").status == "offline", "CAM-4's lead in CAM-1's jack runs nothing")
		plug.call("CAM-1", "CAM-1")
		check(panel.is_linked("CAM-1") and row.call("CAM-1").status == "offline" and row.call("CAM-1").note.begins_with("lens smashed"), "CAM-1 re-patched is still offline: its lens is smashed")
		var g := _game()
		check(await _until(func(): return g.case_info("cameras").has("blank"), 30.0), "the cameras' case opens as the crew arrives")
		# Re-patched while the case is open: live, but it never reads motion.
		plug.call("CAM-4", "CAM-4")
		check(level.cam4_live and cp.light.visible and row.call("CAM-4").status == "live" and row.call("CAM-4").note == "normal" and row.call("CAM-4").last_frame != null, "CAM-4's lead in its own jack: its row reads live and its light comes on")
		var w: Watcher = level.watcher
		var home: Vector3 = w.global_position
		w.global_position = level.to_global(Vector3(-11.0, 0.05, -15.5))
		await physics_frame
		check(not moving.call().has("CAM-4") and level._camera_holds(w), "with the Watcher in the break room and the case still open, CAM-4 holds it but reads no motion")
		w.global_position = home
		await physics_frame
		check(moving.call() == ["CAM-2"], "CAM-2's is still the only motion line while the case is open (%s)" % [moving.call()])
		var ui: TerminalUI = level.terminal_ui
		var p: Player = level.player
		var miss := func(id: String) -> String: return str(g.case_info(id).get("blank", {}).get("miss", ""))
		p.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 0.1, 8.6))
		ui.open(level.booth, p)
		ui.run("GET /cameras")
		var point_cam := func(id: String, column: String) -> Array:  # [found, answered]
			var lines: Array = ui.noteable_lines()
			var from := -1
			for i in lines.size():
				if lines[i].get("cells", []).any(func(c): return str(c.column) == "id" and str(c.value) == id):
					from = i
			for i in range(maxi(from, 0), lines.size()):
				var cells: Array = lines[i].get("cells", [])
				for j in cells.size():
					if from >= 0 and str(cells[j].column) == column:
						return [true, ui.use_cell(i, j)]
			return [false, false]
		var said: Array = point_cam.call("CAM-4", "status")
		check(said == [true, false] and not level.cameras_puzzle.solved, "CAM-4's live status: not the answer")
		said = point_cam.call("CAM-4", "motion")
		check(said == [true, false] and miss.call("cameras") == level.CAM_OTHER, "CAM-4's motion: not that one")
		check(_point_at(ui, "motion", "true") and level.cameras_puzzle.solved, "CAM-2's motion line still solves it with CAM-4 re-patched")
		ui.close()
		# After the case: CAM-4 reads motion like any camera; unplugged, it stops again.
		w.global_position = level.to_global(Vector3(-11.0, 0.05, -15.5))
		await physics_frame
		check(moving.call().has("CAM-4"), "after the case, the Watcher in the break room shows on CAM-4 (%s)" % [moving.call()])
		jack.call("CAM-4")._act(me, "unplug")
		port.call("CAM-4")._act(me, "drop")
		check(not level.cam4_live and not cp.light.visible and row.call("CAM-4").status == "offline" and row.call("CAM-4").last_frame == null and not level._camera_holds(w) and not moving.call().has("CAM-4"),
			"pulled out again, CAM-4 is offline, dark, and holds nothing")
		w.global_position = home
		level.queue_free()
		await process_frame
		await process_frame


## X1: the equipment room's confiscation cage. Padlocked; holding the screwdriver, the
## hinge pins lift out and the door comes off. The carton's tag is W26, and whoever
## takes the door off earns Lost Property (W27/W28), only them.
func test_level_2_cage() -> void:
	print("Floor 22: X1, the equipment cage")
	_game().new_run(5)
	_game().rourke_fate = "killed"
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])
	for i in 10:
		await physics_frame
	var sf = load("res://scripts/world/security_floor.gd")
	var c: Level2Cage = level.cage
	var p: Player = level.player
	var r: Rect2 = Level2Cage.CAGE
	check(sf.EQUIPMENT.encloses(r) and not c.is_open, "the cage stands in the equipment room, shut")
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var through := func() -> Dictionary:  # straight in through the doorway, at chest height
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(level.to_global(Vector3(Level2Cage.DOOR_X, 1.2, r.position.y - 0.5)), level.to_global(Vector3(Level2Cage.DOOR_X, 1.2, r.position.y + 0.3)), 1))
	var shut: Dictionary = through.call()
	check(not shut.is_empty() and str(shut.collider.name) == "CageDoorBody", "its door blocks the way in")
	check(c.tag.title == "CONFISCATED - FLOOR 22" and c.tag.plain_text().contains("Badge: VIS-07") and c.tag.plain_text().contains("Hold for the security manager.") and c.tag.lines()[-1].hand and c.tag.lines()[-1].text == "Never collected.",
		"the carton's tag is W26, word for word")
	check(Achievements.LIST.any(func(a): return a.id == Level2Cage.FOUND and a.name == "Lost Property" and a.hint == "Got into the security floor's confiscation cage."), "Lost Property is W27/W28, word for word")
	# Empty hands, a screwdriver in a pocket, one in hand.
	var bare: String = c.lock.get_prompt(p)
	p.inventory.add(VentGrille.SCREWDRIVER)
	if p.inventory.active_item() == VentGrille.SCREWDRIVER:
		p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.SCREWDRIVER))
	var pocketed: String = c.lock.get_prompt(p)
	c.lock.interact(p)
	await physics_frame
	check(bare == Level2Cage.PADLOCKED and pocketed == VentGrille.TOOL_HINT % "screwdriver" and not c.is_open,
		"empty-handed: \"%s\"; with the screwdriver in a pocket: \"%s\", and it stays shut" % [bare, pocketed])
	p.inventory.use_slot(p.inventory.hotbar.find(VentGrille.SCREWDRIVER))
	var held: String = c.lock.get_prompt(p)
	var net := get_root().get_node("/root/Net")
	net.profile.earned.erase(Level2Cage.FOUND)
	c.lock.interact(p)
	for i in 3:
		await physics_frame
	check(held == "[E] " + Level2Cage.LIFT_PINS and c.is_open and c.lock.get_prompt(p) == "", "in hand: \"%s\", and the door comes off" % held)
	var open: Dictionary = through.call()
	check(open.is_empty() or str(open.collider.name) == "CageCarton", "the doorway is clear (%s)" % [open.get("collider", null)])
	check(not r.has_point(Vector2(c.door.position.x, c.door.position.z)) and sf.EQUIPMENT.grow(-0.3).has_point(Vector2(c.door.position.x, c.door.position.z)),
		"the door stands outside the cage, in the room")
	check(p.inventory.has(VentGrille.SCREWDRIVER), "the screwdriver isn't used up")
	check(net.profile.earned.has(Level2Cage.FOUND), "whoever took the door off earns Lost Property")
	var skin: Dictionary = Cosmetics.info("badge", "vis07_torn")
	check(skin.get("name", "") == "VIS-07 (torn)" and Cosmetics.is_secret(skin) and Cosmetics.unlocked_by(Level2Cage.FOUND) == [skin] and net.profile.has_item("badge/vis07_torn"),
		"and with it the VIS-07 (torn) badge skin (W32), a secret until it's theirs")
	level.queue_free()
	await process_frame


## X7: Secure Lab C's incubator alarm. Switched on, it beeps and flashes, and each beep
## is a loud noise the hunting Watcher hears from anywhere on the floor; after ALARM_S
## WARDEN silences it (Augustine's call 2b), and it can be switched on again.
func test_level_2_incubator_alarm() -> void:
	print("Floor 22: X7, the incubator alarm")
	_game().new_run(5)
	_game().rourke_fate = "killed"
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])
	for i in 10:
		await physics_frame
	var sf = load("res://scripts/world/security_floor.gd")
	var a: Level2Alarm = level.incubator_alarm
	var p: Player = level.player
	check(sf.box(sf.LAB_C, 3).has_point(level.to_local(a.switch.global_position)) and a.switch.get_prompt(p) == "[E] " + Level2Alarm.SWITCH_ON and not a.on and not a.light.visible,
		"Lab C's incubator has an alarm switch, off, its light dark")
	var near: Array = Level2Wing.EQUIPMENT.filter(func(e): return e[2] == "incubator" and e[0].distance_to(Level2Alarm.INCUBATOR) < 0.01)
	check(near.size() == 1, "the switch is on one of Lab C's incubators")
	# The Watcher hunting at the far end of the floor.
	var w: Watcher = level.watcher
	w.active = true
	w.hunts = true
	w.global_position = level.to_global(Vector3(-3, 0.05, 8.0))
	w.heard_at = Vector3.INF
	a.switch.interact(p)
	await physics_frame
	await physics_frame
	var at: Vector3 = level.to_global(Level2Alarm.SWITCH)
	check(a.on and a.switch.get_prompt(p) == "[E] " + Level2Alarm.SWITCH_OFF and w.heard_at.distance_to(at) < 0.01,
		"switched on, it sounds, and the Watcher hears it from the booth corridor, %.0f m away" % w.global_position.distance_to(at))
	check((a.get_meta("sounds_played", []) as Array).size() > 0, "it beeps")
	# After its time, WARDEN silences it.
	a._sounded = Level2Alarm.ALARM_S - 0.01
	await physics_frame
	await physics_frame
	check(not a.on and not a.light.visible and a.switch.get_prompt(p) == "[E] " + Level2Alarm.SWITCH_ON, "after %d s WARDEN silences it, and it can be switched on again" % int(Level2Alarm.ALARM_S))
	var said: String = "\n".join(Array(level.booth.transcript) + Array(level.booth.boot_lines))
	check(Level2Alarm.WARDEN_LINE == "WARDEN: LAB C INCUBATOR ALARM CHECKED. FALSE ALARM. SILENCED." and said.count(Level2Alarm.WARDEN_LINE) == 1,
		"WARDEN tells the floor's terminals it checked the alarm and silenced it, word for word (W33)")
	w.heard_at = Vector3.INF
	for i in 5:
		await physics_frame
	check(w.heard_at == Vector3.INF, "silenced, it lures nothing")
	a.switch.interact(p)
	await physics_frame
	a.switch.interact(p)
	await physics_frame
	check(not a.on, "switched on and off again by hand")
	said = "\n".join(Array(level.booth.transcript) + Array(level.booth.boot_lines))
	check(said.count(Level2Alarm.WARDEN_LINE) == 1, "switched off by hand, WARDEN says nothing")
	level.queue_free()
	await process_frame


## X4: lab support's walk-in cold room, a place to shut yourself in away from the Watcher.
## It opens from inside too (call 3, default a); its temperature log is room find F4.
func test_level_2_cold_room() -> void:
	print("Floor 22: X4, the cold room")
	_game().new_run(5)
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var sf = load("res://scripts/world/security_floor.gd")
	var cr: Rect2 = Level2Wing.COLD_ROOM
	var door: Door = level.get_node_or_null("Door_ColdRoom")
	check(door != null and not door.is_open and not door.locked and not door.one_way, "the cold room's door starts shut, and opens from either side")
	check(sf.LAB_SUPPORT.encloses(cr), "the cold room stands inside lab support")
	var inner := Rect2(cr.position + Vector2(0.01, 0.01), cr.size - Vector2(Level2Wing.COLD_PANEL + 0.01, Level2Wing.COLD_PANEL + 0.01))
	check(inner.size.x >= 3.0 and inner.size.y >= 3.0 and Level2Wing.COLD_H >= CrewBody.largest().stand + 0.3, "inside, the cold room fits the crew's largest body standing")
	var at: Vector3 = level.to_local(door.global_position)
	check(absf(at.x - cr.end.x + Level2Wing.COLD_PANEL / 2.0) < 0.01 and at.z > cr.position.y and at.z < cr.end.y and door.size.z <= sf.SIDE_DOOR, "its door is in its east side, no wider than a side room's (too narrow for the Watcher)")
	var log: Document = door.get_node_or_null("Doc_ColdRoomLog")
	check(log != null and log.title == "COLD ROOM 22-1  -  TEMPERATURE LOG" and log.plain_text().contains("KEEP BETWEEN 2 AND 8 C") and log.plain_text().contains("12.5"), "the cold room's temperature log (room find F4) hangs on its door, word for word")
	var inside_light := false
	for l in level.lights.get("wing_lab_support", []):
		var p: Vector3 = level.to_local(l.global_position)
		inside_light = inside_light or inner.has_point(Vector2(p.x, p.z))
	check(inside_light, "the cold room has a light of its own, on lab support's fuse")
	door.set_open(true, true)
	check(door.is_open, "the cold room's door opens")
	door.set_open(false, true)
	check(not door.is_open, "and shuts again")
	level.queue_free()
	await process_frame


## The approved room finds F1 (the visitor book) and F5 (Vale's desk drawer), word for
## word with Voice's edits; F3 and F4 have their own set pieces' tests.
func test_level_2_room_finds() -> void:
	print("Floor 22: room finds F1 and F5")
	var finds = load("res://scripts/levels/level_2_finds.gd")  # by path: it reaches ArtDress, which reaches the Game autoload
	_game().new_run(5)
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var sf = load("res://scripts/world/security_floor.gd")
	var book: Document = level.geo.get_node_or_null("Doc_VisitorBook")
	var text: String = book.plain_text() if book else ""
	check(book != null and book.title == finds.VISITOR_BOOK_TITLE and sf.box(sf.RECEPTION, 2).has_point(level.to_local(book.global_position)), "the visitor book lies open on the night desk")
	check(["M. Ashby / Tri-County Cable", "Ceiling, lab corridor", "22:05", "Tri-County Cable Co.", "17:40", "18:55", "Byte-Right IT x", "Secure Lab B", "23:55", "escort: R-0117"].all(func(t): return text.contains(t)), "the visitor book says what was approved (F1, with Voice's edits)")
	var order: Document = level.geo.get_node_or_null("Doc_WorkOrder4471")
	check(order != null and sf.box(sf.SERVER, 2).has_point(level.to_local(order.global_position)) and order.plain_text().contains("Status still reads LIVE.") and order.plain_text().contains("- Facilities") and order.lines()[-1].hand, "the CAM-2 work order (F2) lies in the security systems room's in-tray, word for word")
	var ped: Node3D = level.geo.get_node_or_null("ValePedestal")
	var desk: Vector3 = finds.vale_desk()
	check(ped != null and Vector2(ped.position.x, ped.position.z).distance_to(Vector2(desk.x, desk.z)) < 0.8 and sf.box(sf.RESEARCH, 2).has_point(ped.position), "Vale's desk in the research office has a pedestal of drawers")
	var drawers: Array = ArtProps.drawers_of(ped) if ped else []
	var note: Document = ped.find_child("Doc_ValeNote", true, false) if ped else null
	check(drawers.size() == 3 and note != null and drawers[0].inside == note and not note.enabled, "her note lies in the top drawer, out of reach while it's shut")
	check(note != null and note.plain_text() == finds.VALE_NOTE and note.lines()[0].hand, "the note is F5, in her hand, word for word")
	drawers[0]._set_open(level.players.id_of(level.player), true)
	check(note.enabled and note.visible, "opened, the drawer gives up the note")
	level.queue_free()
	await process_frame


func test_security_floor_places() -> void:
	print("Floor 22: rooms and named places (SecurityFloor)")
	var sf = load("res://scripts/world/security_floor.gd")
	_game().new_run(7)
	_game().rourke_fate = "killed"
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var near := func(node: Node3D, name: String) -> bool:
		return level.to_local(node.global_position).distance_to(sf.at(name)) < 0.01
	var turned := func(node: Node3D, name: String) -> bool:
		return absf(wrapf(node.global_rotation_degrees.y - level.global_rotation_degrees.y - sf.yaw(name), -180.0, 180.0)) < 0.01
	var papers := {"Lockdown PIN policy": "lockdown_policy", "Badge reader card": "reader_card", "NIGHT SHIFT SIGN-IN      DATE: 10/15": "sign_in_sheet",
		"Camera system card": "camera_card", "WARDEN manual, p.12": "warden_manual", "Masking tape": "masking_tape",
		"Door controller card": "door_card", "Incident statement": "incident_statement", "Night shift roster": "night_roster",
		"Secure Lab B door card": "lab_door_card"}
	var docs: Array = level.find_children("*", "Document", true, false)
	for title in papers:
		var name: String = papers[title]
		var found: Array = docs.filter(func(d): return d.title == title)
		check(found.size() == 1 and near.call(found[0], name) and turned.call(found[0], name), "%s lies on its named place, %s" % [title, name])
		check(sf.anchor(name).origin == sf.at(name), "%s's anchor is a transform at the same place" % name)
	var notice = level.geo.find_child("ShiftChangeNotice", true, false)
	check(notice != null and near.call(notice, "shift_notice"), "the shift-change notice is on its named place")
	for name in ["keyboard_tray_note", "bezel_note"]:
		var on: Array = docs.filter(func(d): return d.title == "Sticky note" and near.call(d, name))
		check(on.size() == 1, "a sticky note is on %s" % name)
	var card = level.geo.find_child("PolicyCard", true, false)
	check(card != null and near.call(card, "policy_card"), "the policy card is on the booth desk's named place")
	check(near.call(level.booth, "booth_terminal") and near.call(level.panel, "vestibule_panel") and near.call(level.lab.terminal, "vale_terminal"),
		"the booth, the vestibule panel and Vale's terminal are on their named places")
	check(near.call(level.office_pad, "office_pad") and near.call(level.exit_pad, "exit_pad") and near.call(level.seal_button, "seal_button"),
		"both keypads and the seal button are on their named places")
	check(near.call(level.vent_grate, "vent_grate") and near.call(level.vent_hatch, "vent_hatch") and near.call(level.screwdrivers, "key_box"),
		"the vent's grate and hatch and the screwdrivers are on their named places")
	check(near.call(level.arrival_lift, "arrival_lift") and near.call(level.exit_lift, "exit_lift"), "both lifts are on their named places")
	check(level.spawn.is_equal_approx(sf.anchor("spawn")), "players start on the spawn's named place, facing out of the car")
	var all_doors: Array = level.find_children("*", "Door", true, false)
	for id in sf.DOORS:
		var door = level.doors.get(id)
		if door == null:  # the side rooms' plain doors aren't in the doors table
			var by_id: Array = all_doors.filter(func(d): return d.door_id == id)
			door = by_id[0] if by_id.size() == 1 else null
		check(door != null, "door %s is built" % id)
		if door == null:
			continue
		var at: Vector3 = level.to_local(door.global_position)
		var spot: Vector3 = sf.DOORS[id]
		check(Vector2(at.x, at.z).distance_to(Vector2(spot.x, spot.z)) < 0.8, "door %s stands in its doorway" % id)
		var r: Rect2 = sf.all_rooms()[sf.DOOR_ROOMS[id]]
		check(r.grow(0.3).has_point(Vector2(spot.x, spot.z)) and not r.grow(-0.3).has_point(Vector2(spot.x, spot.z)),
			"door %s is in a wall of the room it opens into, %s" % [id, sf.DOOR_ROOMS[id]])
		if id == sf.BACK_DOOR:
			check(door.locked and level.geo.get_node_or_null("Sign_" + id) == null, "the office's back door is locked until it wakes, with no sign")
		elif not id in sf.DB_DOORS:
			var shut: bool = sf.DOOR_ROOMS[id] in sf.STAFF_ROOMS and not sf.DOOR_ROOMS[id] in sf.OPEN_ROOMS
			check(door.locked == shut and level.geo.get_node_or_null("Sign_" + id) is Label3D and level.geo.get_node("Sign_" + id).text == sf.SIGNS[id],
				"door %s is %s, with its approved sign over it" % [id, "locked tonight" if shut else "open"])
	var rooms: Dictionary = sf.all_rooms()
	for rid in rooms:
		var r: Rect2 = rooms[rid]
		check(r.size.x > 0 and r.size.y > 0, "room %s has a size" % rid)
		for other in rooms:
			if other != rid:
				check(r.intersection(rooms[other]).get_area() < 0.001, "rooms %s and %s don't overlap" % [rid, other])
	# Teaching's paper spread: the places the papers move to, and the hides on the way.
	var badge: Rect2 = sf.BADGE
	for k in ["badge_office_reader", "badge_office_card", "badge_office_notice"]:
		var at: Vector3 = sf.at(k)
		check(absf(at.x - (badge.end.x - 0.1)) < 0.06 and at.z > badge.position.y and at.z < badge.end.y and absf(at.z - sf.DOORS["BADGE"].z) < 0.5 and sf.yaw(k) == 90.0,
			"%s hangs on the badge office's east wall, across from its door, facing it" % k)
	check(sf.at("badge_office_card").y < sf.at("badge_office_reader").y and sf.at("badge_office_notice").y > sf.at("badge_office_reader").y, "the card under the reader, the notice above it")
	var sheet: Vector3 = sf.at("night_desk_sheet")
	check(absf(sheet.x - Level2Floor.NIGHT_DESK.x) < 0.5 and absf(sheet.z - (sf.RECEPTION.position.y + 0.14)) < 0.02 and absf(sheet.y - 1.45) < 0.05 and sf.yaw("night_desk_sheet") == 180.0,
		"the sign-in sheet's place: the wall behind the night desk, 1.45 m up, facing the desk")
	check("badge" in sf.OPEN_ROOMS, "the badge office stands open")
	var counter = level.get_node_or_null("Hide_badge_counter")
	var cupboard = level.get_node_or_null("Hide_vestibule_cupboard")
	check(counter is HidingSpot and counter.tucked and badge.has_point(Vector2(level.to_local(counter.global_position).x, level.to_local(counter.global_position).z)),
		"you can hide under the badge office's counter")
	check(cupboard is HidingSpot and cupboard.spot_kind == "cabinet" and sf.space(sf.VESTIBULE, 4).has_point(level.to_local(cupboard.global_position)),
		"and in the vestibule's supply cupboard")
	check(sf.at("vestibule_cupboard").distance_to(sf.at("vestibule_panel")) < 12.0 and sf.at("vestibule_cupboard").distance_to(sf.door_at("SEC-EXIT", 0.0)) < 12.0,
		"the cupboard is within 12 m of the panel and SEC-EXIT (watcher.md)")
	check(level.get_node_or_null("IdleSpot_badge") != null, "the badge office's staff just stepped out (an idle spot)")
	# The kept rooms' hides (layout-plan room table): under the CCTV desk, a wall locker
	# you see out of, the two showers; and the dark observation room stands open.
	var kept_hides := {"Hide_cctv_desk": [sf.CAMERA_ROOM, "desk"], "Hide_locker_room": [sf.LOCKERS, "locker"],
		"Hide_shower_1": [sf.LOCKERS, "cabinet"], "Hide_shower_2": [sf.LOCKERS, "cabinet"]}
	for hn in kept_hides:
		var h = level.get_node_or_null(hn)
		var hat: Vector3 = level.to_local(h.global_position) if h else Vector3.INF
		check(h is HidingSpot and h.spot_kind == kept_hides[hn][1] and (kept_hides[hn][0] as Rect2).has_point(Vector2(hat.x, hat.z)),
			"%s is a %s hide in its room" % [hn, kept_hides[hn][1]])
	var locker_hide = level.get_node_or_null("Hide_locker_room")
	check(locker_hide != null and locker_hide.see_out, "you can see out of the locker room's wall locker")
	check("observation" in sf.OPEN_ROOMS, "the observation room stands open")
	# The new staff rooms (rooms PR 5): open, with their hides; each stall's door
	# belongs to its hide (it's pushed to while someone's in there).
	for k in ["break", "men", "women", "janitor"]:
		check(k in sf.OPEN_ROOMS, "the %s room stands open" % k)
	var under_table = level.get_node_or_null("Hide_break_table")
	check(under_table is HidingSpot and under_table.tucked, "you can hide under the break room's table")
	for slug in ["men", "women"]:
		var room: Rect2 = sf.MEN if slug == "men" else sf.WOMEN
		var door_at: Vector3 = sf.DOORS["MEN" if slug == "men" else "WOMEN"]
		for n in [1, 2]:
			var st = level.get_node_or_null("Hide_%s_stall_%d" % [slug, n])
			var leaf = level.find_child("StallDoor_%s_%d" % [slug, n], true, false)
			var sat: Vector3 = level.to_local(st.global_position) if st else Vector3.INF
			check(st is HidingSpot and room.has_point(Vector2(sat.x, sat.z)) and leaf is StallDoor and leaf.spot == st,
				"%s stall %d: a hide in the room, its door shuts while you're in it" % [slug, n])
			check(st != null and absf(sat.x - door_at.x) > 3.0, "%s stall %d is across the room from its door" % [slug, n])
	check(level.get_node_or_null("IdleSpot_break") != null, "the break room's staff just stepped out (an idle spot)")
	# The equipment and security systems rooms (rooms PR 6): open; the key cabinet opens.
	for k in ["equipment", "server"]:
		check(k in sf.OPEN_ROOMS, "the %s room stands open" % k)
	var key_cab = level.geo.get_node_or_null("KeyCabinet")
	check(key_cab != null and not ArtProps.drawers_of(key_cab).is_empty(), "the equipment room's key cabinet has a door that opens")
	check(level.get_node_or_null("IdleSpot_equipment") != null, "the equipment room's staff just stepped out (an idle spot)")
	# The lab wing (rooms PR 7): every room open; the lab stores' flammables cabinet is a
	# hide; Lab A stays dark (its fuse is X3's); the others are lit.
	for k in ["lab_a", "lab_support", "research", "lab_c", "lab_stores"]:
		check(k in sf.OPEN_ROOMS, "the %s room stands open" % k)
	var flam = level.get_node_or_null("Hide_stores_cabinet")
	check(flam is HidingSpot and sf.box(sf.LAB_STORES, 3).has_point(flam.global_position), "the lab stores' flammables cabinet is a hiding spot, in the stores")
	var lit_in := func(r: Rect2) -> bool:
		for g in level.lights:
			for l in level.lights[g]:
				if sf.box(r, 4).has_point(level.to_local(l.global_position)) and l.light_energy > 0.0:
					return true
		return false
	check(not lit_in.call(sf.LAB_A), "Lab A is dark: its fuse is missing (X3)")
	for r in [sf.LAB_SUPPORT, sf.RESEARCH, sf.LAB_C, sf.LAB_STORES]:
		check(lit_in.call(r), "the lab wing's room at %s has a light" % r.position)
	for k in ["lab_support", "research", "lab_c", "lab_stores"]:
		check(level.get_node_or_null("IdleSpot_" + k) != null, "the %s room's staff just stepped out (an idle spot)" % k)
	for room in {"office": "security office", "cctv": "CCTV room"}.keys():
		check(level.get_node_or_null("IdleSpot_" + room) != null, "the %s's staff just stepped out (an idle spot)" % {"office": "security office", "cctv": "CCTV room"}[room])
	# The first hiding spot once it wakes: the supply cupboard by the booth, with the
	# approved scratch on the inside of its doors, read only from inside.
	var booth_hide = level.get_node_or_null("Hide_booth_cupboard")
	var booth_at: Vector3 = sf.at("booth_terminal")
	var hides: Array = level.find_children("Hide_*", "HidingSpot", false, false)
	hides.sort_custom(func(a, b): return level.to_local(a.global_position).distance_to(booth_at) < level.to_local(b.global_position).distance_to(booth_at))
	check(booth_hide is HidingSpot and hides[0] == booth_hide and level.to_local(booth_hide.global_position).distance_to(booth_at) < 6.0,
		"the booth's supply cupboard is the nearest hide to the booth (%.1f m)" % (level.to_local(booth_hide.global_position).distance_to(booth_at) if booth_hide else -1.0))
	var scratch: Node3D = level.geo.get_node_or_null("Scratch_booth_cupboard")
	var words: Label3D = scratch.find_child("Words", true, false) if scratch else null
	check(words != null and words.text == "IF YOU'RE LOOKING AT IT, IT WON'T GO AWAY!" and not words.double_sided and words.visibility_range_end <= Level2Floor.CUPBOARD.z + 0.31,
		"inside its doors, scratched: \"If you're looking at it, it won't go away!\", seen only from inside")
	if scratch and booth_hide:
		var into: Vector3 = scratch.global_transform.basis.z  # a Label3D faces +Z
		var to_seat: Vector3 = (booth_hide.global_position - scratch.global_position) * Vector3(1, 0, 1)
		check(into.dot(to_seat.normalized()) > 0.9 and to_seat.length() < Level2Floor.CUPBOARD.z, "it faces whoever is hiding in there")
	var stairs: GDScript = load("res://scripts/world/stairwell.gd")  # loaded here: it reaches the Game autoload
	check(sf.LIFT_DOOR == Vector2(Elevator.DOORWAY, Elevator.DOOR_H) and sf.STAIR_DOOR == Vector2(stairs.DOOR_W, stairs.DOOR_H),
		"the lift and stair doorways written out in SecurityFloor match the lifts' and the stairs'")
	for stage in sf.STAGES:
		var at: Vector3 = sf.STAGES[stage][0]
		check(sf.OFFICE.has_point(Vector2(at.x, at.z)), "the Watcher's %s stage is in the office" % stage)
	for name in ["vestibule_respawn", "lab_respawn", "spawn"]:
		var at: Vector3 = sf.at(name)
		var inside := false
		for r in sf.rooms().values():
			inside = inside or (r as Rect2).has_point(Vector2(at.x, at.z))
		check(inside or name == "spawn", "the place %s is inside a room" % name)
	level.free()


## Floor 14's secret: the arrival car's certificate is dated 02/29/1997. Pointing at
## that line earns Leap of Faith for the pointer only; any other line earns nothing.
func test_level_1_leap_of_faith() -> void:
	print("Floor 14: Leap of Faith (the lift certificate's date)")
	var net: Node = root.get_node("/root/Net")
	var was = net.profile
	net.profile = Profile.new()
	_game().new_run(7)
	var level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var certs: Array = level.find_children("*", "Document", true, false).filter(func(d): return d.title == "COUNTY ELEVATOR SAFETY BOARD")
	var dated: Array = certs[0].lines().filter(func(l): return str(l.text).contains("02/29/1997")) if certs.size() == 1 else []
	check(certs.size() == 1 and dated.size() == 1 and not dated[0].has("piece"), "the lobby's lift certificate has one printed line dated 02/29/1997, with no piece on it")
	var game := _game()
	game.line_noted.emit("Next inspection due: 02/28/1998", "document")
	check(not net.profile.earned.has("secret:leap_of_faith"), "pointing at another line earns nothing")
	game.line_noted.emit(str(dated[0].text) if dated.size() == 1 else "", "document")
	check(net.profile.earned.has("secret:leap_of_faith") and Achievements.name_of("secret:leap_of_faith") == "Leap of Faith"
		and Achievements.hint("secret:leap_of_faith") == "Notice a date that never happened.", "pointing at the date earns Leap of Faith, with its approved name and line")
	level.free()
	net.profile = was


func test_level_1_scene() -> void:
	print("Level 1 scene: the server floor")
	_game().new_run(7)
	var level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	check(level.doors["SRA-EXIT"].is_open == false and level.room_c_door.locked, "Server Room A's rear door and Server Room C start stuck")
	var z: String = level.zone
	check(level.plate_text("SRC") == "SRC" and not level.plate_text("SRA-EXIT").contains("ZONE"), "door plates name the door, not its zone: only the doors query gives that")
	check((level.door_plates["SRC"].material_override as StandardMaterial3D).albedo_color.r > 0.8 and (level.door_plates["NOC"].material_override as StandardMaterial3D).albedo_color.g > 0.8, "stuck doors' plates are red, the rest green")
	check(not _doc_has(level, "zone %s" % z) and not _doc_has(level, "zone A") and not Array(level.terminal.boot_lines).any(func(l): return l.contains("zone %s" % z) or l.contains("(zone")), "nothing printed names the faulted zone")
	check(not level.lights["1-BREAK"][0].visible and level.lights["noc"][0].visible, "the break room's bulb is dead, by its row in the lights table")
	check(not level.elevator.button.enabled and level.elevator.open_amount == 0.0, "the elevator up is out of service")
	check(level.terminal.locked, "the terminal waits for Rourke's maintenance session")
	level._on_panel(null, level.answer)
	check(not level.controller_puzzle.solved and level.doors["SRA-EXIT"].is_open == false, "the racks do nothing before Rourke asks")
	level._on_asked()
	check(not level.terminal.locked and _game().current_todo() != "", "once Rourke asks, the terminal opens and the job goes on the to-do list")
	check(_game().current_case() == "controller" and _game().case_objective("controller") == level.OBJ_CONTROLLER,
		"the controller is the case in hand, and its page says what to do in the same words as the to-do list")
	_game().open_case("dark_room", level.DARK_CASE, ["lights"])
	check(_game().current_case() == "controller" and _game().side_cases().any(func(c): return c.id == "dark_room"), "the dark break room is a side case: it doesn't take the controller's page")
	level._on_panel(null, level.answer)
	check(not level.controller_puzzle.solved and level.doors["SRA-EXIT"].is_open == false and level.panels_locked_until == 0.0 and level.hud._notice.text.contains("NO POWER"), "pressing racks can't stand in for the query: no power until the terminal finds the controller")
	check(not level.rourke.is_in_group(VoiceChat.INTERFERENCE_GROUP) and Rourke.State.keys()[level.rourke.state] != "CHASE", "no fight on the server floor")
	# Every room of the floor is on the navigation mesh, reachable from the arrival corridor.
	var map: RID = level.get_world_3d().navigation_map
	for i in 5:
		await physics_frame
	var sf = load("res://scripts/world/server_floor.gd")  # ServerFloor: floor 14's rooms and named places
	var from: Vector3 = level.to_global(sf.mid(sf.SOUTH_CORRIDOR))
	var rooms := {"the NOC": sf.NOC, "the cable vault": sf.CABLE_VAULT, "Server Room B": sf.SERVER_ROOM_B,
		"the break room": sf.BREAK_ROOM, "Server Room C": sf.SERVER_ROOM_C, "the north corridor": sf.NORTH_CORRIDOR}
	for room_name in rooms:
		var to: Vector3 = level.to_global(sf.mid(rooms[room_name]))
		var path := NavigationServer3D.map_get_path(map, from, to, true)
		check(path.size() > 1 and path[path.size() - 1].distance_to(to) < 1.0, "%s is reachable on foot" % room_name)
	var round_west := NavigationServer3D.map_get_path(map, level.to_global(sf.door("NOC") + Vector3(0, 0, 1)), level.to_global(sf.door("CABLE-VAULT") + Vector3(0, 0, -1.5)), true)
	check(round_west.size() > 1 and Array(round_west).all(func(q): return level.to_local(q).x < sf.SERVER_ROOM_A.position.x - 0.5), "the west side loops round through the NOC and the cable vault, not Server Room A")

	level.terminal_ui.open(level.terminal, level.player)
	var ui: TerminalUI = level.terminal_ui
	var g := _game()
	var miss := func(id: String) -> String: return str(g.case_info(id).get("blank", {}).get("miss", ""))
	check(g.main_case() == "controller" and g.pieces_total("controller") == 2 and g.case_query("controller").begins_with("SELECT name, zone FROM enter_table_name WHERE locked = enter_number"),
		"the controller case's first step shows the doors query, asking for the doors table and the stuck number (S7-S9)")
	var shift_log := _doc(level, "NOC SHIFT LOG")
	check(shift_log.plain_text().contains("22:44  doors table: all three show locked = 1.") and shift_log.piece_lines().all(func(at): return at.line == 2), "the shift log's 22:44 line names the doors table and locked = 1, and both pieces are on it (S2)")
	shift_log._on_used(level.player)
	shift_log.take_line(level.player, 2)
	check(g.has_piece("controller", "doors") and g.has_piece("controller", "locked") and g.case_query("controller") == "SELECT name, zone FROM doors WHERE locked = 1;"
		and g.case_info("controller").clues.any(func(k): return k.text == "The doors table marks a stuck door as locked = 1."), "clicking it puts both in the query, and its notebook line on the case (S3)")
	var reminders: Document = level.find_children("*", "Document", true, false).filter(func(d): return d.title == "Reminders")[0]
	reminders._on_used(level.player)
	check(not g.has_piece("controller", "status"), "reading Mercer's reminders doesn't take the status piece on its own")
	reminders.take_line(level.player, reminders.piece_lines()[0].line)
	check(g.has_piece("controller", "status") and g.case_info("controller").clues.any(func(k): return k.from == "Reminders"), "clicking its 'fault' line takes the status piece, and its clues go on the case page too")
	check(level.terminal.hint_case() == "controller" and level.terminal.puzzles[0] == level.stuck_doors_puzzle, "the first hints are for the stuck doors, on the controller's case page")
	for bad in ["SELECT name, zone FROM doors", "SELECT name, zone FROM doors WHERE locked = 0", "SELECT name FROM doors WHERE locked = 1"]:
		ui.run(bad)
		check(not level.stuck_listed, "stuck doors: '%s' isn't it" % bad)
	ui.run("SELECT name, zone FROM doors WHERE locked = 1")
	check(level.stuck_listed and not level.stuck_doors_puzzle.solved and TerminalUI._plain(level.terminal.transcript[-1]).contains("the three on the shift log share one zone"), "WHERE locked = 1 lists the stuck doors and SYSOP says the three share a zone (S29), but the step waits for the click")
	check(not _point_at(ui, "name", "Server Room C") and miss.call("controller") == level.ZONE_ROW, "pointing at a stuck door's name: the pencil says the blank wants their zone (S14)")
	var cold: String = level.db.run_silent("SELECT zone FROM doors WHERE id = 'COLD-LAB'")[0]["zone"]
	check(not _point_at(ui, "zone", cold, "Cold Lab") and miss.call("controller") == level.ZONE_OTHER_FLOOR, "the Cold Lab's zone: another floor's door (S15)")
	check(_point_at(ui, "zone", z, "Server Room C") and level.stuck_doors_puzzle.solved and not level.controller_puzzle.solved, "a stuck door's zone answers the first slot (S13): a step, not the answer")
	check(g.has_piece("controller", "zone") and g.case_query("controller").contains("zone = '%s' AND status = 'fault'" % z) and g.case_query("controller").begins_with("SELECT id FROM"), "the case's query moves on to the controller's, with the zone written in")
	check(g.current_todo() == "Find the door controller that keeps faulting, and reset it" and g.case_checklist("controller").filter(func(l): return l.done and l.text in [level.CONTROLLER_STEPS[0].text, level.CONTROLLER_STEPS[1].text]).size() == 2, "running the doors and pointing at the zone are ticked, and the to-do moves on to the controller")
	check(g.case_info("controller").get("answered", []).size() == 1 and g.case_info("controller").answered[0].filled == z and g.case_info("controller").blank.prompt == level.SLOT_CONTROLLER, "the zone stays written on the page, over the controller's slot (S17)")
	ui.run("SELECT * FROM door_controllers WHERE zone = '%s'" % z)
	check(not level.controller_listed, "zone alone isn't enough")
	var offline: String = level.db.run_silent("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'offline'" % z)[0]["id"]
	check(not _point_at(ui, "id", offline) and miss.call("controller") == level.CTRL_OFFLINE, "the zone's 'offline' controller: switched off on purpose (S19)")
	check(g.pieces_found("controller") == 3 and g.case_next("controller") == level.CONTROLLER_STEPS[2].text, "with all three pieces in, next is running the query, not counting")
	ui.run("SELECT * FROM door_controllers WHERE status = 'fault'")
	var elsewhere: String = level.db.run_silent("SELECT id FROM door_controllers WHERE zone != '%s' AND status = 'fault'" % z)[0]["id"]
	check(not _point_at(ui, "id", elsewhere) and miss.call("controller") == level.CTRL_ELSEWHERE, "a faulted controller in another zone: the pencil says so (S20)")
	ui.run("SELECT * FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % z)
	check(level.controller_listed and not level.controller_puzzle.solved, "WHERE + AND puts the controller on screen")
	check(not _point_at(ui, "zone", z, level.answer) and miss.call("controller") == level.CTRL_ROW, "its row's zone: the blank wants its id (S18)")
	check(_point_at(ui, "id", level.answer) and level.controller_puzzle.solved, "pointing at its id finds the controller")
	check(g.case_checklist("controller").any(func(l): return l.text == level.CONTROLLER_STEPS[2].text and l.done), "and running it is ticked on the case's checklist")
	# The reset's sign-off wants the floor's faulted count first.
	check(g.current_todo() == level.COUNT_TODO and not level.count_puzzle.solved and g.case_info("controller").blank.prompt == level.SLOT_COUNT, "next, the sign-off wants the faults counted, in the slot 'Units faulted:' (S22)")
	check(g.case_query("controller").begins_with("SELECT ") and g.case_query("controller").contains("FROM door_controllers WHERE status = 'fault';"), "the case's query becomes the count's, the table and status carried over (S11)")
	level._on_panel(null, level.answer)
	check(level.doors["SRA-EXIT"].is_open == false and level.panels_locked_until == 0.0 and level.hud._notice.text.contains("NO POWER"), "the right rack still has no power until the count is logged")
	ui.run("SELECT COUNT(*) FROM door_controllers")
	check(not level.counted and TerminalUI._plain(level.terminal.transcript[-1]).contains("healthy ones too"), "counting every controller isn't it, and SYSOP says why")
	ui.run("SELECT COUNT(*) FROM door_controllers WHERE status != 'ok'")
	check(not level.counted and TerminalUI._plain(level.terminal.transcript[-1]).contains("offline ones too"), "counting everything not 'ok' takes in the offline ones, and SYSOP says why")
	ui.run("SELECT COUNT(*) FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % z)
	check(not level.counted and TerminalUI._plain(level.terminal.transcript[-1]).contains("that's only the stuck doors' zone"), "counting the stuck doors' zone only gives 1, and SYSOP says why (S30)")
	check(not _point_at(ui, "COUNT(*)", "1") and miss.call("controller") == level.COUNT_WRONG, "pointing at that 1: not that number (S24)")
	ui.run("SELECT * FROM door_controllers WHERE status = 'fault'")
	check(not level.counted and TerminalUI._plain(level.terminal.transcript[-1]).contains("let COUNT(*) do the counting"), "listing the faulted rows isn't the count, and SYSOP points at COUNT(*)")
	check(not _point_at(ui, "id", level.answer) and miss.call("controller") == level.COUNT_ONE, "pointing at one of their ids: that's one unit (S23)")
	var printout: Document = level.find_children("*", "Document", true, false).filter(func(d): return d.title == "WARDEN DIAGNOSTICS")[0]
	check(printout.plain_text().contains("COUNT(*): %d" % level.db.run_silent("SELECT COUNT(*) AS n FROM racks")[0]["n"])
		and printout.plain_text().contains("COUNT(*): %d" % level.db.run_silent("SELECT COUNT(*) AS n FROM racks WHERE room = 'Server Room C'")[0]["n"]),
		"WARDEN's printout shows the racks table's real counts")
	ui.run("SELECT COUNT(id) AS n FROM door_controllers WHERE status = 'fault'")
	check(level.counted and not level.count_puzzle.solved, "COUNT with WHERE status = 'fault' gives the count: it waits to be pointed at")
	check(_point_at(ui, "n", str(level.faulted)) and level.count_puzzle.solved and g.current_todo() == "Reset the faulted controller at its rack", "pointing at the number logs the count, and the to-do moves on to the reset")
	check(g.notebook_todo.any(func(t): return t.text == level.COUNT_TODO and t.filled == "units faulted: %d" % level.faulted), "the count is written on the job ticket")
	check(g.case_checklist("controller").any(func(l): return l.text == level.CONTROLLER_STEPS[3].text and l.done) and g.case_next("controller") == level.CONTROLLER_STEPS[4].text, "the count is ticked on the case's checklist, and next is the reset")
	check(g.case_info("controller").answered.map(func(b): return b.filled) == [z, level.answer] and g.case_info("controller").blank.filled == str(level.faulted), "the page keeps all three answers: the zone, the controller and the count")
	_check_l1_documents(level)
	var rack_card: Document = _doc(level, "RACK MONITORING")
	check(level.find_children("*", "Document", true, false).filter(func(d): return d.title.ends_with("RACK MONITORING") or d.title.ends_with("LIGHTING CIRCUITS")).all(func(d): return d.global_position.distance_to(level.terminal.global_position) > 5.0),
		"the monitoring and lighting cards are only in their own rooms: the terminal desk keeps its two papers (M4)")
	check(rack_card.plain_text().contains("temp_c > %d" % Level1Data.INTERLOCK_C) and rack_card.plain_text().contains("40 on the dot is fine. It's OVER 40 that trips it."), "Server Room B's card has the limit, and the pencilled line about 40 on the dot (S44)")
	var interlock_doc: Document = level.find_children("*", "Document", true, false).filter(func(d): return d.title == "Fire interlock")[0]
	check(rack_card.get_prompt(level.player) == "[E] Read: %s" % rack_card.title and interlock_doc.get_prompt(level.player) == "[E] Read: %s" % interlock_doc.title, "E on the rack card or the interlock picks it up to read")
	var healthy: String = level.db.run_silent("SELECT id FROM door_controllers WHERE status = 'ok' AND location LIKE 'Server Room A%'")[0]["id"]
	level._on_panel(null, healthy)
	check(level.panels_locked_until == 0.0, "pressing a healthy rack explains itself without a lockout")
	var wrong: String = level.db.run_silent("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'offline'" % z)[0]["id"]
	level._on_panel(null, wrong)
	check(level.doors["SRA-EXIT"].is_open == false and level.panels_locked_until > 0.0, "an offline zone-A rack fixes nothing")
	check(level.hud._notice.text.contains("'offline'") and level.hud._notice.text.contains("off on purpose"), "the rack's readout shows why it was the wrong one, where the player is standing")
	level.panels_locked_until = 0.0
	level._on_panel(null, level.answer)
	for i in 3000:
		if level.doors["SRA-EXIT"].is_open:
			break
		await physics_frame
	check(level.rourke.global_position.distance_to(level.rack_panels[level.answer].global_position) < 1.6, "Rourke comes over to badge the reset")
	check(level.doors["SRA-EXIT"].is_open and not level.room_c_door.locked, "resetting the right rack frees the floor's stuck doors")
	check(not is_instance_valid(level.lift_sign) or level.lift_sign.is_queued_for_deletion(), "Lift 1's out-of-service sign comes down (S43)")
	check((level.door_plates["SRC"].material_override as StandardMaterial3D).albedo_color.g > 0.8, "and their plates go green")
	var shown := "\n".join(Array(level.terminal.transcript))
	check(shown.contains("VALE_I") and shown.contains("SECURE LAB B"), "the controller's log points at Vale's lab")
	check(level.find_children("*", "Document", true, false).any(func(d): return d.title == "SYSLOG PRINTOUT" and str(d.doc_lines).contains("VALE")), "and so does the syslog printout in Server Room C")
	check(_game().rourke_fate == "unknown", "Rourke's fate is still open after the server floor")

	# Optional: the dark break room. Facilities' card asks for every light that's
	# dead or flickering; the circuit reset only takes once the terminal has the list.
	level._on_light_panel(null)
	check(not level.lights_fixed and level.hud._notice.text.contains("RESET LOCKED"), "the break room's circuit reset won't take before the terminal lists the lights")
	for bad in ["SELECT room, status FROM lights WHERE status = 'dead'", "SELECT room, status FROM lights WHERE is_on = 0",
			"SELECT room, status FROM lights WHERE status != 'ok'", "SELECT room, status FROM lights WHERE status = 'dead' AND status = 'flickering'"]:
		level.terminal_ui.run(bad)
		check(not level.dark_room_puzzle.solved, "dark room: '%s' isn't it" % bad)
	level.terminal_ui.run("SELECT * FROM lights WHERE status = 'flickering' OR status = 'dead'")
	check(level.dark_room_puzzle.solved and _game().case_info("dark_room").open, "dead OR flickering lists the lights that are out")
	level._on_light_panel(null)
	check(level.lights_fixed and level.lights["1-BREAK"][0].visible, "then the reset lights the break room")
	check(level.db.run_silent("SELECT status FROM lights WHERE id = '1-VAULT-BAY'")[0]["status"] == "off" and level.db.run_silent("SELECT status FROM lights WHERE id = '1-HALL-N'")[0]["status"] == "ok", "it fixes the flicker too, and leaves the light that's off on purpose")
	check(level.lights["corridor"].all(func(l): return l.find_children("*", "FlickerLight", false, false).filter(func(f): return not f.is_queued_for_deletion()).is_empty()), "the north corridor stops flickering")
	check(_game().case_info("dark_room").solved, "and the case is solved")

	# The cable vault's spare coil: whoever takes it carries it up.
	level.cable_coil.interact(level.player)
	await physics_frame
	check(level.cable_holders.has(level.players.id_of(level.player)) and level.player.inventory.has("cable") and level.cable_coil.models.all(func(m): return not m.visible), "taking a coil of network cable marks who carries it")
	check(level.spare_walkies.models.filter(func(m): return m.visible).size() == 6, "the NOC desk has spare walkie-talkies for anyone who left theirs downstairs")

	# Server Room B's hot rack: reseating its fan tray releases the cable vault's back door.
	check(level.vault_back.locked, "the cable vault's back door starts sealed by its fire interlock")
	var cool: String = level.db.run_silent("SELECT id FROM racks WHERE room = 'Server Room B' AND temp_c <= 40")[0]["id"]
	level._on_tray(null, level.hot_rack)
	check(level.vault_back.locked and level.trays_locked_until == 0.0 and level.hud._notice.text.contains("LATCH LOCKED"), "even the hot rack's tray stays latched until the terminal finds it")
	level.pace_s = 0.0
	interlock_doc.report_open(level.player)
	check(await _until(func(): return g.case_info("hot_rack").get("open", false), 3.0) and g.case_info("hot_rack").blank.prompt == level.SLOT_HOT, "the fire interlock plate opens the hot rack's case, with its slot (S25)")
	var edge: String = level.db.run_silent("SELECT id FROM racks WHERE temp_c = 40")[0]["id"]
	level.terminal_ui.run("SELECT id, temp_c FROM racks WHERE temp_c >= 40")
	check(not _point_at(ui, "id", edge) and miss.call("hot_rack") == level.HOT_EDGE, "the rack at exactly 40: the limit, not over it (S26)")
	var hot_t: String = str(level.db.run_silent("SELECT temp_c FROM racks WHERE id = '%s'" % level.hot_rack)[0]["temp_c"])
	check(not _point_at(ui, "temp_c", hot_t, level.hot_rack) and miss.call("hot_rack") == level.HOT_TEMP, "the hot rack's temperature: the blank wants its id (S27)")
	level.terminal_ui.run("SELECT id, temp_c FROM racks WHERE temp_c > 40")
	check(level.hot_listed and not level.hot_rack_found, "the query puts the hot rack on screen; the latch waits for the click")
	check(_point_at(ui, "id", level.hot_rack) and level.hot_rack_found and "\n".join(Array(level.terminal.transcript)).contains("LATCH RELEASED"), "pointing at its id releases the tray latch")
	level._on_tray(null, cool)
	check(level.vault_back.locked and level.trays_locked_until > 0.0, "reseating a healthy rack's tray does nothing but lock the trays")
	level.trays_locked_until = 0.0
	check(level.hot_rack_puzzle.matches(level.db, level.db.execute("SELECT id FROM racks WHERE temp_c > 40")), "WHERE temp_c > 40 finds the hot rack")
	level._on_tray(null, level.hot_rack)
	for i in 300:
		if not level.vault_back.locked:
			break
		await physics_frame
	check(not level.vault_back.locked and level.hot_rack_puzzle.solved, "reseating the hot rack's tray releases the interlock")

	# Rourke heads for the elevator; it opens once the crew is with him (after his
	# lines, which take their turns: this test solves the floor faster than he talks).
	for i in 6000:
		if level.sync._gates.has("rourke_at_lift"):
			break
		await physics_frame
	check(level.sync._gates.has("rourke_at_lift") and level.rourke.global_position.distance_to(level.to_global(sf.WALK_OUT[-1])) < 0.5, "Rourke walks the crew through Server Room A to the elevator")
	check(level.elevator.open_amount == 0.0, "the elevator waits for the crew")
	check(not level._pivot_done, "Rourke's lines about Vale's login wait for the walk out (M6)")
	level.player.global_position = level.to_global(sf.door("SRA-EXIT") + Vector3(0, 0.1, -0.4))  # through the rear exit
	check(await _until(func(): return level._pivot_done, 5.0), "and come as the crew goes through Server Room A's rear exit")
	level.player.global_position = level.to_global(sf.at("lift_1") + Vector3(-1.5, 0.1, 2.0))
	for i in 3000:  # his lines about Vale's login finish first
		if level.sync._gates.has("rourke_in_lift"):
			break
		await physics_frame
	check(level.elevator.open_amount > 0.9 and level.elevator.contains(level.rourke.global_position), "with everyone there, the elevator opens and Rourke steps in")
	level.player.global_position = level.elevator.to_global(Vector3(-0.6, 0.1, 1.2))
	await physics_frame
	check(level.elevator.button.get_prompt(level.player).contains("Press 22"), "inside, the button says where it goes")
	level.player.global_position = level.to_global(sf.at("lift_1") + Vector3(0, 0.1, 2.5))
	await physics_frame
	check(not level.elevator.press() and not level.elevator.is_closing and level.elevator.refusal != "", "the button does nothing while someone is still outside")
	level.queue_free()
	await process_frame


# --- Co-op ---------------------------------------------------------------------
# Each "machine" is a SubViewport with its own 3D world and its own
# SceneMultiplayer, connected over real ENet on localhost.

var _next_port := 17800


## Start a host and `clients` clients. Returns the worlds, host first.
func _coop_worlds(clients: int) -> Array:
	_next_port += 1
	var worlds := []
	for i in clients + 1:
		var vp := SubViewport.new()
		vp.name = "Machine%d" % i
		vp.own_world_3d = true
		vp.size = Vector2i(320, 180)
		root.add_child(vp)
		var mp := SceneMultiplayer.new()
		set_multiplayer(mp, vp.get_path())
		var peer := ENetMultiplayerPeer.new()
		if i == 0:
			peer.create_server(_next_port, 6)
		else:
			peer.create_client("127.0.0.1", _next_port)
		mp.multiplayer_peer = peer
		worlds.append(vp)
	for f in 300:
		await process_frame
		if get_multiplayer(worlds[0].get_path()).get_peers().size() == clients:
			break
	return worlds


func _coop_load(worlds: Array, scene: String) -> Array:
	var levels := []
	for w in worlds:
		var level = load(scene).instantiate()
		w.add_child(level)
		levels.append(level)
	for f in 300:
		await physics_frame
		if levels.all(func(l): return l.sync._begun):
			break
	for f in 10:
		await physics_frame
	return levels


## Floor G starts everyone belted into their van seat, which holds them there. For a
## test that moves players about: everyone unbuckled and standing where they are.
func _out_of_van(levels: Array) -> void:
	for l in levels:
		var p: Node = l.player
		p.seated = false  # the belt-in stops trying
		p.sit_held = false
		if p.is_sitting():
			var at: Vector3 = p.global_position
			p.stand_up(true)
			p.global_position = at
	await _frames(2)


func _coop_close(worlds: Array) -> void:
	for w in worlds:
		get_multiplayer(w.get_path()).multiplayer_peer.close()
		w.queue_free()
	await process_frame


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## The Huddle for a level (not named as a class here: it pulls in LevelBase).
func _huddle_of(node: Node) -> Node:
	while node:
		if node.get_node_or_null("Huddle"):
			return node.get_node("Huddle")
		node = node.get_parent()
	return null


## Floor 22's chapters count as read on these levels, for tests about something else.
func _books_read(levels: Array) -> void:
	for l in levels:
		for id in ["easy_sql_9", "easy_sql_10", "easy_sql_11", "easy_sql_12", "easy_sql_13"]:
			_huddle_of(l).done[id] = true


## Wait out the next chapter on every machine: it comes into the book while
## Maddison's lines for it play (scripts/huddle/). A chapter with no lines is in
## at once, so a quiet half second also counts as over.
func _crew_reads(levels: Array) -> void:
	var hs: Array = levels.map(func(l): return _huddle_of(l))
	var seen := false
	var quiet := 0
	for f in 6000:
		await physics_frame
		if not hs.all(func(h): return is_instance_valid(h)):
			return  # the test moved on and freed its levels (a call nobody awaited)
		var busy: bool = hs.any(func(h): return h.is_busy())
		seen = seen or busy
		quiet = 0 if busy else quiet + 1
		if (seen and not busy) or quiet > 30:
			return


## The ground floor's and floor 14's chapters (Ch 2 to 8) count as read on these
## levels, for tests about something else.
func _lower_chapters_read(levels: Array) -> void:
	for l in levels:
		for id in ["easy_sql_2", "easy_sql_3", "easy_sql_4", "easy_sql_5", "easy_sql_6", "easy_sql_7", "easy_sql_8"]:
			_huddle_of(l).done[id] = true


## Until chapter `id` has come into the book here (at most `seconds`).
func _huddle_opens(level: Node, id: String, seconds: float = 30.0) -> bool:
	var h := _huddle_of(level)
	return await _until(func(): return h.done.has(id), seconds)


## Until chapter `id` comes into the book here (at most `seconds`); true only if
## `before` was still false at that moment (or now, if it came in this frame).
func _lands_before(level: Node, id: String, before: Callable, seconds: float = 30.0) -> bool:
	var h := _huddle_of(level)
	if h.done.has(id):
		return not before.call()
	var ok := [false]
	var on_in := func(got: String):
		if got == id:
			ok[0] = not before.call()
	h.finished.connect(on_in)
	var landed: bool = await _until(func(): return h.done.has(id), seconds)
	h.finished.disconnect(on_in)
	return landed and ok[0]


func _table(level: Node, sql: String) -> String:
	return JSON.stringify(level.db.run_silent(sql))


func test_coop_level_0() -> void:
	print("Co-op: Level 0 with a host and two clients")
	_game().new_run(11)
	var worlds := await _coop_worlds(2)
	check(get_multiplayer(worlds[0].get_path()).get_peers().size() == 2, "two clients connect to the host")
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	await _out_of_van(levels)  # moved about the floor, not riding in
	var host = levels[0]
	var c1 = levels[1]
	var c2 = levels[2]
	check(levels.all(func(l): return l.sync._begun), "every machine starts the level together")
	check(levels.all(func(l): return l.players.count() == 3), "everyone sees three players")
	check(host.player.global_position.distance_to(c1.player.global_position) > 0.5, "players spawn apart")

	c1.player.global_position = Vector3(3, 0.1, 3)
	await _frames(30)
	var c1_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	check(host.players.puppet(c1_id).global_position.distance_to(Vector3(3, 0.1, 3)) < 0.3, "the host sees a client move")
	check(c2.players.puppet(c1_id).global_position.distance_to(Vector3(3, 0.1, 3)) < 0.3, "another client sees it too (relayed by the host)")

	c1.terminal_ui.terminal = c1.desk_terminal
	c1.terminal_ui.run("SELECT * FROM memo_fragments")
	await _frames(10)
	check(host.peek_puzzle.solved and c1.peek_puzzle.solved and c2.peek_puzzle.solved, "a client's query solves the puzzle for everyone")
	check(host.desk_terminal.transcript.any(func(l): return l.contains("SELECT * FROM memo_fragments")), "the query shows on the host's copy of that terminal")
	check(c2.desk_terminal.transcript.any(func(l): return l.contains("scraps are out of order")), "SYSOP's reply shows on every copy")
	# Documents are read and copied on your own machine only.
	var brochures: Array = levels.map(func(l): return _doc(l, "ScanRight"))
	check(brochures.all(func(d): return d != null and d.local_only), "documents are read locally, not through the host")
	_game().open_case("memo", "What does Dr. Vale's shredded memo say?", ["memo_fragments"])
	brochures[1].interact(c1.player)
	await _frames(5)
	check(not _game().has_piece("memo", "table"), "a client's E on a paper with pieces picks it up to read, which doesn't take them on its own")
	check(c1.find_children("*", "DocumentReader", true, false).size() == 1 and host.find_children("*", "DocumentReader", true, false).is_empty() \
		and c2.find_children("*", "DocumentReader", true, false).is_empty(), "a client reading a document opens it on their screen only")
	var at: Array = brochures[1].piece_lines().filter(func(a): return a.case == "memo")
	check(c1.find_children("*", "DocumentReader", true, false)[0].take(at[0].line), "the client clicks the line with the table on it")
	await _frames(5)
	var piece: Dictionary = _game().case_info("memo").pieces.filter(func(p): return p.id == "table")[0] if _game().pieces_total("memo") > 0 else {}
	check(_game().has_piece("memo", "table"), "and the host puts the piece in, for the whole crew")
	check(piece.is_empty() or str(piece.get("by", "")) == root.get_node("Net").display_name(c1_id), "credited to the client who clicked it (%s)" % str(piece.get("by", "")))
	c1.find_children("*", "DocumentReader", true, false)[0].close()
	await _frames(2)
	check(not c1.player.input_locked, "putting the document down gives the client their controls back")
	# A hint spot a client finds (a .schema run, say) is found for the crew, through the host.
	c1.found_spot("coop_test_spot")
	await _frames(5)
	check(_game().spot_found("coop_test_spot"), "a hint spot a client finds is found for the whole crew")

	# Notebooks are per player: a loose sticky goes to whoever took it and is gone
	# for everyone; one stuck to a terminal is copied by each player on their own.
	var loose: Array = levels.map(func(l): return l.find_children("*", "StickyNote", true, false).filter(func(n): return n.note_id == "order_by")[0])
	check(not loose[0].on_terminal and levels.all(func(l): return l.find_children("*", "StickyNote", true, false).any(func(n): return n.on_terminal and n.local_only)), "terminal stickies are copied locally, not through the host")
	_game().notebook_notes.clear()
	loose[1].interact(c1.player)
	await _frames(10)
	check(loose.all(func(n): return not is_instance_valid(n) or n.is_queued_for_deletion()), "a loose note taken by a client disappears on every machine")
	check(_game().notebook_notes == ["order_by"], "and goes into the taker's notebook")

	# Who called: a client writes Mercer into their blank, and the host moves everyone on.
	for l in levels:
		l._ask_caller()
	check(_game().fill_blank("caller"), "the client's blank takes the caller's name")
	c1.sync.report_answer("caller")
	await _frames(10)
	check(levels.all(func(l): return l.caller_puzzle.solved), "a client's answer settles who called for every machine")
	var finder: String = root.get_node("Net").display_name(get_multiplayer(worlds[1].get_path()).get_unique_id())
	check(str(_game().case_info("caller").blank.get("by", "")) == finder, "and the case remembers who found it, for the slide-up's credit (%s)" % finder)

	c2.terminal_ui.terminal = c2.desk_terminal
	c2.terminal_ui.run("INSERT INTO visitors (name) VALUES ('Intruder')")
	await _frames(10)
	var dump := "SELECT * FROM visitors ORDER BY rowid"
	check(_table(host, dump) == _table(c1, dump) and _table(c1, dump) == _table(c2, dump) and _table(host, dump).contains("Intruder"), "a write lands in every machine's copy of the database")

	for l in levels:
		l.walkies.enabled = true
		l.walkies.stock(l.players.count())
	c2.walkies.interact(c2.player)
	await _frames(10)
	var on_dock := func(l): return l.walkies.models.filter(func(m): return m.visible).size()
	check(levels.all(func(l): return l.walkies.taken_by.size() == 1 and on_dock.call(l) == 2) and _game().has_walkie and c2.player.inventory.has("radio"), "a client taking a walkie-talkie takes only their own; the rest stay on the dock")
	c2.walkies.interact(c2.player)
	await _frames(10)
	check(levels.all(func(l): return l.walkies.taken_by.size() == 1), "and can't take a second one")
	_game().inventory.remove("radio")  # all three machines share this process's inventory
	host.walkies.interact(host.player)
	await _frames(10)
	_game().inventory.remove("radio")
	c1.walkies.interact(c1.player)
	await _frames(10)
	check(levels.all(func(l): return on_dock.call(l) == 0 and l.walkies.taken_by.size() == 3), "once everyone has one, the dock is empty for everyone")

	_game().has_walkie = true
	var tone := _tone(4800, 48000.0, 0.5)
	c1.voice.send_frames(tone, 48000.0, false)
	await _frames(10)
	check(host.voice.heard.near == 1 and c2.voice.heard.near == 1, "open-mic voice reaches players nearby")
	for l in [c1, c2]:  # out past the walls on purpose: no safety net putting them back
		l.get_node("FallNet").set_physics_process(false)
	c2.player.global_position = Vector3(-40, 0.1, 4)
	c1.player.global_position = Vector3(45, 0.1, 3)
	await _frames(30)
	c1.voice.send_frames(tone, 48000.0, true)
	await _frames(10)
	check(c2.voice.heard.near == 1 and c2.voice.heard.radio == 1, "radio reaches a teammate too far away to hear directly")
	check(c2.voice.last_quality > 0.0 and c2.voice.last_quality < 1.0, "at 85 m the radio is crackly (quality %.2f)" % c2.voice.last_quality)
	# A flashback or cutscene: the view cuts far away and the player is held still.
	# Teammates are still heard as if close, and the radio still keys.
	var away := Camera3D.new()
	away.position = Vector3(0, 0, 400)
	c2.add_child(away)
	away.make_current()
	c2.player.input_locked = true
	var heard_before: int = c2.voice.heard.near
	c1.voice.send_frames(tone, 48000.0, false)
	await _frames(10)
	check(not c2.voice.hearing_from_body() and c2.voice.heard.near == heard_before + 1, "with the view cut away, a teammate 85 m off is still heard")
	check(c2.voice._keys_free(), "and the radio and mute keys still work while the scene holds you still")
	away.queue_free()
	c2.player.camera.make_current()
	await _frames(2)
	check(c2.voice.hearing_from_body() and not c2.voice._keys_free(), "back in your own eyes, voices come from where people stand, and a locked player's keys stay locked (terminal, notebook)")
	c2.player.input_locked = false
	_game().has_walkie = false

	host._toggle_pause()
	c1._toggle_pause()
	check(host._pause_pages["exit"].get_node("ToLobby").visible and not c1._pause_pages["exit"].get_node("ToLobby").visible,
		"in co-op only the host's Exit page can take everyone back to the lobby")
	var host_restart: Control = host._pause_pages["restart"]
	check(host._pause_pages["main"].get_node("Restart").visible and not c1._pause_pages["main"].get_node("Restart").visible
		and host_restart.get_node("RestartFloor").visible and not host_restart.get_node("StartAgain").visible
		and host_restart.get_node("FloorNote").text == root.get_node("Net").RESTART_FLOOR_NOTE_COOP,
		"and only the host can restart the floor, for everyone (a whole new run starts from the lobby)")
	host._toggle_pause()
	c1._toggle_pause()

	get_multiplayer(worlds[2].get_path()).multiplayer_peer.close()
	await _frames(30)
	check(host.players.count() == 2 and c1.players.count() == 2, "a player who drops out disappears for the others")
	await _coop_close(worlds)


## Late join (Augustine, hard mode call 10.3, Normal too): someone joins a game
## that's already going, comes in at the start of the floor, and their machine
## catches up on everything shared that happened there.
## Hard mode's dead, on co-op's side: they watch a teammate, are heard on the
## radio only (or not at all), don't hold up "everyone here", and a dead player
## who leaves and comes back to the floor comes back as a ghost.
func test_hard_dead_watch() -> void:
	print("Co-op: the dead in Hard mode")
	_game().new_run(6)
	_game().hard_mode = false  # (death here comes from the test; on Hard, falling out of the map kills)
	var worlds := await _coop_worlds(2)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)
	var host = levels[0]
	var c1 = levels[1]
	var c2 = levels[2]
	var crews := levels.map(func(l): return l.crew)
	var id1: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	var id2: int = get_multiplayer(worlds[2].get_path()).get_unique_id()

	# Everyone present: two in, one outside. When the one outside dies, the living are all here.
	var spot := Vector3(-4.5, 0.1, 7.4)
	var gate := Trigger.create(host, spot + Vector3(0, 0.9, 0), Vector3(2.6, 2, 2.6))
	gate.require_all = true
	var fired := [0]
	gate.entered.connect(func(_b): fired[0] += 1)
	host.player.global_position = spot
	c1.player.global_position = spot + Vector3(0.8, 0, 0)
	c2.player.global_position = spot + Vector3(0, 0, 6)
	await _frames(30)
	check(fired[0] == 0, "\"everyone here\" waits for the one still outside")
	crews[0]._run("_set_down", [id2, true, "test"])
	await _frames(5)
	check(fired[0] == 0, "and for them while they're down but awake: a kit can still reach them")
	crews[0]._host_unconscious(id2)
	await _frames(5)
	check(fired[0] == 1, "out cold, they don't hold the crew there, and it goes")
	var cold = c2.players.spectate
	check(cold != null and worlds[2].get_camera_3d() == cold and cold._who.text == Spectate.WATCHING_OUT_COLD % c2.players.puppet(1).display_name,
		"out cold, you watch a teammate too (%s)" % (cold._who.text if cold else "no camera"))
	crews[0]._run("_set_down", [id2, false, ""])
	await _frames(5)
	check(c2.players.spectate == null and worlds[2].get_camera_3d() == c2.player.camera, "brought round (a kit), you see through your own eyes again")
	var gate2 := Trigger.create(host, spot + Vector3(0, 0.9, 0), Vector3(2.6, 2, 2.6))
	gate2.require_all = true
	gate2.entered.connect(func(_b): fired[0] += 1)
	await _frames(10)
	check(fired[0] == 1, "back up and outside, they're waited on again")
	crews[0].mark_dead(id2, "test")
	await _frames(5)
	check(fired[0] == 2, "once they're dead, the living are everyone, and it goes")

	# Watching: over a living teammate's shoulder, never your own body or the dead.
	var watch = c2.players.spectate
	check(watch != null and worlds[2].get_camera_3d() == watch and watch.watching == 1, "dead, you watch the first living teammate")
	check(watch._who.text == Spectate.WATCHING % c2.players.puppet(1).display_name, "and a line says who (%s)" % watch._who.text)
	await _frames(5)
	check(watch.global_position.distance_to(c2.players.puppet(1).global_position) < 4.0, "the camera is just behind them")
	watch.cycle(1)
	check(watch.watching == id1, "switching moves on to the next one alive")
	watch.cycle(1)
	check(watch.watching == 1, "and round again")
	check(host.players.spectate == null and c1.players.spectate == null, "the living see through their own eyes")
	crews[0].mark_dead(id1, "test")
	await _frames(5)
	check(c1.players.spectate != null and c1.players.spectate.watching == 1, "the next to die watches whoever's left")

	# Voice: the dead are heard on the radio, clear, and never from where they lie.
	var tone := _tone(4800, 48000.0, 0.5)
	var near0: int = host.voice.heard.near
	var radio0: int = host.voice.heard.radio
	c2.voice.send_frames(tone, 48000.0, false)
	await _frames(10)
	check(host.voice.heard.near == near0 and host.voice.heard.radio == radio0 + 1, "a dead player's voice comes over the radio only")
	_game().dead_watch_only = true
	c2.voice.send_frames(tone, 48000.0, false)
	await _frames(10)
	check(host.voice.heard.radio == radio0 + 1 and host.voice.heard.near == near0, "with \"the dead can only watch\", they're not heard at all")
	_game().dead_watch_only = false

	# Back at the next floor: your own eyes again.
	for c in crews:
		c._came_back(id2)
	await _frames(2)
	check(c2.players.spectate == null and worlds[2].get_camera_3d() == c2.player.camera, "back alive, you see through your own eyes")

	# Dead, gone, and back on the same floor: a ghost, and "Nice Try".
	_game().mark_floor_start("level_1")
	var name1: String = host.players.puppet(id1).display_name
	get_multiplayer(worlds[1].get_path()).multiplayer_peer.close()
	c1.queue_free()  # their machine leaves the game
	await _frames(20)
	check(host.players.puppet(id1) == null and host.players._ghosts.get(name1, "") == "level_1", "a dead player who leaves is remembered by name")
	# Joining again (the third machine stands in for them, under each name).
	var net := root.get_node("Net")
	var had_nice_try: bool = net.profile.earned.has(NetPlayers.NICE_TRY)
	var rejoin := func(who: String) -> void:
		var old: Node = host.players._puppets.get(id2)
		host.players._puppets.erase(id2)
		if old:
			old.queue_free()
		host.players._add_joiner(id2, who)
	host.players._ghosts["Someone"] = "level_3"
	rejoin.call("Someone")
	check(not crews[0].is_dead(id2), "someone who died on another floor comes back alive")
	host.players._ghosts["Ghost"] = "level_1"
	rejoin.call("Ghost")
	await _frames(5)
	check(crews[0].is_dead(id2) and not host.players._ghosts.has("Ghost"), "back on the floor they died on, they come back dead, as a ghost")
	check(net.profile.earned.has(NetPlayers.NICE_TRY), "and they get \"Nice Try\"")
	if not had_nice_try:
		net.profile.earned.erase(NetPlayers.NICE_TRY)
	await _coop_close(worlds)
	_game().floor_start = {}


func test_coop_late_join() -> void:
	print("Co-op: joining a game already going")
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)
	var host = levels[0]
	var client = levels[1]
	host.sync.event("_on_asked")
	await _frames(20)
	client.player.global_position = Vector3(-4.5, 0.1, 7.4)
	# One step at a time, each answer pointed at: the stuck doors' zone, then the controller.
	client.terminal_ui.open(client.terminal, client.player)
	client.terminal_ui.run("SELECT name, zone FROM doors WHERE locked = 1;")
	await _frames(10)
	_point_at(client.terminal_ui, "zone", host.zone, "Server Room C")
	await _frames(10)
	client.terminal_ui.run("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'fault';" % host.zone)
	await _frames(10)
	_point_at(client.terminal_ui, "id", host.answer)
	await _frames(10)
	client.terminal_ui.terminal = client.terminal
	client.terminal_ui.run("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'SRA-EXIT'")
	await _frames(10)
	check(host.controller_puzzle.solved and host.doors["SRA-EXIT"].is_open and not host.sync.history.is_empty(),
		"the host keeps what's happened on the floor (%d things)" % host.sync.history.size())

	# A third player joins now.
	var vp := SubViewport.new()
	vp.name = "Machine2"
	vp.own_world_3d = true
	vp.size = Vector2i(320, 180)
	root.add_child(vp)
	var mp := SceneMultiplayer.new()
	set_multiplayer(mp, vp.get_path())
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", _next_port)
	mp.multiplayer_peer = peer
	worlds.append(vp)
	for f in 300:
		await process_frame
		if get_multiplayer(worlds[0].get_path()).get_peers().size() == 2 and mp.get_peers().size() == 2:
			break
	var late = load("res://scenes/level_1.tscn").instantiate()
	vp.add_child(late)
	_lower_chapters_read([late])  # as the others did: about catching up, not the book
	for f in 300:
		await physics_frame
		if late.sync._begun:
			break
	check(late.sync._begun, "the newcomer's game starts straight away, without waiting for anyone")
	await _until(func(): return late.sync.catching_up, 2.0)
	check(late.hud.catching_up, "and plays what they missed through quietly, no lines or notices")
	await _until(func(): return not late.sync.catching_up, 5.0)
	check(not late.terminal.locked and late.controller_puzzle.solved and late.doors["SRA-EXIT"].is_open,
		"and catches up: the terminal open, the controller found, the door the crew opened open")
	var dump := "SELECT * FROM doors ORDER BY id"
	check(late.db.run_silent(dump) == host.db.run_silent(dump), "their copy of the building matches everyone's")
	var late_id: int = mp.get_unique_id()
	check(host.players.puppet(late_id) != null and client.players.puppet(late_id) != null and late.players.count() == 3,
		"everyone sees the newcomer, and the newcomer sees everyone")
	check(late.player.global_position.distance_to(late.player_spawn(late.players.my_index()).origin) < 2.0, "they come in at the start of the floor")
	check(not late.sync.catching_up and not late.hud.catching_up, "and once caught up, play on as normal")
	await _coop_close(worlds)

	# In the building, what happened on the crew's floor is kept by its wing and
	# replayed into the newcomer's copy of that wing.
	_game().new_run(8)
	_game().open_for("level_3")
	worlds = await _coop_worlds(1)
	var built := await _coop_load(worlds, "res://scenes/world.tscn")
	var on_18 = built[0].current
	on_18.sync._open_gate.rpc("test_beat")
	await _frames(5)
	check(built[1].current.sync._gates.has("test_beat") and built[0].sync.history.size() == 1, "the building keeps the floor's history (%d)" % built[0].sync.history.size())
	vp = SubViewport.new()
	vp.name = "Machine2"
	vp.own_world_3d = true
	vp.size = Vector2i(320, 180)
	root.add_child(vp)
	mp = SceneMultiplayer.new()
	set_multiplayer(mp, vp.get_path())
	peer = ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", _next_port)
	mp.multiplayer_peer = peer
	worlds.append(vp)
	for f in 300:
		await process_frame
		if mp.get_peers().size() == 2:
			break
	_game().open_for("level_3")
	var late_world = load("res://scenes/world.tscn").instantiate()
	vp.add_child(late_world)
	await _until(func(): return late_world.sync._begun and late_world.current != null, 10.0)
	await _until(func(): return late_world.current.sync._gates.has("test_beat"), 5.0)
	check(late_world.current.wing_id == "level_3" and late_world.current.sync._gates.has("test_beat"),
		"a newcomer to the building opens on the crew's floor and catches up on it")
	await _until(func(): return not late_world.sync.catching_up, 5.0)
	await _coop_close(worlds)

	# Joining the building: the newcomer's machine opens it at the crew's floor, with
	# the run as it was when they walked onto it, and none of the host's own kit.
	var game := _game()
	var net := root.get_node("Net")
	game.new_run(31)
	game.notebook_notes.append("a note from 22")
	game.inventory.add("keycard")
	game.mark_floor_start("level_3")
	var snap: Dictionary = game.floor_start.duplicate(true)  # what the host sends
	game.new_run(1)  # the newcomer's own machine, fresh from the lobby
	var stale := current_scene
	net._join_run(31, {1: "Host", 9: "You"}, {}, {"mode": "hard"}, snap, "")
	check(net.in_game and net.is_hard() and game.run_seed == 31, "joining a game already going takes on its run and its rules")
	var world: Node = null
	for f in 600:
		await process_frame
		if current_scene != stale and _on_floor(current_scene, "level_3"):
			world = current_scene
			break
	check(world != null and game.notebook_notes == ["a note from 22"] and not game.inventory.has("keycard"),
		"and opens the building on the crew's floor, with what the run knew then, but not the host's own kit")
	unload_current_scene()
	await process_frame
	net.leave(false)
	net.rules = net.RULES.duplicate()
	game.hard_mode = false
	game.new_run()


func test_coop_level_1() -> void:
	print("Co-op: Level 1 with a host and a client")
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	var host = levels[0]
	var client = levels[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()

	host.player.global_position = Vector3(0, 0.1, 11.5)
	client.player.global_position = Vector3(-4.5, 0.1, 7.4)  # at the terminal desk
	host.sync.event("_on_asked")
	await _frames(30)
	check(not host.terminal.locked and not client.terminal.locked, "Rourke's ask opens the terminal for everyone")
	client.terminal.interact(client.player)
	await _frames(5)
	check(client.terminal_ui.visible and not host.terminal_ui.visible, "a client sits down at the terminal on their own screen")
	client.terminal_ui.close()

	host.rourke.global_position = Vector3(-3, 0, 5)
	await _frames(20)
	check(client.rourke.global_position.distance_to(host.rourke.global_position) < 1.0, "clients see Rourke where the host has him")

	var wrong: String = host.db.run_silent("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'offline'" % host.zone)[0]["id"]
	# One step at a time, each answer pointed at on the client's own screen.
	client.terminal_ui.open(client.terminal, client.player)
	client.terminal_ui.run("SELECT name, zone FROM doors WHERE locked = 1;")
	await _frames(10)
	_point_at(client.terminal_ui, "zone", host.zone, "Server Room C")
	await _frames(10)
	check(host.stuck_doors_puzzle.solved and client.stuck_doors_puzzle.solved, "a client's pointing finds the stuck doors' zone for everyone")
	client.terminal_ui.run("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'fault';" % host.zone)
	await _frames(10)
	_point_at(client.terminal_ui, "id", host.answer)
	await _frames(10)
	check(host.controller_puzzle.solved and client.controller_puzzle.solved, "a client's query finds the controller for everyone")
	client.terminal_ui.run("SELECT COUNT(*) FROM door_controllers WHERE status = 'fault';")
	await _frames(10)
	_point_at(client.terminal_ui, "COUNT(*)", str(host.faulted))
	await _frames(10)
	check(host.count_puzzle.solved and client.count_puzzle.solved, "a client's count logs the sign-off for everyone")
	client.terminal_ui.close()
	client.rack_panels[wrong].interact(client.player)
	await _frames(10)
	check(host.panels_locked_until > 0.0 and client.panels_locked_until > 0.0, "a wrong rack locks the panels for everyone")

	client.terminal_ui.terminal = client.terminal
	client.terminal_ui.run("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'SRA-EXIT'")
	await _frames(10)
	check(host.doors["SRA-EXIT"].is_open and client.doors["SRA-EXIT"].is_open, "a door opened by a client's query opens for everyone")
	var dump := "SELECT * FROM doors ORDER BY id"
	check(_table(host, dump) == _table(client, dump), "the doors table matches on both machines")
	client.player.set_physics_process(false)  # hold the stance still for the check
	client.player._set_stance(client.player.body.crawl)  # their own crawl height, whoever they play
	await _frames(10)
	var mate: PlayerPuppet = host.players.puppet(client_id)
	check(mate.crawling and mate.stance_height < 1.0 and mate.rig.crawl_amount() > 0.9, "a teammate crawling shows crawling for the others, not standing")
	check(is_equal_approx(mate.size, client.player.body.size) and absf(mate._capsule.height - client.player.body.crawl) < 0.01,
		"their body is their own size for everyone else (%.2f m crawling)" % mate._capsule.height)
	client.player._set_stance(client.player.body.stand)
	await _frames(10)
	check(not mate.crouching and is_equal_approx(mate.stance_height, Player.STAND_HEIGHT) and mate.rig.crouch_amount() == 0.0, "and stands back up with them")
	client.player.set_physics_process(true)
	# Fists: a teammate's punch and guard show on their body for the others.
	check(client.player.get_node_or_null("FirstPersonBody") != null and client.player.get("combat") != null, "each player has their own first-person body and fists")
	client.player.leave_terminal()  # still at the desk from the queries above
	await create_timer(0.8).timeout
	client.player.combat.swung.emit()
	await _frames(8)
	check(mate.fighting == "jab" and mate.rig.action == "jab", "a teammate's punch shows on their body for the others")
	await create_timer(1.0).timeout
	check(mate.fighting == "" and mate.rig.action == "idle", "and they drop their fists after it")
	client.player.combat.hurt.emit(5.0, "test")
	await _frames(8)
	check(mate.rig.action == "flinch", "a hit they take shows as a flinch")
	await create_timer(0.6).timeout

	client.player.global_position = Vector3(-17.5, 0.1, -7.2)
	await _frames(5)
	client.cable_coil.interact(client.player)
	await _frames(10)
	check(host.cable_holders.has(client_id) and client.cable_holders.has(client_id) and client.player.inventory.has("cable"), "the client takes a cable coil, and every machine knows who carries it")
	_game().inventory.remove("cable")  # both machines share this process's inventory
	host.player.global_position = Vector3(-17.5, 0.1, -7.2)
	host.cable_coil.interact(host.player)
	await _frames(10)
	check(host.cable_holders.size() == 2 and client.cable_holders.size() == 2 and host.player.inventory.has("cable"), "and there's a coil for the host too")

	# The elevator: the host counts heads, then the doors close everywhere.
	for l in levels:
		l._pivot_done = true  # Rourke's lines on the walk out are their own test
	host.sync.event("_on_crew_at_lift")
	await _frames(5)
	for l in levels:
		l.elevator.closed.disconnect(l._on_elevator_closed)  # stay in this level for the checks
		l.elevator.open(true)
	host.player.global_position = host.elevator.to_global(Vector3(0.4, 0.1, 1.2))
	client.player.global_position = Vector3(-3, 0.1, -11.0)
	await _frames(30)
	client.elevator.button.interact(client.player)
	await _frames(10)
	check(host.elevator.refusal.contains("1/2") and not host.elevator.is_closing and not client.elevator.is_closing, "the elevator waits for a teammate still outside")
	client.player.global_position = client.elevator.to_global(Vector3(-0.4, 0.1, 1.2))
	await _frames(30)
	client.elevator.button.interact(client.player)
	await _frames(10)
	check(host.elevator.is_closing and client.elevator.is_closing, "with everyone inside, a client's press closes the doors on every machine")
	await _coop_close(worlds)


func test_coop_six_players() -> void:
	print("Co-op: six players")
	_game().new_run(3)
	var worlds := await _coop_worlds(5)
	check(get_multiplayer(worlds[0].get_path()).get_peers().size() == 5, "five clients connect")
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	check(levels.all(func(l): return l.sync._begun and l.players.count() == 6), "all six start together and see each other")
	var spots := {}
	for l in levels:
		spots[Vector2i(roundi(l.player.global_position.x * 10), roundi(l.player.global_position.z * 10))] = true
	check(spots.size() == 6, "six different spawn spots")
	await _coop_close(worlds)


func test_coop_tape_secret() -> void:
	var G = _ground_floor()
	print("Co-op: Mercer's tape")
	_game().new_run(3)
	var net: Node = root.get_node("/root/Net")
	var saved: Profile = net.profile
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	await _out_of_van(levels)  # moved about the floor, not riding in
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	levels[0].player.global_position = levels[0].to_global(Vector3(G.FRONT_AT.x, 0.1, G.LOBBY.end.y - 1.0))
	levels[1].player.global_position = levels[1].to_global(G.mid(G.CLOSET, 0.1))
	await _frames(30)  # the host sees the client reach the closet
	var host_profile := Profile.new()
	var client_profile := Profile.new()
	net.profile = host_profile
	levels[1].sync.unlock_for([client_id], "secret:mercer_vent_tape")  # a client can't hand it out
	levels[0].sync.event("_on_tape")
	net.profile = client_profile  # the test's machines share one Net, so give the client its own save
	await _frames(10)
	check(client_profile.earned.has("secret:mercer_vent_tape"),
		"the player in the vent closet when the tape plays earns its secret")
	check(not host_profile.earned.has("secret:mercer_vent_tape") and not levels[0].hud._notice.text.begins_with("Unlocked:"),
		"the host, out in the lobby, doesn't")
	check(not levels[0].tape.enabled and not levels[1].tape.enabled, "the tape is used up on every machine")
	await _coop_close(worlds)
	net.profile = saved


## Up at a terminal brings back the last command anyone in the crew typed there, in
## the order the host ran them (Augustine, v0.8): one history per terminal, shared
## by everyone who uses it.
func test_coop_shared_history() -> void:
	var G = _ground_floor()
	print("Co-op: each terminal's history is shared")
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)
	var host = levels[0]
	var c1 = levels[1]
	var hui: TerminalUI = host.terminal_ui
	var cui: TerminalUI = c1.terminal_ui
	hui.open(host.desk_terminal, host.player)
	cui.open(c1.desk_terminal, c1.player)
	await _frames(10)
	var up := InputEventKey.new()
	up.keycode = KEY_UP
	up.pressed = true
	var down: InputEventKey = up.duplicate()
	down.keycode = KEY_DOWN
	hui._input.text = "SELECT na"  # the host is halfway through a line of their own
	cui._input.text = "SELECT * FROM visitors;"
	cui._submit()
	await _frames(15)
	check(hui._input.text == "SELECT na", "a teammate's command doesn't touch the line you're typing")
	hui._input.text = ""
	hui._on_input_key(up)
	check(hui._input.text == "SELECT * FROM visitors;", "Up on the host brings back the client's command at the same terminal")
	# The client scrolls back to its own command, then the host sends one.
	cui._on_input_key(up)
	check(cui._input.text == "SELECT * FROM visitors;", "Up on the client brings back its own")
	hui._input.text = "SELECT name FROM visitors;"
	hui._submit()
	await _frames(15)
	check(cui._input.text == "SELECT * FROM visitors;", "the host sending one doesn't move the client's place in the history")
	cui._on_input_key(down)
	check(cui._input.text == "SELECT name FROM visitors;", "Down from there reaches the host's command, sent after")
	cui._on_input_key(down)
	check(cui._input.text == "", "and past it the line is empty again")
	cui._on_input_key(up)
	check(cui._input.text == "SELECT name FROM visitors;", "from the end, Up starts at the newest command, the host's")
	cui._input.text = ""
	# Both send one more, client first: everyone's history reads in the same order.
	cui._input.text = "SELECT COUNT(*) FROM visitors;"
	cui._submit()
	await _frames(15)
	hui._input.text = ".tables"  # the host's own dot command stays in their own history
	hui._submit()
	await _frames(15)
	var sent := ["SELECT * FROM visitors;", "SELECT name FROM visitors;", "SELECT COUNT(*) FROM visitors;"]
	check(cui._history == sent, "the client's history at the desk has everyone's commands there, in the order they ran (%s)" % [cui._history])
	check(hui._history == sent + [".tables"], "and so does the host's, with their own .tables at the end (%s)" % [hui._history])
	# A second terminal on the floor, the same on both machines: its history is its own.
	var other := []
	for l in levels:
		var t := Terminal.spawn(l.geo, G.on_desk(-1.5), 0, "BACK OFFICE", l.db, l.terminal_ui)
		t.name = "HistoryTestTerminal"
		other.append(t)
	await _frames(5)
	cui.close()
	cui.open(other[1], c1.player)
	cui._on_input_key(up)
	check(cui._input.text == "", "a terminal nobody has typed at has no history, whatever was typed at the desk")
	cui._input.text = "SELECT id FROM visitors;"
	cui._submit()
	await _frames(15)
	hui._input.text = ""
	hui._on_input_key(up)
	check(hui._input.text == ".tables", "a command at the other terminal stays out of the desk's history (%s)" % hui._input.text)
	hui.close()
	hui.open(other[0], host.player)
	hui._on_input_key(up)
	check(hui._input.text == "SELECT id FROM visitors;", "and at the other terminal, Up on the host brings back the client's command there")
	check(hui._history_of(other[0]) == ["SELECT id FROM visitors;"] and cui._history_of(other[1]) == ["SELECT id FROM visitors;"], "both machines hold the same history for it")
	check(hui._history_of(host.desk_terminal) == sent + [".tables"] and cui._history_of(c1.desk_terminal) == sent, "and the desk's history is unchanged on both")
	hui.close()
	cui.close()
	await _frames(5)
	await _coop_close(worlds)


func test_coop_terminal_screens() -> void:
	print("Co-op: terminal screens are shared")
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	var host = levels[0]
	var c1 = levels[1]
	var c1_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	var screen: Terminal = host.desk_terminal  # the host's copy of the client's terminal
	var ui: TerminalUI = c1.terminal_ui

	ui.open(c1.desk_terminal, c1.player)
	await _frames(10)
	check(screen.seated == [c1_id], "the host sees the client sit down at the terminal")
	check(screen.look == TerminalLook.of(NetPlayers.look_for(host, c1_id).tools.terminal, NetPlayers.look_for(host, c1_id).tools.screen) and c1.desk_terminal.look == screen.look,
		"the screen takes the look of whoever sat down first, the same on every machine")
	check(not screen.transcript.is_empty() and screen.transcript == c1.desk_terminal.transcript, "the boot screen shows on the host's copy too")

	var changes := [0]
	screen.screen_changed.connect(func(): changes[0] += 1)
	for word in ["S", "SE", "SEL", "SELE", "SELEC", "SELECT", "SELECT *", "SELECT * FROM"]:
		ui._input.text = word
		ui._typed()
	await _frames(10)
	check(screen.typing.get(c1_id, "") == "SELECT * FROM", "the host sees what the client is typing")
	check(screen.get_prompt(host.player).contains("SELECT * FROM_"), "looking at the terminal shows the client's half-typed line, no need to use it")
	var typist: PlayerPuppet = host.players.puppet(c1_id)
	await _frames(30)
	var aside: Vector3 = typist.global_position - typist._target_pos
	check(typist.at_terminal == screen and Vector2(aside.x, aside.z).length() > 0.4, "the typist leans in from the side, so the glass isn't hidden behind them")
	check(changes[0] <= 2, "typing is rate-limited, not sent per keystroke (%d updates)" % changes[0])

	host.terminal_ui.open(host.desk_terminal, host.player)
	await _frames(10)
	check(c1.desk_terminal.seated.size() == 2 and screen.seated.size() == 2, "two players can sit at the same terminal")
	check(host.terminal_ui._others.visible and host.terminal_ui._others.text.contains("SELECT * FROM"), "the host's screen shows the client's line being typed")

	ui._input.text = ".help"
	ui._typed()
	ui._submit()
	await _frames(10)
	check(not screen.typing.has(c1_id), "entering the line clears it from the host's screen")
	check(screen.transcript.any(func(l): return l.contains("Commands:")), ".help output shows on the host's copy of the screen")
	check(host.terminal_ui._output.get_parsed_text().contains("Commands:"), "and on the host's open terminal window")

	ui.run(".hint")
	await _frames(10)
	check(screen.transcript.any(func(l): return l.contains("SYSOP")), "a client's .hint is readable over their shoulder")
	check(screen.transcript == c1.desk_terminal.transcript, "both copies of the screen match line for line")

	ui.run(".clear")
	await _frames(10)
	check(screen.transcript.is_empty() and c1.desk_terminal.transcript.is_empty(), ".clear wipes the screen for everyone")
	check(host.terminal_ui._output.get_parsed_text().strip_edges() == "", "including the host's open window")

	ui.close()
	await _frames(10)
	check(screen.seated.size() == 1 and not screen.seated.has(c1_id), "stepping away frees the seat on the host")
	await _frames(30)
	aside = typist.global_position - typist._target_pos
	check(typist.at_terminal == null and Vector2(aside.x, aside.z).length() < 0.05, "and they step back to where they really are")
	check(not screen.get_prompt(host.player).contains("_"), "with nobody typing, looking at it just offers to use it")
	host.terminal_ui.close()
	ui.open(c1.desk_terminal, c1.player)
	await _frames(10)
	get_multiplayer(worlds[1].get_path()).multiplayer_peer.close()
	await _frames(30)
	check(screen.seated.is_empty() and screen.typing.is_empty(), "a player who drops out leaves the terminal free")
	ui.close()
	await _coop_close(worlds)


func test_coop_notes_huddle() -> void:
	print("Co-op: a notes huddle")
	_game().new_run(6)
	var worlds := await _coop_worlds(2)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	await _out_of_van(levels)  # moved about the floor, not riding in
	var ids: Array = worlds.map(func(w): return get_multiplayer(w.get_path()).get_unique_id())
	var h_id: int = ids[0]
	var c1_id: int = ids[1]
	var c2_id: int = ids[2]
	var host_seen_by_c1: PlayerPuppet = levels[1].players.puppet(h_id)
	check(host_seen_by_c1.get_prompt(levels[1].player) == "[E] Huddle up to share notes", "E on a crewmate offers to huddle up")
	host_seen_by_c1.downed = true
	check(not host_seen_by_c1.get_prompt(levels[1].player).contains("huddle"), "a crewmate who's down is helped up, not huddled with")
	host_seen_by_c1.downed = false
	host_seen_by_c1.interact(levels[1].player)
	await _frames(10)
	check(levels.all(func(l): return l.sync.huddle.members(c1_id) == [h_id, c1_id] and l.sync.huddle.group_of(c2_id) == 0), "they're in a huddle, the same on every machine")
	check(levels[1].notebook.is_open() and levels[1].notebook.pages.current_page() == NotebookPages.Page.CASES, "the one who asked opens their notebook on the case pages")
	levels[1].notebook.close()
	var c1_seen_by_c2: PlayerPuppet = levels[2].players.puppet(c1_id)
	check(c1_seen_by_c2.get_prompt(levels[2].player) == "[E] Join the notes huddle", "anyone else can join by pressing E on someone in it")
	c1_seen_by_c2.interact(levels[2].player)
	await _frames(10)
	check(levels.all(func(l): return l.sync.huddle.members(h_id).size() == 3), "and joins the same huddle")
	check(levels[0].players.puppet(c1_id).get_prompt(levels[0].player) == "", "nothing to press on someone already in yours")
	# Every machine shares one Game in tests, so what the others receive lands there.
	var game := _game()
	game.open_case("rack", "Which fan tray tripped?", [])
	var case_info: Dictionary = game.case_info("rack")
	levels[1].sync.huddle.share([NotesHuddle.clue_item(case_info, "Fan tray 3 tripped at 21:40", "Rack log")])
	await _frames(10)
	var got: Array = game.case_info("rack").clues.filter(func(k): return k.text == "Fan tray 3 tripped at 21:40")
	check(got.size() == 1 and got[0].from == "Rack log (from Player %d)" % c1_id, "a shared line fills in the same case page, saying who it came from")
	check(levels[1].sync.huddle.was_sent("Fan tray 3 tripped at 21:40"), "and the sender's chip says it's shared")
	check(NotesHuddle.take(game, {"kind": "clue", "case": "vale", "title": "Where is Vale?", "tables": [], "text": "Lab B", "from": "Badge log"}, "Ana") and game.case_info("vale").open,
		"a line from a case you haven't opened opens it")
	check(NotesHuddle.take(game, NotesHuddle.sticky_item("like"), "Ana") and game.notebook_notes.has("like") and not NotesHuddle.take(game, NotesHuddle.sticky_item("like"), "Ana"),
		"a shared sticky note goes in your notebook once")
	game.write_note("", "Rourke checks his watch a lot", "mine", "rack")
	var items := NotesHuddle.case_items(game, "rack")
	check(items.size() == 2 and NotesHuddle.all_items(game).size() >= 4, "Share case notes sends the whole page; Share all cases every page and sticky")
	check(not NotesHuddle.take(game, NotesHuddle.note_item(game, game.notebook_written[-1]), "Ana"), "your own note shared back to you isn't added twice")
	# The notebook in a huddle.
	var pages := NotebookPages.new()
	pages.huddle = levels[1].sync.huddle
	root.add_child(pages)
	var cases := pages.section_items(NotebookPages.Page.CASES)
	var names: Array = []
	for item in cases:
		names.append_array(([item] + item.find_children("*", "Button", true, false)).filter(func(n): return n is Button).map(func(b): return b.name))
	check(names.has("ShareAll") and names.has("LeaveHuddle") and names.has("ShareCase") and names.count("Share") >= 1,
		"in a huddle, the case on the page offers + share on each line, Share case notes and Share all cases")
	check(NotebookPages.text_of(cases).contains("Notes huddle with Player %d, Player %d" % [h_id, c2_id]), "and say who's in it")
	for item in cases:
		item.free()
	# Walking away takes you out.
	levels[2].player.global_position += Vector3(20, 0, 0)
	await _frames(60)
	check(levels.all(func(l): return l.sync.huddle.members(h_id) == [h_id, c1_id]), "walking away from the huddle leaves it")
	levels[1].sync.huddle.leave()
	await _frames(10)
	check(levels.all(func(l): return l.sync.huddle.groups.is_empty()), "Leave huddle ends a huddle of two")
	check(not NotebookPages.text_of(pages.section_items(NotebookPages.Page.CASES)).contains("Notes huddle"), "and the notebook goes back to normal")
	pages.queue_free()
	await _coop_close(worlds)
	_game().new_run(6)


## E1 (environment play): a leg-up off a teammate braced at a wall, decided by
## the host (one climber at a time off each of them) and played out on the
## climber's own machine.
func test_coop_leg_up() -> void:
	print("Co-op: a leg-up")
	_game().new_run(6)
	var worlds := await _coop_worlds(2)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)
	await _out_of_van(levels)
	var ids: Array = worlds.map(func(w): return get_multiplayer(w.get_path()).get_unique_id())
	# The same yard and wall on every machine, away from the floor's own rooms.
	var yard := Vector3(300, 0, 300)
	for l in levels:
		Greybox.box(l, yard + Vector3(0, -0.1, 0), Vector3(12, 0.2, 12), Color.GRAY)
		Greybox.box(l, yard + Vector3(0, 1.75, -3), Vector3(6, 3.5, 2), Color.DIM_GRAY)  # face at z = -2
	var spots := [yard + Vector3(0, 0.05, -1.5), yard + Vector3(-0.3, 0.05, -0.5), yard + Vector3(0.6, 0.05, -0.6)]
	for i in levels.size():
		var p: Player = levels[i].player
		p.local_control = false  # driven by the test, not the keyboard
		p.velocity = Vector3.ZERO
		p.global_position = spots[i]
		p.rotation.y = 0.0
	levels[0].player.controls.crouch = true  # the host braces at the wall
	await _frames(40)
	var base_c1: PlayerPuppet = levels[1].players.puppet(ids[0])
	var base_c2: PlayerPuppet = levels[2].players.puppet(ids[0])
	check(base_c1.get_prompt(levels[1].player) == Player.LEG_UP_PROMPT and base_c2.get_prompt(levels[2].player) == Player.LEG_UP_PROMPT,
		"a teammate crouched at the wall, facing it, offers everyone a leg-up")
	# Both press E at once: the host lets one go up.
	base_c1.interact(levels[1].player)
	base_c2.interact(levels[2].player)
	await _frames(6)
	var lifted: Array = [levels[1].player.state == Player.Move.LIFT, levels[2].player.state == Player.Move.LIFT]
	check(lifted.count(true) == 1 and levels[0].player.is_lifting(), "two press E at once: one goes up, and the one braced holds still")
	var climber: Player = levels[1].player if lifted[0] else levels[2].player
	var up := await _until(func(): return climber.state == Player.Move.WALK and climber.is_on_floor() and climber.global_position.y > yard.y + 3.4, 8.0)
	check(up, "up off them and over the 3.5 m edge, on their own machine (y %.2f)" % climber.global_position.y)
	var seen: Node3D = levels[0].players.puppet(ids[1] if lifted[0] else ids[2])
	await _frames(20)
	check(seen.global_position.y > yard.y + 3.3, "and everyone sees them up there")
	for l in levels:
		l.player.controls.crouch = false
		l.player.local_control = true
	await _coop_close(worlds)


## E1's crates in co-op: the host decides who has one and where it goes down;
## every machine sees it carried and stacked in the same place.
func test_coop_crate() -> void:
	print("Co-op: carrying and stacking crates")
	_game().new_run(6)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)
	await _out_of_van(levels)
	var ids: Array = worlds.map(func(w): return get_multiplayer(w.get_path()).get_unique_id())
	var yard := Vector3(300, 0, 300)
	var crates := []
	for l in levels:
		Greybox.box(l, yard + Vector3(0, -0.1, 0), Vector3(12, 0.2, 12), Color.GRAY)
		Greybox.box(l, yard + Vector3(0, 1.7, -3), Vector3(6, 3.4, 2), Color.DIM_GRAY)  # face at z = -2
		crates.append([Crate.make(l, yard + Vector3(1.5, 0, -1.7), 0.0, "a"), Crate.make(l, yard + Vector3(-1.5, 0, -1.7), 0.0, "b")])
	var cp: Player = levels[1].player
	var hp: Player = levels[0].player
	for p in [hp, cp]:
		p.local_control = false
		p.velocity = Vector3.ZERO
		p.rotation.y = 0.0
	hp.global_position = yard + Vector3(2.5, 0.05, 0.5)
	cp.global_position = yard + Vector3(-1.5, 0.05, -0.85)
	await _frames(30)
	var b_client: Crate = crates[1][1]
	b_client.interact(cp)  # the client picks up b
	await _frames(10)
	var b_host: Crate = crates[0][1]
	check(cp.carrying == b_client and b_host.carrier_id == ids[1] and b_client.carrier_id == ids[1], "the client picks up a crate: every machine knows who has it")
	cp.global_position = yard + Vector3(1.5, 0.05, -0.85)  # in front of crate a
	await _frames(15)
	var ahead: Vector3 = b_host.global_position - levels[0].players.puppet(ids[1]).global_position
	check(Vector2(ahead.x, ahead.z).length() > 0.4 and ahead.y > 0.5, "and the host sees it in their hands")
	check(b_client.set_down(cp), "they set it down on crate a")
	await _frames(10)
	check(cp.carrying == null and b_host.carrier_id == 0 and b_host.global_position.distance_to(b_client.global_position) < 0.01
		and absf(b_host.global_position.y - (yard.y + Crate.SIZE * 1.5)) < 0.02 and absf(b_host.global_position.x - (yard.x + 1.5)) < 0.01,
		"stacked on it, in the same place on every machine (%s)" % b_host.global_position)
	check(crates[0][0].get_prompt(hp) == "" and crates[1][0].get_prompt(cp) == "", "and nobody can pull the bottom one out")
	for l in levels:
		l.player.local_control = true
	await _coop_close(worlds)


## E10: a client works vent grilles. The host decides, from where their puppet
## stands: a screwed one opens only from the room side; one that lifts out opens
## from underneath too. Every machine swings it.
func test_coop_grille() -> void:
	print("Co-op: vent grilles")
	_game().new_run(6)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)
	await _out_of_van(levels)
	var yard := Vector3(300, 0, 300)
	var gs := []
	for l in levels:
		Greybox.box(l, yard + Vector3(0, -0.1, 0), Vector3(12, 0.2, 12), Color.GRAY)
		Greybox.box(l, yard + Vector3(0, 1.05, 2.5), Vector3(4, 0.1, 1.5), Color.DIM_GRAY)  # a raised floor beside them
		gs.append([VentGrille.place(l, "screwed", yard + Vector3(0, 1.1, 0), Vector3.UP),
			VentGrille.place(l, "loose", yard + Vector3(3, 1.1, 0), Vector3.UP, Vector2(1.0, 1.0), "", "Lift the grille out", "Push the grille up")])
	var cp: Player = levels[1].player
	var hp: Player = levels[0].player
	for p in [hp, cp]:
		p.local_control = false
		p.velocity = Vector3.ZERO
	hp.global_position = yard + Vector3(-4, 0.05, -4)
	cp.global_position = yard + Vector3(1.5, 0.05, 1.2)  # below the grilles' level
	cp.inventory.add(VentGrille.SCREWDRIVER)
	cp.inventory.use_slot(cp.inventory.hotbar.find(VentGrille.SCREWDRIVER))
	await _frames(30)
	gs[1][0].interact(cp)
	gs[1][1].interact(cp)
	await _frames(20)
	check(not gs[0][0].is_open and not gs[1][0].is_open, "from underneath, a screwed grille stays shut on every machine")
	check(gs[0][1].is_open and gs[1][1].is_open, "one that lifts out pushes up from underneath, on every machine")
	cp.global_position = yard + Vector3(0, 1.15, 2.5)  # up on the floor beside it
	await _frames(30)
	gs[1][0].interact(cp)
	await _frames(20)
	check(gs[0][0].is_open and gs[1][0].is_open, "from the room side, the client unscrews it, and it's off everywhere")
	for l in levels:
		l.player.local_control = true
	await _coop_close(worlds)


## E9: two players pry a stuck lift's doors, the host deciding from who they
## play (PlayableCrew.STRONG) and what they carry.
func test_coop_pry() -> void:
	print("Co-op: prying a stuck lift's doors")
	_game().new_run(6)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)
	await _out_of_van(levels)
	var yard := Vector3(300, 0, 300)
	var doors := []
	for l in levels:
		Greybox.box(l, yard + Vector3(0, -0.1, 0), Vector3(12, 0.2, 12), Color.GRAY)
		doors.append(PryDoors.make(l, yard + Vector3(0, 1.0, -2.0), Vector3.BACK, 0.5))
	var hp: Player = levels[0].player
	var cp: Player = levels[1].player
	var spots := [yard + Vector3(-0.4, 0.05, -1.4), yard + Vector3(0.4, 0.05, -1.4)]
	for i in 2:
		var p: Player = levels[i].player
		p.local_control = false
		p.velocity = Vector3.ZERO
		p.rotation.y = 0.0
		p.global_position = spots[i]
	await _frames(20)
	var strong := [PlayableCrew.is_strong(hp.crew), PlayableCrew.is_strong(str(NetPlayers.look_for(levels[0], get_multiplayer(worlds[1].get_path()).get_unique_id()).get("crew", "")))]
	hp.controls.use = true
	doors[0].grips[0].interact(hp)
	cp.controls.use = true
	doors[1].grips[1].interact(cp)
	await _frames(20)
	check(hp.gripping == doors[0].grips[0] and cp.gripping == doors[1].grips[1] and doors[0].holders == doors[1].holders, "each holds a door, and every machine agrees who")
	var opened := await _until(func(): return doors[1].opened, PryDoors.PRY_TIME + 1.0)
	check(opened == (strong[0] and strong[1]), "the pair opens it only if both are strong (%s)" % [strong])
	if not opened:
		check(doors[1].prompt_for(1, cp) == PryDoors.WONT_BUDGE, "and the one on the client is told it won't budge")
		cp.controls.use = false
		await _frames(10)
		check(doors[0].holders[1] == 0, "letting go there frees the door on the host")
		cp.inventory = Inventory.new()  # its own, not the host's
		cp.inventory.add("crowbar")
		cp.controls.use = true
		doors[1].grips[1].interact(cp)
		opened = await _until(func(): return doors[0].opened and doors[1].opened, PryDoors.PRY_TIME + 2.0)
		check(opened, "with the client's crowbar, they pry it open, on every machine")
	check(hp.gripping == null and cp.gripping == null, "and both let go")
	for l in levels:
		l.player.controls.use = false
		l.player.local_control = true
	await _coop_close(worlds)


func test_coop_looks() -> void:
	print("Co-op: picking a look in the lobby")
	var net := root.get_node("Net")
	var real_profile = net.profile
	net.profile = Profile.new()  # in memory, so tests never touch a real save
	net.wanted_look = {}
	# The catalogue covers everything Graphics can draw, and nothing it can't.
	var drawn := true
	for slot in CharacterLooks.SLOTS:
		for item in CharacterLooks.SLOTS[slot]:
			drawn = drawn and not Cosmetics.info(slot, item).is_empty()
	check(drawn and Cosmetics.ITEMS.all(func(it): return it.name != "" and (Cosmetics.drawable(it.slot, it.item) or it.unlock != "default")),
		"every outfit piece Graphics draws is in the catalogue, with a name, and every starting item can be drawn")
	check(Cosmetics.WORN_SLOTS.all(func(s): return CharacterLooks.SLOTS.has(s)) and CharacterLooks.TOOL_SLOTS.all(func(s): return s in Cosmetics.TOOL_SLOTS)
	and Cosmetics.TOOL_SLOTS.all(func(s): return s in CharacterLooks.TOOL_SLOTS or s in Cosmetics.NOTEBOOK_ADDONS), "the picker's slots are Graphics' slots, plus the notebook's add-ons")
	var defaults := range(6).map(func(i): return Cosmetics.default_loadout(i).top.color)
	check(defaults.all(func(c): return defaults.count(c) == 1), "players who never open the picker still wear different colors")
	# The host checks a loadout against the catalogue, and trusts what you own.
	net.roster = {1: "Host", 55: "Ana"}
	net.looks = {}
	net._assign_look(55, {"crew": "theo", "skin": 4, "head": {"item": "beanie", "color": Color(0.9, 0.1, 0.1)}, "terminal": {"color": Color(1, 0.7, 0.1)}})
	var ana: Dictionary = net.looks[55]
	check(ana.crew == "theo" and ana.body == 1 and ana.skin == 4 and ana.head.item == "beanie" and ana.head.color == Color(0.9, 0.1, 0.1), "a teammate's crew, skin, hat and its color reach the host")
	check(ana.terminal == {"item": "phosphor", "color": Color(1, 0.7, 0.1)} and ana.top == Cosmetics.default_loadout(1).top, "a color with no item keeps the default item, and slots left alone follow their place in the order")
	net._assign_look(1, {"crew": "theo", "skin": 4, "head": {"item": "beanie", "color": Color(0.9, 0.1, 0.1)}})
	check(net.looks[1].crew == "theo" and net.looks[1].head == ana.head, "teammates can pick the same crew member and the same everything")
	net._assign_look(1, {"crew": "nobody", "skin": 99, "head": {"item": "crown", "color": "red"}, "top": "polo", "legs": {"item": "pants", "color": Color(3, -1, 0.5, 0.2)}})
	var h: Dictionary = net.looks[1]
	check(h.crew == Cosmetics.default_loadout(0).crew and h.skin == Cosmetics.default_loadout(0).skin and h.head == Cosmetics.default_loadout(0).head and h.legs.color == Color(1, 0, 0.5, 1),
		"unknown crew, items and junk fall back to the defaults; colors are kept in range")
	net._assign_look(1, {"crew": "walt"})
	check(net.looks[1].body == 1 and Cosmetics.clean({"crew": "kit"}, 0).body == 2, "the crew member brings their body type")
	net.roster = {}
	net.looks = {}
	check(PlayableCrew.CAST.size() == 12 and PlayableCrew.on_body(1).size() == 6 and PlayableCrew.on_body(2).size() == 6, "twelve crew to play, six on each body type")

	# The profile keeps picks and unlocks between sessions.
	var path := "user://test_profile.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var prof := Profile.open(path)
	check(prof.name == "" and prof.loadout.is_empty() and prof.has_item("head/cap"), "a new profile owns every default item")
	Cosmetics.info("head", "hard_hat").merge({"unlock": "achievement:test", "hint": "Test hint"}, true)
	Cosmetics.catalogue.append({"slot": "flashlight", "item": "secret_x", "name": "Test secret", "unlock": "secret:test"})
	Cosmetics.catalogue.append({"slot": "walkie", "item": "shop_x", "name": "Test shop", "unlock": "purchase:test"})
	Cosmetics.catalogue.append({"slot": "walkie", "item": "secret_y", "name": "Test hidden", "unlock": "secret:other"})
	check(not prof.has_item("head/hard_hat") and not prof.has_item("flashlight/secret_x"), "locked and secret items start out locked")
	check(prof.earn("secret:test") == ["flashlight/secret_x"] and prof.earn("secret:test").is_empty(), "finding a secret unlocks its items, once")
	check(prof.grant("walkie/shop_x") and not prof.grant("walkie/shop_x") and not prof.grant("walkie/nothing"), "a purchase grants one item")
	prof.name = "Ana"
	prof.loadout = {"crew": "mei", "flashlight": {"item": "secret_x", "color": Color(0.2, 0.4, 0.9)}, "head": {"item": "hard_hat"}}
	prof.save()
	var again := Profile.open(path)
	check(again.name == "Ana" and again.loadout.crew == "mei" and again.loadout.flashlight == {"item": "secret_x", "color": Color(0.2, 0.4, 0.9)} and again.has_item("walkie/shop_x"),
		"name, picks and unlocks load back next time")
	check(not again.loadout.has("head"), "an item you don't own can't be worn by editing the save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	# The lobby: Crew, Look and Gear tabs, and your own figure in front of the garage wears your pick.
	net.profile = Profile.new()
	net.profile.earned = ["secret:roster_thu"]
	net.roster = {1: "Host"}
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	lobby.stage.finish_intro()
	var own_rig := func() -> CharacterRig: return lobby.stage.figures[1].get_node("Rig")
	var tabs: TabContainer = lobby.find_child("Customize", true, false)
	check(tabs != null and tabs.get_tab_count() == 4 and tabs.get_tab_title(0) == "Crew" and tabs.get_tab_title(1) == "Look" and tabs.get_tab_title(2) == "Gear" and tabs.get_tab_title(3) == "Achievements", "the picker has Crew, Look, Gear and Achievements tabs")
	lobby.find_child("Skin6", true, false).pressed.emit()
	lobby.find_child("Crew_kit", true, false).pressed.emit()
	var hats: OptionButton = lobby.find_child("Item_head", true, false)
	var hat_names := range(hats.item_count).map(func(i): return hats.get_item_text(i))
	var locked := hat_names.find("Hard hat (locked)")
	check(locked >= 0 and hats.is_item_disabled(locked) and hats.get_item_tooltip(locked) == "Test hint", "an item you haven't unlocked shows as locked, with how to get it")
	var walkies: OptionButton = lobby.find_child("Item_walkie", true, false)
	var jackets: OptionButton = lobby.find_child("Item_jacket", true, false)
	check(range(walkies.item_count).any(func(i): return walkies.get_item_text(i) == "Gold" and not walkies.is_item_disabled(i))
		and not range(jackets.item_count).any(func(i): return jackets.get_item_text(i).begins_with("Press jacket")), "a secret item shows once found, and stays hidden until then")
	var beanie := hat_names.find("Beanie")
	hats.select(beanie)
	hats.item_selected.emit(beanie)
	var tops: ColorPickerButton = lobby.find_child("Color_top", true, false)
	tops.color = Color(0.9, 0.5, 0.1)
	tops.color_changed.emit(tops.color)
	check(own_rig.call().look.shirt == Color(0.9, 0.5, 0.1) and not net.wanted_look.has("top"), "your figure follows the color picker as it moves")
	tops.popup_closed.emit()
	var term: ColorPickerButton = lobby.find_child("Color_terminal", true, false)
	term.color = Color(1, 0.75, 0.2)
	term.popup_closed.emit()
	await process_frame
	var shown: Dictionary = own_rig.call().look
	check(lobby.my_look().crew == "kit" and shown.shirt == Color(0.9, 0.5, 0.1) and shown.skin == CharacterLooks.SKIN_TONES[5] and shown.body == 2 and shown.headwear == "beanie" and shown.tools.terminal.color == Color(1, 0.75, 0.2),
		"crew member, skin, hat, colors and gear show on your figure")
	check(net.profile.loadout == net.wanted_look and net.wanted_look.keys().size() == 5, "and are saved to your profile (only what you changed)")
	check(lobby.find_child("Crew_kit", true, false).text == "Kit", "with who they are on the crew buttons")
	check(lobby.find_child("Color_face", true, false).disabled and not lobby.find_child("Color_head", true, false).disabled, "an empty slot has no color to pick")
	lobby.queue_free()
	net.roster = {}
	net.profile = Profile.new()
	check(net.earn("achievement:test") == ["head/hard_hat"], "earning an achievement unlocks its item")
	Cosmetics.reset()

	# Solo: Customize on the garage's nav bar has the same picker, and solo play wears it.
	net.profile = Profile.new()
	net.wanted_look = {}
	net.begin_solo_lobby()
	var custom: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(custom)
	await process_frame
	custom.stage.finish_intro()
	var solo_picker: LookPicker = custom.find_child("LookPicker", true, false)
	check(not solo_picker.is_visible_in_tree(), "single-player, the picker is folded away")
	custom.find_child("NavCustomize", true, false).button_pressed = true
	check(solo_picker.is_visible_in_tree() and custom.find_child("Customize", true, false) is TabContainer,
		"Customize on the nav bar opens the Crew, Look, Gear and Achievements tabs")
	custom.find_child("Crew_mei", true, false).pressed.emit()
	custom.find_child("Skin3", true, false).pressed.emit()
	var solo_term: ColorPickerButton = custom.find_child("Color_terminal", true, false)
	solo_term.color = Color(0.3, 0.8, 1.0)
	solo_term.popup_closed.emit()
	await process_frame
	var my_fig: Node3D = custom.stage.figures[net.my_id()]
	check(net.profile.loadout.crew == "mei" and net.profile.loadout.skin == 2 and my_fig.get_node("Rig").look.skin == CharacterLooks.SKIN_TONES[2],
		"picks show on your figure in the garage and are saved to the profile, with nobody connected")
	check(custom.find_child("CrewCaption", true, false).text.begins_with(PlayableCrew.info("mei").name), "with who they are underneath")
	custom.queue_free()
	net.leave(false)
	await process_frame
	_game().new_run(8)
	var solo = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(solo)
	await _frames(5)
	check(NetPlayers.look_for(solo, solo.multiplayer.get_unique_id()).tools.terminal.color == Color(0.3, 0.8, 1.0), "solo play uses the picks")
	solo.terminal_ui.open(solo.desk_terminal, solo.player)
	await _frames(5)
	check(solo.desk_terminal.skin_color == Color(0.3, 0.8, 1.0), "a terminal you sit at alone wears your terminal skin")
	solo.terminal_ui.close()
	solo.queue_free()
	await process_frame
	net.wanted_look = {}

	# In the building, everyone wears what they picked.
	_game().new_run(8)
	var worlds := await _coop_worlds(1)
	var host_id: int = get_multiplayer(worlds[0].get_path()).get_unique_id()
	var c_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	net.looks = {
		host_id: Cosmetics.clean({"crew": "june", "skin": 0, "top": {"item": "blouse", "color": Color(0.5, 0.1, 0.4)}, "jacket": {"item": "blazer"},
			"terminal": {"color": Color(1, 0.7, 0.1)}}, 0),
		c_id: Cosmetics.clean({"crew": "sam", "head": {"item": "hard_hat", "color": Color(1, 0.8, 0)}, "flashlight": {"color": Color(0.8, 0.1, 0.1)},
			"terminal": {"color": Color(0.9, 0.9, 0.9)}}, 1),
	}
	var levels := await _coop_load(worlds, "res://scenes/level_0.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	var host_seen: PlayerPuppet = levels[1].players.puppet(host_id)
	var c_seen: PlayerPuppet = levels[0].players.puppet(c_id)
	check(host_seen.rig.look.shirt == Color(0.5, 0.1, 0.4) and host_seen.rig.look.sleeves == "long" and host_seen.rig.look.shoulder_pads and host_seen.rig.look.skin == CharacterLooks.SKIN_TONES[0] and host_seen.rig.look.body == 2
		and c_seen.rig.look.headwear == "hard_hat" and c_seen.rig.look.headwear_color == Color(1, 0.8, 0) and c_seen.rig.look.shirt == Cosmetics.default_loadout(1).top.color,
		"teammates see each other's outfits as they picked them")
	var lamp: MeshInstance3D = c_seen.find_child("Lamp", true, false)
	check(lamp.material_override.albedo_color == Color(0.8, 0.1, 0.1), "and the flashlight in their skin's color")
	# A shared terminal takes the skin of whoever sat down first.
	var screen_h: Terminal = levels[0].desk_terminal
	var screen_c: Terminal = levels[1].desk_terminal
	check(screen_h.skin_color == TerminalScreen.PHOSPHOR, "an unused terminal is green phosphor")
	levels[1].terminal_ui.open(screen_c, levels[1].player)
	await _frames(10)
	levels[0].terminal_ui.open(screen_h, levels[0].player)
	await _frames(10)
	check(screen_h.seated == [c_id, host_id] and screen_h.skin_color == Color(0.9, 0.9, 0.9) and screen_c.skin_color == Color(0.9, 0.9, 0.9), "the shared screen wears the first-seated player's terminal skin on every machine")
	check(net.terminal_color(host_id) == Color(1, 0.7, 0.1), "each player's own prompt color is there for their line")
	levels[1].terminal_ui.close()
	await _frames(10)
	check(screen_h.skin_color == Color(1, 0.7, 0.1) and screen_c.skin_color == Color(1, 0.7, 0.1), "when they leave, it passes to whoever is still there")
	levels[0].terminal_ui.close()
	await _coop_close(worlds)
	net.looks = {}
	net.wanted_look = {}
	net.profile = real_profile


## Deck scripts in co-op (S4): the host runs them, everyone sees the same run,
## anyone can stop one, and what a script changes reaches every copy.
## The pre-game lobby in front of the garage: walk in, pose, customize, ready up.
## How the host sets up a run (hard mode): the same on every machine, junk ignored.
func test_run_rules() -> void:
	print("Run rules")
	var net := root.get_node("Net")
	net.rules = net.RULES.duplicate()
	check(net.rules == {"mode": "normal", "dead_muted": false, "wipe_new_seed": false} and not net.is_hard(), "a run is Normal unless the host picks Hard")
	net.set_rules({"mode": "hard", "dead_muted": true})
	check(net.is_hard() and net.rules.dead_muted and not net.rules.wipe_new_seed, "the host picks Hard, and that the dead can only watch")
	net._apply_rules()
	check(_game().hard_mode and _game().dead_watch_only and not _game().wipe_new_run, "and the run's Game takes it on")
	net.set_rules({"mode": "nightmare", "wipe_new_seed": "yes", "cheats": true})
	check(net.rules == {"mode": "hard", "dead_muted": true, "wipe_new_seed": false}, "anything that isn't a real choice is ignored")
	check(net.clean_rules({}) == net.RULES, "a start from an older lobby is Normal")
	net.rules = net.RULES.duplicate()
	net._apply_rules()


## The lobby's Normal / Hard switch: the host picks, everyone sees it.
func test_lobby_rules() -> void:
	print("Lobby: Normal or Hard")
	var net := root.get_node("Net")
	var real_profile = net.profile
	net.profile = Profile.new()
	net.rules = net.RULES.duplicate()
	net.begin_solo_lobby()
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	lobby.stage.finish_intro()
	await process_frame
	var normal: Button = lobby.find_child("ModeNormal", true, false)
	var hard: Button = lobby.find_child("ModeHard", true, false)
	var hard_box: Control = lobby.find_child("HardRules", true, false)
	check(normal != null and hard != null and normal.text == "Normal" and hard.text == "Hard" and normal.is_visible_in_tree() and normal.button_pressed and not hard_box.visible,
		"next to Ready: Normal or Hard, on Normal, with nothing more to say")
	hard.button_pressed = true
	await process_frame
	var note: Label = hard_box.get_node("HardNote")
	var muted: CheckBox = hard_box.get_node("Rule_dead_muted")
	var wipe: CheckBox = hard_box.get_node("Rule_wipe_new_seed")
	check(net.is_hard() and hard_box.visible and note.text == "If you die, you watch. If everyone dies, the floor starts over." and not normal.button_pressed,
		"picking Hard sets the run's rules, and says what it means")
	check(wipe.visible and wipe.text == "If everyone dies, the whole run starts over" and not muted.visible, "on your own: the whole-run option, not the silent one (nobody to talk to)")
	wipe.button_pressed = true
	await process_frame
	check(net.rules == {"mode": "hard", "dead_muted": false, "wipe_new_seed": true}, "ticking it sets the rule")
	check(note.text == "If you die, you watch. If everyone dies, the whole run starts over.", "and the note says so, so the two never disagree")
	var icons := ["unchecked", "checked", "unchecked_disabled", "checked_disabled"]
	check(icons.all(func(i): return wipe.has_theme_icon_override(i) and muted.has_theme_icon_override(i)), "both options are boxes you can see, ticked or not")
	var box_off: Image = wipe.get_theme_icon("unchecked").get_image()
	var box_on: Image = wipe.get_theme_icon("checked").get_image()
	check(box_off.get_pixel(0, 0).v > 0.8 and box_on.get_pixel(box_on.get_width() / 2, 5).g > 0.8 and box_off.get_pixel(box_off.get_width() / 2, 5).g < 0.3,
		"a bright outline, filled green when ticked")
	wipe.button_pressed = false
	await process_frame
	check(note.text == "If you die, you watch. If everyone dies, the floor starts over.", "unticked, the note's back to the floor")
	# In co-op: the host can change it all; a client sees the host's pick and can't.
	net.rules = {"mode": "hard", "dead_muted": true, "wipe_new_seed": false}
	lobby._refresh_rules(true, false)
	check(muted.visible and muted.text == "The dead watch in silence" and muted.button_pressed and not wipe.button_pressed and not muted.disabled,
		"a crew's host sees both options, as the rules stand")
	lobby._refresh_rules(false, false)
	check(hard.button_pressed and hard.disabled and normal.disabled and muted.disabled and wipe.disabled, "a teammate sees the host's pick, greyed out")
	lobby._refresh_rules(true, true)
	normal.button_pressed = true
	await process_frame
	check(not net.is_hard() and not hard_box.visible, "and back to Normal")
	lobby.queue_free()
	net.leave(false)
	await process_frame
	net.rules = net.RULES.duplicate()
	net.profile = real_profile


## Restart this floor (the pause menu; the co-op host's, for everyone): back to
## where the crew walked onto it, the run as it was then, the same run seed.
func test_restart_floor() -> void:
	print("Restart this floor")
	var game := _game()
	game.new_run(4242)
	game.rourke_fate = "tied"
	game.inventory.add("radio")
	game.notebook_notes.append("before")
	game.mark_floor_start("level_3")
	game.rourke_fate = "killed"
	game.has_walkie = true
	game.inventory.add("keycard")
	game.notebook_notes.append("during")
	game.next_level = "level_4"
	check(game.restore_floor_start() == "level_3" and game.run_seed == 4242 and game.rourke_fate == "tied" and not game.has_walkie
		and game.inventory.has("radio") and not game.inventory.has("keycard") and game.notebook_notes == ["before"] and game.next_level == "",
		"the run goes back to how it was on walking onto the floor, with the same seed")
	game.notebook_notes.append("again")
	check(game.floor_start.state.notebook_notes == ["before"], "and the remembered start isn't touched by playing on")
	game.rourke_fate = "killed"
	check(game.restore_floor_start(true) == "level_3" and game.rourke_fate == "tied" and game.notebook_notes == ["before", "again"],
		"a restart that keeps the notebook (hard mode's wipe) puts the floor back but leaves what you wrote")
	game.first_aid = "taken"
	game.first_aid_kits["test_cabinet"] = "taken"
	game.restore_floor_start(true)
	check(game.first_aid == "" and game.first_aid_kits.is_empty(), "and the first-aid kits are back in their cabinets")

	# For real: the building opens on floor 18, the crew plays a bit, and restarts.
	var stale := current_scene  # whatever an earlier test left open
	game.new_run(777)
	game.goto("level_3")
	var world: Node = null
	for f in 600:
		await process_frame
		if current_scene != stale and _on_floor(current_scene, "level_3"):
			world = current_scene
			break
	check(world != null and game.floor_start.get("key") == "level_3", "walking onto a floor remembers it")
	if world:
		game.notebook_notes.append("found on 18")
		var net := root.get_node("Net")
		net.restart_floor()
		var again: Node = null
		for f in 600:
			await process_frame
			if current_scene != world and _on_floor(current_scene, "level_3"):
				again = current_scene
				break
		check(again != null and game.run_seed == 777 and not game.notebook_notes.has("found on 18"),
			"Restart this floor opens the building on the same floor, same seed, as it was when you walked onto it")
		if again:
			await _frames(10)
			check(again.player.global_position.distance_to(again.current.player_spawn(0).origin) < 1.5, "with the crew at the floor's start")
			check(game.run_start == "level_3", "the run remembers where it started (%s)" % game.run_start)
			net.restart_run()
			var fresh: Node = null
			for f in 600:
				await process_frame
				if current_scene != again and _on_floor(current_scene, "level_3"):
					fresh = current_scene
					break
			check(fresh != null and game.run_seed != 777 and game.floor_start.get("key") == "level_3",
				"starting the whole run over (hard mode's other wipe) goes back to where it started, with new data")
	unload_current_scene()
	await process_frame
	game.new_run()


## `scene` is the building (World, not named here: it would load at parse time) with floor `key` in play.
func _on_floor(scene: Node, key: String) -> bool:
	return scene != null and scene.has_method("enter_wing") and scene.current != null and scene.current.wing_id == key


## Co-op is one continuous session: when the host ends the run, the whole crew
## goes back to the host's lobby together, still connected.
func test_coop_back_to_lobby() -> void:
	print("Co-op: back to the lobby together")
	var net := root.get_node("Net")
	net.roster = {1: "Host", 55: "Ana", 77: "Bo"}
	net.looks = {}
	net.lobby = {1: {"ready": true, "pose": 3}, 55: {"ready": true, "pose": 1}, 77: {"ready": true, "pose": 2}}
	net.in_game = true
	net._to_lobby()
	check(not net.in_game and net.roster.size() == 3 and net.lobby.values().all(func(l): return not l.ready) and net.lobby_of(1).pose == 3,
		"the run ends for everyone: the crew is still together, nobody is ready yet, and everyone stands as they did")
	var lobby: Control = null
	for f in 30:
		await process_frame
		if current_scene and current_scene.name == "Lobby":
			lobby = current_scene
			break
	check(lobby != null, "everyone's screen goes to the lobby")
	if lobby:
		var stage: LobbyStage = lobby.stage
		check(stage.intro_done and lobby._side.visible and not lobby.find_child("Welcome", true, false).visible, "straight to the garage front, no opening shot")
		check(lobby._coop_view and lobby.find_child("Ready", true, false).is_visible_in_tree() and not lobby.find_child("Host", true, false).is_visible_in_tree()
			and lobby.find_child("Waiting", true, false).text == "Waiting for everyone to get ready (0/3)", "on the Co-op tab, in the session, waiting for everyone to get ready again")
		check(stage.figures.size() == 3 and stage.figures.keys().all(func(id): return stage.figures[id].position.is_equal_approx(stage.mark(net.lobby_index(id))))
			and stage.figures[1].get_node("Rig").action == net.lobby_action(1), "the crew is already on their marks, in their poses")
		check(not net.back_from_run, "the next visit to the lobby opens as usual")
	unload_current_scene()
	await process_frame

	# The host quits mid-run instead: you're back in your own garage, on the Co-op tab.
	var link := ENetMultiplayerPeer.new()
	link.create_client("127.0.0.1", 65000)  # a session with a host who's about to vanish
	net.multiplayer.multiplayer_peer = link
	net.roster = {1: "Host", 55: "You"}
	net.in_game = true
	net._on_server_disconnected()
	lobby = null
	for f in 30:
		await process_frame
		if current_scene and current_scene.name == "Lobby":
			lobby = current_scene
			break
	check(lobby != null and net.solo_lobby and net.roster.keys() == [net.my_id()], "when the host quits mid-run, you land in your own garage, not the title screen")
	if lobby:
		check(lobby._coop_view and lobby.find_child("Host", true, false).is_visible_in_tree() and lobby._status.text == "The host closed the game.",
			"on the Co-op tab, saying why, ready to host or join the next one")
	unload_current_scene()
	await process_frame
	net.leave(false)
	net.last_message = ""


func test_coop_pregame_lobby() -> void:
	print("Co-op: the pre-game lobby")
	var net := root.get_node("Net")
	var real_profile = net.profile
	net.profile = Profile.new()
	net.wanted_look = {}
	# The host keeps who's ready and how each player stands.
	net.roster = {1: "Host", 55: "Ana", 77: "Bo"}
	net.looks = {}
	net.lobby = {}
	check(net.lobby_of(1) == {"ready": false, "pose": 0} and net.lobby_of(55).pose == 1 and net.lobby_of(77).pose == 2,
		"nobody starts ready, and neighbours stand differently")
	net._assign_lobby(55, {"ready": true})
	net._assign_lobby(77, {"ready": "yes", "pose": 99})
	check(net.lobby_of(55).ready and not net.lobby_of(77).ready and net.lobby_of(77).pose == 99 % net.LOBBY_POSES.size() and not net.all_ready(),
		"the host takes a ready and a pose, ignores junk, and waits for everyone")

	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	var stage: LobbyStage = lobby.stage
	check(lobby.find_child("Welcome", true, false).text == "Welcome to Byte-Right IT!" and stage.camera.position.y > 20.0
		and not lobby._side.visible, "it opens on the sky under the welcome, before any menus")
	check(stage.figures.size() == 3 and stage.figures.keys().all(func(id): return stage.figures[id].position.distance_to(stage.mark(net.lobby_index(id))) > 5.0),
		"each player in the session walks in from the edge of the shot")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	lobby._input(key)
	check(stage.intro_done and stage.camera.transform.is_equal_approx(load("res://scripts/levels/home_base.gd").LOBBY_CAMERA) and lobby._side.visible, "a key skips to the garage front, and the menus show")
	Engine.time_scale = 5.0
	await create_timer(7.0).timeout  # game time: walking in from the edge takes a few seconds
	Engine.time_scale = 1.0
	var host_fig: Node3D = stage.figures[1]
	check(stage.figures.keys().all(func(id): return stage.figures[id].position.is_equal_approx(stage.mark(net.lobby_index(id)))),
		"and stops on their own mark, host first")
	check(host_fig.get_node("Rig").action == "wave" and stage.figures[77].get_node("Rig").action == net.lobby_action(77),
		"then strikes their pose")
	check(net.pose_action("sit") == "sit_floor" and net.pose_action("nonsense") == "idle" and net.LOBBY_POSES.all(func(p): return net.pose_action(p) in CharacterRig.ACTIONS),
		"every pose plays something the rig can draw (idle until Graphics draws it)")
	check(stage.figures[55].get_node("Tag").text == "Ana\nReady" and host_fig.get_node("Tag").text == "Host", "a name over each head, and who's ready")
	var open_picker: Button = lobby.find_child("NavCustomize", true, false)
	check(not lobby.picker.is_visible_in_tree() and open_picker.text == "Customize", "the picker is folded away behind Customize on the nav bar, so the crew stays in view")
	open_picker.button_pressed = true
	check(lobby.picker.is_visible_in_tree(), "and opens on a click")
	check(lobby.find_child("Waiting", true, false).text == "Waiting for everyone to get ready (1/3)" and lobby.find_child("Host", true, false).is_visible_in_tree() == false,
		"the menu counts who's ready, and hosting or joining is done")
	lobby.find_child("ChangePose", true, false).pressed.emit()
	check(net.lobby_of(1).pose == 1 and host_fig.get_meta("pose") == net.LOBBY_POSES[1] and host_fig.get_node("Rig").action == net.lobby_action(1),
		"Change pose changes how you stand, straight away")
	var ready: Button = lobby.find_child("Ready", true, false)
	ready.button_pressed = true
	check(net.lobby_of(1).ready and host_fig.get_node("Tag").text == "Host\nReady", "Ready marks you ready for everyone")
	net._assign_lobby(77, {"ready": true})
	check(net.all_ready() and lobby._all_ready_for == 0.0, "once everyone is, the game can start (the host starts it when online)")
	net._on_peer_disconnected(55)
	await process_frame
	check(not stage.figures.has(55) and not net.lobby.has(55) and stage.figures.size() == 2, "a player who leaves goes from the apron")
	ready.button_pressed = false
	check(not net.lobby_of(1).ready and not net.all_ready(), "and you can take your ready back")
	lobby.queue_free()
	await process_frame
	net.roster = {}
	net.looks = {}
	net.lobby = {}

	# Solo gets the same opening: just you, no hosting or joining.
	net.begin_solo_lobby()
	lobby = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	lobby.stage.finish_intro()
	check(lobby.stage.figures.keys() == [1] and not lobby.find_child("Host", true, false).is_visible_in_tree() and lobby.find_child("Ready", true, false).is_visible_in_tree()
		and lobby.find_child("Waiting", true, false).text == "", "solo opens on the garage too, with just you walking in and a Ready button")
	lobby.find_child("Ready", true, false).button_pressed = true
	lobby._process(1.0)
	check(net.all_ready() and lobby._all_ready_for == 1.0, "and Ready starts the game a moment later")
	lobby.find_child("Ready", true, false).button_pressed = false
	# Joining a friend: you walk off out of your own garage, the shot cuts, and the
	# friend's crew, you among them, walk on into theirs.
	stage = lobby.stage
	Engine.time_scale = 5.0
	await create_timer(5.0).timeout  # onto your mark first
	var mine: Node3D = stage.figures[1]
	stage.hand_off()
	net.roster = {1: "Friend", 42: "You"}  # their session turns up straight away
	stage.sync_crew(net)
	check(stage.handing_off and stage.figures.is_empty() and stage.is_leaving() and mine.get_node("Rig").action == "idle",
		"joining a friend, you turn and walk off out of your own garage")
	await create_timer(0.3).timeout
	check(stage.figures.is_empty(), "the friend's crew waits until you're gone")
	for f in 600:
		if not stage.handing_off:
			break
		await process_frame
	Engine.time_scale = 1.0
	check(not is_instance_valid(mine) and stage.figures.keys() == [1, 42] and stage.modulate == Color.WHITE
		and stage.figures[42].position.distance_to(stage.mark(1)) > 5.0, "then the shot cuts and the crew walks on into theirs, you with them")
	net.roster = {1: "Friend"}
	stage.sync_crew(net)
	check(stage.figures.keys() == [1] and stage.is_leaving(), "someone who leaves walks back off rather than vanishing")
	# Joining from your own garage for real, and the host can't be reached.
	net.begin_solo_lobby()
	for f in 600:
		if not stage.is_leaving():
			break
		await process_frame
	lobby._refresh()
	lobby._address.text = "127.0.0.1"
	lobby._on_join()
	check(stage.handing_off and not net.solo_lobby and net.is_online(), "Join walks you out of your own garage while it connects")
	net._on_connection_failed()
	check(net.solo_lobby and net.roster.keys() == [net.my_id()] and lobby._status.text.begins_with("Couldn't reach the host"),
		"a join that fails says so and puts you back in your own garage")
	Engine.time_scale = 5.0
	for f in 900:
		if not stage.handing_off:
			break
		await process_frame
	Engine.time_scale = 1.0
	check(stage.figures.keys() == [net.my_id()], "and you walk back in")
	lobby.queue_free()
	await process_frame
	net.leave(false)
	check(not net.solo_lobby and net.roster.is_empty() and net.lobby.is_empty(), "leaving clears it")
	net.profile = real_profile


## The title screen's Start goes into the garage, single-player. Its nav bar
## switches to co-op and back, opens Levels and Customize, and goes Back.
func test_front_end() -> void:
	print("Start, the garage's nav bar and Levels")
	var net := root.get_node("Net")
	var real_profile = net.profile
	net.profile = Profile.new()
	var menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	var labels: Array = menu.find_children("*", "Button", true, false).map(func(b): return b.text)
	check(labels == ["Start", "Settings", "Quit"], "the title screen is just Start, Settings and Quit (%s)" % ", ".join(labels))
	menu.queue_free()
	await process_frame

	net.begin_solo_lobby()  # what Start does, before it goes to the lobby
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	var nav: Control = lobby.find_child("Nav", true, false)
	check(not nav.visible, "the nav bar waits for the opening")
	lobby.stage.finish_intro()
	var names: Array = nav.find_children("*", "Button", true, false).map(func(b): return b.text)
	check(nav.visible and names == ["Back", "Single-player", "Co-op", "Levels", "Customize"], "then a bar along the bottom: %s" % ", ".join(names))
	var solo: Button = lobby.find_child("NavSolo", true, false)
	var coop: Button = lobby.find_child("NavCoop", true, false)
	check(solo.button_pressed and not coop.button_pressed and lobby.find_child("Ready", true, false).is_visible_in_tree()
		and not lobby.find_child("Host", true, false).is_visible_in_tree() and lobby.stage.figures.keys() == [net.my_id()],
		"Start lands single-player: just you in the garage, with Ready")
	lobby.find_child("Ready", true, false).button_pressed = true
	coop.button_pressed = true
	coop.pressed.emit()
	await process_frame
	check(net.solo_lobby and coop.button_pressed and not solo.button_pressed and lobby.find_child("Host", true, false).is_visible_in_tree()
		and lobby.find_child("Join", true, false).is_visible_in_tree() and lobby._coop_title.is_visible_in_tree()
		and not lobby.find_child("Ready", true, false).is_visible_in_tree() and lobby.stage.figures.keys() == [net.my_id()],
		"Co-op turns the same garage into hosting or joining, and you stay on your mark")
	lobby._process(5.0)
	check(not net.lobby_of(net.my_id()).ready and lobby._all_ready_for == 0.0, "single-player's Ready doesn't start a game from the co-op tab")
	check(lobby.find_child("NavLevels", true, false).disabled, "Levels waits until you host: in co-op the host picks the floor")
	check(net.host(18300 + randi() % 500) == OK, "(hosting on a spare port)")
	lobby._refresh()
	check(net.is_online() and lobby.stage.figures.keys() == [net.my_id()] and lobby.find_child("Ready", true, false).is_visible_in_tree()
		and not lobby.find_child("NavLevels", true, false).disabled, "hosting, you're still on your mark, with Ready and Levels")
	lobby.pick_level("level_3")
	check(lobby.start_level == "level_3" and lobby.find_child("FloorPicked", true, false).text.begins_with("Starting on ")
		and lobby.find_child("FloorPicked", true, false).text.ends_with(" once everyone's ready."), "the host's pick is where everyone starts, once they're ready")
	solo.button_pressed = true
	solo.pressed.emit()
	await process_frame
	check(net.solo_lobby and not net.is_online() and lobby.stage.figures.keys() == [net.my_id()] and lobby.find_child("Ready", true, false).is_visible_in_tree()
		and not lobby._coop_title.is_visible_in_tree() and not lobby.find_child("NavLevels", true, false).disabled and lobby.start_level == "world",
		"and Single-player closes the session and brings it back to just you")
	# Changing your mind mid-join: back to your own garage once the cut is done.
	coop.button_pressed = true
	coop.pressed.emit()
	lobby._address.text = "127.0.0.1"
	lobby._on_join()
	check(lobby._left_garage and lobby.stage.handing_off, "Join walks you out of your garage")
	solo.button_pressed = true
	solo.pressed.emit()
	check(net.solo_lobby and not net.is_online() and not lobby._left_garage, "Single-player mid-join drops the connection")
	await _until(func(): return not lobby.stage.handing_off, 10.0)
	check(lobby.stage.figures.keys() == [net.my_id()] and lobby.find_child("Ready", true, false).is_visible_in_tree(), "and you walk back into your own garage")

	check(lobby.find_child("NavLevels", true, false).pressed.get_connections().size() == 1, "Levels on the nav bar opens the Levels screen")
	lobby.queue_free()
	await process_frame
	net.leave(false)
	net.profile = real_profile


func test_coop_lobby_names() -> void:
	print("Co-op: changing your name in the lobby")
	var net := root.get_node("Net")
	var real_profile = net.profile
	var real_name: String = net.player_name
	net.profile = Profile.new()
	net.roster = {1: "Host", 55: "Bo", 77: "Ana"}
	check(net._unique_name("Bo", 77) == "Bo 2" and net._unique_name("Ana", 77) == "Ana" and net._unique_name("Cy", 77) == "Cy",
		"a name someone else has gets a number, and keeping your own doesn't")
	net._assign_name(77, "  Bo  ")
	check(net.roster[77] == "Bo 2" and net.roster[55] == "Bo", "the host renames a joiner and keeps names apart")
	net.roster = {}

	net.begin_solo_lobby()
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	lobby.stage.finish_intro()
	var field: LineEdit = lobby.picker._name
	check(field.editable, "the name field still takes typing once you're in the lobby")
	field.text = "Wren"
	field.text_changed.emit("Wren")
	await process_frame
	check(net.roster[net.my_id()] == "Wren" and lobby.stage.figures[net.my_id()].get_node("Tag").text.begins_with("Wren"),
		"and the new name goes over your head straight away")
	lobby.queue_free()
	await process_frame
	net.leave(false)
	net.in_game = true
	net.roster = {1: "Wren"}
	net.set_player_name("Late")
	check(net.roster[1] == "Wren", "once the game has started, names stay put")
	net.in_game = false
	net.roster = {}
	net.player_name = real_name
	net.profile = real_profile


func test_coop_patience() -> void:
	print("Co-op: a host frozen loading the building keeps its joiners")
	var net := root.get_node("Net")
	# (Only the loading patience is checked: the lobby's 3 s minimum drops a joiner
	# only once enough resends have piled up, so whether a 4 s freeze does is luck.)
	for patience in [net.PATIENCE_LOADING]:
		_next_port += 1
		var host := ENetMultiplayerPeer.new()
		host.create_server(_next_port, 6)
		var client := ENetMultiplayerPeer.new()
		client.create_client("127.0.0.1", _next_port)
		for i in 400:
			host.poll()
			client.poll()
			OS.delay_msec(2)
			if client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				break
		# Messages back and forth, so the client knows how quick the host answers.
		client.set_target_peer(1)
		client.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		for i in 60:
			client.put_packet(PackedByteArray([1]))
			for k in 3:
				host.poll()
				client.poll()
				OS.delay_msec(2)
			while host.get_available_packet_count() > 0:
				host.get_packet()
		net.patient(client.get_peer(1), patience)
		client.put_packet(PackedByteArray([2]))
		# The host freezes for 4 s (loading the building); the client carries on.
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 4000 and client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			client.poll()
			OS.delay_msec(20)
		check(client.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "while the building loads, a joiner waits out a host frozen for 4 s")
		client.close()
		host.close()


func test_coop_scripts() -> void:
	print("Co-op: deck scripts")
	_game().new_run(31)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	var terms: Array = levels.map(func(l): return l.find_children("*", "", true, false).filter(func(n): return n is Terminal)[0])
	await _frames(2)
	var rts: Array = terms.map(func(t): return t.get_meta("script_runtime") if t.has_meta("script_runtime") else null)
	check(rts.all(func(r): return r is NetScript), "in co-op every terminal's script is shared")
	var js := ScriptRuntime.for_language("javascript")
	check(rts[1].language() == "javascript" and (not js.has_method("placeholder") or rts[1].placeholder() == js.placeholder()), "and the runner still knows its language")
	# A route that counts what reaches each machine's copy of the building.
	var tallies := [0, 0]
	for i in 2:
		var api := FacilityAPI.new()
		api.route("POST", "/tally", func(_params, _req):
			tallies[i] += 1
			return {"status": 200, "body": {"ok": true}})
		terms[i].api = api
	var code := "console.log('hi');\nawait sleep(500);\nawait api.post('/tally', { n: 1 });\nconsole.log('done');"
	var host_rt: NetScript = rts[0]
	var client_rt: NetScript = rts[1]
	check(client_rt.compile(code).ok, "a client's runner checks the script itself")
	client_rt.start(null)
	await _frames(10)
	check(levels[0].sync.scripts.is_running(terms[0]) and host_rt.is_running() and client_rt.is_running(), "Run on a client runs the script on the host, and both runners show it running")
	check(host_rt.history == [["hi", "log"]] and client_rt.history == [["hi", "log"]], "what it prints shows on every machine")
	check(terms.all(func(t): return t.get_meta("script_code", "") == code), "and the running script is the terminal's saved script everywhere")
	for f in 300:
		await physics_frame
		if not client_rt.is_running():
			break
	await _frames(5)
	check(host_rt.state == ScriptRuntime.State.DONE and client_rt.state == ScriptRuntime.State.DONE and client_rt.history.back() == ["done", "log"],
		"both see it finish")
	check(tallies == [1, 1], "its POST changed the host's building and was replayed on the client's copy (%s)" % [tallies])
	check(client_rt.clock() >= 0.5, "with the host's run time (%.2f s)" % client_rt.clock())
	# Anyone can stop it.
	check(host_rt.compile("while (true) {\n  await sleep(100);\n}").ok, "the host's runner checks a loop")
	host_rt.start(null)
	await _frames(10)
	check(client_rt.is_running(), "a loop the host started runs on the client's screen too")
	client_rt.stop()
	await _frames(10)
	check(not levels[0].sync.scripts.is_running(terms[0]) and host_rt.state == ScriptRuntime.State.STOPPED and client_rt.state == ScriptRuntime.State.STOPPED and client_rt.error.is_empty(),
		"and the client's Stop stops it for everyone")
	# The runner on a client drives the host's run.
	var ed := ScriptEditorUI.new()
	root.add_child(ed)
	ed.open(client_rt, {"code": "console.log('from the runner');"})
	ed.run()
	await _frames(10)
	check(ed.log_text().contains("from the runner") and host_rt.history == [["from the runner", "log"]], "a client's script runner runs on the host and shows its log")
	ed.close()
	ed.queue_free()
	# A teammate who opens the runner mid-run sees the log so far.
	check(client_rt.compile("console.log('first');\nwhile (true) {\n  await sleep(100);\n}").ok, "a client checks a watchdog loop")
	client_rt.start(null)
	await _frames(10)
	var late := ScriptEditorUI.new()
	root.add_child(late)
	late.open(host_rt, {})
	check(late.log_text().begins_with("--- running ---") and late.log_text().contains("first"), "a runner opened mid-run shows the run so far")
	late.stop()
	await _frames(10)
	check(not client_rt.is_running() and late.log_text().contains("--- stopped"), "and its Stop ends it for everyone")
	late.close()
	late.queue_free()
	await _coop_close(worlds)


## Named achievements: a notice when earned, and a list in the lobby.
func test_coop_achievements() -> void:
	print("Co-op: achievements")
	var net := root.get_node("Net")
	var real_profile = net.profile
	Cosmetics.reset()
	var ids := Achievements.LIST.map(func(a): return a.id)
	# A secret is hidden until it's found, so it needs no hint (floor 10's unlocks nothing).
	check(ids.all(func(id): return ids.count(id) == 1 and (not Cosmetics.unlocked_by(id).is_empty() or Achievements.hint(id) != "" or Achievements.is_secret(id))),
		"every achievement is one of the unlock ids (or says how to earn it itself, or is a secret), each listed once")
	check(Achievements.name_of("achievement:floor_18") == "Filed under F", "floor 18's is called what Augustine approved")
	# A secret may carry a line too (floor 14's Leap of Faith): it shows only once found (shown_to).
	check(ids.all(func(id): return Achievements.is_secret(id) or Achievements.hint(id) != ""), "every achievement but a secret says how to earn it")
	net.profile = Profile.new()
	net.profile.earned = ["achievement:floor_18", "secret:roster_thu"]
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	var tabs: TabContainer = lobby.find_child("Customize", true, false)
	var page: Control = lobby.find_child("Achievements", true, false)
	var title := func(id: String) -> String:
		var row := page.find_child("Achievement_" + id, true, false)
		return row.get_node("Name").text if row else ""
	check(tabs.get_tab_title(3) == "Achievements" and title.call("floor_18") == "Filed under F", "the lobby lists what you've earned")
	var g := page.find_child("Achievement_floor_g", true, false)
	check(title.call("floor_g") == Achievements.name_of("achievement:floor_g") + " (locked)" and g.get_node("Hint").text == "Finish the ground floor.",
		"and what you haven't, with how to earn it")
	check(title.call("roster_thu") == Achievements.name_of("secret:roster_thu") and title.call("ending_news") == "" and title.call("mercer_vent_tape") == "",
		"a found secret shows; the others stay hidden")
	lobby.queue_free()
	await process_frame
	# Earning one says its name, then what it unlocks.
	net.profile = Profile.new()
	_game().new_run(21)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	levels[0].sync.unlock_for([1], "achievement:floor_18")
	check(levels[0].hud._notice.text == Achievements.NOTICE % "Filed under F" + "\nUnlocked: Archive box label\nUnlocked: Blueprint", "earning an achievement shows its name, then the sticker it unlocks")
	levels[0].hud._notice.text = ""
	levels[0].sync.unlock_for([1], "achievement:floor_18")
	check(levels[0].hud._notice.text == "", "and only the first time")
	await _coop_close(worlds)
	net.profile = real_profile


func test_coop_unlocks() -> void:
	print("Co-op: unlockable items")
	var net := root.get_node("Net")
	var real_profile = net.profile
	net.profile = Profile.new()
	net.wanted_look = {}
	Cosmetics.reset()
	# Augustine's first ten (plan/approvals/unlocks.md): key, source, name, hint ("" = secret).
	var approved := [
		["notebook/easy_sql", "achievement:book_easy_sql", "Easy SQL cover", "Pick up the crew's first book."],
		["face/reading_glasses", "achievement:easy_sql_half", "Reading glasses", "Finish half of Easy SQL."],
		["top/byte_right_polo", "achievement:easy_sql_done", "Byte-Right polo", "Finish every chapter of Easy SQL."],
		["feet/high_tops", "achievement:first_block", "High-tops", "Block a hit in a real fight."],
		["head/hard_hat", "achievement:floor_g", "Hard hat", "Finish the ground floor."],
		["terminal/amber", "achievement:floor_14", "Amber", "Finish floor 14."],
		["jacket/security", "achievement:floor_22", "Security jacket", "Finish floor 22."],
		["head/mercer_cap", "secret:mercer_vent_tape", "Mercer's cap", ""],
		["walkie/gold", "secret:roster_thu", "Gold", ""],
		["jacket/press", "secret:ending_news", "Press jacket", ""],
		# Floor 18's two (plan/approvals/l3-text.md, 2026-10-21 11:27Z).
		["sticker/archive_label", "achievement:floor_18", "Archive box label", "Finish floor 18."],
		["clip/mercer_floppy", "secret:mercer_floppy_1", "Mercer's floppy", ""],
		# Floor B2's night shift (plan/approvals/l7-text.md, 2026-11-06; names DRAFT).
		["terminal/microfiche", "achievement:b2_ines_only", "Microfiche", "Leave floor B2 with Ines, and only Ines."],
		["terminal/greenbar", "achievement:b2_tomas_only", "Greenbar", "Leave floor B2 with Tomas, and only Tomas."],
		["terminal/night_shift", "achievement:b2_both_saved", "Night shift", "Leave floor B2 with Ines and Tomas both."],
		["notebook/haunted_past", "achievement:b2_both_lost", "Haunted Past", "Leave floor B2 without Ines or Tomas."],
	]
	var rows_ok := approved.all(func(r):
		var it := Cosmetics.info(r[0].get_slice("/", 0), r[0].get_slice("/", 1))
		return it.get("unlock") == r[1] and it.get("name") == r[2] and str(it.get("hint", "")) == r[3] and Cosmetics.is_secret(it) == (r[3] == ""))
	check(rows_ok, "the approved items are in the catalogue with their sources, names and hints; secrets have no hint")
	check(approved.all(func(r): return not net.profile.has_item(r[0])), "nobody starts with them, the hard hat included")
	# The notebook's sticker and clip go on any cover.
	var fresh := Cosmetics.default_loadout(0)
	check(fresh.sticker.item == "none" and fresh.clip.item == "none", "the notebook starts with no sticker and no clip")
	var owner := Profile.new()
	owner.earned = ["achievement:book_easy_sql", "achievement:floor_18", "secret:mercer_floppy_1"]
	var dressed := Cosmetics.clean(Cosmetics.trim({"notebook": {"item": "easy_sql"}, "sticker": {"item": "archive_label"}, "clip": {"item": "mercer_floppy"}}, owner), 0)
	check(dressed.notebook.item == "easy_sql" and dressed.sticker.item == "archive_label" and dressed.clip.item == "mercer_floppy",
		"the box label and the floppy go on the Easy SQL cover together")
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	var sticker_row: Control = lobby.find_child("Item_sticker", true, false).get_parent()
	check(sticker_row.visible == ("archive_label" in CharacterLooks.TOOL_ITEMS.get("sticker", [])), "the Sticker row shows once Graphics can draw a sticker")
	var texts := func(on: Control, slot: String) -> Array:
		var l: OptionButton = on.find_child("Item_" + slot, true, false)
		return range(l.item_count).map(func(i): return l.get_item_text(i))
	var hats: OptionButton = lobby.find_child("Item_head", true, false)
	var hat: int = texts.call(lobby, "head").find("Hard hat (locked)")
	check(hat >= 0 and hats.is_item_disabled(hat) and hats.get_item_tooltip(hat) == "Finish the ground floor.", "a locked item shows its hint in the lobby")
	check(texts.call(lobby, "terminal").has("Amber (locked)") and not texts.call(lobby, "walkie").has("Gold") and not texts.call(lobby, "head").any(func(t): return t.begins_with("Mercer")),
		"secret items don't show at all")
	lobby.queue_free()

	# In a level, the host unlocks for everyone there.
	_game().new_run(13)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	levels[1].sync.unlock("achievement:floor_g")
	await _frames(10)
	check(not net.profile.has_item("head/hard_hat"), "a client can't hand out unlocks")
	levels[0].sync.unlock("achievement:floor_g")
	var host_profile: Profile = net.profile
	net.profile = Profile.new()  # the test's machines share one Net, so give the client its own save
	await _frames(10)
	check(host_profile.has_item("head/hard_hat") and net.profile.has_item("head/hard_hat"), "finishing the ground floor unlocks the hard hat for every player")
	check(levels[0].hud._notice.text == (Achievements.NOTICE % Achievements.name_of("achievement:floor_g") + "\nUnlocked: Hard hat\nUnlocked: Deep blue") and levels[1].hud._notice.text == (Achievements.NOTICE % Achievements.name_of("achievement:floor_g") + "\nUnlocked: Hard hat\nUnlocked: Deep blue"), "and each of them is told")
	levels[0].hud._notice.text = ""
	levels[0].sync.unlock("achievement:floor_g")
	await _frames(5)
	check(levels[0].hud._notice.text == "", "earning it again says nothing")
	# What one player does themselves unlocks for them alone.
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	host_profile = Profile.new()
	net.profile = host_profile
	levels[0].hud._notice.text = ""
	levels[1].hud._notice.text = ""
	levels[1].sync.unlock_for([client_id], "achievement:easy_sql_half")
	levels[0].sync.unlock_for([client_id], "achievement:easy_sql_half")
	var client_profile := Profile.new()
	net.profile = client_profile
	await _frames(5)
	check(client_profile.has_item("face/reading_glasses") and levels[1].hud._notice.text == (Achievements.NOTICE % Achievements.name_of("achievement:easy_sql_half") + "\nUnlocked: Reading glasses"),
		"the client who finished half the book unlocks the reading glasses")
	check(not host_profile.has_item("face/reading_glasses") and levels[0].hud._notice.text == "", "and the host, who didn't, doesn't")
	net.profile = host_profile
	levels[1].hud._notice.text = ""
	levels[0].sync.unlock_for([1], "achievement:first_block")
	net.profile = Profile.new()
	await _frames(5)
	check(host_profile.has_item("feet/high_tops") and levels[0].hud._notice.text == (Achievements.NOTICE % Achievements.name_of("achievement:first_block") + "\nUnlocked: High-tops")
		and not net.profile.has_item("feet/high_tops") and levels[1].hud._notice.text == "", "the host's own block unlocks the high-tops for the host alone")
	Cosmetics.catalogue.append({"slot": "walkie", "item": "undrawn_x", "name": "Test undrawn", "unlock": "achievement:test_undrawn"})
	levels[1].hud._notice.text = ""
	levels[0].sync.unlock_for([client_id], "achievement:test_undrawn")
	net.profile = Profile.new()
	await _frames(5)
	check(net.profile.has_item("walkie/undrawn_x") and levels[1].hud._notice.text == "",
		"an item Graphics can't draw yet is owned quietly, ready for when it can")
	Cosmetics.reset()
	await _coop_close(worlds)
	# Picking a skin that comes in a color uses it.
	net.profile = Profile.new()
	net.profile.earned = ["achievement:floor_14"]
	lobby = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	var screens: OptionButton = lobby.find_child("Item_terminal", true, false)
	var amber: int = texts.call(lobby, "terminal").find("Amber")
	screens.select(amber)
	screens.item_selected.emit(amber)
	await process_frame
	check(lobby.my_look().terminal.item == "amber" and net.terminal_color(1) == CharacterLooks.FIXED_COLORS["terminal/amber"]
		and not lobby.find_child("Color_terminal", true, false).visible, "picking the amber terminal makes the screen amber, a finish with no color to pick")
	var caps: OptionButton = lobby.find_child("Item_head", true, false)
	net.profile.earned.append("secret:mercer_vent_tape")
	lobby.queue_free()
	lobby = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await process_frame
	caps = lobby.find_child("Item_head", true, false)
	var cap: int = texts.call(lobby, "head").find("Mercer's cap")
	caps.select(cap)
	caps.item_selected.emit(cap)
	await process_frame
	check(lobby.my_look().head == {"item": "mercer_cap", "color": CharacterLooks.ITEM_COLORS["head/mercer_cap"]} and lobby.find_child("Color_head", true, false).visible,
		"a found secret shows up in the lobby, starting in its own color")
	lobby.queue_free()
	net.looks = {}
	net.wanted_look = {}
	net.profile = real_profile
	_game().new_run(6)


func test_coop_sitting() -> void:
	print("Co-op: teammates see you sit")
	_game().new_run(12)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)  # about something else: no huddle cuts in
	var c_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	var sitter: Player = levels[1].player
	var seen: PlayerPuppet = levels[0].players.puppet(c_id)
	await _frames(20)
	# A chair right where they stand, its seat 0.45 m up.
	var top := sitter.global_position + Vector3(0, 0.45, 0)
	var chair := Seat.create_at(levels[1], top, sitter.rotation.y)
	check(sitter.sit(chair), "the client sits on a chair")
	await _frames(40)
	var hip: Vector3 = seen.rig.joints["r_hip"].global_position
	check(seen.sitting == PlayerPuppet.Sit.CHAIR and seen.rig.action == "sit", "the host sees them sitting on it")
	check(absf(hip.y - (top.y + PlayerPuppet.SEAT_THIGH)) < 0.08, "with their hips on the seat, not floating above it (%.2f m off)" % (hip.y - top.y - PlayerPuppet.SEAT_THIGH))
	var body: Node3D = seen.find_child("Body", false, false)
	var faced := body.global_rotation.y
	sitter.rotation.y += 1.0  # looks round to their left
	await _frames(40)
	check(absf(angle_difference(faced, body.global_rotation.y)) < 0.05 and absf(seen.rig.twist - 1.0) < 0.1,
		"looking round on a chair, a teammate turns their chest, not their legs (legs %.2f, twist %.2f)" % [angle_difference(faced, body.global_rotation.y), seen.rig.twist])
	sitter.rotation.y -= 1.0
	sitter.stand_up(true)
	await _frames(20)
	check(seen.sitting == PlayerPuppet.Sit.NONE and seen.rig.action == "idle" and seen.find_child("Body", false, false).position.y == 0.0, "and back on their feet when they stand up")
	check(seen.rig.twist == 0.0 and body.rotation.y == 0.0, "facing all one way again")
	check(sitter.sit(null), "the client sits on the floor")
	await _frames(20)
	check(seen.sitting == PlayerPuppet.Sit.FLOOR and seen.find_child("Body", false, false).position.y == 0.0
		and seen.rig.action == "sit_floor", "the host sees them sitting on the floor where they are")
	sitter.stand_up(true)
	chair.queue_free()
	await _coop_close(worlds)


func test_coop_world() -> void:
	print("Co-op: the World with a host and a client")
	_game().new_run(9)
	var worlds := await _coop_worlds(1)
	var machines := await _coop_load(worlds, "res://scenes/world.tscn")
	_lower_chapters_read(machines)  # about something else: no huddle cuts in
	var host = machines[0]
	var client = machines[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	check(machines.all(func(w): return w.sync._begun and w.current != null and w.current.wing_id == "level_0" and w.current.active), "both machines start the World in the lobby wing")
	check(machines.all(func(w): return w.players.count() == 2), "both see two players in the World")
	var lobby_h = host.current
	var lobby_c = client.current
	check(lobby_c.players == client.players and lobby_c.sync != client.sync, "a wing shares the World's players but has its own events")

	lobby_c.van_seats[0].buckle.interact(client.player)
	await _frames(10)
	check(lobby_h.ready_players.size() == 1 and not lobby_h._intro_started, "a client's van door, pressed inside a wing, reaches the host")
	lobby_h.van_seats[1].buckle.interact(host.player)
	await _frames(10)
	check(lobby_h._intro_started and lobby_c._intro_started, "once both are ready, everyone climbs out together")

	lobby_h.sync.event("_leave_lobby")
	await _frames(10)
	check(host.wings.has("level_1") and client.wings.has("level_1"), "the next wing loads on every machine")
	var sra_h = host.wings["level_1"]
	var sra_c = client.wings["level_1"]
	var dump := "SELECT * FROM doors ORDER BY id"
	check(_table(sra_h, dump) == _table(sra_c, dump), "both machines built the same building from the run seed")
	for f in 1800:  # the PA tape and Rourke's cover, then he walks to the hall shutter
		await physics_frame
		if lobby_h.sync._gates.has("rourke_at_shutter"):
			break
	lobby_h.sync.event("_on_reach_server_room", [null])
	for f in 900:  # Rourke opens the elevator bank's door and says his line
		await physics_frame
		if lobby_h.sync._gates.has("rourke_holds_door") and lobby_c.sync._gates.has("rourke_holds_door"):
			break
	# Both walk past him into the elevator bank; once the door shuts, the car opens.
	var G = _ground_floor()
	var past_door := Vector3(G.LIFT_HALL.position.x + 4.0, 0.2, G.HALL_Z)  # clear of its swing
	host.player.global_position = lobby_h.to_global(past_door + Vector3(0, 0, -1.5))
	client.player.global_position = lobby_c.to_global(past_door + Vector3(0, 0, 1.5))
	for f in 1200:
		await physics_frame
		if lobby_h.elevator.open_amount > 0.99 and lobby_c.elevator.open_amount > 0.99 and lobby_h.sync._gates.has("rourke_in_lift"):
			break
	check(lobby_c.elevator.open_amount > 0.99 and not lobby_c.exit_door.is_open, "the door shuts behind the crew and the elevator opens on every machine")
	host.player.global_position = lobby_h.elevator.to_global(Vector3(-0.6, 0.2, 1.0))
	client.player.global_position = lobby_c.elevator.to_global(Vector3(0.0, 0.2, 0.7))
	await _frames(20)
	lobby_c.elevator.button.interact(client.player)
	for f in 900:
		await physics_frame
		if host.current == sra_h and client.current == sra_c:
			break
	await _frames(10)
	check(host.current == sra_h and client.current == sra_c and sra_c.active, "play moves into Server Room A on every machine")

	sra_h.rourke.global_position = sra_h.to_global(Vector3(-3, 0, 5))
	await _frames(20)
	check(sra_c.rourke.global_position.distance_to(sra_h.rourke.global_position) < 1.0, "clients see the wing's Rourke where the host has him")
	sra_h.sync.event("_on_asked")
	await _frames(10)
	sra_c.terminal_ui.terminal = sra_c.terminal
	sra_c.terminal_ui.run("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'SRA-EXIT'")
	await _frames(10)
	check(sra_h.doors["SRA-EXIT"].is_open and sra_c.doors["SRA-EXIT"].is_open, "a client's query in a wing opens the door for everyone")
	check(_table(sra_h, dump) == _table(sra_c, dump), "the shared database still matches")
	check(host.players.puppet(client_id) != null, "the client is still in the game")
	await _coop_close(worlds)


## Augustine's co-op playtest: the host followed Rourke to the desk first, and the
## story stopped. Walking in one at a time must still count everyone, and Rourke
## must not be shut out by the front doors.
func test_coop_lobby_walk_in() -> void:
	print("Co-op: walking into the lobby one at a time")
	_game().new_run(9)
	var worlds := await _coop_worlds(1)
	var m := await _coop_load(worlds, "res://scenes/world.tscn")
	_lower_chapters_read(m)  # about something else: no huddle cuts in
	var h = m[0].current
	var c = m[1].current
	h.van_seats[0].buckle.interact(m[0].player)
	c.van_seats[1].buckle.interact(m[1].player)
	for f in 2400:
		await physics_frame
		if h.player.input_locked == false and h._intro_started and h.get_tree() and f > 600:
			break
	for p in [m[0].player, m[1].player]:
		p.global_position = h.to_global(Vector3(0, 0.1, 11.5))
	for f in 2400:
		await physics_frame
		if h.rourke.state == Rourke.State.WALK and c.sync._gates.has("approach"):
			break  # he's said hello on the steps and is heading in
	m[0].player.global_position = h.to_global(Vector3(0, 0.1, 4.5))
	await _frames(20)
	m[0].player.global_position = h.to_global(Vector3(0, 0.1, 1.8))
	await _frames(20)
	m[1].player.global_position = h.to_global(Vector3(1, 0.1, 4.5))
	await _frames(20)
	m[1].player.global_position = h.to_global(Vector3(1, 0.1, 1.8))
	check(c.visitor_log.enabled, "the visitor log can be signed as soon as the crew is in, without waiting on Rourke")
	for f in 3000:
		await physics_frame
		if c.sync._gates.has("inside"):
			break
	check(h.sync._gates.has("inside") and c.sync._gates.has("inside"), "a crew walking in one at a time all counts as inside")
	check(c.hud.current_todo() == "Sign the visitor log and take a visitor badge", "once you're in, the next step goes up at once")
	# Augustine's group playtest: one of the crew stepped back outside before the
	# doors shut, and was locked out for good.
	m[1].player.global_position = h.to_global(Vector3(1, 0.1, 9.5))
	for f in 3000:
		await physics_frame
		if h.sync._gates.has("rourke_at_desk"):
			break
	await _frames(60)
	var locked := func(l): return int(l.db.run_silent("SELECT locked FROM doors WHERE id = 'LOBBY-FRONT'")[0]["locked"]) == 1
	check(h.sync._gates.has("rourke_at_desk") and not locked.call(h) and not locked.call(c), "Rourke's at the desk, but the front doors stay unlocked while one of the crew is outside")
	m[1].player.global_position = h.to_global(Vector3(1, 0.1, 1.8))
	for f in 600:
		await physics_frame
		if c.sync._gates.has("crew_in_lobby"):
			break
	check(locked.call(h) and locked.call(c), "and lock once they're back in")
	check(c.badges.enabled and c.badges.models.filter(func(n): return n.visible).size() == 2, "a visitor badge for each of the crew waits on the counter")
	c.visitor_log.interact(m[1].player)
	c.badges.interact(m[1].player)
	for f in 600:
		await physics_frame
	check(h.visitor_log.taken_by.size() == 1 and c.badges.taken_by.size() == 1 and not c.desk_terminal.enabled, "one player checked in isn't enough: everyone signs and takes a badge")
	var inv: Inventory = m[1].player.inventory
	check(inv.has("visitor_badge") and not inv.hotbar.has("visitor_badge"), "the badge you take is clipped on rather than on the hotbar")
	inv.remove("visitor_badge")  # both machines share one test process (and Game's inventory)
	c.visitor_log.interact(m[1].player)
	await _frames(10)
	check(h.visitor_log.taken_by.size() == 1, "signing twice still counts once")
	h.visitor_log.interact(m[0].player)
	h.badges.interact(m[0].player)
	_crew_reads([h, c])  # the garage flashback before the desk terminal
	for f in 4000:
		await physics_frame
		if c.desk_terminal.enabled:
			break
	check(h.to_local(h.rourke.global_position).z < 3.0, "Rourke makes it through the front doors to the desk")
	check(h.desk_terminal.enabled and c.desk_terminal.enabled, "once everyone is signed in and badged, the story carries on for everyone")
	check(_game().visitor_badge_no == "VIS-02" and h.badges.taken_by.size() == 2, "badges are numbered in the order they're taken: VIS-01, VIS-02")
	check(h.walkies.enabled and c.walkies.enabled and not m[0].player.inventory.has("radio"), "the walkie-talkies are there to take, but nobody has to")
	await _coop_close(worlds)


func test_coop_level_2() -> void:
	print("Co-op: Level 2 with a host and a client")
	_game().new_run(5)
	_game().rourke_fate = "killed"  # just the security section: Rourke turned before it
	var worlds := await _coop_worlds(1)
	var machines := await _coop_load(worlds, "res://scenes/level_2.tscn")
	_books_read(machines)  # about something else: no huddle cuts in
	var host = machines[0]
	var client = machines[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	check(machines.all(func(l): return l.sync._begun and l.players.count() == 2), "both machines start Level 2 with two players")
	host.player.input_locked = true  # the host looks at nothing; the client does the work
	var cui: TerminalUI = client.terminal_ui
	await _until(func(): return _game().case_info("cameras").has("blank"), 30.0)
	cui.open(client.booth, client.player)
	cui.run("GET /cameras")
	await _frames(10)
	check(machines.all(func(l): return not l.cameras_puzzle.solved and l.booth.transcript.any(func(t): return t.contains("\"motion\""))), "a client's GET /cameras prints the cameras on every machine")
	_point_at(cui, "motion", "true")
	await _frames(10)
	check(machines.all(func(l): return l.cameras_puzzle.solved and l.pin_slot == "pike"), "the client points at CAM-2's motion: solved for everyone, and the PIN case is on step 1")
	cui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike%'")
	await _frames(10)
	_point_at(cui, "pin", host.data.pike_pin)
	await _frames(10)
	check(machines.all(func(l): return l.pike_puzzle.solved and not l.loose and l.pin_slot == "last"), "the client points at Pike's PIN: found for everyone, and nothing wakes yet")
	cui.run("SELECT time, badge_id FROM badge_log WHERE door = 'SEC-EXIT' ORDER BY time")
	await _frames(10)
	_point_at(cui, "badge_id", host.data.badge)
	await _frames(10)
	check(machines.all(func(l): return l.last_puzzle.solved and l.loose and l.frozen_cams.has("CAM-2") and l.pin_slot == "lead"), "the night lead's badge freezes CAM-2 for everyone")
	cui.run("SELECT * FROM guards WHERE name LIKE 'Har%' AND shift = 'night'")
	await _frames(10)
	_point_at(cui, "pin", host.data.pin)
	await _frames(20)
	check(machines.all(func(l): return l.har_puzzle.solved), "LIKE + AND, and pointing at the PIN, finds it for everyone")
	cui.close()
	client.player.input_locked = false
	check(client.watcher.global_position.distance_to(host.watcher.global_position) < 0.2, "clients see the Watcher where the host has it")
	client.type_pin("office", host.data.pin, client.player)
	await _frames(10)
	check(machines.all(func(l): return l.office_open and l.doors["SEC-OFFICE"].is_open) and host.watcher.active, "a client's PIN opens the office door on every machine, and it's free")
	host.watcher.holders.append(func(_w): return true)  # hold it still for the rest of the test
	await _frames(2)
	host.watcher.place(host.to_global(Vector3(0, 0, 8)), host.to_global(Vector3(3, 0, 8)))
	await _frames(20)
	check(client.watcher.global_position.distance_to(host.watcher.global_position) < 0.2, "when it moves, clients see it move")

	# Someone on another machine looking at it holds it too.
	client.player.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), client.to_global(Vector3(3, 0.1, 8)))
	client.player.head.rotation = Vector3.ZERO
	await _frames(20)
	var puppet = host.players.puppet(client_id)
	host.watcher.holders.clear()
	host.watcher.active = false
	check(puppet != null and host.watcher.player_sees(puppet), "the host knows a client is looking at it")
	host.watcher.place(host.to_global(Vector3(5.5, 0, 8)), host.to_global(Vector3(3, 0, 8)))
	await physics_frame
	check(not host.watcher.player_sees(puppet), "and that it's behind them when it is")
	host.watcher.holders.append(func(_w): return true)
	host.watcher.place(host.to_global(Vector3(-4, 0, -6)), host.to_global(Vector3(0, 0, 0)))

	client.key_glass.take_hit(client.player)
	await _frames(10)
	check(machines.all(func(l): return not is_instance_valid(l.key_glass)), "a client's strike breaks the glass on every machine")
	for l in machines:  # one process plays every machine: give each its own inventory, as on real machines
		l.player.inventory = Inventory.new()
	var drivers: int = host.players.count()
	client.geo.get_node("Screwdriver").interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.has_screwdriver and l.screwdrivers.models.filter(func(m): return m.visible).size() == drivers - 1), "a client takes one screwdriver, and everyone sees one gone from the row")
	check(client.player.inventory.has("screwdriver") and not host.player.inventory.has("screwdriver"), "and it's in the taker's inventory, not everyone's")
	host.vent_grate.interact(host.player)
	await _frames(10)
	check(machines.all(func(l): return l.vent_grate.enabled), "someone without a screwdriver can't take the grate off")
	client.vent_grate.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return not l.vent_grate.enabled), "the grate comes off on every machine")

	check(machines.all(func(l): return l.stair_door.locked and not l.exit_lift.button.enabled), "the stairs are locked and the lift is dead")
	client.type_pin("exit", host.data.pin, client.player)
	await _frames(10)
	check(machines.all(func(l): return l.pin_entered and not l.door_open), "the stairwell PIN goes through for everyone, and the door still jams")
	client.breakers[host.data.breaker].interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.door_open and l.doors["SEC-EXIT"].is_open), "a client's breaker reset opens SEC-EXIT for everyone")
	await _frames(100)
	for l in machines:
		l.completed.disconnect(l._on_completed)
	check(machines.all(func(l): return not l.stair_door.locked), "with SEC-EXIT open, the stair door unlocks for everyone")
	client.player.global_transform = Transform3D(Basis(), client.to_global(STAIRS))
	await _frames(20)
	check(not client.player.input_locked, "one player on the stairs isn't the whole team")
	client.seal_button.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return not l.doors["SEC-EXIT"].is_open), "a client can lock SEC-EXIT behind the team")
	host.player.input_locked = false
	host.player.global_transform = Transform3D(Basis(), host.to_global(STAIRS + Vector3(-0.6, 0, -0.4)))
	await _frames(20)
	check(machines.all(func(l): return l.player.input_locked), "with everyone on the stairs, the wing ends on every machine")
	await _coop_close(worlds)


func test_facility_api() -> void:
	print("FacilityAPI")
	var api := FacilityAPI.new()
	api.route("GET", "/cameras", func(_p): return {"status": 200, "body": {"cameras": [{"id": "CAM-1", "motion": true}]}})
	api.route("GET", "/cameras/:id", func(p): return {"status": 200, "body": {"id": p[0]}})
	check(FacilityAPI.is_request("GET /cameras") and FacilityAPI.is_request("get /cameras;") and not FacilityAPI.is_request("SELECT * FROM cameras"), "HTTP lines are told apart from SQL")
	var r := api.request("GET /cameras")
	check(r.status == 200 and JSON.parse_string(r.text)["cameras"][0]["motion"] == true, "GET returns JSON")
	check(api.request("get /Cameras/;").status == 200, "method and path are case- and slash-tolerant")
	check(api.request("GET /cameras/CAM-3").body["id"] == "CAM-3", "path parameters are passed through")
	check(api.request("DELETE /cameras").status == 405, "a known path with the wrong verb is 405")
	check(api.request("GET /coffee").status == 404, "an unknown path is 404")


func test_level_2_data_every_seed() -> void:
	print("Level 2 data, 50 seeds")
	var correct := "SELECT * FROM guards WHERE name LIKE 'Har%' AND shift = 'night'"
	var puzzle := Puzzle.new("har", "SELECT pin FROM guards WHERE name LIKE 'Har%' AND shift = 'night'", ["pin"], false)
	var pike := Puzzle.new("pike", "SELECT name FROM guards WHERE name LIKE 'Pike%'", ["name"], false)
	var one_answer := true
	var wrongs_fail := true
	var explained := true
	var pins_unique := true
	var practice_ok := true
	var pins := {}
	var names := {}
	for s in 50:
		var data := Level2Data.build(s)
		var db := FacilityDB.new()
		db.load_seed(data.sql)
		var rows := db.run_silent(correct)
		if rows.size() != 1 or rows[0]["pin"] != data.pin or rows[0]["name"] != data.name or not puzzle.matches(db, db.execute(correct.to_lower())):
			one_answer = false
		for wrong in [
			"SELECT * FROM guards WHERE name LIKE 'Har%'",
			"SELECT * FROM guards WHERE name LIKE '%Har%' AND shift = 'night'",
			"SELECT * FROM guards WHERE shift = 'night'",
			"SELECT * FROM guards WHERE name LIKE 'Har'",
			"SELECT * FROM guards LIMIT 5",
		]:
			if puzzle.matches(db, db.execute(wrong)):
				wrongs_fail = false
		if db.run_silent("SELECT COUNT(*) AS n FROM guards WHERE name LIKE '%Har%' AND shift = 'night'")[0]["n"] < 3:
			wrongs_fail = false
		# Every guard a player might try instead has a note that rules them out.
		var suspects := db.run_silent("SELECT note FROM guards WHERE (name LIKE '%Har%' OR shift = 'night') AND pin != '" + data.pin + "'")
		for row in suspects:
			if str(row["note"]) == "" or str(row["note"]).contains("normal"):
				explained = false
		if int(db.run_silent("SELECT COUNT(DISTINCT pin) AS n FROM guards")[0]["n"]) != int(db.run_silent("SELECT COUNT(*) AS n FROM guards")[0]["n"]):
			pins_unique = false
		if int(db.run_silent("SELECT COUNT(*) AS n FROM guards")[0]["n"]) <= TerminalUI.MAX_ROWS_SHOWN:
			pins_unique = false
		if not pike.matches(db, db.execute("SELECT * FROM guards WHERE name LIKE 'pike%'")) or db.run_silent("SELECT * FROM guards WHERE name LIKE 'Pike%'").size() != 1:
			practice_ok = false
		pins[data.pin] = true
		names[data.name] = true
	check(one_answer, "exactly one night-shift Har- guard, and LIKE + AND finds them")
	check(wrongs_fail, "LIKE alone, '%Har%', shift alone and LIMIT never solve it")
	check(explained, "every other Har- or night-shift guard has a note saying why not")
	check(pins_unique, "PINs are unique and the roster is too long to read in one screen")
	check(practice_ok, "the Pike practice query finds exactly one row")
	var building := FacilityDB.new()
	building.load_seed(Level1Data.build(1).sql)
	var doors_before := building.run_silent("SELECT id FROM doors").size()
	var stacked: bool = building.db.query(Level2Data.build(1).sql)
	var door_ids := []
	for row in building.run_silent("SELECT id FROM doors ORDER BY id"):
		door_ids.append(row["id"])
	check(stacked and door_ids.has("SRA-EXIT") and door_ids.has("SEC-EXIT") and door_ids.has("SEC-OFFICE") and door_ids.has("SECLAB-B") and door_ids.size() == doors_before + 4, "the wing's seed loads on top of Level 1's: only SEC- and SECLAB- doors added (%s)" % [door_ids])
	check(pins.size() >= 40 and names.size() >= 4, "PIN and guard vary between runs (%d PINs, %d names)" % [pins.size(), names.size()])
	# Under the 20-row cap (layout and data): the answers aren't in the first screen
	# of a bare listing, and the routes the package allows reach them.
	var past_cap := true
	var log_ok := true
	var night_ok := true
	for s in 50:
		var data := Level2Data.build(s)
		var db := FacilityDB.new()
		db.load_seed(data.sql)
		for order in ["", " ORDER BY name", " ORDER BY name DESC"]:
			var first: Array = db.run_silent("SELECT name, pin FROM guards%s LIMIT 20" % order)
			past_cap = past_cap and not first.any(func(r): return r.name == "PIKE, H." or r.name == data.name)
		var up: Array = db.run_silent("SELECT time, badge_id, door FROM badge_log ORDER BY time LIMIT 20")
		var down: Array = db.run_silent("SELECT time, badge_id, door FROM badge_log ORDER BY time DESC LIMIT 20")
		log_ok = log_ok and not up.any(func(r): return str(r.time) >= "1997-10-15 22:00")
		log_ok = log_ok and down.any(func(r): return r.badge_id == data.badge and r.door == "SEC-EXIT") and down.any(func(r): return r.badge_id == "R-0117" and r.door == "SECLAB-B-REAR" and str(r.time).ends_with("23:40"))
		var late_guards: Array = db.run_silent("SELECT time, badge_id, door FROM badge_log WHERE badge_id LIKE 'G-%' AND time > '1997-10-15 21:57'")
		log_ok = log_ok and late_guards.size() == 1 and late_guards[0].badge_id == data.badge and late_guards[0].door == "SEC-EXIT" and str(late_guards[0].time).ends_with("22:00")
		var exits: Array = db.run_silent("SELECT time, badge_id FROM badge_log WHERE door = 'SEC-EXIT'")
		log_ok = log_ok and exits.size() <= TerminalPolicy.CAP and exits[-1].badge_id != data.badge and db.run_silent("SELECT COUNT(*) AS n FROM badge_log")[0]["n"] > TerminalPolicy.CAP
		var night: Array = db.run_silent("SELECT name, note FROM guards WHERE shift = 'night'")
		night_ok = night_ok and night.slice(0, TerminalPolicy.CAP).any(func(r): return r.name == data.name) and night.filter(func(r): return str(r.note).contains("Badged in 22:00")).map(func(r): return r.name) == [data.name]
	check(past_cap, "Pike's and the night lead's rows are past row 20, stored or sorted by name either way")
	check(log_ok, "badge_log is a whole day: ORDER BY time doesn't reach tonight in 20 rows, newest first reaches the lead's 22:00 and Rourke's 23:40, the lead is the only guard in after 21:57, and the last SEC-EXIT row stored isn't the latest")
	check(night_ok, "WHERE shift = 'night' shows the lead in its first 20 rows, and only the lead's note says they badged in at 22:00")


func test_level_2_hints() -> void:
	print("Level 2 hints")
	var l2 = load("res://scripts/levels/level_2.gd").new()
	var ok := true
	for s in 20:
		var d := FacilityDB.new()
		var data := Level2Data.build(s)
		d.load_seed(data.sql)
		for p in [l2.pike_puzzle, l2.last_puzzle, l2.statement_puzzle, Puzzle.new("har", l2.har_puzzle.solution_sql, ["pin"], false, l2.pin_hints(data.badge))]:
			var last := d.execute(_hint_query(p.hints[-1]))
			ok = ok and last.ok and not last.get("policy", "") == "refused" and p.matches(d, last) and not p.matches(d, d.execute(_hint_query(p.hints[0])))
	check(ok, "pike, the last badge, Rourke's swipes and the PIN: the last hint's query solves it on every seed, the first hint's shape doesn't")
	var shapes := true
	for p in [l2.pike_puzzle, l2.last_puzzle, l2.statement_puzzle, Puzzle.new("har", "", [], false, l2.pin_hints("G-123")), l2.door_puzzle, Level2Lab.door_puzzle_for("E")]:
		shapes = shapes and _hint_query(p.hints[0]).contains("enter_") and p.hints.size() in [2, 3] and not _hint_query(p.hints[-1]).contains("enter_")
	check(shapes, "first hints give the query's shape with the value as a named blank, the last hint the exact query")
	check(l2.pin_hints("G-123").size() == 2 and l2.last_puzzle.hints.size() == 2 and l2.statement_puzzle.hints.size() == 2 and Level2Lab.door_puzzle_for("E").hints.size() == 2,
		"the PIN's middle tier is cut; step 2, Rourke's statement and the lab door have their shape and their query, the spot coming first (T56-T59, T25, T26, M4)")
	check(_hint_query(l2.pin_hints("G-123")[1]) == "SELECT name, pin FROM guards WHERE badge_id = 'G-123';", "the PIN's last hint names this run's badge")
	check(l2.pike_puzzle.hints[0].contains("SELECT name, pin FROM guards WHERE name LIKE 'enter_surname%';") and l2.pike_puzzle.hints[-1].contains("then point at his PIN and add it to your notebook."), "Pike's hints name the columns, and say to point at his PIN (T54, T55)")
	check(_hint_query(l2.cameras_puzzle.hints[0]) == "GET /cameras" and l2.cameras_puzzle.hints[1].contains("point at that line and add it to your notebook."), "cameras: first hint is GET /cameras (nothing to find), the second says to point at the motion line (T32)")
	check(_hint_query(l2.door_puzzle.hints[-1]) == "GET /doors/SEC-EXIT", "door: last hint is GET /doors/SEC-EXIT")
	# None of floor 22's hints shows a refused query: each passes the policy.
	var refused := []
	var pol := FacilityDB.new()
	pol.load_seed(Level2Data.build(1).sql)
	for p in [l2.pike_puzzle, l2.last_puzzle, l2.statement_puzzle, Puzzle.new("har", "", [], false, l2.pin_hints("G-123")), Level2Lab.door_puzzle_for("E")]:
		for h in p.hints:
			var q := _hint_query(h)
			if q.to_upper().begins_with("SELECT") and TerminalPolicy.refuses(q.replace("enter_", "x")):
				refused.append(q)
	check(refused.is_empty(), "no hint on floor 22 shows a query the policy refuses %s" % [refused])
	# .hint starts in the world: the first missing piece's spot (T60-T63).
	l2.free()


## The badge readers' log leads to the PIN: its last guard badge through SEC-EXIT
## is the night lead, and that badge finds them in guards. The Har sheet and the
## briefing room's roster are other ways to the same guard.
func test_level_2_badge_route() -> void:
	print("Level 2 badge log to the PIN")
	var l2 = load("res://scripts/levels/level_2.gd").new()
	var pin: Puzzle = l2.har_puzzle
	var ok := true
	var har_like_ok := true
	var unsorted_misleads := true
	var badges := {}
	for s in 50:
		var data := Level2Data.build(s)
		var d := FacilityDB.new()
		d.load_seed(data.sql)
		var exits := d.run_silent("SELECT * FROM badge_log WHERE door = 'SEC-EXIT' ORDER BY time")
		var lead: Dictionary = exits[-1]
		ok = ok and lead["badge_id"] == data.badge and str(lead["badge_id"]).begins_with("G-") and lead["holder"] == "SECURITY STAFF"
		var guard := d.run_silent("SELECT * FROM guards WHERE badge_id = '%s'" % data.badge)
		ok = ok and guard.size() == 1 and guard[0]["name"] == data.name and guard[0]["pin"] == data.pin and guard[0]["shift"] == "night"
		ok = ok and pin.matches(d, d.execute("SELECT * FROM guards WHERE badge_id = '%s'" % data.badge))
		ok = ok and pin.matches(d, d.execute("SELECT pin FROM guards WHERE name = '%s'" % data.name))
		ok = ok and pin.matches(d, d.execute("SELECT * FROM guards WHERE name LIKE 'Har%' AND shift = 'night'"))
		# SYSOP's nudge, the Har- search without the shift: it shows the lead's row, so it counts.
		l2.data = data
		var har_found: bool = l2.shows_lead(d.execute("SELECT * FROM guards WHERE name LIKE 'Har%'")) \
			and l2.shows_lead(d.execute("SELECT NAME, PIN, shift FROM guards WHERE name LIKE 'har%' ORDER BY shift"))
		var har_wrong: bool = l2.shows_lead(d.execute("SELECT * FROM guards")) \
			or l2.shows_lead(d.execute("SELECT * FROM guards WHERE name LIKE '%Har%'")) \
			or l2.shows_lead(d.execute("SELECT * FROM guards WHERE name LIKE 'Har%' AND shift = 'day'")) \
			or l2.shows_lead(d.execute("SELECT pin FROM guards WHERE name LIKE 'Har%'"))
		if not har_found or har_wrong:
			har_like_ok = false
		for wrong in data.decoy_badges:
			ok = ok and wrong != data.badge and not pin.matches(d, d.execute("SELECT * FROM guards WHERE badge_id = '%s'" % wrong))
			var g := d.run_silent("SELECT shift, note FROM guards WHERE badge_id = '%s'" % wrong)
			ok = ok and g.size() == 1 and g[0]["shift"] != "night" and str(g[0]["note"]).contains("Clocked out")
		# Read as stored, the last SEC-EXIT swipe is someone who went home.
		var stored := d.run_silent("SELECT * FROM badge_log WHERE door = 'SEC-EXIT'")
		unsorted_misleads = unsorted_misleads and stored[-1]["badge_id"] != data.badge
		# The roster board names the lead with the same badge; the others are crossed out.
		var roster: Array = data.roster
		ok = ok and roster[0] == [data.name, data.badge, "LEAD"] and roster.slice(1).all(func(r): return r[2] != "LEAD" and d.run_silent("SELECT * FROM guards WHERE badge_id = '%s' AND name = '%s'" % [r[1], r[0]]).size() == 1)
		badges[data.badge] = true
	l2.free()
	check(ok, "the last guard badge through SEC-EXIT is the night lead's, and guards finds their PIN by badge, by name or by Har, on every seed")
	check(unsorted_misleads, "without ORDER BY, the last SEC-EXIT row stored is the wrong guard")
	check(har_like_ok, "the Har- search SYSOP points at (LIKE 'Har%', any columns with name and PIN) finds the lead; every guard, '%Har%', the day shift or PINs alone don't")
	check(badges.size() >= 10, "the lead's badge varies between runs (%d badges)" % badges.size())
	# Vale's swipe matches the server floor's syslog: she was in her lab at 23:12.
	var d2 := FacilityDB.new()
	d2.load_seed(Level2Data.build(3).sql)
	check(d2.run_silent("SELECT * FROM badge_log WHERE badge_id = 'V-0042' AND door = 'SECLAB-B' AND time LIKE '%23:12'").size() == 1, "badge_log has Vale into Secure Lab B at 23:12, as the server floor's syslog says")


func test_level_2_scene() -> void:
	print("Level 2 scene")
	_game().new_run(11)
	_game().rourke_fate = "killed"  # just the security section: Rourke turned before it
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	var w: Watcher = level.watcher
	var p: Player = level.player
	check(level.doors["SEC-EXIT"].is_open == false, "stairwell exit starts locked")
	check(level.doors["SEC-OFFICE"].is_open == false, "the Security Office door starts locked")
	check(w.is_on_floor() and not w.active, "the Watcher waits in the office")
	# The side rooms hold leads: Rourke's blank statement, and tonight's roster.
	var statement: Node = _doc(level, "Incident statement")
	var roster: Node = _doc(level, "Night shift roster")
	check(statement != null and statement.plain_text().contains("at __:__") and statement.plain_text().contains("night desk") and SecurityFloor.space(SecurityFloor.INTERVIEW, 4).has_point(level.to_local(statement.global_position)),
		"the interview room's table has Rourke's statement, the time left blank")
	check(roster != null and roster.plain_text().contains(level.data.name + "  " + level.data.badge) and SecurityFloor.space(SecurityFloor.BRIEFING, 4).has_point(level.to_local(roster.global_position)),
		"the briefing room's board lists the night lead's name by their badge")
	var pin_last: String = _hint_query(level.har_puzzle.hints[-1])
	check(pin_last.contains("'%s'" % level.data.badge) and level.har_puzzle.matches(level.db, level.db.execute(pin_last)),
		"the PIN's last hint, as this run shows it, names this run's badge and solves it (%s)" % pin_last)
	check(level.find_children("CableCoil", "", true, false).is_empty(), "the lab has no cable of its own")
	# At the window, looking in: the office looks empty.
	p.global_transform = Transform3D(Basis(), Vector3(-3, 0.1, 7.4))
	p.head.rotation = Vector3.ZERO
	await physics_frame
	check(not w.player_sees(p), "at first it's out of sight from the window")
	# Player at the booth, facing the terminal: the office is behind them.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 0.1, 8.6))
	var g := _game()
	var ui: TerminalUI = level.terminal_ui
	var miss := func(id: String) -> String: return str(g.case_info(id).get("blank", {}).get("miss", ""))
	check(await _until(func(): return g.case_info("cameras").has("blank"), 30.0), "the cameras' case opens as the crew arrives")
	ui.open(level.booth, p)
	check((Array(level.booth.transcript) + level.booth.boot_lines).any(func(l): return str(l).contains(TerminalPolicy.BOOT_LINE)) and level.booth.policy and level.panel.policy,
		"the booth and the vestibule panel are under the policy, and say so as they boot (P1)")
	check(g.case_info("cameras").blank.prompt == level.CAM_SLOT and g.case_query("cameras") == "GET /cameras", "the cameras' case shows its request, and the slot for the camera reporting motion (T29)")
	ui.run("GET /cameras")
	var cams0: Dictionary = JSON.parse_string(level.booth.api.request("GET /cameras").text)
	check(not level.cameras_puzzle.solved and cams0["cameras"][1]["motion"] == true, "listing the cameras doesn't answer it: CAM-2 sees motion, and the crew points at it")
	check(not _point_at(ui, "id", "CAM-2") and miss.call("cameras") == level.CAM_LINE, "pointing at CAM-2's id: the right camera, the blank wants its motion line (T30)")
	check(not _point_at(ui, "motion", "false") and miss.call("cameras") == level.CAM_OTHER, "another camera's motion: not that one (T31)")
	check(_point_at(ui, "motion", "true") and level.cameras_puzzle.solved and g.case_info("cameras").solved, "pointing at the motion line that's true solves the first puzzle")
	var booth_text := "\n".join(Array(level.booth.transcript))
	check(booth_text.contains("cam-2 says motion in the security office") and not booth_text.contains("that's JSON") and not booth_text.contains("LIMIT 5") and not booth_text.contains("LIKE 'Pike%'"), "SYSOP says only where CAM-2 is looking (M6)")
	check(level.pin_slot == "pike" and g.case_info("pin").open and g.case_query("pin").begins_with("SELECT name, pin FROM ") and g.case_info("pin").steps.size() == 3, "the PIN case opens on step 1, with its query and three steps (T33-T35)")
	var start: Vector3 = w.global_position
	for i in 30:
		await physics_frame
	check(w.global_position.distance_to(start) < 0.05, "a working camera holds it while nobody looks")
	ui.run("SELECT * FROM guards")
	check(level._refused_ms >= 0 and level.booth.transcript[-1].contains("42501"), "the whole roster is refused: ERROR 42501, the floor's first refusal")
	ui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike%'")
	check(not level.pike_puzzle.solved, "Pike's row on screen isn't the answer yet")
	check(not _point_at(ui, "name", "PIKE, H.") and miss.call("pin") == level.PIKE_ROW, "his name: Pike's row, the blank wants his PIN (T40)")
	check(_point_at(ui, "pin", level.data.pike_pin) and level.pike_puzzle.solved, "pointing at his PIN finds Pike")
	check(not level.loose and not w.active and not level.frozen_cams.has("CAM-2"), "finding Pike doesn't wake it yet (M7)")
	check(level.pin_slot == "last" and g.case_info("pin").steps[0].done and g.case_query("pin").contains("ORDER BY time") and g.case_info("pin").blank.prompt == level.LAST_SLOT, "step 2: the last guard badge through SEC-EXIT (T42, T44)")
	ui.run("GET /doors/SEC-EXIT")
	check(not level.door_puzzle.solved, "checking the door early doesn't use up its puzzle")
	# Unsorted, the bottom SEC-EXIT row isn't the latest.
	ui.run("SELECT time, badge_id FROM badge_log WHERE door = 'SEC-EXIT'")
	var stored: Array = level.db.run_silent("SELECT time, badge_id FROM badge_log WHERE door = 'SEC-EXIT'")
	var early_guard: String = stored.filter(func(r): return str(r.badge_id).begins_with("G-") and r.badge_id != level.data.badge)[-1].badge_id
	check(not _point_at(ui, "badge_id", early_guard) and miss.call("pin") == level.LAST_EARLIER, "an earlier guard swipe: sort by time (T45)")
	check(not _point_at(ui, "badge_id", "V-0042") and miss.call("pin") == level.LAST_NOT_GUARD, "Dr. Vale's badge: not a guard's (T46)")
	check(not _point_at(ui, "time", str(stored[0].time)) and miss.call("pin") == level.LAST_OTHER, "a time: not that one (T47)")
	ui.run("SELECT time, badge_id FROM badge_log WHERE door = 'SEC-EXIT' ORDER BY time")
	check(not level.loose, "the night lead's badge on screen isn't it yet")
	check(_point_at(ui, "badge_id", level.data.badge) and level.last_puzzle.solved and level.pin_slot == "lead" and g.case_query("pin").contains("badge_id = '%s'" % level.data.badge), "pointing at the last G- badge is step 2, and step 3's query names it (T48)")
	check(level.loose and level.frozen_cams.has("CAM-2"), "the badge found, CAM-2 freezes (M7)")
	await physics_frame
	await physics_frame
	check(level.stage == "near" and w.global_position.distance_to(level.to_global(level.STAGES.near[0])) < 0.2, "closer to the PIN, it creeps closer while nobody looks")
	check(w.active, "finding the badge wakes it: the PIN search is typed while it hunts")
	check(level.back_door.is_open and not level.back_door.locked and w.hunts, "it wakes: the office's back door bangs open, and it hunts the floor")
	ui.close()
	p.input_locked = false
	p.global_transform = Transform3D(Basis(), Vector3(-3, 0.1, 7.4))
	p.head.rotation = Vector3.ZERO
	await physics_frame
	await physics_frame
	check(w.player_sees(p), "now players can see it through the office window")
	var watched: Vector3 = w.global_position
	for i in 10:
		await physics_frame
	check(w.global_position.distance_to(watched) < 0.05, "it doesn't move while someone is watching it")
	# Back at the booth, typing with it behind them: it comes, but the door and glass hold.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 0.1, 8.6))
	ui.open(level.booth, p)
	ui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike%'")
	check(not _point_at(ui, "pin", level.data.pike_pin) and miss.call("pin") == level.LEAD_PIKE, "Pike's PIN on step 3: suspended (T51)")
	var day: Dictionary = level.db.run_silent("SELECT name, pin FROM guards WHERE shift = 'day' LIMIT 1")[0]
	ui.run("SELECT name, pin FROM guards WHERE shift = 'day'")
	check(not _point_at(ui, "pin", str(day.pin)) and miss.call("pin") == level.LEAD_OFF, "a day guard's PIN: not on tonight (T52)")
	ui.run("SELECT name, pin FROM guards WHERE badge_id = '%s'" % level.data.badge)
	check(not _point_at(ui, "name", level.data.name) and miss.call("pin") == level.LEAD_ROW, "the lead's name: the blank wants the PIN (T50)")
	check(_point_at(ui, "pin", level.data.pin) and level.har_puzzle.solved and g.case_info("pin").steps.all(func(st): return st.done), "pointing at the night lead's PIN finds it, every step ticked")
	ui.close()
	p.input_locked = false
	for i in 240:
		await physics_frame
	check(w.global_position.distance_to(watched) > 0.3 and level.to_local(w.global_position).z < SecurityFloor.OFFICE.end.y and p.health > 0.0, "unseen, it hunts, slowly: still in the office, and the door and glass hold")
	p.global_transform = Transform3D(Basis(), Vector3(-3, 0.1, 6.35))
	p.head.rotation = Vector3.ZERO
	w.place(level.to_global(Vector3(-3, 0, 5.6)), p.global_position)
	w.holders.append(func(_w): return false)
	p.input_locked = true  # not looking: only the glass is between them
	for i in 30:
		await physics_frame
	check(p.health > 0.0, "it can't get you through the glass")
	p.input_locked = false
	w.holders.clear()
	w.holders.append(level._camera_holds)
	check(not level.check_pin("12a4").ok and not level.check_pin(level.data.pike_pin).ok, "letters and Pike's suspended PIN are refused")
	check(level.check_pin(level.data.pike_pin).message.contains("suspended"), "a wrong guard's PIN says why it was refused")
	check(level.check_pin(level.data.pin).ok, "the night-shift Har- guard's PIN is accepted")
	var twice := []
	for guard in level.db.run_silent("SELECT name, shift, pin FROM guards WHERE pin != '%s'" % level.data.pin):
		var said: String = level.check_pin(guard["pin"]).message
		if said.contains("%s shift. %s shift" % [guard["shift"], guard["shift"]]) or not said.contains("%s shift" % guard["shift"]):
			twice.append(said.replace("\n", " / "))
	check(twice.is_empty(), "a refused PIN names the guard's shift once (%s)" % ", ".join(twice))
	# Open the office from the east end of the corridor, then look away.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(3, 0.1, 8.6))
	level.type_pin("office", level.data.pin)
	for i in 5:
		await physics_frame
	check(level.doors["SEC-OFFICE"].is_open and w.active, "the PIN opens the office door, and it's free")
	var before: float = w.global_position.distance_to(p.global_position)
	for i in 360:  # it's slow, and breaks out of its stasis in bursts first (plan/floor-22/watcher.md)
		await physics_frame
	var after: float = w.global_position.distance_to(p.global_position)
	check(after < before - 1.5 and p.health > 0.0, "unseen, it comes for you, through the open door (%.1f m -> %.1f m)" % [before, after])
	var frame: String = level.db.run_silent("SELECT last_frame FROM cameras WHERE id = 'CAM-2'")[0]["last_frame"]
	level._clock += 5.0
	level.update_cameras()
	var cams: Dictionary = JSON.parse_string(level.booth.api.request("GET /cameras").text)
	var cam2: Dictionary = cams["cameras"][1]
	check(cam2["status"] == "live" and cam2["last_frame"] == frame and cams["server_time"] != frame, "the lie: CAM-2 says live but its frame is stuck")
	# It slips out into the corridor. Turn around and look at it: it stops.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(-3, 0.1, 8.6))
	w.place(Vector3(2.5, 0, 8.0), p.global_position)
	p.look_at(w.global_position + Vector3.UP * 1.2, Vector3.UP)
	p.rotation.x = 0
	await physics_frame
	await physics_frame
	var held: Vector3 = w.global_position
	for i in 30:
		await physics_frame
	check(w.seen and w.global_position.distance_to(held) < 0.05, "looking at it freezes it")
	level.terminal_ui.run("GET /cameras")
	check(level._lie_explained, "fetching cameras after it left explains the frozen frame")
	level._lie_explained = false
	_game().cam_lie_learned = false
	level.on_player_died()
	await create_timer(2.8).timeout
	check(level._lie_explained and _game().cam_lie_learned and level.booth.transcript[-1].contains("last_frame") and (Array(level.panel.transcript) + level.panel.boot_lines).any(func(l): return l.contains("last_frame")), "dying to it explains the frozen camera, as lines you can note on both terminals")
	for i in 3:
		await physics_frame
	level.enter_pin()
	for i in 5:
		await physics_frame
	check(not level.doors["SEC-EXIT"].is_open and int(level.db.run_silent("SELECT locked FROM doors WHERE id = 'SEC-EXIT'")[0]["locked"]) == 0, "the second lie: the PIN unlocks the row but the door stays shut")
	level.terminal_ui.terminal = level.panel
	level.terminal_ui.run("GET /doors/SEC-EXIT")
	var door: Dictionary = JSON.parse_string(level.booth.api.request("GET /doors/SEC-EXIT").text)
	check(level.door_checked and door["locked"] == false and door["sensor"] == "closed" and door["actuator"] == "fault", "the door's sensor shows the actuator fault")
	check(str(door["note"]).contains("B-%d" % level.data.breaker), "the note names the tripped breaker")
	var wrong_b: int = level.data.breaker % 4 + 1
	level._on_breaker(null, wrong_b)
	check(level.frozen_cams.has("CAM-3") and not level.doors["SEC-EXIT"].is_open, "the wrong breaker blacks out the vestibule camera instead")
	check((Array(level.panel.transcript) + level.panel.boot_lines).any(func(l): return str(l).contains("CAM-3: NO SIGNAL")), "and the panel reports the camera lost its signal")
	check(level.breaker_status.text.contains("CAM-3: NO SIGNAL"), "the breaker box itself shows what the wrong breaker cut")
	check(level.stair_door.locked, "the stair door stays locked until SEC-EXIT opens")
	level._on_breaker(null, level.data.breaker)
	for i in 5:
		await physics_frame
	check(level.doors["SEC-EXIT"].is_open and level.door_open and level.door_puzzle.solved, "resetting the right breaker opens the door")
	check(level.db.run_silent("SELECT sensor FROM door_status WHERE door_id = 'SEC-EXIT'")[0]["sensor"] == "open", "the sensor now agrees")
	for i in 100:
		await physics_frame
	check(not level.stair_door.locked and not level.exit_lift.button.enabled, "with SEC-EXIT open, the stair door unlocks; the lift beside it stays dead")
	check(level.stair_door.name.ends_with("STAIR-1-22"), "it's the floor 22 stairwell")
	level.seal_exit()
	for i in 5:
		await physics_frame
	check(not level.doors["SEC-EXIT"].is_open and _game().watcher_sealed, "the PIN locks it behind you")
	level.completed.disconnect(level._on_completed)
	for i in 60:  # let WARDEN's lines about the cameras and the jammed door, and the crew's, finish first (they take turns)
		if level.hud.quiet() and level.hud._subtitle.text == "" and not level.commentary._speaking and level.commentary._queued.is_empty():
			break
		await create_timer(0.5).timeout
	p.global_transform = Transform3D(Basis(), level.to_global(STAIRS))
	for i in 10:
		await physics_frame
	check(p.input_locked, "on the stairs, the wing is done")
	await create_timer(1.6).timeout
	var taps: Array = level.geo.get_meta("sounds_played", []).filter(func(x): return x.kind == "tap")
	check(taps.size() == 1 and taps[0].pos == level.SEC_EXIT_FRAME and level.hud._subtitle.text == "",
		"leaving, there's one tap on the metal behind SEC-EXIT, and no narration (%d taps, subtitle \"%s\")" % [taps.size(), level.hud._subtitle.text])
	p.input_locked = false
	p.global_transform = Transform3D(Basis(), Vector3(0, 0.1, 8.0))
	# Caught: put it right behind the player, out of sight.
	w.place(Vector3(0, 0, 9.2), p.global_position)
	# It may still be breaking out of being watched (5 s of bursts, Watcher.stasis_rule):
	# it moves in jerks with stops between, so wait on the catch, counted in physics
	# frames (game time, not the runner's clock), with room for the whole break-out.
	for i in 400:
		if p.health <= 0.0:
			break
		await physics_frame
	check(p.health <= 0.0, "it gets you if you look away")
	level.queue_free()
	await process_frame


func test_level_2_routes() -> void:
	print("Level 2 routes")
	_game().new_run(3)
	_game().rourke_fate = "killed"  # just the security section: Rourke turned before it
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])  # about something else: no huddle cuts in
	for i in 20:
		await physics_frame
	level.watcher.active = false
	var p: Player = level.player
	p.local_control = false
	# The clues are on paper in the booth, and E copies them into the notebook.
	var docs: Array = level.get_tree().get_nodes_in_group("document").filter(func(d): return level.is_ancestor_of(d))
	var titles: Array = docs.map(func(d): return d.title)
	check(["NIGHT SHIFT SIGN-IN      DATE: 10/15", "Camera system card", "WARDEN manual, p.12", "Lockdown PIN policy", "Door controller card"].all(func(t): return titles.has(t)), "the wing's clues are on documents: roster, camera card, manual page, PIN policy, door card")
	var sheet: Document = docs[titles.find("NIGHT SHIFT SIGN-IN      DATE: 10/15")]
	check(sheet.lines().any(func(l): return l.hand and l.text.begins_with("Har")) and sheet.lines().any(func(l): return l.hand and l.text == "guards"),
		"the sign-in sheet has the half-legible name and the PIN table, handwritten")
	check(not str(docs.map(func(d): return d.plain_text())).contains("Har%"), "no document gives the Har query away")
	# Papers on the walls are drawn full size, their words readable from the room.
	# (Papers lying on a table, like Rourke's statement, are picked up to be read;
	# a sticky on a wall, like the one on the stairs, carries its words on the note.)
	for d in docs.filter(func(d): return d.read_face != Vector3.UP and d.look != "sticky"):
		var wall_sheet: Node3D = d.get_node_or_null("WallSheet")
		var printed: Array = wall_sheet.find_children("Line*", "Label3D", false, false) if wall_sheet else []
		var shown := " ".join(printed.map(func(l): return l.text))
		if d.is_form():
			check(wall_sheet != null and wall_sheet.get_node_or_null("Print") != null, "%s is on the wall as its detailed page" % d.title)
			continue
		check(wall_sheet != null and d.lines().all(func(l): return l.text == "" or shown.contains(l.text) or wall_sheet.find_child("Title", false, false).text == l.text), "%s is on the wall with all its words" % d.title)
		check(printed.all(func(l): return l.font_size >= 20), "%s is printed big enough to read" % d.title)
	# Nothing pinned to a wall overlaps anything else on it, Graphics' posters included.
	var pinned: Array = docs.filter(func(d): return d.has_node("WallSheet"))
	pinned.append_array(level.find_children("Poster*", "Node3D", true, false))
	var clash := []
	for i in pinned.size():
		for j in range(i + 1, pinned.size()):
			if _flat_overlap(_visual_box(pinned[i]), _visual_box(pinned[j])):
				clash.append("%s / %s" % [pinned[i].name, pinned[j].name])
	check(clash.is_empty(), "papers and posters on the walls don't overlap %s" % [clash])
	var facing := func(title: String) -> float:
		var on_wall: Node3D = docs[titles.find(title)].get_node("WallSheet")
		var label: Node3D = on_wall.find_child("Line0", false, false)
		if label == null:
			label = on_wall.get_node("Print")
		return label.global_basis.z.z  # Label3D and the print read from their +Z side
	check(facing.call("NIGHT SHIFT SIGN-IN      DATE: 10/15") < -0.9 and facing.call("Lockdown PIN policy") > 0.9, "wall papers face into the corridor, not into the wall")
	# Mercer's masking tape on the side of the booth's monitor (approvals/mercer-back-doors.md):
	# out of sight from the chair, there for whoever looks round the screen.
	check(titles.has("Masking tape"), "there's a strip of masking tape at the booth")
	if titles.has("Masking tape"):
		var tape: Document = docs[titles.find("Masking tape")]
		check(tape.lines().size() == 1 and tape.lines()[0].hand and tape.plain_text().strip_edges() == ".tables and .schema stay on. H.M.'s orders. 3/94",
			"it's handwritten, word for word as approved %s" % [tape.plain_text()])
		check(not tape.plain_text().to_lower().contains("byte-right"), "and it's not Byte-Right's (they had no contract in 1994)")
		var tape_face: Vector3 = tape.get_node("WallSheet").find_child("Line0", false, false).global_basis.z
		var screen_face: Vector3 = level.booth.global_basis.z
		var off: Vector3 = tape.global_position - level.booth.global_position
		check(Vector2(off.x, off.z).length() < 0.35 and off.y > 0.05 and off.y < 0.45, "it's on the monitor itself")
		check(absf(tape_face.dot(screen_face)) < 0.1 and tape_face.dot(Vector3(off.x, 0, off.z)) > 0.0, "on its side, facing out, not toward whoever sits at the screen")
		var from := tape.global_position + tape_face * 0.9
		var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, tape.global_position))
		check(not hit.is_empty() and hit.collider == tape, "looking at it from the side picks out the tape, not the terminal")
	# The break-glass box on the landing: the safe place to learn both.
	check(level.key_glass.get_prompt(p).contains("Strike") and level.ledge_glass.get_prompt(p).contains("Strike"), "breakable glass says to strike it")
	check(level.spawn_point().origin.distance_to(level.key_glass.global_position) < 5.0, "the first breakable glass is on the landing, by the arrival elevator")
	var box_at: Vector3 = level.to_local(level.geo.get_node("KeyBox").global_position)
	check([SecurityFloor.OPENINGS[0][0].z, SecurityFloor.at("arrival_lift").z].all(func(z): return absf(box_at.z - z) > 0.9 + 0.25),
		"the break-glass box hangs on the landing's wall, not in the doorway to the night desk or the lift's")
	# Vent: the grate is screwed shut until someone finds the screwdriver.
	level._on_vent_grate(p)
	await process_frame
	check(is_instance_valid(level.vent_grate) and not level.has_screwdriver, "the vent grate won't come off by hand")
	level.key_glass.take_hit(p)
	await process_frame
	var sd: ItemDock = level.screwdrivers
	check(not is_instance_valid(level.key_glass) and sd.get_prompt(p) == "[E] Take a screwdriver", "strike the box's glass and the screwdrivers are there")
	check(sd.models.filter(func(m): return m.visible).size() == level.players.count(), "one each")
	check(level.spare_walkies.models.filter(func(m): return m.visible).size() == level.players.count(), "and the night desk has spare walkies")
	sd.interact(p)
	await process_frame
	check(p.inventory.has("screwdriver") and sd.get_prompt(p) == sd.already, "take one and the row won't give you a second")
	level._on_vent_grate(p)
	await process_frame
	check(not level.vent_grate.enabled and level.vent_grate.get_children().filter(func(c): return c is CollisionShape3D).all(func(c): return c.disabled),
		"the screwdriver takes the grate off, and it's out of the way")
	await _frames(40)
	check(level.vent_grate.position.y < 0.5, "the grate drops to the floor, where everyone can see it came off")
	level.set_hatch(true)
	check(level.hatch_open and level.vent_hatch.rotation.z != 0.0, "the hinged hatch at the vestibule end swings open")
	level.set_hatch(false)
	check(not level.hatch_open, "and closes again")
	level.set_hatch(true)
	# Climb the crate, then into the duct.
	p.global_transform = Transform3D(Basis(), SecurityFloor.at("crate") + Vector3(0, 0.1, 1.0))
	for i in 5:
		await physics_frame
	check(p._try_ledge(false), "you can climb onto the crate")
	for i in 40:
		await physics_frame
	check(p._try_ledge(false), "from the crate you can climb into the vent")
	for i in 40:
		await physics_frame
	check(p.global_position.y > 1.9 and p.crouching and p.in_volume(MovementVolume.Kind.VENT) != null, "inside the vent, crouched (y %.2f)" % p.global_position.y)
	# Ledge: break the outside window first. The office window is security glass.
	level.office_glass.take_hit(p)
	level.ledge_glass.take_hit(p)
	await process_frame
	check(is_instance_valid(level.office_glass) and not is_instance_valid(level.ledge_glass), "the outside window breaks; the office window doesn't")
	# Out the broken window and along the east wall, back to the wall.
	p.global_transform = Transform3D(Basis(), Vector3(12.44, 0.05, 8.0))
	for i in 5:
		await physics_frame
	p.controls.move = Vector2(0, -1)
	var shuffled := false
	var lowest := 10.0
	var corner: float = SecurityFloor.LEDGE[0][1].z + 1.0
	for i in 1800:
		await physics_frame
		shuffled = shuffled or p.state == Player.Move.LEDGE
		lowest = min(lowest, p.global_position.y)
		if p.global_position.z < corner:
			break
	p.controls.move = Vector2.ZERO
	check(shuffled and lowest > -0.5 and p.global_position.z < corner, "the east ledge shuffles to the far corner without falling (z %.1f)" % p.global_position.z)
	check(level.wind.playing and level.wind.volume_db > -12.0, "out on the ledge the wind is loud (%.0f dB)" % level.wind.volume_db)
	check(level.wind.bus == Sfx.AMBIENCE, "the wind plays on the Ambience bus, under its slider")
	check(absf(p.head.rotation.z) > 0.0005, "and the view sways a little")
	# A step off the edge, 80 m up, is the end of that player: they come to at the floor's checkpoint.
	p.state = Player.Move.WALK  # off the ledge, a step clear of it
	p._ledge = null
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(15.0, 0.5, -4.0)))
	p.velocity = Vector3.ZERO
	check(await _until(func(): return p.health == 100.0 and [level.spawn_point().origin, level.to_global(SecurityFloor.at("vestibule_respawn"))].any(func(c): return p.global_position.distance_to(c) < 1.5), 15.0), "falling off the ledge kills you, and you come to back inside")
	check(await _until(func(): return level.hud._notice.text == level.FALL_NOTICE, 5.0), "and the notice says how you got there")
	check(await _until(func(): return not level.wind.playing, 10.0) and absf(p.head.rotation.z) < 0.002, "back inside, the wind dies away and the view is level")
	level.loose = true
	level._process(0.0)
	check(level.watcher.active, "going round the office another way wakes the Watcher too")
	level.watcher.active = false
	# Navigation: the Watcher can walk from the office to the vestibule and the corridor.
	var map: RID = level.watcher.get_world_3d().navigation_map
	var to_vest := NavigationServer3D.map_get_path(map, level.watcher_home, Vector3(0, 0, -16.8), true)
	var to_booth := NavigationServer3D.map_get_path(map, level.watcher_home, Vector3(-3, 0, 8.5), true)
	check(to_vest.size() > 0 and to_vest[-1].distance_to(Vector3(0, 0, -16.8)) < 0.8, "the Watcher can reach the vestibule")
	check(to_booth.size() > 0 and to_booth[-1].distance_to(Vector3(-3, 0, 8.5)) < 0.8, "the Watcher can reach the booth")
	var to_ledge := NavigationServer3D.map_get_path(map, level.watcher_home, Vector3(12.35, 0, -4), true)
	check(to_ledge.is_empty() or to_ledge[-1].distance_to(Vector3(12.35, 0, -4)) > 0.8, "the Watcher can't follow onto the ledge")
	level.queue_free()
	await process_frame


## The doors are worked from the wall, nothing floats a sign over what's hidden,
## and the exit car closes and drops by itself once everyone is in.
func test_level_2_wall_controls() -> void:
	print("Level 2 wall controls")
	_game().new_run(7)
	_game().rourke_fate = "killed"  # just the security section: Rourke turned before it
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])  # about something else: no huddle cuts in
	await _frames(20)
	level.watcher.active = false
	level.watcher.holders.append(func(_w): return true)
	var p: Player = level.player
	var signs: Array = level.find_children("*", "Label3D", true, false).map(func(l): return l.text.to_upper())
	check(not signs.any(func(t): return t.contains("VENT") or t == "LOCK" or t == "GUARD PIN"), "no floating sign marks the vent or the lock")
	check(_doc(level, "Badge reader") != null and _doc_has(level, "backup copy"), "a laminated card by the badge reader says the paper sheet is the backup")
	check(_doc_has(level, "(backup copy)") and level.db.run_silent("SELECT note FROM guards WHERE pin = '%s'" % level.data.pin)[0]["note"].contains("Badged in 22:00"), "the sheet is the backup copy, and the answer's row says it badged in")
	var pad: Level2Keypad = level.office_pad
	check(pad.keys.size() == 12 and pad.keys["5"].get_prompt(p).contains("Press 5") and pad.screen.text.contains("GUARD PIN"), "the office door has a wall keypad with twelve keys")
	pad.keys["1"].interact(p)
	pad.keys["2"].interact(p)
	check(pad.screen.text == "12__", "pressed digits show on the pad's screen")
	pad.keys["C"].interact(p)
	check(pad.code == "" and pad.screen.text.contains("GUARD PIN"), "Clear empties it")
	level.type_pin("office", level.data.pike_pin)
	await process_frame
	check(not level.doors["SEC-OFFICE"].is_open and pad.screen.text.contains("REFUSED") and pad.screen.text.contains("suspended"), "a wrong guard's PIN is refused on the pad, saying why")
	level.type_pin("office", level.data.pin)
	await _frames(5)
	check(level.office_open and pad.screen.text.contains("ACCEPTED"), "the right PIN, typed on the wall, opens the office")
	level.type_pin("exit", level.data.pin)
	level._on_breaker(null, level.data.breaker)
	await _frames(5)
	check(level.door_open and level.doors["SEC-EXIT"].is_open, "the exit pad and breaker open SEC-EXIT")
	check(level.seal_button.get_prompt(p).contains("lock") and level.exit_pad.keys.size() == 12, "past the door, a button closes it")
	level.seal_button.interact(p)
	await _frames(5)
	check(not level.doors["SEC-EXIT"].is_open and _game().watcher_sealed, "closing and locking SEC-EXIT needs no PIN")
	level.completed.disconnect(level._on_completed)
	var done := [false]
	level.completed.connect(func(): done[0] = true)
	await _frames(100)
	root.get_node("Net").profile.earned.erase("achievement:floor_22")
	p.global_transform = Transform3D(Basis(), level.to_global(STAIRS))
	for i in 30:
		if done[0]:
			break
		await create_timer(0.5).timeout
	check(root.get_node("Net").profile.earned.has("achievement:floor_22"), "finishing floor 22 earns its achievement")
	check(done[0] and level.get_node_or_null("EndCard") == null, "down the stairs, the wing is complete, with no \"To be continued.\" card")
	check(_game().next_level == "level_3", "and Field Notes' Continue goes on to floor 18")
	level.queue_free()
	await process_frame


## X5: B-5 on the vestibule's breaker box powers the exit lift. In the World, the whole
## crew rides it down into floor 18's car 4 (where 18's stuck-lift set piece takes over),
## and play moves to floor 18.
func test_level_2_exit_lift() -> void:
	print("Level 2 exit lift, in the World")
	_game().new_run(6)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await _frames(30)
	world.load_next(world.current)
	var sra = world.wings["level_1"]
	world.wing_finished(world.current)
	world.load_next(sra)
	var sec = world.wings["level_2"]
	_books_read([sec])
	world.wing_finished(sra)
	await _frames(10)
	var p: Player = world.player
	await _out_of_van([world])
	sec.watcher.active = false
	var lift: Elevator = sec.exit_lift
	check(not lift.button.enabled and lift.open_amount == 0.0 and sec.breakers.size() == sec.BREAKERS, "the exit lift is dead, and the breaker box has %d breakers" % sec.BREAKERS)
	sec._on_breaker(null, sec.LIFT_BREAKER)
	await _frames(120)
	check(lift.button.enabled and lift.open_amount > 0.99 and not sec.breakers[sec.LIFT_BREAKER].enabled, "B-5 reset: the exit lift's doors open and its button works")
	check(sec.db.run_silent("SELECT actuator_fault FROM doors WHERE id = 'SEC-EXIT'")[0]["actuator_fault"] == 1 and not sec.frozen_cams.has("CAM-3"), "and it leaves the door puzzle alone")
	p.global_transform = lift.global_transform * Transform3D(Basis(), Vector3(0, 0.1, 1.2))
	await _frames(3)
	check(lift.press(p), "the whole crew inside, the button shuts the doors")
	var ok := false
	for i in int((Elevator.CLOSE_TIME + Elevator.RIDE_TIME + 3.0) * 60):
		await physics_frame
		if world.current != sec:
			ok = true
			break
	var f18 = world.wings.get("level_3")
	check(ok and f18 != null and world.current == f18, "after the ride, play is on floor 18")
	check(f18 != null and lift.destination == f18.lift_car4 and f18.lift_car4.contains(p.global_position), "and the crew is in floor 18's car 4")
	check(root.get_node("Net").profile.earned.has("achievement:floor_22"), "riding down finishes floor 22")
	world.queue_free()
	await process_frame


## The vent's two climbs, after the duct went up 0.6 m for the back door: floor to crate
## (1.2 m) and crate to the open grate (1.4 m) are mantles for the smallest and the
## largest of the crew (jump and reach are everyone's, CrewBody). And the back hall is
## sealed off from the office until the Watcher bangs its door open at M7.
func test_level_2_climbs_and_back_hall() -> void:
	print("Level 2 vent climbs and the back hall")
	_game().new_run(3)
	_game().rourke_fate = "killed"
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])
	await _frames(20)
	level.watcher.active = false
	level.open_vent_grate()
	await _frames(2)
	var crate: Vector3 = SecurityFloor.at("crate")
	var crew: Array[Player] = []
	for body in [CrewBody.smallest(), CrewBody.largest()]:
		var c := Player.new()
		c.local_control = false
		c.body = body
		c.position = Vector3(0, 0.1, 8 + crew.size() * 2.0)
		level.add_child(c)
		crew.append(c)
	await _frames(10)
	var climbs := []
	for c in crew:
		c.global_position = level.to_global(crate + Vector3(0, 0.02, 0.45 + c.body.radius + 0.12))
		await _frames(2)
		var up: Dictionary = c._ledge_probe(Vector3.FORWARD)
		var on: Dictionary = c._ledge_probe(Vector3.FORWARD, level.to_global(crate + Vector3(0, level.CRATE_H, 0)))
		climbs.append("%.2f/%.2f" % [up.get("height", -1.0), on.get("height", -1.0)])
		check(not up.is_empty() and absf(up.top - level.CRATE_H) < 0.03 and up.height <= Player.MANTLE_MAX, "size %.2f: from the floor, the crate is a mantle (%s)" % [c.body.size, climbs[-1]])
		check(not on.is_empty() and absf(on.top - SecurityFloor.VENT_FLOOR) < 0.05 and on.height <= Player.MANTLE_MAX, "size %.2f: from the crate, the open grate is a mantle into the duct (%s)" % [c.body.size, climbs[-1]])
		check(c._fits(level.to_global(Vector3(crate.x, SecurityFloor.VENT_FLOOR + 0.02, 5.4)), c.body.crawl), "size %.2f: and they fit crawling inside" % c.body.size)
		c.global_position = level.to_global(Vector3(6, 0.1, 8))  # out of the next one's way: a body is something to climb too
		await _frames(2)
	# The back hall: open to the patrol corridor, shut off from the office until M7.
	var door: Vector3 = SecurityFloor.door_at(SecurityFloor.BACK_DOOR, 0.02)
	var big: Player = crew[1]
	check(level.back_door.locked and not level.back_door.is_open and not big._fits(level.to_global(door), big.body.crawl), "before M7 the back door is locked and shut: nobody gets through it, even crawling")
	check(big._fits(level.to_global(door + Vector3(-2.0, 0, 0)), big.body.stand), "the back hall itself is a hall you can stand in")
	level._back_door_bang()
	await _frames(90)
	check(level.back_door.is_open and big._fits(level.to_global(door), big.body.stand), "it bangs open at M7: the largest of you walks through")
	level.queue_free()
	await process_frame


## Augustine's playtest: through the office by the main route, the Watcher never
## moved. Inside the World, it now follows through the open office door and the
## vestibule, and gets you if you look away.
func test_level_2_main_route() -> void:
	print("Level 2 main route, in the World")
	_game().new_run(5)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await _frames(30)
	world.load_next(world.current)
	var sra = world.wings["level_1"]
	world.wing_finished(world.current)
	world.load_next(sra)
	var sec = world.wings["level_2"]
	_books_read([sec])  # about something else: no huddle cuts in
	world.wing_finished(sra)
	await _frames(10)
	check(world.current == sec and sec.active, "play is in the security wing")
	var p: Player = world.player
	await _out_of_van([world])  # the run began belted into the van on the ground floor
	p.global_position = sec.to_global(Vector3(-3, 0.1, 8.4))
	sec._on_cameras_found("booth")
	sec._on_pike_found("booth")
	sec._on_har_found("booth")
	sec.type_pin("office", sec.data.pin)
	await _frames(5)
	check(sec.office_open and sec.watcher.active, "the main route opens the office and frees it")
	# Into the vestibule, back to the office.
	p.global_transform = sec.global_transform * Transform3D(Basis(), Vector3(0, 0.1, -16.8))
	p.head.rotation = Vector3.ZERO
	var start: Vector3 = sec.watcher.global_position
	var passed_door := false
	for i in 3600:  # the office is 18 m deep now, and it drifts at half a metre a second
		await physics_frame
		passed_door = passed_door or sec.to_local(sec.watcher.global_position).z < SecurityFloor.OFFICE.position.y
		if p.health <= 0.0:
			break
	check(start.distance_to(sec.watcher.global_position) > 3.0 and passed_door, "it walks out through the open office door")
	check(p.health <= 0.0 or sec.watcher.global_position.distance_to(p.global_position) < 2.0, "and through the vestibule to you (%.1f m)" % sec.watcher.global_position.distance_to(p.global_position))
	world.queue_free()
	await process_frame


## Secure Lab B's door: one controller in the lab's zone has status 'fault', on every seed.
## Zone alone or status alone gives more than one row, so both conditions matter.
func test_level_2_lab_data_every_seed() -> void:
	print("Secure Lab B data, 50 seeds")
	var ok := true
	var rekey_ok := true
	var zones := {}
	var lab := Level2Lab.new()
	for s in 50:
		var data := Level2Data.build(s)
		var d := FacilityDB.new()
		d.load_seed(data.sql)
		zones[data.lab_zone] = true
		var pz := Level2Lab.door_puzzle_for(data.lab_zone)
		var right: Array = d.run_silent(pz.solution_sql)
		var by_zone := d.run_silent("SELECT * FROM door_controllers WHERE zone = '%s'" % data.lab_zone)
		var by_status := d.run_silent("SELECT * FROM door_controllers WHERE status = 'fault'")
		ok = ok and right.size() == 1 and right[0]["id"] == data.lab_answer and by_zone.size() == 3 and by_status.size() >= 2
		ok = ok and data.lab_switches.size() == 3 and data.lab_switches.has(data.lab_answer)
		for wrong in [
			"SELECT * FROM door_controllers WHERE zone = '%s'" % data.lab_zone,
			"SELECT * FROM door_controllers WHERE status = 'fault'",
			"SELECT * FROM door_controllers WHERE zone = '%s' OR status = 'fault'" % data.lab_zone,
			"SELECT * FROM door_controllers WHERE zone = '%s' AND status = 'offline'" % data.lab_zone,
			"SELECT * FROM door_controllers WHERE zone = 'S' AND status = 'fault'",
		]:
			ok = ok and not pz.matches(d, d.execute(wrong))
		ok = ok and pz.matches(d, d.execute("SELECT * FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % data.lab_zone))
		# Caught twice: each re-key moves the lab to another zone, still with one answer.
		var z: String = data.lab_zone
		for attempt in [1, 2]:
			var k := Level2Data.lab_rekey(s, attempt, z)
			d.run_silent(k.sql)
			var again := Level2Lab.door_puzzle_for(k.zone)
			var found: Array = d.run_silent(again.solution_sql)
			var doors: Array = d.run_silent("SELECT zone FROM doors WHERE id = 'SECLAB-B'")
			rekey_ok = rekey_ok and k.zone != z and found.size() == 1 and found[0]["id"] == k.answer and k.switches.has(k.answer)
			rekey_ok = rekey_ok and d.run_silent("SELECT * FROM door_controllers").size() == 6 and doors[0]["zone"] == k.zone
			rekey_ok = rekey_ok and not again.matches(d, d.execute("SELECT * FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % z))
			z = k.zone
	lab.free()
	check(rekey_ok, "caught by the security response, the lab is re-keyed to a new zone with exactly one answer, on every seed")
	check(ok, "the lab door is the one 'fault' in the lab's zone, and only zone AND status finds it, on every seed")
	check(zones.size() > 1, "the lab's zone changes between runs (%s)" % [zones.keys()])
	var lab_pz := Level2Lab.door_puzzle_for("E")
	var lab_hints: Array = lab_pz.hints
	check(lab_pz.spots.size() == 1 and lab_pz.spots[0].text == Level2Lab.CARD_TIER and lab_pz.spots[0].piece == "zone", "the door card's tier comes first, as a spot, skipped once the zone is found (M4)")
	check(lab_hints[0].contains("SELECT id FROM door_controllers WHERE zone = 'enter_zone' AND status = 'fault';") and not lab_hints[0].contains("'E'") and lab_hints[0].contains("it's on the door card over the bench."), "the shape is the second tier, the zone left blank, a line per keyword (T12)")
	check(lab_hints[-1].contains("SELECT id FROM door_controllers WHERE zone = 'E' AND status = 'fault';") and lab_hints[-1].contains("point at the id it gives you") and not lab_hints[-1].contains("note column"), "the last hint is the exact query, and says to point at the id (T13)")


## Wait up to `seconds` (game time) for `cond`.
func _until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0 / Engine.time_scale)
	while not cond.call():
		if Time.get_ticks_msec() > end:
			return false
		await physics_frame
	return true


## A node's drawn extent in world space: every mesh and label under it.
func _visual_box(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for v in n.find_children("*", "VisualInstance3D", true, false) + ([n] if n is VisualInstance3D else []):
		var b: AABB = v.global_transform * v.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Two things hung on a wall overlap: they share more than a few mm of the wall,
## whatever their depth off it (a poster's frame stands proud of a taped sheet).
func _flat_overlap(a: AABB, b: AABB) -> bool:
	var thin := 0.1
	for k in 3:
		var lo := maxf(a.position[k], b.position[k])
		var hi := minf(a.end[k], b.end[k])
		if a.size[k] < thin and b.size[k] < thin:
			if hi < lo - thin:  # on different walls
				return false
		elif hi - lo < 0.004:
			return false
	return true


func _in_lab_room(level: Node, p: Node3D) -> bool:
	return Level2Floor.LAB_BOX.has_point(level.to_local(p.global_position) + Vector3.UP * 0.5)


## Nobody slips out after Rourke (Augustine's co-op playtest, 2026-10-22): not
## through the main door as he leaves, nor the rear door as he comes back in. And
## someone who got out anyway is back inside before the doors lock, so the frame and
## the fight can't stall on them.
func test_level_2_lab_doors() -> void:
	print("Level 2 lab: Rourke's doors")
	_game().new_run(21)
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])
	Engine.time_scale = 4.0
	await _frames(20)
	level.watcher.active = false
	var lab: Level2Lab = level.lab
	var p: Player = level.player
	await _until(func(): return lab.phase == "badge", 90.0)  # a 60 m walk up from the car
	lab.reader.interact(p)
	await _until(func(): return level.doors["SECLAB-B"].is_open, 10.0)
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-21.5, 0.1, -10.5)))
	check(await _until(func(): return lab._steps.has("crew_in"), 40.0), "the crew is in the lab with him")
	# Follow him out of the main door: face east and keep walking.
	p.local_control = false
	p.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2), level.to_global(Vector3(-20.2, 0.1, -12)))
	p.controls.move = Vector2(0, -1)
	var furthest := -100.0
	for i in 60:
		await physics_frame
		furthest = maxf(furthest, level.to_local(p.global_position).x)
	p.controls.move = Vector2.ZERO
	check(furthest < -19.0, "walking out after him, the doorway stops you (got to x %.2f)" % furthest)
	# Got out anyway (lag, a squeeze past him): you're brought back before the door locks.
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-17.5, 0.1, -10.5)))
	check(await _until(func(): return lab.phase == "locked", 40.0) and _in_lab_room(level, p), "he's out, and the door locks with the whole crew inside, even someone who got out")
	# Out of the rear door as he comes back in: the safety net brings you back.
	check(await _until(func(): return level.doors["SECLAB-B-REAR"].is_open, 80.0), "he opens the rear door to come back in")
	p.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), level.to_global(Vector3(-28.2, 0.1, -12)))
	p.controls.move = Vector2(0, -1)
	furthest = 100.0
	for i in 400:
		await physics_frame
		furthest = minf(furthest, level.to_local(p.global_position).x)
		if lab.phase != "locked":
			break
	p.controls.move = Vector2.ZERO
	check(furthest > -29.0, "walking out of the rear door past him, the doorway stops you too (got to x %.2f)" % furthest)
	check(await _until(func(): return lab.phase == "fight", 40.0) and _in_lab_room(level, p) and not level.doors["SECLAB-B-REAR"].is_open,
		"the fight starts with you inside and the rear door shut")
	Engine.time_scale = 1.0
	p.local_control = true
	level.queue_free()
	await process_frame


## The betrayal in Vale's lab, with each of the three ways it ends for Rourke.
func test_level_2_lab(outcome: String) -> void:
	print("Level 2 lab: Rourke %s" % outcome)
	_game().new_run(21)
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	Engine.time_scale = 4.0
	await _frames(20)
	level.watcher.active = false
	var lab: Level2Lab = level.lab
	var p: Player = level.player
	var r: Rourke = lab.rourke
	check(r.visible and _game().notebook_todo.any(func(t): return t.text == "Follow Rourke to Dr. Vale's lab"), "Rourke walks the crew up to Vale's lab")
	check(await _until(func(): return _game().book_chapters.has("easy_sql_9"), 20.0) and lab.phase != "escape", "on the quiet walk up, the book's review goes in the notebook: Under pressure (M1)")
	await _crew_reads([level])
	check(level.booth.locked, "the night desk terminal stays locked while he's their escort")
	check(await _until(func(): return lab.phase == "badge", 90.0), "at the lab door he asks them to badge in")
	check(level.doors["SECLAB-B"].is_open == false and lab.reader.enabled, "the lab door waits for everyone's badge")
	var r_at: Vector3 = level.to_local(r.global_position)
	check(r_at.z < level.to_local(lab.reader.global_position).z - 0.8 and r_at.z < SecurityFloor.DOORS["SECLAB-B"].z - 0.9, "he waits past the door, so the reader is on the crew's side of him, not behind him")
	check(p.inventory.has("visitor_badge") and _game().visitor_badge_no == "VIS-01", "started on its own, Level 2 clips a visitor badge on the player")
	p.inventory.remove("visitor_badge")
	lab.reader.interact(p)
	await _frames(3)
	check(lab.badged.is_empty() and level.db.run_silent("SELECT * FROM badge_log WHERE badge_id LIKE 'VIS-%'").is_empty(), "with no visitor badge on, the reader logs nothing")
	check(level.hud._notice.text == Level2Lab.DENIED_NO_BADGE, "and the reader says why: access denied, no badge read")
	p.inventory.add("visitor_badge")
	lab.reader.interact(p)
	await _frames(3)
	var swipes: Array = level.db.run_silent("SELECT * FROM badge_log WHERE door = 'SECLAB-B' AND badge_id LIKE 'VIS-%'")
	check(swipes.size() == 1 and str(swipes[0]["time"]).begins_with("1997-10-16"), "the swipe is in badge_log: the crew's own badge, at her door, tonight")
	check(swipes.size() == 1 and swipes[0]["badge_id"] == _game().visitor_badge_no, "the reader logs the number on the player's own badge")
	check(await _until(func(): return level.doors["SECLAB-B"].is_open, 10.0), "once everyone has badged, the door opens")
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-21.5, 0.1, -10.5)))
	check(await _until(func(): return lab.phase == "locked", 40.0), "with everyone inside and Rourke out, the door locks")
	check(level.doors["SECLAB-B"].is_open == false and lab.terminal.locked, "locked in, and her terminal is locked too")
	# Augustine, 2026-11-05: a few beats after he frames the crew, nobody's at a terminal;
	# every view turns to him at the door for a moment; he sneaks in while still talking.
	level.terminal_ui.open(lab.terminal, p)
	check(await _until(func(): return level.hud._subtitle.text.contains("hurt Dr. Vale"), 40.0), "on the radio, he tells WARDEN the contractors hurt her")
	check(level.terminal_ui.visible, "for a few beats, the player is still at her terminal")
	check(await _until(func(): return not level.terminal_ui.visible, 10.0), "then the player is put off her terminal")
	check(await _until(func(): return p.input_locked, 5.0), "and can't move for a moment")
	check(await _until(func(): return not p.input_locked, 10.0) and lab._talking, "then can move again while he's still talking")
	var to_him: Vector3 = r.global_position - p.global_position
	var facing: Vector3 = -p.global_basis.z
	check(Vector2(facing.x, facing.z).angle_to(Vector2(to_him.x, to_him.z)) < 0.25, "having been turned to face him at the lab door")
	check(await _until(func(): return level.hud._subtitle.text.contains("Easy SQL"), 40.0), "he gloats through the glass")
	check(await _until(func(): return lab._steps.has("round_back"), 60.0) and lab._talking and level.hud._subtitle.text.contains("Nothing personal"), "and is round at the rear door before he's done, as he signs off")
	check(await _until(func(): return lab.phase == "fight", 60.0), "he comes back in through the rear door")
	check(not level.doors["SECLAB-B-REAR"].is_open, "and the rear door shuts behind him")
	if outcome == "tied":
		await _check_crew_beaten(level, lab, p, r)
	check(level.player.combat.crew == level.crew and r.wounds.shown() == 0, "he starts the fight unhurt")
	p.health = 100000.0  # this test is about what happens to him
	for i in 30:
		if r.state == Rourke.State.DOWN:
			break
		r.take_hit(p)
		await _frames(2)
	check(r.state == Rourke.State.DOWN, "struck enough times, he goes down")
	check(r.wounds.shown() == Injuries.SPOTS.size(), "beaten, every wound shows on him")
	check(r.get_prompt(p) == "[X] Finish it", "with no cable, there's no way to tie him up")
	r.interact(p)
	check(r.state == Rourke.State.DOWN, "and pressing E does nothing")
	match outcome:
		"killed":
			r.interact_alt(p)
		"tied":
			lab.cable_holders[level.players.id_of(p)] = true  # carried up from the server floor
			check(r.get_prompt(p).contains("Tie him up"), "carrying cable from the server floor, you can tie him up")
			r.interact(p)
		"untied":
			pass
	check(await _until(func(): return lab.fate == outcome, 30.0), "Rourke's fate: %s" % outcome)
	check(_game().rourke_fate == outcome, "the game remembers it, from Level 2")
	check(await _until(func(): return lab.switches.values().all(func(s): return s.enabled) and not lab.terminal.locked, 60.0), "the lockdown starts, and her terminal opens on Rourke's badge")
	var g := _game()
	var ui: TerminalUI = level.terminal_ui
	var miss := func() -> String: return str(g.case_info("lab_door").get("blank", {}).get("miss", ""))
	check(lab.clock_waiting and lab.response_left <= 0.0, "the security response waits for the crew's first query (M2)")
	check(g.current_todo() != "" and not g.current_todo().contains(level.data.lab_answer) and not g.current_todo().contains(level.data.lab_zone + "'"), "the to-do names no answer (%s)" % g.current_todo())
	var screen_text := "\n".join(lab.terminal.transcript)
	check(screen_text.contains("STATUS 'fault'") and screen_text.contains("door card over the bench") and screen_text.contains(".hint") and not screen_text.contains("badge_log") and not screen_text.contains(".help"),
		"the lockdown screen: six lines, the status, the card over the bench, Stuck? Type .hint, and no badge_log (T1)")
	check(screen_text.contains("[lb]SYSOP[rb]: two conditions?"), "the two-conditions tip is SYSOP's, not the system's")
	check(g.current_case() == "lab_door" and g.case_info("lab_door").title == Level2Lab.LAB_CASE, "the lockdown opens the lab door's case page")
	check(g.case_query("lab_door").begins_with("SELECT id FROM ") and g.case_info("lab_door").blank.prompt == Level2Lab.LAB_SLOT and g.pieces_total("lab_door") == 3,
		"its query, its three pieces, and the slot for the lab door's controller (T2-T6)")
	# WARDEN's recorded lines, at the moments on their cards.
	var heard: Array[String] = level.hud.heard
	check(not lab.logged_in, "her terminal hasn't taken Rourke's badge until someone uses it")
	lab.switches[level.data.lab_answer].interact(p)
	await _frames(3)
	check(level.hud._notice.text == Level2Lab.NO_POWER % level.data.lab_answer and not level.doors["SECLAB-B"].is_open and not heard.has("l2_no_badge"),
		"a switch pressed before the terminal finds the controller has no power (T11, M3)")
	lab.terminal.interact(p)
	check(await _until(func(): return lab.logged_in, 5.0), "sitting down at her terminal logs it in on Rourke's badge")
	check(g.has_piece("lab_door", "table") and g.has_piece("lab_door", "status") and not g.has_piece("lab_door", "zone"), "her screen gives the table and the status; the zone is on the card (T3-T5)")
	check(await _until(func(): return heard.has("l2_login") and heard.has("l2_selftest"), 40.0) and heard.find("l2_login") < heard.find("l2_selftest"),
		"WARDEN greets Mr. Rourke, then reads out its self-test")
	check(lab.response_left <= 0.0, "sitting down doesn't start the clock")
	ui.open(lab.terminal, p)
	ui.run("SELECT COUNT(*) FROM door_controllers")
	check(not lab.clock_waiting and lab.response_left > Level2Lab.RESPONSE_TIME - 5.0 and lab.clock.text.begins_with("RESPONSE  "), "the first query sends the security response, and the clock over the door counts down (M2)")
	ui.close()
	if outcome == "killed":
		# Too slow: the response arrives, and the lab's controllers are re-keyed.
		var old_zone: String = level.data.lab_zone
		lab._card._note_clues()
		check(g.case_info("lab_door").clues.any(func(k): return k.text.contains("zone " + old_zone)), "reading the lab's door card notes its zone")
		g.collect_piece("lab_door", "zone", "The door card over the bench")
		lab.response_left = 0.2
		check(await _until(func(): return lab.phase == "caught", 5.0), "when the clock runs out, the crew is caught")
		check(await _until(func(): return lab.phase == "escape", 20.0) and lab.clock_waiting and lab.response_left <= 0.0, "and the escape starts over, the clock waiting for the next query")
		var new_zone: String = level.data.lab_zone
		check(new_zone != old_zone and lab.zone == new_zone, "the lab's controllers are re-keyed to another zone (%s to %s)" % [old_zone, new_zone])
		check(lab._plate.text.contains("ZONE " + new_zone) and lab._card.plain_text().contains("zone " + new_zone), "the door plate and the card inside show the new zone")
		check(lab.switches.keys() == level.data.lab_switches and lab.switches.values().all(func(s): return s.enabled) and not lab.powered, "the switches carry the new zone's ids, unpowered again")
		check(not g.has_piece("lab_door", "zone") and g.case_info("lab_door").blank.filled == "", "the zone piece and the slot are empty again")
		check(_in_lab_room(level, p), "the crew wakes up inside the lab")
		ui.open(lab.terminal, p)
		ui.run("SELECT * FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % old_zone)
		check(lab.response_left > 0.0, "the next query starts the clock again")
		check(not lab.door_listed and level.db.run_silent("SELECT * FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % old_zone).is_empty(), "the old zone's answer no longer works")
		ui.close()
		var lab_page: Array = g.case_info("lab_door").clues
		check(lab_page.any(func(k): return k.text.contains("re-keyed")) and not lab_page.any(func(k): return k.text.contains("'%s'" % old_zone) or k.text.contains("zone " + old_zone)),
			"the case page says the zone changed, and nothing on it names the old zone")
		lab._card._note_clues()
		check(g.case_info("lab_door").clues.any(func(k): return k.text.contains("zone " + new_zone)), "the card read again notes the new one")
	var z: String = level.data.lab_zone
	ui.open(lab.terminal, p)
	ui.run("SELECT id, zone, status FROM door_controllers WHERE zone = '%s'" % z)
	check(not lab.door_puzzle.solved, "the zone alone isn't enough")
	check(await _until(func(): return heard.has("l2_found"), 40.0) and heard.count("l2_found") == 1, "the first look at the door controllers: WARDEN logs the query, once")
	var offline: Array = level.db.run_silent("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'offline'" % z)
	if not offline.is_empty():
		check(not _point_at(ui, "id", offline[0].id) and miss.call() == Level2Lab.LAB_OFFLINE, "the zone's 'offline' controller: switched off on purpose (T8)")
	var ok_one: Array = level.db.run_silent("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'ok'" % z)
	if not ok_one.is_empty():
		check(not _point_at(ui, "id", ok_one[0].id) and miss.call() == Level2Lab.LAB_OTHER, "a working controller: not that one (T10)")
	ui.run("SELECT id, zone FROM door_controllers WHERE status = 'fault'")
	var elsewhere: String = level.db.run_silent("SELECT id FROM door_controllers WHERE status = 'fault' AND zone != '%s'" % z)[0].id
	check(not _point_at(ui, "id", elsewhere) and miss.call() == Level2Lab.LAB_ELSEWHERE, "a faulted controller in another zone (T9)")
	check(not _point_at(ui, "zone", z, level.data.lab_answer) and miss.call() == Level2Lab.LAB_ROW, "the right row's zone: the blank wants its id (T7)")
	for wrong in lab.switches.keys().filter(func(k): return k != level.data.lab_answer):
		lab.switches[wrong].interact(p)
	await _frames(3)
	check(not level.doors["SECLAB-B"].is_open and level.hud._notice.text.contains("NO POWER"), "still unpowered: guessing a switch does nothing")
	ui.run("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'fault'" % z)
	check(lab.door_listed and not lab.door_puzzle.solved and not lab.powered, "zone AND status lists the lab door's controller; the switches wait for it to be pointed at")
	check(_point_at(ui, "id", level.data.lab_answer) and lab.door_puzzle.solved and lab.powered, "pointing at its id finds it, and the reset circuit has power")
	check(g.case_info("lab_door").clues.any(func(k): return k.text.contains(level.data.lab_answer)), "SYSOP's answer goes on the lab door's page")
	ui.close()
	for wrong in lab.switches.keys().filter(func(k): return k != level.data.lab_answer):
		var ok_row: bool = level.db.run_silent("SELECT status FROM door_controllers WHERE id = '%s'" % wrong)[0]["status"] == "ok"
		lab.switches[wrong].interact(p)
		await _frames(3)
		check(not level.doors["SECLAB-B"].is_open, "the wrong switch doesn't open the door")
		var said := "l2_panel_ok" if ok_row else "l2_panel_wrong"
		check(await _until(func(): return heard.has(said), 40.0), "WARDEN on %s %s: %s" % ["a working controller's switch" if ok_row else "the wrong faulted switch", wrong, said])
		lab.switches_locked_until = 0.0
	lab.switches[level.data.lab_answer].interact(p)
	check(await _until(func(): return level.doors["SECLAB-B"].is_open, 5.0), "the right switch resets it, and the door opens")
	check(await _until(func(): return heard.has("l2_exit_open"), 40.0), "and WARDEN notes the exit unlocked")
	check(_game().case_info("lab_door").solved and _game().case_info("lab_door").how.contains(level.data.lab_answer), "and the lab door's case is solved")
	var after := "\n".join(Array(lab.terminal.transcript) + lab.terminal.boot_lines)
	check(lab.terminal.policy and after.contains("Session: GUEST (lockdown mode, read only)") and after.contains(TerminalPolicy.BOOT_LINE) and level.lab_open,
		"Rourke's session is over: her terminal reboots as a guest's, under the policy")
	level.terminal_ui.open(lab.terminal, p)
	level.terminal_ui.run("SELECT * FROM guards")
	check(lab.terminal.transcript[-1].contains("42501"), "and won't list the whole guard roster any more")
	level.terminal_ui.close()
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-3, 0.1, 8.0)))
	check(await _until(func(): return lab.phase == "done" and not level.booth.locked, 20.0), "out of the lab, it's over, and the night desk terminal works")
	check(await _until(func(): return heard.has("l2_sealed"), 40.0), "WARDEN seals the floor as the crew steps out")
	check(heard.has("l2_lockdown_tied") == (outcome == "tied") and (outcome != "tied" or heard.find("l2_lockdown_tied") < heard.find("l2_sealed")),
		"and only if Rourke was left tied, the lockdown is signed by him first (%s)" % outcome)
	check(not level.watcher.active, "the Watcher stays still: it's quiet until Pike")
	if outcome == "untied":
		check(await _until(func(): return not r.visible, 30.0), "left untied, he's gone soon after")
	else:
		await _frames(30)
		check(r.visible == (outcome == "killed" or outcome == "tied"), "tied or dead, he's still lying there for now")
	Engine.time_scale = 1.0
	level.queue_free()
	await process_frame


## The news ending reads the script's whole l2_news scene, in its order: the arrest,
## Maddison's "They were framed!", then the weather.
func test_news_ending_lines() -> void:
	print("Level 2 lab: the news ending reads the whole report")
	var news := NewsEnding.new()
	root.add_child(news)
	Engine.time_scale = 8.0
	var done := [false]
	news.finished.connect(func(): done[0] = true)
	news.run()
	check(await _until(func(): return news.retry.visible, 150.0), "the radio report plays to the end")
	news.skip()
	Engine.time_scale = 1.0
	var want := VoiceLines.ids_in_scene("l2_news")
	check(news.heard == want, "every line of the script's news scene, in the script's order %s" % [news.heard])
	check(want.size() == 7 and want.has("l2_news_6") and want.has("l2_news_7") and want.back() == "l2_news_5", "all seven, with the weather last")
	check(VoiceLines.get_line("l2_news_4")["text"].contains("arrested") and VoiceLines.get_line("l2_news_6")["text"].contains("framed"),
		"Maddison's arrest, and her \"They were framed!\", are on the air")
	check(not load("res://scripts/combat/news_ending.gd").get_script_constant_map().has("RADIO"), "the ending keeps no copy of its own lines")
	await _until(func(): return done[0], 5.0)
	news.queue_free()
	await process_frame


## Solo, Rourke downs the player, which is the whole crew: the news says the frame
## worked, then the fight starts over in the lab.
func _check_crew_beaten(level: Node, lab: Level2Lab, p: Player, r: Rourke) -> void:
	r.hits_left -= 2
	await _frames(2)
	check(r.wounds.shown() > 0 and r.wounds.speed_scale() < 1.0, "hit, he shows it: torn jacket, blood, a limp")
	p.health = 10.0
	check(await _until(func(): return level.get_node_or_null("NewsEnding") != null, 20.0), "he downs the crew, and the morning paper comes up")
	var news: NewsEnding = level.get_node("NewsEnding")
	check(news.paper != null and NewsEnding.HEADLINE.contains("IT CONTRACTORS"), "the frame worked: the paper says the crew killed her")
	check(lab.phase == "fight" and _game().rourke_fate == "unknown", "the story doesn't move on")
	var net = root.get_node("Net")
	net.profile.earned.erase("secret:ending_news")
	news.skip()
	check(await _until(func(): return level.get_node_or_null("NewsEnding") == null and p.health == 100.0, 20.0), "then you come to, healed")
	check(await _until(func(): return net.profile.earned.has("secret:ending_news"), 5.0), "seeing the news ending earns its secret")
	check(_in_lab_room(level, p) and r.hits_left == r.max_hits and r.wounds.shown() == 0, "back in the lab, and the fight starts over with him unhurt")
	await _frames(30)


## Co-op fighting: the client's own machine blocks, goes down and gets helped up.
## The Custodian in co-op: the host runs it, its grab lands on the client's own
## machine, a teammate's strike or a power cut (run on every machine) frees them,
## and a client's strike reaches the host.
func test_coop_custodian() -> void:
	print("Co-op: the Custodian")
	_game().new_run(4)
	var worlds := await _coop_worlds(1)
	var machines := await _coop_load(worlds, "res://scenes/level_1.tscn")
	var host = machines[0]
	var client = machines[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	var puppet: Node3D = host.players.puppet(client_id)
	# On the far side of the client from the host, so the client is the nearest.
	var away: Vector3 = puppet.global_position - host.player.global_position
	away.y = 0.0
	var at: Vector3 = puppet.global_position + (away.normalized() if away.length() > 0.1 else Vector3.RIGHT) * 1.2
	var bots := []
	for l in machines:
		var c := Custodian.new()
		c.name = "Custodian"
		c.position = l.to_local(at)
		l.add_child(c)
		c.set_bay(at + Vector3(0, 0, -40))  # far off: this test is about the grab, not the bay
		l.sync.replicate(c, c.sync_properties())
		bots.append(c)
	host.sync._synchronizers.back().set_visibility_for(client_id, true)  # a level's net_setup does this at the start
	var hc: Custodian = bots[0]
	var cc: Custodian = bots[1]
	host.sync.run_on(hc, "activate", [])
	check(await _until(func(): return client.player.combat.grabbed_by == cc, 4.0), "the host's Custodian grabs the client, on the client's own machine")
	check(hc.held == puppet and client.player.input_locked, "held, the client can't move")
	await _frames(30)
	check(client.player.global_position.distance_to(cc.grab_point()) < 0.6, "and is carried where it goes")
	for i in Custodian.STRIKES_TO_FREE:
		hc.take_hit(host.player)
	await _frames(10)
	check(hc.held == null and client.player.combat.grabbed_by == null and not client.player.input_locked, "the host strikes it enough, and the client is free")
	check(await _until(func(): return hc.held == puppet, 6.0), "it shudders, then grabs the client again")
	await _frames(10)
	host.sync.run_on(hc, "set_powered", [false])
	await _frames(10)
	check(not hc.powered and not cc.powered and cc.state == "off", "its power cut by code, it's dead on every machine")
	check(hc.held == null and not client.player.input_locked, "and the client is dropped")
	var before := hc.strikes
	var clangs := [hc, cc].map(func(c): return c.get_node("FightSounds").heard.size())
	cc.take_hit(client.player)
	await _frames(10)
	check(hc.strikes == before + 1, "a client's strike reaches the host, which runs it")
	check([hc, cc].map(func(c): return c.get_node("FightSounds").heard.size()) == clangs.map(func(n): return n + 1)
		and [hc, cc].all(func(c): return c.get_node("FightSounds").heard.back() == "punch_metal"), "and both machines hear the punch land on it, once")
	check(cc.strikes == hc.strikes and cc.wounds.shown() == hc.wounds.shown(), "and every machine shows the same wounds")
	await _coop_close(worlds)


## v0.9-beta2: a client walking into Rourke or the Custodian (held click and WASD)
## dragged them about on the host, so for everyone, and the story stalled. A
## teammate's body on the host goes where their machine says, so it mustn't push
## the NPCs the host runs (LevelSync.SHOVE_PROOF).
func test_coop_npcs_unshoved() -> void:
	print("Co-op: a teammate can't shove an NPC about")
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var levels := await _coop_load(worlds, "res://scenes/level_1.tscn")
	_lower_chapters_read(levels)
	var host = levels[0]
	var client = levels[1]
	var p: Player = client.player
	host.player.global_position = Vector3(8, 0.1, 11.5)
	host.rourke.state = host.rourke.State.IDLE
	host.rourke.global_position = Vector3(-3, 0, 5)
	await _frames(20)
	p.local_control = false
	p.global_position = Vector3(-3, 0.1, 6.2)
	p.rotation.y = 0.0  # facing him
	await _frames(3)
	var start: Vector3 = host.rourke.global_position
	var met := false
	for f in 240:  # four seconds of walking into him while turning the view
		p.controls.move = Vector2(0, -1)
		p.rotation.y += 0.004
		await physics_frame
		met = met or p.global_position.distance_to(start) < 0.8
	p.controls.move = Vector2.ZERO
	check(met, "the client walks right up against Rourke")
	check(host.rourke.global_position.distance_to(start) < 0.05 and client.rourke.global_position.distance_to(start) < 0.05,
		"and can't push him about, on the host or their own screen (moved %.2f m)" % host.rourke.global_position.distance_to(start))
	# Standing in his way doesn't hold up the story either: he walks on.
	p.global_position = Vector3(-1.5, 0.1, 5.0)
	await _frames(3)
	var arrived := [false]
	host.rourke.arrived.connect(func(): arrived[0] = true)
	host.rourke.walk_to(Vector3(0.0, 0, 5.0), true)
	for f in 240:
		await physics_frame
		if arrived[0]:
			break
	check(arrived[0] and host.rourke.global_position.distance_to(Vector3(0, 0, 5)) < 0.5, "a client standing in Rourke's way doesn't stop him getting where he's going")
	p.local_control = true
	await _coop_close(worlds)

	_game().new_run(5)
	worlds = await _coop_worlds(1)
	levels = await _coop_load(worlds, "res://scenes/level_4.tscn")
	host = levels[0]
	client = levels[1]
	await _frames(20)
	var c: Node3D = host.custodian
	start = c.global_position
	p = client.player
	p.local_control = false
	p.global_position = start + Vector3(0.75, 0.1, 0)
	p.look_at(start, Vector3.UP)
	p.rotation.x = 0.0
	p.rotation.z = 0.0
	await _frames(3)
	start = c.global_position
	for f in 240:
		p.controls.move = Vector2(0, -1)
		p.rotation.y += 0.004
		await physics_frame
	p.controls.move = Vector2.ZERO
	check(c.global_position.distance_to(start) < 0.05, "nor drag the Custodian about (moved %.2f m)" % c.global_position.distance_to(start))
	p.local_control = true
	await _coop_close(worlds)


func test_coop_combat() -> void:
	print("Co-op: blocking, going down and helping each other up")
	_game().new_run(3)
	_game().rourke_fate = "killed"
	var worlds := await _coop_worlds(1)
	var machines := await _coop_load(worlds, "res://scenes/level_2.tscn")
	_books_read(machines)  # about something else: no huddle cuts in
	var host = machines[0]
	var client = machines[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	var host_id: int = get_multiplayer(worlds[0].get_path()).get_unique_id()
	for l in machines:
		l.watcher.active = false
	var puppet = host.players.puppet(client_id)
	puppet.take_damage(22.0, "rourke")
	await _frames(10)
	check(is_equal_approx(client.player.health, 78.0), "a hit from the host's Rourke lands on the client's own machine")
	var mate_sounds: SfxCombat = puppet.get_node("FightSounds")
	check(client.player.get_node("FightSounds").heard.has("hurt") and await _until(func(): return mate_sounds.heard.has("hurt"), 2.0),
		"and is heard on both machines: the client's own, and the host's from the client flinching")
	var blocks := []
	host.crew.hit_blocked.connect(func(id, cause): blocks.append([id, cause]))
	var net: Node = root.get_node("/root/Net")
	var real_profile = net.profile
	net.profile = Profile.new()  # in memory, so tests never touch a real save
	for l in machines:
		l.hud._notice.text = ""
	client.player.combat.raise_guard()
	puppet.take_damage(22.0, "rourke")
	await _frames(10)
	check(is_equal_approx(client.player.health, 78.0), "the client's block, on their own machine, catches it")
	check(blocks == [[client_id, "rourke"]], "and the host hears about it, so he can reel")
	check(client.player.get_node("FightSounds").heard.back() == "block" and await _until(func(): return mate_sounds.heard.has("block"), 2.0),
		"the block thuds on both machines")
	check(client.hud._notice.text == (Achievements.NOTICE % Achievements.name_of("achievement:first_block") + "\nUnlocked: High-tops") and host.hud._notice.text == "",
		"the client's first real block unlocks the High-tops for the client only: the host, in the same fight, gets nothing")
	check(net.profile.earned.has(CrewVitals.FIRST_BLOCK), "into the player's own profile")
	client.hud._notice.text = ""
	net.profile = Profile.new()  # the test's machines share one Net, so give the host its own save
	host.player.combat.raise_guard()
	check(host.player.take_damage(22.0, "rourke") == "blocked", "then the host blocks a swing of their own")
	await _frames(10)
	check(host.hud._notice.text == (Achievements.NOTICE % Achievements.name_of("achievement:first_block") + "\nUnlocked: High-tops") and client.hud._notice.text == "" and net.profile.earned.has(CrewVitals.FIRST_BLOCK),
		"and unlocks the High-tops themselves, the client hearing nothing of it")
	net.profile = real_profile
	puppet.take_damage(1000.0, "watcher")
	await _frames(10)
	check(client.player.downed and client.player.input_locked and client.player.health == 0.0, "knocked out: the client is down, not dead")
	check(machines.all(func(l): return l.crew.downed.has(client_id)), "every machine knows")
	check(host.players.puppet(client_id).downed, "the host sees them lying there")
	check(client.player.get_node("FightSounds").heard.back() == "body_fall" and mate_sounds.heard.back() == "body_fall", "and both machines hear them hit the floor")
	# No free hand-ups (Augustine, 2026-11-18): only a first-aid kit gets them up.
	host.player.global_position = puppet.global_position + Vector3(-0.8, 0.1, 0)
	await _frames(5)
	check(puppet.get_prompt(host.player) == "", "with empty hands, there's no helping them up")
	puppet.interact(host.player)
	await _frames(20)
	check(client.player.downed and host.crew.reviving.is_empty(), "pressing E does nothing")
	_kit_in_hands(host.player)
	check(puppet.get_prompt(host.player) == FirstAidCabinet.PATCH_PROMPT, "with a first-aid kit in your hands, you can patch them up")
	puppet.interact(host.player)
	check(await _until(func(): return not client.player.downed, CrewVitals.KIT_TIME + 2.0) and not client.player.input_locked and client.player.health == PlayerCombat.MAX_HEALTH,
		"patched up, the client is back on their feet")
	check(machines.all(func(l): return l.crew.downed.is_empty()), "and nobody is down anywhere")
	var downs := []
	for l in machines:
		l.crew.crew_down.connect(func(cause): downs.append(cause))
	var client_puppet_on_host = puppet
	client_puppet_on_host.take_damage(1000.0, "watcher")
	await _frames(10)
	check(downs.is_empty() and not host.player.downed, "one down, one standing: the crew isn't beaten")
	host.player.take_damage(1000.0, "watcher")
	await _frames(10)
	check(downs == ["watcher", "watcher"], "the last one standing goes down: every machine hears the crew is down")
	check(await _until(func(): return not host.player.downed and not client.player.downed and host.player.health == 100.0 and client.player.health == 100.0, 10.0),
		"and everyone comes to at the checkpoint")
	check(machines.all(func(l): return l.crew.downed.is_empty()), "with nobody left down")
	puppet.take_damage(1000.0, "watcher")
	await _frames(10)
	check(client.player.combat.bleed_left > 60.0, "down, you have a good while before you pass out (long enough to come back up the stairs)")
	client.player.combat.bleed_left = 0.05
	check(await _until(func(): return machines.all(func(l): return l.crew.unconscious.has(client_id)), 10.0), "left down too long, you pass out, and every machine knows")
	await _frames(30)
	check(client.player.downed and client.player.combat.unconscious and client.player.health == 0.0 and machines.all(func(l): return l.crew.downed.has(client_id)),
		"but you're still lying there: no trip back to the checkpoint")
	check(client.hud._notice.text == PlayerCombat.OUT_NOTICE, "and you're told your crew can still help you up")
	var out_dim: ColorRect = client.hud.find_child("OutDim", true, false)
	check(out_dim != null and (out_dim.color.a < 0.05 if client.player.combat.watching() else out_dim.color.a > 0.05),
		"the view goes dark while you're out, unless you're watching a teammate (Co-op's spectate camera)")
	check(machines.all(func(l): return not l.crew.is_present(client_id) and l.crew.present_ids() == [host_id]), "out cold, you no longer hold the crew up: the rest can go on")
	# The host comes over with a kit: it takes a while, standing by them.
	host.player.global_position = puppet.global_position + Vector3(-0.8, 0.1, 0)
	await _frames(5)
	_kit_in_hands(host.player)
	check(puppet.get_prompt(host.player) == FirstAidCabinet.PATCH_PROMPT, "a teammate with a kit can still bring them round")
	puppet.interact(host.player)
	await _frames(20)
	check(client.player.downed and machines.all(func(l): return l.crew.reviving.has(client_id)), "but it takes a moment")
	check(host.crew._revive_bar != null and host.crew._revive_bar.visible and host.crew._revive_bar.value > 0.0, "with a bar filling for the one helping")
	check(puppet.get_prompt(host.player) == "", "and no prompt while they're at it")
	host.player.global_position = puppet.global_position + Vector3(-CrewVitals.REVIVE_RANGE - 2.0, 0.1, 0)
	check(await _until(func(): return machines.all(func(l): return not l.crew.reviving.has(client_id)), 2.0), "walk off and it stops")
	check(client.player.downed and not host.crew._revive_bar.visible, "they stay out, and the bar goes")
	check(host.player.inventory.has(FirstAidCabinet.ITEM), "and they keep the kit")
	host.player.global_position = puppet.global_position + Vector3(-0.8, 0.1, 0)
	await _frames(5)
	puppet.interact(host.player)
	check(await _until(func(): return not client.player.downed, CrewVitals.KIT_TIME + 2.0), "stay with them, and they come round")
	check(client.player.health == PlayerCombat.MAX_HEALTH and not client.player.combat.unconscious and not client.player.input_locked, "back on their feet, at full health")
	check(machines.all(func(l): return l.crew.downed.is_empty() and l.crew.unconscious.is_empty()), "and nobody is down or out anywhere (host is %d)" % host_id)
	# With no kit, out cold stays out cold until the next floor.
	puppet.take_damage(1000.0, "watcher")
	await _frames(10)
	client.player.combat.bleed_left = 0.05
	check(await _until(func(): return host.crew.unconscious.has(client_id), 5.0), "out cold again, and no kit left")
	for l in machines:
		l.crew._on_floor_entered(l)
	await _frames(10)
	check(not client.player.downed and client.player.health == PlayerCombat.MAX_HEALTH and not client.player.input_locked and machines.all(func(l): return l.crew.downed.is_empty() and l.crew.unconscious.is_empty()),
		"at the next floor, they come to on their feet")
	# Everyone down or out: the crew is beaten.
	downs.clear()
	puppet.take_damage(1000.0, "watcher")
	await _frames(10)
	client.player.combat.bleed_left = 0.05
	check(await _until(func(): return host.crew.unconscious.has(client_id), 5.0) and downs.is_empty(), "one out cold, one standing: the crew isn't beaten")
	host.player.take_damage(1000.0, "watcher")
	await _frames(10)
	check(downs == ["watcher", "watcher"], "the last one standing goes down: with the rest down or out, the crew is down")
	check(await _until(func(): return not host.player.downed and not client.player.downed and not client.player.combat.unconscious, 10.0),
		"and everyone comes to at the checkpoint")
	await _coop_close(worlds)


## A first-aid kit in `p`'s hands.
func _kit_in_hands(p: Player) -> void:
	p.inventory.add(FirstAidCabinet.ITEM)
	p.inventory.use_slot(p.inventory.hotbar.find(FirstAidCabinet.ITEM))


## Co-op in Vale's lab: everyone has to badge in, and the cable is held by whoever carried it up.
func test_coop_level_2_lab() -> void:
	print("Co-op: Level 2 lab with a host and a client")
	_game().new_run(9)
	var worlds := await _coop_worlds(1)
	var machines := await _coop_load(worlds, "res://scenes/level_2.tscn")
	_books_read(machines)  # about something else: no huddle cuts in
	var host = machines[0]
	var client = machines[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	Engine.time_scale = 4.0
	host.player.input_locked = true
	check(await _until(func(): return machines.all(func(l): return l.lab.phase == "badge"), 90.0), "Rourke leads both players to the lab door")
	client.lab.reader.interact(client.player)
	await _frames(10)
	check(machines.all(func(l): return l.lab.badged.size() == 1 and not l.doors["SECLAB-B"].is_open), "one badge in, the door waits for the other player")
	host.lab.reader.interact(host.player)
	check(await _until(func(): return machines.all(func(l): return l.doors["SECLAB-B"].is_open), 10.0), "with both badged in, it opens on every machine")
	check(machines.all(func(l): return l.db.run_silent("SELECT * FROM badge_log WHERE badge_id LIKE 'VIS-%'").size() == 2), "both visitor badges are in badge_log on every machine")
	check(machines.all(func(l): return l.db.run_silent("SELECT badge_id FROM badge_log WHERE badge_id LIKE 'VIS-%' ORDER BY badge_id").map(func(r): return r["badge_id"]) == ["VIS-01", "VIS-02"]), "each player's own badge number is logged, in player order")
	for l in machines:
		l.lab.cable_holders[client_id] = true  # the client carried the server floor's coil up
	var holder: Node = host.players.puppet(client_id)
	check(machines.all(func(l): return l.lab.cable_holders.has(client_id)) and host.lab.rourke.can_tie.call(holder) and not host.lab.rourke.can_tie.call(host.player),
		"the client took the cable: only they can tie Rourke up")
	Engine.time_scale = 1.0
	await _coop_close(worlds)


func _doc(level: Node, title_part: String) -> Node:
	for d in level.find_children("*", "Document", true, false):
		if d.title.contains(title_part):
			return d
	return null


func _doc_has(level: Node, text: String) -> bool:
	return level.find_children("*", "Document", true, false).any(func(d): return d.plain_text().contains(text))


## Level 0's clues live on paper in the lobby, and copy into the notebook.
func _check_l0_documents(level: Node) -> void:
	check(_doc_has(level, "memo_fragments") and _doc_has(level, "piece_no"), "the scanner card names the scraps table and the column that numbers them")
	check(not level.desk_terminal.boot_lines.any(func(l): return l.contains("memo_fragments")), "the terminal no longer names the table: it's on the card")
	var todo: Array = _game().notebook_todo.map(func(t): return t.text)
	check(todo.has(level.OBJ_ORDER) and todo.find(level.OBJ_ORDER) > todo.find(level.OBJ_MEMO) \
		and _game().notebook_todo.filter(func(t): return t.text.contains("memo")).all(func(t): return t.done), "the to-do list adds sorting the memo after reading it, and ticks both off (%s)" % [todo])
	check(_game().ticket().tasks.any(func(t): return t.filled.contains("memo_fragments")), "the job ticket records which table the crew rebuilt the memo from")
	check(Array(level.desk_terminal.transcript).all(func(l): return not TerminalUI._plain(l).strip_edges().begins_with("WARDEN:")), "no tips from WARDEN on the front desk terminal")
	var tips: Array = Array(level.desk_terminal.transcript).filter(func(l): return TerminalUI._plain(l).begins_with("[SYSOP]: "))
	check(tips.size() >= 3, "SYSOP gives the tips (%d lines)" % tips.size())
	var brochure := _doc(level, "ScanRight")
	var reader: DocumentReader = brochure.open_reader(level.player)
	check(reader.visible and level.player.input_locked, "reading a document holds the player still")
	var i: int = brochure.lines().map(func(l): return l.get("filled", "")).find("memo_fragments")
	check(i >= 0, "the table name is handwritten in the brochure's blank")
	var before: int = _game().notebook_written.size()
	check(not reader.write_note(i) and _game().notebook_written.size() == before, "a document line no case needs isn't written down")
	check(level.hud._notice.text == NotebookPages.NOT_NEEDED, "and the notice says so: %s" % level.hud._notice.text)
	check(reader.view.kind == "brochure" and reader.view.body.get_child_count() >= brochure.lines().size(), "the reader shows it on a brochure page, line by line")
	reader.view.copy_requested.emit(brochure.lines()[i].text)
	check(not reader._note_label.visible and _game().notebook_written.size() == before, "pressing + note on the page asks for no name, and writes nothing down")
	check(not reader.write_note(brochure.lines().size()) and not reader.write_note(brochure.lines().map(func(l): return l.text).find("")), "blank or missing lines can't be copied")
	reader.close()
	check(not level.player.input_locked, "putting the document down gives the controls back")
	# SYSOP's lines keep their name when copied off the terminal.
	level.terminal_ui.run(".hint")
	var t: Array[String] = level.desk_terminal.transcript
	check(level.desk_terminal.transcript_kinds[t.size() - 1] == "hint" and TerminalUI._plain(t[t.size() - 1]).begins_with("[SYSOP]: "), "a .hint answer comes from SYSOP and copies with its name")


## Level 1: the table name is on the card at the controller racks; the reminders sit by the terminal.
func _check_l1_documents(level: Node) -> void:
	check(_doc_has(level, "door_controllers") and not _doc_has(level, "zone %s" % level.zone), "the rack card names the controller table, never the stuck doors' zone")
	check(_doc_has(level, "'fault'") and _doc_has(level, "'offline'") and _doc_has(level, "- H.M."), "Mercer's note explains fault vs offline")
	check(not level._self_test_lines().any(func(l): return l.contains("door_controllers")), "the self-test no longer names the table: it's on the card")
	check(Array(level.terminal.transcript).all(func(l): return not TerminalUI._plain(l).strip_edges().begins_with("WARDEN:")), "no tips from WARDEN on the Server Room A terminal")
	check(Array(level.terminal.transcript).any(func(l): return TerminalUI._plain(l).begins_with("[SYSOP]: that's the one")), "SYSOP confirms the controller")
	check(_game().current_todo() != "" and not _game().current_todo().contains(level.answer), "the to-do names the task, never the answer (%s)" % _game().current_todo())
	for d in level.find_children("*", "Document", true, false):
		if d.title == "Reminders":
			check(level.terminal.global_position.distance_to(d.global_position) < 1.5, "%s is on the terminal desk" % d.title)
			# A flat paper's text runs up its local -Z, its foot towards +Z (Document.place):
			# the foot towards the room, the top at the terminal and wall.
			check((d.global_basis * Vector3.BACK).z < -0.9, "%s reads the right way up from the room, so it isn't spun round as you pick it up" % d.title)
		elif d.title == "SYSLOG PRINTOUT":
			check((d.global_basis * Vector3.BACK).z > 0.9, "the syslog printout reads the right way up from the room, not from the wall")


func _game() -> Node:
	return root.get_node("Game")


## Point at the newest cell on `ui`'s screen in `column` holding `value`, in a
## row whose text has `row_has` (click to solve). True if it filled a slot.
func _point_at(ui: TerminalUI, column: String, value: String, row_has: String = "") -> bool:
	var lines: Array = ui.noteable_lines()
	for i in range(lines.size() - 1, -1, -1):
		if row_has != "" and not str(lines[i].text).contains(row_has):
			continue
		var cells: Array = lines[i].get("cells", [])
		for j in cells.size():
			if str(cells[j].column).to_lower() == column.to_lower() and str(cells[j].value) == value:
				return ui.use_cell(i, j)
	return false


func test_wing_seeds_in_order() -> void:
	print("Wing seeds in one database")
	var lobby: String = Level0Data.build(1).sql
	var ok := true
	for seed_value in 20:
		var db := FacilityDB.new()
		ok = ok and db.add_wing("level_0", lobby)
		ok = ok and db.add_wing("level_1", Level1Data.build(seed_value).sql)
		ok = ok and db.add_wing("level_2", Level2Data.build(seed_value).sql)
		var ids := db.run_silent("SELECT id FROM doors").map(func(r): return r["id"])
		ok = ok and ids.has("LOBBY-FRONT") and ids.has("SRA-EXIT") and ids.has("SEC-EXIT")
	check(ok, "Level 0, 1 and 2 seeds load into one database in order on every seed")
	var clash := FacilityDB.new()
	clash.add_wing("level_0", lobby)
	print("  (expected error below: a wing reusing another wing's door id)")
	check(not clash.add_wing("bad", "INSERT INTO doors VALUES ('LOBBY-FRONT', 'dup', 'L', 0, 0);"),
		"a wing reusing another wing's door id fails loudly")


func test_reset_keeps_earlier_wings() -> void:
	print("Reset restores the last checkpoint")
	var db := FacilityDB.new()
	db.add_wing("level_0", Level0Data.build(3).sql)
	db.run_silent("UPDATE doors SET locked = 0 WHERE id = 'LOBBY-FRONT'")
	db.add_wing("level_1", Level1Data.build(3).sql)
	db.run_silent("UPDATE door_controllers SET status = 'ok'")
	db.run_silent("DELETE FROM memo_fragments")
	db.reset()
	check(db.run_silent("SELECT * FROM door_controllers WHERE status = 'fault'").size() > 0, "reset restores this wing's tables")
	check(db.run_silent("SELECT * FROM memo_fragments").size() == 7, "reset restores earlier wings' tables too")
	check(int(db.run_silent("SELECT locked FROM doors WHERE id = 'LOBBY-FRONT'")[0]["locked"]) == 0,
		"reset keeps what earlier wings changed before the checkpoint")


## A dressed floor's polish (ambient occlusion, bounce light, reflections) is on
## while players are on it, and only then: every floor shares the World's
## Environment, and building the ground floor used to switch it on for good.
func test_floor_polish() -> void:
	print("Each floor's own polish")
	_game().new_run(5)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	_lower_chapters_read([world])
	for i in 10:
		await physics_frame
	var env: Environment = world.environment
	var ground = world.current
	check(ground.wing_id == "level_0" and ground.get("polished") == true and env.ssao_enabled and env.ssil_enabled and env.ssr_enabled, "the ground floor is dressed and polished while the crew is on it")
	var nine_at := -1
	var route: Array = load("res://scripts/world/world.gd").ROUTE
	for i in route.size():
		if route[i].key == "level_5":
			nine_at = i
	var nine = world.load_wing(nine_at)
	check(nine.get("polished") != true and env.ssao_enabled and env.ssr_enabled, "building floor 9 ahead leaves the ground floor's look alone")
	world.enter_wing(nine_at)
	for i in 3:
		await physics_frame
	check(world.current == nine and not env.ssao_enabled and not env.ssil_enabled and not env.ssr_enabled, "on floor 9 the ground floor's ambient occlusion, bounce light and reflections are off")
	world.queue_free()
	await process_frame


## The next floor's scene is read on another thread once players reach a floor, so
## building it mid-play (prepare_next) doesn't also wait on the disk and the script
## compiler; the request is taken up when the floor is built, not left behind.
func test_world_prefetch() -> void:
	print("The next floor's scene is read ahead")
	_game().new_run(5)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	_lower_chapters_read([world])
	for i in 5:
		await physics_frame
	var route: Array = load("res://scripts/world/world.gd").ROUTE
	var last: int = route.size() - 1
	var path: String = route[last].scene
	world.prefetch(last)
	var asked := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
	check(asked or ResourceLoader.has_cached(path), "reading a floor ahead starts it on another thread (or it's already read)")
	var wing = world.load_wing(last)
	check(wing != null and wing.wing_id == route[last].key and wing.scene_file_path == path, "the floor read ahead builds as usual")
	check(ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "and the read-ahead is taken up, not left waiting")
	world.prefetch(last)
	check(ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE, "a floor already built isn't read again")
	world.queue_free()
	await process_frame


## Building the next floor mid-play (prepare_next -> load_next) spreads it over
## frames: the geometry in the first, then one step a frame (occluders, navigation,
## first-aid cabinets). It ends with the same floor as one built at once, the
## cabinets in the same places, and a floor players walk into is finished first.
## (Godot's own "@Node@12" names are left out of the comparison: they never match,
## and so are one-shot sounds, which a flickering tube plays at random.)
func test_world_staged_build() -> void:
	print("The next floor builds a step a frame")
	var plain := RegEx.create_from_string("(n\\d+_|@)([A-Za-z0-9]+)(@\\d+)?")
	var snapshot := func(wing: Node) -> Array:
		var out := []
		for n in wing.find_children("*", "", true, false):
			# A one-shot sound (a tube's random crackle) comes and goes with the clock.
			if n is AudioStreamPlayer3D and n.finished.is_connected(n.queue_free):
				continue
			out.append(plain.sub(str(wing.get_path_to(n)), "$2", true))
		for c in wing.find_children("KitCabinet*", "FirstAidCabinet", false, false):
			out.append("%s@%s" % [c.name, c.position.snapped(Vector3.ONE * 0.01)])
		out.sort()
		return out
	_game().new_run(5)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	_lower_chapters_read([world])
	for i in 5:
		await physics_frame
	world.load_next(world.current)
	var wing = world.wings.get("level_1")
	check(wing != null and not wing.is_built() and wing.geo.navigation_mesh == null and wing.find_children("KitCabinet*", "FirstAidCabinet", false, false).is_empty(),
		"the frame that starts the next floor builds only its geometry (and fixes its names)")
	var left: Array[int] = [wing._build_steps.size()]
	while not wing.is_built() and left.size() < 20:
		await process_frame
		left.append(wing._build_steps.size())
	var one_a_frame := true
	for i in range(1, left.size()):
		one_a_frame = one_a_frame and left[i - 1] - left[i] <= 1
	check(wing.is_built() and one_a_frame and left.size() - 1 == left[0], "then one step a frame, %d in all (%s)" % [left[0], left])
	check(wing.geo.navigation_mesh != null and not wing.find_children("KitCabinet*", "FirstAidCabinet", false, false).is_empty(), "with its navigation and first-aid cabinets in place")
	await process_frame
	var staged: Array = snapshot.call(wing)
	world.queue_free()
	await process_frame
	# The same floor, the same run, built all at once.
	_game().new_run(5)
	world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	_lower_chapters_read([world])
	for i in 5:
		await physics_frame
	wing = world.load_wing(1)
	check(wing.is_built(), "a floor built at once is finished there and then")
	for i in left.size() + 1:
		await process_frame
	var whole: Array = snapshot.call(wing)
	if staged != whole:
		print("    only spread: %s" % str(staged.filter(func(x): return not whole.has(x)).slice(0, 8)))
		print("    only at once: %s" % str(whole.filter(func(x): return not staged.has(x)).slice(0, 8)))
	check(staged == whole, "and it ends with the same floor: every node and every cabinet's place (%d nodes)" % whole.size())
	world.load_next(wing)
	world.enter_wing(2)
	check(world.current.wing_id == "level_2" and world.current.is_built(), "walking into a floor still building finishes it first")
	world.queue_free()
	await process_frame


func test_world() -> void:
	print("World")
	_game().new_run(5)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	_lower_chapters_read([world])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	var lobby = world.current
	check(lobby != null and lobby.wing_id == "level_0" and lobby.active, "the World starts in the lobby wing")
	check(world.player.global_position.z > 14.0 and world.player.global_position.y > 0.3, "players start in the van")
	check(not world.wings.has("level_1"), "Server Room A isn't loaded before it's needed")
	world.load_next(lobby)
	var sra = world.wings.get("level_1")
	check(sra != null and not sra.active, "Server Room A loads behind its door without starting")
	check(lobby.elevator != null and sra.arrival_lift != null, "the ground floor's elevator rides up to an arrival car on the server floor")
	var apart: float = sra.arrival_lift.global_position.distance_to(lobby.elevator.global_position)
	check(apart > 30.0, "the server floor sits apart from the ground floor, not behind a door (%.0f m)" % apart)
	check(not sra.rourke.visible, "Server Room A's own Rourke isn't seen standing in the room before he takes over")
	check(lobby.exit_door.is_hinged() and lobby.exit_door.locked, "the elevator bank's door is an ordinary hinged one, locked to all but Rourke's badge")
	var tables: Array = world.db.table_names()
	check(tables.has("memo_fragments") and tables.has("door_controllers"), "both wings share one database")
	# Rourke and the crew in the ground floor's car; the doors shut and it rides up.
	lobby._release_camera(world.player)
	lobby.elevator.open(true)
	lobby.elevator.closed.connect(lobby._on_elevator_closed, CONNECT_ONE_SHOT)
	world.player.global_position = lobby.elevator.to_global(Vector3(-0.5, 0.1, 1.0))
	lobby.rourke.global_position = lobby.elevator.to_global(lobby.ROURKE_IN_LIFT)
	var guide_local: Vector3 = lobby.elevator.to_local(lobby.rourke.global_position)
	for i in 5:
		await physics_frame
	check(lobby.elevator.press() and lobby.elevator.is_closing, "with everyone in the car, the button closes the doors")
	for i in 900:
		if world.current == sra:
			break
		await physics_frame
	check(world.current == sra and sra.active, "the ride up hands play to Server Room A")
	check(root.get_node("/root/Net").profile.earned.has("achievement:floor_g"), "finishing the ground floor earns its unlock")
	check(sra.arrival_lift.contains(world.player.global_position), "the crew steps out of the server floor's arrival car")
	check(sra.rourke.global_position.distance_to(sra.arrival_lift.to_global(guide_local)) < 0.2 and (not is_instance_valid(lobby.rourke) or lobby.rourke.is_queued_for_deletion()), "Server Room A's Rourke takes over where the ground floor's stood in the car")
	for i in 10:
		await physics_frame
	check(sra.rourke.visible and sra.arrival_lift.open_amount > 0.0, "he rides up with them, and the car opens on the server floor")
	sra._on_asked()
	check(not sra.terminal.locked and sra.asked, "the server floor's story runs inside the World")
	check(not world.wings.has("level_2"), "the security wing isn't loaded before it's needed")
	world.load_next(sra)
	var sec = world.wings.get("level_2")
	check(sec != null and not sec.active, "the security wing loads ahead, out of sight, while players are in Server Room A")
	var car_back: Vector3 = sec.to_local(sra.elevator.to_global(Vector3(0, 0, Elevator.SIZE.z)))
	check(car_back.z > 10.5 and sec.arrival_lift.contains(sec.spawn_point().origin), "the security wing doesn't overlap Server Room A's elevator, and players start in its arrival car (%s)" % car_back)
	check(world.db.run_silent("SELECT * FROM doors WHERE id LIKE 'SEC-%'").size() == 2 and world.db.table_names().has("guards"),
		"the security wing adds its own rows to the one building database")
	await process_frame
	check(sec._clock == 0.0, "the security wing's clock doesn't run before players get there")
	check(sec._camera_holds(sec.watcher), "cameras cover the Watcher's spot in the office, wherever the wing sits")
	# Out by the elevator: the doors closing are the checkpoint, the ride ends in the security wing.
	sra.elevator.closed.connect(sra._on_elevator_closed, CONNECT_ONE_SHOT)
	sra.elevator.open()
	await sra.elevator.opened
	world.player.global_position = sra.elevator.to_global(Vector3(0, 0.1, Elevator.SIZE.z / 2))
	for i in 5:
		await physics_frame
	sra.cable_holders[sra.players.id_of(world.player)] = true  # carrying the server floor's spare coil
	sra.rourke.global_position = sra.elevator.to_global(Vector3(0.6, 0.05, Elevator.SIZE.z / 2))  # he rides up with them
	var rourke_up: Vector3 = sra.elevator.to_local(sra.rourke.global_position)
	check(sra.elevator.press() and sra.elevator.is_closing, "with everyone inside, the button closes the doors")
	await sra.elevator.closed
	check(sra.elevator.open_amount == 0.0 and sra.elevator.riding, "the doors shut before it moves")
	await sra.elevator.arrived
	await process_frame
	check(sra.elevator.destination == sec.arrival_lift and sec.arrival_lift.contains(world.player.global_position), "the ride carries the crew into the security wing's arrival car")
	check(world.current == sec and sec.active, "the ride hands play to the security wing")
	check(root.get_node("/root/Net").profile.earned.has("achievement:floor_14"), "and finishing floor 14 earns its own")
	await physics_frame
	check(_game().rourke_fate == "unknown" and sec.lab.phase == "lead" and sec.lab.rourke.visible, "Rourke is still their escort, so he walks them to Vale's lab")
	check(sec.lab.rourke.global_position.distance_to(sec.arrival_lift.to_global(rourke_up)) < 1.0 and not is_instance_valid(sra.rourke), "the Rourke who rode up from the server floor is the one who leads them on")
	check(sec.lab.cable_holders.has(sec.players.id_of(world.player)), "cable carried up from the server floor still ties him up")
	check(sec.watcher.global_position.distance_to(sec.to_global(sec.watcher_home)) < 0.1, "the Watcher stands in the office")
	sec.player.global_position = sec.to_global(Vector3(0, 0.1, -16.8))
	await physics_frame
	await physics_frame
	sec._process(0.0)
	check(sec.reached_vestibule, "the vestibule camera zone works at the wing's position")
	sec.on_player_died()
	check(sec.player.global_position.distance_to(sec.to_global(SecurityFloor.at("vestibule_respawn"))) < 0.2, "dying past the office respawns in the vestibule")
	var map: RID = sec.watcher.get_world_3d().navigation_map
	for i in 5:
		await physics_frame
	var path := NavigationServer3D.map_get_path(map, sec.to_global(sec.watcher_home), sec.to_global(Vector3(-3, 0, 4)), true)
	check(path.size() > 1 and path[path.size() - 1].distance_to(sec.to_global(Vector3(-3, 0, 4))) < 1.0, "the Watcher can path from the office to the corridor in the World")
	world.wing_finished(sec)
	var archive = world.current
	check(archive != null and archive.wing_id == "level_3" and archive.active and world._field_notes == null, "after the security floor the route goes on to the Records Archive on 18")
	world.wing_finished(archive)
	var plant = world.current
	check(plant != null and plant.wing_id == "level_4" and plant.active and world._field_notes == null, "after the archive the route goes on to the Power Plant on 10")
	world.wing_finished(plant)
	var personnel = world.current
	check(personnel != null and personnel.wing_id == "level_5" and personnel.active and world._field_notes == null, "after the plant the route goes on to Personnel on 9")
	world.wing_finished(personnel)
	var cold = world.current
	check(cold != null and cold.wing_id == "level_6" and cold.active and world._field_notes == null, "after Personnel the route goes down to the cold store on B1")
	world.wing_finished(cold)
	var machine_room = world.current
	check(machine_room != null and machine_room.wing_id == "level_7" and machine_room.active and world._field_notes == null, "after the cold store the route goes down to the machine room on B2")
	world.wing_finished(machine_room)
	check(world._field_notes != null and world.player.input_locked, "the route ends at Field Notes, in the notebook")
	check(world._field_notes.find_children("*", "NotebookView", true, false).size() == 1, "Field Notes is the notebook's page")
	world.queue_free()
	await process_frame


## Shoved off his path, wedged, or out of the world: Rourke's escort never hangs.
func test_rourke_never_stuck() -> void:
	var G = _ground_floor()
	print("Rourke can't be left stuck")
	_game().new_run(8)
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	var r: Rourke = level.rourke
	r.visible = true
	r.state = Rourke.State.IDLE
	var aisle: Vector3 = level.ROUND_THE_DESK[0] + Vector3(0, 0.05, 0)  # in the lobby, west of the desk
	r.global_position = aisle + Vector3(0, -40.05, 0)
	r.velocity = Vector3.ZERO
	check(await _until(func(): return r.is_on_floor() and r.global_position.y > -0.5, 6.0), "out of the world, he's put back on the floor (at %s)" % r.global_position)
	# Walled in where the navigation can't see: he tries, then is put where he was going.
	r.global_position = aisle
	var cage := StaticBody3D.new()
	for side in [Vector3(0.9, 1, 0), Vector3(-0.9, 1, 0), Vector3(0, 1, 0.9), Vector3(0, 1, -0.9)]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.2, 2.0, 2.0) if side.x != 0.0 else Vector3(2.0, 2.0, 0.2)
		cs.shape = box
		cs.position = side
		cage.add_child(cs)
	cage.position = r.global_position
	level.add_child(cage)
	await _frames(5)
	var goal := Vector3(G.CAFETERIA_DOOR_X, 0, G.CORRIDOR_Z)
	var arrived := [false]
	r.arrived.connect(func(): arrived[0] = true, CONNECT_ONE_SHOT)
	r.walk_to(goal)
	await _frames(60)
	check(not arrived[0] and r.global_position.distance_to(aisle) < 1.0, "boxed in, he can't get far at first")
	check(await _until(func(): return arrived[0], Rourke.STUCK_TIME * Rourke.GIVE_UP_AFTER + 4.0), "but the walk still finishes")
	check(Vector2(r.global_position.x, r.global_position.z).distance_to(Vector2(goal.x, goal.z)) < 1.0, "with him where he was going (at %s)" % r.global_position)
	level.queue_free()
	await _frames(5)


func test_rourke_leads_in() -> void:
	print("Rourke leads the crew up to Server Room A")
	_game().new_run(8)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	_lower_chapters_read([world])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	var lobby = world.current
	world.load_next(lobby)
	var sra = world.wings.get("level_1")
	var p: Player = world.player
	lobby._release_camera(p)
	var G = _ground_floor()
	p.global_position = lobby.to_global(lobby.HALL_END_SPOT + Vector3(-1.9, 0.2, 0))
	lobby.rourke.global_position = lobby.to_global(lobby.HALL_END_SPOT + Vector3(0, 0.05, 0))
	lobby.rourke.watch = p
	for i in 30:
		await physics_frame
	var r: Rourke = lobby.rourke
	var to_p := p.global_position - r.global_position
	check(to_p.normalized().dot(-r.global_basis.z) > 0.8, "at the door, he turns to talk to the crew, not to the door")
	lobby.sync.event("_on_reach_server_room", [null])
	for i in 600:
		if lobby.exit_door.swing > 0.9 and r.global_position.distance_to(lobby.HOLD_DOOR_AT) < 0.5:
			break
		await physics_frame
	check(lobby.exit_door.is_open and lobby.exit_door.swing > 0.9, "he swings the elevator bank's door open and goes in first")
	check(r.global_position.distance_to(lobby.HOLD_DOOR_AT) < 0.5, "then holds it, beside the doorway, out of the crew's way (%s)" % r.global_position)
	p.global_position = lobby.to_global(Vector3(G.LIFT_HALL.position.x + 1.0, 0.2, G.HALL_Z))  # in the doorway, still in the door's swing
	for i in 60:
		await physics_frame
	check(lobby.exit_door.is_open, "the door stays open while anyone is still in its swing")
	p.global_position = lobby.to_global(Vector3(G.LIFT_HALL.position.x + 4.0, 0.2, G.HALL_Z - 1.5))  # past him, clear of the swing
	for i in 1200:  # his elevator line waits its turn first
		if not lobby.exit_door.is_open:
			break
		await physics_frame
	check(not lobby.exit_door.is_open, "it swings shut once the whole crew is past him")
	for i in 900:
		if lobby.elevator.contains(r.global_position) and r.state == Rourke.State.IDLE:
			break
		await physics_frame
	check(lobby.elevator.open_amount > 0.9 and lobby.elevator.contains(r.global_position), "the elevator opens and Rourke steps in first")
	p.global_position = lobby.elevator.to_global(Vector3(-0.6, 0.2, 1.2))
	for i in 5:
		await physics_frame
	check(lobby.elevator.button.get_prompt(p).contains("Press 14"), "inside, the button says where it goes")
	lobby.elevator.button.interact(p)
	for i in 900:
		if world.current == sra:
			break
		await physics_frame
	check(world.current == sra and sra.arrival_lift.contains(p.global_position) and sra.arrival_lift.contains(sra.rourke.global_position), "the crew and Rourke ride up together")
	var sf14 = load("res://scripts/world/server_floor.gd")  # ServerFloor: floor 14's rooms and named places
	p.global_position = sra.to_global(sf14.at("arrival_lift") + Vector3(4.0, 0.2, -6.0))  # out of the car and out of his way
	var desk: Vector3 = sra.to_global(sf14.ROURKE_AT_DESK)
	for i in 3600:  # the length of the floor, at his walk
		if Vector2(sra.rourke.global_position.x - desk.x, sra.rourke.global_position.z - desk.z).length() < 0.4:
			break
		await physics_frame
	var off := Vector2(sra.rourke.global_position.x - desk.x, sra.rourke.global_position.z - desk.z).length()
	check(off < 0.4, "and he walks them to the terminal desk (%.2f m off)" % off)
	world.queue_free()
	await process_frame


func test_sticky_notes_never_give_answers() -> void:
	print("Sticky notes")
	var l0s = load("res://scripts/levels/level_0.gd")
	var l1s = load("res://scripts/levels/level_1.gd")
	var l0 = l0s.new()
	var every_example_runs := true
	var gives_answer := []
	for seed_value in 20:
		var db := FacilityDB.new()
		db.add_wing("level_0", Level0Data.build(seed_value).sql)
		db.add_wing("level_1", Level1Data.build(seed_value).sql)
		for id in StickyNotes.NOTES:
			for example in StickyNotes.NOTES[id].example.split(";", false):
				if example.strip_edges() == "":
					continue
				var result := db.execute(example + ";")
				if not result.ok:
					every_example_runs = false
					continue
				var data0 := Level0Data.build(seed_value)
				var puzzles: Array = [l0.peek_puzzle, l0.memo_puzzle, l0s.caller_puzzle_for(data0.extension), l0s.visitor_puzzle_for(),
					l1s.controller_puzzle_for(Level1Data.build(seed_value).zone), l1s.hot_rack_puzzle_for()]
				for p in puzzles:
					if p.matches(db, result) and not gives_answer.has(id):
						gives_answer.append(id)
	check(every_example_runs, "every sticky note example runs on the real tables")
	check(gives_answer.is_empty(), "no sticky note example solves a puzzle %s" % [gives_answer])
	var fits := true
	for id in StickyNotes.NOTES:
		var lines: PackedStringArray = (StickyNotes.NOTES[id].syntax + "\n" + StickyNotes.NOTES[id].example).split("\n")
		# Floor 14's WHERE and AND example (approved word for word, S4) runs to 34.
		var widest := 34 if id == "where_and" else 30
		fits = fits and lines.size() <= 4 and Array(lines).all(func(line): return line.length() <= widest)
	check(fits, "every sticky note fits on its paper")
	l0.free()


## The visitor badge is worn: carried and listed, never on the hotbar, numbered by player.
func test_visitor_badge() -> void:
	print("Visitor badge")
	var inv := Inventory.new()
	check(inv.add("visitor_badge") and inv.has("visitor_badge") and not inv.hotbar.has("visitor_badge"), "a visitor badge is carried, not put on the hotbar")
	check(not inv.assign(0, "visitor_badge") and not inv.stowed().has("visitor_badge"), "and the inventory won't put it in your hands")
	check(Inventory.item_name("visitor_badge") == "Visitor badge", "it has a name in the inventory")
	var saved := inv.to_dict()
	saved["hotbar"] = ["visitor_badge", "", "", ""]
	inv.load_dict(saved)
	check(inv.has("visitor_badge") and not inv.hotbar.has("visitor_badge"), "a saved run loads the badge back, still off the hotbar")


## Every lift lobby has emergency stairs beside it, signed, and locked after hours.
## Mercer's back doors (Augustine, 2026-11-18, approvals/mercer-back-doors.md): one
## more line on the vent closet's tape, after the board and before the room, in the
## same take, and it goes in the notebook.
func test_mercer_back_doors() -> void:
	var G = _ground_floor()
	print("Mercer's tape: the back doors")
	var ids := VoiceLines.ids_in_scene("l0_tape")
	var at := ids.find("l0_tape_backdoors")
	check(at == ids.find("l0_tape_3") + 1 and at + 1 == ids.find("l0_tape_4"), "the back-doors line comes after the board and before the room %s" % [ids])
	var l := VoiceLines.get_line("l0_tape_backdoors")
	check(l.speaker == "MERCER" and l.text == "I set up a few back-door protocols it can never shut off, like .tables to show the available tables and .schema to show all the columns.",
		"word for word as approved")
	check(l.get("with_previous", false) and not l.get("secret", false), "in the same take, and everyone who hears the tape hears it")
	check(VoiceLines.blocks("l0_tape").any(func(b): return b.id == "l0_tape_1_block" and b.lines.has("l0_tape_backdoors")), "recorded with the rest of the tape")
	_game().new_run(3)
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	await physics_frame
	level.player.global_position = level.to_global(G.mid(G.CLOSET, 0.1))
	Engine.time_scale = 8.0
	level._on_tape()
	var heard: Array = level.hud.heard
	check(await _until(func(): return heard.has("l0_tape_5"), 150.0), "the tape plays to the end")
	Engine.time_scale = 1.0
	check(heard.filter(func(id): return id.begins_with("l0_tape")) == Array(ids), "every line of it, in order %s" % [heard])
	check(_game().notebook_written.any(func(w): return w.text == "Mercer's tape: his back doors, .tables and .schema, always work." and w.case == ""),
		"the notebook keeps it under Other notes, so it can be found again")
	level.queue_free()
	await process_frame


func test_mercer_tape_secret() -> void:
	var G = _ground_floor()
	print("Mercer's tape")
	_game().new_run(3)
	var net: Node = root.get_node("/root/Net")
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	await physics_frame
	check(not net.profile.earned.has("secret:mercer_vent_tape"), "the vent closet's secret isn't earned before the tape plays")
	# Someone works the tape from out in the lobby.
	level.player.global_position = level.to_global(Vector3(G.FRONT_AT.x, 0.1, G.LOBBY.end.y - 1.0))
	level._on_tape()
	check(not net.profile.earned.has("secret:mercer_vent_tape") and not level.tape.enabled, "a player outside the vent closet hears the tape but doesn't earn its secret")
	level.player.global_position = level.to_global(G.mid(G.CLOSET, 0.1))
	level._on_tape()
	check(net.profile.earned.has("secret:mercer_vent_tape"), "whoever is in the closet when it plays earns it")
	level.queue_free()
	await process_frame


func test_stairwells() -> void:
	print("Stairwells by the lifts")
	_game().new_run(3)
	for path in ["res://scenes/level_0.tscn", "res://scenes/level_1.tscn"]:
		var level = load(path).instantiate()
		root.add_child(level)
		await physics_frame
		var door: Door = level.stair_door
		var floor_label := "G" if path.contains("level_0") else "14"
		check(door != null and door.locked and door.get_prompt(level.player) == "Locked", "floor %s: the stair door beside the lift is locked tonight" % floor_label)
		check(level.elevator.global_position.distance_to(door.global_position) < 8.0, "floor %s: and it's right by the lift lobby" % floor_label)
		var papers: Array = level.find_children("*", "Document", true, false).filter(func(d): return d.global_position.distance_to(door.global_position) < 1.5)
		var text := "\n".join(papers.map(func(d): return d.plain_text()))
		check(text.contains("STAIR 1 - FLOOR %s" % floor_label) and text.contains("STAIR DOORS LOCK"), "floor %s: the placard beside it says why it's locked" % floor_label)
		if floor_label == "G":
			var seats: Array = level.find_children("*", "Seat", true, false).filter(func(st): return absf(st.global_position.z - 4.5) < 0.1 and absf(st.global_position.y - 0.5) < 0.05)
			check(seats.size() == 4 and seats.all(func(st): return st.get_prompt(level.player) == "[E] Sit down"), "floor G: the lobby's four waiting chairs can be sat on")
		level.queue_free()
		await process_frame


func test_sysop_colors() -> void:
	print("SYSOP's colours")
	var line := TerminalUI.sysop("Sort it with ORDER BY piece_no, or try:\n    [color=#ffffff]SELECT * FROM memo_fragments;[/color]")
	var gold := "[color=%s]" % TerminalUI.KEYWORD
	var amber := "[color=%s]" % TerminalUI.TABLE_HEAD
	check(line.contains(gold + "ORDER BY[/color]") and line.contains(amber + "piece_no[/color]"), "keywords and names in SYSOP's advice are lit like the terminal's own")
	check(line.contains(gold + "SELECT[/color]") and line.contains(amber + "memo_fragments[/color]"), "and so are the ones in its queries")
	check(not line.contains(gold + "or[/color]") and line.begins_with("[color=%s][lb]SYSOP[rb]: " % TerminalUI.HINT), "a lowercase 'or' in a sentence stays plain, and the SYSOP prefix is untouched")
	check(TerminalUI._plain(line) == "[SYSOP]: Sort it with ORDER BY piece_no, or try:\n    SELECT * FROM memo_fragments;", "the colours don't change the words")


func test_dialogue_jots() -> void:
	print("Jots for spoken lines")
	var g := _game()
	g.new_run(5)
	check(not g.jot("plain", {"speaker": "ROURKE", "text": "Lovely night for it."}), "a flavour line with no jot writes nothing")
	g.jot("t", {"speaker": "ROURKE", "text": "...", "jot": "Check in at the front desk (Rourke)", "todo": true})
	check(g.current_todo() == "Check in at the front desk (Rourke)", "a spoken task goes on the work order")
	g.open_case("controller", "Which controller?")
	g.jot("c", {"speaker": "ROURKE", "text": "...", "jot": "Rourke said something about the night shift log...", "case": "controller"})
	check(g.case_info("controller").clues.any(func(k): return k.text.contains("night shift log") and k.from == "Rourke"), "a needed fact goes on its case page, from the speaker")
	g.jot("p", {"speaker": "PA", "text": "...", "jot": "The PA said the building closes at seven.", "case": ""})
	check(g.notebook_written.any(func(w): return w.label == "PA" and w.text.contains("closes at seven") and w.case == ""), "a fact with no case of its own goes under Other notes, not the open case, by the PA's name, never WARDEN's")
	g.jot("w", {"speaker": "WARDEN", "text": "...", "jot": "WARDEN won't reset anything without a badge.", "case": "lab_door"})
	check(g.notebook_written.any(func(w): return w.label == "WARDEN" and w.case == "") and not g.case_info("lab_door").get("clues", []).any(func(k): return k.text.contains("WARDEN")), "a fact whose case isn't open goes under Other notes, so it's never hidden")
	check(not g.jot("s", {"speaker": "VALE", "text": "...", "jot": "Vale said...", "case": "controller", "secret": true}), "a secret line is never jotted")
	var clues: int = g.case_info("controller").clues.size()
	check(not g.jot("c", {"speaker": "ROURKE", "text": "...", "jot": "Rourke said something else", "case": "controller"}) and g.case_info("controller").clues.size() == clues, "a line replayed is jotted only once")
	var saved: Dictionary = g.notebook_data()
	g.new_run(5)
	check(g.jot("c", {"speaker": "ROURKE", "jot": "x", "case": "controller"}), "a new run jots afresh")
	g.load_notebook(saved)
	check(not g.jot("t", {"speaker": "ROURKE", "jot": "y", "todo": true}), "and a loaded save remembers what was jotted")
	for id in VoiceLines.LINES:
		var l: Dictionary = VoiceLines.LINES[id]
		if l.has("jot"):
			check(not (l.get("todo", false) and str(l.get("case", "")) != ""), "%s: a jot goes on the work order or a case page, not both" % id)
	g.new_run(5)


func test_case_pages() -> void:
	print("Case pages")
	_game().new_run(7)
	var g := _game()
	check(not g.add_clue("memo", "a clue read early", "Desk") and g.notebook_cases.size() == 1 and not g.case_info("memo").open, "a clue read before its case opens is kept, but no page shows yet")
	check(g.open_case("memo", "What does the memo say?", ["memo_fragments"]) and g.case_info("memo").clues.size() == 1, "opening the case brings the early clue onto its page")
	check(not g.add_clue("memo", "a clue read early", "Desk"), "the same clue isn't noted twice")
	var pages := NotebookPages.new()
	var text := NotebookPages.text_of(pages._case_items(g))
	check(text.contains("What does the memo say?") and text.contains("a clue read early") and text.contains("Desk") and not text.contains("memo_fragments"), "the page shows the question and the clue with where it came from, and no table the player hasn't found")
	g.discover_table("memo_fragments", ["piece_no", "text"])
	text = NotebookPages.text_of(pages._case_items(g))
	check(text.contains("memo_fragments") and text.contains("piece_no"), "once found, the case's table is on its page")
	g.open_case("caller", "Who called?")
	g.solve_case("memo", "sorted by piece_no.")
	pages.showing = true
	var items := pages._case_items(g)
	text = NotebookPages.text_of(items)
	check(text.contains("[x]  What does the memo say?") and text.contains("Solved: sorted by piece_no.") and text.contains(NotebookPages.FILED) and not text.contains("Who called?"),
		"a case just solved keeps the page once, ticked with how and filed")
	for i in items:
		i.free()
	for i in pages._case_items(g):
		i.free()
	pages.file_solved()
	items = pages._case_items(g)
	text = NotebookPages.text_of(items)
	check(not text.contains("What does the memo say?") and text.contains("Who called?"), "once seen, it's filed and the next case has the page to itself")
	for i in items:
		i.free()
	pages.free()
	var saved: Dictionary = g.notebook_data()
	g.notebook_cases.clear()
	g.load_notebook(saved)
	check(g.case_info("caller").title == "Who called?", "case pages are saved with the notebook")
	g.new_run(7)
	check(g.notebook_cases.is_empty(), "a new run starts with no cases")

	# In the server room: papers and plates fill the controller's page.
	var level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 10:
		await physics_frame
	level._on_asked()
	check(g.case_info("controller").open, "Rourke's ask opens the controller case")
	for d in level.find_children("*", "Document", true, false):
		if d.title in ["SERVER ROOM A - DOOR CONTROLLERS", "Reminders", "NOC SHIFT LOG"]:
			d._note_clues()
	var page := "\n".join(PackedStringArray(g.case_info("controller").clues.map(func(k): return k.text)))
	check(page.contains("door_controllers") and page.contains("'fault'") and page.contains("Server Room C"), "reading the desk papers and the shift log notes the table, the statuses and the stuck doors")
	check(not page.contains(level.answer), "nothing read so far names the controller")
	var cam := Camera3D.new()
	level.add_child(cam)
	var plate: Node3D = level.geo.get_node("Plate_SRC")
	cam.global_position = plate.global_position + plate.global_basis.z * 1.5
	cam.look_at(plate.global_position)
	cam.make_current()
	for i in 5:
		await process_frame
	check(g.case_info("controller").clues.any(func(k): return k.text == "SRC door: red light (stuck)."), "looking at a stuck door's plate notes it's stuck, without its zone")
	level.terminal_ui.terminal = level.terminal
	level.terminal_ui.run(".hint")
	check(g.case_info("controller").clues.any(func(k): return k.from == "SYSOP hint"), "a hint asked for goes on the case page too")
	# One step at a time: the stuck doors' zone first, then the controller, each pointed at.
	level.terminal_ui.open(level.terminal, level.player)
	level.terminal_ui.run("SELECT name, zone FROM doors WHERE locked = 1;")
	_point_at(level.terminal_ui, "zone", level.zone, "Server Room C")
	level.terminal_ui.run("SELECT id FROM door_controllers WHERE zone = '%s' AND status = 'fault';" % level.zone)
	check(not g.case_info("controller").clues.any(func(k): return k.text.contains(level.answer)), "the query alone doesn't note the controller: it waits to be pointed at")
	_point_at(level.terminal_ui, "id", level.answer)
	check(g.case_info("controller").clues.any(func(k): return k.text.contains(level.answer)), "SYSOP's answer is noted once the crew points at it")
	level.queue_free()
	await process_frame


## Floor 22's case pages: each puzzle has one, and the wing's papers fill them in.
func test_level_2_book_huddles() -> void:
	print("Floor 22: the book's chapters")
	_game().new_run(5)
	_game().rourke_fate = "killed"  # just the security section: the lab's chapter is in its own test
	var net := root.get_node("Net")
	var test_profile = net.profile
	net.profile = Profile.new()
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	level.watcher.active = false
	var p: Player = level.player
	var h := _huddle_of(level)
	var opens := func(id: String) -> bool:  # WARDEN's lines before some of them wait their turn
		return await _until(func(): return h.done.has(id) and not p.input_locked, 40.0)
	_doc(level, "Camera system card").open_reader(p).close()
	check(await opens.call("easy_sql_10"), "reading the camera card brings back Asking a server, the GET chapter")
	await _crew_reads([level])
	check(await _until(func(): return not h.is_running() and not p.input_locked, 10.0) and h.done.has("easy_sql_10"), "the crew reads it and is back at the booth")
	_doc(level, "NIGHT SHIFT SIGN-IN").open_reader(p).close()
	await _frames(20)
	check(not h.is_running(), "the sign-in sheet read before the cameras are found waits: LIKE is for the Pike search")
	var ui: TerminalUI = level.terminal_ui
	await _until(func(): return _game().case_info("cameras").has("blank"), 30.0)
	ui.open(level.booth, p)
	ui.run("SELECT * FROM guards")
	check(level._refused_ms >= 0, "the whole roster is refused: the floor's first refusal")
	level._refused_ms -= 57000  # as if it was 57 s ago: the chapter keeps a minute from it (M8)
	ui.run("GET /cameras")
	_point_at(ui, "motion", "true")
	ui.close()
	p.input_locked = false
	await _frames(20)
	check(level.cameras_puzzle.solved and not h.done.has("easy_sql_11") and not h.is_running(), "the cameras found within a minute of the first refusal: the LIKE chapter waits (M8)")
	check(await opens.call("easy_sql_11"), "a minute after the refusal, the sheet brings back Half a name, the LIKE chapter")
	check(_game().has_piece("pin", "like"), "the chapter fills the case's LIKE piece (T37)")
	await _crew_reads([level])
	await _until(func(): return not h.is_running(), 10.0)
	_doc(level, "WARDEN manual").open_reader(p).close()
	await _frames(20)
	check(not h.is_running(), "the WARDEN manual's LIKE page doesn't bring it back again")
	ui.open(level.booth, p)
	ui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike%'")
	_point_at(ui, "pin", level.data.pike_pin)
	check(await _lands_before(level, "easy_sql_12", func(): return level.watcher.active or level.loose), "Pike's suspended PIN brings back One answer feeds the next, and nothing wakes")
	await _crew_reads([level])
	check(not level.loose, "Pike's PIN doesn't wake it (M7)")
	ui.run(_hint_query(level.last_puzzle.hints[-1]))
	_point_at(ui, "badge_id", level.data.badge)
	check(await _until(func(): return level.watcher.active and level.loose, 10.0), "the night lead's badge found, CAM-2 freezes and it hunts (M7)")
	level.watcher.active = false  # the rest is about the chapters, not the chase
	ui.run(_hint_query(level.har_puzzle.hints[-1]))
	_point_at(ui, "pin", level.data.pin)
	ui.close()
	p.input_locked = false
	level.enter_pin()
	_doc(level, "Door controller card").open_reader(p).close()
	await _frames(20)
	check(not h.is_running(), "the door card read before SEC-EXIT jams waits for it")
	check(await opens.call("easy_sql_13") and level.door_asked, "when SEC-EXIT doesn't open, the card brings back One door's record, the id in the path")
	await _crew_reads([level])
	await _until(func(): return not h.is_running(), 10.0)
	check(["easy_sql_10", "easy_sql_11", "easy_sql_12", "easy_sql_13"].all(func(id): return net.profile.earned.has("chapter:" + id)), "every floor 22 chapter is on the profile")
	_doc(level, "Camera system card").open_reader(p).close()
	level.panel.opened.emit(p)
	await _frames(20)
	check(not h.is_running(), "reading the papers again repeats nothing")
	net.profile = test_profile
	level.queue_free()
	await process_frame


func test_level_2_cases() -> void:
	print("Floor 22 case pages")
	_game().new_run(5)
	_game().rourke_fate = "killed"  # just the security section
	var g := _game()
	var level = load("res://scenes/level_2.tscn").instantiate()
	root.add_child(level)
	_books_read([level])  # about something else: no huddle cuts in
	for i in 30:
		await physics_frame
	level.watcher.active = false
	check(await _until(func(): return g.current_case() == "cameras", 30.0) and g.case_info("cameras").title == level.CASES.cameras, "at the booth, the cameras case is open")
	for d in level.find_children("*", "Document", true, false):
		d._note_clues()
	var cams := "\n".join(PackedStringArray(g.case_info("cameras").clues.map(func(k): return k.text)))
	check(cams.contains("GET /cameras") and cams.contains("motion"), "the camera card notes how to ask for the cameras")
	var pin_clues: Array = g.case_info("pin").clues.map(func(k): return k.text)
	var pins := "\n".join(PackedStringArray(pin_clues))
	check(not g.case_info("pin").open and pins.contains("NO SHOW") and pins.contains("guards") and pins.contains("LIKE") and pins.contains("badge_log"),
		"the booth papers are already noted on the PIN case, ready for when it opens")
	check(not pins.contains(level.data.name) and not pins.contains(level.data.badge) and not pins.contains("Har%"), "no paper's note gives away the night lead, their badge or the query")
	check(g.case_info("door").clues.any(func(k): return k.text.contains("GET /doors/SEC-EXIT")), "the vestibule's door card is noted on the SEC-EXIT case")
	var ui: TerminalUI = level.terminal_ui
	var p: Player = level.player
	ui.open(level.booth, p)
	ui.run(".hint")
	check(g.case_info("cameras").clues.any(func(k): return k.from == "SYSOP hint"), "a hint asked for goes on the open case")
	ui.run("GET /cameras")
	_point_at(ui, "motion", "true")
	check(g.case_info("cameras").solved and g.case_info("cameras").how.contains("CAM-2") and g.current_case() == "pin", "pointing at CAM-2's motion solves it; the PIN case opens next")
	# .hint starts in the world (T60-T63): the first missing piece's spot.
	var pin_case: Dictionary = g.case_info("pin")
	for piece in pin_case.pieces:
		piece.found = false
	g.spots_found.clear()
	check(level.pike_puzzle.spot_hint(g) == level.SPOT_SHEET, "Pike's first tier: the sign-in sheet (T60)")
	g.collect_piece("pin", "table", "test")
	g.collect_piece("pin", "surname", "test")
	check(level.pike_puzzle.spot_hint(g) == level.SPOT_MANUAL, "with the table and the name, the manual page for LIKE (T61)")
	g.collect_piece("pin", "like", "test")
	check(level.pike_puzzle.spot_hint(g) == "", "with every piece found, no spot tier")
	ui.run("SELECT name, pin FROM guards WHERE name LIKE 'Pike%'")
	_point_at(ui, "pin", level.data.pike_pin)
	check(g.case_info("pin").clues.any(func(k): return k.text.contains("suspended")) and not g.case_info("pin").solved, "Pike's suspended PIN is noted, and the case stays open")
	g.spots_found.clear()
	check(level.last_puzzle.spot_hint(g) in [level.SPOT_READER, level.SPOT_NOTICE, ""], "step 2's first tier points at the badge reader's card or the shift-change notice")
	for piece in g.case_info("pin").pieces:
		piece.found = false
	g.case_info("pin").early.clear()
	check(level.last_puzzle.spot_hint(g) == level.SPOT_READER, "step 2, nothing found: the card under the badge reader (T62)")
	g.collect_piece("pin", "log", "test")
	check(level.last_puzzle.spot_hint(g) == level.SPOT_NOTICE, "with the log, the shift-change notice (T63)")
	level.watcher.active = false  # this test is about the pages, not the chase
	ui.run(".hint")
	check(g.case_info("pin").clues.any(func(k): return k.from == "SYSOP hint"), "the PIN hints are noted on the PIN case")
	ui.run(_hint_query(level.last_puzzle.hints[-1]))
	_point_at(ui, "badge_id", level.data.badge)
	level.watcher.active = false
	ui.run(_hint_query(level.har_puzzle.hints[-1]))
	_point_at(ui, "pin", level.data.pin)
	check(g.case_info("pin").solved and g.case_info("pin").how.contains(level.data.name), "the night lead's PIN solves it")
	# Rourke's statement (M5): read before the lab door is open, it waits; then a quiet minute.
	level.pace_s = 0.5
	level.lab_open = false
	_doc(level, "Incident statement").open_reader(p).close()
	await _frames(60)
	check(not g.case_info("statement").get("open", false), "the statement read before the lab door opens: its case waits")
	level.lab_door_opened()
	check(await _until(func(): return g.case_info("statement").get("open", false), 5.0) and g.case_info("statement").title == level.CASES.statement and g.case_info("statement").optional,
		"once the lab door is open, after a quiet minute, Rourke's statement opens its own optional case (T14)")
	check(g.case_query("statement").contains("ORDER BY time") and g.case_info("statement").blank.prompt == level.STATEMENT_SLOT and g.case_info("statement").steps.size() == 1, "its query, its slot and its one step (T15, T16, T19)")
	ui.run("SELECT time, door FROM badge_log WHERE badge_id = 'R-0117' ORDER BY time")
	var smiss := func() -> String: return str(g.case_info("statement").get("blank", {}).get("miss", ""))
	check(not _point_at(ui, "door", "SECLAB-B-REAR") and smiss.call() == level.STATEMENT_ROW, "the rear door's swipe: the blank wants its time (T20)")
	check(not _point_at(ui, "time", "1997-10-15 23:55") and smiss.call() == level.STATEMENT_DESK, "his night desk swipe at 23:55: later on (T21)")
	check(not _point_at(ui, "time", "1997-10-15 21:20") and smiss.call() == level.STATEMENT_OTHER, "another swipe: not that one (T23)")
	check(_point_at(ui, "time", "1997-10-15 23:40") and g.case_info("statement").solved and g.case_info("statement").how == level.STATEMENT_SOLVED, "pointing at 23:40 solves it, side by side with his statement (T24)")
	ui.close()
	p.input_locked = false
	level.enter_pin()
	for i in 5:
		await physics_frame
	level._on_door_checked("panel")
	check(g.current_case() == "door" and g.case_info("door").clues.any(func(k): return k.text.contains("sensor says closed")), "checking the stuck door opens its case with what the sensor says")
	level._on_breaker(null, level.data.breaker)
	for i in 5:
		await physics_frame
	check(g.case_info("door").solved and g.case_info("door").how.contains("B-%d" % level.data.breaker), "resetting the breaker solves it")
	check(g.current_case() == "", "every floor 22 case is closed once SEC-EXIT is open")
	level.queue_free()
	await process_frame


func test_notebook() -> void:
	print("Notebook")
	_game().new_run(3)
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 10:
		await physics_frame
	var nb: Notebook = level.notebook
	level.player.input_locked = false
	check(nb.open() and nb.is_open() and level.player.input_locked, "Tab opens the notebook and holds the player")
	check(level.hud.case_chip.covered and not level.hud.case_chip.chip.visible, "the case box steps aside while it's open")
	check(nb.pages.current_page() == NotebookPages.Page.CASES and nb.pages.book.find_child("WorkOrder", true, false) != null, "it opens on its one page: the work order while there's no case")
	nb.close()
	check(not nb.is_open() and not level.player.input_locked and not level.hud.case_chip.covered, "and closes again, the case box back")
	level.terminal_ui.open(level.desk_terminal, level.player)
	check(not nb.open(), "the notebook can't be opened while using a terminal")
	# Like a real SQL prompt, Enter only runs a query that ends with ;.
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	level.terminal_ui._input.text = "SELECT * FROM memo_fragments"
	level.terminal_ui._on_input_key(enter)
	check(level.terminal_ui._input.text == "SELECT * FROM memo_fragments\n" and not _game().notebook_tables.has("memo_fragments"), "Enter without a ; doesn't run the query: it carries on to a new line")
	var semi: Label = level.terminal_ui._input.get_node_or_null("MissingSemicolon")
	check(semi != null and semi.visible and semi.text == ";" and semi.get_theme_color("font_color").r > 0.9, "and a red ; flashes where it's missing")
	level.terminal_ui._input.text += ";"
	level.terminal_ui._on_input_key(enter)
	check(level.terminal_ui._input.text == "" and _game().notebook_tables.get("memo_fragments", []) == ["piece_no", "text", "scanned_at"], "with the ; it runs, and the query writes its table and columns on the Tables page")
	check(TerminalUI.is_complete(".tables") and TerminalUI.is_complete("GET /doors") and not TerminalUI.is_complete("SELECT 1"), "dot-commands and requests need no ;")
	level.terminal_ui.run(".tables")
	check(_game().notebook_tables.has("visitors") and _game().notebook_tables.has("doors"), ".tables writes down every table")
	# Pointing at a line: only what a case needs is written down.
	var ui: TerminalUI = level.terminal_ui
	ui.run("SELEC * FROM memo_fragments")
	ui.run(".hint")
	ui.run(".schema memo_fragments")
	var kinds := {}
	for line in ui.noteable_lines():
		kinds[line.kind] = kinds.get(line.kind, 0) + 1
	check(kinds.has("result") and kinds.has("error") and kinds.has("hint") and kinds.has("schema") and kinds.has("info"), "results, errors, hints, schemas and boot text can all be noted (%s)" % [kinds])
	var lines: Array = ui.noteable_lines()
	var taught := lines.filter(func(l): return l.text.contains("SELECT * FROM table_name") and l.kind == "info")
	check(not taught.is_empty(), "the boot screen's SELECT example can be noted")
	var result_i := -1
	for i in lines.size():
		if lines[i].kind == "result" and lines[i].text.contains("piece_no"):
			result_i = i
	var written_before: int = _game().notebook_written.size()
	check(not ui.write_note(result_i, "memo scraps") and _game().notebook_written.size() == written_before and screen_text(ui).contains(NotebookPages.NOT_NEEDED), "a line no case needs isn't written down, and the screen says so")
	var taught_i: int = lines.find(taught[0])
	var probe: float = ui._para_top(lines[taught_i].from) + 2.0 - ui._output.get_v_scroll_bar().value
	check(ui._line_at(probe) == taught_i, "the pointer's height finds the line under it")
	ui._hover_line(taught_i)
	check(ui._hover_band.visible and ui._add_chip.visible and ui._add_chip.text.contains("add to notebook"), "pointing at a line lights it up and offers to add it to the notebook")
	check(not ui._output.get_parsed_text().contains("+ note"), "lines carry no + note buttons of their own")
	ui._add_chip.pressed.emit()
	check(not ui._note_label.visible and _game().notebook_written.size() == written_before, "clicking add asks for no label, and writes nothing the case doesn't need")
	level.terminal_ui.close()
	var stickies: Array = level.find_children("*", "StickyNote", true, false)
	var on_screen: StickyNote
	var loose: StickyNote
	for n in stickies:
		if n.on_terminal:
			on_screen = n
		else:
			loose = n
	check(on_screen != null and on_screen.note_id == "select_from" and on_screen.get_parent() == level.desk_terminal, "the desk terminal has a SELECT sticky note on its monitor")
	on_screen.interact(level.player)
	check(_game().notebook_notes == ["select_from"] and is_instance_valid(on_screen) and not on_screen.is_queued_for_deletion(), "copying a terminal sticky leaves it for the rest of the crew")
	check(on_screen.get_prompt(level.player) == "", "a copied note has nothing more to offer you")
	var mate := Player.new()
	level.add_child(mate)
	check(on_screen.get_prompt(mate) != "", "but a teammate can still copy it")
	loose.interact(mate)
	check(not _game().notebook_notes.has("order_by") and loose.is_queued_for_deletion(), "a loose note goes to whoever picked it up, not into everyone's notebook")
	mate.queue_free()
	_game().add_note("order_by")
	check(not _game().add_note("order_by") and _game().notebook_notes.size() == 2, "a note is only written down once")
	nb.open(NotebookPages.Page.TABLES)
	check(nb.pages.current_page() == NotebookPages.Page.CASES, "the old Tables tab is the one page now")
	var notes_text := nb.pages.section_text(NotebookPages.Page.BOOK)
	check(notes_text.contains("ORDER BY") and notes_text.contains("FROM lights") and notes_text.contains("Sticky notes"), "sticky notes are kept with the books, each with its example")
	_game().set_todo("Find the exit")
	_game().set_todo("Open the exit door")
	check(not _game().set_todo("Open the exit door"), "the same task isn't written twice")
	var kept_cases: Array = _game().notebook_cases.duplicate(true)
	_game().notebook_cases.clear()  # the work order is the page while there's no case
	nb.pages.show_page(NotebookPages.Page.WORK_ORDER)
	for i in 4:
		await process_frame
	var form: Control = nb.pages.book.left.find_child("WorkOrder", true, false)
	var page_h: float = nb.pages.book.left.size.y
	print("    work order: %.0f px tall on a %.0f px page" % [form.size.y if form else -1.0, page_h])
	check(form != null and form.get_parent() == nb.pages.book.left and form.size.y <= page_h + 0.5, "the printed work order fills the left page and fits on it")
	check(not NotebookPages.text_of(nb.pages.book.left.get_children()).contains("Crew notes") and NotebookPages.text_of(nb.pages.book.right.get_children()).contains("Crew notes"), "the crew's own notes start on the facing page")
	var squeezed := form.find_children("*", "Label", true, false).filter(func(l): return l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.size.x + 1.0 < l.get_minimum_size().x)
	check(squeezed.is_empty(), "no printed label is squeezed narrower than its text")
	var order_text := nb.pages.section_text(NotebookPages.Page.WORK_ORDER)
	check(order_text.contains("WORK ORDER") and order_text.contains("Halcyon Data Systems") and order_text.contains("Rourke") and order_text.contains(_game().ticket_number()), "the Work order page is the crew's printed Byte-Right work order")
	check(order_text.contains("SCOPE OF WORK") and order_text.contains("Diagnose the reported database problem") and order_text.contains("Client sign-off"), "it lists the job they were hired for and the sign-off lines")
	for word in ["Vale", "trap", "WARDEN", "escape", "lock"]:
		check(not order_text.contains(word), "nothing on the work order hints at foul play (%s)" % word)
	check(order_text.contains("[x]  Find the exit") and order_text.contains("[  ]  Open the exit door\n"), "the crew's tasks are written under it and ticked off as they're done")
	check(_game().ticket_fill("Find the exit", "stairwell, east side") and nb.pages.section_text(NotebookPages.Page.WORK_ORDER).contains("[x]  Find the exit  - stairwell, east side"), "a done task can be filled in")
	_game().notebook_cases.assign(kept_cases)
	check(not nb.pages.section_text(NotebookPages.Page.CASES).contains("Find the exit"), "with a case open, the tasks aren't on its page")
	check(_game().ticket().tasks.any(func(t): return t.filled == "stairwell, east side") and _game().ticket().customer == "Halcyon Data Systems", "later levels can read the ticket back")
	level.hud.todo("")
	check(_game().current_todo() == "" and _game().notebook_todo.all(func(t): return t.done), "an empty task ticks off the last one")
	check(_game().notebook_data().todo.map(func(t): return t.text).has("Open the exit door"), "the to-do list is saved with the notebook")
	# A case that needs two tables fits on one spread; one that needs twenty turns over.
	var extras: Array = []
	for t in 20:
		extras.append("extra_%d" % t)
	_game().open_case("long_case", "Which table is it?", extras.slice(0, 2))
	_game().discover_table("extra_0", ["a", "b", "c", "d"])
	_game().discover_table("extra_1", ["a", "b", "c", "d"])
	nb.pages.show_page(NotebookPages.Page.CASES)
	check(nb.pages._spreads.size() == 1 and not nb.pages._turn.visible, "a short page fits on one spread")
	_game().case_info("long_case").tables = extras
	for t in extras:
		_game().discover_table(t, ["a", "b", "c", "d"])
	nb.pages.refresh()
	check(nb.pages._spreads.size() > 1 and nb.pages._turn.visible, "a long section turns onto more pages")
	var first_page: Array = nb.pages.book.left.get_children()
	for i in nb.pages._spreads.size():
		nb.pages._show_spread(nb.pages._spread + 1)
	check(nb.pages._spread == 0 and nb.pages.book.left.get_children() == first_page and first_page.all(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion()), "turning all the way round comes back to the first spread intact")
	_game().notebook_cases.assign(_game().notebook_cases.filter(func(c): return c.id != "long_case"))
	# A long case title wraps on its own page: nothing pushes the pages out over the spine.
	_game().open_case("long_title", "Who signed in last? The book's last page is gone, and nobody owns up to it.")
	_game().add_clue("long_title", "Rourke: the front desk scanner \"ate\" one of Vale's memos. The scanner's card might say where it went.", "Rourke")
	nb.pages.show_page(NotebookPages.Page.CASES)
	await process_frame
	var page_w := (NotebookView.BOOK_SIZE.x - NotebookView.SPINE) / 2.0 - NotebookView.PAGE_INSET.x - 100
	var within := func(page: VBoxContainer) -> bool:
		return page.size.x <= page_w + 0.5 and page.get_children().all(func(c): return c.get_combined_minimum_size().x <= page_w)
	check(within.call(nb.pages.book.left) and within.call(nb.pages.book.right), "a long case title and clue wrap within their page")
	_game().notebook_cases.assign(_game().notebook_cases.filter(func(c): return c.id != "long_title"))
	nb.close()
	var saved: Dictionary = _game().notebook_data()
	_game().new_run(4)
	check(_game().notebook_notes.is_empty(), "a new run starts with an empty notebook")
	_game().load_notebook(saved)
	check(_game().notebook_notes.size() == 2 and _game().notebook_tables.has("memo_fragments"), "a saved notebook loads back")
	# The case solved in the lobby has the page once.
	level.player.input_locked = false
	_game().open_case("memo", "What does the memo say?", ["memo_fragments"])
	nb.open(NotebookPages.Page.CASES)
	var reward := nb.pages.section_text(NotebookPages.Page.CASES)
	nb.close()  # the case solved in the lobby has had its page: it's filed now
	nb.open(NotebookPages.Page.CASES)
	var on_page := nb.pages.section_text(NotebookPages.Page.CASES)
	check(reward.contains("[x]  What does the memo say?") and not on_page.contains("What does the memo say?") and on_page.contains(str(_game().case_info(_game().page_case()).get("title", "?"))),
		"the case solved in the lobby has the page once, then the next one takes it")
	check(nb.pages.book.find_child("WriteMine", true, false) == null, "there's no writing notes of your own: the page keeps only what the case needs")
	nb.close()
	check(not level.player.input_locked, "closing the notebook frees you")
	level.queue_free()
	await process_frame


func test_in_world_ui() -> void:
	print("Notebook in hand, terminals on their own screens")
	_game().new_run(5)
	_game().diegetic_ui = true
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 10:
		await physics_frame
	var nb: Notebook = level.notebook
	var p: Player = level.player
	level._release_camera(p)  # out of the van intro
	check(nb.held != null and p.held_notebook == nb.held and nb.pages.get_parent() == nb.held.viewport, "the notebook is held in your hands, its pages drawn on it")
	check(nb.open() and p.is_holding_notebook() and not p.input_locked, "Tab raises it without freezing you in place")
	check(nb.pages.current_page() == NotebookPages.Page.CASES, "it opens on its one page")
	for i in 90:
		await process_frame  # raised all the way
	var shown := p.reading_rect()
	var screen := root.get_visible_rect().size
	var full := Player.EDGE_LOOK_SPEED * 0.6
	check(shown.has_area() and p.edge_turn(Vector2(screen.x - 3, screen.y / 2), screen, shown).x > full
		and p.edge_turn(Vector2(3, screen.y / 2), screen, shown).x < -full and p.edge_turn(Vector2(screen.x / 2, screen.y - 3), screen, shown).y > full,
		"the cursor at any edge of the screen turns the view, however big the book is (its hands and sleeves don't count)")
	nb.close()
	check(not nb.is_open() and not p.is_holding_notebook(), "and Tab puts it away")
	var t: Terminal = level.desk_terminal
	check(t.screen != null and t.screen.keyboard != null and t.screen.hosted == null, "every terminal is a CRT with its own screen and keyboard")
	var sticky: StickyNote = t.find_children("*", "StickyNote", true, false)[0]
	check(t.to_local(sticky.global_position).z > t.to_local(t.screen.glass.global_position).z, "the monitor's sticky note sits in front of the glass")
	check(t.to_local(sticky.global_position).x - 0.038 > TerminalScreen.SCREEN_SIZE.x / 2.0, "and off to the right of the glass, so it never covers the screen's text")
	var sp := t.stand_point.global_position
	p.global_position = Vector3(sp.x, 0.4, sp.z + 0.3)
	for i in 60:
		await physics_frame
	var ui: TerminalUI = level.terminal_ui
	var home: Node = ui.get_parent()
	nb.open()
	t.enabled = true
	t.interact(p)
	check(p.is_using_terminal() and not p.is_holding_notebook() and not ui.visible, "E steps you up to the desk and puts the notebook away first")
	for i in 400:
		if ui.visible:
			break
		await physics_frame
	check(ui.visible and ui.is_on_screen() and t.screen.hosted == ui and not ui._dim.visible, "once the camera settles, the terminal opens on its own glass")
	check(not nb.open(), "the notebook can't come out at a terminal")
	check(ui._output.get_theme_font_size("normal_font_size") == TerminalScreen.DISPLAY_FONT and ui._input.get_theme_font_size("font_size") == TerminalScreen.DISPLAY_FONT,
		"sitting down, the screen's text stays the size it was from across the room")
	check(level.hud._subtitle.anchor_top == 0.0 and level.hud._notice.anchor_top == 1.0 and not level.hud._keys.visible, "subtitles and notices move off the glass while you're at it")
	var window := root.size
	root.size = Vector2i(1600, 900)  # a 16:9 screen (headless runs square)
	_game().open_case("memo", "What does Dr. Vale's shredded memo say?", ["memo_fragments"], level.OBJ_MEMO)
	_game().set_pieces("memo", level.MEMO_PEEK_PIECES, level.MEMO_PEEK_QUERY, level.MEMO_PEEK_STEPS)
	for i in 3:
		await process_frame
	var chip: Control = level.hud.case_chip.chip
	var cam := root.get_viewport().get_camera_3d()
	var glass_right := cam.unproject_position(t.screen.glass.global_transform * Vector3(TerminalScreen.SCREEN_SIZE.x / 2.0, 0, 0)).x
	check(chip.is_visible_in_tree() and chip.get_global_rect().position.x > glass_right and chip.get_global_rect().end.x <= 1600.0,
		"the case in hand stays on screen at the terminal, beside the glass, not over it")
	# Away from the glass the chip is wide, top right: a long notice wraps short of it.
	level.hud.subtitles_on_top(false)
	level.hud.notice("> DC-7: NO POWER TO THE RESET CIRCUIT.\n> It powers up once the terminal finds the faulted controller and logs the count for the sign-off.", 4.0, ThemeUtil.RED)
	for i in 3:
		await process_frame
	var notice_rect: Rect2 = level.hud._notice.get_global_rect()
	var wide_chip: Rect2 = level.hud.case_chip.chip.get_global_rect()
	check(notice_rect.position.x >= 0.0 and notice_rect.end.x < wide_chip.position.x and not notice_rect.intersects(wide_chip),
		"a long notice wraps short of the case chip instead of running under it or off the screen")
	level.hud.subtitles_on_top(true)
	root.size = window
	ui.run("SELECT * FROM memo_fragments")
	check(t.transcript.any(func(l): return l.contains("piece_no")), "queries typed on the glass run as usual")
	# Select the screen's text (which takes the keyboard), copy it, and keep typing.
	var out: RichTextLabel = ui._output
	out.grab_focus()
	out.select_all()
	await process_frame
	check(out.get_selected_text() != "" and not ui._input.has_focus(), "selecting the screen's text takes the keyboard off the typing line")
	var copy := InputEventKey.new()
	copy.keycode = KEY_C
	copy.ctrl_pressed = true
	copy.pressed = true
	t.screen.viewport.push_input(copy)
	await process_frame
	check(ui._input.has_focus(), "Ctrl+C copies it and hands the keyboard back to the typing line, ready to paste")
	out.grab_focus()
	ui._input.text = ""
	var key := InputEventKey.new()
	key.keycode = KEY_S
	key.unicode = "S".unicode_at(0)
	key.pressed = true
	t.screen.viewport.push_input(key)
	await process_frame
	await process_frame
	check(ui._input.has_focus() and ui._input.text == "S", "typing with the screen's text clicked still types on the typing line")
	ui._input.text = ""
	ui.close()
	await process_frame
	await process_frame
	check(ui.get_parent() == home and not ui.is_on_screen() and t.screen.hosted == null and ui._dim.visible, "stepping away puts the window back and the glass shows the screen again")
	check(level.hud._subtitle.anchor_top == 1.0 and level.hud._keys.visible, "and they come back when you step away")
	for i in 200:
		if not p.is_using_terminal():
			break
		await physics_frame
	check(not p.is_using_terminal(), "and you step back from the desk")
	_game().diegetic_ui = false
	nb.rebuild()
	check(nb.held == null and p.held_notebook == null and nb.pages.get_parent() == nb, "the setting switches back to the full-screen notebook")
	t.interact(p)
	check(ui.visible and not ui.is_on_screen(), "and the full-screen terminal")
	ui.close()
	level.queue_free()
	await process_frame


## Papers come up off the desk or wall into your hands, and sticky notes go onto
## the notebook's page (Game.diegetic_ui).
func test_pick_up_papers() -> void:
	var G = _ground_floor()
	print("Picking up papers and filing sticky notes")
	_game().new_run(5)
	_game().diegetic_ui = true
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	_lower_chapters_read([level])  # about something else: no huddle cuts in
	for i in 10:
		await physics_frame
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.global_position = G.by_desk(1.0, -0.9, 0.1)  # behind the front desk
	p.rotation.y = 0.0
	for i in 20:
		await physics_frame
	var hands: HeldPaper = p.camera.get_node_or_null("HeldPaper")
	check(hands != null, "the notebook's hands also hold papers")
	# The sticky on the desk terminal's bezel is what you aim at, not the terminal.
	var on_bezel: StickyNote = level.find_children("*", "StickyNote", true, false).filter(func(n): return n.on_terminal)[0]
	var term: Node3D = on_bezel.get_parent()
	var stand := term.to_global(Vector3(0, 0, 0.85))
	p.global_position = Vector3(stand.x, 0.1, stand.z)
	for i in 10:
		await physics_frame
	p.camera.look_at(on_bezel.global_position)
	p._ray.force_raycast_update()
	check(p._look_target() == on_bezel, "looking straight at the sticky on the terminal's bezel aims at the sticky")
	p.camera.rotation = Vector3.ZERO
	p.global_position = G.by_desk(1.0, -0.9, 0.1)
	p.rotation.y = 0.0
	for i in 10:
		await physics_frame
	var card: Document = level.find_children("*", "Document", true, false).filter(func(d): return d.title.begins_with("ScanRight"))[0]
	var home := card.global_transform
	check(card.get_prompt(p) == "[E] Read: %s" % card.title, "the ScanRight card says E reads it")
	_game().open_case("memo", "What does Dr. Vale's shredded memo say?", ["memo_fragments"])
	check(card.get_prompt(p) == "[E] Read: %s" % card.title, "and still does with the memo's case open: E picks it up to read, never files it unseen")
	_game().case_info("memo").open = false  # the rest of this walk is from before the memo's case opens
	card._on_used(p)
	var reader: DocumentReader = level.find_children("*", "DocumentReader", true, false)[0]
	check(reader.held and p.held_prop == card and not p.input_locked and not reader.view.visible, "E lifts the card off the desk into your hands, with no full-screen page and no freezing in place")
	check(not _game().has_piece("memo", "table") and not _game().has_piece("memo_order", "column"), "reading it doesn't take the card's pieces on its own")
	var at := card.piece_lines()
	check(at.size() == 2 and at.all(func(a): return a.line >= 0) and reader.page_viewport != null, "each of the card's pieces is on a line of it, before its case has said what it needs")
	check(reader.take(at[0].line) and reader.take(at[1].line) and _game().has_piece("memo", "table") and _game().has_piece("memo_order", "column"), "clicking those lines puts the card's pieces into their cases")
	for i in 120:
		if p.is_holding_prop() and p._prop_t >= 1.0:
			break
		await physics_frame
	var face: Vector3 = card.global_basis * card.read_face
	check(face.dot(p.camera.global_position - card.global_position) > 0.0, "its printed side faces you")
	check(hands.prop == card and hands.page != null and reader.page_viewport != null, "the hands hold it, with its real page on it")
	var flaps: Array = reader._hidden.duplicate()
	check(not flaps.is_empty() and flaps.all(func(g): return not g.visible) and hands.page.visible, "the tri-fold comes up opened out flat: its folded panels don't cover the page")
	var centre := p.get_viewport().get_visible_rect().size / 2.0
	check(reader.page_point(centre).x >= 0.0 and reader.page_point(Vector2(2, 2)).x < 0.0, "the pointer in the middle of the view is on the page, and the corner isn't")
	var line: String = card.lines()[4].text
	(reader.page_viewport.get_child(0) as DocumentView).copy_requested.emit(line)
	check(not reader._note_label.visible and not p.input_locked, "a line's \"+ note\" on the page asks for no name")
	check(not _game().notebook_written.any(func(n): return n.text == line.strip_edges()), "and a line no case needs isn't written down")
	reader.close()
	for i in 120:
		if not is_instance_valid(reader):
			break
		await physics_frame
	check(not is_instance_valid(reader) and p.held_prop == null and card.global_transform.origin.distance_to(home.origin) < 0.01, "E puts it back where it was")
	check(flaps.all(func(g): return g.visible), "and back on the desk it's folded as before")
	# A sheet on a wall comes off the wall the same way, its printed side to you.
	var sheet := Document.place(level.geo, G.by_desk(1.0, -2.2, 1.5), 180.0, "Wall test", ["one", "two"])
	p.look_at(G.by_desk(1.0, -2.2, p.global_position.y))
	await physics_frame
	sheet._on_used(p)
	for i in 120:
		if p.is_holding_prop() and p._prop_t >= 1.0:
			break
		await physics_frame
	face = sheet.global_basis * sheet.read_face
	check(p.held_prop == sheet and face.dot(p.camera.global_position - sheet.global_position) > 0.0, "a wall sheet comes up printed side to you")
	var big_reader: DocumentReader = level.find_children("*", "DocumentReader", true, false)[0]
	var two: Label3D = sheet.get_node("WallSheet/Line1")
	check(not hands.page.visible and two.visible, "a wall sheet in big print is read in that same big print, with no smaller page laid over it")
	var on_two := big_reader.label_rect(two).get_center()
	check(big_reader.line_at(on_two) == 1, "the pointer over a printed line finds that line")
	big_reader._hover(on_two)
	check(big_reader._chip.visible and big_reader._chip_index == 1, "and a \"+ note\" chip shows beside it")
	big_reader._chip.pressed.emit()
	check(not big_reader._note_label.visible and not _game().notebook_written.any(func(n): return n.text == "two"), "the chip asks for no name, and writes nothing no case needs")
	check(level.hud._notice.text == NotebookPages.NOT_NEEDED, "it says so: %s" % level.hud._notice.text)
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.physical_keycode = KEY_TAB
	tab.pressed = true
	var sheet_reader: DocumentReader = level.find_children("*", "DocumentReader", true, false)[0]
	sheet_reader._input(tab)
	for i in 120:
		if p.held_prop == null:
			break
		await physics_frame
	check(p.held_prop == null and not level.notebook.is_open(), "Tab puts a paper down too, without opening the notebook")
	await physics_frame
	# A form on the wall is printed small and detailed, the same page you read held up.
	var form := Document.place(level.geo, G.by_desk(1.0, -2.2, 1.5), 180.0, "Form test", [
		{"columns": ["NAME", "IN"], "widths": [3.0, 1.0]},
		{"row": ["PIKE", "22:00"], "hand": true},
	])
	var printed: MeshInstance3D = form.get_node_or_null("WallSheet/Print")
	check(form.is_form() and printed != null and form.find_children("Line*", "Label3D", true, false).is_empty(), "a form on the wall is printed as its detailed page, not in big type")
	form._on_used(p)
	for i in 120:
		if p.is_holding_prop() and p._prop_t >= 1.0:
			break
		await physics_frame
	check(not printed.visible and hands.page.visible, "held, only one copy of its page shows")
	level.find_children("*", "DocumentReader", true, false)[0].close()
	for i in 120:
		if p.held_prop == null:
			break
		await physics_frame
	check(printed.visible, "and back on the wall it's printed again")
	form.queue_free()
	# The sticky by the keyboard can be picked up and read; desk stickies are drawn big.
	var stickies: Array = level.find_children("*", "Document", true, false).filter(func(d): return d.title == "Sticky note")
	check(stickies.filter(func(d): return d.plain_text().contains("ORDER matters.") and d.is_sticky() and d.prompt == "Take the sticky note").size() == 1, "the sticky by the keyboard is a sticky note you take, not a paper you read")
	check(stickies.any(func(d): return d.plain_text().contains("ORDER BY ... DESC") and d.position.distance_to(G.on_desk(-2.25, 0.28)) < 0.5), "and the night desk's DESC reminder sits by the visitor book")
	var desk_sticky: StickyNote = level.find_children("*", "StickyNote", true, false).filter(func(n): return not n.on_terminal)[0]
	check(desk_sticky.find_child("StickyNote", false, false).scale.x > 1.2, "stickies lying on the desk are drawn big enough to read standing up")
	# The notebook: one page, no tabs to turn with the number keys; Tab closes it.
	level.notebook.open()
	var three := InputEventKey.new()
	three.keycode = KEY_3
	three.physical_keycode = KEY_3
	three.pressed = true
	level.notebook._unhandled_input(three)
	check(level.notebook.pages.current_page() == NotebookPages.Page.CASES, "3 turns no tab: the notebook is one page")
	level.notebook._unhandled_input(tab)
	check(not level.notebook.is_open(), "and Tab puts it away")
	for i in 40:
		await physics_frame
	# A loose sticky note goes onto the notebook's page, then in the notebook.
	var sticky: StickyNote = level.find_children("*", "StickyNote", true, false).filter(func(n): return not n.on_terminal)[0]
	var id := sticky.note_id
	sticky._on_used(p)
	check(p.is_filing() and level.notebook.is_open(), "taking a sticky note opens the notebook and puts the note on its page")
	for i in 240:
		if _game().notebook_notes.has(id):
			break
		await physics_frame
	check(_game().notebook_notes.has(id) and not is_instance_valid(sticky), "once it lands it's in the notebook, and gone from the desk")
	# A handwritten sticky goes the same way, never up in your hands as a paper:
	# its clue waits under Other notes until its case opens.
	var order: Document = stickies.filter(func(d): return d.plain_text().contains("ORDER matters."))[0]
	for i in 60:
		if not p.is_filing() and level.notebook.is_open():
			break
		await physics_frame
	level.notebook.close()
	check(level.hud.case_chip.next.visible == (level.hud.case_chip.next.text != ""), "closing the notebook leaves the chip's Next line as it was")
	for i in 60:
		await physics_frame
	order._on_used(p)
	check(p.held_prop == null and p.is_filing() and level.notebook.is_open() and level.notebook.pages.current_page() == NotebookPages.Page.CASES, "a handwritten sticky goes onto the Cases page, not up in your hands")
	for i in 240:
		if not p.is_filing():
			break
		await physics_frame
	var noted: Array = _game().notebook_written.filter(func(w): return w.text.contains("ORDER matters."))
	check(noted.size() == 1 and noted[0].case == "memo_order" and not is_instance_valid(order), "once it lands its clue is in the notebook for the case the sort belongs to, and it's gone from the desk")
	_game().open_case("memo", "What does Dr. Vale's shredded memo say?")
	var memo_page: String = level.notebook.pages.section_text(NotebookPages.Page.CASES)
	check(memo_page.contains("shredded memo") and not memo_page.contains("ORDER matters."), "it isn't on the memo's page")
	_game().solve_case("memo", "read.")
	_game().case_info("memo").erase("fresh_solve")
	_game().open_case("memo_order", "Which scrap comes first?")
	check(level.notebook.pages.section_text(NotebookPages.Page.CASES).contains("ORDER matters."), "it's evidence on the sort's own page once that case opens")
	# One stuck on a wall stays there; each player copies it.
	var wall := Document.place(level.geo, G.by_desk(1.0, -2.2, 1.5), 180.0, "Sticky note", [{"text": "Bulb's dead.", "hand": true}], false, "sticky")
	check(wall.prompt == "Copy the sticky note into your notebook", "a sticky on a wall is copied")
	wall.take_sticky(null)
	await physics_frame
	check(is_instance_valid(wall) and wall.visible and wall.get_prompt(p) == "" and _game().notebook_written.any(func(w): return w.text == "Bulb's dead." and w.case == ""), "it stays on the wall, and with no case it goes under Other notes")
	_game().diegetic_ui = false
	level.queue_free()
	await process_frame


func test_elevator() -> void:
	print("Elevator")
	var stage := Node3D.new()
	root.add_child(stage)
	var geo := Node3D.new()
	stage.add_child(geo)
	var lift := Elevator.create(stage, geo, Vector3.ZERO, 0, "1")
	var dest := Elevator.create(stage, geo, Vector3(40, 0, 10), 90, "B2")
	var a := Player.new()
	var b := Player.new()
	a.local_control = false
	b.local_control = false
	a.position = Vector3(0.4, 0.1, 1.2)
	b.position = Vector3(0, 0.1, -3.0)
	stage.add_child(a)
	stage.add_child(b)
	lift.open(true)
	for i in 3:
		await physics_frame
	check(not lift.press() and lift.headcount() == Vector2i(1, 2), "the button waits for every living player")
	b.health = 0.0
	check(lift.headcount() == Vector2i(1, 1), "a downed player doesn't hold the doors")
	b.health = 100.0
	b.global_position = Vector3(-0.5, 0.1, 1.5)
	for i in 3:
		await physics_frame
	check(lift.press() and lift.is_closing, "with the whole crew in, the doors close")
	await lift.closed
	var a_local: Vector3 = lift.to_local(a.global_position)
	var a_yaw: float = a.rotation.y
	lift.link_to(dest)
	check(Elevator.level_of("G") == 0 and Elevator.level_of("B2") == -2 and Elevator.level_of("22") == 22 and Elevator.label_of(-1) == "B1" and Elevator.label_of(14) == "14", "tower floors: G is ground, Bn below it")
	lift.ride(0.3)
	var seen: Array[String] = []
	var arrow := ""
	while lift.riding:
		var f: String = lift.art.call("get_floor")
		if seen.is_empty() or seen[-1] != f:
			seen.append(f)
		if arrow == "":
			arrow = (lift.art.get("_arrows")[0] as Label3D).text
		await process_frame
	check(seen == ["1", "G", "B1", "B2"], "the indicator counts down through every floor on the way (%s)" % [seen])
	check(arrow == "v", "and the arrow points down")
	check(dest.to_local(a.global_position).distance_to(a_local) < 0.01 and dest.contains(b.global_position), "the ride carries everyone to the same spot in the next car")
	check(is_equal_approx(angle_difference(a_yaw + PI / 2, a.rotation.y), 0.0), "facing the same way relative to the car")
	await dest.opened
	check(dest.open_amount == 1.0 and lift.open_amount == 0.0, "the next car's doors open; the old ones stay shut")
	stage.queue_free()
	await process_frame


# --- Floor 18: the Records Archive (Level 3) ----------------------------------------

## Inside floor 18's arrival stairwell (Level 3 local): the landing, clear of the flight.
const L3_LANDING_BOX := AABB(Vector3(-12.2, -0.5, 8.1), Vector3(4.2, 3, 3.8))
## Inside its exit stairwell, past the lobby's east door.
const L3_STAIRS_DOWN := Vector3(10.3, 0.1, 10.0)


## The readers' log points at one side room that night, the reading room over the
## whole log; the catalogue and the slips read the same on every seed.
## The box labels on the stacks' shelf faces: one per catalogue row, each in its
## own spot, on every seed (two boxes on the same shelf printed over each other).
func test_stack_labels_apart() -> void:
	print("Stack box labels never overlap, 200 seeds")
	var l3 = load("res://scripts/levels/level_3.gd")
	var apart := true
	var on_unit := true
	var crowded := 0  # aisles with two boxes on one shelf: what used to overlap
	for s in 200:
		var db := FacilityDB.new()
		db.load_seed(Level3Data.build(s).sql)
		for a in 5:
			var rows: Array = db.run_silent(l3.STACK_LABELS_SQL % ("A%d" % (a + 1)))
			var spots: Array[Vector2] = l3.stack_label_spots(rows)
			var shelves := {}
			for r in rows:
				shelves[r["shelf"]] = true
			if shelves.size() < rows.size():
				crowded += 1
			for i in spots.size():
				if absf(spots[i].y - ArchiveFloor.STACK_UNIT_Z) > ArchiveFloor.STACK_UNIT_LEN / 2 - 0.4:
					on_unit = false
				for j in range(i + 1, spots.size()):
					if absf(spots[i].x - spots[j].x) < 0.3 and absf(spots[i].y - spots[j].y) < 0.8:
						apart = false
	check(crowded > 50, "aisles often have two boxes on one shelf (%d of 1000)" % crowded)
	check(apart, "every box label in an aisle has its own spot, at least 0.8 m from any other on its shelf")
	check(on_unit, "and all of them are on the shelf unit's face")
	# In the level: the labels themselves don't overlap, and each is on its unit,
	# where the dressing puts a shelf tag behind it (ArtDress Level 3, _stacks).
	_game().new_run(7)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	for i in 5:
		await physics_frame
	var labels: Array = []
	var tagged := true
	var af = load("res://scripts/world/archive_floor.gd")
	for u in level.stack_units:
		var c: Vector3 = u.position
		if not is_equal_approx(c.z, af.STACK_UNIT_Z):
			continue  # the north run carries no labels
		var bounds := AABB(Vector3(c.x - 0.63, -0.1, c.z - af.STACK_UNIT_LEN / 2 - 0.06), Vector3(1.26, 3.8, af.STACK_UNIT_LEN + 0.12)).grow(0.05)
		for l in level.geo.get_children():
			if l is Label3D and absf(l.position.x - (c.x + 0.61)) < 0.02 and l.position.y < 3.0:
				labels.append(l)
				tagged = tagged and bounds.has_point(l.position)
	# Each label's printed area on the shelf face (z along the unit, y up), from its text.
	var areas: Array[Rect2] = []
	for l in labels:
		var f: Font = l.font if l.font else ThemeDB.fallback_font
		var ink: Vector2 = f.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, l.font_size) * l.pixel_size
		areas.append(Rect2(Vector2(l.position.z, l.position.y) - ink / 2.0, ink))
	var overlap := ""
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			if absf(labels[i].position.x - labels[j].position.x) < 0.1 and areas[i].intersects(areas[j]):
				overlap = "%s / %s" % [labels[i].text.replace("\n", " "), labels[j].text.replace("\n", " ")]
	check(labels.size() >= 20 and overlap == "", "in the stacks, no two box labels overlap (%d labels%s)" % [labels.size(), "" if overlap == "" else "; overlapping: " + overlap])
	check(tagged, "and every one is inside its shelf unit, where it gets a shelf tag")
	level.queue_free()
	await process_frame


func test_level_3_data_every_seed() -> void:
	print("Level 3 data, 50 seeds")
	var l3 = load("res://scripts/levels/level_3.gd").new()
	var night: String = "SELECT room, COUNT(*) AS n FROM access_log WHERE time LIKE '%s%%' GROUP BY room ORDER BY n DESC" % Level3Data.NIGHT
	var whole := "SELECT room, COUNT(*) AS n FROM access_log GROUP BY room ORDER BY n DESC"
	var host_wins := true
	var decoy_wins := true
	var no_ties := true
	var wrongs_fail := true
	var tally_route := true
	var sources := true
	var slips_ok := true
	var depts_ok := true
	var nulls_ok := true
	var route_ok := true
	var code_ok := true
	var forms_ok := true
	var window_ok := true
	var cart_ok := true
	var taped_ok := true
	var codes := {}
	var hosts := {}
	for s in 50:
		var data := Level3Data.build(s)
		var db := FacilityDB.new()
		db.load_seed(data.sql)
		# Every correct form passes: the busiest room with its count as one row, a
		# COUNT on a column, an alias; a lone raw row doesn't, nor a one-row total.
		for right in [
			"SELECT room, COUNT(*) FROM access_log WHERE time LIKE '%s%%' GROUP BY room ORDER BY COUNT(*) DESC LIMIT 1" % Level3Data.NIGHT,
			"SELECT room, COUNT(badge_id) AS swipes FROM access_log WHERE time LIKE '%s%%' GROUP BY room ORDER BY swipes DESC LIMIT 1" % Level3Data.NIGHT,
			"SELECT COUNT(*) AS n, room FROM access_log WHERE time LIKE '%s%%' GROUP BY room ORDER BY n DESC" % Level3Data.NIGHT,
		]:
			if not l3.visits_puzzle.matches(db, db.execute(right)):
				forms_ok = false
		for wrong in [
			"SELECT room FROM access_log WHERE time LIKE '%s%%' LIMIT 1" % Level3Data.NIGHT,
			"SELECT room, COUNT(*) FROM access_log WHERE time LIKE '%s%%' LIMIT 1" % Level3Data.NIGHT,
			"SELECT room, COUNT(*) FROM access_log GROUP BY room ORDER BY COUNT(*) DESC LIMIT 1",
		]:
			if l3.visits_puzzle.matches(db, db.execute(wrong)):
				forms_ok = false
		for right in ["SELECT COUNT(slip_no) FROM retrieval_slips WHERE status = 'open'", "SELECT COUNT(*) AS n FROM retrieval_slips WHERE status = 'open'", "SELECT COUNT(*) FROM retrieval_slips WHERE status = 'open'"]:
			if not l3.slips_puzzle.matches(db, db.execute(right)):
				forms_ok = false
		for right in ["SELECT room, COUNT(*) AS swipes FROM access_log GROUP BY room", "SELECT COUNT(badge_id), room FROM access_log GROUP BY room"]:
			if not l3.tally_puzzle.matches(db, db.execute(right)):
				forms_ok = false
		# The night's swipes all fall between 19:00 and 23:00 on the 15th: nothing crosses
		# midnight, and nobody is still swiping once the crew is in the building.
		for row in db.run_silent("SELECT time FROM access_log WHERE time LIKE '%s%%'" % Level3Data.NIGHT):
			var hour := int(str(row["time"]).get_slice(" ", 1).get_slice(":", 0))
			if hour < Level3Data.NIGHT_FROM or hour >= Level3Data.NIGHT_TO:
				window_ok = false
		if not db.run_silent("SELECT time FROM access_log WHERE time LIKE '1997-10-16%'").is_empty() or db.run_silent("SELECT time FROM access_log WHERE time LIKE '%s%%'" % Level3Data.NIGHT).size() < 20:
			window_ok = false
		# The returns cart: this week's returns and the one or two nobody checked back
		# in, each with its label; the key box is one of those, among enough others
		# that opening them all is slow. Older returns are back on their shelves.
		var on_cart := db.run_silent("SELECT box_id FROM retrieval_slips WHERE status = 'filled' AND (returned_at IS NULL OR returned_at LIKE '1997-10-13%' OR returned_at LIKE '1997-10-14%') ORDER BY box_id").map(func(r): return r["box_id"])
		var cart: Array = data.cart.duplicate()
		cart.sort()
		if cart != on_cart or cart.size() < 7 or not data.unreturned.has(data.key_box) or db.run_silent("SELECT status FROM catalogue WHERE box_id = '%s'" % data.key_box)[0]["status"] != "out":
			cart_ok = false
		if db.run_silent("SELECT COUNT(*) AS n FROM catalogue WHERE status = 'returned'")[0]["n"] != cart.size() - data.unreturned.size():
			cart_ok = false
		var older := db.run_silent("SELECT c.status FROM retrieval_slips s JOIN catalogue c ON c.box_id = s.box_id WHERE s.status = 'filled' AND s.returned_at < '1997-10-13'")
		if older.is_empty() or older.any(func(r): return r["status"] != "on shelf"):
			cart_ok = false
		# No route to the stairs skips the lock, the safe room and the IS NULL query:
		# no box on the cart opens until the note (behind the lock) is read and the
		# desk's query has named it, and then only the box or two named.
		l3.data = data
		for gates in [[false, data.unreturned], [true, []], [false, []]]:
			l3.note_read = gates[0]
			l3.cart_named = gates[1]
			if data.cart.any(func(b): return l3._box_openable(b)):
				taped_ok = false
		l3.note_read = true
		l3.cart_named = data.unreturned.duplicate()
		for b in data.cart:
			if l3._box_openable(b) != data.unreturned.has(b):
				taped_ok = false
		if not l3._box_openable(data.key_box):
			taped_ok = false
		# The lock's question accepts the raw rows, DISTINCT and a GROUP BY alike.
		for right in ["SELECT * FROM access_log WHERE room = '%s'" % data.host, "SELECT DISTINCT badge_id FROM access_log WHERE room = '%s'" % data.host, "SELECT badge_id, COUNT(*) FROM access_log WHERE room = '%s' GROUP BY badge_id" % data.host]:
			var kp := Puzzle.new("keyholder", "SELECT badge_id FROM access_log WHERE room = '%s'" % data.host, ["badge_id"], false)
			kp.distinct = true
			var r := db.execute(right)
			if not kp.matches(db, r) or kp.matches(db, db.execute("SELECT DISTINCT badge_id FROM access_log")):
				forms_ok = false
		var by_night := db.run_silent(night)
		if by_night.is_empty() or by_night[0]["room"] != data.host or not Level3Data.CANDIDATES.has(data.host):
			host_wins = false
		if db.run_silent(whole)[0]["room"] != "READING ROOM":
			decoy_wins = false
		var counts := {}
		for row in by_night:
			counts[int(row["n"])] = true
		if counts.size() != by_night.size():
			no_ties = false
		if not l3.visits_puzzle.matches(db, db.execute(night)) or not l3.visits_puzzle.matches(db, db.execute(night.replace(" AS n", "").replace("ORDER BY n", "ORDER BY COUNT(*)"))):
			host_wins = false
		for wrong in [
			whole,
			night.replace("DESC", "ASC"),
			"SELECT room FROM access_log WHERE time LIKE '%s%%' GROUP BY room" % Level3Data.NIGHT,
			"SELECT badge_id, COUNT(*) AS n FROM access_log WHERE time LIKE '%s%%' GROUP BY badge_id ORDER BY n DESC" % Level3Data.NIGHT,
			"SELECT * FROM access_log LIMIT 5",
		]:
			if l3.visits_puzzle.matches(db, db.execute(wrong)):
				wrongs_fail = false
		# Reading one badge's rows and tallying by hand gets there too.
		var mine := db.run_silent("SELECT room, COUNT(*) AS n FROM access_log WHERE badge_id = '%s' GROUP BY room ORDER BY n DESC" % data.visitor_badge)
		if mine.is_empty() or mine[0]["room"] != data.host or db.run_silent("SELECT * FROM access_log WHERE badge_id = '%s'" % data.visitor_badge).size() > TerminalUI.MAX_ROWS_SHOWN:
			tally_route = false
		for row in db.run_silent("SELECT DISTINCT room FROM access_log"):
			if not Level3Data.ROOMS.has(row["room"]):
				sources = false  # a row with no reader in the world
		for row in db.run_silent("SELECT DISTINCT room, aisle FROM catalogue"):
			if row["room"] == "STACKS" and not str(row["aisle"]).begins_with("A"):
				sources = false
			if row["room"] != "STACKS" and not Level3Data.CANDIDATES.has(row["room"]):
				sources = false
		var open_n := int(db.run_silent("SELECT COUNT(*) AS n FROM retrieval_slips WHERE status = 'open'")[0]["n"])
		if open_n != data.open_slips or open_n < 3 or open_n > 5 or not l3.slips_puzzle.matches(db, db.execute("SELECT COUNT(*) FROM retrieval_slips WHERE status = 'open'")):
			slips_ok = false
		var depts := db.run_silent("SELECT DISTINCT dept FROM catalogue WHERE room = 'STACKS'").size()
		var all_rows := db.run_silent("SELECT dept FROM catalogue WHERE room = 'STACKS'").size()
		if depts < 2 or depts >= all_rows or not l3.depts_puzzle.matches(db, db.execute("SELECT DISTINCT dept FROM catalogue WHERE room = 'STACKS'")) or l3.depts_puzzle.matches(db, db.execute("SELECT dept FROM catalogue WHERE room = 'STACKS'")):
			depts_ok = false
		for wrong in ["SELECT COUNT(*) FROM retrieval_slips", "SELECT COUNT(*) FROM retrieval_slips WHERE status = 'filled'"]:
			if l3.slips_puzzle.matches(db, db.execute(wrong)):
				slips_ok = false
		for wrong in ["SELECT DISTINCT title FROM catalogue WHERE room = 'STACKS'", "SELECT DISTINCT dept FROM catalogue"]:
			if l3.depts_puzzle.matches(db, db.execute(wrong)):
				depts_ok = false
		# IS NULL: the boxes pulled and never brought back. The cell is a real NULL.
		var out_boxes := db.run_silent("SELECT box_id FROM catalogue WHERE status = 'out' ORDER BY box_id").map(func(r): return r["box_id"])
		var unreturned: Array = data.unreturned.duplicate()
		unreturned.sort()
		if unreturned.is_empty() or unreturned.size() > 2 or out_boxes != unreturned:
			nulls_ok = false
		if int(db.run_silent("SELECT COUNT(*) AS n FROM retrieval_slips WHERE returned_at = '' OR returned_at = 0")[0]["n"]) != 0:
			nulls_ok = false
		for right in ["SELECT box_id FROM retrieval_slips WHERE status = 'filled' AND returned_at IS NULL", "SELECT * FROM retrieval_slips WHERE returned_at IS NULL AND status = 'filled'"]:
			if not l3.unreturned_puzzle.matches(db, db.execute(right)):
				nulls_ok = false
		for wrong in [
			"SELECT box_id FROM retrieval_slips WHERE returned_at = NULL",
			"SELECT box_id FROM retrieval_slips WHERE returned_at = ''",
			"SELECT box_id FROM retrieval_slips WHERE returned_at IS NULL",
			"SELECT box_id FROM retrieval_slips WHERE status = 'filled' AND returned_at IS NOT NULL",
			"SELECT box_id FROM retrieval_slips WHERE status = 'filled'",
		]:
			if l3.unreturned_puzzle.matches(db, db.execute(wrong)):
				nulls_ok = false
		# The catalogue route: Mercer's boxes name the room without the night's log.
		# The LIKE-only route (three repeated rows), DISTINCT, SELECT * and a title match all pass.
		for right in ["SELECT room FROM catalogue WHERE note LIKE '%archivist%'", "SELECT DISTINCT room FROM catalogue WHERE dept = 'EXECUTIVE'", "SELECT * FROM catalogue WHERE dept = 'EXECUTIVE'", "SELECT room FROM catalogue WHERE title LIKE 'Founder%'"]:
			var r := db.execute(right)
			if not l3.mercer_puzzle.matches(db, r) or r.rows[0]["room"] != data.host:
				route_ok = false
		for wrong in ["SELECT DISTINCT room FROM catalogue", "SELECT DISTINCT room FROM catalogue WHERE room != 'STACKS'", "SELECT dept FROM catalogue WHERE dept = 'EXECUTIVE'", "SELECT * FROM access_log WHERE room = '%s'" % data.host]:
			if l3.mercer_puzzle.matches(db, db.execute(wrong)):
				route_ok = false
		if data.mercer_boxes.size() != 3:
			sources = false
		# The lock's code is the night visitor's badge number (Mercer's own, an E- badge
		# in his name), and only that badge used the host room's reader.
		var badges := db.run_silent("SELECT DISTINCT badge_id FROM access_log WHERE room = '%s'" % data.host)
		if data.code.length() != 4 or not data.code.is_valid_int() or data.visitor_badge != "E-" + data.code or badges.size() != 1 or db.run_silent("SELECT DISTINCT holder FROM access_log WHERE badge_id = '%s'" % data.visitor_badge) != [{"holder": "MERCER, H."}] or badges[0]["badge_id"] != data.visitor_badge or Level3Data.DAY_BADGES.any(func(b): return b[0] == data.visitor_badge):
			code_ok = false
		codes[data.code] = true
		hosts[data.host] = true
	check(host_wins, "that night, the host room's reader logged the most visits, and GROUP BY + ORDER BY COUNT(*) DESC ranks it first")
	check(decoy_wins, "over the whole log the reading room wins: the night matters")
	check(no_ties, "no two rooms tie that night, so the order is the same on every machine")
	check(wrongs_fail, "no WHERE, ASC, no ORDER BY, grouping by badge and LIMIT never pass the visits check")
	check(tally_route, "one badge's rows alone point at the room, and fit on one screen to tally by hand")
	check(sources, "every log room has a reader, every box an aisle or a side room, and Mercer's three boxes are in the host room")
	check(slips_ok, "3 to 5 slips are open, and COUNT(*) on them passes the slips check; counting every slip or the filled ones doesn't")
	check(depts_ok, "the stacks' departments repeat: DISTINCT collapses them, and the plain list, the wrong column and every room don't pass")
	check(nulls_ok, "one or two pulled boxes never came back: returned_at IS NULL finds them (and the catalogue says 'out'); = NULL, = '', no status, IS NOT NULL and the filled list don't")
	check(route_ok, "the catalogue route: Mercer's boxes (his department, the archivist note, the title) name the room, with or without DISTINCT; broader lists and the reader's rows don't")
	check(forms_ok, "every correct form passes: the top room with its count, COUNT on a column, aliases, the raw rows for the lock; a lone raw row and the whole log's top room don't")
	check(window_ok, "the night's swipes all fall between 19:00 and 23:00 on the 15th, before the crew signs in; none cross midnight")
	check(cart_ok, "the returns cart holds this week's returns and the box or two nobody checked back in (7 or more); the key box is one of those, 'out' in the catalogue; this week's are 'returned', older ones back 'on shelf'")
	check(taped_ok, "every seed: no box on the cart opens before Mercer's note is read and the IS NULL query has named it; then only the unreturned box or two, the key's among them")
	check(hosts.size() == Level3Data.CANDIDATES.size(), "the safe room hides behind a different side room on different runs (%s)" % [hosts.keys()])
	check(code_ok and codes.size() > 40, "the lock's code is the four digits of the one badge that used the host room's reader, and it changes with the seed")
	var building := FacilityDB.new()
	building.load_seed(Level2Data.build(1).sql)
	var doors_before := building.run_silent("SELECT id FROM doors").size()
	var lights_before := building.run_silent("SELECT id FROM lights").size()
	var stacked: bool = building.db.query(Level3Data.build(1).sql)
	check(stacked and building.run_silent("SELECT id FROM doors").size() == doors_before + 6 and building.run_silent("SELECT id FROM lights WHERE floor = 18").size() == 12 and building.run_silent("SELECT id FROM lights").size() == lights_before + 12,
		"the wing's seed loads on top of Level 2's: six ARC- doors and twelve floor-18 lights added")
	check(building.run_silent("SELECT status FROM lights WHERE id = 'L18-STACKS'")[0]["status"] != "ok", "the dark stacks have a cause in the lights table")
	l3.free()


## Under the desk's policy no query shows more than 20 rows, so a bare look at a
## table shows only its first 20 in stored order. Mercer's boxes and the slips
## nobody checked back in are never among them, on any seed: a WHERE, or a sort,
## has to bring them up. Mercer's PC is off the network, its own small table.
func test_level_3_rows_past_cap() -> void:
	print("Level 3: the rows that matter sit past the policy's cap, 200 seeds")
	var l3 = load("res://scripts/levels/level_3.gd").new()
	var exec_late := true
	var host_late := true
	var unreturned_late := true
	var sizes_ok := true
	var pc_ok := true
	var pc_forms := true
	var first_exec := 1000
	for s in 200:
		var data := Level3Data.build(s)
		var db := FacilityDB.new()
		db.load_seed(data.sql)
		var cap := TerminalPolicy.CAP
		var rows := db.run_silent("SELECT box_id, dept, room FROM catalogue")
		for i in rows.size():
			if rows[i]["dept"] == "EXECUTIVE":
				first_exec = mini(first_exec, i)
				if i < cap:
					exec_late = false
		if db.run_silent("SELECT room FROM catalogue LIMIT %d" % cap).any(func(r): return r["room"] == data.host):
			host_late = false
		var filled := db.run_silent("SELECT box_id FROM retrieval_slips WHERE status = 'filled' LIMIT %d" % cap).map(func(r): return r["box_id"])
		var first := db.run_silent("SELECT box_id FROM retrieval_slips LIMIT %d" % cap).map(func(r): return r["box_id"])
		if data.unreturned.any(func(b): return filled.has(b) or first.has(b)):
			unreturned_late = false
		if db.run_silent("SELECT slip_no FROM retrieval_slips").size() != Level3Data.SLIPS or rows.size() <= 2 * cap:
			sizes_ok = false
		# Mercer's PC: twenty of his slips, two filled and never back, two or three open
		# with no dates, the rest back on a later day.
		var pc := FacilityDB.new()
		pc.load_seed(data.pc_sql)
		var out := pc.run_silent("SELECT box_id FROM pulled WHERE status = 'filled' AND back_on IS NULL ORDER BY box_id").map(func(r): return r["box_id"])
		var mine: Array = data.mercer_out.duplicate()
		mine.sort()
		var opens := pc.run_silent("SELECT box_id FROM pulled WHERE status = 'open' AND pulled_on IS NULL AND back_on IS NULL")
		var back := pc.run_silent("SELECT pulled_on, back_on FROM pulled WHERE back_on IS NOT NULL")
		if out != mine or out.size() != 2 or opens.size() != data.mercer_open.size() or opens.size() < 2 or opens.size() > 3 or pc.run_silent("SELECT box_id FROM pulled").size() != Level3Data.PULLED:
			pc_ok = false
		if back.any(func(r): return str(r["back_on"]) < str(r["pulled_on"])) or not db.run_silent("SELECT name FROM sqlite_master WHERE name = 'pulled'").is_empty():
			pc_ok = false
		for right in [l3.PC_QUERY, "SELECT * FROM pulled WHERE back_on IS NULL AND status = 'filled'", "SELECT box_id, title FROM pulled WHERE status = 'filled' AND back_on IS NULL"]:
			if not l3.pc_puzzle.matches(pc, pc.execute(right)):
				pc_forms = false
		for wrong in ["SELECT box_id FROM pulled WHERE back_on IS NULL", "SELECT box_id FROM pulled WHERE status = 'filled' AND back_on = NULL", "SELECT box_id FROM pulled WHERE status = 'filled'", "SELECT box_id FROM pulled WHERE status = 'filled' AND back_on IS NOT NULL"]:
			if l3.pc_puzzle.matches(pc, pc.execute(wrong)):
				pc_forms = false
	check(exec_late, "Mercer's EXECUTIVE boxes are never in the catalogue's first 20 rows (the earliest is row %d)" % (first_exec + 1))
	check(host_late, "nor is any box filed in his room: a capped look at the catalogue never names it")
	check(unreturned_late, "the slips nobody checked back in are past the first 20, of all slips and of the filled ones")
	check(sizes_ok, "40 slips, and a catalogue far longer than 20 rows")
	check(pc_ok, "Mercer's PC: 20 slips of his own, off the building's database; two filled with no date back, two or three open with no dates")
	check(pc_forms, "his question passes with the box ids, SELECT * or extra columns; no status, = NULL, the filled list and IS NOT NULL don't")
	l3.free()


## The floor on its own: arrive on the landing behind a shut fire door you open, the
## stairs down locked, dark stacks with a cause, side rooms whose shelving hides the
## back wall until the crank is turned, and the desk's stations.
## ArchiveFloor holds floor 18's rooms, doorways and named places, and the floor is
## built from them: every paper lies on its named place, every reader and door stands
## where the list says, and every doorway is a gap in its room's walls.
func test_archive_floor_places() -> void:
	print("Floor 18: rooms and named places (ArchiveFloor)")
	var af = load("res://scripts/world/archive_floor.gd")
	_game().new_run(7)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	await process_frame
	var papers := {"Facilities memo": "facilities_memo", "Push-button locks": "locks_notice", "Retrieval slips": "clipboard",
		"Clerk's sticky": "clerk_sticky", "Retention review memo": "retention_memo", "Reader tally": "reader_tally",
		"Stacks lighting notice": "lighting_notice", "Reader exceptions": "exceptions_sheet", "Note on the returns cart": "cart_note",
		TerminalPolicy.CARD_TITLE: "policy_card"}
	var docs: Array = level.find_children("*", "Document", true, false)
	for title in papers:
		var name: String = papers[title]
		var found: Array = docs.filter(func(d): return d.title == title)
		check(found.size() == 1 and level.to_local(found[0].global_position).distance_to(af.at(name)) < 0.01 \
			and absf(wrapf(found[0].rotation_degrees.y - af.yaw(name), -180.0, 180.0)) < 0.01, "%s lies on its named place, %s" % [title, name])
		check(af.anchor(name).origin == af.at(name), "%s's anchor is a transform at the same place" % name)
	for name in ["drawer_labels", "exec_card", "w3_sticky"]:
		var on: Array = docs.filter(func(d): return level.to_local(d.global_position).distance_to(af.at(name)) < 0.01)
		check(on.size() == 1, "a paper lies on %s" % name)
	check(level.to_local(level.desk.global_position).distance_to(af.at("desk_terminal")) < 0.01, "the records desk's terminal is on its named place")
	# Every reader, from the list and the side rooms', and each one's screen in front of it.
	var readers: Array = level.geo.find_children("Reader*", "Node3D", false, false).filter(func(n): return not (n is Document))
	var listed: Array = af.READERS.duplicate()
	for room in af.SIDE_ROOMS:
		listed.append(af.side_reader(room))
	for r in listed:
		check(readers.any(func(n): return n.position.distance_to(r[0]) < 0.01 and absf(wrapf(n.rotation_degrees.y - r[1], -180.0, 180.0)) < 0.01),
			"the %s reader at %s is where ArchiveFloor says" % [r[2], r[0]])
	check(readers.size() == listed.size(), "and there are no others (%d of %d)" % [readers.size(), listed.size()])
	# Each door in its doorway; each doorway a gap in its room's wall (nothing solid there).
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	for i in 3:
		await physics_frame
	for room in af.DOORWAYS:
		var r: Rect2 = af.rooms()[room]
		for d in af.DOORWAYS[room]:
			var along: float = d[1]
			var at := Vector3()
			match d[0]:
				"n": at = Vector3(along, 1.0, af.north(r))
				"s": at = Vector3(along, 1.0, af.south(r))
				"w": at = Vector3(af.west(r), 1.0, along)
				"e": at = Vector3(af.east(r), 1.0, along)
			var q := PhysicsShapeQueryParameters3D.new()
			var probe := BoxShape3D.new()
			probe.size = Vector3(0.3, 0.3, 0.3)
			q.shape = probe
			q.transform = Transform3D(Basis(), level.to_global(at))
			q.collision_mask = 1
			var hits: Array = space.intersect_shape(q, 8).filter(func(h): return h.collider is StaticBody3D and level.geo.is_ancestor_of(h.collider))
			check(hits.is_empty(), "%s: the %s wall's doorway at %.1f is open (nothing static in it)" % [room, d[0], along])
	for room in level.room_doors:
		var door = level.room_doors[room]
		var at: Vector3 = level.to_local(door.global_position)
		var r: Rect2 = af.side_room(room) if af.SIDE_ROOMS.has(room) else af.rooms().get({"SUPPLY": "supply", "SHRED ROOM": "shred", "MICROFICHE": "fiche"}.get(room, ""), Rect2())
		check(r.grow(0.6).has_point(Vector2(at.x, at.z)), "the %s door stands on its room's wall" % room)
	for name in af.names():
		var p: Vector3 = af.at(name)
		var inside := false
		for r in af.rooms().values():
			inside = inside or (r as Rect2).grow(0.2).has_point(Vector2(p.x, p.z))
		check(inside, "the named place %s is inside a room" % name)
	var dress = load("res://scripts/art/dress_level_3.gd")  # DressLevel3: by path, it reaches the Game autoload
	check(af.zone(af.STACKS, 6.0) == dress.STACKS and dress.DARK_CHECK.size() == 12, "the dressing's zones are the floor's rooms")
	var stairwell = load("res://scripts/world/stairwell.gd")
	check(af.STAIR_DOOR == Vector2(stairwell.DOOR_W, stairwell.DOOR_H), "the lobby's stair doorways are the stairwells' doors")
	level.free()


func test_level_3_scene() -> void:
	print("Level 3 scene")
	_game().new_run(11)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await physics_frame
	var p: Player = level.player
	check(not level.stair_in.is_open and not level.stair_in.locked, "the fire door from the stairs is shut, and opens for the crew")
	check(level.stair_out.locked and not level.stair_out.is_open, "the stairs down are locked after hours")
	check(L3_LANDING_BOX.has_point(level.to_local(p.global_position)) and p.is_on_floor(), "players start on the stairwell landing (%s)" % level.to_local(p.global_position))
	var af = load("res://scripts/world/archive_floor.gd")
	var staff: Array = af.STAFF_ROOMS.values().map(func(r): return r[1])
	var ids: Array = level.doors.keys().filter(func(id): return not id in staff and id != "ARC-LEGAL-CAGE")  # the cage's gate: archive_cage_tests
	ids.sort()
	check(ids == ["ARC-COLD", "ARC-FICHE", "ARC-MAP", "ARC-SHRED", "ARC-SUPPLY", "ARC-VAULT-C"] and ids.all(func(id): return (level.doors[id].is_hinged() or id == "ARC-SHRED") and not level.doors[id].locked),
		"every side room has an ordinary door that shuts, in the doors table; the shredding room a roll-up (%s)" % [ids])
	var open_ids: Array = af.OPEN_STAFF.map(func(k): return af.STAFF_ROOMS[k][1])
	check(staff.all(func(id): return level.doors.has(id) and level.doors[id].locked == not (id in open_ids) and level.doors[id].is_hinged() and level.db.run_silent("SELECT * FROM doors WHERE id = '%s'" % id).is_empty()),
		"the staff rooms the rebuild adds have ordinary doors, none of them in the doors table: the furnished ones open, the rest locked for now")
	var steps = load("res://scripts/audio/sfx_steps.gd")
	var floors: Array = level.geo.get_children().filter(func(b): return String(b.name).begins_with("Floor"))
	var floor_at := func(x: float, z: float) -> Node:
		var best: Node = null
		for b in floors:
			if best == null or Vector2(b.position.x, b.position.z).distance_to(Vector2(x, z)) < Vector2(best.position.x, best.position.z).distance_to(Vector2(x, z)):
				best = b
		return best
	check(steps.surface_of(floor_at.call(0.0, -4.0)) == "carpet" and steps.surface_of(floor_at.call(-25.0, -3.0)) == "carpet" and steps.surface_of(floor_at.call(25.0, 0.0)) == "carpet",
		"the reading room, the workroom and the archivist's office are carpeted: a step there is quieter")
	var safe: Vector3 = af.safe_center(level.data.host)
	check(steps.surface_of(floor_at.call(safe.x, safe.z)) == "carpet", "Mercer's room is carpeted too")
	check(level.stack_units.all(func(u): return steps.surface_of(u) == "metal") and steps.surface_of(floor_at.call(0.0, -30.0)) == "concrete",
		"the shelf tops are steel (louder), the stacks' floor concrete")
	var spots: Array = level.find_children("IdleSpot_*", "", false, false).map(func(t): return String(t.name).trim_prefix("IdleSpot_"))
	spots.sort()
	check(spots == ["archivist", "break_room", "conservation", "darkroom", "microfiche", "processing", "records_desk", "workroom"], "every place the night shift stepped out from has its idle-line spot (%s)" % [spots])
	check(level.lights["L18-STACKS"].all(func(l): return not l.visible) and level.lights["L18-LOBBY"].all(func(l): return l.visible), "the stacks' sensor lights are off after hours; the lobby's are on")
	check(_doc(level, "Stacks lighting notice") != null and _doc(level, "Facilities memo") != null and _doc(level, "Door sign") != null, "the dark stacks, the dead lifts and the fire door each have a sign saying why")
	check(level.stack_units.size() == 10 and level.find_children("*", "MovementVolume", true, false).filter(func(v): return v.kind == MovementVolume.Kind.CLIMB and not String(v.name).begins_with("ShaftRungs")).size() == 20,
		"ten ranges in two runs either side of the cross aisle, each climbable from both ends")  # (the conveyor's shafts have rungs too: conveyor_tests)
	# Standing on a shelf top: solid, with headroom.
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(0, 3.75, af.STACK_UNIT_Z)))
	for i in 20:
		await physics_frame
	check(p.is_on_floor() and absf(level.to_local(p.global_position).y - 3.6) < 0.15 and p.health > 0.0, "the shelf tops hold a player, 2 m under the ceiling (y %.2f)" % level.to_local(p.global_position).y)
	# Readers: one by every room door, the source of access_log, each showing its
	# last swipe tonight the way the readers write the time (the date piece's spot).
	check(level.geo.find_children("Reader*", "", true, false).filter(func(n): return not n is Document).size() >= 8, "a badge reader beside every room door")
	check(level.reader_screens.size() >= 6 and level.reader_screens.all(func(d): return Level3Data.ROOMS.has(d.title) and d.plain_text().begins_with(Level3Data.NIGHT) and d.spot == "reader_screen")
		and level.reader_screens.any(func(d): return d.title == level.data.host), "each reader's screen shows its room's last swipe tonight, date first (the host room's too)")
	var host: String = level.data.host
	level.shredder.process_mode = Node.PROCESS_MODE_DISABLED  # the desk is the test here, not the hunt
	# The papers the package moved (M2-M4) and the new ones.
	var at := func(title: String) -> Vector3: return level.to_local(_doc(level, title).global_position)
	check(_doc(level, "Push-button locks") != null and at.call("Push-button locks").z > 15.0 and _doc(level, "Push-button locks").spot == "locks_notice", "facilities' push-button locks notice hangs by the elevators, beside the lifts memo (M2)")
	check(_doc(level, level.SPIKE_TITLE) != null and at.call(level.SPIKE_TITLE).x > 14.5 and _doc(level, "Note by the spike") == null, "the unreturned note is taped to the returns cart now (M3)")
	check(_doc(level, "Reader tally") != null and absf(at.call("Reader tally").z + 11.87) < 0.1 and _doc(level, "Reader tally").spot == "reader_tally", "September's reader tally is up by the stacks doors (M4)")
	check(_doc(level, level.DRAWERS_TITLE) != null and _doc(level, level.DRAWERS_TITLE).spot == "drawers" and at.call(level.DRAWERS_TITLE).x < -14.9 and level.geo.find_child("ExecutiveDrawer", true, false) != null, "the catalogue's drawer labels, and the archivist's own drawer")
	check(_doc(level, "Retention review memo") != null and _doc(level, "Clerk's sticky") != null and _doc_has(level, ".schema + the table's name"), "the memo on the catalogue, the COUNT sticky and the workers' .schema note on the desk")
	var clipboard: Node = _doc(level, "Retrieval slips")
	var an_open_slip: String = level.db.run_silent("SELECT slip_no FROM retrieval_slips WHERE status = 'open'")[0]["slip_no"]
	check(clipboard != null and clipboard.plain_text().contains(Level3Data.NIGHT) and clipboard.plain_text().contains("OPEN AT END OF SHIFT") and not clipboard.plain_text().contains(an_open_slip), "the clipboard on the spike lists the night clerk's chores; the open slips' count is a blank, so it has to be asked")
	# The desk: under the security policy, with its stations and ladders.
	p.global_transform = Transform3D(Basis(Vector3.UP, PI), level.to_global(Vector3(-0.8, 0.1, 2.6)))
	var ui: TerminalUI = level.terminal_ui
	ui.open(level.desk, p)
	var g := _game()
	var said := func(text: String) -> int: return Array(level.desk.transcript).filter(func(l): return TerminalUI._plain(l).contains(text)).size()
	var miss := func(id: String) -> String: return str(g.case_info(id).get("blank", {}).get("miss", ""))
	check(level.desk.policy and level.desk.boot_lines.has(TerminalPolicy.BOOT_LINE) and _doc(level, TerminalPolicy.CARD_TITLE) != null and level.to_local(_doc(level, TerminalPolicy.CARD_TITLE).global_position).distance_to(Vector3(-0.8, 1.4, 1.2)) < 1.0,
		"the records desk is under the security policy: its boot screen says so, and the card is pinned to the partition above it")
	check(level.desk.puzzles.size() == 7 and level.desk.puzzles.all(func(pz): return pz.hints.size() >= 2) and level.pc_puzzle.hints.size() >= 2, "seven stations on the desk and one on the PC, each with a hint ladder")
	check(level.desk.puzzles[0] == level.slips_puzzle and level.desk.next_hint().contains("counted before"), "before anything is asked, .hint starts on the clerk's count")
	ui.run("SELECT * FROM retrieval_slips")
	check(said.call(TerminalPolicy.REFUSAL) == 1 and said.call(level.TEXT.tip_error) == 0, "SELECT * on its own is refused at the desk, and SYSOP's error tip doesn't take the refusal for a typo")
	# The clerk's case: three chores, opened by the clipboard (R2-R5).
	check(not g.case_info("duties").get("open", false), "the clerk's case isn't open before the clipboard is read")
	clipboard.open_reader(p).close()
	await _frames(3)
	check(g.case_info("duties").get("open", false) and level.duties_slot == "slips" and g.case_info("duties").get("steps", []).size() == 3, "reading the clipboard opens the night clerk's case: three chores, the count first")
	ui.run("SELECT slip_no, status FROM retrieval_slips WHERE status = 'open'")
	ui.run("SELECT slip_no, status FROM retrieval_slips WHERE status = 'open'")
	check(said.call(level.TEXT.tip_count) == 1, "listing the slips instead of counting them gets SYSOP's reminder, once")
	check(not _point_at(ui, "slip_no", an_open_slip) and miss.call("duties") == level.SLIPS_ROW, "pointing at one open slip: the pencil says that's one slip (R7)")
	ui.run("SELECT COUNT(*) FROM retrieval_slips")
	check(not _point_at(ui, "COUNT(*)", str(Level3Data.SLIPS)) and miss.call("duties") == level.SLIPS_OTHER and not level.slips_puzzle.solved, "every slip's count: not that number (R8)")
	ui.run("SELECT COUNT(*) FROM retrieval_slips WHERE status = 'open'")
	check(_point_at(ui, "COUNT(*)", str(level.data.open_slips)) and level.slips_puzzle.solved and level.duties_slot == "depts", "pointing at the open slips' count fills the clipboard's blank; the departments are next")
	ui.run("SELECT dept FROM catalogue WHERE room = 'STACKS'")
	check(said.call(TerminalPolicy.CAPPED) >= 1 and said.call(level.DEPTS_REPEATS) == 1 and not level.depts_puzzle.solved, "the stacks' departments box by box: capped at 20 rows, and SYSOP says the memo wants each once")
	ui.run("SELECT DISTINCT dept FROM catalogue")
	check(said.call(level.DEPTS_EVERY) == 1 and not level.depts_puzzle.solved, "every room's departments: SYSOP says only the stacks")
	ui.run("SELECT DISTINCT dept FROM catalogue WHERE room = 'STACKS'")
	check(level.depts_puzzle.solved and level.duties_slot == "tally", "DISTINCT on the stacks passes the departments; the tally is next")
	ui.run("SELECT DISTINCT room FROM access_log")
	check(said.call(level.TALLY_NO_COUNT) == 1 and not level.tally_puzzle.solved, "a line per room with no count: SYSOP says count each one")
	ui.run("SELECT COUNT(*) FROM access_log")
	check(not level.tally_puzzle.solved, "a count without GROUP BY is one row, and doesn't pass the tally")
	ui.run("SELECT time, room FROM access_log")
	check(said.call(level.TEXT.tip_log) == 1, "every swipe, past the cap: SYSOP says count them instead")
	ui.run("SELECT room, COUNT(*) FROM access_log GROUP BY room")
	check(level.tally_puzzle.solved and not level.visits_puzzle.solved and g.case_info("duties").get("solved", false) and g.case_info("duties").how == level.TEXT.duties_done, "the tally passes, and the night clerk's list closes")
	# The room case: Security's sheet asks it (the north corridor, before anything hunts: M1).
	var sheet: Node = _doc(level, "Reader exceptions")
	check(sheet != null and level.to_local(sheet.global_position).z < -48.0 and level.find_child("NorthCorridor", true, false) == null and not level.shredder_awake, "Security's exceptions sheet hangs in the north corridor, and nothing wakes on the way there")
	check(not level.room_asked and not g.case_info("room").get("open", false), "the room case isn't open before the sheet is read")
	sheet.open_reader(p).close()
	await _frames(3)
	check(level.room_asked and g.case_info("room").get("open", false) and not g.case_info("room").get("solved", false) and g.current_todo() == level.TEXT.todo_room and level.room_slot == "room", "reading the sheet asks the question: the room case opens on its first step and the to-do says to find the room")
	ui.run("SELECT time, room FROM access_log WHERE time LIKE '%s%%' ORDER BY time" % Level3Data.NIGHT)
	check(not _point_at(ui, "room", host) and miss.call("room") == level.ROOM_SWIPE, "pointing at one swipe in the host room: the pencil says count them (R38)")
	ui.run("SELECT room, COUNT(*) FROM access_log GROUP BY room ORDER BY COUNT(*) DESC")
	check(said.call(level.TEXT.tip_week) == 1 and not _point_at(ui, "room", "READING ROOM") and miss.call("room") == level.ROOM_WHOLE, "the whole log's top room: SYSOP says that's the week, and the pencil says it's the day shift (R39)")
	ui.run("SELECT room, COUNT(*) FROM access_log WHERE time LIKE '%s%%' GROUP BY room ORDER BY COUNT(*) DESC" % Level3Data.NIGHT)
	var quiet: String = Level3Data.CANDIDATES.filter(func(r): return r != host)[0]
	check(not _point_at(ui, "room", quiet) and miss.call("room") == level.ROOM_QUIET, "a quieter room that night: the pencil says so (R40)")
	check(_point_at(ui, "room", host) and level.visits_puzzle.solved and level.room_slot == "badge" and not g.case_info("room").get("solved", false), "pointing at tonight's busiest room fills the first slot; the badge is next")
	check(g.case_info("room").clues.any(func(c): return c.text.contains(host)), "the notebook writes in how the room was found")
	check(level.desk.puzzles[0] == level.keyholder_puzzle and level.desk.next_hint() == level.SPOT_NOTICE, "with the room known, .hint starts on the lock's question, at the notice by the elevators")
	_doc(level, "Push-button locks").open_reader(p).close()
	await _frames(3)
	check(level.desk.next_hint().contains("access_log WHERE room = 'enter_room'"), "once it's read, the lock's ladder starts on the shape")
	ui.run("SELECT DISTINCT badge_id, holder FROM access_log")
	check(not _point_at(ui, "badge_id", Level3Data.PATROL[0]) and miss.call("room") == level.BADGE_PATROL, "the night patrol's badge: every room once or twice (R46)")
	check(not _point_at(ui, "holder", Level3Data.VISITOR) and miss.call("room") == level.BADGE_HOLDER, "the holder's name: the blank wants the number (R47)")
	ui.run("SELECT badge_id FROM access_log WHERE room = '%s'" % host)
	check(_point_at(ui, "badge_id", level.data.visitor_badge) and level.keyholder_puzzle.solved and level.room_slot == "" and not g.case_info("room").get("solved", false), "pointing at the badge on that room's reader fills the second slot; the case closes at the door")
	ui.run("SELECT box_id FROM retrieval_slips WHERE returned_at = NULL")
	check(said.call(level.TEXT.tip_null) == 1 and not level.unreturned_puzzle.solved, "= NULL finds nothing, and SYSOP says the word is IS NULL")
	check(level.find_children("*", "Terminal", true, false).size() == 3 and level.geo.get_node_or_null("FicheTerminal") == null, "three terminals on 18, the desk, the workroom's spare and Mercer's PC: the microfiche room has none")
	# Mercer's PC: its own little database, off the building's, and off the policy.
	ui.close()
	ui.open(level.pc, p)
	ui.run("SELECT * FROM pulled")
	check(not Array(level.pc.transcript).any(func(l): return TerminalUI._plain(l).contains(TerminalPolicy.REFUSAL)) and level.db.run_silent("SELECT name FROM sqlite_master WHERE name = 'pulled'").is_empty() and Array(level.pc.boot_lines).has(level.PC_BOOT[3]),
		"the PC runs SELECT * (off the network, the policy doesn't reach it), on its own table; its boot screen asks his question")
	ui.close()
	ui.open(level.desk, p)
	ui.run("SELECT box_id FROM pulled WHERE back_on IS NULL")
	ui.close()
	check(Array(level.desk.transcript).any(func(l): return str(l).to_lower().contains("no such table")), "the desk terminal has no 'pulled' table: the PC is off the network")
	# The host room: its back wall is behind the shelving until the crank is turned.
	var spec: Dictionary = level.SIDE_ROOMS[host]
	var back: Vector3 = spec.back
	var before: Array = level.shelving[host].map(func(u): return u.position)
	check(not level.back_aisle_open(host) and level.safe_door != null and not level.safe_door.is_open, "the safe room's door starts behind the host room's shelving")
	var rear: Vector3 = spec.center + back * (level.SIDE_ROOM_SIZE.x / 2 - 0.3)
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(level.to_global(spec.center + Vector3(0, 1.0, 0)), level.to_global(rear + Vector3(0, 1.0, 0)))
	check(not space.intersect_ray(q).is_empty(), "before cranking, shelving stands between the room's middle and its back wall")
	level.cranks[host].interact(p)
	for i in 180:
		await physics_frame
	var moved: bool = level.cranked[host] and level.cranks[host].enabled  # it stays live: Y3 rolls them back (shelving_trap_tests)
	for i in level.shelving[host].size():
		moved = moved and (level.shelving[host][i].position - before[i]).is_equal_approx(-back * level.CRANK_TRAVEL)
	check(moved, "the crank rolls every unit toward the door")
	check(level.shredder_awake, "the crank is the floor's first loud act: it wakes the Shredder (M1)")
	q = PhysicsRayQueryParameters3D.create(level.to_global(rear + Vector3(0, 1.0, 2.5)), level.to_global(rear + Vector3(0, 1.0, -2.5)))
	check(space.intersect_ray(q).is_empty(), "after cranking, the aisle along the back wall is clear")
	check(level.find_children("Door_MERCER", "", false, false).size() == 1 and level.safe_room_box.has_point(spec.center + back * (level.SIDE_ROOM_SIZE.x / 2 + 1.0)),
		"one hidden door, in the host room's back wall, with Mercer's room beyond it")
	level.queue_free()
	await process_frame


## Mercer's room: found through the cranked aisle, a hub from then on; the one floppy
## and the stair key go to whoever takes them; the key opens the stairs; everyone on
## the stairs ends the floor.
## Drive a player body toward `target` (level space; y ignored) on the keys, as a
## hand would: face it and push forward. True once within `near` of it, false if
## `max_frames` pass first (something is in the way, or there is no way).
func _walk_to(level: Node, p: Player, target: Vector3, max_frames: int = 420, near: float = 0.3) -> bool:
	var goal: Vector3 = level.to_global(target)
	for i in max_frames:
		var d: Vector3 = goal - p.global_position
		d.y = 0.0
		if d.length() <= near:
			p.controls.move = Vector2.ZERO
			return true
		p.rotation.y = atan2(-d.x, -d.z)
		p.controls.move = Vector2(0, -1)
		await physics_frame
	p.controls.move = Vector2.ZERO
	return false


## Where a player stands to walk a side room on 18 (level space): in the hall at its
## door, just inside, the walkway past the shelving's end (whichever end has room),
## the aisle along the back wall once the crank has opened it, and Mercer's door.
func _side_room_spots(level: Node, room: String) -> Dictionary:
	var spec: Dictionary = level.SIDE_ROOMS[room]
	var c: Vector3 = spec.center
	var back: Vector3 = spec.back
	var half: Vector3 = level.SIDE_ROOM_SIZE / 2 - Vector3(0.1, 0, 0.1)  # inside the walls
	var door_x: float = c.x - back.x * level.SIDE_ROOM_SIZE.x / 2
	var uz: float = level.to_local(level.shelving[room][0].global_position).z
	var lo_room: float = (uz - level.UNIT_SIZE.z / 2) - (c.z - half.z)
	var hi_room: float = (c.z + half.z) - (uz + level.UNIT_SIZE.z / 2)
	var wz: float = (uz - level.UNIT_SIZE.z / 2) - lo_room / 2 if lo_room >= hi_room else (uz + level.UNIT_SIZE.z / 2) + hi_room / 2
	var aisle_x: float = c.x + back.x * (half.x - 0.65)  # clear of the lock on the wall
	return {
		"door_x": door_x,
		"hall": Vector3(door_x - back.x * 0.8, 0, c.z),
		"inside": Vector3(door_x + back.x * 0.9, 0, c.z),
		"walk_front": Vector3(door_x + back.x * 0.9, 0, wz),
		"walk_back": Vector3(aisle_x, 0, wz),
		"aisle_end": Vector3(aisle_x, 0, c.z + (half.z - 0.5) * signf(c.z - wz)),
		"mercer": Vector3(aisle_x, 0, c.z + 1.0),
		"safe": Vector3(c.x + back.x * (level.SIDE_ROOM_SIZE.x / 2 + 1.0), 0, c.z + 1.0),
	}


## Augustine's playtest: the side rooms blocked players or trapped them. A real
## player body walks every one: in at the door, past the shelving to the back wall,
## stands in the shelving's path while the crank slides it, then walks the opened
## aisle to Mercer's door and back out to the hall.
func test_level_3_side_rooms_walkable() -> void:
	print("Level 3: every side room can be walked into, through and out of, before and after its crank")
	_game().new_run(7)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	level.shredder.process_mode = Node.PROCESS_MODE_DISABLED  # the route is the test, not the hunt
	for room in level.SIDE_ROOMS:
		var where := "side room %s%s" % [room, " (the host room)" if room == level.data.host else ""]
		var spec: Dictionary = level.SIDE_ROOMS[room]
		var c: Vector3 = spec.center
		var back: Vector3 = spec.back
		var s := _side_room_spots(level, room)
		var door: Door = level.room_doors[room]
		p.global_transform = Transform3D(Basis(), level.to_global(s.hall + Vector3(0, 0.1, 0)))
		await _frames(5)
		var kept_out: bool = not await _walk_to(level, p, s.inside, 90)
		check(kept_out and (level.to_local(p.global_position).x - s.door_x) * back.x < 0.0, "%s: the shut door keeps a player in the hall" % where)
		door.interact(p)
		await _frames(70)
		check(door.is_open and await _walk_to(level, p, s.inside), "%s: with the door open, a player walks in" % where)
		check(await _walk_to(level, p, s.walk_front) and await _walk_to(level, p, s.walk_back), "%s: a walkway past the shelving's end leads to the back wall, before the crank" % where)
		check(await _walk_to(level, p, s.walk_front) and await _walk_to(level, p, s.inside), "%s: and back to the door" % where)
		# Stand right against the front unit, in its path, and turn the crank.
		var front: Node3D = level.shelving[room][level.UNITS - 1]
		var fx: float = level.to_local(front.global_position).x - back.x * (level.UNIT_SIZE.x / 2 + 0.45)
		check(await _walk_to(level, p, Vector3(fx, 0, c.z), 240, 0.15), "%s: a player can stand right in front of the shelving" % where)
		level.cranks[room].interact(p)
		await _frames(200)
		var at: Vector3 = level.to_local(p.global_position)
		var gap: float = (level.to_local(front.global_position).x - at.x) * back.x - level.UNIT_SIZE.x / 2
		var wall: float = (at.x - s.door_x) * back.x
		check(level.cranked[room] and p.is_on_floor() and gap >= Player.RADIUS - 0.05 and wall >= Player.RADIUS - 0.05 and absf(at.z - c.z) < 0.6,
			"%s: the sliding units push a player in their way back toward the door, with room left to stand (unit %.2f away, wall %.2f)" % [where, gap, wall])
		check(await _walk_to(level, p, s.walk_front) and await _walk_to(level, p, s.walk_back) and await _walk_to(level, p, s.aisle_end), "%s: after the crank, the walkway leads into the aisle along the back wall, to its far end" % where)
		if room == level.data.host:
			check(await _walk_to(level, p, s.mercer), "%s: and to Mercer's door" % where)
			level.safe_door.locked = false
			level.safe_door.interact(p)
			await _frames(70)
			check(level.safe_door.is_open and await _walk_to(level, p, s.safe), "%s: through Mercer's door once it's unlocked" % where)
			check(await _walk_to(level, p, s.mercer), "%s: and back out of his room" % where)
		check(await _walk_to(level, p, s.walk_back) and await _walk_to(level, p, s.walk_front) and await _walk_to(level, p, s.inside) and await _walk_to(level, p, s.hall), "%s: and back out to the hall" % where)
	# The supply closet and the microfiche room have swing doors; the shredding room's
	# roll-up stands open while its machines run.
	for small in [["SUPPLY", Vector3(19.2, 0, -7.0), Vector3(21.3, 0, -7.0)], ["MICROFICHE", Vector3(15.0, 0, -51.2), Vector3(15.0, 0, -53.3)], ["SHRED ROOM", Vector3(-19.0, 0, -51.2), Vector3(-19.0, 0, -53.5)]]:
		var name: String = small[0]
		var door: Door = level.room_doors[name]
		p.global_transform = Transform3D(Basis(), level.to_global(small[1] + Vector3(0, 0.1, 0)))
		await _frames(5)
		if door.is_hinged():
			check(not await _walk_to(level, p, small[2], 90), "%s: shut, its door keeps a player out" % name)
			door.interact(p)
			await _frames(80)
		else:
			check(door.is_open, "%s: its roll-up is up" % name)
		check(door.is_open and await _walk_to(level, p, small[2]) and await _walk_to(level, p, small[1]), "%s: open, a player walks in and back out" % name)
	level.queue_free()
	await process_frame


func test_level_3_safe_room() -> void:
	print("Level 3: Mercer's room and the way down")
	_game().new_run(23)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await physics_frame
	var p: Player = level.player
	var host: String = level.data.host
	var spec: Dictionary = level.SIDE_ROOMS[host]
	var c: Vector3 = level.safe_room_box.get_center()
	var g := _game()
	var ui: TerminalUI = level.terminal_ui
	var miss := func(id: String) -> String: return str(g.case_info(id).get("blank", {}).get("miss", ""))
	level.shredder.process_mode = Node.PROCESS_MODE_DISABLED  # the route is the test, not the hunt
	check(level.safe_door.is_hinged() and level.safe_door.locked and level.db.run_silent("SELECT * FROM doors WHERE id = 'MERCER'").is_empty(), "Mercer's door is a plain hinged door with a mechanical lock: no badge, nothing in the doors table")
	check(not level.lights.keys().any(func(k): return k.contains("MERCER")) and level.db.run_silent("SELECT * FROM lights WHERE room LIKE '%Mercer%'").is_empty(), "nothing in the safe room is in the lights table: it's off the grid")
	var card := _doc(level, "SQL pocket reference")
	check(card != null and level.safe_room_box.has_point(level.to_local(card.global_position)) and card.plain_text().contains("IS NULL") and not card.plain_text().contains("SELECT") and not card.plain_text().contains("returned_at"), "Mercer's reference card is on his desk: it explains IS NULL on another table, and gives no query")
	level.cranks[host].interact(p)
	level.safe_door.interact(p)
	for i in 60:
		await physics_frame
	check(level.safe_door.locked and not level.safe_door.is_open and level.lock != null and level.lock.get_parent() == level.geo, "cranking only finds the door: it's locked, with a push-button lock beside it")
	# The door found before the question is asked answers its first step once it is (M7).
	_doc(level, "Reader exceptions").open_reader(p).close()
	await _frames(3)
	check(g.case_info("room").get("open", false) and level.room_slot == "badge" and level.visits_puzzle.solved and not g.case_info("room").get("solved", false), "with the door already found behind the shelving, reading Security's sheet fills the room's slot: the badge is next")
	level.type_code("0000" if level.data.code != "0000" else "0001", p)
	await _frames(3)
	check(not level.safe_unlocked and level.safe_door.locked and level.lock.screen.text == level.TEXT.lock_wrong, "a wrong code is refused")
	check(_doc(level, "Push-button locks") != null and _doc(level, "Push-button locks").plain_text().contains("badge") and level.db.run_silent("SELECT DISTINCT badge_id FROM access_log WHERE room = '%s'" % host).size() == 1, "facilities' notice says a code is its keyholder's badge number, and that room's reader logged exactly one badge")
	level.type_code(level.data.code, p)
	await _frames(3)
	check(level.safe_unlocked and not level.safe_door.locked and level.lock.screen.text == level.TEXT.lock_open, "the keyholder's badge digits unlock Mercer's door: the coded step on every route in")
	check(g.case_info("room").get("solved", false) and g.case_info("room").how == level.ROOM_SOLVED and level.room_slot == "", "the door opening closes the room case (R34)")
	level.safe_door.interact(p)
	for i in 60:
		await physics_frame
	check(level.safe_door.is_open, "E opens the hidden door once it's unlocked")
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(c.x, 0.1, c.z)))
	for i in 10:
		await physics_frame
	check(level.reached_safe and g.current_todo() == "", "stepping in finds the room: the to-do is ticked off")
	# The floppy is in his PC's drive, light on, until his question is answered (M6).
	level.floppy.interact(p)
	await _frames(3)
	check(not p.inventory.has("floppy_disk") and not level.floppy.enabled and level.drive_light.visible and level.safe_room_box.has_point(level.to_local(level.floppy.global_position)), "the floppy is in Mercer's PC, its drive light on: it won't come out yet")
	# No key on the hook: Mercer's note says it's in the box nobody checked back in.
	var note: Node = _doc(level, "Mercer's note")
	check(note != null and level.safe_room_box.has_point(level.to_local(note.global_position)) and note.plain_text().contains("checked back in"), "Mercer's note on the cot says where the key went")
	check(level.key_dock != null and level.cart_boxes.size() >= 7 and level.cart_boxes.has(level.data.key_box) and level.cart_boxes[level.data.key_box] == level.key_dock and level.to_local(level.key_dock.global_position).x > 13.0, "the key is in the box on the returns cart that nobody checked back in, among the other returned boxes")
	level.key_dock.interact(p)
	await _frames(3)
	check(not p.inventory.has("stair_key") and not level.key_taken and level.stair_out.locked and level.key_dock.get_prompt(p) == level.TEXT.box_taped and level.key_dock.tape.visible, "before Mercer's note, the key box is taped shut: pressing it does nothing")
	note.open_reader(p).close()
	await _frames(3)
	check(g.current_todo() == level.TEXT.todo_key_box and g.case_info("key").get("open", false) and level.key_slot == "pc", "reading it sets the to-do and opens the key case, on Mercer's own question first")
	# His PC: what he never put back, a line per box (R52-R60).
	ui.open(level.pc, p)
	ui.run("SELECT box_id, status, back_on FROM pulled")
	var opened: String = level.data.mercer_open[0]
	var went_back: String = level.pc_db.run_silent("SELECT box_id FROM pulled WHERE back_on IS NOT NULL LIMIT 1")[0]["box_id"]
	check(not _point_at(ui, "box_id", opened) and miss.call("key") == level.PC_OPEN, "a box he asked for and never got: the pencil says the slip's still open (R57)")
	check(not _point_at(ui, "box_id", went_back) and miss.call("key") == level.PC_BACK, "a box that went back: the pencil says so (R58)")
	ui.run(level.PC_QUERY)
	check(_point_at(ui, "box_id", level.data.mercer_out[0]) and level.pc_named == [level.data.mercer_out[0]] and level.key_slot == "pc" and not level.floppy.enabled, "the first box he never put back fills one line; the other is still to name")
	check(_point_at(ui, "box_id", level.data.mercer_out[1]) and level.pc_puzzle.solved and level.key_slot == "cart" and level.floppy.enabled and g.has_piece("key", "status"), "the second answers his question: the floppy comes out, and his PC says what a pulled slip reads")
	ui.close()
	level.floppy.interact(p)
	for i in 5:
		await physics_frame
	check(p.inventory.has("floppy_disk") and level.floppy_taken and not level.floppy.enabled and not level.drive_light.visible, "the floppy is taken, and there was only one: the drive light goes out")
	level.key_dock.interact(p)
	await _frames(3)
	check(not p.inventory.has("stair_key") and not level.key_taken and level.key_dock.get_prompt(p) == level.TEXT.box_taped, "after the note and the PC, the key box is still taped")
	ui.open(level.desk, p)
	# The note has asked the slips a different question, so listing them gets no
	# "you've counted before" from SYSOP.
	ui.run("SELECT box_id, status FROM retrieval_slips WHERE status = 'open'")
	var slip_open: String = level.db.run_silent("SELECT box_id FROM retrieval_slips WHERE status = 'open' LIMIT 1")[0]["box_id"]
	check(not Array(level.desk.transcript).any(func(l): return TerminalUI._plain(l).contains(level.TEXT.tip_count)) and not _point_at(ui, "box_id", slip_open) and miss.call("key") == level.CART_OPEN,
		"with Mercer's note read, listing the slips gets no COUNT reminder; an open slip's box: it never left the shelf (R67)")
	ui.run("SELECT box_id, returned_at FROM retrieval_slips WHERE status = 'filled' AND returned_at IS NOT NULL ORDER BY returned_at DESC")
	var back_in: String = level.db.run_silent("SELECT box_id FROM retrieval_slips WHERE status = 'filled' AND returned_at IS NOT NULL ORDER BY returned_at DESC LIMIT 1")[0]["box_id"]
	check(not _point_at(ui, "box_id", back_in) and miss.call("key") == level.CART_BACK, "a box checked back in: the pencil says so (R68)")
	ui.run(level.unreturned_puzzle.solution_sql)
	var named_ok := true
	for b in level.data.unreturned:
		named_ok = named_ok and _point_at(ui, "box_id", b) and not level.cart_boxes[b].tape.visible
	await _frames(3)
	check(named_ok and level.unreturned_puzzle.solved and level.boxes_named and level.key_slot == "" and g.case_info("key").get("solved", false) and level.key_dock.get_prompt(p) == "[E] " + level.TEXT.box_tear % level.data.key_box,
		"pointing at each box nobody checked back in tears its tape; with all of them named, the key case closes")
	ui.close()
	var decoy_id: String = level.cart_boxes.keys().filter(func(k): return not level.data.unreturned.has(k))[0]
	level.cart_boxes[decoy_id].interact(p)
	await _frames(3)
	check(not p.inventory.has("stair_key") and level.stair_out.locked and level.cart_boxes[decoy_id].tape.visible and level.cart_boxes[decoy_id].get_prompt(p) == level.TEXT.box_taped, "a box the query didn't name stays taped and gives no key")
	for other in level.data.unreturned:
		if other != level.data.key_box:
			level.cart_boxes[other].interact(p)
			await _frames(3)
			check(not p.inventory.has("stair_key") and level.stair_out.locked and level.cart_boxes[other].has_taken(level.players.id_of(p)), "a second unreturned box opens but holds only papers")
	level.key_dock.interact(p)
	for i in 5:
		await physics_frame
	check(p.inventory.has("stair_key") and level.key_taken and not level.stair_out.locked, "the key ring in the right box unlocks the stairs down")
	check(_game().current_todo() == level.TEXT.todo_key, "the to-do says to get everyone to the stairs")
	# Down: you come to on Mercer's cot now.
	p.take_damage(1000.0, "fall")
	for i in 120:
		await physics_frame
	check(level.safe_room_box.has_point(level.to_local(p.global_position)) and p.health > 0.0, "after the room is found, you come to inside it")
	for i in 60:
		await physics_frame
	# Everyone on the stairs, and the floor is done.
	level.stair_out.interact(p)
	for i in 30:
		await physics_frame
	check(level.stair_out.is_open, "with the key taken, E opens the stair door")
	var done := [false]
	level.completed.connect(func(): done[0] = true)
	p.global_transform = Transform3D(Basis(), level.to_global(L3_STAIRS_DOWN))
	for i in 600:
		await physics_frame
		if done[0]:
			break
	check(done[0] and _game().completed_level == "level_3", "everyone on the stairs completes the floor")
	check(root.get_node("/root/Net").profile.has_item("sticker/archive_label"), "finishing floor 18 unlocks the archive box label")
	level.queue_free()
	await process_frame


## In the World, the crew leaves 22 by the stairs and hands play to floor 18 once it's
## all on 18's landing (tests/stair_walk_tests.gd walks it), and floor 18 is kept
## loaded once Mercer's room is found.
func test_level_3_stairs_from_22() -> void:
	print("World: the stairs from 22 down to 18")
	_game().new_run(5)
	_game().rourke_fate = "killed"  # just the security section: Rourke turned before it
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	for i in 10:
		await physics_frame
	world.enter_wing(world.route_index("level_2"))
	var l2 = world.current
	for i in 30:
		await physics_frame
	check(l2 != null and l2.wing_id == "level_2" and not world.wings.has("level_3"), "floor 22 runs; floor 18 isn't built until the stairs open")
	world.db.run_silent("UPDATE doors SET locked = 0, actuator_fault = 0 WHERE id = 'SEC-EXIT'")
	l2._update_door()  # the PIN went through: the stairs open and 18 builds
	var l3 = world.wings.get("level_3")
	check(l3 != null and not l3.active and l3.global_position.distance_to(l2.global_position) > 30.0, "floor 18 builds apart from 22, behind its stairwell, without starting")
	check(world.db.table_names().has("access_log") and world.db.table_names().has("badge_log"), "both floors share the building's database")
	# Everyone on 18's landing: the stairs hand play to 18.
	world.player.global_transform = Transform3D(Basis(), l3.player_spawn(0).origin)
	for i in 600:
		await physics_frame
		if world.current == l3 and l3.active:
			break
	check(world.current == l3 and l3.active, "the crew on 18's landing hands play to floor 18")
	check(_game().completed_level == "level_2" and _game().next_level == "level_3", "floor 22 is complete, floor 18 is next")
	check(root.get_node("/root/Net").profile.earned.has("achievement:floor_22"), "finishing floor 22 earns its unlock")
	# Mercer's room is a hub: the wing stays loaded from here on.
	l3._enter_safe_room()
	check(world.keep_loaded.has("level_3"), "finding Mercer's room keeps floor 18 loaded for later floors")
	world.queue_free()
	await process_frame


## Co-op: the host decides the crank, the pickups and the exit; every machine sees them.
func test_coop_level_3() -> void:
	print("Co-op: Level 3 with a host and a client")
	_game().new_run(5)
	var worlds := await _coop_worlds(1)
	var machines := await _coop_load(worlds, "res://scenes/level_3.tscn")
	var host = machines[0]
	var client = machines[1]
	var client_id: int = get_multiplayer(worlds[1].get_path()).get_unique_id()
	check(machines.all(func(l): return l.sync._begun and l.players.count() == 2), "both machines start Level 3 with two players")
	check(machines.all(func(l): return l.data.host == host.data.host), "both machines hide the safe room behind the same room")
	var room: String = host.data.host
	client.cranks[room].interact(client.player)
	await _frames(180)
	check(machines.all(func(l): return l.cranked[room]) and client.shelving[room][0].position.is_equal_approx(host.shelving[room][0].position), "a client's crank rolls the shelving on every machine, to the same place")
	check(host.shredder.active and client.shredder.active and client.shredder.global_position.distance_to(host.shredder.global_position) < 0.5, "the crank wakes the Shredder on the host, and clients see it where the host has it")
	# The music reads the Shredder's replicated state, so every machine hears the same mood.
	for i in 30:
		if MusicDirector.danger(host.shredder) == MusicDirector.danger(client.shredder):
			break
		await physics_frame
	check(MusicDirector.danger(host.shredder) > 0 and MusicDirector.danger(client.shredder) == MusicDirector.danger(host.shredder),
		"awake, it makes the music hunted or chase, the same on every machine")
	# Every machine plays the slide out: on each, its own player walks the walkway into
	# the opened aisle (the Shredder, drawn by the crank, holds still meanwhile).
	host.shredder.process_mode = Node.PROCESS_MODE_DISABLED
	for l in machines:
		l.player.local_control = false
		var spots := _side_room_spots(l, room)
		l.player.global_transform = Transform3D(Basis(), l.to_global(spots.inside + Vector3(0, 0.1, 0)))
		await _frames(5)
		var legs := 0
		for spot in [spots.walk_front, spots.walk_back, spots.mercer]:
			if not await _walk_to(l, l.player, spot):
				break
			legs += 1
		check(legs == 3, "%s: after the crank, its player walks the walkway into the aisle, to Mercer's door (legs %d, at %s, downed %s)" % ["host" if l == host else "client", legs, l.to_local(l.player.global_position), l.player.downed])
		# Out of the aisle again, so the next machine's player doesn't meet this one's body there.
		l.player.global_transform = Transform3D(Basis(), l.to_global(spots.inside + Vector3(0, 0.1, 0)))
		await _frames(10)
	host.shredder.process_mode = Node.PROCESS_MODE_INHERIT
	# A client types the lock's code: the host checks it, and the door unlocks everywhere.
	client.type_code("1234" if client.data.code != "1234" else "4321", client.player)
	await _frames(3)
	check(machines.all(func(l): return not l.safe_unlocked and l.safe_door.locked and l.lock.screen.text == l.TEXT.lock_wrong), "a wrong code on a client is refused on every machine")
	client.type_code(client.data.code, client.player)
	await _frames(3)
	check(machines.all(func(l): return l.safe_unlocked and not l.safe_door.locked and l.lock.screen.text == l.TEXT.lock_open), "the right code typed by a client unlocks Mercer's door on every machine")
	# A client sprinting: the host hears it from how fast the puppet moves. Within
	# 5-8 m, where every character's sprint carries (Kit's, the quietest, 6.6 m).
	host.shredder.place(host.to_global(Vector3(-8, 0, -50)), host.to_global(Vector3(0, 0, -50)))
	host.shredder.state = "listening"
	client.player.global_transform = Transform3D(Basis(), client.to_global(Vector3(-3, 0.1, -50)))
	await _frames(15)
	for i in 30:
		client.player.global_position += client.global_basis * Vector3(0.1, 0, 0)  # 6 m/s
		await physics_frame
	await _frames(5)
	var puppet_pos: Vector3 = host.players.puppet(client_id).global_position
	check(host.shredder.state != "listening" and host.shredder.target_point.distance_to(puppet_pos) < 4.0, "the host's Shredder hears a client sprint and turns to where they are (state %s)" % host.shredder.state)
	host.shredder.place(host.to_global(host.SHREDDER_HOME), host.to_global(Vector3(-19, 0, -50)))
	host.shredder.state = "listening"
	await _frames(5)
	var net: Node = root.get_node("/root/Net")
	var before_floppy: Profile = net.profile
	net.profile = Profile.new()  # the test's machines share one Net: this save is the client's
	client.floppy.interact(client.player)
	client.key_dock.interact(client.player)
	await _frames(20)
	check(machines.all(func(l): return not l.key_taken and l.stair_out.locked), "the key box is taped on every machine until the desk names it")
	check(machines.all(func(l): return not l.floppy_taken and not l.floppy.enabled), "the floppy stays in Mercer's drive on every machine until his question is answered")
	host.sync.event("_note_read")
	await _frames(10)
	# The client answers Mercer's question on his PC, a box at a time, by pointing.
	var cui: TerminalUI = client.terminal_ui
	cui.open(client.pc, client.player)
	cui.run(client.PC_QUERY)
	await _frames(10)
	_point_at(cui, "box_id", host.data.mercer_out[0])
	await _frames(10)
	check(machines.all(func(l): return l.pc_named == [host.data.mercer_out[0]] and l.key_slot == "pc"), "a client's first box goes in everyone's notebook; the other is still to name (%s)" % [machines.map(func(l): return [l.pc_named, l.key_slot])])
	_point_at(cui, "box_id", host.data.mercer_out[1])
	await _frames(10)
	check(machines.all(func(l): return l.pc_puzzle.solved and l.key_slot == "cart" and l.floppy.enabled), "the second answers his question on every machine, and the floppy comes out")
	client.floppy.interact(client.player)
	await _frames(10)
	cui.terminal = client.desk
	cui.run(client.unreturned_puzzle.solution_sql)
	await _frames(10)
	for b in host.data.unreturned:
		_point_at(cui, "box_id", b)
		await _frames(10)
	check(machines.all(func(l): return l.note_read and l.boxes_named and l.cart_named.size() == host.data.unreturned.size() and l.key_dock.openable() and not l.key_dock.tape.visible), "the note and the boxes pointed at untape the key box on every machine")
	client.key_dock.interact(client.player)
	await _frames(20)
	# (Every machine in a test shares one Game.inventory, so who took it is read off the dock.)
	var host_id: int = get_multiplayer(worlds[0].get_path()).get_unique_id()
	check(client.player.inventory.has("floppy_disk") and machines.all(func(l): return l.floppy_taken and not l.floppy.enabled and l.floppy.has_taken(client_id) and not l.floppy.has_taken(host_id)), "the one floppy goes to the player who took it")
	check(net.profile.has_item("clip/mercer_floppy"), "and so does Mercer's floppy, for their notebook")
	net.profile = before_floppy
	check(machines.all(func(l): return l.key_taken and not l.stair_out.locked), "the key unlocks the stairs on every machine")
	check(host.players.puppet(client_id) != null, "the host knows the client")
	# The exit waits for everyone.
	host.player.global_transform = Transform3D(Basis(), host.to_global(L3_STAIRS_DOWN))
	await _frames(20)
	check(_game().completed_level != "level_3", "one player on the stairs isn't enough")
	client.player.global_transform = Transform3D(Basis(), client.to_global(L3_STAIRS_DOWN))
	for i in 600:
		await physics_frame
		if _game().completed_level == "level_3":
			break
	check(_game().completed_level == "level_3", "with everyone on the stairs, the floor completes on every machine")
	await _coop_close(worlds)


## The Shredder: asleep among the machines until the first crank, then hunting by
## sound alone; the machines mask their own room; it grabs, holds, and throws.
func test_level_3_shredder() -> void:
	print("Level 3: the Shredder")
	_game().new_run(11)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await physics_frame
	var s: Shredder = level.shredder
	var p: Player = level.player
	check(not s.active and s.state == "dormant" and s.is_on_floor() and level.SHRED_ROOM.has_point(level.to_local(s.global_position)), "it sleeps in the shredding room")
	check(not PlayerCombat.blockable("shredder"), "its throw can't be blocked")
	# Sprinting about before anything loud happens: nothing.
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(0, 0.1, 7)))
	await _frames(5)
	p.local_control = false  # scripted controls, not the keyboard
	p.controls.move = Vector2(0, -1)
	p.controls.sprint = true
	await _frames(45)
	p.controls.move = Vector2.ZERO
	p.controls.sprint = false
	p.local_control = true
	check(level.to_local(p.global_position).z < 4.0 and not s.active and s.state == "dormant", "a sprint through the lobby doesn't wake it: it's asleep (z %.1f, %s)" % [level.to_local(p.global_position).z, s.state])
	# The north corridor is quiet now (M1): Security's sheet there is read, and its
	# question answered, before anything hunts.
	check(level.find_children("NorthCorridor", "", true, false).is_empty() and _doc(level, "Reader exceptions") != null and level.to_local(_doc(level, "Reader exceptions").global_position).z < -48.0, "no trigger in the north corridor; Security's sheet hangs there")
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(-16.5, 0.1, -50.5)))
	for i in 20:
		await physics_frame
	_doc(level, "Reader exceptions").open_reader(p).close()
	await _frames(5)
	check(not level.shredder_awake and not s.active and s.state == "dormant", "walking the north corridor and reading the sheet doesn't wake it")
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(0, 0.1, 0)))
	for i in 5:
		await physics_frame
	# The first crank wakes it, and it heads for the sound.
	var host: String = level.data.host
	level.cranks[host].interact(p)
	await _frames(5)
	check(s.active and level.shredder_awake and s.state in ["turning", "investigating"] and level.hud._notice.text == level.TEXT.shredder_wakes, "the first crank wakes it: the crew hears it get up, and it turns toward the sound (%s)" % s.state)
	var crank_at: Vector3 = level.to_global(level.cranks[host].position)
	var d0: float = s.global_position.distance_to(crank_at)
	await _frames(360)
	var d1: float = s.global_position.distance_to(crank_at)
	check(d1 < d0 - 4.0 and level.room_doors["SHRED ROOM"].is_open and not level.room_doors["SHRED ROOM"].is_hinged(), "out through its room's open roll-up door, it walks toward where the crank was turned (%.1f m, then %.1f m)" % [d0, d1])
	# Doors: it pushes a shut door open if it swings away from it, and can't pull one.
	# (A west room whose shelving hasn't been cranked, so there's an aisle by the door.)
	var side: String = "MAP ROOM" if host != "MAP ROOM" else "VAULT C"
	var side_z: float = level.SIDE_ROOMS[side].center.z
	var side_door: Door = level.room_doors[side]
	s.place(level.to_global(Vector3(-18.8, 0, side_z)), level.to_global(Vector3(-22, 0, side_z)))
	s.state = "investigating"
	s.target_point = level.to_global(Vector3(-22, 0, side_z))
	s._timer = 10.0
	await _frames(60)
	check(not side_door.is_open and level.to_local(s.global_position).x > -20.0, "from the hall, a side room's door swings toward it: it can't pull it open, and stays out")
	# From inside (it can't path into a side room through a 1 m doorway: walk it into
	# the door by hand, as if it had got in).
	s.place(level.to_global(Vector3(-20.6, 0, side_z)), level.to_global(Vector3(-18.5, 0, side_z)))
	s.state = "stunned"  # it stands still on its own meanwhile
	s._timer = 100.0
	for i in 30:
		s.velocity = level.global_basis * Vector3(2.0, 0, 0)
		s.move_and_slide()
		s._shove_doors()
		await physics_frame
	s.state = "listening"
	await _frames(30)
	check(side_door.is_open, "from inside, the same door swings away from it: it shoves it open on its way out")
	side_door.set_open(false, true)
	# Hearing: masked by its own machines, fading with distance.
	s.place(level.to_global(Vector3(-27, 0, -64.5)), level.to_global(Vector3(0, 0, -64.5)))
	s.state = "listening"
	check(not s.hear(level.to_global(Vector3(-20, 0, -64.5)), 1.0), "inside the shredding room, the machines drown out a sound 7 m away")
	check(s.hear(level.to_global(Vector3(-24, 0, -50.5)), 1.0), "the same sound out in the corridor is heard")
	s.place(level.to_global(Vector3(-19, 0, -57)), level.to_global(Vector3(-19, 0, -40)))  # by its room's door
	s.state = "listening"
	var far: Vector3 = level.to_global(Vector3(-19, 0, -50))  # 7 m north, out in the corridor
	check(not s.hear(far, 0.15) and s.hear(far, Shredder.SPRINT_LOUDNESS), "seven metres off, footsteps are too quiet to hear and a sprint carries")
	s.state = "listening"
	check(not s.hear(level.to_global(Vector3(-19, 0, -46)), Shredder.SPRINT_LOUDNESS) and s.hear(level.to_global(Vector3(-19, 0, -46)), level.CRANK_LOUDNESS), "eleven metres off a sprint is lost, but a crank still carries")
	# Typing is loud: a setting, off by default. On, a burst of keys at a terminal is a sound.
	var sounds := []
	level.noise.connect(func(at, loud): sounds.append([at, loud]))
	level.desk.typing[1] = "SELECT room"
	level.desk.screen_changed.emit()
	check(sounds.is_empty() and not level.typing_is_loud, "by default, typing makes no sound")
	level.typing_is_loud = true
	level.desk.typing[1] = "SELECT room, C"
	level.desk.screen_changed.emit()
	check(sounds.is_empty(), "with the setting on, a few keys are still quiet")
	level.desk.typing[1] = "SELECT room, COUNT(*)"
	level.desk.screen_changed.emit()
	check(sounds.size() == 1 and sounds[0][1] == level.TYPING_LOUDNESS and sounds[0][0].distance_to(level.desk.global_position) < 0.5, "a burst of keys is one sound at the terminal")
	s.place(level.to_global(Vector3(-3, 0, -31.0)), level.to_global(Vector3(-3, 0, -18.0)))  # in the stacks' cross aisle, clear of its machines
	check(not s.hear(level.desk.global_position, level.TYPING_LOUDNESS) and not s.hear(level.to_global(Vector3(-3, 0, -20.5)), level.TYPING_LOUDNESS) and s.hear(level.to_global(Vector3(-3, 0, -23.5)), level.TYPING_LOUDNESS), "it carries about half a sprint: not from the desk across the floor or from 10 m, but from a terminal 7.5 m off")
	level.typing_is_loud = false
	# Caught: it holds you, then throws you.
	s.place(level.to_global(Vector3(0, 0, -50)), level.to_global(Vector3(5, 0, -50)))
	s.state = "listening"
	p.global_transform = Transform3D(Basis(), level.to_global(Vector3(1.0, 0.1, -50)))
	await _frames(3)
	var start_health: float = p.health
	s.hear(p.global_position, 1.0)
	await _frames(70)
	check(s.state == "grabbing" and p.combat.grabbed_by == s and p.input_locked, "it picks you up and holds you: the tell before the throw (%s)" % s.state)
	await _frames(120)
	check(p.health <= start_health - Shredder.THROW_DAMAGE + 0.01 and p.health > 0.0 and not p.combat.down, "thrown: heavy damage, but one throw doesn't put you down from full health (%.0f)" % p.health)
	check(level.to_local(p.global_position).distance_to(Vector3(1.0, 0.1, -50)) > 2.0 and p.combat.grabbed_by == null, "you land well away from it, out of its hands")
	check(s.held == null and s.state != "grabbing", "after the throw it has let go, and goes back to listening for you (%s)" % s.state)
	level.queue_free()
	await process_frame


## E9 at floor 18 (Augustine 2026-12-14, call 4): in the World, floor 22's lift sticks
## as it comes into car 4, a metre over its sill. The floor keeps the kit's shaft, its
## bay and the opening in front of the car free; the pry gets the crew out.
func test_level_3_stuck_lift() -> void:
	print("Level 3: floor 22's lift sticks at car 4's landing (E9)")
	_game().new_run(8)
	var world = load("res://scenes/world.tscn").instantiate()
	root.add_child(world)
	await _frames(20)
	var sec = world.load_wing(world.route_index("level_2"))
	var f18 = world.load_wing(world.route_index("level_3"))
	await _frames(10)
	var car: Elevator = f18.lift_car4
	var st: ElevatorStall = car.stall if car else null
	check(st != null and st.at_landing and st.should_stall() and st.side < 0.0, "car 4 is set to stick at its landing, its shaft bay on its left")
	check(st != null and st.pry is PryDoors and st.pry.get_parent() == car and st.hatch_climb is MovementVolume and not st.pry.enabled and not st.hatch_climb.active,
		"Movement's pry and hatch climb are fitted in the car, off while it isn't stuck")
	# Nothing of the floor's runs into the shaft's walls, its bay, the opening in front
	# of the car or the clear height over them.
	var space: PhysicsDirectSpaceState3D = f18.get_world_3d().direct_space_state
	var ours := func(n: Node) -> bool: return n == car or car.is_ancestor_of(n) or st.is_ancestor_of(n) \
		or (st._shaft and st._shaft.is_ancestor_of(n)) or (st._shell and (st._shell == n or st._shell.is_ancestor_of(n)))
	var hits := {}
	var probes := []  # [what, transform, size]
	for b in st._shaft.find_children("*", "StaticBody3D", true, false):
		for c in b.get_children():
			if c is CollisionShape3D and c.shape is BoxShape3D:
				probes.append([String(b.name), c.global_transform, (c.shape as BoxShape3D).size])
	var bay := st.bay_rect()
	probes.append(["the bay", car.global_transform * Transform3D(Basis(), bay.get_center()), bay.size])
	var w := Elevator.DOORWAY
	probes.append(["the opening", car.global_transform * Transform3D(Basis(), Vector3(0, ElevatorStall.OPENING_TOP / 2.0, 0)), Vector3(w, ElevatorStall.OPENING_TOP, 0.4)])
	var over_x0 := bay.position.x - 0.2
	var over_x1 := Elevator.SIZE.x / 2.0 + 0.3
	probes.append(["the clear height", car.global_transform * Transform3D(Basis(), Vector3((over_x0 + over_x1) / 2.0, (ElevatorStall.LANDING_CLEAR + Elevator.SIZE.y) / 2.0 + 0.2, Elevator.SIZE.z / 2.0 + 0.1)),
		Vector3(over_x1 - over_x0, ElevatorStall.LANDING_CLEAR - Elevator.SIZE.y - 0.4, Elevator.SIZE.z - 0.2)])  # behind the lobby wall, which is the floor's own over the opening
	for pr in probes:
		var q := PhysicsShapeQueryParameters3D.new()
		var box := BoxShape3D.new()
		var sz: Vector3 = pr[2]
		box.size = Vector3(maxf(sz.x - 0.06, sz.x * 0.5), maxf(sz.y - 0.06, sz.y * 0.5), maxf(sz.z - 0.06, sz.z * 0.5))
		q.shape = box
		q.transform = pr[1]
		for h in space.intersect_shape(q, 64):
			var n: Node = h.collider
			if not ours.call(n) and not (n is Area3D):
				hits["%s: %s" % [pr[0], n.name]] = true
	check(hits.is_empty(), "floor 18 keeps the shaft, the bay, the opening and the height over them free (%s)" % [hits.keys()])
	# Down from 22: the crew lands in car 4, stuck a metre over its sill, doors shut.
	var p: Player = world.player
	await _out_of_van([world])
	var lift: Elevator = sec.exit_lift
	lift.link_to(car)
	p.global_transform = lift.global_transform * Transform3D(Basis(), Vector3(0, 0.1, 1.2))
	await _frames(3)
	var aboard := lift.contains(p.global_position)
	await lift.ride(0.5)
	await _frames(10)
	var rise: float = f18.to_local(car.global_position).y  # its sill is the lobby floor, y 0
	check(aboard and st.stalled and car.contains(p.global_position) and absf(rise - ElevatorStall.RISE) < 0.01 and car.open_amount == 0.0,
		"riding down from 22, the crew is in car 4, stuck %.2f m over its sill, its doors shut (stuck %s, in %s, doors %.2f)" % [rise, st.stalled, car.contains(p.global_position), car.open_amount])
	check(st.pry.enabled and st.hatch_climb.a.distance_to(st.hatch_rim()) < 0.01 and st.hatch_climb.b.distance_to(st.roof_spot()) < 0.01,
		"stuck: the doors can be pried, and the hatch climb is where the raised car's hatch is")
	st.pry.pried_open.emit()
	await _until(func(): return car.open_amount > 0.95, 4.0)
	check(not st.stalled and car.open_amount > 0.95, "prying the doors gets the crew out: they open on the lobby")
	# The hatch way down ends on floor at the ladder's foot, in the bay, behind its door.
	var foot: Vector3 = car.global_transform * Vector3(bay.end.x - 0.3, 0.1 - ElevatorStall.RISE, bay.end.z - 0.5)  # off the ladder
	p.global_position = foot
	p.velocity = Vector3.ZERO
	await _frames(30)
	check(p.is_on_floor() and absf(f18.to_local(p.global_position).y) < 0.05, "at the foot of the shaft's ladder there's floor to stand on (y %.2f)" % f18.to_local(p.global_position).y)
	world.queue_free()
	await process_frame


## Floor 18's hiding spots under the reading tables, and what the people who hid
## here before left (scratches 18 and 18b, plan/approvals/hiding-spot-scratches.md).
func test_level_3_hides() -> void:
	print("Level 3: hiding under the reading tables, and what was left there")
	_game().new_run(5)
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	for i in 30:
		await physics_frame
	var af = load("res://scripts/world/archive_floor.gd")
	var hides: Array = level.find_children("HideTable*", "HidingSpot", false, false)
	var placed := hides.filter(func(h):
		var at: Vector3 = level.to_local(h.global_position)
		var aisle := signf(-5.5 - at.z)  # they face the aisle between the rows
		return af.TABLE_HIDES.any(func(t): return at.distance_to(t) < 0.01) and h.tucked and (-h.global_basis.z).z * aisle > 0.99)
	check(hides.size() == 4 and placed.size() == 4, "the four end reading tables each hide one, tucked under, facing the aisle (%d of %d)" % [placed.size(), hides.size()])
	# The biggest of the crew fits under the one with the scratch, and gets back out.
	var spot: HidingSpot = hides.filter(func(h): return level.to_local(h.global_position).distance_to(af.SCRATCH_TABLE) < 0.01)[0]
	var p := Player.new()
	p.local_control = false
	p.body = CrewBody.largest()
	p.position = af.SCRATCH_TABLE + Vector3(0, 0.1, 1.6)
	level.add_child(p)
	for i in 15:
		await physics_frame
	spot.interact(p)
	for i in 45:
		await physics_frame
	var top := p.global_position.y + p.stance_height * p.body.size
	check(p.is_sitting() and top < 0.69, "the biggest body tucks right under it (top %.2f m, under the 0.69 m top)" % top)
	p.stand_up()
	for i in 120:
		await physics_frame
		if not p.is_sitting() and p.is_on_floor():
			break
	check(not p.is_sitting() and p.is_on_floor(), "and gets back out on their feet")
	p.queue_free()
	# Whoever hides there is out of sight, and finds scratch 18 over their face:
	# on the underside of the top, read lying there, and only from close.
	var me: Player = level.player
	me.global_position = level.to_global(af.SCRATCH_TABLE + Vector3(0, 0.1, 1.6))
	for i in 15:
		await physics_frame
	spot.interact(me)
	for i in 45:
		await physics_frame
	check(me.is_sitting() and Counterplay.hidden_in(me) == spot, "hiding there, you're out of sight")
	var s18: Node3D = level.geo.get_node_or_null("Scratch18")
	var words: Array = s18.find_children("*", "Label3D", false, false) if s18 else []
	var at18: Vector3 = level.to_local(s18.global_position) if s18 else Vector3.ZERO
	var under: bool = s18 != null and at18.y > 0.66 and at18.y < 0.69 and absf(at18.x - af.SCRATCH_TABLE.x) < 1.1 and absf(at18.z - af.SCRATCH_TABLE.z) < 0.5 and s18.global_basis.z.y < -0.99
	check(under and " ".join(words.map(func(l): return l.text)) == af.SCRATCH_18, "scratch 18's words are on the underside of that table's top (%s)" % at18)
	var eye: Vector3 = me.head.global_position
	check(words.size() > 0 and words.all(func(l): return not l.double_sided and l.visibility_range_end <= 1.2 and l.global_position.distance_to(eye) < l.visibility_range_end),
		"and they show only from close: from in the tuck, not from across the room")
	me.stand_up()
	for i in 60:
		await physics_frame
	# Scratch 18b: inside the supply closet's door at head height, moving with it.
	var door: Door = level.doors["ARC-SUPPLY"]
	var s18b: Node3D = door.get_node_or_null("Scratch18b")
	var marker: Array = s18b.find_children("*", "Label3D", false, false) if s18b else []
	var head_y: float = level.to_local(s18b.global_position).y if s18b else 0.0
	var inside: bool = s18b != null and s18b.global_basis.z.dot(level.global_basis.x) > 0.99 and level.to_local(s18b.global_position).x > af.west(af.SUPPLY)
	check(inside and head_y > 1.5 and head_y < 1.8 and " ".join(marker.map(func(l): return l.text)) == af.SCRATCH_18B,
		"scratch 18b is inside the supply closet's door at head height, read from in the closet (y %.2f)" % head_y)
	level.queue_free()
	await process_frame


func test_level_3_book_huddles() -> void:
	print("Level 3: the book's floor 18 chapters")
	_game().new_run(11)
	var net := root.get_node("Net")
	var test_profile = net.profile
	net.profile = Profile.new()
	var level = load("res://scenes/level_3.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	var h := _huddle_of(level)
	level.pace_s = 2.0  # the quiet minute between chapters, shortened for the test (M5)
	_doc(level, "Retention review memo").open_reader(p).close()
	await _frames(60)
	check(not h.done.has("easy_sql_distinct") and level._books.get("easy_sql_distinct", "") == "found", "the memo read before the clerk's clipboard keeps its chapter until the clerk's case opens (M5)")
	_doc(level, "Retrieval slips").open_reader(p).close()
	await _frames(10)
	check(not h.done.has("easy_sql_distinct"), "the clerk's case opening is a beat of its own: the chapter waits a quiet spell after it")
	check(await _until(func(): return h.done.has("easy_sql_distinct"), 10.0) and not p.input_locked and level.shredder.is_physics_processing() and _game().has_piece("duties", "distinct"), "then the DISTINCT chapter comes into the book and fills its piece; nobody is held still, the Shredder included")
	_doc(level, "Reader tally").open_reader(p).close()
	await _frames(10)
	check(not h.done.has("easy_sql_group_by"), "the tally read straight after waits its quiet spell too")
	check(await _until(func(): return h.done.has("easy_sql_group_by"), 10.0) and _game().has_piece("duties", "group_by") and _game().has_piece("room", "group_by"), "then the COUNT and GROUP BY chapter comes in, filling GROUP BY on the clerk's case and the room's")
	await _crew_reads([level])
	check(net.profile.earned.has("chapter:easy_sql_distinct") and net.profile.earned.has("chapter:easy_sql_group_by"), "both chapters are on the reader's profile")
	check(level.shredder.is_physics_processing() and not p.input_locked, "afterwards the Shredder still moves, and so does the crew")
	check(level.CHAPTER_GAP_S == 60.0, "in play, the chapters keep a minute apart")
	_doc(level, "Retention review memo").open_reader(p).close()
	await _frames(10)
	check(not h.is_running(), "reading the memo again doesn't repeat the chapter")
	net.profile = test_profile
	level.queue_free()
	await process_frame


func test_level_1_book_huddle() -> void:
	print("Level 1: the book's COUNT chapter")
	_game().new_run(7)
	var net := root.get_node("Net")
	var test_profile = net.profile
	net.profile = Profile.new()
	var level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	var h := _huddle_of(level)
	_lower_chapters_read([level])
	level._on_asked()
	await _frames(5)
	_doc(level, "CONTROLLER RESET - SIGN-OFF").open_reader(p).close()
	await _frames(20)
	check(not h.done.has("easy_sql_count") and level._books.get("easy_sql_count", "") == "found", "the sign-off form read before the controller's found keeps How many? for the counting step (M3)")
	level.sync.event("_on_stuck_doors_found")
	level.sync.event("_on_controller_found")
	check(await _until(func(): return h.done.has("easy_sql_count"), 10.0), "the controller found, How many?, the COUNT chapter, comes into the book")
	check(_game().has_piece("controller", "count") and _game().case_query("controller").begins_with("SELECT COUNT(*) FROM"), "and fills the count step's COUNT(*) piece (S12)")
	await _crew_reads([level])
	check(net.profile.earned.has("chapter:easy_sql_count") and not p.input_locked, "it's on the profile, and nobody was held still")
	net.profile = test_profile
	level.queue_free()
	await process_frame


func test_level_0_book_huddles() -> void:
	print("Ground floor: the book's chapters")
	_game().new_run(6)
	var net := root.get_node("Net")
	var test_profile = net.profile
	net.profile = Profile.new()
	var level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	var h := _huddle_of(level)
	_doc(level, "Visitor book").report_open(p)
	await _frames(10)
	check(level._books.get("easy_sql_4", "") == "found" and not h.is_busy(), "the visitor book read before the memo keeps Newest first for later")
	level.desk_terminal.enabled = true
	level.terminal_ui.terminal = level.desk_terminal
	level.terminal_ui.run("SELECT * FROM memo_fragments;")
	var nudged := func(): return Array(level.desk_terminal.transcript).any(func(l): return TerminalUI._plain(l).contains("add ORDER BY"))
	check(await _lands_before(level, "easy_sql_2", nudged), "the scraps printing out of order bring back Putting things in order, before SYSOP's nudge")
	await _crew_reads([level])
	check(h.done.has("easy_sql_2") and net.profile.earned.has("chapter:easy_sql_2"), "the crew reads it, and it's on the profile")
	check(await _until(nudged, 5.0), "then SYSOP nudges toward ORDER BY")
	level.terminal_ui.terminal = level.desk_terminal
	level.terminal_ui.run("SELECT * FROM memo_fragments ORDER BY piece_no;")
	check(await _lands_before(level, "easy_sql_3", func(): return level.caller_asked, 90.0), "Rourke asks who called, and Just the columns you need comes back before the case opens")
	await _crew_reads([level])
	check(await _until(func(): return level.caller_asked, 10.0) and h.done.has("easy_sql_3") and not h.done.has("easy_sql_4"), "then the caller case opens, and Newest first still waits for the visitor case (M4)")
	# The caller answered: the book read earlier opens its case, and Newest first
	# comes back after Rourke's exchange at the desk.
	level.sync.event("_on_caller_found")
	check(await _until(func(): return _game().case_info("last_visitor").get("open", false), 10.0), "the caller solved, the visitor book read earlier opens its case (M3)")
	check(not h.done.has("easy_sql_4") and await _huddle_opens(level, "easy_sql_4", 90.0) and level._exchange_done, "Newest first comes back once Rourke's exchange at the desk is over (M4)")
	await _crew_reads([level])
	level.queue_free()
	await process_frame
	# Sorted straight off, without the peek: ORDER BY's chapter still comes, once,
	# and there's nothing left for SYSOP to nudge.
	level = load("res://scenes/level_0.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	level.desk_terminal.enabled = true
	level.terminal_ui.terminal = level.desk_terminal
	level.terminal_ui.run("SELECT * FROM memo_fragments ORDER BY piece_no;")
	check(level.memo_puzzle.solved and await _huddle_opens(level, "easy_sql_2"), "the memo sorted without peeking still brings back the ORDER BY chapter")
	await _crew_reads([level])
	await _frames(30)
	h = _huddle_of(level)
	check(not h.is_busy() and not Array(level.desk_terminal.transcript).any(func(l): return TerminalUI._plain(l).contains("add ORDER BY")), "once, with no nudge after it")
	level.queue_free()
	await process_frame
	net.profile = test_profile


func test_level_1_book_huddles() -> void:
	print("Floor 14: the book's chapters")
	_game().new_run(7)
	var level = load("res://scenes/level_1.tscn").instantiate()
	root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	var h := _huddle_of(level)
	_doc(level, "RACK MONITORING").report_open(p)
	await _frames(10)
	check(not h.is_busy() and level._books.get("easy_sql_7", "") == "found", "the rack card read before the self-test waits")
	_doc(level, "NOC SHIFT LOG").report_open(p)
	await _frames(20)
	check(not h.done.has("easy_sql_5") and level._books.get("easy_sql_5", "") == "found", "the NOC shift log read on the way in keeps Keeping only some rows for Rourke's ask (M1)")
	level._on_asked()
	check(await _lands_before(level, "easy_sql_5", func(): return not level.terminal.locked), "Rourke's ask brings back Keeping only some rows, before the terminal opens")
	await _crew_reads([level])
	check(await _until(func(): return not level.terminal.locked, 5.0) and h.done.has("easy_sql_5") and not h.done.has("easy_sql_6"), "then the terminal opens, with Both must be true still to come (M2)")
	level.sync.event("_on_stuck_doors_found")
	check(await _huddle_opens(level, "easy_sql_6"), "the stuck doors' zone found brings back Both must be true")
	await _crew_reads([level])
	check(await _huddle_opens(level, "easy_sql_7"), "and then the rack card read earlier brings back More than, less than")
	await _crew_reads([level])
	var dead: Document = level.find_children("*", "Document", true, false).filter(func(d): return d.plain_text().contains("Bulb's dead AGAIN"))[0]
	dead.report_open(p)
	check(await _huddle_opens(level, "easy_sql_8"), "the break room's sticky brings back Either one will do")
	await _crew_reads([level])
	await _until(func(): return not h.is_busy(), 10.0)  # the cut back to floor 14
	_doc(level, "Fire interlock").report_open(p)
	_doc(level, "LIGHTING CIRCUITS").report_open(p)
	await _frames(20)
	check(not h.is_busy() and ["easy_sql_7", "easy_sql_8"].all(func(id): return h.done.has(id)), "each plays once")
	level.queue_free()
	await process_frame


## The stepped-out rules (SteppedOut, approved 2026-12-14 22:16Z): one chance per
## room, about one room in four, a character never repeats a line in a run, and
## nothing while a threat is close. Across many runs.
func test_stepped_out_rules() -> void:
	var lines_said := 0
	var rooms := 0
	var repeats := []
	var twice := []
	for seed in 200:
		SteppedOut.reset(seed)
		var said := {}
		for r in 8:
			var room := "room_%d" % r
			rooms += 1
			var n := SteppedOut.decide(room, "mei", seed)
			if SteppedOut.decide(room, "mei", seed) != -1:
				twice.append([seed, room])
			if n >= 0:
				lines_said += 1
				if said.has(n):
					repeats.append([seed, n])
				said[n] = true
	check(twice.is_empty(), "a room gets at most one idle line %s" % [twice.slice(0, 3)])
	check(repeats.is_empty(), "a character never says the same idle line twice in a run %s" % [repeats.slice(0, 3)])
	var picked := 0
	for seed in 200:
		for r in 8:
			if SteppedOut.picked("room_%d" % r, seed):
				picked += 1
	check(picked > rooms * 0.18 and picked < rooms * 0.32, "about one room in four gets a line (%d of %d)" % [picked, rooms])
	check(lines_said <= picked and lines_said <= 200 * 2, "and only those, two at most a run per character (%d)" % lines_said)
	# The same run decides the same way on every replay.
	var first := []
	var again := []
	for out in [first, again]:
		SteppedOut.reset(7)
		for r in 20:
			out.append(SteppedOut.decide("room_%d" % r, "walt", 7))
	check(first == again, "the same run picks the same rooms and lines")
	SteppedOut.reset(3)
	var room_on := ""
	for r in 40:
		if SteppedOut.picked("room_%d" % r, 3):
			room_on = "room_%d" % r
			break
	check(room_on != "" and SteppedOut.decide(room_on, "sam", 3, true) == -1 and SteppedOut.decide(room_on, "sam", 3) == -1,
		"a threat nearby keeps the crew quiet, and the room's chance is spent")
	check(SteppedOut.decide("room_x", "", 3) == -1 and SteppedOut.decide("room_y", "nobody", 3) == -1, "no character, no line")
	SteppedOut.reset()
