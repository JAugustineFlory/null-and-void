class_name Level2Alarm
extends Node3D
## X7, the incubator alarm (plan/floor-22/layout-plan.md): the first of Secure Lab C's
## two incubators has its alarm switched off. Switch it on and it beeps, its readout
## flashing red, and the Watcher hears it and goes to Lab C, away from whoever is at a
## terminal. After ALARM_S seconds WARDEN checks it, finds a false alarm and silences
## it (Augustine's call 2b, 2026-12-24), so a crew that wants the lure again switches
## it on again. The host decides and times it; every machine plays it out.

## The incubator: Level2Wing.EQUIPMENT's first in Lab C, facing north (ArtProps 0).
const INCUBATOR := Vector3(-39.0, 0, 9.515)
## The switch, on the incubator's front beside its readout, over its door.
const SWITCH := Vector3(-38.75, 1.70, 9.128)
const SWITCH_SIZE := Vector3(0.08, 0.06, 0.03)
## The readout's red light, just off the readout's face.
const LIGHT := Vector3(-39.0, 1.68, 9.135)
## The prompts (W29, W30: approved by Augustine 2026-12-24 17:55Z,
## plan/approvals/floor-22-set-pieces-words-draft.md).
const SWITCH_ON := "Switch the incubator's alarm on"
const SWITCH_OFF := "Switch the incubator's alarm off"
## WARDEN's notice on the floor's terminals as it silences the alarm (W33, approved by
## Augustine 2026-12-24 17:57Z). Switched off by hand, it says nothing.
const WARDEN_LINE := "WARDEN: LAB C INCUBATOR ALARM CHECKED. FALSE ALARM. SILENCED."
## How long it sounds before WARDEN silences it, in seconds (Augustine's "x"; 30 s
## approved 2026-12-24 17:57Z).
const ALARM_S := 30.0
## A beep this often while it sounds, each one heard as a loud noise: loud enough to
## carry across the whole floor (Watcher.HEAR_RANGE units).
const BEEP_S := 1.0
const LOUDNESS := 4.5

var switch: Interactable
var light: MeshInstance3D
var on := false
## Host: seconds it has sounded, and to the next beep.
var _sounded := 0.0
var _to_beep := 0.0
## Every machine: the light's own blink.
var _blink := 0.0


static func fit(level: Node3D) -> Level2Alarm:
	var a := Level2Alarm.new()
	a.name = "IncubatorAlarm"
	level.add_child(a)
	a.switch = Interactable.create(a, SWITCH, SWITCH_SIZE, SWITCH_ON, Color(0.18, 0.18, 0.2))
	a.switch.name = "AlarmSwitch"
	a.switch.kind = "switch"
	a.switch.used.connect(a._on_used)
	a.light = Greybox.panel(a, LIGHT, Vector3(0.08, 0.03, 0.004), Color(1, 0.12, 0.1), 4.0)
	a.light.name = "AlarmLight"
	a.light.visible = false
	return a


func _sync() -> LevelSync:
	return LevelSync.of(self)


## Host: someone pressed the switch.
func _on_used(_player: Node) -> void:
	var sync := _sync()
	if sync and sync.is_host():
		sync.run_on(self, "_sound", [not on, false])


## Every machine: the alarm sounds (or stops; `by_warden` when WARDEN silenced it).
func _sound(sound: bool, by_warden: bool) -> void:
	on = sound
	switch.prompt = SWITCH_OFF if on else SWITCH_ON
	light.visible = on
	_sounded = 0.0
	_to_beep = 0.0
	_blink = 0.0
	if by_warden and WARDEN_LINE != "":
		var level := get_parent()
		if level.has_method("_broadcast"):
			level._broadcast(["[color=#e0b050]%s[/color]" % WARDEN_LINE])


func _physics_process(delta: float) -> void:
	if not on:
		return
	_blink += delta
	light.visible = fmod(_blink, 0.5) < 0.3
	_to_beep -= delta
	var beep := _to_beep <= 0.0
	if beep:
		_to_beep = BEEP_S
		Sfx.play(self, "beep", SWITCH, 6.0)
	var sync := _sync()
	if not sync or not sync.is_host():
		return
	_sounded += delta
	if beep:
		var w = get_parent().get("watcher")
		if w:
			w.hear(global_transform * SWITCH, LOUDNESS)
	if _sounded >= ALARM_S:
		sync.run_on(self, "_sound", [false, true])
