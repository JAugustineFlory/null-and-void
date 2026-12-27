class_name WayInPanel
extends KitPiece
## Floor 10's way in (passages v3, approved 2026-12-26): the stair door onto 10 is
## locked from the stairs, so the crew come in through a passage panel in the
## landing's side wall, the first panel they see. It's screwed shut: a screwdriver
## held in hand takes the screws out (W1). Then it sticks, and everyone pulls: each
## player on the landing who holds E facing it is pulling (the ones behind pull on
## the ones in front, Combat 2026-12-26), and once the whole living crew is pulling
## for PULL_TIME it gives and swings open into the passage behind (W2, W3, "Pull!").
## A crew of one pulls it alone. Co-op: the host decides; each machine says
## whether its own player is pulling, and every machine plays out what the host
## decides. Built with make(); the level wires `gave`.

## Every machine: the screws are out (player `peer_id` took them).
signal unscrewed(peer_id: int)
## Every machine: who's pulling changed.
signal changed
## Every machine: it gave.
signal gave

const SCREWDRIVER := "screwdriver"
## Augustine approved these (2026-12-26, plan/approvals/floor-10-way-in-words-draft.md):
## W1, W2, W3; and E9's "Pull!" (2026-11-22).
const UNSCREW := "Unscrew the panel"
const HOLD := "Hold [E] to pull the panel"
const MORE := "It won't give. Everyone grab hold."
const PULLING := PryDoors.PRYING
## The whole crew pulling this long, and it gives (it creaks the while: Sound's
## panel strain is 3 s).
const PULL_TIME := 3.0
## Facing it: the flat look direction within this of the way to it (cos 60°).
const FACING := 0.5
const COLOR := Color(0.36, 0.39, 0.36)
const HOLD_COLOR := Color(0.12, 0.12, 0.12)

var screwed := true
var opened := false
## Peer ids pulling now; the same on every machine.
var holders: Array = []
## The host says everyone's on it.
var able := false
## The panel's leaf, on `hinge`, which turns `swing` (radians) when it gives.
var leaf: AnimatableBody3D
var hinge: Node3D
var swing := PI / 2.0
var screws: Array = []
## Its sound as the screws come out.
var sound := "grille_unscrew"
## How long it takes to swing open.
const SWING_TIME := 0.7
## Where the pulling counts: a box in `area_space`'s space (the landing).
var area := AABB()
var area_space: Node3D
## Tests: bodies of their own to count as the crew (no co-op session). Each is
## keyed by its instance id, and the crew is exactly these.
var test_bodies: Array = []
## This machine's say on each of its own bodies: key -> pulling.
var _mine := {}
var _t := 0.0


## The panel in the gap at `center` (the gap's middle, on the floor), `size` (width,
## height, thickness), facing `out` (toward the people who pull it). Its hinge is on
## the `hinge_side` edge (+1: the right as you face it), and it swings `swing` degrees
## into the passage. In `parent`'s space; neither it nor the leaf is geo (they move).
static func make(level: Node3D, parent: Node3D, center: Vector3, size: Vector3, out: Vector3, hinge_side := 1) -> WayInPanel:
	out = Vector3(out.x, 0, out.z).normalized()
	var yaw := atan2(out.x, out.z)  # +z of the leaf points out
	var p := WayInPanel.new()
	p.name = "WayInPanel"
	p.kind = "lever"
	p.position = center + Vector3(0, size.y / 2.0, 0) + out * (size.z / 2.0 + 0.03)
	p.rotation.y = yaw
	p.collision_layer = VentGrille.AIM_LAYER  # the aim ray sees it, bodies don't bump it
	p.collision_mask = 0
	p._shape(Vector3(size.x - 0.1, size.y - 0.1, 0.04))
	parent.add_child(p)
	p.add_to_group("interactable")
	# The leaf turns on a hinge at one edge; it's the level's, not geo (it moves).
	var basis := Basis(Vector3.UP, parent.global_rotation.y + yaw)
	var leaf_at := parent.global_transform * (center + Vector3(0, size.y / 2.0, 0))
	var hinge := Node3D.new()
	hinge.name = "WayInHinge"
	level.add_child(hinge)
	hinge.global_transform = Transform3D(basis, leaf_at + basis.x * (hinge_side * size.x / 2.0))
	var d := AnimatableBody3D.new()
	d.name = "WayInLeaf"
	d.sync_to_physics = false
	d.position = Vector3(-hinge_side * size.x / 2.0, 0, 0)
	var mesh := MeshInstance3D.new()
	mesh.name = "WayInLeafFace"
	mesh.mesh = Greybox.box_mesh(size)
	mesh.material_override = Greybox.mat(COLOR, 0.0, 0.6)
	d.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	d.add_child(shape)
	hinge.add_child(d)
	# Six handholds, for six pairs of hands, and its four screws.
	for i in 6:
		var hx := (float(i % 3) - 1.0) * size.x * 0.3
		var hy := (0.95 if i < 3 else 1.55) - size.y / 2.0
		KitPiece._box(d, Vector3(hx, hy, size.z / 2.0 + 0.025), Vector3(0.16, 0.05, 0.05), HOLD_COLOR).name = "WayInHold%d" % i
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var s := KitPiece._box(d, Vector3(sx * (size.x / 2.0 - 0.07), sy * (size.y / 2.0 - 0.07), size.z / 2.0 + 0.005), Vector3(0.025, 0.025, 0.01), Color(0.7, 0.7, 0.66))
			s.name = "WayInScrew"
			p.screws.append(s)
	p.leaf = d
	p.hinge = hinge
	p.swing = -hinge_side * PI / 2.0  # the far edge goes away from `out`, into the passage
	return p


# --- Screws: an ItemLock's flow, by hand -------------------------------------------

func prompt_for(hand: Dictionary) -> String:
	return ""  # get_prompt says it all


func can_use(hand: Dictionary) -> bool:
	return enabled and screwed and str(hand.get("held", "")) == SCREWDRIVER


func get_prompt(player: Node) -> String:
	if not enabled or opened:
		return ""
	var hand := hand_of(player)
	if screwed:
		if can_use(hand):
			return "[E] " + UNSCREW
		if KitPiece.carries(hand, SCREWDRIVER):
			return VentGrille.TOOL_HINT % str(Inventory.ITEMS.get(SCREWDRIVER, {}).get("name", SCREWDRIVER)).to_lower()
		return ""  # nothing tells you what you can't do
	if holders.has(_key(player)):
		return PULLING if able else MORE
	return HOLD


func decide(peer: int, _hand: Dictionary) -> void:
	play("_unscrew", [peer])


## Every machine.
func _unscrew(peer: int) -> void:
	if not screwed:
		return
	screwed = false
	for s in screws:
		if is_instance_valid(s):
			s.visible = false
	_sound_for(peer, sound)
	unscrewed.emit(peer)
	changed.emit()


# --- The pull ------------------------------------------------------------------

## Who `body` is to the host: its peer id, or (a test's own bodies) its instance id.
func _key(body: Node) -> int:
	if not test_bodies.is_empty():
		return body.get_instance_id()
	var lvl := KitPiece.level_of(self)
	return lvl.players.id_of(body) if lvl and lvl.players else body.get_instance_id()


## The bodies this machine speaks for: its own player (and a test's).
func _my_bodies() -> Array:
	if not test_bodies.is_empty():
		return test_bodies.filter(func(b): return is_instance_valid(b))
	var lvl := KitPiece.level_of(self)
	return [lvl.player] if lvl and lvl.get("player") is Player else []


## On the landing, holding E, facing the panel, on their feet.
func pulling(body: Node) -> bool:
	if not (body is Player) or not body.is_inside_tree():
		return false
	var p := body as Player
	if not p.controls.use or p.downed or p.input_locked:
		return false
	if area_space and not area.has_point(area_space.global_transform.affine_inverse() * p.global_position):
		return false
	var to := global_position - p.global_position
	to.y = 0.0
	var look := -p.global_basis.z
	look.y = 0.0
	return to.length() > 0.01 and look.normalized().dot(to.normalized()) >= FACING


## How many have to pull: the living crew (Trigger.require_all's count).
func needed() -> int:
	if not test_bodies.is_empty():
		return test_bodies.filter(func(b): return is_instance_valid(b) and not b.downed).size()
	var crew := CrewVitals.of(self)
	if crew and crew.players:
		return maxi(1, crew.present_ids().size())
	return 1


func _physics_process(delta: float) -> void:
	if opened or screwed or not enabled:
		return
	for b in _my_bodies():
		var on := pulling(b)
		var k := _key(b)
		if on != _mine.get(k, false):
			_mine[k] = on
			_ask(k, on)
	var sync := LevelSync.of(self)
	if sync and not sync.is_host():
		return
	# Host: drop anyone who's gone (down, or left the game), then time the pull.
	var live := holders.filter(_present)
	if live.size() != holders.size() or (live.size() >= needed() and not live.is_empty()) != able:
		_publish(live)
	_t = _t + delta if able else 0.0
	if _t >= PULL_TIME:
		_t = 0.0
		play("_gives")


func _present(k: int) -> bool:
	if not test_bodies.is_empty():
		return test_bodies.any(func(b): return is_instance_valid(b) and b.get_instance_id() == k and not b.downed)
	var crew := CrewVitals.of(self)
	return crew == null or crew.players == null or crew.is_present(k)


func _ask(k: int, on: bool) -> void:
	var sync := LevelSync.of(self)
	if sync and not sync.is_host() and test_bodies.is_empty():
		_ask_pull.rpc_id(1, on)
	else:
		_host_pull(k, on)


@rpc("any_peer", "reliable")
func _ask_pull(on: bool) -> void:
	_host_pull(multiplayer.get_remote_sender_id(), on)


## Host.
func _host_pull(k: int, on: bool) -> void:
	if opened or screwed or holders.has(k) == on:
		return
	var h := holders.duplicate()
	if on:
		h.append(k)
	else:
		h.erase(k)
	_publish(h)


func _publish(h: Array) -> void:
	h.sort()
	var ok := h.size() >= needed() and not h.is_empty()
	play("set_holders", [h, ok])


## Every machine: who's pulling, and whether it's everyone.
func set_holders(h: Array, ok: bool) -> void:
	holders = h.duplicate()
	able = ok
	changed.emit()


## Every machine: it gave.
func _gives() -> void:
	if opened:
		return
	opened = true
	holders = []
	able = false
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	if hinge and hinge.is_inside_tree():
		var tw := hinge.create_tween()
		tw.tween_property(hinge, "rotation:y", hinge.rotation.y + swing, SWING_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	changed.emit()
	gave.emit()
