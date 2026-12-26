class_name GridShell
extends RefCounted
## Rooms laid out on a 1 m grid, any shape (an L, a T, a room round a booth),
## built as one shell: every room's floor and ceiling, and its walls wherever its
## cells meet another room's, a passage's or nothing. Each room builds only its
## own half of a wall (T thick, on its own side of the grid line), painted its own
## colour, so two rooms back to back never draw the same face twice, and a wall is
## as high as the room it faces. A doorway is a gap cut in both rooms' halves; one
## across a cavity (two lines: a passage runs between the rooms) gets a floor, a
## lid and its two sides through the cavity.
##     GridShell.build(geo, cells, heights, doorways, looks)
## `cells` maps each cell (Vector2i, its north-west corner: x east, z south) to its
## room's name, `heights` each cell to its ceiling height. `doorways` are
## dictionaries with "rooms", "axis" ("x": the wall runs along x, on a line of
## constant z), "at" (the middle, along the wall), "line" (one line, or a cavity's
## two), "width", "height" and maybe "bottom" (a sill). `looks` maps a room to its
## {"floor", "wall", "ceiling"} colours.

## Each room's half of a wall.
const T := 0.1
## Floor and ceiling slabs.
const SLAB := 0.2


static func build(parent: Node, cells: Dictionary, heights: Dictionary, doorways: Array, looks: Dictionary) -> void:
	for r in rects(cells, heights):
		var look: Dictionary = looks.get(r.room, {})
		var mid := Vector3(r.rect.position.x + r.rect.size.x / 2.0, 0, r.rect.position.y + r.rect.size.y / 2.0)
		var size := Vector3(r.rect.size.x, SLAB, r.rect.size.y)
		Greybox.box(parent, mid + Vector3(0, -SLAB / 2, 0), size, look.get("floor", Color(0.3, 0.31, 0.3)), "Floor_" + r.room)
		Greybox.box(parent, mid + Vector3(0, r.height + SLAB / 2, 0), size, look.get("ceiling", Color(0.6, 0.6, 0.58)), "Ceiling_" + r.room)
	for run in runs(cells, heights):
		var color: Color = looks.get(run.room, {}).get("wall", Color(0.55, 0.56, 0.52))
		for s in segments(run.from, run.to, run.height, gaps_for(doorways, run)):
			_wall_box(parent, run, s, color)
	for d in doorways:
		if d.line.size() == 2:
			_through(parent, d, looks.get(d.rooms[0], {}))


## The rooms' cells merged into rectangles, each one room at one height:
## [{room, height, rect (Rect2)}], widest first along x.
static func rects(cells: Dictionary, heights: Dictionary) -> Array:
	var keys := cells.keys()
	keys.sort_custom(func(a: Vector2i, b: Vector2i): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var used := {}
	var out := []
	for c: Vector2i in keys:
		if used.has(c):
			continue
		var room: String = cells[c]
		var h: float = heights[c]
		var same := func(p: Vector2i) -> bool: return not used.has(p) and cells.get(p, "") == room and is_equal_approx(heights.get(p, 0.0), h)
		var w := 1
		while same.call(c + Vector2i(w, 0)):
			w += 1
		var d := 1
		while range(w).all(func(i): return same.call(c + Vector2i(i, d))):
			d += 1
		for i in w:
			for j in d:
				used[c + Vector2i(i, j)] = true
		out.append({"room": room, "height": h, "rect": Rect2(c.x, c.y, w, d)})
	return out


## Every wall, as runs along one grid line on one side of it: [{room, height,
## axis, line, side (1: the room is on the line's +z or +x side), from, to, reflex}].
## A run reaches T past its end where the room turns round the corner there (a
## reflex corner, `reflex` [at from, at to]), so the two walls close it; at any
## other end the wall across its end stands on this room's side.
static func runs(cells: Dictionary, heights: Dictionary) -> Array:
	var edges := {}
	for c: Vector2i in cells:
		var room: String = cells[c]
		# [axis, line, side, along, the cell across]
		for e in [["x", c.y, 1, c.x, c + Vector2i(0, -1)], ["x", c.y + 1, -1, c.x, c + Vector2i(0, 1)],
				["z", c.x, 1, c.y, c + Vector2i(-1, 0)], ["z", c.x + 1, -1, c.y, c + Vector2i(1, 0)]]:
			if cells.get(e[4], "") == room:
				continue
			var key := [e[0], e[1], e[2], room, heights[c]]
			if not edges.has(key):
				edges[key] = []
			edges[key].append(e[3])
	var out := []
	for key in edges:
		var along: Array = edges[key]
		along.sort()
		var start: int = along[0]
		for i in along.size():
			if i + 1 < along.size() and along[i + 1] == along[i] + 1:
				continue
			out.append(_run(cells, key, start, along[i] + 1))
			if i + 1 < along.size():
				start = along[i + 1]
	return out


static func _run(cells: Dictionary, key: Array, from: int, to: int) -> Dictionary:
	var axis: String = key[0]
	var line: int = key[1]
	var side: int = key[2]
	var room: String = key[3]
	# The rows either side of the line: the room's and the one across.
	var mine := line if side == 1 else line - 1
	var across := line - 1 if side == 1 else line
	var at := func(a: int, b: int) -> String: return cells.get(Vector2i(a, b) if axis == "x" else Vector2i(b, a), "")
	var turns := [at.call(from - 1, mine) == room and at.call(from - 1, across) == room, at.call(to, mine) == room and at.call(to, across) == room]
	return {"room": room, "height": key[4], "axis": axis, "line": float(line), "side": side,
		"from": from - (T if turns[0] else 0.0), "to": to + (T if turns[1] else 0.0), "reflex": turns}


## The doorways cut in `run`'s wall: those of its room on its line (and its axis)
## that reach into it; with `below`, only those whose sill is lower than that.
static func gaps_for(doorways: Array, run: Dictionary, below := INF) -> Array:
	var out := []
	for d in doorways:
		if d.axis != run.axis or not d.rooms.has(run.room) or d.get("bottom", 0.0) >= below:
			continue
		if d.at + d.width / 2.0 <= run.from or d.at - d.width / 2.0 >= run.to:
			continue
		for l in d.line:
			if absf(l - run.line) < 0.01:
				out.append(d)
				break
	return out


## A wall from `from` to `to`, `height` high, in solid pieces round its doorways:
## [[from, to, bottom, top]], a lintel over each gap and a sill under one that has one.
static func segments(from: float, to: float, height: float, gaps: Array) -> Array:
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(a, b): return a.at < b.at)
	var out := []
	var cursor := from
	for g in sorted:
		var g0: float = maxf(g.at - g.width / 2.0, from)
		var g1: float = minf(g.at + g.width / 2.0, to)
		if g0 > cursor:
			out.append([cursor, g0, 0.0, height])
		if g.height < height:
			out.append([g0, g1, g.height, height])
		var bottom: float = g.get("bottom", 0.0)
		if bottom > 0.0:
			out.append([g0, g1, 0.0, bottom])
		cursor = maxf(cursor, g1)
	if cursor < to:
		out.append([cursor, to, 0.0, height])
	return out.filter(func(s): return s[1] - s[0] > 0.01 and s[3] - s[2] > 0.01)


static func _wall_box(parent: Node, run: Dictionary, s: Array, color: Color) -> void:
	var across: float = run.line + run.side * T / 2.0
	var along: float = (s[0] + s[1]) / 2.0
	var y: float = (s[2] + s[3]) / 2.0
	var length: float = s[1] - s[0]
	var h: float = s[3] - s[2]
	if run.axis == "x":
		Greybox.box(parent, Vector3(along, y, across), Vector3(length, h, T), color, "Wall_" + run.room)
	else:
		Greybox.box(parent, Vector3(across, y, along), Vector3(T, h, length), color, "Wall_" + run.room)


## A doorway through a cavity: its floor, its lid and its two sides, between the lines.
static func _through(parent: Node, d: Dictionary, look: Dictionary) -> void:
	var a: float = minf(d.line[0], d.line[1])
	var b: float = maxf(d.line[0], d.line[1])
	var deep := b - a
	var mid := (a + b) / 2.0
	var w: float = d.width
	var h: float = d.height
	# A high doorway's floor is its sill, with the cavity's mass under it.
	var low: float = d.get("bottom", 0.0)
	var wall: Color = look.get("wall", Color(0.55, 0.56, 0.52))
	var boxes := [
		[Vector3(d.at, low - SLAB / 2, mid), Vector3(w, SLAB, deep), look.get("floor", Color(0.3, 0.31, 0.3)), "Floor_"],
		[Vector3(d.at, h + SLAB / 2, mid), Vector3(w + 2 * T, SLAB, deep), wall, "Wall_"],
		[Vector3(d.at - w / 2 - T / 2, (low + h) / 2, mid), Vector3(T, h - low, deep), wall, "Wall_"],
		[Vector3(d.at + w / 2 + T / 2, (low + h) / 2, mid), Vector3(T, h - low, deep), wall, "Wall_"],
	]
	for bx in boxes:
		var p: Vector3 = bx[0]
		var size: Vector3 = bx[1]
		if d.axis == "z":
			p = Vector3(p.z, p.y, p.x)
			size = Vector3(size.z, size.y, size.x)
		Greybox.box(parent, p, size, bx[2], bx[3] + d.name)
