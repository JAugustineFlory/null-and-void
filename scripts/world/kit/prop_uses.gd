class_name PropUses
extends RefCounted
## What each prop does when used (PropUse). Where the crew speak at a prop, its
## words (its prompt, each crew member's line, who refuses) are Voice's, in
## VoiceLines.PROPS and each crew member's `props`; a row here is the rest:
##   "prompt":      what it offers, for a prop nobody speaks at,
##   "sound":       its Sfx kind,
##   "achievement": earned by whoever takes it (an Achievements id), or absent,
##   "effect":      "drink" (full stamina, and on Normal PropUse.DRINK_HEALTH) or
##                  "snack" (PropUse.SNACK_STAMINA), or absent,
##   "costs":       an item taken from whoever uses it (they must carry it), or absent,
##   "gives":       an item handed to whoever takes it (into their hands if there's
##                  room, else left on the prop for anyone), or absent.
## How many uses a source holds is set where it's placed (PropUse.serves).
##
## Approved by Augustine 2026-12-14 19:49Z (plan/approvals/prop-reactions-draft.md).
## The boss's coffee is the pot in the ground floor's security post; its secret
## achievement goes only to a crew member who drinks it, and changes no stats. Its
## pot holds 3 cups for the crew (Augustine 2026-12-14 21:41Z): serves(3) where it's placed.
const TYPES := {
	"coffee": {"sound": "glass", "achievement": "secret:boss_coffee"},
	"phone": {"sound": "click"},
	"radio": {"sound": "switch"},
	"punch_clock": {"sound": "card"},
	# Food and drink (Augustine 2026-12-14 21:39Z; prompts approved word for word in
	# plan/approvals/prop-reactions-2-draft.md).
	"water_cooler": {"prompt": "Have some water", "sound": "glass", "effect": "drink", "gives": "paper_cup"},
	"snack_machine": {"prompt": "Buy a snack", "sound": "clunk", "effect": "snack"},
}
