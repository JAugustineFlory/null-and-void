extends Node
## SPIKE (not for merge): room zones inside the floor being played. Each room is a
## box Greybox.room recorded on its wing, joined to the rooms its doorways open
## into. Only the camera's room and the rooms within `hops` doorways of it are
## drawn; every mesh and light in a room further away is hidden, which takes it out
## of the renderer's culling altogether. Anything in no room (outside, big open
## halls built from plain boxes) is always drawn, and so is everything when the
## camera is in no room. A doorway that opens into no room opens "outside", one
## more zone that links every such room (the car park through the front doors, or a
## big hall built from plain boxes). Lights reach one doorway further than meshes, so a light
## shining through a doorway into a drawn room doesn't switch off.
##
## Spike shortcuts, for the real version to fix:
## - every doorway counts as open (a shut door could hide the rooms behind it);
## - it toggles `visible` on each mesh and light, so game code that shows or hides
##   one of them while its room is out can be undone (the real version would build
##   each room's things under one node, or own a separate flag);
## - one camera (co-op: each machine runs it for its own player's camera).

var world: Node
var hops := 2
var enabled := true

var _wing: Node
var _rooms: Array = []        # [{box: AABB, openings: [Vector3]}]
var _links: Array = []        # room index -> [room indexes through its doorways]
var _things: Array = []       # [{node, rooms: PackedInt32Array, light: bool}]
var _hidden := {}             # node -> true: hidden by us, to show again
var _cam_room := -2
var stats := {}


func _process(_delta: float) -> void:
	if not enabled or world == null:
		return
	var wing: Node = world.get("current")
	if wing != _wing:
		_index(wing)
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var r := _room_at(cam.global_position)
	if r != _cam_room:
		_cam_room = r
		_apply()


## Show everything we hid, and stop.
func release() -> void:
	enabled = false
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = true
	_hidden.clear()
	_cam_room = -2


func _index(wing: Node) -> void:
	release()
	enabled = true
	_wing = wing
	_rooms = wing.get_meta("spike_rooms", []) if wing else []
	_links = []
	var outside := _rooms.size()
	for i in _rooms.size():
		var out: Array[int] = []
		for p in _rooms[i].openings:
			var into := false
			for j in _rooms.size():
				if j != i and _rooms[j].box.grow(0.4).has_point(p):
					into = true
					if not out.has(j):
						out.append(j)
			if not into and not out.has(outside):
				out.append(outside)
		_links.append(out)
	_links.append([])  # outside
	for i in _links.size():  # doorways work both ways
		for j in _links[i]:
			if not _links[j].has(i):
				_links[j].append(i)
	_things = []
	if wing:
		_collect(wing)
	var placed := 0
	for t in _things:
		if t.rooms.size() > 0:
			placed += 1
	stats = {"rooms": _rooms.size(), "things": _things.size(), "in_rooms": placed}


func _collect(n: Node) -> void:
	for c in n.get_children():
		if c is CharacterBody3D or c is RigidBody3D or c is SubViewport or c is CanvasItem:
			continue
		if c is VisualInstance3D:
			var vi := c as VisualInstance3D
			# In a room when it fits inside it (walls count in both rooms they part); a
			# light by where it hangs. Anything bigger than its room (a facade) is in none.
			var rooms := PackedInt32Array()
			var box := AABB(vi.global_position, Vector3.ZERO) if vi is Light3D else vi.global_transform * vi.get_aabb()
			for i in _rooms.size():
				if _rooms[i].box.grow(0.35).encloses(box):
					rooms.append(i)
			_things.append({"node": vi, "rooms": rooms, "light": vi is Light3D})
		_collect(c)


func _room_at(p: Vector3) -> int:
	var best := _rooms.size()  # outside
	var best_v := INF
	for i in _rooms.size():
		var b: AABB = _rooms[i].box
		if b.grow(0.05).has_point(p) and b.get_volume() < best_v:
			best = i
			best_v = b.get_volume()
	return best


func _within(start: int, n: int) -> Dictionary:
	var seen := {start: true}
	var edge := [start]
	for h in n:
		var next := []
		for i in edge:
			for j in _links[i]:
				if not seen.has(j):
					seen[j] = true
					next.append(j)
		edge = next
	return seen


func _apply() -> void:
	var drawn := {}
	var lit := {}
	if _rooms.size() > 0:
		drawn = _within(_cam_room, hops)
		lit = _within(_cam_room, hops + 1)
	for t in _things:
		var n: VisualInstance3D = t.node
		if not is_instance_valid(n):
			continue
		var want := true
		if _rooms.size() > 0 and t.rooms.size() > 0:
			want = false
			var pool: Dictionary = lit if t.light else drawn
			for r in t.rooms:
				if pool.has(r):
					want = true
					break
		if want:
			if _hidden.has(n):
				n.visible = true
				_hidden.erase(n)
		elif n.visible:
			n.visible = false
			_hidden[n] = true
	stats["camera_room"] = _cam_room
	stats["rooms_drawn"] = drawn.size()
	stats["hidden_now"] = _hidden.size()


## SPIKE debug: big things hidden right now, with the rooms they're in.
func debug_hidden(min_size := 3.0) -> void:
	for t in _things:
		var n: VisualInstance3D = t.node
		if _hidden.has(n):
			var b := n.global_transform * n.get_aabb()
			if b.get_longest_axis_size() >= min_size:
				var names := []
				for r in t.rooms:
					names.append("%d%s" % [r, str(_rooms[r].box)])
				print("HIDDEN ", n.get_path(), " ", b, " rooms ", names)
	print("CAMROOM ", _cam_room, " links ", _links)
