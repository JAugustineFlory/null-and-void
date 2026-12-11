class_name DressVan
extends RefCounted
## The crew's Byte-Right IT van, dressed over Level 0's six-seat greybox van:
## white paint, a windscreen you can see out of, lights, bumpers, round wheels,
## two bucket seats and a rear bench, a steering wheel and a roof rack. Visual
## only: the greybox keeps every collider, seat-belt buckle and door it had.

const PAINT := Color(0.9, 0.9, 0.87)
const SEAT_FABRIC := Color(0.17, 0.18, 0.21)


## `center` is the van's middle at ground level, as Level 0's _build_van gets it.
## The garage's van (home_base.gd) is the same van from its other side: its
## sliding door is on the left (`slide_side` -1), and its greybox has no front
## doors or wheels, so those are drawn on.
static func apply(level: LevelBase, center: Vector3, slide_side := 1.0) -> void:
	var geo := level.geo
	var root := Node3D.new()
	root.name = "Van"
	root.position = center
	ArtDress.dressing_root(level).add_child(root)
	var zone := AABB(center + Vector3(-1.45, -0.2, -2.8), Vector3(2.9, 3.2, 5.6))
	var floor_y := 0.5
	var paint := ArtPalette.flat(PAINT, 0.35, 0.15)
	var trim := ArtPalette.flat(Color(0.12, 0.12, 0.13), 0.6, 0.2)
	ArtDress.reskin(geo, [
		{"names": ["Floor"], "zone": zone, "mat": ArtPalette.surface("dark_plastic")},  # ribbed rubber mat
		{"names": ["Ceiling", "Wall_", "Bonnet"], "zone": zone, "mat": paint},
		{"names": ["Chassis"], "zone": zone, "mat": trim},
		{"names": ["Rack"], "zone": zone, "mat": ArtPalette.surface("metal")},
	])
	# The doors hang off pivots outside geo.
	for door in level.find_children("*Door*", "StaticBody3D", true, false):
		if door.name.begins_with("VanDoor") or door.name.begins_with("SideDoor"):
			for mi in door.get_children():
				if mi is MeshInstance3D:
					mi.material_override = paint
	# Round wheels with hubcaps in place of the greybox blocks (or where they'd be).
	var wheel_spots: Array[Vector3] = []
	for wheel in wheels(geo, center):
		for mi in wheel.get_children():
			if mi is MeshInstance3D:
				mi.visible = false
		wheel_spots.append(wheel.position - center)
	if wheel_spots.is_empty():
		for dx in [-1.15, 1.15]:
			for dz in [-1.7, 1.5]:
				wheel_spots.append(Vector3(dx, 0.25, dz))
	# Hide the greybox seat blocks and dashboard; real ones go in below.
	for mi in geo.get_children():
		if mi is MeshInstance3D and zone.has_point(mi.position) and mi.position.y < center.y + floor_y + 1.0:
			mi.visible = false

	details(root, slide_side, wheel_spots, level.get("van_doors") == null, level.get("side_door") as Node3D)


## Everything but the body panels, on `root` (the van's middle at ground level,
## nose to -Z): wheels at `wheel_spots`, bumpers, lights, mirrors, the stripe
## (and its piece on `side_door`), windscreen, roof rack, dashboard, steering
## wheel and seats. Shared by the dressed greybox vans and ByteRightVan.
static func details(root: Node3D, slide_side: float, wheel_spots: Array[Vector3], door_seams: bool, side_door: Node3D = null) -> void:
	var floor_y := 0.5
	var paint := ArtPalette.flat(PAINT, 0.35, 0.15)
	var rubber := ArtPalette.flat(Color(0.06, 0.06, 0.065), 0.9)
	var trim := ArtPalette.flat(Color(0.12, 0.12, 0.13), 0.6, 0.2)
	var chrome := ArtPalette.flat(Color(0.72, 0.73, 0.75), 0.25, 0.9)
	# Each wheel is a node at its hub, so a moving van can roll it (rotation.x).
	for i in wheel_spots.size():
		var spot: Vector3 = wheel_spots[i]
		var side := signf(spot.x)
		var hub := Node3D.new()
		hub.name = "Wheel%d" % i
		hub.position = spot + Vector3(side * 0.08, 0.09, 0)  # proud of the chassis
		root.add_child(hub)
		var tyre := _cylinder(hub, 0.34, 0.3, Vector3.ZERO, rubber)
		tyre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_cylinder(hub, 0.17, 0.02, Vector3(side * 0.16, 0, 0), chrome)
		ArtDress.trim(hub, Vector3(side * 0.172, 0.08, 0), Vector3(0.006, 0.05, 0.05), trim)  # a valve, so you can see it turn
	# Front doors: a van with none of its own gets their seams and handles.
	if door_seams:
		for sx in [-1.0, 1.0]:
			var x: float = sx * 1.312
			for z in [-1.95, -1.05]:
				ArtDress.trim(root, Vector3(x, floor_y + 0.95, z), Vector3(0.012, 1.9, 0.015), trim)
			ArtDress.trim(root, Vector3(x, floor_y + 1.9, -1.5), Vector3(0.012, 0.015, 0.9), trim)
			ArtDress.trim(root, Vector3(sx * 1.318, floor_y + 0.95, -1.18), Vector3(0.02, 0.04, 0.12), chrome)
	# Front: bumper, grille, headlights, indicators.
	var front := -2.2 - 0.9  # front face of the bonnet
	ArtDress.trim(root, Vector3(0, 0.42, front - 0.06), Vector3(2.66, 0.22, 0.14), trim)
	ArtDress.trim(root, Vector3(0, 0.95, front - 0.01), Vector3(1.2, 0.36, 0.02), trim)
	for i in 4:
		ArtDress.trim(root, Vector3(0, 0.84 + i * 0.075, front - 0.025), Vector3(1.14, 0.02, 0.01), chrome)
	for sx in [-1, 1]:
		ArtDress.trim(root, Vector3(sx * 0.95, 0.98, front - 0.015), Vector3(0.42, 0.24, 0.02), ArtPalette.glow(Color(1.0, 0.95, 0.8), 1.6))
		ArtDress.trim(root, Vector3(sx * 1.22, 0.98, front - 0.015), Vector3(0.1, 0.2, 0.02), ArtPalette.glow(Color(1.0, 0.6, 0.15), 0.8))
		# Wing mirrors, by the front doors.
		ArtDress.trim(root, Vector3(sx * 1.42, 1.85, -1.95), Vector3(0.16, 0.24, 0.08), trim)
		ArtDress.trim(root, Vector3(sx * 1.37, 1.85, -1.95), Vector3(0.1, 0.03, 0.03), trim)
	# Back: bumper, tail lights, rear door seam and handle.
	var back := 2.2 + 0.1
	ArtDress.trim(root, Vector3(0, 0.42, back + 0.05), Vector3(2.66, 0.22, 0.14), trim)
	for sx in [-1, 1]:
		ArtDress.trim(root, Vector3(sx * 1.18, 1.25, back + 0.01), Vector3(0.16, 0.5, 0.02), ArtPalette.glow(Color(0.8, 0.08, 0.06), 0.9))
	ArtDress.trim(root, Vector3(0, 1.55, back + 0.01), Vector3(0.015, 2.0, 0.02), trim)
	ArtDress.trim(root, Vector3(0.12, 1.45, back + 0.02), Vector3(0.12, 0.04, 0.03), chrome)
	# A brand stripe along each side, below the windows; the sliding door carries its own piece.
	var navy := ArtPalette.flat(ArtPalette.BYTERIGHT_BLUE, 0.5)
	# Solid wall only: behind the driver door on the left; between the passenger
	# door and the sliding door, and behind the sliding door, on the right.
	# On the walls' outer faces (x ±1.4), not inside them.
	ArtDress.trim(root, Vector3(-slide_side * 1.405, 1.3, 0.575), Vector3(0.01, 0.12, 3.25), navy)
	ArtDress.trim(root, Vector3(slide_side * 1.405, 1.3, -0.8), Vector3(0.01, 0.12, 0.5), navy)
	ArtDress.trim(root, Vector3(slide_side * 1.405, 1.3, 1.475), Vector3(0.01, 0.12, 1.45), navy)
	if side_door:
		ArtDress.trim(side_door, Vector3(slide_side * 0.06, 0.8, 0), Vector3(0.01, 0.12, 1.3), navy)
	# Windscreen: faintly tinted glass, so you can still see the building through it.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.65, 0.7, 0.14)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.4
	ArtDress.trim(root, Vector3(0, floor_y + 0.85 + 0.55, -2.2), Vector3(2.3, 1.1, 0.02), glass)
	# Roof rack.
	for x in [-0.9, 0.9]:
		ArtDress.trim(root, Vector3(x, floor_y + 2.1 + 0.25, 0.2), Vector3(0.05, 0.05, 3.6), trim)
	for z in [-1.2, 0.0, 1.2]:
		ArtDress.trim(root, Vector3(0, floor_y + 2.1 + 0.29, z), Vector3(1.9, 0.04, 0.05), trim)
	for x in [-0.9, 0.9]:
		for z in [-1.5, 1.9]:
			ArtDress.trim(root, Vector3(x, floor_y + 2.1 + 0.15, z), Vector3(0.05, 0.2, 0.05), trim)

	# Cab: dashboard, steering wheel, a green clock.
	var dash := ArtPalette.surface("dark_plastic")
	# Both stop at the front wall's inside face (z -2.1), clear of the wall and the glass.
	ArtDress.trim(root, Vector3(0, floor_y + 0.75, -1.995), Vector3(2.4, 0.22, 0.21), dash)
	ArtDress.trim(root, Vector3(0, floor_y + 0.45, -2.05), Vector3(2.4, 0.4, 0.1), dash)
	ArtDress.trim(root, Vector3(0.2, floor_y + 0.87, -1.95), Vector3(0.12, 0.04, 0.01), ArtPalette.glow(ArtPalette.LIGHT_SCREEN, 1.4))
	# Somebody's "Easy SQL", price sticker still on, tossed on the passenger side.
	ArtKit.easy_sql_book(root, Vector3(0.62, floor_y + 0.86, -2.02), 168.0)
	var wheel_mesh := TorusMesh.new()
	wheel_mesh.inner_radius = 0.16
	wheel_mesh.outer_radius = 0.19
	var steer := MeshInstance3D.new()
	steer.name = "SteeringWheel"
	steer.mesh = wheel_mesh
	steer.material_override = trim
	steer.position = Vector3(-0.55, floor_y + 1.02, -1.8)
	steer.rotation_degrees.x = 65
	root.add_child(steer)
	ArtDress.trim(root, Vector3(-0.55, floor_y + 0.92, -1.9), Vector3(0.05, 0.05, 0.25), trim)  # column
	# Seats: two buckets in front, a bench for four behind.
	var fabric := ArtPalette.surface("partition", Color(0.55, 0.55, 0.65))
	for sx in [-0.55, 0.55]:
		_seat(root, Vector3(sx, floor_y, -1.3), 0.55, fabric, true)
	_seat(root, Vector3(0, floor_y, 0.7), 2.38, fabric, false)  # wall to wall, inside x ±1.2




## The greybox wheel blocks (found by size: Godot renames repeated "Wheel" nodes).
static func wheels(geo: Node3D, center: Vector3) -> Array[StaticBody3D]:
	var out: Array[StaticBody3D] = []
	var zone := AABB(center + Vector3(-1.45, -0.2, -2.8), Vector3(2.9, 1.0, 5.6))
	for b in geo.get_children():
		if b is StaticBody3D and zone.has_point(b.position) and b.get_child_count() > 0:
			var mi := b.get_child(0) as MeshInstance3D
			if mi and mi.mesh is BoxMesh and (mi.mesh as BoxMesh).size.is_equal_approx(Vector3(0.3, 0.5, 0.7)):
				out.append(b)
	return out


## A seat: cushion and backrest (and a headrest for a bucket seat), facing -Z.
static func _seat(root: Node3D, at: Vector3, width: float, mat: Material, bucket: bool) -> void:
	var seat := Node3D.new()
	seat.name = "Seat_%d" % root.get_child_count()
	seat.position = at
	root.add_child(seat)
	# The base and back sit a touch narrower than the cushion, so no two sides share a plane.
	ArtDress.trim(seat, Vector3(0, 0.2, 0.0), Vector3(width - 0.04, 0.4, 0.45), ArtPalette.flat(Color(0.1, 0.1, 0.11), 0.8))  # base
	ArtDress.trim(seat, Vector3(0, 0.45, 0.02), Vector3(width, 0.12, 0.5), mat)  # cushion
	var back := ArtDress.trim(seat, Vector3(0, 0.82, 0.3), Vector3(width - 0.02, 0.66, 0.12), mat)
	back.rotation_degrees.x = -10
	if bucket:
		ArtDress.trim(seat, Vector3(0, 1.26, 0.36), Vector3(0.28, 0.18, 0.1), mat)


static func _cylinder(parent: Node3D, radius: float, width: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = width
	cm.radial_segments = 16
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.z = 90
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
