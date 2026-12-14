class_name HomeBase
extends LevelBase
## The crew's garage: Byte-Right IT Services' home base, the evening of the job.
## The game opens here: the crew walks in from the pre-game lobby out front and
## sits facing Maddison's whiteboard. She briefs them, sends them to the punch bag
## and back, points them at the work order in their notebooks, then sends one of
## them for the book, whose first chapter goes in everyone's notebook (Huddle),
## and sees them off in the van. The drive cuts to the van in Halcyon's car park
## (Level 0). The World keeps the garage loaded out of sight, far from the tower.
##
## The punch bag by the roll-up door teaches blocking safely: hit it and it swings
## back at you, and right-clicking as it comes in blocks it. A miss costs nothing.
## Everyone blocks it once before they sit back down.
##
## Maddison, the boss, is on her feet in here: she walks the room in the opening.
##
## Graphics dresses it; DressHomeBase can hook in at the end of build().

## Where the garage sits in the World: well away from the tower and its car park.
const AT := Transform3D(Basis(), Vector3(-300, 0, -300))
const SCENE := "res://scenes/home_base.tscn"
## A converted RV garage (level-local): x -8..8, z -6..6, 5 m to the rafters. The
## roll-up door is in the north wall over the van's lane, with the driveway beyond.
const SIZE := Vector3(16, 5, 12)
const DOOR_AT := 4.6
const DOOR_SIZE := Vector2(4.4, 4.2)
## The briefing corner on the west side: Maddison's whiteboard on the wall, a couch
## and a row of counter stools facing it, so a crew of up to six all face her.
const WHITEBOARD := Vector3(-7.95, 1.6, 0.0)
const COUCH := Vector3(-4.4, 0, 0.0)
const COUNTER := Vector3(-1.9, 0, 0.0)
## Where each crew member sits, in the order they're given out (couch first, from
## the middle), facing the whiteboard. Level-local seat tops.
const CREW_SEATS := [Vector3(-4.55, 0.45, 0.0), Vector3(-4.55, 0.45, -1.0), Vector3(-4.55, 0.45, 1.0),
	Vector3(-2.6, 0.75, 0.0), Vector3(-2.6, 0.75, -1.0), Vector3(-2.6, 0.75, 1.0)]
## Outside: the foot of the roll-up door, and the driveway apron in front of it.
const FRONT_DOOR := Vector3(DOOR_AT, 0, -SIZE.z / 2)
const APRON_CENTER := Vector3(3.6, 0, -11.0)
const APRON_SIZE := Vector3(24, 0.2, 10)
## The driveway's fence and gate: what you see, and the unseen wall behind it,
## taller than any crew member can jump, mantle or hang to (CrewBody.largest()).
const FENCE_HEIGHT := 1.8
const FENCE_WALL := 5.0
## Co-op's pre-game lobby holds this shot of the garage front (garage-local), and
## the World's garage opens on it, so the cut between them doesn't show.
const LOBBY_CAMERA := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.05), Vector3(3.6, 1.7, -12.2))
## Where each player stands in the lobby (in join order), with a pose that suits
## the spot. Co-op sends each player's own pick.
const LOBBY_SPOTS := [
	{"at": Vector3(3.6, 0, -8.6), "pose": "idle"},
	{"at": Vector3(2.2, 0, -8.3), "pose": "wave"},
	{"at": Vector3(5.0, 0, -8.3), "pose": "idle"},
	{"at": Vector3(0.8, 0, -7.7), "pose": "crouch"},
	{"at": Vector3(6.4, 0, -7.7), "pose": "point"},
	{"at": Vector3(-0.6, 0, -7.2), "pose": "sit_floor"},
]
## How far either side of the shot's centre a walk-in starts: just out of frame.
const LOBBY_ENTRY_SIDE := 9.5
const BENCH := Vector3(0.5, 0, 3.6)
const VAN := Vector3(4.6, 0, -0.6)
## The prompts on the van's doors. "Open the door" is approved (garage office,
## 2026-11-05); "Close the door" is a DRAFT awaiting Augustine's word-for-word OK.
const VAN_DOOR_OPEN := "Open the door"
const VAN_DOOR_SHUT := "Close the door"
## Where the van's sliding door sits once it's open: back along its side.
const SIDE_DOOR_OPEN := VAN + Vector3(-1.45, 0.5, 1.4)
## The office desk with the fax and the radio, in the north-west corner.
const DESK := Vector3(-7.4, 0, -4.2)
## The shelf in the back corner by the side door to the house: where the shop bag was left.
const SHELF := Vector3(-6.2, 0, 5.6)
const SIDE_DOOR := Vector3(-7.97, 0, 4.6)
## Where the punch bag hangs (on the floor below it), from its stand's top bar
## BAG_HOOK up, between two posts BAG_STAND_HALF either side, clear of its swing.
const PUNCH_BAG := Vector3(0.8, 0, -3.6)
const BAG_HOOK := 2.5
const BAG_STAND_HALF := 1.3
## Its swing back reaches whoever hit it from within this of it.
const SPAR_REACH := 2.2
## Hit, the bag flies away from you (the tell), then swings back in: right-click during
## the swing in. It's shorter than the guard (Guard.WINDOW), so a press anywhere in it blocks.
const SPAR_TELL := 0.7
const SPAR_SWING := 0.3
## Approved by Augustine word for word, 2026-10-22 01:13Z
## (plan/teaching/garage-playtest-2026-10-22.md, item 3).
const SPAR_TODO := "Hit the punch bag, then block it when it swings back"
const SPAR_NOTICE := "Hit the bag with left-click. It swings back at you: right-click just as it comes in to raise your guard and block it."
const SPAR_MISS := "It hit you. Right-click just as it swings in to raise your guard."
const SPAR_EARLY := "Too early: your guard dropped before it reached you. Wait for the swing in, then right-click."
const SPAR_BLOCKED := "Blocked! Your guard took the hit."
const MOVE_NOTICE := "Space stands you up. WASD to walk, the mouse to look around"
const MOVE_SECONDS := 5.0
## The same lines on a gamepad, naming its buttons (InputGlyphs.of: "RT", or "R2" on a
## Steam Deck). DRAFTS awaiting Augustine's word-for-word OK.
const PAD_MOVE_NOTICE := "%s stands you up. Left stick to walk, right stick to look around"
const PAD_SPAR_NOTICE := "Hit the bag with %s. It swings back at you: press %s just as it comes in to raise your guard and block it."
const PAD_SPAR_MISS := "It hit you. Press %s just as it swings in to raise your guard."
const PAD_SPAR_EARLY := "Too early: your guard dropped before it reached you. Wait for the swing in, then press %s."
## Maddison's marks: where she stands for each beat, and the point she faces there.
## She comes in by the side door to the house; "board" is beside her whiteboard,
## facing the crew.
const MADDISON_MARKS := {
	"door": [Vector3(-7.2, 0, 4.6), Vector3(0, 0, 4.6)],
	"greet": [Vector3(-6.4, 0, 2.2), Vector3(-3.0, 0, 0.0)],
	"fax": [Vector3(-6.4, 0, -4.6), Vector3(-7.35, 0, -4.6)],
	"board": [Vector3(-7.1, 0, 1.6), Vector3(-3.0, 0, 0.0)],
	"side": [Vector3(-6.6, 0, 3.4), Vector3(-6.2, 0, 5.6)],  # by the shelf, showing the crew the shop bag
	"bench": [Vector3(2.1, 0, 3.6), BENCH],
	"van": [Vector3(2.4, 0, 0.8), Vector3(3.3, 0, -0.5)],
	"lab": [Vector3(-13.4, 0, -1.4), Vector3(-10.0, 0, -1.4)],  # at the lab's whiteboard, facing the desks
}
## The walk in from the lobby (garage-local): through the roll-up door, past the
## punch bag, then down to the north end of the couch and the stools.
const WALK_IN := [Vector3(DOOR_AT, 0, -5.0), Vector3(-1.0, 0, -5.0), Vector3(-3.3, 0, -2.4)]
## The book in first person, on the camera: low and to the right, cover up.
const HELD_BOOK := Transform3D(Basis(Vector3.RIGHT, 1.2) * Basis(Vector3.UP, -0.25), Vector3(0.16, -0.2, -0.42))
## Maddison takes her time: she walks at this share of a crew member's pace, and
## lets a beat go by between one thing and the next.
const MADDISON_PACE := 0.7
const BEAT := 1.2

var fax: Interactable
var book_bag: Interactable
var van_door: Interactable
## The locked side door, its hidden key and the back office behind it.
var office: GarageOffice
## The lab through the west wall: the crew's computers and lockers.
var lab: GarageLab
var van_relay: Interactable
## The van's front doors ({"w"/"e": {pivot, swing}}) and sliding door, built as
## Level 0's are, so the garage van is the same van parked at Halcyon.
## The van's doors: "w" and "e" (the front doors) and "side" (the sliding door),
## each with its pivot and its panel; van_open says which are open.
var van_doors := {}
var van_open := {}
var side_door: Node3D
## The seats facing the whiteboard, as CREW_SEATS.
var crew_seats: Array[Seat] = []
## Maddison (CharacterLooks.maddison), and the mark she's at or walking to.
var maddison: Node3D
var maddison_mark := "door"
var _maddison_walk: Tween
## The punch bag's hook: it swings about this point. Hit, it swings back.
var punch_bag: StaticBody3D
## Who the bag is swinging at (0: nobody), and whether it's coming in now.
var spar_target := 0
var swing_in := false
## Who has blocked it (host decides; every machine hears).
var spar_blocked: Array = []
signal crew_sparred
## While the drill is on, and (on the combat clock) when this player's guard last
## went up and when the bag's last swing at them began: a miss says if it was early.
var _sparring := false
var _guard_at := -100.0
var _swing_at := -100.0
var _bag_swing: Tween
## Who has pulled out the work order (host decides; every machine hears).
var read_order: Array = []
signal crew_read_order
## Who took the book from the shelf, and the book in their hands.
var book_holder := 0
var held_book: Node3D
## The book on the workbench, once someone has brought it over.
var bench_book: Node3D
## The shot inside, over the seats at Maddison and her whiteboard (the opening cuts to it).
var flashback_camera: Camera3D
## The pre-game lobby's shot of the garage front (LOBBY_CAMERA): the opening starts on it.
var lobby_camera: Camera3D
## Van seats in boarding order (level-local), and who has climbed in.
var van_seats: Array[Vector3] = []
var boarded: Array = []
signal crew_boarded
## The roll-up door: a slatted panel that rolls up into the rafters.
var roll_up_door: AnimatableBody3D


func build() -> void:
	roll_up_door = _build_shell(geo, self)
	Greybox.label(geo, Vector3(-2.5, 3.6, SIZE.z / 2 - 0.12), "BYTE-RIGHT IT SERVICES", 72, Color(0.1, 0.3, 0.6), 180)

	# The briefing corner: the couch and the counter with its stools, facing the
	# whiteboard (DressHomeBase hangs it at WHITEBOARD).
	Greybox.box(geo, COUCH + Vector3(0, 0.22, 0), Vector3(0.9, 0.44, 3.2), Color(0.3, 0.38, 0.5), "Couch")
	Greybox.box(geo, COUCH + Vector3(0.38, 0.62, 0), Vector3(0.18, 0.36, 3.2), Color(0.3, 0.38, 0.5), "CouchBack")
	Greybox.box(geo, COUNTER + Vector3(0, 0.52, 0), Vector3(0.6, 1.04, 3.4), Color(0.5, 0.38, 0.26), "Counter")
	for i in CREW_SEATS.size():
		var top: Vector3 = CREW_SEATS[i]
		if top.y > 0.6:  # a counter stool
			Greybox.box(geo, Vector3(top.x, top.y / 2, top.z), Vector3(0.36, top.y, 0.36), Color(0.2, 0.2, 0.22), "Stool%d" % i)
		var seat := Seat.create_at(self, top, PI / 2, Vector2(0.45, 0.45))  # facing the whiteboard (-X)
		seat.name = "BriefingSeat%d" % i
		crew_seats.append(seat)

	# The workbench in the middle of the floor.
	Greybox.box(geo, BENCH + Vector3(0, 0.475, 0), Vector3(2.4, 0.95, 1.0), Color(0.45, 0.33, 0.22), "Workbench")
	bench_book = _book(geo, BENCH + Vector3(0.2, 0.99, 0.1))
	bench_book.name = "BenchBook"
	bench_book.visible = false

	# The office corner: a desk with the fax machine and the radio base station.
	Greybox.box(geo, DESK + Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 1.8), Color(0.35, 0.3, 0.25), "Desk")
	Greybox.box(geo, DESK + Vector3(-0.05, 0.95, 0.6), Vector3(0.45, 0.3, 0.35), Color(0.15, 0.15, 0.16), "Radio")
	# The fax is set dressing now: the work order is already in everyone's notebook.
	fax = Interactable.create(self, DESK + Vector3(0.05, 0.93, -0.4), Vector3(0.45, 0.26, 0.4), "", Color(0.82, 0.8, 0.74))
	fax.name = "Fax"
	fax.enabled = false

	# The back corner by the side door: the shelf where the shop bag was left.
	Greybox.box(geo, SHELF + Vector3(0, 0.5, 0), Vector3(1.6, 1.0, 0.7), Color(0.3, 0.3, 0.32), "Shelf")
	get_node("/root/Game").before_book = true  # the book's still in the bag
	book_bag = Interactable.create(self, SHELF + Vector3(0.3, 1.15, -0.05), Vector3(0.4, 0.3, 0.15), "Take the shop bag", Color(0.85, 0.85, 0.8))
	book_bag.name = "BookBag"
	book_bag.enabled = false
	book_bag.used.connect(func(p): sync.event("_on_bag", [players.id_of(p)]))

	_build_van(VAN)
	_build_punch_bag(PUNCH_BAG)
	office = GarageOffice.build(self)  # the side door in the back corner, locked, and what's behind it
	lab = GarageLab.build(self)  # through the west wall: the computers and the lockers
	maddison = Node3D.new()
	maddison.name = "Maddison"
	maddison.position = MADDISON_MARKS.door[0]
	add_child(maddison)
	_face(maddison, MADDISON_MARKS.door[1])
	NpcLook.attach(maddison, CharacterLooks.maddison(), hud)  # she talks when her line is up

	# A well-lit workshop: rows of bright fittings under the rafters.
	var bulb := Color(1.0, 0.94, 0.84)
	for x in [-5.0, 0.0, DOOR_AT]:
		for z in [-3.0, 2.5]:
			add_light("garage", Vector3(x, SIZE.y, z), 8.0, 1.5, bulb)


	flashback_camera = Camera3D.new()
	flashback_camera.name = "FlashbackCamera"
	add_child(flashback_camera)
	flashback_camera.position = Vector3(-2.0, 2.2, 2.4)
	flashback_camera.look_at_from_position(flashback_camera.position, Vector3(-7.0, 1.3, 0.2), Vector3.UP)
	lobby_camera = Camera3D.new()
	lobby_camera.name = "LobbyCamera"
	lobby_camera.transform = LOBBY_CAMERA
	add_child(lobby_camera)
	spawn = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.5, 0.1, 0.5))  # facing the briefing corner
	DressHomeBase.apply(self)  # furniture and materials (Graphics thread)


## The garage from outside, with no story in it: Co-op's pre-game lobby builds
## this in its own scene and holds LOBBY_CAMERA on it, then the World's garage
## (built from the same code) opens on the same shot.
static func build_front(parent: Node3D) -> Node3D:
	var front := Node3D.new()
	front.name = "GarageFront"
	parent.add_child(front)
	_build_shell(front, front)
	DressHomeBase.front(front, front)  # the outside dressed (Graphics)
	return front


## Dusk out front, as the pre-game lobby shows it (Co-op's colours): a sky and
## ambient light on `env`, and a low warm sun added under `parent`. Returns what
## it changed, for restore_outside().
static func dusk_outside(env: Environment, parent: Node) -> Dictionary:
	var before := {}
	for k in ["background_mode", "sky", "ambient_light_source", "ambient_light_energy", "fog_enabled"]:
		before[k] = env.get(k)
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.12, 0.16, 0.32)
	mat.sky_horizon_color = Color(0.85, 0.5, 0.35)
	mat.ground_horizon_color = Color(0.3, 0.25, 0.25)
	mat.ground_bottom_color = Color(0.08, 0.08, 0.1)
	var sky := Sky.new()
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.fog_enabled = false
	var sun := DirectionalLight3D.new()
	sun.name = "DuskSun"
	sun.rotation_degrees = Vector3(-20, 35, 0)
	sun.light_color = Color(1.0, 0.82, 0.62)
	sun.light_energy = 1.1
	parent.add_child(sun)
	before["sun"] = sun
	return before


## Put `env` back as it was before dusk_outside(), and the sun away.
static func restore_outside(env: Environment, before: Dictionary) -> void:
	for k in before:
		if k != "sun":
			env.set(k, before[k])
	(before.sun as Node).queue_free()


## The walls, the driveway out front, the outside sign and lamps under `solid`,
## and the shut roll-up door under `door_parent` (kept out of geo, so the floor's
## navigation runs out through the doorway). Returns the door.
static func _build_shell(solid: Node3D, door_parent: Node3D) -> AnimatableBody3D:
	var concrete := Color(0.55, 0.55, 0.52)
	var block := Color(0.82, 0.8, 0.74)
	Greybox.room(solid, Vector3.ZERO, SIZE, {"floor": concrete, "wall": block, "ceiling": Color(0.85, 0.84, 0.8)}, [
		{"wall": "n", "at": DOOR_AT, "width": DOOR_SIZE.x, "height": DOOR_SIZE.y},
		{"wall": "w", "at": SIDE_DOOR.z, "width": 0.9, "height": 2.1},
		{"wall": "w", "at": GarageLab.DOOR_Z, "width": GarageLab.DOOR_SIZE.x, "height": GarageLab.DOOR_SIZE.y},
	])
	GarageLab.build_shell(solid)  # the lab's lean-to, behind the desk corner
	# The driveway out front, wide enough for the crew to walk in from either side.
	Greybox.box(solid, APRON_CENTER + Vector3(0, -0.1, 0), APRON_SIZE, Color(0.4, 0.4, 0.4), "Driveway")
	var street := MeshInstance3D.new()  # the dark street the driveway meets
	street.name = "Street"
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	street.mesh = plane
	street.material_override = Greybox.mat(Color(0.12, 0.12, 0.13))
	street.position = APRON_CENTER + Vector3(0, -0.21, 0)
	solid.add_child(street)
	_build_driveway_fence(solid)
	Greybox.label(solid, Vector3(DOOR_AT, 4.6, -SIZE.z / 2 - 0.12), "BYTE-RIGHT IT", 140, Color(0.1, 0.3, 0.6), 180)  # over the roll-up door
	for x in [DOOR_AT - 2.8, DOOR_AT + 2.8]:
		var lamp := OmniLight3D.new()
		lamp.name = "FrontLamp"
		lamp.position = Vector3(x, 3.8, -SIZE.z / 2 - 0.6)
		lamp.light_color = Color(1.0, 0.9, 0.75)
		lamp.light_energy = 1.4
		lamp.omni_range = 7.0
		solid.add_child(lamp)
	return _build_roll_up_door(door_parent)


## Round the driveway's open sides (beta2 playtest: players walked off its ends and
## fell out of the world): a chain-link fence down each end and past the garage's
## east side, and a shut gate across the street end. Each run is backed by a wall
## nobody can see, FENCE_WALL tall, past any jump, mantle or hang.
static func _build_driveway_fence(solid: Node3D) -> void:
	var lo := APRON_CENTER - APRON_SIZE / 2 + Vector3(0.1, 0, 0.1)  # the apron's corners, just inside
	var hi := APRON_CENTER + APRON_SIZE / 2 - Vector3(0.1, 0, 0.1)
	var garage_e := SIZE.x / 2 + 0.1
	var front := -SIZE.z / 2
	var runs := [  # [from, to, name], garage-local, at ground level
		[Vector3(lo.x, 0, lo.z), Vector3(lo.x, 0, front + 0.1), "FenceW"],
		[Vector3(hi.x, 0, lo.z), Vector3(hi.x, 0, front - 0.1), "FenceE"],
		[Vector3(garage_e, 0, front - 0.1), Vector3(hi.x, 0, front - 0.1), "FenceBeside"],
		[Vector3(lo.x, 0, lo.z), Vector3(hi.x, 0, lo.z), "DrivewayGate"],
	]
	for r in runs:
		_fence_run(solid, r[0], r[1], r[2], r[2] == "DrivewayGate")


## One straight run of fence (or gate) from `a` to `b`, with its unseen wall.
static func _fence_run(solid: Node3D, a: Vector3, b: Vector3, run_name: String, gate: bool) -> void:
	var steel := Color(0.35, 0.36, 0.38)
	var mesh_c := Color(0.5, 0.52, 0.54) if not gate else Color(0.3, 0.32, 0.34)
	var along := b - a
	var length := along.length()
	var on_x := absf(along.x) > absf(along.z)
	var mid := (a + b) / 2
	var flat := func(len_: float, h: float, t: float) -> Vector3:
		return Vector3(len_, h, t) if on_x else Vector3(t, h, len_)
	var wall := StaticBody3D.new()  # the unseen wall
	wall.name = run_name
	wall.position = mid + Vector3.UP * FENCE_WALL / 2
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	# A fence's wall runs 0.15 past each end to close its corners; the gate's stops
	# 0.15 short, flush against the fences' walls rather than inside them.
	box.size = flat.call(length + (0.3 if not gate else -0.3), FENCE_WALL, 0.3)
	shape.shape = box
	wall.add_child(shape)
	solid.add_child(wall)
	# What you see: posts, a top rail, and the mesh (bars, on the gate) between.
	# The gate hangs between the fences' corner posts, so it has no end posts of its
	# own and its rail and mesh stop at those posts' faces.
	var posts := maxi(2, ceili(length / 2.5) + 1)
	for i in posts:
		if gate and (i == 0 or i == posts - 1):
			continue
		var at := a.lerp(b, float(i) / (posts - 1))
		Greybox.panel(wall, at - wall.position + Vector3.UP * FENCE_HEIGHT / 2, Vector3(0.08, FENCE_HEIGHT, 0.08), steel)
	var span := length if not gate else length - 0.08
	Greybox.panel(wall, Vector3.UP * (FENCE_HEIGHT - FENCE_WALL / 2 - 0.03), flat.call(span, 0.05, 0.05), steel)
	Greybox.panel(wall, Vector3.UP * (FENCE_HEIGHT / 2 - FENCE_WALL / 2), flat.call(span, FENCE_HEIGHT - 0.1, 0.02), mesh_c)
	if gate:  # upright bars, so it reads as a gate across the drive
		var bars := ceili(length / 0.3)
		for i in bars:
			var at := a.lerp(b, (i + 0.5) / bars)
			Greybox.panel(wall, at - wall.position + Vector3.UP * FENCE_HEIGHT / 2, Vector3(0.03, FENCE_HEIGHT - 0.1, 0.03), steel)


## The roll-up door, shut: a panel filling the doorway, slats and all.
static func _build_roll_up_door(parent: Node3D) -> AnimatableBody3D:
	var door := AnimatableBody3D.new()
	door.name = "RollUpDoor"
	door.position = Vector3(DOOR_AT, DOOR_SIZE.y / 2, -SIZE.z / 2)
	parent.add_child(door)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(DOOR_SIZE.x, DOOR_SIZE.y, 0.08)
	shape.shape = box
	door.add_child(shape)
	var panel := MeshInstance3D.new()
	var pm := Greybox.box_mesh(box.size)
	panel.mesh = pm
	panel.material_override = Greybox.mat(Color(0.78, 0.78, 0.75))
	door.add_child(panel)
	for i in 8:
		var slat := MeshInstance3D.new()
		var sm := Greybox.box_mesh(Vector3(DOOR_SIZE.x, 0.03, 0.1))
		slat.mesh = sm
		slat.position = Vector3(0, -DOOR_SIZE.y / 2 + 0.25 + i * 0.5, 0)
		slat.material_override = Greybox.mat(Color(0.6, 0.6, 0.58))
		door.add_child(slat)
	return door


## Roll the door up into the rafters (or down again), over `seconds`.
func roll_door(up: bool, seconds: float = 2.5) -> void:
	var to := DOOR_SIZE.y / 2 + (DOOR_SIZE.y - 0.2 if up else 0.0)
	var t := create_tween()
	t.tween_property(roll_up_door, "position:y", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished


## The crew's van, parked nose to the roll-up door: the same van as at Halcyon
## (Level 0's _build_van), with its two front doors, a windscreen and wheels, but
## its sliding side door on the left, facing the workbench, and six seats inside.
func _build_van(center: Vector3) -> void:
	var white := Color(0.86, 0.86, 0.83)
	var cab := center + Vector3(0, 0.5, 0)
	Greybox.room(geo, cab, Vector3(2.6, 2.1, 4.4), {"floor": Color(0.2, 0.2, 0.22), "wall": white, "ceiling": white}, [
		{"wall": "n", "at": 0.0, "width": 2.3, "height": 1.95, "bottom": 0.85},  # windscreen
		{"wall": "w", "at": -1.5, "width": 0.9, "height": 1.9},  # driver door
		{"wall": "e", "at": -1.5, "width": 0.9, "height": 1.9},  # passenger door
		{"wall": "w", "at": 0.1, "width": 1.3, "height": 1.9},  # sliding side door
	])
	var glass := StaticBody3D.new()
	glass.name = "Windscreen"
	glass.position = cab + Vector3(0, 0.85 + 1.95 / 2.0, -2.2)
	var glass_shape := CollisionShape3D.new()
	var glass_box := BoxShape3D.new()
	glass_box.size = Vector3(2.3, 1.95, 0.06)
	glass_shape.shape = glass_box
	glass.add_child(glass_shape)
	geo.add_child(glass)
	Greybox.box(geo, center + Vector3(0, 0.2, 0), Vector3(2.7, 0.2, 4.7), Color(0.15, 0.15, 0.15), "Chassis")
	Greybox.box(geo, center + Vector3(0, 0.95, -2.7), Vector3(2.6, 0.9, 0.8), white, "Bonnet")  # flush against the cab's front wall
	for dx in [-1.0, 1.0]:
		for dz in [-1.7, 1.5]:
			Greybox.box(geo, center + Vector3(dx * 1.15, 0.25, dz), Vector3(0.3, 0.5, 0.7), Color(0.05, 0.05, 0.05), "Wheel")
	Greybox.label(geo, center + Vector3(1.42, 1.7, 0.4), "BYTE-RIGHT IT SERVICES\nWe fix what's broken.", 60, Color(0.1, 0.3, 0.6), 90.0)
	Greybox.label(geo, center + Vector3(-1.42, 1.7, 1.5), "BYTE-RIGHT\nIT SERVICES", 50, Color(0.1, 0.3, 0.6), -90.0)
	Greybox.panel(geo, cab + Vector3(0, 0.75, -2.05), Vector3(2.4, 0.2, 0.3), Color(0.12, 0.12, 0.13))
	# Front doors hinge at their front edge; the sliding door runs back along the
	# outside when the crew gets in. Off geo: they move.
	# Every door opens and shuts with E (beta2 playtest), for the whole crew.
	for side in [-1.0, 1.0]:
		var key := "w" if side < 0 else "e"
		var pivot := Node3D.new()
		pivot.position = cab + Vector3(1.3 * side, 0, -1.95)
		add_child(pivot)
		var panel := Interactable.create(pivot, Vector3(0, 0.95, 0.45), Vector3(0.1, 1.9, 0.9), VAN_DOOR_OPEN, white)
		panel.name = "VanDoor" + key.to_upper()
		panel.used.connect(_on_van_panel.bind(key))
		van_doors[key] = {"pivot": pivot, "swing": deg_to_rad(90.0 * side), "panel": panel}
	side_door = Node3D.new()
	side_door.name = "SlidingDoor"
	side_door.position = cab + Vector3(-1.3, 0, 0.1)
	add_child(side_door)
	var slider := Interactable.create(side_door, Vector3(0, 0.95, 0), Vector3(0.1, 1.9, 1.3), VAN_DOOR_OPEN, white)
	slider.name = "SideDoor"
	slider.used.connect(_on_van_panel.bind("side"))
	van_doors["side"] = {"pivot": side_door, "shut": side_door.position, "panel": slider}
	van_door = Interactable.create(self, cab + Vector3(-1.25, 0.95, 0.1), Vector3(0.1, 1.9, 1.3), "Get in the van", white, false)
	van_door.name = "VanDoor"
	van_door.enabled = false
	van_door.local_only = true  # open to each player once they've blocked the bag: their own machine knows
	van_door.used.connect(func(p): van_relay.interact(p))
	# What a climb tells the host: a door nobody can see or aim at, which a client's
	# climb is forwarded through like any other.
	van_relay = Interactable.create(self, cab + Vector3(-1.35, 0.95, 0.1), Vector3(0.1, 1.9, 1.3), "", white, false)
	van_relay.name = "VanRelay"
	van_relay.remove_from_group("interactable")
	van_relay.collision_layer = 0
	van_relay.used.connect(_on_van_door)
	# Front seats, then the rear bench, as in the van at Halcyon.
	for at in [Vector3(-0.55, 0, -1.3), Vector3(0.55, 0, -1.3), Vector3(-0.99, 0, 0.7),
			Vector3(-0.33, 0, 0.7), Vector3(0.33, 0, 0.7), Vector3(0.99, 0, 0.7)]:
		Greybox.panel(geo, cab + at + Vector3(0, 0.25, 0.1), Vector3(0.55, 0.5, 0.5), Color(0.15, 0.15, 0.18))
		van_seats.append(cab + at + Vector3(0, 0.05, 0))


static func _face(node: Node3D, point: Vector3) -> void:
	var to := point - node.position
	if Vector2(to.x, to.z).length() > 0.01:
		node.rotation.y = atan2(-to.x, -to.z)


## Lobby spot `i` (garage-local): {"at": Transform3D facing the camera, "pose": a CharacterRig action}.
static func lobby_spot(i: int) -> Dictionary:
	var spot: Dictionary = LOBBY_SPOTS[clampi(i, 0, LOBBY_SPOTS.size() - 1)]
	var at: Vector3 = spot.at
	var to_camera := LOBBY_CAMERA.origin - at
	var yaw := atan2(-to_camera.x, -to_camera.z)  # a rig faces -Z at yaw 0
	return {"at": Transform3D(Basis(Vector3.UP, yaw), at), "pose": spot.pose}


## Where the player for lobby spot `i` walks in from: off the edge of the shot on
## the spot's side, level with it.
static func lobby_entry(i: int) -> Vector3:
	var at: Vector3 = LOBBY_SPOTS[clampi(i, 0, LOBBY_SPOTS.size() - 1)].at
	var side := -1.0 if at.x <= LOBBY_CAMERA.origin.x else 1.0
	return Vector3(LOBBY_CAMERA.origin.x + side * LOBBY_ENTRY_SIDE, 0, at.z)


## Maddison walks to `mark` (see MADDISON_MARKS), round whatever is in the way
## (maddison_route), at her unhurried pace. Await it to wait until she's there.
func maddison_to(mark: String) -> void:
	if _maddison_walk:
		_maddison_walk.kill()
	var route := maddison_route(maddison.position, MADDISON_MARKS[mark][0])
	maddison_mark = mark
	_maddison_walk = create_tween()
	var from := maddison.position
	for to in route:
		_maddison_walk.tween_callback(_face.bind(maddison, to))
		_maddison_walk.tween_property(maddison, "position", to, from.distance_to(to) / (CharacterRig.WALK_SPEED * MADDISON_PACE))
		from = to
	_maddison_walk.tween_callback(_face.bind(maddison, MADDISON_MARKS[mark][1]))
	await _maddison_walk.finished


## Maddison's way from `from` to `to` (garage-local, on the floor): round the
## couch, the counter, the bench and the rest on the garage's navigation mesh, then
## the last step onto her mark (marks by a wall sit just off the mesh).
func maddison_route(from: Vector3, to: Vector3) -> Array[Vector3]:
	var route: Array[Vector3] = []
	var map := geo.get_navigation_map()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
		var path := NavigationServer3D.map_get_path(map, to_global(from), to_global(to), true)
		for i in range(1, path.size()):
			var at := to_local(path[i])
			route.append(Vector3(at.x, 0, at.z))
	if route.is_empty() or Vector2(route[-1].x - to.x, route[-1].z - to.z).length() > 0.05:
		route.append(to)
	return route


## A breath between one beat and the next.
func _beat(scale: float = 1.0) -> void:
	await get_tree().create_timer(BEAT * scale, false).timeout


## Maddison straight onto `mark`, no walk (a cut).
func maddison_at(mark: String) -> void:
	if _maddison_walk:
		_maddison_walk.kill()
	maddison_mark = mark
	maddison.position = MADDISON_MARKS[mark][0]
	_face(maddison, MADDISON_MARKS[mark][1])


## A heavy bag on a short chain from a free-standing steel stand, out of the way
## by the roll-up door (playtest 2026-10-22: hung from nothing, it floated). The
## stand is solid, under geo; the bag isn't: it moves, and nobody should bump into it.
func _build_punch_bag(at: Vector3) -> void:
	var steel := Color(0.22, 0.23, 0.25)
	for side in [-1, 1]:
		var x: float = at.x + side * BAG_STAND_HALF
		var end := "W" if side < 0 else "E"
		Greybox.box(geo, Vector3(x, BAG_HOOK / 2 + 0.05, at.z), Vector3(0.08, BAG_HOOK + 0.1, 0.08), steel, "BagStandPost" + end)
		Greybox.box(geo, Vector3(x, 0.04, at.z), Vector3(0.1, 0.08, 1.1), steel, "BagStandFoot" + end)
	Greybox.box(geo, Vector3(at.x, BAG_HOOK + 0.06, at.z), Vector3(BAG_STAND_HALF * 2 + 0.08, 0.1, 0.1), steel, "BagStandBar")
	punch_bag = preload("res://scripts/levels/home_base_bag.gd").new()
	punch_bag.name = "PunchBag"
	punch_bag.position = at + Vector3(0, BAG_HOOK, 0)
	add_child(punch_bag)
	punch_bag.struck.connect(_on_bag_struck)  # host: a hit always swings it, drill or not
	var chain := MeshInstance3D.new()
	var cm := Greybox.box_mesh(Vector3(0.03, 0.55, 0.03))
	chain.mesh = cm
	chain.position = Vector3(0, -0.275, 0)
	chain.material_override = Greybox.mat(Color(0.3, 0.3, 0.3))
	punch_bag.add_child(chain)
	var bag := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.22
	bm.bottom_radius = 0.22
	bm.height = 1.1
	bag.mesh = bm
	bag.position = Vector3(0, -1.1, 0)  # chest height: 0.85 m to 1.95 m off the floor
	bag.material_override = Greybox.mat(Color(0.55, 0.12, 0.1))
	punch_bag.add_child(bag)
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.22
	cs.height = 1.1
	shape.shape = cs
	shape.position = bag.position
	punch_bag.add_child(shape)


## A paperback with the teal cover: Easy SQL. Graphics swaps in ArtKit.easy_sql_book via DressHomeBase.
static func _book(parent: Node3D, at: Vector3) -> Node3D:
	var book := Node3D.new()
	book.position = at
	parent.add_child(book)
	var cover := MeshInstance3D.new()
	var bm := Greybox.box_mesh(Vector3(0.19, 0.03, 0.25))
	cover.mesh = bm
	cover.material_override = Greybox.mat(Books.COVER)
	book.add_child(cover)
	var title := Label3D.new()
	title.text = "Easy\nSQL"
	title.font_size = 40
	title.modulate = Color.WHITE
	title.outline_size = 0
	title.pixel_size = 0.002
	title.rotation.x = -PI / 2
	title.position = Vector3(0, 0.017, 0)
	book.add_child(title)
	return book


## Once the crew is known: whose locker is whose.
func net_setup() -> void:
	lab.assign()


## Host: a player wrote a case's answer in (LevelSync.report_answer). The garage's
## cases are the lab's practice ones.
func case_answered(id: String, _peer: int) -> void:
	lab.tutorial.answered(id)


func apply_environment(env: Environment) -> void:
	env.ambient_light_energy = 0.45
	env.fog_density = 0.0


## The garage's own story (Augustine's order, playtest 2026-10-21): the crew
## walks in from the lobby and sits facing Maddison; she briefs them, sends them
## to the punch bag to blow off steam, then back to their seats; the work order
## in every notebook; the book; chapter zero together; the van.
func start() -> void:
	player.flashlight.visible = false
	await open_for_crew()
	await _beat()
	maddison_to("board")  # in from the house, all smiles
	await _beat(1.5)
	await _say("l0_brief_1", "l0_brief_1_solo")
	await _beat(0.5)
	await hud.line("l0_brief_2")
	await _beat(0.5)
	await hud.lines(["l0_brief_4", "l0_brief_5"])
	await _beat()

	# The work order is already in everyone's notebook: each player pulls theirs out.
	await _say("l0_workorder", "l0_workorder_solo")
	hud.todo("Our first big job", "Read the work order in your notebook")
	hud.notice("Press Tab to pull out your notebook", 8.0)
	notebook.opened.connect(_on_notebook_opened, CONNECT_ONE_SHOT)
	await sync.gate("work_order", crew_read_order)
	hud.todo("")
	await _beat(1.5)

	# With it open, she walks them through it, marking each line as she says it.
	await _say_marking("l0_workorder_walk", "", [["scope_0", "Sign in"], ["contact", "Rourke"]])
	await _beat(0.5)
	await _say_marking("l0_book_catch", "l0_book_catch_solo", [["problem", "database"]])
	await _beat()  # she leaves it hanging; nobody does
	await hud.line("l0_bookstore")
	await _beat(0.5)
	maddison_to("side")  # pointing the way to the shelf
	await _say("l0_grab", "l0_grab_solo")
	book_bag.enabled = true
	hud.todo("Homework", "Get the book from the shelf by the side door")
	hud.notice(move_notice(), 7.0)  # for whoever gets up for it first
	await sync.gate("bag", book_bag.used)
	maddison_to("board")
	hud.todo("")
	await _beat()  # the book in your hands a moment, then chapter zero
	_put_book_down()
	# Chapter zero goes in everyone's notebook; nobody has to stop to read it.
	await Huddle.of(self).run("easy_sql_0")
	await _beat()

	# Then the lab: two practice cases, for whoever hasn't done them before.
	await lab.tutorial.run()
	maddison_to("board")
	await _beat()

	# Nerves out before the job: everyone blocks the punch bag once, and whoever has
	# can climb straight into the van.
	await _say("l0_bag", "l0_bag_solo")
	await _spar_drill(true)
	await _say("l0_garage_5", "l0_garage_5_solo")
	maddison_to("van")  # she sees them off at the van door, then stays behind
	await sync.gate("boarded", _all_aboard)
	await hud.line("l0_garage_6")
	await hud.fade(true, 1.2)
	hud.notice("Halcyon Data Systems. 11:02 p.m.", 3.5, Color(0.9, 0.9, 0.85))
	await get_tree().create_timer(2.5, false).timeout
	player.seated = false
	player.input_locked = false
	_leave()
	await hud.fade(false, 1.0)


## Maddison's line for a crew, or its version for one player.
func _say(crew_id: String, solo_id: String = "") -> void:
	await hud.line(solo_id if solo_id != "" and players.count() == 1 else crew_id)


## _say, marking the work order as she goes: each of `marks` ([key, word]) goes on
## everyone's copy (Game.mark_ticket) as she reaches that word of the line.
func _say_marking(crew_id: String, solo_id: String, marks: Array) -> void:
	var id := solo_id if solo_id != "" and players.count() == 1 else crew_id
	var text: String = VoiceLines.get_line(id).get("text", "")
	var stream := Voice.stream_for(id)
	var length := stream.get_length() if stream else Voice.read_time(text)
	for mark in marks:
		_mark_at(mark[0], length * maxi(0, text.find(mark[1])) / maxf(1.0, text.length()))
	await hud.line(id)


func _mark_at(key: String, seconds: float) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds, false).timeout
	if is_inside_tree():
		get_node("/root/Game").mark_ticket(key)


# --- The walk in -----------------------------------------------------------------

## Every machine: the opening shot. The crew stands where the pre-game lobby left
## them (lobby_spot), the roll-up door goes up, and they walk in and take the
## seats facing the whiteboard; then each player is in their own seat, in first
## person. The figures are stand-ins for the players' own bodies, which wait
## out of sight in their seats.
func open_for_crew() -> void:
	player.input_locked = true
	var ids := players.all_ids()
	for id in ids:
		var body := players.puppet(id)
		if body and body != player:
			body.visible = false
	var walkers: Array[Node3D] = []
	for id in ids:
		var i := NetPlayers.index_of(id, multiplayer)
		var spot := lobby_spot(i)
		var fig := Node3D.new()
		fig.name = "WalkIn%d" % i
		fig.transform = spot.at
		add_child(fig)
		var rig := CharacterRig.build(fig, NetPlayers.look_for(self, id))
		rig.play(_lobby_action(id, spot.pose))
		fig.set_meta("seat", mini(i, crew_seats.size() - 1))
		walkers.append(fig)
	var outside := dusk_outside(environment, self)  # the lobby's sky, so the cut from it doesn't show
	lobby_camera.make_current()
	_prewarm_inside()
	await _beat()
	await roll_door(true)
	var walks: Array[Tween] = []
	for k in walkers.size():
		var fig := walkers[k]
		(fig.get_child(0) as CharacterRig).play("idle")
		walks.append(_walk_in(fig, fig.get_meta("seat"), k * 0.7))
	# Inside once the first of them is through the door.
	await get_tree().create_timer((walkers[0].position.distance_to(WALK_IN[0]) + 1.0) / CharacterRig.WALK_SPEED, false).timeout
	flashback_camera.make_current()
	restore_outside(environment, outside)
	for t in walks:
		if t.is_running():
			await t.finished
	await _beat()
	await hud.fade(true, 0.6)
	for fig in walkers:
		fig.queue_free()
	for id in ids:
		var body := players.puppet(id)
		if body:
			body.visible = true
	await _seat_me(crew_seats[mini(players.my_index(), crew_seats.size() - 1)])
	player.camera.make_current()
	player.input_locked = false
	await hud.fade(false, 0.6)


## Draw the inside of the garage once, off screen, while the lobby shot holds: the
## first time a material is drawn its shaders are built, which stalled the cut
## inside for a few seconds (playtest 2026-10-22). From where the crew watches it
## and from a seat.
func _prewarm_inside() -> void:
	var views: Array[Transform3D] = [flashback_camera.global_transform, crew_seats[0].global_transform.translated(Vector3.UP * 0.75)]
	var shots: Array[SubViewport] = []
	for view in views:
		var shot := SubViewport.new()
		shot.name = "Prewarm"
		shot.size = Vector2i(320, 180)
		shot.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(shot)
		var cam := Camera3D.new()
		shot.add_child(cam)
		cam.global_transform = view
		cam.make_current()
		shots.append(shot)
	for i in 2:
		await RenderingServer.frame_post_draw
	for shot in shots:
		shot.queue_free()


## The rig action a player picked in the lobby (Co-op's Net.lobby_action), or `fallback`.
func _lobby_action(id: int, fallback: String) -> String:
	var net := get_node_or_null("/root/Net")
	if net and net.has_method("lobby_action"):
		return net.lobby_action(id)
	return fallback


## Walk figure `fig` from its lobby spot in through the door to briefing seat
## `seat_i`, starting after `delay` seconds, and sit it down.
func _walk_in(fig: Node3D, seat_i: int, delay: float) -> Tween:
	var top: Vector3 = CREW_SEATS[seat_i]
	var route: Array = WALK_IN.duplicate()
	if top.y < 0.6:  # the couch: round its north end to the front
		route.append(Vector3(COUCH.x - 0.9, 0, WALK_IN[-1].z))
		route.append(Vector3(COUCH.x - 0.9, 0, top.z))
	else:  # a stool: between the stools and the couch's back
		route.append(Vector3(top.x - 0.6, 0, top.z))
	var t := create_tween()
	t.tween_interval(delay)
	var from := fig.position
	for to in route:
		t.tween_callback(_face.bind(fig, to))
		t.tween_property(fig, "position", to, from.distance_to(to) / CharacterRig.WALK_SPEED)
		from = to
	var sat := Vector3(top.x, top.y - 0.45, top.z)  # the rig sits 0.45 m up
	t.tween_callback(func():
		fig.rotation.y = PI / 2  # facing the whiteboard
		(fig.get_child(0) as CharacterRig).play("sit"))
	t.tween_property(fig, "position", sat, 0.4)
	return t


## Sit this machine's player in `seat`, facing the whiteboard.
func _seat_me(seat: Seat) -> void:
	if player.is_sitting():
		player.stand_up(true)
	player.velocity = Vector3.ZERO
	var front := seat.global_position - seat.global_basis.z * 0.55  # just in front of it, where you'd stand to sit
	player.global_transform = Transform3D(seat.global_basis, Vector3(front.x, seat.global_position.y - CREW_SEATS[0].y + 0.05, front.z))
	for i in 30:
		await get_tree().physics_frame
		if player.sit(seat):
			return


# --- In a seat ---------------------------------------------------------------------

func _in_a_seat(body: Node3D) -> bool:
	if body == null:
		return false
	for seat in crew_seats:
		var off := body.global_position - seat.global_position
		if Vector2(off.x, off.z).length() < 0.3 and absf(off.y) < 0.3:
			return true
	return false


## This machine's player pulled out their notebook: tell the host.
func _on_notebook_opened() -> void:
	if not sync.forward(self, "report_open"):
		report_open(player)


## Host: `who` has looked at the work order.
func report_open(who: Node) -> void:
	var id := players.id_of(who)
	if id != 0 and not read_order.has(id):
		sync.event("_on_read_order", [id])


func _on_read_order(id: int) -> void:
	if read_order.has(id):
		return
	read_order.append(id)
	var total := players.count()
	if read_order.size() < total and body_is_mine(id):
		hud.notice("Waiting for the crew to read it (%d/%d)" % [read_order.size(), total], 4.0)
	if read_order.size() >= total and sync.is_host():
		crew_read_order.emit()


## Everyone blocks the punch bag once: hit it, and it swings back at you. The host
## hears the hit and starts the swing; every machine sees it, and each player's own
## machine decides their block.
func _spar_drill(stand_up_first := false) -> void:
	hud.todo("Shake off the nerves", SPAR_TODO)
	if stand_up_first:  # out of their seats: how to get up and over there, then how to block
		hud.notice(move_notice(), MOVE_SECONDS)
		_notice_after(spar_notice(), 8.0, MOVE_SECONDS, move_notice())
	else:
		hud.notice(spar_notice(), 8.0)
	_sparring = true
	player.combat.guard_raised.connect(_on_guard_raised)
	if sync.is_host():
		_run_bag()
	await sync.gate("sparred", crew_sparred)
	_sparring = false
	player.combat.guard_raised.disconnect(_on_guard_raised)


## Show notice `text` in `delay` seconds, unless something has replaced `after` by then.
## How to stand and walk, for the keyboard or the pad in use.
static func move_notice() -> String:
	return for_device(MOVE_NOTICE, PAD_MOVE_NOTICE, ["jump"])


## How to hit and block the bag, for the keyboard or the pad in use.
static func spar_notice() -> String:
	return for_device(SPAR_NOTICE, PAD_SPAR_NOTICE, ["attack", "block"])


## `keys` as written, or on a pad `pad_line` naming the pad buttons for `actions`.
static func for_device(keys: String, pad_line: String, actions: Array) -> String:
	if not InputGlyphs.pad:
		return keys
	return pad_line % actions.map(func(a): return InputGlyphs.of(a, true))


func _notice_after(text: String, seconds: float, delay: float, after: String) -> void:
	await get_tree().create_timer(delay, false).timeout
	if is_inside_tree() and hud._notice.text == after:
		hud.notice(text, seconds)


## Host: the drill runs until everyone has blocked the bag's swing back.
func _run_bag() -> void:
	crew.hit_blocked.connect(_on_hit_blocked)
	while spar_blocked.size() < players.count():
		await get_tree().create_timer(0.25, false).timeout
		if not is_inside_tree():
			return
	crew.hit_blocked.disconnect(_on_hit_blocked)
	crew_sparred.emit()


## Host: someone hit the bag. Unless it's mid-swing, it swings back at them, any
## time: in the drill, before it, and long after (Augustine 2026-11-05: it shouldn't
## freeze once the tutorial's done). Only the drill counts blocks or says anything.
func _on_bag_struck(by: Node) -> void:
	var id := players.id_of(by)
	if id == 0 or spar_target != 0:
		return
	sync.event("_swing_bag", [id])


func _on_guard_raised() -> void:
	_guard_at = player.combat.now()


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Every machine: hit by player `id`, the bag flies away from them, then swings back in at them.
func _swing_bag(id: int) -> void:
	var body := players.puppet(id)
	if body == null:
		return
	var to := body.global_position - punch_bag.global_position
	var dir := Vector3(to.x, 0, to.z).normalized()
	if dir == Vector3.ZERO:
		dir = Vector3.FORWARD
	var axis := (global_basis.inverse() * dir).cross(Vector3.UP).normalized()
	var tilt := func(a: float): punch_bag.basis = Basis(axis, a)
	spar_target = id
	Sfx.play(punch_bag, "bag_hit", Vector3(0, -1.1, 0))  # the punch landing, heard by everyone
	if body_is_mine(id):
		_swing_at = player.combat.now()
	if _bag_swing:
		_bag_swing.kill()  # hit again while it settles: this swing takes over
	var t := create_tween()
	_bag_swing = t
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)  # on the guard's clock
	t.tween_method(tilt, 0.0, -0.6, SPAR_TELL).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func(): swing_in = true)
	t.tween_method(tilt, -0.6, 0.45, SPAR_SWING).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(_bag_lands.bind(id))
	t.tween_method(tilt, 0.45, 0.0, SPAR_SWING * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Every machine: the bag reaches player `id`. Only their own machine decides the block.
func _bag_lands(id: int) -> void:
	swing_in = false
	spar_target = 0
	if body_is_mine(id) and _flat_distance(player.global_position, to_global(PUNCH_BAG)) < SPAR_REACH + 0.5:
		if player.take_damage(0.0, "spar") == "hit" and _sparring:
			hud.notice(for_device(SPAR_EARLY, PAD_SPAR_EARLY, ["block"]) if _guard_at >= _swing_at else for_device(SPAR_MISS, PAD_SPAR_MISS, ["block"]), 4.0)


func body_is_mine(id: int) -> bool:
	return players.puppet(id) == player


## Host: someone blocked. The bag leaves them be from now on.
func _on_hit_blocked(id: int, cause: String) -> void:
	if cause == "spar" and not spar_blocked.has(id):
		sync.event("_on_sparred", [id])


func _on_sparred(id: int) -> void:
	if not spar_blocked.has(id):
		spar_blocked.append(id)
	if spar_blocked.size() == 1:
		_open_side_door()
	if body_is_mine(id):  # so you know it landed (playtest: blocks went unnoticed)
		hud.notice(SPAR_BLOCKED, 2.5)
		# Done with the bag: straight to the van, without waiting on the others.
		van_door.enabled = true
		hud.todo("Showtime. Act like experts.", "Get in the van")


## Every machine: player `id` found the office's spare key.
func _office_key(id: int) -> void:
	office.take_key(id)


## Every machine: the key's holder unlocked the office.
func _office_open(_id: int) -> void:
	office.open()


## Every machine: player `id` took the shop bag with the book in it.
func _on_bag(id: int) -> void:
	book_bag.visible = false
	book_bag.enabled = false
	book_holder = id
	get_node("/root/Game").before_book = false
	get_node("/root/Game").notebook_changed.emit()
	sync.unlock_for([id], "achievement:book_easy_sql")  # its notebook cover, for whoever picked it up (host)
	# The book in their hands, as the notebook is: in first person for them, at
	# chest height for everyone else.
	if body_is_mine(id):
		held_book = _book(player.camera, HELD_BOOK.origin)
		held_book.basis = HELD_BOOK.basis
		held_book.add_to_group("carried")  # held in your own hands (FirstPersonBody)
		hud.todo("Cram session", "Sit down with the book")
	else:
		var body := players.puppet(id)
		if body:
			held_book = _book(body, Vector3(0, 1.1, -0.32))
			held_book.rotation.x = 1.1
		hud.todo("Someone's got the book", "Wait while a teammate reads the book")


## Every machine: the book's on Maddison's whiteboard now, out of their hands.
func _put_book_down() -> void:
	if held_book:
		held_book.queue_free()
		held_book = null


## The sliding door runs back along the van, out of the way of the crew climbing in.
func _open_side_door() -> void:
	_van_door("side", true)


## Host: someone pressed E on one of the van's doors (`key`: "w", "e" or "side").
func _on_van_panel(_p: Node, key: String) -> void:
	sync.event("_van_door", [key, not van_open.get(key, false)])


## Every machine: van door `key` opens or shuts.
func _van_door(key: String, open: bool) -> void:
	van_open[key] = open
	var door: Dictionary = van_doors[key]
	(door.panel as Interactable).prompt = VAN_DOOR_SHUT if open else VAN_DOOR_OPEN
	var t := create_tween().set_trans(Tween.TRANS_QUAD)
	if key == "side":
		t.tween_property(door.pivot, "position", SIDE_DOOR_OPEN if open else door.shut, 0.7)
	else:
		t.tween_property(door.pivot, "rotation:y", door.swing if open else 0.0, 0.4)


## Host: a player climbs into the van, once they've blocked the bag. Everyone sees
## them take the next seat.
func _on_van_door(p: Node) -> void:
	var id := players.id_of(p)
	if id == 0 or boarded.has(id) or not spar_blocked.has(id):
		return
	sync.event("_on_boarded", [id])


## Host: until the whole crew is in the van (some may have climbed in already).
func _all_aboard() -> void:
	if boarded.size() < players.count():
		await crew_boarded


func _on_boarded(id: int) -> void:
	if boarded.has(id):
		return
	boarded.append(id)
	get_node("/root/Game").van_seating.append(id)  # Level 0 seats them the same way
	var body := players.puppet(id)
	var seat := to_global(van_seats[(boarded.size() - 1) % van_seats.size()])
	if body == player:
		player.stand_up(true)  # off a briefing seat, if they climbed in from one
		player.global_position = seat
		player.velocity = Vector3.ZERO
		player.rotation.y = global_rotation.y  # facing the windscreen
		player.seated = true
		van_door.enabled = false
	elif body:
		body.global_position = seat
	var total := players.count()
	if boarded.size() < total:
		if boarded.any(body_is_mine):  # not for anyone still at the bag
			hud.notice("In the van. Waiting for the crew (%d/%d)" % [boarded.size(), total], 600.0)
	elif sync.is_host():
		crew_boarded.emit()


## Off to the job. In the World the van pulls up at Halcyon (Level 0); on its own,
## the garage starts the World there.
func _leave() -> void:
	lab.tutorial.forget_tables()  # the lab's practice tables stay in the garage
	if world:
		world.call("leave_home")
	else:
		get_node("/root/Game").open_at_home = false
		get_node("/root/Game").goto("world")


# --- The World's garage ------------------------------------------------------------

## The garage `level` keeps out of sight: its own, or one built for it.
static func for_flashback(level: Node) -> HomeBase:
	var home := level.get_node_or_null("HomeBase")
	if home is HomeBase:
		return home
	home = load(SCENE).instantiate()
	home.name = "HomeBase"
	home.transform = AT
	level.add_child(home)
	home.visible = false
	return home
