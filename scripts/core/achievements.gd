class_name Achievements
extends RefCounted
## What a player can earn by name: achievements ("achievement:<id>") and found
## secrets ("secret:<id>"), the same ids that unlock Cosmetics items. Earning one
## shows "Achievement: <name>" (Net.earn), and the co-op lobby lists them.
## Secrets stay off the list until found. How to earn one is the hint of the
## item it unlocks, so the list never says more than the lobby already does.
##
## Names, the notice and the lobby tab: approved by Augustine 2026-10-21 12:25Z
## (plan/approvals/achievements-ui-text.md; "Filed under F" from l3-text.md).

const LIST := [
	{"id": "achievement:book_easy_sql", "name": "Required Reading"},
	{"id": "achievement:easy_sql_half", "name": "Halfway There"},
	{"id": "achievement:easy_sql_done", "name": "Cover to Cover"},
	{"id": "achievement:first_block", "name": "Not Today"},
	{"id": "achievement:floor_g", "name": "Signed In"},
	{"id": "achievement:floor_14", "name": "Back Online"},
	{"id": "achievement:floor_22", "name": "Shift Change"},
	{"id": "achievement:floor_18", "name": "Filed under F"},
	# Floor B2's night shift (DRAFT names, plan/approvals/l7-text.md; Augustine 2026-11-06).
	{"id": "achievement:b2_ines_only", "name": "Records Kept"},
	{"id": "achievement:b2_tomas_only", "name": "Paid in Full"},
	{"id": "achievement:b2_both_saved", "name": "Nobody Left Behind"},
	{"id": "achievement:b2_both_lost", "name": "Remember Those Left Behind"},
	# The terminal's word buttons (names approved by Augustine 2026-11-05 00:43Z; how to
	# earn them DRAFT, plan/approvals/keyword-buttons-text.md).
	{"id": "achievement:no_training_wheels", "name": "No More Training Wheels", "hint": "Use a word enough that its button comes off."},
	{"id": "achievement:look_no_buttons", "name": "Look, No Buttons"},
	# Hard mode (plan/hard-mode.md; Augustine 2026-11-18). "I think I found the way
	# out!" is his own; the other names, and every hint, are DRAFT, waiting for his OK.
	{"id": "achievement:way_out", "name": "I think I found the way out!", "hint": "On Hard, fall out of the building."},
	{"id": "achievement:hard_floor", "name": "Still Breathing", "hint": "Clear a floor on Hard and live through it."},
	{"id": "achievement:hard_floor_all", "name": "All Accounted For", "hint": "Clear a floor on Hard with nobody dying."},
	{"id": "achievement:hard_watch_only", "name": "Not a Word", "hint": "Clear a floor on Hard with the dead kept silent, and live through it."},
	{"id": "achievement:hard_game", "name": "The Hard Way", "hint": "Finish the game on Hard, alive."},
	# Co-op's: a dead player who leaves and comes back (name: Augustine, plan/hard-mode.md 10.3; hint approved 2026-11-18 01:28Z).
	{"id": "achievement:nice_try", "name": "Nice Try", "hint": "Die on Hard, leave, and come back to watch."},
	{"id": "secret:mercer_vent_tape", "name": "Mercer's Tape"},
	{"id": "secret:mercer_floppy_1", "name": "Mercer's First Disk"},
	{"id": "secret:roster_thu", "name": "Thursday, Apparently"},
	{"id": "secret:ending_news", "name": "Breaking News"},
	# The boss's coffee (Augustine 2026-12-14 19:49Z, plan/approvals/prop-reactions-draft.md):
	# only a crew member who drinks it earns it. Its hint shows once it's earned.
	{"id": "secret:boss_coffee", "name": "Drink the Boss's Coffee", "hint": "Help yourself to a cup that wasn't poured for you."},
	# Floor 10's limit lift (Augustine 2026-11-21: plan/approvals/puzzle-flow-floor-10.md, U72).
	{"id": "secret:security_through_obscurity", "name": "Security Through Obscurity"},
	# Floor 14's lift certificate, dated a day that never happened (Augustine 2026-12-14 19:49Z,
	# plan/approvals/floor-14-lobby-egg-draft.md): for whoever points at the date.
	{"id": "secret:leap_of_faith", "name": "Leap of Faith", "hint": "Notice a date that never happened."},
	# Floor 14's tape robot (Augustine 2026-12-17 15:16Z, plan/approvals/floor-14-tape-robot-draft.md):
	# whoever is in the tape library while Mercer's second tape plays.
	{"id": "secret:mercer_robot_tape", "name": "Do Not Recycle", "hint": "Get a tape back that the robot was never going to give up."},
	# Floor G's easter eggs (Augustine 2026-12-15 22:44Z, plan/approvals/floor-g-eggs-draft.md).
	# Receiving's scale: everybody on the deck when the needle hits the pin.
	{"id": "secret:off_the_scale", "name": "Off the Scale", "hint": "Pin the needle on the receiving scale."},
	# The paper airplane: whoever throws it from the top of the lobby's sign wall.
	{"id": "secret:cleared_for_takeoff", "name": "Cleared for Takeoff", "hint": "Fly the paper airplane off the top of the lobby sign."},
	# The capped duct: each of the crew who crawls to the end of it.
	{"id": "secret:dead_end", "name": "Dead End", "hint": "Open a duct that goes nowhere."},
	# Floor 22's confiscation cage: whoever takes its door off (approved by Augustine
	# 2026-12-24 17:55Z, plan/approvals/floor-22-set-pieces-words-draft.md, W27/W28).
	{"id": "secret:lost_property", "name": "Lost Property", "hint": "Got into the security floor's confiscation cage."},
]

const NOTICE := "Achievement: %s"


## The display name of `id`, or "" when it isn't a named achievement.
static func name_of(id: String) -> String:
	for a in LIST:
		if a.id == id:
			return a.name
	return ""


static func is_secret(id: String) -> bool:
	return id.begins_with("secret:")


## How to earn `id`: the hint on the first item it unlocks, or its own when it
## unlocks none ("" for secrets).
static func hint(id: String) -> String:
	for it in Cosmetics.unlocked_by(id):
		if it.has("hint"):
			return it.hint
	for a in LIST:
		if a.id == id:
			return str(a.get("hint", ""))
	return ""


## The achievements `profile` can see, in LIST order: every achievement, and the
## secrets it has found. Each is {id, name, earned, hint}.
static func shown_to(profile: Profile) -> Array:
	var out := []
	for a in LIST:
		var earned: bool = profile.earned.has(a.id)
		if is_secret(a.id) and not earned:
			continue
		out.append({"id": a.id, "name": a.name, "earned": earned, "hint": hint(a.id)})
	return out
