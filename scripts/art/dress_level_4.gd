class_name DressLevel4
extends RefCounted
## Furnishing for Level 4, floor 10: the Power Plant. The tower's engineering floor
## at night: a painted-block lift lobby, a tall switchgear hall in grey-green epoxy
## with its walkways lined in yellow, the breaker lineup along the west wall, ladder
## trays and ducts overhead, the transformer in its cage; the labs in sealed
## concrete; the gantry on its I-beam in the demonstration room, and the door and
## lift control booth on its raised floor, with the relay cabinets and the mimic
## board; the Custodian's charging bay, its dock and charger; and the ground floor's
## lobby as the crew left it. Called once at the end of Level 4's build(), before
## navigation bakes. The booth and the bay are laid out as they were before the
## floor was rebuilt (layout C1 v2), so their pieces are drawn where they were,
## under a node moved by the distance they moved (PlantFloor.BOOTH_SHIFT and the bay's).
##
## Nothing added on floor 10 collides: every prop is visual only, against a wall,
## overhead, or over a Greybox block whose collider stays (ArtDress.hide_block). The
## ground floor is Level 0's lobby (DressLevel0.ground), so its solid props (plants,
## water cooler, cabinets, the receptionist's chair, archive boxes) stand on g_geo
## as they do there, and navigation bakes around them; the rest is visual only. The strip
## along the booth's south wall stays clear for the gantry and whoever rides it.
## Papers on the walls are plant life, never hints.

# The lobby's and the hall's main parts (PlantFloor's rooms, 0.1 m in from their
# walls): where the lights must explain every dark corner.
static var LOBBY := PlantFloor.zone(PlantFloor.LOBBY, 3.6)
static var HALL := PlantFloor.zone(PlantFloor.HALL, 6.0)
static var DARK_CHECK := [LOBBY, HALL]
## The labs, in process order, and the small rooms off them and off the hall.
const LABS := ["design", "cut", "assembly", "test", "demo"]
const SIDE_ROOMS := ["materials", "scrap", "crib", "print", "model", "paint", "battery"]
const UTILITIES := ["men", "women", "kitchen", "lockers", "office"]

const STEEL := Color(0.5, 0.52, 0.53)
const CABINET := Color(0.62, 0.64, 0.6)  # ANSI 61 grey switchgear
const DARK := Color(0.12, 0.12, 0.13)
const CABLE := Color(0.1, 0.1, 0.11)
const CLIMB := Traversal.RUST  # what you can climb is this colour everywhere

# Level 4's own spots, from PlantFloor (level_4.gd has no class name: it reads Game
# at parse time).
const CTRL_DOOR_X := PlantFloor.CTRL_DOOR_AT.x
const BAY_DOOR_X := PlantFloor.BAY_DOOR_AT.x
const GANTRY_Z := PlantFloor.GANTRY_Z
const GANTRY_HIGH := PlantFloor.GANTRY_HIGH
const CUSTODIAN_HOME: Vector3 = PlantFloor.PLACES["custodian_home"][0]
const G_FRONT_AT := Vector3(0, 1.3, 6.95)


static func apply(level: LevelBase) -> void:
	var geo := level.geo
	var dress := ArtDress.dressing_root(level)
	var block := ArtPalette.surface("drywall", Color(0.95, 0.97, 0.92))
	var concrete := ArtPalette.surface("concrete", Color(1.05, 1.05, 1.0))
	var sealed := ArtPalette.surface("concrete", Color(0.86, 0.86, 0.84))  # the labs' sealed slab
	var tile := ArtPalette.surface("floor_tile", Color(0.85, 0.86, 0.84))
	var slab := ArtPalette.surface("concrete", Color(0.72, 0.72, 0.72))
	ArtDress.reskin(geo, [
		{"names": ["Floor_hall", "Floor_lobby_hall"], "mat": ArtPalette.surface("concrete", Color(0.72, 0.86, 0.8))},  # epoxy
		{"names": ["Floor_booth"], "mat": ArtPalette.surface("floor_tile", Color(0.95, 0.95, 1.0))},  # raised floor
		{"names": ["Floor_bay"], "mat": ArtPalette.surface("concrete", Color(0.8, 0.8, 0.8))},
		{"names": ["Floor_lobby", "Floor_hallway"] + UTILITIES.map(func(r): return "Floor_" + r), "mat": tile},
		{"names": ["Floor_"], "mat": sealed},
		{"names": ["Wall_bay", "Wall_battery"], "mat": ArtPalette.surface("concrete", Color(0.85, 0.85, 0.82))},
		{"names": ["Wall_hall", "Wall_lobby_hall"] + LABS.map(func(r): return "Wall_" + r) + ["Wall_hall_design", "Wall_cut_inner", "Wall_cut_assembly", "Wall_assembly_test"], "mat": concrete},
		{"names": ["Wall_"], "mat": block},
		{"names": ["Ceiling_hall", "Ceiling_bay"] + LABS.map(func(r): return "Ceiling_" + r), "mat": slab},
		{"names": ["Ceiling"], "mat": ArtPalette.surface("ceiling_tile")},
		{"names": ["ControlDesk"], "mat": ArtPalette.surface("laminate", Color(0.75, 0.75, 0.72))},
		{"names": ["DoorWedge"], "mat": ArtPalette.flat(Color(0.55, 0.4, 0.22), 0.8)},
	])
	_skirting(dress, ["lobby"] + LABS + SIDE_ROOMS + UTILITIES + ["booth", "bay"], 0.1, null)
	_skirting(dress, ["hall"], 0.12, ArtPalette.flat(Color(0.2, 0.22, 0.2), 0.7))
	_lobby(dress)
	_hall(level, dress)
	_switchgear(level, dress)
	_gantry(level, dress)
	_control_room(level, dress)
	_bay(level, dress)
	_ground(level)
	if level.get("custodian"):
		custodian(level.custodian)

	ArtDress.link_light_panels(level)
	ArtKit.dress_stairwells(level)
	ArtMood.polish_floor(level)
	ArtDress.explain_dark(level, DARK_CHECK, 3.6)


## The Greybox block named `node_name` nearest `near` (level space), or null.
static func _block(geo: Node3D, node_name: String, near: Vector3) -> StaticBody3D:
	var best: StaticBody3D = null
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with(node_name):
			if best == null or b.position.distance_to(near) < best.position.distance_to(near):
				best = b
	return best if best and best.position.distance_to(near) < 0.5 else null


static func _hide(geo: Node3D, node_name: String, near: Vector3) -> void:
	var b := _block(geo, node_name, near)
	if b:
		ArtDress.hide_block(b)


## A node under the dressing moved by `shift`: what's drawn under it with the old
## layout's numbers lands where its room is now.
static func _moved(dress: Node3D, node_name: String, shift: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = shift
	dress.add_child(n)
	return n


## Skirting along every wall of `rooms` (PlantFloor, built by GridShell), on the
## wall's face, stopping at each doorway's jambs.
static func _skirting(dress: Node3D, rooms: Array, height: float, mat: Material) -> void:
	if mat == null:
		mat = ArtPalette.flat(ArtPalette.OFFICE_TRIM, 0.6)
	for run in GridShell.runs(PlantFloor.cells(), PlantFloor.heights()):
		if not rooms.has(run.room):
			continue
		var face: float = run.line + run.side * (GridShell.T + 0.01)
		# Round a reflex corner it runs on to meet the next wall's skirting; at any
		# other corner it stops inside the wall across its end (an end face on that
		# wall's face would flicker).
		var lo: float = run.from - 0.02 if run.reflex[0] else run.from + GridShell.T / 2.0
		var hi: float = run.to + 0.02 if run.reflex[1] else run.to - GridShell.T / 2.0
		for seg in GridShell.segments(lo, hi, height, GridShell.gaps_for(PlantFloor.DOORWAYS, run, height)):
			if seg[2] > 0.0:
				continue  # a lintel
			var a: float = seg[0] + (0.005 if seg[0] > lo else 0.0)
			var b: float = seg[1] - (0.005 if seg[1] < hi else 0.0)
			if b - a < 0.05:
				continue
			var mid := (a + b) / 2.0
			if run.axis == "x":
				ArtDress.trim(dress, Vector3(mid, height / 2.0, face), Vector3(b - a, height, 0.02), mat)
			else:
				ArtDress.trim(dress, Vector3(face, height / 2.0, mid), Vector3(0.02, height, b - a), mat)


# --- Lift lobby ------------------------------------------------------------------

## The lift lobby: steel lift doors with their call buttons dark, a fire notice.
static func _lobby(dress: Node3D) -> void:
	# The lifts' doors (drawn where the old lobby had them, 10 m nearer the hall).
	var lifts := _moved(dress, "LobbyLifts", Vector3(0, 0, PlantFloor.LIFT_Z - 7.88))
	var m := ArtMesh.new()
	var frame := Color(0.62, 0.64, 0.66)
	var leaf := Color(0.55, 0.57, 0.6)
	for x in [-1.5, 1.5]:
		for side in [-1.0, 1.0]:
			m.box(Vector3(x + side * 0.33, 1.1, 7.855), Vector3(0.64, 2.18, 0.02), leaf, 0.0, ["-z"])
		m.box(Vector3(x, 1.1, 7.85), Vector3(0.008, 2.18, 0.03), Color(0.2, 0.2, 0.22))
		for side in [-1.0, 1.0]:
			m.box(Vector3(x + side * 0.72, 1.12, 7.84), Vector3(0.1, 2.3, 0.08), frame)
		m.box(Vector3(x, 2.3, 7.84), Vector3(1.54, 0.12, 0.08), frame)
		var px: float = x + signf(x) * 0.95
		m.box(Vector3(px, 1.1, 7.885), Vector3(0.12, 0.26, 0.02), frame)
		for y in [1.04, 1.16]:
			m.box(Vector3(px, y, 7.873), Vector3(0.04, 0.04, 0.01), Color(0.25, 0.25, 0.26))
	m.commit(lifts, "Lobby", true, 0.5, 0.4)
	# Through the way into the hall (the hallway, passages v3): a strip of yellow on the floor.
	var way := ArtMesh.new()
	way.box(Vector3(-8.0, 0.003, 7.0), Vector3(0.2, 0.004, 1.4), ArtPalette.SAFETY_YELLOW)
	way.commit(dress, "LobbyWay", true, 0.5, 0.4)
	ArtProps.fire_extinguisher(dress, Vector3(-3.5, 1.1, 4.11), 180)
	ArtProps.poster(dress, Vector3(-2.3, 1.55, 4.11), 180,
		"PLANT FLOOR\nHEARING PROTECTION\nBEYOND THIS POINT", Vector2(0.5, 0.4), Color(0.95, 0.85, 0.3), 22)


# --- Switchgear hall ----------------------------------------------------------------

## The hall: walkways painted on the epoxy, the transformer in its cage, ladder
## trays and a supply duct overhead, conduit runs on the walls, the maintenance
## bench, and the safety kit by the way in.
static func _hall(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var m := ArtMesh.new()
	var yellow := ArtPalette.SAFETY_YELLOW
	# Walkway lines (the hall is bottom-left now, passages v3): in from the hallway, up
	# the hall past the maintenance desk, and across to Design's door.
	for z in [5.9, 8.1]:
		m.box(Vector3(-16.15, 0.003, z), Vector3(4.1, 0.004, 0.08), yellow)
	for x in [-18.2, -15.8]:
		m.box(Vector3(x, 0.003, -2.05), Vector3(0.08, 0.004, 20.3), yellow)
	for z in [-12.2, -9.8]:
		m.box(Vector3(-14.95, 0.003, z), Vector3(1.7, 0.004, 0.08), yellow)
	# Hatched keep-out round the transformer, on its open (north) side.
	var tx := Vector3(PlantFloor.at("transformer").x, 0, PlantFloor.at("transformer").z)
	for sx in [-1.0, 1.0]:
		m.box(tx + Vector3(sx * 1.9, 0.003, -0.05), Vector3(0.1, 0.004, 3.7), yellow)
	m.box(tx + Vector3(0, 0.003, -1.9), Vector3(3.9, 0.004, 0.1), yellow)
	for k in 8:
		var stripe := Basis(Vector3.UP, deg_to_rad(45.0))
		m.oriented_box(tx + Vector3(-1.7 + k * 0.48, 0.003, -1.72), Vector3(0.08, 0.004, 0.36), Color(0.12, 0.12, 0.1), stripe)
	m.commit(dress, "HallFloor", false, 0.6)
	_transformer(level, dress, tx)
	# Ladder trays with their cables on the greybox trays' colliders.
	var trays := ArtMesh.new()
	var tray_x := PlantFloor.CABLE_TRAY_X
	var half := PlantFloor.CABLE_TRAY_LEN / 2.0
	for z in PlantFloor.CABLE_TRAY_Z:
		_hide(geo, "CableTray", Vector3(tray_x, 4.6, z))
		for side in [-0.28, 0.28]:
			trays.box(Vector3(tray_x, 4.62, z + side), Vector3(PlantFloor.CABLE_TRAY_LEN, 0.1, 0.03), STEEL)
		for k in int(PlantFloor.CABLE_TRAY_LEN / 0.5) - 1:
			trays.box(Vector3(tray_x - half + 0.5 + k * 0.5, 4.56, z), Vector3(0.03, 0.02, 0.56), STEEL)
		for c in 6:
			var cz: float = z - 0.2 + c * 0.08
			trays.rod(Vector3(tray_x - half + 0.5, 4.62, cz), Vector3(tray_x + half - 0.5, 4.62, cz), 0.03, CABLE if c % 3 else Color(0.45, 0.12, 0.08), 6)
		for x in [tray_x - 3.5, tray_x, tray_x + 3.5]:
			trays.box(Vector3(x, 5.32, z), Vector3(0.04, 1.36, 0.04), STEEL)  # hangers from the slab
	# The supply duct, galvanised, between the trays; and conduit along the walls.
	var galv := Color(0.62, 0.64, 0.66)
	var duct_z := (PlantFloor.CABLE_TRAY_Z[0] + PlantFloor.CABLE_TRAY_Z[1]) / 2.0
	trays.box(Vector3(tray_x, 5.45, duct_z), Vector3(PlantFloor.CABLE_TRAY_LEN + 0.5, 0.7, 1.0), galv)
	for k in 5:
		trays.box(Vector3(tray_x - 4.0 + k * 2.0, 5.45, duct_z), Vector3(0.05, 0.74, 1.04), galv.darkened(0.12))
	for x in [tray_x - 2.5, tray_x + 2.5]:
		trays.box(Vector3(x, 5.08, duct_z), Vector3(0.6, 0.04, 0.4), Color(0.25, 0.25, 0.27))  # supply grilles
	# Conduit along the hall's north wall and down its east wall.
	for y in [3.9, 4.05]:
		trays.rod(Vector3(-23.6, y, -13.88), Vector3(-14.4, y, -13.88), 0.025, galv, 6)
		trays.rod(Vector3(-14.12, y + 0.4, -9.6), Vector3(-14.12, y + 0.4, 17.6), 0.025, galv, 6)
	trays.commit(dress, "Overhead", true, 0.45, 0.5)
	# The maintenance bench: a steel workbench with a vice, a parts tray and a
	# pegboard along its back edge (the terminal's front stays clear).
	var desk_at := PlantFloor.at("maint_desk")
	var bench := _block(geo, "MaintDesk", desk_at)
	if bench:
		ArtDress.table_look(bench, ArtPalette.surface("metal", Color(0.8, 0.82, 0.8)), ArtPalette.flat(Color(0.25, 0.3, 0.28), 0.5, 0.5), 0.05)
	var kit := ArtMesh.new()
	var bz := desk_at.z
	var bx := desk_at.x
	kit.box(Vector3(bx - 1.0, 1.04, bz - 0.2), Vector3(0.14, 0.08, 0.1), Color(0.2, 0.35, 0.55))  # the vice
	kit.box(Vector3(bx - 1.0, 1.1, bz - 0.2), Vector3(0.2, 0.04, 0.06), Color(0.2, 0.35, 0.55))
	kit.box(Vector3(bx + 1.05, 1.03, bz - 0.2), Vector3(0.4, 0.06, 0.25), Color(0.65, 0.15, 0.1))  # parts tray
	for k in 5:
		kit.rod(Vector3(bx + 0.9 + k * 0.07, 1.06, bz - 0.2), Vector3(bx + 0.9 + k * 0.07, 1.09, bz - 0.2), 0.012, Color(0.7, 0.62, 0.35), 6, true)
	kit.box(Vector3(bx + 0.6, 1.45, bz - 0.38), Vector3(1.2, 0.7, 0.02), Color(0.45, 0.34, 0.22))  # the pegboard, beside the screen
	for k in 4:
		kit.box(Vector3(bx + 0.15 + k * 0.3, 1.42 + (k % 2) * 0.12, bz - 0.36), Vector3(0.04, 0.22, 0.02), Color(0.2, 0.2, 0.22))
	kit.commit(dress, "Bench", true, 0.5, 0.3)
	# Safety kit by the way in (the hallway's door, on the hall's east wall): an eyewash
	# station, hard hats on hooks, an extinguisher.
	var safe := ArtMesh.new()
	safe.box(Vector3(-14.14, 1.4, 4.6), Vector3(0.18, 0.6, 0.5), Color(0.2, 0.55, 0.3))
	safe.box(Vector3(-14.14, 1.78, 4.6), Vector3(0.2, 0.12, 0.5), Color(0.95, 0.95, 0.9))
	for k in 3:
		var hat := Vector3(-14.16, 1.7, 9.4 + k * 0.4)
		safe.box(hat + Vector3(0, 0.08, 0), Vector3(0.08, 0.02, 0.02), STEEL)
		safe.rod(hat + Vector3(-0.12, -0.02, 0), hat + Vector3(-0.12, 0.08, 0), 0.13, [ArtPalette.SAFETY_YELLOW, Color(0.95, 0.95, 0.92), ArtPalette.SAFETY_YELLOW][k], 10, true)
	safe.commit(dress, "SafetyKit", true, 0.5)
	ArtProps.fire_extinguisher(dress, Vector3(-14.11, 1.1, 3.6), 90)
	ArtProps.poster(dress, Vector3(-14.115, 1.6, 2.5), -90, "DANGER\nHIGH VOLTAGE\n\nAUTHORISED PERSONS ONLY", Vector2(0.45, 0.6), Color(0.95, 0.95, 0.92), 22)
	ArtProps.poster(dress, Vector3(-14.115, 2.2, -0.5), -90, "ARC FLASH HAZARD\n\nPPE REQUIRED\nCAT 2", Vector2(0.4, 0.5), Color(0.95, 0.6, 0.15), 22)


## The transformer: a dry-type unit, louvred, in a mesh cage on its keep-out, its
## cables up into a riser in the slab. Drawn facing north, into the hall (its
## facing is PlantFloor's, about the drawing's own -Z).
static func _transformer(level: LevelBase, dress: Node3D, place: Vector3) -> void:
	_hide(level.geo, "Transformer", place + Vector3(0, 1.2, 0))
	var holder := _moved(dress, "TransformerAt", place)
	holder.rotation_degrees.y = PlantFloor.yaw("transformer") - 180.0
	var at := Vector3.ZERO
	var m := ArtMesh.new()
	var green := Color(0.3, 0.38, 0.33)
	m.box(at + Vector3(0, 0.05, 0), Vector3(2.4, 0.1, 2.4), DARK)  # plinth
	m.box(at + Vector3(0, 1.05, 0), Vector3(2.0, 1.9, 1.6), green, 0.0, ["bottom"])
	for k in 9:
		for z in [-0.805, 0.805]:
			m.box(at + Vector3(0, 0.45 + k * 0.12, z), Vector3(1.6, 0.03, 0.01), green.darkened(0.3))
	for x in [-0.6, 0.0, 0.6]:
		m.rod(at + Vector3(x, 2.0, 0), at + Vector3(x, 2.3, 0), 0.06, Color(0.75, 0.72, 0.62), 8, true)  # bushings
		m.rod(at + Vector3(x, 2.3, 0), at + Vector3(x, 5.94, 0), 0.03, CABLE, 6)  # up into the riser
	# The cage: posts, a top rail and mesh panels (thin wires both ways).
	var cage := 1.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			m.box(at + Vector3(sx * cage, 1.2, sz * cage), Vector3(0.06, 2.4, 0.06), STEEL)
	for side in 4:
		var b := Basis(Vector3.UP, side * PI / 2)
		m.oriented_box(at + b * Vector3(0, 2.38, -cage), Vector3(cage * 2, 0.05, 0.05), STEEL, b)
		for k in 15:
			m.oriented_box(at + b * Vector3(-cage + 0.2 * k, 1.2, -cage), Vector3(0.008, 2.3, 0.008), STEEL.darkened(0.2), b)
		for k in 12:
			m.oriented_box(at + b * Vector3(0, 0.1 + 0.2 * k, -cage), Vector3(cage * 2, 0.008, 0.008), STEEL.darkened(0.2), b)
	m.commit(holder, "Transformer", true, 0.55, 0.35)


# --- Breaker lineup -------------------------------------------------------------------

## The main distribution: a lineup of grey cabinets behind the breakers, with
## vents, nameplates and a bus duct along the top; each breaker a moulded-case unit
## with its handle and a rating label. The lamps and labels stay the level's.
static func _switchgear(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var back := PlantFloor.at("panel_back")
	_hide(geo, "PanelBack", back)
	var m := ArtMesh.new()
	var x := PlantFloor.PANEL_X + 0.1
	m.box(Vector3(x, 1.6, back.z), Vector3(0.2, 3.2, 7.2), CABINET, 0.0, ["-x"])
	for k in 7:
		var z := back.z - 3.5 + k * 1.0 + 0.5
		m.box(Vector3(x + 0.105, 1.6, z - 0.5), Vector3(0.01, 3.1, 0.02), CABINET.darkened(0.25))  # cabinet seams
		for v in 4:
			m.box(Vector3(x + 0.105, 0.2 + v * 0.05, z), Vector3(0.01, 0.015, 0.6), CABINET.darkened(0.35))  # kick vents
	m.box(Vector3(x + 0.02, 3.35, back.z), Vector3(0.3, 0.25, 7.2), CABINET.darkened(0.1))  # bus duct
	m.box(Vector3(x + 0.15, 3.35, back.z), Vector3(0.02, 0.02, 7.2), CABINET.darkened(0.3))
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("Breaker"):
			ArtDress.hide_block(b)
			var at: Vector3 = b.position
			m.box(at + Vector3(-0.02, 0, 0), Vector3(0.2, 0.78, 0.76), Color(0.2, 0.2, 0.21))  # the moulded case
			m.box(at + Vector3(0.085, 0.0, 0), Vector3(0.02, 0.5, 0.6), Color(0.28, 0.28, 0.3))  # its face
			m.box(at + Vector3(0.11, 0.06, 0.24), Vector3(0.05, 0.16, 0.06), Color(0.08, 0.08, 0.08))  # the handle
			m.box(at + Vector3(0.096, 0.25, 0), Vector3(0.008, 0.16, 0.5), Color(0.92, 0.9, 0.82))  # the rating label
	m.commit(dress, "Switchgear", true, 0.5, 0.3)


# --- Gantry ----------------------------------------------------------------------------

## The gantry's rail as a steel I-beam with end stops and a festoon cable, and the
## carriage dressed: a diamond-plate deck with toe boards and hazard edges, its
## trolley and hanger, and the climbable mast in the climb colour.
static func _gantry(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var z := GANTRY_Z
	var rail := PlantFloor.GANTRY_RAIL
	var length := PlantFloor.GANTRY_RAIL_LEN
	_hide(geo, "GantryRail", rail)
	var m := ArtMesh.new()
	var beam := Color(0.75, 0.6, 0.15)
	m.box(Vector3(rail.x, 5.94, z), Vector3(length, 0.03, 0.3), beam)
	m.box(Vector3(rail.x, 5.76, z), Vector3(length, 0.03, 0.3), beam)
	m.box(Vector3(rail.x, 5.85, z), Vector3(length, 0.16, 0.03), beam)
	for x in [rail.x - length / 2 + 0.05, rail.x + length / 2 - 0.05]:
		m.box(Vector3(x, 5.85, z), Vector3(0.1, 0.25, 0.32), Color(0.75, 0.15, 0.1))  # end stops
	for k in int((length - 0.8) / 0.98):
		var cx := rail.x - length / 2 + 0.4 + k * 0.98
		m.rod(Vector3(cx, 5.74, z + 0.22), Vector3(cx + 0.49, 5.5, z + 0.22), 0.015, CABLE, 4)  # festoon loops
		m.rod(Vector3(cx + 0.49, 5.5, z + 0.22), Vector3(cx + 0.98, 5.74, z + 0.22), 0.015, CABLE, 4)
	m.commit(dress, "GantryRail", true, 0.5, 0.5)
	var gantry: Node3D = level.get("gantry")
	if gantry == null:
		return
	for c in gantry.get_children():
		if c is MeshInstance3D:
			c.visible = false
	var g := ArtMesh.new()
	var plate := Color(0.6, 0.62, 0.62)
	g.box(Vector3(0, -0.1, 0), Vector3(1.2, 0.2, 1.2), Color(0.3, 0.3, 0.32))
	g.box(Vector3(0, -0.005, 0), Vector3(1.18, 0.01, 1.18), plate)
	for i in 8:
		for j in 8:
			g.box(Vector3(-0.52 + i * 0.15, 0.002, -0.52 + j * 0.15), Vector3(0.06, 0.006, 0.015), plate.lightened(0.15), 45.0 if (i + j) % 2 else -45.0)
	for k in 10:  # hazard stripes on the deck's edge
		g.box(Vector3(-0.54 + k * 0.12, -0.1, 0.605), Vector3(0.06, 0.19, 0.01), ArtPalette.SAFETY_YELLOW if k % 2 else DARK)
	for side in [-1.0, 1.0]:  # toe boards and a rail on three sides (the mast side is open)
		g.box(Vector3(side * 0.59, 0.075, 0), Vector3(0.02, 0.15, 1.2), ArtPalette.SAFETY_YELLOW)
		g.box(Vector3(side * 0.59, 1.0, 0), Vector3(0.04, 0.04, 1.2), ArtPalette.SAFETY_YELLOW)
		g.box(Vector3(side * 0.59, 0.5, -0.58), Vector3(0.04, 1.0, 0.04), ArtPalette.SAFETY_YELLOW)
		g.box(Vector3(side * 0.59, 0.5, 0.58), Vector3(0.04, 1.0, 0.04), ArtPalette.SAFETY_YELLOW)
	g.box(Vector3(0, 0.075, -0.59), Vector3(1.2, 0.15, 0.02), ArtPalette.SAFETY_YELLOW)
	g.box(Vector3(0, 1.0, -0.59), Vector3(1.2, 0.04, 0.04), ArtPalette.SAFETY_YELLOW)
	# The hanger up to the trolley on the rail (it rides 5.6 above the floor).
	g.box(Vector3(-0.5, 3.0, -0.5), Vector3(0.14, 6.0, 0.14), STEEL)
	g.box(Vector3(-0.5, 0.6, -0.5), Vector3(0.3, 0.4, 0.2), Color(0.2, 0.22, 0.25))  # the pendant control box
	g.box(Vector3(-0.38, 0.65, -0.5), Vector3(0.02, 0.06, 0.06), Color(0.8, 0.15, 0.1))
	# The mast: a ladder down the open side, from the deck to the floor (it runs on
	# below the floor when the deck is down, out of sight).
	for side in [-0.2, 0.2]:
		g.box(Vector3(side, -GANTRY_HIGH / 2, 0.66), Vector3(0.05, GANTRY_HIGH, 0.05), CLIMB)
	for k in int(GANTRY_HIGH / 0.3):
		g.box(Vector3(0, -0.25 - k * 0.3, 0.66), Vector3(0.4, 0.03, 0.03), CLIMB)
	g.commit(gantry, "Look", true, 0.5, 0.5)


# --- Door and lift control --------------------------------------------------------------

## The control room on its raised floor: the console desk, relay cabinets for the
## lifts, the mimic board of the tower's doors and shafts, a phone, the chair.
static func _control_room(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var shift := PlantFloor.BOOTH_SHIFT
	var room := _moved(dress, "Booth", shift)
	var m := ArtMesh.new()
	# Raised floor: tile seams.
	for k in 13:
		m.box(Vector3(2.0 + k * 0.6 + 0.3, 0.002, -14), Vector3(0.008, 0.004, 7.9), Color(0.55, 0.56, 0.58))
		m.box(Vector3(6, 0.002, -18 + k * 0.6 + 0.3), Vector3(7.9, 0.004, 0.008), Color(0.55, 0.56, 0.58))
	# The console: a sloped panel of switches and lamps on the desk, behind the terminal.
	var slope := Basis(Vector3.RIGHT, deg_to_rad(-35.0))
	var panel := Vector3(6.0, 1.15, -16.9)
	m.oriented_box(panel, Vector3(2.9, 0.3, 0.06), Color(0.42, 0.44, 0.46), slope)
	for i in 14:
		for j in 2:
			var at := panel + slope * Vector3(-1.3 + i * 0.2, -0.05 + j * 0.1, -0.035)
			m.oriented_box(at, Vector3(0.05, 0.03, 0.02), [Color(0.7, 0.15, 0.1), Color(0.15, 0.5, 0.2), Color(0.85, 0.85, 0.8)][(i + j) % 3], slope)
	# The phone, a binder, a mug.
	m.box(Vector3(7.2, 1.04, -16.5), Vector3(0.22, 0.08, 0.2), Color(0.85, 0.82, 0.72))
	m.box(Vector3(7.2, 1.1, -16.52), Vector3(0.22, 0.04, 0.06), Color(0.85, 0.82, 0.72))
	m.rod(Vector3(4.6, 1.0, -16.4), Vector3(4.6, 1.1, -16.4), 0.04, Color(0.2, 0.35, 0.6), 10, true)
	# The mimic board on the west wall: the tower in outline, a lamp per door and lift.
	var wall := 2.11
	m.box(Vector3(wall, 1.9, -14.0), Vector3(0.03, 1.6, 3.6), Color(0.18, 0.22, 0.2))
	for floor_i in 6:
		var y := 1.25 + floor_i * 0.24
		m.box(Vector3(wall + 0.02, y, -14.0), Vector3(0.006, 0.01, 3.2), Color(0.8, 0.8, 0.75))
		for door in 7:
			m.box(Vector3(wall + 0.022, y + 0.09, -15.4 + door * 0.45), Vector3(0.006, 0.05, 0.05), Color(0.35, 0.12, 0.1))
	for shaft in 3:
		m.box(Vector3(wall + 0.02, 1.9, -12.7 + shaft * 0.25), Vector3(0.006, 1.45, 0.012), Color(0.8, 0.8, 0.75))
	m.commit(room, "ControlRoom", true, 0.45, 0.3)
	ArtProps.poster(room, Vector3(wall + 0.03, 2.9, -14.0), -90, "HALCYON TOWER  -  DOORS AND LIFTS", Vector2(2.4, 0.2), Color(0.18, 0.22, 0.2), 30)
	# The relay cabinets for the three lifts, on the greybox cabinets' colliders.
	var cab := ArtMesh.new()
	for z in [-16.5, -14.5, -12.5]:
		_hide(geo, "LiftController", shift + Vector3(9.5, 1.1, z))
		cab.box(Vector3(9.5, 1.1, z), Vector3(0.8, 2.2, 1.56), Color(0.45, 0.47, 0.5), 0.0, ["bottom"])
		for side in [-1.0, 1.0]:
			cab.box(Vector3(9.09, 1.15, z + side * 0.385), Vector3(0.02, 1.9, 0.74), Color(0.5, 0.52, 0.55))
			cab.box(Vector3(9.07, 1.15, z + side * 0.06), Vector3(0.03, 0.18, 0.03), DARK)  # handles
		for v in 6:
			cab.box(Vector3(9.075, 1.85 + v * 0.04, z), Vector3(0.006, 0.015, 1.3), Color(0.3, 0.32, 0.34))
		cab.box(Vector3(9.08, 1.55, z - 0.4), Vector3(0.004, 0.12, 0.3), Color(0.92, 0.9, 0.82))  # its nameplate
	cab.commit(room, "LiftCabinets", true, 0.5, 0.4)
	_hide(geo, "Corkboard", shift + Vector3(7.9, 1.6, -17.92))
	ArtProps.corkboard(room, Vector3(7.9, 1.6, -17.92), 0, Vector2(1.8, 1.0))
	ArtDress.visual_only(ArtProps.office_chair(room, Vector3(6.2, 0, -15.6), 0))  # pulled up to the controller's desk


# --- Charging bay -----------------------------------------------------------------------

## The Custodian's bay: a dock on a hazard-striped plate, the wall charger with its
## cables and gauges, a parts rack, a steel console for the bay's panel, and the
## night guard where it left him.
static func _bay(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	# Its back wall (the cradle, the charger) is the old bay's, moved whole.
	var shift := PlantFloor.BAY_BACK_SHIFT
	var back := _moved(dress, "BayBack", shift)
	_hide(geo, "Cradle", PlantFloor.at("cradle"))
	_hide(geo, "Charger", PlantFloor.at("charger"))
	var m := ArtMesh.new()
	var home := CUSTODIAN_HOME - shift
	# The dock plate, striped round, with contact rails where the base sits.
	m.box(Vector3(-5, 0.01, -16.6), Vector3(3.0, 0.02, 2.6), Color(0.3, 0.3, 0.32))
	for k in 14:
		m.box(Vector3(-6.4 + k * 0.2, 0.022, -15.35), Vector3(0.1, 0.004, 0.1), ArtPalette.SAFETY_YELLOW if k % 2 else DARK)
	for x in [-0.25, 0.25]:
		m.box(Vector3(home.x + x, 0.03, -17.0), Vector3(0.06, 0.03, 1.4), Color(0.75, 0.55, 0.25))  # copper
	# The cradle itself: two buffers at the back the base noses into.
	m.box(Vector3(-5, 0.2, -17.6), Vector3(2.4, 0.4, 0.4), Color(0.2, 0.2, 0.22))
	for x in [-0.8, 0.8]:
		m.box(Vector3(-5 + x, 0.3, -17.35), Vector3(0.3, 0.3, 0.12), DARK)
	# The charger on the back wall: a cabinet with a gauge and status lights, and the
	# fat cables down to the cradle.
	m.box(Vector3(-5, 1.6, -17.8), Vector3(1.6, 2.4, 0.3), Color(0.36, 0.38, 0.42))
	m.box(Vector3(-5, 2.3, -17.64), Vector3(1.2, 0.5, 0.02), Color(0.15, 0.17, 0.2))
	m.rod(Vector3(-5.3, 2.3, -17.63), Vector3(-5.3, 2.3, -17.62), 0.14, Color(0.9, 0.9, 0.85), 16, true)  # a gauge
	m.box(Vector3(-5.3, 2.33, -17.615), Vector3(0.01, 0.1, 0.004), DARK)
	for k in 3:
		m.box(Vector3(-4.9 + k * 0.15, 2.3, -17.625), Vector3(0.06, 0.06, 0.01), [Color(0.2, 0.6, 0.3), Color(0.85, 0.6, 0.1), Color(0.7, 0.15, 0.1)][k])
	m.box(Vector3(-5, 1.2, -17.64), Vector3(0.8, 0.04, 0.02), ArtPalette.SAFETY_YELLOW)
	for x in [-0.45, 0.45]:
		m.rod(Vector3(-5 + x, 0.8, -17.66), Vector3(-5 + x * 0.8, 0.35, -17.45), 0.045, CABLE, 6)
	m.commit(back, "Bay", true, 0.55, 0.35)
	# A parts rack against the wall by the test cell, with spare arm segments and drums.
	var r := ArtMesh.new()
	var rack := Vector3(25.6, 0, -19.0)
	for y in [0.3, 0.9, 1.5]:
		r.box(rack + Vector3(0, y, 0), Vector3(0.6, 0.04, 2.0), STEEL)
	for sz in [-0.95, 0.95]:
		for sx in [-0.27, 0.27]:
			r.box(rack + Vector3(sx, 0.9, sz), Vector3(0.04, 1.8, 0.04), STEEL)
	r.box(rack + Vector3(0, 0.37, -0.4), Vector3(0.2, 0.1, 1.0), Color(0.78, 0.6, 0.16))  # a spare arm segment
	for k in 3:
		r.rod(rack + Vector3(0, 0.92, -0.6 + k * 0.5), rack + Vector3(0, 1.28, -0.6 + k * 0.5), 0.17, Color(0.25, 0.32, 0.45), 10, true)
	# Drag marks on the floor from the roll-up door to the dock.
	var from := Vector3(PlantFloor.BAY_DOOR_AT.x, 0.003, PlantFloor.BAY_DOOR_AT.z - 1.0)
	var to := Vector3(CUSTODIAN_HOME.x, 0.003, CUSTODIAN_HOME.z + 1.4)
	var yaw := rad_to_deg(atan2(to.x - from.x, to.z - from.z))
	for k in 12:
		var at := from.lerp(to, k / 11.0) + Vector3((k % 2) * 0.4 - 0.2, 0, 0)
		r.box(at, Vector3(0.08, 0.004, 0.5), Color(0.15, 0.14, 0.13), yaw + (k % 3 - 1) * 6.0)
	r.commit(dress, "BayRack", true, 0.55, 0.35)
	var desk := _block(geo, "BayDesk", PlantFloor.at("bay_desk"))
	if desk:
		ArtDress.table_look(desk, ArtPalette.surface("metal", Color(0.75, 0.77, 0.78)), ArtPalette.flat(Color(0.22, 0.22, 0.24), 0.5, 0.5), 0.05)
	ArtProps.poster(dress, Vector3(16.115, 1.7, -17.6), 90, "CUSTODIAN UNIT C-10\nCHARGE CYCLE 6 H\n\nKEEP CLEAR OF\nDOCK WHILE ARMED", Vector2(0.5, 0.55), Color(0.95, 0.95, 0.92), 20)
	_night_guard(level, back)


## The night guard it took on Tuesday, on his back behind the cradle (drawn under
## the bay's back wall's node, at the old bay's numbers).
static func _night_guard(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	_hide(geo, "NightGuardHead", PlantFloor.at("night_guard_head"))
	_hide(geo, "NightGuard", PlantFloor.at("night_guard"))
	var holder := Node3D.new()
	holder.name = "NightGuard"
	holder.position = Vector3(-8.6, 0, -16.45)
	# Flat on his back, head toward the door (the rig lies head to its +Z), as the greybox lay.
	dress.add_child(holder)
	var rig := CharacterRig.build(holder, CharacterLooks.night_guard())
	rig.play("dead")
	for i in 30:
		rig.animate(1.0 / 30.0)
	rig.set_process(false)
	# His torch where it rolled, still on.
	var torch := ArtMesh.new()
	torch.rod(Vector3(-7.6, 0.04, -15.5), Vector3(-7.35, 0.04, -15.62), 0.03, DARK, 8, true)
	torch.commit(dress, "Torch", true, 0.4, 0.4)
	var beam := SpotLight3D.new()
	beam.name = "TorchBeam"
	beam.position = Vector3(-7.35, 0.05, -15.62)
	beam.light_energy = 1.2
	beam.spot_range = 4.0
	beam.spot_angle = 22.0
	beam.light_color = Color(1.0, 0.92, 0.75)
	dress.add_child(beam)
	beam.look_at(beam.global_position + Vector3(0.9, 0.05, -0.45))


# --- Ground floor ----------------------------------------------------------------------

## The ground floor rebuilt in this wing: Level 0's rooms, dressed as Level 0
## dresses them (DressLevel0.ground), with the night grille dark behind the glass.
static func _ground(level: LevelBase) -> void:
	var g: Node3D = level.get("g_geo")
	if g == null:
		return
	var dress := Node3D.new()
	dress.name = "GroundDressing"
	dress.transform = g.transform
	ArtDress.dressing_root(level).add_child(dress)
	DressLevel0.ground(g, dress, {"cans": false, "hurried": level.get("rourke_was_here") == true})
	ArtDress.visual_only(dress)  # its odds and ends are for looking at, as the rest of this wing's dressing
	ArtDress.reskin(g, [
		{"names": ["NightGrille"], "mat": ArtPalette.flat(Color(0.14, 0.14, 0.15), 0.4, 0.7)},
		{"names": ["LiftDoors"], "mat": ArtPalette.surface("metal")},
	])
	var m := ArtMesh.new()
	var grille := G_FRONT_AT + Vector3(0, 0, 0.22)
	for k in 17:
		m.box(grille + Vector3(-1.6 + k * 0.2, 0, 0), Vector3(0.02, 2.65, 0.02), Color(0.35, 0.35, 0.36))
	m.commit(g, "GrilleSlats", false, 0.4, 0.7)


# --- The Custodian ------------------------------------------------------------------------

## The Custodian's look: a tracked base, a scuffed safety-yellow body with service
## panels, a grille and a warning stripe, a sensor head with its visor, and
## hydraulic arms with claws. Drawn in its greybox's place, the same size, so its
## wounds and its arms' poses land where they did.
static func custodian(robot: Node3D) -> void:
	var body: Node3D = robot.get("_body")
	if body == null:
		return
	var lamp: MeshInstance3D = robot.get("_lamp")
	for c in body.get_children():
		if c is MeshInstance3D and c != lamp:
			c.visible = false
	var paint := Color(0.78, 0.6, 0.16)
	var steel := Color(0.3, 0.31, 0.33)
	var m := ArtMesh.new()
	# The tracked base.
	m.box(Vector3(0, 0.25, 0), Vector3(0.7, 0.26, 0.8), steel)
	for side in [-1.0, 1.0]:
		m.box(Vector3(side * 0.43, 0.2, 0), Vector3(0.16, 0.28, 0.9), DARK)
		for k in 9:
			m.box(Vector3(side * 0.43, 0.06, -0.4 + k * 0.1), Vector3(0.17, 0.03, 0.04), Color(0.2, 0.2, 0.2))
		for z in [-0.36, 0.36]:
			m.rod(Vector3(side * 0.35, 0.2, z), Vector3(side * 0.52, 0.2, z), 0.12, steel.lightened(0.1), 10, true)
	# The body: chamfered edges, side service panels, a front grille and a stripe.
	m.box(Vector3(0, 1.1, 0), Vector3(0.85, 1.4, 0.7), paint)
	for sx in [-1.0, 1.0]:
		m.box(Vector3(sx * 0.4, 1.1, -0.33), Vector3(0.06, 1.4, 0.06), paint.darkened(0.2))
		m.box(Vector3(sx * 0.426, 1.1, 0.05), Vector3(0.01, 0.9, 0.45), paint.darkened(0.12))  # service panel
		for b in 4:
			m.box(Vector3(sx * 0.432, 0.7 + (b / 2) * 0.8, -0.15 + (b % 2) * 0.4), Vector3(0.01, 0.03, 0.03), steel)
	m.box(Vector3(0, 0.75, -0.352), Vector3(0.6, 0.3, 0.01), DARK)
	for k in 6:
		m.box(Vector3(0, 0.63 + k * 0.045, -0.358), Vector3(0.58, 0.012, 0.006), steel)
	for k in 8:
		m.box(Vector3(-0.375 + k * 0.107, 1.68, -0.354), Vector3(0.054, 0.08, 0.006), DARK if k % 2 else ArtPalette.SAFETY_YELLOW.darkened(0.05))
	m.box(Vector3(0, 1.82, 0), Vector3(0.6, 0.06, 0.5), steel)  # the neck ring
	# The sensor head: a housing, the visor slot (the lamp shines through it), antennae.
	m.box(Vector3(0, 1.97, -0.05), Vector3(0.5, 0.26, 0.45), steel)
	m.box(Vector3(0, 1.97, -0.28), Vector3(0.42, 0.11, 0.02), Color(0.05, 0.05, 0.05))
	m.rod(Vector3(0.18, 2.1, 0.1), Vector3(0.2, 2.35, 0.12), 0.01, DARK, 4)
	m.rod(Vector3(0.2, 2.35, 0.12), Vector3(0.2, 2.36, 0.12), 0.02, Color(0.8, 0.15, 0.1), 6, true)
	# The shoulders the arms hang from.
	for sx in [-1.0, 1.0]:
		m.rod(Vector3(sx * 0.42, 1.6, 0), Vector3(sx * 0.56, 1.6, 0), 0.11, steel, 10, true)
	m.commit(body, "Shell", true, 0.55, 0.3)
	if lamp:
		lamp.position = Vector3(0, 1.97, -0.295)
		lamp.scale = Vector3(0.36, 0.05, 0.02)
		lamp.material_override = ArtPalette.glow(Color(1.0, 0.55, 0.1), 3.0)
	for side in ["ArmL", "ArmR"]:
		var pivot := body.get_node_or_null(side) as Node3D
		if pivot == null:
			continue
		for c in pivot.get_children():
			if c is MeshInstance3D:
				c.visible = false
		var a := ArtMesh.new()
		a.rod(Vector3(0, 0, 0), Vector3(0, -0.55, 0), 0.07, steel, 8)  # upper arm
		a.rod(Vector3(0, -0.12, 0.06), Vector3(0, -0.5, 0.06), 0.025, Color(0.75, 0.76, 0.78), 6)  # its ram
		a.rod(Vector3(0, -0.55, 0), Vector3(0, -0.57, 0), 0.09, DARK, 10, true)  # the elbow
		a.rod(Vector3(0, -0.57, 0), Vector3(0, -0.95, 0), 0.06, paint.darkened(0.1), 8)
		for k in [-1.0, 1.0]:  # the claw's two fingers
			a.rod(Vector3(0, -0.95, 0), Vector3(k * 0.08, -1.05, -0.04), 0.025, DARK, 6)
			a.rod(Vector3(k * 0.08, -1.05, -0.04), Vector3(k * 0.04, -1.12, -0.08), 0.02, DARK, 6)
		a.commit(pivot, "Arm", true, 0.5, 0.4)
