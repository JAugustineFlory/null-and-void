class_name NotebookPages
extends Control
## What goes on which page of the player's notebook. Three tabs: the crew's work
## order (with a link to Field Notes, the floor's recap), the Cases (a bookmark
## down the left edge for each case on the floor, in the order they opened, and a
## last one for Floor notes: notes with no case, sticky notes and every table
## found), and the crew's books: the chapters they've had so far (Huddle), each
## with a "Test yourself" quiz (BookQuiz). A case page has everything found about
## it in one place: its name and objective top left, its tables top right, the
## query being built, its pieces and the notes taken on it. The notebook itself is
## drawn by NotebookView and NotebookArt (scripts/art/).
## Each section fills the left page, then the right; "next" turns to the next spread.
## In a co-op notes huddle (NotesHuddle), each line and sticky note has a "+ share"
## chip, and each case a button to share the whole page.

## "+ write a note" on the Cases page: the player wants to write something of their own.
signal write_requested

## TABLES is Floor notes on the Cases tab (where the sticky notes and tables went);
## FIELD_NOTES has no tab: the work order links to it, and a floor's end opens on it.
enum Page { WORK_ORDER, CASES, TABLES, FIELD_NOTES, BOOK }

## The tabs, in order, and the page each opens.
const TAB_NAMES := ["Work order", "Cases", "Books"]
const TABS := [Page.WORK_ORDER, Page.CASES, Page.BOOK]
## The Cases tab's last bookmark: notes with no case (spec J), and its id.
const FLOOR_NOTES := "Floor notes"
const NOTES_MARK := "floor_notes"
## On the work order: Field Notes, the floor's recap.
const FIELD_NOTES_LINK := "Field Notes  >"
## Under a filled blank: the player's own query that put it on screen (draft,
## plan/approvals/v0.10-small-strings.md), and in co-op who found it (G21).
const FOUND_WITH := "Found with: %s"
const FOUND_BY := "Found by %s"
## The book tab's words (drafts for Augustine's word-for-word OK).
const BOOK_EMPTY := "New chapters of the crew's books go here."
const BOOK_TEST := "Test yourself"
const BOOK_CONTENTS := "< Contents"
const BOOK_NEXT := "Next question >"
const BOOK_DONE := "All done: every quick check in this chapter answered right."
const BOOK_BACK := "< Back to the chapter"

const CONCEPT_NOTES := {
	"SELECT": "SELECT picks which columns you want to see. * means all of them.",
	"FROM": "FROM names the table to read.",
	"ORDER BY": "ORDER BY sorts rows by a column. Add DESC for biggest first.",
	"WHERE": "WHERE keeps only the rows that match a condition.",
	"AND": "AND requires both conditions to be true.",
	"OR": "OR accepts a row if either condition is true.",
	"LIKE": "LIKE matches patterns: 'Har%' means starts with Har.",
	"LIMIT": "LIMIT 5 shows only the first 5 rows.",
	"COUNT": "COUNT(*) counts rows instead of showing them.",
	"GET": "GET /path asks a server for data. The answer comes back as JSON.",
}
const SUBTITLES := {
	"level_2": "Level 2  -  Security Office",
}
## How long the pen takes to write an answer into its blank.
const ANSWER_WRITE_TIME := 1.4
## An empty answer blank on a case page, and how to fill it.
const BLANK := "______________"
const BLANK_HOW := "Found it? Point at the line that answers it, on a screen or a paper, and click + add to notebook."
## The Cases tab's words (drafts for Augustine's word-for-word OK).
const CASE_LABEL := "CASE"
const SIDE_CASE := "SIDE CASE"
const PIECES_COUNT := "%d/%d pieces"
const PIECE_MISSING := "????"
const FROM := "From: %s"
const QUERY_SO_FAR := "The query so far"
## Above a case's query blocks (Augustine's words, playtest 2026-10-22), then once
## every word of it is in hand.
const MAKE_QUERY := "Create a query in SQL to pull it up in the terminal."
const QUERY_READY := "That's the whole query. Type it at the %s exactly as it reads here."
const CHECKLIST := "Checklist"
const NOTES := "Notes"
const OTHER_WAYS := "Other ways in: %d found"
const ENDINGS := "Endings"
const HIDDEN := "???"
const ENDING := "%s  -  Ending %d of %d"
const COMPLETED := "Archive (%d)  >"
const COMPLETED_TITLE := "Archive"
const ARCHIVE_HOW := "Cases you've closed. The newest is first."
const BACK_TO_CASE := "< Back to your case"
const BACK_TO_COMPLETED := "< Archive"
## Shown once on a case just solved, before the next one takes the page.
const FILED := "Filed in the archive. Your next case is on this page."
const NO_CASE := "No case right now. When the job turns up something to work out, it lands here."
## A side case, as one line under the case being worked on.
const ALSO := "Also looking into: %s  >"
const ENDINGS_FOUND := "Ending %d of %d found"
const ROUTES_FOUND := "%d of %d other ways in"
const PIECE_FOUND_COLOR := Color(0.91, 0.69, 0.29)
const PIECE_MISSING_COLOR := Color(0.78, 0.74, 0.62)
const HIGHLIGHTER := Color(1.0, 0.93, 0.35, 0.55)  # the step to do now
const KIND_LABELS := {"result": "Query result", "hint": "Hint", "error": "Error", "schema": "Table shape", "echo": "I typed", "document": "From a document"}

## At the end of a level the notebook opens on Field Notes with buttons to carry on.
var end_of_level := false
var book: NotebookView
var _page: Page = Page.WORK_ORDER
var _spread := 0
var _spreads: Array = []  # [[left items], [right items]] per spread
var _turn: Button
## The button a gamepad has picked on the pages (the d-pad), outlined; A presses it.
var _pad_button: BaseButton
var _pad_ring: Panel
## The corner hint; names the pad's button while a pad is in use.
const CLOSE_HINT := "%s to close"
var _close_hint: Label
## The co-op notes huddle; found from the level when left unset.
var huddle: NotesHuddle
## On screen (the Notebook is open): an answer just found is written in when its
## page shows, not while the book is put away.
var showing := false
## The blank written in on this build of the pages, and its case.
var _fresh_blank: Control
var _fresh_slot: Dictionary = {}
## The book tab: the chapter open in it ("" for the contents), and its quiz while
## testing yourself.
var book_chapter := ""
var quiz: BookQuiz
## The Cases tab: showing the archive, or one case in it ("" for none).
var showing_completed := false
var completed_case := ""
## The bookmark picked on the Cases tab: a case on this floor (solved ones too),
## NOTES_MARK, or "" for the selected case (Game.selected_case, else the current one).
var mark := ""
## The bookmark the Cases tab is showing (after section_items).
var _shown_mark := ""
## Just-solved cases shown on screen this time: filed when the notebook closes.
var _solved_seen := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if end_of_level:
		var shade := ColorRect.new()
		shade.color = Color(0.02, 0.03, 0.04)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
	book = NotebookView.new()
	add_child(book)
	for t in TAB_NAMES:
		book.add_tab(t)
	book.tab_pressed.connect(func(t):
		mark = ""
		show_page(TABS[TAB_NAMES.find(t)]))
	book.bookmark_pressed.connect(pick_bookmark)
	_turn = NotebookArt.write_button("next page  >")
	_turn.tooltip_text = "Turn the page"
	_turn.pressed.connect(func(): book.turn_page(func(): _show_spread(_spread + 1)))
	add_child(_turn)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	# End-of-level buttons sit centred; the close hint goes in the corner, clear of the controls line.
	footer.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if end_of_level else Control.PRESET_BOTTOM_RIGHT)
	footer.grow_horizontal = Control.GROW_DIRECTION_BOTH if end_of_level else Control.GROW_DIRECTION_BEGIN
	footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	footer.offset_bottom = -12
	if not end_of_level:
		footer.offset_right = -24
	add_child(footer)
	if end_of_level:
		_add_end_buttons(footer)
	else:
		var close_hint := NotebookArt.hand(CLOSE_HINT % "Tab", 22, Color(0.9, 0.88, 0.8))
		close_hint.name = "CloseHint"
		close_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
		footer.add_child(close_hint)
		_close_hint = close_hint
		_name_close()
		# A method, not a lambda: the watcher outlives the notebook, and a method's
		# connection goes when the notebook does.
		InputGlyphs.watch(self).changed.connect(_name_close)
	refresh()


func _name_close(_pad := false) -> void:
	if is_instance_valid(_close_hint):
		_close_hint.text = CLOSE_HINT % InputGlyphs.of("notebook")


## Spreads that aren't on the pages have no parent, so nothing else frees them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_free_spreads()
		if is_instance_valid(_pad_ring) and _pad_ring.get_parent() == null:
			_pad_ring.free()


func _free_spreads() -> void:
	for spread in _spreads:
		for side in spread:
			for item in side:
				if is_instance_valid(item) and item.get_parent() == null:
					item.free()
	_spreads = []


func show_page(page: int) -> void:
	if page == Page.TABLES:  # the sticky notes and tables are on Floor notes now
		page = Page.CASES
		mark = NOTES_MARK
	_page = page as Page
	if book:
		book.select_tab(TAB_NAMES[current_tab()])
	refresh()


func current_page() -> Page:
	return _page


## The tab showing (its index in TABS): Field Notes is under the work order.
func current_tab() -> int:
	return maxi(0, TABS.find(_page))


## Show tab `i` (0 for the first), as a click on it would.
func show_tab(i: int) -> void:
	mark = ""
	show_page(TABS[posmod(i, TABS.size())])


## A bookmark was picked: show its case (an open one becomes the selected case,
## so the query on screen follows it), or Floor notes.
func pick_bookmark(id: String) -> void:
	var game := get_node("/root/Game")
	mark = id
	showing_completed = false
	completed_case = ""
	if id != NOTES_MARK:
		var c: Dictionary = game.case_info(id)
		if c.get("open", false) and not c.get("solved", false):
			game.selected_case = id
			game.notebook_changed.emit()  # the on-screen query and the typing line follow it
	if _page != Page.CASES:
		show_page(Page.CASES)
	else:
		refresh()


## The Cases tab's bookmarks: each case opened on this floor, in the order they
## opened, then Floor notes. [{id, label, state, tooltip}] for NotebookView.
func bookmarks(game: Node) -> Array:
	var here := str(game.floor_start.get("key", ""))
	var out: Array = []
	for i in range(game.notebook_cases.size() - 1, -1, -1):  # newest first: oldest is last
		var c: Dictionary = game.notebook_cases[i]
		# A solved case keeps its bookmark for the floor it was opened on.
		if not c.open or (c.solved and str(c.get("floor", "")) != here):
			continue
		var state := "solved" if c.solved else ("side" if c.get("optional", false) else "open")
		var objective := str(c.get("objective", ""))
		out.append({"id": c.id, "label": ("[x] " if c.solved else "") + c.title, "state": state,
				"tooltip": objective if objective != "" else c.title})
	out.append({"id": NOTES_MARK, "label": FLOOR_NOTES, "state": "notes", "tooltip": FLOOR_NOTES})
	return out


## Rebuild the open section from the notebook data, back to its first spread.
func refresh() -> void:
	if not book:
		return
	var h := _find_huddle()
	if h and not h.changed.is_connected(refresh):
		h.changed.connect(refresh)
	book.clear_pages()
	_free_spreads()
	_fresh_blank = null
	_spreads = _paginate(section_items(_page))
	var cases: bool = _page == Page.CASES and not end_of_level and not showing_completed and completed_case == ""
	book.set_bookmarks(bookmarks(get_node("/root/Game")) if cases else [], _shown_mark)
	_show_spread(0)


## The pieces that make up a section, in reading order. Public for tests.
func section_items(page: int) -> Array[Control]:
	var game := get_node("/root/Game")
	match page:
		Page.WORK_ORDER:
			var order: Array[Control] = WorkOrderForm.build(game.ticket(), book.left.size.y if book else 0.0)
			if not end_of_level:
				order.append(_book_button(FIELD_NOTES_LINK, "FieldNotesLink", func(): _page = Page.FIELD_NOTES))
			return order
		Page.CASES:
			return _case_items(game)
		Page.TABLES:
			return _floor_notes_items(game, _huddling())
		Page.BOOK:
			return _book_items(game)
		_:
			return _field_notes_items(game)


## The Books tab: the contents (each book's chapters had so far), a chapter's
## pages, or a quiz on it. Each press redraws the tab.
func _book_items(game: Node) -> Array[Control]:
	var items: Array[Control] = []
	if quiz:
		items.append(NotebookArt.heading("%s: Ch. %d" % [BOOK_TEST, quiz.chapter.number]))
		if quiz.is_done():
			items.append(NotebookArt.hand(BOOK_DONE, 24))
			items.append(_book_button(BOOK_BACK, "BookBack", func(): quiz = null))
			return items
		var q := quiz.question()
		for text in quiz.shown_beside():
			items.append(_book_page(text, 15))
		# The question, its options and its why stay on one page: if they don't
		# fit under the reference, they start the next page.
		var check := VBoxContainer.new()
		check.name = "QuickCheck"
		check.add_theme_constant_override("separation", book.left.get_theme_constant("separation"))
		check.add_child(NotebookArt.hand("Quick check %d of %d   %s" % [quiz.at + 1, quiz.steps.size(), q.word], 20, NotebookArt.PENCIL))
		check.add_child(NotebookArt.hand(q.q, 26))
		for i in q.options.size():
			var mark := ">  " if quiz.result.get("choice", -1) == i else "    "
			var b := _book_button(mark + str(q.options[i]), "Option%d" % i, quiz.answer.bind(i))
			b.disabled = quiz.result.get("right", false)
			check.add_child(b)
		if not quiz.result.is_empty():
			var right: bool = quiz.result.right
			check.add_child(NotebookArt.hand(("Right. " if right else "Not quite. ") + str(q.why), 22, NotebookArt.INK if right else NotebookArt.RED_PEN))
			if right:
				check.add_child(_book_button(BOOK_NEXT, "BookNext", quiz.next))
		items.append(check)
		items.append(_book_button(BOOK_BACK, "BookBack", func(): quiz = null))
		return items
	if book_chapter != "":
		var ch := Books.chapter(book_chapter)
		items.append(NotebookArt.heading("Ch. %d: %s" % [ch.number, ch.title]))
		for i in Books.reading_order(ch):
			items.append(_book_page(ch.pages[i]))
		if not ch.quiz.is_empty():
			var id := book_chapter
			items.append(_book_button(BOOK_TEST, "TestYourself", func(): quiz = BookQuiz.create(id, game.run_seed)))
		items.append(_book_button(BOOK_CONTENTS, "BookContents", func(): book_chapter = ""))
		return items
	var have := _chapters_had(game)
	if have.is_empty():
		items.append(NotebookArt.heading(TAB_NAMES[TABS.find(Page.BOOK)]))
		items.append(NotebookArt.hand(BOOK_EMPTY, 24, NotebookArt.PENCIL))
	for book_id in Books.BOOKS:
		var had: Array = Books.book_chapter_ids(book_id).filter(func(c): return have.has(c))
		if not had.is_empty():
			items.append(NotebookArt.heading(Books.book_name(book_id)))
		for id in had:
			var ch := Books.chapter(id)
			items.append(_book_button("Ch. %d: %s" % [ch.number, ch.title], "Chapter_" + id, func(): book_chapter = id))
	return items


## The chapters this player has: come in this run, or earned on their profile on
## an earlier one (so a resumed run, or one started on a later floor, has them too),
## once the crew has the book this run.
func _chapters_had(game: Node) -> Array:
	var out: Array = game.book_chapters.duplicate()
	if game.get("before_book"):
		return out  # still in the shop bag
	var net := get_node_or_null("/root/Net")
	if net and net.profile:
		for source in net.profile.earned:
			var id := String(source).trim_prefix("chapter:")
			if id != String(source) and not out.has(id):
				out.append(id)
	return out


## A press on the book tab: do it, then redraw the tab.
func _book_button(caption: String, node_name: String, action: Callable) -> Button:
	var b := NotebookArt.write_button(caption)
	b.name = node_name
	b.tooltip_text = ""
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		action.call()
		refresh.call_deferred())
	return b


## A page of the book, printed: its code lines in typewriter text, sized to fit.
func _book_page(text: String, size: int = 17) -> Control:
	var page := RichTextLabel.new()
	page.name = "BookPage"
	page.bbcode_enabled = true
	page.fit_content = true
	page.scroll_active = false
	page.custom_minimum_size.x = NotebookArt.HEADING_RULE_MAX
	page.add_theme_color_override("default_color", NotebookArt.INK)
	page.add_theme_font_size_override("normal_font_size", size + 2)
	page.add_theme_font_override("mono_font", ThemeUtil.mono())
	page.text = Books.page_bbcode(text, NotebookArt.HEADING_RULE_MAX, size)
	return page


## Every word in a section, for tests.
func section_text(page: int) -> String:
	var items := section_items(page)
	var out := text_of(items)
	for item in items:
		item.free()
	return out


## Every word on a section's pages, for tests.
static func text_of(items: Array) -> String:
	var out := ""
	for item in items:
		if item is Label:
			out += item.text + "\n"
		for l in item.find_children("*", "Label", true, false):
			out += l.text + "\n"
	return out


func _find_huddle() -> NotesHuddle:
	if huddle == null and is_inside_tree():
		var s := LevelSync.of(self)
		huddle = s.huddle if s else null
	return huddle


## The huddle this player is in, if any.
func _huddling() -> NotesHuddle:
	var h := _find_huddle()
	return h if h and h.in_huddle() and not end_of_level else null


## Top of the Cases page in a huddle: who's in it, and sharing everything at once.
func _huddle_items(h: NotesHuddle, game: Node) -> Array[Control]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var all := NotebookArt.write_button("Share all cases")
	all.name = "ShareAll"
	all.tooltip_text = "Share every case page and sticky note with the huddle"
	all.pressed.connect(func():
		h.share(NotesHuddle.all_items(game))
		all.text = "All shared")
	row.add_child(all)
	var leave := NotebookArt.write_button("Leave huddle")
	leave.name = "LeaveHuddle"
	leave.tooltip_text = "Stop sharing notes with them"
	leave.pressed.connect(h.leave)
	row.add_child(leave)
	return [NotebookArt.hand("Notes huddle with " + ", ".join(h.others().map(h.name_of)), 24, NotebookArt.RED_PEN), row]


func _share_case_button(h: NotesHuddle, game: Node, case_id: String) -> Control:
	var b := NotebookArt.write_button("Share case notes")
	b.name = "ShareCase"
	b.tooltip_text = "Share everything on this page with the huddle"
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		h.share(NotesHuddle.case_items(game, case_id))
		b.text = "Case shared")
	return b


## The "+ share" chip under a line, while in a huddle: like "+ add to notebook" on papers.
func _share_chip(h: NotesHuddle, item: Dictionary) -> Button:
	var chip := DocumentView.add_chip()
	chip.name = "Share"
	chip.visible = true
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.tooltip_text = "Share this line with the huddle"
	var done := func():
		chip.text = "shared"
		chip.disabled = true
	chip.text = "+ share"
	if h.was_sent(item.text):
		done.call()
	chip.pressed.connect(func():
		h.share([item])
		done.call())
	return chip


## "+ write a note": it goes on the case being worked on.
func _write_button() -> Array[Control]:
	if end_of_level:
		return []
	var write := NotebookArt.write_button("+ write a note")
	write.name = "WriteMine"
	write.tooltip_text = "Write your own note on this case's page"
	write.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	write.pressed.connect(func(): write_requested.emit())
	return [write]


func _notes_items(ids: Array, h: NotesHuddle = null) -> Array[Control]:
	var items: Array[Control] = [NotebookArt.heading("Sticky notes")]
	if ids.is_empty():
		items.append(NotebookArt.hand("None yet. Look on desks and terminals: the staff leave themselves reminders.", 24, NotebookArt.PENCIL))
	for id in ids:
		var n := StickyNotes.get_note(id)
		items.append(NotebookArt.sticky(n.title, n.syntax, n.example))
		items.append(NotebookArt.hand(n.what, 22))
		if h:
			items.append(_share_chip(h, NotesHuddle.sticky_item(id)))
	return items


## A note the player wrote or copied, as a clue: their label, then the lines.
func _written_item(w: Dictionary, share: Dictionary = {}) -> Control:
	var label: String = "My note" if w.kind == "mine" else (w.label if w.label != "" else KIND_LABELS.get(w.kind, "From the terminal"))
	var lines: PackedStringArray = w.text.split("\n")
	return _clue_item("\n".join(lines.slice(0, 12)), label, share)


## The Cases tab shows one case at a time: the selected one (Game.selected_case,
## picked from its bookmark), else the one being worked on (Augustine, 2026-10-26:
## "I want a single case to exist until a puzzle is solved, then it will be archived
## and the single case will be the next puzzle"). A case with pieces (Game.set_pieces)
## gets a spread: the case on the left, its tables, checklist and notes on the right.
## One without pieces is its question and blank, then its tables and notes. Solved
## cases keep their bookmark for the floor and are filed under Archive, except one
## just solved, which keeps the page once as its reward. Floor notes is its own
## bookmark (_floor_notes_items), and the page when there's no case.
func _case_items(game: Node) -> Array[Control]:
	if completed_case != "":
		return _completed_case_items(game)
	if showing_completed:
		return _completed_items(game)
	var items: Array[Control] = []
	var current: String = game.current_case()
	var h := _huddling()
	if h:
		items.append_array(_huddle_items(h, game))
	var showing_id := shown_case(game)
	_shown_mark = showing_id if showing_id != "" else NOTES_MARK
	var filed: Array = game.completed_cases().filter(func(c): return c.id != showing_id)
	if not filed.is_empty() and not end_of_level:
		items.append(_case_button(COMPLETED % filed.size(), "CompletedCases", func(): showing_completed = true))
	if showing_id == "":
		if current == "" and mark != NOTES_MARK:
			items.append(NotebookArt.heading("Cases"))
			items.append(NotebookArt.hand(NO_CASE, 24, NotebookArt.PENCIL))
		items.append_array(_floor_notes_items(game, h, current == "" and mark != NOTES_MARK))
		return items
	var c: Dictionary = game.case_info(showing_id)
	if c.get("fresh_solve", false) and showing:
		_solved_seen[c.id] = true
	var on: bool = not c.solved
	if not c.get("pieces", []).is_empty():
		var board := _board_items(game, c, on)
		board.pop_front().free()  # the one case starts here, not on a spread of its own
		items.append_array(board)
	else:
		items.append_array(_plain_case_items(game, c, on, h))
	return items


## The case the Cases tab shows ("" for Floor notes): the bookmark picked, else
## one just solved while the crew is looking at it (its reward, filed when the
## notebook closes), else the selected case, else the one being worked on.
func shown_case(game: Node) -> String:
	if mark == NOTES_MARK:
		return ""
	if mark != "" and game.case_info(mark).get("open", false):
		return mark
	mark = ""
	var current: String = game.current_case()
	for c in game.notebook_cases:
		if c.open and c.get("fresh_solve", false) and (showing or current == ""):
			return c.id
	var picked: String = game.selected_case
	if picked != "" and game.case_info(picked).get("open", false) and not game.case_info(picked).solved:
		return picked
	return current


## Floor notes: the notes with no case (or on a case that isn't open yet: they
## move to its page when it opens), the sticky notes found, and every table found.
## `bare`: there's no case at all, so the page already has its heading.
func _floor_notes_items(game: Node, h: NotesHuddle, bare := false) -> Array[Control]:
	var items: Array[Control] = []
	if not bare:
		items.append(NotebookArt.heading(FLOOR_NOTES))
	var other: Array = game.notebook_written.filter(func(w):
		var on: String = str(w.get("case", ""))
		return on == "" or not game.case_info(on).get("open", false))
	# What's been read for a case that hasn't opened yet waits here, and moves to
	# its page when it does.
	var waiting: Array = []
	for c in game.notebook_cases:
		if not c.get("open", false):
			waiting.append_array(c.get("clues", []))
	if bare:
		items.append(NotebookArt.hand("Other notes", 26))
	if other.is_empty() and waiting.is_empty():
		items.append(NotebookArt.hand("At a terminal or on a paper, point at any line and add it to your notebook.", 22, NotebookArt.PENCIL))
	for k in waiting:
		items.append(_clue_item(k.text, k.from))
	for w in other:
		items.append(_written_item(w, NotesHuddle.note_item(game, w) if h else {}))
	if game.current_case() == "":
		items.append_array(_write_button())
	items.append_array(_notes_items(game.notebook_notes, h))
	items.append_array(_table_items(game.notebook_tables))
	return items


## A case without pieces: its question and blank, its tables, then "+ write a
## note" over its clues and notes.
func _plain_case_items(game: Node, c: Dictionary, is_current: bool, h: NotesHuddle) -> Array[Control]:
	var items: Array[Control] = []
	var notes: Array = game.notebook_written.filter(func(w): return w.get("case", "") == c.id)
	items.append_array(_case_heading(c))
	if h and not (c.clues.is_empty() and notes.is_empty()):
		items.append(_share_case_button(h, game, c.id))
	if c.has("blank"):
		items.append_array(_blank_items(c))
	if c.solved:
		items.append(NotebookArt.hand("Solved: " + c.how, 22))
		if c.get("fresh_solve", false):
			items.append(NotebookArt.hand(FILED, 22, NotebookArt.PENCIL))
	items.append_array(_case_tables(game, c))
	if c.clues.is_empty() and notes.is_empty():
		items.append(NotebookArt.hand("Nothing yet. Read what's around: papers, plates on the doors, the terminal.", 22, NotebookArt.PENCIL))
	if is_current:
		items.append_array(_write_button())
	items.append_array(_case_notes(game, c, notes, h))
	return items


## The tables a case needs that this player has found, each with the columns
## found so far (top right of its page).
func _case_tables(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	for t in c.get("tables", []):
		if game.notebook_tables.has(t):
			var card := NotebookArt.table_card(t, game.notebook_tables[t])
			card.name = "CaseTable"
			items.append(card)
	return items


## The top of a case: what to do about it, with the question it answers under
## that. Solved, the question is the heading with its tick, since the thing to do
## is done. A case made before objectives existed is just its question.
static func _case_heading(c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var objective := str(c.get("objective", ""))
	if c.solved or objective == "":
		items.append(NotebookArt.heading(("[x]  " if c.solved else "") + c.title))
		return items
	items.append(NotebookArt.heading(objective))
	items.append(NotebookArt.hand(c.title, 22, NotebookArt.PENCIL))
	if str(c.get("note", "")) != "":
		items.append(NotebookArt.hand(str(c.note), 20, NotebookArt.PENCIL))
	return items


## A case's clues and the notes written on it.
func _case_notes(game: Node, c: Dictionary, notes: Array, h: NotesHuddle) -> Array[Control]:
	var items: Array[Control] = []
	for k in c.clues:
		items.append(_clue_item(k.text, k.from, NotesHuddle.clue_item(c, k.text, k.from) if h else {}))
	for w in notes:
		items.append(_written_item(w, NotesHuddle.note_item(game, w) if h else {}))
	return items


## A case with pieces, on a spread of its own. Left: the question, how many
## pieces are in, the query so far, each piece (found, or ???? with where to
## look) and the blank for the answer; solved, its ending. Right: its tables,
## the checklist, the other ways in and endings still hidden, then the clues and
## notes.
func _board_items(game: Node, c: Dictionary, is_current: bool) -> Array[Control]:
	var h := _huddling()
	var items: Array[Control] = [_break("spread")]
	var found: int = game.pieces_found(c.id)
	var total: int = game.pieces_total(c.id)
	items.append(NotebookArt.hand(SIDE_CASE if c.get("optional", false) else CASE_LABEL, 18, NotebookArt.PENCIL))
	items.append_array(_case_heading(c))
	if c.solved:
		items.append_array(_ending_items(game, c))
	items.append(_progress(found, total))
	if c.get("query", "") != "":
		items.append(_query_blocks(game, c))
	var n := 1
	for p in c.pieces:
		items.append(_piece_item(n, p))
		n += 1
	if found == 0 and not c.solved and c.get("hunt", "") != "":
		var hunt := NotebookArt.hand(c.hunt, 20, NotebookArt.PENCIL)
		hunt.name = "Hunt"
		items.append(hunt)
	if c.has("blank"):
		items.append_array(_blank_items(c))
	if c.solved:
		items.append(NotebookArt.hand("Solved: " + c.how, 22))
		if c.get("fresh_solve", false):
			items.append(NotebookArt.hand(FILED, 22, NotebookArt.PENCIL))
	items.append(_break("page"))
	items.append_array(_case_tables(game, c))
	items.append(NotebookArt.hand(CHECKLIST, 30))
	items.append_array(checklist_items(game, c))
	items.append_array(_route_items(game, c))
	var notes: Array = game.notebook_written.filter(func(w): return w.get("case", "") == c.id)
	if h and not (c.clues.is_empty() and notes.is_empty()):
		items.append(_share_case_button(h, game, c.id))
	if not (c.clues.is_empty() and notes.is_empty()):
		items.append(NotebookArt.hand(NOTES, 26))
	if is_current:
		items.append_array(_write_button())
	items.append_array(_case_notes(game, c, notes, h))
	return items


## A case's page for the notebook held at a terminal, one page tall: the same
## lines as the full notebook's, so the two never disagree. Its question, then
## its checklist with the step to do now (seen first, where the eye lands), then
## with pieces the rest of its spread's left page (the count, the query so far,
## the pieces, the blank), or without them its blank.
func case_page(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var steps := checklist_items(game, c)
	if c.get("pieces", []).is_empty():
		items.append_array(_case_heading(c))
		items.append_array(steps)
		if c.has("blank"):
			items.append_array(_blank_items(c))
		return items
	var left := true
	for item in _board_items(game, c, false):
		if item.has_meta("break"):
			left = left and item.get_meta("break") != "page"
			item.free()
		elif not left:
			item.free()
		else:
			if item.name == "Progress" and not steps.is_empty():
				items.append_array(steps)
				steps.clear()
			items.append(item)
	items.append_array(steps)
	return items


## A case's checklist: each line ticked once it's done, and the first one not
## done, the one to do now, marked over in highlighter.
static func checklist_items(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var now: bool = not c.get("solved", false)
	for line in game.case_checklist(c.id):
		var titled: String = line.get("title", "")
		var l := NotebookArt.hand(("[x]  " if line.done else "[  ]  ") + (titled if titled != "" else line.text), 22 if line.done else 24, NotebookArt.PENCIL if line.done else NotebookArt.INK)
		l.name = "Check"
		if now and not line.done:
			now = false
			l.set_meta("now", true)
			l.add_theme_stylebox_override("normal", _highlighter())
		items.append(l)
		if titled != "" and not line.done:
			items.append(task_details(line.text))
	return items


## A stroke of yellow highlighter behind a line.
static func _highlighter() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = HIGHLIGHTER
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	return sb


## A task's details, in pencil under its title until it's ticked (the work order's
## crew notes too): what to do, where the title says how it feels.
static func task_details(text: String) -> Label:
	var l := NotebookArt.hand("      " + text, 20, NotebookArt.PENCIL)
	l.name = "Details"
	return l


## The case's query as blocks put together: its fixed words outlined, and each
## piece a numbered block, filled in once found (gray with its hint's name for
## the blank until then). A case that doesn't assemble (Game.set_assemble)
## keeps every piece gray. The whole query so far is the blocks' "query" meta.
func _query_blocks(game: Node, c: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.name = "QuerySoFar"
	box.add_theme_constant_override("separation", 6)
	# Every word in and nothing left to work out: say so, and that it's typed as it reads.
	var whole: bool = not c.solved and c.get("assemble", true) and game.pieces_total(c.id) > 0 \
			and game.pieces_found(c.id) == game.pieces_total(c.id)
	var at_terminal: String = c.get("terminal", "")
	var goal := NotebookArt.hand(QUERY_READY % (at_terminal if at_terminal != "" else "terminal") if whole else MAKE_QUERY, 22)
	goal.name = "Goal"
	box.add_child(goal)
	var flow := HFlowContainer.new()
	flow.name = "QueryBlocks"
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.set_meta("query", game.case_query(c.id))
	var q: String = c.query
	var assemble: bool = c.get("assemble", true)
	var at := 0
	for m in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(q):
		var lit := q.substr(at, m.get_start() - at)
		var quoted := lit.ends_with("'") and q.substr(m.get_end(), 1) == "'"
		_literal_blocks(flow, lit.left(-1) if quoted else lit)
		var n := 0
		for i in c.pieces.size():
			if c.pieces[i].id == m.get_string(1):
				n = i + 1
		if n > 0:
			flow.add_child(_piece_block(n, c.pieces[n - 1], quoted, assemble))
		at = m.get_end() + (1 if quoted else 0)
	_literal_blocks(flow, q.substr(at))
	box.add_child(flow)
	return box


## A query's fixed words as outlined blocks; a hint's own blank in them
## (enter_column_name) is a gray block with no number: nothing to find for it.
func _literal_blocks(flow: Control, text: String) -> void:
	var at := 0
	for m in RegEx.create_from_string("\\benter_[a-z_]+").search_all(text):
		_add_block(flow, text.substr(at, m.get_start() - at), false, Color(0, 0, 0, 0))
		_add_block(flow, m.get_string(), false, PIECE_MISSING_COLOR)
		at = m.get_end()
	_add_block(flow, text.substr(at), false, Color(0, 0, 0, 0))


func _add_block(flow: Control, text: String, bold: bool, fill: Color) -> void:
	text = text.strip_edges()
	if text != "":
		flow.add_child(_block(NotebookArt.code(text, 18), fill, bold))


## Piece `n`'s block: its value once found, else its hint's name for it. Its
## number matches the piece list, except on a case that doesn't assemble.
func _piece_block(n: int, p: Dictionary, quoted: bool, assemble: bool) -> Control:
	var shown: bool = p.found and assemble
	var text := str(p.value) if shown else str(p.get("blank", PIECE_MISSING))
	if quoted:
		text = "'%s'" % text
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if assemble:  # under pressure, no number says which piece goes where
		var num := NotebookArt.hand(str(n), 16, NotebookArt.INK if shown else NotebookArt.PENCIL)
		num.name = "Number"
		num.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(num)
	var value := NotebookArt.code(text, 18, Color(0.1, 0.1, 0.12) if shown else NotebookArt.PENCIL)
	value.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(value)
	var block := _block(row, PIECE_FOUND_COLOR if shown else PIECE_MISSING_COLOR, true)
	block.name = "Piece%d" % n
	block.set_meta("found", shown)
	return block


## One block: `inner` on a rounded card, filled with `fill` (a piece) or just
## outlined in pencil (the query's own words).
static func _block(inner: Control, fill: Color, solid: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = Color(NotebookArt.PENCIL, 0.0 if solid else 0.6)
	sb.set_border_width_all(0 if solid else 1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	if inner is Label:
		(inner as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(inner)
	return p


## "3/4 pieces" and a bar of one segment per piece, the found ones filled.
static func _progress(found: int, total: int) -> Control:
	var row := HBoxContainer.new()
	row.name = "Progress"
	row.add_theme_constant_override("separation", 6)
	for i in total:
		var seg := ColorRect.new()
		seg.color = PIECE_FOUND_COLOR if i < found else PIECE_MISSING_COLOR
		seg.custom_minimum_size = Vector2(0, 10)
		seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(seg)
	var count := NotebookArt.hand(PIECES_COUNT % [found, total], 24)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(count)
	return row


## One piece: its number and what kind of piece it is, then what it is (or ????)
## and where it came from (or a vague nudge where to look).
static func _piece_item(n: int, p: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Piece"
	row.add_theme_constant_override("separation", 10)
	var num := NotebookArt.hand("%d." % n, 26, NotebookArt.INK if p.found else NotebookArt.PENCIL)
	num.autowrap_mode = TextServer.AUTOWRAP_OFF
	num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(num)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(NotebookArt.hand(str(p.label), 17, NotebookArt.PENCIL))
	var value := NotebookArt.hand(str(p.value) if p.found else str(p.get("blank", PIECE_MISSING)), 28, NotebookArt.INK if p.found else NotebookArt.PENCIL)
	value.name = "Value"
	box.add_child(value)
	var source := str(p.get("from", "")) if p.found else str(p.get("where", ""))
	if source != "":
		box.add_child(NotebookArt.hand((FROM % source) if p.found else source, 17, NotebookArt.PENCIL))
	row.add_child(box)
	return row


## A solved case's ending: "Rourke survived  -  Ending 1 of 3", in red pen. None
## if the case has only the one way to end.
func _ending_items(game: Node, c: Dictionary) -> Array[Control]:
	var endings: Array = c.get("endings", [])
	var at := -1
	for i in endings.size():
		if endings[i].id == c.get("ending", ""):
			at = i
	if at < 0:
		return []
	var l := NotebookArt.hand(ENDING % [endings[at].name, at + 1, endings.size()], 30, NotebookArt.RED_PEN)
	l.name = "Ending"
	return [l]


## The right page's other ways in and endings: each one found (this run, or on
## an earlier one) by name, the rest as ???.
func _route_items(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var routes: Array = c.get("routes", [])
	if not routes.is_empty():
		var found := routes.filter(func(r): return r.found or game.ever_found("route:%s:%s" % [c.id, r.id]))
		items.append(NotebookArt.hand(OTHER_WAYS % found.size(), 24))
		for r in routes:
			items.append(NotebookArt.hand("   " + (r.name if found.has(r) else HIDDEN), 20, NotebookArt.INK if found.has(r) else NotebookArt.PENCIL))
	var endings: Array = c.get("endings", [])
	if not endings.is_empty():
		items.append(NotebookArt.hand(ENDINGS, 24))
		for e in endings:
			var had: bool = c.get("ending", "") == e.id or game.ever_found("ending:%s:%s" % [c.id, e.id])
			items.append(NotebookArt.hand("   " + (e.name if had else HIDDEN + "   " + str(e.get("hint", ""))), 20, NotebookArt.INK if had else NotebookArt.PENCIL))
	return items


## Completed cases: each solved case, with its pieces, ending and other ways in
## found. Pressing one opens it.
func _completed_items(game: Node) -> Array[Control]:
	var items: Array[Control] = [NotebookArt.heading(COMPLETED_TITLE)]
	items.append(_case_button(BACK_TO_CASE, "BackToCase", func(): showing_completed = false))
	items.append(NotebookArt.hand(ARCHIVE_HOW, 20, NotebookArt.PENCIL))
	for c in game.completed_cases():
		items.append(_case_button("[x]  " + c.title, "Completed_" + c.id, func(): completed_case = c.id))
		var parts: Array = []
		if not c.get("pieces", []).is_empty():
			parts.append(PIECES_COUNT % [game.pieces_found(c.id), game.pieces_total(c.id)])
		var endings: Array = c.get("endings", [])
		if not endings.is_empty():
			parts.append(ENDINGS_FOUND % [endings.filter(func(e): return c.ending == e.id or game.ever_found("ending:%s:%s" % [c.id, e.id])).size(), endings.size()])
		var routes: Array = c.get("routes", [])
		if not routes.is_empty():
			parts.append(ROUTES_FOUND % [routes.filter(func(r): return r.found or game.ever_found("route:%s:%s" % [c.id, r.id])).size(), routes.size()])
		parts.append(c.how)
		items.append(NotebookArt.hand("   " + "  -  ".join(parts), 20, NotebookArt.PENCIL))
	return items


## One completed case, opened from the list.
func _completed_case_items(game: Node) -> Array[Control]:
	var c: Dictionary = game.case_info(completed_case)
	var items: Array[Control] = [_case_button(BACK_TO_COMPLETED, "BackToCompleted", func(): completed_case = "")]
	if c.is_empty():
		return items
	if c.get("pieces", []).is_empty():
		items.append_array(_plain_case_items(game, c, false, null))
	else:
		var board := _board_items(game, c, false)
		board.pop_front().free()  # straight under the button, not on a spread of its own
		items.append_array(board)
	return items


## A press on the Cases tab (completed cases, back): do it, then redraw the tab.
func _case_button(caption: String, node_name: String, action: Callable) -> Button:
	return _book_button(caption, node_name, action)


## Where the pages break: "page" goes on to the next page, "spread" to the next
## left-hand page. Taken out when the pages are laid out (_paginate).
static func _break(kind: String) -> Control:
	var c := Control.new()
	c.name = "Break"
	c.set_meta("break", kind)
	return c


## The notebook was put away: cases it showed just solved are filed now.
func file_solved() -> void:
	var game := (Engine.get_main_loop() as SceneTree).root.get_node("Game")
	for id in _solved_seen:
		game.case_info(id).erase("fresh_solve")
	if not _solved_seen.is_empty():
		_solved_seen.clear()


## A case's blank for its answer, under the question: empty, with how to fill it
## in pencil, or filled in in pen. One just filled is written in as you watch.
## A case whose slot moved on step by step (Game.set_blank) shows the answers
## already in above the one it wants now.
func _blank_items(c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	for b in c.get("answered", []):
		items.append_array(_slot_items(b))
	items.append_array(_slot_items(c.blank))
	return items


func _slot_items(b: Dictionary) -> Array[Control]:
	var line := HFlowContainer.new()  # the answer drops under the question if it won't fit beside it
	line.name = "Blank"
	line.add_theme_constant_override("h_separation", 10)
	var question := NotebookArt.hand(b.prompt if str(b.prompt).ends_with(":") else b.prompt + ":", 26)
	var answer := NotebookArt.hand(b.filled if b.filled != "" else BLANK, 26)
	answer.name = "Answer"
	for l in [question, answer]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_child(l)
	if b.filled == "":
		var how: Array[Control] = [line, NotebookArt.hand(BLANK_HOW, 20, NotebookArt.PENCIL)]
		if b.has("miss"):
			how.append(NotebookArt.hand(b.miss, 20, NotebookArt.PENCIL))
		return how
	if b.get("fresh", false):
		_fresh_blank = answer
		_fresh_slot = b
	var out: Array[Control] = [line]
	if str(b.get("query", "")) != "":
		var used := NotebookArt.code(FOUND_WITH % str(b.query).replace("\n", " "), 16, NotebookArt.PENCIL)
		used.name = "FoundWith"
		used.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		out.append(used)
	if str(b.get("by", "")) != "":
		var by := NotebookArt.hand(FOUND_BY % str(b.by), 20, NotebookArt.PENCIL)
		by.name = "FoundBy"
		out.append(by)
	return out


## One clue: where it came from in pencil, then the clue itself, wrapped to the
## page. A hint keeps its lines, in typewriter text like the screen it came from.
## In a huddle, `share` is what its "+ share" chip sends.
func _clue_item(text: String, from: String, share: Dictionary = {}) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(NotebookArt.hand(from, 18, NotebookArt.PENCIL))
	var line: Label = NotebookArt.code(text, 15) if text.contains("\n") else NotebookArt.hand(text, 22)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(line)
	if not share.is_empty():
		box.add_child(_share_chip(_huddling(), share))
	return box


func _table_items(tables: Dictionary) -> Array[Control]:
	var items: Array[Control] = [NotebookArt.heading("Tables")]
	if tables.is_empty():
		items.append(NotebookArt.hand("None yet. At a terminal, type .tables to list them, or run a query.", 24, NotebookArt.PENCIL))
	for t in tables:
		items.append(NotebookArt.table_card(t, tables[t]))
	return items


func _field_notes_items(game: Node) -> Array[Control]:
	var items: Array[Control] = [NotebookArt.heading("Field Notes")]
	items.append(NotebookArt.hand(SUBTITLES.get(game.completed_level, "Levels 0 and 1  -  The Lobby, Server Room A"), 22, NotebookArt.PENCIL))
	items.append(NotebookArt.hand("What I learned", 28))
	if game.concepts_learned.is_empty():
		items.append(NotebookArt.hand("(nothing yet)", 22, NotebookArt.PENCIL))
	for c in game.concepts_learned:
		items.append(NotebookArt.code(c, 18))
		items.append(NotebookArt.hand(CONCEPT_NOTES.get(c, ""), 22))
	if game.completed_level != "":
		items.append(NotebookArt.code("TESTS", 18))
		items.append(NotebookArt.hand("A self-test lists PASS/FAIL checks. Failing tests tell you where to look.", 22))
	if game.completed_level == "level_2":
		# Only claim the camera lie if they saw it explained.
		var cam := "CAM-2 said 'live' with a frozen picture; the keypad said" if game.cam_lie_learned else "The keypad said"
		items.append(NotebookArt.margin_note("A status can lie. %s 'opened' while the door stayed shut. Check the sensor, not the request." % cam))
	items.append(NotebookArt.hand("Queries I wrote", 28))
	var shown: Array = game.query_log.slice(max(0, game.query_log.size() - 12))
	if shown.is_empty():
		items.append(NotebookArt.hand("(none)", 22, NotebookArt.PENCIL))
	for q in shown:
		var line := NotebookArt.code("> " + q.replace("\n", " "), 16)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		items.append(line)
	if game.completed_level == "":
		return items
	if game.completed_level == "level_2":
		items.append(NotebookArt.hand("You locked the Watcher in behind you." if game.watcher_sealed else "You left SEC-EXIT open. The Watcher is still out there.", 24))
	var fate: String = {
		"killed": "Rourke is dead. WARDEN locked the building the moment his heart stopped.",
		"tied": "You tied Rourke up. He didn't stay tied.",
	}.get(game.rourke_fate, "Rourke's fate is unknown.")
	items.append(NotebookArt.hand(fate, 24))
	if game.next_level == "":
		items.append(NotebookArt.margin_note("End of the playable slice. Thanks for testing."))
	return items


## Lay items onto pages: fill the left page, then the right, then the next spread.
func _paginate(items: Array[Control]) -> Array:
	var page_h := book.left.size.y
	var gap := float(book.left.get_theme_constant("separation"))
	var pages: Array = [[]]
	var used := 0.0
	book.clear_pages()
	for item in items:
		if item.has_meta("break"):
			var kind: String = item.get_meta("break")
			item.free()
			var empty: bool = pages[-1].is_empty()
			# A spread starts on a left page; one already starting there needs no break.
			if kind == "page" or not empty:
				pages.append([])
			if kind == "spread" and (pages.size() - 1) % 2 == 1:
				pages.append([])
			used = 0.0
			continue
		# Measure on the page itself, so fonts and wrapping match what's shown.
		book.left.add_child(item)
		# Wrapped text measures at the page's width, before the page lays it out.
		var labels: Array = item.find_children("*", "Label", true, false)
		if item is Label:
			labels.append(item)
		for l in labels:
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
				l.size.x = book.left.size.x
				# Resizing doesn't invalidate cached minimum sizes up the chain.
				var n: Control = l
				while n:
					n.update_minimum_size()
					n = n.get_parent() as Control if n != item else null
		var h := item.get_combined_minimum_size().y
		book.left.remove_child(item)
		if not pages[-1].is_empty() and used + h > page_h:
			pages.append([])
			used = 0.0
		pages[-1].append(item)
		used += h + gap
	var spreads := []
	for i in range(0, pages.size(), 2):
		spreads.append([pages[i], pages[i + 1] if i + 1 < pages.size() else []])
	return spreads


func _show_spread(index: int) -> void:
	_spread = index % maxi(1, _spreads.size())
	# Take the last spread off the pages without freeing it: we may turn back to it.
	for page in [book.left, book.right]:
		for c in page.get_children():
			page.remove_child(c)
	var spread: Array = _spreads[_spread] if not _spreads.is_empty() else [[], []]
	for side in 2:
		var page: VBoxContainer = book.left if side == 0 else book.right
		for item in spread[side]:
			if item.get_parent():
				item.get_parent().remove_child(item)
			page.add_child(item)
	pad_pick(null)  # a new spread: the d-pad starts again from its first button
	_turn.visible = _spreads.size() > 1
	_turn.text = "next page  >" if _spread < _spreads.size() - 1 else "back to start  >"
	_place_turn()
	_write_in_fresh()


## An answer just found, on the spread now showing: the pen writes it in, once.
func _write_in_fresh() -> void:
	if not (showing and is_instance_valid(_fresh_blank) and _fresh_blank.is_inside_tree()):
		return
	_fresh_slot["fresh"] = false
	book.write_in(_fresh_blank, ANSWER_WRITE_TIME)
	_fresh_blank = null


func _place_turn() -> void:
	var s := book.book.scale.x
	_turn.position = book.book.position + Vector2(NotebookView.BOOK_SIZE.x - 210, NotebookView.BOOK_SIZE.y - 60) * s


func _add_end_buttons(footer: HBoxContainer) -> void:
	var game := get_node("/root/Game")
	var net := get_node_or_null("/root/Net")
	var online: bool = net != null and net.is_online()
	# In co-op the host moves everyone on together.
	var leads: bool = not online or net.is_host()
	if game.next_level != "" and leads:
		footer.add_child(_button("Continue", func():
			if online:
				net.goto_all(game.next_level)
			else:
				game.goto(game.next_level)))
	if leads:
		footer.add_child(_button("Play again (new data)", func():
			if online:
				net.start_game()
			else:
				game.new_run()
				game.goto("world")))
	if online and leads:
		# The whole crew goes back to the host's lobby together, still connected.
		footer.add_child(_button(net.TO_LOBBY, func(): net.end_run_to_lobby()))
	footer.add_child(_button("Main menu", func():
		if net:
			net.leave(false)
		game.goto("menu")))


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 46)
	b.pressed.connect(action)
	return b


## Turn the page on (1) or back (-1), as "next page" does, wrapping round.
func turn(step: int) -> void:
	if _spreads.size() < 2:
		return
	var to := (_spread + step + _spreads.size()) % _spreads.size()
	book.turn_page(func(): _show_spread(to))


## The buttons a gamepad can pick on the spread showing, in reading order:
## the bookmarks, down the left page, down the right, then "next page".
func pad_buttons() -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	for page in [book.bookmarks, book.left, book.right]:
		for b in page.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and not b.disabled:
				out.append(b)
	if _turn.is_visible_in_tree():
		out.append(_turn)
	return out


## Pick the next (1) or previous (-1) button on the spread; the first press picks the first.
func pad_move(step: int) -> void:
	var all := pad_buttons()
	if all.is_empty():
		pad_pick(null)
		return
	var at := all.find(_pad_button) if is_instance_valid(_pad_button) else -1
	pad_pick(all[0] if at < 0 else all[(at + step + all.size()) % all.size()])


## Press the picked button, as a click would.
func pad_press() -> void:
	if is_instance_valid(_pad_button) and _pad_button.is_visible_in_tree() and not _pad_button.disabled:
		var b := _pad_button
		pad_pick(null)  # what it does may rebuild the pages
		b.pressed.emit()
	else:
		pad_move(1)


## Outline `b` as the pad's pick (null: none). The buttons keep no focus of their
## own, so typing elsewhere is never taken; the outline is PadFocus's ring.
func pad_pick(b: BaseButton) -> void:
	_pad_button = b
	if not is_instance_valid(_pad_ring):
		_pad_ring = Panel.new()
		_pad_ring.name = "PadRing"
		_pad_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pad_ring.add_theme_stylebox_override("panel", PadFocus.theme().get_stylebox("focus", "Button"))
	if _pad_ring.get_parent():
		_pad_ring.get_parent().remove_child(_pad_ring)
	if b:
		b.add_child(_pad_ring)
		_pad_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func picked_button() -> BaseButton:
	return _pad_button if is_instance_valid(_pad_button) else null
