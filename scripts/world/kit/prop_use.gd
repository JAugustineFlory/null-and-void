class_name PropUse
extends KitPiece
## A prop with a use (Augustine 2026-12-11: everything has a purpose and feels
## immersive): the boss's coffee, a desk phone, a radio, a punch clock, a water
## cooler, anything to eat or drink. E uses it, and the one who pressed reacts in
## their own character's voice. The words are Voice's (VoiceLines.PROPS for the
## prompt, VoiceLines.prop_line for each crew member's line, approved by Augustine
## 2026-12-14 19:49Z); what the prop does is its row in PropUses (prompt for props
## nobody speaks at, sound, achievement, effect, cost).
##
## A character's line plays the first time they use this prop; after that only the
## sound. A line marked `refuses` (five won't drink the boss's coffee) means they
## didn't take it: only a crew member who takes it earns the prop's achievement,
## and only for themselves.
##
## Food and drink (Augustine 2026-12-14 21:39Z, every floor): a source holds a
## count the whole crew shares (serves(); a single cup is 1, a coffee pot 3, a
## vending machine 0 to 5 by the run's seed: seeded_count()). When it's empty it
## offers nothing, and no words say so. A drink fills your stamina, and on Normal
## also mends DRINK_HEALTH; a snack gives back SNACK_STAMINA. The boss's cold
## coffee has no effect, and its pot holds 3 cups (Augustine 21:41Z); a crew
## member who refuses uses none.
## Co-op: as every kit piece (KitPiece): the host decides, every machine plays it
## out, and only the drinker's own machine changes their health and stamina.

## Every machine: player `peer_id`, playing `crew`, used it, and took it or refused.
## The hook for an animation.
signal used_by(peer_id: int, crew: String, took: bool)

## What a drink mends on Normal (and on Hard, only the stamina).
const DRINK_HEALTH := 25.0
## What a snack gives back: a quarter of the stamina bar.
const SNACK_STAMINA := 25.0

## Its key in PropUses.TYPES (and VoiceLines.PROPS, where the crew speak at it).
var prop := ""
## How many uses are left for the whole crew; -1 never runs out.
var left := -1
## Once it's empty, it's gone from sight (a single cup), not just empty (a pot).
var gone_when_empty := false
## The line it last said, on this machine ("" for sound only).
var last_line := ""
## The characters who have said their line here already.
var heard := {}
var _voice: Voice
## How many things it has left on itself for want of room in someone's hands.
var _left := 0


static func make(parent: Node, id: String, prop_key: String, aim_at: Vector3, aim: Vector3) -> PropUse:
	var u := PropUse.new()
	u.name = "Use_" + id
	u.prop = prop_key
	u.kind = str(u.row().get("sound", "item"))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = aim
	shape.shape = box
	shape.position = aim_at
	u.add_child(shape)
	parent.add_child(u, true)
	u.add_to_group("interactable")
	return u


## It holds `count` uses for the whole crew (set while the floor is built, the same
## on every machine). `gone` hides what's drawn under it once the last is taken.
func serves(count: int, gone := false) -> PropUse:
	left = count
	gone_when_empty = gone
	if left == 0 and gone:
		_hide()
	return self


## `lo` to `hi` (both included), the same on every machine and fixed for the run:
## how many drinks a vending machine holds tonight.
static func seeded_count(key: String, lo: int, hi: int) -> int:
	return lo + seeded(key, hi - lo + 1)


func row() -> Dictionary:
	return PropUses.TYPES.get(prop, {})


func prompt_for(hand: Dictionary) -> String:
	if not can_use(hand):
		return ""
	return str(VoiceLines.PROPS.get(prop, {}).get("prompt", row().get("prompt", "")))


func can_use(hand: Dictionary) -> bool:
	if not PropUses.TYPES.has(prop) or left == 0:
		return false
	var cost := str(row().get("costs", ""))
	return cost == "" or carries(hand, cost)


## Whether `crew` takes it (drinks the coffee): everyone but those whose line refuses.
func takes(crew: String) -> bool:
	return not VoiceLines.prop_line(crew, prop).get("refuses", false)


## What `crew` says here: their own line, or "" when they say nothing (sound only).
func line_for(crew: String) -> String:
	return str(VoiceLines.prop_line(crew, prop).get("text", ""))


func decide(peer: int, hand: Dictionary) -> void:
	if not can_use(hand):
		return
	var crew := str(hand.get("crew", ""))
	var took := takes(crew)
	# What it hands over (the cooler's paper cup): into their hands if there's room,
	# else left on the prop for anyone.
	var give := str(row().get("gives", ""))
	play("_use", [peer, crew, took, give == "" or has_room(hand, give)])
	var ach := str(row().get("achievement", ""))
	if took and ach != "":
		var sync := LevelSync.of(self)
		if sync:
			sync.unlock_for([peer], ach)


## Every machine: `peer`, playing `crew`, used it (`room`: for what it hands over).
func _use(peer: int, crew: String, took: bool, room := true) -> void:
	last_line = "" if heard.has(crew) else line_for(crew)
	if last_line != "":
		heard[crew] = true
	if took:
		var cost := str(row().get("costs", ""))
		if cost != "":
			_take(peer, cost)
		if left > 0:
			left -= 1
			if left == 0 and gone_when_empty:
				_hide()
		var give := str(row().get("gives", ""))
		if give != "":
			if room:
				if is_mine(peer):
					_give(peer, give)
			else:
				_left += 1
				var g := GearPickup.make(get_parent(), give, _aim_at() + Vector3(0.15 * (_left % 3), 0, 0))
				g.name = "%s_%s_%d" % [name, give, _left]
		if is_mine(peer):
			refresh(level_of(self).get("player") if level_of(self) else null, str(row().get("effect", "")))
	_sound_for(peer, kind)
	var lvl := level_of(self)
	var hud = lvl.get("hud") if lvl else null
	if last_line != "" and hud and hud.has_method("say"):
		# Its subtitle waits for a quiet moment; the take, once recorded, starts with it.
		hud.say(_name_of(peer), last_line, -1.0, HUD.Turn.CAN_WAIT, func() -> float: return _play_take(crew))
	used_by.emit(peer, crew, took)


## What eating or drinking does for `player` (this machine's own; call it there,
## inside the floor's sync.event): `effect` "drink" or "snack". Any floor's own
## food or drink (floor G's coffee machine) uses it, so the numbers live here.
static func refresh(player: Node, effect: String) -> void:
	if player == null or effect == "":
		return
	if player.get("downed"):
		return
	match effect:
		"drink":
			player.stamina = Player.STAMINA_MAX
			player.winded = false
			var tree := player.get_tree()
			var game := tree.root.get_node_or_null("Game") if tree else null
			if not (game and game.hard_mode) and player.health > 0.0:
				player.health = minf(PlayerCombat.MAX_HEALTH, player.health + DRINK_HEALTH)
				if player.get("hud"):
					player.hud.damage_flash(player.health)
		"snack":
			player.stamina = minf(Player.STAMINA_MAX, player.stamina + SNACK_STAMINA)
			if player.stamina >= Player.STAMINA_WINDED_UNTIL:
				player.winded = false


## Where it's aimed at, in its parent's space: where it leaves what it hands over.
func _aim_at() -> Vector3:
	for c in get_children():
		if c is CollisionShape3D:
			return position + (c as CollisionShape3D).position
	return position


func _hide() -> void:
	for c in find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).visible = false


func _play_take(crew: String) -> float:
	if not is_inside_tree():
		return 0.0
	if _voice == null:
		_voice = Voice.new()
		_voice.name = "Voice"
		add_child(_voice)
	return _voice.play_prop(crew, prop)


func _name_of(peer: int) -> String:
	var net := get_node_or_null("/root/Net")
	return str(net.display_name(peer)) if net and net.has_method("display_name") else "You"
