class_name Cosmetics
extends RefCounted
## Everything a player can wear or carry, and how they unlock. A loadout is
## what one player picked:
##
##   {"crew": "kit", "body": 2, "skin": 3,
##    "hair": {"item": "long", "color": Color(...)}, ...one per worn slot,
##    "flashlight": {"item": "standard", "color": Color(...)}, ...one per tool}
##
## The crew member sets only the voice and body type. Worn slots are Graphics'
## CharacterLooks.SLOTS (CharacterLooks.outfit draws them); tools are
## CharacterLooks.TOOL_SLOTS, drawn by the held items and the terminal screen.
## Every color is free. Adding an item is one line in ITEMS; it shows in the
## lobby once Graphics can draw it (its id is in CharacterLooks.SLOTS).
##
## `unlock` says who owns an item: "default" (everyone), "achievement:<id>",
## "secret:<id>" or "purchase:<sku>". Locked items show in the lobby with their
## `hint`; secret ones stay hidden until owned (Augustine, 2026-10-20). Levels
## grant them with LevelSync.unlock_for(peer_ids, source) to the player who did
## the task or found the secret, or LevelSync.unlock(source) to everyone present
## for finishing a floor or an ending together.
## Graphics' CharacterLooks.ITEM_COLORS gives an item its first color when picked,
## and FIXED_COLORS items (amber terminal, gold walkie, Easy SQL cover) are a
## finish with no color to pick.

const WORN_SLOTS := ["hair", "head", "top", "jacket", "legs", "feet", "face", "ears", "belt", "badge"]
const TOOL_SLOTS := ["flashlight", "walkie", "notebook", "sticker", "clip", "terminal", "screen"]
## Add-ons on the notebook's cover, shown with any cover; "none" is the default.
const NOTEBOOK_ADDONS := ["sticker", "clip"]
const SLOT_NAMES := {
	"hair": "Hair", "head": "Hat", "top": "Top", "jacket": "Jacket", "legs": "Legs",
	"feet": "Shoes", "face": "Face", "ears": "Ears", "belt": "Belt", "badge": "Badge",
	"flashlight": "Flashlight", "walkie": "Walkie", "notebook": "Notebook",
	"sticker": "Sticker", "clip": "Clip", "terminal": "Text", "screen": "Screen",  # (Text, Screen: DRAFT)
}
## What the tools look like before anyone changes them.
const TOOL_COLORS := {
	"flashlight": Color(0.12, 0.12, 0.13), "walkie": Color(0.1, 0.1, 0.1),
	"notebook": NotebookView.COVER, "terminal": TerminalScreen.PHOSPHOR, "screen": TerminalLook.SCREENS.black,
	"sticker": Color(0.86, 0.8, 0.62), "clip": Color(0.12, 0.12, 0.14),
}

const ITEMS := [
	{"slot": "hair", "item": "short", "name": "Short", "unlock": "default"},
	{"slot": "hair", "item": "long", "name": "Long", "unlock": "default"},
	{"slot": "hair", "item": "bob", "name": "Bob", "unlock": "default"},
	{"slot": "hair", "item": "bald", "name": "Bald", "unlock": "default"},
	{"slot": "head", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "head", "item": "cap", "name": "Ball cap", "unlock": "default"},
	{"slot": "head", "item": "beanie", "name": "Beanie", "unlock": "default"},
	{"slot": "head", "item": "hard_hat", "name": "Hard hat", "unlock": "achievement:floor_g", "hint": "Finish the ground floor."},
	{"slot": "top", "item": "polo", "name": "Polo", "unlock": "default"},
	{"slot": "top", "item": "tee", "name": "T-shirt", "unlock": "default"},
	{"slot": "top", "item": "longsleeve", "name": "Long-sleeve shirt", "unlock": "default"},
	{"slot": "top", "item": "blouse", "name": "Blouse", "unlock": "default"},
	{"slot": "jacket", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "jacket", "item": "jacket", "name": "Work jacket", "unlock": "default"},
	{"slot": "jacket", "item": "blazer", "name": "Blazer", "unlock": "default"},
	{"slot": "jacket", "item": "coat", "name": "Long coat", "unlock": "default"},
	{"slot": "legs", "item": "pants", "name": "Trousers", "unlock": "default"},
	{"slot": "feet", "item": "shoes", "name": "Work shoes", "unlock": "default"},
	{"slot": "face", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "face", "item": "glasses", "name": "Glasses", "unlock": "default"},
	{"slot": "face", "item": "mustache", "name": "Mustache", "unlock": "default"},
	{"slot": "ears", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "ears", "item": "studs", "name": "Stud earrings", "unlock": "default"},
	{"slot": "belt", "item": "radio", "name": "Belt radio", "unlock": "default"},
	{"slot": "belt", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "badge", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "flashlight", "item": "standard", "name": "Standard", "unlock": "default"},
	{"slot": "walkie", "item": "standard", "name": "Standard", "unlock": "default"},
	{"slot": "notebook", "item": "spiral", "name": "Spiral", "unlock": "default"},
	{"slot": "terminal", "item": "phosphor", "name": "Phosphor", "unlock": "default"},
	{"slot": "screen", "item": "black", "name": "Black", "unlock": "default"},
	{"slot": "screen", "item": "graphite", "name": "Graphite", "unlock": "default"},
	# The first unlocks (Augustine, 2026-10-20 23:24Z; plan/approvals/unlocks.md).
	{"slot": "notebook", "item": "easy_sql", "name": "Easy SQL cover", "unlock": "achievement:book_easy_sql",
		"hint": "Pick up the crew's first book."},
	{"slot": "face", "item": "reading_glasses", "name": "Reading glasses", "unlock": "achievement:easy_sql_half", "hint": "Finish half of Easy SQL."},
	{"slot": "top", "item": "byte_right_polo", "name": "Byte-Right polo", "unlock": "achievement:easy_sql_done", "hint": "Finish every chapter of Easy SQL."},
	{"slot": "feet", "item": "high_tops", "name": "High-tops", "unlock": "achievement:first_block", "hint": "Block a hit in a real fight."},
	{"slot": "terminal", "item": "amber", "name": "Amber", "unlock": "achievement:floor_14", "hint": "Finish floor 14."},
	{"slot": "jacket", "item": "security", "name": "Security jacket", "unlock": "achievement:floor_22", "hint": "Finish floor 22."},
	{"slot": "head", "item": "mercer_cap", "name": "Mercer's cap", "unlock": "secret:mercer_vent_tape"},
	{"slot": "walkie", "item": "gold", "name": "Gold", "unlock": "secret:roster_thu"},
	{"slot": "jacket", "item": "press", "name": "Press jacket", "unlock": "secret:ending_news"},
	# Floor G's capped duct (Augustine 2026-12-15 22:44Z, plan/approvals/floor-g-eggs-draft.md).
	# Nobody's by name, on purpose.
	{"slot": "flashlight", "item": "somebodys", "name": "Somebody's flashlight", "unlock": "secret:dead_end"},
	# Floor 22's confiscation cage (Lost Property): a torn visitor badge (W32, approved
	# by Augustine 2026-12-24). The "badge" slot is Graphics' to draw; until it is in
	# CharacterLooks.SLOTS the skin is owned but not shown.
	{"slot": "badge", "item": "vis07_torn", "name": "VIS-07 (torn)", "unlock": "secret:lost_property"},
	{"slot": "sticker", "item": "none", "name": "None", "unlock": "default"},
	{"slot": "clip", "item": "none", "name": "None", "unlock": "default"},
	# Floor 18 (Augustine, 2026-10-21 11:27Z; plan/approvals/l3-text.md): an archive box label
	# stuck on the notebook, and a 3.5" disk clipped to it, on any cover (11:44Z).
	{"slot": "sticker", "item": "archive_label", "name": "Archive box label", "unlock": "achievement:floor_18", "hint": "Finish floor 18."},
	{"slot": "clip", "item": "mercer_floppy", "name": "Mercer's floppy", "unlock": "secret:mercer_floppy_1"},
	# Floor 14's (Augustine 2026-12-17 15:16Z, plan/approvals/floor-14-tape-robot-draft.md):
	# the DAT cartridge out of the tape robot, clipped on the same way.
	{"slot": "clip", "item": "mercer_tape", "name": "Tape marked H.M.", "unlock": "secret:mercer_robot_tape"},
	# B2's night shift (Augustine, 2026-11-06 17:47Z-17:49Z; plan/approvals/l7-text.md):
	# everyone present earns them, since the crew beats the floor together. Ines
	# (Records) and Tomas (Payroll) each give their terminal theme when they alone live;
	# both alive gives a combined terminal theme and a theme for every other tool slot,
	# never their own two (play it again for those); both lost gives Haunted Past.
	# The terminal's word buttons: every Easy SQL word typed 3 times (achievement name
	# approved by Augustine 2026-11-05; the skin's name and hint DRAFT).
	{"slot": "terminal", "item": "paper_white", "name": "Paper white", "unlock": "achievement:look_no_buttons",
		"hint": "Type every word in Easy SQL yourself."},
	{"slot": "terminal", "item": "microfiche", "name": "Microfiche", "unlock": "achievement:b2_ines_only",
		"hint": "Leave floor B2 with Ines, and only Ines."},
	{"slot": "terminal", "item": "greenbar", "name": "Greenbar", "unlock": "achievement:b2_tomas_only",
		"hint": "Leave floor B2 with Tomas, and only Tomas."},
	{"slot": "terminal", "item": "night_shift", "name": "Night shift", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "flashlight", "item": "night_shift", "name": "Night-shift torch", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "walkie", "item": "night_shift", "name": "Night-shift handset", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "notebook", "item": "ledger", "name": "Payroll ledger", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "sticker", "item": "records_tab", "name": "Records tab", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "clip", "item": "pay_stub", "name": "Tomas's pay stub", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "notebook", "item": "haunted_past", "name": "Haunted Past", "unlock": "achievement:b2_both_lost",
		"hint": "Leave floor B2 without Ines or Tomas."},
	# The Hard Way: finish the game on Hard, alive (Augustine, 2026-11-18 15:25Z: "torn
	# clothes and a knight's helmet"); names approved 15:35Z (the clothes are "The Hard Way").
	{"slot": "head", "item": "knight_helm", "name": "Knight's Helmet", "unlock": "achievement:hard_game",
		"hint": "Finish the game on Hard, alive."},
	{"slot": "top", "item": "torn_clothes", "name": "The Hard Way", "unlock": "achievement:hard_game",
		"hint": "Finish the game on Hard, alive."},
	# Terminal looks, v0.10 (plan/overhaul-v0.10.md 5; names and hints DRAFT, for Augustine).
	{"slot": "screen", "item": "deep_blue", "name": "Deep blue", "unlock": "achievement:floor_g", "hint": "Finish the ground floor."},
	{"slot": "screen", "item": "oxblood", "name": "Oxblood", "unlock": "achievement:hard_floor",
		"hint": "Clear a floor on Hard and live through it."},
	{"slot": "screen", "item": "paper", "name": "Paper", "unlock": "achievement:look_no_buttons",
		"hint": "Type every word in Easy SQL yourself."},
	{"slot": "screen", "item": "night_shift", "name": "Night shift", "unlock": "achievement:b2_both_saved",
		"hint": "Leave floor B2 with Ines and Tomas both."},
	{"slot": "terminal", "item": "highlighter", "name": "Highlighter", "unlock": "achievement:easy_sql_done",
		"hint": "Finish every chapter of Easy SQL."},
	{"slot": "terminal", "item": "blueprint", "name": "Blueprint", "unlock": "achievement:floor_18", "hint": "Finish floor 18."},
]

## The catalogue in use: ITEMS, unless a test swaps in its own (reset() puts it back).
static var catalogue: Array = ITEMS.duplicate(true)


static func reset() -> void:
	catalogue = ITEMS.duplicate(true)


static func all_slots() -> Array:
	return WORN_SLOTS + TOOL_SLOTS


static func key(slot: String, item: String) -> String:
	return "%s/%s" % [slot, item]


## One item's entry ({slot, item, name, unlock, hint}), or {}.
static func info(slot: String, item: String) -> Dictionary:
	for it in catalogue:
		if it.slot == slot and it.item == item:
			return it
	return {}


## The items in `slot` that can be drawn now, in catalogue order.
static func items_in(slot: String) -> Array:
	return catalogue.filter(func(it): return it.slot == slot and drawable(slot, it.item))


static func drawable(slot: String, item: String) -> bool:
	if slot in NOTEBOOK_ADDONS and item == "none":
		return true  # nothing to draw
	if CharacterLooks.SLOTS.has(slot):
		return item in CharacterLooks.SLOTS[slot]
	return item in CharacterLooks.TOOL_ITEMS.get(slot, [])


## A finish drawn in its own color (CharacterLooks.FIXED_COLORS): nothing to pick.
static func fixed_color(slot: String, item: String) -> bool:
	return CharacterLooks.FIXED_COLORS.has(key(slot, item))


static func is_secret(it: Dictionary) -> bool:
	return str(it.get("unlock", "")).begins_with("secret:")


## The items `source` ("achievement:<id>", "secret:<id>" or "purchase:<sku>") unlocks.
static func unlocked_by(source: String) -> Array:
	return catalogue.filter(func(it): return it.get("unlock", "") == source)


## What player number `index` (0 = host) wears until they change it, so
## teammates who never open the picker still look different.
static func default_loadout(index: int) -> Dictionary:
	var i := posmod(index, ArtPalette.CREW_COLORS.size())
	var hairs := [Color(0.18, 0.12, 0.08), Color(0.05, 0.04, 0.04), Color(0.55, 0.38, 0.2),
		Color(0.08, 0.06, 0.05), Color(0.3, 0.2, 0.12), Color(0.7, 0.55, 0.3)]
	var crew_slugs := PlayableCrew.slugs()
	var crew: String = crew_slugs[posmod(index, crew_slugs.size())]
	var out := {
		"crew": crew,
		"body": int(PlayableCrew.info(crew).body),
		"skin": [2, 5, 1, 6, 3, 0][i],
		"hair": {"item": ["short", "short", "long", "short", "bald", "long"][i], "color": hairs[i]},
		"head": {"item": "cap" if i == 1 else "none", "color": CharacterLooks.SLOT_COLORS.head},
		"top": {"item": "polo", "color": ArtPalette.CREW_COLORS[i]},
		"jacket": {"item": "none", "color": CharacterLooks.SLOT_COLORS.jacket},
		"legs": {"item": "pants", "color": Color(0.17, 0.18, 0.2) if i % 2 == 0 else Color(0.33, 0.29, 0.22)},
		"feet": {"item": "shoes", "color": CharacterLooks.SLOT_COLORS.feet},
		"face": {"item": "glasses" if i == 2 or i == 5 else "none", "color": CharacterLooks.SLOT_COLORS.face},
		"ears": {"item": "none", "color": CharacterLooks.SLOT_COLORS.ears},
		"belt": {"item": "radio", "color": CharacterLooks.SLOT_COLORS.belt},
		"badge": {"item": "none", "color": CharacterLooks.SLOT_COLORS.badge},
	}
	for slot in TOOL_SLOTS:
		out[slot] = {"item": items_in(slot)[0].item, "color": TOOL_COLORS[slot]}
	return out


## Only the valid parts of `choice`: a crew slug, a skin index, and per slot an
## item in the catalogue and/or a color. With `owner` (a Profile), items they
## don't own are dropped too. What's left is still a partial loadout.
static func trim(choice: Dictionary, owner: Object = null) -> Dictionary:
	var out := {}
	if not PlayableCrew.info(str(choice.get("crew", ""))).is_empty():
		out.crew = str(choice.crew)
	var skin = choice.get("skin")
	if (skin is int or skin is float) and int(skin) >= 0 and int(skin) < CharacterLooks.SKIN_TONES.size():
		out.skin = int(skin)
	for slot in all_slots():
		var e = choice.get(slot)
		if not e is Dictionary:
			continue
		var part := {}
		var item = e.get("item")
		if item is String and not info(slot, item).is_empty() and (owner == null or owner.has_item(key(slot, item))):
			part.item = item
		var color = e.get("color")
		if color is Color:
			part.color = Color(clampf(color.r, 0, 1), clampf(color.g, 0, 1), clampf(color.b, 0, 1))
		if not part.is_empty():
			out[slot] = part
	return out


## A whole loadout: what's valid in `choice`, the rest from default_loadout(index).
static func clean(choice: Dictionary, index: int) -> Dictionary:
	var out := merge(default_loadout(index), trim(choice))
	out.body = int(PlayableCrew.info(out.crew).body)
	return out


## `change` laid over `loadout`, slot by slot: {"top": {"color": c}} keeps the top's item.
static func merge(loadout: Dictionary, change: Dictionary) -> Dictionary:
	var out := loadout.duplicate(true)
	for k in change:
		if change[k] is Dictionary and out.get(k) is Dictionary:
			out[k].merge(change[k], true)
		else:
			out[k] = change[k].duplicate(true) if change[k] is Dictionary else change[k]
	return out
