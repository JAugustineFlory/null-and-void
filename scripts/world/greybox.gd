class_name Greybox
extends RefCounted
## Helpers that build greybox level geometry from code, so levels are plain text
## and easy to change. Every solid is a StaticBody3D so navigation can bake from it.

static var _materials := {}
static var _box_meshes := {}
## Meta on a parent whose rooms share walls (see share_walls).
const SHARED_WALLS := "greybox_shared_walls"


static func mat(color: Color, emission: float = 0.0, roughness: float = 0.9) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), emission, roughness]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	_materials[key] = m
	return m


## The box mesh `size` big, one shared by every Greybox box and panel that size.
## A building of separate box meshes is thousands of tiny GPU buffers (about 11,500
## meshes in 2,100 sizes across the floors); on built-in graphics with little video
## memory each can end up as its own allocation, and AMD on Windows stops at 4,096.
## Dressing reads `size` off these, so it stays the real size. Never change a shared
## mesh: give the instance a mesh of its own instead.
static func box_mesh(size: Vector3) -> BoxMesh:
	var ref: WeakRef = _box_meshes.get(size)
	var bm: BoxMesh = ref.get_ref() if ref else null
	if bm == null:
		bm = BoxMesh.new()
		bm.size = size
		_box_meshes[size] = weakref(bm)  # freed with the last floor that uses it
	return bm


## A solid box. `center` is the box center, `size` its full size.
static func box(parent: Node, center: Vector3, size: Vector3, color: Color, name: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	if name != "":
		body.name = name
	body.position = center
	var mesh := MeshInstance3D.new()
	mesh.mesh = box_mesh(size)
	mesh.material_override = mat(color)
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	body.add_child(shape)
	parent.add_child(body, true)  # a second "Floor" becomes "Floor2", not "@StaticBody3D@42", so dressing can find it by name
	return body


## A visual-only box (no collision), e.g. a glowing light panel.
static func panel(parent: Node, center: Vector3, size: Vector3, color: Color, emission: float = 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = box_mesh(size)
	mesh.material_override = mat(color, emission)
	mesh.position = center
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


## Floor, ceiling and four walls of a room. `gaps` lists wall openings as
## {"wall": "n"|"s"|"e"|"w", "at": offset along the wall from its center, "width": w, "height": h}.
static func room(parent: Node, center: Vector3, size: Vector3, colors: Dictionary, gaps: Array = []) -> void:
	var t := 0.2
	var floor_c: Color = colors.get("floor", Color(0.25, 0.24, 0.22))
	var wall_c: Color = colors.get("wall", Color(0.55, 0.52, 0.45))
	var ceil_c: Color = colors.get("ceiling", Color(0.6, 0.6, 0.58))
	box(parent, center + Vector3(0, -t / 2, 0), Vector3(size.x, t, size.z), floor_c, "Floor")
	box(parent, center + Vector3(0, size.y + t / 2, 0), Vector3(size.x, t, size.z), ceil_c, "Ceiling")
	for wall in ["n", "s", "e", "w"]:
		var wall_gaps := gaps.filter(func(g): return g.wall == wall)
		if not parent.has_meta(SHARED_WALLS):
			_wall(parent, center, size, wall, wall_c, wall_gaps, t)
			continue
		var built := {"center": center, "size": size, "wall": wall, "color": wall_c, "gaps": wall_gaps, "half": false, "nodes": []}
		var walls: Array = parent.get_meta(SHARED_WALLS)
		for other: Dictionary in walls:
			if _wall_twins(built, other):
				built.half = true
				if not other.half:
					other.half = true
					for n: Node in other.nodes:
						if is_instance_valid(n):
							n.free()
					other.nodes = _wall(parent, other.center, other.size, other.wall, other.color, other.gaps.duplicate(), t, true)
		built.nodes = _wall(parent, center, size, wall, wall_c, wall_gaps.duplicate(), t, built.half)
		walls.append(built)


## Rooms built under `parent` from now on share the wall between them: where a
## room's wall lies on an earlier room's wall (two rooms side by side), each
## builds only its own half of it, painted its own colour, instead of both
## building the whole wall in the same place (which flickers).
static func share_walls(parent: Node) -> void:
	if not parent.has_meta(SHARED_WALLS):
		parent.set_meta(SHARED_WALLS, [])


## Whether two rooms' walls are one wall seen from both sides: on the same line,
## facing each other, and side by side for more than a doorway's jamb.
static func _wall_twins(a: Dictionary, b: Dictionary) -> bool:
	var pa := _wall_line(a)
	var pb := _wall_line(b)
	if pa[0] != pb[0] or pa[4] == pb[4] or absf(pa[1] - pb[1]) > 0.003:
		return false
	return minf(pa[3], pb[3]) - maxf(pa[2], pb[2]) > 0.3


## [axis, where, from, to, inward]: which way the wall runs, where its line is,
## how far along it goes, and which way its room lies.
static func _wall_line(w: Dictionary) -> Array:
	var c: Vector3 = w.center
	var s: Vector3 = w.size
	match w.wall:
		"n": return ["z", c.z - s.z / 2, c.x - s.x / 2, c.x + s.x / 2, 1]
		"s": return ["z", c.z + s.z / 2, c.x - s.x / 2, c.x + s.x / 2, -1]
		"e": return ["x", c.x + s.x / 2, c.z - s.z / 2, c.z + s.z / 2, -1]
	return ["x", c.x - s.x / 2, c.z - s.z / 2, c.z + s.z / 2, 1]


## Build one wall in solid pieces around its gaps; `half` builds only the room's
## own half of its thickness (the wall's other half is the next room's).
static func _wall(parent: Node, center: Vector3, size: Vector3, wall: String, color: Color, gaps: Array, t: float, half: bool = false) -> Array:
	var along_x := wall == "n" or wall == "s"
	var length := size.x if along_x else size.z
	var offset := Vector3.ZERO
	match wall:
		"n": offset = Vector3(0, 0, -size.z / 2)
		"s": offset = Vector3(0, 0, size.z / 2)
		"e": offset = Vector3(size.x / 2, 0, 0)
		"w": offset = Vector3(-size.x / 2, 0, 0)
	# Split the wall into solid segments around each gap.
	gaps.sort_custom(func(a, b): return a.at < b.at)
	var cursor := -length / 2
	var segments := []
	for g in gaps:
		var g_start: float = g.at - g.width / 2.0
		var g_end: float = g.at + g.width / 2.0
		if g_start > cursor:
			segments.append([cursor, g_start, 0.0, size.y])
		# Lintel above the gap.
		if g.height < size.y:
			segments.append([g_start, g_end, g.height, size.y])
		# Sill below the gap (for windows and vents).
		var bottom: float = g.get("bottom", 0.0)
		if bottom > 0.0:
			segments.append([g_start, g_end, 0.0, bottom])
		cursor = g_end
	if cursor < length / 2:
		segments.append([cursor, length / 2, 0.0, size.y])
	var depth := t / 2.0 if half else t
	var inward := Vector3.ZERO
	if half:
		inward = -offset.normalized() * (t / 4.0)
	var built := []
	for s in segments:
		var seg_len: float = s[1] - s[0]
		var seg_h: float = s[3] - s[2]
		if seg_len <= 0.01 or seg_h <= 0.01:
			continue
		var mid: float = (s[0] + s[1]) / 2.0
		var pos := center + offset + inward + Vector3(0, s[2] + seg_h / 2.0, 0)
		var dims := Vector3.ZERO
		if along_x:
			pos.x += mid
			dims = Vector3(seg_len, seg_h, depth)
		else:
			pos.z += mid
			dims = Vector3(depth, seg_h, seg_len)
		built.append(box(parent, pos, dims, color, "Wall_" + wall))
	return built


## A ceiling fluorescent fixture with a real light.
static func ceiling_light(parent: Node, pos: Vector3, light_range: float = 8.0, energy: float = 1.4, color: Color = Color(0.92, 0.95, 1.0)) -> OmniLight3D:
	panel(parent, pos + Vector3(0, -0.03, 0), Vector3(1.2, 0.05, 0.3), color, 2.5)
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, -0.4, 0)
	light.omni_range = light_range
	light.light_energy = energy
	light.light_color = color
	light.shadow_enabled = false
	parent.add_child(light)
	return light


## World-space text, e.g. a sign or a sticky note.
static func label(parent: Node, pos: Vector3, text: String, size: int = 48, color: Color = Color(0.1, 0.1, 0.1), facing_deg: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.002
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation_degrees.y = facing_deg
	l.double_sided = false
	parent.add_child(l)
	return l
