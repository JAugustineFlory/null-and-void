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
		{"names": ["TapeLibrary", "UpsBatteries", "RackCart"], "mat": ArtPalette.surface("rack_front")},
		{"names": ["TapeShelf", "Pdu"], "mat": ArtPalette.flat(Color(0.42, 0.44, 0.46), 0.6, 0.2)},
		{"names": ["Chiller", "AirHandler"], "mat": ArtPalette.flat(Color(0.8, 0.8, 0.76), 0.5, 0.3)},
		{"names": ["Pipe"], "mat": ArtPalette.flat(Color(0.25, 0.42, 0.3), 0.4, 0.5)},
		{"names": ["StagingBench"], "mat": ArtPalette.flat(Color(0.3, 0.45, 0.55), 0.6)},
		{"names": ["CubiclePanel"], "mat": ArtPalette.flat(Color(0.42, 0.46, 0.55), 0.95)},
		{"names": ["OfficePartition"], "mat": ArtPalette.surface("drywall")},
		{"names": ["StallWall"], "mat": ArtPalette.flat(Color(0.55, 0.6, 0.62), 0.5, 0.2)},
		{"names": ["Crac"], "mat": ArtPalette.flat(Color(0.8, 0.8, 0.76), 0.5, 0.3)},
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
		{"names": ["Floor"], "zone": F.zone(F.STAFF_ROOMS.electrical[0], 3.5), "mat": ArtPalette.surface("concrete")},
		{"names": ["Wall_"], "zone": _back_walls(F.STAFF_ROOMS.electrical[0], 3.5), "mat": ArtPalette.surface("concrete")},
		{"names": ["Floor", "Ceiling"], "zone": F.zone(F.STAFF_ROOMS.cooling_plant[0], 4.0), "mat": ArtPalette.surface("concrete")},
		{"names": ["Wall_"], "zone": _back_walls(F.STAFF_ROOMS.cooling_plant[0], 4.0), "mat": ArtPalette.surface("concrete")},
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
	for row in F.NOC_ROWS:
		for x in F.NOC_SEATS:
			if is_equal_approx(x, log_at.x) and absf(row + 0.1 - log_at.z) < 0.5:
				continue  # the shift log lies here: room to stand and read it
			ArtProps.sittable(ArtProps.office_chair(geo, Vector3(x, 0, row + 0.8), fmod(x + row, 3.0) * 7.0 - 10.0), ArtProps.OFFICE_SEAT)  # pushed back a little askew
			ArtProps.keyboard(dress, Vector3(x, 0.76, row + 0.15), 0)
	# A terminal at every place, the shift log's too, switched off for the night.
	for row in F.NOC_ROWS:
		for x in F.NOC_SEATS:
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
