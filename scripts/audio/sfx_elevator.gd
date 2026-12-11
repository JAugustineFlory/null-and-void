class_name SfxElevator
extends Node
## An elevator's sounds. Its doors follow Elevator.moved, which plays on every
## machine: the bell and the door motor as they part, the motor as they close, a
## clunk as the leaves meet. The ride follows what the car is doing (riding, which
## every machine plays out together): the brake letting go, the hoist humming
## through the shaft with the cables groaning now and then, and the brake catching
## at the floor.

## Cable groans while riding: one every this many seconds, give or take.
const CREAK_EVERY := Vector2(0.9, 2.0)
## Each door phase's sounds (Elevator.moved), in the doorway.
const DOORS := {&"part": ["lift_ding", "door_motor"], &"close": ["door_motor"], &"shut": ["clunk"]}
const DOORWAY := Vector3(0, 1.2, 0.1)

var lift: Elevator
## The ride's loop, while it rides.
var ride_loop: AudioStreamPlayer3D
var _riding := false
var _creak_in := 0.0


static func attach(e: Elevator) -> SfxElevator:
	var s := SfxElevator.new()
	s.name = "Sounds"
	s.lift = e
	e.add_child(s)
	e.moved.connect(s._on_moved)
	return s


func _ready() -> void:
	_riding = lift.riding


func _on_moved(phase: StringName) -> void:
	for kind in DOORS.get(phase, []):
		_play(kind, DOORWAY)


func _process(delta: float) -> void:
	if not is_instance_valid(lift):
		return
	var inside := Vector3(0, 1.4, Elevator.SIZE.z / 2)
	if lift.riding and not _riding:
		_play("lift_thunk", inside)  # the brake lets go
		ride_loop = Sfx.loop(lift, "lift_ride", inside)
		_creak_in = randf_range(CREAK_EVERY.x, CREAK_EVERY.y) * 0.5
	elif _riding and not lift.riding:
		_play("lift_thunk", inside)  # and catches, at the floor
		if is_instance_valid(ride_loop):
			ride_loop.queue_free()
		ride_loop = null
	_riding = lift.riding
	# Stuck between floors (ElevatorStall): the hoist has died, but the car still
	# hangs on its cables, and they still groan.
	var stuck: bool = lift.stall != null and lift.stall.get("stalled") == true
	if is_instance_valid(ride_loop):
		ride_loop.stream_paused = stuck
	if _riding:
		_creak_in -= delta
		if _creak_in <= 0.0:
			_creak_in = randf_range(CREAK_EVERY.x, CREAK_EVERY.y)
			_play("cable_creak", inside + Vector3(randf_range(-1, 1), 1.0, 0))


func _play(kind: String, local: Vector3) -> void:
	Sfx.play(lift, kind, local)
