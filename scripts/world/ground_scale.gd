class_name GroundScale
extends Node3D
## Receiving's platform scale (floor G), which works: step onto its deck and the
## needle swings round to what you weigh, in pounds (CrewBody.pounds: every
## character's own, from their height, body type and build). Everybody on the
## deck adds up, and so does anybody on their shoulders. A landing reads double
## for a moment, as on any spring scale, so a crew that jumps and comes down
## together can kick the needle to the pin (Augustine 2026-12-15,
## plan/approvals/floor-g-eggs-draft.md: the secret "Off the Scale", and a line
## from the crew whose work runs on weight limits the first time they weigh in).
##
## The deck, the column and the dial's housing are dressing (DressGroundBack).
## `fit` adds the dial's face, its numbers and the needle, which moves. The host
## weighs and every machine's needle follows it.

## The middle of the deck, on the floor, and the deck itself: its top is DECK.y up,
## low enough for the smallest of the crew to walk straight onto, and big enough
## for four of them to stand on clear of the column (a pallet scale).
const AT := Vector3(GroundFloor.RECEIVING.position.x + 3.3, 0.0, GroundFloor.RECEIVING.end.y - 1.55)
const DECK := Vector3(1.0, 0.06, 1.2)
## The middle of the dial's face from AT, on a column at the deck's south end,
## read from the north (from the deck). The housing behind it is HOUSING across.
const DIAL := Vector3(0, 1.4, DECK.z / 2.0 - 0.096)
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
## A landing: somebody who was DROP or more higher within the last AIR seconds
## comes down onto the deck (or onto shoulders on it), and reads double for
## LANDING seconds. Stepping up onto the deck is not one.
const DROP := 0.25
const AIR := 0.5
const LANDING := 0.4
## How near the deck somebody's height is watched for a landing.
const WATCHED := 3.0
## The needle against the pin: everybody on the deck when it gets there earns this.
const PINNED := "secret:off_the_scale"
## The crew's line here (VoiceLines: each crew member's `props`), said the first
## time in a run that character has stood on the deck alone for ALONE seconds
## (the needle's settled by then). Most of the crew say nothing.
const PROP := "scale"
const ALONE := 1.5

## What the needle points at: pounds, the same on every machine.
var reading := 0
var needle: Node3D
var numbers: Array[Label3D] = []
var _angle := 0.0
var _speed := 0.0
var _weights := {}
## Crew (PlayableCrew slugs) who've said their line here this run, on every machine,
## and each time one was said ([peer, crew, words]).
var weighed := {}
var said: Array = []
## Words of this scale's own, by crew, in place of VoiceLines' (the tests' way to
## hear a line whoever has one).
var lines := {}
# Host: the clock landings are timed by, what stands on the deck and what it comes
# to, the last heights of everybody near, the landings still being read
# ([until, pounds]), and who has been alone on the deck for how long.
var _clock := 0.0
var _on := {}
var _stood := 0
var _heights := {}
var _landings: Array = []
var _alone := 0
var _alone_for := 0.0
var _voice: Voice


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


## Host: what stands on the deck right now, in pounds (a landing's extra is not in it).
func weigh() -> int:
	var total := 0
	for p in standing():
		total += _pounds_of(p)
	return total


## Host: everybody stood on the deck, and anybody on their shoulders.
func standing() -> Array:
	var on: Array = []
	for p in _near():
		var feet: Vector3 = to_local(p.global_position) - AT
		if absf(feet.x) <= DECK.x / 2.0 and absf(feet.z) <= DECK.z / 2.0 and feet.y >= DECK.y - ON_DECK:
			on.append([feet, p])
	on.sort_custom(func(a, b): return a[0].y < b[0].y)
	var out: Array = []
	var counted: Array[Vector3] = []
	for entry in on:
		var feet: Vector3 = entry[0]
		# Stood on the deck, or on the shoulders of somebody who's counted.
		var held := absf(feet.y - DECK.y) <= ON_DECK or counted.any(func(under: Vector3):
			var up := feet.y - under.y
			return up >= SHOULDERS.x and up <= SHOULDERS.y and Vector2(feet.x - under.x, feet.z - under.z).length() <= 0.4)
		if held:
			counted.append(feet)
			out.append(entry[1])
	return out


# The players of this world.
func _near() -> Array:
	return get_tree().get_nodes_in_group("player").filter(func(p): return p is Node3D and p.get_viewport() == get_viewport())


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_clock += delta
	var on := standing()
	var stood := 0
	var ids := {}
	var landed := false
	for p in on:
		var id: int = p.get_instance_id()
		var pounds := _pounds_of(p)
		stood += pounds
		ids[id] = true
		if not _on.has(id) and _fell(p):
			_landings.append([_clock + LANDING, pounds])
			landed = true
	_on = ids
	_watch()
	_landings = _landings.filter(func(l): return l[0] > _clock)
	var now := stood
	for l in _landings:
		now += l[1]
	# The deck is heard when what stands on it changes or somebody lands, not
	# when a landing's extra dies away.
	var heard := landed or stood != _stood
	_stood = stood
	if now != reading:
		var pinned := now >= PIN and reading < PIN
		var sync := LevelSync.of(self)
		if sync and sync.level and sync.level.is_ancestor_of(self):
			sync.run_on(self, &"_read", [now, heard])
			if pinned:
				sync.unlock_for(on.map(func(p): return sync.level.players.id_of(p) if sync.level.get("players") else 0).filter(func(peer): return peer != 0), PINNED)
		else:
			_read(now, heard)
	_alone_on(on, delta)


# Host: the heights of everybody near the deck, for the last AIR seconds.
func _watch() -> void:
	var keep := maxi(1, int(round(AIR * Engine.physics_ticks_per_second)))
	var seen := {}
	for p in _near():
		var feet: Vector3 = to_local(p.global_position) - AT
		if Vector2(feet.x, feet.z).length() > WATCHED:
			continue
		var id: int = p.get_instance_id()
		var was: Array = _heights.get(id, [])
		was.append(feet.y)
		if was.size() > keep:
			was.pop_front()
		seen[id] = was
	_heights = seen


# Host: `p` has just come down DROP or more.
func _fell(p: Node3D) -> bool:
	var was: Array = _heights.get(p.get_instance_id(), [])
	return not was.is_empty() and float(was.max()) - (to_local(p.global_position) - AT).y >= DROP


# Host: one of the crew alone on the deck, long enough for the needle to settle,
# says their line (if they have one, and haven't said it this run).
func _alone_on(on: Array, delta: float) -> void:
	var who: int = on[0].get_instance_id() if on.size() == 1 and _landings.is_empty() else 0
	if who != _alone:
		_alone = who
		_alone_for = 0.0
	if who == 0:
		return
	var before := _alone_for
	_alone_for += delta
	if before >= ALONE or _alone_for < ALONE:
		return
	var sync := LevelSync.of(self)
	if sync == null or sync.level == null or not sync.level.is_ancestor_of(self):
		return
	var peer: int = sync.level.players.id_of(on[0]) if sync.level.get("players") else 0
	var crew := str(on[0].get("crew")) if on[0].get("crew") != null else ""
	if crew == "" and sync.level.has_method("_crew_slug"):
		crew = sync.level._crew_slug(peer)
	if crew != "" and not weighed.has(crew) and line_for(crew) != "":
		sync.run_on(self, &"_say", [peer, crew])


## What `crew` says the first time they weigh in ("" for most of them).
func line_for(crew: String) -> String:
	return str(lines.get(crew, VoiceLines.prop_line(crew, PROP).get("text", "")))


# Every machine: `peer`, playing `crew`, has read their weight off the dial.
func _say(peer: int, crew: String) -> void:
	weighed[crew] = true
	var level := KitPiece.level_of(self)
	var hud = level.get("hud") if level else null
	var text := line_for(crew)
	said.append([peer, crew, text])
	if text == "" or hud == null or not hud.has_method("say"):
		return
	var net := get_node_or_null("/root/Net")
	var speaker := str(net.display_name(peer)) if net and net.has_method("display_name") else "You"
	# Its subtitle waits for a quiet moment; the take, once recorded, starts with it.
	hud.say(speaker, text, -1.0, HUD.Turn.CAN_WAIT, func() -> float: return _play_take(crew))


func _play_take(crew: String) -> float:
	if not is_inside_tree():
		return 0.0
	if _voice == null:
		_voice = Voice.new()
		_voice.name = "Voice"
		add_child(_voice)
	return _voice.play_prop(crew, PROP)


## What the way out needs of the way in (GroundCarry): who has said their line.
func carried() -> Dictionary:
	return {"weighed": weighed.keys()}


## Starts as `was` (carried()) says.
func start_as(was: Dictionary) -> void:
	weighed.clear()
	for crew in was.get("weighed", []):
		weighed[str(crew)] = true


# Every machine: the dial reads `pounds` now. `heard`: the deck took a load or
# gave one up.
func _read(pounds: int, heard := true) -> void:
	reading = pounds
	var parent := get_parent()
	if heard and parent is Node3D and is_inside_tree():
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
