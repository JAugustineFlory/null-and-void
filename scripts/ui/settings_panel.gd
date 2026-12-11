class_name SettingsPanel
## The settings pages, shared by the pause menu and the title screen: audio on one
## page, controls on the other. Each is a plain VBoxContainer, so whoever shows it
## decides where it sits and adds its own way back.

## Every key the game listens to. Kept here, not in a level, so the title screen
## can show the same list before a run starts.
const CONTROLS := """WASD  move          Shift  sprint
Ctrl  crouch, slide, roll
Space  jump     W + Space  vault, mantle, grab a ledge or pipe
Z  sit on the floor (E at a chair sits on it)     Space or Z  stand up
E  use, boost a teammate     X  other use
F  flashlight     Click  strike
Tab  your notebook: work order, cases, tables, Field Notes (1-4 turn to a tab)
     reading, push the cursor to a screen edge to look that way; Tab also closes menus
1-4  take out a hotbar item     I  inventory: choose what's on the hotbar
V (hold)  talk on the radio, once you have one
B  mute your open mic
Esc  the pause menu"""

## The same list on a gamepad (PadInput; a Steam Deck's LB RB LT RT are L1 R1 L2 R2).
const PAD_CONTROLS := """Left stick  move     Right stick  look     L3  sprint
B (hold)  crouch, slide, roll
A  jump     stick forward + A  vault, mantle, grab a ledge or pipe
RB  sit on the floor (X at a chair sits on it)     A or RB  stand up
X  use, boost a teammate     Y  other use
LB  flashlight     RT  strike     LT  block
View  your notebook (LB/RB turn its tabs)
D-pad right  take out the next hotbar item     D-pad left  inventory
D-pad up (hold)  talk on the radio, once you have one
D-pad down  mute your open mic
Menu  the pause menu"""


## Master, music, effects, ambience and voices, each saved for next time.
static func audio() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "AudioSettings"
	box.add_theme_constant_override("separation", 10)
	box.add_child(heading("Audio"))
	box.add_child(SfxVolume.sliders())
	return box


## The key list, and the choice between a notebook you hold and one that fills the
## screen. `on_in_world` (optional) is called with the new setting, for a level that
## has a notebook open to rebuild.
static func controls(on_in_world := Callable()) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "ControlSettings"
	box.add_theme_constant_override("separation", 10)
	box.add_child(heading("Controls"))
	# Off: the notebook and terminals open full-screen (for anyone who finds that easier).
	var in_world := CheckButton.new()
	in_world.name = "InWorldUI"
	in_world.text = "Notebook and terminals in the world"
	var game := _game()
	in_world.button_pressed = game.diegetic_ui if game else true
	in_world.toggled.connect(func(on):
		var g := _game()
		if g:
			g.diegetic_ui = on
		if on_in_world.is_valid():
			on_in_world.call(on))
	box.add_child(in_world)
	box.add_child(ThemeUtil.label(InputGlyphs.deck_names(PAD_CONTROLS) if InputGlyphs.pad else CONTROLS, 17, Color(0.85, 0.85, 0.85)))
	box.add_child(terminal_help())
	box.add_child(pad_settings())
	return box


## "Terminal help" (KeywordHelp.mode): Easy, the next-word buttons in your notebook
## below a terminal's screen, or Normal; saved for next time. And putting the
## training wheels back on. Text DRAFT (plan/approvals/keyword-buttons-text.md).
const HELP_TITLE := "Terminal help"
const HELP_MODES := {
	"easy": ["Easy", "Buttons offer the words that can come next. Use one 3 times and you type it yourself."],
	"normal": ["Normal", "No buttons. Your notebook shows the case's pattern, and you type."],
}
const HELP_PAD := "With a controller the buttons are always there. Normal hides the case's query."
const RESET_WORDS := "Put the training wheels back on"
const RESET_WORDS_NOTE := "Every word you've found becomes a button again."


static func terminal_help() -> VBoxContainer:
	KeywordHelp.load_settings()
	var box := VBoxContainer.new()
	box.name = "TerminalHelp"
	box.add_theme_constant_override("separation", 4)
	box.add_child(ThemeUtil.label(HELP_TITLE, 20))
	var about := ThemeUtil.label(HELP_MODES[KeywordHelp.mode][1], 15, Color(0.8, 0.8, 0.8))
	about.name = "About"
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	row.name = "Mode"
	var group := ButtonGroup.new()
	for m in HELP_MODES:
		var b := CheckBox.new()
		b.name = HELP_MODES[m][0]
		b.text = HELP_MODES[m][0]
		b.button_group = group
		b.button_pressed = KeywordHelp.mode == m
		var mode: String = m
		b.toggled.connect(func(on: bool):
			if on:
				KeywordHelp.mode = mode
				KeywordHelp.save_settings()
				about.text = HELP_MODES[mode][1])
		row.add_child(b)
	box.add_child(row)
	box.add_child(about)
	var pad := ThemeUtil.label(HELP_PAD, 15, Color(0.8, 0.8, 0.8))
	pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(pad)
	var reset := Button.new()
	reset.name = "ResetWords"
	reset.text = RESET_WORDS
	reset.tooltip_text = RESET_WORDS_NOTE
	reset.pressed.connect(func():
		var loop := Engine.get_main_loop() as SceneTree
		var net := loop.root.get_node_or_null("Net") if loop else null
		if net and net.get("profile") != null:
			net.profile.reset_words()
		reset.text = RESET_WORDS_NOTE)
	box.add_child(reset)
	return box


## "Graphics": Low, Medium or High (ArtQuality), saved on this machine only. Text
## DRAFT (plan/approvals/graphics-quality-words.md).
const GRAPHICS_TITLE := "Graphics"
const QUALITY_TITLE := "Quality"
const QUALITY_LEVELS := {
	"low": ["Low", "Runs fastest. Simpler lighting and sharp-edged shadows, drawn at a lower resolution and sharpened."],
	"medium": ["Medium", "Soft shadows and shading in corners. Best for most laptops."],
	"high": ["High", "Everything on: light bouncing off walls, reflections on shiny floors, and smoother edges."],
}
const QUALITY_NOTE := "Chosen for your computer the first time you play. Saved on this computer only."


static func graphics() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "GraphicsSettings"
	box.add_theme_constant_override("separation", 10)
	box.add_child(heading(GRAPHICS_TITLE))
	var quality := VBoxContainer.new()
	quality.name = "Quality"
	quality.add_theme_constant_override("separation", 4)
	quality.add_child(ThemeUtil.label(QUALITY_TITLE, 20))
	var about := ThemeUtil.label(QUALITY_LEVELS[ArtQuality.current()][1], 15, Color(0.8, 0.8, 0.8))
	about.name = "About"
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	row.name = "Levels"
	var group := ButtonGroup.new()
	for q: String in QUALITY_LEVELS:
		var b := CheckBox.new()
		b.name = QUALITY_LEVELS[q][0]
		b.text = QUALITY_LEVELS[q][0]
		b.button_group = group
		b.button_pressed = ArtQuality.current() == q
		b.toggled.connect(func(on: bool):
			if on:
				ArtQuality.set_level(q, Engine.get_main_loop() as SceneTree)
				about.text = QUALITY_LEVELS[q][1])
		row.add_child(b)
	quality.add_child(row)
	quality.add_child(about)
	var note := ThemeUtil.label(QUALITY_NOTE, 15, Color(0.8, 0.8, 0.8))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quality.add_child(note)
	box.add_child(quality)
	return box


## Gamepad look speed, stick dead zone and invert look, saved for next time.
static func pad_settings() -> VBoxContainer:
	PadInput.load_settings()
	var box := VBoxContainer.new()
	box.name = "PadSettings"
	box.add_theme_constant_override("separation", 4)
	box.add_child(ThemeUtil.label("Controller", 20))
	for row in [["LookSpeed", "Look speed", 0.25, 2.5, PadInput.look_speed], ["DeadZone", "Stick dead zone", 0.05, 0.4, PadInput.dead_zone]]:
		box.add_child(ThemeUtil.label(row[1], 16))
		var s := HSlider.new()
		s.name = row[0]
		s.min_value = row[2]
		s.max_value = row[3]
		s.step = 0.05
		s.value = row[4]
		s.custom_minimum_size = Vector2(300, 20)
		var key: String = row[0]
		s.value_changed.connect(func(v: float):
			if key == "LookSpeed":
				PadInput.look_speed = v
			else:
				PadInput.dead_zone = v
			PadInput.save_settings())
		box.add_child(s)
	var invert := CheckButton.new()
	invert.name = "InvertLook"
	invert.text = "Invert look up and down"
	invert.button_pressed = PadInput.invert_look
	invert.toggled.connect(func(on: bool):
		PadInput.invert_look = on
		PadInput.save_settings())
	box.add_child(invert)
	return box


## A page's title.
static func heading(text: String) -> Label:
	var l := ThemeUtil.label(text, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## A menu button the width of its page.
static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 22)
	return b


## The Game autoload, or null (tests load this script without it).
static func _game() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	return loop.root.get_node_or_null("Game") if loop else null
