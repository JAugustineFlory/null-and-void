class_name GroundBadgeCam
extends KitPiece
## The ID camera in floor G's visitor badges room (the room audit's P2,
## plan/floor-g/layout-plan.md; words: plan/approvals/batch-2026-12-14.md, 4a).
## Someone sits on the stool in front of the backdrop, someone presses the camera
## (the sitter can reach it too): a flash, the shutter, and from then on the
## sitter's visitor badge shows their picture, for the rest of the run
## (Game.badge_photos, NetPlayers.look_for). With nobody on the stool it takes a
## picture of the backdrop. Optional: nothing on the main line asks for it.
##
## The staff keys (GroundKeys) open the room, so this is a find for a crew that
## went looking.

const WORDS := "Take a badge photo"
## The camera's head on its stand (DressGroundRooms._id_camera).
const HEAD := 1.32
## How close to the stool's seat a body is when it sits there (as Seat.is_free).
const ON_STOOL := Vector2(0.3, 0.3)
const FLASH := 7.0
const FLASH_SECONDS := 0.35

var flash: OmniLight3D
## Pictures taken on this machine's copy of the floor.
var shots := 0
## Who this machine already shows wearing their picture.
var _shown := {}


## The camera's button, under `parent` (a level, or floor G's node in one).
static func fit(parent: Node3D, prefix: String = "") -> GroundBadgeCam:
	var c := GroundBadgeCam.new()
	c.name = prefix + "BadgeCam"
	c.prompt = WORDS
	c.kind = "button"
	c.position = GroundFloor.ID_CAMERA
	# Its aim box is a little bigger than the camera's own solid one, all round.
	c._shape(Vector3(0.56, 0.62, 0.56), Vector3(0, HEAD + 0.03, 0))
	c.flash = OmniLight3D.new()
	c.flash.name = "Flash"
	c.flash.position = Vector3(0, HEAD + 0.15, -0.2)
	c.flash.light_energy = 0.0
	c.flash.light_color = Color(0.92, 0.95, 1.0)
	c.flash.omni_range = 6.0
	c.flash.shadow_enabled = false
	c.flash.visible = false
	c.add_child(c.flash)
	parent.add_child(c)
	c.add_to_group("interactable")
	return c


## Host: the peer id of whoever sits on the stool, or 0.
func sitter() -> int:
	var lvl := level_of(self)
	var floor_node := get_parent() as Node3D
	if lvl == null or lvl.players == null or floor_node == null or not is_inside_tree():
		return 0
	var seat := floor_node.to_global(GroundFloor.PHOTO_STOOL)
	for body in lvl.players.all_players():
		if not body is Node3D or not is_instance_valid(body):
			continue
		var off: Vector3 = (body as Node3D).global_position - seat
		if Vector2(off.x, off.z).length() < ON_STOOL.x and absf(off.y) < ON_STOOL.y:
			return lvl.players.id_of(body)
	return 0


func decide(peer: int, _hand: Dictionary) -> void:
	play("_shoot", [peer, sitter()])


## Every machine: `peer` pressed the shutter with `sat` on the stool (0: nobody).
func _shoot(peer: int, sat: int) -> void:
	shots += 1
	_sound_for(peer, "click")
	flash.visible = true
	flash.light_energy = FLASH
	if is_inside_tree():
		var t := create_tween()
		t.tween_property(flash, "light_energy", 0.0, FLASH_SECONDS)
		t.tween_callback(func(): flash.visible = false)
	if sat == 0:
		return
	var game := get_node_or_null("/root/Game") if is_inside_tree() else null
	if game and not (game.badge_photos as Array).has(sat):
		game.badge_photos.append(sat)
	if not _shown.has(sat):
		_shown[sat] = true
		_dress(sat)


## This machine's picture of player `peer`, in the look they now have: their
## own body as they see it, or their body as the rest of the crew does.
func _dress(peer: int) -> void:
	var lvl := level_of(self)
	if lvl == null or lvl.players == null:
		return
	var look := NetPlayers.look_for(lvl, peer)
	if is_mine(peer):
		var me: Node3D = lvl.player
		var fp := me.get_node_or_null("FirstPersonBody") if me else null
		if fp:
			me.remove_child(fp)  # so the new one takes its name
			fp.queue_free()
			FirstPersonBody.attach(me, look)
	else:
		var body = lvl.players.puppet(peer)
		if body is PlayerPuppet:
			body.restyle(look)
