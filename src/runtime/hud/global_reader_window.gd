class_name GlobalReaderWindow
extends PanelContainer

signal closed
signal command_requested(command: String)

const SECTIONS: PackedStringArray = ["news", "justice", "faq", "help", "maps", "weather", "war", "viewed"]
const SECTION_LABELS: Dictionary[String, String] = {
	"news": "News",
	"justice": "Justice",
	"faq": "FAQ",
	"help": "Help",
	"maps": "Maps",
	"weather": "Weather",
	"war": "War",
	"viewed": "Viewed",
}

const ROW_PAGE: int = 150
const VERTICAL_MARGIN: float = 24.0
const MAPS_ACTIONS: Array = [
	["Local", "map", "Show nearby room ASCII map"],
	["World", "map global", "Show global Arda ASCII map"],
	["Darkness", "map global darkness", "Show the world map with the Darkness (map global darkness)"],
]
const WEATHER_ACTIONS: Array = [
	["Local", "weather local", "Show local weather report"],
	["World", "weather global", "Show global weather map"],
	["Fog", "weather fog", "Show the areas of light and thick fog"],
]
const WAR_FIRST_TOPIC: String = "warlords"
const WAR_TOPIC_LABELS: Dictionary[String, String] = {
	"warlords": "Warlords",
	"warshared": "Joint list",
	"conquerors": "Conquerors",
	"explorers": "Explorers",
	"war": "War",
}
const NEWS_WINDOW_TITLE: String = "News, help & maps"

var shell := WindowShell.new()
var title: Label = null
var close_button: Button = null
var refresh_button: Button = null
var next_unread_button := Button.new()
var catchup_button := Button.new()
var mode_unread_button := Button.new()
var mode_recent_button := Button.new()
var mode_all_button := Button.new()
var board_query := LineEdit.new()
var board_go := Button.new()
var help_input := LineEdit.new()
var help_viewer_button := Button.new()
var help_go := Button.new()
var help_subjects_button := Button.new()
var maps_row := HBoxContainer.new()
var weather_row := HBoxContainer.new()
var war_tabs := TabBar.new()
var body := VBoxContainer.new()
var split := BoxContainer.new()
var index_col := VBoxContainer.new()
var index_head := HBoxContainer.new()
var index_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var sort_button := Button.new()
var index_scroll := ScrollContainer.new()
var index_box := VBoxContainer.new()
var pane := ReaderPane.new()

var state: TextReaderState = null
var queries: DialogQueries = null
var active_section: String = "news"
var selected_post: int = -1
var selected_doc_id: String = ""
var visible_row_limit: int = ROW_PAGE
var newest_first: bool = true
var _scroll_to_selected: bool = false
var _last_map_cmd: String = "map"
var _last_weather_cmd: String = "weather local"
var war_topic: String = WAR_FIRST_TOPIC
var _left_war_topics: Dictionary[String, bool] = {}
var _war_request_topic: String = ""
var _pending_war_topic: String = ""

func _init() -> void:
	HeldNodes.own(self)
	name = "GlobalReaderWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"workspace", true)
	WindowPlace.set_full_height(self, VERTICAL_MARGIN)
	HudStyle.on_theme(self, repaint)

	add_child(shell)
	shell.configure(NEWS_WINDOW_TITLE, &"workspace", true)
	title = shell.title_label
	close_button = shell.close_button
	refresh_button = shell.refresh_button
	shell.refresh_requested.connect(refresh_section)
	shell.close_requested.connect(close)
	shell.reset_position_requested.connect(_on_reset_position)
	shell.tab_selected.connect(_on_tab_selected)

	var tab_specs: Array[Dictionary] = []
	for sec: String in SECTIONS:
		tab_specs.append({"id": sec, "label": SECTION_LABELS[sec]})
	shell.set_tabs(tab_specs, active_section)

	HudStyle.window_button(next_unread_button, "Next unread")
	next_unread_button.name = "NextUnread"
	next_unread_button.tooltip_text = "Read next unread post on current board"
	next_unread_button.pressed.connect(_on_next_unread_pressed)

	HudStyle.window_button(catchup_button, "Catch up")
	catchup_button.name = "CatchUp"
	catchup_button.tooltip_text = "Mark unread posts on current board caught up"
	catchup_button.pressed.connect(_on_catchup_pressed)

	HudStyle.window_button(mode_unread_button, "Unread")
	mode_unread_button.toggle_mode = true
	mode_unread_button.tooltip_text = "List unread posts on this board"
	mode_unread_button.pressed.connect(_request_board_mode.bind("unread"))

	HudStyle.window_button(mode_recent_button, "Recent")
	mode_recent_button.toggle_mode = true
	mode_recent_button.tooltip_text = "List 20 most recent posts"
	mode_recent_button.pressed.connect(_request_board_mode.bind("tail"))

	HudStyle.window_button(mode_all_button, "All")
	mode_all_button.toggle_mode = true
	mode_all_button.tooltip_text = "List full board history including archived posts"
	mode_all_button.pressed.connect(_request_board_mode.bind("all"))

	board_query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_query.custom_minimum_size.x = 120.0
	board_query.clear_button_enabled = true
	board_query.placeholder_text = "Post number or words to search…"
	board_query.tooltip_text = "A number opens that post, words search this board, tail 50 lists the last 50"
	board_query.text_submitted.connect(_on_board_query_submitted)

	HudStyle.window_button(board_go, "Go", &"primary")
	board_go.tooltip_text = "Open post number or search this board"
	board_go.pressed.connect(_submit_board_query)

	help_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_input.clear_button_enabled = true
	help_input.placeholder_text = "Help topic…"
	help_input.tooltip_text = "Type a help topic name to look up"
	help_input.text_submitted.connect(_ask_help)
	HudStyle.window_button(help_viewer_button, "In viewer")
	help_viewer_button.toggle_mode = true
	help_viewer_button.tooltip_text = "Ask MUME to send the topic to its viewer (help -v)"
	HudStyle.window_button(help_go, "Look up", &"primary")
	help_go.tooltip_text = "Send help lookup for this topic"
	help_go.pressed.connect(_on_help_go_pressed)
	HudStyle.window_button(help_subjects_button, "Subjects")
	help_subjects_button.tooltip_text = "List all MUME help subjects"
	help_subjects_button.pressed.connect(_on_help_subjects_pressed)

	maps_row.name = "MapsQuickRow"
	maps_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	_populate_quick_row(maps_row, MAPS_ACTIONS, &"maps")

	weather_row.name = "WeatherQuickRow"
	weather_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	_populate_quick_row(weather_row, WEATHER_ACTIONS, &"weather")

	body.name = "ReaderBody"
	body.add_theme_constant_override("separation", HudStyle.GAP_ROW)

	war_tabs.name = "WarTabs"
	war_tabs.focus_mode = Control.FOCUS_NONE
	war_tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	for topic: String in WAR_TOPIC_LABELS:
		war_tabs.add_tab(WAR_TOPIC_LABELS[topic])
	war_tabs.tab_clicked.connect(_on_war_tab_clicked)
	body.add_child(war_tabs)

	split.name = "SplitBody"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", HudStyle.GAP)
	shell.set_body_single(body)
	body.add_child(split)

	index_col.name = "IndexColumn"
	index_col.custom_minimum_size = Vector2(220.0, 140.0)
	index_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	index_col.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	split.add_child(index_col)

	index_head.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	index_col.add_child(index_head)
	index_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	index_head.add_child(index_status)
	HudStyle.window_button(sort_button, "Newest")
	sort_button.toggle_mode = true
	sort_button.button_pressed = true
	sort_button.tooltip_text = "Show oldest posts first"
	sort_button.toggled.connect(_on_sort_toggled)
	index_head.add_child(sort_button)

	index_scroll.name = "IndexScroll"
	index_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	index_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	index_col.add_child(index_scroll)

	index_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	index_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	index_scroll.add_child(index_box)

	pane.command_requested.connect(_on_pane_command)
	pane.step_post_requested.connect(_step_post)
	pane.topic_clicked.connect(_on_topic_clicked)
	split.add_child(pane)

	_sync_section_controls()
	pane.show_empty("Choose a section or request a board listing")

func _populate_quick_row(row: HBoxContainer, actions: Array, group: StringName) -> void:
	for entry: Array in actions:
		var qbtn := Button.new()
		HudStyle.window_button(qbtn, str(entry[0]))
		qbtn.tooltip_text = str(entry[2])
		var qcmd: String = str(entry[1])
		qbtn.pressed.connect(_on_quick_action.bind(group, qcmd))
		row.add_child(qbtn)

func _on_quick_action(group: StringName, cmd: String) -> void:
	if group == &"maps":
		_last_map_cmd = cmd
	elif group == &"weather":
		_last_weather_cmd = cmd
	command_requested.emit(cmd)

func _on_reset_position() -> void:
	WindowFrame.forget(self)
	shell.set_reset_visible(false)

func _on_tab_selected(sec: String) -> void:
	select_section(sec)

func _on_next_unread_pressed() -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var number: int = state.next_unread(active_section) if state != null else -1
		command_requested.emit("%s %s" % [active_section, str(number) if number > 0 else "next"])

func _on_catchup_pressed() -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		command_requested.emit("%s catchup" % active_section)

func _on_board_query_submitted(_text: String) -> void:
	_submit_board_query()

func _on_help_go_pressed() -> void:
	_ask_help(help_input.text)

func _on_help_subjects_pressed() -> void:
	command_requested.emit("help subjects")

func _on_pane_command(cmd: String) -> void:
	command_requested.emit(cmd)

func _on_topic_clicked(topic: String) -> void:
	select_section("help", {}, false)
	help_input.text = topic
	_ask_help(topic)

func bind(source: TextReaderState, query_source: DialogQueries = null) -> void:
	state = source
	queries = query_source
	if state == null:
		return
	state.global_unread_changed.connect(_on_global_unread_changed)
	state.board_list_updated.connect(_on_board_list_updated)
	state.document_opened.connect(_on_document_opened)
	state.document_updated.connect(_on_document_updated)
	state.reply_completed.connect(_on_reply_completed)
	state.reply_expired.connect(_on_reply_expired)
	state.help_subjects_updated.connect(_on_help_subjects_updated)
	state.pager_changed.connect(_on_pager_changed)
	_sync_section_controls()
	rebuild_index()

func _on_global_unread_changed(_counts: Dictionary) -> void:
	_sync_section_controls()
	if visible and active_section in TextReaderState.GLOBAL_BOARDS:
		rebuild_index()

func _on_board_list_updated(scope: String, section: String, _posts: Array[Dictionary], _header: String) -> void:
	if scope == TextReaderState.SCOPE_GLOBAL and section == active_section:
		var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section)
		if not TypedRead.flag(meta, "paging") and state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section).size() <= ROW_PAGE:
			visible_row_limit = ROW_PAGE
		_sync_section_controls()
		rebuild_index()
		_sync_post_nav()

func _on_document_opened(scope: String, doc: Dictionary) -> void:
	if state == null or state.dismissed:
		return
	if scope == TextReaderState.SCOPE_GLOBAL:
		if war_page_left(doc):
			var left_topic: String = TypedRead.text(doc, "topic")
			_left_war_topics.erase(left_topic)
			if _war_request_topic == left_topic:
				_war_request_topic = ""
			return
		var target_sec: String = section_for_doc(doc, active_section)
		if target_sec == "war" and _war_request_topic == TypedRead.text(doc, "topic"):
			_war_request_topic = ""
		select_section(target_sec, doc)

func war_page_left(doc: Dictionary) -> bool:
	var topic: String = TypedRead.text(doc, "topic")
	return topic != war_topic and _left_war_topics.has(topic)

func _ask_war_topic() -> void:
	_left_war_topics.erase(war_topic)
	_pending_war_topic = ""
	if state != null and state.awaiting_reply():
		if _war_request_topic != war_topic:
			_pending_war_topic = war_topic
		return
	command_requested.emit(_war_command())
	_war_request_topic = war_topic if state != null and state.awaiting_reply() else ""

func _flush_pending_war_topic() -> void:
	if not visible or active_section != "war" or _pending_war_topic.is_empty():
		return
	if state == null or state.awaiting_reply():
		return
	if _pending_war_topic != war_topic:
		_pending_war_topic = ""
		return
	_ask_war_topic()

func show_war_topic(topic: String) -> void:
	if not WAR_TOPIC_LABELS.has(topic):
		return
	if topic != war_topic and state != null and state.awaiting_reply() and _war_request_topic == war_topic:
		_left_war_topics[war_topic] = true
	_left_war_topics.erase(topic)
	_pending_war_topic = ""
	war_topic = topic
	_sync_section_controls()
	_show_war_page()
	if _docs_for_active_section().is_empty():
		_ask_war_topic()

func _on_war_tab_clicked(index: int) -> void:
	show_war_topic(WAR_TOPIC_LABELS.keys()[index])

func _war_command() -> String:
	return "view " + war_topic

func _show_war_page() -> void:
	var docs: Array[Dictionary] = _docs_for_active_section()
	if not docs.is_empty():
		_select_doc(docs[0])
		return
	selected_doc_id = ""
	selected_post = -1
	pane.show_empty("No %s page yet" % WAR_TOPIC_LABELS[war_topic])
	rebuild_index()
	_sync_post_nav()

func _on_document_updated(scope: String, doc: Dictionary) -> void:
	if scope == TextReaderState.SCOPE_GLOBAL and TypedRead.text(doc, "id") == selected_doc_id:
		pane.show_document(doc)
		_sync_post_nav()

func _on_reply_completed(scope: String, _section: String, _kind: String, _owner: DialogQuery) -> void:
	if scope != TextReaderState.SCOPE_GLOBAL:
		return
	_left_war_topics.clear()
	_war_request_topic = ""
	_flush_pending_war_topic()

func _on_reply_expired(scope: String, _section: String) -> void:
	if scope == TextReaderState.SCOPE_GLOBAL:
		_left_war_topics.clear()
		_war_request_topic = ""
		if pane.doc_title.text == PeoplePage.ASKING:
			select_section(active_section, {}, false)
		_flush_pending_war_topic()

func _on_help_subjects_updated(_subjects: PackedStringArray) -> void:
	if active_section == "help":
		rebuild_index()

func _on_pager_changed(active: bool, prompt: String, pct: int, narrow: bool) -> void:
	if state == null or (active and state.pager_scope != TextReaderState.SCOPE_GLOBAL):
		return
	var ctx_label: String = ""
	if active and state.pager_kind == "board_list":
		var sec_name: String = SECTION_LABELS.get(state.pager_section, "Board")
		var loaded: int = state.posts_for(TextReaderState.SCOPE_GLOBAL, state.pager_section).size()
		ctx_label = "Loading %s list · %d posts" % [sec_name, loaded]
	elif active and state.pager_kind == "help_subjects":
		ctx_label = "Loading Help subjects · %d topics" % state.help_subjects.size()
	pane.set_pager(active, prompt, pct, narrow, ctx_label)

static func is_map_doc(doc: Dictionary) -> bool:
	var doc_title: String = TypedRead.text(doc, "title").to_lower()
	var source: String = TypedRead.text(doc, "source").to_lower()
	return source == "locate" or doc_title == "map" or doc_title.begins_with("map:")

static func is_weather_doc(doc: Dictionary) -> bool:
	var doc_title: String = TypedRead.text(doc, "title").to_lower()
	return doc_title == "weather" or doc_title.begins_with("weather:")

static func section_for_doc(doc: Dictionary, current_section: String) -> String:
	var sec: String = TypedRead.text(doc, "section", "viewed")
	if sec != "viewed":
		return sec if sec in SECTIONS else "viewed"
	if current_section == "maps" and is_map_doc(doc):
		return "maps"
	if current_section == "weather" and is_weather_doc(doc):
		return "weather"
	return "viewed"

func open_section(section: String = "") -> void:
	if section.is_empty() and active_section == "war":
		section = "news"
	if section != active_section and section in SECTIONS:
		DialogStack.present(self)
		select_section(section)
	else:
		open()

func open() -> void:
	DialogStack.present(self)
	_sync_section_controls()
	if active_section == "war":
		_show_war_page()
	rebuild_index()
	_sync_post_nav()
	_load_default_for_section()

func close() -> void:
	pane.stop_auto_load()
	_left_war_topics.clear()
	_war_request_topic = ""
	_pending_war_topic = ""
	if state != null:
		if visible and state.pager_active and state.pager_scope == TextReaderState.SCOPE_GLOBAL:
			command_requested.emit("q")
		state.dismiss_request(TextReaderState.SCOPE_GLOBAL)
	visible = false
	closed.emit()

func forget() -> void:
	visible = false
	close()
	board_query.clear()
	help_input.clear()
	war_topic = WAR_FIRST_TOPIC
	pane.forget()
	select_section("news", {}, false)

func select_section(section: String, received: Dictionary = {}, load_default: bool = true) -> void:
	if not section in SECTIONS:
		return
	if received.is_empty() and section != active_section and state != null:
		state.dismiss_request(TextReaderState.SCOPE_GLOBAL)
	if received.is_empty() or section != active_section:
		pane.stop_auto_load()
		visible_row_limit = ROW_PAGE
	active_section = section
	if section != "war":
		_pending_war_topic = ""
	if section == "war" and received.has("topic"):
		war_topic = TypedRead.text(received, "topic")
	shell.select_tab(active_section, false)
	_sync_section_controls()
	if not received.is_empty():
		_select_doc(received)
		return
	if state != null:
		var docs: Array[Dictionary] = _docs_for_active_section()
		if not docs.is_empty():
			_select_doc(docs[0])
			if load_default:
				_load_default_for_section()
			return
	selected_doc_id = ""
	selected_post = -1
	var empty_text: String = "Select a post" if active_section in TextReaderState.GLOBAL_BOARDS \
		else "No entries in %s yet" % SECTION_LABELS[active_section]
	if active_section == "war":
		empty_text = "No %s page yet" % WAR_TOPIC_LABELS[war_topic]
	pane.show_empty(empty_text)
	rebuild_index()
	_sync_post_nav()
	if load_default:
		_load_default_for_section()

func _docs_for_active_section() -> Array[Dictionary]:
	if state == null:
		return []
	if active_section == "maps":
		var out: Array[Dictionary] = []
		for doc: Dictionary in state.docs_for(TextReaderState.SCOPE_GLOBAL, "viewed"):
			if is_map_doc(doc):
				out.append(doc)
		return out
	if active_section == "weather":
		var out: Array[Dictionary] = []
		for doc: Dictionary in state.docs_for(TextReaderState.SCOPE_GLOBAL, "viewed"):
			if is_weather_doc(doc):
				out.append(doc)
		return out
	var filed: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_GLOBAL, active_section)
	if active_section == "war":
		return filed.filter(func(doc: Dictionary) -> bool: return TypedRead.text(doc, "topic") == war_topic)
	return filed

func _is_command_fresh(cmd: String, fallback_scope: String) -> bool:
	if queries == null or cmd.is_empty():
		return false
	var meta: Dictionary = DialogQueries.classify_command(cmd, fallback_scope)
	return queries.is_fresh(TypedRead.text(meta, "kind"), TypedRead.text(meta, "args"), TypedRead.text(meta, "context"))

func _load_default_for_section() -> void:
	if not visible or state == null or state.awaiting_reply():
		return
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var has_posts: bool = not state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section).is_empty()
		var has_docs: bool = not state.docs_for(TextReaderState.SCOPE_GLOBAL, active_section).is_empty()
		var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section)
		var has_empty_note: bool = not TypedRead.text(meta, "empty_note").is_empty()
		var want_mode: String = "unread" if TypedRead.int_of(state.global_unread, active_section, 0) > 0 else "tail"
		var want_cmd: String = "%s tail 20" % active_section if want_mode == "tail" else active_section
		var fresh: bool = _is_command_fresh(want_cmd, active_section)
		if (has_posts or has_docs or has_empty_note) and (queries == null or fresh):
			return
		_request_board_mode(want_mode)
	elif active_section == "help":
		if not state.docs_for(TextReaderState.SCOPE_GLOBAL, "help").is_empty():
			return
		if not state.help_subjects.is_empty():
			return
		_ask_help("")
	elif active_section == "maps":
		var has_maps: bool = not _docs_for_active_section().is_empty()
		if has_maps and (queries == null or _is_command_fresh(_last_map_cmd, "viewed")):
			return
		command_requested.emit(_last_map_cmd)
	elif active_section == "weather":
		var has_weather: bool = not _docs_for_active_section().is_empty()
		if has_weather and (queries == null or _is_command_fresh(_last_weather_cmd, "viewed")):
			return
		command_requested.emit(_last_weather_cmd)
	elif active_section == "war":
		if _docs_for_active_section().is_empty():
			_ask_war_topic()

func refresh_section() -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var mode: String = "unread"
		if state != null:
			mode = TypedRead.text(state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section), "mode", "unread")
		if mode == "tail":
			command_requested.emit("%s tail 20" % active_section)
		elif mode == "all":
			command_requested.emit("%s whole" % active_section)
		else:
			command_requested.emit(active_section)
	elif active_section == "help":
		_ask_help(help_input.text)
	elif active_section == "maps":
		command_requested.emit(_last_map_cmd)
	elif active_section == "weather":
		command_requested.emit(_last_weather_cmd)
	elif active_section == "war":
		_ask_war_topic()
	else:
		rebuild_index()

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
		shell.set_status("")
		return
	var rows_added: int = 0
	var selected_btn: Button = null
	var list_meta: Dictionary = {}
	var posts: Array[Dictionary] = []
	if active_section in TextReaderState.GLOBAL_BOARDS:
		list_meta = state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section)
		posts = _ordered_posts()
		var shown_count: int = mini(posts.size(), visible_row_limit)
		for row_idx: int in range(shown_count):
			var row: Dictionary = posts[row_idx]
			var num: int = TypedRead.int_of(row, "number", 0)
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
			more_btn.pressed.connect(_show_more_rows)
			index_box.add_child(more_btn)
	var docs: Array[Dictionary] = _docs_for_active_section()
	if active_section == "war":
		docs.clear()
	for doc: Dictionary in docs:
		var doc_num: int = TypedRead.int_of(doc, "post_number", -1)
		if doc_num > 0 and ReaderPane.index_of_post(posts, doc_num) >= 0:
			continue
		var doc_id: String = TypedRead.text(doc, "id")
		var btn := Button.new()
		HudStyle.window_button(btn, TypedRead.text(doc, "title", "Document"), &"primary" if doc_id == selected_doc_id else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(_select_doc.bind(doc))
		index_box.add_child(btn)
		rows_added += 1
	if active_section == "help" and not state.help_subjects.is_empty():
		var subj_head := HudStyle.text("Help Subjects (%d)" % state.help_subjects.size(), HudStyle.TINY_SIZE, &"text_dim")
		index_box.add_child(subj_head)
		var shown_subjs: int = mini(state.help_subjects.size(), visible_row_limit)
		for si: int in range(shown_subjs):
			var topic: String = state.help_subjects[si]
			var tbtn := Button.new()
			HudStyle.window_button(tbtn, topic)
			tbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			tbtn.clip_text = true
			tbtn.tooltip_text = "Open help on %s" % topic
			tbtn.pressed.connect(_on_subject_pressed.bind(topic))
			index_box.add_child(tbtn)
			rows_added += 1
		if state.help_subjects.size() > shown_subjs:
			var more_subj := Button.new()
			HudStyle.window_button(more_subj, "Show %d more subjects" % mini(ROW_PAGE, state.help_subjects.size() - shown_subjs))
			more_subj.tooltip_text = "Render more help topics"
			more_subj.pressed.connect(_show_more_rows)
			index_box.add_child(more_subj)
	_update_index_status(posts, docs, list_meta)
	if rows_added == 0 and active_section != "war":
		var note: String = TypedRead.text(list_meta, "empty_note")
		var empty_msg: String = note if not note.is_empty() else (
			"Choose Unread, Recent, or All to list posts" if active_section in TextReaderState.GLOBAL_BOARDS else "No opened items yet")
		var empty := HudStyle.text(empty_msg, HudStyle.SMALL_SIZE, &"text_dim")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		index_box.add_child(empty)
	if _scroll_to_selected and selected_btn != null:
		_scroll_to_selected = false
		Later.deferred(ReaderPane.scroll_if_ancestor, [index_scroll, selected_btn])

func _show_more_rows() -> void:
	visible_row_limit += ROW_PAGE
	rebuild_index()

func _on_subject_pressed(topic: String) -> void:
	help_input.text = topic
	_ask_help(topic)

func _open_post(num: int) -> void:
	if num <= 0:
		return
	command_requested.emit("%s %d" % [active_section, num])

func _select_doc(doc: Dictionary) -> void:
	selected_doc_id = TypedRead.text(doc, "id")
	selected_post = TypedRead.int_of(doc, "post_number", -1)
	_ensure_selected_visible()
	rebuild_index()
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

func _ordered_posts() -> Array[Dictionary]:
	if state == null or not active_section in TextReaderState.GLOBAL_BOARDS:
		return []
	return ReaderPane.sort_posts(state.posts_for(TextReaderState.SCOPE_GLOBAL, active_section), newest_first)

func _on_sort_toggled(on: bool) -> void:
	newest_first = on
	sort_button.text = "Newest" if on else "Oldest"
	sort_button.tooltip_text = "Show oldest posts first" if on else "Show newest posts first"
	rebuild_index()
	_sync_post_nav()

func _step_post(delta: int) -> void:
	if state == null or not active_section in TextReaderState.GLOBAL_BOARDS:
		return
	var posts: Array[Dictionary] = _ordered_posts()
	var next_num: int = ReaderPane.step_post_target(posts, selected_post, delta)
	if next_num <= 0:
		return
	_scroll_to_selected = true
	_open_post(next_num)

func _ensure_selected_visible() -> void:
	if state == null or selected_post <= 0 or not active_section in TextReaderState.GLOBAL_BOARDS:
		return
	var idx: int = ReaderPane.index_of_post(_ordered_posts(), selected_post)
	if idx >= visible_row_limit:
		visible_row_limit = idx + ROW_PAGE

func _sync_post_nav() -> void:
	if state == null or not active_section in TextReaderState.GLOBAL_BOARDS or selected_post <= 0:
		pane.set_post_nav(false, false, false, "")
		return
	ReaderPane.sync_pane_nav(pane, _ordered_posts(), selected_post)

func _update_index_status(posts: Array[Dictionary], docs: Array[Dictionary], list_meta: Dictionary) -> void:
	if active_section in TextReaderState.GLOBAL_BOARDS:
		var mode_label: String = TypedRead.text(list_meta, "label", "Unread")
		var paging: bool = TypedRead.flag(list_meta, "paging")
		var unread_count: int = TypedRead.int_of(state.global_unread, active_section, 0)
		if posts.is_empty():
			if TypedRead.text(list_meta, "mode", "unread") == "unread":
				index_status.text = "%d unread — try Recent or All" % unread_count
			else:
				index_status.text = "0 posts · %s" % mode_label
		else:
			var suffix: String = " · loading…" if paging else ""
			var amount: String = "%d of %d" % [unread_count, posts.size()] \
				if TypedRead.text(list_meta, "mode", "unread") == "unread" and not paging \
				else "%d posts" % posts.size()
			index_status.text = "%s · %s%s" % [amount, mode_label, suffix]
		index_status.visible = true
	elif active_section == "help":
		var subj_count: int = state.help_subjects.size()
		if subj_count > 0:
			index_status.text = "%d opened · %d subjects" % [docs.size(), subj_count]
		else:
			index_status.text = "%d saved" % docs.size() if not docs.is_empty() else ""
		index_status.visible = not index_status.text.is_empty()
	else:
		index_status.text = "%d saved" % docs.size() if not docs.is_empty() else ""
		index_status.visible = not index_status.text.is_empty()
	shell.set_status(index_status.text)

func _sync_section_controls() -> void:
	var counts: Dictionary = state.global_unread if state != null else {}
	for idx: int in range(SECTIONS.size()):
		var sec: String = SECTIONS[idx]
		var base_label: String = SECTION_LABELS[sec]
		var unread: int = TypedRead.int_of(counts, sec, 0) if sec in TextReaderState.GLOBAL_BOARDS else 0
		var tab_label: String = "%s (%d)" % [base_label, unread] if unread > 0 else base_label
		if idx < shell.tab_bar.tab_count:
			shell.tab_bar.set_tab_title(idx, tab_label)
	shell.select_tab(active_section, false)
	var in_war: bool = active_section == "war"
	war_tabs.visible = in_war
	war_tabs.current_tab = WAR_TOPIC_LABELS.keys().find(war_topic)
	index_col.visible = not in_war
	shell.set_title(SECTION_LABELS["war"] if in_war else NEWS_WINDOW_TITLE)

	var is_board: bool = active_section in TextReaderState.GLOBAL_BOARDS
	sort_button.visible = is_board
	if is_board:
		if state != null:
			var mode: String = TypedRead.text(state.list_meta_for(TextReaderState.SCOPE_GLOBAL, active_section), "mode", "unread")
			mode_unread_button.set_pressed_no_signal(mode == "unread")
			mode_recent_button.set_pressed_no_signal(mode == "tail")
			mode_all_button.set_pressed_no_signal(mode == "all")
		shell.set_controls(board_query, [
			board_go,
			mode_unread_button,
			mode_recent_button,
			mode_all_button,
			next_unread_button,
			catchup_button,
		] as Array[Control])
	elif active_section == "help":
		shell.set_controls(help_input, [help_viewer_button, help_go, help_subjects_button] as Array[Control])
	elif active_section == "maps":
		shell.set_controls(null, [maps_row] as Array[Control])
	elif active_section == "weather":
		shell.set_controls(null, [weather_row] as Array[Control])
	else:
		shell.set_controls(null, [] as Array[Control])

	var tip: String = "Rebuild %s list" % SECTION_LABELS[active_section] if active_section == "viewed" \
		else "Refresh %s" % SECTION_LABELS[active_section]
	shell.set_refresh_state(tip, true, true)

func _ask_help(topic: String) -> void:
	var clean: String = topic.strip_edges()
	if clean.is_empty():
		command_requested.emit("help")
	elif help_viewer_button.button_pressed and not clean.begins_with("-"):
		command_requested.emit("help -v " + clean)
	else:
		command_requested.emit("help " + clean)

func repaint() -> void:
	HudStyle.tint(index_status, &"text_dim")
	shell.repaint()
