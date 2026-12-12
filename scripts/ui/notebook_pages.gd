class_name NotebookPages
extends Control
## What's on the player's notebook. It's one page (Augustine, 2026-12-11, and the
## one-page mock-up he OK'd to build on 2026-12-12): the case being worked on, with
## its question, the Next line (what to find or do now, and where to look), the
## evidence found and the query being built. With no case it's the crew's work
## order. One button opens the crew's books (Easy SQL and the rest: the chapters
## they've had, each with a "Test yourself" quiz, and the sticky notes found).
## The notebook itself is drawn by NotebookView and NotebookArt (scripts/art/).
## Items fill the left page, then the right; "next" turns to the next spread.
## In a co-op notes huddle (NotesHuddle), the page has who's in it and a button
## to share the case.

## The page is CASES (the case, or the work order with none); WORK_ORDER and
## TABLES open it too (they were tabs). FIELD_NOTES: the work order links to it,
## and a floor's end opens on it. BOOK: the crew's books, from the Easy SQL button.
enum Page { WORK_ORDER, CASES, TABLES, FIELD_NOTES, BOOK }

## The page's words (Playtest fixes' one-page mock-up; drafts for Augustine's
## word-for-word OK with the PR that builds it).
const NEXT := "Next: %s"
const LOOK_AT := "Look at: %s"
const EVIDENCE := "Evidence"
const NOTHING_YET := "Nothing yet."
const THE_QUERY := "The query"
const EASY_SQL := "Easy SQL"
const QUERY_READY := "That's the whole query. Type it at the %s exactly as it reads here."
## Pointing at a line nothing on the page needs: nothing is written down.
const NOT_NEEDED := "Nothing the case needs. Nothing written down."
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
const OTHER_WAYS := "Other ways in: %d found"
const ENDINGS := "Endings"
const HIDDEN := "???"
const ENDING := "%s  -  Ending %d of %d"
const BACK_TO_CASE := "< Back to your case"
## Shown once on a case just solved, before the next one takes the page.
const FILED := "Case closed. Your next case is on this page."
## A side case, as one line under the case being worked on.
const ALSO := "Also looking into: %s  >"
const PIECE_FOUND_COLOR := Color(0.91, 0.69, 0.29)
const HIGHLIGHTER := Color(1.0, 0.93, 0.35, 0.55)  # the step to do now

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
## A side case picked from its line under the case in hand ("" for the page case).
var mark := ""
## The case the page is showing (after section_items), "" for the work order.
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


## Show `page`: WORK_ORDER and TABLES (once tabs) are the one page now.
func show_page(page: int) -> void:
	if page == Page.WORK_ORDER or page == Page.TABLES:
		page = Page.CASES
	_page = page as Page
	refresh()


func current_page() -> Page:
	return _page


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
	_show_spread(0)


## The pieces that make up a section, in reading order. Public for tests.
func section_items(page: int) -> Array[Control]:
	var game := get_node("/root/Game")
	match page:
		Page.CASES, Page.WORK_ORDER, Page.TABLES:
			return _case_items(game)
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
	if not end_of_level:
		items.append(_book_button(BACK_TO_CASE, "BackToCase", func(): _page = Page.CASES))
	if have.is_empty():
		items.append(NotebookArt.heading("Books"))
		items.append(NotebookArt.hand(BOOK_EMPTY, 24, NotebookArt.PENCIL))
	for book_id in Books.BOOKS:
		var had: Array = Books.book_chapter_ids(book_id).filter(func(c): return have.has(c))
		if not had.is_empty():
			items.append(NotebookArt.heading(Books.book_name(book_id)))
		for id in had:
			var ch := Books.chapter(id)
			items.append(_book_button("Ch. %d: %s" % [ch.number, ch.title], "Chapter_" + id, func(): book_chapter = id))
	items.append_array(_notes_items(game.notebook_notes, _huddling()))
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


## The notebook is one page (Augustine, 2026-12-11: "Players don't need all the
## tabs. They don't need the notes anymore. Just find pieces of evidence, find
## clues to the puzzle they're solving, and find pieces of queries"). The page is
## the case being worked on (Game.page_case): its question, the Next line (the one
## thing to find or do now, and where to look), the evidence found, and the query
## being built. Steps not reached yet stay hidden. With no case, the page is the
## work order. A case just solved keeps the page once, as its reward, and a side
## case is one line under the case in hand, until the floor's main case is done.
func _case_items(game: Node) -> Array[Control]:
	var items: Array[Control] = []
	var h := _huddling()
	if h:
		items.append_array(_huddle_items(h, game))
	var showing_id := shown_case(game)
	_shown_mark = showing_id
	if showing_id == "":
		items.append_array(_work_order_items(game))
	else:
		var c: Dictionary = game.case_info(showing_id)
		if c.get("fresh_solve", false) and showing:
			_solved_seen[c.id] = true
		items.append_array(case_page(game, c))
		if h and not c.clues.is_empty():
			items.append(_share_case_button(h, game, c.id))
	for side in game.notebook_cases:
		if side.open and not side.solved and side.get("optional", false) and side.id != showing_id:
			var id: String = side.id
			items.append(_case_button(ALSO % side.title, "Side_" + id, func(): mark = id))
	if mark != "":
		items.append(_case_button(BACK_TO_CASE, "BackToCase", func(): mark = ""))
	return items


## The work order, with the Easy SQL button under it: the page while there's no case.
func _work_order_items(game: Node) -> Array[Control]:
	var order: Array[Control] = WorkOrderForm.build(game.ticket(), book.left.size.y if book else 0.0)
	if not end_of_level:
		order.append(_easy_sql_button())
		order.append(_book_button(FIELD_NOTES_LINK, "FieldNotesLink", func(): _page = Page.FIELD_NOTES))
	return order


## The case the page shows ("" for the work order): the one picked from a side
## case's line, else one just solved while the crew is looking at it (its reward,
## filed when the notebook closes), else the page case (Game.page_case).
func shown_case(game: Node) -> String:
	if mark != "" and game.case_info(mark).get("open", false):
		return mark
	mark = ""
	var current: String = game.page_case()
	for c in game.notebook_cases:
		if c.open and c.get("fresh_solve", false) and (showing or current == ""):
			return c.id
	return current


## A case's page, top to bottom: its question; the Next line (under the task's
## title) and where to look, or once solved what was found; the evidence; the
## query; the Easy SQL button. The notebook held at a terminal shows the same.
func case_page(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var head := NotebookArt.heading(("[x]  " if c.solved else "") + str(c.title))
	head.name = "Question"
	items.append(head)
	if c.solved:
		items.append_array(_ending_items(game, c))
		items.append(NotebookArt.hand("Solved: " + str(c.how), 22))
		if c.get("fresh_solve", false):
			items.append(NotebookArt.hand(FILED, 22, NotebookArt.PENCIL))
	else:
		items.append_array(next_items(game, c.id))
	items.append_array(_evidence_items(game, c))
	if str(c.get("query", "")) != "":
		var q := NotebookArt.hand(THE_QUERY, 26)
		q.name = "QueryHead"
		items.append(q)
		items.append(_query_blocks(game, c))
		# Every word in: say so, and that it's typed as it reads (approved 2026-12-06).
		if not c.solved and c.get("assemble", true) and game.pieces_total(c.id) > 0 \
				and game.pieces_found(c.id) == game.pieces_total(c.id):
			var at_terminal: String = c.get("terminal", "")
			var ready := NotebookArt.hand(QUERY_READY % (at_terminal if at_terminal != "" else "terminal"), 22, NotebookArt.PENCIL)
			ready.name = "QueryReady"
			items.append(ready)
	if not end_of_level:
		items.append(_easy_sql_button())
	items.append_array(_route_items(game, c))
	return items


## The Next line for case `id`: the task's title in pencil over it, if it has
## one, then "Next: ..." marked over in highlighter, then where to look, and
## under it why the last thing pointed at wasn't the one (the slot's pencil note).
static func next_items(game: Node, id: String) -> Array[Control]:
	var items: Array[Control] = []
	var line: Dictionary = game.next_line() if game.page_case() == id else {}
	if line.is_empty():
		var step: Dictionary = game.case_step(id)
		if step.is_empty():
			return items
		line = step
	if str(line.get("title", "")) != "":
		var t := NotebookArt.hand(str(line.title), 22, NotebookArt.PENCIL)
		t.name = "TaskTitle"
		items.append(t)
	var next := NotebookArt.hand(NEXT % str(line.text), 26)
	next.name = "Next"
	next.set_meta("now", true)  # the step to do now
	next.add_theme_stylebox_override("normal", _highlighter())
	items.append(next)
	if str(line.get("where", "")) != "":
		var where := NotebookArt.hand(LOOK_AT % str(line.where), 22, NotebookArt.PENCIL)
		where.name = "LookAt"
		items.append(where)
	var b: Dictionary = game.case_info(id).get("blank", {})
	if b.get("filled", "") == "" and str(b.get("miss", "")) != "":
		var miss := NotebookArt.hand(str(b.miss), 20, NotebookArt.PENCIL)
		miss.name = "Miss"
		items.append(miss)
	return items


## Evidence: what's been found that the case needs. Each answer pointed at (with
## the query that put it on screen), each clue the case's papers gave, and the
## tables it needs that have turned up, with their columns.
func _evidence_items(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var head := NotebookArt.hand(EVIDENCE, 26)
	head.name = "EvidenceHead"
	items.append(head)
	var found := 0
	for b in c.get("answered", []):
		items.append_array(_slot_items(b))
		found += 1
	var b: Dictionary = c.get("blank", {})
	if not b.is_empty() and str(b.get("filled", "")) != "":
		items.append_array(_slot_items(b))
		found += 1
	var h := _huddling()
	for k in c.get("clues", []):
		items.append(_clue_item(k.text, k.from, NotesHuddle.clue_item(c, k.text, k.from) if h else {}))
		found += 1
	for w in game.notebook_written:  # what the floor wrote in for it (a handwritten sticky's clue)
		if str(w.get("case", "")) == str(c.id):
			items.append(_clue_item(str(w.text), str(w.get("label", "")), NotesHuddle.note_item(game, w) if h else {}))
			found += 1
	var tables := _case_tables(game, c)
	found += tables.size()
	items.append_array(tables)
	if found == 0:
		var none := NotebookArt.hand(NOTHING_YET, 22, NotebookArt.PENCIL)
		none.name = "NothingYet"
		items.append(none)
	return items


## The tables a case needs that this player has found, each with the columns
## found so far.
func _case_tables(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	for t in c.get("tables", []):
		if game.notebook_tables.has(t):
			var card := NotebookArt.table_card(t, game.notebook_tables[t])
			card.name = "CaseTable"
			items.append(card)
	return items


## The one button that opens the crew's books (Easy SQL and the rest).
func _easy_sql_button() -> Button:
	var b := _book_button(EASY_SQL, "EasySQL", func(): _page = Page.BOOK)
	b.tooltip_text = "Open the crew's books"
	return b


## A stroke of yellow highlighter behind a line.
static func _highlighter() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = HIGHLIGHTER
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	return sb


## A task's details, in pencil under its title until it's ticked (the work order's
## crew notes): what to do, where the title says how it feels.
static func task_details(text: String) -> Label:
	var l := NotebookArt.hand("      " + text, 20, NotebookArt.PENCIL)
	l.name = "Details"
	return l


## The case's query as blocks put together: its fixed words outlined, and each
## piece a filled block once found, or a dashed blank named for what goes there
## ("table", "number") until then. A case that doesn't assemble (Game.set_assemble)
## keeps every piece blank. The whole query so far is the blocks' "query" meta.
func _query_blocks(game: Node, c: Dictionary) -> Control:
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
		for i in c.pieces.size():
			if c.pieces[i].id == m.get_string(1):
				flow.add_child(_piece_block(i + 1, c.pieces[i], quoted, assemble))
		at = m.get_end() + (1 if quoted else 0)
	_literal_blocks(flow, q.substr(at))
	return flow


## A query's fixed words as outlined blocks; a hint's own blank in them
## (enter_column_name) is a dashed blank: nothing to find for it.
func _literal_blocks(flow: Control, text: String) -> void:
	var at := 0
	for m in RegEx.create_from_string("\\benter_[a-z_]+").search_all(text):
		_add_block(flow, text.substr(at, m.get_start() - at))
		flow.add_child(_blank_block(blank_name(m.get_string())))
		at = m.get_end()
	_add_block(flow, text.substr(at))


func _add_block(flow: Control, text: String) -> void:
	text = text.strip_edges()
	if text != "":
		flow.add_child(_block(NotebookArt.code(text, 18), Color(0, 0, 0, 0), false))


## What a missing piece's blank is called on the page: its hint's name for the
## blank without "enter_" or "_name" ("table" for enter_table_name), else a word.
static func blank_name(blank: String) -> String:
	if not blank.begins_with("enter_"):
		return "word"
	return blank.trim_prefix("enter_").trim_suffix("_name").replace("_", " ")


## Piece `n`'s block: its value once found, else a dashed blank. No number on
## it: a found piece shows only its value (Augustine, 2026-12-12).
func _piece_block(n: int, p: Dictionary, quoted: bool, assemble: bool) -> Control:
	var shown: bool = p.found and assemble
	var block: Control
	if shown:
		var value := NotebookArt.code("'%s'" % str(p.value) if quoted else str(p.value), 18, Color(0.1, 0.1, 0.12))
		block = _block(value, PIECE_FOUND_COLOR, true)
	else:
		block = _blank_block(blank_name(str(p.get("blank", ""))), quoted)
	block.name = "Piece%d" % n
	block.set_meta("found", shown)
	return block


## A blank in the query: a dashed outline round what goes there, in pencil.
static func _blank_block(what: String, quoted := false) -> PanelContainer:
	var p := _block(NotebookArt.hand("'%s'" % what if quoted else what, 20, NotebookArt.PENCIL), Color(0, 0, 0, 0), true)
	p.name = "Blank"
	p.set_meta("dashed", true)
	p.draw.connect(_dash.bind(p))
	return p


## Draw a dashed outline round `p`.
static func _dash(p: Control) -> void:
	var r := Rect2(Vector2(1, 1), p.size - Vector2(2, 2))
	var color := Color(NotebookArt.PENCIL, 0.9)
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		p.draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, 6.0)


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


## The other ways in and endings: each one found (this run, or on an earlier
## one) by name, the rest as ???.
func _route_items(game: Node, c: Dictionary) -> Array[Control]:
	var items: Array[Control] = []
	var routes: Array = c.get("routes", [])
	if not routes.is_empty():
		var found := routes.filter(func(r): return r.found or game.ever_found("route:%s:%s" % [c.id, r.id]))
		if found.is_empty():
			routes = []  # nothing to show until one's found: no "0 found" and a row of ???
		else:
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


## A press on the page (a side case's line, back): do it, then redraw the page.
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


## An answer pointed at, as evidence: the slot's question and what was written
## in, with the query that put it on screen and, in co-op, who found it. One just
## filled is written in as you watch.
func _slot_items(b: Dictionary) -> Array[Control]:
	var line := HFlowContainer.new()  # the answer drops under the question if it won't fit beside it
	line.name = "Blank"
	line.add_theme_constant_override("h_separation", 10)
	var question := NotebookArt.hand(b.prompt if str(b.prompt).ends_with(":") else b.prompt + ":", 24)
	var answer := NotebookArt.hand(b.filled, 24)
	answer.name = "Answer"
	for l in [question, answer]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.add_child(l)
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


## One clue: the clue itself, wrapped to the page, with where it came from in
## pencil. A hint keeps its lines, in typewriter text like the screen it came from.
## In a huddle, `share` is what its "+ share" chip sends.
func _clue_item(text: String, from: String, share: Dictionary = {}) -> Control:
	var box := VBoxContainer.new()
	box.name = "Clue"
	box.add_theme_constant_override("separation", 0)
	var line: Label = NotebookArt.code(text, 15) if text.contains("\n") else NotebookArt.hand(text, 22)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(line)
	if from != "":
		box.add_child(NotebookArt.hand(from, 18, NotebookArt.PENCIL))
	if not share.is_empty():
		box.add_child(_share_chip(_huddling(), share))
	return box


## The sticky notes found, with what each teaches: kept with the books.
func _notes_items(ids: Array, h: NotesHuddle = null) -> Array[Control]:
	var items: Array[Control] = []
	if ids.is_empty():
		return items
	items.append(NotebookArt.heading("Sticky notes"))
	for id in ids:
		var n := StickyNotes.get_note(id)
		items.append(NotebookArt.sticky(n.title, n.syntax, n.example))
		items.append(NotebookArt.hand(n.what, 22))
		if h:
			items.append(_share_chip(h, NotesHuddle.sticky_item(id)))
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
