class_name RoomReaderWindow
extends PanelContainer

signal closed
signal command_requested(command: String)
signal prompt_requested(prefix: String)

var title := HudStyle.label("Room Reader", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var write_button := Button.new()
var refresh_button := Button.new()
var fixture_label := HudStyle.text("No board or mailbox in this room — showing captured room texts", HudStyle.SMALL_SIZE, &"text_dim")
var split := BoxContainer.new()
var index_scroll := ScrollContainer.new()
var index_box := VBoxContainer.new()
var pane := ReaderPane.new()

var state: TextReaderState = null
var selected_post: int = -1
var selected_doc_id: String = ""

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
	split.add_child(pane)

	_sync_fixture()
	pane.show_empty("Look at a room board, check a mailbox, or read a sign")

func bind(source: TextReaderState) -> void:
	state = source
	if state == null:
		return
	state.room_board_changed.connect(func(_avail: bool, _label: String, _target: String, _kind: String) -> void:
		_sync_fixture())
	state.board_list_updated.connect(func(scope: String, _section: String, _posts: Array[Dictionary], _board_title: String) -> void:
		if scope == TextReaderState.SCOPE_ROOM:
			_sync_fixture()
			rebuild_index())
	state.document_opened.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_ROOM:
			selected_doc_id = str(doc.get("id", ""))
			rebuild_index()
			pane.show_document(doc))
	state.document_updated.connect(func(scope: String, doc: Dictionary) -> void:
		if scope == TextReaderState.SCOPE_ROOM and str(doc.get("id", "")) == selected_doc_id:
			pane.show_document(doc))
	state.pager_changed.connect(func(active: bool, prompt: String, pct: int, narrow: bool) -> void:
		pane.set_pager(active, prompt, pct, narrow))
	_sync_fixture()
	rebuild_index()

func open() -> void:
	if visible:
		DialogStack.raise(self)
	else:
		show()
	_sync_fixture()
	rebuild_index()

func close() -> void:
	visible = false
	closed.emit()

func refresh_room() -> void:
	if state == null:
		return
	var cmd: String = state.refresh_command_for_room()
	if not cmd.is_empty():
		command_requested.emit(cmd)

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
	for row: Dictionary in state.posts_for(TextReaderState.SCOPE_ROOM):
		var num: int = int(row.get("number", 0))
		var btn := Button.new()
		HudStyle.window_button(btn, "#%d %s" % [num, str(row.get("title", ""))], &"primary" if num == selected_post else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		var author: String = str(row.get("author", ""))
		if not author.is_empty():
			btn.tooltip_text = "%s · %s" % [author, str(row.get("date", ""))]
		btn.pressed.connect(_open_post.bind(num))
		index_box.add_child(btn)
		rows_added += 1
	for doc: Dictionary in state.docs_for(TextReaderState.SCOPE_ROOM):
		var doc_id: String = str(doc.get("id", ""))
		var btn := Button.new()
		HudStyle.window_button(btn, str(doc.get("title", "Room text")), &"primary" if doc_id == selected_doc_id else &"")
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.pressed.connect(_select_doc.bind(doc_id, doc))
		index_box.add_child(btn)
		rows_added += 1
	if rows_added == 0:
		var empty := HudStyle.text("No room posts or texts read here yet", HudStyle.SMALL_SIZE, &"text_dim")
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		index_box.add_child(empty)

func _open_post(num: int) -> void:
	selected_post = num
	command_requested.emit("read %d" % num)

func _select_doc(doc_id: String, doc: Dictionary) -> void:
	selected_doc_id = doc_id
	pane.show_document(doc)

func _sync_fixture() -> void:
	var fixture: Dictionary = state.room_fixture if state != null else {}
	var avail: bool = bool(fixture.get("available", false))
	var label: String = str(fixture.get("label", ""))
	var kind: String = str(fixture.get("kind", ""))
	if avail:
		fixture_label.text = "%s (%s)" % [label, kind]
	else:
		fixture_label.text = "No board or mailbox in this room — showing captured room texts"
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
