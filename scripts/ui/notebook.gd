class_name Notebook
extends CanvasLayer
## The player's notebook, opened with Tab: one page, the case being worked on (or
## the work order while there's no case). It can't be opened while using a
## terminal, so players have to read it, remember, and then type.
## With Game.diegetic_ui it's held in your hands (HeldNotebook on the camera, raised
## by the Player): you can still look round and walk slowly. Without, it opens
## full-screen over the view and holds you still.

signal opened
signal closed

var player: Player
var terminal_ui: TerminalUI
var pages: NotebookPages
## The notebook in your hands, when it's held rather than full-screen.
var held: HeldNotebook
var _open := false
## The right stick turned a page and hasn't come back to the middle yet.
var _stick_turned := false


func _ready() -> void:
	layer = 15  # above the VHS overlay (3), below the terminal (20)
	_build()
	get_node("/root/Game").notebook_changed.connect(func():
		if _open:
			pages.refresh())
	PadReader.attach(self, _on_pad, _on_stick)


## Held or full-screen, as Game.diegetic_ui says. Call again after changing it.
func rebuild() -> void:
	close()
	if held:
		if player and player.held_notebook == held:
			player.held_notebook = null
		held.queue_free()
		held = null
	if pages:
		pages.queue_free()
	_build()


func _build() -> void:
	pages = NotebookPages.new()
	if get_node("/root/Game").diegetic_ui and player and player.camera:
		var look := NetPlayers.look_for(self, multiplayer.get_unique_id())
		held = HeldNotebook.attach(player.camera, look)
		held.set_content(pages)
		held.follow(player)  # its hand reaches for a sticky note being filed
		player.held_notebook = held
		# The same hands hold papers you pick up to read.
		if player.camera.get_node_or_null("HeldPaper") == null:
			HeldPaper.attach(player.camera, look).follow(player)
		# Put away by the player's own moves too (stepping up to a terminal, a respawn).
		if not player.notebook_lowered.is_connected(_on_lowered):
			player.notebook_lowered.connect(_on_lowered)
	else:
		pages.visible = false
		add_child(pages)


## Where Tab opens the notebook: its one page (the case, or the work order).
static func default_page_for(_game: Node) -> int:
	return NotebookPages.Page.CASES


func default_page() -> int:
	return default_page_for(get_node("/root/Game"))


func _on_lowered() -> void:
	if _open and held and not player.is_holding_notebook():
		_set_closed()


func is_open() -> bool:
	return _open


## Open unless something else has the player: a terminal, a scripted move, a menu.
func open(page: int = -1) -> bool:
	if _open or not player or player.input_locked:
		return false
	if terminal_ui and terminal_ui.visible:
		return false
	if held:
		if player.is_using_terminal() or not player.raise_notebook():
			return false
	else:
		player.input_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_open = true
	pages.visible = true
	pages.showing = true
	pages.mark = ""  # the page opens on the case in hand again
	pages.show_page(page if page >= 0 else default_page())
	pages.book.show_book()
	opened.emit()
	return true


func close() -> void:
	if not _open:
		return
	if held:
		player.lower_notebook()
	else:
		if player:
			player.input_locked = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_set_closed()


func _set_closed() -> void:
	_open = false
	pages.pad_pick(null)
	pages.showing = false
	pages.file_solved()
	pages.book.hide_book().finished.connect(func():
		if not _open and not held:
			pages.visible = false)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("notebook"):
		if _open:
			close()
		elif not open():
			return  # Tab is someone else's (the pause menu closes on it)
		get_viewport().set_input_as_handled()
	elif _open and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


## A gamepad press while the notebook is up (PadReader): the d-pad (left, right)
## picks a button on the page and A presses it, B puts the notebook away (View
## too, as Tab does). LB, RB and Y do nothing while it's up. Up and down stay
## the radio's.
func _on_pad(event: InputEvent) -> bool:
	if not _open or event is InputEventJoypadMotion or not event.is_pressed() or event.is_echo():
		return false
	if event.is_action_pressed("ui_left"):
		pages.pad_move(-1)
	elif event.is_action_pressed("ui_right"):
		pages.pad_move(1)
	elif event.is_action_pressed("ui_accept"):
		pages.pad_press()
	elif event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_tab_prev") or event.is_action_pressed("ui_tab_next") or event.is_action_pressed("alt_interact"):
		pass  # LB, RB and Y did tabs and notes: still the notebook's while it's up, so they don't sit you down
	else:
		return false
	return true


## The right stick pushed left or right turns the page back or on, once a push.
func _on_stick(v: Vector2, _delta: float) -> void:
	if not _open:
		_stick_turned = false
		return
	if absf(v.x) < 0.3:
		_stick_turned = false
	elif absf(v.x) > 0.6 and not _stick_turned:
		_stick_turned = true
		pages.turn(1 if v.x > 0.0 else -1)
