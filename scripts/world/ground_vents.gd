class_name GroundVents
extends Node3D
## Floor G's ventilation (environment-play E10). One air handler in Building
## Services pushes supply air into ducts under the floor; every room has a floor
## vent on them, and the air goes back under the doors to the lobby's air return.
## The trunk is big enough to crawl: 1.0 m square inside, its floor 1.1 m under
## the rooms' (1.0 m of duct and the 0.1 m floor slab that lies on it). Nothing
## says so anywhere: the only telltale is the ribbon on each floor vent, which
## flutters while the fan runs.
##
## `build` makes the ducts (static, under a level's geo, with GroundFloor's
## rooms). `fit` adds what moves and what's pressed, under the level itself: the
## grilles, the supply fan and its fuse, the padlocked gate, the crowbar.

## The duct floor, and the height of a room floor above it.
const Y := -1.1
const INNER := Vector2(1.0, 1.0)
## The trunk's line under the north corridor (along its north side, off the
## walking line), and where the handler's run, the corridor's and the two
## branches meet.
const TRUNK_Z := -21.3
const JUNCTION := Vector2(26.0, TRUNK_Z)
## Where the capped spur stops, under the lobby's north edge.
const SPUR_END := Vector2(8.0, -17.2)
## The crawlable runs, [from, to] on the plan (x, z). A run that ends under a
## grille carries on half a duct past it, so the grille's whole opening is over it.
const RUNS := [
	[Vector2(26.0, -24.9), JUNCTION],  # from under the air handler's plenum, through the fan
	[JUNCTION, Vector2(2.5, TRUNK_Z)],  # west, under the north corridor
	[Vector2(15.6, TRUNK_Z), Vector2(15.6, -23.5)],  # a stub into the IT closet
	[Vector2(2.5, TRUNK_Z), Vector2(2.5, -16.9)],  # and one into the front office
	[JUNCTION, Vector2(26.0, 5.6)],  # south, under Facilities and the hall
	[Vector2(17.7, 5.6), Vector2(31.5, 5.6)],  # across under the security post and the conference room
	[JUNCTION, Vector2(34.2, TRUNK_Z)],  # east, under the dark corridor
	[Vector2(34.2, TRUNK_Z), Vector2(34.2, -13.9)],  # and south, through the gate, into the manager's office
	[Vector2(SPUR_END.x, TRUNK_Z), SPUR_END],  # a spur somebody capped
]
## The floor grilles over the trunk: [id, where (x, z), is it set tight in its
## frame, pried up with the crowbar and pushed up by hand from inside (true), or
## screwed down (false), where you stand once you've climbed out of it (x, z)].
const GRILLES := [
	["services", Vector2(26.0, -24.4), true, Vector2(27.3, -24.4)],
	["corridor-east", Vector2(21.5, TRUNK_Z), true, Vector2(21.5, -20.1)],
	["corridor", Vector2(13.0, TRUNK_Z), true, Vector2(13.0, -20.1)],
	["it", Vector2(15.6, -23.0), true, Vector2(16.8, -23.0)],
	["office", Vector2(2.5, -17.4), true, Vector2(2.5, -16.2)],
	["facilities", Vector2(26.0, -7.5), true, Vector2(27.3, -7.5)],
	["hall", Vector2(26.0, -2.4), false, Vector2(26.0, -1.2)],
	["security", Vector2(18.2, 5.6), true, Vector2(18.2, 4.4)],
	["conference", Vector2(31.0, 5.6), true, Vector2(31.0, 4.4)],
	["manager", Vector2(34.2, -14.4), true, Vector2(33.0, -14.4)],
]
## In the way. The supply fan fills the trunk between the handler and the
## junction while it runs. The gate is across the branch to the manager's office,
## padlocked. The capped spur's plate is screwed on from the trunk's side.
const FAN := Vector2(26.0, -22.7)
const GATE := Vector2(34.2, -19.6)
const SPUR_PLATE := Vector2(SPUR_END.x, TRUNK_Z + 0.5)
## The spur goes nowhere. Somebody lay low at its far end, then screwed the plate
## back on behind them: a flashlight stood on its lens, a folded blanket, a
## thermos, and not a word (plan/approvals/floor-g-eggs-draft.md, Augustine
## 2026-12-15). Whoever crawls into its last HIDEOUT metres has found it, and
## earns FOUND (a secret, and its flashlight skin), each for themselves.
const HIDEOUT := 1.5
const FOUND := "secret:dead_end"
## The tape wound round the flashlight's grip.
const TAPE := Color(0.74, 0.72, 0.64)
## Facilities' electrical panel, on its south wall (facing the room; its case is
## 0.1 m deep, so it stands that far off the wall's face), and its circuits. The
## first is the fan's.
const PANEL := Vector3(18.4, 1.45, -3.2)
const FAN_CIRCUIT := "SUPPLY FAN"
const HOOD_CIRCUIT := "KITCHEN HOOD"
const CIRCUITS := [FAN_CIRCUIT, "LOBBY LIGHTS", "HALL LIGHTS", HOOD_CIRCUIT]
## Each room's own floor vents (x, z): air only, a hand wide, nobody fits.
const REGISTERS := [
	Vector2(-28.8, -24.0), Vector2(-28.8, -37.0), Vector2(-8, -27.5), Vector2(8, -27.5), Vector2(-8, -34.0), Vector2(8, -34.0),
	Vector2(-13.5, -14), Vector2(-13.5, -5), Vector2(-13.5, 4), Vector2(13.5, -14), Vector2(13.5, -5), Vector2(13.5, 4),
	Vector2(-23.5, -6.0), Vector2(19, -8.6), Vector2(22.5, -8.6), Vector2(32, -7.5),
	Vector2(34, -2.4), Vector2(42, -2.4), Vector2(50, -4.5), Vector2(50, -9.2), Vector2(35, 5.6), Vector2(39, 5.6), Vector2(31, -32.5), Vector2(35, -32.5),
]
## The words, waiting on Augustine's OK (plan/approvals/v0.10-vent-strings.md).
const PUSH := "Push the grille up"
## New, for Augustine's OK (Playtest fixes, 2026-12-11): every floor grille takes a tool.
const PRY_GRILLE := "Pry the grille up with the crowbar"
const PRY := "Pry the gate open with the crowbar"
const PADLOCKED := "It's padlocked."
## What's found on floor G and stays on floor G.
const GEAR := ["crowbar", "fuse"]

## What `fit` made, by id.
var grilles := {}
var spur_plate: VentGrille
var hideout: Node3D
var fuse_box: FuseBox
var fan: StaticBody3D
var gate: ItemLock
var crowbar: GearPickup
## The lights each lighting circuit feeds (a level's light group ids).
var light_groups := {}
var _blades: Node3D
var _spin := 0.0
# Host: the peers who've found the hideout.
var _found := {}


static func at(spot: Vector2, y: float = Y) -> Vector3:
	return Vector3(spot.x, y, spot.y)


## The middles of the grilles' openings in `room`'s floor (each INNER.x square).
static func holes_in(room: Rect2) -> Array:
	return GRILLES.map(func(g): return g[1]).filter(func(spot): return room.has_point(spot))


## The ducts, under `geo`. Returns the crawl volumes.
static func build(geo: Node3D) -> Array[MovementVolume]:
	var runs := RUNS.map(func(r): return [at(r[0]), at(r[1])])
	var holes := GRILLES.map(func(g): return at(g[1], Y + INNER.y))
	return Traversal.ducts(geo, runs, INNER, [], holes)


## What moves and what's pressed, under `parent` (a level, or a node of its own at
## floor G's place in one), every piece named `prefix` + its id. `lights` names the
## level's light groups for the lobby's and the hall's circuits.
static func fit(parent: Node3D, prefix: String = "", lights: Dictionary = {"LOBBY LIGHTS": "lobby", "HALL LIGHTS": "hall"}) -> GroundVents:
	var v := GroundVents.new()
	v.name = "GroundVents"
	v.light_groups = lights
	parent.add_child(v)
	for g in GRILLES:
		var id: String = g[0]
		var out := at(g[3], 0.0)
		if g[2]:
			v.grilles[id] = VentGrille.place(v, prefix + id, at(g[1], 0.02), Vector3.UP, INNER, VentGrille.CROWBAR, PRY_GRILLE, PUSH, out)
		else:
			v.grilles[id] = VentGrille.place(v, prefix + id, at(g[1], 0.02), Vector3.UP, INNER, VentGrille.SCREWDRIVER, VentGrille.UNSCREW, "", out)
	v.spur_plate = VentGrille.place(v, prefix + "spur", at(SPUR_PLATE, Y + INNER.y / 2.0), Vector3.FORWARD, INNER)
	v._add_hideout(prefix)
	v._add_fan(prefix)
	v._add_gate(prefix)
	v.fuse_box = FuseBox.make(v, prefix + "g_panel", PANEL, 180.0, CIRCUITS)
	v.fuse_box.circuit_changed.connect(v._on_circuit)
	# Two-word circuits are wider than a fuse: each label takes two lines.
	for label in v.fuse_box.find_children("*", "Label3D", false, false):
		label.text = label.text.replace(" ", "\n")
		label.line_spacing = -6.0
	var bench: Vector3 = GroundFloor.ENGINEERS_BENCH
	v.crowbar = GearPickup.make(v, "crowbar", bench + Vector3(-0.05, 0.02, 1.2), 80.0)
	v.crowbar.name = "Gear_" + prefix + "g_crowbar"
	SfxFan.attach(v.fan, v.fuse_box, FAN_CIRCUIT)  # it hums while its circuit's live
	return v


## Is the supply fan turning?
func fan_runs() -> bool:
	return fuse_box == null or fuse_box.is_live(FAN_CIRCUIT)


## What stands changed here, for the way back (GroundCarry): the grilles that are
## open ("spur" for the capped spur's plate), the circuits with no fuse in, the
## gate, and what lies on the engineer's bench ("" for nothing).
func carried() -> Dictionary:
	var open: Array = grilles.keys().filter(func(id): return (grilles[id] as VentGrille).is_open)
	if spur_plate.is_open:
		open.append("spur")
	return {
		"grilles": open,
		"fuses": fuse_box.slots.filter(func(s): return s.state != "good").map(func(s): return s.circuit),
		"gate": gate.is_open,
		"bench": "" if crowbar.taken else crowbar.item,
	}


## Starts as `was` (carried()) says, with no sound: nobody is here to hear it. Call
## it once `level`'s lights and ribbons are there (they follow the fuses; a level
## still being built isn't found from here yet, so it's handed in).
func start_as(was: Dictionary, level: Node = null) -> void:
	for id in was.get("grilles", []):
		var grille: VentGrille = spur_plate if id == "spur" else grilles.get(id)
		if grille and not grille.is_open:
			grille.is_open = true
			grille.opened.emit(0)
	if was.get("gate", false) and not gate.is_open:
		gate.is_open = true
		gate.opened.emit(0)
	for circuit in was.get("fuses", []):
		var slot := fuse_box.slot(circuit)
		if slot and slot.state == "good":
			slot._show("empty")
			fuse_box.circuit_changed.emit(circuit, false, 0)
			if level:
				_follow(level, circuit, false)
	if not fan_runs():
		_spin = 0.0  # it stopped hours ago
		var hum := fan.get_node_or_null("FanSound") as SfxFan
		if hum:
			hum.spin = 0.0
		for ribbon in (level.find_children("*", "VentRibbon", true, false) if level else []):
			ribbon._lift = 0.0  # and lay over
	GroundCarry.lay(crowbar, was.get("bench", "crowbar"))


## Whoever carries floor G's gear off the floor leaves it behind (run it on every
## machine: each drops its own player's).
static func leave_gear(inventory: Inventory) -> void:
	if inventory == null:
		return
	for item in GEAR:
		if inventory.has(item):
			inventory.remove(item)


## Is somebody standing (lying, more like) at `feet`, in floor G's space, at the
## capped spur's far end?
static func in_hideout(feet: Vector3) -> bool:
	return absf(feet.x - SPUR_END.x) <= INNER.x / 2.0 and feet.z <= SPUR_END.y and feet.z >= SPUR_END.y - HIDEOUT and feet.y < Y + INNER.y


# What somebody left at the spur's far end, on the duct's floor against its end:
# the flashlight and the thermos in the corners, the blanket in front of them.
# Nothing here is solid, and nothing is said.
func _add_hideout(prefix: String) -> void:
	hideout = Node3D.new()
	hideout.name = prefix + "Hideout"
	hideout.position = at(SPUR_END, Y + 0.012)  # the duct's floor is 1 cm proud of Y
	add_child(hideout)
	var m := ArtMesh.new()
	# The flashlight, stood on its lens. CharacterLooks' "somebodys" finish is this
	# one's rubber.
	var rubber: Color = CharacterLooks.FIXED_COLORS["flashlight/somebodys"]
	var torch := Vector3(-0.31, 0, -0.15)
	m.rod(torch, torch + Vector3(0, 0.004, 0), 0.026, Color(0.5, 0.5, 0.45), 10, true)
	m.rod(torch + Vector3(0, 0.004, 0), torch + Vector3(0, 0.03, 0), 0.03, rubber, 10, true)
	m.rod(torch + Vector3(0, 0.03, 0), torch + Vector3(0, 0.054, 0), 0.025, rubber, 10, true)
	m.rod(torch + Vector3(0, 0.054, 0), torch + Vector3(0, 0.224, 0), 0.018, rubber, 10, true)
	m.rod(torch + Vector3(0, 0.1, 0), torch + Vector3(0, 0.15, 0), 0.0205, TAPE, 10, true)
	# The thermos: green enamel, a steel foot and shoulder, its cup screwed on.
	var flask := Vector3(0.3, 0, -0.17)
	var steel := Color(0.62, 0.64, 0.66)
	m.rod(flask, flask + Vector3(0, 0.02, 0), 0.044, steel, 10, true)
	m.rod(flask + Vector3(0, 0.02, 0), flask + Vector3(0, 0.215, 0), 0.042, Color(0.15, 0.29, 0.23), 10, true)
	m.rod(flask + Vector3(0, 0.215, 0), flask + Vector3(0, 0.235, 0), 0.035, steel, 10, true)
	m.rod(flask + Vector3(0, 0.235, 0), flask + Vector3(0, 0.295, 0), 0.04, Color(0.8, 0.76, 0.64), 10, true)
	# The blanket, folded in four, a stripe across one end.
	var wool := Color(0.33, 0.35, 0.31)
	var fold := Vector3(0.03, 0, -0.62)
	for i in 4:
		m.box(fold + Vector3(0.008 * (i % 2), 0.0145 + 0.026 * i, -0.005 * (i % 2)), Vector3(0.52 - 0.008 * i, 0.025, 0.36 - 0.006 * i), wool.darkened(0.1 * (i % 2)), 5.0)
	m.box(fold + Vector3(-0.17, 0.0555, -0.002).rotated(Vector3.UP, deg_to_rad(5.0)), Vector3(0.05, 0.105, 0.372), Color(0.42, 0.12, 0.11), 5.0)
	m.commit(hideout, "Left", false, 0.9)


# Host: whoever has crawled to the spur's far end has found it, once each.
func _physics_process(_delta: float) -> void:
	if spur_plate == null or not spur_plate.is_open:
		return  # nobody gets in past the plate
	var sync := LevelSync.of(self)
	var players = sync.level.get("players") if sync and sync.level else null
	if players == null or not sync.is_host():
		return
	for p in get_tree().get_nodes_in_group("player"):
		if not (p is Node3D) or p.get_viewport() != get_viewport() or not in_hideout(to_local(p.global_position)):
			continue
		var peer: int = players.id_of(p)
		if peer != 0 and not _found.has(peer):
			_found[peer] = true
			sync.unlock_for([peer], FOUND)


# The fan: a frame across the trunk, three blades on a hub. Running, it's a wall.
func _add_fan(prefix: String) -> void:
	fan = StaticBody3D.new()
	fan.name = prefix + "SupplyFan"
	fan.position = at(FAN, Y + INNER.y / 2.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(INNER.x, INNER.y, 0.3)
	shape.shape = box
	fan.add_child(shape)
	add_child(fan)
	var steel := Color(0.3, 0.32, 0.34)
	for sx in [-1.0, 1.0]:
		KitPiece._box(fan, Vector3(sx * (INNER.x / 2.0 - 0.02), 0, 0), Vector3(0.04, INNER.y, 0.3), steel)
		KitPiece._box(fan, Vector3(0, sx * (INNER.y / 2.0 - 0.02), 0), Vector3(INNER.x, 0.04, 0.3), steel)
	KitPiece._box(fan, Vector3(0, 0, 0.1), Vector3(INNER.x, 0.03, 0.03), steel)  # the motor's strut
	_blades = Node3D.new()
	_blades.name = "Blades"
	fan.add_child(_blades)
	KitPiece._box(_blades, Vector3.ZERO, Vector3(0.14, 0.14, 0.16), steel.darkened(0.3))  # the hub
	for i in 3:
		var arm := Node3D.new()
		arm.rotation.z = TAU * i / 3.0
		_blades.add_child(arm)
		KitPiece._box(arm, Vector3(0, 0.26, 0), Vector3(0.2, 0.4, 0.012), Color(0.62, 0.64, 0.66)).rotation.y = 0.5
	_spin = 1.0


# The gate: bars across the branch, a padlock on it. The crowbar takes the padlock off.
func _add_gate(prefix: String) -> void:
	gate = ItemLock.make(self, prefix + "g_gate", at(GATE, Y + INNER.y / 2.0), Vector3(INNER.x, INNER.y, 0.08), "crowbar", PRY, PADLOCKED)
	gate.sound = "clatter"
	var swing := Node3D.new()
	swing.name = "Bars"
	swing.position = Vector3(-INNER.x / 2.0, 0, 0)
	gate.add_child(swing)
	var iron := Color(0.2, 0.2, 0.22)
	for i in 6:
		KitPiece._box(swing, Vector3(0.08 + i * 0.168, 0, 0), Vector3(0.03, INNER.y, 0.03), iron)
	for y in [-0.4, 0.4]:
		KitPiece._box(swing, Vector3(INNER.x / 2.0, y, 0), Vector3(INNER.x, 0.04, 0.04), iron)
	var padlock := KitPiece._box(swing, Vector3(INNER.x - 0.1, 0, -0.05), Vector3(0.07, 0.09, 0.04), Color(0.7, 0.6, 0.25))
	gate.opened.connect(func(_peer):
		for c in gate.get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", true)
		padlock.visible = false
		swing.rotation.y = -PI / 2.0)


# Every machine: a fuse went in or came out.
func _on_circuit(circuit: String, live: bool, _peer: int) -> void:
	_follow(KitPiece.level_of(self), circuit, live)


# What hangs off `circuit` on `level` follows it: the fan and every ribbon, or a
# room's lights.
func _follow(level: Node, circuit: String, live: bool) -> void:
	if circuit == FAN_CIRCUIT:
		for c in fan.get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", not live)
		for ribbon in (level.find_children("*", "VentRibbon", true, false) if level else []):
			ribbon.blowing = live
		return
	var fittings: Array = []
	if light_groups.has(circuit) and level:
		fittings = level.lights.get(light_groups[circuit], [])
	elif circuit == HOOD_CIRCUIT and level:
		fittings = level.find_children("HoodLight", "OmniLight3D", true, false)
	for l: Light3D in fittings:
		if not l.has_meta("fused_energy"):
			l.set_meta("fused_energy", l.light_energy)
		l.light_energy = l.get_meta("fused_energy") if live else 0.0


func _process(delta: float) -> void:
	if _blades == null:
		return
	_spin = move_toward(_spin, 1.0 if fan_runs() else 0.0, delta * 0.5)  # it winds down, and back up
	_blades.rotation.z = wrapf(_blades.rotation.z + _spin * 28.0 * delta, 0.0, TAU)
