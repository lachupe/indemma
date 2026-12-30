class_name SlotsPage
extends VBoxContainer

signal key_asked

const CELL: Vector2 = Vector2(58.0, 40.0)
const EMPTY_WORDS: String = "Empty"
const COMMAND_WORDS: String = "Command…"
const ALIAS_PREFIX: String = "Alias: "
const SWITCH_PREFIX: String = "Switch: "
const QUICK_HELP: String = "Text-first buttons over the cells, made by #quick LABEL=COMMAND (an action may make them); #unquick LABEL takes one away."
const HOLD_EMPTY: int = 0
const HOLD_COMMAND: int = 1
const KEY_WORDS: String = "Set key…"
const KEY_WAIT_WORDS: String = "Press a key… (Esc: none)"
const NO_ICON_WORDS: String = "Usual picture"
const ICON_SIDE: int = 18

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
var icon_picker := OptionButton.new()
var icon_names: PackedStringArray = []
var key_button := Button.new()
var move_key: String = ""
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
	var title_line := HBoxContainer.new()
	title_line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(title_line)
	detail_title.name = "SlotTitle"
	title_line.add_child(detail_title)
	HudStyle.window_button(key_button, KEY_WORDS, &"", func() -> void: key_asked.emit())
	key_button.name = "SetKey"
	title_line.add_child(key_button)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(line)
	line.add_child(HudStyle.text("Holds:", HudStyle.SMALL_SIZE, &"text_dim"))
	holds.name = "Holds"
	holds.fit_to_longest_item = false
	holds.custom_minimum_size.x = 180.0
	holds.item_selected.connect(func(_index: int) -> void:
		icon_picker.select(0)
		show_fields())
	line.add_child(holds)
	label_field.name = "SlotLabel"
	label_field.placeholder_text = "Label"
	label_field.custom_minimum_size.x = 90.0
	line.add_child(label_field)
	icon_picker.name = "SlotIcon"
	icon_picker.fit_to_longest_item = false
	icon_picker.custom_minimum_size.x = 150.0
	icon_picker.tooltip_text = "The picture of a command's cell"
	icon_picker.get_popup().add_theme_constant_override("icon_max_width", ICON_SIDE)
	icon_picker.add_theme_constant_override("icon_max_width", ICON_SIDE)
	icon_picker.item_selected.connect(func(_index: int) -> void: make_command())
	line.add_child(icon_picker)
	var run_line := HBoxContainer.new()
	run_line.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(run_line)
	run_line.add_child(HudStyle.text("Runs:", HudStyle.SMALL_SIZE, &"text_dim"))
	command_field.name = "SlotCommand"
	command_field.placeholder_text = "Command line ($0, $1 … for what is asked)"
	command_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_field.add_theme_font_override(&"font", HudStyle.monospace())
	command_field.text_submitted.connect(func(_t: String) -> void: set_slot())
	for field: LineEdit in [label_field, command_field]:
		field.text_changed.connect(func(_t: String) -> void: make_command())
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
	for control: Control in [holds, label_field, icon_picker, command_field, ask_field]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(holds)
	HudStyle.keep_keys_away(icon_picker)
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
	var own: String = bindings.own_hint(FightKeys.slot_command(number)) if bindings != null else ""
	return own if not own.is_empty() else ActionButtons.key_in(bindings, entry_of_slot(number), number)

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
	move_key = ""
	if cell_buttons.has(number):
		cell_buttons[number].set_pressed_no_signal(true)
	var key: String = key_of_slot(number)
	detail_title.text = "Slot %d · %s" % [number, "bound key: %s" % key if not key.is_empty() else "no key"]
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
	add_switches()
	fill_icons(str(entry.get("icon", "")))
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

func add_switches() -> void:
	var switches: Dictionary[String, Dictionary] = switch_commands()
	if switches.is_empty():
		return
	holds.add_separator("Switch an action on or off")
	hold_names.append("")
	for command: String in switches:
		var switch: Array[String] = CommandEngine.switch_of(command)
		var action: Dictionary = switches[command]
		var named: String = switch[1] if switch[0] == "action" else "%s (%s)" % [switch[1], switch[0]]
		holds.add_item("%s%s · %s" % [SWITCH_PREFIX, named, KeysDialog.source_words(str(action.get("layer", "")))])
		holds.set_item_tooltip(holds.item_count - 1, "%s\n%s" % [action.get("pattern", ""), action.get("commands", "")])
		hold_names.append(SWITCH_PREFIX + command)

func fill_icons(chosen: String) -> void:
	icon_picker.clear()
	icon_names.clear()
	icon_picker.add_item(NO_ICON_WORDS)
	icon_names.append("")
	for glyph: Array in AliasButtons.ICONS:
		icon_picker.add_icon_item(AliasButtons.icon_texture(str(glyph[0])), str(glyph[1]))
		icon_names.append(str(glyph[0]))
	var row: ActionButtons = row_of_slot(slot)
	if row != null:
		icon_picker.add_separator("Pictures of skills and spells")
		icon_names.append("")
		var pictured: Array = row.table.keys()
		pictured.sort()
		for skill: Variant in pictured:
			var picture: Texture2D = row.picture_of(ActionButtons.ART_PREFIX + str(skill))
			if picture != null:
				icon_picker.add_icon_item(picture, str(skill))
				icon_names.append(ActionButtons.ART_PREFIX + str(skill))
	icon_picker.select(maxi(icon_names.find(chosen), 0))

func picked_icon() -> String:
	return icon_names[icon_picker.selected] if icon_picker.selected >= 0 and icon_picker.selected < icon_names.size() else ""

func holds_skill() -> bool:
	var named: String = picked_name()
	return holds.selected > HOLD_COMMAND and not named.begins_with(ALIAS_PREFIX) and not named.begins_with(SWITCH_PREFIX)

func make_command() -> void:
	if holds.selected == HOLD_COMMAND:
		return
	if picked_name().begins_with(ALIAS_PREFIX) or picked_name().begins_with(SWITCH_PREFIX):
		if command_field.text == picked_name().trim_prefix(ALIAS_PREFIX).trim_prefix(SWITCH_PREFIX) \
				and (picked_name().begins_with(SWITCH_PREFIX) or label_field.text == command_field.text):
			return
	holds.select(HOLD_COMMAND)
	show_fields()

func take_key(written: String) -> void:
	var command: String = FightKeys.slot_command(slot)
	var key: String = InputBindings.key_of(written)
	var bound: Array = engine.effective_bindings().get(key, ["", ""])
	var was: String = str(bound[0])
	if not was.is_empty() and was != command and str(bound[1]) != "system" and move_key != key:
		move_key = key
		note.text = "%s runs %s (%s): nothing changed. %s and press %s again to move it here." % [InputBindings.shown_key(key), was,
			KeysDialog.source_words(str(bound[1])), KEY_WORDS, InputBindings.shown_key(key)]
		return
	var old: String = replaced_key(key, command)
	engine.run("#bind %s%s={%s}" % [layer_word(key), InputBindings.shown_key(key), command])
	var bound_now: bool = str(engine.effective_bindings().get(key, ["", ""])[0]) == command
	if bound_now and not old.is_empty():
		engine.run("#unbind %s%s" % [layer_word(old), InputBindings.shown_key(old)])
	var kept: int = slot
	refresh()
	pick(kept)
	if not bound_now:
		note.text = "%s was not bound: slot %d keeps its keys." % [InputBindings.shown_key(key), kept]
		return
	var others: PackedStringArray = bindings.hints(command)
	var new_at: int = others.find(InputBindings.parse(written).chord.shown()) if InputBindings.parse(written).chord != null else -1
	if new_at >= 0:
		others.remove_at(new_at)
	note.text = "%s now presses slot %d%s%s." % [InputBindings.shown_key(key), kept, "" if was.is_empty() or was == command else " (it ran %s)" % was,
		"" if others.is_empty() else "; also on it: " + ", ".join(others)]

func replaced_key(key: String, command: String) -> String:
	var shown: String = key_of_slot(slot)
	var laid: Dictionary = engine.effective_bindings()
	for other: String in laid:
		if other == key or other.get_slice("|", 0) != key.get_slice("|", 0) or str(laid[other][0]) != command or str(laid[other][1]) == "system":
			continue
		var spec: InputBindings.Spec = InputBindings.parse(other.substr(other.find("|") + 1))
		if spec != null and spec.chord != null and spec.chord.shown() == shown:
			return other
	return ""

func layer_word(key: String) -> String:
	return "-char " if engine.character.bindings.has(key) else ""

static func switch_command(verb: String, label: String) -> String:
	return "#%s !%s" % [verb, label]

func switch_commands() -> Dictionary[String, Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	if engine == null:
		return found
	for action: Dictionary in engine.effective_actions():
		var command: String = switch_command(InputProfile.rule_of(action), str(action.get("label", "")))
		if not CommandEngine.switch_of(command).is_empty() and not found.has(command):
			found[command] = action
	return found

func show_fields() -> void:
	var command: bool = holds.selected == HOLD_COMMAND
	var alias: bool = picked_name().begins_with(ALIAS_PREFIX)
	ask_field.editable = command or alias
	icon_picker.disabled = holds_skill()
	if alias:
		var named: String = picked_name().trim_prefix(ALIAS_PREFIX)
		label_field.text = named
		command_field.text = named
	elif picked_name().begins_with(SWITCH_PREFIX):
		command_field.text = picked_name().trim_prefix(SWITCH_PREFIX)
		label_field.text = CommandEngine.switch_of(command_field.text)[1]
		ask_field.text = ""
	elif not command:
		var row: ActionButtons = row_of_slot(slot)
		label_field.text = picked_name()
		command_field.text = row.command_for({"name": picked_name()}, "") if holds_skill() and row != null else ""
	set_button.disabled = rows.is_empty()
	key_button.disabled = rows.is_empty() or engine == null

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
		if not row.put_command(place, label_field.text, command_field.text, picked_icon(), ask_field.text):
			note.text = "A command cell needs a command line."
			return
	elif named.begins_with(ALIAS_PREFIX):
		var alias: String = named.trim_prefix(ALIAS_PREFIX)
		row.put_command(place, alias, alias, picked_icon(), ask_field.text)
	elif named.begins_with(SWITCH_PREFIX):
		row.put_command(place, label_field.text, command_field.text, picked_icon())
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
