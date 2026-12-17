class_name GroundCarry
extends RefCounted
## What the crew did on floor G the first night is still done on the way back
## (8d). One record, `Game.ground`, read off the floor as Level 0's lift doors
## close (`read`), on every machine: each has played the same events, so each
## reads the same floor. Level 4 builds floor G again and starts it from the
## record (`apply`), with no sound: grilles the crew lifted stand open, a fuse
## they pulled is still out (so the fan is still, or the lobby dark), the gate
## they pried hangs open, the roll-up door is where they left it, the monitors
## show what they patched, the cable hangs where they tied it, the spare
## terminal has the parts they fitted, the staff rooms they unlocked are unlocked,
## the change they found and didn't spend is still in their pocket.
##
## Gear they carried into the lift (GroundVents.leave_gear) was left behind at
## the doors: it lies on the lift hall's floor beside them (`left`). Nobody says
## who carried what, and nothing has to: floor G has two crowbars, four fuses,
## one keyboard and one cord, and what isn't still on the floor went to the lift.
##
## An empty record (a run started after Level 0) is the floor nobody has touched.

## All of floor G's gear, wherever it is.
const GEAR := {"crowbar": 2, "fuse": 4, "keyboard": 1, "power_cord": 1}
## Where gear left at the lift lies on the way back (level space): on the floor
## against the lift hall's east wall, under the fire notice, between the working
## lift's doors and the next. [where, which way it lies], in the order it's laid.
const LEFT_SPOTS := [
	[Vector3(GroundFloor.LIFT_AT.x - 0.22, 0.0, -3.25), 90.0],
	[Vector3(GroundFloor.LIFT_AT.x - 0.55, 0.0, -2.75), 20.0],
	[Vector3(GroundFloor.LIFT_AT.x - 0.5, 0.0, -3.8), 100.0],
	[Vector3(GroundFloor.LIFT_AT.x - 0.75, 0.0, -3.2), 60.0],
	[Vector3(GroundFloor.LIFT_AT.x - 0.3, 0.0, -2.5), 0.0],
	[Vector3(GroundFloor.LIFT_AT.x - 0.25, 0.0, -4.1), 0.0],
	[Vector3(GroundFloor.LIFT_AT.x - 0.85, 0.0, -2.6), 40.0],
]


## Floor G as it stands on `level` (Level 0: its vents, dock, cameras, staff keys,
## cable run and spare terminal). Run it on every machine as the lift's doors close.
static func read(level: Node) -> Dictionary:
	var was := {
		"vents": level.vents.carried(),
		"dock": level.dock.carried(),
		"cameras": level.cameras.carried(),
		"keys": level.keys.carried(),
		"finds": level.finds.carried(),
		"scale": level.parcel_scale.carried(),
		"airplane": level.airplane.carried(),
		"cable": level.cable_run.tied,
		# The spare terminal: the parts it still wants, and what lies where its
		# keyboard and cord were found ("" for nothing).
		"spare": (level.spare_rig.missing as Array).duplicate(),
		"keyboard": lying(level.spare_keyboard),
		"power_cord": lying(level.spare_cord),
	}
	was["left"] = left(was)
	return was


## What lies at pickup `p` ("" once it's been taken).
static func lying(p: GearPickup) -> String:
	return "" if p == null or p.taken else p.item


## Puts `item` at pickup `p`'s place ("" for nothing), with no sound.
static func lay(p: GearPickup, item: String) -> void:
	if p == null or p.taken:
		return
	if item == "":
		p.taken = true
		p.visible = false
		p.enabled = false
		for c in p.get_children():
			if c is CollisionShape3D:
				(c as CollisionShape3D).disabled = true
	elif item != p.item:
		p._show(item)


## What went to the lift with the crew, by what record `was` no longer has on the
## floor: an item for each. One crowbar at most (freeing the dock's gears with a
## crowbar in hand leaves you with the one).
static func left(was: Dictionary) -> Array:
	var vents: Dictionary = was.get("vents", {})
	var places: Array = [vents.get("bench", "crowbar"), was.get("keyboard", "keyboard"), was.get("power_cord", "power_cord")]
	var fitted: Array = ["keyboard", "power_cord"].filter(func(part): return not (was.get("spare", ["keyboard", "power_cord"]) as Array).has(part))
	var here := {
		"crowbar": places.count("crowbar") + (0 if (was.get("dock", {}) as Dictionary).get("freed", false) else 1),
		"fuse": places.count("fuse") + GEAR.fuse - (vents.get("fuses", []) as Array).size(),
		"keyboard": places.count("keyboard") + fitted.count("keyboard"),
		"power_cord": places.count("power_cord") + fitted.count("power_cord"),
	}
	var out := []
	for item in GEAR:
		var gone: int = maxi(GEAR[item] - here[item], 0)
		for i in (mini(gone, 1) if item == "crowbar" else gone):
			out.append(item)
	return out


## Starts Level 4's floor G (`level`: its g_vents, g_dock, g_cameras, g_keys,
## g_cable_run and the spare's g_spare_keyboard and g_spare_cord) from record `was`, and lays
## what was left at the lift under `parent` (floor G's own node). Returns those
## pickups. Call it on every machine once the floor is built and dressed.
static func apply(level: Node, parent: Node3D, was: Dictionary) -> Array[GearPickup]:
	var laid: Array[GearPickup] = []
	if was.is_empty():
		return laid
	level.g_vents.start_as(was.get("vents", {}), level)
	level.g_dock.start_as(was.get("dock", {}))
	level.g_cameras.start_as(was.get("cameras", {}))
	level.g_keys.start_as(was.get("keys", {}))
	level.g_finds.start_as(was.get("finds", {}))
	level.g_parcel_scale.start_as(was.get("scale", {}))
	level.g_airplane.start_as(was.get("airplane", {}))
	if was.get("cable", false):
		level.g_cable_run.tie(0)
	lay(level.g_spare_keyboard, was.get("keyboard", "keyboard"))
	lay(level.g_spare_cord, was.get("power_cord", "power_cord"))
	var items: Array = was.get("left", [])
	for i in mini(items.size(), LEFT_SPOTS.size()):
		var g := GearPickup.make(parent, items[i], LEFT_SPOTS[i][0], LEFT_SPOTS[i][1])
		g.name = "Gear_G-left_%d" % i
		laid.append(g)
	return laid
