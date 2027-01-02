class_name SlotPopover
extends PanelContainer

signal manage_requested(slot_number: int)

const TAB_SKILLS: int = 0
const TAB_ALIASES: int = 1
const TAB_SWITCHES: int = 2
const TAB_COMMAND: int = 3
const TAB_TITLES: PackedStringArray = ["Skills & Spells", "Aliases", "Switches", "Command"]
const LIST_HEIGHT: float = 216.0
const ICON_PX: int = 18
const KEY_WAIT: String = "Press key…"
const KEY_SET: String = "Set key…"

var action_bar: ActionBar = null
var rows: Array[ActionButtons] = []
var engine: CommandEngine = null
var bindings: InputBindings = null
var slot: int = 1
var capturing: bool = false
var move_key: String = ""
var _anchor_rect := Rect2()
var _show_other_skills: bool = false
var _chosen_icon: String = ""
var _first_skill: String = ""
var _first_alias: String = ""
var _first_switch: String = ""

var title_label := HudStyle.text("Slot 1", HudStyle.BODY_SIZE, &"title")
var key_button := Button.new()
var unbind_button := Button.new()
var manage_button := Button.new()
var close_button := Button.new()
var exchange_bar := HBoxContainer.new()
var exchange_label := HudStyle.text("Temporary (by an action)", HudStyle.TINY_SIZE, &"partial")
var restore_button := Button.new()
var keep_button := Button.new()
var speed_bar := HBoxContainer.new()
var speed_picker := OptionButton.new()
var tabs := TabBar.new()
var search_field := LineEdit.new()
var list_scroll := ScrollContainer.new()
var list_box := VBoxContainer.new()
var command_pane := VBoxContainer.new()
var command_field := LineEdit.new()
var label_field := LineEdit.new()
var icon_button := Button.new()
var ask_toggle := CheckBox.new()
var ask_field := LineEdit.new()
var save_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var clear_button := Button.new()
var swap_button := Button.new()
var lock_box := CheckBox.new()
var swap_menu := PopupMenu.new()
var icon_picker := SlotIconPicker.new()

func _init() -> void:
	name = "SlotPopover"
	visible = false
	WindowPlace.fit(self, &"compact")
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(column)
	title_label.name = "SlotTitle"
	HudStyle.cut_with_dots(title_label)
	HudStyle.window_button(key_button, KEY_SET, &"", start_capture)
	key_button.name = "KeyButton"
	key_button.tooltip_text = "Set key for this slot"
	HudStyle.window_button(unbind_button, "Unbind", &"", unbind_key)
	unbind_button.name = "UnbindKey"
	unbind_button.tooltip_text = "Remove this slot's bound key"
	HudStyle.window_button(manage_button, "Manage all…", &"", open_manage)
	manage_button.name = "ManageAll"
	close_button.name = "CloseButton"
	var head: HBoxContainer = HudStyle.window_head(title_label, close, [key_button, unbind_button, manage_button] as Array[Control], close_button)
	column.add_child(head)
	exchange_bar.name = "ExchangeBar"
	exchange_bar.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	exchange_bar.visible = false
	exchange_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exchange_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	exchange_bar.add_child(exchange_label)
	HudStyle.window_button(restore_button, "Restore saved", &"", _restore_saved)
	restore_button.name = "RestoreSaved"
	exchange_bar.add_child(restore_button)
	HudStyle.window_button(keep_button, "Keep", &"", _keep_exchanged)
	keep_button.name = "KeepExchanged"
	exchange_bar.add_child(keep_button)
	column.add_child(exchange_bar)
	speed_bar.name = "SpeedBar"
	speed_bar.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	speed_bar.visible = false
	speed_bar.add_child(HudStyle.text("Casting speed:", HudStyle.TINY_SIZE, &"text_dim"))
	speed_picker.name = "CastingSpeed"
	for item_label: String in ActionBar.EFFORT_LABELS:
		speed_picker.add_item(item_label)
	speed_picker.tooltip_text = "Choose whether HUD casting speed affects this spell"
	speed_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(speed_picker)
	speed_picker.item_selected.connect(_on_speed_selected)
	speed_bar.add_child(speed_picker)
	column.add_child(speed_bar)
	tabs.name = "ModeTabs"
	for title: String in TAB_TITLES:
		tabs.add_tab(title)
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.clip_tabs = true
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.tab_changed.connect(_on_tab_changed)
	column.add_child(tabs)
	search_field.name = "Search"
	search_field.placeholder_text = "Search…"
	search_field.clear_button_enabled = true
	search_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	search_field.text_changed.connect(func(_t: String) -> void: _rebuild_list())
	search_field.text_submitted.connect(_submit_search)
	column.add_child(search_field)
	list_scroll.name = "ListScroll"
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.custom_minimum_size.y = LIST_HEIGHT
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_box.name = "ListBox"
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	list_scroll.add_child(list_box)
	column.add_child(list_scroll)
	_build_command_pane()
	column.add_child(command_pane)
	note.name = "Note"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.visible = false
	column.add_child(note)
	column.add_child(HudStyle.rule())
	var foot := HBoxContainer.new()
	foot.name = "Footer"
	foot.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(foot)
	HudStyle.window_button(clear_button, "Clear", &"danger", clear_slot)
	clear_button.name = "ClearSlot"
	foot.add_child(clear_button)
	HudStyle.window_button(swap_button, "Swap with…", &"", _open_swap_menu)
	swap_button.name = "SwapWith"
	foot.add_child(swap_button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	lock_box.name = "LockBar"
	lock_box.text = "Lock bar"
	lock_box.tooltip_text = "Prevent dragging action bar cells"
	lock_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(lock_box)
	lock_box.toggled.connect(func(on: bool) -> void:
		if action_bar != null:
			action_bar.set_locked(on))
	foot.add_child(lock_box)
	swap_menu.name = "SwapMenu"
	swap_menu.id_pressed.connect(_swap_with)
	add_child(swap_menu)
	icon_picker.icon_picked.connect(_on_icon_picked)
	add_child(icon_picker)

func _build_command_pane() -> void:
	command_pane.name = "CommandPane"
	command_pane.visible = false
	command_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	command_pane.add_child(HudStyle.text("Command", HudStyle.TINY_SIZE, &"text_dim"))
	command_field.name = "Command"
	command_field.placeholder_text = "Command line ($target, $door, $0 …)"
	command_field.add_theme_font_override(&"font", HudStyle.monospace())
	command_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	command_field.text_submitted.connect(func(_t: String) -> void: save_command())
	command_pane.add_child(command_field)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	for token: String in ["$target", "$door", "$0"]:
		var chip := HudStyle.window_button(null, token, &"", func() -> void: _insert_token(token))
		chip.add_theme_font_override(&"font", HudStyle.monospace())
		chips.add_child(chip)
	command_pane.add_child(chips)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	command_pane.add_child(meta)
	label_field.name = "Label"
	label_field.placeholder_text = "Short label"
	label_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	label_field.text_submitted.connect(func(_t: String) -> void: save_command())
	meta.add_child(label_field)
	HudStyle.window_button(icon_button, SlotsPage.NO_ICON_WORDS, &"", _open_icon_picker)
	icon_button.name = "IconButton"
	icon_button.add_theme_constant_override("icon_max_width", ICON_PX)
	meta.add_child(icon_button)
	var ask_row := HBoxContainer.new()
	ask_row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	command_pane.add_child(ask_row)
	ask_toggle.name = "AskToggle"
	ask_toggle.text = "Ask on click"
	ask_toggle.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(ask_toggle)
	ask_toggle.toggled.connect(func(on: bool) -> void:
		ask_field.visible = on
		if on and ask_field.is_inside_tree():
			ask_field.grab_focus())
	ask_row.add_child(ask_toggle)
	ask_field.name = "AskField"
	ask_field.placeholder_text = "Prompt label (e.g. tell:)"
	ask_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	ask_field.visible = false
	ask_field.text_submitted.connect(func(_t: String) -> void: save_command())
	ask_row.add_child(ask_field)
	var save_row := HBoxContainer.new()
	save_row.alignment = BoxContainer.ALIGNMENT_END
	HudStyle.window_button(save_button, "Save", &"primary", save_command)
	save_button.name = "SaveCommand"
	save_row.add_child(save_button)
	command_pane.add_child(save_row)

func bind(bar: ActionBar, cell_rows: Array[ActionButtons], with_engine: CommandEngine, with_bindings: InputBindings) -> void:
	if action_bar != null and action_bar != bar and action_bar.lock_changed.is_connected(_on_lock_changed):
		action_bar.lock_changed.disconnect(_on_lock_changed)
	action_bar = bar
	if action_bar != null and not action_bar.lock_changed.is_connected(_on_lock_changed):
		action_bar.lock_changed.connect(_on_lock_changed)
	rows = cell_rows
	engine = with_engine
	bindings = with_bindings

func _on_lock_changed(on: bool) -> void:
	lock_box.set_pressed_no_signal(on)

func open_for(number: int, anchor: Rect2 = Rect2()) -> void:
	slot = number
	_anchor_rect = anchor
	capturing = false
	move_key = ""
	_show_other_skills = false
	search_field.text = ""
	_set_note("")
	var entry: Dictionary = _entry()
	_fill_command_fields(entry)
	var initial_tab: int = _tab_for(entry)
	tabs.set_tab_disabled(TAB_ALIASES, engine == null)
	tabs.set_tab_disabled(TAB_SWITCHES, engine == null)
	tabs.current_tab = initial_tab
	_refresh_header()
	_apply_tab(initial_tab)
	HudStyle.window_type(self)
	DialogStack.present(self)
	_place()
	if initial_tab != TAB_COMMAND and search_field.is_inside_tree():
		search_field.grab_focus()
	elif initial_tab == TAB_COMMAND and command_field.is_inside_tree():
		command_field.grab_focus()

func close() -> void:
	end_capture()
	if icon_picker.visible:
		icon_picker.hide()
	if swap_menu.visible:
		swap_menu.hide()
	visible = false

func open_manage() -> void:
	var kept: int = slot
	close()
	manage_requested.emit(kept)

func _place() -> void:
	if not is_inside_tree():
		return
	reset_size()
	var area: Rect2 = get_viewport().get_visible_rect()
	var wanted: Vector2 = get_combined_minimum_size().max(Vector2(380.0, 320.0))
	wanted = wanted.min(area.size - Vector2(16.0, 16.0)).max(Vector2(320.0, 240.0))
	size = wanted.floor()
	if _anchor_rect.has_area():
		var pos := Vector2(_anchor_rect.get_center().x - size.x * 0.5, _anchor_rect.position.y - size.y - 6.0)
		if pos.y < area.position.y + 8.0:
			pos.y = _anchor_rect.end.y + 6.0
		position = pos.clamp(area.position + Vector2(8.0, 8.0), (area.end - size - Vector2(8.0, 8.0)).max(area.position)).floor()
	else:
		position = ((area.size - size) * 0.5).floor()

func first_match() -> String:
	match tabs.current_tab:
		TAB_SKILLS:
			return _first_skill
		TAB_ALIASES:
			return _first_alias
		TAB_SWITCHES:
			return _first_switch
	return ""

func _row() -> ActionButtons:
	for row: ActionButtons in rows:
		if slot >= row.first_slot and slot < row.first_slot + row.places:
			return row
	return null

func _entry() -> Dictionary:
	var row: ActionButtons = _row()
	return row.entry_at(slot - row.first_slot) if row != null else {}

func _tab_for(entry: Dictionary) -> int:
	if entry.is_empty():
		return TAB_SKILLS
	if not ActionButtons.is_command(entry):
		return TAB_SKILLS
	var cmd: String = TypedRead.text(entry, "command")
	if not CommandEngine.switch_of(cmd).is_empty():
		return TAB_SWITCHES
	if engine != null and engine.effective_aliases().has(cmd) and TypedRead.text(entry, "name") == cmd:
		return TAB_ALIASES
	return TAB_COMMAND

func _refresh_header() -> void:
	var entry: Dictionary = _entry()
	var row: ActionButtons = _row()
	var place: int = slot - row.first_slot if row != null else -1
	var shown_key: String = ActionButtons.key_in(bindings, entry, slot)
	var own_slot_keys: PackedStringArray = SlotsPage.slot_keys(bindings, slot)
	var slot_key: String = own_slot_keys[0] if not own_slot_keys.is_empty() else ""
	title_label.text = "Slot %d" % slot if entry.is_empty() else "Slot %d · %s" % [slot, TypedRead.text(entry, "name")]
	key_button.text = KEY_WAIT if capturing else (slot_key if not slot_key.is_empty() else (shown_key if not shown_key.is_empty() else KEY_SET))
	key_button.tooltip_text = "Press any key (Esc cancels)" if capturing else "Set key for this slot"
	key_button.disabled = engine == null or row == null
	unbind_button.visible = not own_slot_keys.is_empty()
	unbind_button.disabled = engine == null
	clear_button.disabled = entry.is_empty()
	exchange_bar.visible = row != null and place >= 0 and row.is_exchanged(place)
	var is_spell_entry: bool = row != null and not entry.is_empty() and row.is_spell(entry) and action_bar != null
	speed_bar.visible = is_spell_entry
	if is_spell_entry:
		var mode: String = action_bar.spell_effort_of(TypedRead.text(entry, "name"))
		var mode_idx: int = ActionBar.EFFORT_MODES.find(mode)
		speed_picker.select(mode_idx if mode_idx >= 0 else 1)
	if action_bar != null:
		lock_box.set_pressed_no_signal(action_bar.is_locked())

func _on_speed_selected(index: int) -> void:
	var entry: Dictionary = _entry()
	if action_bar == null or entry.is_empty() or index < 0 or index >= ActionBar.EFFORT_MODES.size():
		return
	var spell_name: String = TypedRead.text(entry, "name")
	if action_bar.set_spell_effort(spell_name, ActionBar.EFFORT_MODES[index]):
		_set_note("Casting speed for %s set to %s." % [spell_name, speed_picker.get_item_text(index)])

func _fill_command_fields(entry: Dictionary) -> void:
	if ActionButtons.is_command(entry):
		label_field.text = TypedRead.text(entry, "name")
		command_field.text = TypedRead.text(entry, "command")
		var ask: String = TypedRead.text(entry, "ask")
		ask_toggle.set_pressed_no_signal(not ask.is_empty())
		ask_field.text = ask
		ask_field.visible = not ask.is_empty()
		_chosen_icon = TypedRead.text(entry, "icon")
	else:
		label_field.text = ""
		command_field.text = ""
		ask_toggle.set_pressed_no_signal(false)
		ask_field.text = ""
		ask_field.visible = false
		_chosen_icon = ""
	_refresh_icon_button()

func _refresh_icon_button() -> void:
	icon_button.text = SlotIconPicker.label_of(_chosen_icon)
	var row: ActionButtons = _row()
	icon_button.icon = row.picture_of(_chosen_icon) if row != null and not _chosen_icon.is_empty() else null

func _on_tab_changed(index: int) -> void:
	_set_note("")
	_apply_tab(index)
	_place.call_deferred()

func _apply_tab(index: int) -> void:
	var is_cmd: bool = index == TAB_COMMAND
	search_field.visible = not is_cmd
	list_scroll.visible = not is_cmd
	command_pane.visible = is_cmd
	if not is_cmd:
		search_field.placeholder_text = "Search %s…" % TAB_TITLES[index].to_lower()
		_rebuild_list()

func _rebuild_list() -> void:
	for child: Node in list_box.get_children():
		list_box.remove_child(child)
		child.queue_free()
	_first_skill = ""
	_first_alias = ""
	_first_switch = ""
	match tabs.current_tab:
		TAB_SKILLS:
			_fill_skills()
		TAB_ALIASES:
			_fill_aliases()
		TAB_SWITCHES:
			_fill_switches()
	HudStyle.window_type(list_box)

func _fill_skills() -> void:
	var row: ActionButtons = _row()
	if row == null:
		return
	var needle: String = search_field.text.strip_edges().to_lower()
	var known_list: PackedStringArray = []
	if row.known != null and row.known.known:
		for skill: String in row.known.rows:
			if row.usable_skill(skill):
				known_list.append(skill)
		known_list.sort()
	var matching_known: PackedStringArray = []
	for skill: String in known_list:
		if needle.is_empty() or skill.to_lower().contains(needle):
			matching_known.append(skill)
	var others: PackedStringArray = []
	for skill: String in row.usable_table_names():
		if not skill in known_list and (needle.is_empty() or skill.to_lower().contains(needle)):
			others.append(skill)
	if not matching_known.is_empty():
		HudStyle.group_heading(list_box, "Your usable skills & spells")
		for skill: String in matching_known:
			if _first_skill.is_empty():
				_first_skill = skill
			list_box.add_child(_skill_row(row, skill))
	if not others.is_empty():
		var expanded: bool = _show_other_skills or not needle.is_empty() or matching_known.is_empty()
		var toggle := Button.new()
		HudStyle.bare_button(toggle, ("%s All other skills & spells (%d)" % ["▾" if expanded else "▸", others.size()]), HudStyle.TINY_SIZE)
		toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
		HudStyle.tint(toggle, &"text_dim")
		HudStyle.keep_keys_away(toggle)
		toggle.pressed.connect(func() -> void:
			_show_other_skills = not _show_other_skills
			_rebuild_list())
		list_box.add_child(toggle)
		if expanded:
			for skill: String in others:
				if _first_skill.is_empty():
					_first_skill = skill
				list_box.add_child(_skill_row(row, skill))
	if matching_known.is_empty() and others.is_empty():
		list_box.add_child(HudStyle.text("No matching skills or spells.", HudStyle.SMALL_SIZE, &"text_dim"))

func _skill_row(row: ActionButtons, skill: String) -> Button:
	var btn := Button.new()
	var existing_slot: int = _slot_of_skill(skill)
	var info: Dictionary = TypedRead.dict(row.table, skill)
	var meta_parts: PackedStringArray = []
	var target_kind: String = TypedRead.text(info, "target", "none")
	if target_kind != "none":
		meta_parts.append(target_kind)
	if row.known != null and row.known.mana(skill) >= 0.0:
		meta_parts.append("%dm" % int(row.known.mana(skill)))
	if existing_slot > 0:
		meta_parts.append("Slot %d" % existing_slot)
	var text: String = skill.capitalize() if meta_parts.is_empty() else "%s  ·  %s" % [skill.capitalize(), " · ".join(meta_parts)]
	HudStyle.bare_button(btn, text, HudStyle.SMALL_SIZE)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.custom_minimum_size.y = HudStyle.HIT
	btn.icon = row.picture_of(ActionButtons.ART_PREFIX + skill)
	btn.add_theme_constant_override("icon_max_width", ICON_PX)
	HudStyle.keep_keys_away(btn)
	btn.pressed.connect(_assign_skill.bind(skill))
	return btn

func _fill_aliases() -> void:
	if engine == null:
		return
	var needle: String = search_field.text.strip_edges().to_lower()
	var aliases: Dictionary = engine.effective_aliases()
	var names: Array = aliases.keys()
	names.sort()
	var shown_count: int = 0
	for key: Variant in names:
		var alias_name: String = str(key)
		var info: Array = TypedRead.arr(aliases, key)
		var body: String = RuleRows.summary(str(info[0]) if not info.is_empty() else "")
		if not needle.is_empty() and not alias_name.to_lower().contains(needle) and not body.to_lower().contains(needle):
			continue
		if _first_alias.is_empty():
			_first_alias = alias_name
		shown_count += 1
		var btn := Button.new()
		var key_hint: String = bindings.own_hint(alias_name) if bindings != null else ""
		var label: String = "%s  →  %s%s" % [alias_name, body, "  [%s]" % key_hint if not key_hint.is_empty() else ""]
		HudStyle.bare_button(btn, label, HudStyle.SMALL_SIZE)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.custom_minimum_size.y = HudStyle.HIT
		HudStyle.keep_keys_away(btn)
		btn.pressed.connect(_assign_alias.bind(alias_name))
		list_box.add_child(btn)
	if shown_count == 0:
		list_box.add_child(HudStyle.text("No matching aliases." if not needle.is_empty() else "No aliases defined yet.", HudStyle.SMALL_SIZE, &"text_dim"))

func _fill_switches() -> void:
	if engine == null:
		return
	var needle: String = search_field.text.strip_edges().to_lower()
	var switches: Dictionary[String, Dictionary] = SlotsPage.switch_commands_of(engine)
	var shown_count: int = 0
	for cmd: String in switches:
		var parts: Array[String] = CommandEngine.switch_of(cmd)
		var action: Dictionary = switches[cmd]
		var state: String = engine.switch_state(parts[0], parts[1])
		var text: String = "%s (%s)  ·  %s" % [parts[1], parts[0], state if not state.is_empty() else "off"]
		if not needle.is_empty() and not text.to_lower().contains(needle) and not TypedRead.text(action, "pattern").to_lower().contains(needle):
			continue
		if _first_switch.is_empty():
			_first_switch = cmd
		shown_count += 1
		var btn := Button.new()
		HudStyle.bare_button(btn, text, HudStyle.SMALL_SIZE)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.custom_minimum_size.y = HudStyle.HIT
		HudStyle.keep_keys_away(btn)
		btn.pressed.connect(_assign_switch.bind(cmd, parts[1]))
		list_box.add_child(btn)
	if shown_count == 0:
		list_box.add_child(HudStyle.text("No labelled actions or line rules to switch. Add >label to a rule first.", HudStyle.SMALL_SIZE, &"text_dim"))

func _submit_search(_text: String) -> void:
	match tabs.current_tab:
		TAB_SKILLS:
			if not _first_skill.is_empty():
				_assign_skill(_first_skill)
		TAB_ALIASES:
			if not _first_alias.is_empty():
				_assign_alias(_first_alias)
		TAB_SWITCHES:
			if not _first_switch.is_empty():
				var parts: Array[String] = CommandEngine.switch_of(_first_switch)
				if parts.size() >= 2:
					_assign_switch(_first_switch, parts[1])

func _slot_of_skill(skill: String) -> int:
	for row: ActionButtons in rows:
		var num: int = row.slot_of(skill)
		if num > 0:
			return num
	return 0

func _assign_skill(skill: String) -> void:
	if action_bar != null:
		action_bar.put_skill_unique(slot, skill)
	else:
		var row: ActionButtons = _row()
		if row != null:
			row.put(slot - row.first_slot, skill)
	close()

func _assign_alias(alias_name: String) -> void:
	var row: ActionButtons = _row()
	if row != null:
		row.put_command(slot - row.first_slot, alias_name, alias_name)
	close()

func _assign_switch(cmd: String, label: String) -> void:
	var row: ActionButtons = _row()
	if row != null:
		row.put_command(slot - row.first_slot, label, cmd)
	close()

func save_command() -> void:
	var row: ActionButtons = _row()
	if row == null:
		return
	var cmd: String = command_field.text.strip_edges()
	if cmd.is_empty():
		_set_note("A command slot needs a command line.", &"warning")
		return
	var ask: String = ask_field.text.strip_edges() if ask_toggle.button_pressed else ""
	if ask_toggle.button_pressed and ask.is_empty():
		var lbl: String = label_field.text.strip_edges()
		ask = (lbl if not lbl.is_empty() else ActionButtons.command_label(cmd)).to_lower() + ":"
	row.put_command(slot - row.first_slot, label_field.text, cmd, _chosen_icon, ask)
	close()

func clear_slot() -> void:
	if action_bar != null:
		action_bar.clear_slot(slot)
	else:
		var row: ActionButtons = _row()
		if row != null:
			row.put(slot - row.first_slot, "")
	close()

func _restore_saved() -> void:
	if action_bar != null and action_bar.restore_saved(slot):
		open_for(slot, _anchor_rect)

func _keep_exchanged() -> void:
	if action_bar != null and action_bar.keep_exchanged(slot):
		open_for(slot, _anchor_rect)

func _insert_token(token: String) -> void:
	var current: String = command_field.text
	var pad: String = "" if current.is_empty() or current.ends_with(" ") else " "
	command_field.text = current + pad + token
	command_field.caret_column = command_field.text.length()
	if command_field.is_inside_tree():
		command_field.grab_focus()

func _open_icon_picker() -> void:
	icon_picker.open_at(icon_button, _row(), _chosen_icon)

func _on_icon_picked(icon_id: String) -> void:
	_chosen_icon = icon_id
	_refresh_icon_button()

func _open_swap_menu() -> void:
	swap_menu.clear()
	for row: ActionButtons in rows:
		if row.first_slot == 13:
			swap_menu.add_separator("Extra row (13–24)")
		for place: int in range(row.places):
			var num: int = row.first_slot + place
			var entry: Dictionary = row.entry_at(place)
			var text: String = "Slot %d" % num if entry.is_empty() else "Slot %d · %s" % [num, TypedRead.text(entry, "name")]
			swap_menu.add_item(text, num)
			swap_menu.set_item_disabled(swap_menu.get_item_count() - 1, num == slot)
	WindowPlace.menu_at(swap_menu, swap_button.get_global_rect().position)

func _swap_with(other_slot: int) -> void:
	if action_bar != null and action_bar.swap_slots(slot, other_slot):
		close()

func start_capture() -> void:
	capturing = true
	_refresh_header()

func end_capture() -> void:
	if not capturing:
		return
	capturing = false
	_refresh_header()

func unbind_key() -> void:
	if engine == null:
		return
	var text: String = SlotsPage.unbind_slot_keys(engine, bindings, slot)
	_refresh_header()
	_set_note(text)

func take_key(written: String) -> void:
	if engine == null:
		return
	var result: Dictionary = SlotsPage.bind_slot_key(engine, bindings, slot, written, "", move_key)
	move_key = TypedRead.text(result, "move_key")
	_refresh_header()
	_set_note(TypedRead.text(result, "note"), &"warning" if TypedRead.flag(result, "conflict") else &"text_dim")

func _set_note(text: String, token: StringName = &"text_dim") -> void:
	note.text = text
	note.visible = not text.is_empty()
	HudStyle.tint(note, token)

func _input(event: InputEvent) -> void:
	if not visible or not is_visible_in_tree():
		capturing = false
		return
	if capturing:
		if KeyCaptureControl.is_capture_left(event):
			if event is InputEventKey or (event is InputEventMouseButton and key_button.get_global_rect().has_point((event as InputEventMouseButton).position)):
				get_viewport().set_input_as_handled()
			end_capture()
			return
		var key := event as InputEventKey
		if key != null and key.is_pressed() and not key.is_echo():
			get_viewport().set_input_as_handled()
			if KeyCaptureControl.is_modifier_key(key):
				return
			var written: String = KeyCaptureControl.key_input(key)
			if written.is_empty():
				_set_note("That key cannot be bound; press another.", &"warning")
				return
			end_capture()
			take_key(written)
			return
		var mouse_btn := event as InputEventMouseButton
		if mouse_btn != null and mouse_btn.is_pressed():
			get_viewport().set_input_as_handled()
			var written: String = InputBindings.of_mouse(mouse_btn)
			if written.is_empty():
				_set_note("That mouse button cannot be bound; press another.", &"warning")
				return
			end_capture()
			take_key(written)
			return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE] \
			and not icon_picker.visible and not swap_menu.visible:
		if not get_global_rect().has_point(click.position):
			close()
