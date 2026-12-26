class_name StairScare
extends Node
## Floor 10's staged scare on STAIR 1 (plan/floor-10/passages-v2.md, "Mercer's
## tape on the stairs"): when someone takes the recorder from landing 14, two eyes
## show in the dark of the flight above for about a second and go out, then a fire
## axe drops out of the dark and bites into the landing where the recorder lay,
## and stays there. Never a body, and nothing solid: the level shoves the grabber
## clear first, so nothing reaches anyone.
##
##     var axe := StairScare.play(holder, spot)   # on every machine (sync.event)
##
## Both are in the stairwell holder's space. `at` is where the recorder lay, on the
## landing's floor. `eyes_at` is where the eyes show (between them, at eye
## height); left out, it is the top of the flight up from that landing, at the
## half-landing's back wall (Stairwell's layout). The axe that stays is returned,
## for the level to keep with the landing (Stairwell.add_extra).

const EYES_FOR := 1.0  # how long the eyes show
const EYE_GAP := 0.07  # between their middles
const EYE_SIZE := Vector3(0.016, 0.009, 0.008)  # half sizes: narrowed, a little slanted
const HALO := 0.15  # the soft shine round each, across, so they read from the landing
const EYE_GLOW := Color(1.0, 0.86, 0.42)  # eyeshine: a cold yellow
const BLINK_AT := 0.5
const AXE_AT := 1.05  # after the eyes go out
const DROP := 0.17  # the fall from the dark to the bite
const BITE_AT := AXE_AT + DROP  # seconds after play(): when the blade hits (for its sound)
const QUIVER := 0.45
const FALL := 1.3  # it drops from this high over the landing
const TILT := 32.0  # the stuck handle's rise from the floor, degrees
const SINK := 0.035  # how deep the blade bites
const HANDLE := 0.86
const RED := Color(0.72, 0.09, 0.07)  # a fire axe's head
const STEEL := Color(0.78, 0.79, 0.8)  # the ground edge
const HICKORY := Color(0.62, 0.45, 0.27)


## Plays the eyes, then the axe. Returns the axe (it stays, stuck in the floor).
static func play(holder: Node3D, at: Vector3, eyes_at: Variant = null) -> Node3D:
	var eyes_pos: Vector3 = eyes_at if eyes_at is Vector3 else default_eyes(at)
	var eyes := _eyes(holder, eyes_pos, at)
	var axe := _axe()
	axe.name = "StairAxe"
	axe.visible = false
	holder.add_child(axe, true)
	# Stuck: blade down into the floor, the handle rising back toward the dark it came from.
	var back := Vector3(eyes_pos.x - at.x, 0.0, eyes_pos.z - at.z)
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var stuck := Transform3D(_lean(back, TILT), at + Vector3(0, -SINK, 0))
	var start := Transform3D(_lean(back, 100.0), at + back * 0.45 + Vector3(0, FALL, 0))
	axe.transform = start
	var t := holder.create_tween()
	t.tween_interval(EYES_FOR)
	t.tween_callback(eyes.queue_free)
	t.tween_interval(AXE_AT - EYES_FOR)
	t.tween_callback(axe.show)
	t.tween_method(func(k: float): axe.transform = start.interpolate_with(stuck, k), 0.0, 1.0, DROP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# The handle shudders as the blade holds.
	t.tween_method(func(k: float):
		var swing := sin(k * TAU * 4.0) * (1.0 - k) * 4.0
		axe.transform = Transform3D(stuck.basis * Basis(Vector3.RIGHT, deg_to_rad(swing)), stuck.origin), 0.0, 1.0, QUIVER)
	t.tween_callback(func(): axe.transform = stuck)
	return axe


## Where the eyes show by default: at the top of the flight up from `at`'s landing,
## against the half-landing's back wall, as tall as someone standing there.
static func default_eyes(at: Vector3) -> Vector3:
	return Vector3(Stairwell.INNER * 0.5, at.y + Stairwell.HALF + 1.5, Stairwell.BACK_Z + 0.5)


## A basis for the stuck axe: its handle (+Z) along `back`, risen `rise` degrees, the blade (-Y) under it.
static func _lean(back: Vector3, rise: float) -> Basis:
	var r := deg_to_rad(rise)
	var z := (back * cos(r) + Vector3.UP * sin(r)).normalized()
	var x := Vector3.UP.cross(back).normalized()
	return Basis(x, z.cross(x), z)


static func _eyes(holder: Node3D, pos: Vector3, toward: Vector3) -> Node3D:
	var eyes := Node3D.new()
	eyes.name = "StairEyes"
	holder.add_child(eyes, true)
	eyes.position = pos
	var look := Vector3(toward.x - pos.x, 0.0, toward.z - pos.z)
	if look.length() > 0.01:
		eyes.basis = Basis.looking_at(look.normalized())
	var glow := ArtPalette.glow(EYE_GLOW, 6.0)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 8
		s.rings = 4
		eye.mesh = s
		eye.material_override = glow
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.position = Vector3(side * EYE_GAP / 2.0, 0.0, 0.0)
		eye.rotation.z = side * deg_to_rad(-12.0)  # slanted down to the middle
		eye.scale = EYE_SIZE
		eyes.add_child(eye)
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(HALO, HALO * 0.7)
		halo.mesh = q
		halo.material_override = _halo()
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = eye.position
		eyes.add_child(halo)
	# They open, blink once, and close.
	eyes.scale = Vector3(1, 0.01, 1)
	var t := eyes.create_tween()
	t.tween_property(eyes, "scale", Vector3.ONE, 0.07)
	t.tween_interval(BLINK_AT - 0.07)
	t.tween_property(eyes, "scale", Vector3(1, 0.01, 1), 0.05)
	t.tween_property(eyes, "scale", Vector3.ONE, 0.06)
	t.tween_interval(EYES_FOR - BLINK_AT - 0.11 - 0.12)
	t.tween_property(eyes, "scale", Vector3(1, 0.01, 1), 0.12)
	return eyes


static var _halo_mat: StandardMaterial3D


## The shine round an eye: a soft spot, added to what's behind it, always facing you.
static func _halo() -> StandardMaterial3D:
	if _halo_mat:
		return _halo_mat
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	m.albedo_color = Color(EYE_GLOW.r, EYE_GLOW.g, EYE_GLOW.b, 0.7)
	_halo_mat = m
	return m


## A fire axe in its own space: the edge along Z at the origin, the blade above it,
## the head's eye at EYE_Y, and the handle out along +Z from there.
static func _axe() -> Node3D:
	var axe := Node3D.new()
	var m := ArtMesh.new()
	var eye_y := 0.15
	m.box(Vector3(0, eye_y, 0), Vector3(0.034, 0.05, 0.062), RED)  # the socket round the handle
	m.box(Vector3(0, 0.1, -0.006), Vector3(0.022, 0.05, 0.09), RED)  # the cheeks
	m.box(Vector3(0, 0.05, -0.012), Vector3(0.014, 0.05, 0.13), RED)
	m.box(Vector3(0, 0.0125, -0.014), Vector3(0.007, 0.025, 0.16), STEEL)  # the ground edge
	m.box(Vector3(0, eye_y + 0.06, 0), Vector3(0.02, 0.07, 0.03), RED)  # the pick
	m.box(Vector3(0, eye_y + 0.115, 0), Vector3(0.011, 0.04, 0.016), RED)
	m.rod(Vector3(0, eye_y, -0.035), Vector3(0, eye_y, HANDLE - 0.12), 0.0155, HICKORY, 8, true)
	m.rod(Vector3(0, eye_y, HANDLE - 0.12), Vector3(0, eye_y, HANDLE), 0.0185, HICKORY.darkened(0.35), 8, true)  # worn dark at the grip
	m.commit(axe, "Mesh", true, 0.6)
	return axe
