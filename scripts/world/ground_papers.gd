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


# --- 4d. The conference room: the meeting's sign-in sheet --------------------------

const SIGN_IN_TITLE := "HALCYON DATA SYSTEMS  -  MEETING SIGN-IN"
## The form's own print, then what was written in each blank. The front desk's
## visitor log has the board out at 11:30; five people signed, and lunch was for six.
const SIGN_IN_HEAD := [
	["ROOM: CONFERENCE ROOM, GROUND FLOOR", ""],
	["DATE: ", "MON 10/13"],
	["BOOKED: ", "09:00 - 11:30"],
	["BOOKED BY: ", "Office of the Director"],
]
const SIGN_IN_COLUMNS := ["NAME", "WITH"]
## Who signed, with whom, and whose pen (DocumentView.HANDS: the table's pen goes
## round; the Director's is their own).
const SIGN_IN_ROWS := [
	["E. Pruitt", "Halcyon Board", 0],
	["+ 2", "Halcyon Board", 0],
	["Director", "Executive", 2],
	["D. Rourke", "Facilities", 0],
]
const SIGN_IN_HAND := "Still going at 14:00. Lunch sent in for 6.  - N.F."
## On the table, in front of the head seat at its west end.
const SIGN_IN_AT := GroundFloor.CONFERENCE_TABLE + Vector3(-GroundFloor.CONFERENCE_TABLE_SIZE.x / 2.0 + 0.4, GroundFloor.CONFERENCE_TABLE_SIZE.y + 0.002, 0.08)

# --- 4e. Mercer's line, on a restroom stall's ceiling vent grille ------------------

const MERCER_LINE := "The air goes where the doors don't."
const MERCER_SIGNED := "- H.M."
const MARKER := Color(0.16, 0.17, 0.24)
## The grille: in the ceiling of the men's room's north stall, over the seat.
const STALL_GRILLE := Vector3(GroundFloor.MENS.position.x + GroundFloor.MENS.size.x - 0.95, GroundFloor.BACK_H, GroundFloor.MENS.position.y + 0.1 + GroundFloor.STALL.y * 0.5)
const STALL_GRILLE_SIZE := Vector2(0.7, 0.46)
## Read from the stall under it, by someone who looks up (better, stands on the seat).
const MERCER_SEEN_FROM := 3.2

# --- 4f. The dock bay: the parcel nobody collected ---------------------------------

const PARCEL_TITLE := "DELMONT COURIER"
const PARCEL_LABEL := [
	"SIGNATURE REQUIRED",
	"TO:    H. MERCER, BUILDING SERVICES",
	"       HALCYON DATA SYSTEMS  -  RECEIVING",
	"FROM:  METRO RECORDS STORAGE",
	"DELIVERED: 10/15  16:45      DRIVER: P. OKAFOR",
	{"text": "Nobody by that name since '94. Goes back in the morning.  - P.B.", "hand": true},
]
## The carton, on the dock's floor in the corner beside the roll-up door.
const PARCEL_AT := Vector3(GroundFloor.DOCK_BAY.position.x + 4.85, 0, GroundFloor.DOCK_BAY.position.y + 3.5)
const PARCEL_SIZE := Vector3(0.5, 0.34, 0.4)


## The papers, on floor G's geometry `geo` and its `doors` (GroundFloor.doors).
## Returns them by name: "counter", "rota", "sign_in", "parcel" (Documents),
## "scratch" and "mercer" (Node3Ds).
## Scratch G2 (plan/approvals/hiding-spot-scratches.md): on the inside of the
## parcel cage's gateway, on the steel plate that keeps fingers from the latch,
## at hand height under the mesh somebody pushed outward. Ballpoint, pressed
## hard, then gone over again. It faces into the cage and is read from inside.
const CAGE_LINE := "Who locked this?"
const CAGE_PLATE_SIZE := Vector3(0.006, 0.14, 0.3)
const CAGE_PLATE := Vector3(GroundFloor.PARCEL_CAGE.position.x + 0.034, 1.05, GroundFloor.CAGE_GATE.z + GroundFloor.CAGE_GATE_SIZE.z / 2.0 + 0.2)
const CAGE_SEEN_FROM := 2.4
const BALLPOINT := Color(0.1, 0.13, 0.42)


## The label on the old desk phone in Building Services (approved 4g), in the form
## of the front desk phone's: the work order's caller extension, this run's.
const OLD_PHONE_LABEL := "BLDG SERVICES   ext. %d"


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
	# The sign-in sheet lies on the conference table, its foot to the head seat (west).
	out["sign_in"] = Document.place(geo, SIGN_IN_AT, -90.0, SIGN_IN_TITLE, sign_in_lines(), true, "paper")
	(out["sign_in"] as Node).name = "Doc_MeetingSignIn"
	out["mercer"] = _stall_grille(geo)
	out["parcel"] = _parcel(geo)
	out["cage"] = _cage_line(geo)
	out["phone"] = _phone_label(geo)
	return out


## The old phone's label, on its front edge, facing whoever sits at the desk
## (north). The extension is the run's: the same on the way in and the way out.
static func _phone_label(geo: Node3D) -> Label3D:
	var game := geo.get_tree().root.get_node_or_null("Game") if geo.is_inside_tree() else null
	var ext: int = Level0Data.build(game.run_seed if game else 0).extension
	var l := Greybox.label(geo, GroundFloor.OLD_PHONE + Vector3(0.03, 0.03, -GroundFloor.OLD_PHONE_SIZE.z / 2.0 - 0.002), OLD_PHONE_LABEL % ext, 24, Color(0.9, 0.9, 0.85), 180.0)
	l.name = "OldPhoneLabel"
	var wide := ThemeDB.fallback_font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x
	l.pixel_size = minf(0.0006, (GroundFloor.OLD_PHONE_SIZE.x - 0.07) / maxf(wide, 1.0))
	return l


## The sign-in sheet as a Document's lines: the form's head with its blanks
## filled in, the ruled table of who signed, and the receptionist's line.
static func sign_in_lines() -> Array:
	var lines: Array = []
	for h in SIGN_IN_HEAD:
		if h[1] == "":
			lines.append(h[0])
		else:
			lines.append({"before": h[0], "filled": h[1], "after": "", "author": "staff"})
	lines.append({"columns": SIGN_IN_COLUMNS.duplicate(), "text": "  ".join(SIGN_IN_COLUMNS)})
	for r in SIGN_IN_ROWS:
		lines.append({"row": [r[0], r[1]], "pen": r[2]})
	lines.append({"text": SIGN_IN_HAND, "hand": true})
	return lines


## The cage's latch plate and the line on its inside face. Returns the plate's node.
static func _cage_line(geo: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "CageLatchPlate"
	root.position = CAGE_PLATE
	geo.add_child(root)
	var m := ArtMesh.new()
	m.box(Vector3.ZERO, CAGE_PLATE_SIZE, Color(0.6, 0.61, 0.6))
	for z in [-1.0, 1.0]:  # its two bolts
		m.box(Vector3(0.004, 0, z * (CAGE_PLATE_SIZE.z / 2.0 - 0.015)), Vector3(0.004, 0.012, 0.012), Color(0.35, 0.36, 0.38))
	m.commit(root, "Plate", false, 0.6, 0.5)
	var font := NotebookArt.hand_font()
	var room := CAGE_PLATE_SIZE.z - 0.07
	var pixel := minf(0.0006, room / font.get_string_size(CAGE_LINE, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x)
	# Written once and gone over: the second pass sits a hair off the first.
	for pass_n in 2:
		var words := Label3D.new()
		words.name = "Words" if pass_n == 0 else "WordsAgain"
		words.text = CAGE_LINE
		words.font = font
		words.font_size = 40
		words.pixel_size = pixel
		words.modulate = BALLPOINT if pass_n == 0 else Color(BALLPOINT, 0.75)
		words.outline_size = 0
		words.double_sided = false
		words.shaded = true
		words.position = Vector3(CAGE_PLATE_SIZE.x / 2.0 + 0.0008 + pass_n * 0.0003, 0.002 - pass_n * 0.0012, pass_n * 0.0015)
		words.rotation_degrees = Vector3(0, 90.0, 2.0 - pass_n * 0.8)
		words.visibility_range_end = CAGE_SEEN_FROM
		root.add_child(words)
	return root


## A ceiling vent grille over the men's room's north stall, and Mercer's line on
## its frame in old marker: it reads from below, the right way up to someone in
## the stall facing its door. Returns the line's node.
static func _stall_grille(geo: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "StallGrille"
	root.position = STALL_GRILLE
	geo.add_child(root)
	var m := ArtMesh.new()
	var white := Color(0.86, 0.86, 0.84)
	var s := STALL_GRILLE_SIZE
	m.box(Vector3(0, -0.006, 0), Vector3(s.x, 0.012, s.y), white)
	for i in 5:  # its slots, in the east half: the west half of the frame is bare
		m.box(Vector3(0.1 + i * 0.05, -0.014, 0), Vector3(0.024, 0.006, s.y - 0.08), Color(0.12, 0.12, 0.13))
	m.commit(root, "Grille", false, 0.5, 0.3)
	# Facing down, the top of the words to the east: someone in the stall looking
	# up at it, their back to the wall, reads it upright.
	var words := Node3D.new()
	words.name = "MercerLine"
	words.position = Vector3(-0.13, -0.0135, 0)
	words.basis = Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	root.add_child(words)
	var y := 0.05
	for text in [MERCER_LINE, MERCER_SIGNED]:
		var l := Label3D.new()
		l.name = "Line%d" % words.get_child_count()
		l.text = text
		l.font = NotebookArt.old_hand_font()
		l.font_size = 40
		l.pixel_size = 0.0011
		l.width = (s.y - 0.04) / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = MARKER
		l.outline_size = 0
		l.double_sided = false
		l.shaded = true
		l.position = Vector3(0, y, 0)
		l.visibility_range_end = MERCER_SEEN_FROM
		words.add_child(l)
		y -= 0.12
	return words


## The carton nobody collected, sealed, with the courier's label on its top: its
## foot to the west, where someone coming in off the dock stands. Returns the label.
static func _parcel(geo: Node3D) -> Document:
	var carton := ArtProps._body(geo, PARCEL_AT, -6, "Parcel", PARCEL_SIZE, Vector3(0, PARCEL_SIZE.y / 2.0, 0))
	var m := ArtMesh.new()
	var card := Color(0.62, 0.48, 0.3)
	m.box(Vector3(0, PARCEL_SIZE.y / 2.0, 0), PARCEL_SIZE, card)
	m.box(Vector3(0, PARCEL_SIZE.y + 0.0006, 0), Vector3(0.06, 0.0012, PARCEL_SIZE.z), card.lightened(0.25))  # the tape, over the top
	for side in [-1.0, 1.0]:
		m.box(Vector3(0, PARCEL_SIZE.y - 0.06, side * (PARCEL_SIZE.z / 2.0 + 0.0006)), Vector3(0.06, 0.12, 0.0012), card.lightened(0.25))  # and down each end
	m.commit(carton, "Carton", true, 0.9)
	var label := Document.place(carton, Vector3(-0.1, PARCEL_SIZE.y + 0.002, 0.02), -84.0, PARCEL_TITLE, PARCEL_LABEL, true, "label", Vector2(0.15, 0.1))
	label.name = "Doc_ParcelLabel"
	return label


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
