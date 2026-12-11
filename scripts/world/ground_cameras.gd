class_name GroundCameras
extends Node3D
## Floor G's cameras (set piece S5, environment-play E4). The security post's four
## monitors show stale grey pictures: the camera lines were pulled off the patch
## panel beside them. Each line has a lead; plug one into a monitor's jack and that
## monitor shows what its camera sees, a fresh still twice a second. A lead in the
## wrong jack works too: that monitor just shows the other camera. Reading the
## labels puts each picture on its own screen.
##
## `fit` adds the panel, the four cameras on their walls and the live pictures,
## under the level itself. The monitors' shells and their stale pictures are the
## dressing's (DressGroundRooms._monitor_bank), laid out by `screen`.

## The four camera lines (approved 2026-12-06, plan/approvals/v0.10-vent-strings.md),
## and whose picture belongs on each monitor. The dressing lays the monitors out
## bottom row west to east, then the top row; whoever sits at them faces south, so
## read like a page they go LOBBY, HALL on top and ELEVATORS, DOCK under them.
const LABELS := ["LOBBY", "HALL", "ELEVATORS", "DOCK"]
const MONITORS := ["DOCK", "ELEVATORS", "HALL", "LOBBY"]
## The monitor bank: the middle of its desk's top, against the post's south wall.
const BANK := Vector3(GroundFloor.SECURITY.position.x + 2.7, 0.76, GroundFloor.SECURITY.end.y - 0.42)
## A monitor's shell (wide, tall) and its picture.
const SHELL := Vector2(0.46, 0.38)
const PICTURE := Vector2(0.38, 0.28)
## The patch panel, on the south wall east of the bank, facing the room.
const PANEL := Vector3(GroundFloor.SECURITY.position.x + 4.9, 1.45, GroundFloor.SECURITY.end.y - 0.15)
## Where each camera hangs and what it looks at (level space).
const VIEWS := {
	"LOBBY": [Vector3(GroundFloor.LOBBY.end.x - 0.5, 4.5, -12.0), Vector3(-3.0, 0.8, 1.0)],
	"HALL": [Vector3(GroundFloor.HALL.end.x - 0.5, 2.75, GroundFloor.HALL.end.y - 0.4), Vector3(GroundFloor.HALL.position.x + 4.0, 0.8, GroundFloor.HALL_Z - 0.3)],
	"ELEVATORS": [Vector3(GroundFloor.LIFT_HALL.position.x + 0.5, 2.95, GroundFloor.LIFT_HALL.position.y + 0.5), Vector3(GroundFloor.LIFT_HALL.end.x - 1.0, 1.0, -0.5)],
	"DOCK": [Vector3(GroundFloor.DOCK_BAY.end.x - 0.45, 2.75, GroundFloor.DOCK_BAY.position.y + 0.45), Vector3(GroundFloor.DOCK_BAY.position.x + 1.6, 0.5, GroundFloor.DOCK_BAY.end.y - 0.5)],
}
## The room each camera hangs in: its housing is seen from anywhere in it.
const ROOMS := {"LOBBY": GroundFloor.LOBBY, "HALL": GroundFloor.HALL, "ELEVATORS": GroundFloor.LIFT_HALL, "DOCK": GroundFloor.DOCK_BAY}
## A fresh still this often (seconds), and its size in pixels.
const EVERY := 0.5
const STILL := Vector2i(256, 192)
const FEED := """shader_type spatial;
render_mode unshaded;
uniform sampler2D feed : source_color, filter_nearest;
void fragment() {
	vec3 c = texture(feed, UV).rgb;
	float g = clamp(dot(c, vec3(0.3, 0.59, 0.11)) * 1.5 + 0.02, 0.0, 1.0);
	float line = 0.88 + 0.12 * step(0.5, fract(UV.y * 96.0));
	ALBEDO = vec3(g * 0.92, g, g * 0.96) * line;
}
"""

var panel: PatchPanel
## By camera label: its SubViewport (the eye is its only child).
var eyes := {}
## By monitor (0..3): the live picture over its stale one.
var pictures: Array[MeshInstance3D] = []
var _clock := 0.0
var _tick := 0


## The middle of monitor `n`'s shell (level space); its glass is 0.2 m north of it.
static func screen(n: int) -> Vector3:
	@warning_ignore("integer_division")
	var row := n / 2
	var side := -0.5 if n % 2 == 0 else 0.5
	return BANK + Vector3(side * (SHELL.x + 0.02), row * (SHELL.y + 0.04) + SHELL.y / 2.0, 0.02)


## The panel, the cameras and the live pictures, under `parent` (a level, or a
## node of its own at floor G's place in one), every piece named `prefix` + its id.
static func fit(parent: Node3D, prefix: String = "") -> GroundCameras:
	var c := GroundCameras.new()
	c.name = "GroundCameras"
	parent.add_child(c)
	c.panel = PatchPanel.make(c, prefix + "g_cameras", PANEL, 180.0, LABELS, "g_cameras")
	c.panel.patched.connect(c._on_patched)
	# ELEVATORS is wider than the panel's columns: every label a size smaller.
	for label in c.panel.find_children("*", "Label3D", false, false):
		label.pixel_size *= 0.62
	var shader := Shader.new()
	shader.code = FEED
	for label in LABELS:
		var view := SubViewport.new()
		view.name = "Eye_" + label
		view.size = STILL
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		view.handle_input_locally = false
		c.add_child(view)
		var eye := Camera3D.new()
		eye.fov = 78.0
		eye.far = 60.0
		eye.current = true
		view.add_child(eye)
		c.eyes[label] = view
		c._housing(VIEWS[label][0], VIEWS[label][1], ROOMS[label])
	for n in MONITORS.size():
		var picture := MeshInstance3D.new()
		picture.name = "Picture%d" % n
		var quad := QuadMesh.new()
		quad.size = PICTURE
		picture.mesh = quad
		picture.position = screen(n) + Vector3(0, 0.01, -0.209)
		picture.rotation.y = PI  # the monitors face north
		picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = shader
		picture.material_override = mat
		picture.visible = false
		c.add_child(picture)
		c.pictures.append(picture)
	c._refresh()
	return c


## The camera whose line is patched into monitor `n`'s jack ("" for none).
func showing(n: int) -> String:
	var lead := panel.jack_lead(panel.jack_labels.find(MONITORS[n]))
	return String(panel.labels[lead]) if lead >= 0 else ""


## Is monitor `n` showing its own camera?
func is_right(n: int) -> bool:
	return showing(n) == MONITORS[n]


## Which line is in which monitor's jack, for the way back (GroundCarry): by the
## jack's label, the lead's.
func carried() -> Dictionary:
	var out := {}
	for port in panel.plugged:
		out[panel.jack_labels[panel.plugged[port]]] = panel.labels[port]
	return out


## Starts with the leads where `was` (carried()) says.
func start_as(was: Dictionary) -> void:
	for jack_label in was:
		var jack := panel.jack_labels.find(jack_label)
		var port := panel.labels.find(was[jack_label])
		if jack < 0 or port < 0 or panel.plugged.has(port) or panel.jack_lead(jack) >= 0:
			continue
		panel.plugged[port] = jack
		panel._draw_lead(port)
	panel._check()
	_refresh()


# Every machine: a lead went in or came out.
func _on_patched(_port: String, _jack: String, _peer: int) -> void:
	_refresh()


func _refresh() -> void:
	for n in pictures.size():
		var label := showing(n)
		pictures[n].visible = label != ""
		if label != "":
			(pictures[n].material_override as ShaderMaterial).set_shader_parameter("feed", (eyes[label] as SubViewport).get_texture())
	_clock = EVERY  # a picture comes up at once


func _process(delta: float) -> void:
	if panel == null:
		return
	# One camera a turn, each in its turn: every one a fresh still each EVERY.
	_clock += delta
	var step := EVERY / LABELS.size()
	if _clock < step:
		return
	_clock = 0.0
	_tick = (_tick + 1) % LABELS.size()
	var label: String = LABELS[_tick]
	var wanted := false
	for n in pictures.size():
		wanted = wanted or showing(n) == label
	if not wanted:
		return
	var view: SubViewport = eyes[label]
	var eye: Camera3D = view.get_child(0)
	var at: Transform3D = (get_parent() as Node3D).global_transform
	eye.global_transform = Transform3D(Basis(), at * (VIEWS[label][0] as Vector3)).looking_at(at * (VIEWS[label][1] as Vector3), Vector3.UP)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


# A camera on its bracket at `at`, pointed at `to`.
func _housing(at: Vector3, to: Vector3, room: Rect2) -> void:
	var cam := Node3D.new()
	cam.name = "Camera"
	cam.transform = Transform3D(Basis(), at).looking_at(to, Vector3.UP)
	add_child(cam)
	var grey := Color(0.82, 0.82, 0.78)
	KitPiece._box(cam, Vector3(0, 0.1, 0.08), Vector3(0.11, 0.1, 0.26), grey).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	KitPiece._box(cam, Vector3(0, 0.1, -0.06), Vector3(0.07, 0.07, 0.03), Color(0.05, 0.05, 0.06))  # the lens
	KitPiece._box(cam, Vector3(0, 0.19, 0.12), Vector3(0.03, 0.1, 0.03), grey.darkened(0.3))  # its bracket
	KitPiece._box(cam, Vector3(0.04, 0.13, -0.05), Vector3(0.012, 0.012, 0.006), Color(0.9, 0.15, 0.1), 1.5)  # the red lamp
	# Small things draw only as far as their room is across (ArtPerf, by the floor
	# under them). The lobby's camera hangs higher than that looks for a floor, so
	# each housing says its own room's reach: a camera is there to be noticed.
	for part in cam.get_children():
		if part is MeshInstance3D:
			part.visibility_range_end = clampf(room.size.length(), ArtPerf.SMALL_RANGE, ArtPerf.ROOM_RANGE_MAX)
			part.visibility_range_end_margin = ArtPerf.SMALL_MARGIN
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
