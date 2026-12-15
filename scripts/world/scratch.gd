class_name Scratch
extends RefCounted
## Words gouged into paint by someone who hid here before the crew (Augustine
## 2026-12-14: easter eggs from the missing people, in the hiding spots). This is
## floor 22's hand, and B2 copies it (plan/approvals/hiding-spot-scratches.md, "Floor
## 22's hand"), so an observant crew knows it's the same person:
## - gouged with a badge's clip: pale, thin strokes, doubled a few millimetres apart;
## - capitals, slanting down to the right about 8 degrees (written crouched);
## - three short, hard underline strokes under the last word;
## - an exclamation mark's dot is a small gouged cross.
## Only drawn from within `seen_from` metres, so it's found from inside the spot, not
## read across a room.

## Paint-chip pale, cut through the wall's colour.
const PALE := Color(0.78, 0.79, 0.77)
const SLANT_DEG := -8.0
## The clip's two prongs: how far apart the doubled strokes are.
const PRONGS := 0.0025
const FONT_SIZE := 44
const PIXEL := 0.0006


## The words on `parent` at `pos` (the middle of the line), turned `facing_deg` (at 0
## it faces +Z, towards whoever reads it). Returns its root, named "Scratch".
static func make(parent: Node3D, pos: Vector3, facing_deg: float, text: String, seen_from := 1.2) -> Node3D:
	var root := Node3D.new()
	root.name = "Scratch"
	root.position = pos
	root.rotation_degrees.y = facing_deg
	parent.add_child(root)
	var line := Node3D.new()
	line.name = "Line"
	line.rotation_degrees.z = SLANT_DEG
	root.add_child(line)
	var shout := text.ends_with("!")
	var words := text.to_upper().trim_suffix("!") if shout else text.to_upper()
	if shout:
		words += "!"
	var font := NotebookArt.hand_font()
	for i in 2:  # one stroke per prong
		var l := Label3D.new()
		l.name = "Words" if i == 0 else "WordsProng"
		l.text = words
		l.font = font
		l.font_size = FONT_SIZE
		l.pixel_size = PIXEL
		l.modulate = PALE if i == 0 else PALE.darkened(0.12)
		l.outline_size = 0
		l.double_sided = false
		l.shaded = true
		l.position = Vector3(PRONGS * i, -PRONGS * i, 0.0004 * i)
		l.visibility_range_end = seen_from
		line.add_child(l)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL
	var tall := font.get_height(FONT_SIZE) * PIXEL
	var m := ArtMesh.new()
	# Three short, hard strokes under the last word.
	var last := words.rsplit(" ", true, 1)[-1]
	var last_wide := font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL
	for i in 3:
		var y := -tall * 0.42 - i * 0.007
		m.box(Vector3(wide / 2.0 - last_wide / 2.0 + (i - 1) * 0.004, y, 0.0006), Vector3(last_wide * 0.8, 0.0018, 0.0004), PALE)
	if shout:
		# The exclamation mark's dot, as a small gouged cross over the font's own dot.
		var dot := Vector3(wide / 2.0 - font.get_string_size("!", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * PIXEL / 2.0, -tall * 0.22, 0.0008)
		for turn in [45.0, -45.0]:
			m.oriented_box(dot, Vector3(0.012, 0.0018, 0.0004), PALE, Basis(Vector3.BACK, deg_to_rad(turn)))
	var marks := m.commit(line, "Strokes", false, 0.9)
	if marks:
		marks.visibility_range_end = seen_from
	return root
