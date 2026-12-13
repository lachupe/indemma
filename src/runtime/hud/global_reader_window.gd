class_name GlobalReaderWindow
extends PanelContainer

signal closed
signal command_requested(command: String)

const SECTIONS: PackedStringArray = ["news", "justice", "faq", "help", "viewed"]
const SECTION_LABELS: Dictionary = {
	"news": "News",
	"justice": "Justice",
	"faq": "FAQ",
	"help": "Help",
	"viewed": "Viewed & Maps",
}

var title := HudStyle.label("Global Reader", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var next_unread_button := Button.new()
var catchup_button := Button.new()
var refresh_button := Button.new()
var tabs_row := HFlowContainer.new()
var help_row := HBoxContainer.new()
var help_input := LineEdit.new()
var help_go := Button.new()
var split := BoxContainer.new()
var index_scroll := ScrollContainer.new()
var index_box := VBoxContainer.new()
var pane := ReaderPane.new()

var tab_buttons: Dictionary = {}
var state: TextReaderState = null
var active_section: String = "news"
var selected_post: int = -1
var selected_doc_id: String = ""

func _init() -> void:
	name = "GlobalReaderWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"workspace", true)
	HudStyle.on_theme(self, repaint)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(frame)

	HudStyle.window_button(next_unread_button, "Next unread")
	next_unread_button.tooltip_text = "Read next unread post on current board"
	next_unread_button.pressed.connect(func() -> void:
		if active_section in TextReaderState.GLOBAL_BOARDS:
			command_requested.emit("%s next" % active_section))

	HudStyle.window_button(catchup_button, "Catch up")
	catchup_button.tooltip_text = "Mark unread posts on current board caught up"
	catchup_button.pressed.connect(func() -> void:
		if active_section in TextReaderState.GLOBAL_BOARDS:
			command_requested.emit("%s catchup" % active_section))

	HudStyle.window_button(refresh_button, "Refresh")
	refresh_button.tooltip_text = "List posts for current board"
	refresh_button.pressed.connect(refresh_section)

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	frame.add_child(HudStyle.window_head(title, close, [next_unread_button, catchup_button, refresh_button], close_button))

	tabs_row.name = "SectionTabs"
	tabs_row.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	tabs_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	frame.add_child(tabs_row)
	for sec: String in SECTIONS:
		var btn := Button.new()
		HudStyle.window_button(btn, str(SECTION_LABELS[sec]))
		btn.name = "Tab_" + sec.capitalize()
		btn.toggle_mode = true
		btn.pressed.connect(select_section.bind(sec))
		tabs_row.add_child(btn)
		tab_buttons[sec] = btn

	help_row.name = "HelpSearch"
	help_row.visible = false
	help_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(help_row)
	help_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_input.placeholder_text = "Help topic…"
	help_input.text_submitted.connect(func(topic: String) -> void: _ask_help(topic))
	help_row.add_child(help_input)
	HudStyle.window_button(help_go, "Look up", &"primary")
	help_go.tooltip_text = "Send help lookup for this topic"
	help_go.pressed.connect(func() -> void: _ask_help(help_input.text))
	help_row.add_child(help_go)

	split.name = "SplitBody"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", HudStyle.GAP)
	frame.add_child(split)

	index_scroll.name = "IndexScroll"
	index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	index_scroll.custom_minimum_size = Vector2(220.0, 140.0)
	index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(index_scroll)

	index_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	index_scroll.add_child(index_box)

	pane.command_requested.connect(func(cmd: String) -> void: command_requested.emit(cmd))
	pane.topic_clicked.connect(func(topic: String) -> void:
		select_section("help")
		help_input.text = topic
		_ask_help(topic))
	split.add_child(pane)

	_sync_section_controls()
	pane.show_empty("Choose a section or request a board listing")

func bind(source: TextReaderState) -> void:
	state = source
	if state == null:
		return
	state.global_unread_changed.connect(func(_counts: Dictionary) -> void:
		_sync_section_controls())
	state.board_list_updated.connect(func(scope: String, section: String, _posts: Array[Dictionary], _header: String) -> void:
		if scope == TextReaderState.SCOPE_GLOBAL and section == active_section:
			rebuild_index())
	state.document_opened.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_GLOBAL:
			var sec: String = str(doc.get("section", "viewed"))
			if sec in SECTIONS:
				active_section = sec
			selected_doc_id = str(doc.get("id", ""))
			_sync_section_controls()
			rebuild_index()
			pane.show_document(doc))
	state.document_updated.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_GLOBAL and str(doc.get("id", "")) == selected_doc_id:
			pane.show_document(doc))
	state.pager_changed.connect(func(active: bool, prompt: String, pct: int, narrow: bool) -> void:
		pane.set_pager(active, prompt, pct, narrow))
	_sync_section_controls()
	rebuild_index()

func open_section(section: String = "") -> void:
	if not section.is_empty() and section in SECTIONS:
		active_section = section
	open()

func open() -> void:
	if visible:
		DialogStack.raise(self)
	else:
		show()
	_sync_section_controls()
	rebuild_index()

func close() -> void:
	visible = false
	closed.emit()

func select_section(section: String) -> void:
	if not section in SECTIONS:
		return
	active_section = section
	selected_doc_id = ""
	_sync_section_controls()
	rebuild_index()
	if state != null:
		var docs: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_GLOBAL, active_section)
		if not docs.is_empty():
			selected_doc_id = str(docs[0].get("id", ""))
			pane.show_document(docs[0])
		else:
			pane.show_empty("No entries in %s yet" % str(SECTION_LABELS[active_section]))

func refresh_section() -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		command_requested.emit(active_section)
	elif active_section == "help":
		var topic: String = help_input.text.strip_edges()
		command_requested.emit("help" if topic.is_empty() else "help " + topic)

func fit_room(room: Vector2) -> void:
	split.vertical = room.x < HudStyle.NARROW_WIDTH
	index_scroll.custom_minimum_size.x = 260.0 if not split.vertical else 0.0

func rebuild_index() -> void:
	for child: Node in index_box.get_children():
		index_box.remove_child(child)
		child.queue_free()
	if state == null:
		return
	var rows_added: int = 0
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var posts: Array[Dictionary] = state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section)
		for row: Dictionary in posts:
			var num: int = int(row.get("number", 0))
			var marker: String = "* " if bool(row.get("unread", false)) else ""
			var label_text: String = "%s#%d %s" % [marker, num, str(row.get("title", ""))]
			var btn := Button.new()
			HudStyle.window_button(btn, label_text, &"primary" if num == selected_post else &"")
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.clip_text = true
			var author: String = str(row.get("author", ""))
			if not author.is_empty():
				btn.tooltip_text = "%s · %s" % [author, str(row.get("date", ""))]
			btn.pressed.connect(_open_post.bind(num))
			index_box.add_child(btn)
			rows_added += 1
	var docs: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_GLOBAL, active_section)
	for doc: Dictionary in docs:
		var doc_id: String = str(doc.get("id", ""))
		var btn := Button.new()
		HudStyle.window_button(btn, str(doc.get("title", "Document")), &"primary" if doc_id == selected_doc_id else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(_select_doc.bind(doc_id, doc))
		index_box.add_child(btn)
		rows_added += 1
	if rows_added == 0:
		var empty := HudStyle.text("Click Refresh to list posts" if active_section in TextReaderState.GLOBAL_BOARDS else "No opened items yet",
			HudStyle.SMALL_SIZE, &"text_dim")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		index_box.add_child(empty)

func _open_post(num: int) -> void:
	selected_post = num
	command_requested.emit("%s read %d" % [active_section, num])

func _select_doc(doc_id: String, doc: Dictionary) -> void:
	selected_doc_id = doc_id
	pane.show_document(doc)

func _sync_section_controls() -> void:
	var counts: Dictionary = state.global_unread if state != null else {}
	for sec: String in SECTIONS:
		var btn: Button = tab_buttons.get(sec)
		if btn == null:
			continue
		var base_label: String = str(SECTION_LABELS[sec])
		var unread: int = int(counts.get(sec, 0)) if sec in TextReaderState.GLOBAL_BOARDS else 0
		btn.text = "%s (%d)" % [base_label, unread] if unread > 0 else base_label
		btn.set_pressed_no_signal(sec == active_section)
	var is_board: bool = active_section in TextReaderState.GLOBAL_BOARDS
	next_unread_button.visible = is_board
	catchup_button.visible = is_board
	refresh_button.disabled = active_section == "viewed"
	refresh_button.tooltip_text = "Viewed texts arrive automatically when examined" if refresh_button.disabled else "List entries for %s" % str(SECTION_LABELS.get(active_section, active_section))
	help_row.visible = active_section == "help"

func _ask_help(topic: String) -> void:
	var clean: String = topic.strip_edges()
	command_requested.emit("help" if clean.is_empty() else "help " + clean)

func repaint() -> void:
	HudStyle.tint(title, &"title")
