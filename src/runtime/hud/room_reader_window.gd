class_name RoomReaderWindow
extends PanelContainer

signal closed
signal command_requested(command: String)
signal prompt_requested(prefix: String)

const ROW_PAGE: int = 150

var title := HudStyle.label("Room Reader", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var write_button := Button.new()
var refresh_button := Button.new()
var fixture_label := HudStyle.text("No board or mailbox in this room — showing captured room texts", HudStyle.SMALL_SIZE, &"text_dim")
var board_row := HBoxContainer.new()
var mode_unread_button := Button.new()
var mode_recent_button := Button.new()
var mode_all_button := Button.new()
var board_query := LineEdit.new()
var board_go := Button.new()
var split := BoxContainer.new()
var index_col := VBoxContainer.new()
var index_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var index_scroll := ScrollContainer.new()
var index_box := VBoxContainer.new()
var pane := ReaderPane.new()

var state: TextReaderState = null
var selected_post: int = -1
var selected_doc_id: String = ""
var visible_row_limit: int = ROW_PAGE
var _scroll_to_selected: bool = false

func _init() -> void:
	name = "RoomReaderWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"workspace", true)
	HudStyle.on_theme(self, repaint)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(frame)

	HudStyle.window_button(write_button, "Write…")
	write_button.pressed.connect(func() -> void: prompt_requested.emit("write "))

	HudStyle.window_button(refresh_button, "Refresh")
	refresh_button.pressed.connect(refresh_room)

	close_button.name = "Close"
	close_button.tooltip_text = "Close window"
	frame.add_child(HudStyle.window_head(title, close, [write_button, refresh_button], close_button))

	fixture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frame.add_child(fixture_label)

	board_row.name = "RoomBoardControls"
	board_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	frame.add_child(board_row)

	HudStyle.window_button(mode_unread_button, "Unread")
	mode_unread_button.toggle_mode = true
	mode_unread_button.tooltip_text = "List unread entries on this board"
	mode_unread_button.pressed.connect(func() -> void: _request_room_mode("unread"))
	board_row.add_child(mode_unread_button)

	HudStyle.window_button(mode_recent_button, "Recent")
	mode_recent_button.toggle_mode = true
	mode_recent_button.tooltip_text = "List 20 most recent entries"
	mode_recent_button.pressed.connect(func() -> void: _request_room_mode("tail"))
	board_row.add_child(mode_recent_button)

	HudStyle.window_button(mode_all_button, "All")
	mode_all_button.toggle_mode = true
	mode_all_button.tooltip_text = "List full room board archive"
	mode_all_button.pressed.connect(func() -> void: _request_room_mode("all"))
	board_row.add_child(mode_all_button)

	board_query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_query.custom_minimum_size.x = 120.0
	board_query.placeholder_text = "#number, tail N, or search…"
	board_query.tooltip_text = "Enter post number, tail count, or search words"
	board_query.text_submitted.connect(func(_text: String) -> void: _submit_board_query())
	board_row.add_child(board_query)

	HudStyle.window_button(board_go, "Go", &"primary")
	board_go.tooltip_text = "Open post number or search room board"
	board_go.pressed.connect(_submit_board_query)
	board_row.add_child(board_go)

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
	split.add_child(pane)

	_sync_fixture()
	pane.show_empty("Look at a room board, check a mailbox, or read a sign")

func bind(source: TextReaderState) -> void:
	state = source
	if state == null:
		return
	state.room_board_changed.connect(func(_avail: bool, _label: String, _target: String, _kind: String) -> void:
		_sync_fixture()
		_sync_post_nav())
	state.board_list_updated.connect(func(scope: String, _section: String, _posts: Array[Dictionary], _board_title: String) -> void:
		if scope == TextReaderState.SCOPE_ROOM:
			var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
			if not bool(meta.get("paging", false)) and state.posts_for(TextReaderState.SCOPE_ROOM).size() <= ROW_PAGE:
				visible_row_limit = ROW_PAGE
			_sync_fixture()
			rebuild_index()
			_sync_post_nav())
	state.document_opened.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_ROOM:
			selected_doc_id = str(doc.get("id", ""))
			var post_num: int = int(doc.get("post_number", -1))
			if post_num > 0:
				selected_post = post_num
			_ensure_selected_visible()
			rebuild_index()
			pane.show_document(doc)
			_sync_post_nav())
	state.document_updated.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_ROOM and str(doc.get("id", "")) == selected_doc_id:
			pane.show_document(doc)
			_sync_post_nav())
	state.pager_changed.connect(func(active: bool, prompt: String, pct: int, narrow: bool) -> void:
		if active and state.pager_scope != TextReaderState.SCOPE_ROOM:
			return
		var ctx_label: String = ""
		if active and state.pager_kind == "board_list":
			var loaded: int = state.posts_for(TextReaderState.SCOPE_ROOM).size()
			ctx_label = "Loading %s · %d posts" % [state.room_board_title, loaded]
		pane.set_pager(active, prompt, pct, narrow, ctx_label))
	_sync_fixture()
	rebuild_index()

func open() -> void:
	if visible:
		DialogStack.raise(self)
	else:
		show()
	_sync_fixture()
	rebuild_index()
	_sync_post_nav()

func close() -> void:
	pane.stop_auto_load()
	visible = false
	closed.emit()

func refresh_room() -> void:
	if state == null:
		return
	var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
	var mode: String = str(meta.get("mode", "unread"))
	if mode == "tail":
		command_requested.emit("tail 20")
		return
	if mode == "all":
		_request_room_mode("all")
		return
	if mode == "sent":
		command_requested.emit("look sent mail")
		return
	var cmd: String = state.refresh_command_for_room()
	if not cmd.is_empty():
		command_requested.emit(cmd)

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
	var posts: Array[Dictionary] = state.posts_for(TextReaderState.SCOPE_ROOM)
	var list_meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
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
	var docs: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_ROOM)
	for doc: Dictionary in docs:
		var doc_num: int = int(doc.get("post_number", -1))
		if doc_num > 0 and ReaderPane.index_of_post(posts, doc_num) >= 0:
			continue
		var doc_id: String = str(doc.get("id", ""))
		var btn := Button.new()
		HudStyle.window_button(btn, str(doc.get("title", "Room text")), &"primary" if doc_id == selected_doc_id else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(_select_doc.bind(doc_id, doc))
		index_box.add_child(btn)
		rows_added += 1
	_update_index_status(posts, list_meta)
	if rows_added == 0:
		var note: String = str(list_meta.get("empty_note", ""))
		var empty := HudStyle.text(note if not note.is_empty() else "No room posts or texts read here yet", HudStyle.SMALL_SIZE, &"text_dim")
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
	command_requested.emit("read %d" % num)

func _select_doc(doc_id: String, doc: Dictionary) -> void:
	selected_doc_id = doc_id
	selected_post = int(doc.get("post_number", -1))
	pane.show_document(doc)
	_sync_post_nav()

func _request_room_mode(mode: String) -> void:
	if state == null or not bool(state.room_fixture.get("available", false)):
		return
	pane.stop_auto_load()
	visible_row_limit = ROW_PAGE
	var kind: String = str(state.room_fixture.get("kind", ""))
	var target: String = str(state.room_fixture.get("target", "board"))
	if kind == "mailbox":
		if mode == "tail":
			command_requested.emit("tail 20")
		elif mode == "all":
			command_requested.emit("look sent mail")
		else:
			command_requested.emit("check")
		return
	if mode == "tail":
		command_requested.emit("tail 20")
	elif mode == "all":
		command_requested.emit("look whole %s" % (target if not target.is_empty() else "board"))
	else:
		command_requested.emit("look %s" % (target if not target.is_empty() else "board"))

func _submit_board_query() -> void:
	if state == null or not bool(state.room_fixture.get("available", false)):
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
	var kind: String = str(state.room_fixture.get("kind", ""))
	var target: String = str(state.room_fixture.get("target", "board"))
	pane.stop_auto_load()
	visible_row_limit = ROW_PAGE
	if lower == "tail" or lower.begins_with("tail "):
		command_requested.emit(clean)
	elif kind == "mailbox":
		command_requested.emit("tail %s" % clean)
	else:
		command_requested.emit("search %s %s" % [target if not target.is_empty() else "board", clean])

func _step_post(delta: int) -> void:
	if state == null:
		return
	var posts: Array[Dictionary] = state.posts_for(TextReaderState.SCOPE_ROOM)
	var next_num: int = ReaderPane.step_post_target(posts, selected_post, delta)
	if next_num <= 0:
		return
	_scroll_to_selected = true
	selected_post = next_num
	_ensure_selected_visible()
	rebuild_index()
	_open_post(next_num)

func _ensure_selected_visible() -> void:
	if state == null or selected_post <= 0:
		return
	var idx: int = ReaderPane.index_of_post(state.posts_for(TextReaderState.SCOPE_ROOM), selected_post)
	if idx >= visible_row_limit:
		visible_row_limit = idx + ROW_PAGE

func _sync_post_nav() -> void:
	if state == null or selected_post <= 0:
		pane.set_post_nav(false, false, false, "")
		return
	ReaderPane.sync_pane_nav(pane, state.posts_for(TextReaderState.SCOPE_ROOM), selected_post)

func _update_index_status(posts: Array[Dictionary], list_meta: Dictionary) -> void:
	var avail: bool = bool(state.room_fixture.get("available", false))
	var kind: String = str(state.room_fixture.get("kind", ""))
	if not avail or not kind in ["notice board", "mailbox"]:
		index_status.text = ""
		index_status.visible = false
		return
	var mode_label: String = str(list_meta.get("label", "Inbox" if kind == "mailbox" else "Unread"))
	var paging: bool = bool(list_meta.get("paging", false))
	if posts.is_empty():
		index_status.text = "0 entries · %s" % mode_label
	else:
		index_status.text = "%d entries · %s%s" % [posts.size(), mode_label, " · loading…" if paging else ""]
	index_status.visible = true

func _sync_fixture() -> void:
	var fixture: Dictionary = state.room_fixture if state != null else {}
	var avail: bool = bool(fixture.get("available", false))
	var label: String = str(fixture.get("label", ""))
	var kind: String = str(fixture.get("kind", ""))
	if avail:
		fixture_label.text = "%s (%s)" % [label, kind]
	else:
		fixture_label.text = "No board or mailbox in this room — showing captured room texts"
	board_row.visible = avail and kind in ["notice board", "mailbox"]
	if board_row.visible:
		var is_mail: bool = kind == "mailbox"
		mode_unread_button.text = "Inbox" if is_mail else "Unread"
		mode_unread_button.tooltip_text = "Check mailbox inbox" if is_mail else "List unread posts on this board"
		mode_all_button.text = "Sent" if is_mail else "All"
		mode_all_button.tooltip_text = "List sent mail" if is_mail else "List full room board archive"
		board_query.placeholder_text = "#number or tail filter…" if is_mail else "#number, tail N, or search…"
		if state != null:
			var mode: String = str(state.list_meta_for(TextReaderState.SCOPE_ROOM).get("mode", "unread"))
			mode_unread_button.set_pressed_no_signal(mode == "unread")
			mode_recent_button.set_pressed_no_signal(mode == "tail")
			mode_all_button.set_pressed_no_signal(mode == "all" or mode == "sent")
	refresh_button.disabled = not avail
	refresh_button.tooltip_text = "Read this room's %s" % kind if avail else "No readable board or fixture in this room"
	write_button.disabled = not avail or kind != "notice board"
	if not avail:
		write_button.tooltip_text = "No board in this room to write on"
	elif kind != "notice board":
		write_button.tooltip_text = "Writing is only available at a bulletin board"
	else:
		write_button.tooltip_text = "Compose a post title on the command line"

func repaint() -> void:
	HudStyle.tint(title, &"title")
	HudStyle.tint(fixture_label, &"text_dim")
	HudStyle.tint(index_status, &"text_dim")
