class_name Openable
extends KitPiece
## A door, drawer or lid you can open and shut (Augustine 2026-12-11: every cabinet
## opens). E opens it, E again shuts it. What's inside (`inside`) can only be
## reached while it's open. A floor can keep one `locked` for its story or a puzzle.
##
## The builder draws the moving part (a door, a drawer front, a lid) under `part`,
## whose origin is its hinge (a door's or a lid's) or its shut place (a drawer's).
## Nothing it moves collides, so an open door never blocks a route or a body.
## Co-op: as every kit piece (KitPiece): the host decides, every machine plays it out.

## Every machine: it opened (`open`) or shut, by player `peer_id`.
signal toggled(open: bool, peer_id: int)

## "door" swings on its hinge (a vertical edge), "drawer" slides out along +Z (local),
## "lid" swings up on its back edge.
var style := "door"
var is_open := false
## A floor keeps it shut: it offers nothing (no words saying you can't), and
## pressing it only rattles.
var locked := false
## Degrees a door or lid swings (a door's sign picks its hinge side), metres a drawer slides.
var swing := 100.0
var travel := 0.4
## What moves. Its children are the builder's meshes.
var part: Node3D
## Something kept in it (a pickup, a paper): disabled while it's shut, if it can be.
var inside: Node
var _tween: Tween
var _home := Vector3.ZERO

const TIME := 0.35


## An Openable at `pos` (in `parent`'s space), facing `facing_deg` like its cabinet
## (its front is local +Z unless the builder turns it). `aim` is the box you look at to
## open it, centred at `aim_at`. `part_at` is the moving part's hinge or shut place.
static func make(parent: Node, id: String, style_name: String, aim_at: Vector3, aim: Vector3, part_at: Vector3) -> Openable:
	var o := Openable.new()
	o.name = "Open_" + id
	o.style = style_name
	o.kind = "cabinet"
	o.part = Node3D.new()
	o.part.name = "Part"
	o.part.position = part_at
	o._home = part_at
	o.add_child(o.part)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = aim
	shape.shape = box
	shape.position = aim_at
	o.add_child(shape)
	parent.add_child(o, true)
	o.add_to_group("interactable")
	o.add_to_group("openable")
	return o


## It stays shut and is no longer something to press: something else uses this
## cabinet now (a HidingSpot in a locker: E hides you in it).
func retire() -> void:
	set_open(false, true)
	enabled = false
	for c in get_children():
		if c is CollisionShape3D:
			c.disabled = true


## Retires every Openable within `radius` of `at` (global) in `node`'s tree, once
## the floor is built (furniture may be dressed after the thing that takes it over).
static func retire_near(node: Node, at: Vector3, radius := 0.6) -> void:
	var go := func():
		if not node.is_inside_tree():
			return
		for o in node.get_tree().get_nodes_in_group("openable"):
			if (o as Node3D).global_position.distance_to(at) < radius:
				o.retire()
	go.call_deferred()


func prompt_for(_hand: Dictionary) -> String:
	if locked:
		return ""
	var what := "drawer" if style == "drawer" else ("lid" if style == "lid" else "door")
	return KitWords.say(("%s_close" if is_open else "%s_open") % what)


func can_use(_hand: Dictionary) -> bool:
	return not locked


## A locked one rattles in its frame, for whoever tried it.
func interact(player: Node) -> void:
	if locked and enabled:
		var parent := get_parent()
		if parent is Node3D and is_inside_tree():
			Sfx.play(parent, "rattle", position)
		return
	super.interact(player)


func decide(peer: int, _hand: Dictionary) -> void:
	play("_set_open", [peer, not is_open])


## Every machine (the floor calls it inside a sync.event): open or shut it, now
## (`at_once`, for a floor's starting state) or as if pulled.
func set_open(open: bool, at_once := false) -> void:
	if open == is_open:
		return
	is_open = open
	_show(at_once)


## Every machine: `peer` opened or shut it.
func _set_open(peer: int, open: bool) -> void:
	if open == is_open:
		return
	is_open = open
	_show(false)
	_sound_for(peer, kind)
	toggled.emit(open, peer)


func _show(at_once: bool) -> void:
	if inside and "enabled" in inside:
		inside.set("enabled", is_open)
	var to := _pose(is_open)
	if _tween:
		_tween.kill()
	if at_once or not is_inside_tree():
		part.transform = to
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(part, "transform", to, TIME)


## Where the part sits, open or shut.
func _pose(open: bool) -> Transform3D:
	if not open:
		return Transform3D(Basis.IDENTITY, _home)
	match style:
		"drawer":
			return Transform3D(Basis.IDENTITY, _home + Vector3(0, 0, travel))
		"lid":
			return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-swing)), _home)
		_:
			return Transform3D(Basis(Vector3.UP, deg_to_rad(swing)), _home)
