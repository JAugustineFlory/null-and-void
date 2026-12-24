class_name Vis07Badge
extends RefCounted
## The "VIS-07 (torn)" badge skin (Cosmetics slot "badge"): a 1990s clip-on
## visitor card, torn across its lower corner, still on its clip, in place of
## the card a look's badge draws. SkinnedBody swaps the model's card mesh for
## mesh(card): the same place, size and bone, a new card.
##
## The card is built in its own frame, in metres: x across it (the reader's
## right), y up it, z out of its face, from its middle. The model's card is
## CARD_SIZE (tools/art/build_characters.py, card()), so a point here lands where
## the same point of that card is, widened with the body like the card was.

const CARD_SIZE := Vector3(0.05, 0.07, 0.006)  # across, up, thick
const FRONT := 0.003  # the card's face, out from its middle
const PRINT := 0.0008  # print sits this far proud of the face, so it can't flicker
const CREAM := Color(0.93, 0.9, 0.79)  # a visitor card gone yellow
const TEAR := Color(0.99, 0.98, 0.94)  # the torn edge's white fibre
const BAND := Color(0.72, 0.16, 0.12)  # the visitor colour across the top
const INK := Color(0.08, 0.08, 0.09)
const RULE := Color(0.5, 0.5, 0.49)  # the blank lines to write on
const STRAP := Color(0.8, 0.84, 0.86)  # clear vinyl
const METAL := Color(0.62, 0.63, 0.66)
## Where the tear runs, bottom to the right side: it takes the lower right corner,
## through the bottom two blank lines.
const TEAR_LINE := [Vector2(0.004, -0.035), Vector2(0.008, -0.031), Vector2(0.007, -0.028),
	Vector2(0.012, -0.025), Vector2(0.014, -0.021), Vector2(0.013, -0.019), Vector2(0.018, -0.017),
	Vector2(0.021, -0.015), Vector2(0.02, -0.013), Vector2(0.025, -0.011)]
const TEXT := "VIS-07"
## A 3 by 5 font for TEXT, top row first.
const GLYPHS := {
	"V": ["101", "101", "101", "101", "010"],
	"I": ["111", "010", "010", "010", "111"],
	"S": ["111", "100", "111", "001", "111"],
	"-": ["000", "000", "111", "000", "000"],
	"0": ["111", "101", "101", "101", "111"],
	"7": ["111", "001", "001", "010", "010"],
}
const PIXEL := 0.0018
const TEXT_TOP := 0.0165
const RULES := [-0.006, -0.014, -0.022, -0.03]
const RULE_LEFT := -0.02
const RULE_RIGHT := 0.016

static var _made := {}  # source mesh id -> Mesh

var _o := Vector3.ZERO
var _x := Vector3.RIGHT  # model space per metre of card, each way
var _y := Vector3.UP
var _z := Vector3.BACK
## The card's mesh winds its faces the other way round (body 2's is mirrored into
## place by its bind pose), so this one must too.
var _flip := false
var _verts := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


## The torn VIS-07 card where `card`'s card is (one of the model's Badge meshes:
## a white card box with print on it). It keeps the card's bones, so it moves
## with the chest as the card did. null if `card` has no card in it.
static func mesh(card: Mesh) -> Mesh:
	var key := card.get_instance_id()
	if _made.has(key):
		return _made[key]
	var arrays := card.surface_get_arrays(0)
	var b: Vis07Badge = Vis07Badge.new()
	if not b._fit(arrays):
		return null
	b._build()
	var out := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b._verts
	a[Mesh.ARRAY_NORMAL] = b._normals
	a[Mesh.ARRAY_COLOR] = b._colors
	var src_bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
	var src_weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
	var flags := 0
	if not src_bones.is_empty():
		# The card is fixed to one bone, so every new corner takes its first corner's.
		var per := src_bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for v in b._verts.size():
			bones.append_array(src_bones.slice(0, per))
			weights.append_array(src_weights.slice(0, per))
		a[Mesh.ARRAY_BONES] = bones
		a[Mesh.ARRAY_WEIGHTS] = weights
		if per == 8:
			flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	_made[key] = out
	return out


## Finds the card's frame from its white box: the box's corners give its three
## edges (thin, across, up); the dark band at the top says which way is up, and
## the front is the side away from the chest.
func _fit(arrays: Array) -> bool:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors = arrays[Mesh.ARRAY_COLOR]
	if colors == null:
		return false
	var corners: Array[Vector3] = []
	var band := Vector3.ZERO
	var band_n := 0
	for v in verts.size():
		if colors[v].r > 0.99:
			if not corners.any(func(c): return c.distance_to(verts[v]) < 0.0002):
				corners.append(verts[v])
		elif absf(colors[v].r - 0.298) < 0.02:
			band += verts[v]
			band_n += 1
	if corners.size() != 8 or band_n == 0:
		return false
	band /= band_n
	var mid := Vector3.ZERO
	for c in corners:
		mid += c
	mid /= 8.0
	var edges: Array = corners.slice(1).map(func(c): return c - corners[0])
	edges.sort_custom(func(p, q): return p.length() < q.length())
	var thin: Vector3 = edges[0]
	# The face's own corners: a corner through the thickness is another one plus `thin`.
	var rest: Array = edges.slice(1)
	var flat: Array = rest.filter(func(e): return not rest.any(func(f): return (e - thin).distance_to(f) < thin.length() / 2.0))
	if flat.size() < 2:
		return false
	var across: Vector3 = flat[0]
	var up: Vector3 = flat[1]
	# The band in the card's own axes (a widened body skews them).
	var at := Basis(across, up, thin).inverse() * (band - mid)
	if at.y < 0.0:
		up = -up
	if thin.z > 0.0:
		thin = -thin  # it hangs on the chest, and the model faces -Z (a widened body can sink its print)
	if across.dot(up.cross(thin)) < 0.0:
		across = -across  # the reader's right, facing the card
	_o = mid
	_flip = _winds_anticlockwise(arrays)
	_x = across / CARD_SIZE.x
	_y = up / CARD_SIZE.y
	_z = thin / CARD_SIZE.z
	return true


## Whether `arrays`' triangles wind anticlockwise round their normals, by a vote of them all.
static func _winds_anticlockwise(arrays: Array) -> bool:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals = arrays[Mesh.ARRAY_NORMAL]
	if normals == null:
		return false
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
	var vote := 0.0
	for i in range(0, idx.size() - 2, 3):
		var a := verts[idx[i]]
		var n: Vector3 = (verts[idx[i + 1]] - a).cross(verts[idx[i + 2]] - a)
		vote += signf(n.dot(normals[idx[i]] + normals[idx[i + 1]] + normals[idx[i + 2]]))
	return vote > 0.0


func _at(p: Vector3) -> Vector3:
	return _o + _x * p.x + _y * p.y + _z * p.z


## One flat face, its corners in the card's frame, facing `out` there.
func _face(pts: Array, out: Vector3, color: Color) -> void:
	var q: Array = pts.map(func(p): return _at(p))
	var want: Vector3 = _x * out.x + _y * out.y + _z * out.z
	for i in range(1, q.size() - 1):
		var tri: Array = [q[0], q[i], q[i + 1]]
		var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0])
		if (n.dot(want) > 0.0) != _flip:
			tri = [tri[0], tri[2], tri[1]]  # Godot's front faces wind clockwise, unless the bones mirror it
		_tri(tri, n.normalized() if n.dot(want) >= 0.0 else -n.normalized(), color)


func _tri(tri: Array, n: Vector3, color: Color) -> void:
	for p in tri:
		_verts.append(p)
		_normals.append(n)
		_colors.append(color)


## A box in the card's frame: centre and size.
func _box(c: Vector3, s: Vector3, color: Color) -> void:
	var h := s / 2.0
	for axis in 3:
		for sign in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sign
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var f: Vector3 = c + n * h[axis]
			_face([f - u - v, f + u - v, f + u + v, f - u + v], n, color)


## A flat print shape on the face: a rectangle from x0..x1, y0..y1.
func _print(x0: float, y0: float, x1: float, y1: float, color: Color, lift := PRINT) -> void:
	var z := FRONT + lift
	_face([Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)], Vector3.BACK, color)


## Where the tear crosses height `y`: the card ends there on the right.
static func tear_x(y: float) -> float:
	for i in TEAR_LINE.size() - 1:
		var a: Vector2 = TEAR_LINE[i]
		var b: Vector2 = TEAR_LINE[i + 1]
		if y >= a.y and y <= b.y:
			return lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))
	return CARD_SIZE.x / 2.0


## The card's outline, the tear included, anticlockwise from the bottom left.
static func outline() -> PackedVector2Array:
	var w := CARD_SIZE.x / 2.0
	var h := CARD_SIZE.y / 2.0
	var out := PackedVector2Array([Vector2(-w, -h)])
	for p in TEAR_LINE:
		out.append(p)
	out.append_array([Vector2(w, h), Vector2(-w, h)])
	return out


func _build() -> void:
	# The card: its face, its back and its edges, the torn ones white with fibre.
	var shape := outline()
	var tris := Geometry2D.triangulate_polygon(shape)
	var back := 0.0
	for i in range(0, tris.size(), 3):
		var t := [shape[tris[i]], shape[tris[i + 1]], shape[tris[i + 2]]]
		_face(t.map(func(p): return Vector3(p.x, p.y, FRONT)), Vector3.BACK, CREAM)
		_face(t.map(func(p): return Vector3(p.x, p.y, back)), Vector3.FORWARD, CREAM)
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var side := Vector2(b.y - a.y, a.x - b.x).normalized()  # outward, for an anticlockwise outline
		var torn := i >= 1 and i < TEAR_LINE.size()
		_face([Vector3(a.x, a.y, back), Vector3(b.x, b.y, back), Vector3(b.x, b.y, FRONT), Vector3(a.x, a.y, FRONT)],
			Vector3(side.x, side.y, 0.0), TEAR if torn else CREAM)
	# The visitor band across the top, and the number under it.
	var w := CARD_SIZE.x / 2.0
	var h := CARD_SIZE.y / 2.0
	_print(-w, h - 0.013, w, h, BAND)
	var cols := TEXT.length() * 4 - 1
	var left := -cols * PIXEL / 2.0
	for g in TEXT.length():
		var rows: Array = GLYPHS[TEXT[g]]
		for r in rows.size():
			var row: String = rows[r]
			var y1 := TEXT_TOP - r * PIXEL
			var c := 0
			while c < row.length():  # each run of lit pixels in a row is one strip
				if row[c] != "1":
					c += 1
					continue
				var start := c
				while c < row.length() and row[c] == "1":
					c += 1
				var x0 := left + (g * 4 + start) * PIXEL
				_print(x0, y1 - PIXEL, x0 + (c - start) * PIXEL, y1, INK)
	# Blank lines to fill in, the bottom ones torn through.
	for y in RULES:
		_print(RULE_LEFT, y, minf(RULE_RIGHT, tear_x(y) - 0.0005), y + 0.0006, RULE)
	# The clip: a clear strap through the card's top, a metal jaw over it, and
	# the jaw's back reaching in to where it bites the shirt.
	_box(Vector3(0.0, h + 0.002, FRONT + 0.0016), Vector3(0.011, 0.016, 0.0008), STRAP)
	_box(Vector3(0.0, h + 0.012, 0.0015), Vector3(0.014, 0.01, 0.008), METAL)
	_box(Vector3(0.0, h + 0.012, -0.0045), Vector3(0.012, 0.009, 0.0035), METAL)
