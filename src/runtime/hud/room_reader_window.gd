class_name RoomReaderWindow
extends PanelContainer

signal closed
signal command_requested(command: String)
signal prompt_requested(prefix: String)

const ROW_PAGE: int = 150

var shell := WindowShell.new()
var title: Label = null
var close_button: Button = null
var refresh_button: Button = null
var next_unread_button := Button.new()
var write_button := Button.new()
var fixture_label := HudStyle.text("No board or mailbox in this room — showing captured room texts", HudStyle.SMALL_SIZE, &"text_dim")
var mode_unread_button := Button.new()
var mode_recent_button := Button.new()
var mode_threads_button := Button.new()
var mode_all_button := Button.new()
var board_query := LineEdit.new()
var board_go := Button.new()
var split := BoxContainer.new()
var index_col := VBoxContainer.new()
var index_head := HBoxContainer.new()
var index_status := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var sort_button := Button.new()
var index_scroll := ScrollContainer.new()
var index_box := VBoxContainer.new()
var pane := ReaderPane.new()
var reply_button := Button.new()
var quote_button := Button.new()
var mark_button := Button.new()
var catchup_post_button := Button.new()
var viewer_toggle := Button.new()

var state: TextReaderState = null
var queries: DialogQueries = null
var selected_post: int = -1
var selected_doc_id: String = ""
var visible_row_limit: int = ROW_PAGE
var newest_first: bool = true
var _scroll_to_selected: bool = false

func _init() -> void:
	name = "RoomReaderWindow"
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(self, &"workspace", true)
	HudStyle.on_theme(self, repaint)

	add_child(shell)
	shell.configure("Room Reader", &"workspace", true)
	title = shell.title_label
	close_button = shell.close_button
	refresh_button = shell.refresh_button
	shell.refresh_requested.connect(refresh_room)
	shell.close_requested.connect(close)
	shell.reset_position_requested.connect(_on_reset_position)

	HudStyle.window_button(next_unread_button, "Next unread")
	next_unread_button.name = "NextUnread"
	next_unread_button.tooltip_text = "Read next unread room board or mail message"
	next_unread_button.pressed.connect(_on_next_unread_pressed)

	HudStyle.window_button(write_button, "Write…")
	write_button.name = "Write"
	write_button.pressed.connect(_on_write_pressed)

	HudStyle.window_button(mode_unread_button, "Unread")
	mode_unread_button.toggle_mode = true
	mode_unread_button.tooltip_text = "List unread entries on this board"
	mode_unread_button.pressed.connect(_request_room_mode.bind("unread"))

	HudStyle.window_button(mode_recent_button, "Recent")
	mode_recent_button.toggle_mode = true
	mode_recent_button.tooltip_text = "List 20 most recent entries"
	mode_recent_button.pressed.connect(_request_room_mode.bind("tail"))

	HudStyle.window_button(mode_threads_button, "Threads")
	mode_threads_button.toggle_mode = true
	mode_threads_button.tooltip_text = "List room board posts grouped by thread"
	mode_threads_button.pressed.connect(_request_room_mode.bind("threads"))

	HudStyle.window_button(mode_all_button, "All")
	mode_all_button.toggle_mode = true
	mode_all_button.tooltip_text = "List full room board archive"
	mode_all_button.pressed.connect(_request_room_mode.bind("all"))

	board_query.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_query.custom_minimum_size.x = 120.0
	board_query.clear_button_enabled = true
	board_query.placeholder_text = "#number, tail N, or search…"
	board_query.tooltip_text = "Enter post number, tail count, or search words"
	board_query.text_submitted.connect(_on_board_query_submitted)

	HudStyle.window_button(board_go, "Go", &"primary")
	board_go.tooltip_text = "Open post number or search room board"
	board_go.pressed.connect(_submit_board_query)

	split.name = "SplitBody"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", HudStyle.GAP)
	shell.set_body_single(split)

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

	HudStyle.window_button(reply_button, "Reply")
	reply_button.tooltip_text = "Start a reply to this post"
	reply_button.pressed.connect(_on_reply_pressed)
	pane.extra_tools.add_child(reply_button)

	HudStyle.window_button(quote_button, "Quote")
	quote_button.tooltip_text = "Start a quoted reply to this post"
	quote_button.pressed.connect(_on_quote_pressed)
	pane.extra_tools.add_child(quote_button)

	HudStyle.window_button(mark_button, "Mark")
	mark_button.tooltip_text = "Toggle mark on this post"
	mark_button.pressed.connect(_toggle_selected_mark)
	pane.extra_tools.add_child(mark_button)

	HudStyle.window_button(catchup_post_button, "Catch up")
	catchup_post_button.tooltip_text = "Mark posts up to this one as read"
	catchup_post_button.pressed.connect(_on_catchup_post_pressed)
	pane.extra_tools.add_child(catchup_post_button)

	HudStyle.window_button(viewer_toggle, "View")
	viewer_toggle.toggle_mode = true
	viewer_toggle.tooltip_text = "Read posts via MUME external viewer"
	pane.extra_tools.add_child(viewer_toggle)

	pane.command_requested.connect(_on_pane_command)
	pane.step_post_requested.connect(_step_post)
	split.add_child(pane)

	_sync_fixture()
	pane.show_empty("Look at a room board, check a mailbox, or read a sign")

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for control: Control in [fixture_label, board_query, board_go, mode_unread_button, mode_recent_button,
			mode_threads_button, mode_all_button, next_unread_button, write_button]:
		if is_instance_valid(control) and control.get_parent() == null:
			control.free()

func _on_reset_position() -> void:
	WindowFrame.forget(self)
	shell.set_reset_visible(false)

func _on_next_unread_pressed() -> void:
	command_requested.emit("read next")

func _on_write_pressed() -> void:
	prompt_requested.emit("write ")

func _on_board_query_submitted(_text: String) -> void:
	_submit_board_query()

func _on_reply_pressed() -> void:
	if selected_post > 0:
		prompt_requested.emit("reply %d " % selected_post)

func _on_quote_pressed() -> void:
	if selected_post > 0:
		prompt_requested.emit("reply quoted %d " % selected_post)

func _on_catchup_post_pressed() -> void:
	if selected_post > 0:
		command_requested.emit("catchup %d" % selected_post)

func _on_pane_command(cmd: String) -> void:
	command_requested.emit(cmd)

func bind(source: TextReaderState, query_source: DialogQueries = null) -> void:
	state = source
	queries = query_source
	if state == null:
		return
	state.room_board_changed.connect(_on_room_board_changed)
	state.board_list_updated.connect(_on_board_list_updated)
	state.document_opened.connect(_on_document_opened)
	state.document_updated.connect(_on_document_updated)
	state.pager_changed.connect(_on_pager_changed)
	_sync_fixture()
	rebuild_index()

func _on_room_board_changed(_avail: bool, _label: String, _target: String, _kind: String) -> void:
	_reset_board()

func _on_board_list_updated(scope: String, _section: String, _posts: Array[Dictionary], _board_title: String) -> void:
	if scope == TextReaderState.SCOPE_ROOM:
		var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
		if not TypedRead.flag(meta, "paging") and state.posts_for(TextReaderState.SCOPE_ROOM).size() <= ROW_PAGE:
			visible_row_limit = ROW_PAGE
		_sync_fixture()
		rebuild_index()
		_sync_post_nav()

func _on_document_opened(scope: String, doc: Dictionary) -> void:
	if state == null or state.dismissed:
		return
	if scope == TextReaderState.SCOPE_ROOM:
		_select_doc(doc)

func _on_document_updated(scope: String, doc: Dictionary) -> void:
	if scope == TextReaderState.SCOPE_ROOM and TypedRead.text(doc, "id") == selected_doc_id:
		pane.show_document(doc)
		_sync_post_nav()
		_sync_post_tools()

func _on_pager_changed(active: bool, prompt: String, pct: int, narrow: bool) -> void:
	if state == null or (active and state.pager_scope != TextReaderState.SCOPE_ROOM):
		return
	var ctx_label: String = ""
	if active and state.pager_kind == "board_list":
		var loaded: int = state.posts_for(TextReaderState.SCOPE_ROOM).size()
		ctx_label = "Loading %s · %d posts" % [state.room_board_title, loaded]
	pane.set_pager(active, prompt, pct, narrow, ctx_label)

func open() -> void:
	DialogStack.present(self)
	_sync_fixture()
	rebuild_index()
	_sync_post_nav()
	_load_default_fixture()

func _is_command_fresh(cmd: String, fallback_scope: String) -> bool:
	if queries == null or cmd.is_empty():
		return false
	var meta: Dictionary = DialogQueries.classify_command(cmd, fallback_scope)
	return queries.is_fresh(TypedRead.text(meta, "kind"), TypedRead.text(meta, "args"), TypedRead.text(meta, "context"))

func _refresh_command() -> String:
	if state == null:
		return ""
	var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
	var mode: String = TypedRead.text(meta, "mode", "unread")
	if mode == "tail":
		return "tail 20"
	if mode == "threads":
		return "look threads"
	if mode == "all":
		var kind: String = TypedRead.text(state.room_fixture, "kind")
		var target: String = TypedRead.text(state.room_fixture, "target", "board")
		if kind == "mailbox":
			return "look sent mail"
		return "look whole %s" % (target if not target.is_empty() else "board")
	if mode == "sent":
		return "look sent mail"
	return state.refresh_command_for_room()

func _load_default_fixture() -> void:
	if not visible or state == null or state.awaiting_reply():
		return
	if not TypedRead.flag(state.room_fixture, "available"):
		return
	var has_posts: bool = not state.posts_for(TextReaderState.SCOPE_ROOM).is_empty()
	var has_docs: bool = not state.docs_for(TextReaderState.SCOPE_ROOM).is_empty()
	var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
	var has_empty_note: bool = not TypedRead.text(meta, "empty_note").is_empty()
	var cmd: String = _refresh_command()
	var fresh: bool = _is_command_fresh(cmd, TextReaderState.SCOPE_ROOM)
	if (has_posts or has_docs or has_empty_note) and (queries == null or fresh):
		return
	refresh_room()

func show_document(doc: Dictionary) -> void:
	_select_doc(doc)

func close() -> void:
	pane.stop_auto_load()
	if state != null:
		if visible and state.pager_active and state.pager_scope == TextReaderState.SCOPE_ROOM:
			command_requested.emit("q")
		state.dismiss_request(TextReaderState.SCOPE_ROOM)
	visible = false
	closed.emit()

func forget() -> void:
	visible = false
	close()
	pane.forget()
	_reset_board()

func _reset_board() -> void:
	board_query.clear()
	selected_post = -1
	visible_row_limit = ROW_PAGE
	if pane.current_doc.is_empty():
		selected_doc_id = ""
	else:
		pane.current_doc["post_number"] = -1
	_sync_fixture()
	_sync_post_nav()
	rebuild_index()

func refresh_room() -> void:
	if state == null:
		return
	var meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
	var mode: String = TypedRead.text(meta, "mode", "unread")
	if mode == "tail":
		command_requested.emit("tail 20")
		return
	if mode == "threads":
		command_requested.emit("look threads")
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
		_sync_footer_status()
		return
	var rows_added: int = 0
	var selected_btn: Button = null
	var list_meta: Dictionary = state.list_meta_for(TextReaderState.SCOPE_ROOM)
	var posts: Array[Dictionary] = _ordered_posts()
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
	var docs: Array[Dictionary] = state.docs_for(TextReaderState.SCOPE_ROOM)
	for doc: Dictionary in docs:
		var doc_num: int = TypedRead.int_of(doc, "post_number", -1)
		if doc_num > 0 and ReaderPane.index_of_post(posts, doc_num) >= 0:
			continue
		var doc_id: String = TypedRead.text(doc, "id")
		var btn := Button.new()
		HudStyle.window_button(btn, TypedRead.text(doc, "title", "Room text"), &"primary" if doc_id == selected_doc_id else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(_select_doc.bind(doc))
		index_box.add_child(btn)
		rows_added += 1
	_update_index_status(posts, list_meta)
	if rows_added == 0:
		var note: String = TypedRead.text(list_meta, "empty_note")
		var empty := HudStyle.text(note if not note.is_empty() else "No room posts or texts read here yet", HudStyle.SMALL_SIZE, &"text_dim")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		index_box.add_child(empty)
	if _scroll_to_selected and selected_btn != null:
		_scroll_to_selected = false
		Later.deferred(ReaderPane.scroll_if_ancestor, [index_scroll, selected_btn])

func _show_more_rows() -> void:
	visible_row_limit += ROW_PAGE
	rebuild_index()

func _open_post(num: int) -> void:
	if num <= 0:
		return
	var verb: String = "view" if viewer_toggle.button_pressed else "read"
	command_requested.emit("%s %d" % [verb, num])

func _select_doc(doc: Dictionary) -> void:
	selected_doc_id = TypedRead.text(doc, "id")
	selected_post = TypedRead.int_of(doc, "post_number", -1)
	_ensure_selected_visible()
	rebuild_index()
	pane.show_document(doc)
	_sync_post_nav()
	_sync_post_tools()

func _request_room_mode(mode: String) -> void:
	if state == null or not TypedRead.flag(state.room_fixture, "available"):
		return
	pane.stop_auto_load()
	visible_row_limit = ROW_PAGE
	var kind: String = TypedRead.text(state.room_fixture, "kind")
	var target: String = TypedRead.text(state.room_fixture, "target", "board")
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
	elif mode == "threads":
		command_requested.emit("look threads")
	elif mode == "all":
		command_requested.emit("look whole %s" % (target if not target.is_empty() else "board"))
	else:
		command_requested.emit("look %s" % (target if not target.is_empty() else "board"))

func _submit_board_query() -> void:
	if state == null or not TypedRead.flag(state.room_fixture, "available"):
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
	var kind: String = TypedRead.text(state.room_fixture, "kind")
	var target: String = TypedRead.text(state.room_fixture, "target", "board")
	pane.stop_auto_load()
	visible_row_limit = ROW_PAGE
	if lower == "tail" or lower.begins_with("tail "):
		command_requested.emit(clean)
	elif kind == "mailbox":
		command_requested.emit("tail %s" % clean)
	else:
		command_requested.emit("search %s %s" % [target if not target.is_empty() else "board", clean])

func _ordered_posts() -> Array[Dictionary]:
	if state == null:
		return []
	var raw: Array[Dictionary] = state.posts_for(TextReaderState.SCOPE_ROOM)
	var mode: String = TypedRead.text(state.list_meta_for(TextReaderState.SCOPE_ROOM), "mode", "unread")
	if mode == "threads":
		return raw
	return ReaderPane.sort_posts(raw, newest_first)

func _on_sort_toggled(on: bool) -> void:
	newest_first = on
	sort_button.text = "Newest" if on else "Oldest"
	sort_button.tooltip_text = "Show oldest posts first" if on else "Show newest posts first"
	rebuild_index()
	_sync_post_nav()

func _toggle_selected_mark() -> void:
	if state == null or selected_post <= 0:
		return
	var is_marked: bool = false
	for row: Dictionary in state.posts_for(TextReaderState.SCOPE_ROOM):
		if TypedRead.int_of(row, "number", -1) == selected_post:
			is_marked = TypedRead.flag(row, "marked")
			break
	command_requested.emit("%s %d" % ["unmark" if is_marked else "mark", selected_post])

func _step_post(delta: int) -> void:
	if state == null:
		return
	var posts: Array[Dictionary] = _ordered_posts()
	var next_num: int = ReaderPane.step_post_target(posts, selected_post, delta)
	if next_num <= 0:
		return
	_scroll_to_selected = true
	_open_post(next_num)

func _ensure_selected_visible() -> void:
	if state == null or selected_post <= 0:
		return
	var idx: int = ReaderPane.index_of_post(_ordered_posts(), selected_post)
	if idx >= visible_row_limit:
		visible_row_limit = idx + ROW_PAGE

func _sync_post_nav() -> void:
	if state == null or selected_post <= 0:
		pane.set_post_nav(false, false, false, "")
		return
	ReaderPane.sync_pane_nav(pane, _ordered_posts(), selected_post)

func _sync_post_tools() -> void:
	var fixture: Dictionary = state.room_fixture if state != null else {}
	var avail: bool = TypedRead.flag(fixture, "available")
	var kind: String = TypedRead.text(fixture, "kind")
	var show_tools: bool = avail and kind in ["notice board", "mailbox"]
	pane.extra_tools.visible = show_tools
	if not show_tools:
		return
	var has_post: bool = selected_post > 0
	var is_board: bool = kind == "notice board"
	reply_button.visible = has_post and is_board
	quote_button.visible = has_post and is_board
	mark_button.visible = has_post and is_board
	catchup_post_button.visible = has_post
	viewer_toggle.visible = true
	if mark_button.visible:
		var is_marked: bool = false
		for row: Dictionary in state.posts_for(TextReaderState.SCOPE_ROOM):
			if TypedRead.int_of(row, "number", -1) == selected_post:
				is_marked = TypedRead.flag(row, "marked")
				break
		mark_button.text = "Unmark" if is_marked else "Mark"
		mark_button.tooltip_text = "Remove mark from this post" if is_marked else "Toggle mark on this post"

func _update_index_status(posts: Array[Dictionary], list_meta: Dictionary) -> void:
	var avail: bool = TypedRead.flag(state.room_fixture, "available")
	var kind: String = TypedRead.text(state.room_fixture, "kind")
	if not avail or not kind in ["notice board", "mailbox"]:
		index_status.text = ""
		index_status.visible = false
		_sync_footer_status()
		return
	var mode_label: String = TypedRead.text(list_meta, "label", "Inbox" if kind == "mailbox" else "Unread")
	var paging: bool = TypedRead.flag(list_meta, "paging")
	if posts.is_empty():
		index_status.text = "0 entries · %s" % mode_label
	else:
		index_status.text = "%d entries · %s%s" % [posts.size(), mode_label, " · loading…" if paging else ""]
	index_status.visible = true
	_sync_footer_status()

func _sync_footer_status() -> void:
	if index_status.visible and not index_status.text.is_empty():
		shell.set_status("%s · %s" % [fixture_label.text, index_status.text])
	else:
		shell.set_status(fixture_label.text)

func _sync_fixture() -> void:
	var fixture: Dictionary = state.room_fixture if state != null else {}
	var avail: bool = TypedRead.flag(fixture, "available")
	var label: String = TypedRead.text(fixture, "label")
	var kind: String = TypedRead.text(fixture, "kind")
	if avail:
		fixture_label.text = "%s (%s)" % [label, kind]
	else:
		fixture_label.text = "No board or mailbox in this room — showing captured room texts"
	var is_list_fixture: bool = avail and kind in ["notice board", "mailbox"]
	var mode: String = TypedRead.text(state.list_meta_for(TextReaderState.SCOPE_ROOM), "mode", "unread") if state != null else "unread"
	sort_button.visible = is_list_fixture and mode != "threads"
	if is_list_fixture:
		var is_mail: bool = kind == "mailbox"
		mode_unread_button.text = "Inbox" if is_mail else "Unread"
		mode_unread_button.tooltip_text = "Check mailbox inbox" if is_mail else "List unread posts on this board"
		mode_threads_button.visible = not is_mail
		mode_all_button.text = "Sent" if is_mail else "All"
		mode_all_button.tooltip_text = "List sent mail" if is_mail else "List full room board archive"
		board_query.placeholder_text = "#number or tail filter…" if is_mail else "#number, tail N, or search…"
		mode_unread_button.set_pressed_no_signal(mode == "unread")
		mode_recent_button.set_pressed_no_signal(mode == "tail")
		mode_threads_button.set_pressed_no_signal(mode == "threads")
		mode_all_button.set_pressed_no_signal(mode == "all" or mode == "sent")
		var opts: Array[Control] = [
			board_go,
			mode_unread_button,
			mode_recent_button,
			mode_threads_button,
			mode_all_button,
			next_unread_button,
			write_button,
		]
		shell.set_controls(board_query, opts)
	else:
		shell.set_controls(null, [])
	_sync_post_tools()
	var refresh_tip: String = "Read this room's %s" % kind if avail else "No readable board or fixture in this room"
	shell.set_refresh_state(refresh_tip, avail, true)
	write_button.disabled = not avail or kind != "notice board"
	if not avail:
		write_button.tooltip_text = "No board in this room to write on"
	elif kind != "notice board":
		write_button.tooltip_text = "Writing is only available at a bulletin board"
	else:
		write_button.tooltip_text = "Compose a post title on the command line"
	_sync_footer_status()

func repaint() -> void:
	HudStyle.tint(fixture_label, &"text_dim")
	HudStyle.tint(index_status, &"text_dim")
	shell.repaint()
