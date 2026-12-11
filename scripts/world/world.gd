class_name World
extends LevelBase
## The whole building as one continuous map. Each level is a wing scene that is built
## behind a closed door before players reach it, so nobody sees a loading screen and
## co-op peers never have to change scene together.
##
## The World owns the player, HUD, terminal screen and the one FacilityDB for the
## building. Each wing adds its own seed tables when it loads (see LevelBase).
## Co-op: the host decides when to call load_next() and wing_finished(); every peer
## builds the same wing from Game.run_seed, so the geometry and data match.

signal wing_loaded(wing: LevelBase)
signal wing_entered(wing: LevelBase)
signal checkpoint_reached(wing_id: String)

## Play order, and where each wing sits in the building (its origin and facing).
## Each floor is reached by elevator: the ride carries the crew from one floor's
## car into the next floor's arrival car, so floors sit side by side, apart, rather
## than stacked. The server floor is set well back from the ground floor's car park,
## and floor 22 stands clear of the ground floor's lift hall (its sky's radius,
## ArtSkyline.VIEWS, mustn't reach it).
const ROUTE := [
	{"key": "level_0", "scene": "res://scenes/level_0.tscn", "at": Transform3D.IDENTITY},
	{"key": "level_1", "scene": "res://scenes/level_1.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(38, 0, 63))},
	{"key": "level_2", "scene": "res://scenes/level_2.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(90, 0, -1))},
	# Floor 18 is reached by the stairs down from 22. It sits apart like the other
	# floors: StairLinks makes 22's stairwell and 18's one flight of stairs.
	{"key": "level_3", "scene": "res://scenes/level_3.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(74, 0, -70))},
	# Floor 10, down STAIR 1 from 18 the same way. Its ground-floor beat is built inside
	# it, where Level 0 stands.
	{"key": "level_4", "scene": "res://scenes/level_4.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(74, 0, -140))},
	# Floor 9, down STAIR 1 from 10 the same way.
	{"key": "level_5", "scene": "res://scenes/level_5.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(74, 0, -210))},
	# B1, the cold store, down STAIR 2 from 9 the same way.
	{"key": "level_6", "scene": "res://scenes/level_6.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(74, 0, -280))},
	# B2, the machine room, down STAIR 2 from B1 the same way.
	{"key": "level_7", "scene": "res://scenes/level_7.tscn", "at": Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(74, 0, -360))},
]
const FIELD_NOTES := "res://scenes/field_notes.tscn"

## SPIKE (whole building): every wing at its real storey, stacked over the ground floor.
static var stacked := false
static var wing_paused_on_load := true
const STOREY_OF := {"level_0": 0, "level_1": 14, "level_2": 22, "level_3": 18, "level_4": 10, "level_5": 9, "level_6": -1, "level_7": -2}


static func stacked_at(index: int) -> Transform3D:
	var key: String = ROUTE[index].key
	var s: int = STOREY_OF[key]
	var y := ArtSkyline.floor_height(s) if s >= 0 else s * 4.5
	return Transform3D(ROUTE[index].at.basis, Vector3(0, y, 0))


## SPIKE: only the wing with key `key` is drawn and runs; every other is hidden and paused.
## SPIKE finding: a wing paused in the same frame it's hidden (or before it ever ran)
## keeps its lights and shadow casters in the renderer, costing several ms a frame.
## Hidden first and paused a frame later, it costs about nothing.
static var pause_late := true


func focus(key: String) -> void:
	for k in wings:
		var w: LevelBase = wings[k]
		w.visible = k == key
		if k == key:
			w.process_mode = Node.PROCESS_MODE_INHERIT
		elif pause_late:
			_pause_hidden.call_deferred(w)
		else:
			w.process_mode = Node.PROCESS_MODE_DISABLED


func _pause_hidden(w: LevelBase) -> void:
	await get_tree().process_frame
	if is_instance_valid(w) and not w.visible:
		w.process_mode = Node.PROCESS_MODE_DISABLED


## Wings that stay loaded once found, like the safe-room hub.
var keep_loaded: Array[String] = []
## Loaded wings by key.
var wings := {}
var current: LevelBase
## The crew's garage (HomeBase): where a new game opens, and where flashbacks
## cut to. Not on the route: it sits far off and stays loaded, hidden.
var home: HomeBase
var _field_notes: CanvasLayer


## A new game opens in the garage; a floor picked from Levels opens on that floor;
## otherwise (tests, debugging) in the van at Halcyon.
func start() -> void:
	MusicDirector.follow(self)  # the score follows the floor's danger from here on
	var game := get_node("/root/Game")
	if game.open_at_home:
		enter_home()
	else:
		enter_wing(clampi(game.open_at_wing, 0, ROUTE.size() - 1))


## Start in the crew's garage, with the ground floor built ahead for when the van arrives.
func enter_home() -> void:
	home = HomeBase.for_flashback(self)
	home.visible = true
	load_wing(0)
	current = home
	get_node("/root/Game").mark_floor_start("world")
	players.place_all(home)
	home.activate()
	wing_entered.emit(home)


## The van has pulled up at Halcyon: play moves to the ground floor. The garage
## stays, out of sight, for flashbacks.
func leave_home() -> void:
	enter_wing(0)
	if home:
		home.visible = false


func route_index(key: String) -> int:
	for i in ROUTE.size():
		if ROUTE[i].key == key:
			return i
	return -1


## Build a wing in place, if it isn't already. Its door stays shut until its story opens it.
func load_wing(index: int) -> LevelBase:
	var entry: Dictionary = ROUTE[index]
	if wings.has(entry.key):
		return wings[entry.key]
	var wing: LevelBase = load(entry.scene).instantiate()
	wing.wing_id = entry.key
	wing.transform = stacked_at(index) if stacked else entry.at
	if stacked and wing_paused_on_load:
		wing.visible = false
	add_child(wing)
	if stacked and wing_paused_on_load:
		_pause_hidden.call_deferred(wing)  # builds its geometry and adds its seed data to the shared database
	wings[entry.key] = wing
	wing_loaded.emit(wing)
	return wing


## Load the wing after `wing`, behind its closed door.
func load_next(wing: LevelBase) -> void:
	var i := route_index(wing.wing_id) + 1
	if i > 0 and i < ROUTE.size():
		load_wing(i)


## Hand play to a wing: its lighting mood and story take over.
func enter_wing(index: int) -> void:
	var arriving := current == null  # the building opens here: nobody walked in
	current = load_wing(index)
	get_node("/root/Game").mark_floor_start(ROUTE[index].key)  # where a restart of this floor goes back to
	sync.clear_history()  # someone joining from here starts on this floor
	if index == 0 or arriving:
		players.place_all(current)
	current.activate()
	_unload_behind(index)
	wing_entered.emit(current)


## A wing's story is done: checkpoint, then move on to the next wing, or show
## Field Notes at the end of the route.
func wing_finished(wing: LevelBase) -> void:
	db.checkpoint()
	checkpoint_reached.emit(wing.wing_id)
	var next := route_index(wing.wing_id) + 1
	if next < ROUTE.size():
		enter_wing(next)
	else:
		show_field_notes()


## Close the door players came through. Co-op: call once every player is through.
func seal_behind(wing: LevelBase) -> void:
	var i := route_index(wing.wing_id)
	if i <= 0:
		return
	var prev: LevelBase = wings.get(ROUTE[i - 1].key)
	if prev and prev.exit_door:
		prev.exit_door.set_open(false)


func on_player_died() -> void:
	if current:
		current.on_player_died()
	else:
		super()


func on_crew_down(cause: String) -> void:
	if current:
		current.on_crew_down(cause)
	else:
		super(cause)


## Field Notes as an overlay on the live world, instead of a separate scene.
func show_field_notes() -> void:
	if _field_notes:
		return
	player.input_locked = true
	_field_notes = CanvasLayer.new()
	_field_notes.layer = 25
	add_child(_field_notes)
	_field_notes.add_child(load(FIELD_NOTES).instantiate())


## Free wings two or more behind the current one; players can't get back to them.
func _unload_behind(index: int) -> void:
	for i in range(0, index - 1):
		var key: String = ROUTE[i].key
		if wings.has(key) and not keep_loaded.has(key):
			wings[key].queue_free()
			wings.erase(key)
