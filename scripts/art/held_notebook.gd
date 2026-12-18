class_name HeldNotebook
extends Node3D
## The notebook (A5, spiral-bound) held open in the player's hands, in first person: the
## NotebookView pages are drawn into a SubViewport and shown on the open spread,
## low in the view so the room stays visible above it. Mouse clicks on the pages
## reach the buttons on them (tabs, "+ note", next page). Visual only: what's on
## the pages and when it opens belong to the notebook's own script.
##
##   var held := HeldNotebook.attach(player.camera, CharacterLooks.crew(0))
##   held.set_content(pages)          # a NotebookPages, or any Control holding a NotebookView
##   held.open_book()                 # pulls it out and opens it; close_book() puts it away
##   held.write_in(item)              # after adding a line to a page: it's written in
##   held.follow(player)              # your free hand carries notes in (player.file_into_notebook)
##
## The view is not dimmed and nothing else on screen is covered. Mouse mode must be
## visible while it's open, so the player can click the pages.

signal opened
signal closed

const BOOK_WIDTH := 0.32  # the open spread, metres (an A5 notebook, so it fits in your hands)
const WIDTH_FRACTION := 0.62  # of the screen's width, for the book without its tabs
const MAX_HEIGHT_FRACTION := 0.62  # never more of the screen's height than this
const TILT := 14.0  # top of the book leans away, like holding it to read
const SPREAD_ANGLE := 7.0  # each half tilts up from the spine
const CLOSED_ANGLE := 176.0
## The hands hold the book low on its outer edges, this far up from its foot
## and this far in from its sides, turned out this far (degrees) so the thumbs
## run up the outer margins and the fingers spread behind the covers. Each
## thumb's middle is this far in from the book's side, up from its foot and
## out from the page (resting on it): clear of the writing (and under the
## tabs), whatever size your hands are.
const HAND_UP := 0.005
const HAND_IN := 0.028
const HAND_TURN := -30.0
const THUMB_IN := 0.005
const THUMB_UP := 0.035
const THUMB_OUT := 0.007
const STICKER := Color(0.86, 0.8, 0.62)  # manila archive label, before a color is picked
const DISK := Color(0.12, 0.12, 0.14)  # a black disk
## Each index sticker: its band's printed words, the hand-written line, the band's color.
const STICKER_TEXT := {
	"archive_label": ["RECORDS  •  FL 18", "Box 18-0417", Color(0.55, 0.14, 0.12)],
	"records_tab": ["RECORDS  •  B2", "Filed: I. Oyelaran", Color(0.18, 0.32, 0.55)],
}

var viewport: SubViewport
var view: NotebookView  # the embedded book, found in the content
var book_root: Node3D  # the whole notebook; move this for poses
var left_half: Node3D
var right_half: Node3D
var halves: Array[MeshInstance3D] = []  # the two page quads, for clicking

var _camera: Camera3D
var _open := false
var _open_t := 0.0  # 0 put away, 1 open in hand
var _tween: Tween
var _wiggle := 0.0
var _reach: Node3D  # the free hand that carries sticky notes in
var cover_color := NotebookView.COVER  # the player's notebook skin, on the board and the drawn book
var cover_art := ""  # printed cover art (NotebookView.cover_art), from the notebook skin's item
var _player: Node  # whose filing to follow
var _dip := 0.0  # the book lowers out of the way while a note comes in
## Where it's held from where it's read (reading_transform), in the camera's
## space: a terminal holds it lower, below the screen (TerminalNotebook).
var hold_offset := Vector3.ZERO


static func attach(camera: Camera3D, look: Dictionary = {}) -> HeldNotebook:
	var h := HeldNotebook.new()
	h.name = "HeldNotebook"
	h._camera = camera
	h._make(look)
	camera.add_child(h)
	return h


## Puts a Control on the pages: a NotebookPages, or a NotebookView of your own.
## Any NotebookView inside it is switched to embedded (not dimmed, not scaled).
func set_content(content: Control) -> void:
	viewport.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for nb in [content] + content.find_children("*", "NotebookView", true, false):
		if nb is NotebookView:
			nb.embedded = true
			nb.cover = cover_color
			nb.cover_art = cover_art
			view = nb


func is_open() -> bool:
	return _open


## Pulls the notebook out of the pocket and opens it in front of you.
func open_book() -> Tween:
	_open = true
	Sfx.play_flat(self, "notebook_open")
	visible = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if view:
		view.visible = true
	return _animate_and_signal(1.0, 0.45, Tween.EASE_OUT, opened)


## Closes it and puts it back in the pocket.
func close_book() -> Tween:
	_open = false
	Sfx.play_flat(self, "notebook_close")
	return _animate_and_signal(0.0, 0.3, Tween.EASE_IN, closed)


## Writes `item` onto its page with the pen, and the hands move with it.
func write_in(item: Control, duration: float = 0.8) -> Tween:
	_wiggle = duration
	if view:
		return view.write_in(item, duration)
	var t := create_tween()
	t.tween_interval(duration)
	return t


## Follow the player's sticky-note filing (player.file_into_notebook, read through
## filing_note() and filing_progress()): while a
## note travels onto the page, your free hand carries it there and the book dips
## out of its way, then the hand goes back to the book.
func follow(player: Node) -> void:
	_player = player


## The note being filed right now, and how far along it is (0..1), or null.
func _filing() -> Array:
	if _player == null or not is_instance_valid(_player):
		return []
	if not _player.has_method("filing_note"):
		return []
	var note = _player.call("filing_note")
	if not (note is Node3D) or not is_instance_valid(note):
		return []
	return [note, float(_player.call("filing_progress"))]


## A point on the page image (viewport pixels) in the world, on whichever half shows it.
func page_to_world(px: Vector2) -> Vector3:
	var full := Vector2(NotebookView.EMBED_SIZE)
	var uv := px / full
	for quad in halves:
		var mat := quad.material_override as ShaderMaterial
		var off: Vector2 = mat.get_shader_parameter("uv_offset")
		var sc: Vector2 = mat.get_shader_parameter("uv_scale")
		var local_uv := (uv - off) / sc
		if local_uv.x < 0.0 or local_uv.x > 1.0:
			continue
		var qs: Vector2 = (quad.mesh as QuadMesh).size
		return quad.global_transform * Vector3((local_uv.x - 0.5) * qs.x, (0.5 - local_uv.y) * qs.y, 0.0)
	return halves[1].global_position


## Where a point in the world lies on the page image (viewport pixels), on
## whichever half is on its side of the spine: page_to_world the other way.
func world_to_page(at: Vector3) -> Vector2:
	var full := Vector2(NotebookView.EMBED_SIZE)
	var quad := halves[0] if left_half.to_local(at).x < 0.0 else halves[1]
	var local := quad.global_transform.affine_inverse() * at
	var qs: Vector2 = (quad.mesh as QuadMesh).size
	var mat := quad.material_override as ShaderMaterial
	var off: Vector2 = mat.get_shader_parameter("uv_offset")
	var sc: Vector2 = mat.get_shader_parameter("uv_scale")
	return (Vector2(local.x / qs.x + 0.5, 0.5 - local.y / qs.y) * sc + off) * full


## The free hand on the note being filed, the book lowered while it's on its way.
func _carry_note(delta: float) -> void:
	var f := _filing()
	var right := right_half.get_node("RightHand")
	if f.is_empty():
		if _reach.visible:
			_reach.visible = false
			right.visible = true
			_dip = 0.0
		return
	var note: Node3D = f[0]
	var t: float = f[1]
	right.visible = false
	_reach.visible = true
	_dip = move_toward(_dip, sin(PI * clampf(t, 0.0, 1.0)), delta * 6.0)
	# Pinching the note's bottom edge, palm behind it.
	var at := note.global_transform.orthonormalized()
	_reach.global_transform = Transform3D(at.basis, at.origin - at.basis.y * 0.03)


## Where the open book sits in front of the camera, for the camera's field of view
## and the screen's shape: the book (not its tabs) spans WIDTH_FRACTION of the
## width, centred, with its foot just above the bottom edge.
func reading_transform() -> Transform3D:
	var tan_v := tan(deg_to_rad((_camera.fov if _camera else 75.0) / 2.0))
	var rect := get_viewport().get_visible_rect() if is_inside_tree() else Rect2(0, 0, 16, 9)
	var tan_h := tan_v * rect.size.x / maxf(rect.size.y, 1.0)
	var basis := Basis.from_euler(Vector3(deg_to_rad(-TILT), 0, 0))
	var half_w := BOOK_WIDTH / 2.0
	var half_h := _px_to_m(NotebookView.BOOK_SIZE.y) / 2.0
	var d := half_w / (tan_h * WIDTH_FRACTION)
	var y := 0.0
	# Solve on the book's corners as the camera sees them (the tilt brings the foot closer).
	for i in 4:
		var low := basis * Vector3(-half_w, -half_h, 0)
		var high := basis * Vector3(-half_w, half_h, 0)
		var wide := absf(low.x) / (d - low.z)  # the foot is the widest edge on screen
		d *= wide / (tan_h * WIDTH_FRACTION)
		var tall := (high.y / (d - high.z) - low.y / (d - low.z)) / (2.0 * tan_v)
		if tall > MAX_HEIGHT_FRACTION:
			d *= tall / MAX_HEIGHT_FRACTION
		# Foot just above the bottom of the screen.
		y = -0.88 * tan_v * (d - low.z) - low.y
	return Transform3D(basis, Vector3(0, y, -d))  # the origin is the spine, the middle of the book


## The size of the whole page image (book and tabs) in metres.
func page_size() -> Vector2:
	var vs := Vector2(NotebookView.EMBED_SIZE)
	return Vector2(_px_to_m(vs.x), _px_to_m(vs.y))


func _px_to_m(px: float) -> float:
	return px * BOOK_WIDTH / NotebookView.BOOK_SIZE.x


func _make(look_in: Dictionary) -> void:
	viewport = SubViewport.new()
	viewport.name = "Pages"
	viewport.size = NotebookView.EMBED_SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	viewport.gui_embed_subwindows = true
	add_child(viewport)
	visible = false

	book_root = Node3D.new()
	book_root.name = "Book"
	add_child(book_root)
	var spine_px := NotebookView.EMBED_MARGIN.x + NotebookView.BOOK_SIZE.x / 2.0
	var full := Vector2(NotebookView.EMBED_SIZE)
	var size := page_size()
	var spine_x := _px_to_m(spine_px)
	if CharacterLooks.tool_color(look_in, "notebook") is Color:
		cover_color = CharacterLooks.tool_color(look_in, "notebook")
	var cover_item := CharacterLooks.tool_item(look_in, "notebook")
	cover_art = cover_item if cover_item in NotebookView.COVER_ARTS else ""
	var cover := ArtPalette.flat(cover_color, 0.7)
	var edges := ArtPalette.flat(NotebookArt.PAPER.darkened(0.08), 0.9)
	var book_h := _px_to_m(NotebookView.BOOK_SIZE.y)
	var book_mid_y := size.y / 2.0 - _px_to_m(NotebookView.EMBED_MARGIN.y + NotebookView.BOOK_SIZE.y / 2.0)
	for side in [-1, 1]:
		var half := Node3D.new()
		half.name = "Left" if side < 0 else "Right"
		book_root.add_child(half)
		var w := spine_x if side < 0 else size.x - spine_x
		var px0 := 0.0 if side < 0 else spine_px
		var px1 := spine_px if side < 0 else full.x
		var quad := MeshInstance3D.new()
		quad.name = "Page"
		var qm := QuadMesh.new()
		qm.size = Vector2(w, size.y)
		quad.mesh = qm
		quad.position = Vector3(side * w / 2.0, 0, 0.0035)
		quad.material_override = _page_material(Vector2(px0 / full.x, 0), Vector2((px1 - px0) / full.x, 1))
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		half.add_child(quad)
		halves.append(quad)
		# The cover board and the paper's edge under the drawn page.
		var bw := _px_to_m(NotebookView.BOOK_SIZE.x / 2.0)
		_box(half, Vector3(bw, book_h, 0.003), Vector3(side * bw / 2.0, book_mid_y, 0.0), cover)
		_box(half, Vector3(bw - 0.004, book_h - 0.006, 0.003), Vector3(side * (bw / 2.0 - 0.001), book_mid_y, 0.0018), edges)
		if side < 0:
			left_half = half
		else:
			right_half = half
	_addons(look_in, book_mid_y, book_h)
	_hands(look_in, size, book_mid_y, book_h)
	_reach = HeldNotebook.make_hand(self, 1.0, look_in)
	_reach.name = "ReachHand"
	_reach.top_level = true
	_reach.visible = false
	_pose(0.0)


func _page_material(offset: Vector2, scale: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _page_shader()
	m.set_shader_parameter("page", viewport.get_texture())
	m.set_shader_parameter("uv_offset", offset)
	m.set_shader_parameter("uv_scale", scale)
	return m


static var _shader: Shader


static func _page_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D page : source_color, filter_linear;
uniform vec2 uv_offset = vec2(0.0);
uniform vec2 uv_scale = vec2(1.0);
uniform float brightness = 0.93;
void fragment() {
	vec2 uv = UV * uv_scale + uv_offset;
	vec2 f = fwidth(uv) * 0.4;  // a few taps: the page is drawn smaller than its pixels, with no mipmaps
	vec4 c = (texture(page, uv) * 2.0 + texture(page, uv + f) + texture(page, uv - f)
		+ texture(page, uv + vec2(f.x, -f.y)) + texture(page, uv + vec2(-f.x, f.y))) / 6.0;
	ALBEDO = c.rgb * brightness;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
"""
	return _shader


## The cover add-ons a player picked (CharacterLooks.TOOL_SLOTS "sticker" and
## "clip"), tucked behind the covers so they peek over the open book's top edge:
## the archive label as an index tab on the front cover, and a 3.5" disk held to
## the back cover by a binder clip. The front cover folds round behind the back one
## when the book closes, so nothing stands out in front of the pages.
## Covers' frames: the spine is x = 0, the outer edges x = -bw (front) and +bw (back),
## and the covers' outsides face -z.
func _addons(look_in: Dictionary, mid_y: float, book_h: float) -> void:
	var bw := _px_to_m(NotebookView.BOOK_SIZE.x / 2.0)
	var top := mid_y + book_h / 2.0
	var outside := -0.0015  # the cover boards' outer face
	var sticker := CharacterLooks.tool_item(look_in, "sticker")
	if STICKER_TEXT.has(sticker):
		# An index label: a card, a colored band with what it files, and a hand-written line.
		# The archive box label (floor 18), or Ines's records tab (B2's night shift).
		var words: Array = STICKER_TEXT[sticker]
		var card: Color = CharacterLooks.tool_color(look_in, "sticker") if CharacterLooks.tool_color(look_in, "sticker") is Color else STICKER
		var tab := Node3D.new()
		tab.name = "Sticker"
		tab.position = Vector3(-0.036, top + 0.004, outside - 0.00017)
		left_half.add_child(tab)
		_piece(tab, Vector3(0.044, 0.03, 0.0003), Vector3.ZERO, ArtPalette.flat(card, 0.9))
		_piece(tab, Vector3(0.044, 0.0055, 0.0001), Vector3(0, 0.0105, 0.0002), ArtPalette.flat(words[2], 0.8))
		_piece(tab, Vector3(0.036, 0.0005, 0.0001), Vector3(0, 0.0012, 0.0002), ArtPalette.flat(card.darkened(0.45), 0.9))
		_text(tab, words[0], Vector3(0, 0.0105, 0.0004), 0.00006, Color(0.97, 0.94, 0.86), NotebookArt.type_font())
		_text(tab, words[1], Vector3(0, 0.0055, 0.0003), 0.00008, NotebookArt.INK, NotebookArt.hand_font())
	var clipped := CharacterLooks.tool_item(look_in, "clip")
	if clipped == "mercer_floppy":
		# The disk behind the back cover, its shutter end up over the top edge.
		var shell: Color = CharacterLooks.tool_color(look_in, "clip") if CharacterLooks.tool_color(look_in, "clip") is Color else DISK
		var disk := Node3D.new()
		disk.name = "Clip"
		disk.position = Vector3(bw - 0.047, top + 0.022 - 0.047, outside - 0.0004 - 0.00165)
		right_half.add_child(disk)
		_piece(disk, Vector3(0.09, 0.094, 0.0033), Vector3.ZERO, ArtPalette.flat(shell, 0.55))
		_piece(disk, Vector3(0.05, 0.032, 0.0037), Vector3(0.004, 0.031, 0), ArtPalette.flat(Color(0.7, 0.72, 0.75), 0.55, 0.5))  # the shutter
		_piece(disk, Vector3(0.012, 0.02, 0.0039), Vector3(0.004, 0.033, 0), ArtPalette.flat(Color(0.46, 0.48, 0.5), 0.6, 0.5))  # its window
		_piece(disk, Vector3(0.004, 0.004, 0.0035), Vector3(-0.04, -0.042, 0), ArtPalette.flat(Color(0.03, 0.03, 0.03)))  # write-protect hole
		_binder_clip(bw, top, outside, 0.0034)
	elif clipped == "pay_stub":
		# Tomas's pay stub behind the back cover: greenbar paper, its torn-off top
		# over the edge, the stub's heading and his name on it.
		var paper: Color = CharacterLooks.tool_color(look_in, "clip") if CharacterLooks.tool_color(look_in, "clip") is Color else Color(0.93, 0.96, 0.88)
		var stub := Node3D.new()
		stub.name = "Clip"
		stub.position = Vector3(bw - 0.042, top + 0.018 - 0.045, outside - 0.0004 - 0.0003)
		right_half.add_child(stub)
		_piece(stub, Vector3(0.08, 0.09, 0.0005), Vector3.ZERO, ArtPalette.flat(paper, 0.95))
		var bar := ArtPalette.flat(Color(0.72, 0.86, 0.72), 0.95)
		for k in 3:
			_piece(stub, Vector3(0.08, 0.004, 0.0002), Vector3(0, 0.03 - k * 0.01, 0.0004), bar)  # the greenbar bands
		_piece(stub, Vector3(0.08, 0.0006, 0.0002), Vector3(0, 0.038, 0.0004), ArtPalette.flat(paper.darkened(0.3), 0.95))  # its perforation
		_text(stub, "HALCYON PAYROLL  •  PAY STUB", Vector3(0, 0.0415, 0.0005), 0.000055, NotebookArt.INK, NotebookArt.type_font())
		_text(stub, "T. Lindqvist  -  nights", Vector3(0, 0.0345, 0.0005), 0.00007, NotebookArt.INK, NotebookArt.hand_font())
		_binder_clip(bw, top, outside, 0.0006)
	elif clipped == "mercer_tape":
		# Mercer's second tape (floor 14's tape robot): a DAT cartridge behind the back
		# cover, its labelled end up over the top edge, his pen on the label.
		var case_color: Color = CharacterLooks.tool_color(look_in, "clip") if CharacterLooks.tool_color(look_in, "clip") is Color else DISK
		var thick := 0.0105
		var tape := Node3D.new()
		tape.name = "Clip"
		tape.position = Vector3(bw - 0.042, top + 0.02 - 0.027, outside - 0.0004 - thick / 2.0)
		right_half.add_child(tape)
		_piece(tape, Vector3(0.073, 0.054, thick), Vector3.ZERO, ArtPalette.flat(case_color, 0.4))
		_piece(tape, Vector3(0.034, 0.012, 0.0006), Vector3(0, -0.008, thick / 2.0 + 0.0003), ArtPalette.flat(Color(0.2, 0.2, 0.22), 0.15))  # its window
		_piece(tape, Vector3(0.062, 0.014, 0.0003), Vector3(0, 0.0175, thick / 2.0 + 0.00015), ArtPalette.flat(Color(0.95, 0.94, 0.88), 0.9))  # the label
		_text(tape, ServerFloor.MERCER_TAPE_LABEL, Vector3(0, 0.0175, thick / 2.0 + 0.0004), 0.000048, NotebookArt.INK, NotebookArt.hand_font())
		_binder_clip(bw, top, outside, thick)


## A binder clip on the back cover's outer edge, gripping the cover and something
## `thick` behind it, its wire handles folded out past the edge.
func _binder_clip(bw: float, top: float, outside: float, thick: float) -> void:
	var black := ArtPalette.flat(Color(0.06, 0.06, 0.07), 0.45, 0.3)
	var clip := Node3D.new()
	clip.name = "BinderClip"
	clip.position = Vector3(bw, top - 0.03, 0)
	right_half.add_child(clip)
	var front := 0.0035 + 0.0012
	var back := outside - 0.0004 - thick - 0.0006
	_piece(clip, Vector3(0.011, 0.019, 0.0006), Vector3(-0.0055, 0, front), black)
	_piece(clip, Vector3(0.011, 0.019, 0.0006), Vector3(-0.0055, 0, back), black)
	_piece(clip, Vector3(0.002, 0.019, front - back + 0.0006), Vector3(0.0005, 0, (front + back) / 2.0), black)
	var wire := ArtPalette.flat(Color(0.75, 0.76, 0.78), 0.3, 0.9)
	for z in [front + 0.0005, back - 0.0005]:
		for y in [0.007, -0.007]:
			_piece(clip, Vector3(0.016, 0.0012, 0.0008), Vector3(0.008, y, z), wire)
		_piece(clip, Vector3(0.0012, 0.0152, 0.0008), Vector3(0.0154, 0, z), wire)


## A line of printed or written text facing the reader (+z), at `pos`.
func _text(parent: Node3D, text: String, pos: Vector3, pixel: float, color: Color, font: Font) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 48
	l.outline_size = 0
	l.pixel_size = pixel
	l.modulate = color
	l.double_sided = false
	l.shaded = true
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.position = pos
	parent.add_child(l)
	return l


func _hands(look_in: Dictionary, size: Vector2, mid_y: float, book_h: float) -> void:
	var bw := _px_to_m(NotebookView.BOOK_SIZE.x / 2.0)
	for side in [-1.0, 1.0]:
		# On the page's face at its half's outer edge, turning with it; the cover and page block are behind.
		var hand := HeldNotebook.make_hand(left_half if side < 0 else right_half, side, look_in, 0.0035 + 0.0015)
		hand.name = "LeftHand" if side < 0 else "RightHand"
		hand.position = Vector3(side * (bw - HAND_IN), mid_y - book_h / 2.0 + HAND_UP, 0.0035)
		hand.rotation_degrees.z = side * HAND_TURN
		var thumb := Vector3(side * (bw - THUMB_IN), mid_y - book_h / 2.0 + THUMB_UP, 0.0035 + THUMB_OUT)
		hand.set_meta("thumb", hand.transform.affine_inverse() * Transform3D(Basis.IDENTITY, thumb))


## A first-person hand (palm, thumb and sleeve) under `parent`, holding something
## by its edge. Its origin is on the held thing's front face, right at the edge;
## `depth` is how thick the thing is behind that face. The thumb comes round the
## edge and lies flat on the front, the palm and fingers stay behind it, and the
## sleeve runs from the wrist down and back towards you, never above the hand.
## `side` -1 left, 1 right.
static func make_hand(parent: Node3D, side: float, look_in: Dictionary = {}, depth := 0.004) -> Node3D:
	var look := CharacterLooks.base()
	look.merge(look_in, true)
	var skin := ArtPalette.flat(look.skin, 0.7)
	var sleeve := ArtPalette.flat(look.jacket if look.jacket is Color else look.shirt, 0.9)
	var hand := Node3D.new()
	parent.add_child(hand)
	var back := -depth - 0.002  # just behind what it holds
	var palm := _piece(hand, Vector3(0.05, 0.06, 0.018), Vector3(side * 0.012, -0.02, back - 0.009), skin)
	palm.name = "Palm"
	var fingers := _piece(hand, Vector3(0.026, 0.05, 0.01), Vector3(-side * 0.02, -0.012, back - 0.005), skin)
	fingers.name = "Fingers"
	# The thumb's root wraps the edge; its pad lies on the front face, pointing in.
	var root := _piece(hand, Vector3(0.012, 0.022, depth + 0.012), Vector3(side * 0.007, -0.006, (0.006 - depth) / 2.0), skin)
	root.name = "ThumbRoot"
	var pad := _piece(hand, Vector3(0.026, 0.014, 0.005), Vector3(-side * 0.006, -0.002, 0.0035), skin)
	pad.name = "Thumb"
	pad.rotation_degrees.z = side * -18.0
	# Forearm: from the wrist, down and out and back towards the camera.
	var wrist := Vector3(side * 0.02, -0.05, back - 0.009)
	var dir := Vector3(side * 0.3, -0.75, 0.6).normalized()
	var arm := MeshInstance3D.new()
	arm.name = "Sleeve"
	var cm := CapsuleMesh.new()
	cm.radius = 0.028
	cm.height = 0.34
	arm.mesh = cm
	arm.material_override = sleeve
	arm.basis = Basis(Quaternion(Vector3.UP, dir))
	arm.position = wrist + dir * (cm.height / 2.0 - cm.radius)
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.add_child(arm)
	return hand


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	return _piece(parent, size, pos, mat)


static func _piece(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := Greybox.box_mesh(size)
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _animate_and_signal(to: float, time: float, easing: Tween.EaseType, done: Signal) -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(easing)
	_tween.tween_method(_pose, _open_t, to, time * absf(to - _open_t) + 0.01)
	_tween.tween_callback(func():
		if to <= 0.0:
			visible = false
			viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		done.emit())
	return _tween


## 0: closed in the pocket (below the bottom-right of the screen); 1: open and readable.
func _pose(t: float) -> void:
	_open_t = t
	var read := reading_transform().translated(hold_offset)
	var pocket := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-60), deg_to_rad(-20), deg_to_rad(35))), read.origin + Vector3(0.12, -0.2, 0.04))
	var lift := clampf(t / 0.7, 0.0, 1.0)  # comes up first, then opens
	var open := clampf((t - 0.45) / 0.55, 0.0, 1.0)
	book_root.transform = pocket.interpolate_with(read, ease(lift, 0.6)).translated(Vector3(0.04 * _dip, -0.1 * _dip, 0.02 * _dip))
	var hinge := lerpf(CLOSED_ANGLE, SPREAD_ANGLE, ease(open, 0.5))
	left_half.rotation_degrees.y = hinge  # the front cover swings open on the spine
	right_half.rotation_degrees.y = -SPREAD_ANGLE
	left_half.get_node("LeftHand").visible = open > 0.6


func _process(delta: float) -> void:
	if not visible:
		return
	_carry_note(delta)
	if _open and (_tween == null or not _tween.is_running()):
		_pose(1.0)  # follow fov and window changes
	if _wiggle > 0.0:
		_wiggle -= delta
		book_root.position += Vector3(sin(_wiggle * 40.0) * 0.0006, cos(_wiggle * 33.0) * 0.0004, 0.0)


## Mouse over the pages reaches the buttons drawn on them.
func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventMouse) or _camera == null:
		return
	# Only the left button clicks the pages: a right press the pages kept with no
	# release would hold their mouse focus, and no button would answer after it.
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		return
	var at := page_point(event.position)
	if at.x < 0.0:
		return
	var ev: InputEventMouse = event.duplicate()
	ev.position = at
	ev.global_position = at
	viewport.push_input(ev)
	get_viewport().set_input_as_handled()


## The point on the page image (viewport pixels) under a screen position, or (-1, -1).
func page_point(screen_pos: Vector2) -> Vector2:
	var origin := _camera.project_ray_origin(screen_pos)
	var dir := _camera.project_ray_normal(screen_pos)
	var full := Vector2(NotebookView.EMBED_SIZE)
	for quad in halves:
		var inv := quad.global_transform.affine_inverse()
		var o := inv * origin
		var d := inv.basis * dir
		if absf(d.z) < 0.000001:
			continue
		var k := -o.z / d.z
		if k <= 0.0:
			continue
		var p := o + d * k
		var qs: Vector2 = (quad.mesh as QuadMesh).size
		if absf(p.x) > qs.x / 2.0 or absf(p.y) > qs.y / 2.0:
			continue
		var mat := quad.material_override as ShaderMaterial
		var off: Vector2 = mat.get_shader_parameter("uv_offset")
		var sc: Vector2 = mat.get_shader_parameter("uv_scale")
		var uv := Vector2(p.x / qs.x + 0.5, 0.5 - p.y / qs.y) * sc + off
		return uv * full
	return Vector2(-1, -1)
