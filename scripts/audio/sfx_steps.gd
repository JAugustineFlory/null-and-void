class_name SfxSteps
extends Node3D
## Footsteps and landings for a body: your own player, or a teammate's puppet on
## your machine. Worked out from how the body moves, which every machine sees the
## same way, so everyone hears the same steps in the same place.
##
## Loudness follows what the Shredder hears (Player._footsteps): sprinting is loud,
## walking is soft, crouching is barely there, banging along a duct is loud.
## The floor picks the sound: a body's "surface" meta (Sfx.mark_surface) if a
## level set one, otherwise a guess from its name, otherwise concrete.

## Player.WALK_SPEED, plus the margin Player._footsteps uses to call it a sprint.
const SPRINT_ABOVE := Player.WALK_SPEED + 0.5
## Between Player.CRAWL_SPEED and VENT_RUSH_SPEED: hurrying through a duct.
const VENT_RUSH_ABOVE := 2.1
const WALK_INTERVAL := 0.5
const SPRINT_INTERVAL := 0.33
## Falls slower than this land without a sound; faster than HARD land hard (Player.HARD_LANDING).
const LAND_SPEED := 2.5
const HARD_LANDING := 7.0
## Moving faster than this is a teleport or a respawn, not a step.
const TELEPORT_SPEED := 15.0
const CROUCH_DB := -18.0
## Crawling a duct: quieter than walking, but the metal carries.
const CRAWL_VENT_DB := -10.0
const WALK_DB := -6.0
const SPRINT_DB := 0.0

## Collider names that say what a floor is made of, checked in order.
const NAMED_SURFACES := [
	["vent", "vent"], ["grate", "metal"], ["gantry", "metal"], ["catwalk", "metal"],
	["carpet", "carpet"], ["rug", "carpet"],
	["desk", "wood"], ["table", "wood"], ["counter", "wood"], ["crate", "wood"],
	["shelf", "wood"], ["bench", "wood"],
]

var body: Node3D
## What played, newest last (tests): {"kind", "db"}. The last few only.
var heard: Array = []
var _last := Vector3.ZERO
var _step_t := 0.0
var _fall := 0.0
var _was_on_floor := true
var _move := ""
## How far above the feet the chest is: what comes up through a hatch's rim first.
const CHEST := 1.0
## Climbing: last frame's rise, how long it's been a climb, and how far since a rung.
var _vy := 0.0
var _climbing := 0.0
var _climbed := 0.0


## Steps for `b`, on every machine that has it, and its fight sounds (SfxCombat).
static func attach(b: Node3D) -> SfxSteps:
	var s := SfxSteps.new()
	s.name = "Steps"
	s.body = b
	b.add_child(s)
	SfxCombat.attach(b)
	return s


func _ready() -> void:
	_last = body.global_position


func _physics_process(delta: float) -> void:
	if delta <= 0.0 or not is_instance_valid(body):
		return
	var pos := body.global_position
	var was := _last
	var v := (pos - _last) / delta
	_last = pos
	var flat := Vector2(v.x, v.z).length()
	if flat > TELEPORT_SPEED:
		_fall = 0.0
		return
	var floor_hit := _floor()
	var on_floor := not floor_hit.is_empty()
	_moves()
	_climb(delta, v, flat, on_floor)
	_hatch(was, pos)
	if not on_floor:
		_fall = maxf(_fall, -v.y)
		_step_t = 0.0
	elif not _was_on_floor:
		if _fall > LAND_SPEED and _upright():
			var hard := _fall > HARD_LANDING
			var into_duct := surface_of(floor_hit.collider) == "vent"  # the sheet metal booms
			_play("duct_land" if into_duct else "land_hard" if hard else "land", 0.0 if hard else lerpf(-8.0, 0.0, inverse_lerp(LAND_SPEED, HARD_LANDING, _fall)))
		_fall = 0.0
		_step_t = 0.0
	_was_on_floor = on_floor
	if not on_floor or flat < 0.5 or not _walking():
		_step_t = 0.0
		return
	var surface := surface_of(floor_hit.collider)
	var sprinting := flat > (VENT_RUSH_ABOVE if surface == "vent" else SPRINT_ABOVE)
	_step_t += delta
	if _step_t < (SPRINT_INTERVAL if sprinting else WALK_INTERVAL):
		return
	_step_t = 0.0
	var db := SPRINT_DB if sprinting else WALK_DB
	if _crouched():
		if surface == "vent":
			# On hands and knees in a duct the sheet metal booms under each knee;
			# scrambling, loudly.
			_play("duct_crawl", SPRINT_DB if sprinting else CRAWL_VENT_DB)
			return
		db = CROUCH_DB
	_play("step_" + surface, db)


## What a floor is made of: "concrete", "carpet", "wood", "metal" or "vent".
static func surface_of(collider: Object) -> String:
	if collider == null:
		return "concrete"
	if collider.has_meta("surface"):
		return collider.get_meta("surface")
	var n := String(collider.name).to_lower() if collider is Node else ""
	for pair in NAMED_SURFACES:
		if n.contains(pair[0]):
			return pair[1]
	return "concrete"


func _play(kind: String, db: float) -> void:
	heard.append({"kind": kind, "db": db})
	if heard.size() > 16:
		heard.pop_front()
	Sfx.play(body.get_parent(), kind, body.position, db)


## The floor right under the body, or {} when it's in the air.
func _floor() -> Dictionary:
	var from := body.global_position + Vector3.UP * 0.3
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.45)
	if body is CollisionObject3D:
		q.exclude = [body.get_rid()]
	return body.get_world_3d().direct_space_state.intersect_ray(q)


## Your own player says what it's doing; a teammate's puppet only how it sits.
func _walking() -> bool:
	if body.has_method("move_name"):
		return body.move_name() == "walk" and body.get("rider") == null
	return body.get("sitting") == 0 and not body.get("downed") and body.get("at_terminal") == null


func _upright() -> bool:
	return not body.has_method("move_name") or body.move_name() in ["walk", "slide"]


func _crouched() -> bool:
	return body.get("crouching") == true or body.get("crawling") == true


## Off the floor, going steadily up or down at a climber's pace (falling speeds up;
## climbing doesn't): a rung every RUNG metres, or the cable creaking if it's a
## tied-off cable. Worked out from how the body moves, so a teammate's climb is heard too.
func _climb(delta: float, v: Vector3, flat: float, on_floor: bool) -> void:
	var steady := absf(v.y - _vy) / delta < 4.0
	_vy = v.y
	if on_floor or flat > 0.8 or absf(v.y) < 0.3 or absf(v.y) > SfxKit.CLIMB_SPEED or not steady:
		_climbing = 0.0
		_climbed = 0.0
		return
	_climbing += delta
	if _climbing < 0.2:
		return
	_climbed += absf(v.y) * delta
	if _climbed >= SfxKit.RUNG:
		_climbed = 0.0
		_play(SfxKit.climb_sound(body.get_tree(), body.global_position), -8.0)


## Hauled up through a hatch (a ceiling vent, a floor vent from the duct below, a
## lift car's roof): as the chest comes up past its rim, hands bang onto the sheet
## metal and the body scrapes over. From how the body moves, so a teammate's is heard.
func _hatch(was: Vector3, pos: Vector3) -> void:
	if pos.y <= was.y:
		return
	for m in body.get_tree().get_nodes_in_group("movement_volume"):
		var v := m as MovementVolume
		if v == null or v.kind != MovementVolume.Kind.HATCH or not v.active:
			continue
		var rim := v.a.y
		if was.y + CHEST <= rim and pos.y + CHEST > rim and v.has_point(Vector3(pos.x, rim - 0.1, pos.z)):
			_play("hatch_haul", -2.0)
			return


## Your own player's vaults, mantles and ledge grabs, as they start.
func _moves() -> void:
	if not body.has_method("move_name"):
		return
	var m: String = body.move_name()
	if m == _move:
		return
	match m:
		"vault", "mantle":
			_play("vault", -4.0)
		"hang", "ledge":
			_play("ledge_grab", -4.0)
	_move = m
