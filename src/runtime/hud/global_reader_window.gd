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

const ROW_PAGE: int = 150

var title := HudStyle.label("Global Reader", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var next_unread_button := Button.new()
var catchup_button := Button.new()
var refresh_button := Button.new()
var tabs_row := HFlowContainer.new()
var board_row := HBoxContainer.new()
var mode_unread_button := Button.new()
var mode_recent_button := Button.new()
var mode_all_button := Button.new()
var board_query := LineEdit.new()
var board_go := Button.new()
var help_row := HBoxContainer.new()
var help_input := LineEdit.new()
var help_go := Button.new()
var split := BoxContainer.new()
var index_col := VBoxContainer.new()
var index_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var index_scroll := ScrollContainer.new()
var index_box := VBoxContainer.new()
var pane := ReaderPane.new()

var tab_buttons: Dictionary = {}
var state: TextReaderState = null
var active_section: String = "news"
var selected_post: int = -1
var selected_doc_id: String = ""
var visible_row_limit: int = ROW_PAGE
var _scroll_to_selected: bool = false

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

	board_row.name = "BoardControls"
	board_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(board_row)

	HudStyle.window_button(mode_unread_button, "Unread")
	mode_unread_button.toggle_mode = true
	mode_unread_button.tooltip_text = "List unread posts on this board"
	mode_unread_button.pressed.connect(func() -> void: _request_board_mode("unread"))
	board_row.add_child(mode_unread_button)

	HudStyle.window_button(mode_recent_button, "Recent")
	mode_recent_button.toggle_mode = true
	mode_recent_button.tooltip_text = "List 20 most recent posts"
	mode_recent_button.pressed.connect(func() -> void: _request_board_mode("tail"))
	board_row.add_child(mode_recent_button)

	HudStyle.window_button(mode_all_button, "All")
	mode_all_button.toggle_mode = true
	mode_all_button.tooltip_text = "List full board history including archived posts"
	mode_all_button.pressed.connect(func() -> void: _request_board_mode("all"))
	board_row.add_child(mode_all_button)

	board_query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_query.custom_minimum_size.x = 120.0
	board_query.placeholder_text = "#number, tail N, or search…"
	board_query.tooltip_text = "Enter post number, tail count, or search words"
	board_query.text_submitted.connect(func(_text: String) -> void: _submit_board_query())
	board_row.add_child(board_query)

	HudStyle.window_button(board_go, "Go", &"primary")
	board_go.tooltip_text = "Open post number or search this board"
	board_go.pressed.connect(_submit_board_query)
	board_row.add_child(board_go)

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

	index_col.name = "IndexColumn"
	index_col.custom_minimum_size = Vector2(220.0, 140.0)
	index_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	index_col.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	split.add_child(index_col)

	index_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	index_col.add_child(index_status)

	index_scroll.name = "IndexScroll"
	index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	index_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	index_col.add_child(index_scroll)

	index_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	index_scroll.add_child(index_box)

	pane.command_requested.connect(func(cmd: String) -> void: command_requested.emit(cmd))
	pane.step_post_requested.connect(_step_post)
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
		_sync_section_controls()
		if visible and active_section in TextReaderState.GLOBAL_BOARDS:
			rebuild_index())
	state.board_list_updated.connect(func(scope: String, section: String, _posts: Array[Dictionary], _header: String) -> void:
		if scope == TextReaderState.SCOPE_GLOBAL and section == active_section:
			var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section)
			if not bool(meta.get("paging", false)) and state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section).size() <= ROW_PAGE:
				visible_row_limit = ROW_PAGE
			_sync_section_controls()
			rebuild_index()
			_sync_post_nav())
	state.document_opened.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_GLOBAL:
			var sec: String = str(doc.get("section", "viewed"))
			if sec in SECTIONS:
				active_section = sec
			selected_doc_id = str(doc.get("id", ""))
			var post_num: int = int(doc.get("post_number", -1))
			if post_num > 0:
				selected_post = post_num
			_ensure_selected_visible()
			_sync_section_controls()
			rebuild_index()
			pane.show_document(doc)
			_sync_post_nav())
	state.document_updated.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_GLOBAL and str(doc.get("id", "")) == selected_doc_id:
			pane.show_document(doc)
			_sync_post_nav())
	state.pager_changed.connect(func(active: bool, prompt: String, pct: int, narrow: bool) -> void:
		if active and state.pager_scope != TextReaderState.SCOPE_GLOBAL:
			return
		var ctx_label: String = ""
		if active and state.pager_kind == "board_list":
			var sec_name: String = str(SECTION_LABELS.get(state.pager_section, "Board"))
			var loaded: int = state.posts_for(TextReaderState.SCOPE_GLOBAL, state.pager_section).size()
			ctx_label = "Loading %s list · %d posts" % [sec_name, loaded]
		pane.set_pager(active, prompt, pct, narrow, ctx_label))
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
	_sync_post_nav()

func close() -> void:
	pane.stop_auto_load()
	visible = false
	closed.emit()

func select_section(section: String) -> void:
	if not section in SECTIONS:
		return
	pane.stop_auto_load()
	active_section = section
	selected_doc_id = ""
	selected_post = -1
	visible_row_limit = ROW_PAGE
	_sync_section_controls()
	rebuild_index()
	if state != null:
		var docs: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_GLOBAL, active_section)
		if not docs.is_empty():
			selected_doc_id = str(docs[0].get("id", ""))
			selected_post = int(docs[0].get("post_number", -1))
			pane.show_document(docs[0])
		else:
			pane.show_empty("No entries in %s yet" % str(SECTION_LABELS[active_section]))
	_sync_post_nav()

func refresh_section() -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var mode: String = "unread"
		if state != null:
			mode = str(state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section).get("mode", "unread"))
		if mode == "tail":
			command_requested.emit("%s tail 20" % active_section)
		elif mode == "all":
			command_requested.emit("%s whole" % active_section)
		else:
			command_requested.emit(active_section)
	elif active_section == "help":
		var topic: String = help_input.text.strip_edges()
		command_requested.emit("help" if topic.is_empty() else "help " + topic)

func fit_room(room: Vector2) -> void:
	split.vertical = room.x < HudStyle.NARROW_WIDTH
	index_col.custom_minimum_size.x = 260.0 if not split.vertical else 0.0

func rebuild_index() -> void:
	for child: Node in index_box.get_children():
		index_box.remove_child(child)
		child.queue_free()
	if state == null:
		index_status.text = ""
		index_status.visible = false
		return
	var rows_added: int = 0
	var selected_btn: Button = null
	var list_meta: Dictionary = {}
	var posts: Array[Dictionary] = []
	if active_section in TextReaderState.GLOBAL_BOARDS:
		list_meta = state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section)
		posts = state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section)
		var shown_count: int = mini(posts.size(), visible_row_limit)
		for row_idx: int in range(shown_count):
			var row: Dictionary = posts[row_idx]
			var num: int = int(row.get("number", 0))
			var btn: Button = ReaderPane.build_post_button(row, selected_post)
			btn.pressed.connect(_open_post.bind(num))
			index_box.add_child(btn)
			if num == selected_post:
				selected_btn = btn
			rows_added += 1
		if posts.size() > shown_count:
			var more_btn := Button.new()
			HudStyle.window_button(more_btn, "Show %d more (%d hidden)" % [mini(ROW_PAGE, posts.size() - shown_count), posts.size() - shown_count])
			more_btn.tooltip_text = "Render more posts from this listing"
			more_btn.pressed.connect(func() -> void:
				visible_row_limit += ROW_PAGE
				rebuild_index())
			index_box.add_child(more_btn)
	var docs: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_GLOBAL, active_section)
	for doc: Dictionary in docs:
		var doc_num: int = int(doc.get("post_number", -1))
		if doc_num > 0 and ReaderPane.index_of_post(posts, doc_num) >= 0:
			continue
		var doc_id: String = str(doc.get("id", ""))
		var btn := Button.new()
		HudStyle.window_button(btn, str(doc.get("title", "Document")), &"primary" if doc_id == selected_doc_id else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(_select_doc.bind(doc_id, doc))
		index_box.add_child(btn)
		rows_added += 1
	_update_index_status(posts, docs, list_meta)
	if rows_added == 0:
		var note: String = str(list_meta.get("empty_note", ""))
		var empty_msg: String = note if not note.is_empty() else (
			"Click Unread, Recent, or All to list posts" if active_section in TextReaderState.GLOBAL_BOARDS else "No opened items yet")
		var empty := HudStyle.text(empty_msg, HudStyle.SMALL_SIZE, &"text_dim")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		index_box.add_child(empty)
	if _scroll_to_selected and selected_btn != null:
		_scroll_to_selected = false
		index_scroll.ensure_control_visible.call_deferred(selected_btn)

func _open_post(num: int) -> void:
	if num <= 0:
		return
	selected_post = num
	_sync_post_nav()
	command_requested.emit("%s %d" % [active_section, num])

func _select_doc(doc_id: String, doc: Dictionary) -> void:
	selected_doc_id = doc_id
	selected_post = int(doc.get("post_number", -1))
	pane.show_document(doc)
	_sync_post_nav()

func _request_board_mode(mode: String) -> void:
	if not active_section in TextReaderState.GLOBAL_BOARDS:
		return
	pane.stop_auto_load()
	visible_row_limit = ROW_PAGE
	if mode == "tail":
		command_requested.emit("%s tail 20" % active_section)
	elif mode == "all":
		command_requested.emit("%s whole" % active_section)
	else:
		command_requested.emit(active_section)

func _submit_board_query() -> void:
	if not active_section in TextReaderState.GLOBAL_BOARDS:
		return
	var clean: String = board_query.text.strip_edges()
	if clean.is_empty():
		return
	if clean.begins_with("#"):
		clean = clean.substr(1).strip_edges()
	if clean.is_valid_int():
		_open_post(int(clean))
		return
	var lower: String = clean.to_lower()
	pane.stop_auto_load()
	visible_row_limit = ROW_PAGE
	if lower == "tail" or lower.begins_with("tail "):
		command_requested.emit("%s %s" % [active_section, clean])
	else:
		command_requested.emit("%s search %s" % [active_section, clean])

func _step_post(delta: int) -> void:
	if state == null or not active_section in TextReaderState.GLOBAL_BOARDS:
		return
	var posts: Array[Dictionary] = state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section)
	var next_num: int = ReaderPane.step_post_target(posts, selected_post, delta)
	if next_num <= 0:
		return
	_scroll_to_selected = true
	selected_post = next_num
	_ensure_selected_visible()
	rebuild_index()
	_open_post(next_num)

func _ensure_selected_visible() -> void:
	if state == null or selected_post <= 0 or not active_section in TextReaderState.GLOBAL_BOARDS:
		return
	var idx: int = ReaderPane.index_of_post(state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section), selected_post)
	if idx >= visible_row_limit:
		visible_row_limit = idx + ROW_PAGE

func _sync_post_nav() -> void:
	if state == null or not active_section in TextReaderState.GLOBAL_BOARDS or selected_post <= 0:
		pane.set_post_nav(false, false, false, "")
		return
	ReaderPane.sync_pane_nav(pane, state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section), selected_post)

func _update_index_status(posts: Array[Dictionary], docs: Array[Dictionary], list_meta: Dictionary) -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var mode_label: String = str(list_meta.get("label", "Unread"))
		var paging: bool = bool(list_meta.get("paging", false))
		var unread_count: int = int(state.global_unread.get(active_section, 0))
		if posts.is_empty():
			if str(list_meta.get("mode", "unread")) == "unread":
				index_status.text = "%d unread — try Recent or All" % unread_count
			else:
				index_status.text = "0 posts · %s" % mode_label
		else:
			var suffix: String = " · loading…" if paging else ""
			index_status.text = "%d posts · %s%s" % [posts.size(), mode_label, suffix]
		index_status.visible = true
	else:
		index_status.text = "%d saved" % docs.size() if not docs.is_empty() else ""
		index_status.visible = not index_status.text.is_empty()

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
	board_row.visible = is_board
	if is_board and state != null:
		var mode: String = str(state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section).get("mode", "unread"))
		mode_unread_button.set_pressed_no_signal(mode == "unread")
		mode_recent_button.set_pressed_no_signal(mode == "tail")
		mode_all_button.set_pressed_no_signal(mode == "all")
	refresh_button.disabled = active_section == "viewed"
	refresh_button.tooltip_text = "Viewed texts arrive automatically when examined" if refresh_button.disabled else "List entries for %s" % str(SECTION_LABELS.get(active_section, active_section))
	help_row.visible = active_section == "help"

func _ask_help(topic: String) -> void:
	var clean: String = topic.strip_edges()
	command_requested.emit("help" if clean.is_empty() else "help " + clean)

func repaint() -> void:
	HudStyle.tint(title, &"title")
	HudStyle.tint(index_status, &"text_dim")
