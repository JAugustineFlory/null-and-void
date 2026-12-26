class_name Sfx
## Sound effects and the sound buses. Levels call `Sfx.play(parent, "glass", pos)`
## from code that already runs on every machine (a sync.event handler), so everyone
## hears the same thing in the same place.
##
## Each kind is a recorded file in audio/sfx/ when there is one (<kind>.ogg or .wav,
## or variants <kind>_1, <kind>_2, ... picked at random each time), otherwise a sound
## made in code (SfxSynth, or SfxPunches for a fight's impacts). Drop a same-named
## file in audio/sfx/ to replace one.
##
## Buses: Master > Music, SFX, Ambience, Voice. Volumes are saved in user://audio.cfg.
## SFX > SFX Muffled: what's heard through a wall (play_heard), low-passed.

const MUSIC := &"Music"
const SFX := &"SFX"
const AMBIENCE := &"Ambience"
const VOICE := &"Voice"
const BUSES := [MUSIC, SFX, AMBIENCE, VOICE]
## Through a wall: low-passed and a little quieter, then on through SFX (its slider
## and the room's reverb).
const MUFFLED := &"SFX Muffled"
const MUFFLE_HZ := 600.0
const MUFFLE_DB := -4.0
const DIR := "res://audio/sfx/"
const SETTINGS := "user://audio.cfg"
## Most variants a kind can have (<kind>_1 .. <kind>_8).
const MAX_VARIANTS := 8

## How each kind plays: its bus, loudness and how far it carries (unit: metres at
## full volume; max: metres past which it isn't played at all, which keeps a floor
## full of buzzing tubes cheap). Anything not listed is a short effect on SFX.
const KINDS := {
	"glass": {"unit": 6.0},
	"clunk": {"unit": 6.0},
	"click": {"unit": 6.0},
	"clatter": {"unit": 6.0},
	"tap": {"unit": 6.0},
	"beep": {"unit": 2.0, "db": -8.0},
	"error": {"unit": 2.0, "db": -8.0},
	"key": {"unit": 1.5, "db": -10.0, "pitch": 0.12},
	"flicker": {"bus": AMBIENCE, "unit": 2.5, "db": -6.0, "pitch": 0.15},
	"door_motor": {"unit": 4.0, "db": -4.0},
	"step_concrete": {"unit": 3.0, "pitch": 0.06},
	"step_carpet": {"unit": 3.0, "pitch": 0.06},
	"step_wood": {"unit": 3.0, "pitch": 0.06},
	"step_metal": {"unit": 4.0, "pitch": 0.06},
	"step_vent": {"unit": 5.0, "pitch": 0.08},
	"land": {"unit": 4.0, "pitch": 0.05},
	"land_hard": {"unit": 6.0, "pitch": 0.05},
	"vault": {"unit": 3.0, "pitch": 0.08},
	"ledge_grab": {"unit": 3.0, "pitch": 0.08},
	"swing": {"unit": 2.0, "db": -6.0, "pitch": 0.1},
	"punch_hit": {"unit": 5.0, "pitch": 0.06},
	"punch_metal": {"unit": 5.0, "pitch": 0.06},
	"hurt": {"unit": 5.0, "pitch": 0.05},
	"block": {"unit": 4.0, "pitch": 0.08},
	"bag_hit": {"unit": 5.0, "pitch": 0.08},
	"guard": {"unit": 2.0, "db": -8.0, "pitch": 0.1},
	"body_fall": {"unit": 6.0, "pitch": 0.05},
	"pencil": {"unit": 1.0, "db": -6.0, "pitch": 0.08},
	# Things players use (SfxTouch): papers, the notebook, items, buttons, doors and fittings.
	"paper": {"unit": 1.5, "db": -6.0, "pitch": 0.08},
	"paper_down": {"unit": 1.5, "db": -8.0, "pitch": 0.08},
	"sticky": {"unit": 1.0, "db": -6.0, "pitch": 0.1},
	"notebook_open": {"unit": 1.0, "db": -6.0, "pitch": 0.05},
	"notebook_close": {"unit": 1.0, "db": -6.0, "pitch": 0.05},
	"item": {"unit": 1.5, "db": -2.0, "pitch": 0.08},
	"keys": {"unit": 2.0, "db": -6.0, "pitch": 0.06},
	"buckle": {"unit": 1.5, "db": -6.0, "pitch": 0.06},
	"seat": {"unit": 2.0, "db": -8.0, "pitch": 0.1},
	"button": {"unit": 1.5, "db": -4.0, "pitch": 0.06},
	"keypad": {"unit": 1.5, "db": -6.0, "pitch": 0.04},
	"mouse": {"unit": 1.0, "db": -8.0, "pitch": 0.06},
	"switch": {"unit": 3.0, "pitch": 0.05},
	"card": {"unit": 1.5, "db": -6.0},
	"crank": {"unit": 4.0, "pitch": 0.06},
	"lever": {"unit": 4.0, "pitch": 0.06},
	"lock": {"unit": 3.0, "pitch": 0.05},
	"handle": {"unit": 3.0, "pitch": 0.05},
	"push_bar": {"unit": 5.0, "pitch": 0.05},
	"locker": {"unit": 4.0, "pitch": 0.06},
	"cabinet": {"unit": 3.0, "pitch": 0.06},
	"car_door": {"unit": 6.0, "pitch": 0.04},
	"tape_tear": {"unit": 2.0, "db": -4.0, "pitch": 0.08},
	"rattle": {"unit": 3.0, "db": -5.0, "pitch": 0.1},
	# Vents: a grate's screws, a panel coming off, a hatch's hinge, a ceiling tile, crawling.
	"unscrew": {"unit": 1.5, "db": -6.0, "pitch": 0.08},
	"panel_off": {"unit": 4.0, "pitch": 0.06},
	"hinge": {"unit": 3.0, "db": -8.0, "pitch": 0.1},
	"door_creak": {"unit": 3.0, "pitch": 0.08},
	# The environment kit's own (SfxKit).
	"gear_jam": {"unit": 5.0}, "gear_free": {"unit": 5.0},
	"fuse_pull": {"unit": 2.0, "pitch": 0.05}, "fuse_fit": {"unit": 2.0, "pitch": 0.05}, "fuse_pop": {"unit": 4.0},
	"patch_plug": {"unit": 1.5, "pitch": 0.08}, "plug_in": {"unit": 2.0, "pitch": 0.05}, "power_button": {"unit": 1.5},
	"crt_on": {"unit": 2.5, "db": -4.0},
	"crate_lift": {"unit": 3.0, "pitch": 0.08}, "crate_down": {"unit": 4.0, "pitch": 0.08},
	"rope_tie": {"unit": 2.5}, "rope_untie": {"unit": 2.5}, "rope_creak": {"unit": 3.0, "pitch": 0.1},
	"climb_rung": {"unit": 3.0, "pitch": 0.1}, "effort": {"unit": 2.5, "pitch": 0.12}, "boot_scuff": {"unit": 2.0, "pitch": 0.1},
	"lift_stall": {"unit": 8.0}, "hatch_lid": {"unit": 5.0}, "landing_release": {"unit": 6.0},
	"grille_unscrew": {"unit": 3.0, "pitch": 0.05}, "grille_lift": {"unit": 4.0, "pitch": 0.06},
	"hatch_haul": {"unit": 4.0, "pitch": 0.08}, "duct_land": {"unit": 6.0, "pitch": 0.08},
	"chain_hoist": {"unit": 5.0, "pitch": 0.04},
	"supply_fan": {"unit": 4.0, "db": -6.0},
	"tube_strike": {"unit": 4.0, "db": -4.0, "pitch": 0.06}, "floor_tick": {"unit": 3.0, "pitch": 0.03},
	"stall_latch": {"unit": 2.0, "db": -6.0, "pitch": 0.08},
	"door_closer": {"unit": 2.5, "pitch": 0.05},
	"ceiling_tile": {"unit": 3.0, "db": -4.0, "pitch": 0.08},
	"duct_crawl": {"unit": 3.0, "pitch": 0.12},
	# A badge reader's answer.
	"reader_ok": {"unit": 2.0, "db": -8.0},
	"reader_no": {"unit": 2.0, "db": -8.0},
	# The elevator (SfxElevator): its bell, brake, cables and the ride.
	"lift_ding": {"unit": 4.0, "db": -6.0},
	"lift_thunk": {"unit": 4.0, "db": -2.0, "pitch": 0.05},
	"cable_creak": {"unit": 3.0, "db": -12.0, "pitch": 0.15},
	"lift_ride": {"unit": 3.0, "db": -8.0},
	# A fire extinguisher let off (Combat): a burst and a hiss.
	"extinguisher": {"unit": 6.0, "pitch": 0.05},
	# The monsters (SfxMonster, SfxCreatures): big things carry.
	"shredder_breath": {"unit": 5.0, "db": -4.0, "pitch": 0.08},
	"shredder_roar": {"unit": 12.0, "pitch": 0.06},
	"shredder_snarl": {"unit": 8.0, "pitch": 0.1},
	"heavy_step": {"unit": 8.0, "pitch": 0.1},
	"servo": {"unit": 5.0, "db": -6.0},
	"robot_step": {"unit": 7.0, "db": -2.0, "pitch": 0.08},
	"robot_boot": {"unit": 10.0},
	"robot_alert": {"unit": 10.0, "db": -2.0},
	"robot_down": {"unit": 8.0, "db": -2.0},
	"sparks": {"unit": 5.0, "pitch": 0.15},
	# Heard from about 30 m, through walls, growing as it nears (Watcher, floor 22).
	"watcher_step": {"unit": 3.0, "db": -6.0, "max": 30.0, "pitch": 0.1},
	"watcher_creak": {"unit": 3.0, "db": -4.0, "pitch": 0.08},
	"watcher_crack": {"unit": 4.0, "max": 30.0, "pitch": 0.06},
	"echo_hum": {"unit": 1.5, "db": -10.0, "max": 10.0},
	"echo_release": {"unit": 4.0, "db": -4.0},
	"fluorescent_buzz": {"bus": AMBIENCE, "unit": 1.2, "db": -18.0, "max": 10.0},
	"crt_whine": {"bus": AMBIENCE, "unit": 0.8, "db": -20.0, "max": 5.0},
	"server_hum": {"bus": AMBIENCE, "unit": 3.0, "db": -10.0, "max": 18.0},
	# Floor 14's plant (SfxPlant).
	"chiller": {"bus": AMBIENCE, "unit": 4.0, "db": -8.0, "max": 22.0},
	"ups_hum": {"bus": AMBIENCE, "unit": 1.5, "db": -12.0, "max": 8.0},
	"tape_robot": {"unit": 2.5, "db": -8.0, "max": 16.0, "pitch": 0.08},
	"tape_hiss": {"bus": AMBIENCE, "unit": 1.0, "db": -20.0, "max": 4.0},
	# Floor 18's machines (SfxArchive).
	"radio_station": {"unit": 2.0, "db": -6.0, "max": 20.0},
	"radio_off": {"unit": 2.0, "db": -6.0, "max": 12.0},
	"fiche_printer": {"unit": 2.5, "db": -4.0, "max": 20.0},
	"conveyor_motor": {"unit": 5.0, "db": -2.0, "max": 30.0},
	"gears": {"unit": 2.0, "db": -8.0, "max": 14.0},
}

static var _streams := {}
static var _settings_loaded := false
static var _warming := false


## Adds the buses if they aren't there yet, at their saved volumes. Safe to call often.
static func ensure_buses() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, &"Master")
	if AudioServer.get_bus_index(MUFFLED) == -1:
		AudioServer.add_bus()
		var m := AudioServer.bus_count - 1
		AudioServer.set_bus_name(m, MUFFLED)
		AudioServer.set_bus_send(m, SFX)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = MUFFLE_HZ
		AudioServer.add_bus_effect(m, lp)
		AudioServer.set_bus_volume_db(m, MUFFLE_DB)
	if not _settings_loaded:
		_settings_loaded = true
		var cfg := ConfigFile.new()
		if cfg.load(SETTINGS) == OK:
			for b in [&"Master"] + BUSES:
				if cfg.has_section_key("volume", b):
					_set_bus_linear(b, float(cfg.get_value("volume", b)))


## The bus a kind plays on (made if it's missing).
static func bus_for(kind: String) -> StringName:
	ensure_buses()
	return KINDS.get(kind, {}).get("bus", SFX)


## The sound for `kind`: a recorded file if audio/sfx/ has one, else made in code.
## Null if neither exists.
static func stream(kind: String) -> AudioStream:
	if not _streams.has(kind):
		_streams[kind] = _recorded(kind, DIR)
		if _streams[kind] == null:
			if SfxPunches.KINDS.has(kind):
				_streams[kind] = SfxPunches.takes(kind)
			elif SfxCreatures.KINDS.has(kind):
				_streams[kind] = SfxCreatures.make(kind)
			elif SfxDoor.KINDS.has(kind):
				_streams[kind] = SfxDoor.make(kind)
			elif SfxKit.KINDS.has(kind):
				_streams[kind] = SfxKit.make(kind)
			elif kind == "supply_fan":
				_streams[kind] = SfxFan.make(kind)
			elif SfxDread.KINDS.has(kind):
				_streams[kind] = SfxDread.make(kind)
			elif SfxPlant.KINDS.has(kind):
				_streams[kind] = SfxPlant.make(kind)
			elif SfxArchive.KINDS.has(kind):
				_streams[kind] = SfxArchive.make(kind)
			else:
				_streams[kind] = SfxSynth.make(kind)
	return _streams[kind]


## Makes the fight's sounds (SfxPunches) off the main thread, so the first punch of
## a session doesn't stall a frame while they're made (about 0.1 s each).
static func warm_fight() -> void:
	if _warming:
		return
	_warming = true
	WorkerThreadPool.add_task(Callable(Sfx, "_warm").bind(SfxPunches.KINDS.keys()))


static func _warm(kinds: Array) -> void:
	var made := {}
	for kind in kinds:
		made[kind] = SfxPunches.takes(kind)
	Callable(Sfx, "_warmed").call_deferred(made)


## Main thread: keep what was made, unless a recording or an earlier play beat it here.
static func _warmed(made: Dictionary) -> void:
	for kind in made:
		if not _streams.has(kind) and _recorded(kind, DIR) == null:
			_streams[kind] = made[kind]


## Tells footsteps what a floor (or anything walked on) is made of: "concrete",
## "carpet", "wood", "metal" or "vent". Without it, SfxSteps guesses from the name.
static func mark_surface(body: Node, surface: String) -> void:
	body.set_meta("surface", surface)


## Forgets loaded sounds, so a newly dropped-in file is picked up (tests, Foley swaps).
static func clear_cache() -> void:
	_streams.clear()


## Plays `kind` once at `pos` (in `parent`'s space). The player frees itself after.
static func play(parent: Node, kind: String, pos: Vector3, volume_db := 0.0) -> AudioStreamPlayer3D:
	if not parent.is_inside_tree():
		return null
	# What played where, for the tests (a played sound frees itself). The last few only.
	var played: Array = parent.get_meta("sounds_played", [])
	played.append({"kind": kind, "pos": pos})
	if played.size() > 32:
		played.pop_front()
	parent.set_meta("sounds_played", played)
	var p := _player_3d(kind, volume_db)
	p.name = "Sound_" + kind
	p.position = pos
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## play(), as this machine's player hears it: muffled (the MUFFLED bus) when a wall
## stands between them and it. `skip` is a body to look past (the one making it).
static func play_heard(parent: Node, kind: String, pos: Vector3, volume_db := 0.0, skip: CollisionObject3D = null) -> AudioStreamPlayer3D:
	var p := play(parent, kind, pos, volume_db)
	if p and walled(p.global_position + Vector3.UP, skip):  # its middle, not the floor under it
		ensure_buses()
		p.bus = MUFFLED
	return p


## Is there a wall between this machine's listener (its camera) and `at` (world)?
## Walls, shut doors and shutters are; players, NPCs and furniture standing in the
## room (a desk, a locker row that stops short of the ceiling) aren't. Hiding shut
## in a locker or a cabinet, everything outside is behind a wall.
static func walled(at: Vector3, skip: CollisionObject3D = null) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var cam := tree.root.get_viewport().get_camera_3d() if tree else null
	if cam == null or not cam.is_inside_tree():
		return false
	if shut_in(cam):
		return true
	var space := cam.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	if skip:
		ex.append(skip.get_rid())
	for i in 6:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, at, 0xFFFFFFFF, ex))
		if hit.is_empty():
			return false
		var c: Object = hit.collider
		if c is StaticBody3D and not (c as Node).is_in_group("player") and not (c as Node).is_in_group("npc") and _wall_like(space, hit):
			return true  # a wall, a shut door, a shutter
		ex.append(hit.rid)
	return false


## Hiding spots you're shut inside (HidingSpot.spot_kind); under a desk is open.
const SHUT_HIDES := ["locker", "cabinet"]


## Is the player this camera belongs to hiding shut in a locker or a cabinet?
static func shut_in(cam: Node) -> bool:
	var n := cam.get_parent()
	while n:
		if "seat" in n:
			var seat = n.get("seat")
			return is_instance_valid(seat) and seat.get("spot_kind") in SHUT_HIDES
		n = n.get_parent()
	return false


## A gap above furniture's top that sound goes over; a wall meets the ceiling.
const OVER_GAP := 0.15
## With no ceiling over it (outdoors), a box this tall is a wall.
const OPEN_WALL_H := 2.0


## Is what a ray hit a wall, or furniture in the room? Doors and shutters (they
## move) are walls; so is any solid that isn't a plain box. A box is furniture when
## the room's ceiling is clear of its top by more than OVER_GAP.
static func _wall_like(space: PhysicsDirectSpaceState3D, hit: Dictionary) -> bool:
	var body := hit.collider as CollisionObject3D
	if body is AnimatableBody3D:
		return true
	var owner_id := body.shape_find_owner(hit.shape)
	var box := body.shape_owner_get_shape(owner_id, 0) as BoxShape3D if body.shape_owner_get_shape_count(owner_id) > 0 else null
	if box == null:
		return true
	var xf := body.global_transform * body.shape_owner_get_transform(owner_id)
	var top := (xf * Vector3(0, box.size.y / 2, 0)).y
	var height := box.size.y * xf.basis.get_scale().y
	var above := Vector3(hit.position.x, top + 0.02, hit.position.z)
	var q := PhysicsRayQueryParameters3D.create(above, above + Vector3.UP * 3.0, 0xFFFFFFFF, [body.get_rid()])
	q.hit_from_inside = true  # a wall's top meets the ceiling slab's underside
	var lid := space.intersect_ray(q)
	if lid.is_empty():
		return height >= OPEN_WALL_H
	return lid.position.y - top <= OVER_GAP


## play(), `secs` from now, if `parent` is still there: something landing after it falls.
static func play_later(parent: Node, kind: String, pos: Vector3, secs: float, volume_db := 0.0) -> void:
	if not parent.is_inside_tree():
		return
	parent.get_tree().create_timer(secs, false).timeout.connect(func():
		if is_instance_valid(parent):
			play(parent, kind, pos, volume_db))


## Plays `kind` once with no position: menus, the terminal you're sitting at.
static func play_flat(parent: Node, kind: String, volume_db := 0.0) -> AudioStreamPlayer:
	if not parent.is_inside_tree():
		return null
	var p := AudioStreamPlayer.new()
	p.stream = stream(kind)
	p.bus = bus_for(kind)
	p.volume_db = KINDS.get(kind, {}).get("db", 0.0) + volume_db
	p.pitch_scale = _pitch(kind)
	p.name = "Sound_" + kind
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


## A looping sound (a buzzing tube, a monitor) at `pos` that plays until freed or
## stopped. Each loop starts at a different point so a row of them doesn't phase.
static func loop(parent: Node, kind: String, pos: Vector3, volume_db := 0.0) -> AudioStreamPlayer3D:
	var p := _player_3d(kind, volume_db)
	p.name = "Loop_" + kind
	p.position = pos
	p.autoplay = true
	parent.add_child(p)
	if p.is_inside_tree() and p.stream:
		p.play(randf() * p.stream.get_length())
	return p


## A bus's volume, 0 silent to 1 as mixed (Master goes to 2).
static func volume(bus: StringName) -> float:
	ensure_buses()
	var idx := AudioServer.get_bus_index(bus)
	return db_to_linear(AudioServer.get_bus_volume_db(idx)) if idx != -1 else 0.0


## Sets a bus's volume and saves it.
static func set_volume(bus: StringName, linear: float) -> void:
	ensure_buses()
	_set_bus_linear(bus, linear)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("volume", bus, linear)
	cfg.save(SETTINGS)


static func _set_bus_linear(bus: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))


static func _player_3d(kind: String, volume_db: float) -> AudioStreamPlayer3D:
	var info: Dictionary = KINDS.get(kind, {})
	var p := AudioStreamPlayer3D.new()
	p.stream = stream(kind)
	p.bus = bus_for(kind)
	p.unit_size = info.get("unit", 6.0)
	p.max_distance = info.get("max", 0.0)
	p.volume_db = info.get("db", 0.0) + volume_db
	p.pitch_scale = _pitch(kind)
	return p


## Small random pitch changes, so a repeated sound (keys, flickers) isn't a machine gun.
static func _pitch(kind: String) -> float:
	var spread: float = KINDS.get(kind, {}).get("pitch", 0.0)
	return 1.0 + randf_range(-spread, spread) if spread > 0.0 else 1.0


## The recorded file(s) for `kind` in `dir`, or null. Several variants come back as
## one AudioStreamRandomizer.
static func _recorded(kind: String, dir: String) -> AudioStream:
	var found: Array[AudioStream] = []
	var one := _load_file(dir + kind)
	if one:
		found.append(one)
	for i in range(1, MAX_VARIANTS + 1):
		var v := _load_file("%s%s_%d" % [dir, kind, i])
		if v == null:
			break
		found.append(v)
	if found.is_empty():
		return null
	if found.size() == 1:
		return found[0]
	var r := AudioStreamRandomizer.new()
	r.random_pitch = 1.0
	for s in found:
		r.add_stream(-1, s)
	return r


## `base`.ogg or `base`.wav: imported (res://), or loaded raw (anywhere else).
static func _load_file(base: String) -> AudioStream:
	for ext in [".ogg", ".wav"]:
		var path: String = base + ext
		if ResourceLoader.exists(path):
			return load(path)
		if not path.begins_with("res://") and FileAccess.file_exists(path):
			return AudioStreamOggVorbis.load_from_file(path) if ext == ".ogg" else AudioStreamWAV.load_from_file(path)
	return null
