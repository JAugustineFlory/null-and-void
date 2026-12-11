class_name GroundScale
extends Node3D
## Receiving's platform scale (floor G), which works: step onto its deck and the
## needle swings round to what you weigh, in pounds (CrewBody.pounds: every
## character's own, from their height, body type and build). Everybody on the
## deck adds up, and so does anybody on their shoulders.
##
## The deck, the column and the dial's housing are dressing (DressGroundBack).
## `fit` adds the dial's face, its numbers and the needle, which moves. The host
## weighs and every machine's needle follows it.

## The middle of the deck, on the floor, and the deck itself: its top is DECK.y up,
## low enough for the smallest of the crew to walk straight onto.
const AT := Vector3(GroundFloor.RECEIVING.position.x + 3.3, 0.0, GroundFloor.RECEIVING.end.y - 1.4)
const DECK := Vector3(0.7, 0.06, 0.9)
## The middle of the dial's face from AT, on a column at the deck's south end,
## read from the north (from the deck). The housing behind it is HOUSING across.
const DIAL := Vector3(0, 1.4, 0.354)
const HOUSING := 0.22
const FACE := 0.2
## Once round the dial, a number at every hundred and a mark at every ten. The
## needle stops against a pin just short of all the way round.
const ROUND := 1200
const PIN := 1190
## The needle is on a spring: how hard it pulls, and how soon it settles.
const SPRING := 90.0
const SETTLE := 7.0
## The deck taking a load, or giving it up (Sfx).
const SOUND := "clunk"
## How far off the deck's top feet still count as on it, and how far over a
## teammate's feet somebody on their shoulders is.
const ON_DECK := 0.03
const SHOULDERS := Vector2(0.6, 2.1)

## What the needle points at: pounds, the same on every machine.
var reading := 0
var needle: Node3D
var numbers: Array[Label3D] = []
var _angle := 0.0
var _speed := 0.0
var _weights := {}


## The dial and its needle, under `parent` (a level, or a node of its own at floor
## G's place in one).
static func fit(parent: Node3D) -> GroundScale:
	var s := GroundScale.new()
	s.name = "GroundScale"
	parent.add_child(s)
	s._face()
	return s


## How far round the dial `pounds` is, in radians, clockwise from the top.
static func angle_for(pounds: int) -> float:
	return TAU * clampi(pounds, 0, PIN) / ROUND


## Where a mark `out` metres from the middle of the face is, at `pounds`.
static func mark(pounds: float, out: float, proud := 0.0) -> Vector3:
	var a := TAU * pounds / ROUND
	return AT + DIAL + Vector3(-sin(a) * out, cos(a) * out, -proud)


## Host: what's on the deck right now, in pounds.
func weigh() -> int:
	var on: Array = []
	for p in get_tree().get_nodes_in_group("player"):
		if not (p is Node3D) or p.get_viewport() != get_viewport():
			continue
		var feet: Vector3 = to_local(p.global_position) - AT
		if absf(feet.x) <= DECK.x / 2.0 and absf(feet.z) <= DECK.z / 2.0 and feet.y >= DECK.y - ON_DECK:
			on.append([feet, p])
	on.sort_custom(func(a, b): return a[0].y < b[0].y)
	var total := 0
	var counted: Array[Vector3] = []
	for entry in on:
		var feet: Vector3 = entry[0]
		# Stood on the deck, or on the shoulders of somebody who's counted.
		var held := absf(feet.y - DECK.y) <= ON_DECK or counted.any(func(under: Vector3):
			var up := feet.y - under.y
			return up >= SHOULDERS.x and up <= SHOULDERS.y and Vector2(feet.x - under.x, feet.z - under.z).length() <= 0.4)
		if held:
			counted.append(feet)
			total += _pounds_of(entry[1])
	return total


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	var now := weigh()
	if now == reading:
		return
	var sync := LevelSync.of(self)
	if sync and sync.level and sync.level.is_ancestor_of(self):
		sync.run_on(self, &"_read", [now])
	else:
		_read(now)


# Every machine: the load changed.
func _read(pounds: int) -> void:
	reading = pounds
	var parent := get_parent()
	if parent is Node3D and is_inside_tree():
		Sfx.play(parent, SOUND, AT + Vector3(0, DECK.y, 0), -10.0)


func _process(delta: float) -> void:
	var want := angle_for(reading)
	if _angle == want and _speed == 0.0:
		return
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 1.0 / 120.0)
		left -= step
		_speed += ((want - _angle) * SPRING - _speed * SETTLE) * step
		_angle += _speed * step
		# The pin, either side of it: the needle can't go round past it.
		if _angle < 0.0 or _angle > angle_for(PIN):
			_angle = clampf(_angle, 0.0, angle_for(PIN))
			_speed = 0.0
	if absf(want - _angle) < 0.0005 and absf(_speed) < 0.005:
		_angle = want
		_speed = 0.0
	needle.rotation.z = _angle


func _pounds_of(p: Node) -> int:
	var body = p.get("body")
	if body is CrewBody:
		return body.pounds
	var peer = p.get("peer_id")
	if peer == null or int(peer) == 0:
		return CrewBody.new(float(p.get("size")) if p.get("size") != null else 1.0).pounds
	if not _weights.has(int(peer)):
		_weights[int(peer)] = CrewBody.from_look(NetPlayers.look_for(self, int(peer))).pounds
	return _weights[int(peer)]


# The face: a mark at every ten pounds, longer at every fifty, a number at every
# hundred, the pin, and the needle on its hub.
func _face() -> void:
	var ink := Color(0.08, 0.08, 0.08)
	var m := ArtMesh.new()
	m.rod(AT + DIAL + Vector3(0, 0, 0.006), AT + DIAL, FACE, Color(0.93, 0.93, 0.88), 24, true)
	for i in ROUND / 10:
		var pounds := i * 10.0
		var hundred := i % 10 == 0
		var long := 0.03 if hundred else (0.022 if i % 5 == 0 else 0.012)
		var wide := 0.0022 if hundred else 0.0012
		var a := TAU * pounds / ROUND
		var along := Vector3(-sin(a), cos(a), 0)
		m.plate(mark(pounds, FACE - 0.008 - long / 2.0, 0.001), along.cross(Vector3.FORWARD) * wide, along * (long / 2.0), ink)
	m.rod(mark(ROUND - 4.0, 0.15), mark(ROUND - 4.0, 0.15, 0.012), 0.004, Color(0.3, 0.3, 0.32), 6, true)  # the pin
	m.commit(self, "Face", false, 0.6, 0.0)
	for i in ROUND / 100:
		var l := Greybox.label(self, mark(i * 100.0, 0.128, 0.0015), str(i * 100), 64, ink, 180.0)
		l.name = "Number%d" % (i * 100)
		l.pixel_size = 0.00042
		l.visibility_range_end = 8.0
		numbers.append(l)
	needle = Node3D.new()
	needle.name = "Needle"
	needle.position = AT + DIAL + Vector3(0, 0, -0.008)
	add_child(needle)
	var n := ArtMesh.new()
	var red := Color(0.7, 0.1, 0.1)
	n.plate(Vector3(0, 0.065, 0), Vector3(-0.004, 0, 0), Vector3(0, 0.105, 0), red)  # the pointer, tail and all
	n.rod(Vector3(0, 0, 0.004), Vector3(0, 0, -0.004), 0.014, Color(0.2, 0.2, 0.22), 10, true)  # the hub
	n.commit(needle, "Pointer", false, 0.5, 0.2)
