class_name SlotsPage
extends VBoxContainer

const CELL: Vector2 = Vector2(58.0, 40.0)
const EMPTY_WORDS: String = "Empty"
const COMMAND_WORDS: String = "Command…"
const ALIAS_PREFIX: String = "Alias: "
const SWITCH_PREFIX: String = "Switch: "
const QUICK_HELP: String = "Text-first buttons over the cells, made by #quick LABEL=COMMAND (an action may make them); #unquick LABEL takes one away."
const HOLD_EMPTY: int = 0
const HOLD_COMMAND: int = 1

var rows: Array[ActionButtons] = []
var engine: CommandEngine = null
var bindings: InputBindings = null
var quick: QuickButtons = null

var cells := VBoxContainer.new()
var cell_buttons: Dictionary[int, Button] = {}
var detail_title := HudStyle.text("", HudStyle.SMALL_SIZE, &"title")
var holds := OptionButton.new()
var label_field := LineEdit.new()
var command_field := LineEdit.new()
var ask_field := LineEdit.new()
var set_button := Button.new()
var clear_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var quick_list := VBoxContainer.new()
var slot: int = 1
var hold_names: PackedStringArray = []
var _group := ButtonGroup.new()

func _init() -> void:
	name = "SlotsPage"
	add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.group_heading(self, "Action bar slots")
	var slots_note: Label = HudStyle.text("Click a slot to assign a skill, spell, alias, command or an action's switch.", HudStyle.TINY_SIZE, &"text_dim")
	slots_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(slots_note)
	cells.name = "Cells"
	cells.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(cells)
	var detail_card := PanelContainer.new()
	detail_card.name = "SlotDetailCard"
	detail_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	add_child(detail_card)
	var detail := VBoxContainer.new()
	detail.name = "SlotDetail"
	detail.add_theme_constant_override("separation", HudStyle.GAP)
	detail_card.add_child(detail)
	detail_title.name = "SlotTitle"
	detail.add_child(detail_title)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(line)
	line.add_child(HudStyle.text("Holds:", HudStyle.SMALL_SIZE, &"text_dim"))
	holds.name = "Holds"
	holds.fit_to_longest_item = false
	holds.custom_minimum_size.x = 180.0
	holds.item_selected.connect(func(_index: int) -> void: show_fields())
	line.add_child(holds)
	label_field.name = "SlotLabel"
	label_field.placeholder_text = "Label"
	label_field.custom_minimum_size.x = 90.0
	line.add_child(label_field)
	var run_line := HBoxContainer.new()
	run_line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(run_line)
	run_line.add_child(HudStyle.text("Runs:", HudStyle.SMALL_SIZE, &"text_dim"))
	command_field.name = "SlotCommand"
	command_field.placeholder_text = "Command line ($0, $1 … for what is asked)"
	command_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_field.add_theme_font_override(&"font", HudStyle.monospace())
	command_field.text_submitted.connect(func(_t: String) -> void: set_slot())
	run_line.add_child(command_field)
	ask_field.name = "SlotAsk"
	ask_field.placeholder_text = "Asks (e.g. tell:)"
	ask_field.custom_minimum_size.x = 110.0
	run_line.add_child(ask_field)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(actions)
	HudStyle.window_button(clear_button, "Clear slot", &"danger", clear_slot)
	clear_button.name = "ClearSlot"
	actions.add_child(clear_button)
	note.name = "SlotNote"
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	actions.add_child(note)
	HudStyle.window_button(set_button, "Set", &"primary", set_slot)
	set_button.name = "SetSlot"
	actions.add_child(set_button)
	for control: Control in [holds, label_field, command_field, ask_field]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(holds)
	var quick_gap := Control.new()
	quick_gap.custom_minimum_size.y = float(HudStyle.GAP_ROW)
	add_child(quick_gap)
	HudStyle.group_heading(self, "Quick actions")
	quick_list.name = "QuickActions"
	quick_list.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	add_child(quick_list)

func bind(cell_rows: Array[ActionButtons], with_engine: CommandEngine, with_bindings: InputBindings, quick_bar: QuickButtons) -> void:
	rows = cell_rows
	engine = with_engine
	bindings = with_bindings
	quick = quick_bar

func row_of_slot(number: int) -> ActionButtons:
	for row: ActionButtons in rows:
		if number >= row.first_slot and number < row.first_slot + row.places:
			return row
	return null

func slots() -> PackedInt32Array:
	var out: PackedInt32Array = []
	for row: ActionButtons in rows:
		for place: int in range(row.places):
			out.append(row.first_slot + place)
	return out

func entry_of_slot(number: int) -> Dictionary:
	var row: ActionButtons = row_of_slot(number)
	return row.entry_at(number - row.first_slot) if row != null else {}

func key_of_slot(number: int) -> String:
	return ActionButtons.key_in(bindings, entry_of_slot(number), number)

static func cell_words(entry: Dictionary) -> String:
	if entry.is_empty():
		return "+"
	return ActionButtons.short_of(entry)

func refresh() -> void:
	for child: Node in cells.get_children():
		cells.remove_child(child)
		child.queue_free()
	cell_buttons.clear()
	for row: ActionButtons in rows:
		var flow := HFlowContainer.new()
		flow.name = "Row%d" % row.first_slot
		flow.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
		flow.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
		cells.add_child(flow)
		for place: int in range(row.places):
			var number: int = row.first_slot + place
			var entry: Dictionary = row.entry_at(place)
			var key: String = key_of_slot(number)
			var cell := Button.new()
			cell.name = "Slot%d" % number
			cell.toggle_mode = true
			cell.button_group = _group
			cell.custom_minimum_size = CELL
			cell.clip_text = true
			cell.text = "%s\n%s" % [key if not key.is_empty() else str(number), cell_words(entry)]
			cell.tooltip_text = "Slot %d%s: %s" % [number, " [%s]" % key if not key.is_empty() else "",
				describe(entry) if not entry.is_empty() else "empty"]
			var state: String = row.state_words(entry)
			if not state.is_empty():
				cell.tooltip_text += ", " + state
			cell.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
			HudStyle.keep_keys_away(cell)
			HudStyle.tint(cell, &"text" if not entry.is_empty() else &"text_dim")
			cell.pressed.connect(func() -> void: pick(number))
			flow.add_child(cell)
			cell_buttons[number] = cell
	if not slots().has(slot) and not slots().is_empty():
		slot = slots()[0]
	pick(slot)
	fill_quick()

static func describe(entry: Dictionary) -> String:
	if ActionButtons.is_command(entry):
		return "%s = %s" % [entry["name"], entry["command"]]
	return str(entry.get("name", ""))

func pick(number: int) -> void:
	slot = number
	if cell_buttons.has(number):
		cell_buttons[number].set_pressed_no_signal(true)
	var key: String = key_of_slot(number)
	detail_title.text = "Slot %d · %s" % [number, "bound key: %s" % key if not key.is_empty() else "no key (#bind KEY=#slot %d gives one)" % number]
	var entry: Dictionary = entry_of_slot(number)
	fill_holds(entry)
	var row: ActionButtons = row_of_slot(number)
	var state: String = row.state_words(entry) if row != null else ""
	var words: PackedStringArray = []
	if not state.is_empty():
		words.append("Now %s." % state)
	if row != null and row.is_exchanged(number - row.first_slot):
		words.append("Put here by an action until the game closes; Set or Clear replaces it.")
	note.text = " ".join(words)

func fill_holds(entry: Dictionary) -> void:
	holds.clear()
	hold_names.clear()
	holds.add_item(EMPTY_WORDS)
	hold_names.append("")
	holds.add_item(COMMAND_WORDS)
	hold_names.append("")
	var aliases: Array = engine.effective_aliases().keys() if engine != null else []
	aliases.sort()
	if not aliases.is_empty():
		holds.add_separator("Aliases")
		hold_names.append("")
		for alias: Variant in aliases:
			holds.add_item(ALIAS_PREFIX + str(alias))
			hold_names.append(ALIAS_PREFIX + str(alias))
	var switches: PackedStringArray = switch_commands()
	if not switches.is_empty():
		holds.add_separator("An action's switch")
		hold_names.append("")
		for command: String in switches:
			var switch: Array[String] = CommandEngine.switch_of(command)
			holds.add_item(SWITCH_PREFIX + (switch[1] if switch[0] == "action" else "%s (%s)" % [switch[1], switch[0]]))
			hold_names.append(SWITCH_PREFIX + command)
	var row: ActionButtons = row_of_slot(slot)
	var known_names: PackedStringArray = []
	if row != null and row.known != null and row.known.known:
		for skill: String in row.known.rows:
			known_names.append(skill)
	if not known_names.is_empty():
		holds.add_separator("Yours")
		hold_names.append("")
		for skill: String in known_names:
			holds.add_item(skill)
			hold_names.append(skill)
	var others: Array = row.table.keys() if row != null else []
	others.sort()
	holds.add_separator("Skills and spells")
	hold_names.append("")
	for skill: Variant in others:
		if not str(skill) in known_names:
			holds.add_item(str(skill))
			hold_names.append(str(skill))
	label_field.text = ""
	command_field.text = ""
	ask_field.text = ""
	if entry.is_empty():
		holds.select(HOLD_EMPTY)
	elif ActionButtons.is_command(entry):
		var alias_at: int = hold_names.find(ALIAS_PREFIX + str(entry["command"]))
		var switch: Array[String] = CommandEngine.switch_of(str(entry["command"]))
		var switch_at: int = -1
		if not switch.is_empty() and str(entry["name"]) == switch[1]:
			switch_at = hold_names.find(SWITCH_PREFIX + switch_command(switch[0], switch[1]))
		if switch_at >= 0:
			holds.select(switch_at)
		else:
			holds.select(alias_at if alias_at >= 0 and str(entry["name"]) == str(entry["command"]) else HOLD_COMMAND)
		label_field.text = str(entry["name"])
		command_field.text = str(entry["command"])
		ask_field.text = str(entry.get("ask", ""))
	else:
		var at: int = hold_names.find(str(entry["name"]))
		holds.select(at if at >= 0 else HOLD_EMPTY)
	show_fields()

static func switch_command(verb: String, label: String) -> String:
	return "#%s !%s" % [verb, label]

func switch_commands() -> PackedStringArray:
	var found: PackedStringArray = []
	if engine == null:
		return found
	for action: Dictionary in engine.effective_actions():
		var verb: String = InputProfile.rule_of(action)
		var command: String = switch_command(verb, str(action.get("label", "")))
		if not CommandEngine.switch_of(command).is_empty() and not found.has(command):
			found.append(command)
	return found

func show_fields() -> void:
	var command: bool = holds.selected == HOLD_COMMAND
	var alias: bool = picked_name().begins_with(ALIAS_PREFIX)
	label_field.editable = command
	command_field.editable = command
	ask_field.editable = command or alias
	if alias:
		var named: String = picked_name().trim_prefix(ALIAS_PREFIX)
		label_field.text = named
		command_field.text = named
	elif picked_name().begins_with(SWITCH_PREFIX):
		command_field.text = picked_name().trim_prefix(SWITCH_PREFIX)
		label_field.text = CommandEngine.switch_of(command_field.text)[1]
		ask_field.text = ""
	elif not command:
		label_field.text = picked_name()
		command_field.text = ""
	set_button.disabled = rows.is_empty()

func picked_name() -> String:
	return hold_names[holds.selected] if holds.selected >= 0 and holds.selected < hold_names.size() else ""

func set_slot() -> void:
	var row: ActionButtons = row_of_slot(slot)
	if row == null:
		return
	var place: int = slot - row.first_slot
	var named: String = picked_name()
	if holds.selected == HOLD_EMPTY:
		row.put(place, "")
	elif holds.selected == HOLD_COMMAND:
		if not row.put_command(place, label_field.text, command_field.text, "", ask_field.text):
			note.text = "A command cell needs a command line."
			return
	elif named.begins_with(ALIAS_PREFIX):
		var alias: String = named.trim_prefix(ALIAS_PREFIX)
		row.put_command(place, alias, alias, "", ask_field.text)
	elif named.begins_with(SWITCH_PREFIX):
		row.put_command(place, label_field.text, command_field.text)
	elif not named.is_empty():
		if not ask_field.text.strip_edges().is_empty():
			note.text = "A skill or a spell asks for nothing; asks are for commands and aliases."
			return
		row.put(place, named)
	var kept: int = slot
	refresh()
	pick(kept)
	note.text = "Slot %d now holds %s." % [kept, describe(entry_of_slot(kept)) if not entry_of_slot(kept).is_empty() else "nothing"]

func clear_slot() -> void:
	holds.select(HOLD_EMPTY)
	show_fields()
	set_slot()

func fill_quick() -> void:
	for child: Node in quick_list.get_children():
		quick_list.remove_child(child)
		child.queue_free()
	var standing: Array = quick.standing() if quick != null else []
	if standing.is_empty():
		var none: Label = HudStyle.text("None standing now. " + QUICK_HELP, HudStyle.TINY_SIZE, &"text_dim")
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quick_list.add_child(none)
		return
	for entry: QuickButtons.Entry in standing:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", HudStyle.GAP)
		var label: Label = HudStyle.text(entry.label, HudStyle.SMALL_SIZE, &"text")
		label.custom_minimum_size.x = 110.0
		line.add_child(label)
		var command: Label = HudStyle.text(QuickButtons.shown(entry), HudStyle.SMALL_SIZE, &"accent")
		command.add_theme_font_override(&"font", HudStyle.monospace())
		command.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		command.clip_text = true
		line.add_child(command)
		line.add_child(HudStyle.text("%d s left" % int(entry.left) if entry.left < INF else "until taken away", HudStyle.TINY_SIZE, &"text_dim"))
		quick_list.add_child(line)
	var help: Label = HudStyle.text(QUICK_HELP, HudStyle.TINY_SIZE, &"text_dim")
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quick_list.add_child(help)
