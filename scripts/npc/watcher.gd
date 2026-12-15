class_name Watcher
extends CharacterBody3D
## The Watcher (Level 2). A tall, faceless figure that moves only when nobody is
## looking at it: no player has it on screen with a clear line of sight, and no
## working camera covers the spot it stands on. Seen, it freezes mid-step.
## Unseen, it walks toward the nearest player, and if it reaches one, they go down.
##
## Counterplay (plan/environment-play-e7.md): a flashlight strobe in its face keeps
## it frozen for a few seconds after everyone looks away. A fire extinguisher's
## cloud blocks your view of it, so it moves. Any shut door between you holds it.
## Hiding: from a locker you can see out (staring keeps it frozen); under a desk or
## in a cabinet you can't, and if it was coming for you, it comes to the spot.
##
## Stasis (floor 22, Augustine 2026-12-14, plan/floor-22/watcher.md; a level opts
## in with `stasis_rule`): being watched doesn't hold it for ever. Each player who
## starts watching adds STASIS_PER_PLAYER seconds (once per freeze); each watcher who
## looks away takes that much off. At zero it breaks out over BREAKOUT_TIME in short,
## jerky bursts, then moves fluidly, watched or not, until someone adds time again. A
## holder (a working camera) holds it too, but restarts every HOLDER_CYCLE seconds and
## lets it lurch for HOLDER_GAP: it creeps, and can slip out of the camera's view.
##
## Hunting (floor 22, `hunts`, plan/floor-22/watcher.md section 4): it doesn't know
## where you are. It hears, like the Shredder (hear(): sprints, landings, glass, a
## thrown thing), and walks to the last sound at HEARD_SPEED, then stands and listens.
## With nothing heard it drifts toward the nearest crew member who isn't hidden, a few
## metres of the way at a time, at SEARCH_SPEED: always coming, never quite sure. Within
## SIGHT_RANGE with nothing between, it comes straight for you.

signal caught(player: Node)
## Fired the first time it moves after being seen, so levels can warn players.
signal started_moving
## Every machine (`stasis_rule`): a lurch while it breaks out, or as a camera restarts.
## `strength` runs from 1.0 (the first, heaviest) to 0.0 (the last before it's fluid).
## SfxMonster plays its crack from this.
signal burst(strength: float)

const SPEED := 1.7
## Floor 22 (Augustine 2026-12-14, call b): slow. Searching or drifting toward the
## crew, and heading for a sound it heard.
const SEARCH_SPEED := 0.5
const HEARD_SPEED := 0.8
const CATCH_RANGE := 1.15
const HEIGHT := 2.35
## What it collides with: shorter than it looks, so it fits under an open door
## (it stoops). At full height an opened office door stopped it dead.
const BODY_HEIGHT := 2.1
const CATCH_COOLDOWN := 3.0
## How far off-center a co-op player on another machine can still see it.
const PUPPET_VIEW_HALF_ANGLE := 50.0
## Counterplay: a strobe keeps it frozen this long after everyone looks away.
const STROBE_FREEZE := 3.0
## Stasis (`stasis_rule`): what each watching player adds, and takes off by looking away.
const STASIS_PER_PLAYER := 15.0
## From the timer running out to full, fluid speed: short bursts, each longer and faster.
const BREAKOUT_TIME := 5.0
## One burst and the stop after it, at the start of a breakout.
const BURST_CYCLE := 0.5
## A holder (camera) restarts its hold this often, and is off this long while it does.
const HOLDER_CYCLE := 15.0
const HOLDER_GAP := 0.5
## `stasis_rule`: a hiding place's door shutting is heard this close (Shredder.HIDE_HEARD).
const HIDE_HEARD := 3.0
## Hunting (`hunts`): a sound of loudness 1.0 carries HEAR_RANGE m, as the Shredder's.
const HEAR_RANGE := 16.0
## A body moving faster than a walk is sprinting: this loud (see Shredder).
const SPRINT_LOUDNESS := 0.5
const TELEPORT_SPEED := 10.0
## At a sound it heard, it stands and listens this long.
const LISTEN_TIME := 6.0
## How far along its way to the nearest crew member it drifts before it picks again,
## and the longest it keeps one pick.
const DRIFT_STEP := 6.0
const DRIFT_EVERY := 15.0
## Closer than this, with nothing between, it knows where you are.
const SIGHT_RANGE := 8.0

## Off until the level lets it loose.
var active := false
## Extra "something is watching it" checks, e.g. live cameras: Callable(watcher) -> bool.
var holders: Array[Callable] = []
## Colliders players can see through, like window glass.
var see_through: Array[RID] = []
var seen := true
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var _agent: NavigationAgent3D
var _body: Node3D
var _arms: Array[Node3D] = []
var _cooldown := 0.0
var _was_moving := false
## Strobed: frozen while anyone looks, then for _freeze more seconds.
var _strobed := false
var _freeze := 0.0
## A hiding place the one it was coming for got into: it goes there (host).
var _search: Node3D
## Stasis (host): on for floor 22. Off, it's held for as long as anything watches it.
var stasis_rule := false
## Floor 22: it hears and drifts instead of knowing where everyone is (see the header).
var hunts := false
## Hunting (host): the last sound it's going to, or Vector3.INF.
var heard_at := Vector3.INF
var _listen := 0.0
var _drift_at := Vector3.INF
var _drift_left := 0.0
var _speed_now := 0.0
var _last_pos := {}
## How fast it walks when it's fluid (a level slows it: floor 22 uses HEARD_SPEED
## while it hunts, SEARCH_SPEED while it searches or drifts).
var speed := SPEED
## Seconds of stasis left. Counts down while it's frozen, watched or not.
var stasis := 0.0
## Seconds of breaking out left (0: free and fluid, or frozen).
var breakout := 0.0
var _frozen := false
## Players watching it right now, and those whose time is already in this freeze.
var _watching := {}
var _spent := {}
## A holder's hold: how long it has held, and the gap it's in (seconds left).
var _held_for := 0.0
var _gap := 0.0
var _t := 0.0
## A holder has it this frame (outside a restart's gap).
var _hold_now := false
## Between two bursts of a breakout: stopped, but not held.
var _paused := false
## Lurches so far and the last one's strength: set on the host, mirrored to clients,
## and every machine fires `burst` when the count moves on.
var burst_n := 0
var burst_strength := 0.0
var _burst_seen := 0


func _ready() -> void:
	SfxMonster.attach(self)  # its voice and footfalls, heard on every machine
	add_to_group("npc")
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = BODY_HEIGHT
	shape.shape = cap
	shape.position.y = BODY_HEIGHT / 2
	add_child(shape)

	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var skin := Color(0.78, 0.76, 0.72)
	_part(CapsuleMesh.new(), Vector3(0, 1.45, 0), skin, Vector3(0.42, 0.55, 0.3))  # torso
	for side in [-1, 1]:
		_part(CapsuleMesh.new(), Vector3(side * 0.1, 0.5, 0), skin, Vector3(0.14, 0.52, 0.14))  # legs
	_part(SphereMesh.new(), Vector3(0, 2.12, -0.02), skin, Vector3(0.26, 0.36, 0.26))
	for side in [-1, 1]:
		var pivot := Node3D.new()
		pivot.name = "ArmL" if side < 0 else "ArmR"
		pivot.position = Vector3(side * 0.24, 1.78, 0)
		_body.add_child(pivot)
		var arm := MeshInstance3D.new()
		var bm := Greybox.box_mesh(Vector3(0.08, 1.15, 0.08))
		arm.mesh = bm
		arm.position = Vector3(0, -0.58, 0)
		arm.material_override = Greybox.mat(skin, 0.0, 0.7)
		pivot.add_child(arm)
		_arms.append(pivot)

	_agent = NavigationAgent3D.new()
	# The baked path floats about half a meter over the floor, so a point counts as
	# reached a little further out than that. At 0.5 it never did, and it stalled.
	_agent.path_desired_distance = 0.8
	_agent.target_desired_distance = 0.8
	_agent.radius = 0.35
	_agent.height = BODY_HEIGHT
	add_child(_agent)


func _part(mesh: PrimitiveMesh, pos: Vector3, color: Color, scale_v: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale_v
	mi.material_override = Greybox.mat(color, 0.0, 0.7)
	_body.add_child(mi)


## Co-op: what clients mirror from the host, which runs it. Its pose changes
## while nobody looks, so the arms and body go too.
func sync_properties() -> Array:
	return [".:position", ".:rotation", ".:seen", ".:burst_n", ".:burst_strength", "Body:rotation", "Body/ArmL:rotation", "Body/ArmR:rotation"]


func _process(_delta: float) -> void:
	if burst_n != _burst_seen:
		_burst_seen = burst_n
		burst.emit(burst_strength)


## Hunting: forget what it heard and where it was drifting, and stand still for `wait`
## seconds (the crew coming to after a wipe shouldn't wake in its arms).
func rest(wait: float) -> void:
	heard_at = Vector3.INF
	_listen = 0.0
	_drift_at = Vector3.INF
	_cooldown = wait


## Put it somewhere, standing still, facing a point.
func place(at: Vector3, look: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	_face(look)


## Move somewhere while nobody is looking, in a new pose: the next time
## someone looks, it's standing somewhere else, a little differently.
func step_to(at: Vector3, look: Vector3) -> void:
	place(at, look)
	_new_pose()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	_cooldown = max(0.0, _cooldown - delta)
	_t += delta
	var pace := 1.0
	if stasis_rule:
		pace = _stasis_step(delta)
		seen = _frozen or _hold_now
	else:
		seen = is_watched()
	if _strobed:
		_freeze = STROBE_FREEZE if seen else _freeze - delta
		_strobed = _freeze > 0.0
		seen = true  # still dazzled
		if not _strobed and stasis_rule and not _frozen:
			breakout = BREAKOUT_TIME  # the strobe wears off: it breaks out, as from stasis
			pace = _burst_pace()
	var target := nearest_player()
	if is_instance_valid(_search) and Counterplay.hiding_in(_search) == null:
		_search = null  # they got out
	_speed_now = speed
	var goal := Vector3.INF
	if is_instance_valid(_search):
		goal = _search.global_position
	elif hunts:
		if active and multiplayer.is_server():
			_listen_to_bodies(delta)
		goal = _hunt_goal(target, delta) if active else Vector3.INF
	elif target:
		goal = target.global_position
	var has_goal := goal != Vector3.INF
	if not active or seen or not has_goal or _cooldown > 0.0 or pace <= 0.0:
		velocity.x = 0
		velocity.z = 0
		# Between two bursts of a breakout it's still on the move, just stuttering.
		_paused = active and not seen and pace <= 0.0 and has_goal and _cooldown <= 0.0
		if not _paused:
			_was_moving = false
		move_and_slide()
		return
	var lurch := stasis_rule and pace < 1.0 and (_paused or not _was_moving)
	if not _was_moving:
		_was_moving = true
		_new_pose()
		started_moving.emit()
	elif _paused:
		_new_pose()  # each burst, a little differently: breaking out of a shell
	_paused = false
	if lurch:
		burst_strength = breakout / BREAKOUT_TIME if breakout > 0.0 else 1.0
		burst_n += 1
	_face(goal)
	if is_instance_valid(_search):
		if _flat_to(_search) < CATCH_RANGE + 0.5:
			_take_from(_search)
			return
	elif target and global_position.distance_to(target.global_position) < CATCH_RANGE and _can_reach(target):
		_cooldown = CATCH_COOLDOWN
		velocity = Vector3.ZERO
		caught.emit(target)
		return
	_agent.target_position = goal
	var next := _agent.get_next_path_position()
	var dir := next - global_position
	dir.y = 0
	if dir.length() < 0.05:
		dir = goal - global_position
		dir.y = 0
	dir = dir.normalized()
	velocity.x = dir.x * _speed_now * pace
	velocity.z = dir.z * _speed_now * pace
	move_and_slide()


## Hunting (host): a sound at `at` (world space), `loudness` in HEAR_RANGE units. It
## walks there next, whatever it was doing. Asleep, it hears nothing.
func hear(at: Vector3, loudness: float) -> bool:
	if not hunts or not active or global_position.distance_to(at) > loudness * HEAR_RANGE:
		return false
	heard_at = at
	_listen = 0.0
	_drift_at = Vector3.INF
	return true


## Hunting, one frame: where it's going (Vector3.INF: it stands and listens), and how
## fast (_speed_now). Someone in sight first, then the last sound, then a drift.
func _hunt_goal(target: Node3D, delta: float) -> Vector3:
	if target and global_position.distance_to(target.global_position) < SIGHT_RANGE and _can_reach(target):
		heard_at = Vector3.INF
		_listen = 0.0
		_speed_now = HEARD_SPEED
		return target.global_position
	if heard_at != Vector3.INF:
		if _flat_dist(heard_at) < _agent.target_desired_distance + 0.2:
			heard_at = Vector3.INF
			_listen = LISTEN_TIME
		else:
			_speed_now = HEARD_SPEED
			return heard_at
	if _listen > 0.0:
		_listen -= delta
		return Vector3.INF
	if target == null:
		return Vector3.INF
	_drift_left -= delta
	if _drift_at == Vector3.INF or _drift_left <= 0.0 or _flat_dist(_drift_at) < _agent.target_desired_distance + 0.2:
		_drift_at = _drift_point(target.global_position)
		_drift_left = DRIFT_EVERY
	_speed_now = SEARCH_SPEED
	return _drift_at


## DRIFT_STEP metres along its way to `toward` (or there, if that's closer).
func _drift_point(toward: Vector3) -> Vector3:
	var path := NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, toward, true)
	if path.size() < 2:
		return toward
	var left := DRIFT_STEP
	for i in range(1, path.size()):
		var leg := path[i] - path[i - 1]
		if leg.length() >= left:
			return path[i - 1] + leg.normalized() * left
		left -= leg.length()
	return path[path.size() - 1]


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## Host: every body's speed says how loud it is (puppets have no footsteps of their own),
## the Shredder's way. A hidden or downed body makes no sound.
func _listen_to_bodies(delta: float) -> void:
	var seen_now := {}
	for p in _players():
		seen_now[p] = true
		var now: Vector3 = p.global_position
		if _last_pos.has(p) and Counterplay.hidden_in(p) == null and not CrewVitals.is_down(p):
			var moved: Vector3 = now - _last_pos[p]
			moved.y = 0.0
			var v := moved.length() / maxf(delta, 0.001)
			if v > Player.WALK_SPEED + 0.5 and v < TELEPORT_SPEED:
				hear(now, SPRINT_LOUDNESS * Player.loudness_of(p))
		_last_pos[p] = now
	for p in _last_pos.keys():
		if not seen_now.has(p):
			_last_pos.erase(p)


## Stasis, one frame (host): who's watching now, the timer, the holders' restarts and
## the breakout. Returns how fast it may move this frame, 0 (held) to 1 (fluid).
func _stasis_step(delta: float) -> float:
	var now := {}
	for p in _players():
		if player_sees(p):
			now[p.get_instance_id()] = true
	for id in now:
		if not _watching.has(id) and not _spent.has(id):
			_spent[id] = true
			stasis += STASIS_PER_PLAYER
			_enter_stasis()
	for id in _watching:
		if not now.has(id):
			stasis = maxf(0.0, stasis - STASIS_PER_PLAYER)
	_watching = now
	if _frozen:
		stasis = maxf(0.0, stasis - delta)
		if stasis <= 0.0:
			_frozen = false
			breakout = BREAKOUT_TIME
	elif breakout > 0.0:
		breakout = maxf(0.0, breakout - delta)
		if breakout <= 0.0:
			_spent.clear()  # fully out: everyone can hold it again
	var pace := 0.0 if _frozen else _burst_pace()
	# A holder (a working camera) holds it on its own, but restarts every
	# HOLDER_CYCLE s, and for HOLDER_GAP it starts to break out: a lurch.
	var held := false
	for h in holders:
		if h.call(self):
			held = true
			break
	_hold_now = false
	if not held:
		_held_for = 0.0
		_gap = 0.0
		return pace
	if _gap > 0.0:
		_gap = maxf(0.0, _gap - delta)
		return 0.0 if _frozen else BURST_MIN
	_held_for += delta
	if _held_for >= HOLDER_CYCLE:
		_held_for = 0.0
		_gap = HOLDER_GAP
	_hold_now = true
	return 0.0


## The slowest a burst goes: the first lurch out of stasis, and a camera's restart.
const BURST_MIN := 0.3


## While it breaks out: bursts that grow longer and faster until it's fluid (1.0).
func _burst_pace() -> float:
	if breakout <= 0.0:
		return 1.0
	var u := 1.0 - breakout / BREAKOUT_TIME  # 0 just out of stasis, 1 fluid
	var on := 0.3 + 0.7 * u  # of each cycle it moves for this much
	if fmod(_t, BURST_CYCLE) / BURST_CYCLE > on:
		return 0.0
	return lerpf(BURST_MIN, 1.0, u)


## Into stasis (or back in): it stops where it is.
func _enter_stasis() -> void:
	_frozen = true
	breakout = 0.0


## Counterplay (host): `how` is "extinguisher", "strobe" or "thrown". Only the
## strobe does anything (the cloud works against you: see player_sees).
func counter(how: String, _from: Vector3) -> void:
	if how == "strobe":
		_strobed = true
		_freeze = STROBE_FREEZE


## Counterplay (host): someone got into hiding. It cares if it was coming for them.
## With `stasis_rule` (floor 22) it hears it instead, like the Shredder: only a hide
## within HIDE_HEARD gives you away, so hiding works while it's still coming.
func counter_saw(body: Node3D) -> bool:
	if stasis_rule:
		return active and global_position.distance_to(body.global_position) < HIDE_HEARD
	return active and body == nearest_player(true)


## Counterplay (host): the one it was coming for is hiding there: it goes there.
func counter_search(spot: Node3D) -> void:
	if spot:
		_search = spot


## At the spot: it pulls them out, and has them.
func _take_from(spot: Node3D) -> void:
	_search = null
	var p := Counterplay.hiding_in(spot)
	var c := Counterplay.of(self)
	if p == null or c == null or not c.pull_out(spot):
		return
	_cooldown = CATCH_COOLDOWN
	velocity = Vector3.ZERO
	caught.emit(p)


func _flat_to(n: Node3D) -> float:
	return Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()


func is_watched() -> bool:
	for p in _players():
		if player_sees(p):
			return true
	for h in holders:
		if h.call(self):
			return true
	return false


## True if this player has the Watcher on screen with nothing in the way.
## A player busy at a terminal is looking at the screen, not at the room.
## Co-op players on other machines have no camera here, only a head: they see
## what's inside a cone about as wide as the screen.
func player_sees(p: Node) -> bool:
	if p.get("input_locked"):
		return false
	var spot := Counterplay.hidden_in(p)
	if spot and not spot.get("see_out"):
		return false  # under a desk or in a cabinet: you can't see out
	var cam: Camera3D = p.get("camera")
	var head: Node3D = p.get("_head")
	if cam == null and head == null:
		return false
	var eye: Node3D = cam if cam else head
	if not eye.is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [p.get_rid()]
	exclude.append_array(see_through)
	for h in [0.4, 1.3, 2.1]:
		var pt: Vector3 = global_position + Vector3.UP * h
		if cam and not cam.is_position_in_frustum(pt):
			continue
		if not cam and (-eye.global_basis.z).angle_to(pt - eye.global_position) > deg_to_rad(PUPPET_VIEW_HALF_ANGLE):
			continue
		if SightCloud.blocks(self, eye.global_position, pt):
			continue  # an extinguisher's cloud in the way: it moves
		var q := PhysicsRayQueryParameters3D.create(eye.global_position, pt, 0xFFFFFFFF, exclude)
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.collider == self:
			return true
	return false


## Whoever's closest and still on their feet: it leaves the ones it put down, and
## anyone hiding (`with_hidden` counts them: who was it coming for?).
func nearest_player(with_hidden := false) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for p in _players():
		if CrewVitals.is_down(p) or (not with_hidden and Counterplay.hidden_in(p) != null):
			continue
		var d := global_position.distance_to(p.global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Nothing solid between it and them: a locked door or a pane of glass keeps them safe.
func _can_reach(p: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.3, p.global_position + Vector3.UP * 1.0, 0xFFFFFFFF, [get_rid(), p.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Players in this world (tests run several co-op worlds in one process).
func _players() -> Array:
	return get_tree().get_nodes_in_group("player").filter(func(p): return p.get_viewport() == get_viewport())


func _face(point: Vector3) -> void:
	var flat := Vector3(point.x, global_position.y, point.z)
	if flat.distance_to(global_position) > 0.05:
		look_at(flat, Vector3.UP)


## Every time you look back, it is standing a little differently.
func _new_pose() -> void:
	for i in _arms.size():
		_arms[i].rotation = Vector3(randf_range(-1.2, 0.2), 0, randf_range(-0.3, 0.3) * (1 if i == 0 else -1))
	_body.rotation.z = randf_range(-0.12, 0.12)
	_body.rotation.x = randf_range(-0.05, 0.18)
