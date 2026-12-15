class_name GroundPapers
extends RefCounted
## Floor G's optional papers: what a crew that searches the staff rooms finds to
## read (the room audit, plan/floor-g/layout-plan.md, "Every room's reason to go
## in"). Every word is Augustine's OK of 2026-12-14, word for word from
## plan/approvals/batch-2026-12-14.md (group 4) and, for the scratch, Voice's
## plan/approvals/hiding-spot-scratches.md (G1). None of them is a case's piece,
## a hint or a task: floor G's approved puzzle flow does not change by a word.
##
## Both floor Gs get them (the first night's and the way back's): paper doesn't
## move in a few hours.

# --- 4a. Visitor badges: the clerk's counter sheet ---------------------------------

const COUNTER_TITLE := "VISITOR BADGES  -  AT THE COUNTER"
const COUNTER_SHEET := [
	"1. No badge without a line in the visitor book. Send them back to the FRONT DESK.",
	"2. Photo: on the stool, eyes on the lens, hats off.",
	"3. Write the badge number in the book, beside their name.",
	"4. Visitors stay with their escort. No escort, no badge.",
	"5. Badges come back at sign-out. Count the rack at 18:00.",
	{"text": "One short again.  - N.F.", "hand": true},
]
## On the counter's top, at the clerk's edge, between the badge tray and the forms.
const COUNTER_AT := Vector3(GroundFloor.VISITOR_BADGES.position.x + 4.42, 1.05, GroundFloor.VISITOR_BADGES.position.y + 3.82)

# --- 4b. The janitor's closet: the night cleaning rota -----------------------------

const ROTA_TITLE := "NIGHT CLEANING  -  GROUND FLOOR"
const ROTA_WEEK := "WEEK OF 10/13"
const ROTA_DAYS := ["MON", "TUE", "WED", "THU", "FRI"]
## Each area, and its marks from Monday on. Tuesday's column stops after three rows.
const ROTA_ROWS := [
	["LOBBY, FRONT DESK", "x", "x"],
	["RESTROOMS", "x", "x"],
	["CAFETERIA, KITCHEN", "x", "x"],
	["MAILROOM, RECEIVING", "x"],
	["FACILITIES", "x"],
	["CONFERENCE ROOM", "x"],
	["ELEVATORS", "x"],
	["STORE ROOM, WEST END", "-", "-"],
]
const ROTA_HAND := "West store room is on my list every week. Still can't find its door."
## The cleaner's pen (DocumentView.HANDS): every mark is the same hand.
const ROTA_PEN := 2
const ROTA_SIZE := Vector2(0.3, 0.4)
## On the back of the closet's door, from the door's middle: the sheet at eye
## height, and the scratch low under it, where someone sitting on the floor reads it.
const ROTA_ON_DOOR := Vector3(0, 0.42, 0)
const SCRATCH_ON_DOOR := Vector3(0.06, -0.62, 0)

# --- G1. The scratch under it (Voice's hiding-spot scratches) ----------------------

## Scratched with a key, small capitals, after four tally marks.
const SCRATCH := "No camera in here."
const SCRATCH_TALLY := 4
const SCRATCH_PALE := Color(0.74, 0.75, 0.76)
## It reads from inside the closet, not from the corridor.
const SCRATCH_SEEN_FROM := 2.6


## The papers, on floor G's geometry `geo` and its `doors` (GroundFloor.doors).
## Returns them by name: "counter", "rota" (Documents) and "scratch" (a Node3D).
static func fit(geo: Node3D, doors: Dictionary) -> Dictionary:
	var out := {}
	# A tent card standing on the counter, its face to the clerk's chair (west).
	out["counter"] = Document.place(geo, COUNTER_AT, -90.0, COUNTER_TITLE, COUNTER_SHEET, true, "laminated")
	(out["counter"] as Node).name = "Doc_CounterSheet"
	var door: Door = doors.get("JANITOR")
	if door:
		var inside := -door.size.z / 2.0  # the closet is north of its door
		out["rota"] = Document.place(door, ROTA_ON_DOOR + Vector3(0, 0, inside), 0.0, ROTA_TITLE, rota_lines(), false, "paper", ROTA_SIZE)
		(out["rota"] as Node).name = "Doc_CleaningRota"
		out["scratch"] = scratch(door, SCRATCH_ON_DOOR + Vector3(0, 0, inside - 0.001), 180.0, SCRATCH, SCRATCH_TALLY, SCRATCH_SEEN_FROM)
	return out


## The rota as a Document's lines: the week, the ruled table (the areas printed,
## the marks in pen), and the cleaner's line under it.
static func rota_lines() -> Array:
	var lines: Array = [ROTA_WEEK]
	var names: Array = [""]
	names.append_array(ROTA_DAYS)
	lines.append({"columns": names, "widths": [9.0, 2.0, 2.0, 2.0, 2.0, 2.0], "text": "  ".join(ROTA_DAYS)})
	for r in ROTA_ROWS:
		var cells: Array = r.duplicate()
		cells.resize(names.size())
		lines.append({"row": cells.map(func(c): return "" if c == null else str(c)), "printed": 1, "pen": ROTA_PEN})
	lines.append({"text": ROTA_HAND, "hand": true})
	return lines


## Words scratched into paint with something hard, on `parent` at `pos`, turned
## `facing_deg` (0 faces +Z): `tally` marks, then `text` in small capitals, pale
## on the surface it's cut into. It is only drawn from within `seen_from` metres,
## so it is found from inside the place, not read across a room.
static func scratch(parent: Node3D, pos: Vector3, facing_deg: float, text: String, tally := 0, seen_from := 2.5) -> Node3D:
	var root := Node3D.new()
	root.name = "Scratch"
	root.position = pos
	root.rotation_degrees.y = facing_deg
	parent.add_child(root)
	var words := Label3D.new()
	words.name = "Words"
	words.text = text.to_upper()
	words.font = NotebookArt.hand_font()
	words.font_size = 40
	words.pixel_size = 0.0006
	words.modulate = SCRATCH_PALE
	words.outline_size = 0
	words.double_sided = false
	words.shaded = true
	words.rotation_degrees.z = -3.0
	words.visibility_range_end = seen_from
	root.add_child(words)
	if tally > 0:
		var wide := words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size).x * words.pixel_size
		var m := ArtMesh.new()
		for i in tally:
			m.oriented_box(Vector3(-wide / 2.0 - 0.04 - (tally - 1 - i) * 0.012, 0.003 * (i % 2), 0.0003), Vector3(0.0018, 0.032, 0.0004), SCRATCH_PALE, Basis(Vector3.BACK, deg_to_rad((i - 1.5) * 3.0)))
		var marks := m.commit(root, "Tally", false, 0.9)
		if marks:
			marks.visibility_range_end = seen_from
	return root
