class_name GroundDock
extends Node3D
## Floor G's loading dock (set piece S3, environment-play E3). Receiving's roll-up
## door is a chain hoist: a hand chain turns a train of gears, the gears turn the
## drum. Somebody left a crowbar in the gears, so the chain won't move. Pull the
## crowbar out (it's yours, for as long as you're on this floor) and the chain
## lifts the door a metre: enough for anybody to crawl under, into the dock bay.
##
## `build` makes the bay's fixed pieces (static, under a level's geo, with
## GroundFloor's rooms, which include the bay itself). `fit` adds what moves and
## what's pressed, under the level itself: the door, its gears, its chain.

## How far the chain lifts the door: the least every body crawls under.
const LIFT := 1.0
## Of its travel per second: hand over hand, about three seconds to a metre.
const SPEED := 0.12
## The gears' housing, on receiving's north wall between the door and the parcel
## cage, and the hand chain, hanging by the door's east guide from the chain wheel
## at the end of the drum (CHAIN is the middle of the part you can reach).
const GEARS := Vector3(GroundFloor.ROLLUP_DOOR.x + 2.5, 1.45, GroundFloor.RECEIVING.position.y + 0.18)
const CHAIN := Vector3(GroundFloor.ROLLUP_DOOR.x + 1.8, 1.25, GroundFloor.RECEIVING.position.y + 0.17)
const CHAIN_SIZE := Vector3(0.16, 1.5, 0.14)
const WHEEL_Y := 2.8
## The words (approved 2026-12-06, plan/approvals/v0.10-vent-strings.md).
const PULL := "Pull the chain"
const WONT_MOVE := "The chain won't move."
## The bay's own things: the truck door in its north wall (shut for the night),
## and a bin against its west wall, out of sight from receiving.
const TRUCK_DOOR := Vector3(GroundFloor.ROLLUP_DOOR.x, 1.3, GroundFloor.DOCK_BAY.position.y + 0.14)
const BIN := Vector3(GroundFloor.DOCK_BAY.position.x + 0.6, 0.55, GroundFloor.DOCK_BAY.end.y - 1.1)
const BIN_SIZE := Vector3(1.0, 1.1, 1.6)
const LAMP := Vector3(GroundFloor.ROLLUP_DOOR.x, 2.75, GroundFloor.DOCK_BAY.position.y + 0.35)

var door: Shutter
var gears: GearTrain
var chain: ItemLock
var _links: Node3D
var _run := 0.0


## The bay's fixed pieces, under `geo`.
static func build(geo: Node3D) -> void:
	Greybox.box(geo, TRUCK_DOOR, GroundFloor.ROLLUP_DOOR_SIZE, Color(0.6, 0.62, 0.6), "TruckDoor")
	Greybox.box(geo, BIN, BIN_SIZE, Color(0.2, 0.33, 0.28), "DockBin")
	# One bulkhead lamp over the truck door, left on all night.
	Greybox.panel(geo, LAMP, Vector3(0.3, 0.12, 0.1), Color(1.0, 0.8, 0.5), 2.0)
	var lamp := OmniLight3D.new()
	lamp.name = "DockLamp"
	lamp.position = LAMP + Vector3(0, -0.15, 0.3)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.7
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.shadow_enabled = false
	geo.add_child(lamp)


## What moves and what's pressed, under `parent` (a level, or a node of its own at
## floor G's place in one), every piece named `prefix` + its id.
static func fit(parent: Node3D, prefix: String = "") -> GroundDock:
	var d := GroundDock.new()
	d.name = "GroundDock"
	parent.add_child(d)
	d.door = Shutter.make(d, prefix + "g_rollup", GroundFloor.ROLLUP_DOOR, GroundFloor.ROLLUP_DOOR_SIZE)
	d.door.speed = SPEED
	d.door.motor_sound = "chain_hoist"  # hand over hand on the chain, the drum ratcheting (SfxKit)
	d.gears = GearTrain.make(d, prefix + "g_rollup", GEARS, 0.0, d.door, true, "crowbar")
	d.gears.turn_speed = 0.0
	d.gears.anyone_frees = true  # the bench in Building Services has a crowbar too
	d.chain = ItemLock.make(d, prefix + "g_chain", CHAIN, CHAIN_SIZE, "", PULL, WONT_MOVE)
	d.chain.sound = "rattle"
	d.chain.stuck = true
	d._hang_chain()
	d.gears.jam_changed.connect(d._on_jam)
	d.chain.opened.connect(d._on_pulled)
	d._gears_run(false)
	return d


## What stands changed here, for the way back (GroundCarry).
func carried() -> Dictionary:
	return {"freed": not gears.jammed, "lifted": chain.is_open}


## Starts as `was` (carried()) says, with no sound and nothing moving.
func start_as(was: Dictionary) -> void:
	if was.get("freed", false) and gears.jammed:
		gears._set_state(false)
		gears.jam_changed.emit(false, 0)
	if was.get("lifted", false) and not chain.is_open:
		chain.is_open = true
		door.open_to(LIFT)
		door.openness = door.target
		door._pose()


## Is the way under the door open (lifted, and done moving)?
func is_lifted() -> bool:
	return chain.is_open and door.openness == door.target


# Every machine: the crowbar came out. Nobody puts it back: a hoist's gears stand
# still until the chain's pulled, so there's nothing turning to jam.
func _on_jam(jammed: bool, _peer: int) -> void:
	chain.stuck = jammed
	gears.enabled = jammed
	_gears_run(false)


# Every machine: somebody pulled the chain.
func _on_pulled(_peer: int) -> void:
	door.open_to(LIFT)


func _process(delta: float) -> void:
	if door == null:
		return
	var moving := not door.jammed and door.openness != door.target
	if moving != (gears.turn_speed != 0.0):
		_gears_run(moving)
	if moving:
		# The chain runs over its wheel: one side comes down as the other goes up.
		_run = wrapf(_run + delta * 0.5, 0.0, 0.06)
		for i in _links.get_child_count():
			(_links.get_child(i) as Node3D).position.y = (_run if i == 0 else -_run)


# The gears turn, and are heard, only while the door's moving.
func _gears_run(on: bool) -> void:
	gears.turn_speed = 0.35 if on else 0.0
	for c in gears.get_children():
		if c is AudioStreamPlayer3D and not gears.jammed:
			c.stream_paused = not on


# The chain: a loop over the wheel at the drum's end, down to knee height, and the
# shaft that takes its turns along the wall to the gears.
func _hang_chain() -> void:
	var steel := Color(0.24, 0.24, 0.26)
	var top := WHEEL_Y - CHAIN.y
	var bottom := -CHAIN_SIZE.y / 2.0 - 0.25
	_links = Node3D.new()
	_links.name = "Links"
	chain.add_child(_links)
	for sx in [-1.0, 1.0]:
		var strand := Node3D.new()
		_links.add_child(strand)
		var n := int((top - bottom) / 0.06)
		for i in n:
			var link := KitPiece._box(strand, Vector3(sx * 0.045, bottom + (i + 0.5) * 0.06, 0), Vector3(0.016, 0.04, 0.008) if i % 2 == 0 else Vector3(0.008, 0.04, 0.016), steel)
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	KitPiece._box(chain, Vector3(0, top + 0.02, 0), Vector3(0.14, 0.14, 0.03), steel.lightened(0.15))  # the chain wheel
	KitPiece._box(chain, Vector3(0, bottom, 0), Vector3(0.1, 0.014, 0.012), steel)  # the loop's bottom
	# From the wheel east along the wall, then down into the gears' housing.
	var east := GEARS.x - CHAIN.x
	KitPiece._box(chain, Vector3(east / 2.0, top + 0.02, -0.03), Vector3(east, 0.03, 0.03), steel.lightened(0.1))
	var drop := WHEEL_Y - (GEARS.y + 0.3)
	KitPiece._box(chain, Vector3(east, top + 0.02 - drop / 2.0, -0.03), Vector3(0.03, drop, 0.03), steel.lightened(0.1))
