class_name GroundFinds
extends Node3D
## Floor G's small change (the room audit's P10 and P4, plan/floor-g/layout-plan.md):
## a reason to open the floor's drawers. Every run, a few of the filing cabinets'
## drawers hold a little pile of coins, never the same ones (Game.run_seed), and a
## jar of quarters stands on the kitchen's pass. Open a drawer or the jar's lid and
## the coins go into the crew's pocket, with a jingle. The cafeteria's coffee
## machine keeps a lone quarter, as it always has; with found change it pays out
## (the level's own `_on_vending`), for as long as it has anything left in it:
## the machine holds between none and five drinks a run, the whole crew's to
## share, and when it's empty it takes no more coins (a small red lamp by its
## slot says so, without a word).
##
## No words: the drawers and the lid say what they already say, the change is the
## crew's and has no place in an inventory, and nothing tells a player it's there.
## Every other drawer stays empty and says nothing.
##
## On the way back (GroundCarry) the crew still has what it didn't spend, the
## drawers it emptied are empty, and the ones it never opened still hold theirs.

## How many drawers hold coins each run, what one pile buys (coffees), and what
## the jar does.
const PILES := 6
const PILE := 1
const JAR := 3
## What the machine says when it's fed a lone quarter (approved, Level 0's line).
const EATS := "The machine takes your quarter and keeps it."
## What a coffee does for whoever buys it (Augustine, 2026-12-14): their wind,
## and on Normal some health back too. On Hard it's the wind alone.
const COFFEE_HEALS := 25.0
## The most the machine ever holds. A run's stock is anything from none to this.
const STOCK_MAX := 5
## The machine's "empty" lamp, beside its coin slot (ArtProps.vending_front).
const LAMP_AT := GroundFloor.VENDING_AT + Vector3(GroundFloor.VENDING_SIZE.x * 0.36 + 0.04, GroundFloor.VENDING_SIZE.y * 0.05, -GroundFloor.VENDING_SIZE.z / 2.0 - 0.019)
const LAMP_SIZE := Vector3(0.022, 0.022, 0.006)
## The jar, on the kitchen's pass at its east end (seen through the hatch from
## the cafeteria): the counter's top under it.
const JAR_AT := GroundFloor.PASS_COUNTER + Vector3(3.45, GroundFloor.PASS_COUNTER_SIZE.y / 2.0, 0.05)
const JAR_R := 0.07
const JAR_H := 0.17
const SILVER := Color(0.78, 0.78, 0.76)
## The whole floor (floor G's own space; plan/floor-g/layout-plan.md).
const FLOOR := Rect2(-40, -40, 100, 68)

## Every machine: `amount` more coffees' worth of change, found by player `peer`
## (0 for a floor that starts that way).
signal found(amount: int, peer: int)

## Coffees' worth of change in the crew's pocket.
var change := 0
## Drinks left in the coffee machine, for the whole crew.
var drinks := 0
var lamp: MeshInstance3D
var jar: Openable
## The drawers holding coins this run, in the order they were picked, by `spot`.
var piles := {}
## Spots already emptied (a pile's, or "jar").
var emptied: Array = []
var _prefix := ""
var _stocked := false


## The jar on the pass and, once the floor is dressed, this run's piles, under
## `parent` (a level, or floor G's node in one). Pieces are named `prefix` + id.
static func fit(parent: Node3D, prefix: String = "") -> GroundFinds:
	var f := GroundFinds.new()
	f.name = "GroundFinds"
	f._prefix = prefix
	parent.add_child(f)
	f.drinks = stock()
	f._jar()
	f._lamp()
	f._stock.call_deferred()
	return f


## A glass jar with a flip lid, its front to the north (the kitchen's side).
func _jar() -> void:
	var holder := Node3D.new()
	holder.name = _prefix + "QuarterJar"
	holder.position = JAR_AT
	add_child(holder)
	var glass := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = JAR_R
	cm.bottom_radius = JAR_R
	cm.height = JAR_H
	cm.radial_segments = 12
	cm.rings = 1
	glass.mesh = cm
	glass.material_override = ArtPalette.glass(Color(0.55, 0.68, 0.7))
	glass.position.y = JAR_H / 2.0
	glass.name = "JarGlass"
	holder.add_child(glass)
	var coins := ArtMesh.new()
	for i in 9:  # a heap of quarters, two thirds of the way up
		var at := Vector3(sin(i * 2.4) * 0.03, 0.006 + i * 0.012, cos(i * 2.4) * 0.03)
		coins.rod(at, at + Vector3(sin(i * 1.3) * 0.004, 0.004, 0), 0.024, SILVER.darkened((i % 3) * 0.06), 10, true)
	coins.commit(holder, "JarCoins", false, 0.35, 0.8)
	jar = Openable.make(holder, "jar", "lid", Vector3(0, JAR_H / 2.0 + 0.02, 0), Vector3(JAR_R * 2.2, JAR_H + 0.06, JAR_R * 2.2), Vector3(0, JAR_H + 0.004, JAR_R))
	jar.swing = -105.0  # hinged at the back like the chest freezer's: it lifts from the front
	var lid := ArtMesh.new()
	lid.rod(Vector3(0, -0.004, -JAR_R), Vector3(0, 0.012, -JAR_R), JAR_R + 0.004, Color(0.62, 0.2, 0.16), 12, true)
	lid.commit(jar.part, "JarLid", false, 0.5, 0.4)
	jar.toggled.connect(_on_opened.bind("jar", JAR))


## How many drinks the coffee machine holds this run (Game.run_seed).
static func stock() -> int:
	return KitPiece.seeded("ground coffee machine", STOCK_MAX + 1)


## The machine's lamp: dark while it has a drink left, red once it's empty.
func _lamp() -> void:
	if lamp == null:
		lamp = MeshInstance3D.new()
		lamp.name = _prefix + "MachineEmptyLamp"
		lamp.mesh = Greybox.box_mesh(LAMP_SIZE)
		lamp.position = LAMP_AT
		add_child(lamp)
	lamp.material_override = ArtPalette.glow(Color(0.95, 0.16, 0.1), 1.6) if drinks <= 0 else ArtPalette.flat(Color(0.2, 0.06, 0.05), 0.4)


## Once the floor is dressed: this run's drawers get their coins.
func _stock() -> void:
	if not is_inside_tree() or _stocked:
		return
	_stocked = true
	for d in pick(drawers(), PILES):
		var id := spot(d)
		piles[id] = d
		if emptied.has(id) or d.is_open or d.locked:
			if not emptied.has(id):
				emptied.append(id)  # standing open already: someone has been through it
			continue
		_pile(d)
		d.toggled.connect(_on_opened.bind(id, PILE))


## Every filing-cabinet drawer on this floor that a standing player can see into
## (not a cabinet's top drawer: its front is as high as a short crew member's
## eyes; and the plan chests' are too shallow to hold anything), in this level,
## in an order every machine agrees on.
func drawers() -> Array:
	var out := []
	var level := KitPiece.level_of(self)
	for o in get_tree().get_nodes_in_group("openable"):
		if not (o is Openable) or o.style != "drawer" or not String(o.name).begins_with("Open_drawer") or String(o.name) == "Open_drawer3":
			continue
		if level != null and not level.is_ancestor_of(o):
			continue  # another level's floor G can stand in the same place
		var at := to_local((o as Node3D).global_position)
		if at.y > -0.5 and at.y < GroundFloor.LOBBY_H and FLOOR.has_point(Vector2(at.x, at.z)):
			out.append(o)
	out.sort_custom(func(a, b): return spot(a) < spot(b))
	return out


## A drawer's name for this floor: where its cabinet stands, to the centimetre, and
## which of the cabinet's drawers it is. The same on the way in and the way back.
func spot(d: Openable) -> String:
	var at := to_local((d.get_parent() as Node3D).global_position)
	return "%05d,%05d,%s" % [roundi(at.x * 100.0) + 50000, roundi(at.z * 100.0) + 50000, String(d.name).trim_prefix("Open_drawer")]


## `count` of `from`, picked by this run's seed: each drawer draws a number from
## the seed and its own spot, and the lowest win, so a drawer added to the floor
## later moves no other pile.
func pick(from: Array, count: int) -> Array:
	var game := get_tree().root.get_node_or_null("Game")
	var run_seed: int = game.run_seed if game else 0
	var drawn := from.map(func(d): return [absi(hash("%d|finds|%s" % [run_seed, spot(d)])), d])
	drawn.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and spot(a[1]) < spot(b[1])))
	return drawn.slice(0, count).map(func(p): return p[1])


## A few coins on the drawer's bottom, towards its back: the part of an open
## drawer its own front doesn't hide from someone standing over it.
func _pile(d: Openable) -> void:
	var m := ArtMesh.new()
	for i in 7:
		var at := Vector3(-0.08 + (i * 37 % 5) * 0.04, -0.114 + (i % 3) * 0.004, 0.27 + (i * 53 % 4) * 0.035)
		m.rod(at, at + Vector3(0, 0.0035, 0), 0.013, SILVER.darkened((i % 3) * 0.07), 8, true)
	m.commit(d.part, "Coins", false, 0.35, 0.8)


## Every machine: a drawer or the jar was opened or shut by player `peer`.
func _on_opened(open: bool, peer: int, id: String, amount: int) -> void:
	if open:
		_empty(id, amount, peer)


## Every machine: the coins at `id` go into the crew's pocket, once.
func _empty(id: String, amount: int, peer: int) -> void:
	if emptied.has(id):
		return
	emptied.append(id)
	change += amount
	var from: Node3D = jar.get_parent() if id == "jar" else (piles[id] as Openable).part
	var coins: Node = from.get_node_or_null("JarCoins" if id == "jar" else "Coins")
	if coins:
		coins.queue_free()
	var at: Node3D = jar if id == "jar" else piles[id]
	if at.get_parent() is Node3D and at.is_inside_tree():
		Sfx.play(at.get_parent(), "keys", at.position)
	found.emit(amount, peer)


## Every machine (inside the level's vending event): `machine` (the coffee
## machine's Interactable) takes a coffee's worth of the crew's change and pours
## one for player `peer`, who drinks it there and then. False with no change, and
## false when the machine is empty: then its button clicks and it takes nothing.
func pour(level: Node, machine: Node3D, peer: int) -> bool:
	if change <= 0:
		return false
	var holder := machine.get_parent() as Node3D
	var heard: bool = holder != null and machine.is_inside_tree()
	if heard:
		Sfx.play(holder, "button", machine.position)
	if drinks <= 0:
		return false
	change -= 1
	drinks -= 1
	_lamp()
	if heard:
		Sfx.play(holder, "clunk", machine.position)
	var mine: bool = level.get("players") == null or level.players.id_of(level.player) == peer
	if mine and level.get("player") != null and level.player.health > 0.0:
		if not CrewVitals.hard_mode():
			level.player.health = minf(PlayerCombat.MAX_HEALTH, level.player.health + COFFEE_HEALS)
		level.player.restore_stamina(Player.STAMINA_MAX)
	return true


## What the way back needs to know (GroundCarry).
func carried() -> Dictionary:
	var done := emptied.duplicate()
	done.sort()
	return {"change": change, "drinks": drinks, "emptied": done}


## Starts as `was` (carried()) says, with no sound: call it before the floor is
## dressed and stocked (GroundCarry.apply does).
func start_as(was: Dictionary) -> void:
	change = int(was.get("change", 0))
	drinks = int(was.get("drinks", stock()))
	_lamp()
	emptied = (was.get("emptied", []) as Array).duplicate()
	if emptied.has("jar"):
		var coins := jar.get_parent().get_node_or_null("JarCoins")
		if coins:
			coins.queue_free()
	if _stocked:  # the piles are out already: take back the emptied ones
		for id in emptied:
			if piles.has(id):
				var pile: Node = (piles[id] as Openable).part.get_node_or_null("Coins")
				if pile:
					pile.queue_free()
