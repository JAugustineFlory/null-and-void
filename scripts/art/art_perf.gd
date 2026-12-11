class_name ArtPerf
extends RefCounted
## Keeps a dressed floor cheap to draw on a laptop's built-in graphics (floor G
## measured about 2,300 draw calls a frame, half of them small props). Run once
## per wing after build(), so whatever a floor's dressing adds is covered:
##   - small props (papers, mugs, handles, trays) stop drawing once they're further
##     than their room is across (SMALL_RANGE at least, ROOM_RANGE_MAX at most), and
##     cast no shadow: across a big lobby they stay, but nothing draws through two
##     rooms' worth of walls, and a mug's shadow isn't worth a shadow-map draw;
##   - every opaque Greybox wall piece gets a box occluder, so what's behind a wall
##     isn't drawn (rendering/occlusion_culling/use_occlusion_culling is on).
## Players, characters and anything held are left alone: they move and are near.
## Lit-up bits (exit signs, LEDs) keep drawing from afar; a dark corridor reads by them.
## Details and measurements: /mnt/project-files/plan/spikes/floor-g-performance.md.

## A mesh smaller than this across (its bounding box's diagonal, in metres) is a small prop.
const SMALL := 0.6
const SMALL_RANGE := 12.0
## A big room's props draw across it, up to this far.
const ROOM_RANGE_MAX := 42.0
## A floor slab under a prop and up to this far below it is its room's floor.
const ROOM_HEIGHT := 4.5
## Just past the range, so one standing on the line doesn't flicker it.
const SMALL_MARGIN := 1.0
## A wall piece smaller than this (width or height) isn't worth an occluder.
const OCCLUDER_MIN := Vector2(0.8, 1.2)


## Returns {"small": props given a range, "occluders": walls given an occluder}.
static func apply(level: Node3D) -> Dictionary:
	var small := 0
	var floors := _floors(level)
	for n in level.find_children("*", "MeshInstance3D", true, false):
		if _limit_small(n as MeshInstance3D, floors):
			small += 1
	var occluders := 0
	for n in level.find_children("Wall*", "StaticBody3D", true, false):
		if _occlude(n as StaticBody3D):
			occluders += 1
	return {"small": small, "occluders": occluders}


static func _limit_small(mi: MeshInstance3D, floors: Array) -> bool:
	if mi.mesh == null or mi.visibility_range_end > 0.0 or not _is_scenery(mi):
		return false
	var box := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
	if box.size.length() >= SMALL or _glows(mi):
		return false
	mi.visibility_range_end = range_in(box.get_center(), floors)
	mi.visibility_range_end_margin = SMALL_MARGIN
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return true


## Not part of a player, a character or anything carried.
## How far a small prop at `at` draws: across the room it's in (the floor slab
## under it), at least SMALL_RANGE and at most ROOM_RANGE_MAX.
static func range_in(at: Vector3, floors: Array) -> float:
	var best := INF
	var span := SMALL_RANGE
	for f in floors:
		var box: AABB = f
		var top := box.end.y
		if at.y < top - 0.05 or at.y > top + ROOM_HEIGHT:
			continue
		if at.x < box.position.x or at.x > box.end.x or at.z < box.position.z or at.z > box.end.z:
			continue
		var area := box.size.x * box.size.z
		if area < best:
			best = area
			span = Vector2(box.size.x, box.size.z).length()
	return clampf(span, SMALL_RANGE, ROOM_RANGE_MAX)


## Every Greybox floor slab's box, in world space. A floor laid in pieces (round a
## floor grille's opening, say) says whose it is: a "room" meta, the whole room's
## Rect2 on x and z in the slab's parent's space. Then the room's box stands for
## each of its pieces, so a prop still draws across the room.
static func _floors(level: Node3D) -> Array:
	var out := []
	for b in level.find_children("Floor*", "StaticBody3D", true, false):
		var room = b.get_meta("room") if b.has_meta("room") else null  # a slab laid whole has none: its own box
		for c in b.get_children():
			if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
				var size: Vector3 = ((c as CollisionShape3D).shape as BoxShape3D).size
				if room is Rect2 and b.get_parent() is Node3D:
					var y: float = (b as Node3D).position.y - size.y / 2.0
					out.append((b.get_parent() as Node3D).global_transform * AABB(Vector3(room.position.x, y, room.position.y), Vector3(room.size.x, size.y, room.size.y)))
				else:
					out.append((c as CollisionShape3D).global_transform * AABB(-size / 2.0, size))
	return out


static func _is_scenery(n: Node) -> bool:
	var p := n.get_parent()
	while p != null:
		if p is CharacterBody3D or p is Skeleton3D or p is Camera3D or p.is_in_group("no_perf_limits"):
			return false
		p = p.get_parent()
	return true


static func _glows(mi: MeshInstance3D) -> bool:
	var mats: Array[Material] = [mi.material_override]
	for i in mi.get_surface_override_material_count():
		mats.append(mi.get_surface_override_material(i))
	if mi.mesh:
		for i in mi.mesh.get_surface_count():
			mats.append(mi.mesh.surface_get_material(i))
	for m in mats:
		var sm := m as BaseMaterial3D
		if sm and sm.emission_enabled:
			return true
	return false


static func _occlude(body: StaticBody3D) -> bool:
	if body.has_node("Occluder") or not body.is_visible_in_tree():
		return false
	var shape: BoxShape3D = null
	var at := Transform3D()
	var seen := false
	for c in body.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D and not (c as CollisionShape3D).disabled:
			shape = (c as CollisionShape3D).shape
			at = (c as CollisionShape3D).transform
		elif c is MeshInstance3D:
			if not _opaque(c as MeshInstance3D):
				return false  # glass, or a wall that's only there to stop you
			seen = true
	if shape == null or not seen:
		return false
	var s := shape.size
	if maxf(s.x, s.z) < OCCLUDER_MIN.x or s.y < OCCLUDER_MIN.y:
		return false
	var o := OccluderInstance3D.new()
	o.name = "Occluder"
	var box := BoxOccluder3D.new()
	box.size = s
	o.occluder = box
	o.transform = at
	body.add_child(o)
	return true


static func _opaque(mi: MeshInstance3D) -> bool:
	if not mi.visible:
		return false
	var m := mi.material_override as BaseMaterial3D
	return m == null or m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
