class_name ThemeUtil
extends RefCounted
## Shared fonts and colors for the CRT look.

const GREEN := Color(0.45, 1.0, 0.55)
const AMBER := Color(1.0, 0.75, 0.3)
const RED := Color(1.0, 0.35, 0.3)
const DIM := Color(0.35, 0.6, 0.4)

static var _mono: SystemFont


static func mono() -> SystemFont:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Consolas", "Menlo", "Courier New", "monospace"])
	return _mono


static func label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


## The game's version (project.godot's application/config/version), as "v0.10-beta1",
## small in the bottom-right corner of whatever it's added to, so every
## screenshot and playtest note names its build.
static func version_tag() -> Label:
	var l := label("v%s" % ProjectSettings.get_setting("application/config/version", "?"), 14, Color(1, 1, 1, 0.55))
	l.name = "Version"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_right = -12
	l.offset_bottom = -8
	return l


## A tickbox you can see on any background: a light square outline, filled
## green with a tick when it's on. Godot's default box is a faint grey that
## vanishes on the lobby's dark backdrop, so a tickbox read as plain text.
static func tickbox(c: CheckBox) -> void:
	for state in [["unchecked", false, 1.0], ["checked", true, 1.0], ["unchecked_disabled", false, 0.45], ["checked_disabled", true, 0.45]]:
		c.add_theme_icon_override(state[0], _tick_icon(state[1], state[2]))


static var _tick_icons := {}


static func _tick_icon(on: bool, alpha: float) -> Texture2D:
	var key := "%s/%s" % [on, alpha]
	if _tick_icons.has(key):
		return _tick_icons[key]
	const N := 22
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0.55 * alpha))
	var edge := Color(0.9, 0.95, 0.9, alpha)
	for i in N:
		for t in 2:
			img.set_pixel(i, t, edge)
			img.set_pixel(i, N - 1 - t, edge)
			img.set_pixel(t, i, edge)
			img.set_pixel(N - 1 - t, i, edge)
	if on:
		img.fill_rect(Rect2i(4, 4, N - 8, N - 8), Color(GREEN, alpha))
		# A dark tick across the green: down to the bottom-left third, then up.
		var ink := Color(0.05, 0.12, 0.06, alpha)
		for x in range(6, 16):
			var y: float = 11.0 + (x - 6) * 0.9 if x < 9 else 13.7 - (x - 9) * 1.15
			for w in 2:
				img.set_pixel(x, clampi(roundi(y) + w, 0, N - 1), ink)
	var tex := ImageTexture.create_from_image(img)
	_tick_icons[key] = tex
	return tex
