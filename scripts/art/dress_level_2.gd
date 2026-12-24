class_name DressLevel2
extends RefCounted
## Furnishing for Level 2, the security floor: an institutional floor of painted
## block and lino, carpet where the guards sit, and Secure Lab B's clean white.
## Called once at the end of Level 2's build(), before navigation bakes.
##
## Nothing added here collides. The Watcher moves only while nobody can see it,
## and what blocks a line of sight or a path is part of that puzzle, so every
## prop is visual only (ArtDress.visual_only) and stands against a wall or in
## the footprint of a Greybox block that is already there. The vent and the
## ledge get nothing that points at them.

## The material zones, from the rooms in SecurityFloor, each 10 cm inside its walls.
static var LANDING := SecurityFloor.zone(SecurityFloor.LANDING, 3.5)
static var OFFICE := SecurityFloor.zone(SecurityFloor.OFFICE, 3.5)
static var RECEPTION := SecurityFloor.zone(SecurityFloor.RECEPTION, 3.5)
static var CAMERA_ROOM := SecurityFloor.zone(SecurityFloor.CAMERA_ROOM, 3.5)
## Secure Lab B's own half of each wall it shares is white too (zone with no inset).
static var LAB := SecurityFloor.zone(SecurityFloor.LAB_B, 4.0, 0.0)
## The lab wing's labs (A, support, C) and its research office.
static var WING_LABS := [SecurityFloor.zone(SecurityFloor.LAB_A, 4.0, 0.0), SecurityFloor.zone(SecurityFloor.LAB_SUPPORT, 4.0, 0.0), SecurityFloor.zone(SecurityFloor.LAB_C, 4.0, 0.0)]
static var WING_RESEARCH := SecurityFloor.zone(SecurityFloor.RESEARCH, 3.5)
## The lab corridor and the halls at its ends: bare concrete, their own halves of the
## walls included.
static var SERVICE := [SecurityFloor.zone(SecurityFloor.SERVICE, 3.5, 0.0), SecurityFloor.zone(SecurityFloor.NORTH_HALL, 3.5, 0.0),
	SecurityFloor.zone(SecurityFloor.SOUTH_HALL, 3.5, 0.0)]
## Every room and corridor, for ArtDress.explain_dark.
static var DARK_CHECK := [
	LANDING, OFFICE, RECEPTION, CAMERA_ROOM, LAB,
	SecurityFloor.box(SecurityFloor.SERVICE, 3),  # the lab corridor
	SecurityFloor.box(SecurityFloor.CORRIDOR, 3),
	SecurityFloor.box(SecurityFloor.VESTIBULE, 3), SecurityFloor.box(SecurityFloor.EXIT_LOBBY, 3),
	SecurityFloor.box(SecurityFloor.PATROL, 3),
	SecurityFloor.box(SecurityFloor.SOUTH_HALL, 3), SecurityFloor.box(SecurityFloor.NORTH_HALL, 3),  # the halls round the west block
	# The side rooms that stand open, 20 cm short of their north and south walls. The
	# rooms the rebuild adds stay dark behind locked doors until they're furnished.
	SecurityFloor.box(SecurityFloor.INTERVIEW.grow_individual(0, -0.2, 0, -0.2), 3),
	SecurityFloor.box(SecurityFloor.BRIEFING.grow_individual(0, -0.2, 0, -0.2), 3),
	SecurityFloor.box(SecurityFloor.LOCKERS.grow_individual(0, -0.2, 0, -0.2), 3),
]


static func apply(level: LevelBase) -> void:
	var geo := level.geo
	var dress := ArtDress.dressing_root(level)
	var carpet := ArtPalette.surface("carpet", Color(0.75, 0.85, 1.05))
	var lino := ArtPalette.surface("floor_tile", Color(0.82, 0.84, 0.82))
	var block := ArtPalette.surface("drywall", Color(0.88, 0.9, 0.9))
	var lab_white := ArtPalette.surface("drywall", Color(1.33, 1.42, 1.6))
	var concrete := ArtPalette.surface("concrete")
	var metal_green := ArtPalette.flat(Color(0.32, 0.38, 0.33), 0.5, 0.4)
	ArtDress.reskin(geo, [
		{"names": ["NightDesk", "BoothDesk", "PanelDesk", "Desk", "ShiftLeadDesk", "OperatorDesk", "PodDesk", "PrinterTable", "CoffeeCounter", "Lectern", "ObservationShelf", "BreakTable", "SignOutCounter", "SysTable", "StudyDesk", "StudyTable", "InterviewTable", "BriefingTable", "ValeDesk"], "mat": ArtPalette.surface("laminate")},
		{"names": ["FilingCabinet", "SupplyCupboard"], "mat": ArtPalette.flat(Color(0.55, 0.56, 0.52), 0.55, 0.5)},
		{"names": ["ColdRoom"], "mat": ArtPalette.flat(Color(0.88, 0.9, 0.92), 0.45, 0.3)},
		{"names": ["FlammablesCabinet"], "mat": ArtPalette.flat(Level2Wing.FLAMMABLES, 0.5, 0.4)},
		{"names": ["MonitorDesk", "RecorderDesk"], "mat": ArtPalette.surface("laminate", Color(0.55, 0.55, 0.58))},
		{"names": ["LabBench"], "mat": ArtPalette.flat(Color(0.86, 0.87, 0.86), 0.4)},
		{"names": ["Lockers", "LockerRow", "LockerWall"], "mat": metal_green},
		{"names": ["LabWorktop"], "mat": ArtPalette.flat(Color(0.1, 0.1, 0.11), 0.3)},
		{"names": ["TapeRack"], "mat": ArtPalette.surface("rack")},
		{"names": ["Bench"], "mat": ArtPalette.surface("laminate", Color(1.1, 1.0, 0.9))},
		{"names": ["Crate"], "mat": ArtPalette.flat(Color(0.62, 0.48, 0.3), 0.9)},
		{"names": ["Vent"], "mat": ArtPalette.surface("metal")},
		{"names": ["Floor"], "zone": OFFICE, "mat": carpet},
		{"names": ["Floor"], "zone": RECEPTION, "mat": carpet},
		{"names": ["Floor"], "zone": CAMERA_ROOM, "mat": carpet},
		{"names": ["Floor"], "zone": LAB, "mat": ArtPalette.surface("floor_tile", Color(1.3, 1.32, 1.32))},
		{"names": ["Wall_"], "zone": LAB, "mat": lab_white},
		{"names": ["Floor"], "zone": WING_LABS[0], "mat": ArtPalette.surface("floor_tile", Color(1.3, 1.32, 1.32))},
		{"names": ["Floor"], "zone": WING_LABS[1], "mat": ArtPalette.surface("floor_tile", Color(1.3, 1.32, 1.32))},
		{"names": ["Floor"], "zone": WING_LABS[2], "mat": ArtPalette.surface("floor_tile", Color(1.3, 1.32, 1.32))},
		{"names": ["Wall_"], "zone": WING_LABS[0], "mat": lab_white},
		{"names": ["Wall_"], "zone": WING_LABS[1], "mat": lab_white},
		{"names": ["Wall_"], "zone": WING_LABS[2], "mat": lab_white},
		{"names": ["Floor"], "zone": WING_RESEARCH, "mat": carpet},
		{"names": ["Ceiling"], "zone": LAB, "mat": ArtPalette.surface("ceiling_tile", Color(1.05, 1.05, 1.05))},
		{"names": ["Floor", "Wall_", "Ceiling"], "zone": SERVICE[0], "mat": concrete},
		{"names": ["Floor", "Wall_", "Ceiling"], "zone": SERVICE[1], "mat": concrete},
		{"names": ["Floor", "Wall_", "Ceiling"], "zone": SERVICE[2], "mat": concrete},
		{"names": ["Floor"], "mat": lino},
		{"names": ["Wall_"], "mat": block},
		{"names": ["Ceiling"], "mat": ArtPalette.surface("ceiling_tile")},
	])
	var legs := ArtPalette.flat(Color(0.3, 0.3, 0.31), 0.5, 0.6)
	for b in geo.get_children():
		if b is StaticBody3D and ArtDress._name_matches(b.name, ["Desk", "ShiftLeadDesk", "OperatorDesk", "PodDesk", "PrinterTable", "InterviewTable", "BriefingTable", "StudyTable"]):
			ArtDress.table_look(b, ArtPalette.surface("laminate"), legs)

	_front(geo, dress)
	_side_rooms(geo, dress)
	_back(dress)
	_kept(geo, dress)
	_staff(geo, dress)
	_equipment(geo, dress)
	_wing(geo, dress)
	_outside(level)

	ArtDress.link_light_panels(level)
	ArtKit.dress_stairwells(level)
	ArtMood.polish_floor(level)
	var vent: Array = []  # the vent's duct runs over these, between the rooms
	for leg in SecurityFloor.VENT_LEGS:
		var a: Vector3 = leg[0]
		var b: Vector3 = leg[1]
		var n := ceili(a.distance_to(b))
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			vent.append(Vector3(p.x, 0, p.z))
	ArtDress.explain_dark(level, DARK_CHECK, 3.6, vent)
	var lab = level.get("lab")
	var rourke: Node3D = lab.get("rourke") if lab else null
	if rourke:
		NpcLook.attach(rourke, CharacterLooks.rourke(), level.hud)


## A prop that's only seen (see the header).
static func _see(prop: Node) -> Node:
	return ArtDress.visual_only(prop)


## The landing, the booth's corridor, the Security Office and the way out.
static func _front(geo: Node3D, dress: Node3D) -> void:
	ArtProps.fire_extinguisher(dress, SecurityFloor.carry(Vector3(3.0, 1.1, 9.89)), 0)
	ArtProps.fire_extinguisher(dress, SecurityFloor.carry(Vector3(4.5, 1.1, 2.11)), 180)
	ArtProps.poster(dress, SecurityFloor.carry(Vector3(-1.0, 1.6, 5.89)), 0,
		"SECURITY FLOOR\n\nVisitors must be escorted\nat all times.\n\nBadges visible, please.", Vector2(0.5, 0.65))
	# Security Office: locker doors on the gear lockers, a noticeboard of shift life.
	var line := ArtPalette.flat(Color(0.2, 0.23, 0.2), 0.5)
	for k in 9:
		ArtDress.trim(dress, SecurityFloor.carry(Vector3(2.6 + k * 0.4, 1.3, -5.94)), Vector3(0.012, 2.5, 0.01), line)
	for k in 8:
		ArtDress.trim(dress, SecurityFloor.carry(Vector3(2.8 + k * 0.4, 1.5, -5.935)), Vector3(0.03, 0.12, 0.015), ArtPalette.flat(Color(0.7, 0.7, 0.72), 0.3, 0.8))  # handles
	var board := ArtProps.corkboard(dress, SecurityFloor.carry(Vector3(5.89, 1.6, -2.5)), 90, Vector2(1.2, 0.85))
	ArtProps.clipboard(board, Vector3(-0.35, 0.0, -0.02), 0, "OVERTIME SIGN-UP", false)
	ArtProps.memo(board, Vector3(0.1, 0.05, -0.017), 0, "LOST BADGES\nReport them the same night.")
	ArtProps.memo(board, Vector3(0.42, -0.05, -0.017), 0, "XMAS PARTY\nDec 19, cafeteria")
	# The night shift's chairs in place of their blocks, the shift lead's monitor, the coffee.
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("OfficeSeat"):
			ArtDress.hide_block(b)
			for c in Level2Floor.OFFICE_CHAIRS + Level2Floor.KEPT_CHAIRS + Level2Floor.SYS_CHAIRS + Level2Wing.STUDY_CHAIRS:
				if Vector2(c[0].x, c[0].z).distance_to(Vector2(b.position.x, b.position.z)) < 0.05:
					_see(ArtProps.office_chair(dress, c[0], c[1]))
	var lead := Level2Floor.LEAD_DESK
	ArtProps.crt_monitor(dress, Vector3(lead.x, Level2Floor.LEAD_DESK_SIZE.y, lead.z), -90.0)
	for at in Level2Floor.OPERATOR_DESKS:
		ArtProps.crt_monitor(dress, Vector3(at.x, Level2Floor.OPERATOR_DESK_SIZE.y, at.z), -90.0)
	var top := Level2Floor.POD_SIZE.y
	for pod in Level2Floor.PODS:
		for dz in [-0.8, 0.8]:
			ArtProps.crt_monitor(dress, Vector3(pod.x - 0.4, top, pod.z + dz), 90.0)
			ArtProps.crt_monitor(dress, Vector3(pod.x + 0.4, top, pod.z + dz), -90.0)
	var table := Level2Floor.PRINTER_TABLE
	var table_top := table.y + Level2Floor.PRINTER_TABLE_SIZE.y / 2.0
	ArtProps.dot_matrix_printer(dress, Vector3(table.x - 0.4, table_top, table.z - 0.05), 180.0)
	ArtProps.fax_machine(dress, Vector3(table.x + 0.4, table_top, table.z - 0.05), 180.0)
	ArtProps.corkboard(dress, Vector3(2.6, 1.6, -12.47), 180.0)
	_see(ArtProps.potted_plant(dress, Vector3(-10.05, 0, -12.05)))
	_see(ArtProps.potted_plant(dress, Vector3(1.5, 0, 5.5)))
	var counter := Level2Floor.COFFEE_COUNTER
	var counter_top := counter.y + Level2Floor.COFFEE_COUNTER_SIZE.y / 2.0
	ArtProps.coffee_maker(dress, Vector3(counter.x, counter_top, counter.z - 0.25), 90.0)
	ArtProps.poster(dress, SecurityFloor.carry(Vector3(-1.89, 1.5, -14.0)), -90,
		"IN CASE OF FIRE\nDO NOT USE ELEVATOR\n\nUSE STAIRS", Vector2(0.5, 0.4), Color(0.93, 0.92, 0.86), 22)
	# The night desk: the guard's chair in place of its block, a plant, a bench for visitors.
	var chair := geo.get_node_or_null("NightDeskChair")
	if chair:
		ArtDress.hide_block(chair)
		_see(ArtProps.office_chair(dress, Vector3(chair.position.x, 0, chair.position.z - 0.1), 6))
	var rec := SecurityFloor.RECEPTION
	_see(ArtProps.potted_plant(dress, Vector3(rec.position.x + 0.6, 0, rec.end.y - 0.6)))
	for x in [-1.0, -0.4, 0.2]:  # visitors' chairs along the south wall
		_see(ArtProps.cafe_chair(dress, Vector3(x, 0, rec.end.y - 0.35), 0, Color(0.3, 0.32, 0.38)))
	ArtProps.poster(dress, Vector3(Level2Floor.NIGHT_DESK.x + 3.0, 1.7, rec.position.y + 0.11), 180,
		"NIGHT DESK\n18:00 - 06:00\n\nAfter hours, all visitors\nsign in here.", Vector2(0.5, 0.6))


## The patrol corridor and the rooms off it.
static func _side_rooms(geo: Node3D, dress: Node3D) -> void:
	var east := SecurityFloor.PATROL.end.x - 0.11  # the patrol corridor's east wall
	ArtProps.fire_extinguisher(dress, Vector3(east, 1.1, -13.0), 90)
	ArtProps.poster(dress, Vector3(east, 1.6, -1.5), 90,
		"EMPLOYEE ASSISTANCE\n\nTalk to someone, any time.\nConfidential.\n\nCall ext. 2900", Vector2(0.45, 0.6))
	ArtProps.poster(dress, Vector3(east, 1.6, -25.0), 90,
		"HALCYON SECURITY\n\nProfessional.\nVigilant.\nCourteous.", Vector2(0.45, 0.6))
	# Interview room: two folding chairs either side of the table.
	var grey := Color(0.36, 0.37, 0.4)
	for b in geo.get_children():
		var table := Level2Floor.INTERVIEW_TABLE
		if b is StaticBody3D and b.name.begins_with("Chair") and absf(b.position.z - table.z) < 0.1 and absf(b.position.x - table.x) < 2.0:
			ArtDress.hide_block(b)
			_see(ArtProps.cafe_chair(dress, Vector3(b.position.x, 0, table.z), -90.0 if b.position.x < table.x else 90.0, grey))
	# Briefing room: chairs down both sides, a frame and tray on the whiteboard.
	var bt := Level2Floor.BRIEFING_TABLE
	for dz in [-1.5, -0.5, 0.5, 1.5]:
		_see(ArtProps.cafe_chair(dress, Vector3(bt.x - 0.95, 0, bt.z + dz), -90, grey))
		_see(ArtProps.cafe_chair(dress, Vector3(bt.x + 0.95, 0, bt.z + dz), 90, grey))
	var frame := ArtPalette.flat(Color(0.72, 0.73, 0.75), 0.3, 0.8)
	var wb := Level2Floor.WHITEBOARD
	for dy in [-0.57, 0.57]:
		ArtDress.trim(dress, wb + Vector3(0.01, dy, 0), Vector3(0.03, 0.04, 2.26), frame)
	for dz in [-1.12, 1.12]:
		ArtDress.trim(dress, wb + Vector3(0.01, 0, dz), Vector3(0.03, 1.18, 0.04), frame)
	ArtDress.trim(dress, Vector3(wb.x + 0.05, 0.92, wb.z), Vector3(0.08, 0.02, 1.6), frame)  # marker tray
	# Locker room: doors and vents on both faces of each row.
	var line := ArtPalette.flat(Color(0.2, 0.23, 0.2), 0.5)
	for row in Level2Floor.LOCKER_ROWS:
		for side in [-1.0, 1.0]:
			var face: float = row.z + side * 0.255
			for k in 10:
				ArtDress.trim(dress, Vector3(row.x - 1.8 + k * 0.4, 1.0, face), Vector3(0.012, 1.9, 0.01), line)
			for k in 9:
				ArtDress.trim(dress, Vector3(row.x - 1.6 + k * 0.4, 1.75, face), Vector3(0.2, 0.08, 0.008), line)  # vents


## The tower's walls outside the floor, walked with the outside on your left: the north
## face, the exit lobby's east wall, the setback round the vestibule, the east face
## behind the ledge.
const OUTLINE := [Vector2(-40.1, -40.1), Vector2(6.1, -40.1), Vector2(6.1, -20.1), Vector2(4.1, -20.1),
	Vector2(4.1, -12.7), Vector2(12.1, -12.7), Vector2(12.1, 18.1), Vector2(-40.1, 18.1), Vector2(-40.1, -40.1)]


## Outside the ledge: twenty-two floors of facade dropping to the campus far below,
## eight more up to the roof, a window-cleaning cradle parked overhead with its tarp
## flapping, and litter blowing along the wall.
static func _outside(level: LevelBase) -> void:
	var sky := ArtSkyline.backdrop(level, "level_2")
	var up := ArtSkyline.floor_height(ArtSkyline.FLOORS["level_2"])
	var roof := ArtSkyline.roof_height() - up
	var outline := PackedVector2Array(OUTLINE)
	ArtSkyline.facade(sky, outline, -up, -0.2, "FacadeBelow")
	ArtSkyline.facade(sky, outline, 3.2, roof, "FacadeAbove")
	# Level 2's dark slab far below would hide the campus; its collision stays.
	var far := level.geo.get_node_or_null("FarBelow")
	if far:
		ArtDress.hide_block(far)
	# The moonlight on the ledge has no fitting to hang from: no glowing panel in mid-air.
	for l in level.lights.get("outside", []):
		var panel := ArtDress._panel_for(level.geo, l)
		if panel:
			panel.visible = false
	for i in 3:
		var corner: Vector3 = [Vector3(12.4, roof + 0.6, 18.4), Vector3(12.4, roof + 0.6, -12.4), Vector3(-40.4, roof + 0.6, -40.4)][i]
		ArtSkyline.beacon(sky, corner, true, 0.3 * i)
	# The cradle, four floors up: too high to reach, hung from davits on the roof.
	var cradle_y := ArtSkyline.floor_height(26) - up
	var steel := Color(0.3, 0.31, 0.32)
	var basket := Greybox.box_mesh(Vector3(0.8, 1.1, 3.2))
	ArtSkyline.piece(sky, basket, Vector3(12.6, cradle_y + 0.55, -2.5), steel, 0.0, "Cradle")
	for z in [-3.9, -1.1]:
		var cable := Greybox.box_mesh(Vector3(0.03, roof - cradle_y - 1.1, 0.03))
		ArtSkyline.piece(sky, cable, Vector3(12.6, (roof + cradle_y + 1.1) / 2.0, z), Color(0.4, 0.4, 0.42), 0.0, "Cable")
		var davit := Greybox.box_mesh(Vector3(1.0, 0.15, 0.15))
		ArtSkyline.piece(sky, davit, Vector3(12.55, roof + 0.3, z), steel, 0.0, "Davit")
	var tarp := QuadMesh.new()
	tarp.size = Vector2(2.4, 1.7)
	tarp.subdivide_width = 8
	tarp.subdivide_depth = 6
	tarp.center_offset = Vector3(0, -0.85, 0)
	var sheet := ArtSkyline.piece(sky, tarp, Vector3(13.02, cradle_y + 0.2, -2.5), Color(0.16, 0.26, 0.42), 0.12, "Tarp")
	sheet.rotation_degrees.y = 90
	# Litter on the wind, blowing north along the wall past the ledge.
	var litter := CPUParticles3D.new()
	litter.name = "Litter"
	var scrap := QuadMesh.new()
	scrap.size = Vector2(0.16, 0.11)
	litter.mesh = scrap
	litter.amount = 10
	litter.lifetime = 4.5
	litter.preprocess = 4.5
	litter.position = Vector3(13.6, 0.8, -2.5) - sky.position
	litter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	litter.emission_box_extents = Vector3(0.7, 2.2, 11.0)
	litter.direction = Vector3(0, 0.15, -1)
	litter.spread = 20.0
	litter.initial_velocity_min = 2.5
	litter.initial_velocity_max = 5.0
	litter.gravity = Vector3(0, -0.5, 0)
	litter.particle_flag_rotate_y = true
	litter.angular_velocity_min = 180.0
	litter.angular_velocity_max = 420.0
	var tints := Gradient.new()
	tints.set_color(0, Color(0.85, 0.84, 0.78))
	tints.set_color(1, Color(0.4, 0.3, 0.18))
	litter.color_initial_ramp = tints
	litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paper := ArtSkyline.material(sky, ArtSkyline.PIECE)
	paper.set_shader_parameter("albedo", Color(0.7, 0.7, 0.7))
	litter.material_override = paper
	sky.add_child(litter)


## The lab corridor and the camera room.
static func _back(dress: Node3D) -> void:
	var pipe := ArtPalette.flat(Color(0.45, 0.47, 0.45), 0.5, 0.6)
	var s := SecurityFloor.SERVICE
	var mid_z := s.position.y + s.size.y / 2.0
	for y in [2.75, 2.95]:
		ArtDress.trim(dress, Vector3(s.position.x + 0.14, y, mid_z), Vector3(0.08, 0.08, s.size.y - 0.2), pipe)
	ArtDress.trim(dress, Vector3(s.end.x - 0.14, 2.9, mid_z), Vector3(0.06, 0.06, s.size.y - 0.2), ArtPalette.flat(Color(0.65, 0.2, 0.15), 0.5))  # sprinkler main
	# Camera room: tape spines along the rack, labelled by hand.
	var black := ArtPalette.flat(Color(0.06, 0.06, 0.07), 0.4)
	var labels := ArtPalette.flat(Color(0.92, 0.9, 0.84), 0.9)
	var rack := Level2Floor.TAPE_RACK
	for row in 4:
		var y := 0.35 + row * 0.45
		ArtDress.trim(dress, Vector3(rack.x, y - 0.1, rack.z + 0.26), Vector3(2.9, 0.02, 0.03), ArtPalette.flat(Color(0.3, 0.3, 0.32), 0.4, 0.6))
		for k in 14:
			if (k * 7 + row * 3) % 11 == 0:
				continue  # a gap where a tape was taken out
			var x: float = rack.x - 1.35 + k * 0.2
			ArtDress.trim(dress, Vector3(x, y + 0.02, rack.z + 0.27), Vector3(0.16, 0.22, 0.02), black)
			ArtDress.trim(dress, Vector3(x, y + 0.06, rack.z + 0.282), Vector3(0.12, 0.05, 0.004), labels)


## The kept rooms' things drawn over their blocks (Level2Floor._kept_rooms, Level2Lab):
## Secure Lab B's benches and equipment, the CCTV room's recorders, the locker room's
## wall lockers and showers, the briefing room's board, the interview room's camera.
static func _kept(geo: Node3D, dress: Node3D) -> void:
	for b in geo.get_children():
		if b is StaticBody3D and ArtDress._name_matches(b.name, ["LabBench", "LabKit", "LabStool", "RecorderRack"]):
			ArtDress.hide_block(b)
	# Secure Lab B: the benches, the fume hood (offline), the cabinets, the stools.
	for b in Level2Lab.BENCHES:
		_see(ArtProps.lab_bench(dress, b[0], 0.0 if b[2] > 0 else 180.0, b[1]))
	for e in Level2Lab.EQUIPMENT:
		var at: Vector3 = e[0]
		match e[3]:
			"fume_hood": _see(ArtProps.fume_hood(dress, at, e[1], false))
			"biosafety_cabinet": _see(ArtProps.biosafety_cabinet(dress, at, e[1], false))
			"upright_freezer": _see(ArtProps.upright_freezer(dress, at, e[1], true))
			"autoclave": _see(ArtProps.autoclave(dress, at, e[1], false))
	for at in Level2Lab.STOOLS:
		_see(ArtProps.bar_stool(dress, at, 0.72, Color(0.2, 0.22, 0.26)))
	# The CCTV room's time-lapse recorders, still running; the one behind the glass.
	for at in Level2Floor.RECORDER_RACKS:
		_see(ArtProps.vcr_rack(dress, at, 0.0, 6, true))
	_see(ArtProps.vcr_rack(dress, Level2Floor.OBSERVATION_RECORDER, 180.0, 2, true))
	# The wall lockers: doors and vents on their face.
	var line := ArtPalette.flat(Color(0.2, 0.23, 0.2), 0.5)
	var w := Level2Floor.WALL_LOCKERS
	var size := Level2Floor.WALL_LOCKERS_SIZE
	var face := w.x + size.x / 2.0 + 0.005
	var n := roundi(size.z / 0.4)
	for k in n + 1:
		ArtDress.trim(dress, Vector3(face, 1.0, w.z - size.z / 2.0 + k * 0.4), Vector3(0.01, 1.9, 0.012), line)
	for k in n:
		ArtDress.trim(dress, Vector3(face, 1.75, w.z - size.z / 2.0 + 0.2 + k * 0.4), Vector3(0.008, 0.08, 0.2), line)
	# The showers: a head on the back wall, a rod and a half-drawn curtain, a tray.
	var chrome := ArtPalette.flat(Color(0.75, 0.76, 0.78), 0.2, 0.9)
	var curtain := ArtPalette.flat(Color(0.62, 0.72, 0.78), 0.8)
	var tray := ArtPalette.flat(Color(0.9, 0.9, 0.88), 0.3)
	var back := SecurityFloor.LOCKERS.end.y - 0.1
	for at in Level2Floor.SHOWERS:
		var front: float = at.z - Level2Floor.SHOWER.z / 2.0
		ArtDress.trim(dress, Vector3(at.x, 1.95, back - 0.07), Vector3(0.08, 0.06, 0.12), chrome)
		ArtDress.trim(dress, Vector3(at.x, 2.0, front), Vector3(Level2Floor.SHOWER.x - 0.06, 0.02, 0.02), chrome)
		ArtDress.trim(dress, Vector3(at.x - 0.3, 1.15, front + 0.02), Vector3(0.54, 1.6, 0.01), curtain)
		ArtDress.trim(dress, Vector3(at.x, 0.01, at.z), Vector3(Level2Floor.SHOWER.x - 0.12, 0.02, Level2Floor.SHOWER.z - 0.12), tray)
	# The briefing room's corkboard, by the door.
	ArtProps.corkboard(dress, Vector3(-24.5, 1.6, SecurityFloor.BRIEFING.end.y - 0.13), 0.0)
	# The interview room's camera, high in the corner, watching the table.
	ArtDress.trim(dress, Vector3(SecurityFloor.INTERVIEW.position.x + 0.2, 2.9, SecurityFloor.INTERVIEW.position.y + 0.2), Vector3(0.2, 0.14, 0.24), ArtPalette.flat(Color(0.12, 0.12, 0.13), 0.4))
## The new staff rooms' things drawn over their blocks (Level2Floor._staff_rooms): the
## break room's kitchenette, chairs and TV; the restrooms' toilets, mirrors and
## dryers; the janitor's mop sink.
static func _staff(geo: Node3D, dress: Node3D) -> void:
	for b in geo.get_children():
		if b is StaticBody3D and ArtDress._name_matches(b.name, ["CafeSeat", "BreakCounter"]):
			ArtDress.hide_block(b)
	var counter := Level2Floor.BREAK_COUNTER
	var cs := Level2Floor.BREAK_COUNTER_SIZE
	ArtProps.kitchen_counter(dress, Vector3(counter.x, 0, counter.z), 90.0, cs.z, cs.x, cs.y)
	var top := counter.y + cs.y / 2.0
	ArtProps.coffee_maker(dress, Vector3(counter.x - 0.02, top, counter.z - 0.9), 90.0)
	ArtProps.microwave(dress, Vector3(counter.x + 0.02, top, counter.z + 0.8), 90.0)
	for c in Level2Floor.BREAK_CHAIRS:
		_see(ArtProps.cafe_chair(dress, c[0], c[1]))
	var cart := Level2Floor.TV_CART
	ArtProps.crt_monitor(dress, Vector3(cart.x, cart.y + Level2Floor.TV_CART_SIZE.y / 2.0, cart.z), -135.0, "off", false)
	# The restrooms: a toilet in each stall, a mirror over the sinks, a dryer.
	for spec in [[SecurityFloor.MEN, false], [SecurityFloor.WOMEN, true]]:
		var room: Rect2 = spec[0]
		var turn: bool = spec[1]
		var spin := 180.0 if turn else 0.0
		for stall in Level2Floor.stalls(room):
			var at: Vector3 = Level2Floor._turned(room, Vector3(room.end.x - 0.1 - 0.4, 0, stall.z), turn)
			_see(ArtProps.toilet(dress, at, 90.0 + spin))
		var sinks := Level2Floor._turned(room, Vector3(room.position.x + 0.1 + 0.03, 1.5, room.end.y - 0.1 - 1.01), turn)
		ArtProps.restroom_mirror(dress, sinks, -90.0 + spin, 1.6)
		var dryer := Level2Floor._turned(room, Vector3(room.position.x + 1.1, 1.2, room.end.y - 0.11), turn)
		ArtProps.hand_dryer(dress, dryer, 0.0 + spin)


## The equipment room's chargers, torches, first-aid box and extinguisher; the security
## systems room's racks, patch panel, the readers' controller and the monitor.
static func _equipment(geo: Node3D, dress: Node3D) -> void:
	var black := ArtPalette.flat(Color(0.08, 0.08, 0.09), 0.5)
	var beige := ArtPalette.flat(Color(0.8, 0.78, 0.72), 0.5)
	var green := ArtPalette.glow(Color(0.2, 1.0, 0.35), 1.4)
	var red := ArtPalette.glow(Color(1.0, 0.15, 0.1), 1.2)
	# The charging rack: three rows of chargers on its face, a radio in each but two.
	var rack := Level2Floor.CHARGER_RACK
	var face: float = rack.x - Level2Floor.CHARGER_RACK_SIZE.x / 2.0
	for row in 3:
		var y := 0.7 + row * 0.5
		for k in 7:
			var z: float = rack.z - 1.2 + k * 0.4
			ArtDress.trim(dress, Vector3(face - 0.035, y, z), Vector3(0.06, 0.08, 0.12), beige)
			if (k + row * 2) % 5 == 3:
				continue  # signed out
			ArtDress.trim(dress, Vector3(face - 0.04, y + 0.15, z), Vector3(0.04, 0.22, 0.07), black)
			ArtDress.trim(dress, Vector3(face - 0.068, y + 0.01, z + 0.04), Vector3(0.004, 0.015, 0.015), green)
	# The torch rail on the west wall, north of the door: one torch gone.
	var west := SecurityFloor.EQUIPMENT.position.x + 0.1
	var steel := ArtPalette.flat(Color(0.6, 0.61, 0.62), 0.3, 0.8)
	ArtDress.trim(dress, Vector3(west + 0.02, 1.4, -11.5), Vector3(0.03, 0.03, 2.0), steel)
	for k in 6:
		if k == 4:
			continue
		ArtDress.trim(dress, Vector3(west + 0.06, 1.25, -12.25 + k * 0.3), Vector3(0.05, 0.24, 0.05), black)
	# The first-aid box by the door, and an extinguisher.
	var aid := Vector3(west + 0.065, 1.4, -7.2)
	ArtDress.trim(dress, aid, Vector3(0.12, 0.4, 0.35), ArtPalette.flat(Color(0.92, 0.92, 0.9), 0.4))
	var cross := ArtPalette.flat(Color(0.75, 0.1, 0.1), 0.5)
	ArtDress.trim(dress, aid + Vector3(0.062, 0, 0), Vector3(0.004, 0.2, 0.06), cross)
	ArtDress.trim(dress, aid + Vector3(0.063, 0, 0), Vector3(0.004, 0.06, 0.2), cross)
	ArtProps.fire_extinguisher(dress, Vector3(west + 0.01, 1.1, -6.6), -90)
	# Security systems: the racks drawn over their blocks, the patch panel's ports, the
	# controller's light, the monitor.
	for b in geo.get_children():
		if b is StaticBody3D and String(b.name).begins_with("SysRack"):
			ArtDress.hide_block(b)
	for at in Level2Floor.SYSTEM_RACKS:
		_see(ArtProps.server_rack(dress, at, 90.0, true))
	var pp := Level2Floor.SYS_PATCH_PANEL
	var pfront: float = pp.z + Level2Floor.SYS_PATCH_PANEL_SIZE.z / 2.0 + 0.003
	for row in 4:
		for k in 12:
			ArtDress.trim(dress, Vector3(pp.x - 0.5 + k * 0.09, pp.y + 0.18 - row * 0.12, pfront), Vector3(0.04, 0.03, 0.004), beige if (k + row) % 3 else green)
	var rc := Level2Floor.READER_CONTROLLER
	ArtDress.trim(dress, rc + Vector3(0.2, 0.3, -Level2Floor.READER_CONTROLLER_SIZE.z / 2.0 - 0.003), Vector3(0.03, 0.03, 0.004), red)
	var t := Level2Floor.SYS_TABLE
	ArtProps.crt_monitor(dress, Vector3(t.x, Level2Floor.SYS_TABLE_SIZE.y, t.z), 0.0)


## The lab wing (Level2Wing): the labs' benches and equipment, the incubators, lab
## support's glass wash and glassware, the research office's monitors, mugs, bookcases
## and printer, the lab stores' shelving and gas bottles. Each room's small things are
## one ArtMesh. Nothing here has words.
static func _wing(geo: Node3D, dress: Node3D) -> void:
	for b in geo.get_children():
		if b is StaticBody3D and ArtDress._name_matches(b.name, ["WingBench", "WingKit", "WingStool", "GlassRack", "Bookcase", "StoreShelf", "GasBottles", "ColdShelf"]):
			ArtDress.hide_block(b)
	for b in Level2Wing.BENCHES:
		_see(ArtProps.lab_bench(dress, b[0], b[1], b[2]))
	for e in Level2Wing.EQUIPMENT:
		var at: Vector3 = e[0]
		match e[2]:
			"fume_hood": _see(ArtProps.fume_hood(dress, at, e[1], false))
			"biosafety_cabinet": _see(ArtProps.biosafety_cabinet(dress, at, e[1], false))
			"upright_freezer": _see(ArtProps.upright_freezer(dress, at, e[1], true))
			"autoclave": _see(ArtProps.autoclave(dress, at, e[1], false))
			"incubator": _incubator(dress, at, e[1])
	for at in Level2Wing.STOOLS:
		_see(ArtProps.bar_stool(dress, at, 0.72, Color(0.2, 0.22, 0.26)))
	# Lab support: the glass wash's sink, and the glassware rack.
	var m := ArtMesh.new()
	var steel := Color(0.66, 0.67, 0.68)
	var wash: Vector3 = Level2Wing.BENCHES[6][0]
	m.box(wash + Vector3(-0.5, 0.926, -0.06), Vector3(0.6, 0.008, 0.4), steel)
	m.box(wash + Vector3(-0.5, 0.929, -0.06), Vector3(0.46, 0.004, 0.28), Color(0.25, 0.26, 0.27))  # the basin's dark well
	m.rod(wash + Vector3(-0.5, 0.93, 0.095), wash + Vector3(-0.5, 1.15, 0.095), 0.012, steel, 6)  # the tap
	m.rod(wash + Vector3(-0.5, 1.15, 0.095), wash + Vector3(-0.5, 1.15, -0.03), 0.012, steel, 6)
	var rack := Level2Wing.GLASS_RACK
	var rs := Level2Wing.GLASS_RACK_SIZE
	for sx in [-1.0, 1.0]:
		m.box(rack + Vector3(sx * (rs.x / 2.0 - 0.025), 0, 0), Vector3(0.03, rs.y - 0.012, rs.z - 0.012), steel)
	var glass := Color(0.72, 0.8, 0.82)
	var amber := Color(0.45, 0.25, 0.08)
	for k in 4:
		var y: float = rack.y - rs.y / 2.0 + 0.3 + k * 0.45
		m.box(Vector3(rack.x, y, rack.z), Vector3(rs.x - 0.08, 0.02, rs.z - 0.012), steel)
		for j in 9:
			var h := 0.12 + float((j * 7 + k * 3) % 4) * 0.04
			m.box(Vector3(rack.x - 0.76 + j * 0.19, y + 0.013 + h / 2.0, rack.z + (0.06 if j % 2 else -0.06)), Vector3(0.08, h, 0.08), amber if (j + k) % 4 == 0 else glass)
	m.commit(dress, "LabSupportGlass")
	# The research office: monitors off, a mug on every desk, the bookcases, the printer.
	var r := ArtMesh.new()
	var mugs := [Color(0.85, 0.85, 0.82), Color(0.2, 0.3, 0.6), Color(0.7, 0.15, 0.12), Color(0.2, 0.45, 0.3)]
	for i in Level2Wing.STUDY_DESKS.size():
		var d: Vector3 = Level2Wing.STUDY_DESKS[i]
		ArtProps.crt_monitor(dress, Vector3(d.x, Level2Wing.STUDY_DESK_SIZE.y, d.z), -90.0, "off")
		var mug := Vector3(d.x + 0.1, Level2Wing.STUDY_DESK_SIZE.y + 0.048, d.z + 0.5 * (1.0 if i % 2 else -1.0))
		r.box(mug, Vector3(0.08, 0.09, 0.08), mugs[i % mugs.size()])
	var wood := Color(0.42, 0.3, 0.2)
	var spines := [Color(0.5, 0.12, 0.1), Color(0.12, 0.2, 0.42), Color(0.15, 0.32, 0.2), Color(0.75, 0.7, 0.6), Color(0.2, 0.2, 0.22), Color(0.6, 0.45, 0.15)]
	var bs := Level2Wing.BOOKCASE_SIZE
	for n in Level2Wing.BOOKCASES.size():
		var c: Vector3 = Level2Wing.BOOKCASES[n]
		var floor_y: float = c.y - bs.y / 2.0
		var back: float = c.x + bs.x / 2.0  # the wall side
		r.box(Vector3(back - 0.016, c.y, c.z), Vector3(0.02, bs.y - 0.012, bs.z - 0.012), wood)
		for sz in [-1.0, 1.0]:
			r.box(Vector3(c.x - 0.004, c.y, c.z + sz * (bs.z / 2.0 - 0.016)), Vector3(bs.x - 0.02, bs.y - 0.012, 0.02), wood)
		for k in 5:
			var y: float = floor_y + 0.08 + k * 0.42
			r.box(Vector3(c.x - 0.006, y, c.z), Vector3(bs.x - 0.04, 0.025, bs.z - 0.06), wood)
			if k == 4:
				break
			var z: float = c.z - bs.z / 2.0 + 0.04
			var j := 0
			while z < c.z + bs.z / 2.0 - 0.08:
				var t := 0.03 + float((j * 5 + k * 3 + n) % 3) * 0.012
				var h := 0.24 + float((j * 7 + k + n * 2) % 4) * 0.025
				if (j * 3 + k * 5 + n) % 11 == 0:
					z += 0.12  # a gap where a book's been taken out
				r.box(Vector3(c.x - 0.02, y + 0.0155 + h / 2.0, z + t / 2.0), Vector3(0.22, h, t), spines[(j + k * 2 + n) % spines.size()])
				z += t + 0.004
				j += 1
	r.commit(dress, "ResearchThings")
	var pt := Level2Wing.STUDY_PRINTER
	_see(ArtProps.dot_matrix_printer(dress, Vector3(pt.x, Level2Wing.STUDY_PRINTER_SIZE.y, pt.z), 180.0))
	# The lab stores: steel shelving with boxes and jars, the gas bottles chained up.
	var st := ArtMesh.new()
	var ss := Level2Wing.STORE_SHELF_SIZE
	var cartons := [Color(0.62, 0.48, 0.3), Color(0.55, 0.42, 0.26), Color(0.85, 0.85, 0.82)]
	for n in Level2Wing.STORE_SHELVES.size():
		var c: Vector3 = Level2Wing.STORE_SHELVES[n]
		for sz in [-1.0, 1.0]:
			for sx in [-1.0, 1.0]:
				st.box(c + Vector3(sx * (ss.x / 2.0 - 0.025), 0, sz * (ss.z / 2.0 - 0.025)), Vector3(0.03, ss.y - 0.012, 0.03), steel)
		for k in 4:
			var y: float = c.y - ss.y / 2.0 + 0.15 + k * 0.55
			st.box(Vector3(c.x, y, c.z), Vector3(ss.x - 0.012, 0.02, ss.z - 0.07), steel)
			if k == 3:
				continue
			for j in 3:
				if (j + k + n) % 5 == 4:
					continue
				var h := 0.22 + float((j + k * 2 + n) % 3) * 0.06
				st.box(Vector3(c.x - 0.02, y + 0.013 + h / 2.0, c.z - 0.55 + j * 0.55), Vector3(0.36, h, 0.44), cartons[(j * 2 + k + n) % cartons.size()])
	var gb := Level2Wing.GAS_BOTTLES
	var gs := Level2Wing.GAS_BOTTLES_SIZE
	var floor_at: float = gb.y - gs.y / 2.0
	var bottle_colors := [Color(0.15, 0.35, 0.2), Color(0.55, 0.56, 0.58), Color(0.15, 0.15, 0.17), Color(0.15, 0.35, 0.2)]
	for k in 4:
		var x: float = gb.x - 0.51 + k * 0.34
		st.rod(Vector3(x, floor_at + 0.003, gb.z), Vector3(x, floor_at + 1.3, gb.z), 0.11, bottle_colors[k], 12, true)
		st.rod(Vector3(x, floor_at + 1.3, gb.z), Vector3(x, floor_at + 1.42, gb.z), 0.03, Color(0.7, 0.6, 0.3), 6, true)  # the valve
	var chain := Color(0.35, 0.35, 0.36)
	for y in [0.7, 1.05]:
		st.box(Vector3(gb.x, floor_at + y, gb.z - 0.118), Vector3(gs.x - 0.02, 0.02, 0.008), chain)
		for sx in [-1.0, 1.0]:
			st.box(Vector3(gb.x + sx * (gs.x / 2.0 - 0.02), floor_at + y, gb.z + 0.03), Vector3(0.02, 0.05, 0.12), chain)
	st.commit(dress, "LabStoresThings")
	# The cold room (X4): wire shelving of sample boxes and racks of tubes.
	var cold := ArtMesh.new()
	var wire := Color(0.75, 0.77, 0.8)
	var cs := Level2Wing.COLD_SHELF
	var csz := Level2Wing.COLD_SHELF_SIZE
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			cold.box(cs + Vector3(sx * (csz.x / 2.0 - 0.02), 0, sz * (csz.z / 2.0 - 0.02)), Vector3(0.025, csz.y - 0.012, 0.025), wire)
	var samples := [Color(0.85, 0.85, 0.82), Color(0.3, 0.45, 0.7), Color(0.75, 0.6, 0.2), Color(0.6, 0.25, 0.25)]
	for k in 4:
		var y: float = cs.y - csz.y / 2.0 + 0.2 + k * 0.48
		cold.box(Vector3(cs.x, y, cs.z), Vector3(csz.x - 0.012, 0.015, csz.z - 0.06), wire)
		for j in 5:
			if (j + k) % 4 == 3:
				continue
			var h := 0.1 + float((j * 3 + k) % 3) * 0.05
			cold.box(Vector3(cs.x - 0.02, y + 0.0105 + h / 2.0, cs.z - 1.0 + j * 0.5), Vector3(0.34, h, 0.36), samples[(j + k * 3) % samples.size()])
	cold.commit(dress, "ColdRoomThings")


## A lab incubator on its own: a white cabinet with a glass door and a small readout,
## dark for the night. Facing as ArtProps (0 faces -Z).
static func _incubator(dress: Node3D, at: Vector3, facing: float) -> void:
	var m := ArtMesh.new()
	var s: Vector3 = Level2Wing.KIT_SIZE["incubator"]
	var shell := Color(0.86, 0.87, 0.85)
	var turn := Basis(Vector3.UP, deg_to_rad(facing))
	var put := func(c: Vector3, size: Vector3, color: Color) -> void:
		m.oriented_box(at + turn * c, size, color, turn)
	put.call(Vector3(0, s.y / 2.0, 0), Vector3(s.x - 0.012, s.y - 0.006, s.z - 0.012), shell)
	var front := -s.z / 2.0 + 0.006
	put.call(Vector3(0, 0.95, front - 0.015), Vector3(s.x - 0.06, 1.4, 0.03), shell.darkened(0.05))  # the door
	put.call(Vector3(0, 1.0, front - 0.036), Vector3(s.x - 0.2, 1.1, 0.008), Color(0.35, 0.42, 0.45))  # its glass
	put.call(Vector3(s.x / 2.0 - 0.1, 0.95, front - 0.045), Vector3(0.025, 0.3, 0.025), Color(0.3, 0.3, 0.31))  # the handle
	put.call(Vector3(0, s.y - 0.12, front - 0.004), Vector3(0.3, 0.08, 0.006), Color(0.08, 0.1, 0.08))  # the readout, dark
	m.commit(dress, "Incubator", true)
