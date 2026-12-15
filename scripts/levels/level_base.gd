class_name LevelBase
extends Node3D
## Shared setup for every level: database, HUD, terminal screen, player,
## navigation, doors and lights wired to the database.
##
## A level runs in one of two ways. Inside the World (the one continuous map) it is a
## wing: it builds its geometry and adds its seed data when loaded, borrows the World's
## player, HUD and database, and waits for activate() before its story starts. On its
## own (tests, debugging) it creates all of that itself and starts straight away.

var db: FacilityDB
var hud: HUD
var player: Player
var terminal_ui: TerminalUI
var notebook: Notebook
## The hotbar and inventory (I) for this machine's player.
var inventory_screen: InventoryScreen
var vitals: Vitals
## Static level geometry lives under this node so navigation can bake from it.
var geo: NavigationRegion3D
var doors := {}
var lights := {}  # light id -> Array of Light3D
var spawn := Transform3D.IDENTITY
## The level's WorldEnvironment settings. Levels can brighten or darken it in build().
var environment: Environment
## The World this level is a wing of, or null when it runs on its own.
var world: LevelBase
## This wing's key in Game.LEVELS. Set by the World before the wing is added.
var wing_id := ""
## True once players have reached this level and its story has started.
var active := false
## Set by the World before it adds the wing: build only the geometry now and the
## rest (occluders, navigation, first-aid cabinets, names) over the next frames, so
## building the next floor mid-play doesn't freeze one frame for all of it.
var staged_build := false
## What's left of the build when it's staged (finish_build runs it all now).
var _build_steps: Array[Callable] = []
var _kit_survey := {}
## Dressed with ArtMood's rendering polish (SSAO, SSIL, SSR). Every floor shares the
## World's Environment, so the polish goes on when players reach this floor
## (activate) and comes off on floors without it.
var polished := false
## The door players leave through. The World seals it once they are in the next wing.
var exit_door: Door
## Rooms nobody can get into (shut for good behind locked doors), as boxes in this
## level's space: no first-aid cabinet goes up in one, and its floor doesn't count
## toward how many the floor gets (KitCabinets).
var shut_rooms: Array[AABB] = []
## Co-op: keeps this level the same on every machine (see scripts/net/). A wing
## has its own LevelSync for its events; the World's one starts the session.
var sync: LevelSync
var players: NetPlayers
## Who's down, and what entities do to players on other machines (scripts/combat/).
var crew: CrewVitals
var voice: VoiceChat
## Joins floors' stairwells into one flight of stairs (StairLinks): the World's, in
## the World.
var stairs: StairLinks
## The crew thinking out loud (start_commentary), or null on a floor without it.
var commentary: Commentary
## The commentary's puzzle id (Commentary.NUDGES) for a case whose id differs.
var commentary_ids := {}
## The crew's idle lines in rooms whose staff stepped out (idle_spot), or null.
var stepped_out: SteppedOut
var _commented_case := ""
var _commented_solved := {}
var _pause: Control


func _ready() -> void:
	if get_parent() is LevelBase:
		_ready_as_wing(get_parent())
		return
	db = FacilityDB.new()
	_environment()
	geo = NavigationRegion3D.new()
	geo.name = "Geometry"
	add_child(geo)
	hud = HUD.new()
	add_child(hud)
	terminal_ui = TerminalUI.new()
	add_child(terminal_ui)
	db.door_changed.connect(_on_door_changed)
	db.light_changed.connect(_on_light_changed)
	sync = LevelSync.create(self)
	Huddle.create(self)  # the crew's book huddles (scripts/huddle/)
	stairs = StairLinks.create(self)

	build()
	ArtPerf.apply(self)  # small props near only, walls occlude (scripts/art/art_perf.gd)
	_bake_navigation()
	_place_kits()
	db.sync_world()
	LevelSync.name_nodes(self)

	player = Player.new()
	player.name = "Player"
	player.hud = hud
	player.inventory = get_node("/root/Game").inventory  # one run's inventory, across levels
	# Your character's size: how tall you stand, crawl and sit, and where your eyes are.
	var look := NetPlayers.look_for(self, multiplayer.get_unique_id())
	player.body = CrewBody.from_look(look)
	player.crew = str(look.get("crew", ""))
	# Place it before it enters the world: a body that appears at the origin for
	# even one physics step can set off triggers there.
	player.transform = player_spawn(NetPlayers.index_of(multiplayer.get_unique_id(), multiplayer))
	add_child(player)
	players = NetPlayers.create(self, player)
	crew = CrewVitals.create(self, players)
	Counterplay.create(self, players)  # stun, trap, hide from enemies
	player.combat.crew = crew
	player.died.connect(_on_player_died)
	FallNet.create(self, player)  # a fall out of the world puts you back on solid ground
	voice = VoiceChat.create(self)
	_build_pause_menu()
	net_setup()
	sync.began.connect(players.go_live)
	# Each player's own notebook: local, never synced, added after node names are fixed.
	notebook = Notebook.new()
	notebook.name = "Notebook"
	notebook.player = player
	notebook.terminal_ui = terminal_ui
	add_child(notebook)
	# While it's open, subtitles go above the book instead of across its pages.
	# The case box steps aside while the book's open: the page says the same.
	notebook.opened.connect(func():
		hud.subtitles_on_top(true)
		hud.case_chip.set_covered(true))
	notebook.closed.connect(func():
		hud.case_chip.set_covered(false)
		if not terminal_ui.visible:
			hud.subtitles_on_top(false))
	inventory_screen = InventoryScreen.create(self, player, hud)
	vitals = Vitals.create(self, player)
	active = true
	sync.begin_when_ready(start)


func _ready_as_wing(host: LevelBase) -> void:
	world = host
	db = host.db
	hud = host.hud
	terminal_ui = host.terminal_ui
	notebook = host.notebook
	inventory_screen = host.inventory_screen
	vitals = host.vitals
	player = host.player
	players = host.players
	crew = host.crew
	voice = host.voice
	stairs = host.stairs
	environment = host.environment
	sync = LevelSync.create(self)
	geo = NavigationRegion3D.new()
	geo.name = "Geometry"
	add_child(geo)
	db.door_changed.connect(_on_door_changed)
	db.light_changed.connect(_on_light_changed)
	build()
	# Everything a co-op machine must agree on is settled now, in the frame the floor
	# is built: what the cabinets keep clear of, doors and lights, node names. The
	# steps after it add only what's the same however frames fall (occluders,
	# navigation from the floor's own geometry, the cabinets, each named in itself).
	_kit_survey = KitCabinets.survey(self)
	db.sync_world()
	LevelSync.name_nodes(self)
	net_setup()
	_build_steps = [_apply_perf, _bake_navigation, _place_kits]
	if staged_build:
		_build_over_frames()
	else:
		finish_build()


func _apply_perf() -> void:
	ArtPerf.apply(self)  # small props near only, walls occlude (scripts/art/art_perf.gd)


## Run what's left of the build now (the World does before anyone plays the wing).
func finish_build() -> void:
	while not _build_steps.is_empty():
		_build_steps.pop_front().call()


## Every step of the build has run.
func is_built() -> bool:
	return _build_steps.is_empty()


## One step of the build a frame. The steps don't depend on when they run, so every
## machine in co-op ends with the same wing (the same node names, cabinets and
## navigation) however its frames fall. Nobody is in the wing yet: its door is shut.
func _build_over_frames() -> void:
	while not _build_steps.is_empty():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not _build_steps.is_empty():
			_build_steps.pop_front().call()


## The World calls this when players reach the wing.
func activate() -> void:
	active = true
	if polished:
		ArtMood.polish(environment)
	else:
		ArtMood.unpolish(environment)
	apply_environment(environment)
	start()


## Override: build geometry, doors, terminals and load seed data.
func build() -> void:
	pass


## Override: run the level's story. Usually async.
func start() -> void:
	pass


## Override: share NPCs and other moving things with co-op clients,
## e.g. `sync.replicate(npc, [...])`. Runs after node names are fixed.
func net_setup() -> void:
	pass


## Override: true when this floor deals with falls itself (a drop it means to be
## deadly, with its own way back), so the safety net under the floor (FallNet)
## leaves them to it.
func owns_falls() -> bool:
	return false


## Every machine: `peer` answered case `id` (LevelSync.report_answer). The answer
## goes in everyone's slot, not only the notebook of whoever pointed at it, with
## who found it.
func _crew_answered(id: String, peer: int) -> void:
	var game := get_node("/root/Game")
	var b: Dictionary = game.case_info(id).get("blank", {})
	if b.is_empty():
		return
	var here: bool = b.filled == "" and game.fill_blank(id)  # a crewmate's find: not yet in this player's slot
	var net := get_node_or_null("/root/Net")
	b["by"] = net.display_name(peer) if net and net.has_method("display_name") else ""
	if here:
		game.answer_shared.emit(id, str(b.by))


## Turn on the crew's commentary (Commentary) for this floor, once its lines are
## approved: call it from build(). It follows the case being worked on (begin,
## and the payoff when it's solved), hears every paper read and every failed
## query at this floor's terminals, and `.hint`. Discovery moments of the floor's
## own (commentary.discover("memo_scraps")) are the level's to call.
func start_commentary() -> Commentary:
	if commentary:
		return commentary
	commentary = Commentary.new()
	commentary.hud = hud
	commentary.sync = sync
	commentary.voice_dir_of = _crew_voice_dir
	add_child(commentary)
	commentary.watch_documents(self)
	for t in find_children("*", "Terminal", true, false):
		if t.has_signal("query_failed") and not t.query_failed.is_connected(_on_query_failed):
			t.query_failed.connect(_on_query_failed)
	var game := get_node("/root/Game")
	for c in game.notebook_cases:  # solved before this floor: no payoff now
		if c.get("solved", false):
			_commented_solved[c.id] = true
	if not game.notebook_changed.is_connected(_follow_cases):
		game.notebook_changed.connect(_follow_cases)
	_follow_cases()
	return commentary


## The case being worked on changed, or one was solved: tell the commentary.
## In the building (World) only the floor the crew is on follows the case in
## play: a floor they've left, or one still loading ahead, stays quiet.
func _follow_cases() -> void:
	if not is_instance_valid(commentary):
		return
	if world and world.get("current") != self:
		if _commented_case != "":
			_commented_case = ""
			commentary.begin("")
		return
	var game := get_node("/root/Game")
	for c in game.notebook_cases:
		if c.get("open", false) and c.get("solved", false) and not _commented_solved.has(c.id):
			_commented_solved[c.id] = true
			commentary.solved(commentary_ids.get(c.id, c.id))
	var now: String = game.main_case()
	if now == "":
		now = game.current_case()  # a side case, with nothing else open
	if now != _commented_case:
		_commented_case = now
		commentary.begin(commentary_ids.get(now, now))


## The floor's commentary heard a moment of its own (Commentary.discover), on
## the host.
func comment(event: String) -> void:
	if is_instance_valid(commentary) and (sync == null or sync.is_host()):
		commentary.discover(event)


## The floor's commentary heard a mistake of the floor's own kind ("backwards").
func comment_mistake(kind: String) -> void:
	if is_instance_valid(commentary) and (sync == null or sync.is_host()):
		commentary.mistake(kind)


func _on_query_failed(_sql: String, result: Dictionary) -> void:
	if is_instance_valid(commentary) and (sync == null or sync.is_host()):
		commentary.mistake(Commentary.kind_of(result))


## The recordings folder for a peer's crew member ("crew_dana"), or "" for none.
func _crew_voice_dir(peer_id: int) -> String:
	var slug := _crew_slug(peer_id)
	return VoiceLines.crew_dir(slug) if slug != "" else ""


## A peer's character (PlayableCrew slug), "" if they haven't picked one.
func _crew_slug(peer_id: int) -> String:
	var net := get_node_or_null("/root/Net")
	if net == null or not net.has_method("look_of"):
		return ""
	return str(net.look_of(peer_id, maxi(NetPlayers.index_of(peer_id, multiplayer), 0)).get("crew", ""))


## A room whose night staff have stepped out (coat on the chair, coffee half full,
## lamp on): the first player to walk in may say one of their character's idle
## lines (SteppedOut has the rules). Call it from build() on every machine with the
## room's id and floor area; the trigger is named IdleSpot_<room>.
##     idle_spot("break_room", Vector3(12, 1, -4), Vector3(6, 2, 5))
func idle_spot(room: String, center: Vector3, size: Vector3) -> Trigger:
	if stepped_out == null:
		stepped_out = SteppedOut.new()
		stepped_out.hud = hud
		stepped_out.sync = sync
		stepped_out.run_seed = get_node("/root/Game").run_seed
		stepped_out.slug_of = _crew_slug
		stepped_out.name_of = func(peer: int) -> String:
			var net := get_node_or_null("/root/Net")
			var who: String = net.display_name(peer) if net and net.has_method("display_name") else ""
			return who if who != "" else "You"
		add_child(stepped_out)
	var t := Trigger.create(self, center, size)
	t.name = "IdleSpot_" + room
	t.entered.connect(func(body: Node) -> void: stepped_out.entered(room, body))
	return t


## Someone in the crew found hint spot `id` (a paper read, a .schema run): every
## machine marks it (Game.find_spot), so `.hint`'s next tier unlocks for all.
## Call it on the machine where it happened.
func found_spot(id: String) -> void:
	if id == "":
		return
	if sync and sync.is_online():
		sync.report_spot(id)
	else:
		_crew_found_spot(id)


func _crew_found_spot(id: String) -> void:
	var game := get_node("/root/Game")
	if game.find_spot(id) and id == TerminalPolicy.SPOT:
		game.note_aside("Security policy", TerminalPolicy.NOTE, "document")  # P6


## Override: what happens when the player dies.
func on_player_died() -> void:
	player.respawn(spawn_point())


## Override: the whole crew is down (solo: the player is). `cause` is what put
## the last one down ("rourke", "watcher"...). Runs on every machine. By default
## everyone comes to at the checkpoint, through on_player_died.
func on_crew_down(_cause: String) -> void:
	crew.send_everyone_back()


## Override: lighting mood while players are in this level. Wings share one
## environment, so set every value a level might change.
func apply_environment(env: Environment) -> void:
	env.ambient_light_energy = 0.08
	env.fog_density = 0.035


## Add this level's seed data: to the shared building database in the World, or
## to a fresh database when running on its own.
func load_level_seed(sql: String) -> void:
	if world:
		db.add_wing(wing_id, sql)
	else:
		db.load_seed(sql)


## Where players (re)spawn, in world space. `spawn` is relative to the level.
func spawn_point() -> Transform3D:
	return global_transform * spawn


## Where player number `index` (0 = host) starts, so up to six people don't
## appear inside each other. Levels with set places (the van) override this.
func player_spawn(index: int) -> Transform3D:
	return spawn_point().translated(NetPlayers.spawn_offset(index))


## Ask the World to load the next wing now, behind its closed door.
func prepare_next() -> void:
	if world:
		world.load_next(self)


## The level is done. In the World this is a checkpoint and play moves into the
## next wing; on its own it changes scene to `next_key`.
func finish_level(next_key: String) -> void:
	if world:
		world.wing_finished(self)
	else:
		Game.goto(next_key)


## The crew walks from `from`'s stairs to `to`'s (two stair doors' stairwells,
## Stairwell.build), down if `down`, else up: StairLinks makes them one flight, and
## the landings between say which floors they are. Once the whole crew stands on
## `to`'s landing (downed players too: whoever's down on the stairs is revived
## there, and walked down after), `method` runs on this level on every machine.
## Runs on every machine.
func walk_stairs(from: Door, to: Door, down: bool, method: String, waiting: String, args := []) -> Trigger:
	var a := Stairwell.of(from)
	var b := Stairwell.of(to)
	var storeys := Stairwell.storeys_between(a.get_meta("floor"), b.get_meta("floor"))
	if down:
		stairs.link(a, b, storeys, true)
	else:
		stairs.link(b, a, storeys, false)
	var old := b.get_node_or_null("Arrival")
	if old:
		old.free()
	var box := Stairwell.landing_box()
	var t := Trigger.create(b, box.get_center(), box.size)
	t.name = "Arrival"
	t.require_all = true
	t.waiting.connect(func(n, total): sync.team_notice(waiting % [n, total]))
	t.entered.connect(func(_b): sync.event(method, args), CONNECT_ONE_SHOT)
	return t


func add_door(id: String, pos: Vector3, size: Vector3) -> Door:
	var d := Door.create(self, id, pos, size)
	doors[id] = d
	return d


func add_light(id: String, pos: Vector3, light_range: float = 8.0, energy: float = 1.4, color: Color = Color(0.92, 0.95, 1.0)) -> OmniLight3D:
	var l := Greybox.ceiling_light(geo, pos, light_range, energy, color)
	if not lights.has(id):
		lights[id] = []
	lights[id].append(l)
	return l


func set_all_lights_color(c: Color) -> void:
	for id in lights:
		for l in lights[id]:
			l.light_color = c


func _on_door_changed(id: String, locked: bool, fault: bool) -> void:
	if doors.has(id):
		doors[id].apply_db_state(locked, fault)


func _on_light_changed(id: String, is_on: bool) -> void:
	for l in lights.get(id, []):
		l.visible = is_on


func _on_player_died() -> void:
	player.input_locked = true
	terminal_ui.close()
	await hud.fade(true, 0.6)
	on_player_died()
	player.input_locked = false
	hud.notice("You came to. Everything hurts.", 3.0)
	await hud.fade(false, 0.8)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.45)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.06, 0.07)
	env.glow_enabled = true
	env.glow_intensity = 0.6
	environment = env
	apply_environment(env)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## Each floor of the building gets first-aid cabinets on its walls (KitCabinets).
func _place_kits() -> void:
	var key := scene_file_path.get_file().get_basename()
	if key.begins_with("level_") and key.trim_prefix("level_").is_valid_int():
		for c in KitCabinets.place(self, key, _kit_survey):
			if world:
				LevelSync.name_nodes(c)  # the wing's names were fixed before it went up


func _bake_navigation() -> void:
	if geo.get_child_count() == 0:
		return
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.25
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	geo.navigation_mesh = nm
	geo.bake_navigation_mesh(false)


## The pause menu's pages: the buttons, then one page behind each of them. Only
## one is on screen at a time (see _pause_page).
var _pause_pages := {}
## Which page is up: "main", "audio", "controls", "restart" or "exit".
var _pause_at := "main"


## Resume, restart, audio, controls, exit. Everything sits in a scroll view inside
## the screen's margins, so no button can end up off the bottom on a short window.
func _build_pause_menu() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_pause = ColorRect.new()
	_pause.color = Color(0, 0, 0, 0.7)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	layer.add_child(_pause)
	_pause.add_child(ThemeUtil.version_tag())
	var box := VBoxContainer.new()
	box.name = "Pages"
	box.custom_minimum_size = Vector2(360, 0)
	box.add_theme_constant_override("separation", 12)
	MenuModal.column(_pause, box)
	var title := ThemeUtil.label("PAUSED", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var main := _pause_page("main", box)
	var resume := SettingsPanel.button("Resume")
	resume.pressed.connect(_toggle_pause)
	main.add_child(resume)
	var restart := SettingsPanel.button("Restart")
	restart.name = "Restart"
	restart.pressed.connect(func(): _show_pause_page("restart"))
	main.add_child(restart)
	var audio := SettingsPanel.button("Audio")
	audio.pressed.connect(func(): _show_pause_page("audio"))
	main.add_child(audio)
	var controls := SettingsPanel.button("Controls")
	controls.pressed.connect(func(): _show_pause_page("controls"))
	main.add_child(controls)
	var graphics := SettingsPanel.button(SettingsPanel.GRAPHICS_TITLE)
	graphics.name = "Graphics"
	graphics.pressed.connect(func(): _show_pause_page("graphics"))
	main.add_child(graphics)
	var exit := SettingsPanel.button("Exit")
	exit.pressed.connect(func(): _show_pause_page("exit"))
	main.add_child(exit)

	var audio_page := _pause_page("audio", box)
	audio_page.add_child(SettingsPanel.audio())
	audio_page.add_child(_pause_back())

	var controls_page := _pause_page("controls", box)
	controls_page.add_child(SettingsPanel.controls(func(_on):
		if notebook:
			notebook.rebuild()))
	controls_page.add_child(_pause_back())

	var graphics_page := _pause_page("graphics", box)
	graphics_page.add_child(SettingsPanel.graphics())
	graphics_page.add_child(_pause_back())

	var restart_page := _pause_page("restart", box)
	restart_page.add_child(SettingsPanel.heading("Start again?"))
	# This floor over again (solo, or the co-op host for everyone).
	var net := get_node("/root/Net")
	var floor_note := ThemeUtil.label(net.RESTART_FLOOR_NOTE, 17, Color(0.85, 0.85, 0.85))
	floor_note.name = "FloorNote"
	floor_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	restart_page.add_child(floor_note)
	var floor_again := SettingsPanel.button(net.RESTART_FLOOR)
	floor_again.name = "RestartFloor"
	floor_again.pressed.connect(func():
		get_tree().paused = false
		get_node("/root/Net").restart_floor())
	restart_page.add_child(floor_again)
	# The whole run over, with new data: solo only, since co-op starts runs from the lobby.
	var run_note := ThemeUtil.label("This run goes back to the beginning. Anything you've worked out is lost.", 17, Color(0.85, 0.85, 0.85))
	run_note.name = "RunNote"
	restart_page.add_child(run_note)
	var again := SettingsPanel.button("Start again")
	again.name = "StartAgain"
	again.pressed.connect(_restart_run)
	restart_page.add_child(again)
	restart_page.add_child(_pause_back())

	var exit_page := _pause_page("exit", box)
	exit_page.add_child(SettingsPanel.heading("Leave the run?"))
	# Co-op host: the run ends, and the whole crew goes back to the lobby together.
	var to_lobby := SettingsPanel.button(get_node("/root/Net").TO_LOBBY)
	to_lobby.name = "ToLobby"
	to_lobby.pressed.connect(func():
		get_tree().paused = false
		get_node("/root/Net").end_run_to_lobby())
	exit_page.add_child(to_lobby)
	var to_menu := SettingsPanel.button("Quit to title screen")
	to_menu.pressed.connect(func():
		get_tree().paused = false
		get_node("/root/Net").leave()
		get_node("/root/Game").goto("menu"))
	exit_page.add_child(to_menu)
	var quit := SettingsPanel.button("Quit the game")
	quit.pressed.connect(func(): get_tree().quit())
	exit_page.add_child(quit)
	exit_page.add_child(_pause_back())

	_show_pause_page("main")
	PadFocus.attach(_pause, true)
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var catcher := PauseCatcher.new()
	catcher.level = self
	catcher.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(catcher)


class PauseCatcher:
	extends Node
	var level: LevelBase

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("pause") and not level.terminal_ui.visible and not (level.notebook and level.notebook.is_open()) \
				and not (level.inventory_screen and level.inventory_screen.is_open()):
			# Esc steps back out of a settings page first, then closes the menu.
			if level._pause.visible and level._pause_at != "main":
				level._show_pause_page("main")
			else:
				level._toggle_pause()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_cancel") and level._pause.visible:
			# A controller's B: back out of a page, then out of the menu, as Esc does.
			if level._pause_at != "main":
				level._show_pause_page("main")
			else:
				level._toggle_pause()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("notebook") and level._pause.visible:
			level._toggle_pause()  # Tab closes any menu but a terminal's
			get_viewport().set_input_as_handled()


## One page of the pause menu, hidden until it's asked for.
func _pause_page(id: String, box: VBoxContainer) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = id.capitalize()
	page.add_theme_constant_override("separation", 12)
	page.visible = false
	box.add_child(page)
	_pause_pages[id] = page
	return page


func _pause_back() -> Button:
	var back := SettingsPanel.button("Back")
	back.name = "Back"
	back.pressed.connect(func(): _show_pause_page("main"))
	return back


func _show_pause_page(id: String) -> void:
	_pause_at = id
	for key in _pause_pages:
		_pause_pages[key].visible = key == id
	if _pause.visible:
		PadFocus.focus_first(_pause_pages[id])


## Start this run over from the top. Solo only: in co-op one player can't send
## everyone back, so the button isn't there.
func _restart_run() -> void:
	get_tree().paused = false
	get_node("/root/Game").new_run()
	get_tree().reload_current_scene()


func _toggle_pause() -> void:
	var p := not _pause.visible
	# Co-op can't stop time for everyone: the menu opens but the game runs on.
	if not sync.is_online():
		get_tree().paused = p
	player.input_locked = p
	_pause.visible = p
	if p:
		var online := sync.is_online()
		var restart_page: Control = _pause_pages["restart"]
		_pause_pages["main"].get_node("Restart").visible = not online or multiplayer.is_server()
		restart_page.get_node("FloorNote").text = get_node("/root/Net").RESTART_FLOOR_NOTE_COOP if online else get_node("/root/Net").RESTART_FLOOR_NOTE
		restart_page.get_node("RunNote").visible = not online
		restart_page.get_node("StartAgain").visible = not online
		_pause_pages["exit"].get_node("ToLobby").visible = sync.is_online() and multiplayer.is_server()
		_show_pause_page("main")
	else:
		get_viewport().gui_release_focus()  # so a controller's A goes back to the game
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED
