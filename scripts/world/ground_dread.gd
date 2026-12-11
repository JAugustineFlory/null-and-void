class_name GroundDread
extends Node
## Two things the ground floor does by itself the first night (Augustine
## 2026-11-22: "WARDEN controls everything", "response to players' actions",
## "you're being watched"). Neither is ever explained, and each still looks like a
## building doing what buildings do.
##
##   The hall's lights. The hall is dark until someone from the crew is in it;
##   then each fitting comes on as they come within a section of it, so the lit
##   part runs a little ahead of them and stays on behind. Rourke doesn't set
##   them off.
##
##   The lift's counter. From the moment the crew step into the hall the floor
##   indicator over the lift counts down from the top of the building, a floor
##   for every few steps the crew take toward it: stop, and it stops. Nobody has
##   pressed anything. `arrive()` brings it the rest of the way to G.
##
## Co-op: both follow where the crew are (teammates' puppets too), so every
## machine works them out the same from what it already has; nothing is asked of
## the host. The `lights` table still rules the hall: with its row off, nothing
## here lights.

## Every machine: the hall fitting `index` (west to east) came on, at `at` (world).
signal hall_light_on(index: int, at: Vector3)
## Every machine: the lift's indicator now reads `label`.
signal lift_floor_changed(label: String)
## Every machine: it reads G, and stays there.
signal lift_arrived

## A fitting comes on once one of the crew, in the hall, is this near it (along the hall).
const AHEAD := 9.0
## The lift starts from here.
const TOP_FLOOR := 22
## The counter's walk: 22 with the crew at the hall's shutter, G with them this
## far into the lift hall (x, the floor's own space).
const COUNT_TO_X := GroundFloor.LIFT_HALL.position.x + 7.0
## It never drops faster than a floor in this long: every floor is shown.
const FLOOR_TIME := 0.12
## arrive(): the rest of the way down takes this long, however far that is.
const ARRIVE_TIME := 1.2

## The space the ground floor is built in (GroundFloor's coordinates).
var floor_space: Node3D
## The hall's fittings, west to east. (Each one's glowing panel follows its light:
## ArtDress.link_light_panels.)
var hall_lights: Array = []
## Which of them have come on.
var lit: Array[bool] = []
## The `lights` table's word on the hall.
var hall_on := true
## The lift, and what its indicator reads (TOP_FLOOR + 1: it hasn't started).
var elevator: Node
var lift_floor := TOP_FLOOR + 1
var arriving := false
var _floor_wait := 0.0


## Fit both to a level's ground floor: `space` is the node GroundFloor was built
## under, `hall` the hall's OmniLight3Ds (LevelBase.lights["hall"]), `lift` its Elevator.
static func fit(level: Node, space: Node3D, hall: Array, lift: Node) -> GroundDread:
	var d := GroundDread.new()
	d.name = "GroundDread"
	d.floor_space = space
	d.elevator = lift
	d.hall_lights = hall.duplicate()
	d.hall_lights.sort_custom(func(a, b): return a.position.x < b.position.x)
	for l in d.hall_lights:
		d.lit.append(false)
	level.add_child(d)
	d._show_hall()
	return d


## The `lights` table switched the hall (LevelBase's own handler has just run).
func hall_switched(is_on: bool) -> void:
	hall_on = is_on
	_show_hall()


## Every machine: the crew are all at the lift. It comes the rest of the way down,
## and this returns once it reads G.
func arrive() -> void:
	if arriving:
		return
	arriving = true
	var from := mini(lift_floor, TOP_FLOOR)
	if from > 0:
		var tw := create_tween()
		tw.tween_method(func(f: float): _set_floor(mini(lift_floor, ceili(f))), float(from), 0.0, ARRIVE_TIME)
		await tw.finished
	_set_floor(0)
	_direction(0)
	lift_arrived.emit()


func _physics_process(delta: float) -> void:
	_floor_wait = maxf(0.0, _floor_wait - delta)
	if floor_space == null or not is_instance_valid(floor_space):
		return
	var hall := GroundFloor.HALL
	var lifts := GroundFloor.LIFT_HALL
	var furthest := -INF
	for p in get_tree().get_nodes_in_group("player"):
		if not p is Node3D or p.get_viewport() != get_viewport():
			continue
		var at: Vector3 = floor_space.to_local(p.global_position)
		var spot := Vector2(at.x, at.z)
		if absf(at.y) > 2.5:
			continue
		if hall.has_point(spot):
			for i in hall_lights.size():
				if not lit[i] and absf(hall_lights[i].position.x - at.x) <= AHEAD:
					lit[i] = true
					_show_hall()
					hall_light_on.emit(i, hall_lights[i].global_position)
		if (hall.has_point(spot) and at.x > GroundFloor.SHUTTER_AT.x) or lifts.has_point(spot):
			furthest = maxf(furthest, at.x)
	if arriving or furthest == -INF:
		return
	var from := GroundFloor.SHUTTER_AT.x
	var left := clampf((COUNT_TO_X - furthest) / (COUNT_TO_X - from), 0.0, 1.0)
	var now := maxi(1, ceili(TOP_FLOOR * left))  # G is arrive()'s to show
	if now < lift_floor and _floor_wait == 0.0:
		_floor_wait = FLOOR_TIME
		_set_floor(mini(lift_floor - 1, TOP_FLOOR))
		_direction(-1)


func _show_hall() -> void:
	for i in hall_lights.size():
		if is_instance_valid(hall_lights[i]):
			hall_lights[i].visible = hall_on and lit[i]


func _set_floor(n: int) -> void:
	if n == lift_floor:
		return
	lift_floor = n
	var label := Elevator.label_of(n)
	var art = elevator.get("art") if elevator and is_instance_valid(elevator) else null
	if art:
		art.call("set_floor", label)
	lift_floor_changed.emit(label)


func _direction(dir: int) -> void:
	var art = elevator.get("art") if elevator and is_instance_valid(elevator) else null
	if art:
		art.call("set_direction", dir)
