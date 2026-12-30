class_name PeoplePage
extends Node

signal whois_requested(named: String)
signal tell_requested(named: String)
signal escape_requested
signal status_changed

const ASKING: String = "Asking MUME…"
const DETAIL_WIDTH: float = 320.0
const FOOTER_HINT: String = "↑↓ Select · Enter to look up"
const IDLE_DETAIL: String = "Select a player or enter a name to look them up."
const NAME_COLUMN_WIDTH: float = 132.0

const ACCENT_MAP: Dictionary[String, String] = {
	"á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a", "å": "a",
	"é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i",
	"ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u",
	"ý": "y", "ÿ": "y",
	"ñ": "n", "ç": "c",
	"æ": "ae", "œ": "oe", "ß": "ss", "ð": "d", "þ": "th",
}

const COLUMNS: Array[Dictionary] = [
	{"title": "Name", "width": NAME_COLUMN_WIDTH, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &""},
	{"title": "Details", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &""},
]

var own_name: Callable = Callable()

var search_input := LineEdit.new()
var master_pane := VBoxContainer.new()
var list_head: HBoxContainer = null
var list_scroll: ScrollContainer = null
var rows := VBoxContainer.new()
var empty_label := HudStyle.text(ASKING, HudStyle.SMALL_SIZE, &"text_dim")

var detail_pane := VBoxContainer.new()
var detail_scroll: ScrollContainer = null
var detail_box := VBoxContainer.new()
var detail_title := HudStyle.label("Player details", HudStyle.TITLE_SIZE, &"title")
var detail_about := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var detail_status := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var detail_facts_holder := VBoxContainer.new()
var detail_bio := RichTextLabel.new()
var detail_actions := HBoxContainer.new()
var tell_button := Button.new()
var copy_button := Button.new()

var active_tab: String = PlayerList.WHO
var detail_wanted: bool = false

var _rosters: Dictionary[String, PlayerList] = {}
var _filtered: Array[PlayerList.Person] = []
var _row_nodes: Array[ListRow] = []
var _drawn: PackedStringArray = []
var _selected_index: int = -1
var _selected_name: String = ""
var _keyboard_picked: bool = false
var _asking_sources: Dictionary[String, bool] = {}
var _asking_whois: bool = false
var _requested_whois: String = ""
var _requested_display: String = ""
var _shown_player: String = ""
var _shown_copy_text: String = ""
var _last_card: WhoisCard = null
var _last_lines: PackedStringArray = []
var _whois_cache: Dictionary[String, Dictionary] = {}
var _blocked_reason: String = ""

func _init() -> void:
	name = "PeoplePage"
	search_input.name = "PeopleSearch"
	search_input.placeholder_text = "Filter or enter a player name…"
	search_input.clear_button_enabled = true
	search_input.custom_minimum_size.y = 32.0
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.text_changed.connect(_on_search_changed)
	search_input.gui_input.connect(_on_search_gui_input)

	master_pane.name = "PeopleMaster"
	master_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	master_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)

	list_head = HudStyle.list_head(COLUMNS)
	master_pane.add_child(list_head)

	rows.name = "PeopleRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	list_scroll = HudStyle.scroll_body(rows)
	list_scroll.custom_minimum_size.y = 144.0
	master_pane.add_child(list_scroll)

	empty_label.name = "PeopleEmpty"
	empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	empty_label.visible = true
	master_pane.add_child(empty_label)

	detail_pane.name = "PeopleDetail"
	detail_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_pane.add_theme_constant_override("separation", HudStyle.GAP)

	detail_box.name = "WhoisCardBox"
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_box.add_theme_constant_override("separation", HudStyle.GAP)

	detail_title.name = "DetailTitle"
	detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(detail_title)

	detail_about.name = "DetailAbout"
	detail_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_about.visible = false
	detail_box.add_child(detail_about)

	detail_status.name = "DetailStatus"
	detail_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_status.visible = false
	detail_box.add_child(detail_status)

	detail_facts_holder.name = "DetailFacts"
	detail_facts_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_facts_holder.visible = false
	detail_box.add_child(detail_facts_holder)

	detail_bio.name = "Whois"
	detail_bio.bbcode_enabled = true
	detail_bio.selection_enabled = true
	detail_bio.fit_content = true
	detail_bio.scroll_active = false
	detail_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_bio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_bio.add_theme_font_size_override("normal_font_size", HudStyle.WINDOW_BODY_SIZE)
	detail_bio.add_theme_font_override("normal_font", ShippedFonts.BOOK)
	detail_bio.text = AnsiText.escape(IDLE_DETAIL)
	detail_box.add_child(detail_bio)

	detail_scroll = HudStyle.scroll_body(detail_box)
	detail_scroll.custom_minimum_size.y = 160.0
	detail_pane.add_child(detail_scroll)

	detail_actions.name = "DetailActions"
	detail_actions.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	detail_actions.alignment = BoxContainer.ALIGNMENT_END
	detail_actions.visible = false
	detail_pane.add_child(detail_actions)

	HudStyle.window_button(tell_button, "Tell…")
	tell_button.name = "TellButton"
	tell_button.tooltip_text = "Write a tell to this player"
	tell_button.pressed.connect(_on_tell_pressed)
	detail_actions.add_child(tell_button)

	HudStyle.window_button(copy_button, "Copy")
	copy_button.name = "CopyButton"
	copy_button.tooltip_text = "Copy player details to clipboard"
	copy_button.pressed.connect(_on_copy_pressed)
	detail_actions.add_child(copy_button)

	repaint()

func mount(shell: WindowShell) -> void:
	shell.set_controls(search_input, [])
	shell.set_body_split(master_pane, detail_pane, DETAIL_WIDTH)
	shell.set_footer_actions([])
	shell.set_footer_hint(FOOTER_HINT)
	shell.set_status(status_text())

func set_tab(tab: String) -> void:
	if tab not in [PlayerList.WHO, PlayerList.WHERE, "whois"]:
		return
	active_tab = tab
	_rebuild_list(true)
	if tab == "whois" and not detail_wanted:
		_show_last_detail()
	status_changed.emit()

func leave_detail() -> void:
	detail_wanted = false
	_show_idle_detail()

func _show_last_detail() -> void:
	if _asking_whois and not _requested_whois.is_empty():
		_show_pending_detail(_requested_display)
	else:
		_render_whois(_last_lines, _last_card, _shown_player)

func set_roster(source: String, list: PlayerList) -> void:
	if list == null:
		_rosters.erase(source)
	else:
		_rosters[source] = list
	if source == _active_list_source() or (active_tab == "whois" and source in [PlayerList.WHO, PlayerList.WHERE]):
		_rebuild_list(true)
	status_changed.emit()

func set_asking(source: String, on: bool) -> void:
	if source == "whois":
		_asking_whois = on
		if on and not _requested_display.is_empty():
			_show_pending_detail(_requested_display)
	else:
		_asking_sources[source] = on
		if source == _active_list_source():
			_update_empty_state()
	status_changed.emit()

func set_blocked_reason(reason: String) -> void:
	_blocked_reason = reason
	status_changed.emit()

func prefill_search(named: String) -> void:
	var clean: String = named.strip_edges()
	search_input.text = clean
	search_input.caret_column = clean.length()
	_keyboard_picked = false
	_rebuild_list(false)

func request_whois_for(named: String, emit_request: bool = true, manual: bool = false) -> void:
	var clean: String = named.strip_edges()
	if clean.is_empty():
		return
	var key: String = fold_name(clean)
	detail_wanted = true
	_requested_whois = key
	_requested_display = clean
	_shown_player = clean
	if not manual and _whois_cache.has(key):
		_render_cached(key)
	else:
		_show_pending_detail(clean)
	if emit_request:
		whois_requested.emit(clean)

func has_cached_whois(named: String) -> bool:
	return _whois_cache.has(fold_name(named))

func show_cached_whois(named: String) -> bool:
	var key: String = fold_name(named)
	if not _whois_cache.has(key):
		return false
	detail_wanted = true
	_requested_whois = ""
	_render_cached(key)
	return true

func cancel_pending_whois(named: String, reason: String = "") -> void:
	_requested_whois = ""
	if not reason.is_empty():
		set_blocked_reason(reason)
	if show_cached_whois(named):
		return
	if _last_card != null or not _last_lines.is_empty():
		_render_whois(_last_lines, _last_card, _shown_player)
	else:
		_show_idle_detail()

func show_whois(lines: PackedStringArray, card: WhoisCard, answered_for: String = "") -> void:
	var target_folded: String = ""
	if card != null and not card.asked.is_empty():
		target_folded = fold_name(card.asked)
	elif card != null and not card.name.is_empty():
		target_folded = fold_name(card.name)
	elif not answered_for.is_empty():
		target_folded = fold_name(answered_for)

	if not target_folded.is_empty() and (card != null or not lines.is_empty()):
		_whois_cache[target_folded] = {
			"lines": lines.duplicate(),
			"card": card,
			"answered_for": answered_for,
		}

	# Late response for an earlier selection cannot overwrite the current selection.
	if not _requested_whois.is_empty() and not target_folded.is_empty() and target_folded != _requested_whois:
		return

	if not _requested_whois.is_empty() and (card != null or not lines.is_empty()):
		_requested_whois = ""

	_render_whois(lines, card, answered_for)

func _render_cached(key: String) -> void:
	var entry: Dictionary = _whois_cache.get(key, {})
	if entry.is_empty():
		return
	var cached_lines: PackedStringArray = entry.get("lines", PackedStringArray()) as PackedStringArray
	var cached_card: WhoisCard = entry.get("card") as WhoisCard
	var cached_for: String = TypedRead.text(entry, "answered_for")
	_render_whois(cached_lines, cached_card, cached_for)

func _render_whois(lines: PackedStringArray, card: WhoisCard, answered_for: String = "") -> void:
	_last_card = card
	_last_lines = lines.duplicate()
	if not detail_wanted and active_tab != "whois":
		_show_idle_detail()
		return
	if card == null and lines.is_empty():
		if _asking_whois and not _requested_display.is_empty():
			_show_pending_detail(_requested_display)
		else:
			_show_idle_detail()
		return

	_clear_facts()
	if card != null:
		_shown_player = card.name
		detail_title.text = card.full_name if not card.full_name.is_empty() else card.name
		detail_about.text = card.about
		detail_about.visible = not card.about.is_empty()
		var incomplete: bool = card.text.contains("(The reply was cut short)")
		var seen_text: String = ""
		var pairs: Array = []
		for fact: PackedStringArray in card.facts:
			if fact.size() < 2:
				continue
			if fact[0] == "Seen" and seen_text.is_empty():
				seen_text = fact[1]
			pairs.append([fact[0], fact[1]])
		var status_parts: PackedStringArray = []
		if not seen_text.is_empty():
			status_parts.append(seen_text)
		if incomplete:
			status_parts.append("Incomplete reply")
		detail_status.text = " · ".join(status_parts)
		detail_status.visible = not detail_status.text.is_empty()
		if not pairs.is_empty():
			detail_facts_holder.add_child(HudStyle.fact_rows(pairs))
			detail_facts_holder.visible = true
		else:
			detail_facts_holder.visible = false
		var bio_text: String = card.text
		detail_bio.text = AnsiText.escape(bio_text)
		detail_bio.visible = not bio_text.is_empty()
		_shown_copy_text = _plain_card_text(card)
		_sync_detail_actions(card.name)
	else:
		if not _requested_display.is_empty() and (answered_for.is_empty() or fold_name(answered_for) == fold_name(_requested_display)):
			_shown_player = _requested_display
		else:
			_shown_player = answered_for if not answered_for.is_empty() else _requested_display
		detail_title.text = _shown_player if not _shown_player.is_empty() else "Player details"
		detail_about.visible = false
		detail_status.visible = false
		detail_facts_holder.visible = false
		var joined: String = "\n".join(lines)
		detail_bio.text = AnsiText.escape(joined)
		detail_bio.visible = true
		_shown_copy_text = joined
		_sync_detail_actions(_shown_player)

func clear_all() -> void:
	_rosters.clear()
	_filtered.clear()
	_selected_index = -1
	_selected_name = ""
	_keyboard_picked = false
	_requested_whois = ""
	_requested_display = ""
	_shown_player = ""
	_shown_copy_text = ""
	_last_card = null
	_last_lines.clear()
	_whois_cache.clear()
	_asking_sources.clear()
	_asking_whois = false
	detail_wanted = false
	_blocked_reason = ""
	search_input.text = ""
	_rebuild_list(false)
	_show_idle_detail()
	status_changed.emit()

func current_whois_target() -> String:
	if not _shown_player.is_empty():
		return _shown_player
	if not _requested_display.is_empty():
		return _requested_display
	return _selected_name

func status_text() -> String:
	if not _blocked_reason.is_empty():
		return _blocked_reason
	var src: String = _active_list_source()
	var list: PlayerList = _rosters.get(src)
	if list == null:
		return ASKING if _asking_whois or TypedRead.flag(_asking_sources, src) else ""
	var total: int = list.people.size()
	var unit: String = "nearby" if src == PlayerList.WHERE else "online"
	var query: String = search_input.text.strip_edges()
	if total == 0:
		return list.note if not list.note.is_empty() else ("0 " + unit)
	if query.is_empty():
		return "%d %s" % [total, unit]
	return "%d %s · %d shown" % [total, unit, _filtered.size()]

func filtered_names() -> PackedStringArray:
	var out: PackedStringArray = []
	for person: PlayerList.Person in _filtered:
		out.append(person.name)
	return out

func selected_name() -> String:
	if _selected_index >= 0 and _selected_index < _filtered.size():
		return _filtered[_selected_index].name
	return ""

func submit_search() -> void:
	var typed: String = search_input.text.strip_edges()
	if _keyboard_picked and _selected_index >= 0 and _selected_index < _filtered.size():
		request_whois_for(_filtered[_selected_index].name, true)
		return
	if not typed.is_empty():
		request_whois_for(typed, true)
		return
	if _selected_index >= 0 and _selected_index < _filtered.size():
		request_whois_for(_filtered[_selected_index].name, true)

func step_selection(delta: int) -> void:
	if _filtered.is_empty():
		_selected_index = -1
		_selected_name = ""
		return
	if _selected_index < 0:
		_selected_index = 0 if delta >= 0 else _filtered.size() - 1
	else:
		_selected_index = clampi(_selected_index + delta, 0, _filtered.size() - 1)
	_keyboard_picked = true
	_selected_name = _filtered[_selected_index].name
	_sync_row_selection()

func click_row(index: int) -> void:
	if index < 0 or index >= _filtered.size():
		return
	_selected_index = index
	_selected_name = _filtered[index].name
	_keyboard_picked = true
	_sync_row_selection()
	request_whois_for(_selected_name, true)

func repaint() -> void:
	HudStyle.tint(empty_label, &"text_dim")
	HudStyle.tint(detail_title, &"title")
	HudStyle.tint(detail_about, &"text_dim")
	HudStyle.tint(detail_status, &"text_dim")
	detail_bio.add_theme_color_override("default_color", HudStyle.ink(detail_bio, &"text"))

func _exit_tree() -> void:
	dispose()

func dispose() -> void:
	own_name = Callable()
	for node: Control in [search_input, master_pane, detail_pane]:
		if is_instance_valid(node) and node.get_parent() == null:
			node.queue_free()

static func fold_name(word: String) -> String:
	var lowered: String = word.strip_edges().to_lower()
	var out: String = ""
	for i: int in range(lowered.length()):
		var ch: String = lowered.substr(i, 1)
		out += ACCENT_MAP.get(ch, ch)
	return out

static func filter_people(people: Array[PlayerList.Person], query: String) -> Array[PlayerList.Person]:
	var clean: String = fold_name(query)
	if clean.is_empty():
		return people.duplicate()
	var exact: Array[PlayerList.Person] = []
	var prefix: Array[PlayerList.Person] = []
	var substr: Array[PlayerList.Person] = []
	for person: PlayerList.Person in people:
		var folded: String = fold_name(person.name)
		if folded == clean:
			exact.append(person)
		elif folded.begins_with(clean):
			prefix.append(person)
		elif folded.contains(clean):
			substr.append(person)
	var out: Array[PlayerList.Person] = []
	out.append_array(exact)
	out.append_array(prefix)
	out.append_array(substr)
	return out

static func whois_text(lines: PackedStringArray, card: WhoisCard, on: Control) -> String:
	if card == null:
		return AnsiText.escape("\n".join(lines))
	var dim: String = HudStyle.ink(on, &"text_dim").to_html(false)
	var out: String = "[color=#%s]%s[/color]\n%s" % [HudStyle.ink(on, &"title").to_html(false), AnsiText.escape(card.full_name), AnsiText.escape(card.about)]
	if not card.facts.is_empty():
		out += "\n[table=2]"
		for fact: PackedStringArray in card.facts:
			out += "[cell padding=0,0,%d,0][color=#%s]%s[/color][/cell][cell expand=1]%s[/cell]" % [HudStyle.GAP_GROUP, dim, AnsiText.escape(fact[0]), AnsiText.escape(fact[1])]
		out += "[/table]"
	if not card.text.is_empty():
		out += "\n" + AnsiText.escape(card.text)
	return out

func _active_list_source() -> String:
	return PlayerList.WHERE if active_tab == PlayerList.WHERE else PlayerList.WHO

func _rebuild_list(preserve_scroll: bool) -> void:
	var prev_scroll: int = list_scroll.scroll_vertical if preserve_scroll else 0
	var prev_selected_folded: String = fold_name(_selected_name) if not _selected_name.is_empty() else ""
	var src: String = _active_list_source()
	var list: PlayerList = _rosters.get(src)
	var where_lookup: Dictionary[String, PlayerList.Person] = {}
	if active_tab == "whois" and _rosters.has(PlayerList.WHERE):
		var where_list: PlayerList = _rosters[PlayerList.WHERE]
		if where_list != null:
			for wp: PlayerList.Person in where_list.people:
				where_lookup[fold_name(wp.name)] = wp

	var source_people: Array[PlayerList.Person] = list.people if list != null else ([] as Array[PlayerList.Person])
	_filtered = filter_people(source_people, search_input.text)

	var details: PackedStringArray = []
	var drawn: PackedStringArray = []
	var new_index: int = -1
	for i: int in range(_filtered.size()):
		var person: PlayerList.Person = _filtered[i]
		details.append(_details_for(person, where_lookup))
		drawn.append(person.name + "\n" + details[i])
		if not prev_selected_folded.is_empty() and fold_name(person.name) == prev_selected_folded:
			new_index = i
	if drawn != _drawn:
		_drawn = drawn
		_draw_rows(details)

	_selected_index = new_index
	if _selected_index >= 0 and _selected_index < _filtered.size():
		_selected_name = _filtered[_selected_index].name
	else:
		_selected_name = ""
		_keyboard_picked = false
	_sync_row_selection()
	_update_empty_state()
	if preserve_scroll:
		list_scroll.scroll_vertical = prev_scroll

func _draw_rows(details: PackedStringArray) -> void:
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	_row_nodes.clear()
	for i: int in range(_filtered.size()):
		var row := ListRow.new([_filtered[i].name, details[i]], COLUMNS)
		row.name = _filtered[i].name.validate_node_name()
		row.index = i
		row.picked.connect(_on_row_picked.bind(i))
		row.activated.connect(_on_row_picked.bind(i))
		rows.add_child(row)
		_row_nodes.append(row)

func _details_for(person: PlayerList.Person, where_lookup: Dictionary[String, PlayerList.Person]) -> String:
	var words: PackedStringArray = []
	if not person.mark.is_empty():
		words.append("[%s]" % person.mark)
	if not person.about.is_empty():
		words.append(person.about)
	if not person.state.is_empty():
		words.append("(%s)" % person.state.to_lower())
	if active_tab == "whois":
		var wp: PlayerList.Person = where_lookup.get(fold_name(person.name))
		if wp != null and not wp.about.is_empty():
			words.append("· " + wp.about)
	return " ".join(words)

func _sync_row_selection() -> void:
	for i: int in range(_row_nodes.size()):
		_row_nodes[i].set_picked(i == _selected_index)
	if _selected_index >= 0 and _selected_index < _row_nodes.size() and list_scroll.is_inside_tree():
		list_scroll.ensure_control_visible(_row_nodes[_selected_index])

func _update_empty_state() -> void:
	var src: String = _active_list_source()
	var asking: bool = TypedRead.flag(_asking_sources, src)
	var list: PlayerList = _rosters.get(src)
	var query: String = search_input.text.strip_edges()
	if not _filtered.is_empty():
		empty_label.visible = false
		list_scroll.visible = true
		return
	list_scroll.visible = false
	empty_label.visible = true
	if asking and list == null:
		empty_label.text = ASKING
	elif not query.is_empty():
		empty_label.text = "No online match. Press Enter to look up '%s'." % query
	elif list != null and not list.note.is_empty():
		empty_label.text = list.note
	elif asking:
		empty_label.text = ASKING
	else:
		empty_label.text = "No players listed."

func _show_pending_detail(named: String) -> void:
	_clear_facts()
	detail_title.text = named
	detail_about.visible = false
	detail_status.text = "Looking up %s…" % named
	detail_status.visible = true
	detail_facts_holder.visible = false
	detail_bio.visible = false
	_shown_copy_text = ""
	_sync_detail_actions(named)

func _show_idle_detail() -> void:
	_clear_facts()
	detail_title.text = "Player details"
	detail_about.visible = false
	detail_status.visible = false
	detail_facts_holder.visible = false
	detail_bio.text = AnsiText.escape(IDLE_DETAIL)
	detail_bio.visible = true
	detail_actions.visible = false

func _clear_facts() -> void:
	for child: Node in detail_facts_holder.get_children():
		detail_facts_holder.remove_child(child)
		child.queue_free()

func _sync_detail_actions(named: String) -> void:
	var clean: String = named.strip_edges()
	var own: String = fold_name(TypedRead.text_of(own_name.call())) if own_name.is_valid() else ""
	var is_own: bool = not own.is_empty() and fold_name(clean) == own
	tell_button.visible = not clean.is_empty() and not is_own
	tell_button.tooltip_text = "Write a tell to " + clean
	copy_button.visible = not _shown_copy_text.is_empty()
	detail_actions.visible = tell_button.visible or copy_button.visible

static func _plain_card_text(card: WhoisCard) -> String:
	var lines: PackedStringArray = [card.full_name]
	if not card.about.is_empty():
		lines.append(card.about)
	for fact: PackedStringArray in card.facts:
		if fact.size() >= 2:
			lines.append("%s: %s" % [fact[0], fact[1]])
	if not card.text.is_empty():
		lines.append(card.text)
	return "\n".join(lines)

func _on_search_changed(_value: String) -> void:
	_keyboard_picked = false
	_rebuild_list(false)
	status_changed.emit()

func _on_search_gui_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	match key.keycode:
		KEY_DOWN:
			step_selection(1)
			search_input.accept_event()
		KEY_UP:
			step_selection(-1)
			search_input.accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			submit_search()
			search_input.accept_event()
		KEY_ESCAPE:
			escape_requested.emit()
			search_input.accept_event()

func _on_row_picked(_row: ListRow, index: int) -> void:
	click_row(index)

func _on_tell_pressed() -> void:
	if not _shown_player.is_empty():
		tell_requested.emit(_shown_player)

func _on_copy_pressed() -> void:
	if not _shown_copy_text.is_empty() and ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(_shown_copy_text)
