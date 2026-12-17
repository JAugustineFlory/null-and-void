class_name DressLevel1
extends RefCounted
## Furnishing for Level 1, the server floor: machine rooms behind cold blue walls,
## a network operations room, a cable vault and a break room round two plain
## corridors. A working night shift's floor; nothing threatens here. Called once at
## the end of Level 1's build(), before navigation bakes. Positions are in the
## wing's own space; the World turns the whole wing, and the textures are mapped in
## world space so they still line up.

## Floor 14's rooms and named places.
const F := preload("res://scripts/world/server_floor.gd")

# Room zones stop short of the walls rooms share with a corridor, so those walls
# take the corridor's look (see ArtDress.reskin). Server Room A's runs over its
# east and west walls, which no corridor shares.
static func zones() -> Dictionary:
	return {
		"server_room_a": F.zone(F.SERVER_ROOM_A, 4.0, -0.2),
		"server_room_b": F.zone(F.SERVER_ROOM_B, 4.0),
		"server_room_c": F.zone(F.SERVER_ROOM_C, 4.0),
		"noc": F.zone(F.NOC, 3.5),
		"cable_vault": F.zone(F.CABLE_VAULT, 3.5),
		"break_room": F.zone(F.BREAK_ROOM, 3.5),
		"arrival_lobby": F.zone(F.ARRIVAL_LOBBY, 3.5),
		"lift_hall": F.zone(F.LIFT_HALL, 3.5),
	}


## Every room and corridor, for ArtDress.explain_dark.
static func dark_check() -> Array:
	return zones().values() + [F.box(F.SOUTH_CORRIDOR, 3.0), F.box(F.NORTH_CORRIDOR, 3.0)]


static func apply(level: LevelBase) -> void:
	var geo := level.geo
	var dress := ArtDress.dressing_root(level)
	var machine_floor := ArtPalette.surface("floor_tile", Color(0.72, 0.74, 0.76))
	var machine_ceiling := ArtPalette.surface("ceiling_tile", Color(0.8, 0.82, 0.84))
	var machine_wall := ArtPalette.surface("drywall", Color(0.78, 0.82, 0.86))
	var desk_top := ArtPalette.surface("laminate")
	var z := zones()
	var ROOM: AABB = z.server_room_a
	var SERVER_B: AABB = z.server_room_b
	var SERVER_C: AABB = z.server_room_c
	var NOC: AABB = z.noc
	var VAULT: AABB = z.cable_vault
	var BREAK: AABB = z.break_room
	ArtDress.reskin(geo, [
		{"names": ["Rack"], "mat": ArtPalette.surface("rack_front")},
		{"names": ["TermDesk"], "mat": ArtPalette.surface("laminate", Color(0.75, 0.75, 0.75))},
		{"names": ["StatusWall"], "mat": ArtPalette.flat(Color(0.06, 0.07, 0.08), 0.4)},
		{"names": ["RackCart"], "mat": ArtPalette.surface("rack_front")},
		{"names": ["TapeShelf", "Pdu"], "mat": ArtPalette.flat(Color(0.42, 0.44, 0.46), 0.6, 0.2)},
		{"names": ["Chiller", "AirHandler"], "mat": ArtPalette.flat(Color(0.8, 0.8, 0.76), 0.5, 0.3)},
		{"names": ["Pipe"], "mat": ArtPalette.flat(Color(0.25, 0.42, 0.3), 0.4, 0.5)},
		{"names": ["PrintTable", "StagingBench"], "mat": ArtPalette.surface("laminate", Color(0.8, 0.8, 0.78))},
		{"names": ["Pigeonholes"], "mat": ArtPalette.flat(Color(0.52, 0.38, 0.24), 0.7)},
		{"names": ["MediaSafe"], "mat": ArtPalette.flat(Color(0.42, 0.43, 0.4), 0.5, 0.5)},
		{"names": ["Switchgear", "UpsModule", "ControlPanel"], "mat": ArtPalette.flat(Color(0.6, 0.62, 0.6), 0.5, 0.3)},
		{"names": ["Pump"], "mat": ArtPalette.flat(Color(0.2, 0.35, 0.55), 0.5, 0.4)},
		{"names": ["CubiclePanel"], "mat": ArtPalette.flat(Color(0.56, 0.6, 0.66), 0.95)},
		{"names": ["OfficePartition"], "mat": ArtPalette.surface("drywall")},
		{"names": ["StallWall"], "mat": ArtPalette.flat(Color(0.55, 0.6, 0.62), 0.5, 0.2)},
		{"names": ["CableShelf"], "mat": ArtPalette.flat(Color(0.42, 0.44, 0.46), 0.6, 0.2)},
		{"names": ["Counter"], "mat": ArtPalette.surface("laminate", Color(0.9, 0.88, 0.84))},
		{"names": ["Fridge"], "mat": ArtPalette.flat(Color(0.9, 0.9, 0.87), 0.35)},
		{"names": ["CoffeeMachine"], "mat": ArtPalette.flat(Color(0.12, 0.12, 0.13), 0.4, 0.3)},
		# Raised floor and painted block walls in the machine rooms...
		{"names": ["Floor"], "zone": ROOM, "mat": machine_floor},
		{"names": ["Floor"], "zone": SERVER_B, "mat": machine_floor},
		{"names": ["Floor"], "zone": SERVER_C, "mat": machine_floor},
		{"names": ["Ceiling"], "zone": ROOM, "mat": machine_ceiling},
		{"names": ["Ceiling"], "zone": SERVER_B, "mat": machine_ceiling},
		{"names": ["Ceiling"], "zone": SERVER_C, "mat": machine_ceiling},
		{"names": ["Wall_"], "zone": ROOM, "mat": machine_wall},
		{"names": ["Wall_"], "zone": SERVER_B, "mat": machine_wall},
		{"names": ["Wall_"], "zone": SERVER_C, "mat": machine_wall},
		# ...the tape library on raised floor too, bare concrete in the plant rooms...
		{"names": ["Floor"], "zone": F.zone(F.STAFF_ROOMS.tape_library[0], 3.5), "mat": machine_floor},
		{"names": ["Wall_"], "zone": _back_walls(F.STAFF_ROOMS.tape_library[0], 3.5), "mat": machine_wall},
		{"names": ["Floor", "Ceiling"], "zone": F.zone(F.STAFF_ROOMS.electrical[0], 3.5), "mat": ArtPalette.surface("concrete")},
		{"names": ["Wall_"], "zone": _back_walls(F.STAFF_ROOMS.electrical[0], 3.5), "mat": ArtPalette.surface("concrete")},
		{"names": ["Floor", "Ceiling"], "zone": F.zone(F.STAFF_ROOMS.cooling_plant[0], F.PLANT_H + 0.4), "mat": ArtPalette.surface("concrete")},
		{"names": ["Wall_"], "zone": _back_walls(F.STAFF_ROOMS.cooling_plant[0], F.PLANT_H + 0.4), "mat": ArtPalette.surface("concrete")},
		{"names": ["Floor"], "zone": F.zone(F.STAFF_ROOMS.staging[0], 3.5), "mat": ArtPalette.surface("concrete", Color(0.9, 0.92, 0.95))},
		# ...carpet in the operations room, bare concrete in the cable vault,
		# lino in the break room...
		{"names": ["Floor"], "zone": NOC, "mat": ArtPalette.surface("carpet", Color(0.85, 0.9, 1.0))},
		{"names": ["Floor", "Ceiling", "Wall_"], "zone": VAULT, "mat": ArtPalette.surface("concrete")},
		{"names": ["Floor"], "zone": BREAK, "mat": ArtPalette.surface("floor_tile", Color(0.95, 0.85, 0.72))},
		# ...and plain office corridors round them.
		{"names": ["Floor"], "mat": ArtPalette.surface("floor_tile", Color(0.85, 0.87, 0.88))},
		{"names": ["Ceiling"], "mat": ArtPalette.surface("ceiling_tile")},
		{"names": ["Wall_"], "mat": ArtPalette.surface("drywall")},
	])
	var legs := ArtPalette.flat(Color(0.3, 0.3, 0.31), 0.5, 0.6)
	for b in geo.get_children():
		if b is StaticBody3D and ArtDress._name_matches(b.name, ["NocDesk", "BreakTable", "PrinterDesk"]):
			ArtDress.table_look(b, desk_top, legs)

	_rack_fronts(geo, dress)
	_unit_fronts(geo, dress)
	_server_room_a(geo, dress)
	_corridors(geo, dress)
	_noc(geo, dress)
	_cable_vault(geo, dress)
	_server_room_b(dress)
	_break_room(geo, dress)
	_server_room_c(dress)
	_restrooms(dress)
	_print_room(geo, dress)
	_engineering(geo, dress)
	_machine_rooms(geo, dress)
	_lived_in(geo, dress)
	_polish(geo, dress)
	_corridor_life(geo, dress)
	_vents(dress)
	_loft(dress)
	_tape_robot(dress)

	ArtDress.link_light_panels(level)
	ArtKit.dress_stairwells(level)
	ArtMood.polish_floor(level)
	ArtDress.explain_dark(level, dark_check(), 4.0)
	ArtSkyline.backdrop(level, "level_1")  # 14 floors up, for any window onto the outside
	var rourke: Node3D = level.get("rourke")
	if rourke:
		NpcLook.attach(rourke, CharacterLooks.rourke(), level.hud)


static func _server_room_a(geo: Node3D, dress: Node3D) -> void:
	# Cable trays over each side of the controller bank.
	# Cable trays over every column of racks, bank and compute rows alike.
	var first: float = F.BANK_ROWS[0]
	var last: float = F.COMPUTE_ROWS[-1]
	for x in [-9.3, -3.8, 3.8, 9.3]:
		ArtProps.cable_tray(dress, Vector3(F.BANK_AISLE_X + x, 3.0, (first + last) / 2.0), last - first + 2.0)
	var south := F.south(F.SERVER_ROOM_A)
	var west := F.SERVER_ROOM_A.position.x
	ArtProps.poster(dress, Vector3(2.4, 1.6, south - 0.21), 180,
		"SERVER ROOM A\n\nAUTHORIZED PERSONNEL ONLY\n\nEscort badge required\nafter 18:00.", Vector2(0.5, 0.6))
	# Spare-parts boxes in two far corners, out of the aisles.
	ArtProps.boxes(geo, Vector3(6.3, 0, south - 0.9), 0, 3)
	ArtProps.boxes(geo, Vector3(-6.3, 0, F.north(F.SERVER_ROOM_A) + 0.8), 15, 2)
	ArtProps.fire_extinguisher(dress, Vector3(west + 0.11, 1.1, south - 3.0), -90)


static func _corridors(geo: Node3D, dress: Node3D) -> void:
	var south := F.SOUTH_CORRIDOR
	var north := F.NORTH_CORRIDOR
	var gaps_s := [{"wall": "s", "at": _along(south, "s", F.door("ARRIVAL").x), "width": F.OPEN_W}]
	var gaps_n := [{"wall": "n", "at": _along(north, "n", F.door("LIFT-HALL").x), "width": F.OPEN_W}]
	for id in ["SRA-ENTRY", "NOC", "SRB"]:
		gaps_s.append({"wall": "n", "at": _along(south, "n", F.door(id).x), "width": 1.8 if id == "SRA-ENTRY" else 1.4})
	for id in ["SRA-EXIT", "CABLE-VAULT", "BREAK"]:
		gaps_n.append({"wall": "s", "at": _along(north, "s", F.door(id).x), "width": 1.8 if id == "SRA-EXIT" else 1.4})
	for k in F.STAFF_ROOMS:
		var d := F.door(F.STAFF_ROOMS[k][1])
		if is_equal_approx(d.z, F.south(south)):
			gaps_s.append({"wall": "s", "at": _along(south, "s", d.x), "width": 1.4})
		else:
			gaps_n.append({"wall": "n", "at": _along(north, "n", d.x), "width": 1.4})
	gaps_n.append({"wall": "n", "at": _along(north, "n", F.door("SRC").x), "width": 1.4})
	ArtDress.skirting(dress, F.mid(south), F.box_size(south, F.CORRIDOR_H), gaps_s)
	ArtDress.skirting(dress, F.mid(north), F.box_size(north, F.CORRIDOR_H), gaps_n)
	for x in [-36.0, -8.0, 8.0, 36.0]:
		ArtProps.fire_extinguisher(dress, Vector3(x, 1.1, F.north(south) + 0.11), 180)
	for x in [-8.0, 8.0, 34.0]:
		ArtProps.fire_extinguisher(dress, Vector3(x, 1.1, F.south(north) - 0.11), 0)
	ArtProps.poster(dress, Vector3(4.0, 1.6, F.north(south) + 0.11), 180,
		"MACHINE ROOMS\n\nNo food or drink past this point.\nKeep doors closed.\nReport alarms to the NOC.", Vector2(0.5, 0.65))
	ArtProps.poster(dress, F.at("lift_1") + Vector3(2.4, 1.5, 0.11), 180,
		"IN CASE OF FIRE\nDO NOT USE ELEVATOR\n\nUSE STAIRS", Vector2(0.5, 0.4), Color(0.93, 0.92, 0.86), 22)
	ArtProps.water_cooler(geo, Vector3(south.position.x + 0.5, 0, F.south(south) - 0.7), -90)
	ArtProps.potted_plant(geo, Vector3(south.end.x - 0.5, 0, F.south(south) - 0.6))
	ArtProps.potted_plant(geo, Vector3(north.position.x + 0.5, 0, F.north(north) + 0.6))
	var lobby := F.ARRIVAL_LOBBY
	ArtProps.potted_plant(geo, Vector3(lobby.position.x + 0.6, 0, F.north(lobby) + 0.6))
	ArtProps.fire_extinguisher(dress, Vector3(lobby.end.x - 0.11, 1.1, F.mid(lobby).z), 90)
	# Somewhere to wait for the lift.
	ArtProps.sofa(geo, Vector3(lobby.position.x + 0.55, 0, F.mid(lobby).z + 1.0), -90)
	ArtProps.potted_plant(geo, Vector3(F.LIFT_HALL.position.x + 0.6, 0, F.north(F.LIFT_HALL) + 0.6))


## Where world x `v` falls along room `r`'s north or south wall, from its middle.
static func _along(r: Rect2, _wall: String, v: float) -> float:
	return v - F.mid(r).x


## The network operations room: desks facing the status screens, a terminal at
## every place and an operator's chair at each but the one with the shift log.
static func _noc(geo: Node3D, dress: Node3D) -> void:
	var noc := F.mid(F.NOC)
	ArtDress.trim(dress, Vector3(noc.x, 2.65, F.north(F.NOC) + 0.16), Vector3(11.3, 0.08, 0.12), ArtPalette.flat(Color(0.2, 0.2, 0.22), 0.4, 0.5))
	var log_at := F.at("shift_log")
	var spare := F.at("spare_console")
	for row in F.NOC_ROWS:
		for x in F.NOC_SEATS:
			if is_equal_approx(x, log_at.x) and absf(row + 0.1 - log_at.z) < 0.5:
				continue  # the shift log lies here: room to stand and read it
			ArtProps.sittable(ArtProps.office_chair(geo, Vector3(x, 0, row + 0.8), fmod(x + row, 3.0) * 7.0 - 10.0), ArtProps.OFFICE_SEAT)  # pushed back a little askew
			if not (is_equal_approx(x, spare.x) and absf(row - spare.z) < 0.5):  # the spare console's is missing (F1)
				ArtProps.keyboard(dress, Vector3(x, 0.76, row + 0.15), 0)
	# A terminal at every place, the shift log's too, switched off for the night.
	# The spare console's is a real one (Level 1).
	for row in F.NOC_ROWS:
		for x in F.NOC_SEATS:
			if is_equal_approx(x, spare.x) and absf(row - spare.z) < 0.5:
				continue
			ArtProps.crt_monitor(dress, Vector3(x, 0.76, row - 0.12), 180, "off", false)
	ArtProps.binder(dress, Vector3(noc.x - 2.0, 0.76, F.NOC_ROWS[0] + 0.2), 80, "NOC RUNBOOK", false)
	ArtProps.poster(dress, Vector3(F.NOC.end.x - 3.0, 1.6, F.south(F.NOC) - 0.11), 0,
		"ON-CALL\n\nNetwork: page 2210\nFacilities: ext. 4410\nSecurity desk: ext. 4000", Vector2(0.45, 0.6))
	ArtProps.potted_plant(geo, Vector3(F.NOC.position.x + 0.6, 0, F.south(F.NOC) - 0.6))
	ArtProps.filing_cabinet(geo, Vector3(F.NOC.position.x + 0.6, 0, F.south(F.NOC) - 2.4), -90)


## The cable vault: coils hung along the shelves (the spare one players take stays
## on its own shelf), a drum of cable on the floor, a tray overhead.
static func _cable_vault(geo: Node3D, dress: Node3D) -> void:
	var vault := F.mid(F.CABLE_VAULT)
	var back := F.north(F.CABLE_VAULT) + 0.91
	var shelf := ArtPalette.flat(Color(0.3, 0.31, 0.33), 0.5, 0.5)
	for x in F.VAULT_SHELVES:
		for y in [0.5, 1.0, 1.5, 2.0]:
			ArtDress.trim(dress, Vector3(x, y, back), Vector3(2.4, 0.03, 0.02), shelf)
	var colors := [Color(0.85, 0.75, 0.15), Color(0.15, 0.3, 0.75), Color(0.75, 0.2, 0.15), Color(0.9, 0.9, 0.88)]
	var x0: float = F.VAULT_SHELVES[0] - 0.9
	for i in 4:
		ArtProps.cable_coil(dress, Vector3(x0 + i * 0.55, 1.95, back + 0.02), 0 + i * 9, colors[i])
		ArtProps.cable_coil(dress, Vector3(x0 + i * 0.55, 1.45, back + 0.02), 0 - i * 7, colors[(i + 2) % 4])
	for i in 3:
		ArtProps.cable_coil(dress, Vector3(F.CABLE_VAULT.position.x + 0.71, 1.95, vault.z - 0.5 + i * 0.9), -90, colors[i])
	var spool := geo.get_node_or_null("Spool") as StaticBody3D
	if spool:
		for c in spool.get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
		for x in [-0.5, 0.5]:
			ArtProps.cable_drum(dress, Vector3(spool.position.x + x, 0, spool.position.z), 0, 0.4, 0.9)
	ArtProps.cable_tray(dress, Vector3(vault.x, 2.7, vault.z), F.CABLE_VAULT.size.x - 1.0, true)


static func _server_room_b(dress: Node3D) -> void:
	var mid_x: float = (F.SRB_COLUMNS[0] + F.SRB_COLUMNS[-1]) / 2.0
	for z in F.SRB_ROWS:
		ArtProps.cable_tray(dress, Vector3(mid_x, 3.2, z), F.SRB_COLUMNS[-1] - F.SRB_COLUMNS[0] + 4.5, true)
	ArtProps.fire_extinguisher(dress, Vector3(F.SERVER_ROOM_B.end.x - 0.11, 1.1, F.south(F.SERVER_ROOM_B) - 1.5), 90)


## The break room: chairs round the table, cupboard doors on the counter, a fridge
## and a microwave. The coffee-fund note stays where it is on the counter.
static func _break_room(geo: Node3D, dress: Node3D) -> void:
	var shells := [Color(0.72, 0.45, 0.2), Color(0.28, 0.42, 0.55)]
	var table := F.at("break_table")
	var brk := F.mid(F.BREAK_ROOM)
	var face := F.BREAK_ROOM.end.x - 1.01  # the counter's front
	# Tucked in to the table (0 faces -Z, towards it from the south side), except
	# one someone pushed back and left turned away.
	ArtProps.sittable(ArtProps.cafe_chair(geo, table + Vector3(-0.7, 0, 1.05), -4, shells[0]), ArtProps.CAFE_SEAT)
	ArtProps.sittable(ArtProps.cafe_chair(geo, table + Vector3(0.7, 0, 1.05), 7, shells[1]), ArtProps.CAFE_SEAT)
	ArtProps.sittable(ArtProps.cafe_chair(geo, table + Vector3(-0.7, 0, -1.05), 176, shells[1]), ArtProps.CAFE_SEAT)
	ArtProps.sittable(ArtProps.cafe_chair(geo, table + Vector3(0.85, 0, -1.35), 35, shells[0]), ArtProps.CAFE_SEAT)
	# The second table, nearer the door: all four tucked in.
	var t2 := F.at("break_table_2")
	for k in 4:
		var dx: float = -0.7 if k % 2 == 0 else 0.7
		var south_side := k < 2
		ArtProps.sittable(ArtProps.cafe_chair(geo, t2 + Vector3(dx, 0, 1.05 if south_side else -1.05), (0.0 if south_side else 180.0) + k * 3.0 - 4.0, shells[k % 2]), ArtProps.CAFE_SEAT)
	# A sofa along the west wall, under the safety poster.
	ArtProps.sofa(geo, Vector3(F.BREAK_ROOM.position.x + 0.55, 0, brk.z + 3.0), -90)
	var line := ArtPalette.flat(Color(0.45, 0.43, 0.4), 0.6)
	for z in [-1.0, 0.0, 1.0]:
		ArtDress.trim(dress, Vector3(face, 0.45, brk.z + z), Vector3(0.01, 0.8, 0.01), line)  # cupboard door gaps
	ArtDress.trim(dress, Vector3(face, 0.8, brk.z + 2.45), Vector3(0.01, 0.01, 0.78), line)  # fridge door
	ArtDress.trim(dress, Vector3(face - 0.01, 1.2, brk.z + 2.75), Vector3(0.02, 0.4, 0.03), ArtPalette.flat(Color(0.7, 0.7, 0.72), 0.3, 0.8))  # handle
	ArtProps.microwave(dress, Vector3(F.BREAK_ROOM.end.x - 0.55, 0.9, brk.z + 1.0), 90)
	ArtProps.poster(dress, Vector3(F.BREAK_ROOM.position.x + 0.11, 1.6, brk.z), -90,
		"SAFETY FIRST\n\n214 days\nwithout a lost-time incident", Vector2(0.45, 0.6))


static func _server_room_c(dress: Node3D) -> void:
	var desk := F.at("syslog_desk")
	ArtProps.dot_matrix_printer(dress, desk + Vector3(0.6, 0.76, -0.1), 180)
	ArtProps.boxes(dress, desk + Vector3(-0.6, 0, -0.15), 0, 1)
	ArtProps.cable_tray(dress, F.mid(F.SERVER_ROOM_C, 3.2) + Vector3(0, 0, -0.5), 6.0)


## The restrooms: tiled to shoulder height, a mirror over the sinks and a dryer
## by the door, a toilet in each stall.
static func _restrooms(dress: Node3D) -> void:
	var tile := ArtPalette.surface("floor_tile", Color(1.3, 1.33, 1.34))
	for k in ["men", "women"]:
		var r: Rect2 = F.STAFF_ROOMS[k][0]
		var m := F.mid(r)
		ArtDress.skirting(dress, m, F.box_size(r, F.ROOM_H), [{"wall": "n", "at": F.door(F.STAFF_ROOMS[k][1]).x - m.x, "width": 1.4}], 1.5, tile)
		ArtProps.restroom_mirror(dress, Vector3(r.position.x + 0.135, 1.5, m.z + 1.5), -90, 1.8)  # on the tiles
		ArtProps.hand_dryer(dress, Vector3(r.position.x + 0.13, 1.2, F.north(r) + 1.2), -90)
		for stall in F.stalls(r):
			ArtProps.toilet(dress, Vector3(r.end.x - 0.45, 0, stall.z), 90)


## The print room: pigeonholes of collected printouts, boxes of fanfold paper by
## the printer, a bursting machine and stacks on the table.
static func _print_room(geo: Node3D, dress: Node3D) -> void:
	var r: Rect2 = F.STAFF_ROOMS.print_room[0]
	var m := F.mid(r)
	# The pigeonholes' shelf lines, and printouts waiting in some of them.
	var face: float = r.position.x + 0.72
	var wood := ArtPalette.flat(Color(0.52, 0.38, 0.24), 0.7)
	var paper := ArtPalette.flat(Color(0.92, 0.95, 0.88), 0.9)
	for y in [0.4, 0.8, 1.2, 1.6]:
		ArtDress.trim(dress, Vector3(face + 0.01, y, m.z), Vector3(0.02, 0.03, 3.0), wood)
	for i in 7:
		ArtDress.trim(dress, Vector3(face + 0.012, 0.45 + (i % 4) * 0.4, m.z - 1.2 + i * 0.37), Vector3(0.024, 0.06, 0.3), paper)
	var lp := F.at("line_printer")
	ArtProps.boxes(geo, lp + Vector3(1.4, 0, 0.3), 0, 3)
	ArtProps.boxes(geo, lp + Vector3(-1.6, 0, 0.3), 10, 2)
	ArtProps.dot_matrix_printer(dress, Vector3(r.end.x - 0.5, 0.9, m.z - 0.7), -90)
	ArtProps.fire_extinguisher(dress, Vector3(r.end.x - 0.11, 1.1, F.north(r) + 1.0), 90)


## Systems engineering: a desk, an office chair and a switched-off terminal in
## every cubicle, a blank whiteboard, a plant, and the manager's desk and files.
static func _engineering(geo: Node3D, dress: Node3D) -> void:
	var r: Rect2 = F.STAFF_ROOMS.engineering[0]
	var n := 0
	for z in F.CUBICLE_ROWS:
		for x in F.CUBICLE_X:
			ArtProps.desk(geo, Vector3(x, 0, z), 180, 1.5)
			ArtProps.crt_monitor(dress, Vector3(x, 0.76, z), 180, "off")
			ArtProps.sittable(ArtProps.office_chair(geo, Vector3(x + 0.1, 0, z + 1.1), (n % 3 - 1) * 8.0), ArtProps.OFFICE_SEAT)  # pushed back, left as they went home
			n += 1
	ArtKit.whiteboard(dress, Vector3(r.position.x + 0.13, 1.5, F.mid(r).z), -90, "", Vector2(2.4, 1.2))
	ArtProps.potted_plant(geo, Vector3(r.position.x + 0.6, 0, F.north(r) + 0.6))
	var o := F.ENG_OFFICE
	var od := Vector3(o.get_center().x + 0.5, 0, o.get_center().y + 0.5)
	ArtProps.desk(geo, od, -90, 1.6)  # the sitter on its east side, facing the doorway
	ArtProps.crt_monitor(dress, od + Vector3(-0.1, 0.76, 0), -90, "off")
	ArtProps.sittable(ArtProps.office_chair(geo, od + Vector3(0.85, 0, 0), 90), ArtProps.OFFICE_SEAT)
	ArtProps.filing_cabinet(geo, Vector3(o.end.x - 0.45, 0, o.position.y + 0.45), 90)
	ArtProps.filing_cabinet(geo, Vector3(o.end.x - 0.45, 0, o.position.y + 0.95), 90)


## Staging's crates of new servers, the tape library's glass fronts, tapes on its
## shelves and the backup operator's desk, and an extinguisher in each machine room.
static func _machine_rooms(geo: Node3D, dress: Node3D) -> void:
	var st: Rect2 = F.STAFF_ROOMS.staging[0]
	ArtProps.boxes(geo, Vector3(st.position.x + 3.0, 0, F.north(st) + 1.0), 0, 3)
	ArtProps.boxes(geo, Vector3(st.position.x + 4.6, 0, F.north(st) + 1.2), 20, 2)
	var tl: Rect2 = F.STAFF_ROOMS.tape_library[0]
	var front: float = tl.position.y + 0.1 + 0.94 + 0.006
	var glass := ArtPalette.flat(Color(0.35, 0.45, 0.5), 0.1, 0.3)
	for i in 6:
		ArtDress.trim(dress, Vector3(F.mid(tl).x + (i - 2.5) * 1.24, 1.15, front), Vector3(0.9, 1.3, 0.01), glass)
	var tapes := [ArtPalette.flat(Color(0.1, 0.1, 0.12), 0.5), ArtPalette.flat(Color(0.2, 0.3, 0.6), 0.5)]
	for z in [-6.0, -1.0]:
		for y in [0.45, 0.9, 1.35, 1.8]:
			ArtDress.trim(dress, Vector3(tl.position.x + 0.63, y, F.mid(tl).z + z + 2.0), Vector3(0.02, 0.12, 3.8), tapes[int(y * 10) % 2])
	var desk := Vector3(tl.end.x - 2.0, 0, F.south(tl) - 3.0)
	ArtProps.desk(geo, desk, 90, 1.5)
	ArtProps.crt_monitor(dress, desk + Vector3(0.05, 0.76, 0), 90, "off")
	ArtProps.sittable(ArtProps.office_chair(geo, desk + Vector3(-1.1, 0, 0.1), -85), ArtProps.OFFICE_SEAT)
	for k in ["staging", "tape_library", "electrical", "cooling_plant"]:
		var r: Rect2 = F.STAFF_ROOMS[k][0]
		var d := F.door(F.STAFF_ROOMS[k][1])
		var inside := 1.5 if is_equal_approx(d.z, F.north(r)) else -1.5
		ArtProps.fire_extinguisher(dress, Vector3(r.position.x + 0.11, 1.1, d.z + inside), -90)


## A north-side room's own walls for a reskin: its back and side walls, but not the
## wall it shares with the north corridor (that side stays the corridor's).
static func _back_walls(r: Rect2, top: float) -> AABB:
	return AABB(Vector3(r.position.x - 0.2, -0.5, r.position.y - 0.2), Vector3(r.size.x + 0.4, top + 0.5, r.size.y))


## A box's size, from its collision shape (Greybox.box).
static func _size_of(b: StaticBody3D) -> Vector3:
	for c in b.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			return ((c as CollisionShape3D).shape as BoxShape3D).size
	return Vector3.ZERO


## A flat plate on a face: `at` its middle, `along` the face's horizontal direction,
## `out` the way the face looks, half-sizes `hw` by `hh`.
static func _face_plate(m: ArtMesh, at: Vector3, along: Vector3, out: Vector3, hw: float, hh: float, color: Color) -> void:
	var u := along * hw
	if u.cross(Vector3.UP).dot(out) < 0.0:
		u = -u
	m.plate(at, u, Vector3.UP * hh, color)


## Every rack on the floor read as a row of cabinets: each long side split into
## 60 cm doors, perforated above, a vent at the foot and a handle. One mesh a row
## (a mesh is lit by only its nearest few lights, so none spans a whole room).
static func _rack_fronts(geo: Node3D, dress: Node3D) -> void:
	# The controller bank and Server Rooms B and C in black, the compute rows in
	# the putty of a 90s mainframe, the storage arrays blue-grey.
	var looks := {"RackCompute": [Color(0.58, 0.58, 0.54), Color(0.32, 0.32, 0.3)],
		"RackStorage": [Color(0.3, 0.34, 0.4), Color(0.12, 0.13, 0.15)], "": [Color(0.16, 0.165, 0.18), Color(0.05, 0.05, 0.06)]}
	var metal := Color(0.62, 0.63, 0.65)
	var vent := Color(0.03, 0.03, 0.035)
	var badge := Color(0.75, 0.76, 0.78)
	for b in geo.get_children():
		if not (b is StaticBody3D and ArtDress._name_matches(b.name, ["Rack"])):
			continue
		var s := _size_of(b)
		if s == Vector3.ZERO or s.y < 1.5:
			continue
		var look: Array = looks[""]
		for k in looks:
			if k != "" and String(b.name).begins_with(k):
				look = looks[k]
		var door: Color = look[0]
		var slat: Color = look[1]
		var m := ArtMesh.new()
		var along_x := s.x >= s.z
		var length: float = s.x if along_x else s.z
		var depth: float = s.z if along_x else s.x
		var along := Vector3.RIGHT if along_x else Vector3.BACK
		var n := maxi(1, roundi(length / 0.6))
		var w := length / n
		var bottom: float = b.position.y - s.y / 2.0
		var across: Vector3 = Vector3.BACK if along_x else Vector3.RIGHT
		for side in [-1.0, 1.0]:  # the end panels
			var end_at: Vector3 = b.position + along * side * (length / 2.0 + 0.002)
			_face_plate(m, end_at, across, along * side, depth / 2.0 - 0.02, s.y / 2.0 - 0.02, door.darkened(0.15))
		for side in [-1.0, 1.0]:
			var out: Vector3 = (Vector3.BACK if along_x else Vector3.RIGHT) * side
			for i in n:
				var c: Vector3 = b.position + out * (depth / 2.0) + along * (-length / 2.0 + w * (i + 0.5))
				c.y = bottom
				_face_plate(m, c + out * 0.002 + Vector3.UP * (s.y / 2.0), along, out, w / 2.0 - 0.015, s.y / 2.0 - 0.04, door)
				for k in 9:
					_face_plate(m, c + out * 0.004 + Vector3.UP * (0.45 + k * (s.y - 0.75) / 9.0), along, out, w / 2.0 - 0.07, 0.012, slat)
				_face_plate(m, c + out * 0.004 + Vector3.UP * 0.14, along, out, w / 2.0 - 0.05, 0.06, vent)
				_face_plate(m, c + out * 0.005 + Vector3.UP * (s.y * 0.55) + along * (w / 2.0 - 0.07), along, out, 0.012, 0.13, metal)
				_face_plate(m, c + out * 0.005 + Vector3.UP * (s.y - 0.12), along, out, 0.06, 0.02, badge)
		m.commit(dress, "RackFronts", false, 0.55, 0.35)
	# Perforated floor tiles in the cold aisles, in front of every rack row in A.
	var rim := Color(0.62, 0.64, 0.66)
	var holes := Color(0.3, 0.32, 0.34)
	var sra := F.SERVER_ROOM_A
	for z in F.BANK_ROWS + F.COMPUTE_ROWS:
		for x0 in [-11.1, -5.6, 2.0, 7.5]:
			var t := ArtMesh.new()
			for i in 6:
				var c := Vector3(F.BANK_AISLE_X + x0 + i * 0.6 + 0.3, 0.003, z + 0.45 + 0.6)
				if c.x < sra.position.x + 0.5 or c.x > sra.end.x - 0.5:
					continue
				t.plate(c, Vector3(0.29, 0, 0), Vector3(0, 0, -0.29), rim)
				t.plate(c + Vector3(0, 0.001, 0), Vector3(0.22, 0, 0), Vector3(0, 0, -0.22), holes)
			t.commit(dress, "FloorVents", false, 0.7, 0.3)


## Which way a unit against a wall looks: along its thinner side, towards the middle
## of the room it stands in.
static func _front_of(b: StaticBody3D, s: Vector3) -> Vector3:
	var mid := Vector3.ZERO
	for r in F.rooms().values() + F.staff_rooms().values():
		if (r as Rect2).has_point(Vector2(b.position.x, b.position.z)):
			mid = F.mid(r)
	if s.x <= s.z:
		return Vector3.RIGHT * signf(mid.x - b.position.x if mid.x != b.position.x else 1.0)
	return Vector3.BACK * signf(mid.z - b.position.z if mid.z != b.position.z else 1.0)


## The plant's faces: grilles on the air handlers, louvres on the chillers, breakers
## on the PDUs. One mesh a unit, so each is lit by the lights near it. (The line
## printers, tape libraries, CRACs and UPS strings are ArtProps with faces of their own.)
static func _unit_fronts(geo: Node3D, dress: Node3D) -> void:
	var dark := Color(0.12, 0.12, 0.13)
	var steel := Color(0.62, 0.63, 0.62)
	for b in geo.get_children():
		if not b is StaticBody3D:
			continue
		var kind := ""
		for k in ["AirHandler", "Chiller", "Pdu", "UpsModule", "Switchgear", "Pump", "ControlPanel", "MediaSafe"]:
			if String(b.name).begins_with(k):
				kind = k
		if kind == "":
			continue
		var s := _size_of(b)
		var out := _front_of(b, s)
		var along := Vector3.BACK if absf(out.x) > 0.5 else Vector3.RIGHT
		var w: float = s.z if absf(out.x) > 0.5 else s.x
		var d: float = s.x if absf(out.x) > 0.5 else s.z
		var face: Vector3 = b.position + out * (d / 2.0 + 0.003)
		var base: float = b.position.y - s.y / 2.0
		var m := ArtMesh.new()
		match kind:
			"AirHandler":
				# A return grille over the top half, a service panel below with its display.
				var top := base + s.y * 0.55
				for k in 14:
					_face_plate(m, Vector3(face.x, top + 0.04 + k * (s.y * 0.42) / 14.0, face.z), along, out, w / 2.0 - 0.08, 0.008, dark)
				_face_plate(m, Vector3(face.x, base + s.y * 0.28, face.z) + out * 0.001, along, out, w / 2.0 - 0.08, s.y * 0.22, Color(0.72, 0.72, 0.68))
				_face_plate(m, Vector3(face.x, base + s.y * 0.42, face.z) + out * 0.002 + along * (w * 0.25), along, out, 0.09, 0.05, Color(0.1, 0.25, 0.12))
				_face_plate(m, Vector3(face.x, base + 0.06, face.z), along, out, w / 2.0 - 0.02, 0.05, dark)
			"Chiller":
				for side in [-1.0, 1.0]:
					var f2: Vector3 = b.position + out * side * (d / 2.0 + 0.003)
					for k in 10:
						_face_plate(m, Vector3(f2.x, base + 0.3 + k * 0.13, f2.z), along, out * side, w / 2.0 - 0.15, 0.025, dark)
					var f3: Vector3 = b.position + along * side * (w / 2.0 + 0.003)
					for k in 10:
						_face_plate(m, Vector3(f3.x, base + 0.3 + k * 0.13, f3.z), out, along * side, d / 2.0 - 0.15, 0.025, dark)
					_face_plate(m, Vector3(f3.x, base + 1.62, f3.z) + along * side * 0.001, out, along * side, 0.12, 0.06, Color(0.1, 0.25, 0.12))
			"UpsModule", "Switchgear":
				var bays := maxi(1, int(w / 0.8))
				for i in bays:
					var c := Vector3(face.x, base + s.y / 2.0, face.z) + along * (-w / 2.0 + (i + 0.5) * w / bays)
					_face_plate(m, c, along, out, w / bays / 2.0 - 0.02, s.y / 2.0 - 0.06, Color(0.6, 0.62, 0.6))
					_face_plate(m, c + out * 0.001 + Vector3.UP * (s.y * 0.3), along, out, 0.07, 0.07, Color(0.92, 0.92, 0.88))  # a meter
					_face_plate(m, c + out * 0.001 + along * (w / bays / 2.0 - 0.08), along, out, 0.012, 0.1, dark)  # handle
					_face_plate(m, c + out * 0.001 + Vector3.UP * (-s.y * 0.1), along, out, 0.05, 0.08, Color(0.1, 0.1, 0.1))  # a breaker
			"Pump":
				_face_plate(m, Vector3(face.x, base + 0.65, face.z), along, out, 0.2, 0.2, Color(0.12, 0.2, 0.32))
			"ControlPanel":
				_face_plate(m, Vector3(face.x, base + s.y * 0.7, face.z), along, out, 0.3, 0.12, Color(0.08, 0.16, 0.1))
				for i in 4:
					_face_plate(m, Vector3(face.x, base + s.y * 0.35, face.z) + along * (-0.27 + i * 0.18), along, out, 0.04, 0.04, [Color(0.1, 0.6, 0.2), Color(0.85, 0.6, 0.1), Color(0.2, 0.2, 0.2), Color(0.7, 0.1, 0.1)][i])
			"MediaSafe":
				_face_plate(m, Vector3(face.x, base + s.y / 2.0, face.z), along, out, w / 2.0 - 0.05, s.y / 2.0 - 0.05, Color(0.4, 0.41, 0.38))
				_face_plate(m, Vector3(face.x, base + s.y * 0.6, face.z) + out * 0.001 + along * (w * 0.2), along, out, 0.06, 0.06, Color(0.15, 0.15, 0.15))
			"Pdu":
				for row in 6:
					for col in 3:
						_face_plate(m, Vector3(face.x, base + 0.5 + row * 0.18, face.z) + along * (-0.15 + col * 0.15), along, out, 0.05, 0.06, dark)
				_face_plate(m, Vector3(face.x, base + 1.65, face.z), along, out, 0.12, 0.06, Color(0.85, 0.8, 0.3))
		m.commit(dress, kind + "Face", false, 0.6, 0.2)


## The night shift's leavings and the plant's fittings: mugs, in-trays and bins at
## the desks, a jacket on a chair, coat stands and clocks; cable trays and a rubber
## mat in electrical, pipe risers in the cooling plant, pallets of new servers in
## staging and paper in the print room.
static func _lived_in(geo: Node3D, dress: Node3D) -> void:
	var glazes := [Color(0.85, 0.82, 0.75), Color(0.2, 0.3, 0.55), Color(0.6, 0.15, 0.12), Color(0.25, 0.45, 0.3)]
	var n := 0
	for z in F.CUBICLE_ROWS:
		for x in F.CUBICLE_X:
			if n % 2 == 0:
				DressGroundRooms._mug(dress, Vector3(x + 0.5, 0.76, z + 0.12), glazes[n % 4])
			DressLevel0._in_tray(dress, Vector3(x - 0.48, 0.76, z - 0.05), 1 + n % 3)
			DressLevel0._bin(dress, Vector3(x - 1.05, 0, z + 0.35))
			n += 1
	var eng: Rect2 = F.STAFF_ROOMS.engineering[0]
	DressGroundRooms._coat_stand(geo, Vector3(F.door("ENGINEERING").x + 1.6, 0, F.north(eng) + 0.5))
	DressLevel3._clock(dress, Vector3(F.door("ENGINEERING").x + 4.0, 2.3, F.north(eng) + 0.11), 180, 11.8)
	DressLevel3._clock(dress, Vector3(F.mid(F.NOC).x + 7.0, 2.4, F.north(F.NOC) + 0.11), 180, 11.8)
	DressLevel3._clock(dress, Vector3(F.mid(F.BREAK_ROOM).x, 2.3, F.south(F.BREAK_ROOM) - 0.11), 0, 11.8)
	# The NOC's desks: mugs and in-trays at the places nobody is using.
	for row in F.NOC_ROWS:
		DressGroundRooms._mug(dress, Vector3(F.NOC_SEATS[0] + 0.45, 0.76, row + 0.2), glazes[int(row) % 4])
		DressLevel0._in_tray(dress, Vector3(F.NOC_SEATS[-1] + 0.6, 0.76, row - 0.1), 2)
	# Electrical: a tray over the strings to the switchgear, a rubber mat in front of it.
	var el: Rect2 = F.STAFF_ROOMS.electrical[0]
	ArtProps.cable_tray(dress, Vector3(F.mid(el).x + 1.0, 2.9, F.mid(el).z - 3.5), el.size.x - 3.0, true)
	var mat := ArtMesh.new()
	mat.plate(Vector3(el.end.x - 1.5, 0.004, F.mid(el).z), Vector3(0.55, 0, 0), Vector3(0, 0, -3.4), Color(0.08, 0.08, 0.08))
	for edge in [-1.0, 1.0]:
		mat.plate(Vector3(el.end.x - 1.5 + edge * 0.6, 0.004, F.mid(el).z), Vector3(0.04, 0, 0), Vector3(0, 0, -3.5), Color(0.85, 0.7, 0.1))
	mat.commit(dress, "SafetyMat", false, 0.9)
	# The cooling plant: risers from each chiller up to its pipe.
	var cp: Rect2 = F.STAFF_ROOMS.cooling_plant[0]
	var cm := F.mid(cp)
	var pipes := ArtMesh.new()
	for z in [-5.0, 2.5]:
		for dz in [-0.5, 0.5]:
			pipes.rod(Vector3(cm.x - 1.4, 1.8, cm.z + z + dz), Vector3(cm.x - 1.4, 2.85, cm.z + z + dz), 0.07, Color(0.25, 0.4, 0.3), 8)
	for z in [-3.0, -1.5]:  # and the pumps' up to theirs
		pipes.rod(Vector3(cp.position.x + 0.55, 1.0, cm.z + z), Vector3(cp.position.x + 0.55, 2.85, cm.z + z), 0.05, Color(0.2, 0.35, 0.55), 8)
	pipes.rod(Vector3(cp.position.x + 0.55, 2.85, cm.z - 3.0), Vector3(cm.x - 1.4, 2.85, cm.z - 3.0), 0.05, Color(0.2, 0.35, 0.55), 8)
	pipes.commit(dress, "Risers", false, 0.5, 0.5)
	# Staging: new servers on pallets, still wrapped.
	var st: Rect2 = F.STAFF_ROOMS.staging[0]
	DressGroundBack._pallet(geo, Vector3(st.end.x - 0.8, 0, F.north(st) + 5.6), 90, 2)
	DressGroundBack._pallet(geo, Vector3(st.end.x - 0.8, 0, F.north(st) + 6.9), 90, 1)
	ArtProps.crt_monitor(dress, Vector3(st.position.x + 0.5, 0.9, F.north(st) + 4.6), -90, "green")
	# The print room: a pallet of paper, a chair and a bin by the table.
	var pr: Rect2 = F.STAFF_ROOMS.print_room[0]
	DressGroundBack._pallet(geo, Vector3(pr.end.x - 1.0, 0, F.south(pr) - 0.75), 0, 1)
	DressLevel0._bin(dress, Vector3(pr.end.x - 1.2, 0, F.mid(pr).z - 1.8))
	# Fabric panels capped in dark trim, as the ground floor's are.
	var cap := ArtPalette.flat(Color(0.18, 0.19, 0.21), 0.6)
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("CubiclePanel"):
			var ps := _size_of(b)
			ArtDress.trim(dress, b.position + Vector3(0, ps.y / 2.0 + 0.015, 0), Vector3(ps.x + 0.01, 0.03, ps.z + 0.01), cap)
	# Staging: a shelf of spare parts along the back wall, under where the loft goes.
	DressGroundBack._shelving(geo, Vector3(F.mid(st).x, 0, F.south(st) - 0.36), 6.0, true, "parts", "PartsShelf", 0.5, 1.8)
	# The print room's sorting table: printouts in piles, the burster, a chair.
	var sort := Vector3(F.mid(pr).x - 3.5, 0.9, F.mid(pr).z - 0.5)
	var piles := ArtMesh.new()
	for i in 4:
		var h := 0.03 + (i % 3) * 0.025
		piles.box(sort + Vector3(-0.8 + i * 0.45, h / 2.0, (i % 2) * 0.15 - 0.1), Vector3(0.38, h, 0.28), Color(0.92, 0.95, 0.88), (i % 3 - 1) * 6.0)
		piles.box(sort + Vector3(-0.8 + i * 0.45, h + 0.001, (i % 2) * 0.15 - 0.1), Vector3(0.38, 0.002, 0.04), Color(0.7, 0.86, 0.72), (i % 3 - 1) * 6.0)
	piles.commit(dress, "Printouts", false, 0.9)
	ArtProps.sittable(ArtProps.office_chair(geo, sort + Vector3(0.3, -0.9, -0.95), 175), ArtProps.OFFICE_SEAT)
	# The tape library's operator's mug and log.
	var tl: Rect2 = F.STAFF_ROOMS.tape_library[0]
	DressGroundRooms._mug(dress, Vector3(tl.end.x - 1.95, 0.76, F.south(tl) - 3.5), glazes[2])
	DressLevel0._in_tray(dress, Vector3(tl.end.x - 2.05, 0.76, F.south(tl) - 2.55), 3)


## The polish pass: somewhere to wait in the arrival lobby, boards and clocks along
## the corridors, paper stock in the print room, spares in staging and electrical.
static func _polish(geo: Node3D, dress: Node3D) -> void:
	var lobby := F.ARRIVAL_LOBBY
	ArtProps.sofa(geo, Vector3(lobby.end.x - 0.55, 0, 25.8), 90, 2.4)
	ArtProps.potted_plant(geo, Vector3(lobby.end.x - 0.6, 0, F.north(lobby) + 0.6))
	for x in [-3.5, 3.5]:
		ArtProps.potted_plant(geo, Vector3(F.at("arrival_lift").x + x, 0, F.south(lobby) - 0.6))
	_board(dress, Vector3(lobby.end.x - 0.11, 1.6, 20.6), 90, Vector2(1.2, 0.9))
	DressLevel3._clock(dress, Vector3(lobby.position.x + 2.5, 2.3, F.north(lobby) + 0.11), 180, 11.8)
	DressLevel0._bin(dress, Vector3(lobby.position.x + 0.45, 0, 21.6))
	var mat := ArtMesh.new()
	mat.plate(Vector3(F.at("arrival_lift").x, 0.004, F.south(lobby) - 1.0), Vector3(1.1, 0, 0), Vector3(0, 0, -0.7), Color(0.16, 0.17, 0.18))
	mat.commit(dress, "LiftMat", false, 0.95)
	# The corridors: pin boards between the doors, a clock at each end of the loop.
	var south := F.SOUTH_CORRIDOR
	var north := F.NORTH_CORRIDOR
	for x in [-15.0, 19.0]:
		_board(dress, Vector3(x, 1.6, F.north(south) + 0.11), 180, Vector2(1.4, 0.9))
	for x in [-4.5, 25.0]:
		_board(dress, Vector3(x, 1.6, F.south(south) - 0.11), 0, Vector2(1.2, 0.9))
	_board(dress, Vector3(-4.0, 1.6, F.north(north) + 0.11), 180, Vector2(1.4, 0.9))
	_board(dress, Vector3(16.0, 1.6, F.south(north) - 0.11), 0, Vector2(1.2, 0.9))
	DressLevel3._clock(dress, Vector3(-4.0, 2.45, F.north(south) + 0.11), 180, 11.8)
	DressLevel3._clock(dress, Vector3(12.0, 2.45, F.south(north) - 0.11), 0, 11.8)
	# The print room: boxes of fanfold paper by the printers, stock on a shelf.
	var pr: Rect2 = F.STAFF_ROOMS.print_room[0]
	ArtProps.boxes(geo, Vector3(F.at("line_printer").x + 1.9, 0, F.south(pr) - 0.4), 0, 3)
	ArtProps.boxes(geo, Vector3(pr.position.x + 0.45, 0, F.south(pr) - 0.4), 90, 2)
	DressGroundBack._shelving(geo, Vector3(pr.position.x + 2.6, 0, F.north(pr) + 0.37), 3.0, true, "parts", "PaperShelf", 0.5, 1.8)
	# Staging: boxes in from the loading side, kept out of the back half.
	var st: Rect2 = F.STAFF_ROOMS.staging[0]
	ArtProps.boxes(geo, Vector3(st.position.x + 1.6, 0, F.north(st) + 0.4), 4, 3)
	ArtProps.boxes(geo, Vector3(st.position.x + 2.3, 0, F.north(st) + 0.45), -6, 2)
	ArtProps.boxes(geo, Vector3(st.end.x - 0.4, 0, F.north(st) + 0.7), 90, 1)
	# Electrical: the electrician's bench by the door, spare batteries on a pallet.
	var el: Rect2 = F.STAFF_ROOMS.electrical[0]
	DressGroundBack._workbench(geo, Vector3(el.end.x - 0.51, 0, F.south(el) - 3.5), 2.4)
	DressGroundBack._pallet(geo, Vector3(el.position.x + 2.0, 0, F.south(el) - 1.6), 0, 2)
	ArtProps.fire_extinguisher(dress, Vector3(F.door("ELECTRICAL").x + 1.6, 1.1, F.south(el) - 0.11), 0)
	_supervisor_office(geo, dress)
	_janitor(geo, dress)


## The shift supervisor's office: a desk facing the floor through the glass, the
## rota pinned up behind it, filing along the wall, a coat left on the chair.
static func _supervisor_office(geo: Node3D, dress: Node3D) -> void:
	var o := F.SUPERVISOR_OFFICE
	var desk := Vector3(o.position.x + 3.5, 0, F.mid(o).z - 1.0)
	ArtProps.desk(geo, desk, 90, 1.6)
	var chair := ArtProps.office_chair(geo, desk + Vector3(-0.9, 0, 0.1), -95)
	DressGroundRooms._jacket(chair)
	ArtProps.crt_monitor(dress, desk + Vector3(0.15, 0.76, -0.35), 75, "off", false)
	ArtProps.keyboard(dress, desk + Vector3(-0.15, 0.76, -0.2), 90)
	DressGroundRooms._mug(dress, desk + Vector3(-0.1, 0.76, 0.45), Color(0.2, 0.3, 0.55))
	DressLevel0._in_tray(dress, desk + Vector3(0.05, 0.76, 0.5), 3)
	ArtProps.office_chair(geo, desk + Vector3(1.1, 0, 0.3), 80)  # for whoever's called in
	_board(dress, Vector3(o.position.x + 0.11, 1.6, desk.z), -90, Vector2(1.6, 1.0))
	ArtProps.filing_cabinet(geo, Vector3(o.position.x + 0.6, 0, F.south(o) - 2.9), -90)
	DressLevel0._bin(dress, Vector3(desk.x + 0.2, 0, desk.z + 1.2))
	# The glass's frame: a rail along its top, and a bar each side of the glass at each
	# end and every two metres (on its faces, not through it).
	var frame := ArtPalette.flat(Color(0.3, 0.31, 0.33), 0.5, 0.5)
	var x_e: float = o.end.x
	var z_n: float = o.position.y
	ArtDress.trim(dress, Vector3((o.position.x + 0.12 + x_e + 0.05) / 2.0, 2.44, z_n), Vector3(x_e + 0.05 - o.position.x - 0.12, 0.07, 0.1), frame)
	for zs in [[z_n - 0.05, F.SUPERVISOR_DOOR_Z - 0.7], [F.SUPERVISOR_DOOR_Z + 0.7, o.end.y - 0.12]]:
		ArtDress.trim(dress, Vector3(x_e, 2.44, (zs[0] + zs[1]) / 2.0), Vector3(0.1, 0.07, zs[1] - zs[0]), frame)
		for z in [zs[0] + 0.1, zs[1] - 0.04]:
			for side in [-1.0, 1.0]:
				ArtDress.trim(dress, Vector3(x_e + side * 0.035, 1.7175, z), Vector3(0.025, 1.425, 0.06), frame)
	for x in [o.position.x + 2.0, o.position.x + 4.0]:
		for side in [-1.0, 1.0]:
			ArtDress.trim(dress, Vector3(x, 1.7175, z_n + side * 0.035), Vector3(0.06, 1.425, 0.025), frame)


## The janitor's closet, as the ground floor's: the mop sink at the far end, the
## cart and supplies, a bucket, brooms on hooks.
static func _janitor(geo: Node3D, dress: Node3D) -> void:
	var r: Rect2 = F.STAFF_ROOMS.janitor[0]
	DressGroundBack._mop_sink(geo, Vector3(r.position.x + 0.5, 0, F.south(r) - 0.5))
	geo.get_child(geo.get_child_count() - 1).rotation_degrees.y = 180.0  # its tap on the back wall
	DressGroundBack._shelving(geo, Vector3(r.end.x - 0.32, 0, F.mid(r).z + 0.5), 1.4, false, "clean", "JanitorShelves", 0.4)
	DressGroundBack._janitor_cart(geo, Vector3(r.position.x + 0.4, 0, F.mid(r).z - 0.5))
	DressGroundBack._mop_bucket(geo, Vector3(r.end.x - 0.4, 0, F.south(r) - 1.3))
	DressGroundBack._broom_hooks(dress, Vector3(r.end.x - 0.11, 1.55, F.north(r) + 2.3))


## A pin board with a few blank sheets and a pinned note on it (no words).
static func _board(dress: Node3D, pos: Vector3, facing: float, size: Vector2) -> void:
	var root := ArtProps.corkboard(dress, pos, facing, size)
	var sheets := ArtMesh.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos.x) * 10.0 + absf(pos.z))
	var paper := [Color(0.93, 0.92, 0.86), Color(0.95, 0.95, 0.93), Color(0.96, 0.9, 0.55), Color(0.75, 0.86, 0.95)]
	for i in 4:
		var c := Vector3((i - 1.5) * size.x * 0.22 + rng.randf_range(-0.04, 0.04), rng.randf_range(-0.15, 0.12) * size.y, -0.035)
		var w := 0.21 if i % 3 != 2 else 0.15
		sheets.box(c, Vector3(w, w * 1.3, 0.001), paper[i % paper.size()])
		sheets.box(c + Vector3(0, w * 0.6, -0.006), Vector3(0.012, 0.012, 0.008), Color(0.7, 0.15, 0.12))
	sheets.commit(root, "Sheets", false, 0.9)


## The corridors as a night's work leaves them: notices taped up by the staff
## doors (no words), a fire alarm pull at each end, trolleys and bins parked by
## the doors they serve. Staging's front half: pallets and cartons in from the
## loading side. Everything keeps to the walls; the middle stays a clear walk.
static func _corridor_life(geo: Node3D, dress: Node3D) -> void:
	var south := F.SOUTH_CORRIDOR
	var north := F.NORTH_CORRIDOR
	var sheets := ArtMesh.new()
	var paper := [Color(0.95, 0.95, 0.92), Color(0.96, 0.92, 0.6), Color(0.8, 0.9, 0.96)]
	var n := 0
	for k in F.STAFF_ROOMS:
		var d := F.door(F.STAFF_ROOMS[k][1])
		var on_south: bool = is_equal_approx(d.z, F.south(south))
		var face: float = (F.south(south) - 0.105) if on_south else (F.north(north) + 0.105)
		var x: float = d.x + (1.1 if on_south else -1.1)
		var col: Color = paper[n % paper.size()]
		sheets.plate(Vector3(x, 1.45, face), Vector3(0.105, 0, 0), Vector3(0, 0.15, 0) if on_south else Vector3(0, -0.15, 0), col)
		sheets.plate(Vector3(x, 1.59, face + (-0.002 if on_south else 0.002)), Vector3(0.03, 0, 0), Vector3(0, 0.008, 0) if on_south else Vector3(0, -0.008, 0), Color(0.85, 0.82, 0.7))  # its tape
		n += 1
	sheets.commit(dress, "DoorNotices", false, 0.9)
	# Fire alarm pulls, at the corridors' far ends.
	var red := ArtPalette.flat(Color(0.75, 0.1, 0.08), 0.4)
	for x in [south.position.x + 1.6, south.end.x - 1.6]:
		ArtDress.trim(dress, Vector3(x, 1.2, F.north(south) + 0.125), Vector3(0.11, 0.14, 0.04), red)
	for x in [north.position.x + 1.6, north.end.x - 1.6]:
		ArtDress.trim(dress, Vector3(x, 1.2, F.south(north) - 0.125), Vector3(0.11, 0.14, 0.04), red)
	# Trolleys: paper for the print room, tapes outside the tape library, a parts
	# cart by staging; bins by the break room and the restrooms.
	_trolley(geo, Vector3(F.door("PRINT").x + 2.6, 0, F.south(south) - 0.4), 0, "paper")
	_trolley(geo, Vector3(F.door("TAPE").x + 2.4, 0, F.north(north) + 0.4), 0, "tapes")
	_trolley(geo, Vector3(F.door("STAGING").x - 2.4, 0, F.south(south) - 0.4), 0, "parts")
	DressGroundBack._wheelie_bin(geo, Vector3(F.door("BREAK").x - 1.6, 0, F.south(north) - 0.35))
	DressLevel0._bin(dress, Vector3(F.door("MEN").x - 1.1, 0, F.south(south) - 0.3))
	DressLevel0._bin(dress, Vector3(F.door("ELECTRICAL").x + 1.3, 0, F.north(north) + 0.3))
	ArtProps.boxes(geo, Vector3(F.door("COOLING").x - 2.2, 0, F.north(north) + 0.35), 3, 2)
	# More of the same down the long walls, a thing every ten metres or so.
	_trolley(geo, Vector3(30.0, 0, F.south(south) - 0.4), 0, "paper")
	_trolley(geo, Vector3(-12.0, 0, F.north(south) + 0.4), 180, "tapes")
	_trolley(geo, Vector3(30.0, 0, F.north(north) + 0.4), 180, "parts")
	_trolley(geo, Vector3(3.6, 0, F.south(north) - 0.4), 0, "tapes")
	_step_ladder(geo, Vector3(-24.0, 0, F.south(south) - 0.1), 180)
	_step_ladder(geo, Vector3(-22.0, 0, F.north(north) + 0.1), 0)
	DressGroundBack._wheelie_bin(geo, Vector3(20.0, 0, F.south(south) - 0.35))
	DressGroundBack._wheelie_bin(geo, Vector3(12.0, 0, F.north(north) + 0.35))
	ArtProps.boxes(geo, Vector3(8.5, 0, F.south(south) - 0.3), 2, 1)
	ArtProps.boxes(geo, Vector3(24.0, 0, F.north(south) + 0.3), -3, 2)
	ArtProps.boxes(geo, Vector3(-20.0, 0, F.south(north) - 0.37), 5, 3)
	ArtProps.cable_drum(dress, Vector3(-40.0, 0.4, F.north(south) + 0.5), 90)
	# Staging's front half: two pallets of new kit and cartons by the bench.
	var st: Rect2 = F.STAFF_ROOMS.staging[0]
	DressGroundBack._pallet(geo, Vector3(F.door("STAGING").x - 1.5, 0, F.north(st) + 4.9), 0, 2)
	DressGroundBack._pallet(geo, Vector3(F.door("STAGING").x + 1.5, 0, F.north(st) + 4.9), 0, 1)
	ArtProps.boxes(geo, Vector3(st.position.x + 1.4, 0, F.north(st) + 1.4), -4, 2)
	ArtProps.boxes(geo, Vector3(st.end.x - 0.4, 0, F.north(st) + 1.4), 88, 3)
	ArtProps.boxes(geo, Vector3(st.end.x - 0.4, 0, F.north(st) + 2.0), 92, 2)


## A two-shelf trolley, long side along its yaw's x, loaded with `load`.
static func _trolley(geo: Node3D, pos: Vector3, yaw: float, load: String) -> void:
	var body := ArtProps._body(geo, pos, yaw, "Trolley", Vector3(0.9, 0.95, 0.5), Vector3(0, 0.475, 0))
	var m := ArtMesh.new()
	var frame := Color(0.4, 0.42, 0.44)
	for y in [0.2, 0.75]:
		m.box(Vector3(0, y, 0), Vector3(0.86, 0.03, 0.46), frame.lightened(0.1))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			m.box(Vector3(sx * 0.42, 0.47, sz * 0.21), Vector3(0.025, 0.82, 0.025), frame)
			m.rod(Vector3(sx * 0.38, 0.0, sz * 0.18), Vector3(sx * 0.38, 0.07, sz * 0.18), 0.035, Color(0.1, 0.1, 0.1), 6, true)
	m.rod(Vector3(-0.44, 0.9, -0.18), Vector3(-0.44, 0.9, 0.18), 0.015, frame.darkened(0.3), 6, true)  # the handle
	for shelf in [0.215, 0.765]:
		match load:
			"paper":
				for i in 3:
					m.box(Vector3(-0.27 + i * 0.27, shelf + 0.11, 0), Vector3(0.24, 0.2, 0.33), Color(0.62, 0.48, 0.3), (i - 1) * 3.0)
			"tapes":
				for i in 2:
					m.box(Vector3(-0.2 + i * 0.4, shelf + 0.06, 0), Vector3(0.34, 0.1, 0.3), Color(0.18, 0.2, 0.24))
					m.box(Vector3(-0.2 + i * 0.4, shelf + 0.112, 0), Vector3(0.3, 0.004, 0.26), Color(0.35, 0.45, 0.6))
			_:
				m.box(Vector3(-0.15, shelf + 0.05, 0), Vector3(0.44, 0.08, 0.36), Color(0.15, 0.3, 0.2))  # a spare board
				m.box(Vector3(0.25, shelf + 0.09, 0), Vector3(0.28, 0.16, 0.3), Color(0.62, 0.48, 0.3))
	m.commit(body, "Trolley", true, 0.6, 0.3)


## A folded step ladder stood against a wall, its back to the wall (facing 0 = wall
## to the -Z side).
static func _step_ladder(geo: Node3D, pos: Vector3, yaw: float) -> void:
	var body := ArtProps._body(geo, pos, yaw, "StepLadder", Vector3(0.5, 1.8, 0.14), Vector3(0, 0.9, 0.07))
	var m := ArtMesh.new()
	var alu := Color(0.72, 0.74, 0.76)
	for sx in [-1.0, 1.0]:
		m.box(Vector3(sx * 0.22, 0.9, 0.1), Vector3(0.04, 1.8, 0.05), alu)
		m.box(Vector3(sx * 0.2, 0.85, 0.03), Vector3(0.03, 1.7, 0.03), alu.darkened(0.15))
	for i in 5:
		m.box(Vector3(0, 0.3 + i * 0.32, 0.1), Vector3(0.4, 0.03, 0.06), alu.darkened(0.08))
	m.box(Vector3(0, 1.78, 0.07), Vector3(0.5, 0.05, 0.13), Color(0.8, 0.2, 0.12))  # its top cap
	m.commit(body, "Ladder", true, 0.5, 0.6)


## The air (ServerVents): a ribbon tied to every vent the supply comes up through
## (the openings over the ducts, and each run of perforated tiles in Server Room A's
## cold aisles), and down in the cable trench, the cable tray along its west wall,
## with what someone left under it. No words that say where anything is.
static func _vents(dress: Node3D) -> void:
	for o in ServerVents.OPENINGS:
		VentRibbon.make(dress, Vector3(o[1].x + ServerVents.INNER.x / 2.0 + 0.03, 0.0, o[1].y + 0.3), o[1].x * 40.0)
	for z in F.BANK_ROWS + F.COMPUTE_ROWS:
		for x0 in [-11.1, -5.6, 2.0, 7.5]:
			VentRibbon.make(dress, Vector3(F.BANK_AISLE_X + x0 + 0.3, 0.004, z + 0.45 + 0.6 + 0.31), x0 * 40.0 + z * 10.0)
	# The trench's cable tray: a wire tray high on the west wall, on a bracket every
	# 1.5 m, cables laid in it.
	var y: float = ServerVents.Y + 0.84  # its underside
	var x: float = ServerVents.TRENCH_X - ServerVents.INNER.x / 2.0 + 0.005 + 0.15  # 5 mm off the wall
	var z0 := ServerVents.TRUNK_Z + ServerVents.INNER.x / 2.0 + 0.3
	var z1: float = ServerVents.OPENINGS[0][1].y - ServerVents.INNER.x / 2.0 - 0.2
	var steel := Color(0.55, 0.57, 0.58)
	var tray := ArtMesh.new()
	tray.box(Vector3(x, y + 0.005, (z0 + z1) / 2.0), Vector3(0.3, 0.01, z1 - z0), steel)
	for side in [-1.0, 1.0]:
		tray.box(Vector3(x + side * 0.145, y + 0.035, (z0 + z1) / 2.0), Vector3(0.01, 0.05, z1 - z0), steel)
	tray.box(Vector3(x - 0.02, y + 0.032, (z0 + z1) / 2.0), Vector3(0.2, 0.044, z1 - z0 - 0.1), Color(0.15, 0.2, 0.35))  # the cables
	var n := int((z1 - z0) / 1.5)
	for i in n + 1:
		tray.box(Vector3(x, y - 0.015, z0 + 0.1 + i * (z1 - z0 - 0.2) / n), Vector3(0.28, 0.02, 0.03), steel.darkened(0.3))  # a bracket
	tray.commit(ArtProps._node(dress, Vector3.ZERO, 0, "TrenchTray"), "Tray", false, 0.5, 0.5)
	# Under it, in felt pen, and on the trench floor below: a snack wrapper and a
	# flashlight battery (approved 2026-12-14, plan/approvals/hiding-spot-scratches.md).
	var pen := Label3D.new()
	pen.name = "TrenchScratch"
	pen.text = ServerVents.SCRATCH_TEXT
	pen.font = NotebookArt.hand_font()
	pen.font_size = 48
	pen.pixel_size = 0.0005
	pen.modulate = Color(0.06, 0.07, 0.12)
	pen.outline_size = 0
	pen.double_sided = false
	pen.position = Vector3(x, y - 0.003, ServerVents.SCRATCH.y)
	pen.rotation_degrees.x = 90.0  # its face down, read by someone headed north on their back
	dress.add_child(pen)
	var left := ArtMesh.new()
	var floor_y: float = ServerVents.Y + 0.01
	var at := Vector3(ServerVents.TRENCH_X + 0.25, floor_y, ServerVents.SCRATCH.y + 0.3)
	left.box(at + Vector3(0, 0.004, 0), Vector3(0.11, 0.006, 0.07), Color(0.75, 0.15, 0.12), 25.0)  # the wrapper
	left.box(at + Vector3(0.01, 0.009, 0.005), Vector3(0.05, 0.002, 0.04), Color(0.95, 0.8, 0.2), 25.0)  # its label
	left.rod(at + Vector3(-0.2, 0.022, -0.15), at + Vector3(-0.15, 0.022, -0.11), 0.017, Color(0.15, 0.15, 0.16), 8, true)  # the battery
	left.commit(ArtProps._node(dress, Vector3.ZERO, 0, "TrenchLeftovers"), "Leftovers", false, 0.7)


## F3: staging's loft. Two hooks on the boarding where its ladder hung; up on the
## deck, the ladder itself, pulled up after them, and where they waited: a blanket,
## water, a snack wrapper (no words: the trench's line says who).
static func _loft(dress: Node3D) -> void:
	var d := F.LOFT
	var top: float = F.LOFT_TOP
	var m := ArtMesh.new()
	var steel := Color(0.3, 0.31, 0.32)
	var face: float = d.position.y + 0.01  # the boarding's face
	for x in [d.position.x + 0.75, F.LOFT_GAP_END - 0.75]:
		m.rod(Vector3(x, 2.9, face), Vector3(x, 2.9, face - 0.08), 0.012, steel, 6, true)
		m.rod(Vector3(x, 2.9, face - 0.08), Vector3(x, 2.98, face - 0.08), 0.012, steel, 6, true)
	# The ladder, lying along the back of the deck.
	var alu := Color(0.72, 0.74, 0.76)
	var y := top + 0.022
	for z in [28.75, 29.15]:
		m.rod(Vector3(36.0, y, z), Vector3(39.6, y, z), 0.02, alu, 6, true)
	for i in 12:
		var x := 36.15 + i * 0.3
		m.rod(Vector3(x, y, 28.75), Vector3(x, y, 29.15), 0.014, alu, 6)
	m.commit(ArtProps._node(dress, Vector3.ZERO, 0, "LoftLadder"), "Ladder", false, 0.5, 0.6)
	var left := ArtMesh.new()
	var at := Vector3(34.5, top, 28.7)
	left.box(at + Vector3(0, 0.007, 0), Vector3(1.5, 0.012, 0.95), Color(0.3, 0.34, 0.3), 6.0)  # the blanket
	left.box(at + Vector3(-0.35, 0.019, 0.05), Vector3(0.7, 0.012, 0.8), Color(0.3, 0.34, 0.3), 8.0)  # folded back
	var water := Color(0.55, 0.7, 0.85)
	left.rod(Vector3(35.55, top + 0.035, 28.2), Vector3(35.72, top + 0.035, 28.36), 0.035, water, 8, true)
	left.rod(Vector3(35.9, top + 0.001, 28.9), Vector3(35.9, top + 0.24, 28.9), 0.035, water, 8, true)  # one still standing
	var w := Vector3(35.3, top, 29.45)
	left.box(w + Vector3(0, 0.004, 0), Vector3(0.11, 0.006, 0.07), Color(0.75, 0.15, 0.12), -20.0)  # the wrapper
	left.box(w + Vector3(0.01, 0.009, 0.005), Vector3(0.05, 0.002, 0.04), Color(0.95, 0.8, 0.2), -20.0)
	left.commit(ArtProps._node(dress, Vector3.ZERO, 0, "LoftLeftovers"), "Leftovers", false, 0.7)


## F4: the jammed robot's side cover, taken off and leaning on the wall by it,
## and the tech's torch on the floor (no words).
static func _tape_robot(dress: Node3D) -> void:
	var m := ArtMesh.new()
	var g: Vector3 = F.TAPE_GEARS
	var wall: float = F.STAFF_ROOMS.tape_library[0].position.y + 0.1  # the north wall's face
	var lean := Basis(Vector3.RIGHT, deg_to_rad(-12.0))
	m.oriented_box(Vector3(g.x + 1.1, 0.88, wall + 0.11), Vector3(0.84, 1.8, 0.02), Color(0.24, 0.25, 0.28), lean)
	m.rod(Vector3(g.x + 0.55, 0.035, -42.6), Vector3(g.x + 0.75, 0.035, -42.75), 0.035, Color(0.15, 0.15, 0.16), 8, true)
	m.commit(ArtProps._node(dress, Vector3.ZERO, 0, "TapeRobotCover"), "Cover", false, 0.6)
