class_name VentGrille
extends ItemLock
## E10: a vent's grille over a duct-wide opening (a floor vent, a ceiling vent, a
## wall vent, or a hole in a duct's own floor). It takes a tool from the room side:
## screwed on, the screwdriver; set tight in its frame, the crowbar (Augustine,
## 2026-12-11: grates are locked unless the story opens one, or the right tool
## does). The tool has to be in your hands. With it only in your pockets it says
## which tool would do (TOOL_HINT); without it, it says nothing at all: nothing
## tells you what you can't do. One set loose in its frame (`below`) pushes up
## from inside the duct by hand. Built with no item, anyone opens it (the story's
## way). Off, it swings open on one edge and the way's open. A kit piece (ItemLock), so co-op plays it as every kit piece: the host
## decides, every machine swings it. Never labeled: its prompt shows only when you
## look at it. Open, E (from either side) swings it shut again, loose: its screws
## are out, so it opens again by hand (Augustine, 2026-12-11). Swung open it's
## still there to aim at (AIM_LAYER), but nothing bumps into it.

const SCREWDRIVER := "screwdriver"
const CROWBAR := "crowbar"
## Words for a screwed grille, waiting on Augustine's OK (plan/approvals/v0.10-vent-strings.md).
const UNSCREW := "Unscrew the vent grille"
## Augustine's own words (2026-12-11), with the tool's name (Inventory.ITEMS).
const TOOL_HINT := "I think I can open this with a %s."
const COLOR := Color(0.16, 0.17, 0.18)
## New, for Augustine's OK (Playtest fixes, 2026-12-11): shutting it, and opening
## a grille that was unscrewed and shut again (no screws in it now).
const CLOSE := "Close the vent grille"
const OPEN_LOOSE := "Open the vent grille"
## The physics layer an open grille sits on: the player's aim ray sees it
## (Player._ray), bodies walk through it.
const AIM_LAYER := 2

## Out of the duct: the room side, where its screws are (world space).
var normal := Vector3.UP
## What it says to someone on the duct side, for a grille with no screws ("" for
## the same as the room side).
var below_text := ""
## A floor vent's climb out of the duct, up through it (Traversal.hatch): on once
## the grille's off. Null for other grilles.
var climb_out: MovementVolume
var _hinge: Node3D
## Its hinge swing when open, and its aim box (shut: where it lies).
var _swing := Basis.IDENTITY
var _aim: CollisionShape3D


## A grille over the opening centred at `center`, facing `facing` (out of the duct,
## toward the room: up for a floor vent, down for a ceiling vent, out of the wall
## for a wall vent). `inner` is the duct's inside (width, height). `id` names it
## the same on every machine. In `parent`'s space; it isn't geo (it moves).
## Screwed (`item` "screwdriver", the default) it says UNSCREW / SCREWED. With
## `item` "" anyone opens it, and `use` is what it says from the room side and
## `below` from the duct side. A floor vent with an `out` spot (on the room floor,
## beside it) also gets the climb up out of the duct through it, on once it's open.
static func place(parent: Node, id: String, center: Vector3, facing: Vector3, inner := Vector2(1.0, 1.0), item_id := SCREWDRIVER, use := UNSCREW, below := "", out := Vector3(INF, INF, INF)) -> VentGrille:
	facing = facing.normalized()
	var flat := absf(facing.y) > 0.5
	# Across the opening: `side` is where its hinge is, `span` the other way.
	var side := Vector3.RIGHT if flat or absf(facing.x) < 0.5 else Vector3.BACK
	var span := facing.cross(side).normalized()
	var w := inner.x
	var tall := inner.x if flat else inner.y
	var thick := 0.04
	var size := (side * w + span * tall).abs() + facing.abs() * thick
	var g := VentGrille.new()
	g.name = "Grille_" + id
	g.position = center
	g.item = item_id
	g.use_text = use
	g.need_text = ""
	g.below_text = below
	g.kind = "lever"
	g.sound = "grille_unscrew" if item_id == SCREWDRIVER else "grille_lift"  # SfxKit
	g._aim = g._shape(size)
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position = -side * w / 2.0
	g.add_child(hinge)
	g._hinge = hinge
	g._swing = Basis(span, -PI / 2.0)
	var frame := MeshInstance3D.new()
	var fm := Greybox.box_mesh(size)
	frame.mesh = fm
	frame.material_override = Greybox.mat(COLOR)
	frame.position = side * w / 2.0
	hinge.add_child(frame)
	# Its slats, across it, so it reads as a vent.
	var n := int(tall / 0.12)
	for i in n:
		var s := MeshInstance3D.new()
		var sm := Greybox.box_mesh((side * (w - 0.08)).abs() + span.abs() * 0.03 + facing.abs() * 0.02)
		s.mesh = sm
		s.material_override = Greybox.mat(COLOR.darkened(0.4))
		s.position = side * w / 2.0 + span * (-tall / 2.0 + 0.06 + i * (tall - 0.12) / maxf(n - 1, 1)) + facing * (thick / 2.0 + 0.005)
		hinge.add_child(s)
	parent.add_child(g)
	g.add_to_group("interactable")
	g.normal = (g.global_basis * facing).normalized() if g.is_inside_tree() else facing
	if flat and facing.y > 0.0 and out.x != INF:
		g.climb_out = Traversal.hatch(parent, center, Vector2(w, w), out)
		g.climb_out.name = "ClimbOut_" + id
		if g.is_inside_tree():
			g.climb_out.a = (parent as Node3D).to_global(center)
			g.climb_out.b = (parent as Node3D).to_global(out)
		g.climb_out.active = false
	g.opened.connect(func(_peer): g._set_open(true))
	return g


## Off (`on`), it swings out on the hinge edge, the way through is clear and the
## climb out is on; shut, it lies over the opening as floor (or wall) again.
func _set_open(on: bool) -> void:
	_hinge.basis = _swing if on else Basis.IDENTITY
	# Its aim box goes with it, where it now stands, on a layer nothing bumps into.
	_aim.transform = Transform3D(_swing, _hinge.position) * Transform3D(Basis.IDENTITY, -_hinge.position) if on else Transform3D.IDENTITY
	collision_layer = 1 << (AIM_LAYER - 1) if on else 1
	if climb_out:
		climb_out.active = on


## `hand` (KitPiece.hand_of, plus "below": pressed from inside the duct) can work
## it: shut it (open), push it up (from below, if it's loose in its frame), or open
## it from the room with its tool in hand (or none needed).
func can_use(hand: Dictionary) -> bool:
	if stuck:
		return false
	if is_open:
		return true
	if hand.get("below", false):
		return below_text != "" or item == ""
	return item == "" or str(hand.get("held", "")) == item


func _hand(player: Node) -> Dictionary:
	var hand := hand_of(player)
	hand["below"] = not from_room(player)
	return hand


## Host: open, it shuts (unless someone's in its way); shut, it opens as before.
func decide(peer: int, hand: Dictionary) -> void:
	if not is_open:
		super.decide(peer, hand)
	elif not _in_the_way():
		play("_close", [peer])


## On every machine: `peer` swung it shut. Its screws stay out: it opens by hand now.
func _close(peer: int) -> void:
	if not is_open:
		return
	is_open = false
	if item != "":
		item = ""
		use_text = OPEN_LOOSE
		need_text = ""
	sound = "grille_lift"
	_sound_for(peer, sound)
	_set_open(false)


## Someone standing (or crouched) where it would close.
func _in_the_way() -> bool:
	if not is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _aim.shape
	q.transform = global_transform
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 16).any(func(hit): return hit.collider is CharacterBody3D)


## On the room side (where its screws are)?
func from_room(player: Node) -> bool:
	return not (player is Node3D) or ((player as Node3D).global_position + Vector3.UP * 0.9 - global_position).dot(normal) > 0.0


func get_prompt(player: Node) -> String:
	_seen_shining(player)
	if not enabled:
		return ""
	if is_open:
		return "[E] " + CLOSE
	var hand := _hand(player)
	if can_use(hand):
		return "[E] " + (below_text if hand.below and below_text != "" else use_text)
	if not hand.below and carries(hand, item):
		return TOOL_HINT % str(Inventory.ITEMS.get(item, {}).get("name", item)).to_lower()
	return ""


func interact(player: Node) -> void:
	if not enabled:
		return
	var hand := _hand(player)
	if not can_use(hand):
		return
	var sync := LevelSync.of(self)
	if sync and sync.forward_args(self, "report_use", [hand]):
		return
	report_use(player, hand)


## Host: a player pressed it (their puppet, in co-op), holding `hand`.
func report_use(player: Node, hand: Dictionary) -> void:
	if enabled and can_use(hand):
		decide(_peer_of(player), hand)
