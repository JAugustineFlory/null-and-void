class_name CharacterLooks
extends RefCounted
## What each character wears. CharacterRig.build(parent, CharacterLooks.rourke())
## turns one of these into a body. Every key is optional; missing ones fall back
## to `base()`.


static func base() -> Dictionary:
	return {
		"name": "",
		"height": 1.0,  # scale on the whole body
		"build": 1.0,  # shoulder and waist width
		"shape": {},  # region -> how much thicker its flesh is (SkinnedBody.REGIONS), 1 = as modelled
		"stoop": 0.0,  # how far the upper back rounds forward (radians), with the head kept level
		"skin": Color(0.8, 0.64, 0.52),
		"hair": Color(0.2, 0.15, 0.1),
		"hair_style": "short",  # short, long, bald, cap
		"shirt": Color(0.6, 0.6, 0.6),
		"sleeves": "short",  # short, long
		"pants": Color(0.2, 0.2, 0.22),
		"shoes": Color(0.08, 0.07, 0.07),
		"jacket": null,  # a Color adds an open jacket over the shirt
		"coat": false,  # with a jacket: make it knee-length (lab coat)
		"badge": false,  # clip-on ID badge
		"badge_skin": "",  # the badge slot's card in place of the plain one: "vis07_torn" (Vis07Badge)
		"lanyard": null,  # a Color adds a lanyard
		"glasses": false,
		"mustache": null,  # a Color adds one
		"logo": null,  # a Color adds a chest logo patch
		"belt_radio": false,  # walkie on the belt
		"body": 1,  # body type: 1 (straighter, broader shoulders) or 2 (narrower shoulders, waist and hips)
		"lips": null,  # a Color adds lipstick
		"earrings": null,  # a Color adds small stud earrings
		"shoulder_pads": false,  # with a jacket: squarer 90s shoulders
		"collar": false,  # a shirt collar (polo, blouse); hidden under a jacket
		"headwear": null,  # cap, beanie, hard_hat, mercer_cap or knight_helm; drawn over the hair
		"torn": false,  # torn clothes: the shirt and trousers ripped, sleeves, hem and cuffs ragged
		"readers": null,  # a Color adds half-moon reading glasses, low on the nose
		"jacket_closed": false,  # with a jacket: zipped up over the shirt
		"jacket_badge": null,  # with a jacket: a Color adds a metal shield on the chest (security)
		"high_tops": false,  # basketball high-tops instead of work shoes
		"headwear_color": Color(0.2, 0.2, 0.22),
	}


## Skin tones a player can pick, lightest to deepest.
const SKIN_TONES: Array[Color] = [
	Color(0.96, 0.82, 0.72), Color(0.9, 0.73, 0.6), Color(0.84, 0.66, 0.52), Color(0.74, 0.56, 0.42),
	Color(0.62, 0.45, 0.32), Color(0.52, 0.36, 0.25), Color(0.42, 0.29, 0.2), Color(0.32, 0.22, 0.16),
]
const BODY_TYPES := [1, 2]


## One of the IT crew. `index` 0-5 picks their polo color and a few details,
## so six players never look the same. `picks` overrides what the player chose
## in the lobby: {"body": 1 or 2, "skin": an index into SKIN_TONES}.
static func crew(index: int, picks: Dictionary = {}) -> Dictionary:
	var skins := [Color(0.85, 0.68, 0.56), Color(0.55, 0.38, 0.27), Color(0.9, 0.75, 0.62),
		Color(0.4, 0.27, 0.19), Color(0.74, 0.56, 0.42), Color(0.95, 0.8, 0.7)]
	var hairs := [Color(0.18, 0.12, 0.08), Color(0.05, 0.04, 0.04), Color(0.55, 0.38, 0.2),
		Color(0.08, 0.06, 0.05), Color(0.3, 0.2, 0.12), Color(0.7, 0.55, 0.3)]
	var styles := ["short", "cap", "long", "short", "bald", "long"]
	var i := posmod(index, ArtPalette.CREW_COLORS.size())
	var look := base()
	look.merge({
		"name": "Crew %d" % (i + 1),
		"build": [1.0, 1.08, 0.94, 1.12, 1.0, 0.92][i],
		"skin": skins[i],
		"hair": hairs[i],
		"hair_style": styles[i],
		"shirt": ArtPalette.CREW_COLORS[i],
		"pants": Color(0.17, 0.18, 0.2) if i % 2 == 0 else Color(0.33, 0.29, 0.22),
		"logo": Color(0.95, 0.95, 0.92),
		"glasses": i == 2 or i == 5,
		"belt_radio": true,
	}, true)
	if picks.has("body") and int(picks.body) in BODY_TYPES:
		look.body = int(picks.body)
		if look.body == 2:
			look.build = minf(look.build, 1.0)
	if picks.has("skin"):
		look.skin = SKIN_TONES[clampi(int(picks.skin), 0, SKIN_TONES.size() - 1)]
	return look


## Each playable crew member's own build (PlayableCrew slugs), from their bios
## (script/drafts/playable-crew.md, approved 2026-10-20): height is a scale on
## the model (body 1 is 1.81 m, body 2 1.77 m tall), build its width, shape the
## flesh round each region (see SkinnedBody.REGIONS), stoop the round of the
## upper back. Colours, clothes and names stay the player's.
const CREW_BODIES := {
	# Ex-cable installer, 30s: average height, wiry, strong arms from pulling cable.
	"dana": {"height": 0.96, "build": 0.97, "shape": {"arms": 1.08, "belly": 0.92}},
	# Phone-repair kiosk, 20s: "I'm tiny." Short and slight.
	"priya": {"height": 0.875, "build": 0.9, "shape": {"arms": 0.92, "legs": 0.94, "belly": 0.9}},
	# School office manager, 30s: medium height, soft and curvy.
	"rosa": {"height": 0.925, "build": 1.05, "shape": {"hips": 1.14, "legs": 1.08, "belly": 1.1, "chest": 1.06}},
	# Courier and free-runner, 20s: tall, lean, runner's legs.
	"kit": {"height": 0.99, "build": 0.93, "shape": {"legs": 1.08, "belly": 0.86}},
	# Ham-radio operator, 60s: short, soft, rounded shoulders.
	"june": {"height": 0.905, "build": 1.02, "shape": {"belly": 1.16, "hips": 1.08, "arms": 1.04, "legs": 0.96}, "stoop": 0.3},
	# Ex-barista, 30s: small and slight.
	"mei": {"height": 0.915, "build": 0.93, "shape": {"arms": 0.95, "belly": 0.92}},
	# Ex-mall security, 40s: tall and heavyset, a guard's gut.
	"marcus": {"height": 1.01, "build": 1.1, "shape": {"belly": 1.28, "chest": 1.1, "neck": 1.12, "arms": 1.06}, "stoop": 0.05},
	# Gamer, 20s: lanky and thin, a desk slouch.
	"theo": {"height": 0.985, "build": 0.9, "shape": {"arms": 0.88, "legs": 0.92, "chest": 0.92, "belly": 0.94}, "stoop": 0.15},
	# Professional mover, 30s: big and strong.
	"sam": {"height": 1.065, "build": 1.16, "shape": {"chest": 1.12, "arms": 1.14, "legs": 1.08, "neck": 1.12, "belly": 1.04}},
	# Handyman, 50s: short and stocky, a round belly.
	"luis": {"height": 0.94, "build": 1.1, "shape": {"belly": 1.3, "chest": 1.04, "arms": 1.06, "neck": 1.08}, "stoop": 0.1},
	# Startup dropout, 20s: average and slim.
	"ike": {"height": 0.965, "build": 0.95, "shape": {"arms": 0.95, "belly": 0.94}},
	# Power-company lineman, 30s: tall and rangy, climber's arms and shoulders.
	"walt": {"height": 1.04, "build": 1.02, "shape": {"arms": 1.08, "neck": 1.05, "belly": 0.94}},
}


## Player customisation. A loadout is {slot: {"item": id, "color": Color}} plus
## "name", "crew" (the chosen character's PlayableCrew slug: their build, from
## CREW_BODIES), "body" (1 or 2, from the chosen character) and "skin" (a
## SKIN_TONES index). Every item's color tints it. Unlockable items add ids to a slot,
## never new slots; each slot holds one item so the rig stays in budget.
## The first id in each list is the default; "none" leaves the slot empty.
const SLOTS := {
	"hair": ["short", "long", "bob", "bald"],
	"head": ["none", "cap", "beanie", "hard_hat", "mercer_cap", "knight_helm"],
	"top": ["polo", "tee", "longsleeve", "blouse", "byte_right_polo", "torn_clothes"],
	"jacket": ["none", "jacket", "blazer", "coat", "security", "press"],
	"legs": ["pants"],
	"feet": ["shoes", "high_tops"],
	"face": ["none", "glasses", "mustache", "reading_glasses"],
	"ears": ["none", "studs"],
	"belt": ["radio", "none"],
	"badge": ["none", "vis07_torn"],  # a card clipped where a badge goes, worn all the way up
}
## Skins for things the player holds rather than wears (applied by HeldItems
## and the terminal, not the rig).
## "sticker" and "clip" are add-ons on the notebook's cover, shown with any cover.
## "screen" is the glass behind the terminal's text (TerminalLook.SCREENS).
const TOOL_SLOTS := ["flashlight", "walkie", "notebook", "sticker", "clip", "terminal", "screen"]
## The tool items Graphics can draw, the default first.
const TOOL_ITEMS := {
	"flashlight": ["standard", "night_shift", "somebodys"],
	"walkie": ["standard", "gold", "night_shift"],
	"notebook": ["spiral", "easy_sql", "ledger", "haunted_past"],
	"sticker": ["none", "archive_label", "records_tab"],
	"clip": ["none", "mercer_floppy", "pay_stub", "mercer_tape"],
	"terminal": ["phosphor", "amber", "paper_white", "microfiche", "greenbar", "night_shift", "highlighter", "blueprint"],
	"screen": ["black", "graphite", "deep_blue", "oxblood", "paper", "night_shift"],
}
## Tool items that are a finish, not a tint: they always draw in this color,
## whatever color the player picked.
const FIXED_COLORS := {
	"walkie/gold": Color(0.95, 0.76, 0.33),
	"notebook/easy_sql": Color(0.05, 0.55, 0.6),  # the book's teal (ArtKit.easy_sql_book)
	"terminal/amber": Color(1.0, 0.68, 0.18),
	"terminal/paper_white": Color(0.9, 0.92, 0.95),  # a white phosphor, for typing every word yourself
	# B2's night shift: Ines Oyelaran (Records) and Tomas Lindqvist (Payroll).
	"terminal/microfiche": Color(0.56, 0.82, 1.0),  # Ines: a fiche reader's cold blue-white
	"terminal/greenbar": Color(0.93, 0.96, 0.84),  # Tomas: the payroll run's greenbar paper
	"terminal/night_shift": Color(0.76, 0.68, 1.0),  # both: the lavender of the small hours
	# Text themes and screens (TerminalLook): each draws its own colors.
	"terminal/highlighter": Color(0.9, 0.9, 0.9),
	"terminal/blueprint": Color(0.86, 0.91, 1.0),
	"screen/black": Color(0.015, 0.04, 0.02),
	"screen/graphite": Color(0.1, 0.1, 0.11),
	"screen/deep_blue": Color(0.02, 0.06, 0.2),
	"screen/oxblood": Color(0.16, 0.03, 0.04),
	"screen/paper": Color(0.9, 0.89, 0.84),
	"screen/night_shift": Color(0.06, 0.04, 0.13),
	"flashlight/night_shift": Color(0.45, 0.55, 0.7),  # their staff shirts' blue
	"badge/vis07_torn": Vis07Badge.CREAM,  # a printed card: its own colors
	"flashlight/somebodys": Color(0.07, 0.07, 0.08),  # plain black rubber, left in floor G's capped duct
	"walkie/night_shift": Color(0.25, 0.26, 0.31),  # their slate slacks, a cream band (HeldItems)
	"notebook/ledger": Color(0.13, 0.29, 0.21),  # Tomas's bottle-green payroll ledger
	"sticker/records_tab": Color(0.88, 0.86, 0.78),  # Ines's records-room index card
	"clip/pay_stub": Color(0.93, 0.96, 0.88),  # Tomas's pay stub, greenbar paper
	"notebook/haunted_past": Color(0.1, 0.09, 0.1),  # a black cover, two names struck out
}
## A good first color for an item when the player picks it (the lobby may use
## it); items not listed start in SLOT_COLORS.
const ITEM_COLORS := {
	"head/mercer_cap": Color(0.36, 0.38, 0.27),  # faded olive
	"head/knight_helm": Color(0.6, 0.62, 0.64),  # plain steel
	"top/torn_clothes": Color(0.6, 0.55, 0.46),  # what's left of a work shirt
	"top/byte_right_polo": Color(0.93, 0.93, 0.9),
	"jacket/security": Color(0.2, 0.24, 0.32),
	"jacket/press": Color(0.55, 0.48, 0.34),  # khaki field jacket
	"feet/high_tops": Color(0.92, 0.92, 0.9),
	"face/reading_glasses": Color(0.72, 0.58, 0.3),  # thin gold wire
}
const SLOT_COLORS := {
	"hair": Color(0.2, 0.15, 0.1), "head": Color(0.2, 0.25, 0.45), "top": Color(0.6, 0.6, 0.6),
	"jacket": Color(0.17, 0.21, 0.31), "legs": Color(0.2, 0.2, 0.22), "feet": Color(0.08, 0.07, 0.07),
	"face": Color(0.12, 0.1, 0.1), "ears": Color(0.85, 0.75, 0.4), "belt": ArtPalette.DARK_PLASTIC,
	"badge": Vis07Badge.CREAM,
}


## The color a player picked for a held tool (TOOL_SLOTS), or null when the look
## has none. Co-op copies the loadout's tool entries onto the look as `tools`.
static func tool_color(look: Dictionary, slot: String) -> Variant:
	var tools = look.get("tools")
	if tools is Dictionary and tools.get(slot) is Dictionary:
		return tool_skin(slot, tools[slot])
	return null


## The item a player picked for a held tool, or the slot's default.
static func tool_item(look: Dictionary, slot: String) -> String:
	var tools = look.get("tools")
	var item: String = str(tools[slot].get("item", "")) if tools is Dictionary and tools.get(slot) is Dictionary else ""
	return item if item in TOOL_ITEMS.get(slot, []) else TOOL_ITEMS.get(slot, [""])[0]


## The color a tool loadout entry ({item, color}) draws in: a fixed finish
## (FIXED_COLORS) wins over the picked color. null when neither is set.
static func tool_skin(slot: String, entry: Dictionary) -> Variant:
	var fixed = FIXED_COLORS.get("%s/%s" % [slot, entry.get("item", "")])
	if fixed is Color:
		return fixed
	return entry.color if entry.get("color") is Color else null


## The phosphor color a terminal loadout entry draws in (amber, or the picked tint).
static func terminal_skin(entry: Variant) -> Color:
	var c = tool_skin("terminal", entry if entry is Dictionary else {})
	return c if c is Color else TerminalScreen.PHOSPHOR


## A customised player look from a loadout (see SLOTS). Unknown items and
## missing slots fall back to that slot's default.
static func outfit(slots: Dictionary) -> Dictionary:
	var look := base()
	look.name = str(slots.get("name", ""))
	look.crew = str(slots.get("crew", ""))  # who they play: their build, strength and footsteps
	look.body = int(slots.get("body", 1)) if int(slots.get("body", 1)) in BODY_TYPES else 1
	if look.body == 2:
		look.build = 0.95
	var crew: Dictionary = CREW_BODIES.get(str(slots.get("crew", "")), {})
	look.merge(crew.duplicate(true), true)  # their own height and build
	look.skin = SKIN_TONES[clampi(int(slots.get("skin", 2)), 0, SKIN_TONES.size() - 1)]
	look.logo = Color(0.95, 0.95, 0.92)
	var pick := func(slot: String) -> Array:
		var entry = slots.get(slot, {})
		var item: String = str(entry.get("item", "")) if entry is Dictionary else ""
		if not item in SLOTS[slot]:
			item = SLOTS[slot][0]
		var color = entry.get("color") if entry is Dictionary else null
		return [item, color if color is Color else SLOT_COLORS[slot]]
	var hair: Array = pick.call("hair")
	look.hair_style = hair[0]
	look.hair = hair[1]
	var head: Array = pick.call("head")
	if head[0] != "none":
		look.headwear = head[0]
		look.headwear_color = head[1]
	var top: Array = pick.call("top")
	look.shirt = top[1]
	look.sleeves = "long" if top[0] in ["longsleeve", "blouse"] else "short"
	look.collar = top[0] in ["polo", "blouse", "byte_right_polo"]
	if top[0] == "byte_right_polo":
		look.logo = ArtPalette.BYTERIGHT_BLUE
	look.torn = top[0] == "torn_clothes"  # the trousers go with it, in their own color
	if look.torn:
		look.logo = null  # whatever shirt it was, its patch is long gone
	var jacket: Array = pick.call("jacket")
	if jacket[0] != "none":
		look.jacket = jacket[1]
		look.coat = jacket[0] == "coat"
		look.shoulder_pads = jacket[0] in ["blazer", "security"]
		look.logo = null  # the polo's patch is under the jacket
		look.jacket_closed = jacket[0] in ["security", "press"]
		if jacket[0] == "security":
			look.jacket_badge = ArtPalette.HALCYON_GOLD
		elif jacket[0] == "press":
			look.badge = true  # the press pass, clipped on
	look.pants = pick.call("legs")[1]
	var feet: Array = pick.call("feet")
	look.shoes = feet[1]
	look.high_tops = feet[0] == "high_tops"
	var face: Array = pick.call("face")
	if face[0] == "glasses":
		look.glasses = face[1]
	elif face[0] == "mustache":
		look.mustache = face[1]
	elif face[0] == "reading_glasses":
		look.readers = face[1]
	var ears: Array = pick.call("ears")
	if ears[0] == "studs":
		look.earrings = ears[1]
	look.belt_radio = pick.call("belt")[0] == "radio"
	var badge: Array = pick.call("badge")
	if badge[0] != "none":
		look.badge = true  # it takes the place of any card they were given
		look.badge_skin = badge[0]
	return look


## Maddison Kowalski, Byte-Right's CEO, around 40: mature, confident and upbeat.
## 1997 small-business-owner style: a raspberry blazer with 90s shoulders over a
## cream blouse, charcoal slacks, a glossy auburn bob, red lipstick, and the
## company pin on her lapel.
## `age` is 40 or 50 (Augustine is choosing): at 50 her auburn has gone a little
## silver and she wears reading glasses.
static func maddison(age: int = 40) -> Dictionary:
	var look := base()
	look.merge({
		"name": "Maddison",
		"body": 2,
		"height": 0.99,
		"build": 0.95,
		"skin": Color(0.88, 0.71, 0.6),
		"hair": Color(0.42, 0.17, 0.09),
		"hair_style": "bob",
		"shirt": Color(0.93, 0.89, 0.8),
		"sleeves": "long",
		"pants": Color(0.2, 0.2, 0.23),
		"shoes": Color(0.1, 0.05, 0.06),
		"jacket": Color(0.62, 0.12, 0.3),
		"shoulder_pads": true,
		"logo": ArtPalette.BYTERIGHT_BLUE,
		"lips": Color(0.66, 0.1, 0.16),
	}, true)
	if age >= 50:
		look.hair = Color(0.52, 0.34, 0.27)
		look.glasses = true
	return look


## Dale Rourke, facilities. Friendly, a bit heavy, navy work jacket, badge.
static func rourke() -> Dictionary:
	var look := base()
	look.merge({
		"name": "Rourke",
		"height": 1.04,
		"build": 1.15,
		"skin": Color(0.84, 0.66, 0.55),
		"hair": Color(0.45, 0.43, 0.4),
		"shirt": Color(0.78, 0.76, 0.7),
		"sleeves": "long",
		"pants": Color(0.45, 0.4, 0.3),
		"jacket": Color(0.17, 0.21, 0.31),
		"badge": true,
		"lanyard": ArtPalette.HALCYON_NAVY,
		"mustache": Color(0.4, 0.38, 0.35),
		"belt_radio": true,
	}, true)
	return look


## Dr. Vale. Lab coat over dark clothes, glasses.
static func vale() -> Dictionary:
	var look := base()
	look.merge({
		"name": "Vale",
		"height": 0.96,
		"build": 0.9,
		"skin": Color(0.7, 0.52, 0.4),
		"hair": Color(0.08, 0.06, 0.05),
		"hair_style": "long",
		"shirt": Color(0.2, 0.2, 0.24),
		"sleeves": "long",
		"pants": Color(0.12, 0.12, 0.14),
		"jacket": Color(0.9, 0.9, 0.88),
		"coat": true,
		"badge": true,
		"lanyard": ArtPalette.HALCYON_NAVY,
		"glasses": true,
	}, true)
	return look


## Mercer, the old lead engineer (photos, memories). Cardigan, glasses, grey.
static func mercer() -> Dictionary:
	var look := base()
	look.merge({
		"name": "Mercer",
		"height": 0.98,
		"skin": Color(0.86, 0.72, 0.62),
		"hair": Color(0.75, 0.75, 0.72),
		"hair_style": "bald",
		"shirt": Color(0.85, 0.83, 0.75),
		"sleeves": "long",
		"pants": Color(0.3, 0.28, 0.25),
		"jacket": Color(0.4, 0.3, 0.22),
		"glasses": true,
		"badge": true,
	}, true)
	return look


## The missing night guard (Level 2). Grey-blue uniform and cap.
static func night_guard() -> Dictionary:
	var look := base()
	look.merge({
		"name": "Night guard",
		"build": 1.05,
		"skin": Color(0.6, 0.44, 0.32),
		"hair_style": "cap",
		"hair": Color(0.15, 0.17, 0.22),  # cap color
		"shirt": Color(0.42, 0.48, 0.56),
		"sleeves": "long",
		"pants": Color(0.15, 0.17, 0.22),
		"badge": true,
		"logo": ArtPalette.HALCYON_GOLD,
		"belt_radio": true,
	}, true)
	return look
