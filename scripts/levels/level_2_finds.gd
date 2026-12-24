class_name Level2Finds
extends RefCounted
## Floor 22's optional room finds, word for word as Augustine approved them on
## 2026-12-14 with Voice's edits (plan/approvals/floor-22-room-finds-draft.md). None
## fills a case piece or a blank; each is there for a crew that looks. F3 (Lab A's
## bench note) is Level2LabPower's and F4 (the cold room's log) Level2Wing's. Nothing here
## names ArtDress: Level2Floor loads this, and tests load Level2Floor (ArtDress reaches Game).

## F1, the visitor book: open on the night desk, toward the guard's chair.
const VISITOR_BOOK_AT := Vector3(-4.0, 1.1, 11.3)
const VISITOR_BOOK_TITLE := "HALCYON DATA SYSTEMS  -  AFTER-HOURS VISITORS      DATE: 10/15"
const VISITOR_COLUMNS := ["NAME / COMPANY", "VISITING", "IN", "OUT", "BADGE"]
const VISITOR_WIDTHS := [7.0, 5.0, 2.0, 2.0, 2.5]
## F2, the CAM-2 work order: in an in-tray on the security systems room's table (the
## manager's office it was approved for was never built; the architect OK'd the move
## 2026-12-24). Closed by Facilities, re-opened by hand.
const WORK_ORDER_TITLE := "WORK ORDER 4471  -  SECURITY SYSTEMS"
const WORK_ORDER := [
	WORK_ORDER_TITLE,
	"Camera: CAM-2 (security office)",
	"Fault: picture freezes on its last frame. Status still reads LIVE.",
	"Reported: night shift, 09/28",
	"Action: could not reproduce. CLOSED 10/01.  - Facilities",
	{"text": "It did it again on 10/09. Re-open this.", "hand": true},
]
const IN_TRAY := Vector3(-12.45, 0.76, -32.5)
## F5, Dr. Vale's desk: the research office's far desk in the west row, with a
## pedestal of drawers under it. Her note (and a cardigan folded small, a box of throat
## lozenges, a photo face down) in the top drawer.
const VALE_DESK := 2
const PEDESTAL_SIZE := Vector3(0.56, 0.68, 0.4)
const VALE_NOTE := "If I'm not here: check the cold room's paper log against WARDEN's.  - I."


## The visitor book's lines: Tuesday's cable job that never signed out (in pen), the
## cable firm this afternoon, and the crew, written in by Rourke at 23:55. `crew` is
## how many came.
static func visitor_lines(crew: int) -> Array:
	var w := VISITOR_WIDTHS
	return [
		VISITOR_BOOK_TITLE,
		{"columns": VISITOR_COLUMNS, "widths": w},
		{"row": ["10/14  M. Ashby / Tri-County Cable", "Ceiling, lab corridor", "22:05", "____", "VIS-02"], "printed": 0, "pen": 0, "widths": w},
		{"row": ["Tri-County Cable Co.", "Riser, floor 22", "17:40", "18:55", "VIS-03"], "printed": 5, "widths": w},
		{"row": ["Byte-Right IT x%d" % crew, "Secure Lab B", "23:55", "", "VIS-01.."], "printed": 0, "pen": 0, "widths": w},
		{"row": ["", "escort: R-0117", "", "", ""], "printed": 0, "pen": 0, "widths": w},
	]


## The research office's desk that is hers, on the floor.
static func vale_desk() -> Vector3:
	return Level2Wing.STUDY_DESKS[VALE_DESK]


static func build(level: Node3D) -> void:
	var geo: Node3D = level.geo
	var net := level.get_node_or_null("/root/Net")
	var crew: int = maxi(1, net.roster.size()) if net and net.get("roster") != null else 1
	var book := Document.place(geo, VISITOR_BOOK_AT, 0.0, VISITOR_BOOK_TITLE, visitor_lines(crew), true, "paper", Vector2(0.3, 0.21))
	book.name = "Doc_VisitorBook"
	# F2: the in-tray on the systems table, the work order on top.
	var tray := ArtPalette.flat(Color(0.2, 0.2, 0.22), 0.6)
	ArtProps._piece(geo, Vector3(0.3, 0.008, 0.36), IN_TRAY + Vector3(0, 0.005, 0), tray)
	for sx in [-1.0, 1.0]:
		ArtProps._piece(geo, Vector3(0.008, 0.05, 0.36), IN_TRAY + Vector3(sx * 0.146, 0.034, 0), tray)
	var order := Document.place(geo, IN_TRAY + Vector3(0, 0.011, 0), 180.0, WORK_ORDER_TITLE, WORK_ORDER, true, "paper")
	order.name = "Doc_WorkOrder4471"
	# F5: the pedestal under her desk, toward her chair (east), between the desk's legs.
	var d := vale_desk()
	var ds := Level2Wing.STUDY_DESK_SIZE
	var ps := PEDESTAL_SIZE
	var at := Vector3(d.x, ps.y / 2.0, d.z + ds.z / 2.0 - 0.06 - ps.z / 2.0)
	var ped := Greybox.box(geo, at, Vector3(ps.x, ps.y, ps.z), Color(0.36, 0.3, 0.25), "ValePedestal")
	var drawers := ArtProps.drawer_fronts(ped, Vector3(ps.x / 2.0, 0, 0), Vector2(ps.z, ps.y - 0.02), -90.0, 3, 1, ps.x - 0.12)
	var top: Openable = drawers[0]
	top.travel = -0.25  # her chair's just beyond
	var h := (ps.y - 0.02) / 3.0
	var floor_y := -h / 2.0 + 0.046
	var depth := ps.x - 0.12
	var note := Document.place(top.part, Vector3(-0.03, floor_y, depth * 0.55), 0.0, "Note", [{"text": VALE_NOTE, "hand": true}], true, "note", Vector2(0.12, 0.09))
	note.name = "Doc_ValeNote"
	note.enabled = false
	note.visible = false  # in the dark of a shut drawer
	top.inside = note
	top.toggled.connect(func(open: bool, _peer: int) -> void: note.visible = open)
	var wool := ArtPalette.flat(Color(0.55, 0.5, 0.42), 0.95)
	ArtProps._piece(top.part, Vector3(0.26, 0.05, 0.16), Vector3(0.0, floor_y + 0.025, depth * 0.28), wool)  # the cardigan
	ArtProps._piece(top.part, Vector3(0.05, 0.024, 0.08), Vector3(0.09, floor_y + 0.012, depth * 0.62), ArtPalette.flat(Color(0.75, 0.2, 0.2), 0.5))  # lozenges
	ArtProps._piece(top.part, Vector3(0.09, 0.004, 0.065), Vector3(-0.1, floor_y + 0.003, depth * 0.8), ArtPalette.flat(Color(0.93, 0.92, 0.88), 0.6))  # the photo, face down
