extends RefCounted
## Floor G's key rooms (the rooms the staff keys open): what a crew that goes in
## finds there. Visitor badges' ID camera takes the picture of whoever sits on
## its stool, and their badge shows it for the rest of the run; the clerk's
## counter sheet, the cleaner's rota on the back of the closet's door with a
## scratch under it, and the lunches in the staff fridge are there to read, word
## for word as Augustine approved them (plan/approvals/batch-2026-12-14.md, 4a-4c
## and 4h; hiding-spot-scratches.md, G1). None of it is a case's piece or a task.

var t  # the test runner (a SceneTree with the co-op helpers)
var _check: Callable
const G := preload("res://scripts/world/ground_floor.gd")


func run(tree: SceneTree, check: Callable) -> void:
	t = tree
	_check = check
	print("Floor G: the key rooms' finds")
	await test_papers()
	await test_fridge()
	await test_other_rooms()
	await test_office_and_old_desk()
	await test_badge_photo()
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


## The words on a Document, a line each.
func _text(doc: Document) -> Array:
	return doc.doc_lines.map(func(l): return str(l.text))


## Every word shown anywhere on `level` by a label.
## How many pieces an empty drawer is made of.
func _part_children(d: Openable) -> int:
	return d.part.get_child_count()


func _labels(level: Node) -> Array:
	return level.find_children("*", "Label3D", true, false).map(func(l): return l.text)


func test_papers() -> void:
	var level = await _level(6)
	var p: Player = level.player
	# 4a. The clerk's counter sheet.
	var sheet: Document = level.papers.get("counter")
	check(sheet != null and sheet.get_prompt(p) == "[E] Read: VISITOR BADGES  -  AT THE COUNTER" and sheet.look == "laminated",
		"visitor badges: a laminated card stands on the counter (\"%s\")" % (sheet.get_prompt(p) if sheet else ""))
	check(_text(sheet) == [
		"1. No badge without a line in the visitor book. Send them back to the FRONT DESK.",
		"2. Photo: on the stool, eyes on the lens, hats off.",
		"3. Write the badge number in the book, beside their name.",
		"4. Visitors stay with their escort. No escort, no badge.",
		"5. Badges come back at sign-out. Count the rack at 18:00.",
		"One short again.  - N.F.",
	] and sheet.doc_lines[5].hand and not sheet.doc_lines[0].hand, "its five rules and the receptionist's line under them, word for word")
	var at: Vector3 = level.to_local(sheet.global_position)
	var room: Rect2 = G.VISITOR_BADGES
	check(room.has_point(Vector2(at.x, at.z)) and is_equal_approx(at.y, 1.05) and absf(at.x - (room.position.x + 4.6)) < 0.3,
		"it is on the counter's top, on the clerk's side")
	# 4b. The cleaning rota, on the back of the closet's door.
	var rota: Document = level.papers.get("rota")
	var door: Door = level.doors["JANITOR"]
	check(rota != null and rota.get_parent() == door and rota.get_prompt(p) == "[E] Read: NIGHT CLEANING  -  GROUND FLOOR",
		"the janitor's closet: the cleaning rota hangs on the closet's own door (\"%s\")" % (rota.get_prompt(p) if rota else ""))
	var inside: Vector3 = level.to_local(rota.global_position)
	check(inside.z < door.position.z and G.JANITOR.has_point(Vector2(inside.x, inside.z - 0.05)) and absf(inside.y - 1.5) < 0.15,
		"on its back, at eye height: it is read from inside the closet (%.2f m up)" % inside.y)
	var lines: Array = rota.doc_lines
	check(lines[0].text == "WEEK OF 10/13" and lines[1].columns == ["", "MON", "TUE", "WED", "THU", "FRI"], "the week, and a column for each night from Monday to Friday")
	var rows: Array = lines.filter(func(l): return l.has("row")).map(func(l): return l.row)
	check(rows == [
		["LOBBY, FRONT DESK", "x", "x", "", "", ""],
		["RESTROOMS", "x", "x", "", "", ""],
		["CAFETERIA, KITCHEN", "x", "x", "", "", ""],
		["MAILROOM, RECEIVING", "x", "", "", "", ""],
		["FACILITIES", "x", "", "", "", ""],
		["CONFERENCE ROOM", "x", "", "", "", ""],
		["ELEVATORS", "x", "", "", "", ""],
		["STORE ROOM, WEST END", "-", "-", "", "", ""],
	], "eight areas: Monday is done all the way down, Tuesday stops after three rows, and nothing since")
	check(lines.filter(func(l): return l.has("row")).all(func(l): return l.printed == 1 and l.pen == GroundPapers.ROTA_PEN),
		"the areas are the form's print and every mark is one cleaner's pen")
	check(lines[-1].text == "West store room is on my list every week. Still can't find its door." and lines[-1].hand, "and the cleaner's own line under it, word for word")
	# The paper moves with the door.
	var shut_at: Vector3 = rota.global_position
	door.locked = false
	door.set_open(true, true)
	await _frames(5)
	check(rota.global_position.distance_to(shut_at) > 0.3, "it swings with the door")
	door.set_open(false, true)
	await _frames(5)
	# G1. The scratch under it.
	var scratch: Node3D = level.papers.get("scratch")
	var words: Label3D = scratch.get_node("Words") if scratch else null
	check(words != null and scratch.get_parent() == door and words.text == "NO CAMERA IN HERE." and words.text == GroundPapers.SCRATCH.to_upper() and GroundPapers.SCRATCH == "No camera in here.",
		"under the rota, scratched into the door in small capitals: \"%s\"" % (words.text if words else ""))
	var low: Vector3 = level.to_local(scratch.global_position)
	check(low.y < 0.6 and low.y > 0.3 and low.z < door.position.z and scratch.get_node_or_null("Tally") != null and GroundPapers.SCRATCH_TALLY == 4,
		"low on the back of the door (%.2f m up), after four tally marks" % low.y)
	check(words.visibility_range_end > 0.0 and words.visibility_range_end <= 3.0 and _labels(level).count(words.text) == 1,
		"it is drawn only from inside the closet, and nowhere else on the floor")
	var bucket: Node3D = level.find_child("UpturnedBucket", true, false)
	var seat: Seat = ArtProps.seat_of(bucket) if bucket else null
	check(seat != null and seat.get_prompt(p) == "[E] Sit down" and G.JANITOR.grow(-0.15).has_point(Vector2(level.to_local(bucket.global_position).x, level.to_local(bucket.global_position).z))
		and bucket.global_position.distance_to(scratch.global_position) < 1.6,
		"a bucket turned over beside the door is a seat, within reading distance of it")
	# None of it is on the case's line.
	sheet.interact(p)
	rota.interact(p)
	await _frames(10)
	check(sheet.pieces.is_empty() and sheet.clues.is_empty() and sheet.spot == "" and rota.pieces.is_empty() and rota.clues.is_empty() and rota.spot == "" and sheet.words.is_empty() and rota.words.is_empty(),
		"reading them opens no case, gives no piece, hint or word: they are only there to find")
	level.queue_free()
	await _frames(3)


func test_fridge() -> void:
	var level = await _level(6)
	var p: Player = level.player
	var fridges: Array = level.find_children("*Fridge*", "StaticBody3D", true, false)
	fridges = fridges.filter(func(f): return G.KITCHEN.has_point(Vector2(level.to_local(f.global_position).x, level.to_local(f.global_position).z)))
	var staff: Array = fridges.filter(func(f): return f.find_child("FridgeLabel_0", true, false) != null)
	check(fridges.size() == 2 and staff.size() == 1, "the kitchen has two refrigerators, and one is the staff's")
	var fridge: Node3D = staff[0]
	var labels: Array = fridge.find_children("FridgeLabel_*", "Label3D", true, false)
	labels.sort_custom(func(a, b): return String(a.name) < String(b.name))
	check(labels.map(func(l): return l.text) == ["NADIA", "P. BRANDT  -  HANDS OFF", "RUTH O.", "PIKE  -  NIGHTS  -  TUE", "D. ROURKE. DO NOT TOUCH."],
		"five lunches, each with its owner's tape, word for word %s" % [labels.map(func(l): return l.text)])
	# Each label is inside the cabinet, on a shelf of its own things, and fits its lunch.
	var inside := AABB(Vector3(-0.365, 0.2, -0.24), Vector3(0.73, 1.5, 0.64))
	var fits := true
	for l: Label3D in labels:
		var wide: float = l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size
		if not inside.has_point(l.position) or l.position.x - wide / 2.0 < inside.position.x or l.position.x + wide / 2.0 > inside.end.x or l.font_size < 14:
			fits = false
	check(fits, "every label is inside the fridge, facing its door, and big enough to read")
	var rourke: Label3D = labels[4]
	var alone: bool = labels.all(func(l): return l == rourke or absf(l.position.y - rourke.position.y) > 0.3)
	var pike: Label3D = labels[3]
	check(alone and labels.all(func(l): return l == pike or l.position.z > pike.position.z + 0.1), "the boss's dish has a shelf to itself, and the night guard's bag is at the back")
	var door: Openable = null
	for c in fridge.get_children():
		if c is Openable:
			door = c
	var sticky: Node3D = fridge.find_child("FridgeSticky", true, false)
	var note: Label3D = sticky.find_child("Text", true, false) if sticky else null
	check(door != null and note != null and note.text == "Anything without a name goes Friday.  - N.F." and door.part.is_ancestor_of(sticky),
		"a sticky inside the door, in the receptionist's hand: \"%s\"" % (note.text if note else ""))
	var lamp: OmniLight3D = fridge.find_child("FridgeLamp", true, false)
	check(not door.is_open and not lamp.visible and door.get_prompt(p) == "[E] " + KitWords.say("door_open"), "shut, it is a cabinet like any other, and dark inside")
	door.interact(p)
	await _frames(40)
	check(door.is_open and lamp.visible, "open it and its lamp comes on")
	door.interact(p)
	await _frames(40)
	check(not door.is_open and not lamp.visible, "shut it and the lamp goes off")
	var other: Node3D = fridges.filter(func(f): return f != fridge)[0]
	check(other.find_children("FridgeLabel_*", "Label3D", true, false).is_empty() and other.find_child("FridgeSticky", true, false) == null and other.find_child("Stock", true, false) != null,
		"the kitchen's own fridge holds the kitchen's things, with nothing to read")
	check(_labels(level).count("PLEASE LABEL FOOD\nin the fridge") + level.find_children("*", "Label3D", true, false).filter(func(l): return String(l.text).contains("LABEL FOOD")).size() >= 1,
		"as the cafeteria's notice asks: PLEASE LABEL FOOD in the fridge")
	level.queue_free()
	await _frames(3)


func test_other_rooms() -> void:
	print("Floor G: the conference sheet, Mercer's line and the dock parcel")
	var level = await _level(6)
	var p: Player = level.player
	# 4d. The meeting's sign-in sheet, on the conference table.
	var sheet: Document = level.papers.get("sign_in")
	check(sheet != null and sheet.get_prompt(p) == "[E] Read: HALCYON DATA SYSTEMS  -  MEETING SIGN-IN" and sheet.flat,
		"the conference room: a sign-in sheet lies on the table (\"%s\")" % (sheet.get_prompt(p) if sheet else ""))
	var at: Vector3 = level.to_local(sheet.global_position)
	var table: Vector3 = G.CONFERENCE_TABLE
	check(G.CONFERENCE.has_point(Vector2(at.x, at.z)) and absf(at.y - G.CONFERENCE_TABLE_SIZE.y) < 0.01 and at.x < table.x - G.CONFERENCE_TABLE_SIZE.x / 2.0 + 0.8 and absf(at.z - table.z) < 0.3,
		"on the table's top, in front of the seat at its head")
	check(_text(sheet) == [
		"ROOM: CONFERENCE ROOM, GROUND FLOOR",
		"DATE: MON 10/13",
		"BOOKED: 09:00 - 11:30",
		"BOOKED BY: Office of the Director",
		"NAME  WITH",
		"E. Pruitt  Halcyon Board",
		"+ 2  Halcyon Board",
		"Director  Executive",
		"D. Rourke  Facilities",
		"Still going at 14:00. Lunch sent in for 6.  - N.F.",
	], "the room, the day, the booking, who signed and the receptionist's line, word for word")
	var lines: Array = sheet.doc_lines
	check(lines[1].filled == "MON 10/13" and lines[2].filled == "09:00 - 11:30" and lines[3].filled == "Office of the Director" and lines[-1].hand
		and lines.filter(func(l): return l.has("row")).size() == 4 and lines.filter(func(l): return l.has("row")).all(func(l): return l.pen in [0, 2]),
		"the form is print, its blanks and its four signed lines are in pen, and none is in Mercer's hand")
	var sql: String = str(level.data.sql)
	check(sql.contains("'Board delegation', 'Halcyon Board', 'DIRECTOR', '1997-10-13 09:00', '1997-10-13 11:30'") or sql.contains("1997-10-13 11:30"),
		"the front desk's visitor log has the board out at 11:30 that day; this has the meeting still going at 14:00")
	# 4e. Mercer's line, on the ceiling grille of a stall.
	var mercer: Node3D = level.papers.get("mercer")
	var said: Array = mercer.get_children().map(func(l): return l.text) if mercer else []
	check(said == ["The air goes where the doors don't.", "- H.M."], "the men's room: two lines in old marker %s" % [said])
	var up: Vector3 = level.to_local(mercer.global_position)
	var stall: Vector3 = G.stalls(G.MENS)[0]
	check(absf(up.y - G.BACK_H) < 0.05 and absf(up.z - stall.z) < 0.4 and absf(up.x - stall.x) < 0.8 and mercer.get_parent().name == "StallGrille",
		"on a vent grille in the ceiling of the first stall")
	var first: Label3D = mercer.get_child(0)
	check((first.global_basis.z).dot(Vector3.DOWN) > 0.99 and (first.global_basis.y).dot(Vector3.RIGHT) > 0.99 and first.font == NotebookArt.old_hand_font(),
		"facing down, the right way up to someone in the stall with their back to the wall, in Mercer's hand")
	check(first.visibility_range_end > 0.0 and first.visibility_range_end <= 3.5 and _labels(level).count(first.text) == 1 and level.find_children("*", "VentGrille", true, false).all(func(v): return (v as Node3D).global_position.distance_to(mercer.global_position) > 1.0),
		"it is read from under it and nowhere else, and it marks no vent a crew can open")
	# 4f. The parcel nobody collected, on the dock.
	var label: Document = level.papers.get("parcel")
	var carton: Node3D = level.find_child("Parcel", true, false)
	check(label != null and carton != null and label.get_parent() == carton and label.get_prompt(p) == "[E] Read: DELMONT COURIER" and label.paper_kind() == "label",
		"the dock bay: a sealed carton with a courier's label, not on the company's paper (\"%s\")" % (label.get_prompt(p) if label else ""))
	var on_dock: Vector3 = level.to_local(carton.global_position)
	check(G.DOCK_BAY.grow(-0.2).has_point(Vector2(on_dock.x, on_dock.z)) and absf(on_dock.y) < 0.01 and carton.find_children("*", "Openable", true, false).is_empty(),
		"on the dock's floor, and it doesn't open")
	check(_text(label) == [
		"SIGNATURE REQUIRED",
		"TO:    H. MERCER, BUILDING SERVICES",
		"       HALCYON DATA SYSTEMS  -  RECEIVING",
		"FROM:  METRO RECORDS STORAGE",
		"DELIVERED: 10/15  16:45      DRIVER: P. OKAFOR",
		"Nobody by that name since '94. Goes back in the morning.  - P.B.",
	] and label.doc_lines[-1].hand, "its label and the mailroom clerk's line, word for word")
	check(sql.contains("P. Okafor") and sql.contains("1997-10-15 16:40") and sql.contains("1997-10-15 16:52"), "the visitor log agrees: its driver signed in at 16:40 today and out at 16:52")
	# Scratch G2, inside the parcel cage's gateway.
	var plate: Node3D = level.papers.get("cage")
	var wrote: Array = plate.find_children("*", "Label3D", true, false) if plate else []
	check(wrote.size() == 2 and wrote.all(func(l): return l.text == "Who locked this?") and wrote[0].position != wrote[1].position and _labels(level).count("Who locked this?") == 2,
		"the parcel cage: \"Who locked this?\", in ballpoint, written and then gone over again")
	var plate_at: Vector3 = level.to_local(plate.global_position)
	var cage: Rect2 = G.PARCEL_CAGE
	var gate_south: float = G.CAGE_GATE.z + G.CAGE_GATE_SIZE.z / 2.0
	check(plate_at.x > cage.position.x + 0.03 and plate_at.x < cage.position.x + 0.05 and absf(plate_at.y - 1.05) < 0.2 and plate_at.z > gate_south and plate_at.z < cage.end.y,
		"on the latch plate inside its gateway, at hand height (%.2f m)" % plate_at.y)
	var ink: Label3D = wrote[0]
	var wide: float = ink.font.get_string_size(ink.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ink.font_size).x * ink.pixel_size
	check(ink.global_basis.z.dot(Vector3.RIGHT) > 0.99 and not ink.double_sided and ink.visibility_range_end > 0.0 and ink.visibility_range_end <= 2.5 and wide < GroundPapers.CAGE_PLATE_SIZE.z - 0.04,
		"it faces into the cage, fits its plate (%.0f cm of %.0f), and is read from inside and nowhere else" % [wide * 100.0, GroundPapers.CAGE_PLATE_SIZE.z * 100.0])
	var bent: Node = level.find_child("ParcelCageMesh", true, false)
	check(bent != null and bent.has_node("Bent") and DressGroundBack.CAGE_BENT.x >= plate_at.y + GroundPapers.CAGE_PLATE_SIZE.y / 2.0 - 0.001 and DressGroundBack.CAGE_BENT.y < 1.6,
		"just above it the mesh is pushed outward, at the height of a pair of hands")
	for d: Document in [sheet, label]:
		d.interact(p)
	await _frames(10)
	check([sheet, label].all(func(d): return d.pieces.is_empty() and d.clues.is_empty() and d.spot == "" and d.words.is_empty()),
		"reading them opens no case and gives no piece, hint or word")
	level.queue_free()
	await _frames(3)


## The drawers of the filing cabinet behind the manager's desk under `g`, top to bottom.
func _managers_drawers(level: Node, g: Node3D) -> Array:
	var at := g.to_global(G.at(G.MANAGER, G.MANAGER.size.x - 0.42, 0, 1.6))
	var out: Array = level.get_tree().get_nodes_in_group("openable").filter(func(o):
		return o is Openable and o.style == "drawer" and level.is_ancestor_of(o) and Vector2(o.global_position.x - at.x, o.global_position.z - at.z).length() < 0.45)
	out.sort_custom(func(a, b): return String(a.name) > String(b.name))  # Open_drawer3 is the top one
	return out


func test_office_and_old_desk() -> void:
	print("Floor G: the manager's office, and the old desk in Building Services")
	var level = await _level(6)
	var p: Player = level.player
	# F5. The manager's office: a mug, and one drawer that is locked. No words.
	var mug: Node3D = level.find_child("ManagersMug", true, false)
	var mug_at: Vector3 = level.to_local(mug.global_position) if mug else Vector3.ZERO
	check(mug != null and G.MANAGER.has_point(Vector2(mug_at.x, mug_at.z)) and absf(mug_at.y - 0.76) < 0.01 and mug_at.z < G.MANAGER_DESK.z and mug.find_children("*", "Label3D", true, false).is_empty(),
		"the manager's office: his mug stands on his side of the desk, with nothing written on it")
	var drawers: Array = _managers_drawers(level, level)
	var locked: Array = drawers.filter(func(d): return d.locked)
	check(drawers.size() >= 3 and locked.size() == 1 and locked[0] == drawers[1], "one drawer of the filing behind his desk is locked (%d of %d)" % [locked.size(), drawers.size()])
	var drawer: Openable = locked[0]
	var rattles := _heard(level, "rattle")
	var had: int = level.finds.change
	var said: String = level.hud._notice.text
	check(drawer.get_prompt(p) == "", "it shows no prompt, as every locked cabinet")
	drawer.interact(p)
	await _frames(20)
	check(not drawer.is_open and _heard(level, "rattle") == rattles + 1 and level.hud._notice.text == said and level.finds.change == had and not drawer.part.has_node("Coins"),
		"tried, it only rattles: it stays shut, nobody says anything, and it never holds the run's coins")
	var others: Array = drawers.filter(func(d): return not d.locked)
	check(others.all(func(d): return d.get_prompt(p) == "[E] Open the drawer"), "the cabinet's other drawers open like any other")
	# F9. The old desk in Building Services, and its phone.
	var desk: Node3D = level.find_child("OldDesk", true, false)
	var desk_at: Vector3 = level.to_local(desk.global_position) if desk else Vector3.ZERO
	var room: Rect2 = G.BUILDING_SERVICES
	check(desk != null and desk_at.x < room.position.x + 2.0 and desk_at.z > room.end.y - 1.0 and room.has_point(Vector2(desk_at.x, desk_at.z)),
		"Building Services: an old desk stands in the south-west corner")
	check(desk.has_node("Dust") and desk.has_node("Handprint") and desk.has_node("Phone") and desk.has_node("Handset") and desk.find_children("*", "Openable", true, false).is_empty() and desk.find_children("*", "Seat", true, false).is_empty(),
		"bare but for one phone: dust on its top, a hand's print in the dust, and nothing to open or sit on")
	var label: Label3D = level.papers.get("phone")
	var ext: int = level.data.extension
	check(label != null and label.text == "BLDG SERVICES   ext. %d" % ext and GroundPapers.OLD_PHONE_LABEL == "BLDG SERVICES   ext. %d" and _labels(level).count(label.text) == 1,
		"the phone's label, word for word, with the work order's caller extension: \"%s\"" % (label.text if label else ""))
	var label_at: Vector3 = level.to_local(label.global_position)
	var wide: float = ThemeDB.fallback_font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
	check(label.global_basis.z.dot(Vector3.FORWARD) > 0.99 and absf(label_at.x - G.OLD_PHONE.x) < G.OLD_PHONE_SIZE.x / 2.0 and label_at.y > G.OLD_PHONE.y and label_at.y < G.OLD_PHONE.y + G.OLD_PHONE_SIZE.y
		and wide < G.OLD_PHONE_SIZE.x and wide > 0.08,
		"on the phone's front edge, facing whoever sits at the desk, and as wide as the phone allows (%.0f cm)" % (wide * 100.0))
	check(ext != level.data.front_desk and str(level.data.sql).contains(str(ext)), "that extension is the caller's, in the staff directory, and not the front desk's")
	var near: Array = level.find_children("*", "Label3D", true, false).filter(func(l): return l != label and level.to_local(l.global_position).distance_to(G.OLD_DESK) < 1.5)
	check(near.is_empty(), "nothing else is written on or about the desk: no name, no plate")
	level.queue_free()
	await _frames(3)


## Sit `p` on the photo stool of floor G under `g`.
func _sit_on_stool(level: Node, g: Node3D, p: Player) -> bool:
	var stool := g.to_global(G.PHOTO_STOOL)
	var seat: Seat = null
	for s in level.find_children("*", "StaticBody3D", true, false):
		if s is Seat and (s as Node3D).global_position.distance_to(stool) < 0.2:
			seat = s
	if seat == null:
		return false
	p.global_position = g.to_global(Vector3(G.PHOTO_STOOL.x, 0.05, G.PHOTO_STOOL.z + 0.7))
	p.velocity = Vector3.ZERO
	await _frames(10)
	seat.interact(p)
	await _frames(60)
	return p.seat == seat


func test_badge_photo() -> void:
	var level = await _level(6)
	var p: Player = level.player
	var cam: GroundBadgeCam = level.badge_cam
	var me: int = level.players.id_of(p)
	check(cam != null and cam.get_prompt(p) == "[E] Take a badge photo" and GroundBadgeCam.WORDS == "Take a badge photo",
		"visitor badges: the ID camera says \"%s\"" % cam.get_prompt(p))
	var stand: Node3D = level.find_child("IdCamera", true, false)
	check(stand != null and cam.global_position.distance_to(stand.global_position) < 0.05 and cam.flash != null and not cam.flash.visible,
		"its button is the camera on its stand, and its flash is dark")
	check(_game().badge_photos.is_empty() and not NetPlayers.look_for(level, me).get("badge_photo", false) and not NetPlayers.look_for(level, me).badge,
		"nobody has had their picture taken yet, and no badge shows one")
	# With nobody on the stool it takes a picture of the backdrop.
	cam.interact(p)
	await _frames(3)
	check(cam.shots == 1 and cam.flash.visible and cam.flash.light_energy > 1.0 and _heard(level, "click") == 1 and _game().badge_photos.is_empty(),
		"pressed with the stool empty: a flash and the shutter, and nobody's badge changes")
	await _frames(40)
	check(not cam.flash.visible, "the flash is over in a moment")
	# Sit down, and take your own (the camera is in reach from the stool).
	var sat: bool = await _sit_on_stool(level, level, p)
	var reach: float = p.head.global_position.distance_to(cam.to_global(Vector3(0, GroundBadgeCam.HEAD, 0)))
	check(sat and cam.sitter() == me and reach < 2.3, "sitting on the stool you face the camera, %.2f m from it: close enough to press it yourself" % reach)
	var body_before: int = p.get_node("FirstPersonBody").get_instance_id()
	cam.interact(p)
	await _frames(5)
	var look: Dictionary = NetPlayers.look_for(level, me)
	check(cam.shots == 2 and _game().badge_photos == [me] and look.badge and look.get("badge_photo", false), "a flash, and your visitor badge has your picture on it")
	var body_now: Node = p.get_node_or_null("FirstPersonBody")
	check(body_now != null and body_now.get_instance_id() != body_before and body_now.rig.look.get("badge_photo", false) and p.seat != null,
		"looking down, you wear it now, still sitting where you sat")
	var badge: MeshInstance3D = _badge_of(body_now)
	check(badge != null and _has_color(badge, look.hair) and _has_color(badge, look.skin) and not _has_color(badge, Color(SkinnedBody.PHOTO_GREY, SkinnedBody.PHOTO_GREY, SkinnedBody.PHOTO_GREY)),
		"the picture on it is this character's: their hair over their face")
	cam.interact(p)
	await _frames(5)
	check(cam.shots == 3 and _game().badge_photos == [me] and p.get_node_or_null("FirstPersonBody") == body_now, "a second picture flashes again and changes nothing more")
	# The run remembers it, and a new run forgets.
	_game().new_run(7)
	check(_game().badge_photos.is_empty(), "a new run starts with no pictures taken")
	# Someone who joins on a later floor is sent the run as it stood when the crew
	# walked onto that floor (Net._join_run), and who has had a picture is part of it.
	var game := _game()
	var had: Array = [me]
	game.badge_photos = had.duplicate()
	game.mark_floor_start("level_1")
	var sent: Dictionary = game.floor_start.duplicate(true)
	game.badge_photos = []
	game.floor_start = sent
	game.restore_floor_start()
	check(not had.is_empty() and game.badge_photos == had, "a crew member who joins floors later is told whose badge has a picture %s" % [game.badge_photos])
	game.floor_start = {}
	game.badge_photos = []
	level.queue_free()
	await _frames(3)


## The clip-on badge's mesh on a body's rig, or null.
func _badge_of(body: Node) -> MeshInstance3D:
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name).begins_with("Badge") or String(mi.name).begins_with("Lanyard_badge"):
			return mi
	return null


## A mesh has vertices of colour `want` (as near as 8 bits keep it).
func _has_color(mi: MeshInstance3D, want: Color) -> bool:
	var colors = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for c: Color in colors if colors != null else []:
		if absf(c.r - want.r) < 0.01 and absf(c.g - want.g) < 0.01 and absf(c.b - want.b) < 0.01:
			return true
	return false


func test_coop() -> void:
	print("Floor G: the badge photo in co-op")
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
	var client_id: int = client.players.id_of(client.player)
	var sat: bool = await _sit_on_stool(client, client, client.player)
	var seen: bool = await t._until(func(): return host.badge_cam.sitter() == client_id, 4.0)
	check(sat and seen, "in co-op the host sees a client sitting on the stool")
	var puppet_before: Node = host.players.puppet(client_id).rig
	host.badge_cam.interact(host.player)
	var shot: bool = await t._until(func(): return levels.all(func(l): return l.badge_cam.shots == 1), 4.0)
	await _frames(5)
	check(shot and _game().badge_photos == [client_id] and levels.all(func(l): return _heard(l, "click") == 1 and l.badge_cam._shown.has(client_id)),
		"the host presses the camera: every machine flashes, and the picture is the client's")
	var puppet_now: Node = host.players.puppet(client_id).rig
	check(puppet_now != puppet_before and puppet_now.look.get("badge_photo", false) and _badge_of(host.players.puppet(client_id)) != null,
		"the host sees the client wearing their photo badge")
	check(client.player.get_node("FirstPersonBody").rig.look.get("badge_photo", false) and not NetPlayers.look_for(host, host.players.id_of(host.player)).get("badge_photo", false),
		"the client wears it on their own machine too, and the host's badge is as it was")
	# A client presses it with the host on the stool.
	client.player.stand_up(true)
	await _frames(30)
	client.player.global_position = client.to_global(Vector3(G.ID_CAMERA.x + 1.0, 0.05, G.ID_CAMERA.z + 0.5))
	var host_id: int = host.players.id_of(host.player)
	var host_sat: bool = await _sit_on_stool(host, host, host.player)
	client.badge_cam.interact(client.player)
	var both: bool = await t._until(func(): return _game().badge_photos.size() == 2, 4.0)
	check(host_sat and both and _game().badge_photos.has(host_id) and levels.all(func(l): return l.badge_cam._shown.has(host_id)),
		"a client presses it with the host on the stool: the host's picture, on every machine")
	await t._coop_close(worlds)


func test_way_out() -> void:
	print("Floor G: the key rooms on the way out")
	_game().new_run(6)
	_game().badge_photos = [1]
	var level = load("res://scenes/level_4.tscn").instantiate()
	t.root.add_child(level)
	await _frames(30)
	var p: Player = level.player
	p.local_control = false
	var me: int = level.players.id_of(p)
	check(me == 1 and NetPlayers.look_for(level, me).get("badge_photo", false) and p.get_node("FirstPersonBody").rig.look.get("badge_photo", false),
		"hours later and floors away, a picture taken on the way in is still on its badge")
	var sheet: Document = level.g_papers.get("counter")
	var rota: Document = level.g_papers.get("rota")
	var scratch: Node3D = level.g_papers.get("scratch")
	check(sheet != null and rota != null and scratch != null and rota.get_parent() is Door and String(rota.get_parent().name) == "Door_G-JANITOR"
		and level.g_papers.get("sign_in") is Document and level.g_papers.get("parcel") is Document and level.g_papers.get("mercer") is Node3D,
		"on the way out every paper, the scratch and Mercer's line are where they were")
	check(_text(rota)[0] == "WEEK OF 10/13" and (scratch.get_node("Words") as Label3D).text == "NO CAMERA IN HERE." and absf(level.g_root.to_local(sheet.global_position).y - 1.05) < 0.01,
		"and say what they said")
	var cam: GroundBadgeCam = level.g_badge_cam
	check(cam != null and cam.get_prompt(p) == "[E] Take a badge photo" and String(cam.name) == "G-BadgeCam", "the ID camera still works down here")
	var labels: Array = level.g_root.get_parent().find_children("FridgeLabel_*", "Label3D", true, false)
	check(labels.size() == 5 and level.find_children("FridgeSticky", "", true, false).size() == 1, "and the staff's lunches are still in their fridge")
	var phone: Label3D = level.g_papers.get("phone")
	check(phone != null and phone.text == "BLDG SERVICES   ext. %d" % Level0Data.build(6).extension and level.g_geo.find_child("OldDesk", true, false) != null,
		"the old desk's phone has the same number on it as the first night: \"%s\"" % (phone.text if phone else ""))
	var drawers: Array = _managers_drawers(level, level.g_root)
	check(level.rourke_was_here and drawers.size() >= 3 and drawers.all(func(d): return not d.locked) and drawers[1].is_open and drawers[1].part.get_child_count() == _part_children(drawers[0]),
		"Rourke has been back: the drawer that was locked hangs open, and there is nothing in it")
	level.queue_free()
	await _frames(3)
