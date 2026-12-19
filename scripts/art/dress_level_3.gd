class_name DressLevel3
extends RefCounted

## The top of a reading-room chair's seat, where its Seat goes.
const WOOD_SEAT := 0.46
## Furnishing for Level 3, floor 18: the Records Archive at night. Lino and painted
## block in the lobby and halls, a carpeted reading room with oak panelling, the
## stacks in grey-green enamel shelving, compact rolling shelving in the side rooms,
## an industrial shredding room, the microfiche room with its dead tube, and
## Mercer's off-grid room. Called once at the end of Level 3's build(), before
## navigation bakes.
##
## Nothing added here collides. The Shredder walks a navmesh baked from the level's
## colliders and grabs only what nothing solid stands in front of, and the stacks'
## tops and ends are a route; so every prop is visual only and stands against a wall
## or inside a Greybox block that's already there (ArtDress.hide_block keeps that
## block's collider). Big pieces are built as one mesh each (ArtMesh): the five
## stack units, with all their boxes, are five draws instead of eight hundred.
## Papers on the walls are ordinary archive life, never hints.

## Each room's material zone, from ArchiveFloor's rooms: a hand's width inside its walls.
const F := preload("res://scripts/world/archive_floor.gd")
static var LOBBY := F.zone(F.LOBBY, 3.5)
static var READING := F.zone(F.READING, 3.5)
static var STACKS := F.zone(F.STACKS, 6.0)
static var HALL_W := F.zone(F.HALL_W, 3.5)
static var HALL_E := F.zone(F.HALL_E, 3.5)
static var NORTH := F.zone(F.NORTH, 3.5)
static var SHRED := F.zone(F.SHRED, 3.9)
static var WORKROOM := F.zone(F.STAFF_ROOMS["workroom"][0], 3.5)
static var ARCHIVIST := F.zone(F.STAFF_ROOMS["archivist"][0], 3.5)
static var FICHE := F.zone(F.FICHE, 3.5)
static var SUPPLY := F.zone(F.SUPPLY, 3.5)
## The three big side rooms and the safe rooms that can be behind them (all of
## them: which one is real changes with the run).
static var SIDE := ["VAULT C", "MAP ROOM", "COLD STORE"].map(func(r): return F.zone(F.side_room(r), 3.5))
static var SAFE := ["VAULT C", "MAP ROOM", "COLD STORE"].map(func(r): return F.zone(F.safe_room(r), 3.5))
static var SAFE_HIGH := ["VAULT C", "MAP ROOM", "COLD STORE"].map(func(r): return F.zone(F.safe_room(r), F.SAFE_ROOM_SIZE.y + 0.5))
## Mercer's room, in walnut and brass (concept B, "Walnut and Brass Mogul").
const WALNUT := Color(0.3, 0.17, 0.1)
const BRASS := Color(0.79, 0.64, 0.29)
const OXBLOOD := Color(0.42, 0.14, 0.11)
static var WALNUT_WOOD := ArtPalette.surface("laminate", Color(0.78, 0.66, 0.58))
static var WALNUT_DARK := ArtPalette.surface("laminate", Color(0.55, 0.46, 0.4))
static var OLIVE_CARPET := ArtPalette.surface("carpet", Color(1.1, 1.08, 0.58))
## Every room and corridor, for ArtDress.explain_dark.
static var DARK_CHECK := [LOBBY, READING, STACKS, HALL_W, HALL_E, NORTH, SHRED, FICHE, SUPPLY, SIDE[0], SIDE[1], SIDE[2]]

## The archive's enamel and cardboard.
const ENAMEL := Color(0.4, 0.44, 0.41)  # grey-green steel shelving
const DECK := Color(0.52, 0.55, 0.51)
const SPINE := Color(0.24, 0.26, 0.25)
const CLIMB := Color(0.45, 0.3, 0.22)  # Traversal.RUST: what you can climb is this colour everywhere
const BOX_TONES: Array[Color] = [Color(0.68, 0.55, 0.38), Color(0.75, 0.64, 0.46), Color(0.86, 0.84, 0.78), Color(0.6, 0.58, 0.55), Color(0.71, 0.6, 0.43)]
const HOLE := Color(0.1, 0.08, 0.07)
const CARD := Color(0.93, 0.91, 0.85)
const OAK := Color(1.0, 0.82, 0.62)  # laminate tint


static func apply(level: LevelBase) -> void:
	var geo := level.geo
	var dress := ArtDress.dressing_root(level)
	var lino := ArtPalette.surface("floor_tile", Color(0.86, 0.9, 0.86))
	var block := ArtPalette.surface("drywall", Color(0.93, 1.0, 0.98))
	var concrete := ArtPalette.surface("concrete", Color(1.1, 1.1, 1.06))
	var steel := ArtPalette.flat(Color(0.5, 0.52, 0.53), 0.45, 0.6)
	ArtDress.reskin(geo, [
		{"names": ["RecordsDesk", "CardCatalogue"], "mat": ArtPalette.surface("laminate", OAK)},
		{"names": ["Table"], "mat": ArtPalette.surface("laminate", OAK)},
		{"names": ["ReturnsCart", "CartPost", "Rail", "SlipSpike"], "mat": steel},
		{"names": ["DoorWedge"], "mat": ArtPalette.flat(Color(0.55, 0.4, 0.22), 0.8)},
		{"names": ["Floor"], "zone": READING, "mat": ArtPalette.surface("carpet", Color(1.1, 1.0, 0.78))},
		{"names": ["Floor"], "zone": FICHE, "mat": ArtPalette.surface("carpet", Color(0.95, 0.95, 1.05))},
		{"names": ["Floor"], "zone": WORKROOM, "mat": ArtPalette.surface("carpet", Color(0.9, 0.95, 1.0))},
		{"names": ["Floor"], "zone": ARCHIVIST, "mat": ArtPalette.surface("carpet", Color(1.05, 0.92, 0.85))},
		{"names": ["Floor"], "zone": STACKS, "mat": ArtPalette.surface("concrete", Color(1.2, 1.2, 1.16))},
		{"names": ["Ceiling"], "zone": STACKS, "mat": ArtPalette.surface("concrete", Color(0.8, 0.8, 0.8))},
		{"names": ["Wall_"], "zone": STACKS, "mat": ArtPalette.surface("drywall", Color(0.82, 0.88, 0.9))},
		{"names": ["Floor", "Wall_"], "zone": SHRED, "mat": concrete},
		{"names": ["Floor"], "zone": SIDE[0], "mat": concrete},
		{"names": ["Floor"], "zone": SIDE[1], "mat": concrete},
		{"names": ["Floor"], "zone": SIDE[2], "mat": concrete},
		{"names": ["Floor"], "zone": SUPPLY, "mat": concrete},
		# Mercer's room (the foot of his private stair, Augustine's pick B 12-19): olive
		# carpet, a walnut ceiling; the walls are panelled by _mercer_style.
		{"names": ["Floor"], "zone": SAFE[0], "mat": OLIVE_CARPET},
		{"names": ["Floor"], "zone": SAFE[1], "mat": OLIVE_CARPET},
		{"names": ["Floor"], "zone": SAFE[2], "mat": OLIVE_CARPET},
		{"names": ["Ceiling"], "zone": SAFE_HIGH[0], "mat": WALNUT_DARK},
		{"names": ["Ceiling"], "zone": SAFE_HIGH[1], "mat": WALNUT_DARK},
		{"names": ["Ceiling"], "zone": SAFE_HIGH[2], "mat": WALNUT_DARK},
		{"names": ["Floor"], "mat": lino},
		{"names": ["Wall_"], "mat": block},
		{"names": ["Ceiling"], "mat": ArtPalette.surface("ceiling_tile")},
	])
	var legs := ArtPalette.flat(Color(0.22, 0.2, 0.18), 0.6, 0.3)
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("TableLeg"):
			for mi in b.get_children():
				if mi is MeshInstance3D:
					mi.material_override = legs

	_lobby(level, dress)
	_reading_room(level, dress)
	_stacks(level, dress)
	_halls(dress)
	_side_rooms(level, dress)
	_supply(level, dress)
	_shredding_room(level, dress)
	_microfiche(level, dress)
	_safe_room(level, dress)
	_furniture(level, dress)
	_staff_rooms(level, dress)
	_vents(dress)

	ArtDress.link_light_panels(level)
	ArtKit.dress_stairwells(level)
	ArtMood.polish_floor(level)
	ArtDress.explain_dark(level, DARK_CHECK, 3.6)


## The air (ArchiveVents): a ribbon tied beside every vent the supply comes up
## through. It flutters while the fan runs: the only sign there's a way under there.
static func _vents(dress: Node3D) -> void:
	for o in ArchiveVents.OPENINGS:
		var spot: Vector2 = o[1]
		var out: Vector2 = o[3]
		# On the side away from where you climb out, so it's never underfoot.
		var away := (spot - out).normalized()
		var side := Vector2(away.y, -away.x)
		var p := spot + side * (ArchiveVents.INNER.x / 2.0 + 0.03) + away * 0.3
		VentRibbon.make(dress, Vector3(p.x, 0.0, p.y), spot.x * 40.0)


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


# --- Lift lobby ------------------------------------------------------------------

## The lift lobby: the dead lifts taped off, a bench, a clock and the fire notice.
static func _lobby(level: LevelBase, dress: Node3D) -> void:
	ArtDress.skirting(dress, F.mid(F.LOBBY), F.box_size(F.LOBBY, F.ROOM_H), level.call("lobby_gaps") if level.has_method("lobby_gaps") else F.gaps("lobby"))
	var m := ArtMesh.new()
	var frame := Color(0.62, 0.64, 0.66)
	var leaf := Color(0.55, 0.57, 0.6)
	var wz := F.south(F.LOBBY) - 0.1  # the south wall's face
	for x in F.dead_lifts(level.world != null):
		# Brushed-steel doors in a frame, taped across: out of service (the memo).
		for side in [-1.0, 1.0]:
			m.box(Vector3(x + side * 0.33, 1.1, wz - 0.045), Vector3(0.64, 2.18, 0.02), leaf, 0.0, ["-z"])
		m.box(Vector3(x, 1.1, wz - 0.05), Vector3(0.008, 2.18, 0.03), Color(0.2, 0.2, 0.22))  # the seam
		for side in [-1.0, 1.0]:
			m.box(Vector3(x + side * 0.72, 1.12, wz - 0.06), Vector3(0.1, 2.3, 0.08), frame)
		m.box(Vector3(x, 2.3, wz - 0.06), Vector3(1.54, 0.12, 0.08), frame)
		for tilt in [-24.0, 24.0]:
			var tape := Basis(Vector3.FORWARD, deg_to_rad(tilt))
			m.plate(Vector3(x, 1.25, wz - 0.07), tape * Vector3(-0.62, 0, 0), tape * Vector3(0, 0.035, 0), ArtPalette.SAFETY_YELLOW)
		# The call buttons, dark: the lifts have no power.
		var px: float = x + (0.95 if x >= 0.0 else -0.95)
		m.box(Vector3(px, 1.1, wz - 0.015), Vector3(0.12, 0.26, 0.02), frame)
		for y in [1.04, 1.16]:
			m.box(Vector3(px, y, wz - 0.027), Vector3(0.04, 0.04, 0.01), Color(0.25, 0.25, 0.26))
	# A bench either side of the way in, under the archive's name.
	for x in [-2.4, 2.4]:
		m.box(Vector3(x, 0.44, 4.45), Vector3(1.4, 0.05, 0.42), Color(0.55, 0.4, 0.26))
		for sx in [-0.6, 0.6]:
			m.box(Vector3(x + sx, 0.21, 4.45), Vector3(0.05, 0.42, 0.36), Color(0.22, 0.22, 0.23))
	m.commit(dress, "Lobby", true, 0.5, 0.4)
	_clock(dress, Vector3(-2.4, 2.05, 4.13), 180, 7.4)
	ArtProps.fire_extinguisher(dress, Vector3(3.5, 1.1, 4.11), 180)
	ArtProps.poster(dress, Vector3(2.4, 1.55, 4.11), 180,
		"IN CASE OF FIRE\nDO NOT USE ELEVATOR\n\nUSE STAIRS", Vector2(0.5, 0.4), Color(0.93, 0.92, 0.86), 22)
	ArtDress.visual_only(ArtProps.potted_plant(dress, Vector3(-7.45, 0, 5.4)))
	ArtDress.visual_only(ArtProps.potted_plant(dress, Vector3(7.45, 0, 5.4)))
	# Framed prints either side of the stair doors.
	var lw := F.west(F.LOBBY) + 0.1
	var le := F.east(F.LOBBY) - 0.1
	_prints(dress, "LobbyPrints", [Vector3(lw, 1.75, 6.2), Vector3(lw, 1.75, 13.8)], Vector3.RIGHT)
	_prints(dress, "LobbyPrints", [Vector3(le, 1.75, 6.2), Vector3(le, 1.75, 13.8)], Vector3.LEFT)


## A wall clock with its back on the wall at `pos` (its bottom edge), face out,
## its hands at `hour` (all the clocks on the floor agree).
static func _clock(dress: Node3D, pos: Vector3, facing_deg: float, hour: float) -> void:
	var clock := ArtProps.model(dress, "wall_clock", pos, facing_deg, Vector3.ONE, false)
	var m := ArtMesh.new()
	var c := Vector3(0, 0.16, -0.03)
	var ink := Color(0.08, 0.08, 0.08)
	for k in 12:
		var a := TAU * k / 12.0
		var at := c + Vector3(sin(a), cos(a), 0) * 0.118
		m.plate(at, Vector3(-cos(a), sin(a), 0) * 0.004, Vector3(sin(a), cos(a), 0) * (0.012 if k % 3 == 0 else 0.007), ink)
	for hand in [[hour / 12.0, 0.07, 0.007], [fmod(hour, 1.0), 0.105, 0.005]]:
		var a: float = TAU * hand[0]
		var dir := Vector3(sin(a), cos(a), 0)
		m.plate(c + dir * hand[1] * 0.4 + Vector3(0, 0, -0.002), Vector3(-cos(a), sin(a), 0) * hand[2], dir * hand[1] * 0.6, ink)
	m.commit(clock, "Hands")


# --- Reading room and records desk -------------------------------------------------

static func _reading_room(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var gaps := F.gaps("reading")
	# Oak panelling to dado height, and a rail along its top.
	var oak := ArtPalette.surface("laminate", Color(0.85, 0.68, 0.5))
	var rc := F.mid(F.READING)
	ArtDress.skirting(dress, rc, F.box_size(F.READING, F.ROOM_H), gaps, 0.9, oak)
	ArtDress.skirting(dress, rc + Vector3(0, 0.88, 0), F.box_size(F.READING, F.ROOM_H) - Vector3(0.04, 0, 0.04), gaps, 0.05, ArtPalette.flat(Color(0.35, 0.25, 0.16), 0.6))  # proud of the panelling, not sunk in the wall
	var m := ArtMesh.new()
	var wood := Color(0.5, 0.36, 0.22)
	var dark_wood := Color(0.32, 0.22, 0.14)
	# The records desk: a counter with a lip, a kick plate and slats on its public face.
	m.box(Vector3(0, 1.015, 1.6), Vector3(4.08, 0.03, 0.88), dark_wood)
	m.box(Vector3(0, 0.05, 1.205), Vector3(4.0, 0.1, 0.02), Color(0.15, 0.13, 0.12))
	for k in 20:
		m.box(Vector3(-1.9 + k * 0.2, 0.55, 1.195), Vector3(0.012, 0.88, 0.012), dark_wood)
	# Card catalogue: a hundred little drawers, each with a brass pull and a card frame.
	var brass := Color(0.72, 0.58, 0.3)
	var cat := F.at("card_catalogue")
	for row in 9:
		for col in 12:
			var y := 0.12 + row * 0.14
			var z := cat.z - 1.8 + 0.15 + col * 0.3
			m.box(Vector3(cat.x + 0.403, y + 0.06, z), Vector3(0.006, 0.124, 0.29), Color(0.42, 0.29, 0.17), 0.0, ["-x"])
			m.box(Vector3(cat.x + 0.41, y + 0.085, z), Vector3(0.004, 0.035, 0.08), CARD, 0.0, ["-x"])
			m.box(Vector3(cat.x + 0.413, y + 0.04, z), Vector3(0.012, 0.018, 0.05), brass, 0.0, ["-x"])
	m.box(Vector3(cat.x - 0.01, 1.415, cat.z), Vector3(0.87, 0.03, 3.66), dark_wood)  # back clear of the wall
	m.box(Vector3(cat.x - 0.015, 0.03, cat.z), Vector3(0.85, 0.06, 3.62), Color(0.15, 0.13, 0.12))
	# The returns cart: a handle, castors under its lower shelf.
	var cart := F.at("returns_cart")
	for z in [-1.25, 1.25]:
		for x in [-0.3, 0.3]:
			m.rod(Vector3(cart.x + x, 0.0, cart.z + z), Vector3(cart.x + x, 0.08, cart.z + z), 0.04, Color(0.12, 0.12, 0.12), 6, true)
	m.rod(Vector3(cart.x + 0.32, 0.95, cart.z - 1.3), Vector3(cart.x + 0.32, 0.95, cart.z + 1.3), 0.015, Color(0.15, 0.15, 0.16))
	m.commit(dress, "ReadingRoom", true, 0.6)
	# Chairs round the reading tables and a lamp on each, off after hours.
	for t in F.READING_TABLES:
		var tx: float = t.x
		var tz: float = t.z
		for dx in [-0.7, 0.7]:
			ArtProps.sittable(ArtProps.model(dress, "wood_chair", Vector3(tx + dx, 0, tz - 0.85), 180), WOOD_SEAT)
			ArtProps.sittable(ArtProps.model(dress, "wood_chair", Vector3(tx + dx, 0, tz + 0.85), 0), WOOD_SEAT)
		ArtProps.model(dress, "desk_lamp", Vector3(tx - 0.8, 0.75, tz - 0.25), 30.0, Vector3.ONE, false)
		ArtProps.model(dress, "desk_lamp", Vector3(tx + 0.8, 0.75, tz + 0.25), 210.0, Vector3.ONE, false)
	# Behind the desk: the clerk's chair, a lamp and an in-tray.
	ArtDress.visual_only(ArtProps.office_chair(dress, Vector3(-0.6, 0, 2.55), 0))
	ArtProps.model(dress, "desk_lamp", Vector3(-1.5, 1.03, 1.35), 200.0, Vector3.ONE, false)
	_clock(dress, Vector3(3.2, 2.45, 3.89), 0, 7.4)
	ArtProps.poster(dress, Vector3(-3.2, 1.6, 3.89), 0, "QUIET PLEASE\n\nThe reading room is\nfor study.", Vector2(0.45, 0.5))
	var wx := F.west(F.READING) + 0.11
	var ex := F.east(F.READING) - 0.11
	ArtProps.poster(dress, Vector3(wx, 1.6, -7.0), -90,
		"READING ROOM\n\nNo food or drink.\nPencils only.\nReturn all boxes\nto the desk.", Vector2(0.45, 0.6))
	ArtProps.fire_extinguisher(dress, Vector3(ex, 1.1, -8.0), 90)
	# Framed prints above the panelling: the tower going up, the reading room in its day.
	var sz := F.south(F.READING) - 0.1
	_prints(dress, "ReadingPrints", [Vector3(-13.0, 1.75, sz), Vector3(-7.0, 1.75, sz), Vector3(7.0, 1.75, sz), Vector3(13.0, 1.75, sz)], Vector3.FORWARD)
	_prints(dress, "ReadingPrints", [Vector3(ex + 0.11 - 0.1, 1.75, -1.9)], Vector3.LEFT)
	_prints(dress, "ReadingPrints", [Vector3(wx - 0.11 + 0.1, 1.75, -2.1)], Vector3.RIGHT)


# --- The stacks ---------------------------------------------------------------------

## The stacks: each shelf unit (a solid block you climb and walk along the top of) is
## drawn as enamel shelving full of archive boxes, one mesh per unit, with a fixed
## ladder in the climbing colour on both ends. The level's own placeholder pieces
## for the units go; their labels stay.
static func _stacks(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var l3 = level
	var units: Array = l3.stack_units
	var tags: Array[Label3D] = []
	for u in units:
		var c: Vector3 = (u as Node3D).position
		var bounds := AABB(Vector3(c.x - F.STACK_UNIT_W / 2 - 0.03, -0.1, c.z - F.STACK_UNIT_LEN / 2 - 0.06), Vector3(F.STACK_UNIT_W + 0.06, 3.8, F.STACK_UNIT_LEN + 0.12))
		for child in geo.get_children():
			if child is MeshInstance3D and bounds.has_point(child.position):
				child.free()
			elif child is Label3D and bounds.grow(0.05).has_point(child.position):
				tags.append(child)
	for i in units.size():
		_stack_unit(dress, (units[i] as Node3D).position, i, tags)
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("Climbable") and STACKS.has_point(b.position):
			ArtDress.hide_block(b)
	# The records cart left in an aisle: a book truck with a few boxes on it.
	var cart := _block(geo, "RecordsCart", F.at("records_cart"))
	if cart:
		ArtDress.hide_block(cart)
		var m := ArtMesh.new()
		var grey := Color(0.5, 0.52, 0.53)
		var p := cart.position - Vector3(0, 0.45, 0)
		for y in [0.18, 0.86]:
			m.box(p + Vector3(0, y, 0), Vector3(0.66, 0.03, 1.06), grey)
		for sz in [-1.0, 1.0]:
			m.box(p + Vector3(0, 0.5, sz * 0.52), Vector3(0.66, 0.84, 0.02), grey)
			for sx in [-1.0, 1.0]:
				m.rod(p + Vector3(sx * 0.26, 0, sz * 0.42), p + Vector3(sx * 0.26, 0.09, sz * 0.42), 0.045, Color(0.1, 0.1, 0.1), 6, true)
		for k in 2:
			m.box(p + Vector3(0, 0.88 + 0.14, -0.25 + k * 0.48), Vector3(0.38, 0.27, 0.32), BOX_TONES[k + 1])
		m.box(p + Vector3(0.05, 0.2 + 0.14, 0.1), Vector3(0.4, 0.27, 0.32), BOX_TONES[0])
		m.commit(dress, "RecordsCart", true, 0.6, 0.3)
	# Overhead: sprinkler mains above the aisles, and the occupancy sensors that keep
	# the stacks dark after hours.
	var o := ArtMesh.new()
	var n := F.north(F.STACKS)
	var s := F.south(F.STACKS)
	for x in [-9.0, 3.0]:
		o.rod(Vector3(x, 5.56, n + 0.2), Vector3(x, 5.56, s - 0.2), 0.025, Color(0.5, 0.2, 0.16), 6)
		for z in range(int(n) + 2, int(s), 3):
			o.rod(Vector3(x, 5.56, z), Vector3(x, 5.48, z), 0.01, Color(0.7, 0.7, 0.68), 5, true)
	for z in [-16.0, -24.0, -31.0, -38.0, -45.0]:
		o.rod(Vector3(-2.0, 5.6, z), Vector3(-2.0, 5.55, z), 0.05, Color(0.9, 0.9, 0.88), 8, true)
		o.box(Vector3(-2.0, 5.545, z + 0.03), Vector3(0.012, 0.008, 0.012), Color(0.6, 0.1, 0.08))
	o.commit(dress, "StacksCeiling")


## One stack unit, centred at `c` (Greybox's block: 1.2 wide, 3.6 tall, 10 long along z).
static func _stack_unit(dress: Node3D, c: Vector3, index: int, tags: Array[Label3D]) -> void:
	var m := ArtMesh.new()
	var length := F.STACK_UNIT_LEN
	var height := 3.6
	var z0 := c.z - length / 2.0
	m.box(Vector3(c.x, height / 2.0, c.z), Vector3(0.03, height - 0.04, length - 0.04), SPINE, 0.0, ["top", "bottom"])
	for k in 6:
		for sx in [-0.575, 0.575]:
			m.box(Vector3(c.x + sx, height / 2.0, z0 + 0.03 + k * (length - 0.06) / 5.0), Vector3(0.05, height, 0.05), ENAMEL)
	for lvl in 8:
		var y := 0.05 + lvl * 0.5
		if lvl == 7:
			m.box(Vector3(c.x, height - 0.015, c.z), Vector3(1.2, 0.03, length), Color(0.47, 0.49, 0.46))  # the top deck you walk on
		else:
			m.box(Vector3(c.x, y, c.z), Vector3(1.14, 0.02, length - 0.04), DECK, 0.0, ["-z", "+z"])
		for sx in [-0.585, 0.585]:
			m.box(Vector3(c.x + sx, y - 0.01, c.z), Vector3(0.03, 0.05, length), ENAMEL, 0.0, ["-z", "+z"])  # the shelf lips
	# End panels, each with a fixed ladder: the way up.
	for end in [-1.0, 1.0]:
		var ez: float = c.z + end * length / 2.0
		m.box(Vector3(c.x, height / 2.0, ez - end * 0.012), Vector3(1.2, height, 0.024), ENAMEL)
		var out: float = ez + end * 0.07
		for rx in [-0.2, 0.2]:
			m.box(Vector3(c.x + rx, (height + 0.25) / 2.0, out), Vector3(0.04, height + 0.25, 0.03), CLIMB)
			for y in [0.4, 1.8, 3.2]:
				m.box(Vector3(c.x + rx, y, ez + end * 0.035), Vector3(0.03, 0.03, 0.06), CLIMB)  # standoffs
		var rung := 0.3
		while rung < height:
			m.rod(Vector3(c.x - 0.2, rung, out), Vector3(c.x + 0.2, rung, out), 0.016, CLIMB, 6)
			rung += 0.3
		# The aisle's number plate, behind the level's label.
		m.box(Vector3(c.x, 3.2, ez + end * 0.11), Vector3(0.34, 0.2, 0.01), Color(0.12, 0.15, 0.22))
	# Shelf tags behind the catalogue labels on the shelf lips.
	for t in tags:
		if absf(t.position.x - (c.x + 0.61)) < 0.05:
			m.box(Vector3(c.x + 0.598, t.position.y, t.position.z), Vector3(0.006, 0.1, 0.26), CARD)
	# Archive boxes, end-on to the aisle, a few tones, with gaps where the shelves are
	# empty. Cosmetic, so the layout comes from the unit's index, not the run seed.
	# Their own mesh, with no shadow: the decks shade them already, and a thousand
	# boxes in every lamp's shadow pass would cost more than they show.
	var boxes := ArtMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + index
	for lvl in 7:
		var y := 0.06 + lvl * 0.5
		for face in [-1.0, 1.0]:
			var z := z0 + 0.1
			while z < c.z + length / 2.0 - 0.4:
				if rng.randf() < 0.12:
					z += rng.randf_range(0.4, 1.2)  # an empty stretch
					continue
				var w := rng.randf_range(0.3, 0.34)
				var h := rng.randf_range(0.25, 0.28)
				var tone: Color = BOX_TONES[rng.randi_range(0, BOX_TONES.size() - 1)]
				_archive_box(boxes, Vector3(c.x + face * 0.355, y, z + w / 2.0), Vector3(0.42, h, w), tone, face, rng.randf() < 0.85)
				z += w + 0.012
	var unit := m.commit(dress, "StackUnit", true, 0.8)
	boxes.commit(unit, "Boxes", false, 0.8)


## An archive box standing on a shelf at `base` (bottom centre), its end facing the
## aisle on side `face` (+1 or -1 along x): a lid line, a hand hole and its card.
static func _archive_box(m: ArtMesh, base: Vector3, size: Vector3, tone: Color, face: float, labelled: bool) -> void:
	m.box(base + Vector3(0, size.y / 2.0, 0), size, tone, 0.0, ["bottom", "-x" if face > 0 else "+x"])
	var fx: float = base.x + face * (size.x / 2.0 + 0.002)
	var n := Vector3(face, 0, 0)
	var along := Vector3.UP.cross(n)
	m.plate(Vector3(fx, base.y + size.y - 0.025, base.z), along * (size.z / 2.0), Vector3(0, 0.022, 0), tone.darkened(0.18))
	m.plate(Vector3(fx, base.y + size.y - 0.08, base.z), along * 0.04, Vector3(0, 0.015, 0), HOLE)
	if labelled:
		m.plate(Vector3(fx, base.y + size.y * 0.42, base.z), along * 0.06, Vector3(0, 0.035, 0), CARD)


# --- Halls and the north corridor ---------------------------------------------------

static func _halls(dress: Node3D) -> void:
	for room in ["hall_w", "hall_e", "north"]:
		var r: Rect2 = F.rooms()[room]
		ArtDress.skirting(dress, F.mid(r), F.box_size(r, F.ROOM_H), F.gaps(room))
	var ww := F.west(F.HALL_W) + 0.11  # the west hall's outer wall's face
	var we := F.east(F.HALL_E) - 0.11
	ArtProps.fire_extinguisher(dress, Vector3(ww, 1.1, -9.0), -90)
	ArtProps.fire_extinguisher(dress, Vector3(we, 1.1, -25.0), 90)
	ArtProps.fire_extinguisher(dress, Vector3(ww, 1.1, -38.0), -90)
	ArtProps.fire_extinguisher(dress, Vector3(we, 1.1, 6.0), 90)
	ArtProps.poster(dress, Vector3(F.east(F.HALL_W) - 0.11, 1.6, -20.0), 90,
		"RECORDS ARE COMPANY PROPERTY\n\nNo box leaves this floor\nwithout a signed slip.", Vector2(0.45, 0.55))
	ArtProps.poster(dress, Vector3(F.west(F.HALL_E) + 0.11, 1.6, -40.0), -90,
		"SAFETY FIRST\n\nUse the step stools.\nNever climb the shelving.", Vector2(0.45, 0.55))
	ArtProps.model(dress, "utility_box", Vector3(we + 0.01 - 0.18, 0.95, -12.0), 90, Vector3(1, 0.8, 1), false)
	# North corridor: hearing protection by the shredding room, the roll-up's slats.
	var nz := F.north(F.NORTH) + 0.11
	var shred_door: float = F.DOORWAYS["shred"][0][1]
	ArtProps.poster(dress, Vector3(shred_door - 2.7, 1.6, nz), 180,
		"HEARING PROTECTION\nREQUIRED\n\nShredders in use.", Vector2(0.42, 0.5), Color(0.2, 0.36, 0.62), 30)
	ArtProps.fire_extinguisher(dress, Vector3(3.0, 1.1, nz), 180)


# --- Side rooms: compact rolling shelving --------------------------------------------

## The three big side rooms: each rolling unit becomes compact shelving that rolls with
## it (the look is a child of the moving body), the front one with its crank wheel.
## Vault C keeps boxes, the map room rolled plans, the cold store film cans and tapes.
static func _side_rooms(level: LevelBase, dress: Node3D) -> void:
	var l3 = level
	var shelving: Dictionary = l3.shelving
	var cranks: Dictionary = l3.cranks
	var specs: Dictionary = l3.SIDE_ROOMS
	var size: Vector3 = l3.UNIT_SIZE
	for room in shelving:
		var units: Array = shelving[room]
		var c: Vector3 = specs[room].center
		var paint: Color = {"VAULT C": Color(0.78, 0.74, 0.62), "MAP ROOM": Color(0.5, 0.58, 0.64), "COLD STORE": Color(0.84, 0.86, 0.86)}.get(room, ENAMEL)
		for i in units.size():
			var body: Node3D = units[i]
			for child in body.get_children():
				if child is MeshInstance3D:
					child.visible = false
			_rolling_unit(body, size, paint, room, i, i == units.size() - 1)
		var crank: Node = cranks.get(room)
		if crank:
			for child in crank.get_children():
				if child is MeshInstance3D:
					child.visible = false
		# Two more floor rails for the carriages.
		var r := ArtMesh.new()
		var uz: float = (units[0] as Node3D).position.z
		for dz in [-1.0, 1.0]:
			r.box(Vector3(c.x, 0.01, uz + dz * (size.z / 2 - 1.2)), Vector3(l3.SIDE_ROOM_SIZE.x - 0.4, 0.02, 0.08), Color(0.45, 0.47, 0.48))
		r.commit(dress, "Rails", false, 0.4, 0.6)


static func _rolling_unit(body: Node3D, size: Vector3, paint: Color, room: String, index: int, front: bool) -> void:
	var m := ArtMesh.new()
	var h := size / 2.0
	m.box(Vector3(0, -h.y + 0.06, 0), Vector3(size.x, 0.12, size.z), Color(0.2, 0.2, 0.21))  # the carriage
	m.box(Vector3(0, 0, 0), Vector3(0.02, size.y - 0.1, size.z - 0.1), SPINE, 0.0, ["top", "bottom"])
	m.box(Vector3(0, h.y - 0.015, 0), Vector3(size.x, 0.03, size.z), paint)
	for end in [-1.0, 1.0]:
		m.box(Vector3(0, 0.03, end * (h.z - 0.015)), Vector3(size.x, size.y - 0.06, 0.03), paint)
		m.box(Vector3(0, 0.75, end * (h.z + 0.002)), Vector3(0.14, 0.09, 0.004), CARD)  # the range card
	var stock := ArtMesh.new()  # what's on the shelves: no shadow, as in the stacks
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room) + index
	for lvl in 5:
		var y := -h.y + 0.14 + lvl * 0.48
		m.box(Vector3(0, y, 0), Vector3(size.x - 0.02, 0.02, size.z - 0.08), DECK, 0.0, ["-z", "+z"])
		for face in [-1.0, 1.0]:
			var z := -h.z + 0.1
			while z < h.z - 0.35:
				if rng.randf() < 0.15:
					z += rng.randf_range(0.3, 0.8)
					continue
				match room:
					"MAP ROOM":
						# Rolled plans, lying along the shelf.
						var len_ := rng.randf_range(0.5, 0.9)
						for k in rng.randi_range(3, 6):
							var r := rng.randf_range(0.022, 0.035)
							var px: float = face * (0.05 + (k % 3) * 0.075)
							var tone := Color(0.9, 0.88, 0.8).lerp(Color(0.7, 0.75, 0.82), rng.randf())
							stock.rod(Vector3(px, y + 0.01 + r + (k / 3) * 0.065, z), Vector3(px, y + 0.01 + r + (k / 3) * 0.065, z + len_), r, tone, 6, true)
						z += len_ + 0.05
					"COLD STORE":
						# Film cans in stacks, and tapes in grey cases.
						if rng.randf() < 0.5:
							for k in rng.randi_range(3, 7):
								stock.rod(Vector3(face * 0.15, y + 0.01 + k * 0.035, z + 0.17), Vector3(face * 0.15, y + 0.04 + k * 0.035, z + 0.17), 0.16, Color(0.55, 0.57, 0.58) if k % 2 == 0 else Color(0.4, 0.42, 0.44), 8, true)
							z += 0.36
						else:
							for k in 4:
								stock.box(Vector3(face * 0.15, y + 0.13, z + 0.05 + k * 0.05), Vector3(0.24, 0.24, 0.04), Color(0.3, 0.31, 0.33))
							z += 0.24
					_:
						var w := rng.randf_range(0.3, 0.34)
						_archive_box(stock, Vector3(face * (h.x / 2.0 + 0.03), y + 0.01, z + w / 2.0), Vector3(0.27, rng.randf_range(0.25, 0.28), w), BOX_TONES[rng.randi_range(0, BOX_TONES.size() - 1)], face, rng.randf() < 0.8)
						z += w + 0.012
	if front:
		# The crank: a three-spoke wheel with a handle, on the end by the door.
		var at := Vector3(0, -0.1, h.z + 0.08)
		m.rod(Vector3(0, at.y, h.z), at, 0.025, Color(0.25, 0.25, 0.26), 6)
		for k in 3:
			var a := TAU * k / 3.0
			m.rod(at, at + Vector3(cos(a), sin(a), 0) * 0.19, 0.012, Color(0.3, 0.3, 0.32), 5)
		for k in 12:
			var a0 := TAU * k / 12.0
			var a1 := TAU * (k + 1) / 12.0
			m.rod(at + Vector3(cos(a0), sin(a0), 0) * 0.19, at + Vector3(cos(a1), sin(a1), 0) * 0.19, 0.014, Color(0.3, 0.3, 0.32), 5)
		var knob := at + Vector3(0.19, 0, 0)
		m.rod(knob, knob + Vector3(0, 0, 0.1), 0.018, Color(0.12, 0.12, 0.12), 6, true)
	var look := m.commit(body, "Look", true, 0.7, 0.2)
	stock.commit(look, "Stock", false, 0.75)


# --- Supply closet ---------------------------------------------------------------------

static func _supply(level: LevelBase, dress: Node3D) -> void:
	_hide(level.geo, "SupplyShelf", F.at("supply_shelf"))
	var m := ArtMesh.new()
	var shelf := F.at("supply_shelf")
	for z in [shelf.z - 0.5, shelf.z + 0.5]:
		ArtProps.model(dress, "metal_rack", Vector3(shelf.x, 0, z), 90)
		for k in 3:
			var y := 0.47 + k * 0.48
			m.box(Vector3(shelf.x, y + 0.1, z - 0.2), Vector3(0.28, 0.2, 0.22), Color(0.92, 0.92, 0.9))  # reams of paper
			m.box(Vector3(shelf.x, y + 0.12, z + 0.18), Vector3(0.36, 0.24, 0.3), BOX_TONES[k])
	var bucket := Vector3(F.west(F.SUPPLY) + 0.6, 0, F.south(F.SUPPLY) - 0.5)  # a mop bucket in the corner
	m.rod(bucket, bucket + Vector3(0, 0.3, 0), 0.15, Color(0.75, 0.6, 0.15), 8, true)
	m.rod(bucket + Vector3(0, 0.25, 0), bucket + Vector3(-0.25, 1.4, 0.15), 0.015, Color(0.6, 0.5, 0.35))
	m.commit(dress, "Supplies", true)
	# Scratch 18b's chair: still wedged under the door handle from inside, leaning
	# back against the leaf, its front legs off the floor (the door opens outward).
	var dz: float = F.DOORWAYS["supply"][0][1]
	var chair := ArtProps.model(dress, "wood_chair", Vector3(F.west(F.SUPPLY) + 0.42, 0.07, dz + 0.3), -90)
	chair.name = "WedgedChair"
	chair.rotate_object_local(Vector3.RIGHT, deg_to_rad(18.0))


# --- Shredding room ---------------------------------------------------------------------

static func _shredding_room(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var m := ArtMesh.new()
	var body := Color(0.22, 0.28, 0.27)
	var panel := Color(0.3, 0.36, 0.35)
	# The two industrial shredders: cabinet, feed hopper, louvres, control box,
	# hazard stripes along the kick.
	for at in F.SHREDDERS:
		var b := _block(geo, "Shredder", at)
		if b == null:
			continue
		ArtDress.hide_block(b)
		var p := b.position - Vector3(0, 0.9, 0)
		m.box(p + Vector3(0, 0.75, 0), Vector3(1.6, 1.5, 1.2), body)
		m.box(p + Vector3(0, 1.62, 0), Vector3(1.4, 0.24, 1.0), panel)
		m.box(p + Vector3(0, 1.79, 0), Vector3(1.1, 0.1, 0.7), Color(0.2, 0.2, 0.2))
		for k in 6:
			m.box(p + Vector3(-0.5 + k * 0.2, 0.9, 0.602), Vector3(0.12, 0.012, 0.004), Color(0.12, 0.14, 0.14))
		m.box(p + Vector3(0.0, 0.45, 0.602), Vector3(1.0, 0.6, 0.004), panel)  # access panel
		m.box(p + Vector3(0.55, 1.25, 0.66), Vector3(0.32, 0.4, 0.12), Color(0.68, 0.68, 0.64))
		for k in 10:
			m.plate(p + Vector3(-0.72 + k * 0.16, 0.06, 0.603), Vector3(0.04, 0, 0).rotated(Vector3.BACK, 0.6), Vector3(0, 0.05, 0), ArtPalette.SAFETY_YELLOW if k % 2 == 0 else Color(0.08, 0.08, 0.08))
		var lamp := ArtDress.trim(dress, p + Vector3(0.5, 1.33, 0.725), Vector3(0.05, 0.05, 0.02), ArtPalette.glow(Color(0.3, 1.0, 0.4), 2.0))
		lamp.name = "RunLamp"
		ArtDress.trim(dress, p + Vector3(0.6, 1.33, 0.725), Vector3(0.05, 0.05, 0.02), ArtPalette.flat(Color(0.5, 0.08, 0.06), 0.4))
	# The conveyor feeding them: rails, a belt, rollers, legs and a motor.
	var conv := _block(geo, "Conveyor", F.CONVEYOR)
	if conv:
		ArtDress.hide_block(conv)
		var cp := conv.position
		var steel := Color(0.45, 0.47, 0.48)
		for side in [-1.0, 1.0]:
			m.box(cp + Vector3(0, 0.3, side * 0.42), Vector3(5.0, 0.16, 0.05), steel)
		m.box(cp + Vector3(0, 0.37, 0), Vector3(4.9, 0.03, 0.78), Color(0.1, 0.1, 0.1))
		for x in [-2.45, 2.45]:
			m.rod(cp + Vector3(x, 0.32, -0.4), cp + Vector3(x, 0.32, 0.4), 0.07, Color(0.35, 0.36, 0.37), 8, true)
		for x in [-2.2, -0.7, 0.8, 2.2]:
			for side in [-1.0, 1.0]:
				m.box(cp + Vector3(x, -0.08, side * 0.38), Vector3(0.06, 0.64, 0.06), steel)
			m.box(cp + Vector3(x, -0.3, 0), Vector3(0.05, 0.05, 0.76), steel)
		m.box(cp + Vector3(2.2, -0.05, 0.62), Vector3(0.4, 0.35, 0.3), Color(0.25, 0.3, 0.45))  # the motor
		var rng := RandomNumberGenerator.new()
		rng.seed = 1818
		for k in 18:
			m.box(cp + Vector3(rng.randf_range(-2.3, 2.3), 0.4, rng.randf_range(-0.3, 0.3)), Vector3(0.18, 0.006, 0.12), [CARD, Color(0.8, 0.85, 0.92), Color(0.95, 0.9, 0.6)][k % 3], rng.randf_range(0, 180))
	# The bale: shredded paper pressed into a block, strapped, on a pallet.
	var bale := _block(geo, "PaperBale", F.PAPER_BALE)
	if bale:
		ArtDress.hide_block(bale)
		var bp := bale.position - Vector3(0, 0.6, 0)
		for k in 3:
			m.box(bp + Vector3(0, 0.04 + k * 0.0, 0) + Vector3(0, 0, -0.45 + k * 0.45), Vector3(1.2, 0.08, 0.14), Color(0.55, 0.42, 0.26))
		m.box(bp + Vector3(0, 0.66, 0), Vector3(1.18, 1.08, 1.18), Color(0.84, 0.82, 0.76))
		var rng := RandomNumberGenerator.new()
		rng.seed = 18
		for k in 10:
			var y := 0.16 + k * 0.1
			var tone: Color = [Color(0.92, 0.91, 0.88), Color(0.76, 0.8, 0.86), Color(0.9, 0.86, 0.62), Color(0.7, 0.7, 0.68)][rng.randi_range(0, 3)]
			for f in 4:
				var yaw := f * 90.0
				var n := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.BACK
				m.plate(bp + Vector3(0, y, 0) + n * 0.592, n.cross(Vector3.UP) * -0.58, Vector3(0, rng.randf_range(0.02, 0.045), 0), tone)
		for sx in [-0.35, 0.35]:
			m.box(bp + Vector3(sx, 0.66, 0), Vector3(0.025, 1.1, 1.2), Color(0.25, 0.25, 0.26), 0.0, ["bottom"])
	# Paper scraps on the floor, and hazard lines round the machines.
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 1997
	var sr := F.SHRED
	for k in 80:
		m.box(Vector3(rng2.randf_range(sr.position.x + 0.5, sr.end.x - 0.5), 0.004, rng2.randf_range(sr.position.y + 0.4, sr.end.y - 0.5)), Vector3(0.12, 0.004, 0.06), [CARD, Color(0.8, 0.85, 0.92)][k % 2], rng2.randf_range(0, 180))
	var sx: float = (F.SHREDDERS[0].x + F.SHREDDERS[1].x) / 2.0
	var sz: float = F.SHREDDERS[0].z
	var shred_x: float = F.DOORWAYS["shred"][0][1]
	for z in [sz + 0.9, sz - 1.35]:
		m.box(Vector3(sx, 0.003, z), Vector3(3.5, 0.004, 0.06), ArtPalette.SAFETY_YELLOW)
	for x in [sx - 2.25, sx + 2.25]:
		m.box(Vector3(x, 0.003, sz - 0.22), Vector3(0.06, 0.004, 2.25), ArtPalette.SAFETY_YELLOW)
	# The roll-up door's slats (on the door, so they go up with it).
	var door: Node3D = level.doors.get("ARC-SHRED")
	if door:
		var s := ArtMesh.new()
		for k in 16:
			for face in [-1.0, 1.0]:
				s.box(Vector3(0, -1.12 + k * 0.15, face * 0.045), Vector3(2.36, 0.02, 0.012), Color(0.42, 0.44, 0.45))
		s.box(Vector3(0, -1.17, 0), Vector3(2.4, 0.06, 0.12), Color(0.2, 0.2, 0.21))
		s.commit(door, "Slats", false, 0.5, 0.6)
	m.commit(dress, "ShreddingRoom", true, 0.7, 0.2)
	# Dust extraction: a duct up from each shredder to a main run under the ceiling,
	# and the walkway marked from the roll-up door to the machines.
	var duct := ArtMesh.new()
	var galv := Color(0.62, 0.64, 0.66)
	var dy := F.SHRED_H - 0.3
	for at in F.SHREDDERS:
		duct.rod(Vector3(at.x, 1.85, at.z), Vector3(at.x, dy, at.z), 0.16, galv, 10, true)
	duct.rod(Vector3(F.SHREDDERS[0].x - 0.6, dy, sz), Vector3(sr.end.x - 0.6, dy, sz), 0.22, galv, 10, true)
	duct.rod(Vector3(sr.end.x - 0.6, dy, sz), Vector3(sr.end.x - 0.6, F.SHRED_H - 0.01, sz), 0.22, galv, 10, false)
	for x in [shred_x - 1.6, shred_x + 1.6]:
		duct.box(Vector3(x, 0.003, -57.5), Vector3(0.08, 0.004, 8.5), ArtPalette.SAFETY_YELLOW)
	duct.commit(dress, "ShreddingDuct", false, 0.45, 0.5)
	# Confidential waste bins in place of the bin blocks, and a hand truck by the wall.
	for at in F.BINS:
		var b := _block(geo, "Bin", at)
		if b:
			ArtDress.hide_block(b)
			ArtProps.model(dress, "wheelie_bin", b.position - Vector3(0, 0.55, 0), 180, Vector3(1.15, 1, 1))
	ArtProps.model(dress, "hand_truck", Vector3(sr.position.x + 0.5, 0, -58.0), -90)
	var bin_x: float = F.BINS[0].x
	var nw := sr.position.y + 0.11  # the north wall's face
	ArtProps.poster(dress, Vector3(bin_x - 1.0, 1.7, nw), 180,
		"DANGER\n\nKeep hands, ties and\nlanyards clear of the\nfeed throat.", Vector2(0.45, 0.55), ArtPalette.SAFETY_YELLOW, 30)
	ArtProps.poster(dress, Vector3(bin_x + 0.55, 1.75, nw), 180, "CONFIDENTIAL\nWASTE ONLY", Vector2(0.5, 0.3), Color(0.2, 0.3, 0.5), 30)


# --- Microfiche room ---------------------------------------------------------------------

static func _microfiche(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var m := ArtMesh.new()
	var beige := ArtPalette.BEIGE_PLASTIC
	for x in F.FICHE_DESKS_X:
		var desk := _block(geo, "FicheDesk", Vector3(x, 0.4, F.FICHE_DESK_Z))
		if desk:
			ArtDress.hide_block(desk)
			ArtProps.model(dress, "metal_desk", desk.position - Vector3(0, 0.4, 0), 180, Vector3(0.725, 1.05, 0.88))
		var reader := _block(geo, "FicheReader", Vector3(x, 1.1, F.FICHE_READER_Z))
		if reader:
			ArtDress.hide_block(reader)
			var p := reader.position - Vector3(0, 0.3, 0)
			m.box(p + Vector3(0, 0.05, 0.05), Vector3(0.5, 0.1, 0.42), beige)
			m.box(p + Vector3(0, 0.3, -0.12), Vector3(0.48, 0.5, 0.2), beige)
			var tilt := Basis(Vector3.RIGHT, deg_to_rad(-12))
			m.box(p + Vector3(0, 0.38, -0.02), Vector3(0.5, 0.42, 0.06), beige.darkened(0.08), 0.0)
			m.plate(p + Vector3(0, 0.38, 0.012), tilt * Vector3(0.2, 0, 0), tilt * Vector3(0, 0.17, 0), Color(0.06, 0.08, 0.08))
			m.box(p + Vector3(0, 0.115, 0.14), Vector3(0.3, 0.02, 0.18), Color(0.3, 0.3, 0.32))  # the fiche carrier
		ArtProps.model(dress, "wood_chair", Vector3(x, 0, F.FICHE_DESK_Z + 0.95), 0)
	var intranet := _block(geo, "FicheDesk", F.MONITOR_DESK)
	if intranet:
		ArtDress.hide_block(intranet)
		ArtProps.model(dress, "metal_desk", intranet.position - Vector3(0, 0.4, 0), 180, Vector3(0.725, 1.05, 0.88))
	# Fiche cabinets along the west wall.
	var fw := F.west(F.FICHE)
	for cz in F.FICHE_CABINETS_Z:
		_hide(geo, "FicheCabinet", Vector3(fw + 0.42, 0.5, cz))
		_fiche_cabinet(m, fw, cz)
	# Why it's dark: the tube's been out since the 9th. A stepladder's been left by the
	# door and the new tubes are still in their box.
	var al := Color(0.7, 0.72, 0.74)
	var lx: float = F.DOORWAYS["fiche"][0][1] - 3.3
	var lz := F.south(F.FICHE)
	for rx in [-0.2, 0.2]:
		m.rod(Vector3(lx + rx, 0, lz - 0.5), Vector3(lx + rx, 1.7, lz - 0.15), 0.02, al, 5, true)
	var step := 0.3
	while step < 1.7:
		var t := step / 1.7
		m.box(Vector3(lx, step, lerpf(lz - 0.5, lz - 0.15, t) - 0.03), Vector3(0.38, 0.025, 0.09), al)
		step += 0.28
	m.box(Vector3(lx + 0.65, 0.62, lz - 0.17), Vector3(0.1, 1.24, 0.08), CARD, -4.0)  # the tube box
	m.commit(dress, "Microfiche", true, 0.6, 0.1)


## A fiche cabinet against the west wall: shallow drawers, a card frame on each.
static func _fiche_cabinet(m: ArtMesh, fw: float, cz: float) -> void:
	m.box(Vector3(fw + 0.42, 0.5, cz), Vector3(0.6, 1.0, 1.6), Color(0.55, 0.57, 0.55))
	for row in 6:
		for col in 3:
			var at := Vector3(fw + 0.725, 0.12 + row * 0.155, cz - 0.53 + col * 0.53)
			m.box(at + Vector3(0, 0.03, 0), Vector3(0.006, 0.14, 0.5), Color(0.6, 0.62, 0.6), 0.0, ["-x"])
			m.box(at + Vector3(0.004, 0.06, 0), Vector3(0.004, 0.03, 0.09), CARD, 0.0, ["-x"])
			m.box(at + Vector3(0.008, 0.02, 0), Vector3(0.012, 0.015, 0.1), Color(0.3, 0.3, 0.3), 0.0, ["-x"])


# --- Mercer's room ---------------------------------------------------------------------------

## Mercer's room behind the host room: his power room behind its own wall, his
## daybed, his desk with the power coming up through the floor, and the lantern
## hung over it.
static func _safe_room(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var l3 = level
	var data: Dictionary = l3.data
	var host: String = data.host
	var specs: Dictionary = l3.SIDE_ROOMS
	var spec: Dictionary = specs[host]
	var back: Vector3 = spec.back
	var c: Vector3 = F.safe_center(host)
	var m := ArtMesh.new()
	var brass := ArtMesh.new()  # his brass, one shiny mesh
	# The power room, built in behind its own wall (_mercer_plant).
	_mercer_plant(level, dress)
	# His daybed (where the cot was): tufted oxblood leather on a slim walnut frame and
	# tall brass legs, a buttoned back along its south side and a bolster at one end.
	# The cushion's top stays just under the note.
	var cot := _block(geo, "Cot", Vector3(c.x, 0.2, c.z + 2.2))
	if cot:
		ArtDress.hide_block(cot)
		_daybed(dress, cot.position - Vector3(0, 0.2, 0))
	# His desk: the pack's old wooden desk, the PC on it facing his chair.
	var desk := _block(geo, "MercerDesk", Vector3(c.x - back.x * 0.4, 0.38, c.z - 1.0))
	if desk:
		ArtDress.hide_block(desk)
		ArtProps.model(dress, "wood_desk", desk.position - Vector3(0, 0.38, 0), 180, Vector3(1.6 / 1.5, 1, 0.8 / 0.7)).material_override = WALNUT_WOOD
		# Pushed back from the desk's far end and swung aside, as if he'd just got up:
		# the PC stays in plain view.
		_swivel_chair(dress, desk.position + Vector3(-back.x * 0.35, -0.38, 0.9), 25.0 * back.x)
		_bankers_lamp(dress, F.safe_at(host, -0.95, -1.3, 0.76), back)
		# His power comes up through the floor: a brass floor box under the desk, its
		# lead straight up the desk's back to the PC. Nothing crosses the carpet.
		var fbox: Vector3 = F.safe_at(host, -0.2, -1.25, 0.01)  # on the desk's rug
		brass.box(fbox, Vector3(0.2, 0.006, 0.2), BRASS)
		m.box(fbox + Vector3(0, 0.0045, 0), Vector3(0.12, 0.003, 0.06), Color(0.1, 0.09, 0.08))  # its flap's slot
		m.rod(fbox + Vector3(0, 0.006, 0), fbox + Vector3(0, 0.74, 0), 0.008, Color(0.1, 0.1, 0.1))
	# The lantern, hung from a hook over the desk: frame, cap and chain up to the ceiling.
	var lantern: Vector3 = Vector3(c.x - back.x * 0.4, 1.1, c.z - 1.0)
	# A brass storm lantern now, on its chain.
	brass.box(lantern - Vector3(0, 0.115, 0), Vector3(0.17, 0.03, 0.17), BRASS)
	brass.box(lantern + Vector3(0, 0.115, 0), Vector3(0.15, 0.03, 0.15), BRASS)
	brass.rod(lantern + Vector3(0, 0.13, 0), lantern + Vector3(0, 0.17, 0), 0.05, BRASS, 8, true)  # its cap
	for sx in [-0.07, 0.07]:
		for sz in [-0.07, 0.07]:
			brass.box(lantern + Vector3(sx, 0, sz), Vector3(0.012, 0.22, 0.012), BRASS)
	brass.rod(lantern + Vector3(0, 0.17, 0), lantern + Vector3(0, F.SAFE_ROOM_SIZE.y - lantern.y, 0), 0.004, BRASS, 4)
	# A rug under the desk.
	m.box(Vector3(c.x - back.x * 0.3, 0.004, c.z - 0.6), Vector3(1.8, 0.008, 1.4), Color(0.3, 0.1, 0.08))
	# The stair's handrail on its open side: posts and a rail up the flight and along the landing.
	var u := F.MERCER_STAIR_U - F.MERCER_STAIR_W / 2.0 - 0.03
	var foot := F.safe_at(host, u, F.MERCER_STAIR_FOOT, 0.0)
	var head := F.safe_at(host, u, F.MERCER_STAIR_TOP, F.MERCER_LANDING_Y)
	var end := F.safe_at(host, u, F.MERCER_PLANT_WALL + 0.06, F.MERCER_LANDING_Y)  # to the power room's wall
	brass.rod(foot + Vector3(0, 0.95, 0), head + Vector3(0, 0.95, 0), 0.022, BRASS, 8)
	brass.rod(head + Vector3(0, 0.95, 0), end + Vector3(0, 0.95, 0), 0.022, BRASS, 8)
	for k in 5:
		var t := float(k) / 4.0
		var at := foot.lerp(head, t)
		brass.rod(at, at + Vector3(0, 0.95, 0), 0.02, BRASS, 8, true)
	brass.rod(end, end + Vector3(0, 0.95, 0), 0.02, BRASS, 8, true)
	_mercer_style(level, dress, m, brass)
	m.commit(dress, "MercerRoom", true, 0.6, 0.05)
	brass.commit(dress, "MercerBrass", true, 0.3, 0.75)
	_mercer_door(level, dress)
	_mercer_stair_look(level, dress)




## Mercer's room as the foot of his private stair (Augustine 2026-12-19, concept B,
## plan/safe-room-hub.md section 10): walnut panels floor to ceiling with a brass
## line at chair-rail height, warm downlights in the walnut ceiling fed from his own
## power room behind the north wall (why this room is lit while 18 is dark; the
## wiring runs in the walls), and the sealed hatch framed in walnut and brass.
## Dressing only: nothing collides.
static func _mercer_style(level: LevelBase, dress: Node3D, m: ArtMesh, brass: ArtMesh) -> void:
	var host: String = level.data.host
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var hu := F.SAFE_ROOM_SIZE.x / 2.0 - 0.1  # the walls' inner faces, from the middle
	var hv := F.SAFE_ROOM_SIZE.z / 2.0 - 0.1
	var top := F.SAFE_ROOM_SIZE.y - 0.02
	var door_v := F.MERCER_DOOR_AT  # the door from the vault, in the near wall
	var pw := F.MERCER_PLANT_WALL
	var op := Vector2(F.MERCER_PLANT_DOOR.x - F.MERCER_PLANT_DOOR.y / 2.0, F.MERCER_PLANT_DOOR.x + F.MERCER_PLANT_DOOR.y / 2.0)  # the power room's doorway
	var rc := F.MERCER_CREDENZA_RECESS
	var ret := F.MERCER_PLANT_EAST + 0.05  # the return's face toward the stair
	# The panelling: [wall, its face's offset from the middle along its normal (u or
	# v), which way the face is from the panels (+1: the panels stand on its -
	# side), runs along it as [from, to, bottom, top (the ceiling if left out)]].
	# The near wall leaves the doorway from the vault, the north wall the power
	# room's doorway and the credenza's recess.
	# Over a doorway or the credenza's recess the boards run on whole
	# from the top of its casing, so no seam shows up the wall above it.
	var d0 := door_v - F.MERCER_DOOR.x / 2.0 - 0.05
	var d1 := door_v + F.MERCER_DOOR.x / 2.0 + 0.05
	var dh := F.MERCER_DOOR.y + 0.08
	var oh := F.MERCER_PLANT_DOOR_H + 0.08
	var rh := F.MERCER_CREDENZA_RECESS_H + 0.08
	var walls := [
		["u", hu, 1.0, [[-hv, hv, 0.0]]],
		["u", -hu, -1.0, [[pw, d0, 0.0, dh], [d1, hv, 0.0, dh], [pw, hv, dh]]],
		["v", -hv, -1.0, [[ret, hu, 0.0]]],  # behind the landing
		["v", hv, 1.0, [[-hu, hu, 0.0]]],
		["v", pw, -1.0, [[-hu, rc.x - 0.05, 0.0, oh], [rc.x - 0.11, rc.y + 0.11, rh, oh], [rc.y + 0.05, op.x - 0.05, 0.0, oh], [op.y + 0.05, ret, 0.0, oh], [-hu, ret, oh]]],
		["u", ret, -1.0, [[-hv, pw, 0.0]]],  # the return, in the stair's alcove
	]
	for w in walls:
		var sign: float = w[2]
		var grid: float = (-hv if w[0] == "u" else -hu) + 0.63  # the joints line up run to run
		# One mesh per wall (the compatibility renderer lights a mesh by its nearest few lights).
		var wm := ArtMesh.new()
		var wb := ArtMesh.new()
		for run in w[3]:
			var a: float = run[0] + 0.03
			var b: float = run[1] - 0.03
			var y0: float = run[2]
			var y1: float = run[3] if run.size() > 3 else top
			var mid := (a + b) / 2.0
			var len := b - a
			var h := y1 - y0
			# Each layer a little prouder than the last, so no two share a face.
			var put := func(along: float, y: float, alen: float, ht: float, proud: float, depth: float, col: Color, mesh: ArtMesh) -> void:
				var off: float = w[1] - sign * (proud + depth / 2.0)
				var p: Vector3 = at.call(off, along, y) if w[0] == "u" else at.call(along, off, y)
				var size := Vector3(depth, ht, alen) if w[0] == "u" else Vector3(alen, ht, depth)
				mesh.box(p, size, col)
			put.call(mid, y0 + h / 2.0, len, h, 0.004, 0.015, WALNUT, wm)  # the boards
			var k := grid
			while k < b - 0.1:
				if k > a + 0.1:
					put.call(k, y0 + h / 2.0, 0.012, h, 0.019, 0.003, WALNUT.darkened(0.45), wm)  # a joint
				k += 1.2
			if y0 == 0.0:
				put.call(mid, 0.06, len, 0.12, 0.019, 0.006, WALNUT.darkened(0.55), wm)  # the skirting
				put.call(mid, 1.05, len, 0.035, 0.019, 0.007, BRASS, wb)  # the brass line
			if y0 < 3.2 and y1 > 3.2:
				put.call(mid, 3.2, len, 0.025, 0.019, 0.007, BRASS, wb)  # and its echo up high
		wm.commit(dress, "MercerPanels", true, 0.6, 0.05)
		wb.commit(dress, "MercerPanelBrass", false, 0.3, 0.75)
	# A lamp over the landing, so the way up isn't in the dark.
	m = ArtMesh.new()
	brass = ArtMesh.new()
	var landing := OmniLight3D.new()
	landing.name = "MercerLandingLamp"
	landing.omni_range = 4.0
	landing.light_energy = 1.2
	landing.light_color = Color(1.0, 0.82, 0.58)
	dress.add_child(landing)
	var sconce: Vector3 = at.call(F.MERCER_STAIR_U - 0.2, -hv + 0.04, F.MERCER_LANDING_Y + 1.9)
	brass.box(sconce, Vector3(0.16, 0.24, 0.02), BRASS)  # its plate on the panelling
	Greybox.panel(dress, sconce + Vector3(0, 0, 0.08), Vector3(0.12, 0.14, 0.12), Color(1.0, 0.9, 0.7), 2.0)  # its shade
	landing.position = sconce + Vector3(0, 0, 0.3)
	# The sealed hatch, framed: a walnut surround and a brass lip round the plate.
	var hatch: Vector3 = at.call(F.MERCER_STAIR_U, F.MERCER_HATCH_V, F.SAFE_ROOM_SIZE.y - 0.035)
	for k in 4:
		var along := k < 2
		var off := (0.52 if k % 2 == 0 else -0.52)
		var p: Vector3 = hatch + (Vector3(off, 0, 0) if along else Vector3(0, 0, off))
		m.box(p, Vector3(0.1, 0.05, 1.14) if along else Vector3(1.14, 0.05, 0.1), WALNUT.darkened(0.2))
		brass.box(p - (Vector3(off, 0, 0) if along else Vector3(0, 0, off)).normalized() * 0.055 - Vector3(0, 0.005, 0), Vector3(0.012, 0.05, 0.96) if along else Vector3(0.96, 0.05, 0.012), BRASS)
	m.commit(dress, "MercerHatchFrame", true, 0.6, 0.05)
	brass.commit(dress, "MercerHatchBrass", true, 0.3, 0.75)
	_mercer_office(level, dress)


## Mercer's office, the 1970s pass (concept B, "Walnut and Brass"): a coffered walnut
## ceiling with a warm light in each coffer and its recess glowing, so the upper walls
## catch the light; the bookcase, credenza, lounge chairs, low table and drinks cart
## (F.MERCER_FURNITURE, solid blocks level_3 builds); a framed cross-section of the
## tower with his riser in red; sconces up the stair. No words. One mesh per piece.
const LEATHER := Color(0.4, 0.2, 0.1)  # cognac, the lounge chairs
const SMOKED := Color(0.1, 0.085, 0.075)
const GLOW := Color(1.0, 0.82, 0.58)

static func _mercer_office(level: LevelBase, dress: Node3D) -> void:
	var host: String = level.data.host
	var back: Vector3 = F.SIDE_ROOMS[host].back
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var hu := F.SAFE_ROOM_SIZE.x / 2.0 - 0.1
	var hv := F.SAFE_ROOM_SIZE.z / 2.0 - 0.1
	var ceil := F.SAFE_ROOM_SIZE.y
	var rng := RandomNumberGenerator.new()
	rng.seed = 1970
	# The furniture.
	for f in F.MERCER_FURNITURE:
		var mid: Vector3 = f[1]
		var block := _block(level.geo, f[0], at.call(mid.x, mid.z, mid.y))
		if block == null:
			continue
		ArtDress.hide_block(block)
		var facing: String = f[3]
		var yaw := 180.0 if facing == "-v" else (0.0 if facing == "+v" else (90.0 * back.x if facing == "+u" else -90.0 * back.x))
		var size: Vector3 = f[2]
		var local := size if facing.ends_with("v") else Vector3(size.z, size.y, size.x)
		var wood := ArtMesh.new()
		var hide := ArtMesh.new()
		var shine := ArtMesh.new()
		var fw := Frame.new(wood, block.position, yaw)
		var fl := Frame.new(hide, block.position, yaw)
		var fb := Frame.new(shine, block.position, yaw)
		match f[0]:
			"MercerShelf": _m_bookcase(fw, fb, local, rng)
			"MercerCredenza": _m_credenza(fw, fb, local)
			"MercerLounge": _m_lounge(fw, fl, fb, local)
			"MercerTable": _m_table(fw, fb, local)
			"MercerCart": _m_cart(fw, fb, local)
		wood.commit(dress, f[0] + "Wood", true, 0.55, 0.05)
		hide.commit(dress, f[0] + "Leather", true, 0.4, 0.0)
		shine.commit(dress, f[0] + "Brass", true, 0.25, 0.8)
	# The lounge's rug: a red ground, a gold border, a navy field and a medallion.
	var rug := ArtMesh.new()
	var rc: Vector3 = at.call(-2.9, 3.9)
	var rs := Vector3(3.4, 0.0, 2.3)  # along u, -, along v (u is world x either way)
	var layers := [[rs, Color(0.4, 0.09, 0.07)], [rs - Vector3(0.16, 0, 0.16), Color(0.72, 0.56, 0.28)], [rs - Vector3(0.26, 0, 0.26), Color(0.12, 0.15, 0.26)]]
	for k in layers.size():
		var sz: Vector3 = layers[k][0]
		rug.box(rc + Vector3(0, 0.004 + k * 0.0025, 0), Vector3(sz.x, 0.008, sz.z), layers[k][1], 0.0, ["bottom"])
	rug.box(rc + Vector3(0, 0.0115, 0), Vector3(0.9, 0.008, 0.9), Color(0.72, 0.56, 0.28), 45.0, ["bottom"])
	rug.box(rc + Vector3(0, 0.014, 0), Vector3(0.6, 0.008, 0.6), Color(0.4, 0.09, 0.07), 45.0, ["bottom"])
	rug.commit(dress, "MercerRug", false, 0.95)
	# The tower in section, framed on the wall north of the door.
	_tower_picture(dress, at.call(-hu + 0.045, -2.3, 2.05), 90.0 * back.x)
	# The ceiling: walnut beams every 2.5 m across and 3 m along, a cornice round the
	# walls, and in each coffer a glowing recess; a downlight in the middle eight.
	# The office's north wall is the power room's (F.MERCER_PLANT_WALL); past its
	# return the stair's alcove runs on to the room's own north wall.
	var pw := F.MERCER_PLANT_WALL
	var ret := F.MERCER_PLANT_EAST + 0.05
	var beams := ArtMesh.new()
	var bh := 0.22
	var dark := WALNUT.darkened(0.25)
	for v in [-3.0, 0.0, 3.0]:
		beams.box(at.call(0.0, v, ceil - bh / 2.0), Vector3(hu * 2.0 - 0.38, bh, 0.16), WALNUT.darkened(0.1), 0.0, ["top"])
	for u in [-2.5, 0.0, 2.5]:
		beams.box(at.call(u, (pw + hv) / 2.0, ceil - bh / 2.0), Vector3(0.16, bh, hv - pw - 0.38), WALNUT.darkened(0.1), 0.0, ["top"])
	# The cornice round the walls: the far wall's runs on into the alcove.
	beams.box(at.call(hu - 0.105, 0.0, ceil - bh / 2.0), Vector3(0.16, bh, hv * 2.0 - 0.05), dark, 0.0, ["top"])
	beams.box(at.call(-hu + 0.105, (pw + hv) / 2.0, ceil - bh / 2.0), Vector3(0.16, bh, hv - pw - 0.05), dark, 0.0, ["top"])
	beams.box(at.call(0.0, hv - 0.105, ceil - bh / 2.0), Vector3(hu * 2.0 - 0.37, bh, 0.16), dark, 0.0, ["top"])
	beams.box(at.call((-hu + ret) / 2.0, pw + 0.105, ceil - bh / 2.0), Vector3(ret + hu - 0.37, bh, 0.16), dark, 0.0, ["top"])
	beams.box(at.call((ret + hu) / 2.0, -hv + 0.105, ceil - bh / 2.0), Vector3(hu - ret - 0.37, bh, 0.16), dark, 0.0, ["top"])
	beams.commit(dress, "MercerBeams", true, 0.55, 0.05)
	var cells_u := [[-hu + 0.185, -2.58], [-2.42, -0.08], [0.08, 2.42], [2.58, hu - 0.185]]
	var cells_v := [[pw + 0.185, -3.08], [-2.92, -0.08], [0.08, 2.92], [3.08, hv - 0.185]]
	for i in 4:
		for j in 4:
			if i == 3 and j == 0:
				continue  # the hatch's coffer: its plate and frame
			var cu: Vector2 = Vector2(cells_u[i][0], cells_u[i][1])
			var cv: Vector2 = Vector2(cells_v[j][0], cells_v[j][1])
			var mu := (cu.x + cu.y) / 2.0
			var mv := (cv.x + cv.y) / 2.0
			var recess := Greybox.panel(dress, at.call(mu, mv, ceil - 0.006), Vector3(absf(cu.y - cu.x) - 0.06, 0.004, absf(cv.y - cv.x) - 0.06), Color(0.55, 0.36, 0.2), 0.45)
			recess.name = "MercerCoffer"
			if j == 1 or j == 2:
				var ring := ArtMesh.new()
				var can: Vector3 = at.call(mu, mv, ceil - 0.008)
				ring.rod(can, can - Vector3(0, 0.05, 0), 0.12, BRASS, 12, true)
				ring.commit(dress, "MercerDownlightRing", false, 0.25, 0.8)
				Greybox.panel(dress, can - Vector3(0, 0.054, 0), Vector3(0.15, 0.004, 0.15), Color(1.0, 0.86, 0.6), 3.0)
				var light := SpotLight3D.new()
				light.name = "MercerDownlight"
				light.position = can - Vector3(0, 0.09, 0)
				light.rotation_degrees.x = -90.0
				light.spot_range = 9.0
				light.spot_angle = 58.0
				light.spot_attenuation = 0.4
				light.light_energy = 4.0
				light.light_color = GLOW
				dress.add_child(light)
	# The coffers' glow on the upper walls: a soft wash near each wall, high up.
	for p in [Vector2(-hu + 0.9, 0.0), Vector2(hu - 0.9, 0.0), Vector2(0.0, pw + 0.9), Vector2(0.0, hv - 0.9)]:
		var wash := OmniLight3D.new()
		wash.name = "MercerWash"
		wash.position = at.call(p.x, p.y, ceil - 0.9)
		wash.omni_range = 5.5
		wash.omni_attenuation = 1.2
		wash.light_energy = 0.8
		wash.light_color = GLOW
		dress.add_child(wash)
	# Sconces on the wall up the stair, brass plates and warm glass, unlit by the hub.
	for k in 2:
		var v: float = [1.5, -1.5][k]
		var tread := F.MERCER_LANDING_Y * (F.MERCER_STAIR_FOOT - v) / (F.MERCER_STAIR_FOOT - F.MERCER_STAIR_TOP)
		var sb := ArtMesh.new()
		var plate: Vector3 = at.call(hu - 0.031, v, tread + 1.7)
		sb.box(plate, Vector3(0.02, 0.24, 0.14), BRASS)
		sb.rod(plate, plate - back * 0.12, 0.012, BRASS, 6)
		sb.commit(dress, "MercerSconce", false, 0.25, 0.8)
		var shade := Greybox.panel(dress, plate - back * 0.15 + Vector3(0, 0.05, 0), Vector3(0.12, 0.16, 0.12), Color(1.0, 0.88, 0.66), 2.0)
		shade.name = "MercerSconceGlass"


## His power room (Augustine 2026-12-23: "designed with the building, not like he moved
## things into it"): a strip along the north wall behind a flush walnut wall
## (F.MERCER_PLANT_WALLS, solid blocks level_3 builds), one framed opening whose six
## louvred bi-fold leaves stand folded back at the jambs (it was left open), a
## painted plant room with its own low ceiling and bulkhead lights; inside, a fixed
## standby set on a concrete plinth with its flue into the wall, a steel rack of
## battery cells (blank number plates), a switchboard over it with brass meters and
## knife switches, and his supplies on shelves at each end. The credenza stands in
## a lit recess in the wall. No words.
const PLANT_PAINT := Color(0.62, 0.62, 0.56)
const PLANT_FLOOR := Color(0.36, 0.37, 0.35)
const GENSET := Color(0.2, 0.31, 0.23)
const RACK_STEEL := Color(0.3, 0.31, 0.33)
const CELL := Color(0.14, 0.18, 0.16)
const SLATE := Color(0.11, 0.12, 0.13)

static func _mercer_plant(level: LevelBase, dress: Node3D) -> void:
	var geo := level.geo
	var host: String = level.data.host
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var hu := F.SAFE_ROOM_SIZE.x / 2.0 - 0.1
	var hv := F.SAFE_ROOM_SIZE.z / 2.0 - 0.1
	var pw := F.MERCER_PLANT_WALL
	var inner := pw - F.MERCER_PLANT_THICK  # the wall's face in the power room
	var east := F.MERCER_PLANT_EAST - 0.05  # the return's face in the power room
	var op := Vector2(F.MERCER_PLANT_DOOR.x - F.MERCER_PLANT_DOOR.y / 2.0, F.MERCER_PLANT_DOOR.x + F.MERCER_PLANT_DOOR.y / 2.0)  # its doorway
	var oh := F.MERCER_PLANT_DOOR_H
	var west := F.MERCER_PLANT_WEST + 0.05  # its west wall's face
	var rc := F.MERCER_CREDENZA_RECESS
	var rh := F.MERCER_CREDENZA_RECESS_H
	var rback := F.MERCER_CREDENZA_RECESS_BACK + F.MERCER_PLANT_THICK
	var room := ArtMesh.new()
	# Its floor painted concrete, its walls painted, a low ceiling.
	var mu := (east + west) / 2.0
	var lu := east - west
	var mv := (inner - hv) / 2.0
	var lv := inner + hv
	var ch := F.MERCER_PLANT_CEILING
	room.box(at.call(mu, mv, 0.003), Vector3(lu, 0.006, lv), PLANT_FLOOR, 0.0, ["bottom"])
	room.box(at.call(mu, -hv + 0.003, ch / 2.0), Vector3(lu - 0.01, ch, 0.006), PLANT_PAINT)
	room.box(at.call(mu, mv, ch + 0.03), Vector3(lu, 0.06, lv), PLANT_PAINT.lightened(0.1), 0.0, ["top"])
	for run in [[west, op.x], [op.y, east]]:
		room.box(at.call((run[0] + run[1]) / 2.0, inner - 0.003, ch / 2.0), Vector3(run[1] - run[0] - 0.01, ch, 0.006), PLANT_PAINT)
	room.box(at.call(east - 0.003, mv, ch / 2.0), Vector3(0.006, ch, lv - 0.01), PLANT_PAINT)
	room.box(at.call(west + 0.003, mv, ch / 2.0), Vector3(0.006, ch, lv - 0.01), PLANT_PAINT)
	# A brass threshold where the carpet meets its floor.
	room.box(at.call((op.x + op.y) / 2.0, pw - F.MERCER_PLANT_THICK / 2.0, 0.004), Vector3(op.y - op.x - 0.02, 0.008, F.MERCER_PLANT_THICK), BRASS.darkened(0.35), 0.0, ["bottom"])
	room.commit(dress, "MercerPlantRoom", true, 0.85)
	# Bulkhead lights on its ceiling, one over the plant and one over his shelves.
	for p in [Vector2(0.9, -5.0)]:
		var lamp := ArtMesh.new()
		var fit: Vector3 = at.call(p.x, p.y, F.MERCER_PLANT_CEILING - 0.035)
		lamp.box(fit, Vector3(0.34, 0.07, 0.2), RACK_STEEL)
		lamp.commit(dress, "MercerBulkhead", false, 0.5, 0.4)
		Greybox.panel(dress, fit - Vector3(0, 0.04, 0), Vector3(0.26, 0.01, 0.13), Color(1.0, 0.94, 0.8), 2.0).name = "MercerBulkheadGlass"
		var light := OmniLight3D.new()
		light.name = "MercerPlantLight"
		light.position = fit - Vector3(0, 0.25, 0)
		light.omni_range = 4.0
		light.light_energy = 1.1
		light.light_color = Color(1.0, 0.92, 0.78)
		dress.add_child(light)
	_m_genset(level, dress)
	_m_battery_rack(level, dress)
	_m_switchboard(dress, at)
	for f in F.MERCER_PLANT_FIXTURES:
		var mid: Vector3 = f[1]
		var block := _block(geo, f[0], at.call(mid.x, mid.z, mid.y))
		if block == null:
			continue
		ArtDress.hide_block(block)
		_m_plant_shelf(dress, block.position, f[2], int(mid.x * 10.0))
	var door: Node3D = level.get("plant_door")
	if door:
		ArtDress.hide_block(door)  # its plain leaf: drawn in walnut, both faces
		_m_door_leaf(door, Vector3(0, 0, 1), Vector3(F.SIDE_ROOMS[host].back.x, 0, 0), F.MERCER_PLANT_DOOR.y, oh, true)
	# The doorway's walnut casing with a brass bead, and its linings.
	var case := ArtMesh.new()
	var shine := ArtMesh.new()
	var face := pw + 0.022  # prouder than the panelling
	for u in [op.x - 0.04, op.y + 0.04]:
		case.box(at.call(u, face, oh / 2.0 + 0.04), Vector3(0.08, oh + 0.08, 0.04), WALNUT.darkened(0.3))
	case.box(at.call((op.x + op.y) / 2.0, face, oh + 0.04), Vector3(op.y - op.x, 0.08, 0.04), WALNUT.darkened(0.3))
	for u in [op.x + 0.005, op.y - 0.005]:
		case.box(at.call(u, pw - F.MERCER_PLANT_THICK / 2.0, oh / 2.0), Vector3(0.01, oh, F.MERCER_PLANT_THICK - 0.004), WALNUT)
	case.box(at.call((op.x + op.y) / 2.0, pw - F.MERCER_PLANT_THICK / 2.0, oh - 0.004), Vector3(op.y - op.x - 0.02, 0.008, F.MERCER_PLANT_THICK - 0.004), WALNUT)
	for u in [op.x - 0.005, op.y + 0.005]:
		shine.box(at.call(u, face + 0.021, oh / 2.0), Vector3(0.01, oh, 0.004), BRASS)  # a brass bead inside the casing
	shine.box(at.call((op.x + op.y) / 2.0, face + 0.021, oh + 0.005), Vector3(op.y - op.x + 0.02, 0.01, 0.004), BRASS)
	# The credenza's recess: lined in walnut, cased like the opening, lit from its top.
	for u in [rc.x - 0.04, rc.y + 0.04]:
		case.box(at.call(u, face, rh / 2.0 + 0.04), Vector3(0.08, rh + 0.08, 0.04), WALNUT.darkened(0.3))
	case.box(at.call((rc.x + rc.y) / 2.0, face, rh + 0.04), Vector3(rc.y - rc.x, 0.08, 0.04), WALNUT.darkened(0.3))
	case.box(at.call((rc.x + rc.y) / 2.0, rback + 0.004, rh / 2.0), Vector3(rc.y - rc.x - 0.01, rh - 0.01, 0.008), WALNUT)
	for u in [rc.x + 0.004, rc.y - 0.004]:
		case.box(at.call(u, (rback + pw) / 2.0, rh / 2.0), Vector3(0.008, rh - 0.01, pw - rback - 0.01), WALNUT)
	case.box(at.call((rc.x + rc.y) / 2.0, (rback + pw) / 2.0, rh - 0.004), Vector3(rc.y - rc.x - 0.02, 0.008, pw - rback - 0.01), WALNUT)
	shine.box(at.call((rc.x + rc.y) / 2.0, rback + 0.0115, 1.05), Vector3(rc.y - rc.x - 0.03, 0.035, 0.007), BRASS)
	case.commit(dress, "MercerCasing", true, 0.6, 0.05)
	shine.commit(dress, "MercerCasingBrass", false, 0.3, 0.75)
	Greybox.panel(dress, at.call((rc.x + rc.y) / 2.0, (rback + pw) / 2.0, rh - 0.012), Vector3(rc.y - rc.x - 0.3, 0.006, 0.08), Color(1.0, 0.86, 0.6), 2.0).name = "MercerRecessLight"


## The standby set on its plinth: a skid on concrete, the engine block with its
## radiator toward the opening, the alternator and its control box, the silencer
## and flue up and into the north wall.
static func _m_genset(level: LevelBase, dress: Node3D) -> void:
	var host: String = level.data.host
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var g := F.MERCER_GENERATOR
	var s := F.MERCER_GENERATOR_SIZE
	var block := _block(level.geo, "Generator", at.call(g.x, g.y, s.y / 2.0))
	if block == null:
		return
	ArtDress.hide_block(block)
	var body := ArtMesh.new()
	var steel := ArtMesh.new()
	var hv := F.SAFE_ROOM_SIZE.z / 2.0 - 0.1
	body.box(at.call(g.x, g.y, 0.06), Vector3(s.x, 0.12, s.z), Color(0.5, 0.5, 0.47), 0.0, ["bottom"])  # the plinth
	for dv in [-0.36, 0.36]:
		steel.box(at.call(g.x, g.y + dv, 0.16), Vector3(s.x - 0.12, 0.08, 0.08), RACK_STEEL)  # the skid's rails
	body.box(at.call(g.x - 0.18, g.y, 0.52), Vector3(0.62, 0.62, 0.64), GENSET)  # the engine
	body.box(at.call(g.x - 0.18, g.y, 0.9), Vector3(0.46, 0.08, 0.4), GENSET.darkened(0.2))  # its rocker cover
	body.box(at.call(g.x - 0.56, g.y, 0.6), Vector3(0.1, 0.8, 0.9), GENSET.darkened(0.1))  # the radiator
	body.box(at.call(g.x - 0.615, g.y, 0.6), Vector3(0.012, 0.66, 0.76), Color(0.12, 0.12, 0.12))  # its core
	steel.rod(at.call(g.x + 0.12, g.y, 0.55), at.call(g.x + 0.6, g.y, 0.55), 0.3, GENSET.darkened(0.15), 12, true)  # the alternator
	body.box(at.call(g.x + 0.36, g.y, 0.98), Vector3(0.38, 0.26, 0.4), GENSET.darkened(0.05))  # its control box
	for k in 2:
		var dial: Vector3 = at.call(g.x + 0.28 + k * 0.16, g.y + 0.2, 0.99)
		steel.rod(dial, dial + Vector3(0, 0, 0.012), 0.05, BRASS, 10, true)
		body.box(dial + Vector3(0, 0, 0.0135), Vector3(0.07, 0.07, 0.002), CARD)
	# The silencer and the flue: up from the engine and into the north wall.
	var up: Vector3 = at.call(g.x - 0.18, g.y - 0.1, 0.91)
	var bend: Vector3 = at.call(g.x - 0.18, g.y - 0.1, 2.35)
	steel.rod(up, at.call(g.x - 0.18, g.y - 0.1, 1.5), 0.05, Color(0.2, 0.2, 0.2), 10)
	steel.rod(at.call(g.x - 0.18, g.y - 0.1, 1.5), at.call(g.x - 0.18, g.y - 0.1, 2.1), 0.12, Color(0.32, 0.32, 0.3), 12, true)  # the silencer
	steel.rod(at.call(g.x - 0.18, g.y - 0.1, 2.1), bend, 0.06, Color(0.2, 0.2, 0.2), 10)
	steel.rod(bend, at.call(g.x - 0.18, -hv + 0.02, 2.35), 0.06, Color(0.2, 0.2, 0.2), 10)
	steel.box(at.call(g.x - 0.18, -hv + 0.013, 2.35), Vector3(0.24, 0.24, 0.012), RACK_STEEL)  # its thimble in the wall
	body.commit(dress, "MercerGenset", true, 0.6, 0.1)
	steel.commit(dress, "MercerGensetSteel", true, 0.45, 0.6)


## The battery rack's three bays: a steel frame with two shelves of cells, each with
## its terminals, a blank number plate, and brass links along each row; the main
## leads up to the switchboard.
static func _m_battery_rack(level: LevelBase, dress: Node3D) -> void:
	var host: String = level.data.host
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var s := F.MERCER_BATTERY_SIZE
	var frame := ArtMesh.new()
	var cells := ArtMesh.new()
	var links := ArtMesh.new()
	for i in 3:
		var b := F.MERCER_BATTERY + Vector2(F.MERCER_BATTERY_STEP * i, 0)
		var block := _block(level.geo, "Battery", at.call(b.x, b.y, s.y / 2.0))
		if block == null:
			continue
		ArtDress.hide_block(block)
		var hx := s.x / 2.0 - 0.02
		var hz := s.z / 2.0 - 0.02
		for du in [-hx, hx]:
			for dv in [-hz, hz]:
				frame.box(at.call(b.x + du, b.y + dv, (s.y - 0.03) / 2.0), Vector3(0.03, s.y - 0.03, 0.03), RACK_STEEL)
		for y in [0.08, 0.62]:
			frame.box(at.call(b.x, b.y, y), Vector3(s.x - 0.08, 0.03, s.z - 0.08), RACK_STEEL.darkened(0.15))
			for k in 4:
				var cu := b.x - 0.255 + k * 0.17
				var floor_y: float = y + 0.015
				cells.box(at.call(cu, b.y, floor_y + 0.15), Vector3(0.15, 0.3, 0.34), CELL)
				cells.box(at.call(cu, b.y, floor_y + 0.31), Vector3(0.155, 0.02, 0.345), Color(0.22, 0.22, 0.2))  # its lid
				cells.box(at.call(cu, b.y + 0.1726, floor_y + 0.2), Vector3(0.05, 0.03, 0.004), BRASS)  # its plate, blank
				for t in [-0.04, 0.04]:
					links.rod(at.call(cu + t, b.y - 0.05, floor_y + 0.32), at.call(cu + t, b.y - 0.05, floor_y + 0.36), 0.014, BRASS, 6, true)
				if k < 3:
					links.box(at.call(cu + 0.085, b.y - 0.05, floor_y + 0.365), Vector3(0.1, 0.01, 0.025), BRASS)  # the link to the next
		frame.box(at.call(b.x, b.y, s.y - 0.015), Vector3(s.x - 0.04, 0.03, s.z - 0.04), RACK_STEEL)
	# The main leads, from the rack's top up into the switchboard.
	var lead_u := F.MERCER_BATTERY.x + F.MERCER_BATTERY_STEP
	for du in [-0.12, 0.12]:
		links.rod(at.call(lead_u + du, F.MERCER_BATTERY.y - 0.18, s.y), at.call(lead_u + du, F.MERCER_BATTERY.y - 0.18, 1.42), 0.016, Color(0.1, 0.1, 0.1), 6)
	frame.commit(dress, "MercerRack", true, 0.5, 0.5)
	cells.commit(dress, "MercerRackCells", true, 0.3, 0.1)
	links.commit(dress, "MercerRackBrass", false, 0.3, 0.75)


## The switchboard on the north wall over the rack: a slate panel in a steel frame,
## a row of brass-rimmed meters, a row of knife switches on porcelain, all closed,
## and its conduits up into the ceiling.
static func _m_switchboard(dress: Node3D, at: Callable) -> void:
	var hv := F.SAFE_ROOM_SIZE.z / 2.0 - 0.1
	var mid_u := F.MERCER_BATTERY.x + F.MERCER_BATTERY_STEP
	var w := 2.2
	var bottom := 1.42
	var h := 1.06
	var face := -hv + 0.1
	var board := ArtMesh.new()
	var shine := ArtMesh.new()
	board.box(at.call(mid_u, -hv + 0.0535, bottom + h / 2.0), Vector3(w, h, 0.093), RACK_STEEL)
	board.box(at.call(mid_u, face + 0.004, bottom + h / 2.0), Vector3(w - 0.08, h - 0.08, 0.008), SLATE)
	for k in 4:
		var dial: Vector3 = at.call(mid_u - 0.75 + k * 0.5, face + 0.008, bottom + 0.78)
		shine.rod(dial, dial + Vector3(0, 0, 0.03), 0.09, BRASS, 14, true)
		board.box(dial + Vector3(0, 0, 0.0315), Vector3(0.12, 0.12, 0.002), CARD)
		board.box(dial + Vector3(0.015, 0.01, 0.0335), Vector3(0.05, 0.005, 0.002), Color(0.08, 0.08, 0.08), 0.0)
	for k in 5:
		var sw: Vector3 = at.call(mid_u - 0.8 + k * 0.4, face + 0.008, bottom + 0.34)
		board.box(sw + Vector3(0, 0, 0.012), Vector3(0.14, 0.24, 0.024), Color(0.88, 0.86, 0.8))  # porcelain
		for dx in [-0.035, 0.035]:
			shine.box(sw + Vector3(dx, 0, 0.04), Vector3(0.012, 0.2, 0.03), BRASS)  # the blades, closed
		shine.rod(sw + Vector3(-0.045, 0.09, 0.055), sw + Vector3(0.045, 0.09, 0.055), 0.008, BRASS, 6)
		board.box(sw + Vector3(0, 0.09, 0.085), Vector3(0.03, 0.03, 0.06), Color(0.06, 0.06, 0.06))  # its handle
	for du in [-0.8, 0.0, 0.8]:
		board.rod(at.call(mid_u + du, -hv + 0.05, bottom + h), at.call(mid_u + du, -hv + 0.05, F.MERCER_PLANT_CEILING), 0.022, RACK_STEEL.lightened(0.1), 8)
	board.commit(dress, "MercerSwitchboard", true, 0.5, 0.3)
	shine.commit(dress, "MercerSwitchboardBrass", false, 0.3, 0.75)


## A run of plain fixed shelving, painted with the room, his supplies on it: boxes,
## water, tins.
static func _m_plant_shelf(dress: Node3D, center: Vector3, s: Vector3, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1970 + salt
	var shelf := ArtMesh.new()
	var stock := ArtMesh.new()
	var paint := PLANT_PAINT.darkened(0.35)
	var base := center - Vector3(0, s.y / 2.0, 0)
	var w := s.x / 2.0
	var d := s.z / 2.0
	for x in [-w + 0.02, w - 0.02]:
		shelf.box(base + Vector3(x, s.y / 2.0, 0), Vector3(0.04, s.y, s.z), paint)
	var levels := [0.1, 0.6, 1.1, 1.6, 1.97]
	for y in levels:
		shelf.box(base + Vector3(0, y, 0), Vector3(s.x - 0.08, 0.025, s.z - 0.02), paint)
	for n in 4:
		var y: float = levels[n] + 0.0125
		var x := -w + 0.08
		while true:
			var kind := rng.randi_range(0, 2)
			var bw := rng.randf_range(0.25, 0.4) if kind == 0 else 0.3
			if x + bw > w - 0.06:
				break
			if kind == 0:
				var bh := rng.randf_range(0.18, 0.32)
				stock.box(base + Vector3(x + bw / 2.0, y + bh / 2.0, rng.randf_range(-0.03, 0.03)), Vector3(bw, bh, s.z - 0.12), BOX_TONES[rng.randi_range(0, BOX_TONES.size() - 1)])
				x += bw + 0.04
			elif kind == 1:
				for j in 3:
					stock.rod(base + Vector3(x + 0.05 + j * 0.1, y, -d + 0.15), base + Vector3(x + 0.05 + j * 0.1, y + 0.3, -d + 0.15), 0.04, Color(0.7, 0.8, 0.86), 8, true)
				x += 0.34
			else:
				for j in 4:
					stock.rod(base + Vector3(x + 0.04 + j * 0.08, y, 0.05), base + Vector3(x + 0.04 + j * 0.08, y + 0.11, 0.05), 0.035, Color(0.62, 0.6, 0.55), 8, true)
				x += 0.36
	shelf.commit(dress, "MercerPlantShelf", true, 0.7)
	stock.commit(dress, "MercerPlantStock", true, 0.7)


## The door from the vault, on his side: a walnut skin with two raised panels, a
## brass knob and kick plate (on the door, so they swing with it), and a walnut
## casing round the doorway to match the panels.
static func _mercer_door(level: LevelBase, dress: Node3D) -> void:
	var door: Node3D = level.get("safe_door")
	if door == null:
		return
	var host: String = level.data.host
	var back: Vector3 = F.SIDE_ROOMS[host].back
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var dh := F.MERCER_DOOR.y
	var dw := F.MERCER_DOOR.x
	_m_door_leaf(door, Vector3(back.x, 0, 0), Vector3(0, 0, 1), dw, dh, false)
	var hu := F.SAFE_ROOM_SIZE.x / 2.0 - 0.1
	var v0 := F.MERCER_DOOR_AT - dw / 2.0
	var v1 := F.MERCER_DOOR_AT + dw / 2.0
	var case := ArtMesh.new()
	var off := -hu + 0.022
	for v in [v0 - 0.04, v1 + 0.04]:
		case.box(at.call(off, v, (dh + 0.08) / 2.0), Vector3(0.04, dh + 0.08, 0.08), WALNUT.darkened(0.3))
	case.box(at.call(off, F.MERCER_DOOR_AT, dh + 0.04), Vector3(0.04, 0.08, dw), WALNUT.darkened(0.3))
	case.commit(dress, "MercerDoorCasing", true, 0.6, 0.05)


## A panelled walnut leaf drawn on a door, in its own frame so it swings with it:
## `n` the way the face looks (his side), `a` along it toward the latch edge.
## `whole` draws the leaf itself with both faces (the door's own look hidden);
## otherwise a skin on the `n` face of the door's own 0.08 m leaf. Two raised
## panels, a brass knob and kick plate on each face drawn.
static func _m_door_leaf(door: Node3D, n: Vector3, a: Vector3, dw: float, dh: float, whole: bool) -> void:
	var leaf := ArtMesh.new()
	var shine := ArtMesh.new()
	var up := Vector3.UP
	var sz := func(along: float, high: float, thick: float) -> Vector3: return (a * along + up * high + n * thick).abs()
	var skin := 0.035 if whole else 0.061  # each drawn face's offset from the door's middle
	if whole:
		leaf.box(Vector3.ZERO, sz.call(dw - 0.01, dh - 0.01, 0.07), WALNUT)
	else:
		leaf.box(n * 0.056, sz.call(dw - 0.02, dh - 0.02, 0.01), WALNUT)
	for f in ([1.0, -1.0] if whole else [1.0]):
		var o: Vector3 = n * f
		for p in [[0.45, 0.9], [-0.5, 0.65]]:
			leaf.box(o * (skin + 0.004) + up * p[0], sz.call(dw - 0.3, p[1], 0.006), WALNUT.lightened(0.06))
			leaf.box(o * (skin + 0.002) + up * p[0], sz.call(dw - 0.26, p[1] + 0.04, 0.003), WALNUT.darkened(0.35))  # its moulding
		shine.box(o * (skin + 0.002) + up * (0.12 - dh / 2.0), sz.call(dw - 0.1, 0.2, 0.004), BRASS)  # the kick plate
		var knob: Vector3 = o * skin + up * -0.1 + a * (dw / 2.0 - 0.12)
		shine.box(knob + o * 0.002, sz.call(0.05, 0.16, 0.004), BRASS)
		shine.rod(knob, knob + o * 0.05, 0.01, BRASS, 8)
		shine.rod(knob + o * 0.05, knob + o * 0.08, 0.03, BRASS, 12, true)
	leaf.commit(door, "MercerLeaf", true, 0.6, 0.05)
	shine.commit(door, "MercerLeafBrass", false, 0.3, 0.75)


## His stair in walnut: the treads level_3 builds (hidden) drawn as walnut with brass
## nosings on two walnut stringers, and the landing faced in walnut with a brass edge.
static func _mercer_stair_look(level: LevelBase, dress: Node3D) -> void:
	var host: String = level.data.host
	var at := func(u: float, v: float, y := 0.0) -> Vector3: return F.safe_at(host, u, v, y)
	var box := F.safe_room(host).grow(0.1)
	var wood := ArtMesh.new()
	var shine := ArtMesh.new()
	var u := F.MERCER_STAIR_U
	var w := F.MERCER_STAIR_W
	var foot := F.MERCER_STAIR_FOOT
	var top := F.MERCER_STAIR_TOP
	var rise := F.MERCER_LANDING_Y
	var run := (foot - top) / 16.0
	for b in level.geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("StairMercer") and box.has_point(Vector2(b.position.x, b.position.z)):
			ArtDress.hide_block(b)
	for i in 16:
		var y := rise * float(i + 1) / 16.0
		var front := foot - run * i
		wood.box(at.call(u - 0.01, front - run / 2.0, y - 0.03), Vector3(w - 0.04, 0.05, run - 0.01), WALNUT.lightened(0.08))
		shine.box(at.call(u - 0.01, front - 0.018, y - 0.007), Vector3(w - 0.06, 0.02, 0.03), BRASS)
	var a: Vector3 = at.call(0.0, foot, 0.0)
	var b2: Vector3 = at.call(0.0, top, rise)
	var along := (b2 - a).normalized()
	var side := Vector3.UP.cross(along).normalized()
	var up := along.cross(side)
	if up.y < 0.0:
		up = -up
	var basis := Basis(side, up, side.cross(up))
	for du in [-0.42, 0.4]:
		var p: Vector3 = (at.call(u + du, foot, 0.0) + at.call(u + du, top, rise)) / 2.0 - up * 0.17
		wood.oriented_box(p, Vector3(0.07, 0.22, a.distance_to(b2) - 0.1), WALNUT.darkened(0.15), basis)
	# The landing, faced.
	var north := -F.SAFE_ROOM_SIZE.z / 2.0 + 0.1
	var slab := _block(level.geo, "SlabMercerLanding", at.call(u, (top + north) / 2.0, rise - 0.1))
	if slab:
		ArtDress.hide_block(slab)
	wood.box(at.call(u - 0.015, (top + north) / 2.0, rise - 0.1), Vector3(w - 0.03, 0.2, top - north - 0.004), WALNUT.darkened(0.1))
	wood.box(at.call(u - 0.015, (top + north) / 2.0, rise + 0.004), Vector3(w - 0.05, 0.008, top - north - 0.02), WALNUT.lightened(0.08), 0.0, ["bottom"])
	shine.box(at.call(u - w / 2.0 - 0.008, (top + north) / 2.0, rise - 0.012), Vector3(0.012, 0.025, top - north - 0.02), BRASS)
	wood.commit(dress, "MercerStairWood", true, 0.55, 0.05)
	shine.commit(dress, "MercerStairBrass", false, 0.3, 0.75)


## The bookcase: walnut bays floor to near the brass line, six shelves of manuals and
## ring binders (blank labels, no words), a brass rail along the top.
static func _m_bookcase(fw: Frame, fb: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	fw.box(Vector3(0, 0, -d + 0.01), Vector3(s.x, s.y, 0.02), WALNUT.darkened(0.35))
	fw.box(Vector3(0, h - 0.02, 0), Vector3(s.x, 0.04, s.z), WALNUT)
	fw.box(Vector3(0, -h + 0.05, 0.0), Vector3(s.x - 0.04, 0.1, s.z - 0.04), WALNUT.darkened(0.5))
	var bays := 6
	var bay := (s.x - 0.04) / bays
	for k in bays + 1:
		fw.box(Vector3(-w + 0.02 + k * bay, 0, 0.01), Vector3(0.035, s.y - 0.04, s.z - 0.02), WALNUT)
	var shelves := [0.1, 0.55, 1.0, 1.45, 1.9, 2.35]
	for sy in shelves:
		fw.box(Vector3(0, -h + sy, 0.01), Vector3(s.x - 0.04, 0.025, s.z - 0.02), WALNUT)
	var binders := [Color(0.12, 0.16, 0.3), Color(0.35, 0.1, 0.08), Color(0.24, 0.28, 0.16), Color(0.1, 0.1, 0.1), Color(0.55, 0.42, 0.26), Color(0.82, 0.8, 0.74)]
	for k in bays:
		var x0 := -w + 0.02 + k * bay + 0.025
		var x1 := x0 + bay - 0.05
		for sy in shelves:
			var floor_y: float = -h + sy + 0.0125
			var room: float = (0.42 if sy < 2.35 else s.y - 2.35 - 0.06)
			var x := x0
			var kind := rng.randi_range(0, 2)
			while x < x1 - 0.03:
				if rng.randf() < 0.04:
					x += rng.randf_range(0.1, 0.25)
					continue
				if rng.randf() < 0.08:
					kind = rng.randi_range(0, 2)
				var front := d - 0.035
				if kind == 0:  # ring binders, a blank label and a finger hole on each spine
					var bw := rng.randf_range(0.055, 0.08)
					if x + bw > x1:
						break
					var bh := minf(0.31, room - 0.02)
					var col: Color = binders[rng.randi_range(0, binders.size() - 1)]
					fw.box(Vector3(x + bw / 2.0, floor_y + bh / 2.0, front - 0.14), Vector3(bw, bh, 0.28), col)
					fw.box(Vector3(x + bw / 2.0, floor_y + bh * 0.66, front + 0.0015), Vector3(bw * 0.62, 0.07, 0.003), CARD)
					fw.box(Vector3(x + bw / 2.0, floor_y + bh * 0.25, front + 0.0015), Vector3(bw * 0.3, 0.025, 0.003), col.darkened(0.6))
					x += bw + 0.002
				elif kind == 1:  # manuals, thin and of a set
					var bw := rng.randf_range(0.02, 0.045)
					if x + bw > x1:
						break
					var bh := minf(rng.randf_range(0.22, 0.29), room - 0.02)
					fw.box(Vector3(x + bw / 2.0, floor_y + bh / 2.0, front - 0.11), Vector3(bw, bh, 0.22), BOOK_TONES[rng.randi_range(0, BOOK_TONES.size() - 1)])
					x += bw + 0.002
				else:  # a stack lying flat, a brass bookend after it
					if x + 0.3 > x1:
						kind = 0
						continue
					for n in rng.randi_range(3, 6):
						var th := rng.randf_range(0.025, 0.05)
						fw.box(Vector3(x + 0.14, floor_y + n * 0.05 + th / 2.0, front - 0.12), Vector3(0.26, th, 0.22), BOOK_TONES[rng.randi_range(0, BOOK_TONES.size() - 1)])
					fb.box(Vector3(x + 0.29, floor_y + 0.08, front - 0.1), Vector3(0.008, 0.16, 0.12), BRASS)
					x += 0.31
					kind = rng.randi_range(0, 1)
	fb.rod(Vector3(-w + 0.1, h - 0.16, d + 0.05), Vector3(w - 0.1, h - 0.16, d + 0.05), 0.015, BRASS)  # the library rail
	for k in bays + 1:
		fb.rod(Vector3(-w + 0.02 + k * bay, h - 0.16, d + 0.002), Vector3(-w + 0.02 + k * bay, h - 0.16, d + 0.05), 0.01, BRASS)


## A walnut credenza on brass legs: four doors, a long top with his things on it.
static func _m_credenza(fw: Frame, fb: Frame, s: Vector3) -> void:
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	fw.box(Vector3(0, h - 0.015, 0), Vector3(s.x, 0.03, s.z), WALNUT.lightened(0.06))
	fw.box(Vector3(0, 0.025, -0.005), Vector3(s.x - 0.02, 0.61, s.z - 0.01), WALNUT.darkened(0.2))
	var dw := (s.x - 0.06) / 4.0
	for k in 4:
		var cx := -w + 0.03 + dw * (k + 0.5)
		fw.box(Vector3(cx, 0.025, d - 0.006), Vector3(dw - 0.012, 0.57, 0.008), WALNUT)
		fb.box(Vector3(cx + (dw / 2.0 - 0.05) * (1.0 if k % 2 == 0 else -1.0), 0.1, d + 0.006), Vector3(0.014, 0.14, 0.014), BRASS)
	for x in [-w + 0.07, w - 0.07]:
		for z in [-d + 0.07, d - 0.07]:
			fb.rod(Vector3(x, -h, z), Vector3(x, -h + 0.09, z), 0.016, BRASS)
	# On it: three binders lying flat, a brass tray with a desk clock, a walnut box.
	for n in 3:
		fw.box(Vector3(-w + 0.3, h + 0.018 + n * 0.036, -0.02), Vector3(0.3, 0.035, 0.27), [Color(0.12, 0.16, 0.3), Color(0.35, 0.1, 0.08), Color(0.1, 0.1, 0.1)][n])
	fb.box(Vector3(0.1, h + 0.008, 0.0), Vector3(0.42, 0.016, 0.28), BRASS)
	fb.rod(Vector3(0.1, h + 0.016, -0.03), Vector3(0.1, h + 0.016 + 0.13, -0.03), 0.012, BRASS)
	fb.rod(Vector3(0.1, h + 0.2, -0.05), Vector3(0.1, h + 0.2, 0.0), 0.07, BRASS)
	fw.box(Vector3(0.1, h + 0.2, 0.004), Vector3(0.09, 0.09, 0.004), CARD)  # its face
	fw.box(Vector3(0.1, h + 0.215, 0.0075), Vector3(0.006, 0.035, 0.003), Color(0.08, 0.08, 0.08))
	fw.box(Vector3(0.112, h + 0.2, 0.0075), Vector3(0.028, 0.005, 0.003), Color(0.08, 0.08, 0.08))
	fw.box(Vector3(w - 0.3, h + 0.05, -0.02), Vector3(0.26, 0.1, 0.18), WALNUT.lightened(0.1))
	fb.box(Vector3(w - 0.3, h + 0.07, 0.072), Vector3(0.04, 0.02, 0.006), BRASS)


## A 1970s club lounge chair in cognac leather: a deep seat, rolled arms with walnut
## caps, a buttoned back, on brass feet.
static func _m_lounge(fw: Frame, fl: Frame, fb: Frame, s: Vector3) -> void:
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	for x in [-w + 0.08, w - 0.08]:
		for z in [-d + 0.08, d - 0.08]:
			fb.rod(Vector3(x, -h, z), Vector3(x, -h + 0.08, z), 0.02, BRASS)
	fl.box(Vector3(0, -h + 0.165, 0), Vector3(s.x, 0.17, s.z), LEATHER.darkened(0.2))
	fl.box(Vector3(0, -h + 0.31, 0.04), Vector3(s.x - 0.26, 0.12, s.z - 0.12), LEATHER)  # the cushion
	for x in [-w + 0.065, w - 0.065]:
		fl.box(Vector3(x, -h + 0.42, 0.0), Vector3(0.13, 0.34, s.z - 0.04), LEATHER.darkened(0.08))
		fw.box(Vector3(x, -h + 0.6, 0.0), Vector3(0.14, 0.024, s.z - 0.02), WALNUT)
	fl.box(Vector3(0, -h + 0.55, -d + 0.08), Vector3(s.x - 0.26, 0.6, 0.16), LEATHER.darkened(0.05))
	for bx in [-0.15, 0.0, 0.15]:
		for by in [0.45, 0.6, 0.75]:
			fl.box(Vector3(bx, -h + by, -d + 0.161), Vector3(0.02, 0.02, 0.003), LEATHER.darkened(0.5))


## A low walnut table with a smoked glass top on brass legs, a shelf under it, an
## ashtray and a tumbler on top.
static func _m_table(fw: Frame, fb: Frame, s: Vector3) -> void:
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	fw.box(Vector3(0, h - 0.025, 0), Vector3(s.x, 0.05, s.z), WALNUT)
	fw.box(Vector3(0, h - 0.0015, 0), Vector3(s.x - 0.1, 0.006, s.z - 0.1), SMOKED)
	fw.box(Vector3(0, -h + 0.1, 0), Vector3(s.x - 0.12, 0.02, s.z - 0.12), WALNUT.darkened(0.2))
	fw.box(Vector3(-0.15, -h + 0.125, 0.02), Vector3(0.3, 0.02, 0.22), Color(0.7, 0.62, 0.48))  # a magazine, face down
	for x in [-w + 0.05, w - 0.05]:
		for z in [-d + 0.05, d - 0.05]:
			fb.rod(Vector3(x, -h, z), Vector3(x, h - 0.05, z), 0.015, BRASS)
	fb.rod(Vector3(0.25, h + 0.002, 0.05), Vector3(0.25, h + 0.03, 0.05), 0.065, BRASS)
	fw.rod(Vector3(-0.2, h + 0.002, -0.08), Vector3(-0.2, h + 0.09, -0.08), 0.035, Color(0.78, 0.82, 0.82))


## His drinks cart: a brass frame on castors, two walnut trays with brass galleries,
## a decanter and glasses on top, bottles below, an ice bucket.
static func _m_cart(fw: Frame, fb: Frame, s: Vector3) -> void:
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	for x in [-w + 0.03, w - 0.03]:
		for z in [-d + 0.03, d - 0.03]:
			fb.rod(Vector3(x, -h + 0.07, z), Vector3(x, h - 0.12, z), 0.012, BRASS)
			fw.rod(Vector3(x - 0.02, -h + 0.04, z), Vector3(x + 0.02, -h + 0.04, z), 0.04, Color(0.08, 0.08, 0.08))
	for y in [h - 0.14, -h + 0.22]:
		fw.box(Vector3(0, y, 0), Vector3(s.x - 0.02, 0.02, s.z - 0.02), WALNUT)
		fb.box(Vector3(0, y + 0.035, d - 0.012), Vector3(s.x - 0.02, 0.006, 0.006), BRASS)
		fb.box(Vector3(0, y + 0.035, -d + 0.012), Vector3(s.x - 0.02, 0.006, 0.006), BRASS)
	fb.rod(Vector3(w, h - 0.1, -d + 0.05), Vector3(w + 0.08, h - 0.05, -d + 0.05), 0.01, BRASS)
	fb.rod(Vector3(w, h - 0.1, d - 0.05), Vector3(w + 0.08, h - 0.05, d - 0.05), 0.01, BRASS)
	fb.rod(Vector3(w + 0.08, h - 0.05, -d + 0.05), Vector3(w + 0.08, h - 0.05, d - 0.05), 0.012, BRASS)  # the handle
	var top := h - 0.13
	var amber := Color(0.55, 0.28, 0.08)
	var glass := Color(0.78, 0.82, 0.82)
	fw.rod(Vector3(-0.22, top, 0.0), Vector3(-0.22, top + 0.16, 0.0), 0.055, amber)  # the decanter
	fw.rod(Vector3(-0.22, top + 0.16, 0.0), Vector3(-0.22, top + 0.24, 0.0), 0.02, glass)
	fw.rod(Vector3(-0.22, top + 0.24, 0.0), Vector3(-0.22, top + 0.28, 0.0), 0.032, glass)
	fw.box(Vector3(-0.06, top + 0.07, -0.08), Vector3(0.09, 0.14, 0.09), amber.lightened(0.1))  # a square one
	for k in 4:
		fw.rod(Vector3(0.06 + (k % 2) * 0.09, top, 0.04 + (k / 2) * 0.09 - 0.05), Vector3(0.06 + (k % 2) * 0.09, top + 0.085, 0.04 + (k / 2) * 0.09 - 0.05), 0.032, glass)
	fb.rod(Vector3(0.28, top, -0.02), Vector3(0.28, top + 0.16, -0.02), 0.075, BRASS)  # the ice bucket
	var low := -h + 0.23
	for k in 4:
		var x := -0.27 + k * 0.17
		var col: Color = [Color(0.1, 0.25, 0.12), Color(0.4, 0.2, 0.06), Color(0.85, 0.85, 0.8), Color(0.1, 0.25, 0.12)][k]
		fw.rod(Vector3(x, low, 0.0), Vector3(x, low + 0.22, 0.0), 0.04, col)
		fw.rod(Vector3(x, low + 0.22, 0.0), Vector3(x, low + 0.3, 0.0), 0.014, col)


## The tower in section, framed: a walnut frame with a brass fillet and a cream mat,
## the building's storeys inked over a ground line, its two basements, the mast,
## and one riser in red from the bottom to near the top, a small red room off it
## between two storeys. A brass picture light over it. `facing` turns its face into
## the room (0: +z).
static func _tower_picture(dress: Node3D, at: Vector3, facing: float) -> void:
	var m := ArtMesh.new()
	var b := ArtMesh.new()
	var f := Frame.new(m, at, facing)
	var fb := Frame.new(b, at, facing)
	var W := 1.0
	var H := 2.0
	for k in 4:
		var side := k < 2
		var sg := -1.0 if k % 2 == 0 else 1.0
		f.box(Vector3(sg * (W / 2.0 - 0.035), 0, 0) if side else Vector3(0, sg * (H / 2.0 - 0.035), 0), Vector3(0.07, H, 0.04) if side else Vector3(W, 0.07, 0.04), WALNUT.darkened(0.15))
	fb.box(Vector3(0, 0, 0.012), Vector3(W - 0.12, H - 0.12, 0.004), BRASS)
	var mat_z := 0.0155
	f.box(Vector3(0, 0, mat_z), Vector3(W - 0.15, H - 0.15, 0.003), Color(0.88, 0.85, 0.76))
	var ink := Color(0.14, 0.16, 0.24)
	var red := Color(0.72, 0.1, 0.07)
	var z1 := mat_z + 0.0015 + 0.003  # the ink, on the mat (a few mm proud: from across the room it must not flicker)
	var z2 := z1 + 0.003  # the red over it
	var ground := -0.72
	var storey := 0.05
	var floors := 28
	var tw := 0.48
	var tx := -0.05
	f.box(Vector3(0, ground, z1), Vector3(W - 0.3, 0.008, 0.0012), ink)
	for side in [-1.0, 1.0]:
		f.box(Vector3(tx + side * tw / 2.0, ground + floors * storey / 2.0 - storey, z1), Vector3(0.009, (floors + 2) * storey, 0.0012), ink)
	for k in range(-2, floors + 1):
		f.box(Vector3(tx, ground + k * storey, z1), Vector3(tw, 0.0045 if k != 0 else 0.008, 0.0012), ink)
	f.box(Vector3(tx, ground + floors * storey + 0.08, z1), Vector3(0.007, 0.16, 0.0012), ink)  # the mast
	var rx := tx + tw / 2.0 - 0.07
	f.box(Vector3(rx, ground - 2 * storey + (floors * storey - 0.02 + 2 * storey) / 2.0, z2), Vector3(0.018, floors * storey - 0.02 + 2 * storey, 0.0012), red)
	f.box(Vector3(rx + 0.045, ground + 18.5 * storey, z2), Vector3(0.08, storey * 0.7, 0.0012), red)  # his room, between floors
	for k in [2, 6, 10, 14, 18, 22, 26]:
		f.box(Vector3(rx - 0.025, ground + k * storey + storey * 0.5, z2), Vector3(0.05, 0.007, 0.0012), red)
	# The picture light: a brass hood on an arm over the frame.
	fb.rod(Vector3(0, H / 2.0 + 0.04, 0.005), Vector3(0, H / 2.0 + 0.06, 0.12), 0.01, BRASS)
	fb.rod(Vector3(-0.3, H / 2.0 + 0.06, 0.13), Vector3(0.3, H / 2.0 + 0.06, 0.13), 0.03, BRASS)
	m.commit(dress, "MercerPicture", true, 0.6, 0.05)
	b.commit(dress, "MercerPictureBrass", true, 0.25, 0.8)
	var glow := Greybox.panel(dress, f.c + f.b * Vector3(0, H / 2.0 + 0.025, 0.13), Vector3(0.5, 0.004, 0.03), Color(1.0, 0.9, 0.7), 2.0)
	glow.basis = f.b
	glow.name = "MercerPictureLight"


## His daybed, from its middle on the floor: tufted oxblood leather on a walnut rail
## and brass legs, a buttoned back along its south side, a bolster at one end. The
## cushion's top is 0.395, just under the note.
static func _daybed(dress: Node3D, p: Vector3) -> void:
	var w := ArtMesh.new()
	var l := ArtMesh.new()
	var b := ArtMesh.new()
	var hide := Color(0.36, 0.12, 0.08)
	for fx in [-0.88, 0.88]:
		for fz in [-0.34, 0.34]:
			b.rod(p + Vector3(fx, 0, fz), p + Vector3(fx, 0.15, fz), 0.02, BRASS, 8, true)
	w.box(p + Vector3(0, 0.185, 0), Vector3(1.9, 0.07, 0.8), WALNUT)
	l.box(p + Vector3(0, 0.3075, 0), Vector3(1.86, 0.175, 0.76), hide)
	# Tufting: buttons in a diamond.
	for i in 7:
		for j in 3:
			if (i + j) % 2 != 0:
				continue
			var bx := -0.75 + i * 0.25
			var bz := -0.24 + j * 0.24
			l.box(p + Vector3(bx, 0.3955, bz), Vector3(0.024, 0.001, 0.024), hide.darkened(0.55))
	l.box(p + Vector3(0, 0.56, 0.33), Vector3(1.86, 0.34, 0.1), hide.darkened(0.06))  # the back
	for bx in [-0.6, -0.2, 0.2, 0.6]:
		l.box(p + Vector3(bx, 0.6, 0.2785), Vector3(0.024, 0.024, 0.003), hide.darkened(0.55))
	l.rod(p + Vector3(0.8, 0.475, -0.33), p + Vector3(0.8, 0.475, 0.26), 0.08, hide.darkened(0.1), 12, true)  # the bolster
	w.commit(dress, "MercerDaybedWood", true, 0.55, 0.05)
	l.commit(dress, "MercerDaybedLeather", true, 0.35, 0.0)
	b.commit(dress, "MercerDaybedBrass", true, 0.25, 0.8)


## His chair: a high-backed executive swivel chair in oxblood leather, buttoned, on a
## five-star brass base (from its middle on the floor; it faces the desk, north).
static func _swivel_chair(dress: Node3D, p: Vector3, turn := 0.0) -> void:
	var l := ArtMesh.new()
	var b := ArtMesh.new()
	var r := Basis(Vector3.UP, deg_to_rad(turn))
	var q := func(v: Vector3) -> Vector3: return p + r * v
	for k in 5:
		var a := TAU * k / 5.0 + PI / 2.0
		var tip := Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3)
		b.rod(q.call(Vector3(0, 0.08, 0)), q.call(tip), 0.018, BRASS, 6)
		b.rod(q.call(tip - Vector3(0, 0.02, 0)), q.call(tip - Vector3(0, 0.05, 0)), 0.025, Color(0.08, 0.08, 0.08), 6, true)
	b.rod(q.call(Vector3(0, 0.08, 0)), q.call(Vector3(0, 0.41, 0)), 0.03, BRASS, 8)
	b.oriented_box(q.call(Vector3(0, 0.415, 0)), Vector3(0.36, 0.02, 0.36), Color(0.15, 0.15, 0.15), r)
	l.oriented_box(q.call(Vector3(0, 0.475, 0)), Vector3(0.54, 0.1, 0.52), OXBLOOD, r)
	l.oriented_box(q.call(Vector3(0, 0.88, 0.24)), Vector3(0.52, 0.66, 0.1), OXBLOOD.darkened(0.05), r)
	l.rod(q.call(Vector3(-0.26, 1.21, 0.24)), q.call(Vector3(0.26, 1.21, 0.24)), 0.055, OXBLOOD, 10, true)
	for bx in [-0.14, 0.0, 0.14]:
		for by in [0.7, 0.86, 1.02]:
			l.oriented_box(q.call(Vector3(bx, by, 0.1885)), Vector3(0.022, 0.022, 0.003), OXBLOOD.darkened(0.55), r)
	for sx in [-1.0, 1.0]:
		l.oriented_box(q.call(Vector3(sx * 0.3, 0.68, 0.02)), Vector3(0.07, 0.05, 0.4), OXBLOOD.darkened(0.1), r)
		b.rod(q.call(Vector3(sx * 0.3, 0.52, 0.1)), q.call(Vector3(sx * 0.3, 0.655, 0.1)), 0.012, BRASS, 6)
	l.commit(dress, "MercerChairLeather", true, 0.35, 0.0)
	b.commit(dress, "MercerChairBrass", true, 0.25, 0.8)


## A banker's lamp on his desk: a brass foot and stem, a green glass shade lying along
## the desk, lit warm underneath.
static func _bankers_lamp(dress: Node3D, p: Vector3, along: Vector3) -> void:
	var b := ArtMesh.new()
	b.box(p + Vector3(0, 0.012, 0), Vector3(0.12, 0.024, 0.18) if absf(along.x) < 0.5 else Vector3(0.18, 0.024, 0.12), BRASS)
	b.rod(p + Vector3(0, 0.024, 0), p + Vector3(0, 0.32, 0), 0.01, BRASS, 6)
	b.rod(p + Vector3(0, 0.32, 0), p + Vector3(0, 0.34, 0.08), 0.008, BRASS, 6)
	b.commit(dress, "MercerLampBrass", true, 0.25, 0.8)
	var g := ArtMesh.new()
	var shade := p + Vector3(0, 0.35, 0.08)
	g.rod(shade - along * 0.16, shade + along * 0.16, 0.06, Color(0.06, 0.32, 0.16), 12, true)
	g.commit(dress, "MercerLampShade", false, 0.15, 0.0)
	var glow := Greybox.panel(dress, shade - Vector3(0, 0.055, 0), Vector3(0.26, 0.004, 0.05) if absf(along.x) > 0.5 else Vector3(0.05, 0.004, 0.26), GLOW, 2.5)
	glow.name = "MercerLampGlow"
	var light := OmniLight3D.new()
	light.name = "MercerLamp"
	light.position = shade - Vector3(0, 0.1, 0)
	light.omni_range = 2.2
	light.light_energy = 0.7
	light.light_color = GLOW
	dress.add_child(light)


# --- Kept rooms' furniture ---------------------------------------------------------------

const BOOK_TONES: Array[Color] = [Color(0.45, 0.12, 0.1), Color(0.14, 0.22, 0.38), Color(0.16, 0.3, 0.2), Color(0.55, 0.45, 0.3), Color(0.2, 0.18, 0.16), Color(0.62, 0.55, 0.42), Color(0.35, 0.16, 0.22), Color(0.72, 0.68, 0.6)]

## Draws a furniture block's piece in its own frame: `at` and `size` are local (x along
## its length, y up, z toward its front), the frame centred on the block's middle.
class Frame:
	var m: ArtMesh
	var c: Vector3
	var b: Basis
	func _init(mesh: ArtMesh, center: Vector3, yaw: float) -> void:
		m = mesh
		c = center
		b = Basis(Vector3.UP, deg_to_rad(yaw))
	func box(at: Vector3, size: Vector3, color: Color) -> void:
		m.oriented_box(c + b * at, size, color, b)
	func rod(p: Vector3, q: Vector3, r: float, color: Color) -> void:
		m.rod(c + b * p, c + b * q, r, color, 6, true)


## Every F.FURNITURE block, hidden and drawn as what it is, one mesh each (the
## compatibility renderer lights a mesh by its nearest few lights).
static func _furniture(level: LevelBase, dress: Node3D) -> void:
	var n := 0
	var chests := 0
	var game := level.get_node_or_null("/root/Game")
	var duct_drawer := duct_drawer_for(int(game.run_seed) if game else 0)
	for f in F.FURNITURE:
		var kind: String = f[0]
		var block := _block(level.geo, kind, f[1])
		if block == null:
			continue
		ArtDress.hide_block(block)
		var size: Vector3 = f[2]
		var yaw: float = f[3]
		var turned := absf(absf(yaw) - 90.0) < 1.0
		var local := Vector3(size.z, size.y, size.x) if turned else size
		var m := ArtMesh.new()
		var fr := Frame.new(m, block.position, yaw)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1800 + n
		match kind:
			"Bookcase": _bookcase(fr, local, rng)
			"MagazineRack": _magazine_rack(fr, local, rng)
			"PlanChest": _plan_chest(fr, local)
			"MapChest":
				_map_chest(dress, block.position, yaw, local, chests, duct_drawer, rng)
				chests += 1
			"Baler": _baler(fr, local)
			"ShredShelf": _shred_shelf(fr, local, rng)
			"RollCage": _roll_cage(fr, local, rng)
			"BoxPallet": _box_pallet(fr, local, rng)
			"Workbench": _workbench(fr, local)
			"ShredSacks": _sacks(fr, local, rng)
			"FicheCarousel": _fiche_carousel(fr, local, rng)
			"FicheTable": _fiche_table(fr, local, rng)
		m.commit(dress, kind + "Art", true, 0.7, 0.15 if kind in ["Baler", "ShredShelf", "RollCage", "FicheCarousel"] else 0.0)
		n += 1


## Oak reference shelving: sides, a back, five shelves and a bay every metre or so,
## full of books of every height, a gap here and there.
static func _bookcase(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := Color(0.42, 0.29, 0.18)
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	fr.box(Vector3(0, 0, -d + 0.01), Vector3(s.x, s.y, 0.02), wood.darkened(0.25))  # back
	fr.box(Vector3(0, h - 0.02, 0), Vector3(s.x, 0.04, s.z), wood)  # top
	fr.box(Vector3(0, -h + 0.04, 0.01), Vector3(s.x - 0.04, 0.08, s.z - 0.02), wood.darkened(0.4))  # plinth
	var bays := maxi(1, int(round(s.x / 1.0)))
	var bay := (s.x - 0.04) / bays
	for k in bays + 1:
		fr.box(Vector3(-w + 0.02 + k * bay, 0, 0.01), Vector3(0.03, s.y - 0.04, s.z - 0.02), wood)
	var shelves := [0.1, 0.5, 0.9, 1.3, 1.7]
	for sy in shelves:
		fr.box(Vector3(0, -h + sy, 0.01), Vector3(s.x - 0.04, 0.025, s.z - 0.02), wood)
	for k in bays:
		var x0 := -w + 0.02 + k * bay + 0.02
		var x1 := x0 + bay - 0.04
		for sy in shelves:
			var x := x0 + 0.005
			var top: float = 0.36 if sy < 1.7 else (s.y - 1.7 - 0.06)
			while x < x1 - 0.03:
				var bw := rng.randf_range(0.022, 0.06)
				if x + bw > x1:
					break
				if rng.randf() < 0.05:
					x += rng.randf_range(0.08, 0.2)  # a gap: someone has it out
					continue
				var bh := minf(rng.randf_range(0.2, 0.33), top - 0.02)
				var bd := rng.randf_range(0.2, 0.27)
				var front := d - 0.03 - rng.randf_range(0.0, 0.03)
				fr.box(Vector3(x + bw / 2.0, -h + sy + 0.0125 + bh / 2.0, front - bd / 2.0), Vector3(bw, bh, bd), BOOK_TONES[rng.randi_range(0, BOOK_TONES.size() - 1)])
				x += bw + 0.003


## A periodicals rack: three sloping shelves of magazines, faces out.
static func _magazine_rack(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := Color(0.42, 0.29, 0.18)
	var h := s.y / 2.0
	var d := s.z / 2.0
	for side in [-1.0, 1.0]:
		fr.box(Vector3(side * (s.x / 2.0 - 0.015), 0, 0), Vector3(0.03, s.y, s.z), wood)
	fr.box(Vector3(0, 0, -d + 0.01), Vector3(s.x - 0.06, s.y, 0.02), wood.darkened(0.25))
	for t in 3:
		var y := -h + 0.2 + t * 0.36
		var z := d - 0.06 - t * 0.12
		fr.box(Vector3(0, y, z), Vector3(s.x - 0.06, 0.02, 0.08), wood)
		fr.box(Vector3(0, y + 0.03, z + 0.035), Vector3(s.x - 0.06, 0.05, 0.01), wood)
		for k in 5:
			var mx := -s.x / 2.0 + 0.2 + k * 0.3
			fr.box(Vector3(mx, y + 0.15, z - 0.01), Vector3(0.21, 0.28, 0.008), BOOK_TONES[rng.randi_range(0, BOOK_TONES.size() - 1)].lightened(0.15))


## A plan chest: wide, shallow drawers for maps and drawings, a brass pull on each.
static func _plan_chest(fr: Frame, s: Vector3) -> void:
	var steel := Color(0.48, 0.5, 0.48)
	var d := s.z / 2.0
	fr.box(Vector3(0, 0, -0.01), Vector3(s.x, s.y, s.z - 0.02), steel)
	for k in 6:
		var y := -s.y / 2.0 + 0.1 + k * 0.13
		fr.box(Vector3(0, y + 0.06, d - 0.005), Vector3(s.x - 0.08, 0.11, 0.01), steel.lightened(0.1))
		fr.box(Vector3(0, y + 0.06, d + 0.006), Vector3(0.3, 0.02, 0.012), Color(0.72, 0.58, 0.3))
	fr.rod(Vector3(-0.5, s.y / 2.0 + 0.04, 0.1), Vector3(0.45, s.y / 2.0 + 0.04, 0.05), 0.04, CARD)  # a rolled plan


## The map room's plan chests (Y8): steel cases of five wide drawers on a plinth,
## a brass pull on each. Every drawer opens (Openable) and holds a few building
## drawings, no words on any; one drawer of the fifteen, by the run seed
## (`duct_drawer`, counted chest by chest from the top), holds the floor's own
## ventilation plan: its rooms drawn true to how the floor lies, the crawlable ducts
## (ArchiveVents.RUNS) as bands and their grilles (ArchiveVents.OPENINGS) as squares.
const MAP_CHESTS := 3
const MAP_DRAWERS := 5
const MAP_TRAVEL := 0.85
const MAP_STEEL := Color(0.42, 0.47, 0.46)
## The duct plan's scale (1:80), and the floor's middle it is drawn round.
const DUCT_SCALE := 0.0125
const DUCT_MIDDLE := Vector2(0.0, -25.0)
const WHITEPRINT := Color(0.9, 0.9, 0.85)
const WHITEPRINT_LINE := Color(0.24, 0.3, 0.52)
const BLUEPRINT := Color(0.17, 0.27, 0.5)
const BLUEPRINT_LINE := Color(0.84, 0.88, 0.93)

## Which of the map room's drawers holds the duct plan on run `seed`: chest by
## chest (F.FURNITURE's order), top drawer first.
static func duct_drawer_for(seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["map room ducts", seed])
	return rng.randi_range(0, MAP_CHESTS * MAP_DRAWERS - 1)


static func _map_chest(dress: Node3D, at: Vector3, yaw: float, s: Vector3, index: int, duct_drawer: int, rng: RandomNumberGenerator) -> void:
	var chest := Node3D.new()
	chest.name = "MapChest"
	chest.position = at
	chest.rotation_degrees.y = yaw
	dress.add_child(chest, true)
	var h := s.y / 2.0
	var w := s.x / 2.0
	var d := s.z / 2.0
	var top := h - 0.03
	var low := -h + 0.09
	var row := (top - low) / MAP_DRAWERS
	var m := ArtMesh.new()
	m.box(Vector3(0, h - 0.015, 0), Vector3(s.x, 0.03, s.z), MAP_STEEL)  # the top
	for sx in [-1.0, 1.0]:
		m.box(Vector3(sx * (w - 0.015), (top + low) / 2.0, 0), Vector3(0.03, top - low, s.z), MAP_STEEL)
	m.box(Vector3(0, (top + low) / 2.0, -d + 0.01), Vector3(s.x - 0.06, top - low, 0.02), MAP_STEEL.darkened(0.3))  # the back
	m.box(Vector3(0, low - 0.01, 0), Vector3(s.x - 0.06, 0.02, s.z - 0.04), MAP_STEEL.darkened(0.3))  # the floor of the case
	m.box(Vector3(0, -h + 0.034, -0.02), Vector3(s.x - 0.06, 0.068, s.z - 0.08), Color(0.16, 0.16, 0.17))  # the plinth, set back
	for k in range(1, MAP_DRAWERS):
		m.box(Vector3(0, top - k * row, -0.02), Vector3(s.x - 0.06, 0.006, s.z - 0.08), MAP_STEEL.darkened(0.3))  # dust panels
	m.commit(chest, "Case", true, 0.6, 0.2)
	for k in range(MAP_DRAWERS - 1, -1, -1):  # bottom first, as ArtProps' cabinets (ArtProps.drawers_of)
		var y := top - row * (k + 0.5)
		var drawer := Openable.make(chest, "plans%d" % k, "drawer", Vector3(0, y, d), Vector3(s.x - 0.1, row - 0.01, 0.04), Vector3(0, y, 0))
		drawer.travel = MAP_TRAVEL
		_aim_only(drawer)
		var dm := ArtMesh.new()
		var fw := s.x - 0.08
		dm.box(Vector3(0, 0, d - 0.004), Vector3(fw, row - 0.008, 0.012), MAP_STEEL.lightened(0.12))  # its front
		dm.box(Vector3(0, row * 0.22, d + 0.009), Vector3(0.3, 0.02, 0.016), BRASS)  # its pull
		# Its box, a centimetre behind the front.
		var bd := s.z - 0.12
		var bz := d - 0.02 - bd / 2.0
		var inner := MAP_STEEL.darkened(0.15)
		var floor_y := -row / 2.0 + 0.012
		dm.box(Vector3(0, floor_y - 0.004, bz), Vector3(fw - 0.04, 0.008, bd), inner)
		for sx in [-1.0, 1.0]:
			dm.box(Vector3(sx * (fw / 2.0 - 0.024), floor_y + 0.04, bz), Vector3(0.008, 0.08, bd), inner)
		dm.box(Vector3(0, floor_y + 0.04, bz - bd / 2.0 + 0.004), Vector3(fw - 0.04, 0.08, 0.008), inner)
		var sheet := Vector3(1.1, 0.0008, 0.82)
		var ducts := index * MAP_DRAWERS + k == duct_drawer
		var sheets := 1 + rng.randi_range(1, 3)
		for j in sheets:
			var at_y := floor_y + 0.0006 + j * 0.0014
			var off := Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.02, 0.02)) if j < sheets - 1 else Vector3.ZERO
			var blue := rng.randf() < 0.4 and not (ducts and j == sheets - 1)
			dm.box(Vector3(0, at_y, bz) + off, sheet, BLUEPRINT if blue else WHITEPRINT)
			if j == sheets - 1:
				var paper := Vector3(0, at_y + sheet.y / 2.0, bz)
				if ducts:
					_duct_plan(dm, paper, sheet)
				else:
					_drawing(dm, paper, sheet, BLUEPRINT_LINE if blue else WHITEPRINT_LINE, rng)
		dm.commit(drawer.part, "Drawer", false, 0.75, 0.1)
		if ducts:
			drawer.set_meta("duct_plan", true)


## A line on a drawing, from `a` to `b` (on the paper, in its plane), on layer `layer`
## (each 1.2 mm above the paper, so crossing colours never share a face).
static func _ink(m: ArtMesh, paper: Vector3, a: Vector2, b: Vector2, width: float, color: Color, layer := 1) -> void:
	var mid := (a + b) / 2.0
	var size := Vector3(absf(b.x - a.x) + width, 0.0006, absf(b.y - a.y) + width)
	m.box(paper + Vector3(mid.x, 0.0012 * layer, mid.y), size, color, 0.0, ["bottom"])


static func _ink_rect(m: ArtMesh, paper: Vector3, r: Rect2, width: float, color: Color, layer := 1) -> void:
	var p := r.position
	var q := r.end
	_ink(m, paper, p, Vector2(q.x, p.y), width, color, layer)
	_ink(m, paper, Vector2(p.x, q.y), q, width, color, layer)
	_ink(m, paper, p, Vector2(p.x, q.y), width, color, layer)
	_ink(m, paper, Vector2(q.x, p.y), q, width, color, layer)


## Where a point on the floor's plan (x, z) lands on the duct plan's paper: drawn
## as the floor lies, for a reader at the drawer facing into the chest (east), so the
## paper's x runs along the floor's z and its far edge is the floor's east side.
static func _on_plan(p: Vector2) -> Vector2:
	return Vector2((p.y - DUCT_MIDDLE.y) * DUCT_SCALE, -(p.x - DUCT_MIDDLE.x) * DUCT_SCALE)


static func _plan_rect(r: Rect2) -> Rect2:
	var a := _on_plan(r.position)
	var b := _on_plan(r.end)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


## The floor's ventilation plan: every room's walls, the crawlable ducts filled in
## pale blue between darker edges, the grilles as dark squares, the fan a ring.
static func _duct_plan(m: ArtMesh, paper: Vector3, sheet: Vector3) -> void:
	_ink_rect(m, paper, Rect2(-sheet.x / 2.0 + 0.025, -sheet.z / 2.0 + 0.025, sheet.x - 0.05, sheet.z - 0.05), 0.004, WHITEPRINT_LINE, 1)  # the border
	var rooms: Array = F.rooms().values()
	for room in F.SIDE_ROOMS:
		rooms.append(F.side_room(room))
	for r in rooms:
		_ink_rect(m, paper, _plan_rect(r), 0.0025, WHITEPRINT_LINE, 2)
	var duct := Color(0.62, 0.7, 0.84)
	var edge := Color(0.18, 0.24, 0.46)
	var width := (ArchiveVents.INNER.x + 0.2) * DUCT_SCALE
	for run in ArchiveVents.RUNS:
		var a := _on_plan(run[0])
		var b := _on_plan(run[1])
		_ink(m, paper, a, b, width, duct, 1)
		var across := Vector2(0, width / 2.0) if absf(b.x - a.x) > absf(b.y - a.y) else Vector2(width / 2.0, 0)
		_ink(m, paper, a + across, b + across, 0.0012, edge, 3)
		_ink(m, paper, a - across, b - across, 0.0012, edge, 3)
	for o in ArchiveVents.OPENINGS:
		var c := _on_plan(o[1])
		var half := Vector2.ONE * ArchiveVents.INNER.x * DUCT_SCALE / 2.0
		_ink(m, paper, c - half, c + half, 0.0, edge, 4)
	# The fan: a bar across the duct each side of it.
	var fan := _on_plan(ArchiveVents.FAN)
	for side in [-1.0, 1.0]:
		var c := fan + Vector2(0, side * 0.004)  # the trunk runs along the paper's y (the floor's x)
		_ink(m, paper, c - Vector2(width / 2.0, 0), c + Vector2(width / 2.0, 0), 0.0012, edge, 4)


## Somebody else's drawing: a floor plan, an elevation or a section, in a border with
## a title block (boxes only, no words).
static func _drawing(m: ArtMesh, paper: Vector3, sheet: Vector3, ink: Color, rng: RandomNumberGenerator) -> void:
	var hx := sheet.x / 2.0 - 0.025
	var hz := sheet.z / 2.0 - 0.025
	_ink_rect(m, paper, Rect2(-hx, -hz, hx * 2.0, hz * 2.0), 0.003, ink)
	var block := Rect2(hx - 0.24, hz - 0.09, 0.24, 0.09)  # the title block, bottom right as you read it
	_ink_rect(m, paper, block, 0.0015, ink)
	for k in 2:
		_ink(m, paper, Vector2(block.position.x, block.position.y + 0.03 * (k + 1)), Vector2(block.end.x, block.position.y + 0.03 * (k + 1)), 0.001, ink)
	var area := Rect2(-hx + 0.06, -hz + 0.06, hx * 2.0 - 0.36, hz * 2.0 - 0.12)
	match rng.randi_range(0, 2):
		0:  # a floor plan: an outline cut into rooms
			var outline := Rect2(area.position + Vector2(rng.randf_range(0, 0.05), rng.randf_range(0, 0.05)), area.size - Vector2(rng.randf_range(0.05, 0.15), rng.randf_range(0.05, 0.12)))
			_ink_rect(m, paper, outline, 0.003, ink)
			for k in rng.randi_range(3, 6):
				var x := rng.randf_range(outline.position.x + 0.05, outline.end.x - 0.05)
				_ink(m, paper, Vector2(x, outline.position.y), Vector2(x, outline.position.y + outline.size.y * rng.randf_range(0.3, 1.0)), 0.0018, ink)
			for k in rng.randi_range(2, 4):
				var z := rng.randf_range(outline.position.y + 0.05, outline.end.y - 0.05)
				_ink(m, paper, Vector2(outline.position.x, z), Vector2(outline.position.x + outline.size.x * rng.randf_range(0.3, 1.0), z), 0.0018, ink)
		1:  # an elevation: storeys and rows of windows over a ground line
			var storeys := rng.randi_range(4, 9)
			var tall := area.size.y / (storeys + 1)
			var front := Rect2(area.position.x + 0.04, area.end.y - tall * storeys, area.size.x - 0.08, tall * storeys)
			_ink(m, paper, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.end.y), 0.003, ink)
			_ink_rect(m, paper, front, 0.0025, ink)
			var bays := rng.randi_range(6, 12)
			for f in storeys:
				var z := front.position.y + tall * f
				if f > 0:
					_ink(m, paper, Vector2(front.position.x, z), Vector2(front.end.x, z), 0.001, ink)
				for b in bays:
					var bw := front.size.x / bays
					_ink_rect(m, paper, Rect2(front.position.x + bw * (b + 0.25), z + tall * 0.25, bw * 0.5, tall * 0.5), 0.001, ink)
		_:  # a section: floor slabs one over another, a stair zigzagging up them
			var storeys := rng.randi_range(3, 6)
			var tall := area.size.y / storeys
			for f in storeys + 1:
				var z := area.position.y + tall * f
				_ink(m, paper, Vector2(area.position.x, z), Vector2(area.end.x, z), 0.004, ink)
			var sx := area.position.x + area.size.x * rng.randf_range(0.2, 0.6)
			for f in storeys:
				var z0 := area.end.y - tall * f
				var x0 := sx + (0.0 if f % 2 == 0 else 0.12)
				var x1 := sx + (0.12 if f % 2 == 0 else 0.0)
				for step in 6:
					var t0 := step / 6.0
					var t1 := (step + 1) / 6.0
					_ink(m, paper, Vector2(lerpf(x0, x1, t0), z0 - tall * t0), Vector2(lerpf(x0, x1, t1), z0 - tall * t0), 0.001, ink)
					_ink(m, paper, Vector2(lerpf(x0, x1, t1), z0 - tall * t0), Vector2(lerpf(x0, x1, t1), z0 - tall * t1), 0.001, ink)


## A vertical baler: a tall steel press, its chamber door with a grille, the ram's
## cylinder on top, a control box and the strapping wire.
static func _baler(fr: Frame, s: Vector3) -> void:
	var green := Color(0.2, 0.32, 0.26)
	var h := s.y / 2.0
	var d := s.z / 2.0
	fr.box(Vector3(0, -0.15, 0), Vector3(s.x, s.y - 0.3, s.z), green)
	fr.box(Vector3(0, h - 0.15, -0.1), Vector3(1.2, 0.3, 1.2), Color(0.3, 0.3, 0.32))
	fr.rod(Vector3(0, h - 0.3, -0.1), Vector3(0, h, -0.1), 0.18, Color(0.6, 0.6, 0.62))
	fr.box(Vector3(-0.15, -0.35, d + 0.01), Vector3(1.2, 1.2, 0.02), green.lightened(0.12))  # the chamber door
	for k in 7:
		fr.box(Vector3(-0.65 + k * 0.17, 0.0, d + 0.025), Vector3(0.03, 0.5, 0.012), Color(0.12, 0.12, 0.12))
	fr.box(Vector3(0.72, 0.1, d + 0.08), Vector3(0.24, 0.36, 0.14), Color(0.68, 0.68, 0.64))
	fr.box(Vector3(0.72, 0.16, d + 0.155), Vector3(0.06, 0.06, 0.01), Color(0.6, 0.1, 0.08))
	for k in 9:
		fr.box(Vector3(-0.8 + k * 0.2, -h + 0.05, d + 0.006), Vector3(0.1, 0.1, 0.01), ArtPalette.SAFETY_YELLOW if k % 2 == 0 else Color(0.08, 0.08, 0.08))
	fr.rod(Vector3(s.x / 2.0 + 0.0, 0.4, 0.3), Vector3(s.x / 2.0 + 0.12, 0.4, 0.3), 0.14, Color(0.55, 0.55, 0.56))  # wire spool


## Steel shelving: spare sacks folded flat, rolls of them, boxes of ties.
static func _shred_shelf(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var w := s.x / 2.0
	var d := s.z / 2.0
	var h := s.y / 2.0
	for x in [-w + 0.02, w - 0.02]:
		for z in [-d + 0.02, d - 0.02]:
			fr.box(Vector3(x, 0, z), Vector3(0.035, s.y, 0.035), ENAMEL)
	for k in 4:
		var y := -h + 0.12 + k * 0.6
		fr.box(Vector3(0, y, 0), Vector3(s.x - 0.08, 0.03, s.z - 0.08), DECK)
		var x := -w + 0.15
		while x < w - 0.45:
			var kind := rng.randi_range(0, 2)
			var size: Vector3 = [Vector3(0.4, 0.12, 0.35), Vector3(0.3, 0.3, 0.3), Vector3(0.36, 0.22, 0.28)][kind]
			var tone: Color = [Color(0.85, 0.86, 0.88), Color(0.78, 0.8, 0.82), BOX_TONES[k % BOX_TONES.size()]][kind]
			fr.box(Vector3(x + size.x / 2.0, y + 0.015 + size.y / 2.0, 0), size, tone)
			x += size.x + rng.randf_range(0.05, 0.2)


## A roll cage: a wire cage on castors, full of archive boxes waiting to be shredded.
static func _roll_cage(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var wire := Color(0.6, 0.62, 0.63)
	var w := s.x / 2.0
	var d := s.z / 2.0
	var h := s.y / 2.0
	fr.box(Vector3(0, -h + 0.14, 0), Vector3(s.x, 0.04, s.z), Color(0.3, 0.3, 0.32))
	for x in [-w + 0.08, w - 0.08]:
		for z in [-d + 0.08, d - 0.08]:
			fr.rod(Vector3(x, -h, z), Vector3(x, -h + 0.12, z), 0.04, Color(0.1, 0.1, 0.1))
	for k in 6:
		var x := -w + 0.01 + k * (s.x - 0.02) / 5.0
		fr.box(Vector3(x, 0.08, d - 0.01), Vector3(0.012, s.y - 0.16, 0.012), wire)
		fr.box(Vector3(x, 0.08, -d + 0.01), Vector3(0.012, s.y - 0.16, 0.012), wire)
	for y in [-0.3, 0.2, h - 0.01]:
		for z in [-d + 0.01, d - 0.01]:
			fr.box(Vector3(0, y, z), Vector3(s.x, 0.012, 0.012), wire)
	for k in 4:
		var y := -h + 0.16 + floori(k / 2.0) * 0.33 + 0.15
		var x := -0.18 if k % 2 == 0 else 0.18
		fr.box(Vector3(x, y, rng.randf_range(-0.04, 0.04)), Vector3(0.34, 0.3, 0.44), BOX_TONES[rng.randi_range(0, BOX_TONES.size() - 1)])


## A pallet of archive boxes, two by two by two, their lids' handholds dark.
static func _box_pallet(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var h := s.y / 2.0
	for k in 3:
		fr.box(Vector3(0, -h + 0.05, -0.4 + k * 0.4), Vector3(s.x, 0.1, 0.12), Color(0.55, 0.42, 0.26))
	fr.box(Vector3(0, -h + 0.12, 0), Vector3(s.x, 0.04, s.z), Color(0.6, 0.47, 0.3))
	for layer in 2:
		for i in 2:
			for j in 2:
				var tone := BOX_TONES[rng.randi_range(0, BOX_TONES.size() - 1)]
				var at := Vector3(-0.3 + i * 0.6, -h + 0.14 + 0.2 + layer * 0.42, -0.24 + j * 0.48)
				fr.box(at, Vector3(0.56, 0.4, 0.44), tone)
				fr.box(at + Vector3(0, 0.08, 0.221), Vector3(0.12, 0.04, 0.004), HOLE)


## The fitter's bench: a thick top, steel legs, a vice, a pegboard of tools behind it.
static func _workbench(fr: Frame, s: Vector3) -> void:
	var w := s.x / 2.0
	var d := s.z / 2.0
	var h := s.y / 2.0
	fr.box(Vector3(0, h - 0.03, 0), Vector3(s.x, 0.06, s.z), Color(0.55, 0.42, 0.28))
	for x in [-w + 0.05, w - 0.05]:
		for z in [-d + 0.05, d - 0.05]:
			fr.box(Vector3(x, -0.03, z), Vector3(0.05, s.y - 0.06, 0.05), Color(0.25, 0.3, 0.4))
	fr.box(Vector3(0, -h + 0.15, 0), Vector3(s.x - 0.1, 0.03, s.z - 0.1), Color(0.25, 0.3, 0.4))
	fr.box(Vector3(w - 0.25, h + 0.07, d - 0.08), Vector3(0.18, 0.14, 0.12), Color(0.2, 0.3, 0.45))  # the vice
	fr.box(Vector3(0, h + 0.55, -d + 0.01), Vector3(s.x, 0.9, 0.02), Color(0.62, 0.52, 0.36))  # pegboard
	var tools := [[-0.6, 0.7, Vector3(0.04, 0.3, 0.02)], [-0.4, 0.65, Vector3(0.22, 0.05, 0.02)], [-0.1, 0.72, Vector3(0.03, 0.25, 0.02)], [0.15, 0.6, Vector3(0.2, 0.2, 0.03)], [0.45, 0.7, Vector3(0.05, 0.32, 0.02)]]
	for t in tools:
		fr.box(Vector3(t[0], h + t[1], -d + 0.035), t[2], Color(0.15, 0.15, 0.16) if t[0] < 0.1 else Color(0.6, 0.12, 0.1))


## Full sacks of shred, tied off, slumped against each other.
static func _sacks(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var h := s.y / 2.0
	var spots := [Vector3(-0.45, 0, -0.35), Vector3(0.4, 0, -0.4), Vector3(-0.4, 0, 0.35), Vector3(0.35, 0, 0.3), Vector3(0, 0.45, 0)]
	for k in spots.size():
		var p: Vector3 = spots[k]
		var tall := rng.randf_range(0.6, 0.8) if k < 4 else 0.42
		fr.box(Vector3(p.x, -h + p.y + tall / 2.0, p.z), Vector3(0.62, tall, 0.6), Color(0.86, 0.88, 0.9) if k % 2 == 0 else Color(0.8, 0.84, 0.88))
		fr.box(Vector3(p.x, -h + p.y + tall + 0.04, p.z), Vector3(0.12, 0.08, 0.12), Color(0.8, 0.82, 0.85))


## A rotary fiche rack: a post and four tiers of fiche pockets round it.
static func _fiche_carousel(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var h := s.y / 2.0
	fr.box(Vector3(0, -h + 0.02, 0), Vector3(0.5, 0.04, 0.5), Color(0.2, 0.2, 0.21))
	fr.rod(Vector3(0, -h + 0.04, 0), Vector3(0, h, 0), 0.025, Color(0.6, 0.6, 0.62))
	for t in 4:
		var y := -h + 0.3 + t * 0.24
		fr.box(Vector3(0, y, 0), Vector3(s.x, 0.012, s.z), Color(0.55, 0.57, 0.6))
		for k in 8:
			var a := TAU * k / 8.0
			var at := Vector3(sin(a), 0, cos(a)) * 0.3 + Vector3(0, y + 0.07, 0)
			fr.box(at, Vector3(0.1, 0.13, 0.004), [CARD, Color(0.9, 0.86, 0.7), Color(0.7, 0.78, 0.9)][rng.randi_range(0, 2)])


## A table of fiche boxes beside the reader-printer, one box open.
static func _fiche_table(fr: Frame, s: Vector3, rng: RandomNumberGenerator) -> void:
	var w := s.x / 2.0
	var d := s.z / 2.0
	var h := s.y / 2.0
	fr.box(Vector3(0, h - 0.015, 0), Vector3(s.x, 0.03, s.z), Color(0.55, 0.42, 0.28))
	for x in [-w + 0.04, w - 0.04]:
		for z in [-d + 0.04, d - 0.04]:
			fr.box(Vector3(x, -0.015, z), Vector3(0.04, s.y - 0.03, 0.04), Color(0.25, 0.25, 0.26))
	var beige := ArtPalette.BEIGE_PLASTIC
	fr.box(Vector3(0.45, h + 0.25, -0.05), Vector3(0.6, 0.5, 0.55), beige)  # the reader-printer
	fr.box(Vector3(0.45, h + 0.32, 0.226), Vector3(0.46, 0.34, 0.004), Color(0.06, 0.08, 0.08))
	for k in 5:
		fr.box(Vector3(-0.7 + k * 0.2, h + 0.06, rng.randf_range(-0.2, 0.2)), Vector3(0.16, 0.12, 0.2), Color(0.25, 0.3, 0.5) if k % 2 == 0 else Color(0.3, 0.3, 0.32))


## Framed prints on a wall (no words): the building going up, the old reading room.
## `at` the frame's middle, `out` the wall's normal (into the room).
static func _prints(dress: Node3D, mesh_name: String, spots: Array, out: Vector3) -> void:
	var tones := [Color(0.55, 0.52, 0.46), Color(0.42, 0.45, 0.48), Color(0.5, 0.44, 0.36)]
	var k := 0
	for at in spots:
		var m := ArtMesh.new()
		var yaw := rad_to_deg(atan2(out.x, out.z))
		var fr := Frame.new(m, at, yaw)
		fr.box(Vector3(0, 0, 0.015), Vector3(0.72, 0.56, 0.03), Color(0.18, 0.14, 0.1))
		fr.box(Vector3(0, 0, 0.031), Vector3(0.62, 0.46, 0.002), CARD)
		fr.box(Vector3(0, 0.02, 0.033), Vector3(0.5, 0.34, 0.002), tones[k % tones.size()])
		fr.box(Vector3(-0.06, -0.02, 0.035), Vector3(0.18, 0.2, 0.002), tones[(k + 1) % tones.size()].darkened(0.3))
		m.commit(dress, mesh_name, false, 0.5)
		k += 1


# --- Staff rooms (west column, north band) ----------------------------------------------

## The staff rooms open tonight, furnished as the night shift left them: a lamp still
## on, a coat on a chair. Solid pieces are blocks in the level (named by one first
## word), drawn here; props are the shared kit's.
static func _staff_rooms(level: LevelBase, dress: Node3D) -> void:
	# Tiles to shoulder height in the restrooms, skirting everywhere else.
	var tiles := ArtPalette.surface("floor_tile", Color(0.92, 0.95, 0.95))
	for k in F.OPEN_STAFF:
		var r: Rect2 = F.STAFF_ROOMS[k][0]
		if k in ["women", "men"]:
			ArtDress.skirting(dress, F.mid(r), F.box_size(r, F.ROOM_H), F.gaps(k), 1.5, tiles)
		else:
			ArtDress.skirting(dress, F.mid(r), F.box_size(r, F.ROOM_H), F.gaps(k))
	var wr: Rect2 = F.STAFF_ROOMS["workroom"][0]
	_prints(dress, "WorkroomPrints", [Vector3(F.east(wr) - 0.1, 1.7, -7.0), Vector3(F.east(wr) - 0.1, 1.7, 1.0)], Vector3.LEFT)
	var cr: Rect2 = F.STAFF_ROOMS["conservation"][0]
	_prints(dress, "ConservationPrints", [Vector3(F.mid(cr).x + 2.5, 1.7, F.south(cr) - 0.1)], Vector3.FORWARD)
	var pr: Rect2 = F.STAFF_ROOMS["processing"][0]
	_prints(dress, "ProcessingPrints", [Vector3(F.west(pr) + 0.1, 1.7, -60.0)], Vector3.RIGHT)
	_prints(dress, "ProcessingPrints", [Vector3(F.east(pr) - 0.1, 1.7, -61.0)], Vector3.LEFT)
	_restroom(level, dress, F.STAFF_ROOMS["women"][0], false)
	_restroom(level, dress, F.STAFF_ROOMS["men"][0], true)
	_workroom(level, dress, F.STAFF_ROOMS["workroom"][0])
	_conservation(level, dress, F.STAFF_ROOMS["conservation"][0])
	_processing(level, dress, F.STAFF_ROOMS["processing"][0])
	_darkroom(level, dress, F.STAFF_ROOMS["darkroom"][0])
	_break_room(level, dress, F.STAFF_ROOMS["break_room"][0])
	_archivist(level, dress, F.STAFF_ROOMS["archivist"][0])
	_janitor(level, dress, F.STAFF_ROOMS["janitor"][0])
	_legal_hold(level, dress, F.STAFF_ROOMS["legal_hold"][0])
	_plant(level, dress, F.STAFF_ROOMS["plant"][0])


## A staff room's furniture block (F.STAFF_FURNITURE), its greybox hidden; the frame
## to draw it in (centre at the block's middle, front toward `yaw`).
static func _solid(level: LevelBase, m: ArtMesh, room: String, label: String, yaw: float, i := 0) -> Frame:
	var center: Vector3 = F.staff_piece(room, label, i)[0]
	_hide(level.geo, label, center)
	return Frame.new(m, center, yaw)


## A desk lamp left on: the model and a small warm light under its shade.
static func _lamp_on(dress: Node3D, at: Vector3, yaw: float) -> void:
	ArtProps.model(dress, "desk_lamp", at, yaw, Vector3.ONE, false)
	var l := OmniLight3D.new()
	l.name = "LampLeftOn"
	l.light_color = ArtPalette.LIGHT_WARM
	l.light_energy = 0.9
	l.omni_range = 4.5
	l.position = at + Vector3(0, 0.35, 0)
	dress.add_child(l)


## A coat slung over a chair back (`at` the chair's seat point, `yaw` the chair's).
static func _coat(m: ArtMesh, at: Vector3, yaw: float, tone: Color) -> void:
	var fr := Frame.new(m, at, yaw)
	fr.box(Vector3(0, 0.38, 0.23), Vector3(0.44, 0.5, 0.05), tone)
	fr.box(Vector3(0, 0.62, 0.21), Vector3(0.4, 0.04, 0.1), tone.darkened(0.15))
	for sx in [-0.17, 0.17]:
		fr.box(Vector3(sx, 0.2, 0.18), Vector3(0.1, 0.42, 0.06), tone.darkened(0.08))


## Restrooms: three stalls on the west wall, basins and a mirror on the far wall,
## a dryer by the door. The men's get two urinals on the shared wall.
static func _restroom(level: LevelBase, dress: Node3D, r: Rect2, men: bool) -> void:
	var m := ArtMesh.new()
	var wx := F.west(r) + 0.1
	var far := F.south(r) - 0.1
	var near := F.north(r) + 0.1
	var tile := Color(0.82, 0.84, 0.8)
	var panel := Color(0.55, 0.6, 0.66) if men else Color(0.62, 0.52, 0.56)
	# Stalls: partitions 1.5 m out from the west wall, raised off the floor.
	var z0 := near + 0.05
	for k in 3:
		var za := z0 + k * 1.3
		ArtDress.visual_only(ArtProps.toilet(dress, Vector3(wx + 0.29, 0, za + 0.65), -90))
		_hide(level.geo, "StallPanel", Vector3(wx + 0.76, 1.05, za + 1.3))
		m.box(Vector3(wx + 0.76, 1.05, za + 1.3), Vector3(1.5, 1.8, 0.03), panel)
		# The front: a post each side of the open door.
		m.box(Vector3(wx + 1.52, 1.05, za + 0.1), Vector3(0.03, 1.8, 0.2), panel)
		m.box(Vector3(wx + 1.52, 1.05, za + 1.2), Vector3(0.03, 1.8, 0.2), panel)
		m.box(Vector3(wx + 1.1, 1.05, za + 0.31), Vector3(0.82, 1.7, 0.025), panel.lightened(0.08), -70.0)  # the door, swung in
	# Basins on the far wall, a mirror over them, the dryer by the door.
	var bz := far - 0.28
	m.box(Vector3(wx + 4.0, 0.84, bz), Vector3(2.6, 0.06, 0.56), Color(0.86, 0.84, 0.8))
	for bx in [wx + 3.3, wx + 4.7]:
		m.box(Vector3(bx, 0.86, bz), Vector3(0.4, 0.03, 0.32), Color(0.95, 0.95, 0.94))
		m.rod(Vector3(bx, 0.87, far - 0.04), Vector3(bx, 0.98, far - 0.1), 0.012, Color(0.75, 0.76, 0.78))
	m.box(Vector3(wx + 4.0, 0.42, bz + 0.2), Vector3(2.6, 0.78, 0.02), tile.darkened(0.1))
	ArtProps.restroom_mirror(dress, Vector3(wx + 4.0, 1.62, far - 0.04), 0, 2.4)
	ArtProps.hand_dryer(dress, Vector3(F.east(r) - 1.0, 1.2, far - 0.035), 0)
	if men:
		for ux in [wx + 4.4, wx + 5.2]:
			m.box(Vector3(ux, 0.75, near + 0.17), Vector3(0.38, 0.6, 0.32), Color(0.93, 0.93, 0.91))
	m.commit(dress, "Restroom", true, 0.25, 0.1)
	Greybox.ceiling_light(level.geo, Vector3(F.mid(r).x + 1.5, F.ROOM_H - 0.02, F.mid(r).z), 6.0, 0.8)


## The records workroom: desks along the west wall (one lamp left on, a coat on its
## chair), two tables pushed together for sorting, filing cabinets by the far wall.
static func _workroom(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var wx := F.west(r) + 0.1
	for z in [-8.0, -5.6]:
		_hide(level.geo, "WorkDesk", Vector3(wx + 0.4, 0.38, z))
		ArtDress.visual_only(ArtProps.desk(dress, Vector3(wx + 0.4, 0, z), -90, 1.5))
		ArtDress.visual_only(ArtProps.office_chair(dress, Vector3(wx + 1.15, 0, z), 90))
	_lamp_on(dress, Vector3(wx + 0.25, 0.76, -8.5), 60.0)
	_coat(m, Vector3(wx + 1.15, 0.46, -8.0), 90.0, Color(0.32, 0.28, 0.22))
	m.box(Vector3(wx + 0.5, 0.8, -7.7), Vector3(0.09, 0.1, 0.09), Color(0.85, 0.85, 0.82))  # a cold coffee
	for z in [-7.0, -5.0]:
		_hide(level.geo, "WorkTable", Vector3(-25.0, 0.38, z))
		ArtDress.visual_only(ArtKit.folding_table(dress, Vector3(-25.0, 0, z), 90, 1.8))
	for z in [-7.4, -6.2, -5.4, -4.4]:
		ArtDress.visual_only(ArtKit.folding_chair(dress, Vector3(-24.2, 0, z), 90))
	for k in 6:
		m.box(Vector3(-25.0 + (k % 2) * 0.4 - 0.2, 0.86 + floori(k / 2.0) * 0.0, -7.6 + k * 0.5), Vector3(0.34, 0.2, 0.44), BOX_TONES[k % BOX_TONES.size()])
	var sz := F.south(r) - 0.1
	for x in [-28.6, -28.1, -27.6]:
		_hide(level.geo, "WorkCabinet", Vector3(x, 0.66, sz - 0.33))
		ArtDress.visual_only(ArtProps.filing_cabinet(dress, Vector3(x, 0, sz - 0.33), 0))
	m.commit(dress, "WorkroomBits", true, 0.6)
	Greybox.ceiling_light(level.geo, Vector3(-25.0, F.ROOM_H - 0.02, -2.0), 6.0, 0.5)


## Conservation: a bench under a magnifier lamp, a wire drying rack with a water-
## damaged box drying on it, a sink, and a lanyard on the bench with no badge in it.
static func _conservation(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var c := F.mid(r)
	var fr := _solid(level, m, "conservation", "ConservationBench", 0.0)
	fr.box(Vector3(0, 0.43, 0), Vector3(2.6, 0.04, 1.1), Color(0.86, 0.86, 0.84))
	fr.box(Vector3(0, -0.02, 0), Vector3(2.5, 0.86, 1.0), Color(0.5, 0.52, 0.5))
	fr.box(Vector3(-0.5, 0.46, 0.1), Vector3(0.5, 0.01, 0.36), Color(0.85, 0.8, 0.66))  # a page laid flat to dry
	fr.box(Vector3(0.6, 0.455, 0.25), Vector3(0.5, 0.008, 0.018), Color(0.15, 0.3, 0.6))  # the lanyard
	fr.box(Vector3(0.88, 0.457, 0.25), Vector3(0.05, 0.01, 0.035), Color(0.7, 0.7, 0.72))  # its clip, empty
	_lamp_on(dress, Vector3(c.x - 1.5, 0.9, c.z - 0.35), 140.0)
	ArtDress.visual_only(ArtProps.office_chair(dress, Vector3(c.x - 0.5, 0, c.z + 0.9), 0))
	# The drying rack on the north wall: wire shelves, sheets on each, the box on top.
	var nz := F.north(r) + 0.1
	var rack := _solid(level, m, "conservation", "DryingRack", 0.0)
	for k in 5:
		rack.box(Vector3(0, -0.85 + k * 0.42, 0), Vector3(2.36, 0.012, 0.56), Color(0.7, 0.72, 0.74))
		rack.box(Vector3(-0.4 + (k % 2) * 0.6, -0.84 + k * 0.42, 0), Vector3(0.6, 0.006, 0.42), Color(0.9, 0.86, 0.72))
	for x in [-1.17, 1.17]:
		rack.box(Vector3(x, 0, 0), Vector3(0.025, 1.9, 0.58), Color(0.6, 0.62, 0.64))
	rack.box(Vector3(0.5, 0.99, 0), Vector3(0.5, 0.34, 0.38), Color(0.45, 0.36, 0.24))  # the box, water-stained dark
	rack.box(Vector3(0.5, 0.88, 0.191), Vector3(0.48, 0.1, 0.004), Color(0.3, 0.24, 0.16))  # the tide mark
	# A sink on the west wall.
	var wx := F.west(r) + 0.1
	ArtProps.kitchen_counter(dress, Vector3(wx + 0.31, 0, c.z + 1.6), -90, 1.4, 0.6, 0.9)
	m.box(Vector3(wx + 0.31, 0.89, c.z + 1.6), Vector3(0.4, 0.02, 0.5), Color(0.75, 0.76, 0.78))
	m.commit(dress, "ConservationBits", true, 0.6)


## Records processing: sorting tables, a pallet of new boxes, a flatbed trolley, the
## supervisor's desk with its lamp on.
static func _processing(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var c := F.mid(r)
	for k in 2:
		var t := _solid(level, m, "processing", "SortingTable", 0.0, k)
		t.box(Vector3(0, 0.43, 0), Vector3(3.0, 0.04, 1.2), Color(0.62, 0.6, 0.55))
		for sx in [-1.4, 1.4]:
			for sz in [-0.5, 0.5]:
				t.box(Vector3(sx, -0.02, sz), Vector3(0.05, 0.86, 0.05), Color(0.25, 0.25, 0.26))
		for j in 5:
			t.box(Vector3(-1.1 + j * 0.55, 0.47 + (j % 2) * 0.02, -0.2 + (j % 3) * 0.15), Vector3(0.36, 0.04 + (j % 2) * 0.04, 0.28), [CARD, Color(0.8, 0.85, 0.92), BOX_TONES[j % 5]][j % 3])
	var nz := F.north(r) + 0.1
	var pal := _solid(level, m, "processing", "NewBoxes", 0.0)
	for layer in 3:
		for i in 2:
			pal.box(Vector3(-0.3 + i * 0.6, -0.4 + layer * 0.4, 0), Vector3(0.58, 0.38, 1.18), Color(0.86, 0.84, 0.78) if layer % 2 == 0 else BOX_TONES[0])
	var desk_at: Vector3 = F.staff_piece("processing", "ProcDesk")[0] * Vector3(1, 0, 1)
	_hide(level.geo, "ProcDesk", desk_at + Vector3(0, 0.38, 0))
	ArtDress.visual_only(ArtProps.desk(dress, desk_at, 180, 1.5))
	ArtDress.visual_only(ArtProps.office_chair(dress, desk_at + Vector3(0, 0, 0.75), 0))
	_lamp_on(dress, desk_at + Vector3(0.5, 0.76, -0.15), 200.0)
	_coat(m, Vector3(desk_at.x, 0.46, desk_at.z + 0.75), 0.0, Color(0.2, 0.24, 0.3))
	var trolley := _solid(level, m, "processing", "FlatbedTrolley", 0.0)
	trolley.box(Vector3(0, -0.05, 0), Vector3(1.2, 0.04, 0.7), Color(0.3, 0.4, 0.6))
	trolley.rod(Vector3(0.58, -0.05, -0.3), Vector3(0.58, 0.25, -0.3), 0.015, Color(0.3, 0.4, 0.6))
	trolley.rod(Vector3(0.58, -0.05, 0.3), Vector3(0.58, 0.25, 0.3), 0.015, Color(0.3, 0.4, 0.6))
	trolley.box(Vector3(-0.2, 0.15, 0), Vector3(0.6, 0.36, 0.44), BOX_TONES[1])
	m.commit(dress, "ProcessingBits", true, 0.6)
	Greybox.ceiling_light(level.geo, Vector3(c.x, F.ROOM_H - 0.02, c.z - 1.0), 7.0, 0.5)


## The darkroom: wet bench with trays and a sink on the west wall, enlargers on the
## east bench, a line of prints drying (blank, no faces), the red safelight on.
static func _darkroom(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var c := F.mid(r)
	var wx := F.west(r) + 0.1
	var ex := F.east(r) - 0.1
	var wet := _solid(level, m, "darkroom", "WetBench", 90.0)
	wet.box(Vector3(0, 0.43, 0), Vector3(6.0, 0.04, 0.7), Color(0.2, 0.2, 0.22))
	wet.box(Vector3(0, -0.02, 0), Vector3(5.9, 0.86, 0.62), Color(0.32, 0.3, 0.28))
	for k in 3:
		wet.box(Vector3(-1.6 + k * 0.7, 0.47, 0.05), Vector3(0.5, 0.04, 0.4), [Color(0.85, 0.85, 0.85), Color(0.75, 0.2, 0.15), Color(0.2, 0.35, 0.6)][k])
	var dry := _solid(level, m, "darkroom", "EnlargerBench", -90.0)
	dry.box(Vector3(0, 0.43, 0), Vector3(4.0, 0.04, 0.7), Color(0.2, 0.2, 0.22))
	dry.box(Vector3(0, -0.02, 0), Vector3(3.9, 0.86, 0.62), Color(0.32, 0.3, 0.28))
	for k in 2:
		var x := -1.0 + k * 2.0
		dry.box(Vector3(x, 0.47, 0.0), Vector3(0.5, 0.04, 0.45), Color(0.9, 0.9, 0.9))
		dry.rod(Vector3(x, 0.49, -0.2), Vector3(x, 1.4, -0.2), 0.03, Color(0.15, 0.15, 0.15))
		dry.box(Vector3(x, 1.05, -0.05), Vector3(0.24, 0.3, 0.3), Color(0.12, 0.12, 0.13))
	# The drying line across the room, prints pegged on it facing the door (Y7): the
	# archive by day, two spoilt test prints, and two of the shredding room, taken
	# a moment apart. Something tall stands among the machines, nearer in the second.
	# The line is past the safelight from the door, so the light falls on their faces.
	m.rod(Vector3(wx + 0.05, 2.45, c.z - 1.5), Vector3(ex - 0.05, 2.45, c.z - 1.5), 0.004, Color(0.8, 0.8, 0.8))
	for k in 7:
		var x := wx + 1.0 + k * 0.85
		var at := Vector3(x, 2.3, c.z - 1.5)
		m.box(at, PRINT, Color(0.92, 0.92, 0.9) if k % 3 else Color(0.35, 0.35, 0.36))
		m.box(at + Vector3(0, PRINT.y / 2.0 + 0.004, 0), Vector3(0.02, 0.03, 0.012), Color(0.75, 0.6, 0.4))  # its peg
		if k % 3:
			_print_picture(m, at + Vector3(0, 0, PRINT.z / 2.0), PRINTS[k])
	var safe := OmniLight3D.new()
	safe.name = "Safelight"
	safe.light_color = Color(1.0, 0.18, 0.1)
	safe.light_energy = 0.8
	safe.omni_range = 6.0
	safe.position = Vector3(c.x, F.ROOM_H - 0.4, c.z)
	dress.add_child(safe)
	m.box(Vector3(c.x, F.ROOM_H - 0.2, c.z), Vector3(0.22, 0.14, 0.22), Color(0.5, 0.08, 0.06))
	m.commit(dress, "DarkroomBits", true, 0.6)


## A print on the darkroom's line, and what's on each (Y7): by place on the line.
const PRINT := Vector3(0.24, 0.3, 0.004)
const PRINTS := ["", "boxes", "aisle", "", "shredders", "shredders_near", ""]


## The picture on the face of the print at `face` (its middle, on the side facing
## the door, +Z): flat greys in thin layers, each a little proud of the last so no
## two lie on one face. A frame of white is left round it, as on a real print.
static func _print_picture(m: ArtMesh, face: Vector3, kind: String) -> void:
	var w := PRINT.x - 0.03
	var h := PRINT.y - 0.04
	var layer := [0]
	var put := func(u: float, v: float, su: float, sv: float, tone: float) -> void:
		layer[0] += 1
		var z: float = 0.001 + layer[0] * 0.0012
		m.box(face + Vector3(u * w, v * h, z), Vector3(su * w, sv * h, 0.001), Color(tone, tone, tone * 0.98))
	put.call(0.0, 0.0, 1.0, 1.0, 0.55)  # the exposure: mid grey
	match kind:
		"boxes":  # archive boxes on a shelf, three rows
			for row in 3:
				put.call(0.0, -0.32 + row * 0.32, 0.96, 0.03, 0.2)  # the shelf
				for i in 4:
					put.call(-0.36 + i * 0.24, -0.2 + row * 0.32, 0.2, 0.2, 0.8 - 0.1 * ((i + row) % 3))
		"aisle":  # down a stacks aisle: two dark ranges closing in, a light at the end
			put.call(-0.33, 0.0, 0.34, 1.0, 0.18)
			put.call(0.33, 0.0, 0.34, 1.0, 0.18)
			put.call(0.0, 0.05, 0.12, 0.3, 0.85)
		"shredders", "shredders_near":  # the shredding room by day, the machines in a row
			put.call(0.0, 0.3, 1.0, 0.4, 0.75)  # the lit back wall
			put.call(0.0, -0.3, 1.0, 0.4, 0.45)  # the floor
			for i in 3:
				put.call(-0.33 + i * 0.33, -0.05, 0.22, 0.3, 0.25)  # a shredder
				put.call(-0.33 + i * 0.33, 0.12, 0.16, 0.04, 0.12)  # its feed slot
			# Between the first two, taller than either: someone, or something.
			if kind == "shredders":
				put.call(-0.165, 0.06, 0.05, 0.5, 0.05)
				put.call(-0.165, 0.34, 0.04, 0.06, 0.05)
			else:
				put.call(-0.1, 0.02, 0.12, 0.86, 0.04)
				put.call(-0.1, 0.42, 0.09, 0.08, 0.04)


# --- Staff rooms (east column) ---------------------------------------------------------

## The break room: a counter with the coffee maker and microwave, a fridge, a
## vending machine and a water cooler (both work, for a few), a table, a sofa.
static func _break_room(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var counter := _solid(level, m, "break_room", "BreakCounter", -90.0)
	ArtDress.visual_only(ArtProps.kitchen_counter(dress, counter.c - Vector3(0, 0.45, 0), 90, 3.0, 0.6, 0.9))
	ArtDress.visual_only(ArtProps.coffee_maker(dress, counter.c + Vector3(0.05, 0.45, -0.8), 90))
	ArtDress.visual_only(ArtProps.microwave(dress, counter.c + Vector3(0.05, 0.45, 0.7), 90))
	var fridge := _solid(level, m, "break_room", "BreakFridge", -90.0)
	fridge.box(Vector3.ZERO, Vector3(0.7, 1.8, 0.7), Color(0.88, 0.88, 0.86))
	fridge.box(Vector3(0, 0.45, 0.352), Vector3(0.66, 0.02, 0.004), Color(0.6, 0.6, 0.6))
	fridge.box(Vector3(0.28, 0.1, 0.37), Vector3(0.03, 0.5, 0.03), Color(0.7, 0.7, 0.72))
	var vend := _solid(level, m, "break_room", "BreakVending", 0.0)
	vend.box(Vector3(0, 0, -0.01), Vector3(1.0, 1.8, 0.78), Color(0.55, 0.12, 0.1))
	ArtProps.vending_front(dress, vend.c + Vector3(0, 0, 0.405), 180, Vector2(0.96, 1.76), Color(0.55, 0.12, 0.1))
	_aim_only(PropUse.make(dress, "arc_vending", "snack_machine", vend.c + Vector3(0, 0, 0.5), Vector3(0.9, 1.6, 0.3)).serves(PropUse.seeded_count("arc_vending", 0, 5)))
	var cooler := F.west(r) + 4.0
	ArtDress.visual_only(ArtProps.water_cooler(dress, Vector3(cooler, 0, F.north(r) + 0.3), 180))
	_aim_only(PropUse.make(dress, "arc_cooler", "water_cooler", Vector3(cooler, 1.0, F.north(r) + 0.35), Vector3(0.36, 0.5, 0.36)).serves(5))
	var table := _solid(level, m, "break_room", "BreakTable", 0.0)
	table.box(Vector3(0, 0.36, 0), Vector3(1.6, 0.04, 0.9), Color(0.75, 0.72, 0.66))
	for sx in [-0.7, 0.7]:
		for sz in [-0.38, 0.38]:
			table.box(Vector3(sx, -0.02, sz), Vector3(0.04, 0.72, 0.04), Color(0.25, 0.25, 0.26))
	table.box(Vector3(0.3, 0.43, 0.1), Vector3(0.09, 0.1, 0.09), Color(0.8, 0.3, 0.2))  # a mug left out
	for k in 4:
		var side := -1.0 if k < 2 else 1.0
		var x := table.c.x - 0.4 + (k % 2) * 0.8
		ArtDress.visual_only(ArtProps.cafe_chair(dress, Vector3(x, 0, table.c.z + side * 0.8), 0.0 if side > 0 else 180.0))
	_hide(level.geo, "BreakSofa", F.staff_piece("break_room", "BreakSofa")[0])
	ArtDress.visual_only(ArtProps.sofa(dress, F.staff_piece("break_room", "BreakSofa")[0] * Vector3(1, 0, 1), 0, 2.6, 0.9))
	m.commit(dress, "BreakBits", true, 0.5)
	Greybox.ceiling_light(level.geo, Vector3(F.mid(r).x, F.ROOM_H - 0.02, F.mid(r).z), 6.0, 0.6)


## Something to press that nobody bumps into: the aim layer only.
static func _aim_only(press: CollisionObject3D) -> void:
	press.collision_layer = 1 << (VentGrille.AIM_LAYER - 1)
	press.collision_mask = 0


## The archivist's office: a desk facing the door, the lamp still on, reference
## shelving, filing, two visitor chairs.
static func _archivist(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var desk: Vector3 = F.staff_piece("archivist", "ArchDesk")[0]
	_hide(level.geo, "ArchDesk", desk)
	ArtDress.visual_only(ArtProps.desk(dress, desk * Vector3(1, 0, 1), -90, 1.6))
	ArtDress.visual_only(ArtProps.office_chair(dress, Vector3(desk.x + 0.8, 0, desk.z), 90))
	_coat(m, Vector3(desk.x + 0.8, 0.46, desk.z), 90.0, Color(0.36, 0.2, 0.18))
	for z in [-0.5, 0.5]:
		ArtProps.sittable(ArtProps.model(dress, "wood_chair", Vector3(desk.x - 0.95, 0, desk.z + z), -90), WOOD_SEAT)
	_lamp_on(dress, Vector3(desk.x - 0.1, 0.76, desk.z + 0.6), 250.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1880
	var shelf := _solid(level, m, "archivist", "ArchShelf", 0.0)
	_bookcase(shelf, Vector3(3.0, 2.1, 0.4), rng)
	for k in 2:
		var at: Vector3 = F.staff_piece("archivist", "ArchCabinet", k)[0]
		_hide(level.geo, "ArchCabinet", at)
		ArtDress.visual_only(ArtProps.filing_cabinet(dress, at * Vector3(1, 0, 1), 0))
	m.commit(dress, "ArchivistBits", true, 0.6)


## The janitor's closet, through the supply closet: a mop sink, a steel shelf of
## cleaning supplies, a bucket and a wet floor sign.
static func _janitor(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var sink := _solid(level, m, "janitor", "JanSink", 180.0)
	sink.box(Vector3(0, 0, 0), Vector3(0.8, 0.6, 0.7), Color(0.85, 0.85, 0.83))
	sink.box(Vector3(0, 0.29, 0.03), Vector3(0.66, 0.02, 0.52), Color(0.5, 0.52, 0.53))
	sink.rod(Vector3(0, 0.3, -0.3), Vector3(0, 0.75, -0.33), 0.015, Color(0.7, 0.71, 0.73))
	var shelf := _solid(level, m, "janitor", "JanShelf", -90.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1881
	_shred_shelf(shelf, Vector3(2.0, 2.0, 0.5), rng)
	m.rod(Vector3(25.0, 0, -5.0), Vector3(25.1, 1.4, -4.3), 0.015, Color(0.55, 0.42, 0.26))  # a mop against the wall
	m.box(Vector3(25.6, 0.17, -5.4), Vector3(0.4, 0.34, 0.32), ArtPalette.SAFETY_YELLOW)  # the bucket
	ArtDress.visual_only(ArtProps.wet_floor_sign(dress, Vector3(26.0, 0, -8.6), 30.0))
	m.commit(dress, "JanitorBits", true, 0.5)
	Greybox.ceiling_light(level.geo, Vector3(F.mid(r).x, F.ROOM_H - 0.02, F.mid(r).z), 4.0, 0.4)


## Legal hold: a wire cage across the room (its gate opening), steel shelving of
## sealed boxes inside, red tape across every lid.
static func _legal_hold(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var wire := Color(0.55, 0.57, 0.58)
	for k in 2:
		var cage := _solid(level, m, "legal_hold", "LegalCage", 90.0, k)
		var half := 3.45
		for p in 11:
			cage.box(Vector3(-half + p * 0.69, 0, 0), Vector3(0.04, 2.4, 0.04), wire)
		for y in [-1.18, 0.0, 1.18]:
			cage.box(Vector3(0, y, 0), Vector3(6.9, 0.03, 0.03), wire)
		for w in 45:
			cage.box(Vector3(-half + 0.15 + w * 0.15, 0, 0), Vector3(0.006, 2.3, 0.006), wire.darkened(0.2))  # the mesh
	for k in 3:
		var shelf := _solid(level, m, "legal_hold", "LegalShelf", -90.0, k)
		var w := 2.0
		for x in [-w + 0.02, w - 0.02]:
			for z in [-0.23, 0.23]:
				shelf.box(Vector3(x, 0, z), Vector3(0.035, 2.2, 0.035), ENAMEL)
		for lv in 4:
			var y := -0.98 + lv * 0.6
			shelf.box(Vector3(0, y, 0), Vector3(3.96, 0.03, 0.46), DECK)
			for b in 7:
				var bx := -1.65 + b * 0.55
				shelf.box(Vector3(bx, y + 0.2, 0), Vector3(0.44, 0.37, 0.4), BOX_TONES[(b + lv + k) % BOX_TONES.size()])
				shelf.box(Vector3(bx, y + 0.386, 0), Vector3(0.05, 0.004, 0.41), Color(0.75, 0.1, 0.08))  # the seal tape
	m.commit(dress, "LegalBits", true, 0.6, 0.2)
	Greybox.ceiling_light(level.geo, Vector3(F.mid(r).x, F.ROOM_H - 0.02, F.mid(r).z), 7.0, 0.45)


## The plant room: an air handler humming, a pump, pipes along the ceiling and an
## electrical panel.
static func _plant(level: LevelBase, dress: Node3D, r: Rect2) -> void:
	var m := ArtMesh.new()
	var ahu := _solid(level, m, "plant", "PlantAHU", -90.0)
	ahu.box(Vector3.ZERO, Vector3(2.4, 2.2, 3.0), Color(0.6, 0.62, 0.6))
	for k in 3:
		ahu.box(Vector3(-0.8 + k * 0.8, 0.0, 1.505), Vector3(0.7, 1.9, 0.01), Color(0.55, 0.57, 0.55))
		ahu.box(Vector3(-0.5 + k * 0.8, 0.0, 1.52), Vector3(0.04, 0.2, 0.03), Color(0.2, 0.2, 0.2))
	ahu.rod(Vector3(0, 1.1, 0), Vector3(0, F.ROOM_H - 1.1, 0), 0.35, Color(0.62, 0.64, 0.66))  # the duct up
	var pump := _solid(level, m, "plant", "PlantPump", 0.0)
	pump.box(Vector3(0, -0.3, 0), Vector3(1.0, 0.2, 0.6), Color(0.2, 0.22, 0.25))
	pump.rod(Vector3(-0.4, 0.05, 0), Vector3(0.2, 0.05, 0), 0.22, Color(0.2, 0.35, 0.6))
	pump.box(Vector3(0.35, 0.05, 0), Vector3(0.3, 0.45, 0.4), Color(0.2, 0.35, 0.6))
	var nz := F.north(r) + 0.1
	for k in 3:
		m.rod(Vector3(F.west(r) + 0.2, 2.7 - k * 0.18, nz + 0.2 + k * 0.2), Vector3(F.east(r) - 0.2, 2.7 - k * 0.18, nz + 0.2 + k * 0.2), 0.06, [Color(0.2, 0.45, 0.25), Color(0.6, 0.15, 0.1), Color(0.55, 0.57, 0.58)][k], 8)
	# The fuse panel by the door is the real one (ArchiveVents.PANEL).
	m.commit(dress, "PlantBits", true, 0.5, 0.3)
	Greybox.ceiling_light(level.geo, Vector3(F.mid(r).x - 2.0, F.ROOM_H - 0.02, F.mid(r).z + 1.5), 6.0, 0.45)
