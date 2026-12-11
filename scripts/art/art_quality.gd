class_name ArtQuality
extends RefCounted
## The graphics quality setting: Low, Medium or High. It is saved on this machine
## only (user://graphics.cfg) and never synced, because each player's computer is
## different. On a first run there is no file, so the setting is picked from the
## graphics card: built-in graphics get Medium, a separate graphics card gets High,
## and a software renderer gets Low.
##
## The setting changes two things:
## - The game window's own settings (anti-aliasing, render scale, shadow detail).
##   apply() sets these on the root viewport, at startup and whenever the setting
##   changes.
## - The polish on dressed floors (ArtMood.polish: ambient occlusion, bounce light,
##   reflections). tune() turns down what the setting says, and only on an
##   Environment that ArtMood polished.
##
##   ArtQuality.set_level("low", get_tree())   # saves it and applies it now
##   ArtQuality.current()                      # "low", "medium" or "high"

const SETTINGS := "user://graphics.cfg"
const LEVELS: Array[String] = ["low", "medium", "high"]

## What each level keeps. Filled in from the cost of each effect on floor G at 1080p
## (plan/spikes/floor-g-quality.md).
## - ssao, ssil, ssr, glow: which parts of ArtMood's polish stay on.
## - msaa: the 3D anti-aliasing (Viewport.MSAA_*).
## - scale: the 3D render scale; anything under 1 is sharpened back up with FSR.
## - shadows: the size of the shadow atlas for lamps (0 turns lamp shadows off).
## - soft: how soft a lamp's shadow edges are (RenderingServer.SHADOW_QUALITY_*).
const PRESETS := {
	"low": {"ssao": false, "ssil": false, "ssr": false, "glow": false, "msaa": Viewport.MSAA_DISABLED, "scale": 0.67, "shadows": 2048, "soft": RenderingServer.SHADOW_QUALITY_HARD},
	"medium": {"ssao": true, "ssil": false, "ssr": false, "glow": true, "msaa": Viewport.MSAA_DISABLED, "scale": 0.75, "shadows": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW},
	"high": {"ssao": true, "ssil": true, "ssr": true, "glow": true, "msaa": Viewport.MSAA_2X, "scale": 1.0, "shadows": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW},
}

static var _level := ""


## The level in use: the saved one, or on a first run the one the graphics card suggests.
static func current() -> String:
	if _level == "":
		var cfg := ConfigFile.new()
		var saved := ""
		if cfg.load(SETTINGS) == OK:
			saved = str(cfg.get_value("graphics", "quality", ""))
		_level = saved if LEVELS.has(saved) else suggested()
	return _level


## Forgets the level in use, so the next current() reads the saved one again (tests).
static func forget() -> void:
	_level = ""


static func preset() -> Dictionary:
	return PRESETS[current()]


## Picks a level from the graphics card: High on a separate graphics card, Medium on
## built-in graphics (and anything unknown), Low on a software renderer. With no
## window (tests, a dedicated server) nothing is drawn, so High keeps everything on.
static func suggested() -> String:
	if DisplayServer.get_name() == "headless":
		return "high"
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			return "high"
		RenderingDevice.DEVICE_TYPE_CPU:
			return "low"
	return "medium"


## Sets the level, saves it on this machine, and applies it to the running game.
static func set_level(level: String, tree: SceneTree = null) -> void:
	if not LEVELS.has(level):
		return
	_level = level
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("graphics", "quality", level)
	cfg.save(SETTINGS)
	if tree:
		apply(tree)


## Applies the level: the window's settings, and every polished Environment in the game.
static func apply(tree: SceneTree) -> void:
	var p := preset()
	var vp := tree.root
	vp.msaa_3d = p.msaa
	vp.scaling_3d_scale = p.scale
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if p.scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.positional_shadow_atlas_size = p.shadows
	RenderingServer.positional_soft_shadow_filter_set_quality(p.soft)
	for we in tree.root.find_children("*", "WorldEnvironment", true, false):
		tune((we as WorldEnvironment).environment)


## Turns down a polished Environment's effects to what the level keeps. An
## Environment ArtMood didn't polish is left alone.
static func tune(env: Environment) -> void:
	if env == null or not env.get_meta("polished", false):
		return
	var p := preset()
	env.ssao_enabled = p.ssao
	env.ssil_enabled = p.ssil
	env.ssr_enabled = p.ssr
	env.glow_enabled = p.glow
