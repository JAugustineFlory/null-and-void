class_name Player
extends CharacterBody3D
## First-person player: walk, sprint, crouch, slide, landing roll, mantle, ledge
## grab and shimmy, climb, crawl through vents, shuffle along narrow ledges and
## stand on a teammate's shoulders (up to three high), sit on a chair or the
## floor. Running, jumping and climbing cost stamina. Also flashlight, interact,
## strike and block (right mouse; health and fights live in `combat`).
##
## Movement reads only `controls`, never `Input`, so a copy of this player on
## another machine moves the same way when fed the same controls. Only the
## local player reads the keyboard, takes mouse look and owns the camera.

signal died
## A sound entities could hear. `loudness` runs from 0 (silent) to 1 (a bang).
signal noise_made(at: Vector3, loudness: float)
## The notebook finished coming out of the pocket and is up in front of you.
signal notebook_raised
## The notebook is back in the pocket.
signal notebook_lowered
## A picked-up paper or card has come up in front of you to read.
signal prop_raised(prop: Node3D)
## It's back where you found it.
signal prop_lowered(prop: Node3D)
## A sticky note has gone into the open notebook (`prop` is the note, or null if
## it was freed on the way). Write it onto the page now.
signal sticky_filed(prop: Node3D)
## You're at a terminal and the camera has settled on its screen: start typing.
signal terminal_focused
## You've stepped back from a terminal and can move again.
signal terminal_left
## You've sat down (on `seat`, or the floor when null), or got back up.
signal sat_down(seat: Node3D)
signal stood_up
## Knocked off your feet (knock_down), and back up again.
signal knocked_down
signal got_up

enum Move { WALK, SLIDE, ROLL, MANTLE, HANG, CLIMB, LEDGE, RIDE, TERMINAL, VAULT, SIT, DOWN, LIFT }

## Walking pace, m/s (v0.10: 25% slower than the 3.8 it was, Augustine 2026-11-17;
## sprint is unchanged). Sprint, footstep and slide thresholds hang off it.
const WALK_SPEED := 2.9
const SPRINT_SPEED := 6.5
const CROUCH_SPEED := 1.9
const CRAWL_SPEED := 1.5
## Hurrying through a vent: faster, but you bang the duct.
const VENT_RUSH_SPEED := 2.6
## Squeezing through somewhere you barely fit (a vent, a low gap) slows you, down
## to SQUEEZE_SLOW of your speed with no room to spare. You have room once there's
## SQUEEZE_ROOM (metres) over your crawl height and SQUEEZE_WIDTH (metres, both
## sides together) beside you: what a standard body has in a standard vent.
const SQUEEZE_SLOW := 0.5
const SQUEEZE_ROOM := 0.14
const SQUEEZE_WIDTH := 0.36
const CARRY_SPEED := 1.6
const JUMP_VELOCITY := 4.3
const SLIDE_SPEED := 9.0
const SLIDE_TIME := 0.8
## Sprint lingers this long after Shift is released, so Shift-off-then-Ctrl still slides.
const SPRINT_GRACE := 0.3
const ROLL_SPEED := 5.5
const ROLL_TIME := 0.6
## A standard body's heights and radius; yours are these times body.size (CrewBody).
const STAND_HEIGHT := 1.8
## Crouching is on two feet with bent knees.
const CROUCH_HEIGHT := 1.25
## Crawling is on hands and knees: slides, rolls, vents and any gap too low to crouch through.
const CRAWL_HEIGHT := 0.85
const RADIUS := 0.32
const MOUSE_SENS := 0.0022
## Highest ledge, above your feet, you can mantle straight onto.
const MANTLE_MAX := 1.6
## Highest ledge, above your feet, you can catch with your hands and hang from.
const HANG_REACH := 2.25
## A beat after catching an edge before you can pull up.
const HANG_SETTLE := 0.15
## Hanging braced on an edge, your head leans up and in over your hands: the view
## moves this far up (x) and toward the wall (y), metres, so your arms run from
## the bottom of the screen to the edge.
const HANG_LEAN := Vector2(0.30, 0.15)
## ...but your eyes stay at least this far (metres) below the edge you hold.
const HANG_EYES_BELOW := 0.08
## How far (radians) you can turn from your stance while shuffling along a ledge.
const LEDGE_LOOK := deg_to_rad(100.0)
## Holding a wall (hanging from an edge, up a pipe, chest to the wall on a ledge),
## up to this far (radians) from facing it your head and shoulders turn with both
## hands on; further round, the hand on the side you look to lets go and you
## pivot on the other one to face away. HANG_ONE_ARM_EASE is how far back you turn
## before it takes hold again; HANG_ONE_ARM_HOLD keeps the hands from swapping
## back and forth right behind you.
const HANG_ONE_ARM := deg_to_rad(80.0)
const HANG_ONE_ARM_EASE := deg_to_rad(5.0)
const HANG_ONE_ARM_HOLD := deg_to_rad(170.0)
## Space while holding a wall and looking away from it (more than 90 degrees):
## you kick off the way you look, this fast out (x) and up (y), m/s.
const WALL_LEAP := Vector2(4.0, 3.5)
const MANTLE_UP_TIME := 0.22
## W + Space at something shin to waist high (a coffee table, a desk, a counter, a
## railing) vaults you over it if there's floor on the other side. Taller than
## that, the same keys mantle.
const VAULT_MIN := 0.3
const VAULT_MAX := 1.15
## Thicker than this on top and it's a platform to climb onto, not something to vault.
const VAULT_DEPTH := 1.0
const VAULT_UP_TIME := 0.16
const VAULT_OVER_TIME := 0.24
const VAULT_DOWN_TIME := 0.18
const MANTLE_OVER_TIME := 0.18
const SHIMMY_SPEED := 1.2
const CLIMB_SPEED := 2.2
const LEDGE_SPEED := 1.1
## Upward kick when jumping off a teammate's shoulders.
const BOOST_VELOCITY := 5.0
const MAX_STACK := 3
## Leg-up: hold crouch on the floor right up against a wall, facing it, and you're
## braced. A teammate presses E on you and steps up off your hands and back to an
## edge high over you. The wall is within BRACE_REACH (metres) of your body, and
## you face it within BRACE_FACING.
const BRACE_REACH := 0.5
const BRACE_FACING := deg_to_rad(40.0)
## A leg-up lifts the climber over LEG_UP_TIME (seconds) until their feet are
## LEG_UP_LIFT (times the braced one's size) over the floor; there they mantle
## the edge, or catch it and pull themselves up if it's higher.
const LEG_UP_LIFT := 1.8
const LEG_UP_TIME := 0.55
## How high an edge is over the floor, in metres, for where you can get up it:
## alone, a running jump catches edges up to about SOLO_REACH; a leg-up from a
## braced teammate (any size) reaches LEG_UP_REACH. An edge only teamwork gets
## you up sits between them.
const SOLO_REACH := 3.2
const LEG_UP_REACH := 3.75
## What you see on a braced teammate. Augustine approved these words (2026-11-22).
const LEG_UP_PROMPT := "[E] Take a leg-up"
## Falling faster than this lands loudly, unless you roll.
const HARD_LANDING := 7.0
const STRIKE_RANGE := 2.0
const STRIKE_COOLDOWN := 0.55
## Walking pace while reading the notebook: no sprinting, jumping or climbing.
const NOTEBOOK_WALK_SPEED := 1.4
## Mouse look is slower while reading (the notebook or a paper in your hands).
const NOTEBOOK_LOOK_SCALE := 0.3
## Reading with the cursor out, off the page the view turns that way, up to
## EDGE_LOOK_SPEED (radians per second) at the screen's edge (edge_turn).
const EDGE_LOOK_MARGIN := 0.08
const EDGE_LOOK_SPEED := 0.9
## Pixels past the edge of what you read before the view starts to turn.
const EDGE_LOOK_DEADZONE := 24.0
## The turn ramps up over at least this share of the screen past the page.
const EDGE_LOOK_MIN_ROOM := 0.04
## How far your view can drift off the held notebook before it follows (radians):
## enough to look across the spread or down a page, never enough to lose it.
const NOTEBOOK_SLACK_SIDE := 0.2
const NOTEBOOK_SLACK_DOWN := 0.2
const NOTEBOOK_SLACK_UP := 0.08
## How long pulling the notebook out of the pocket (or putting it back) takes,
## matching HeldNotebook's open motion.
const NOTEBOOK_RAISE_TIME := 0.45
## Picking up a paper or card to read: how long it takes to come up (or go back
## down), and how much of the view's height it fills while you read it.
const PICKUP_TIME := 0.4
const READ_FILL := 0.7
## Moving a sticky note from where it is into the open notebook.
const FILE_TIME := 0.5
## Using a terminal: the step to its stand point, then the camera easing onto the screen.
const TERMINAL_STEP_TIME := 0.35
const TERMINAL_FOCUS_TIME := 0.5
## How far the camera sits from the screen's focus point, metres.
const TERMINAL_FOCUS_DISTANCE := 0.55
## Sitting: your body's height above what you sit on (eyes about 1.25 m up on a
## chair, 0.8 m on the floor), and how long sitting down or getting up takes.
const SIT_HEIGHT := 0.95
## Tucked down low in a hiding spot under a desk (a Seat with `tucked`): knees up,
## head down, so the biggest crew member (CrewBody.largest()) stays under 0.7 m.
const TUCK_HEIGHT := 0.6
const SIT_TIME := 0.4
## Looking around sitting down (on a chair, the floor or a van seat): how far
## (radians) you can turn your head from the way a seat faces, and how far up
## and down you can look. A chair or van seat doesn't turn with you; on the floor
## you turn your whole body, so only the up-and-down range applies.
const SIT_LOOK := deg_to_rad(110.0)
const SIT_LOOK_UP := deg_to_rad(65.0)
const SIT_LOOK_DOWN := deg_to_rad(75.0)
## Getting up off a chair, you step this far out from it the way you're facing.
const SIT_STEP_OUT := 0.6
## Stamina, 0..STAMINA_MAX. Sprinting and climbing drain it per second; a jump,
## vault or mantle costs a lump. It comes back after STAMINA_REST
## seconds without spending: fast while you're still (standing, sitting,
## crouching), slowly on the move. Run it dry and you're winded until it's back
## to STAMINA_WINDED_UNTIL: no sprinting, and climbing is slower.
## Jumps and climbs never stop working, so being winded only slows you down.
const STAMINA_MAX := 100.0
const SPRINT_COST := 16.0
const CLIMB_COST := 12.0
const HANG_COST := 4.0
const JUMP_COST := 10.0
const MANTLE_COST := 8.0
const STAMINA_REST := 0.6
const STILL_REGEN := 45.0
const MOVING_REGEN := 10.0
const STAMINA_WINDED_UNTIL := 30.0
## Knocked down: how low you lie.
const DOWN_HEIGHT := 0.5

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var health := 100.0
## 0..STAMINA_MAX; see spend_stamina(). Read-only.
var stamina := STAMINA_MAX
## Ran out of stamina and not yet recovered to STAMINA_WINDED_UNTIL. Read-only.
var winded := false
var _stamina_rest := 0.0  # seconds since stamina was last spent
var _stamina_state := Move.WALK  # last tick's state, to charge for a move once as it starts
var _down_time := 0.0  # seconds left lying down; INF until get_up()
## Health, blocking, going down and being thrown or grabbed (scripts/combat/).
var combat: PlayerCombat
## Lying on the floor at 0 health, waiting for a teammate.
var downed: bool:
	get:
		return combat != null and combat.down
var state := Move.WALK
## True when lower than standing (crouching or crawling).
var crouching := false
var crawling := false
## True while a terminal or menu has focus.
var input_locked := false
## What you carry: the hotbar on keys 1-4 (Inventory). LevelBase hands it the
## run's inventory; a bare Player gets its own.
var inventory := Inventory.new()
## Sitting and belted in (the van): Space and Z don't stand you up and there's no
## "Stand up" prompt until it's cleared (unbuckling). Getting up any other way
## (respawn, a knock, stand_up(true)) still works, and clears it.
var sit_held := false
## Strapped into a seat (the van): look around and press E, but no walking,
## crouching or jumping. You look around from the way you face when strapped in,
## as far as on a chair (SIT_LOOK).
var seated := false:
	set(value):
		seated = value
		_seated_yaw = rotation.y
var _seated_yaw := 0.0
var hud: Node
## This tick's intent. Filled from the keyboard when `local_control` is set.
var controls := PlayerControls.new()
## True for the player at this machine; false for teammates driven from elsewhere.
var local_control := true
## Who this player stands on, and who stands on this player.
var carrier: Player = null
var rider: Player = null
## Taking a leg-up: the teammate (a Player or PlayerPuppet) lifting you, the way
## to the wall, and where you set off from.
var _lift_base: Node3D = null
var _lift_dir := Vector3.ZERO
var _lift_from := Vector3.ZERO
## Giving one: seconds left holding still while they go up off you.
var _lifting := 0.0
## The crate in your hands (Crate), if you're carrying one: both hands, slowly.
var carrying: Crate = null
## Who you play (a PlayableCrew slug); "" if not set (LevelBase sets it from your look).
var crew := ""
## The stuck lift door you're pulling on (PryGrip), holding E.
var gripping: PryGrip = null

var _volumes: Array[MovementVolume] = []
var _timer := 0.0
var _dir := Vector3.ZERO
var _crouch_was := false
var _roll_queued := false
var _was_on_floor := true
var _air_time := 0.0
## Feet height where you last stood: a hatch only catches you from below it.
var _air_from := 0.0
var _mantle_path: Array[Vector3] = []
var _hang_normal := Vector3.ZERO
var _hang_top := 0.0
## Forward must be let go after catching an edge before it pulls you up.
var _fwd_released := false
## The hand let go of a wall to look round: "l", "r" or "" (hang_free_hand).
var _hang_free := ""
## Space pressed while hanging, waiting out HANG_SETTLE to pull you up.
var _hang_jump := false
var _sprint_grace := 0.0
## The way your body faces on a narrow ledge: into the wall or out over the drop.
var _ledge_face := Vector3.ZERO
var _climb: MovementVolume
var _ledge: MovementVolume
var _step_t := 0.0
var _strike_cd := 0.0
## How big you are: your character's height scales your standing, crouching,
## crawling and sitting heights, your width and your eyes (CrewBody). Set it
## before the player enters the world (LevelBase does, from your look).
var body := CrewBody.new():
	set(value):
		var stance := stance_height
		body = value
		if _capsule:  # already built: same pose, new size
			_height = stance * body.size
			_capsule.radius = body.radius
			_capsule.height = maxf(_height, body.radius * 2.0)
			_collider.position.y = _capsule.height / 2
var _height := STAND_HEIGHT
## Your stance as a standard body's height: 1.8 standing, 1.25 crouching, 0.85
## crawling, or in between, whatever your size (your real height is this times
## body.size). Read-only; co-op sends it so teammates see the same pose.
var stance_height: float:
	get:
		return _height / body.size
var _bob_t := 0.0
## First-person motion on the camera, on top of where you look: x pitch
## (radians, + up), y dip (metres), z roll (radians, + leaning left). `_cam_pose`
## follows the move you're in (a mantle looks down at your hands); `_cam_kick`
## is a jolt (landing, catching an edge) that `_cam_jolt` rises to and eases out of.
var _cam_pose := Vector3.ZERO
var _cam_kick := Vector3.ZERO
## Where the view sits off your head, in the world (HANG_LEAN while hanging).
var _cam_lean := Vector3.ZERO
var _cam_jolt := Vector3.ZERO
## Where the hands go on a vault or mantle (see parkour_grip), set as it starts.
var _grip := {}
## The notebook model in your hands (a HeldNotebook on `camera`, from
## HeldNotebook.attach). raise/lower_notebook() call its open_book()/close_book(),
## which play the pull-out and put-away. Optional: without one only the state changes.
## It only takes mouse input while `notebook_cursor` is on.
var held_notebook: Node3D:
	set(n):
		held_notebook = n
		if n:
			n.set_process_input(notebook_cursor)
## While the notebook is held a cursor is out for clicking the pages; pushed off
## the page, the view turns that way (edge_turn). Read-only (set_notebook_cursor()).
var notebook_cursor := false
## 0 stowed in the pocket, 1 fully held up; eases between them. Read-only.
var notebook_amount := 0.0
var _notebook_held := false
## How far your view has drifted off the held notebook: x yaw (+ left), y pitch
## (+ up), radians. The book stays put inside the slack and follows past it. Read-only.
var notebook_drift := Vector2.ZERO
## The paper or card you're holding up to read (pick_up), or null. Read-only.
var held_prop: Node3D
## The hotbar item you've taken out, as you see it in your hands (HandItem), or
## null for one with no model or empty hands. Read-only.
var hand_item: Node3D
var _hand_item_id := ""
var _prop_home := {}  # where it came from: parent, local transform, collision
var _prop_read := Transform3D()  # camera-local reading pose
var _prop_size := Vector2.ZERO  # what pick_up was given: its readable face and where it points
var _prop_face := Vector3.BACK
var _prop_from := Transform3D()  # camera-local, where it started coming up from
var _prop_t := 0.0  # 0 at home .. 1 held up
var _prop_lowering := false
var _filing := {}  # a sticky note on its way into the notebook
## The terminal you're using, its stand and focus points, and how far you are into it:
## 0..1 stepping over, 1..2 the camera easing onto the screen. Read-only.
var terminal_amount := 0.0
var _term_stand: Node3D
var _term_focus: Node3D
var _term_leaving := false
var _term_from := Transform3D()
var _term_look_from := Basis()
## The seat you're on (a Seat), or null on the floor or standing. Read-only.
var seat: Node3D
## 0 standing, 1 sat down; eases between them. Read-only.
var sit_amount := 0.0
var _sit_from := Transform3D()  # where you stood before sitting on a chair; where you'll stand up
var _sit_to := Transform3D()
var _sit_leaving := false

var head: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var _capsule: CapsuleShape3D
var _collider: CollisionShape3D
var _ray: RayCast3D


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 0.3
	_collider = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = body.radius
	_height = body.stand
	_capsule.height = body.stand
	_collider.shape = _capsule
	_collider.position.y = body.stand / 2
	add_child(_collider)

	head = Node3D.new()
	head.position.y = body.eyes(body.stand)
	add_child(head)
	camera = Camera3D.new()
	camera.fov = 78
	camera.near = 0.05
	camera.current = local_control
	head.add_child(camera)

	flashlight = SpotLight3D.new()
	flashlight.spot_range = 18.0
	flashlight.spot_angle = 26.0
	flashlight.spot_attenuation = 0.8
	flashlight.light_energy = 3.0
	flashlight.light_color = Color(1.0, 0.95, 0.82)
	flashlight.shadow_enabled = true
	flashlight.position = Vector3(0.18, -0.15, 0)
	camera.add_child(flashlight)

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -2.4)
	_ray.add_exception(self)
	_ray.collide_with_areas = false
	_ray.set_collision_mask_value(VentGrille.AIM_LAYER, true)  # an open vent grille: aimed at, walked through
	camera.add_child(_ray)

	if local_control:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_add_body_mesh()
	combat = PlayerCombat.create(self)
	if local_control: FirstPersonBody.attach(self)  # your own body, seen from your eyes
	SfxSteps.attach(self)


## Turn your view right by `yaw` and down by `pitch` (radians); a held notebook
## drifts, then follows.
func _turn_view(yaw: float, pitch: float) -> void:
	var yaw0 := rotation.y
	var pitch0 := head.rotation.x
	rotate_y(-yaw)
	if state == Move.LEDGE:
		_clamp_ledge_yaw()
	elif state == Move.SIT and is_instance_valid(seat):
		rotation.y = _turned_within(_seat_yaw(), yaw0, yaw)
	elif seated:
		rotation.y = _turned_within(_seated_yaw, yaw0, yaw)
	if _sitting_look():
		head.rotation.x = clampf(head.rotation.x - pitch, -SIT_LOOK_DOWN, SIT_LOOK_UP)
	else:
		head.rotation.x = clamp(head.rotation.x - pitch, -1.45, 1.45)
	if _notebook_held or _prop_settled():
		_drift_notebook(wrapf(rotation.y - yaw0, -PI, PI), head.rotation.x - pitch0)


## Up in front of you and read: what you hold drifts with your view like the notebook.
func _prop_settled() -> bool:
	return held_prop != null and _prop_t >= 1.0 and not _prop_lowering


## Reading with the cursor out: over what you're reading (`reading`, its rect on
## screen) the view holds still, so its tabs and lines can be clicked; once the
## cursor leaves it, the view turns that way (radians per second: x right, y
## down), faster the nearer the screen's edge. Without a rect, only a band at
## each edge (EDGE_LOOK_MARGIN of the screen) turns. However big the page is on
## screen, the outer EDGE_LOOK_MIN_ROOM of each edge always turns.
func edge_turn(cursor: Vector2, screen: Vector2, reading := Rect2()) -> Vector2:
	var turn := Vector2.ZERO
	if screen.x <= 0.0 or screen.y <= 0.0 or not Rect2(Vector2.ZERO, screen).has_point(cursor):
		return turn
	var inner := reading if reading.has_area() else Rect2(screen * EDGE_LOOK_MARGIN, screen * (1.0 - 2.0 * EDGE_LOOK_MARGIN))
	inner = inner.grow(EDGE_LOOK_DEADZONE)
	# A page that reaches past the screen (held close, or a tall spread) still
	# leaves a band at each edge that turns.
	var band := Rect2(screen * EDGE_LOOK_MIN_ROOM, screen * (1.0 - 2.0 * EDGE_LOOK_MIN_ROOM))
	inner = inner.intersection(band) if inner.intersects(band) else band
	turn.x = _edge_axis(cursor.x, inner.position.x, inner.end.x, screen.x)
	turn.y = _edge_axis(cursor.y, inner.position.y, inner.end.y, screen.y)
	return turn * EDGE_LOOK_SPEED


## -1..1 along one axis: 0 between `lo` and `hi`, easing up to 1 at the screen's edge.
static func _edge_axis(at: float, lo: float, hi: float, screen: float) -> float:
	var room := screen * EDGE_LOOK_MIN_ROOM  # even when the page reaches the edge
	if at < lo:
		return -pow(clampf((lo - at) / maxf(lo, room), 0.0, 1.0), 2.0)
	if at > hi:
		return pow(clampf((at - hi) / maxf(screen - hi, room), 0.0, 1.0), 2.0)
	return 0.0


## Where the notebook or the paper you hold is on screen (empty if neither):
## its pages, not the hands and sleeves holding them, which reach off the screen.
func reading_rect() -> Rect2:
	var root: Node3D = held_prop if held_prop else (held_notebook.get("book_root") if held_notebook and _notebook_held else null)
	if root == null or not is_instance_valid(root):
		return Rect2()
	var rect := Rect2()
	var first := true
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or str(root.get_path_to(g)).contains("Hand/"):
			continue
		var box := g.get_aabb()
		for i in 8:
			var corner := g.global_transform * box.get_endpoint(i)
			if camera.is_position_behind(corner):
				continue
			var at := camera.unproject_position(corner)
			rect = Rect2(at, Vector2.ZERO) if first else rect.expand(at)
			first = false
	return rect


func _edge_look(delta: float) -> void:
	if not (local_control and notebook_cursor and _reading()) or input_locked or state == Move.TERMINAL:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE or not get_window().has_focus():
		return
	var turn := edge_turn(get_viewport().get_mouse_position(), get_viewport().get_visible_rect().size, reading_rect())
	if turn != Vector2.ZERO:
		_turn_view(turn.x * delta, turn.y * delta)


## The right stick turns the view (PadInput: look speed, dead zone, invert).
## Reading the notebook or a paper, it scrolls the page instead (the notebook's job).
func _pad_look(delta: float) -> void:
	if not local_control or input_locked or state == Move.TERMINAL or downed or _reading():
		return
	var turn := PadInput.look_turn(delta)
	if turn != Vector2.ZERO:
		_turn_view(turn.x, turn.y)


## D-pad right: take out the next thing on the hotbar; past the last, put it away.
func _next_hotbar_item() -> void:
	for slot in range(inventory.active + 1, Inventory.HOTBAR_SIZE):
		if inventory.hotbar[slot] != "":
			inventory.use_slot(slot)
			return
	if inventory.active >= 0:
		inventory.use_slot(inventory.active)


func _unhandled_input(event: InputEvent) -> void:
	if input_locked or not local_control:
		return
	if state == Move.TERMINAL:
		return  # the screen has the mouse and keys; the terminal UI calls leave_terminal()
	if event is InputEventMouseMotion and _mouse_looks():
		var sens := MOUSE_SENS * (NOTEBOOK_LOOK_SCALE if _reading() else 1.0)
		_turn_view(event.relative.x * sens, event.relative.y * sens)
	elif event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
	elif event is InputEventKey and event.pressed and not event.echo and not _reading() \
			and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_4:
		inventory.use_slot(event.physical_keycode - KEY_1)  # reading, 1-4 turn the notebook's tabs
	elif event.is_action_pressed("interact"):
		if _leave_by_interact():
			stand_up()  # E got you into a hiding spot; E gets you out
			return
		if carrying:
			carrying.set_down(self)  # E with a crate in your hands sets it down
			return
		var target := _look_target()
		if target and target.has_method("interact"):
			target.interact(self)
	elif event.is_action_pressed("alt_interact"):
		var target := _look_target()
		if target and target.has_method("interact_alt"):
			target.interact_alt(self)
	elif event.is_action_pressed("hotbar_next") and not _reading():
		_next_hotbar_item()
	elif event.is_action_pressed("block") and not _reading() and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _from_pad(event)):
		if not _counter_throw():
			combat.raise_guard()
	elif event.is_action_pressed("attack") and not _hands_full():
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _from_pad(event):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif not FirstAidCabinet.use_on_self(self) and not _counter_blast():  # (the kit in your hands patches you up)
			_strike()


## Something throwable in your hands: the block button throws it (Counterplay).
func _counter_throw() -> bool:
	if inventory == null or not Counterplay.throwable(inventory.active_item()):
		return false
	var c := Counterplay.of(self)
	return c != null and c.throw_held()


## Sitting in a seat you leave with E (a hiding spot), and free to get up.
func _leave_by_interact() -> bool:
	return state == Move.SIT and not _sit_leaving and not sit_held and is_instance_valid(seat) and seat.get("leave_on_interact") == true


## A fire extinguisher in your hands: a blast instead of a punch (Counterplay).
func _counter_blast() -> bool:
	if inventory == null or inventory.active_item() != Counterplay.EXTINGUISHER:
		return false
	var c := Counterplay.of(self)
	if c:
		c.blast()
	return true


static func _from_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


func _physics_process(delta: float) -> void:
	_strike_cd = max(0.0, _strike_cd - delta)
	if local_control:
		controls.read_local(input_locked or seated)
	step(delta)
	_update_head(delta)
	if local_control:
		_update_prompt()


## Advance movement by one physics tick using `controls`.
func step(delta: float) -> void:
	var jump_pressed := controls.jump
	controls.jump = false
	var sit_pressed := controls.sit
	controls.sit = false
	_tick_stamina(delta)
	_lifting = maxf(0.0, _lifting - delta)
	if _lifting > 0.0 or gripping:
		jump_pressed = false  # braced under a teammate going up off you, or pulling on a door
	if gripping and (not controls.use or downed or not is_instance_valid(gripping) or not gripping.enabled \
			or global_position.distance_to(gripping.global_position) > PryDoors.REACH + body.radius + 0.5):
		let_go_grip()
	var crouch_pressed := controls.crouch and not _crouch_was
	_crouch_was = controls.crouch
	if _notebook_held and state in [Move.MANTLE, Move.HANG, Move.CLIMB, Move.VAULT]:
		lower_notebook()  # you need both hands
	match state:
		Move.MANTLE:
			_step_mantle(delta)
		Move.VAULT:
			_step_vault(delta)
		Move.RIDE:
			_step_ride(jump_pressed, crouch_pressed)
		Move.LIFT:
			_step_lift(delta)
		Move.HANG:
			_step_hang(delta, jump_pressed, crouch_pressed)
		Move.CLIMB:
			_step_climb(delta, jump_pressed)
		Move.LEDGE:
			_step_ledge(delta, jump_pressed)
		Move.TERMINAL:
			_step_terminal(delta)
		Move.SIT:
			_step_sit(delta, jump_pressed or sit_pressed)
		Move.DOWN:
			_step_down(delta)
		_:
			if sit_pressed and not _notebook_held and sit():  # RB turns the held notebook's tabs
				return
			_step_ground(delta, jump_pressed, crouch_pressed)


## A hit from `cause` (see PlayerCombat.CAUSES): blocked, hurt, down or dead.
func take_damage(amount: float, cause: String = "") -> String:
	return combat.take_damage(amount, cause)


func heal_full() -> void:
	health = 100.0
	if hud:
		hud.damage_flash(health)


func respawn(at: Transform3D) -> void:
	_end_sit()
	_end_down()
	stamina = STAMINA_MAX
	winded = false
	if rider:
		rider._leave_carrier()
	_leave_carrier()
	global_transform = at
	_seated_yaw = rotation.y
	velocity = Vector3.ZERO
	head.rotation = Vector3.ZERO
	_cam_pose = Vector3.ZERO
	_cam_kick = Vector3.ZERO
	_cam_jolt = Vector3.ZERO
	_cam_lean = Vector3.ZERO
	state = Move.WALK
	_set_crouch(false)
	lower_notebook(true)
	put_down(true)
	_end_filing()
	_end_terminal(false)
	combat.reset()
	heal_full()


# --- Notebook --------------------------------------------------------------

## Pull the notebook out of your pocket and hold it up. You can still look around
## and walk slowly. False if your hands are busy (climbing, hanging, mantling).
func raise_notebook() -> bool:
	if state in [Move.MANTLE, Move.HANG, Move.CLIMB, Move.VAULT]:
		return false
	if _notebook_held:
		return true
	put_down()  # one thing in your hands at a time
	_notebook_held = true
	notebook_drift = Vector2.ZERO
	_pose_notebook()
	if held_notebook:
		held_notebook.open_book()
	set_notebook_cursor(_wants_cursor())
	return true


## Put the notebook back. `instant` skips the motion (respawns, cutscenes).
func lower_notebook(instant: bool = false) -> void:
	var was_out := _notebook_held or notebook_amount > 0.0
	var was_held := _notebook_held
	_notebook_held = false
	if was_held and held_notebook:
		held_notebook.close_book()
	if was_held:
		set_notebook_cursor(false)
	if instant and was_out:
		notebook_amount = 0.0
		if held_notebook:
			held_notebook.visible = false
		notebook_lowered.emit()
	elif was_held and notebook_amount == 0.0:
		notebook_lowered.emit()  # put back before it had started up: it's down already


## Tab: raise or lower. Returns whether the notebook is now held.
func toggle_notebook() -> bool:
	if _notebook_held:
		lower_notebook()
		return false
	return raise_notebook()


func is_holding_notebook() -> bool:
	return _notebook_held


## While reading (the notebook, or a paper you picked up) the cursor is out to click
## the pages (tabs, next page, "+ add"), so a trackpad can click them; pushing it to
## the edge of what you read looks that way (edge_turn).
func set_notebook_cursor(on: bool) -> void:
	on = on and _reading()
	notebook_cursor = on
	if held_notebook:
		held_notebook.set_process_input(on)  # the pages only take clicks with the cursor up
	if held_prop:
		held_prop.set_process_input(on)
	if local_control and not input_locked and state != Move.TERMINAL:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


## Your view turned by `yaw`, `pitch` while holding the notebook: the book stays
## where it is in front of you until you look past the slack, then comes along.
func _drift_notebook(yaw: float, pitch: float) -> void:
	notebook_drift.x = clampf(notebook_drift.x + yaw, -NOTEBOOK_SLACK_SIDE, NOTEBOOK_SLACK_SIDE)
	notebook_drift.y = clampf(notebook_drift.y + pitch, -NOTEBOOK_SLACK_DOWN, NOTEBOOK_SLACK_UP)
	_pose_notebook()
	if _prop_settled() and is_instance_valid(held_prop):
		held_prop.transform = Transform3D(_drift_basis()) * _prop_read  # now, not on the next frame


## Turns the held notebook (the HeldNotebook node itself; Graphics poses its book
## inside) back against the drift, so it holds still in the room. Body yaw then
## head pitch: undo the pitch, the yaw drift, then pitch back to where the book was.
func _pose_notebook() -> void:
	if not held_notebook or not is_instance_valid(held_notebook):
		return
	held_notebook.transform = Transform3D(_drift_basis(), held_notebook.position)


## The turn that holds what you read still in the room against `notebook_drift`.
func _drift_basis() -> Basis:
	var pitch := head.rotation.x
	return Basis(Vector3.RIGHT, -pitch) * Basis(Vector3.UP, -notebook_drift.x) * Basis(Vector3.RIGHT, pitch - notebook_drift.y)


## The cursor is out whenever this player reads.
func _wants_cursor() -> bool:
	return local_control


## Does moving the mouse turn your head right now?
func _mouse_looks() -> bool:
	if _reading():
		return not notebook_cursor
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


# --- Picking things up -----------------------------------------------------

## Lift a paper or card up in front of you to read it. It comes off the desk or
## wall over PICKUP_TIME and ends up facing you, filling READ_FILL of the view's
## height; `prop_raised` fires then. `size` is its readable face in metres and
## `face` the local direction that face points (+Z for a poster on a wall,
## Vector3.UP for one lying on a desk). You can walk slowly and look around while
## you read: a cursor is out (set_notebook_cursor), and pushing it off the page turns the view. It doesn't collide
## while held. False if your hands are busy or you're not on your feet.
func pick_up(prop: Node3D, size := Vector2(0.21, 0.28), face := Vector3.BACK) -> bool:
	if prop == null or held_prop or not _filing.is_empty() or not state in [Move.WALK, Move.SIT]:
		return false
	lower_notebook()
	held_prop = prop
	_prop_home = {"parent": prop.get_parent(), "transform": prop.transform}
	if prop is CollisionObject3D:
		_prop_home["layer"] = prop.collision_layer
		_prop_home["mask"] = prop.collision_mask
		prop.collision_layer = 0  # not in your face, and not what E aims at
		prop.collision_mask = 0
	prop.reparent(camera, true)
	_prop_from = prop.transform
	_prop_size = size
	_prop_face = face
	_prop_read = read_pose(size, face)
	notebook_drift = Vector2.ZERO
	_prop_t = 0.0
	_prop_lowering = false
	set_notebook_cursor(_wants_cursor())
	return true


## Put what you're holding back where it came from (`prop_lowered` when it's
## there). `instant` skips the motion.
func put_down(instant: bool = false) -> void:
	if held_prop == null:
		return
	if not is_instance_valid(held_prop):
		_drop_prop()
		return
	_prop_lowering = true
	if not instant:
		Sfx.play_flat(self, "paper_down")  # set back where it was
	if instant:
		_prop_t = 0.0
		_return_prop()


func is_holding_prop() -> bool:
	return held_prop != null and not _prop_lowering


## Hold what you're reading up closer, filling `fill` of the view's height rather
## than READ_FILL (still no wider than the view): for a page printed small.
func set_read_fill(fill: float) -> void:
	if held_prop and not _prop_lowering:
		_prop_read = read_pose(_prop_size, _prop_face, fill)


## Camera-local pose for reading something `size` big whose readable side points
## along its local `face`: centred, tilted back a little, as close as it needs to
## be to fill `fill` of the view's height.
func read_pose(size: Vector2, face := Vector3.BACK, fill := READ_FILL) -> Transform3D:
	var tan_v := tan(deg_to_rad(camera.fov / 2.0))
	var aspect := 16.0 / 9.0
	if is_inside_tree():
		var rect := get_viewport().get_visible_rect()
		aspect = rect.size.x / maxf(rect.size.y, 1.0)
	var wide := minf(0.9 * fill / READ_FILL, 0.96)
	var d := maxf(size.y / 2.0 / (tan_v * fill), size.x / 2.0 / (tan_v * aspect * wide))
	# Turn the readable side to face the camera (+Z in camera space), upright.
	var turn := Basis.IDENTITY
	if face.normalized().is_equal_approx(Vector3.UP):
		turn = Basis(Vector3.RIGHT, -PI / 2)
	elif not face.normalized().is_equal_approx(Vector3.BACK):
		turn = Basis(Quaternion(face.normalized(), Vector3.BACK))
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-8.0))
	return Transform3D(tilt * turn.inverse(), Vector3(0, -0.01, -d))


## Take a sticky note and put it in the notebook: the notebook comes out, then the
## note moves from where it is onto the open page and `sticky_filed` fires. With
## `keep` (a note stuck to a terminal, copied rather than taken) it stays where it
## is and a copy goes in; otherwise it's hidden as you take it, and the caller
## removes it. False if your hands are busy or the notebook can't come out.
func file_into_notebook(prop: Node3D, keep: bool = false) -> bool:
	if prop == null or not _filing.is_empty() or state == Move.TERMINAL:
		return false
	if not raise_notebook():
		return false
	var copy := prop.duplicate(0) as Node3D  # just the look: no script, no signals
	if copy is CollisionObject3D:
		copy.collision_layer = 0
		copy.collision_mask = 0
	camera.add_child(copy)
	copy.global_transform = prop.global_transform
	copy.visible = true
	if not keep:
		prop.visible = false
	_filing = {"copy": copy, "prop": prop, "from": copy.transform, "t": 0.0}
	return true


func is_filing() -> bool:
	return not _filing.is_empty()


## The copy of the note travelling into the notebook while filing, or null.
func filing_note() -> Node3D:
	var copy = _filing.get("copy")
	return copy if is_instance_valid(copy) else null


## How far the note is into the notebook: 0 just picked off, 1 on the page; 0 when not filing.
func filing_progress() -> float:
	return _filing.get("t", 0.0)


func _reading() -> bool:
	return _notebook_held or is_holding_prop()


## The hotbar item you've taken out, in your hands in first person. It's put away
## (hidden) while your hands are busy: climbing, fighting, reading, typing, down.
func _show_hand_item() -> void:
	if not local_control or camera == null:
		return
	var want := inventory.active_item() if inventory else ""
	if want != _hand_item_id:
		_hand_item_id = want
		if hand_item:
			hand_item.queue_free()
		hand_item = HandItem.make(want, camera)
	if hand_item:
		var fp := get_node_or_null("FirstPersonBody")
		var free: bool = fp.current_action() in ["idle", "sit", "sit_floor"] if fp else state == Move.WALK
		hand_item.visible = free and not _reading() and not downed and carrying == null


## Something in your hands: no sprinting, jumping or climbing.
func _hands_full() -> bool:
	return _notebook_held or held_prop != null or not _filing.is_empty() or carrying != null


func _animate_prop(delta: float) -> void:
	if held_prop == null:
		return
	if not is_instance_valid(held_prop):
		_drop_prop()
		return
	if _prop_lowering:
		_prop_t = maxf(0.0, _prop_t - delta / PICKUP_TIME)
		if _prop_t == 0.0:
			_return_prop()
			return
		var home: Node = _prop_home.parent
		var home_cam: Transform3D = _prop_from
		if is_instance_valid(home) and home is Node3D:
			home_cam = camera.global_transform.affine_inverse() * (home as Node3D).global_transform * _prop_home.transform
		held_prop.transform = home_cam.interpolate_with(Transform3D(_drift_basis()) * _prop_read, smoothstep(0.0, 1.0, _prop_t))
		return
	if _prop_t < 1.0:
		_prop_t = minf(1.0, _prop_t + delta / PICKUP_TIME)
		var pose := _prop_from.interpolate_with(_prop_read, smoothstep(0.0, 1.0, _prop_t))
		pose.origin.y += sin(_prop_t * PI) * 0.04  # lifted, not slid
		held_prop.transform = pose
		if _prop_t == 1.0:
			prop_raised.emit(held_prop)
	else:
		held_prop.transform = Transform3D(_drift_basis()) * _prop_read


## Back on its desk or wall, colliding again.
func _return_prop() -> void:
	var prop := held_prop
	var home: Node = _prop_home.get("parent")
	if is_instance_valid(home):
		prop.reparent(home, false)
		prop.transform = _prop_home.transform
	if prop is CollisionObject3D and _prop_home.has("layer"):
		prop.collision_layer = _prop_home.layer
		prop.collision_mask = _prop_home.mask
	prop.set_process_input(true)
	_drop_prop()
	prop_lowered.emit(prop)


func _drop_prop() -> void:
	held_prop = null
	_prop_home = {}
	_prop_lowering = false
	_prop_t = 0.0
	if not _notebook_held:
		set_notebook_cursor(false)


func _animate_filing(delta: float) -> void:
	if _filing.is_empty():
		return
	# Untyped: a typed var errors on a freed object, and the note can be freed
	# under us (a level clearing it, a teammate's pickup).
	var copy = _filing.copy
	if not is_instance_valid(copy):
		_filing = {}
		return
	if not is_instance_valid(_filing.prop):
		_end_filing()  # the note is gone: nothing to file
		return
	if not _notebook_held:
		_end_filing()  # the notebook went away first
		return
	if notebook_amount < 1.0:
		return  # wait for the notebook to be up and open
	_filing.t = minf(1.0, _filing.t + delta / FILE_TIME)
	var page := camera.global_transform.affine_inverse() * _notebook_page()
	var t := smoothstep(0.0, 1.0, _filing.t)
	var pose: Transform3D = (_filing.from as Transform3D).interpolate_with(page, t)
	pose.origin.y += sin(_filing.t * PI) * 0.05
	copy.transform = pose
	if _filing.t == 1.0:
		var prop: Node3D = _filing.prop
		_end_filing()
		sticky_filed.emit(prop)


## Where a filed note lands: on the held notebook's open page, or where the
## notebook would be held without a model.
func _notebook_page() -> Transform3D:
	if held_notebook and is_instance_valid(held_notebook):
		var book = held_notebook.get("book_root")
		var at: Node3D = book if book is Node3D else held_notebook
		return at.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.8), Vector3(0.05, 0.0, 0.005))
	return camera.global_transform * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-38)).scaled(Vector3.ONE * 0.8), Vector3(0.04, -0.3, -0.42))


func _end_filing() -> void:
	if _filing.is_empty():
		return
	var copy = _filing.copy
	if is_instance_valid(copy):
		copy.queue_free()
	_filing = {}


# --- Terminals -------------------------------------------------------------

## Step up to a terminal: you move onto `stand` (its position and facing; -Z looks
## at the terminal) while your eyes turn onto the screen, then the camera eases in
## to `focus` and movement locks.
## `focus` is the terminal's TerminalScreen (the camera goes to its
## focus_transform()) or any Node3D on the screen with +Z pointing out of it. `terminal_focused` fires when the
## camera has settled. False if you're busy (mid-air, climbing, on shoulders).
func use_terminal(stand: Node3D, focus: Node3D) -> bool:
	if state != Move.WALK or not is_on_floor() or rider or carrier:
		return false
	lower_notebook()
	put_down()
	_term_stand = stand
	_term_focus = focus
	_term_from = global_transform
	_term_look_from = camera.global_basis
	_term_leaving = false
	terminal_amount = 0.0
	state = Move.TERMINAL
	velocity = Vector3.ZERO
	if local_control and not input_locked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # to hover and click lines on the screen
	return true


## Esc or E at the terminal: the camera eases back and you can move again.
func leave_terminal() -> void:
	if state == Move.TERMINAL and not _term_leaving:
		_term_leaving = true
		terminal_amount = minf(terminal_amount, 2.0)


## How far you've looked down from a terminal's screen at the notebook in your
## hands (0 at the screen, 1 down; TerminalNotebook sets it): the view tips down
## and leans back.
var terminal_look := 0.0
const TERMINAL_LOOK_DOWN := 22.0
const TERMINAL_LEAN_BACK := 0.15


func is_using_terminal() -> bool:
	return state == Move.TERMINAL


## The camera has settled on the screen (and isn't easing back).
func is_terminal_focused() -> bool:
	return state == Move.TERMINAL and not _term_leaving and terminal_amount >= 2.0


## Your eyes on the screen from where your head is: what you look at while stepping
## up, before the camera moves in.
func _terminal_aim() -> Basis:
	var view := terminal_view()
	var at := view.origin - view.basis.z.normalized() * TERMINAL_FOCUS_DISTANCE
	var from := head.global_position
	if from.distance_squared_to(at) < 0.0001:
		return view.basis
	return Basis.looking_at(at - from, Vector3.UP)


## Where the camera ends up at the terminal: the screen's focus_transform(), or
## TERMINAL_FOCUS_DISTANCE out from a plain focus point, looking straight at it.
func terminal_view() -> Transform3D:
	if _term_focus.has_method("focus_transform"):
		return _term_focus.focus_transform(camera.fov)
	var at := _term_focus.global_position
	var eye := at + _term_focus.global_basis.z.normalized() * TERMINAL_FOCUS_DISTANCE
	return Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP)


func _step_terminal(delta: float) -> void:
	velocity = Vector3.ZERO
	if _term_stand == null or not is_instance_valid(_term_stand) or (_term_focus and not is_instance_valid(_term_focus)):
		_end_terminal(true)
		return
	if _term_leaving:
		terminal_amount = move_toward(terminal_amount, 1.0, delta / TERMINAL_FOCUS_TIME)
		if terminal_amount <= 1.0:
			_end_terminal(true)
		return
	if terminal_amount >= 2.0:
		return
	if terminal_amount < 1.0:
		terminal_amount = minf(1.0, terminal_amount + delta / TERMINAL_STEP_TIME)
		var to := _term_stand.global_position
		var fwd := -_term_stand.global_basis.z
		var stand := Transform3D(Basis(Vector3.UP, atan2(-fwd.x, -fwd.z)), Vector3(to.x, global_position.y, to.z))
		var t := smoothstep(0.0, 1.0, terminal_amount)
		global_transform = _term_from.interpolate_with(stand, t)
		if _term_focus == null:
			head.rotation.x = lerpf(head.rotation.x, 0.0, t)
	elif _term_focus == null:
		terminal_amount = 2.0
		terminal_focused.emit()
	else:
		terminal_amount = minf(2.0, terminal_amount + delta / TERMINAL_FOCUS_TIME)
		if terminal_amount == 2.0:
			terminal_focused.emit()


func _end_terminal(announce: bool) -> void:
	var was := state == Move.TERMINAL or terminal_amount > 0.0
	if state == Move.TERMINAL:
		state = Move.WALK
		if _term_leaving and is_instance_valid(_term_focus):
			# Hand the view back where it is, still on the screen, so nothing snaps.
			var look := -_terminal_aim().z
			rotation.y = atan2(-look.x, -look.z)
			head.rotation.x = clampf(asin(clampf(look.y, -1.0, 1.0)), -1.45, 1.45)
	terminal_amount = 0.0
	terminal_look = 0.0
	_term_stand = null
	_term_focus = null
	_term_leaving = false
	camera.transform = Transform3D.IDENTITY
	if was and local_control and not input_locked and not _reading():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if was and announce:
		terminal_left.emit()


func _process(delta: float) -> void:
	_edge_look(delta)
	_pad_look(delta)
	_show_hand_item()
	_animate_prop(delta)
	_animate_filing(delta)
	_pose_notebook()
	var target := 1.0 if _notebook_held else 0.0
	if notebook_amount == target:
		return
	notebook_amount = move_toward(notebook_amount, target, delta / NOTEBOOK_RAISE_TIME)
	if notebook_amount == 1.0:
		notebook_raised.emit()
	elif notebook_amount == 0.0:
		notebook_lowered.emit()


# --- Sitting -------------------------------------------------------------

## Sit down: on `on_seat` (a Seat: you turn and lower onto it) or, with null, on
## the floor where you stand. You can look around, read and use things you can
## reach; Space or Z stands you up (stand_up). False if you can't: mid-air, busy,
## on or under a teammate, in a vent, or the seat is taken.
func sit(on_seat: Node3D = null) -> bool:
	if state != Move.WALK or rider or carrier or not _filing.is_empty():
		return false
	if not on_seat and not is_on_floor():
		return false  # a chair catches you; the floor needs you on it
	if in_volume(MovementVolume.Kind.VENT) or crawling:
		return false
	if on_seat:
		if on_seat.has_method("is_free") and not on_seat.is_free(self):
			return false
		on_seat.set("occupant", self)
	seat = on_seat
	_sit_from = global_transform
	_sit_to = global_transform
	if on_seat:
		var fwd := -on_seat.global_basis.z
		_sit_to = Transform3D(Basis(Vector3.UP, atan2(-fwd.x, -fwd.z)), on_seat.global_position)
	_sit_leaving = false
	sit_amount = 0.0
	state = Move.SIT
	velocity = Vector3.ZERO
	_height = body.tuck if on_seat and on_seat.get("tucked") == true else body.sit
	crouching = false
	crawling = false
	_capsule.height = _height
	_collider.position.y = _height / 2
	sat_down.emit(on_seat)
	return true


## Get back up, facing the way you're looking: off a chair you step out that
## way (or back where you came from, if that's blocked); off the floor you rise
## where you are (into a crouch if something's overhead). `instant` skips the motion.
func stand_up(instant: bool = false) -> void:
	if state != Move.SIT or (sit_held and not instant):
		return
	if not _sit_leaving and _sit_from.origin.distance_to(_sit_to.origin) > 0.01:
		var out := Vector3(_sit_to.origin.x, _sit_from.origin.y, _sit_to.origin.z) + _forward() * SIT_STEP_OUT
		if _fits(out, body.stand):
			_sit_from.origin = out
	_sit_leaving = true
	if instant:
		_end_sit()


func is_sitting() -> bool:
	return state == Move.SIT


func _step_sit(delta: float, stand_pressed: bool) -> void:
	velocity = Vector3.ZERO
	if _sit_from.origin != _sit_to.origin and not is_instance_valid(seat):
		_sit_leaving = true  # the chair's gone
	if stand_pressed and not _sit_leaving:
		stand_up()
	var settling := sit_amount < 1.0
	sit_amount = move_toward(sit_amount, 0.0 if _sit_leaving else 1.0, delta / SIT_TIME)
	if _sit_from.origin.distance_to(_sit_to.origin) > 0.01:
		# Onto the chair, turning to face the way it does; or back off it, looking
		# wherever you were looking. Once you're down, the view is yours again.
		var t := smoothstep(0.0, 1.0, sit_amount)
		global_position = _sit_from.origin.lerp(_sit_to.origin, t)
		if settling and not _sit_leaving:
			rotation.y = lerp_angle(_sit_from.basis.get_euler().y, _sit_to.basis.get_euler().y, t)
	if not _sit_leaving:
		# Looking further up or down than you can sitting: the head eases back into range.
		head.rotation.x = move_toward(head.rotation.x, clampf(head.rotation.x, -SIT_LOOK_DOWN, SIT_LOOK_UP), delta * 3.0)
	if _sit_leaving and sit_amount <= 0.0:
		_end_sit()


func _end_sit() -> void:
	if state != Move.SIT:
		return
	if is_instance_valid(seat) and seat.get("occupant") == self:
		seat.set("occupant", null)
	if _sit_from.origin.distance_to(_sit_to.origin) > 0.01:
		global_position = _sit_from.origin
	seat = null
	sit_held = false
	sit_amount = 0.0
	_sit_leaving = false
	state = Move.WALK
	if _can_stand():
		_set_stance(body.stand)
	else:
		_set_stance(maxf(_room(global_position), body.crawl))
	stood_up.emit()


## Sitting down or strapped in: the view keeps to a seated person's range.
func _sitting_look() -> bool:
	return seated or (state == Move.SIT and not _sit_leaving)


## The way the chair you're on faces (yaw).
func _seat_yaw() -> float:
	var fwd := -seat.global_basis.z
	return atan2(-fwd.x, -fwd.z)


## `from` turned right by `yaw`, kept within SIT_LOOK of `center`. The turn isn't
## wrapped first, so one big flick of the mouse can't swing you round the back.
func _turned_within(center: float, from: float, yaw: float) -> float:
	return center + clampf(angle_difference(center, from) - yaw, -SIT_LOOK, SIT_LOOK)


# --- Stamina and knocks ------------------------------------------

## Use up `amount` of stamina (Combat: a block, a struggle). Running it dry leaves
## you winded. Returns false, spending nothing, if you're winded or it's 0.
func spend_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	_stamina_rest = 0.0
	if winded:
		return false
	stamina = maxf(0.0, stamina - amount)
	if stamina <= 0.0:
		winded = true
	return true


## Give back `amount` of stamina (a pickup, a breather).
func restore_stamina(amount: float) -> void:
	stamina = minf(STAMINA_MAX, stamina + amount)
	if winded and stamina >= STAMINA_WINDED_UNTIL:
		winded = false


func _tick_stamina(delta: float) -> void:
	var flat := Vector2(velocity.x, velocity.z).length()
	var cost := 0.0
	if state == Move.CLIMB and velocity.length() > 0.3:
		cost = CLIMB_COST
	elif state == Move.HANG:
		cost = HANG_COST
	elif state == Move.WALK and is_on_floor() and flat > WALK_SPEED + 0.3 and not crouching:
		cost = SPRINT_COST
	if state != _stamina_state and state in [Move.VAULT, Move.MANTLE]:
		spend_stamina(MANTLE_COST)
	_stamina_state = state
	if cost > 0.0:
		_stamina_rest = 0.0
		stamina = maxf(0.0, stamina - cost * delta)
		if stamina <= 0.0:
			winded = true
		return
	_stamina_rest += delta
	if _stamina_rest < STAMINA_REST:
		return
	var still := flat < 0.3 and state in [Move.WALK, Move.SIT, Move.DOWN, Move.TERMINAL, Move.RIDE]
	restore_stamina((STILL_REGEN if still else MOVING_REGEN) * delta)


## Shoved, thrown or blasted (Combat): drop whatever you were doing (sitting, a
## terminal, a ledge, a teammate's shoulders, what's in your hands) and fly with
## `impulse` (metres per second, added to your velocity).
func knock_back(impulse: Vector3) -> void:
	_let_go()
	velocity += impulse
	if impulse.y > 0.0:
		_was_on_floor = false


## Knocked off your feet (Combat): you drop to the floor and lie there for
## `seconds`, then get up by yourself; INF lies there until get_up() (a teammate
## reviving you). A knock_back() still moves you while you're down.
func knock_down(seconds: float = 2.0) -> void:
	_let_go()
	state = Move.DOWN
	_down_time = seconds
	_height = DOWN_HEIGHT
	crouching = true
	crawling = true
	_capsule.height = maxf(DOWN_HEIGHT, body.radius * 2.0)
	_collider.position.y = _capsule.height / 2
	knocked_down.emit()


## Back on your feet after knock_down() (as far up as there's room for).
func get_up() -> void:
	_end_down()


## Moved by `by` all at once, as the stairs carry you a storey (StairLinks): the
## places a mantle, vault, chair or terminal is moving you between move with you.
func carried_by(by: Transform3D) -> void:
	for i in _mantle_path.size():
		_mantle_path[i] = by * _mantle_path[i]
	if _grip.has("point"):
		_grip.point = by * (_grip.point as Vector3)
		_grip.normal = by.basis * (_grip.normal as Vector3)
	_sit_from = by * _sit_from
	_sit_to = by * _sit_to
	_term_from = by * _term_from


func is_down() -> bool:
	return state == Move.DOWN


func _step_down(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	velocity.y -= gravity * delta
	move_and_slide()
	_down_time -= delta
	if _down_time <= 0.0:
		_end_down()


func _end_down() -> void:
	if state != Move.DOWN:
		return
	state = Move.WALK
	_down_time = 0.0
	if _can_stand():
		_set_stance(body.stand)
	else:
		_set_stance(maxf(_room(global_position), body.crawl))
	got_up.emit()


## Out of anything that holds you in place, hands empty, on your feet's physics again.
func _let_go() -> void:
	stand_up(true)
	if state == Move.TERMINAL:
		_end_terminal(true)
	if rider:
		rider._leave_carrier()
	_leave_carrier()
	_end_lift()
	if carrying:
		carrying.drop_here()
	if gripping:
		let_go_grip()
	lower_notebook()
	put_down()
	_end_filing()
	if state in [Move.HANG, Move.CLIMB, Move.LEDGE, Move.MANTLE, Move.VAULT, Move.SLIDE, Move.ROLL, Move.LIFT]:
		state = Move.WALK
	_climb = null
	_ledge = null


# --- Teammates -------------------------------------------------------------

## Where a rider's feet go.
func shoulder_point() -> Vector3:
	return global_position + Vector3.UP * (_height + 0.02)


## Players in the stack from the floor up to and including this one.
func stack_height() -> int:
	return 1 + (carrier.stack_height() if carrier else 0)


## Can `other` climb onto this player's shoulders right now?
func can_carry(other: Player) -> bool:
	if other == self or rider != null or other.carrier != null or other.rider != null:
		return false
	if other.state != Move.WALK or not other.is_on_floor():
		return false
	if crouching or not (state == Move.RIDE or (state == Move.WALK and is_on_floor())):
		return false
	# Room over my shoulders for them, at least crouched: no climbing up into a
	# ceiling (a lift car, a low corridor), where their head would go through it.
	if not other._fits(shoulder_point(), other.body.crouch):
		return false
	return stack_height() + 1 <= MAX_STACK


func get_prompt(other: Node) -> String:
	if other is Player and other.can_leg_up(self):
		return LEG_UP_PROMPT
	if other is Player and can_carry(other):
		return "[E] Climb on shoulders"
	return ""


func interact(other: Node) -> void:
	if other is Player and other.can_leg_up(self):
		other.leg_up(self)
		give_leg_up()
	elif other is Player and can_carry(other):
		other.mount(self)


## Climb onto `base`'s shoulders.
func mount(base: Player) -> void:
	carrier = base
	base.rider = self
	add_collision_exception_with(base)
	base.add_collision_exception_with(self)
	_set_crouch(false)
	state = Move.RIDE
	velocity = Vector3.ZERO
	global_position = base.shoulder_point()
	_noise(0.2)


const INF_SPOT := Vector3(INF, INF, INF)


## Where to step down off `base`'s shoulders: behind them, else to a side, else in
## front: the first spot with room to stand that isn't through a wall from them.
## INF_SPOT if there's none.
func _step_down_spot(base: Player) -> Vector3:
	var reach := body.radius + base.body.radius + 0.15
	var back := -base._forward()
	var side := back.cross(Vector3.UP).normalized()
	var space := get_world_3d().direct_space_state
	var from := base.global_position + Vector3.UP * 0.6
	for dir in [back, side, -side, -back]:
		var spot: Vector3 = base.global_position + dir * reach
		var ray := PhysicsRayQueryParameters3D.create(from, spot + Vector3.UP * 0.6 + dir * body.radius, collision_mask, _exclude())
		if space.intersect_ray(ray).is_empty() and _fits(spot, body.stand):
			return spot
	return INF_SPOT


func _leave_carrier() -> void:
	if carrier and is_instance_valid(carrier):
		carrier.rider = null
		remove_collision_exception_with(carrier)
		carrier.remove_collision_exception_with(self)
	carrier = null
	if state == Move.RIDE:
		state = Move.WALK


func _step_ride(jump_pressed: bool, crouch_pressed: bool) -> void:
	if carrier == null or not is_instance_valid(carrier):
		_leave_carrier()
		return
	var base := carrier
	global_position = base.shoulder_point()
	velocity = base.velocity
	# Carried under something lower: duck as far as it needs, and step down if
	# there's no room up there at all, rather than poke through it.
	var room := body.stand if _fits(global_position, body.stand) else _room(global_position)
	if room <= 0.0:
		crouch_pressed = true
	elif absf(room - _height) > 0.01:
		_set_stance(room)
	if crouch_pressed:
		var down := _step_down_spot(base)
		if down != INF_SPOT:
			_leave_carrier()
			global_position = down
			velocity = Vector3.ZERO
			return
	if jump_pressed:
		_leave_carrier()
		if _try_ledge(true):
			return
		velocity = base.velocity + Vector3.UP * BOOST_VELOCITY + _forward() * 1.5
		_was_on_floor = false


# --- Leg-up ----------------------------------------------------------------

## The wall `who` (a Player, or a teammate's PlayerPuppet here) is braced
## against: {"normal": out of the wall toward them, "point": on it}; {} if they
## aren't braced (crouched on their feet, close up and facing it).
func brace_of(who: Node3D) -> Dictionary:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree() or who.get("downed"):
		return {}
	var radius := RADIUS
	if who is Player:
		var p := who as Player
		if p.state != Move.WALK or not p.crouching or p.crawling or not p.is_on_floor() or p.rider or p.carrier or p._lifting > 0.0:
			return {}
		radius = p.body.radius
	else:
		if not who.get("crouching") or who.get("crawling") or who.get("sitting") or who.get("at_terminal"):
			return {}
		radius = RADIUS * float(who.get("size") if who.get("size") != null else 1.0)
	var fwd := -who.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.1:
		return {}
	fwd = fwd.normalized()
	var from := who.global_position + Vector3.UP * 0.5
	var exclude: Array[RID] = [get_rid()]
	if who is CollisionObject3D:
		exclude.append((who as CollisionObject3D).get_rid())
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + fwd * (radius + BRACE_REACH), collision_mask, exclude))
	if hit.is_empty() or absf(hit.normal.y) > 0.3:
		return {}
	var n := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
	if fwd.dot(-n) < cos(BRACE_FACING):
		return {}
	return {"normal": n, "point": hit.position}


## How tall `who` stands at full height: their body's size times a standard body.
static func _size_of(who: Node3D) -> float:
	if who is Player:
		return (who as Player).body.size
	var s = who.get("size")
	return float(s) if s != null else 1.0


## Where a leg-up off `base` puts your feet.
func leg_up_feet(base: Node3D) -> Vector3:
	return base.global_position + Vector3.UP * (LEG_UP_LIFT * _size_of(base) + 0.02)


## The edge a leg-up off braced `base` gets you to (a _ledge_probe), or {} if
## they aren't braced, there's no room over them, or nothing's in reach up there.
func leg_up_ledge(base: Node3D) -> Dictionary:
	var brace := brace_of(base)
	if brace.is_empty():
		return {}
	var feet := leg_up_feet(base)
	if not _fits(feet, body.crouch):
		return {}
	var was: Node3D = _lift_base
	_lift_base = base  # they're under you: not the wall, not in the way
	var p := _ledge_probe(-brace.normal, feet)
	_lift_base = was
	if p.is_empty() or p.height > HANG_REACH:
		var hatch := _hatch_over(feet)
		return {"hatch": hatch, "height": hatch.a.y - feet.y} if hatch else {}
	return p


## An open hatch (a ceiling vent, a lift's roof) right over `feet`, its rim in
## reach from there; or null.
func _hatch_over(feet: Vector3) -> MovementVolume:
	for v in get_tree().get_nodes_in_group("movement_volume"):
		var m := v as MovementVolume
		if m and m.kind == MovementVolume.Kind.HATCH and m.active and m.has_point(feet + Vector3.UP * 0.1) \
				and m.a.y - feet.y <= HANG_REACH and m.a.y >= feet.y + body.crouch * 0.5:
			return m
	return null


## Can you take a leg-up off `base` right now? You on your feet with your hands
## free, next to them, and an edge in reach from where it puts you.
func can_leg_up(base: Node3D) -> bool:
	if base == null or base == self or downed or state != Move.WALK or not is_on_floor() or crawling:
		return false
	if rider or carrier or _hands_full() or _lifting > 0.0:
		return false
	var flat := base.global_position - global_position
	flat.y = 0.0
	if flat.length() > 1.6 or absf(base.global_position.y - global_position.y) > 0.4:
		return false
	return not leg_up_ledge(base).is_empty()


## Step up off braced `base`: you're lifted up the wall, then mantle the edge or
## catch it. False if they aren't braced (any more).
func leg_up(base: Node3D) -> bool:
	var brace := brace_of(base)
	if brace.is_empty() or state != Move.WALK:
		return false
	lower_notebook()
	_lift_base = base
	_lift_dir = -brace.normal
	_lift_from = global_position
	if base is PhysicsBody3D:
		add_collision_exception_with(base)
	if _can_stand():
		_set_stance(body.stand)
	state = Move.LIFT
	_timer = 0.0
	velocity = Vector3.ZERO
	_roll_queued = false
	_noise(0.25)
	return true


## Free to take hold of a stuck door's edge: on your feet, hands free.
func can_grip() -> bool:
	return gripping == null and state == Move.WALK and is_on_floor() and not crawling and not downed \
		and not _hands_full() and rider == null and carrier == null and _lifting <= 0.0


## The host gave you grip `g` (PryDoors.set_holders): you hold on while E is down.
func take_grip(g: PryGrip) -> void:
	gripping = g
	lower_notebook()
	velocity = Vector3(0, velocity.y, 0)


## You let go (E up, or pulled away): tell the doors.
func let_go_grip() -> void:
	var g := gripping
	gripping = null
	if g and is_instance_valid(g) and g.doors:
		g.doors.ask_release(self)


## The doors let you go (they opened, or the host says so).
func drop_grip() -> void:
	gripping = null


## Give a teammate a leg-up: you hold still, braced, while they go up off you.
func give_leg_up() -> void:
	_lifting = LEG_UP_TIME + 0.15
	velocity = Vector3(0, velocity.y, 0)


func _step_lift(delta: float) -> void:
	var base := _lift_base
	if base == null or not is_instance_valid(base):
		_end_lift()
		state = Move.WALK
		return
	_timer += delta
	var t := clampf(_timer / LEG_UP_TIME, 0.0, 1.0)
	var to := leg_up_feet(base)
	# Up first (off their hands), then in over them as they straighten.
	var up := ease(t, -1.6)
	var over := ease(t, 2.0)
	global_position = Vector3(lerpf(_lift_from.x, to.x, over), lerpf(_lift_from.y, to.y, up), lerpf(_lift_from.z, to.z, over))
	velocity = Vector3.ZERO
	if t < 1.0:
		return
	state = Move.WALK
	var dir := _lift_dir
	_end_lift()
	var hatch := in_volume(MovementVolume.Kind.HATCH)
	if hatch and _try_hatch(hatch):
		return  # a hole in the ceiling over them: up through it
	if _try_ledge(true, dir):
		_hang_jump = state == Move.HANG  # caught it: straight on up
		return
	# Nothing to grab after all: back down behind them.
	velocity = -dir * 1.5
	_was_on_floor = false


func _end_lift() -> void:
	if _lift_base and is_instance_valid(_lift_base) and _lift_base is PhysicsBody3D:
		remove_collision_exception_with(_lift_base)
	_lift_base = null


func is_lifting() -> bool:
	return _lifting > 0.0


# --- Volumes ---------------------------------------------------------------

func enter_volume(v: MovementVolume) -> void:
	if not _volumes.has(v):
		_volumes.append(v)


func exit_volume(v: MovementVolume) -> void:
	_volumes.erase(v)


func in_volume(kind: MovementVolume.Kind) -> MovementVolume:
	for v in _volumes:
		if is_instance_valid(v) and v.kind == kind and v.active:
			return v
	return null


# --- On foot ---------------------------------------------------------------

func _step_ground(delta: float, jump_pressed: bool, crouch_pressed: bool) -> void:
	var on_floor := is_on_floor()
	_air_time = 0.0 if on_floor else _air_time + delta
	if on_floor:
		_air_from = global_position.y
	if not on_floor:
		velocity.y -= gravity * delta
		if crouch_pressed:
			_roll_queued = true
	var in_vent := in_volume(MovementVolume.Kind.VENT) != null
	var flat := Vector3(velocity.x, 0, velocity.z)
	_sprint_grace = SPRINT_GRACE if controls.sprint else maxf(0.0, _sprint_grace - delta)
	var sprinting := (controls.sprint or _sprint_grace > 0.0) and not _hands_full() and not winded

	if state == Move.WALK and rider == null and on_floor:
		if controls.crouch and not crouching and sprinting and flat.length() > WALK_SPEED and not in_vent:
			_begin_dash(Move.SLIDE, SLIDE_TIME, flat.normalized())
			_set_stance(body.crawl)
		else:
			_settle_stance()

	if state == Move.SLIDE or state == Move.ROLL:
		_timer -= delta
		var top := SLIDE_SPEED if state == Move.SLIDE else ROLL_SPEED
		var total := SLIDE_TIME if state == Move.SLIDE else ROLL_TIME
		var spd: float = lerp(CROUCH_SPEED, top, clamp(_timer / total, 0.0, 1.0))
		velocity.x = _dir.x * spd
		velocity.z = _dir.z * spd
		if _timer <= 0.0 or is_on_wall():
			state = Move.WALK  # stance settles next tick, as high as there's room for
	else:
		var dir := (transform.basis * Vector3(controls.move.x, 0, controls.move.y)).normalized()
		if _lifting > 0.0 or gripping:
			dir = Vector3.ZERO
		var speed := WALK_SPEED
		if rider:
			speed = CARRY_SPEED
		elif in_vent:
			speed = VENT_RUSH_SPEED if controls.sprint else CRAWL_SPEED
		elif crawling:
			speed = CRAWL_SPEED
		elif crouching:
			speed = CROUCH_SPEED
		elif sprinting:
			speed = SPRINT_SPEED
		if (in_vent or crouching) and not rider and dir != Vector3.ZERO:
			speed *= lerpf(1.0, SQUEEZE_SLOW, squeeze(dir))
		if _hands_full():
			speed = minf(speed, NOTEBOOK_WALK_SPEED)
		var accel := 12.0 if on_floor else 3.0
		if not on_floor and dir == Vector3.ZERO:
			accel = 0.0  # keep your momentum through the air
		velocity.x = move_toward(velocity.x, dir.x * speed, accel * speed * delta)
		velocity.z = move_toward(velocity.z, dir.z * speed, accel * speed * delta)

	if state == Move.WALK and rider == null and (not in_vent or _can_stand()) and not _hands_full():
		var climb := in_volume(MovementVolume.Kind.CLIMB)
		# W + Space starts a climb (or W while already in the air), so walking past
		# a pipe never grabs it.
		var pushing := controls.move.y < -0.3
		if climb and _forward().dot(-climb.normal) > 0.5 and pushing and (jump_pressed or (not on_floor and _air_time > 0.1)):
			_climb = climb
			state = Move.CLIMB
			velocity = Vector3.ZERO
			_roll_queued = false
			if crouching and _can_stand():
				_set_stance(body.stand)
			return
		var ledge := in_volume(MovementVolume.Kind.LEDGE)
		if ledge and on_floor and _on_ledge_line(ledge, 0.15):
			_ledge = ledge
			state = Move.LEDGE
			velocity = Vector3.ZERO
			# Keep the stance you stepped on with: facing the wall or back to it.
			_ledge_face = -ledge.normal if _forward().dot(-ledge.normal) > 0.0 else ledge.normal
			_clamp_ledge_yaw()
			return
		var hatch := in_volume(MovementVolume.Kind.HATCH)
		# Jumped up at it (not falling in through it from above) and it catches you.
		if hatch and (jump_pressed or (not on_floor and _air_time > 0.1 and velocity.y < 1.5 and _air_from < hatch.a.y - 0.5)) and _try_hatch(hatch):
			return
		if jump_pressed:
			# A direction key plus Space: vault something low, mantle or grab something
			# higher. Space alone just jumps, so nothing happens by accident.
			if pushing and on_floor and not crouching and _try_vault():
				return
			if pushing and _try_ledge(true):
				return
			if on_floor and not crouching:
				velocity.y = JUMP_VELOCITY
				spend_stamina(JUMP_COST)
				_cam_kick += Vector3(0.04, -0.03, 0)  # crouch into it, chin up
		elif not on_floor and _air_time > 0.1 and controls.move.y < -0.5 and velocity.y < 1.5:
			# Reaching for a ledge mid-jump catches it.
			if _try_ledge(true):
				return

	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		_land(fall_speed)
	_was_on_floor = is_on_floor()
	_footsteps(delta, in_vent)


func _land(fall_speed: float) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z)
	if fall_speed > 2.0:
		# Knees take it: the view dips and nods, harder the further you fell.
		var k := clampf((fall_speed - 2.0) / (HARD_LANDING - 2.0), 0.0, 1.5)
		_cam_kick += Vector3(-0.07 * k, -0.16 * k, 0)
	if _roll_queued and flat.length() > 1.5 and rider == null:
		# Tuck and roll: keeps your speed, gets you under low gaps, and is quiet.
		_begin_dash(Move.ROLL, ROLL_TIME, flat.normalized())
		_set_stance(body.crawl)
	elif fall_speed > HARD_LANDING:
		_noise(0.7)
	_roll_queued = false


func _begin_dash(kind: Move, time: float, dir: Vector3) -> void:
	state = kind
	_timer = time
	_dir = dir


func _footsteps(delta: float, in_vent: bool) -> void:
	var flat := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or flat < 0.5 or state != Move.WALK:
		_step_t = 0.0
		return
	_step_t += delta
	var interval := 0.33 if flat > WALK_SPEED + 0.5 or (in_vent and controls.sprint) else 0.5
	if _step_t < interval:
		return
	_step_t = 0.0
	if in_vent:
		if controls.sprint:
			_noise(0.9)  # banging the duct
	elif crouching:
		pass
	elif flat > WALK_SPEED + 0.5:
		_noise(0.5)
	else:
		_noise(0.15)


func _noise(loudness: float) -> void:
	noise_made.emit(global_position, loudness * loudness_of(self))


## Per floor surface (SfxSteps.surface_of: "carpet", "metal", ...), how much
## louder or quieter movement on it is; 1.0 if it isn't listed. A floor body's
## own "loudness" meta wins over its surface's. Carpet halves a sprint; on steel
## (grates, gantries, catwalks) a walk is heard close by. Vents stay 1.0: moving
## in a duct already makes its own louder noises.
const SURFACE_LOUDNESS := {"carpet": 0.5, "metal": 2.0}


## How loud `who`'s movement is right now: their character (CrewBody.loud) times
## the floor under them. `who` is a Player, or a teammate's puppet (an enemy on
## the host hears everyone's sprints: Shredder._listen_to_bodies).
static func loudness_of(who: Node3D) -> float:
	var crew := 1.0
	if who is Player:
		crew = (who as Player).body.loud
	elif who.get("peer_id") != null:
		if not who.has_meta("crew_loud"):
			who.set_meta("crew_loud", CrewBody.from_look(NetPlayers.look_for(who, int(who.get("peer_id")))).loud)
		crew = who.get_meta("crew_loud")
	return crew * surface_loudness(who)


## How loud the floor under `who` is to move on (SURFACE_LOUDNESS).
static func surface_loudness(who: Node3D) -> float:
	if not who.is_inside_tree():
		return 1.0
	var from := who.global_position + Vector3.UP * 0.2
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.6, 1)
	if who is CollisionObject3D:
		q.exclude = [(who as CollisionObject3D).get_rid()]
	var hit := who.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider == null:
		return 1.0
	if hit.collider.has_meta("loudness"):
		return float(hit.collider.get_meta("loudness"))
	return float(SURFACE_LOUDNESS.get(SfxSteps.surface_of(hit.collider), 1.0))


# --- Mantle and hang -------------------------------------------------------

## Looks for a ledge straight ahead along `dir`: a wall, a flat top within
## reach, and room to crouch on it.
func _ledge_probe(dir: Vector3, feet := INF_SPOT) -> Dictionary:
	var space := get_world_3d().direct_space_state
	if feet == INF_SPOT:
		feet = global_position
	var wall := {}
	for h in [0.5, 1.1, 1.7]:
		var from: Vector3 = feet + Vector3.UP * h
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * (body.radius + 0.55), collision_mask, _exclude()))
		if not wall.is_empty():
			break
	if wall.is_empty() or absf(wall.normal.y) > 0.3:
		return {}
	var n := Vector3(wall.normal.x, 0, wall.normal.z).normalized()
	var face := Vector3(wall.position.x, feet.y, wall.position.z)
	var probe := face - n * 0.25 + Vector3.UP * (HANG_REACH + 0.25)
	# Never reach up past a ceiling: the top of the room's ceiling isn't a ledge.
	var head := feet + Vector3.UP * (_height - 0.05)
	var lid := space.intersect_ray(PhysicsRayQueryParameters3D.create(head, Vector3(head.x, probe.y, head.z), collision_mask, _exclude()))
	if not lid.is_empty():
		probe.y = minf(probe.y, lid.position.y - 0.02)
	var q := PhysicsRayQueryParameters3D.create(probe, probe + Vector3.DOWN * (HANG_REACH - 0.05), collision_mask, _exclude())
	q.hit_from_inside = true
	var top := space.intersect_ray(q)
	if top.is_empty() or top.normal.y < 0.7:
		return {}
	var height: float = top.position.y - feet.y
	if height < 0.35:
		return {}
	# Onto the top just past the edge; on a narrow top (a crate against a wall),
	# as close to the edge as you can stand.
	for inset: float in [body.radius + 0.08, body.radius, 0.2]:
		var target: Vector3 = face - n * inset
		target.y = top.position.y + 0.02
		if _fits(target, body.crawl) and _over_clear(face, n, top.position.y, target):
			return {"normal": n, "face": face, "top": top.position.y, "height": height, "target": target}
	return {}


## Mantle onto a ledge ahead, or catch it and hang if it's higher.
func _try_ledge(allow_hang: bool, dir: Vector3 = Vector3.ZERO) -> bool:
	var p := _ledge_probe(_forward() if dir == Vector3.ZERO else dir)
	if p.is_empty():
		return false
	if p.height <= MANTLE_MAX:
		_start_mantle(p.target)
		return true
	if allow_hang and p.height <= HANG_REACH:
		state = Move.HANG
		_hang_normal = p.normal
		_hang_top = p.top
		_timer = 0.0
		_fwd_released = controls.move.y > -0.5
		_hang_jump = false
		_hang_free = ""
		_cam_kick += Vector3(-0.05, -0.1, 0)  # caught it: the arms take your weight
		_set_crouch(false)
		velocity = Vector3.ZERO
		_roll_queued = false
		global_position = p.face + p.normal * (body.radius + 0.03) + Vector3.UP * (p.top - p.face.y - HANG_REACH + 0.1)
		_noise(0.25)
		return true
	return false


## Under an open hatch (Traversal.hatch) with its rim in reach: up through it
## and out on top. Space under it; if it's higher, jump and you catch it.
func _try_hatch(v: MovementVolume) -> bool:
	if v.a.y - global_position.y > HANG_REACH or v.a.y < global_position.y + _height * 0.5:
		return false
	var out := v.b
	out.y += 0.02
	if not _fits(out, body.crawl):
		return false
	_start_mantle(out)
	_cam_kick += Vector3(-0.05, -0.1, 0)  # caught the rim
	return true


## Vault over a low obstacle just ahead: it's VAULT_MIN..VAULT_MAX tall, no deeper
## than VAULT_DEPTH, with room to pass over it and floor to land on beyond.
func _try_vault() -> bool:
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var fwd := _forward()
	var wall := {}
	for h in [0.2, 0.5]:
		var from: Vector3 = feet + Vector3.UP * h
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + fwd * (body.radius + 0.5), collision_mask, _exclude()))
		if not wall.is_empty():
			break
	if wall.is_empty() or absf(wall.normal.y) > 0.3:
		return false
	var n := Vector3(wall.normal.x, 0, wall.normal.z).normalized()
	if fwd.dot(-n) < 0.7:
		return false  # only when heading at it, not brushing past
	var face := Vector3(wall.position.x, feet.y, wall.position.z)
	var top := _surface_at(face - n * 0.1, feet.y + VAULT_MAX + 0.3, VAULT_MAX + 0.3 - 0.2)
	if top == INF:
		return false
	var height := top - feet.y
	if height < VAULT_MIN or height > VAULT_MAX:
		return false
	# Find its far edge: where the top stops.
	var depth := 0.0
	var d := 0.2
	while d <= VAULT_DEPTH + 0.05:
		if absf(_surface_at(face - n * d, top + 0.2, 0.4) - top) > 0.1:
			depth = d
			break
		d += 0.1
	if depth == 0.0:
		return false
	var over := face - n * (depth / 2.0)
	over.y = top + 0.05
	var land := face - n * (depth + body.radius + 0.12)
	var floor_y := _surface_at(land, top + 0.2, top + 0.2 - (feet.y - 0.6))
	if floor_y == INF or floor_y > top - 0.35:
		return false
	land.y = floor_y + 0.02
	if not _fits(over, body.crawl) or not _fits(land, body.stand) or not _over_clear(face, n, top, over):
		return false
	state = Move.VAULT
	_timer = 0.0
	velocity = Vector3.ZERO
	_roll_queued = false
	_dir = -n
	_set_stance(body.crouch)  # the camera dips as you go over
	_mantle_path = [feet, Vector3(feet.x, top + 0.05, feet.z), over, land]
	_grip = {"point": Vector3(face.x, top, face.z) - n * 0.1, "normal": n}
	_noise(0.3)
	return true


## Nothing in the way going over the top: just above `top`, from just off the
## wall's face (`n` points out of it) to `to`. A floor seen through a closed door
## or thin wall (the garage van's cab, beta2 playtest) isn't a ledge to climb onto.
func _over_clear(face: Vector3, n: Vector3, top: float, to: Vector3) -> bool:
	var from := Vector3(face.x, top + 0.05, face.z) + n * 0.05
	var end := Vector3(to.x, top + 0.05, to.z)
	var q := PhysicsRayQueryParameters3D.create(from, end, collision_mask, _exclude())
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Height of the first upward-facing surface straight below `at` (from `from_y`,
## looking down `reach`), or INF.
func _surface_at(at: Vector3, from_y: float, reach: float) -> float:
	var from := Vector3(at.x, from_y, at.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * reach, collision_mask, _exclude())
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.7:
		return INF
	return hit.position.y


func _step_vault(delta: float) -> void:
	_timer += delta
	var p := _mantle_path
	var t1 := VAULT_UP_TIME
	var t2 := t1 + VAULT_OVER_TIME
	var t3 := t2 + VAULT_DOWN_TIME
	if _timer < t1:
		global_position = p[0].lerp(p[1], ease(_timer / t1, -1.6))
	elif _timer < t2:
		global_position = p[1].lerp(p[2], (_timer - t1) / VAULT_OVER_TIME)
	elif _timer < t3:
		var k := (_timer - t2) / VAULT_DOWN_TIME
		var at: Vector3 = p[2].lerp(p[3], k)
		at.y = lerpf(p[2].y, p[3].y, k * k)  # drop off the far side
		global_position = at
	else:
		global_position = p[3]
		state = Move.WALK
		velocity = _dir * WALK_SPEED * 0.6  # carry on walking
		_was_on_floor = true


func _start_mantle(target: Vector3) -> void:
	if not _fits(target, body.stand):
		_set_stance(body.crouch if _fits(target, body.crouch) else body.crawl)
	state = Move.MANTLE
	_timer = 0.0
	velocity = Vector3.ZERO
	_roll_queued = false
	var here := global_position
	_mantle_path = [here, Vector3(here.x, target.y + 0.05, here.z), target]
	var n := Vector3(here.x - target.x, 0, here.z - target.z).normalized()
	_grip = {"point": target + n * (body.radius + 0.08) + Vector3.DOWN * 0.02, "normal": n}
	_noise(0.2)


func _step_mantle(delta: float) -> void:
	_timer += delta
	var p := _mantle_path
	if _timer < MANTLE_UP_TIME:
		global_position = p[0].lerp(p[1], ease(_timer / MANTLE_UP_TIME, -1.6))
	elif _timer < MANTLE_UP_TIME + MANTLE_OVER_TIME:
		global_position = p[1].lerp(p[2], (_timer - MANTLE_UP_TIME) / MANTLE_OVER_TIME)
	else:
		global_position = p[2]
		velocity = Vector3.ZERO
		state = Move.WALK
		_was_on_floor = true


func _step_hang(delta: float, jump_pressed: bool, crouch_pressed: bool) -> void:
	var n := _hang_normal
	_timer += delta
	velocity = Vector3.ZERO
	if crouch_pressed or controls.move.y > 0.5:
		# Let go.
		state = Move.WALK
		velocity = n * 1.0
		_was_on_floor = false
		return
	_hang_jump = _hang_jump or jump_pressed
	var fwd := controls.move.y < -0.5
	if not fwd:
		_fwd_released = true
	if _hang_jump and _timer >= HANG_SETTLE and _leap_off(n):
		return
	if (_hang_jump or (fwd and _fwd_released)) and _timer >= HANG_SETTLE:
		# Space or a fresh W press climbs up (holding W from the jump only grabs).
		var face := global_position - n * (body.radius + 0.03)
		var target := face - n * (body.radius + 0.08)
		target.y = _hang_top + 0.02
		if _fits(target, body.crawl):
			_start_mantle(target)
			return
		if _hang_jump:
			# No room on top: Space kicks straight back off the wall instead.
			state = Move.WALK
			velocity = n * 3.0 + Vector3.UP * 3.0
			_was_on_floor = false
			return
	if absf(controls.move.x) > 0.1:
		var right := (-n).cross(Vector3.UP)
		var move := right * signf(controls.move.x) * SHIMMY_SPEED * delta
		if _edge_at(global_position + move * 4.0):
			var y := global_position.y
			velocity = move / delta
			move_and_slide()
			global_position.y = y
			velocity = Vector3.ZERO


## Looking away from a wall you're holding (more than 90 degrees from facing it,
## `normal` pointing out of it): kick off and jump the way you look.
func _leap_off(normal: Vector3) -> bool:
	var look := _forward()
	if look.dot(normal) <= 0.0:
		return false
	state = Move.WALK
	velocity = look * WALL_LEAP.x + Vector3.UP * WALL_LEAP.y
	_was_on_floor = false
	spend_stamina(JUMP_COST)
	_cam_kick += Vector3(0.04, -0.03, 0)
	return true


## Is there still ledge to hold onto above this hanging position?
func _edge_at(pos: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var over := pos - _hang_normal * (body.radius + 0.03 + 0.15)
	over.y = _hang_top + 0.3
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 0.5, collision_mask, _exclude()))
	return not hit.is_empty() and hit.normal.y > 0.7 and absf(hit.position.y - _hang_top) < 0.15


# --- Climb -----------------------------------------------------------------

func _step_climb(delta: float, jump_pressed: bool) -> void:
	var v := _climb
	if v == null or not _volumes.has(v):
		state = Move.WALK
		_climb = null
		return
	if jump_pressed:
		# Kick off the way you look, or straight back if you're facing the pipe.
		_climb = null
		if _leap_off(v.normal):
			return
		state = Move.WALK
		velocity = v.normal * 3.0 + Vector3.UP * 3.0
		_was_on_floor = false
		return
	var up := -controls.move.y
	var right := (-v.normal).cross(Vector3.UP)
	var climb_speed := CLIMB_SPEED * (0.5 if winded else 1.0)
	velocity = Vector3.UP * up * climb_speed + right * controls.move.x * climb_speed * 0.5
	# Stay snug against the surface.
	var dist := (global_position - v.a).dot(v.normal)
	velocity += v.normal * (body.radius + 0.2 - dist) * 8.0
	if up > 0.0 and global_position.y + MANTLE_MAX - 0.1 >= v.b.y:
		if _try_ledge(false, -v.normal):
			_climb = null
			return
	if global_position.y >= v.b.y - 1.0 and velocity.y > 0.0:
		velocity.y = 0.0  # top of a pipe with nowhere to go
	move_and_slide()
	if up < 0.0 and is_on_floor():
		state = Move.WALK
		_climb = null
	_step_t += delta * absf(up)
	if _step_t > 0.6:
		_step_t = 0.0
		_noise(0.2)


# --- Narrow ledge ----------------------------------------------------------

func _on_ledge_line(v: MovementVolume, margin: float) -> bool:
	var line := v.b - v.a
	var length := line.length()
	var dir := line / length
	var rel := global_position - v.a
	var t := rel.dot(dir)
	var side := rel - dir * t
	side.y = 0.0
	return t > margin and t < length - margin and side.length() < 0.4


func _step_ledge(delta: float, jump_pressed: bool) -> void:
	var v := _ledge
	if v == null or not _volumes.has(v):
		state = Move.WALK
		_ledge = null
		return
	if jump_pressed and _leap_off(v.normal):
		_ledge = null
		return
	_clamp_ledge_yaw()
	var line := v.b - v.a
	var length := line.length()
	var dir := line / length
	var wish := transform.basis * Vector3(controls.move.x, 0, controls.move.y)
	var s: float = clamp(wish.dot(dir), -1.0, 1.0)
	var t := (global_position - v.a).dot(dir)
	var next_t := t + s * LEDGE_SPEED * delta
	if next_t < 0.0 or next_t > length:
		# Stepped off the end, onto whatever is there.
		state = Move.WALK
		_ledge = null
		velocity = dir * s * LEDGE_SPEED
		return
	var on_line := v.a + dir * t
	var pull := on_line - global_position
	pull.y = 0.0
	velocity = dir * s * LEDGE_SPEED + pull * 10.0
	velocity.y = -1.0
	move_and_slide()


func _clamp_ledge_yaw() -> void:
	var center := atan2(-_ledge_face.x, -_ledge_face.z)
	var d := angle_difference(center, rotation.y)
	if absf(d) > LEDGE_LOOK:
		rotation.y = center + signf(d) * LEDGE_LOOK


# --- Helpers ---------------------------------------------------------------

func _forward() -> Vector3:
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized()


func _exclude() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	if carrier:
		out.append(carrier.get_rid())
	if rider:
		out.append(rider.get_rid())
	if _lift_base and is_instance_valid(_lift_base):
		out.append(_lift_base.get_rid())
	return out


func _set_crouch(on: bool) -> void:
	_set_stance(body.crouch if on else body.stand)


func _set_stance(height: float) -> void:
	_height = height
	crouching = height < body.stand - 0.001
	# Below about a metre (for a standard body) you're on hands and knees.
	crawling = height < body.crawling_below()
	_capsule.height = height
	_collider.position.y = height / 2


## Pick the stance for this tick. Standing unless Ctrl is held; when low, crouch
## only as far as the space needs: just under a desk, all the way down for a vent.
## Looks a step ahead so you duck before you hit something, and rises where there's room.
func _settle_stance() -> void:
	if not controls.crouch and not crouching:
		return
	if not controls.crouch and _fits(global_position, body.stand):
		_set_stance(body.stand)
		return
	var room := _room(global_position)
	var wish := transform.basis * Vector3(controls.move.x, 0, controls.move.y)
	wish.y = 0.0
	if wish.length() > 0.1:
		var ahead := _room(global_position + wish.normalized() * 0.45)
		if ahead > 0.0:
			room = minf(room, ahead)
	if room > 0.0 and absf(room - _height) > 0.01:
		_set_stance(room)


## How tightly you fit where you are, going `dir`: 0 with room to spare, up to 1
## when your body only just fits (no headroom over your crawl, or the sides
## brushing you). Bigger crew members squeeze more in the same vent.
func squeeze(dir: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	var feet := global_position
	var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.1, feet + Vector3.UP * (body.crawl + SQUEEZE_ROOM), collision_mask, _exclude()))
	var room := 1.0 if up.is_empty() else clampf((up.position.y - feet.y - body.crawl) / SQUEEZE_ROOM, 0.0, 1.0)
	var right := dir.cross(Vector3.UP).normalized()
	var mid := global_position + Vector3.UP * minf(_height / 2.0, 0.4)
	var reach := body.radius + 0.6
	var spare := -2.0 * body.radius
	for side in [right, -right]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid + side * reach, collision_mask, _exclude()))
		spare += reach if hit.is_empty() else mid.distance_to(hit.position)
	var wide := clampf(spare / SQUEEZE_WIDTH, 0.0, 1.0)
	return 1.0 - minf(room, wide)


## The tallest low stance, crawl to crouch, that fits with feet at `feet`; 0 if none.
func _room(feet: Vector3) -> float:
	var h := body.crouch
	while h >= body.crawl - 0.001:
		if _fits(feet, h + 0.05):  # keep a little headroom; the probe is slimmer than the body
			return h
		h -= 0.05
	return 0.0


func _can_stand() -> bool:
	return _fits(global_position, body.stand)


## Would a body `height` tall fit with its feet at `feet`?
func _fits(feet: Vector3, height: float) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = body.radius * 0.9
	shape.height = height - 0.1
	q.shape = shape
	q.exclude = _exclude()
	q.transform = Transform3D(Basis(), feet + Vector3.UP * (height / 2 + 0.05))
	return space.intersect_shape(q, 1).is_empty()


func _add_body_mesh() -> void:
	# Teammates need a body to look at and climb on.
	var mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = body.radius
	cm.height = body.stand
	mesh.mesh = cm
	mesh.material_override = Greybox.mat(Color(0.3, 0.38, 0.5))
	mesh.position.y = body.stand / 2
	add_child(mesh)


func _strike() -> void:
	if _strike_cd > 0.0:
		return
	_strike_cd = STRIKE_COOLDOWN
	if hud:
		hud.strike_swing()
	combat.swung.emit()
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var to := from - camera.global_transform.basis.z * STRIKE_RANGE
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, collision_mask, _exclude()))
	if hit.is_empty():
		return
	var node: Node = hit.collider
	while node and not node.has_method("take_hit"):
		node = node.get_parent()
	if node:
		node.take_hit(self)


func _look_target() -> Node:
	if not _ray.is_colliding():
		return null
	var node: Node = _ray.get_collider()
	while node and not (node.has_method("interact") or node.has_method("interact_alt")):
		node = node.get_parent()
	return node


func _update_head(delta: float) -> void:
	var target_y := PlayerCombat.DOWN_EYE if downed else body.eyes(_height)
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and flat_speed > 0.5 and state == Move.WALK:
		_bob_t += delta * flat_speed * 2.2
		target_y += sin(_bob_t) * 0.035
	head.position.y = lerp(head.position.y, target_y, clamp(delta * 12.0, 0.0, 1.0))
	camera.fov = lerp(camera.fov, 86.0 if state == Move.SLIDE else 78.0, clamp(delta * 8.0, 0.0, 1.0))
	if state == Move.TERMINAL and _term_focus:
		# Eyes onto the screen while stepping up, then the camera moves in to read it.
		var aim := _terminal_aim()
		if terminal_amount <= 1.0:
			var turn := smoothstep(0.0, 1.0, terminal_amount)
			camera.global_transform = Transform3D(_term_look_from.slerp(aim, turn).orthonormalized(), head.global_position)
		else:
			var f := smoothstep(0.0, 1.0, terminal_amount - 1.0)
			camera.global_transform = Transform3D(aim, head.global_position).interpolate_with(terminal_view(), f)
			if terminal_look > 0.0:
				camera.global_transform = camera.global_transform.translated_local(Vector3(0, 0, TERMINAL_LEAN_BACK * terminal_look)) \
					.rotated_local(Vector3.RIGHT, deg_to_rad(-TERMINAL_LOOK_DOWN * terminal_look))
	elif state == Move.ROLL:
		camera.transform = Transform3D(Basis(Vector3.RIGHT, -TAU * (1.0 - clamp(_timer / ROLL_TIME, 0.0, 1.0))), Vector3.ZERO)
	elif downed:
		camera.transform = Transform3D(Basis(Vector3.FORWARD, 0.4), Vector3.ZERO)  # head on the floor
	else:
		_cam_pose = _cam_pose.lerp(_move_camera_pose(delta), 1.0 - exp(-10.0 * delta))
		_cam_jolt = _cam_jolt.lerp(_cam_kick, 1.0 - exp(-25.0 * delta))
		_cam_kick = _cam_kick.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
		var o := _cam_pose + _cam_jolt
		camera.transform = Transform3D(Basis.from_euler(Vector3(o.x, 0.0, o.z)), Vector3(0, o.y, 0))
		var lean := Vector3.ZERO
		if state == Move.HANG:
			# Eyes come up level with your hands at most, never over the top.
			var up := minf(HANG_LEAN.x * body.size, _hang_top - HANG_EYES_BELOW - head.global_position.y)
			lean = Vector3.UP * up - _hang_normal * HANG_LEAN.y * body.size
		_cam_lean = _cam_lean.lerp(lean, 1.0 - exp(-10.0 * delta))
		camera.global_position += _cam_lean


## How the move you're in carries your view (see `_cam_pose`): you look down at
## your hands as you push up onto a ledge, lean onto the hand you plant to vault,
## sway hand over hand up a pipe, lean into a slide.
func _move_camera_pose(delta: float) -> Vector3:
	match state:
		Move.MANTLE:
			var k := sin(PI * parkour_progress())
			return Vector3(-0.35 * k, -0.06 * k, 0.0)
		Move.VAULT:
			var k := sin(PI * parkour_progress())
			return Vector3(-0.22 * k, -0.04 * k, 0.12 * k)
		Move.HANG:
			if absf(controls.move.x) > 0.1:
				_bob_t += delta * 7.0
			return Vector3(0.06, 0.0, sin(_bob_t) * 0.04)
		Move.CLIMB:
			_bob_t += delta * absf(velocity.y) * 5.0
			return Vector3(0.0, sin(_bob_t) * 0.04, sin(_bob_t * 0.5) * 0.035)
		Move.LEDGE:
			_bob_t += delta * Vector2(velocity.x, velocity.z).length() * 4.0
			return Vector3(0.0, 0.0, sin(_bob_t) * 0.03)
		Move.SLIDE:
			return Vector3(0.03, 0.0, 0.08)
	return Vector3.ZERO


## The move you're in, by name, for whatever shows it (the first-person arms, a
## teammate's body): "walk", "slide", "roll", "mantle", "vault", "hang", "climb",
## "ledge", "ride", "terminal", "sit" or "down".
func move_name() -> String:
	return (Move.keys()[state] as String).to_lower()


## How far through a vault, mantle or roll you are, 0..1 (0 in any other move).
func parkour_progress() -> float:
	match state:
		Move.MANTLE:
			return clampf(_timer / (MANTLE_UP_TIME + MANTLE_OVER_TIME), 0.0, 1.0)
		Move.VAULT:
			return clampf(_timer / (VAULT_UP_TIME + VAULT_OVER_TIME + VAULT_DOWN_TIME), 0.0, 1.0)
		Move.ROLL:
			return clampf(1.0 - _timer / ROLL_TIME, 0.0, 1.0)
	return 0.0


## Where your hands hold on, for the arms: {"point": the world point on the edge
## or surface, "normal": out of its face, toward you}, or {} when you're not
## holding anything (only vaulting, mantling, hanging, climbing or on a ledge).
func parkour_grip() -> Dictionary:
	match state:
		Move.VAULT, Move.MANTLE:
			return _grip
		Move.HANG:
			var edge := global_position - _hang_normal * (body.radius + 0.03)
			edge.y = _hang_top
			return {"point": edge, "normal": _hang_normal, "hands": _holding_hands()}
		Move.CLIMB:
			if _climb:
				var n := _climb.normal
				var at := global_position - n * (global_position - _climb.a).dot(n)
				at.y = minf(global_position.y + 1.7 * body.size, _climb.b.y)  # reaching up the pipe
				return {"point": at, "normal": n, "hands": _holding_hands()}
		Move.LEDGE:
			if _ledge:
				var n := _ledge.normal
				# "face": the way you faced when you stepped on (-normal: chest to the wall).
				return {"point": global_position - n * (body.radius + 0.05) + Vector3.UP * 1.2 * body.size, "normal": n, "face": _ledge_face, "hands": _holding_hands()}  # flat on the wall
	return {}


func _holding_hands() -> Array:
	var hands := ["l", "r"]
	hands.erase(hang_free_hand())
	return hands


## Holding a wall and looking round past HANG_ONE_ARM, the hand you've let go
## with: "l" or "r" (the side you look to), or "" while both hands hold on or
## you hold nothing.
func hang_free_hand() -> String:
	var n := _hold_normal()
	if n == Vector3.ZERO:
		_hang_free = ""
		return ""
	var wall := atan2(n.x, n.z)  # facing the wall
	var d := angle_difference(wall, rotation.y)  # + is looking left
	var back_on := HANG_ONE_ARM - (HANG_ONE_ARM_EASE if _hang_free != "" else 0.0)
	if absf(d) < back_on:
		_hang_free = ""
	elif _hang_free == "" or absf(d) < HANG_ONE_ARM_HOLD:
		_hang_free = "l" if d > 0.0 else "r"
	return _hang_free


## Out of the wall you're holding with your hands (Vector3.ZERO if none).
func _hold_normal() -> Vector3:
	match state:
		Move.HANG:
			return _hang_normal
		Move.CLIMB:
			if _climb:
				return _climb.normal
		Move.LEDGE:
			if _ledge and _ledge_face.dot(_ledge.normal) < 0.0:  # chest to the wall
				return _ledge.normal
	return Vector3.ZERO


func _update_prompt() -> void:
	if not hud:
		return
	var text := ""
	if not input_locked:
		var target := _look_target()
		if carrying:
			text = Crate.SET_DOWN if carrying.set_down_spot(self).x != INF else ""
		elif _leave_by_interact():
			text = seat.leave_prompt  # E is for getting out, whatever you look at
		elif target and target.has_method("get_prompt"):
			text = target.get_prompt(self)
		if text == "" and state == Move.SIT and not _sit_leaving:
			var leave = seat.get("leave_prompt") if is_instance_valid(seat) else null
			text = "" if sit_held else (leave if leave is String else "[Space] Stand up")
		if text == "" and state != Move.SIT:
			var c := Counterplay.of(self)
			text = c.prompt_for(self) if c else ""  # throw what's in your hands; the strobe's hint
	hud.set_prompt(text)
	if hud.has_method("set_crosshair"):
		hud.set_crosshair(not notebook_cursor)  # reading, the mouse pointer is the one to aim with
