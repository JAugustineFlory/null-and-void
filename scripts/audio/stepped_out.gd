class_name SteppedOut
extends Node
## The crew talking to themselves in a room whose night staff have "stepped out"
## (floors 14, 22 and 18: coat on the chair, coffee half full, lamp on). Walking
## into one sometimes gets one of your character's idle lines (VoiceLines.IDLE
## "stepped_out", two per crew member, approved 2026-12-14 22:16Z with these rules):
##   - only rooms a floor builder marks, with LevelBase.idle_spot("break_room", ...);
##   - at most one line per room, and only about one room in ONE_IN gets one;
##   - the first player to walk in speaks, one of their two lines at random, and a
##     character never says the same line twice in a run;
##   - it waits its turn behind other talk and is dropped if it would come late
##     (HUD.Turn.CAN_WAIT);
##   - never while a threat is close (within HEAR metres, the distance the Watcher's
##     footsteps carry) or while one is after someone anywhere on the floor.
##
## The host decides (its IdleSpot trigger fires there) and every machine plays it.
## Until a crew member records idle_stepped_out_<n>.wav it plays as a subtitle.

const KIND := "stepped_out"
const ONE_IN := 4
const HEAR := 30.0

## Shows the subtitle: anything with say(speaker, text, seconds, turn, start), like the HUD.
var hud: Node
## Set by the level for co-op; without it everything plays on this machine.
var sync: LevelSync
## The run this is for (Game.run_seed): which rooms get a line, and which line.
var run_seed := 0
## A peer's character (PlayableCrew slug, "" for none).
var slug_of: Callable
## The subtitle name for a peer (players type their own).
var name_of: Callable

## Rooms already walked into, and each character's lines already said, this run.
## Static so they last from floor to floor; on the host only.
static var _run := -1
static var _rooms := {}
static var _said := {}

var _voice: Voice


func _init() -> void:
	slug_of = func(_peer: int) -> String: return ""
	name_of = func(_peer: int) -> String: return "You"


func _ready() -> void:
	name = "SteppedOut"
	_voice = Voice.new()
	add_child(_voice)


## Host: `body` (a player) walked into stepped-out room `room` first.
func entered(room: String, body: Node) -> void:
	if sync and not sync.is_host():
		return
	var peer := 1
	if sync and sync.peer_of(body) != 0:
		peer = sync.peer_of(body)
	var slug := str(slug_of.call(peer))
	var level := sync.level if sync else get_parent()
	var near := body is Node3D and threat_near(level, (body as Node3D).global_position)
	var n := decide(room, slug, run_seed, near)
	if n < 0:
		return
	if sync and sync.is_online():
		sync.run_on(self, "play_line", [peer, slug, n])
	else:
		play_line(peer, slug, n)


## Every machine: `peer`'s character, `slug`, says their idle line `n`.
func play_line(peer: int, slug: String, n: int) -> void:
	var lines := VoiceLines.idle_lines(slug, KIND)
	if n < 0 or n >= lines.size():
		return
	var text: String = lines[n]["text"]
	if hud and hud.has_method("say"):
		hud.say(name_of.call(peer), text, -1.0, HUD.Turn.CAN_WAIT,
			func() -> float: return _voice.play_idle(slug, KIND, n) if _voice else 0.0)
	elif _voice:
		_voice.play_idle(slug, KIND, n)


## Which of `slug`'s lines plays for walking into `room` in run `seed`, or -1 for
## none. Spends the room either way: it only gets the one chance.
static func decide(room: String, slug: String, seed: int, threat: bool = false) -> int:
	if _run != seed:
		reset(seed)
	if _rooms.has(room):
		return -1
	_rooms[room] = true
	if threat or not picked(room, seed):
		return -1
	var said: Array = _said.get(slug, [])
	var left := []
	for i in VoiceLines.idle_lines(slug, KIND).size():
		if i not in said:
			left.append(i)
	if left.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%s" % [seed, room, slug])
	var n: int = left[rng.randi_range(0, left.size() - 1)]
	said.append(n)
	_said[slug] = said
	return n


## Whether `room` is one of the rooms that gets a line in run `seed`.
static func picked(room: String, seed: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [seed, room])
	return rng.randi_range(1, ONE_IN) == 1


## Start a run's record afresh (a new run, or a test).
static func reset(seed: int = -1) -> void:
	_run = seed
	_rooms = {}
	_said = {}


## Whether a threat on `level` is close enough to `at` to hear (HEAR), or after
## someone anywhere. The Watcher is only "after someone" while it moves, which on
## floor 22 is most of the time, so for it only its distance counts.
static func threat_near(level: Node, at: Vector3) -> bool:
	if level == null or not level.is_inside_tree():
		return false
	for npc in level.get_tree().get_nodes_in_group("npc"):
		if not level.is_ancestor_of(npc):
			continue
		var danger := MusicDirector.danger(npc)
		if danger == 0:
			continue
		if danger == 2 and not npc is Watcher:
			return true
		if npc is Node3D and (npc as Node3D).global_position.distance_to(at) < HEAR:
			return true
	return false
