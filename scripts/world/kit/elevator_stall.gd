class_name ElevatorStall
extends Node3D
## E9: an elevator that can stick between floors. Only the run's own choices stall
## it, never chance: the level arms it (`arm`, from a sync.event), or gives it a
## condition (`when`, e.g. its fuse pulled for another puzzle), checked as the doors
## shut. A stalled ride jolts to a stop part-way (the seed picks where), the car
## light drops and the buttons do nothing. Two ways out:
##   - the roof: push the hatch open, get up through it (Movement: a boost or the
##     handrail), climb the shaft's ladder and pull the landing door's release;
##   - the doors: Movement's two-person pry, which calls `release("pry")`.
## Either way the ride ends as usual for everyone, in the car, on its roof or on the
## ladder: the crew is carried into the destination car and its doors open.
## Needs 5.6 m clear above the car for the shaft. Co-op: as every kit piece.
##
## At the landing (attach_at_landing, on the DESTINATION car; Augustine 2026-12-14,
## floor 18 call 4): no jump cut. A ride into that car, if it should stall, hands
## the crew over while the doors are still shut, into the car raised RISE above its
## sill, and the stall plays out there. Two ways out, and the car stays stuck after:
##   - the doors: Movement's pry opens them on the gap, and the crew drops into the
##     lobby (place PryDoors in the car at pry_spot(), under the car node);
##   - the roof: the hatch, then down the ladder in the shaft bay beside the car
##     (bay_rect()) to the shaft access door at its foot, whose release (on the shaft
##     side) swings it open onto the lobby.
## The floor leaves free: a BAY m strip of lobby wall beside the car's doorway on
## `side`, the opening in front of the car up to OPENING_TOP, LANDING_CLEAR m above
## the sill over the car and the bay, and lobby floor under the bay. The lobby
## wall above the opening is the floor's own.

## Every machine: the ride stuck (true) or got going again.
signal stalled_changed(stalled: bool)
## Every machine: the crew got out, `how` "hatch" or "pry".
signal released_by(how: String)
signal _released

## Where the hatch is in the car's roof: its centre (x, z) and its size. A 1.0 m
## square, the least every body fits through.
const HATCH := Rect2(0.25, 1.1, 1.0, 1.0)
## From the car's roof to the landing door's sill above it.
const TO_LANDING := 3.0
const SHAFT_H := 5.5
## At the landing: how far above its sill the car sticks, how wide the shaft bay
## beside it is, its access door, the lobby opening the floor keeps in front of the
## car, and the clear height the floor keeps above the sill.
const RISE := 1.0
const BAY := 1.0
const ACCESS_DOOR := Vector2(0.9, 2.0)
const OPENING_TOP := 2.6
const HEADROOM := 2.1
const LANDING_CLEAR := 5.8

## Stalls at its own landing, raised RISE (attach_at_landing), not between floors.
var at_landing := false
## Which side of the car (-1 its left, +1 its right, facing out) the shaft bay is on.
var side := -1.0
## At the landing: the car's raised, and the access door's hinge (it swings out).
var raised := false
var access_door: Node3D
var _shell: Node3D
var _shaft: Node3D

var elevator: Elevator
var armed := false
## Calls that say "stall now", checked on every machine as the ride starts.
var conditions: Array[Callable] = []
## Stall once, then ride normally after.
var once := true
var stalled := false
var hatch: ItemLock
var door_release: ItemLock
## The release's handle, and how far a pull swings it out (degrees).
var release_handle: Node3D
const PULL_DEG := 60.0
## Of the way from one floor to the next where it sticks (0..1).
var stop_at := 0.5
var _hatch_frame: Node3D
## Movement's pieces, once linked (link_pry, link_hatch_climb).
var pry: Node
var hatch_climb: Node


static func attach(e: Elevator, geo: Node3D, key := "") -> ElevatorStall:
	var s := ElevatorStall.new()
	s.name = "Stall"
	s.elevator = e
	s.stop_at = 0.3 + 0.4 * KitPiece.seeded(key if key != "" else "stall_" + e.floor_label, 100) / 100.0
	e.add_child(s)
	e.stall = s
	s._build(geo)
	return s


## On the car a ride arrives in: if it should stall (arm, when), the crew is handed
## over into this car raised RISE above its sill, doors shut, and it sticks there.
## `bay_side` puts the shaft bay on the car's left (-1) or right (+1), facing out.
static func attach_at_landing(e: Elevator, geo: Node3D, key := "", bay_side := -1.0) -> ElevatorStall:
	var s := ElevatorStall.new()
	s.name = "Stall"
	s.elevator = e
	s.at_landing = true
	s.side = signf(bay_side) if bay_side != 0.0 else -1.0
	e.add_child(s)
	e.stall = s
	s._build_at_landing(geo)
	return s


## At the landing: where Movement's PryDoors goes, in the car's space (parent it to
## the car, so it rises with it): the gap between the leaves, a metre up.
func pry_spot() -> Vector3:
	return Vector3(0, 1.0, 0.25)


## At the landing: the shaft bay beside the car, in the car's space before it rises
## (x, y from the sill, z). The floor keeps it, and the lobby wall in front of it, free.
func bay_rect() -> AABB:
	var inner := Elevator.SIZE.x / 2.0 + 0.1
	var x0 := inner if side > 0.0 else -inner - BAY
	return AABB(Vector3(x0, 0, 0), Vector3(BAY, RISE + roof_y() + HEADROOM, Elevator.SIZE.z))


## Every machine: the next ride stalls.
func arm() -> void:
	armed = true


## Stall the next ride if `condition` says so as it starts.
func when(condition: Callable) -> void:
	conditions.append(condition)


func should_stall() -> bool:
	return armed or conditions.any(func(c: Callable): return c.call())


## The car's roof, in the elevator's space.
func roof_y() -> float:
	return Elevator.SIZE.y + 0.1


## Movement's two-person pry (PryDoors): on only while stuck; its `pried_open`
## (every machine) gets the crew out.
func link_pry(p: Node) -> void:
	pry = p
	p.set("enabled", stalled)
	p.connect("pried_open", func(): release("pry"))


## Movement's climb up through the hatch (a MovementVolume): active only once the
## hatch is open and the car's stuck. Its ends (a, b) follow the car: they're
## re-aimed at hatch_rim() / roof_spot() each time the stall changes.
func link_hatch_climb(v: Node) -> void:
	hatch_climb = v
	_sync_links()


## Where Movement's hatch climb goes: the rim's centre, and the spot on the roof it
## lifts you to (global).
func hatch_rim() -> Vector3:
	return elevator.to_global(Vector3(HATCH.position.x, Elevator.SIZE.y + 0.1, HATCH.position.y))


func roof_spot() -> Vector3:
	return elevator.to_global(Vector3(-0.6, roof_y() + 0.05, 1.0))


func _sync_links() -> void:
	if is_instance_valid(pry):
		pry.set("enabled", stalled)
	if is_instance_valid(hatch_climb):
		hatch_climb.set("active", stalled and hatch.is_open)
		# Its ends are global: re-aim them wherever the car is now (it rides, and a
		# landing car rises RISE before it sticks).
		hatch_climb.set("a", hatch_rim())
		hatch_climb.set("b", roof_spot())


## Elevator.ride, on every machine, as it hands the crew over to this car: raise it
## first, so they land in it up off its sill.
func raise_for_arrival() -> void:
	if raised:
		return
	raised = true
	# Its doors are shut: the car's been on its way here.
	if elevator._tween:
		elevator._tween.kill()
	elevator.is_closing = false
	elevator.open_amount = 0.0
	var up := Vector3.UP * RISE
	elevator.global_position += up
	if is_instance_valid(_shell):
		_shell.global_position += up
	# Under the raised car: its underside and toe guard, down to the sill.
	var w := Elevator.SIZE.x
	var d := Elevator.SIZE.z
	Greybox.box(_shaft, Vector3(0, (RISE - 0.1) / 2.0, d / 2.0), Vector3(w + 0.2, RISE - 0.1, d + 0.1), Color(0.3, 0.31, 0.33), "CarUnderside")


## Elevator.ride, on every machine, once the crew is in this raised car: it sticks.
func stall_at_landing() -> void:
	var e := elevator
	stalled = true
	e.riding = true  # its buttons do nothing now, and the car never rides again
	if once:
		armed = false
		conditions.clear()
	e._set_car_light(0.35)
	if e.get_parent() is Node3D:
		Sfx.play(e, "lift_stall", Vector3(0, Elevator.SIZE.y, Elevator.SIZE.z / 2))
	hatch.enabled = not hatch.is_open
	door_release.enabled = true
	_sync_links()
	stalled_changed.emit(true)
	var how: String = await released_by
	stalled = false
	if how == "pry":
		e.open()
	hatch.enabled = false
	_sync_links()
	e._set_car_light(1.0)
	stalled_changed.emit(false)


## Every machine: the crew is out (the release, or the pry finishing).
func release(how: String) -> void:
	if not stalled:
		return
	released_by.emit(how)
	_released.emit()


## Elevator.ride, on every machine: the ride as far as it sticks, then wait.
func stall_ride(from: int, to: int, seconds: float) -> void:
	var e := elevator
	var at := lerpf(float(from), float(to), stop_at)
	if e.art and to != from:
		var count := e.create_tween()
		count.tween_method(func(f: float): e.art.call("set_floor", Elevator.label_of(roundi(f))), float(from), at, seconds * stop_at)
	await e.get_tree().create_timer(seconds * stop_at, false).timeout
	stalled = true
	if once:
		armed = false
		conditions.clear()
	e._set_car_light(0.35)
	if e.get_parent() is Node3D:
		Sfx.play(e, "lift_stall", Vector3(0, Elevator.SIZE.y, Elevator.SIZE.z / 2))
	hatch.enabled = not hatch.is_open
	door_release.enabled = true
	_sync_links()
	stalled_changed.emit(true)
	await _released
	_gather()
	stalled = false
	door_release.enabled = false
	hatch.enabled = false
	_sync_links()
	e._set_car_light(1.0)
	stalled_changed.emit(false)


## Everyone up in the shaft steps back into the car, so the ride carries them too.
func _gather() -> void:
	var e := elevator
	var i := 0
	for p in e._players():
		var l := e.to_local(p.global_position)
		var in_shaft := absf(l.x) < Elevator.SIZE.x / 2 + 0.3 and l.z > -0.3 and l.z < Elevator.SIZE.z + 0.2 and l.y > Elevator.SIZE.y - 0.2 and l.y < Elevator.SIZE.y + SHAFT_H + 2.0
		if in_shaft:
			p.global_position = e.to_global(Vector3(-0.6 + 0.4 * (i % 4), 0.1, 0.8 + 0.4 * (i / 4)))
			if p is CharacterBody3D:
				p.velocity = Vector3.ZERO
			i += 1


func _build(geo: Node3D) -> void:
	var e := elevator
	var w := Elevator.SIZE.x
	var h := Elevator.SIZE.y
	var d := Elevator.SIZE.z
	var roof := roof_y()
	var steel := Color(0.5, 0.52, 0.55)
	# The shaft's geometry is static: it goes in geo, placed like the car's shell.
	var shaft := Node3D.new()
	shaft.name = "StallShaft_" + e.floor_label
	geo.add_child(shaft)
	shaft.global_transform = e.global_transform
	# The car's solid ceiling makes way for one with a hatch hole in it.
	var shell: Node3D = null
	for n in geo.get_children():
		if String(n.name).contains("ElevatorShell") and (n as Node3D).global_transform.is_equal_approx(e.global_transform):
			shell = n
	for n in (shell.get_children() if shell else []):
		if n is StaticBody3D and n.position.is_equal_approx(Vector3(0, h + 0.05, d / 2)):
			n.queue_free()
	_hide_art_ceiling(h, d)
	var x0 := HATCH.position.x - HATCH.size.x / 2.0
	var x1 := HATCH.position.x + HATCH.size.x / 2.0
	var z0 := HATCH.position.y - HATCH.size.y / 2.0
	var z1 := HATCH.position.y + HATCH.size.y / 2.0
	var left := -w / 2.0 - 0.1
	var right := w / 2.0 + 0.1
	var back := d + 0.05
	_slab(shaft, Rect2(left, -0.05, x0 - left, back + 0.05), h, steel)  # beside the hatch, towards -x
	_slab(shaft, Rect2(x1, -0.05, right - x1, back + 0.05), h, steel)  # beside it, towards +x
	_slab(shaft, Rect2(x0, -0.05, x1 - x0, z0 + 0.05), h, steel)  # in front of it
	_slab(shaft, Rect2(x0, z1, x1 - x0, back - z1), h, steel)  # behind it
	# The shaft's walls, above the car.
	var wall_y := roof + SHAFT_H / 2.0
	Greybox.box(shaft, Vector3(left - 0.1, wall_y, d / 2), Vector3(0.2, SHAFT_H, d + 0.6), steel.darkened(0.4), "ShaftWallL")
	Greybox.box(shaft, Vector3(right + 0.1, wall_y, d / 2), Vector3(0.2, SHAFT_H, d + 0.6), steel.darkened(0.4), "ShaftWallR")
	Greybox.box(shaft, Vector3(0, wall_y, back + 0.15), Vector3(w + 0.6, SHAFT_H, 0.2), steel.darkened(0.4), "ShaftWallBack")
	# The landing above: its sill, its shut doors, the wall round them.
	var sill := roof + TO_LANDING
	Greybox.box(shaft, Vector3(0, sill - 0.05, -0.15), Vector3(w + 0.4, 0.1, 0.3), steel, "LandingSill")
	Greybox.box(shaft, Vector3(0, sill + Elevator.DOOR_H / 2.0, -0.25), Vector3(Elevator.DOORWAY, Elevator.DOOR_H, 0.06), steel.lightened(0.15), "LandingDoors")
	Greybox.box(shaft, Vector3(0, (roof + sill) / 2.0, -0.25), Vector3(w + 0.4, sill - roof, 0.2), steel.darkened(0.4), "ShaftFront")
	for sx in [-1.0, 1.0]:
		var side := (w + 0.4 - Elevator.DOORWAY) / 2.0
		Greybox.box(shaft, Vector3(sx * (Elevator.DOORWAY / 2.0 + side / 2.0), sill + (SHAFT_H - TO_LANDING) / 2.0, -0.25), Vector3(side, SHAFT_H - TO_LANDING, 0.2), steel.darkened(0.4))
	# The ladder up the left wall, near the front, to the landing.
	Traversal.climbable(shaft, Vector3(left, roof, 0.45), Vector3(left, sill + 0.6, 0.45), Vector3(1, 0, 0), 0.6)
	# The hatch: its lid is the piece. Pushed open, the lid swings up and away.
	hatch = ItemLock.make(e, "hatch", Vector3(HATCH.position.x, h + 0.05, HATCH.position.y), Vector3(HATCH.size.x, 0.1, HATCH.size.y), "",
		KitWords.say("hatch_open"), "")
	hatch.sound = "hatch_lid"
	hatch.kind = "lever"
	hatch.enabled = false
	_hatch_frame = Node3D.new()
	_hatch_frame.name = "Lid"
	hatch.add_child(_hatch_frame)
	KitPiece._box(_hatch_frame, Vector3.ZERO, Vector3(HATCH.size.x - 0.04, 0.04, HATCH.size.y - 0.04), steel.darkened(0.2))
	KitPiece._box(_hatch_frame, Vector3(0, -0.03, 0), Vector3(0.3, 0.02, 0.05), Color(0.1, 0.1, 0.1))  # its handle
	hatch.opened.connect(func(_peer):
		for c in hatch.get_children():
			if c is CollisionShape3D:
				c.disabled = true
		_hatch_frame.position = Vector3(HATCH.size.x / 2.0 + 0.1, 0.5, 0)
		_hatch_frame.rotation_degrees.z = 90
		_sync_links())
	# The landing door's release, on the shaft side of the doors, by the ladder.
	door_release = ItemLock.make(e, "door_release", Vector3(-Elevator.DOORWAY / 2.0 + 0.1, sill + 1.1, -0.18), Vector3(0.2, 0.3, 0.1), "",
		KitWords.say("door_release"), "")
	door_release.sound = "landing_release"
	door_release.enabled = false
	# A pull handle: it hangs from a pivot on its mounting plate, and pulling it swings
	# its foot out toward you (the shaft side), then it springs back.
	KitPiece._box(door_release, Vector3(0, 0.1, -0.03), Vector3(0.1, 0.06, 0.02), steel.darkened(0.2))
	release_handle = Node3D.new()
	release_handle.name = "Handle"
	release_handle.position = Vector3(0, 0.1, 0)
	door_release.add_child(release_handle)
	KitPiece._box(release_handle, Vector3(0, -0.11, 0), Vector3(0.05, 0.22, 0.04), Color(0.75, 0.6, 0.1))
	door_release.opened.connect(func(_peer):
		door_release.is_open = false  # it springs back: a later stall can use it again
		var pull := release_handle.create_tween()
		pull.tween_property(release_handle, "rotation_degrees:x", -PULL_DEG, 0.15)
		pull.tween_interval(0.35)
		pull.tween_property(release_handle, "rotation_degrees:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK)
		release("hatch"))


## A slab of the car's ceiling over `rect` (x, z), its top at the roof.
func _slab(parent: Node3D, rect: Rect2, h: float, color: Color) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var c := rect.get_center()
	Greybox.box(parent, Vector3(c.x, h + 0.05, c.y), Vector3(rect.size.x, 0.1, rect.size.y), color, "CarRoof")


## The art car's ceiling (one plate) gives way to the greybox one with the hatch;
## its light panel shrinks out of the hatch's way.
func _hide_art_ceiling(h: float, d: float) -> void:
	var art := elevator.art
	if art == null:
		return
	for n in art.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		if m.position.is_equal_approx(Vector3(0, h + 0.025, d / 2)):
			m.visible = false
		elif m.position.is_equal_approx(Vector3(0, h - 0.01, d / 2)):
			m.scale.x = 0.55
			m.position.x = -0.35


## At the landing: the car's roof with its hatch (it rises with the car), the shaft
## round the car and the bay beside it, the bay's ladder, and its access door with
## the release on the shaft side.
func _build_at_landing(geo: Node3D) -> void:
	var e := elevator
	var w := Elevator.SIZE.x
	var h := Elevator.SIZE.y
	var d := Elevator.SIZE.z
	var steel := Color(0.5, 0.52, 0.55)
	var dark := steel.darkened(0.4)
	for n in geo.get_children():
		if String(n.name).contains("ElevatorShell") and (n as Node3D).global_transform.is_equal_approx(e.global_transform):
			_shell = n
	# The roof: part of the car, so it goes up with its shell.
	var roof_parent: Node3D = _shell if _shell else e
	for n in (_shell.get_children() if _shell else []):
		if n is StaticBody3D and n.position.is_equal_approx(Vector3(0, h + 0.05, d / 2)):
			n.queue_free()
	_hide_art_ceiling(h, d)
	var x0 := HATCH.position.x - HATCH.size.x / 2.0
	var x1 := HATCH.position.x + HATCH.size.x / 2.0
	var z0 := HATCH.position.y - HATCH.size.y / 2.0
	var z1 := HATCH.position.y + HATCH.size.y / 2.0
	var left := -w / 2.0 - 0.1
	var right := w / 2.0 + 0.1
	var back := d + 0.05
	_slab(roof_parent, Rect2(left, -0.05, x0 - left, back + 0.05), h, steel)
	_slab(roof_parent, Rect2(x1, -0.05, right - x1, back + 0.05), h, steel)
	_slab(roof_parent, Rect2(x0, -0.05, x1 - x0, z0 + 0.05), h, steel)
	_slab(roof_parent, Rect2(x0, z1, x1 - x0, back - z1), h, steel)
	# The shaft, standing still: its walls round the car and the bay, sill to top.
	_shaft = Node3D.new()
	_shaft.name = "StallShaft_" + e.floor_label
	geo.add_child(_shaft)
	_shaft.global_transform = e.global_transform
	var top := RISE + roof_y() + HEADROOM
	var bay := bay_rect()
	var far := bay.position.x + bay.size.x if side > 0.0 else bay.position.x  # the bay's outer edge
	var near := -side * (w / 2.0 + 0.1)  # the car's other side
	Greybox.box(_shaft, Vector3(far + side * 0.1, top / 2.0, d / 2.0), Vector3(0.2, top, d + 0.6), dark, "ShaftWallBay")
	Greybox.box(_shaft, Vector3(near - side * 0.1, top / 2.0, d / 2.0), Vector3(0.2, top, d + 0.6), dark, "ShaftWallSide")
	var span := absf(far - near) + 0.4
	Greybox.box(_shaft, Vector3((far + near) / 2.0, top / 2.0, back + 0.15), Vector3(span, top, 0.2), dark, "ShaftWallBack")
	# The bay's front: the access door, and the frame round and above it.
	var mid := bay.position.x + BAY / 2.0
	var door_w := ACCESS_DOOR.x
	var post := (BAY - door_w) / 2.0
	for sx in [-1.0, 1.0]:
		Greybox.box(_shaft, Vector3(mid + sx * (door_w / 2.0 + post / 2.0), top / 2.0, -0.05), Vector3(post, top, 0.1), dark, "ShaftBayFrame")
	Greybox.box(_shaft, Vector3(mid, (ACCESS_DOOR.y + top) / 2.0, -0.05), Vector3(door_w, top - ACCESS_DOOR.y, 0.1), dark, "ShaftBayHeader")
	# The door: hinged on its edge away from the car, it swings out into the lobby.
	access_door = Node3D.new()
	access_door.name = "AccessDoor"
	access_door.position = Vector3(mid + side * door_w / 2.0, 0, -0.05)
	_shaft.add_child(access_door)
	Greybox.box(access_door, Vector3(-side * door_w / 2.0, ACCESS_DOOR.y / 2.0, 0), Vector3(door_w - 0.02, ACCESS_DOOR.y - 0.02, 0.06), steel.lightened(0.1), "AccessLeaf")
	# Its ladder: on the bay's outer wall, from the lobby floor to above the roof.
	Traversal.climbable(_shaft, Vector3(far, 0, 0.6), Vector3(far, RISE + roof_y() + 0.6, 0.6), Vector3(-side, 0, 0), 0.6)
	# The hatch: its lid is the piece, on the car (it rises with it).
	hatch = ItemLock.make(e, "hatch", Vector3(HATCH.position.x, h + 0.05, HATCH.position.y), Vector3(HATCH.size.x, 0.1, HATCH.size.y), "",
		KitWords.say("hatch_open"), "")
	hatch.sound = "hatch_lid"
	hatch.kind = "lever"
	hatch.enabled = false
	_hatch_frame = Node3D.new()
	_hatch_frame.name = "Lid"
	hatch.add_child(_hatch_frame)
	KitPiece._box(_hatch_frame, Vector3.ZERO, Vector3(HATCH.size.x - 0.04, 0.04, HATCH.size.y - 0.04), steel.darkened(0.2))
	KitPiece._box(_hatch_frame, Vector3(0, -0.03, 0), Vector3(0.3, 0.02, 0.05), Color(0.1, 0.1, 0.1))
	hatch.opened.connect(func(_peer):
		for c in hatch.get_children():
			if c is CollisionShape3D:
				c.disabled = true
		_hatch_frame.position = Vector3(HATCH.size.x / 2.0 + 0.1, 0.5, 0)
		_hatch_frame.rotation_degrees.z = 90
		_sync_links())
	# The release: on the shaft side, on the header just over the door (out of the
	# doorway's way), in reach from the bay's floor.
	door_release = ItemLock.make(_shaft, "door_release", Vector3(mid, ACCESS_DOOR.y + 0.12, 0.06), Vector3(0.2, 0.2, 0.1), "",
		KitWords.say("door_release"), "")
	door_release.sound = "landing_release"
	door_release.enabled = false
	KitPiece._box(door_release, Vector3(0, 0.1, -0.03), Vector3(0.1, 0.06, 0.02), steel.darkened(0.2))
	release_handle = Node3D.new()
	release_handle.name = "Handle"
	release_handle.position = Vector3(0, 0.1, 0)
	door_release.add_child(release_handle)
	KitPiece._box(release_handle, Vector3(0, -0.11, 0), Vector3(0.05, 0.22, 0.04), Color(0.75, 0.6, 0.1))
	door_release.opened.connect(func(_peer):
		door_release.is_open = false
		var pull := release_handle.create_tween()
		pull.tween_property(release_handle, "rotation_degrees:x", -PULL_DEG, 0.15)
		pull.tween_interval(0.35)
		pull.tween_property(release_handle, "rotation_degrees:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK)
		var swing := access_door.create_tween()
		swing.tween_property(access_door, "rotation_degrees:y", -side * 100.0, 0.6).set_trans(Tween.TRANS_SINE)
		Sfx.play(access_door, "door_creak", Vector3.ZERO)
		release("hatch"))
