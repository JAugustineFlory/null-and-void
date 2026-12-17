class_name GroundAirplane
extends Node3D
## The paper airplane on top of the lobby's sign wall (floor G): somebody landed it
## up there once and never got it back. Climb up (a leg-up, or the filing
## cabinets behind the wall) and it's yours to pick up and fly: a throwable that
## glides and lands without a sound (Counterplay.THROW_STYLE), and lies where it
## lands for the next throw. Whoever throws it from the top of the sign wall
## earns the secret "Cleared for Takeoff", and nobody else does.
##
## Approved by Augustine 2026-12-15 22:44Z (plan/approvals/floor-g-eggs-draft.md).
## It stays on floor G: carried into the lift, it's left at the doors (GroundCarry).

const ITEM := "paper_airplane"
const FLOWN := "secret:cleared_for_takeoff"
## Where it lies until somebody comes for it (floor G's space), and which way.
const AT := Vector3(GroundFloor.SIGN_WALL.position.x + 2.3, GroundFloor.SIGN_WALL_H, GroundFloor.SIGN_WALL.position.y + GroundFloor.SIGN_WALL.size.y / 2.0 - 0.1)
const YAW := 205.0
## Thrown from the top of the sign: the thrower's feet are on it, this near its edge or nearer.
const EDGE := 0.15
## Where it lies on the way back if it went to the lift with the crew (beside the
## gear left there: GroundCarry.LEFT_SPOTS).
const LEFT_AT := Vector3(GroundFloor.LIFT_AT.x - 1.1, 0.0, -3.0)
const LEFT_YAW := 140.0

## The one on the sign wall (taken once somebody has picked it up: from then on
## it's wherever it was last thrown, a pickup of the level's).
var plane: GearPickup


## The airplane on its wall, under `parent` (a level, or floor G's own node in one).
static func fit(parent: Node3D, prefix := "") -> GroundAirplane:
	var a := GroundAirplane.new()
	a.name = prefix + "GroundAirplane"
	parent.add_child(a)
	a.plane = GearPickup.make(a, ITEM, AT, YAW)
	a.plane.name = "Gear_" + prefix + "airplane"
	return a


func _ready() -> void:
	_listen.call_deferred()  # the level's Counterplay comes after its floor is built


func _listen() -> void:
	var c := Counterplay.of(self)
	if c and not c.thrown.is_connected(_on_thrown):
		c.thrown.connect(_on_thrown)


## Somebody standing at `feet` (floor G's space) is on top of the sign wall.
static func on_the_sign(feet: Vector3) -> bool:
	return feet.y >= GroundFloor.SIGN_WALL_H - 0.1 and GroundFloor.SIGN_WALL.grow(EDGE).has_point(Vector2(feet.x, feet.z))


# Host (Counterplay.thrown): `peer` threw `item`. From the top of the sign, the
# airplane earns them the secret.
func _on_thrown(peer: int, item: String, _from: Vector3) -> void:
	if item != ITEM:
		return
	var sync := LevelSync.of(self)
	var players = sync.level.get("players") if sync and sync.level else null
	if players == null:
		return
	var body: Node3D = players.player if peer == multiplayer.get_unique_id() else players.puppet(peer)
	if body and on_the_sign(to_local(body.global_position)):
		sync.unlock_for([peer], FLOWN)


## Wherever the airplane lies in this level right now, or null (in somebody's
## hands, or in the air).
func lying() -> GearPickup:
	var level := KitPiece.level_of(self)
	for g in (level if level else get_parent()).find_children("*", "GearPickup", true, false):
		if g.item == ITEM and not g.taken and (level == null or KitPiece.level_of(g) == level):
			return g
	return null


## What the way out needs of the way in (GroundCarry): where it lies on the floor
## ("at" [x, y, z, yaw], floor G's space), or "left" if it went to the lift.
func carried() -> Dictionary:
	var g := lying()
	if g == null:
		return {"left": true}
	var at := to_local(g.global_position)
	return {"at": [at.x, at.y, at.z, rad_to_deg(g.global_rotation.y - global_rotation.y)]}


## Starts as `was` (carried()) says: where it was left lying, or by the lift's
## doors with the rest of what the crew carried there. Nothing in `was`: on its wall.
func start_as(was: Dictionary) -> void:
	if was.get("left", false):
		plane.position = LEFT_AT
		plane.rotation_degrees.y = LEFT_YAW
	elif (was.get("at", []) as Array).size() == 4:
		var at: Array = was.at
		plane.position = Vector3(at[0], at[1], at[2])
		plane.rotation_degrees.y = at[3]


## The airplane stays on floor G: out of `inventory` as the lift's doors close.
static func leave(inventory: Inventory) -> void:
	if inventory and inventory.has(ITEM):
		inventory.remove(ITEM)
