class_name PropUse
extends KitPiece
## A prop with a use (Augustine 2026-12-11: everything has a purpose and feels
## immersive): the boss's coffee, a stress ball, a desk toy. E uses it, and the
## one who pressed reacts in their own character's way (PropUses: a line per crew,
## a shared one for the rest). Some crew take it and some won't. It can be used up,
## and taking it can earn an achievement for the one who did, never the crew.
## Co-op: as every kit piece (KitPiece): the host decides, every machine plays it out.

## Every machine: player `peer_id`, playing `crew`, used it, and took it or refused.
## The hook for an animation or a voiced line.
signal used_by(peer_id: int, crew: String, took: bool)

## Its row in PropUses (its prompt, lines, who refuses, sound, achievement).
var prop_type := ""
## Used up: it offers nothing more (no words saying it's gone).
var spent := false
## The line it last said, on this machine.
var last_line := ""
## The table it reads (PropUses.TYPES unless a test gives its own).
var table: Dictionary = {}


static func make(parent: Node, id: String, type_name: String, aim_at: Vector3, aim: Vector3, rows: Dictionary = {}) -> PropUse:
	var u := PropUse.new()
	u.name = "Use_" + id
	u.prop_type = type_name
	u.table = rows if not rows.is_empty() else PropUses.TYPES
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


func row() -> Dictionary:
	return table.get(prop_type, {})


func prompt_for(_hand: Dictionary) -> String:
	return "" if spent else str(row().get("prompt", ""))


func can_use(_hand: Dictionary) -> bool:
	return not spent and not row().is_empty()


## Whether `crew` takes it (drinks the coffee) or refuses.
func takes(crew: String) -> bool:
	return not (row().get("refuse", []) as Array).has(crew)


## What `crew` says, taking it or not: their own line, else the shared one.
func line_for(crew: String) -> String:
	var lines: Dictionary = row().get("lines", {})
	if lines.has(crew):
		return str(lines[crew])
	return str(lines.get("" if takes(crew) else "-", lines.get("", "")))


func decide(peer: int, hand: Dictionary) -> void:
	var crew := str(hand.get("crew", ""))
	var took := takes(crew)
	play("_use", [peer, crew, took])
	var ach := str(row().get("achievement", ""))
	if took and ach != "":
		var sync := LevelSync.of(self)
		if sync:
			sync.unlock_for([peer], ach)


## Every machine: `peer`, playing `crew`, used it.
func _use(peer: int, crew: String, took: bool) -> void:
	if spent:
		return
	last_line = line_for(crew)
	if took and row().get("consume", false):
		spent = true
		for c in find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visible = false
	_sound_for(peer, kind)
	var lvl := level_of(self)
	if last_line != "" and lvl and lvl.get("hud"):
		lvl.hud.notice(last_line, 3.0)
	used_by.emit(peer, crew, took)
