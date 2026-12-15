extends RefCounted
## Floor G's small change (GroundFinds): each run a few filing-cabinet drawers
## hold coins, never the same ones, and a jar of quarters stands on the kitchen's
## pass. Opening one puts its coins in the crew's pocket; the cafeteria's coffee
## machine, which keeps a lone quarter, pays out for found change while it has a
## drink left in it (none to five a run, shared by the crew). No new words, and
## the same in co-op and on the way back.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: change in the drawers, and the coffee machine")
	await test_first_night()
	await test_seeds()
	await test_coop()
	await test_way_out()


func check(cond: bool, name: String) -> void:
	_check.call(cond, name)


func _game() -> Node:
	return t.root.get_node("Game")


func _frames(n: int) -> void:
	for i in n:
		await t.physics_frame


## Level 0 with its player out of the van, hands empty.
func _level(run_seed: int) -> Node:
	_game().new_run(run_seed)
	var level = load("res://scenes/level_0.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	level._release_camera(p)
	p.seated = false
	p.local_control = false
	p.inventory = Inventory.new()
	t._lower_chapters_read([level])
	return level


## How often sound `kind` has played anywhere on `level`.
func _heard(level: Node, kind: String) -> int:
	var n := 0
	for node in [level] + level.find_children("*", "", true, false):
		for s in node.get_meta("sounds_played", []):
			if s.kind == kind:
				n += 1
	return n


## `health` is `want`, give or take a moment's own mending.
func _about(health: float, want: float) -> bool:
	return health > want - 0.01 and health < want + 4.0


## The machine's "empty" lamp is lit.
func _lit(finds: GroundFinds) -> bool:
	return (finds.lamp.material_override as StandardMaterial3D).emission_enabled


## The spots whose drawers still hold coins.
func _full(finds: GroundFinds) -> Array:
	var out: Array = finds.piles.keys().filter(func(id): return finds.piles[id].part.has_node("Coins"))
	out.sort()
	return out


func test_first_night() -> void:
	var level = await _level(6)
	var p: Player = level.player
	var finds: GroundFinds = level.finds
	var all: Array = finds.drawers()
	check(all.size() >= 45 and all.all(func(d): return d.style == "drawer" and d.get_parent().name.begins_with("Cabinet")), "the floor has filing-cabinet drawers to search (%d)" % all.size())
	var eyes: float = CrewBody.smallest().eyes(CrewBody.smallest().stand)
	var seen: bool = all.all(func(d): return level.to_local(d.part.global_position).y + 0.15 < eyes - 0.2)
	check(seen, "every one of them low enough for the shortest of the crew to look down into (eyes at %.2f m)" % eyes)
	check(finds.piles.size() == GroundFinds.PILES and _full(finds).size() == GroundFinds.PILES, "%d of them hold a few coins this run" % GroundFinds.PILES)
	var with_coins: int = all.filter(func(d): return d.part.has_node("Coins")).size()
	check(with_coins == GroundFinds.PILES, "and every other drawer is empty (%d hold any)" % with_coins)
	var jar_at: Vector3 = level.to_local(finds.jar.get_parent().global_position)
	check(G.KITCHEN.has_point(Vector2(jar_at.x, jar_at.z)) and absf(jar_at.y - G.PASS_COUNTER_SIZE.y) < 0.01 and absf(jar_at.z - G.PASS_COUNTER.z) < G.PASS_COUNTER_SIZE.z / 2.0
		and finds.jar.get_parent().has_node("JarCoins"), "a jar of quarters stands on the kitchen's pass, where the cafeteria can see it through the hatch")
	var first: String = _full(finds)[0]
	var drawer: Openable = finds.piles[first]
	check(finds.find_children("*", "Label3D", true, false).is_empty() and drawer.find_children("*", "Label3D", true, false).is_empty()
		and drawer.get_prompt(p) == "[E] Open the drawer" and finds.jar.get_prompt(p) == "[E] Open the lid",
		"none of it has a word on it: a drawer with coins says what every drawer says, and the jar \"Open the lid\"")
	# The machine and a lone quarter, as it has always been.
	level._coffee_done = true  # Rourke's coffee is another test's
	p.health = 40.0
	p.stamina = 10.0
	level._on_vending(p)
	await _frames(5)
	check(finds.change == 0 and level.hud._notice.text == "The machine takes your quarter and keeps it." and p.health < 60.0 and _heard(level, "clunk") == 0,
		"with no change found, the coffee machine keeps your quarter, as ever")
	# A drawer with coins.
	var jingles := _heard(level, "keys")
	var carried: Array = Array(p.inventory.items)
	drawer.interact(p)
	await _frames(30)
	check(drawer.is_open and finds.change == GroundFinds.PILE and not drawer.part.has_node("Coins") and _heard(level, "keys") == jingles + 1,
		"open a drawer that holds coins: they jingle into the crew's pocket, and the drawer is empty")
	check(Array(p.inventory.items) == carried, "the change takes up no hand and no place in the inventory")
	drawer.interact(p)
	await _frames(30)
	drawer.interact(p)
	await _frames(30)
	check(finds.change == GroundFinds.PILE and _heard(level, "keys") == jingles + 1 and drawer.get_prompt(p) == "[E] Close the drawer", "shut and opened again, it gives nothing more and says nothing about it")
	var empty: Openable = all.filter(func(d): return not finds.piles.values().has(d))[0]
	empty.interact(p)
	await _frames(30)
	check(empty.is_open and finds.change == GroundFinds.PILE, "an empty drawer opens on nothing")
	# The machine pays out for found change, while it has a drink left.
	var lamp_at: Vector3 = level.to_local(finds.lamp.global_position)
	check(finds.drinks == GroundFinds.stock() and finds.drinks >= 0 and finds.drinks <= GroundFinds.STOCK_MAX and _lit(finds) == (finds.drinks == 0)
		and absf(lamp_at.x - G.VENDING_AT.x) < G.VENDING_SIZE.x / 2.0 and lamp_at.z < G.VENDING_AT.z - G.VENDING_SIZE.z / 2.0 and lamp_at.z > G.VENDING_AT.z - G.VENDING_SIZE.z / 2.0 - 0.03,
		"the machine starts the run with what the run gave it (%d drinks), and a lamp on its front that is lit only when it's empty" % finds.drinks)
	finds.drinks = 2
	finds._lamp()
	level.hud._notice.text = ""
	p.health = 40.0
	p.stamina = 10.0
	level._on_vending(p)
	await _frames(5)
	check(finds.change == 0 and finds.drinks == 1 and _about(p.health, 40.0 + GroundFinds.COFFEE_HEALS) and is_equal_approx(p.stamina, Player.STAMINA_MAX),
		"with found change the machine pours one of its own: the buyer gets some health back (%.0f) and their wind" % p.health)
	check(level.hud._notice.text == "" and _heard(level, "clunk") >= 1 and not _lit(finds), "with a clunk, and not a word")
	level._on_vending(p)
	await _frames(5)
	check(level.hud._notice.text == GroundFinds.EATS and _about(p.health, 40.0 + GroundFinds.COFFEE_HEALS), "the change spent, it's back to keeping quarters")
	# The jar.
	finds.jar.interact(p)
	await _frames(30)
	check(finds.jar.is_open and finds.change == GroundFinds.JAR and not finds.jar.get_parent().has_node("JarCoins"), "the jar's lid lifts and its quarters are the crew's: %d coffees' worth" % GroundFinds.JAR)
	var was: Dictionary = GroundCarry.read(level)
	check(was.get("finds") == {"change": GroundFinds.JAR, "drinks": 1, "emptied": [first, "jar"]}, "the floor's record for the way back: the change unspent, the drinks left, and what was emptied")
	# On Hard a coffee is wind and nothing more; and the last one empties the machine.
	_game().hard_mode = true
	p.health = 40.0
	p.stamina = 10.0
	level._on_vending(p)
	await _frames(5)
	_game().hard_mode = false
	check(finds.change == GroundFinds.JAR - 1 and finds.drinks == 0 and p.health < 40.0 + GroundFinds.COFFEE_HEALS - 5.0 and is_equal_approx(p.stamina, Player.STAMINA_MAX),
		"on Hard the coffee gives the buyer their wind and no health (%.0f)" % p.health)
	check(_lit(finds), "that was the machine's last: its lamp comes on")
	var clunks := _heard(level, "clunk")
	var clicks := _heard(level, "button")
	level.hud._notice.text = ""
	p.stamina = 10.0
	level._on_vending(p)
	await _frames(5)
	check(finds.change == GroundFinds.JAR - 1 and finds.drinks == 0 and _heard(level, "clunk") == clunks and _heard(level, "button") == clicks + 1
		and p.stamina < Player.STAMINA_MAX - 1.0 and level.hud._notice.text == "",
		"empty, it takes no more coins: the button clicks, the crew keeps its change, and nobody says a word")
	level.queue_free()
	await t.process_frame


## Each run hides them somewhere else; the same run, the same places.
func test_seeds() -> void:
	var picks := {}
	for run_seed in [6, 7, 8, 6]:
		var level = await _level(run_seed)
		var now := _full(level.finds)
		if picks.has(run_seed):
			check(picks[run_seed] == now, "the same run puts its coins in the same drawers")
		picks[run_seed] = now
		level.queue_free()
		await t.process_frame
	check(picks[6] != picks[7] and picks[7] != picks[8] and picks[6] != picks[8], "another run, other drawers")
	var stocks := {}
	var steady := true
	for run_seed in 60:
		_game().new_run(run_seed)
		var holds := GroundFinds.stock()
		stocks[holds] = int(stocks.get(holds, 0)) + 1
		steady = steady and holds == GroundFinds.stock()
	var held: Array = stocks.keys()
	held.sort()
	check(steady and held == [0, 1, 2, 3, 4, 5], "the machine holds anything from none to five drinks, by the run: over 60 runs %s" % [stocks])
	var rooms := {}
	for run_seed in picks:
		for id in picks[run_seed]:
			var at := Vector2((int(id.get_slice(",", 0)) - 50000) / 100.0, (int(id.get_slice(",", 1)) - 50000) / 100.0)
			for room in [["front office", G.LOBBY], ["facilities", G.FACILITIES], ["security", G.SECURITY], ["badges", G.VISITOR_BADGES], ["services", G.BUILDING_SERVICES]]:
				if (room[1] as Rect2).has_point(at):
					rooms[room[0]] = true
	check(rooms.size() >= 3, "over three runs they turn up in several rooms %s" % [rooms.keys()])


func test_coop() -> void:
	print("Floor G: change in the drawers, in co-op")
	_game().new_run(6)
	var worlds: Array = await t._coop_worlds(1)
	var levels: Array = await t._coop_load(worlds, "res://scenes/level_0.tscn")
	t._lower_chapters_read(levels)
	await t._out_of_van(levels)
	var host = levels[0]
	var client = levels[1]
	for l in levels:
		l.player.local_control = false
		l.player.velocity = Vector3.ZERO
		l._coffee_done = true
		l.finds.drinks = 3
	check(_full(host.finds) == _full(client.finds) and _full(host.finds).size() == GroundFinds.PILES, "in co-op every machine hides the coins in the same drawers")
	var id: String = _full(client.finds)[0]
	client.finds.piles[id].interact(client.player)
	var found: bool = await t._until(func(): return levels.all(func(l): return l.finds.change == GroundFinds.PILE and not l.finds.piles[id].part.has_node("Coins")), 4.0)
	check(found, "a client opens one: the change is the crew's on every machine, and the drawer empty on both")
	host.player.health = 50.0
	client.player.health = 50.0
	client.vending.interact(client.player)
	var poured: bool = await t._until(func(): return levels.all(func(l): return l.finds.change == 0 and l.finds.drinks == 2), 4.0)
	await _frames(10)
	check(poured and _about(client.player.health, 50.0 + GroundFinds.COFFEE_HEALS) and host.player.health < 50.0 + GroundFinds.COFFEE_HEALS - 5.0,
		"the client buys the coffee and the client drinks it (%.0f), not the host (%.0f)" % [client.player.health, host.player.health])
	check(GroundCarry.read(host) == GroundCarry.read(client) and GroundCarry.read(host).finds == {"change": 0, "drinks": 2, "emptied": [id]}, "and both machines read the same floor, one drink fewer in the crew's machine")
	await t._coop_close(worlds)


func test_way_out() -> void:
	print("Floor G: change in the drawers, on the way out")
	# What Level 0 hides this run.
	var first = await _level(6)
	var hidden: Array = _full(first.finds)
	first.queue_free()
	await t.process_frame

	# Nobody searched on the way in.
	_game().new_run(6)
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	p.inventory = Inventory.new()
	var finds: GroundFinds = level.g_finds
	var spots: Array = finds.piles.keys()
	spots.sort()
	check(spots == hidden, "the way out hides its coins in the very drawers the way in did")
	check(finds.change == 0 and finds.jar.get_parent().has_node("JarCoins") and _full(finds).size() >= GroundFinds.PILES - 1, "with no record they are all still there, and the jar full (%d drawers)" % _full(finds).size())
	check(finds.drinks == GroundFinds.stock() and _lit(finds) == (finds.drinks == 0), "and the machine holds what the run gave it (%d)" % finds.drinks)
	level.g_vending.interact(p)
	await _frames(5)
	check(level.g_vending.get_prompt(p) == "[E] Buy a coffee" and level.hud._notice.text == GroundFinds.EATS, "the coffee machine is there on the way out too, keeping quarters")
	level.queue_free()
	await t.process_frame

	# A crew that emptied a drawer and the jar, and has two coffees' worth left.
	_game().new_run(6)
	_game().ground = {"finds": {"change": 2, "drinks": 1, "emptied": [hidden[0], "jar"]}}
	level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	p = level.player
	p.local_control = false
	finds = level.g_finds
	check(finds.change == 2 and finds.drinks == 1 and not _lit(finds) and not finds.jar.get_parent().has_node("JarCoins") and not _full(finds).has(hidden[0]) and _heard(level, "keys") == 0,
		"what they emptied is empty, what they didn't spend is still theirs, the machine has the one drink they left in it, and nothing jingles")
	finds.piles[hidden[0]].interact(p)
	finds.jar.interact(p)
	await _frames(30)
	check(finds.change == 2, "the emptied drawer and the jar give nothing twice")
	var later: Array = _full(finds).filter(func(id): return id != hidden[0])
	finds.piles[later[0]].interact(p)
	await _frames(30)
	check(finds.change == 3, "a drawer they never opened still holds its coins")
	level.hud._notice.text = ""
	p.health = 30.0
	p.stamina = 5.0
	level.g_vending.interact(p)
	await _frames(5)
	check(finds.change == 2 and finds.drinks == 0 and _lit(finds) and _about(p.health, 30.0 + GroundFinds.COFFEE_HEALS) and is_equal_approx(p.stamina, Player.STAMINA_MAX) and level.hud._notice.text == "",
		"and with something hunting them, the machine pours its last: health and wind back, without a word, and its lamp comes on")
	p.stamina = 5.0
	level.g_vending.interact(p)
	await _frames(5)
	check(finds.change == 2 and p.stamina < Player.STAMINA_MAX - 1.0 and level.hud._notice.text == "", "after that it takes no more of their change")
	level.queue_free()
	await t.process_frame
