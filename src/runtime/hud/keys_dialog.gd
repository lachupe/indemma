class_name KeysDialog
extends PanelContainer

const _TradeWindow = preload("res://src/runtime/hud/trade_window.gd")

signal asked(what: String)
signal file_asked(path: String)

const TABS: Array[String] = ["bindings", "aliases", "actions", "gags", "vars", "slots"]
const TAB_WORDS: Array[String] = ["Bindings", "Aliases", "Actions", "Line Rules", "Variables & Lists", "Slots & Quick"]
const KIND_WORDS: Dictionary[String, String] = {"bindings": "binding", "aliases": "alias", "actions": "action", "gags": "line rule",
	"vars": "variable"}
const COLUMNS: Dictionary[String, Array] = {
	"bindings": ["Input", "Command", "From", ""], "aliases": ["Alias", "Summary", "From", ""],
	"vars": ["Name", "Value / Options", "From", ""], "actions": ["Pattern", "Summary", "From", "On"],
	"gags": ["Pattern / Event", "Effect", "From", "On"],
}
const LINE_FILTERS: Array[String] = ["all", "gag", "level", "mark", "reaction"]
const LINE_FILTER_LABELS: Dictionary[String, String] = {
	"all": "All", "gag": "Gags (0)", "level": "Levels", "mark": "Marks", "reaction": "Reactions",
}
const MOUSE_BUTTON_WORDS: PackedStringArray = ["Mouse…", "Left", "Right", "Middle", "Double Left", "Wheel Up", "Wheel Down"]
const MOUSE_TARGET_WORDS: PackedStringArray = ["Anywhere", "on mob", "on player", "on item", "on door", "on room"]
const RATIOS: Dictionary[String, Array] = {"bindings": [2, 4, 1, 0], "aliases": [2, 5, 1, 0], "vars": [2, 4, 1, 0],
	"actions": [4, 3, 1, 1], "gags": [5, 2, 1, 1]}
const ON_COLUMN: int = 3
const ON_WIDTH: int = 40
const NAMES_AT_MOST: float = 2.0 / 3.0
const CONTEXT_HEADS: Dictionary[String, String] = {
	InputBindings.PLAY: "Play", InputBindings.LINE: "Command line", InputBindings.TEXT: "While typing in a field", InputBindings.DIALOG: "In a window",
	InputBindings.GLOBAL: "Everywhere (before text fields)", RuleRows.OTHER: "Other lines",
}
const COMBOS: String = "combos"
const NEW_NOTES: Dictionary[String, String] = {
	"bindings": "New binding: type a key or click Press… / Combo…, then the commands, one step a line; Save keeps it.",
	"aliases": "New alias: its name, then the commands, one step a line ($0, $1 … for what follows it); Save keeps it.",
	"vars": "New variable or cycle list: pick Variable (#var) or Cycle list (#list), enter name and value/options; Save keeps it.",
	"actions": "New action: optional Label, pattern ($1 one word, &1 any text, ^ start of line), and commands; Save keeps it.",
	"gags": "New line rule: pick Gag, Level, Mark, or Reaction, enter the pattern or event kind, and Save.",
}
const INPUT_HINTS: Dictionary[String, String] = {"bindings": "Key…", "aliases": "Alias name",
	"vars": "Variable or list name", "actions": "Pattern (e.g. ^You smile)", "gags": "Pattern or event kind"}
const SORT_WORDS: Array[String] = ["By name", "By file", "In file order"]
const LAST_SECTION: String = "Last section"
const MOVE_WORDS: String = "Move it here"
const TRIGGER_MODES: Array[String] = ["", "press", "release", "hold"]
const TRIGGER_LABELS: Array[String] = ["Auto", "On press", "On release", "Hold"]
const BUILTIN_VARS: PackedStringArray = ["target", "selected", "selected_kind", "door", "effort", "cast_effort", "tell", "tellers", "mob", "player", "item", "follower", "me", "0", "1", "2"]
const SIDE_BY_SIDE: float = 600.0
const COMMAND_LINES: int = 3

var engine: CommandEngine = null
var bindings: InputBindings = null
var character_label: String = ""
var picked: Array = []
var shown: Array[Array] = []

var title := HudStyle.text("Client Settings", HudStyle.WINDOW_SIZE, &"title")
var tabs := TabBar.new()
var file_picker := OptionButton.new()
var sort_picker := OptionButton.new()
var overridden_box := CheckBox.new()
var file_button := Button.new()
var section_picker := OptionButton.new()
var layer_filter: String = RuleRows.ALL
var sort_by: String = RuleRows.BY_NAME
var picked_from: String = ""
var picked_key: String = ""
var raw_line: bool = false
var move_onto: String = ""
var file_ids: Array[String] = []
var filter := LineEdit.new()
var list: Tree = _TradeWindow.table(4)
var count_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var body := BoxContainer.new()
var master := VBoxContainer.new()
var detail := VBoxContainer.new()
var detail_title := HudStyle.text("", HudStyle.BODY_SIZE, &"title")
var dirty_bar := PanelContainer.new()
var dirty_label := HudStyle.text("Unsaved changes", HudStyle.SMALL_SIZE, &"warning")
var dirty_discard_button := Button.new()
var dirty_save_button := Button.new()
var input_field := LineEdit.new()
var press_button := Button.new()
var combo_button := Button.new()
var physical_box := CheckBox.new()
var mouse_row := HFlowContainer.new()
var mouse_btn_picker := OptionButton.new()
var mouse_target_picker := OptionButton.new()
var mouse_apply_button := Button.new()
var keymap_button := Button.new()
var context_picker := OptionButton.new()
var trigger_picker := OptionButton.new()
var combo_hint := HudStyle.text("Tip: use Combo… or + for two-key combos (e.g. W+E fires as E is let go).", HudStyle.TINY_SIZE, &"text_dim")
var action_head_row := HBoxContainer.new()
var action_label_field := LineEdit.new()
var action_enabled_box := CheckBox.new()
var action_slot_button := Button.new()
var action_sample_box := VBoxContainer.new()
var action_sample_field := LineEdit.new()
var action_sample_result := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var alias_usage_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var alias_quick_row := HBoxContainer.new()
var alias_slot_button := Button.new()
var alias_bind_button := Button.new()
var alias_preview_box := VBoxContainer.new()
var alias_args_field := LineEdit.new()
var alias_preview_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var var_kind_row := HBoxContainer.new()
var var_kind_picker := OptionButton.new()
var session_only_box := CheckBox.new()
var builtin_vars_toggle := Button.new()
var builtin_vars_panel := VBoxContainer.new()
var builtin_vars_open: bool = false
var line_filter_bar := HFlowContainer.new()
var line_filter_buttons: Dictionary[String, Button] = {}
var line_filter: String = "all"
var line_rule_form := LineRuleForm.new()
var command_head := HudStyle.text("Commands: one step a line", HudStyle.TINY_SIZE, &"text_dim")
var command_field := CodeEdit.new()
var syntax_label := HudStyle.text("", HudStyle.TINY_SIZE, &"good")
var layer_picker := OptionButton.new()
var new_button := Button.new()
var duplicate_button := Button.new()
var move_layer_button := Button.new()
var save_button := Button.new()
var remove_button := Button.new()
var reset_button := Button.new()
var switch_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var close_button := Button.new()
var layers_note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var foot := KeysFoot.new()
var files_button := Button.new()
var files_popup := FilesIncludesPopup.new()
var slots_page := SlotsPage.new()
var tab: String = "bindings"
var on_close: Callable
var _head: HBoxContainer
var capturing: bool = false
var capturing_combo: bool = false
var _combo_first: String = ""
var _dirty: bool = false
var _filling_form: bool = false
var _pending_switch: Callable = Callable()
var _picked_index: int = -1
var _reverting_tab: bool = false
var _programmatic_switch: bool = false
var _reverting_pick: bool = false
var state_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var conflict_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
var problems: PackedStringArray = []

func _init() -> void:
	name = "KeysDialog"
	visible = false
	WindowPlace.fit(self, &"workspace", true)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(column)
	close_button.name = "Close"
	_head = HudStyle.window_head(title, close, [], close_button)
	column.add_child(_head)
	column.add_child(top_line())
	body.name = "MasterDetail"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	var workspace := VBoxContainer.new()
	workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(HudStyle.scroll_body(workspace))
	workspace.add_child(body)
	body.add_child(master_column())
	body.add_child(detail_column())
	slots_page.visible = false
	slots_page.key_asked.connect(start_slot_capture)
	slots_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace.add_child(slots_page)
	column.add_child(foot)
	column.add_child(footer())
	files_popup.path_requested.connect(func(path: String) -> void: file_asked.emit(path))
	files_popup.reload_requested.connect(func() -> void:
		asked.emit("reload")
		refresh())
	add_child(files_popup)
	resized.connect(func() -> void: fit_width(size.x))

func top_line() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = "SubTabs"
	line.add_theme_constant_override("separation", HudStyle.GAP)
	for words: String in TAB_WORDS:
		tabs.add_tab(words)
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.clip_tabs = true
	tabs.tab_changed.connect(func(index: int) -> void:
		if _reverting_tab:
			return
		if _dirty and not _programmatic_switch and index != TABS.find(tab):
			_reverting_tab = true
			tabs.current_tab = TABS.find(tab)
			_reverting_tab = false
			request_tab(index)
			return
		tab = TABS[index]
		clear_dirty()
		end_capture()
		picked = []
		_picked_index = -1
		refresh()
		new_entry())
	line.add_child(tabs)
	return line

func master_column() -> VBoxContainer:
	master.name = "Master"
	master.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	master.size_flags_vertical = Control.SIZE_EXPAND_FILL
	master.size_flags_stretch_ratio = 1.05
	master.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	var search := HBoxContainer.new()
	search.add_theme_constant_override("separation", HudStyle.GAP)
	master.add_child(search)
	filter.placeholder_text = "Filter…"
	filter.tooltip_text = "Filter by name or command"
	filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	filter.text_changed.connect(func(_t: String) -> void: refresh())
	search.add_child(filter)
	file_picker.name = "File"
	file_picker.tooltip_text = "Every file, or one file in its own order"
	file_picker.item_selected.connect(func(index: int) -> void: set_layer_filter(file_ids[index]))
	search.add_child(file_picker)
	HudStyle.window_button(new_button, "+ New", &"", new_entry)
	new_button.name = "New"
	search.add_child(new_button)
	var order := HFlowContainer.new()
	order.add_theme_constant_override("h_separation", HudStyle.GAP)
	order.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	master.add_child(order)
	sort_picker.name = "Sort"
	for words: String in SORT_WORDS:
		sort_picker.add_item(words)
	sort_picker.item_selected.connect(func(index: int) -> void: set_sort(RuleRows.SORTS[index]))
	order.add_child(sort_picker)
	overridden_box.name = "Overridden"
	overridden_box.text = "Show overridden"
	overridden_box.tooltip_text = "Also the lines that another file's line replaces, struck through"
	overridden_box.toggled.connect(func(_on: bool) -> void: refresh())
	order.add_child(overridden_box)
	HudStyle.window_button(file_button, "Copy file path", &"", open_file)
	file_button.name = "OpenFile"
	file_button.tooltip_text = "The picked line's file: its path is shown and copied to the clipboard"
	order.add_child(file_button)
	HudStyle.window_button(keymap_button, "Keyboard Map", &"", func() -> void: asked.emit("keymap"))
	keymap_button.name = "OpenKeymap"
	keymap_button.tooltip_text = "Open the visual keyboard map to inspect or click a key to edit"
	order.add_child(keymap_button)
	line_filter_bar.name = "LineFilterBar"
	line_filter_bar.add_theme_constant_override("h_separation", HudStyle.GAP)
	line_filter_bar.add_theme_constant_override("v_separation", 4)
	for which: String in LINE_FILTERS:
		var chip := Button.new()
		chip.name = "LineFilter_" + which
		chip.toggle_mode = true
		HudStyle.window_button(chip, LINE_FILTER_LABELS[which], &"", func() -> void: set_line_filter(which))
		chip.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
		line_filter_buttons[which] = chip
		line_filter_bar.add_child(chip)
	line_filter_bar.visible = false
	master.add_child(line_filter_bar)
	for control: Control in [file_picker, sort_picker, overridden_box]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(control)
	list.name = "Rules"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.y = HudStyle.LIST_ROW * (WindowPlace.LEAST_ROWS - 1)
	for at: int in range(ON_COLUMN):
		list.set_column_clip_content(at, true)
	list.item_selected.connect(func() -> void:
		if _reverting_pick or _filling_form:
			return
		var item: TreeItem = list.get_selected()
		if item != null and item.get_metadata(0) != null:
			request_pick(int(item.get_metadata(0))))
	list.item_edited.connect(on_item_edited)
	list.resized.connect(fit_columns)
	HudStyle.on_theme(list, fit_columns)
	for part: Node in list.get_children(true):
		if part is VScrollBar:
			(part as VScrollBar).visibility_changed.connect(fit_columns)
	master.add_child(list)
	count_label.name = "Count"
	master.add_child(count_label)
	layers_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layers_note.mouse_filter = Control.MOUSE_FILTER_PASS
	master.add_child(layers_note)
	return master

func detail_column() -> VBoxContainer:
	detail.name = "Detail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.0
	detail.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(head)
	detail_title.name = "DetailTitle"
	detail_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_title.clip_text = true
	head.add_child(detail_title)
	head.add_child(HudStyle.text("Save to:", HudStyle.SMALL_SIZE, &"text_dim"))
	layer_picker.add_item("Core")
	layer_picker.add_item("Character")
	layer_picker.item_selected.connect(func(_i: int) -> void:
		fill_sections()
		show_state()
		check_syntax()
		update_buttons()
		mark_dirty())
	head.add_child(layer_picker)
	section_picker.name = "Section"
	section_picker.clip_text = true
	section_picker.custom_minimum_size.x = 110.0
	section_picker.tooltip_text = "The section of the file a new line goes to"
	head.add_child(section_picker)
	dirty_bar.name = "DirtyBar"
	dirty_bar.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 6.0, true))
	var dirty_row := HBoxContainer.new()
	dirty_row.add_theme_constant_override("separation", HudStyle.GAP)
	dirty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dirty_row.add_child(dirty_label)
	HudStyle.window_button(dirty_discard_button, "Discard", &"", discard_and_continue)
	dirty_discard_button.name = "DirtyDiscard"
	dirty_row.add_child(dirty_discard_button)
	HudStyle.window_button(dirty_save_button, "Save", &"primary", save_and_continue)
	dirty_save_button.name = "DirtySave"
	dirty_row.add_child(dirty_save_button)
	dirty_bar.add_child(dirty_row)
	dirty_bar.visible = false
	detail.add_child(dirty_bar)
	state_label.name = "EditorState"
	state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(state_label)
	action_head_row.name = "ActionHeadRow"
	action_head_row.add_theme_constant_override("separation", HudStyle.GAP)
	action_head_row.add_child(HudStyle.text("Label:", HudStyle.SMALL_SIZE, &"text_dim"))
	action_label_field.name = "ActionLabel"
	action_label_field.placeholder_text = "Optional label (enables On/Off & slot switch)"
	action_label_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_label_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	action_label_field.text_changed.connect(func(_t: String) -> void:
		update_action_buttons()
		check_syntax()
		mark_dirty())
	action_head_row.add_child(action_label_field)
	action_enabled_box.name = "ActionEnabled"
	action_enabled_box.text = "Start enabled"
	action_enabled_box.button_pressed = true
	action_enabled_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(action_enabled_box)
	action_enabled_box.toggled.connect(func(_on: bool) -> void: mark_dirty())
	action_head_row.add_child(action_enabled_box)
	HudStyle.window_button(action_slot_button, "Put switch on Slot…", &"", assign_action_switch_to_slot)
	action_slot_button.name = "ActionToSlot"
	action_head_row.add_child(action_slot_button)
	action_head_row.visible = false
	detail.add_child(action_head_row)
	var_kind_row.name = "VarKindRow"
	var_kind_row.add_theme_constant_override("separation", HudStyle.GAP)
	var_kind_row.add_child(HudStyle.text("Kind:", HudStyle.SMALL_SIZE, &"text_dim"))
	var_kind_picker.name = "VarKind"
	var_kind_picker.add_item("Variable (#var)")
	var_kind_picker.add_item("Cycle list (#list)")
	var_kind_picker.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(var_kind_picker)
	var_kind_picker.item_selected.connect(func(_i: int) -> void:
		show_fields()
		show_state()
		check_syntax()
		update_buttons()
		mark_dirty())
	var_kind_row.add_child(var_kind_picker)
	session_only_box.name = "SessionOnly"
	session_only_box.text = "Session only (do not save to file)"
	session_only_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(session_only_box)
	session_only_box.toggled.connect(func(_on: bool) -> void:
		show_state()
		check_syntax()
		update_buttons()
		mark_dirty())
	var_kind_row.add_child(session_only_box)
	var_kind_row.visible = false
	detail.add_child(var_kind_row)
	var names := HBoxContainer.new()
	names.add_theme_constant_override("separation", HudStyle.GAP)
	detail.add_child(names)
	for context: String in InputBindings.CONTEXTS:
		context_picker.add_item(CONTEXT_HEADS.get(context, context))
	context_picker.fit_to_longest_item = false
	context_picker.custom_minimum_size.x = 105.0
	context_picker.clip_text = true
	context_picker.select(InputBindings.CONTEXTS.find(InputBindings.PLAY))
	names.add_child(context_picker)
	trigger_picker.name = "TriggerMode"
	for label: String in TRIGGER_LABELS:
		trigger_picker.add_item(label)
	trigger_picker.fit_to_longest_item = false
	trigger_picker.custom_minimum_size.x = 82.0
	trigger_picker.clip_text = true
	trigger_picker.select(0)
	names.add_child(trigger_picker)
	input_field.name = "Name"
	input_field.custom_minimum_size.x = 84.0
	input_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_field.add_theme_font_override(&"font", HudStyle.monospace())
	names.add_child(input_field)
	press_button.text = "Press…"
	press_button.name = "PressKey"
	press_button.pressed.connect(start_capture)
	names.add_child(press_button)
	combo_button.text = "Combo…"
	combo_button.name = "CaptureCombo"
	combo_button.tooltip_text = "Press two keys in sequence for a combo (such as W+E)"
	combo_button.pressed.connect(start_combo_capture)
	names.add_child(combo_button)
	physical_box.name = "PhysicalKey"
	physical_box.text = "Physical"
	physical_box.tooltip_text = "Bind by physical key position regardless of keyboard layout"
	physical_box.toggled.connect(on_physical_toggled)
	names.add_child(physical_box)
	mouse_row.name = "MouseBuilder"
	mouse_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	mouse_row.add_theme_constant_override("v_separation", 4)
	mouse_btn_picker.name = "MouseButton"
	for mb: String in MOUSE_BUTTON_WORDS:
		mouse_btn_picker.add_item(mb)
	mouse_row.add_child(mouse_btn_picker)
	mouse_target_picker.name = "MouseTarget"
	for mt: String in MOUSE_TARGET_WORDS:
		mouse_target_picker.add_item(mt)
	mouse_row.add_child(mouse_target_picker)
	HudStyle.window_button(mouse_apply_button, "Use mouse", &"", apply_mouse_builder)
	mouse_apply_button.name = "MouseApply"
	mouse_row.add_child(mouse_apply_button)
	mouse_row.visible = false
	detail.add_child(mouse_row)
	combo_hint.name = "ComboHint"
	combo_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combo_hint.visible = false
	detail.add_child(combo_hint)
	line_rule_form.changed.connect(func() -> void:
		line_rule_form.update_sample(input_field.text, engine.fates if engine != null else null)
		check_syntax()
		mark_dirty())
	line_rule_form.visible = false
	detail.add_child(line_rule_form)
	alias_usage_label.name = "AliasUsage"
	alias_usage_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alias_usage_label.visible = false
	detail.add_child(alias_usage_label)
	alias_quick_row.name = "AliasQuickRow"
	alias_quick_row.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(alias_slot_button, "Assign to Slot…", &"", assign_alias_to_slot)
	alias_slot_button.name = "AliasToSlot"
	alias_quick_row.add_child(alias_slot_button)
	HudStyle.window_button(alias_bind_button, "Bind Key…", &"", bind_alias_to_key)
	alias_bind_button.name = "AliasToKey"
	alias_quick_row.add_child(alias_bind_button)
	alias_quick_row.visible = false
	detail.add_child(alias_quick_row)
	conflict_label.name = "Conflict"
	conflict_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conflict_label.visible = false
	detail.add_child(conflict_label)
	command_head.name = "CommandsHead"
	detail.add_child(command_head)
	command_field.name = "Commands"
	command_field.add_theme_font_override(&"font", HudStyle.monospace())
	command_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	command_field.custom_minimum_size.y = HudStyle.LIST_ROW * COMMAND_LINES
	command_field.gutters_draw_line_numbers = true
	command_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	command_field.code_completion_enabled = true
	detail.add_child(command_field)
	action_sample_box.name = "ActionSampleBox"
	action_sample_box.add_theme_constant_override("separation", 4)
	var action_sample_line := HBoxContainer.new()
	action_sample_line.add_theme_constant_override("separation", HudStyle.GAP)
	action_sample_line.add_child(HudStyle.text("Test line:", HudStyle.TINY_SIZE, &"text_dim"))
	action_sample_field.name = "ActionSample"
	action_sample_field.placeholder_text = "Paste a sample MUME line to test $1..$9 / &1..&9…"
	action_sample_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_sample_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	action_sample_field.text_changed.connect(func(_t: String) -> void: update_action_sample())
	action_sample_line.add_child(action_sample_field)
	action_sample_box.add_child(action_sample_line)
	action_sample_result.name = "ActionSampleResult"
	action_sample_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_sample_box.add_child(action_sample_result)
	action_sample_box.visible = false
	detail.add_child(action_sample_box)
	alias_preview_box.name = "AliasPreviewBox"
	alias_preview_box.add_theme_constant_override("separation", 4)
	var alias_args_line := HBoxContainer.new()
	alias_args_line.add_theme_constant_override("separation", HudStyle.GAP)
	alias_args_line.add_child(HudStyle.text("Test args:", HudStyle.TINY_SIZE, &"text_dim"))
	alias_args_field.name = "AliasArgs"
	alias_args_field.placeholder_text = "Sample arguments (e.g. orc sword)…"
	alias_args_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alias_args_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	alias_args_field.text_changed.connect(func(_t: String) -> void: update_alias_preview())
	alias_args_line.add_child(alias_args_field)
	alias_preview_box.add_child(alias_args_line)
	alias_preview_label.name = "AliasPreview"
	alias_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alias_preview_box.add_child(alias_preview_label)
	alias_preview_box.visible = false
	detail.add_child(alias_preview_box)
	HudStyle.bare_button(builtin_vars_toggle, "▸ Built-in & Live Variables", HudStyle.SMALL_SIZE)
	builtin_vars_toggle.name = "BuiltinVarsToggle"
	builtin_vars_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	builtin_vars_toggle.pressed.connect(func() -> void: set_builtin_vars_open(not builtin_vars_open))
	builtin_vars_toggle.visible = false
	detail.add_child(builtin_vars_toggle)
	builtin_vars_panel.name = "BuiltinVarsPanel"
	builtin_vars_panel.add_theme_constant_override("separation", 2)
	builtin_vars_panel.visible = false
	detail.add_child(builtin_vars_panel)
	syntax_label.name = "Syntax"
	syntax_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(syntax_label)
	input_field.text_changed.connect(func(_t: String) -> void:
		sync_physical_box()
		if tab == "gags":
			line_rule_form.update_parts(input_field.text)
			line_rule_form.update_sample(input_field.text, engine.fates if engine != null else null)
		elif tab == "actions":
			update_action_sample()
		elif tab == "aliases":
			update_alias_usage()
		update_buttons()
		show_conflict()
		check_syntax()
		mark_dirty())
	command_field.text_changed.connect(func() -> void:
		if tab == "aliases":
			update_alias_preview()
		show_conflict()
		check_syntax()
		update_completion()
		mark_dirty())
	context_picker.item_selected.connect(func(_i: int) -> void:
		show_conflict()
		mark_dirty())
	trigger_picker.item_selected.connect(func(_i: int) -> void:
		show_conflict()
		mark_dirty())
	var edit := HFlowContainer.new()
	edit.add_theme_constant_override("h_separation", HudStyle.GAP)
	edit.add_theme_constant_override("v_separation", 4)
	detail.add_child(edit)
	HudStyle.window_button(remove_button, "Delete", &"danger", remove_entry)
	edit.add_child(remove_button)
	HudStyle.window_button(reset_button, "Reset to built-in", &"", reset_entry)
	edit.add_child(reset_button)
	HudStyle.window_button(switch_button, "Switch off", &"", switch_entry)
	edit.add_child(switch_button)
	HudStyle.window_button(duplicate_button, "Duplicate", &"", duplicate_entry)
	duplicate_button.name = "Duplicate"
	edit.add_child(duplicate_button)
	HudStyle.window_button(move_layer_button, "Move to Core", &"", move_layer_entry)
	move_layer_button.name = "MoveLayer"
	edit.add_child(move_layer_button)
	HudStyle.window_button(save_button, "Save", &"primary", save_entry)
	edit.add_child(save_button)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(note)
	for control: Control in [press_button, combo_button, physical_box, mouse_btn_picker, mouse_target_picker, context_picker, trigger_picker, layer_picker, section_picker]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(control)
	for control: Control in [input_field, command_field]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	return detail

func footer() -> HFlowContainer:
	var made := HFlowContainer.new()
	made.add_theme_constant_override("h_separation", HudStyle.GAP)
	made.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	HudStyle.window_button(files_button, "Files & Includes…", &"", open_files_popup)
	files_button.name = "FilesIncludes"
	files_button.tooltip_text = "View config load order, #include files, copy paths, or reload"
	made.add_child(files_button)
	var setup: Button = HudStyle.window_button(null, "Setup…", &"", func() -> void: asked.emit("setup"))
	setup.name = "Setup"
	setup.tooltip_text = "What the proposed setup holds: use it, bring your own, or start empty"
	made.add_child(setup)
	var ai_button: Button = HudStyle.window_button(null, "AI Setup & Convert…", &"", func() -> void:
		asked.emit("ai_docs"))
	ai_button.name = "AiSetup"
	HudStyle.tint(ai_button, &"accent")
	ai_button.tooltip_text = "Copy or save an AI prompt and guide to convert your client settings"
	made.add_child(ai_button)
	var copy_reset: Button = HudStyle.window_button(null, "Profiles & Reset…", &"", func() -> void:
		asked.emit("copy_reset"))
	copy_reset.name = "CopyReset"
	copy_reset.tooltip_text = "Copy rules and slots, reset to a starter, or wipe bindings"
	made.add_child(copy_reset)
	var reload_button: Button = HudStyle.window_button(null, "Reload files", &"", func() -> void:
		asked.emit("reload")
		refresh())
	reload_button.name = "RulesReload"
	reload_button.tooltip_text = "Re-read config files edited outside Indemma"
	made.add_child(reload_button)
	return made

func played_label() -> String:
	if engine == null or engine.character.character.is_empty():
		return ""
	var chosen: String = character_label.strip_edges()
	if not chosen.is_empty():
		return chosen
	var raw: String = engine.character.character
	if raw.begins_with(ProfileStore.OFFLINE_PREFIX):
		return "Offline"
	return raw

func shown_source(origin: String) -> String:
	if origin.begins_with("character:"):
		var slug: String = origin.trim_prefix("character:")
		if engine != null and slug == engine.character.character and not played_label().is_empty():
			return played_label()
		if slug.begins_with(ProfileStore.OFFLINE_PREFIX):
			return "Offline"
		return slug
	return source_words(origin)

func shown_profile(origin: String) -> String:
	if origin.begins_with("character:"):
		return "the Character profile (%s)" % shown_source(origin)
	return profile_words(origin)

func fit_room(room: Vector2) -> void:
	fit_width(room.x)

func fit_width(width: float) -> void:
	var stacked: bool = width < SIDE_BY_SIDE
	if body.vertical != stacked:
		body.vertical = stacked

func open() -> void:
	capturing = false
	var played: bool = engine != null and not engine.character.character.is_empty()
	var label: String = played_label()
	layer_picker.set_item_disabled(1, not played)
	layer_picker.set_item_text(1, label if played else "Character")
	if not played and layer_filter == RuleRows.CHARACTER:
		layer_filter = RuleRows.ALL
	refresh()
	if picked_row().is_empty():
		new_entry()
	visible = true

func close() -> void:
	capturing = false
	if on_close.is_valid():
		on_close.call()
		return
	visible = false

func embed(closing: Callable) -> void:
	on_close = closing
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_head.visible = false
	custom_minimum_size.x = 0.0
	remove_meta(WindowPlace.SIZE_CLASS)

func show_tab(which: String) -> void:
	if which in TABS:
		_programmatic_switch = true
		tabs.current_tab = TABS.find(which)
		_programmatic_switch = false

func show_slot(number: int) -> void:
	show_tab("slots")
	slots_page.refresh()
	slots_page.pick(number)

func set_layer_filter(which: String) -> void:
	layer_filter = which
	refresh()

func set_sort(by: String) -> void:
	sort_by = by
	refresh()

func order_shown() -> String:
	return sort_by if layer_filter == RuleRows.ALL else RuleRows.IN_ORDER

func fill_files() -> void:
	var ids: Array[String] = [RuleRows.ALL]
	var words: PackedStringArray = ["All files"]
	if engine != null:
		for layer: InputProfile in RuleRows.files(engine):
			var id: String = RuleRows.CHARACTER if layer.name.begins_with("character:") else layer.name
			if id not in ids:
				ids.append(id)
				words.append(shown_source(layer.name))
	if layer_filter not in ids:
		layer_filter = RuleRows.ALL
	file_ids = ids
	file_picker.clear()
	for at: int in range(ids.size()):
		file_picker.add_item(words[at])
	file_picker.select(ids.find(layer_filter))
	sort_picker.select(RuleRows.SORTS.find(order_shown()))
	sort_picker.disabled = layer_filter != RuleRows.ALL
	overridden_box.disabled = layer_filter != RuleRows.ALL

func entries() -> Array[Array]:
	var rows: Array[Array] = rows_of(tab, filter.text, layer_filter)
	RuleRows.sort(rows, order_shown(), CONTEXT_HEADS.keys(), places())
	return rows

func rows_of(which: String, search: String, layer: String) -> Array[Array]:
	if engine == null or which == "slots":
		return []
	var rows: Array[Array] = RuleRows.shown(RuleRows.every(engine, which, TABS), search, layer, overridden_box.button_pressed)
	if which == "gags" and line_filter != "all":
		rows = rows.filter(func(row: Array) -> bool: return str(row[1]) == line_filter)
	return rows

func places() -> Dictionary:
	var out: Dictionary = {}
	if engine != null and order_shown() == RuleRows.IN_ORDER:
		for layer: InputProfile in RuleRows.files(engine):
			var found: Dictionary[String, Dictionary] = ConfigTree.places_of(layer)
			found.merge(TypedRead.dict(out, layer.name))
			out[layer.name] = found
	return out

static func source_words(origin: String) -> String:
	if origin == "system":
		return "built-in"
	if origin.begins_with("include:"):
		return origin.trim_prefix("include:")
	if origin == "core":
		return "core"
	if origin.begins_with("character:"):
		return origin.trim_prefix("character:")
	return origin

static func profile_words(origin: String) -> String:
	if origin == "core":
		return "the Core profile"
	if origin.begins_with("character:"):
		return "the Character profile (%s)" % origin.trim_prefix("character:")
	return source_words(origin)

static func own(origin: String) -> bool:
	return origin == "core" or origin.begins_with("character:")

static func summary(command: String, search: String = "") -> String:
	var steps: PackedStringArray = lines_of(command)
	if steps.size() <= 1:
		return command
	var wanted: PackedStringArray = RuleRows.search_words(search)
	var told: String = steps[0]
	var most: int = 0
	for step: String in steps:
		var text: String = RuleRows.searchable(step)
		var found: int = Array(wanted).filter(func(word: String) -> bool: return word in text).size()
		if found > most:
			most = found
			told = step
	return "%d lines · %s" % [steps.size(), told]

static func lines_of(command: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for part: String in CommandEngine.split_commands(command, true):
		if not part.strip_edges().is_empty():
			out.append(part.strip_edges())
	return out

static func joined(text: String) -> String:
	var steps: PackedStringArray = []
	for line: String in text.split("\n"):
		if not line.strip_edges().is_empty():
			steps.append(line.strip_edges())
	if steps.is_empty():
		return ""
	if steps.size() == 1:
		return steps[0]
	return "\n  " + "\n  ".join(steps) + "\n"

func refresh() -> void:
	var slots_tab: bool = tab == "slots"
	fill_files()
	body.visible = not slots_tab
	slots_page.visible = slots_tab
	for at: int in range(TABS.size()):
		var count: int = rows_of(TABS[at], "", layer_filter).size()
		tabs.set_tab_title(at, TAB_WORDS[at] + (" (%d)" % count if TABS[at] != "slots" and count > 0 else ""))
	if slots_tab:
		foot.visible = false
		slots_page.refresh()
		return
	var binding_tab: bool = tab == "bindings"
	var layers: PackedStringArray = []
	if bindings != null and binding_tab:
		for entry: Dictionary in bindings.taken():
			if str(entry["layer"]) != "system":
				layers.append("%s: %s, was %s (%s)" % [entry["input"], entry["by"], entry["from"], shown_source(str(entry["layer"]))])
	layers_note.text = "%d of your keys replace%s a built-in one, marked \"over built-in\" under From (point here for the list)." % [layers.size(),
		"s" if layers.size() == 1 else ""] if not layers.is_empty() else ""
	layers_note.tooltip_text = "\n".join(layers)
	layers_note.visible = not layers.is_empty()
	foot.visible = binding_tab
	keymap_button.visible = binding_tab
	line_filter_bar.visible = tab == "gags"
	for which: String in LINE_FILTERS:
		if line_filter_buttons.has(which):
			line_filter_buttons[which].set_pressed_no_signal(line_filter == which)
	fill_table()
	if picked_row().is_empty():
		forget_pick()
	show_fields()
	update_buttons()
	show_state()
	show_conflict()
	check_syntax()
	if tab == "vars" and builtin_vars_open:
		fill_builtin_vars()

func show_fields() -> void:
	var binding_tab: bool = tab == "bindings" and not raw_line
	var line_tab: bool = tab == "gags" and not raw_line
	var action_tab: bool = tab == "actions" and not raw_line
	var alias_tab: bool = tab == "aliases" and not raw_line
	var vars_tab: bool = tab == "vars" and not raw_line
	var is_list: bool = vars_tab and var_kind_picker.selected == 1
	input_field.placeholder_text = "Cycle list name (e.g. cast)" if is_list else INPUT_HINTS[tab]
	input_field.visible = not raw_line
	context_picker.visible = binding_tab
	trigger_picker.visible = binding_tab
	combo_hint.visible = false
	press_button.visible = binding_tab
	combo_button.visible = binding_tab
	physical_box.visible = binding_tab
	mouse_row.visible = binding_tab
	reset_button.visible = binding_tab
	line_rule_form.visible = line_tab
	action_head_row.visible = action_tab
	action_sample_box.visible = action_tab
	alias_usage_label.visible = alias_tab
	alias_quick_row.visible = alias_tab
	alias_preview_box.visible = alias_tab
	var_kind_row.visible = vars_tab
	session_only_box.visible = vars_tab and not is_list
	builtin_vars_toggle.visible = vars_tab
	builtin_vars_panel.visible = vars_tab and builtin_vars_open
	switch_button.visible = tab in ["actions", "gags"]
	command_field.visible = not line_tab or raw_line
	command_head.visible = command_field.visible
	command_head.text = "The whole line, as it stands in the file" if raw_line \
		else "Options (comma-separated, 2 or more)" if is_list \
		else "Value" if tab == "vars" \
		else "Commands: one step a line (empty: disabled)" if binding_tab else "Commands: one step a line"
	var has_builtin_under: bool = binding_tab and not binding_key().is_empty() and not built_in_under("bind|" + binding_key()).is_empty()
	remove_button.text = "Disable key" if has_builtin_under else "Unbind" if binding_tab else "Delete"
	section_picker.visible = picked_key.is_empty() and section_picker.item_count > 1 and not (vars_tab and not is_list and session_only_box.button_pressed)
	update_action_buttons()
	if alias_tab:
		update_alias_usage()
		update_alias_preview()
	elif action_tab:
		update_action_sample()
	elif line_tab:
		line_rule_form.update_parts(input_field.text)
		line_rule_form.update_sample(input_field.text, engine.fates if engine != null else null)

func forget_pick() -> void:
	move_onto = ""
	picked = []
	_picked_index = -1
	picked_from = ""
	picked_key = ""
	raw_line = false
	fill_sections()

func target_layer() -> InputProfile:
	return engine.core if layer_picker.selected == 0 else engine.character

func fill_sections() -> void:
	var before: String = section_picker.get_item_text(section_picker.selected) if section_picker.selected >= 0 else ""
	section_picker.clear()
	section_picker.add_item(LAST_SECTION)
	if engine != null:
		for heading: String in ConfigText.headings(target_layer().text_now()):
			if heading != ConfigText.heading_of(InputProfile.ADDED_HEADING):
				section_picker.add_item(heading)
	section_picker.select(0)
	for at: int in range(section_picker.item_count):
		if section_picker.get_item_text(at) == before:
			section_picker.select(at)
	section_picker.visible = picked_key.is_empty() and section_picker.item_count > 1

func fill_table() -> void:
	list.clear()
	var titles: Array = COLUMNS[tab]
	var has_on: bool = not str(titles[ON_COLUMN]).is_empty()
	list.columns = 4 if has_on else 3
	for at: int in range(list.columns):
		list.set_column_title(at, str(titles[at]))
		list.set_column_title_alignment(at, HORIZONTAL_ALIGNMENT_LEFT)
	var top: TreeItem = list.create_item()
	shown = entries()
	var by: String = order_shown()
	var in_order: Dictionary = places()
	var kind_words: String = KIND_WORDS[tab]
	var replaced: int = shown.filter(func(row: Array) -> bool: return not str(row[RuleRows.INFO]["over"]).is_empty()).size()
	var standing: int = shown.size() - replaced
	count_label.text = "Showing %d effective %s%s%s (built-in < core < character)" % [standing, kind_words,
		"" if standing == 1 else ("es" if kind_words.ends_with("s") else "s"), ", %d overridden" % replaced if replaced > 0 else ""]
	if shown.is_empty():
		var none: TreeItem = head_item(top, "None yet: + New adds one." if filter.text.strip_edges().is_empty() and layer_filter == RuleRows.ALL else "Nothing matches the filter.")
		none.set_custom_color(0, HudStyle.ink(list, &"text_dim"))
	var heads: Dictionary[String, TreeItem] = {}
	var turned: Dictionary[String, String] = {}
	if tab == "bindings":
		turned = on_release_warnings()
	for index: int in range(shown.size()):
		var row: Array = shown[index]
		var parent: TreeItem = top
		var over: String = str(row[RuleRows.INFO]["over"])
		if by != RuleRows.BY_NAME:
			var section: String = RuleRows.heading_of(row, in_order)
			var file: String = shown_source(str(row[3]))
			var words: String = "%s · %s" % [file, section] if not section.is_empty() else file
			if not heads.has(words):
				heads[words] = head_item(top, words)
			parent = heads[words]
		elif tab == "vars":
			var vgroup: String = "Cycle lists (#list)" if str(row[1]) == "list" else "Variables (#var)"
			if not heads.has(vgroup):
				heads[vgroup] = head_item(top, vgroup)
			parent = heads[vgroup]
		elif tab == "bindings":
			var context: String = str(row[1])
			if context == InputBindings.PLAY and InputBindings.is_combo(InputBindings.parse(str(row[0]))):
				context = COMBOS
			if not heads.has(context):
				heads[context] = head_item(top, CONTEXT_HEADS.get(context, context) if context != COMBOS else "Combos")
				if context == COMBOS and not turned.is_empty():
					warning_item(heads[context], "Run on release now, as a combo uses them: " + ", ".join(turned.keys()))
			parent = heads[context]
		var item: TreeItem = list.create_item(parent)
		item.set_metadata(0, index)
		if not over.is_empty():
			for at: int in range(2):
				item.set_cell_mode(at, TreeItem.CELL_MODE_CUSTOM)
				item.set_custom_draw_callback(at, strike.bind(at))
		item.set_text(0, str(row[0]))
		var command: String = str(row[2])
		var action: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
		var off: bool = not action.is_empty() and not bool(action.get("on", true))
		var shown_cmd: String = RuleHelpers.resolve_binding_command(command, slots_page.rows) if tab == "bindings" and not command.is_empty() else command
		item.set_text(1, summary(shown_cmd, filter.text) if not shown_cmd.is_empty() or tab != "bindings" else "(disabled)")
		var covered: String = built_in_under(str(row[RuleRows.INFO]["key"])) if tab == "bindings" and over.is_empty() \
			and str(row[3]) != "system" else ""
		item.set_text(2, shown_source(str(row[3])) + (", over built-in" if not covered.is_empty() else ""))
		item.set_tooltip_text(0, str(row[0]))
		item.set_tooltip_text(1, "\n".join(lines_of(command)))
		if not over.is_empty():
			item.set_tooltip_text(2, "%s's line for it wins" % shown_source(over))
		elif not covered.is_empty():
			item.set_tooltip_text(2, "yours, over built-in: %s" % covered)
		elif not str(action.get("label", "")).is_empty():
			item.set_cell_mode(ON_COLUMN, TreeItem.CELL_MODE_CHECK)
			item.set_checked(ON_COLUMN, not off)
			item.set_editable(ON_COLUMN, true)
			item.set_tooltip_text(ON_COLUMN, "On or off where it stands (#action +%s / -%s)" % [action["label"], action["label"]])
		for at: int in range(3):
			var dim: bool = at == 2 or off or not over.is_empty() or (command.is_empty() and tab == "bindings")
			item.set_custom_color(at, HudStyle.ink(list, &"text_dim" if dim else &"text"))
		if tab == "bindings" and str(row[1]) == InputBindings.PLAY and turned.has(str(row[0])):
			warning_item(item, turned[str(row[0])])
	fit_columns()

func fit_columns() -> void:
	if list.get_root() == null or not RATIOS.has(tab):
		return
	for at: int in range(list.columns):
		var ratio: int = int(RATIOS[tab][at])
		list.set_column_expand(at, ratio > 0)
		list.set_column_expand_ratio(at, maxi(ratio, 1))
		list.set_column_custom_minimum_width(at, 0 if ratio > 0 else ON_WIDTH)
	var ratios: int = 0
	for at: int in range(list.columns):
		ratios += int(RATIOS[tab][at])
	var room: float = list.size.x - list.get_theme_stylebox(&"panel").get_minimum_size().x - (ON_WIDTH if list.columns > ON_COLUMN else 0)
	for part: Node in list.get_children(true):
		if part is VScrollBar and (part as VScrollBar).visible:
			room -= (part as VScrollBar).get_combined_minimum_size().x
	var names: int = cells_need(0)
	if names <= room * int(RATIOS[tab][0]) / ratios:
		return
	var from: int = cells_need(2)
	for at: int in [0, 2]:
		list.set_column_expand(at, false)
	list.set_column_custom_minimum_width(0, mini(names, floori((room - from) * NAMES_AT_MOST)))
	list.set_column_custom_minimum_width(2, from)

func cells_need(column: int) -> int:
	var font: Font = list.get_theme_font(&"font")
	var font_size: int = list.get_theme_font_size(&"font_size")
	var margins: int = list.get_theme_constant(&"inner_item_margin_left") + list.get_theme_constant(&"inner_item_margin_right") \
		+ list.get_theme_constant(&"h_separation")
	var widest: float = 0.0
	var item: TreeItem = list.get_root().get_next_in_tree()
	while item != null:
		if item.get_metadata(0) != null:
			var indent: int = 0
			var above: TreeItem = item if column == 0 else null
			while above != null and above != list.get_root():
				indent += list.get_theme_constant(&"item_margin")
				above = above.get_parent()
			widest = maxf(widest, indent + font.get_string_size(item.get_text(column), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		item = item.get_next_in_tree()
	return ceili(widest) + margins

func strike(item: TreeItem, rect: Rect2, column: int) -> void:
	var wide: float = list.get_theme_font(&"font").get_string_size(item.get_text(column), HORIZONTAL_ALIGNMENT_LEFT, -1,
		list.get_theme_font_size(&"font_size")).x
	var y: float = roundf(rect.get_center().y)
	list.draw_line(Vector2(rect.position.x, y), Vector2(rect.position.x + minf(wide, rect.size.x), y), HudStyle.ink(list, &"text_dim"), 1.0)

func on_item_edited() -> void:
	var item: TreeItem = list.get_edited()
	if item == null or list.get_edited_column() != ON_COLUMN or item.get_metadata(0) == null:
		return
	switch_row.call_deferred(int(item.get_metadata(0)), item.is_checked(ON_COLUMN))

func switch_row(index: int, on: bool) -> void:
	if engine == null or index < 0 or index >= shown.size() or shown[index].size() < 5 or not shown[index][4] is Dictionary:
		return
	switch_rule(shown[index][4], on)

func switch_rule(action: Dictionary, on: bool) -> void:
	if str(action.get("label", "")).is_empty():
		return
	engine.run("#%s %s%s" % [InputProfile.rule_of(action), "+" if on else "-", action["label"]])
	refresh()

func on_release_warnings() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if bindings == null:
		return out
	for entry: Dictionary in bindings.on_release_keys():
		out[str(entry["input"])] = "%s now runs on release: %s uses it" % [entry["input"], entry["combo"]]
	return out

func warning_item(parent: TreeItem, words: String) -> TreeItem:
	var line: TreeItem = list.create_item(parent)
	line.set_text(0, words)
	line.set_tooltip_text(0, words)
	line.set_custom_color(0, HudStyle.ink(list, &"warning"))
	for at: int in range(list.columns):
		line.set_selectable(at, false)
	return line

func head_item(top: TreeItem, words: String) -> TreeItem:
	var head: TreeItem = list.create_item(top)
	head.set_text(0, words)
	head.set_custom_color(0, HudStyle.ink(list, &"accent"))
	for at: int in range(list.columns):
		head.set_selectable(at, false)
	return head

func update_buttons() -> void:
	var row: Array = picked_row()
	var origin: String = str(row[3]) if row.size() > 3 else ""
	var key: String = binding_key()
	reset_button.disabled = key.is_empty() or engine == null or not (engine.core.bindings.has(key) or engine.character.bindings.has(key))
	var action: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
	switch_button.disabled = str(action.get("label", "")).is_empty()
	switch_button.text = "Switch on" if not action.is_empty() and not bool(action.get("on", true)) else "Switch off"
	var binding_tab: bool = tab == "bindings" and not raw_line
	var has_builtin_under: bool = binding_tab and not key.is_empty() and not built_in_under("bind|" + key).is_empty()
	remove_button.text = "Disable key" if has_builtin_under else "Unbind" if binding_tab else "Delete"
	remove_button.disabled = (tab != "bindings" or raw_line) and (row.is_empty() or (not own(origin) and (raw_line or origin != RuleRows.SESSION)))
	duplicate_button.disabled = row.is_empty() or raw_line
	var is_session_var: bool = tab == "vars" and not raw_line and var_kind_picker.selected == 0 and session_only_box.button_pressed
	var can_move: bool = own(origin) and not raw_line and not picked_key.is_empty() and not layer_picker.is_item_disabled(1) and not is_session_var
	move_layer_button.visible = not row.is_empty() and own(origin)
	move_layer_button.disabled = not can_move
	move_layer_button.text = "Move to %s" % (layer_picker.get_item_text(1) if origin == "core" else "Core")
	save_button.disabled = not problems.is_empty()
	dirty_save_button.disabled = save_button.disabled

func picked_row() -> Array:
	var item: TreeItem = list.get_selected()
	if item == null or item.get_metadata(0) == null or int(item.get_metadata(0)) >= shown.size():
		return []
	return shown[int(item.get_metadata(0))]

func binding_input_text() -> String:
	var raw: String = input_field.text.strip_edges()
	var mode: String = TRIGGER_MODES[trigger_picker.selected] if trigger_picker.selected >= 0 and trigger_picker.selected < TRIGGER_MODES.size() else ""
	if not mode.is_empty() and not raw.is_empty() and not (raw.begins_with("press:") or raw.begins_with("release:") or raw.begins_with("hold:")):
		return mode + ":" + raw
	return raw

func binding_key() -> String:
	if tab != "bindings" or raw_line or input_field.text.strip_edges().is_empty():
		return ""
	return InputBindings.key_of(InputBindings.CONTEXTS[context_picker.selected] + ":" + binding_input_text())

func new_entry() -> void:
	if tab == "slots":
		return
	_filling_form = true
	clear_dirty()
	list.deselect_all()
	end_capture()
	save_button.text = "Save"
	input_field.text = ""
	command_field.text = ""
	action_label_field.text = ""
	action_enabled_box.set_pressed_no_signal(true)
	action_sample_field.text = ""
	action_sample_result.text = ""
	alias_args_field.text = ""
	alias_preview_label.text = ""
	var_kind_picker.select(0)
	session_only_box.set_pressed_no_signal(false)
	line_rule_form.reset_for_new(line_filter if line_filter in LineRuleForm.KINDS else "gag")
	physical_box.set_pressed_no_signal(false)
	mouse_btn_picker.select(0)
	mouse_target_picker.select(0)
	context_picker.select(InputBindings.CONTEXTS.find(InputBindings.PLAY))
	trigger_picker.select(0)
	layer_picker.select(1 if not layer_picker.is_item_disabled(1) else 0)
	forget_pick()
	show_fields()
	detail_title.text = "New %s" % KIND_WORDS[tab]
	note.text = NEW_NOTES[tab] + " (%s)" % layer_picker.get_item_text(layer_picker.selected)
	_filling_form = false
	update_buttons()
	show_state()
	show_conflict()
	check_syntax()
	if is_inside_tree() and is_visible_in_tree():
		input_field.grab_focus()

func pick(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	_filling_form = true
	clear_dirty()
	_picked_index = index
	var row: Array = shown[index]
	select_index(index)
	move_onto = ""
	picked_from = str(row[3])
	picked_key = str(row[RuleRows.INFO]["key"])
	raw_line = bool(row[RuleRows.INFO]["raw"])
	var action: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
	var raw_input: String = str(row[0])
	if tab == "bindings" and not raw_line:
		var mode_idx: int = 0
		for at: int in range(1, TRIGGER_MODES.size()):
			var prefix: String = TRIGGER_MODES[at] + ":"
			if raw_input.begins_with(prefix):
				mode_idx = at
				raw_input = raw_input.trim_prefix(prefix)
				break
		trigger_picker.select(mode_idx)
		context_picker.select(maxi(InputBindings.CONTEXTS.find(str(row[1])), 0))
	elif tab == "actions" and not raw_line and not action.is_empty():
		action_label_field.text = str(action.get("label", ""))
		action_enabled_box.set_pressed_no_signal(bool(action.get("on", true)))
		raw_input = str(action.get("pattern", raw_input))
	elif tab == "gags" and not raw_line and not action.is_empty():
		line_rule_form.load_rule(action)
		raw_input = str(action.get("pattern", raw_input))
	elif tab == "vars" and not raw_line:
		var_kind_picker.select(1 if str(row[1]) == "list" else 0)
		session_only_box.set_pressed_no_signal(str(row[3]) == RuleRows.SESSION)
	input_field.text = raw_input
	sync_physical_box()
	if raw_line or tab == "vars":
		command_field.text = str(row[2])
	else:
		command_field.text = "\n".join(lines_of(str(row[2]))) if tab != "gags" else ""
	layer_picker.select(1 if str(row[3]) != "core" and not layer_picker.is_item_disabled(1) else 0)
	picked = [binding_input_text(), str(row[1]), command_text()] if tab == "bindings" and not raw_line else []
	save_button.text = "Save"
	detail_title.text = "Edit %s · %s" % [KIND_WORDS[tab], row[0]]
	note.text = ""
	show_fields()
	_filling_form = false
	update_buttons()
	show_state()
	show_conflict()
	check_syntax()
	if not own(str(row[3])) and tab != "bindings" and str(row[3]) != "this session":
		note.text = "From %s: Save puts your own copy in %s; that line stays as it is." % [shown_source(str(row[3])),
			layer_picker.get_item_text(layer_picker.selected)]

func select_index(index: int) -> void:
	var item: TreeItem = list.get_root()
	while item != null:
		if item.get_metadata(0) != null and int(item.get_metadata(0)) == index:
			if not item.is_selected(0):
				item.select(0)
			list.scroll_to_item(item, true)
			return
		item = item.get_next_in_tree()

func command_text() -> String:
	return joined(command_field.text) if tab != "vars" and not raw_line else command_field.text.strip_edges()

func entry_line(removing: bool = false, in_file: bool = false) -> String:
	var layer: String = "-char " if layer_picker.selected == 1 and not in_file else ""
	var where: String = "" if in_file else "-char " if layer_picker.selected == 1 else "-core "
	var name: String = input_field.text.strip_edges()
	var commands: String = command_text()
	match tab:
		"aliases":
			return "#unalias %s%s" % [layer, name] if removing else "#alias %s%s={%s}" % [layer, name, commands]
		"vars":
			if removing:
				var row: Array = picked_row()
				var del_name: String = str(row[0]) if not row.is_empty() else name
				var del_where: String = "-char " if picked_from.begins_with("character:") else "-core " if picked_from == "core" else "" if picked_from == RuleRows.SESSION else where
				return "#unvar %s%s" % [del_where, del_name]
			if var_kind_picker.selected == 1:
				return "#list %s%s=%s" % [layer, name.to_lower(), commands]
			if session_only_box.button_pressed and not in_file:
				return "#var %s={%s}" % [name, commands]
			return "#var %s%s={%s}" % [where, name, commands]
		"actions":
			if removing:
				var row: Array = picked_row()
				var act: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
				var del_where: String = "-char " if picked_from.begins_with("character:") else "-core " if picked_from == "core" else where
				if not act.is_empty():
					var act_lbl: String = str(act.get("label", ""))
					var act_word: String = act_lbl if not act_lbl.is_empty() else str(act.get("pattern", name))
					return "#unaction %s%s" % [del_where, act_word]
				var head: Array = InputProfile.label_of(name)
				var word: String = str(head[0]["label"]) if not str(head[0]["label"]).is_empty() else str(head[1])
				return "#unaction %s%s" % [del_where, word]
			var full_name: String = name
			if not full_name.begins_with(">"):
				var lbl: String = action_label_field.text.strip_edges()
				var on: bool = action_enabled_box.button_pressed
				if not lbl.is_empty() or not on:
					full_name = ">%s%s %s" % ["" if on else "-", lbl, full_name]
			return "#action %s%s={%s}" % [layer, full_name.replace("\\=", "=").replace("=", "\\="), commands]
		"gags":
			if removing:
				var row: Array = picked_row()
				var act: Dictionary = row[4] if row.size() > 4 and row[4] is Dictionary else {}
				var del_where: String = "-char " if picked_from.begins_with("character:") else "-core " if picked_from == "core" else where
				if not act.is_empty():
					var del_kind: String = InputProfile.rule_of(act)
					var del_lbl: String = str(act.get("label", ""))
					var del_word: String = del_lbl if not del_lbl.is_empty() else str(act.get("pattern", name))
					return "#un%s %s%s" % [del_kind, del_where, del_word]
				var kind: String = line_rule_form.current_kind()
				var lbl: String = line_rule_form.label_field.text.strip_edges()
				if lbl.is_empty() and name.begins_with(">"):
					var head: Array = InputProfile.label_of(name)
					lbl = str(head[0]["label"])
				var word: String = lbl if not lbl.is_empty() else name
				return "#un%s %s%s" % [kind, del_where, word]
			var kind: String = line_rule_form.current_kind()
			if name.begins_with(">") and kind == "gag":
				return "#gag %s%s" % [layer, name]
			return line_rule_form.build_line(name, layer)
	var context: String = InputBindings.CONTEXTS[context_picker.selected]
	var bound: String = binding_input_text()
	var input: String = bound if context == InputBindings.PLAY else context + ":" + bound
	return "#unbind %s%s" % [layer, input] if removing else "#bind %s%s={%s}" % [layer, input, commands]

func update_completion() -> void:
	if raw_line or tab in ["gags", "vars", "slots"] or not command_field.has_focus():
		return
	var line_text: String = command_field.get_line(command_field.get_caret_line())
	var col: int = mini(command_field.get_caret_column(), line_text.length())
	var left: String = line_text.substr(0, col)
	var start: int = col
	while start > 0 and not left[start - 1] in [" ", "\t", ";", "{", "}", "="]:
		start -= 1
	var token: String = left.substr(start)
	if token.is_empty():
		command_field.cancel_code_completion()
		return
	var added: int = 0
	if token.begins_with("#"):
		var needle: String = token.substr(1).to_lower()
		var names: Dictionary[String, bool] = {}
		for word: String in CommandEngine.BUILT_INS:
			names[word] = true
		if engine != null:
			for word: String in engine.handlers:
				names[word] = true
			for word: String in engine.help:
				names[word] = true
		var sorted_cmds: Array = names.keys()
		sorted_cmds.sort()
		for word: Variant in sorted_cmds:
			var cmd: String = str(word)
			if needle.is_empty() or cmd.begins_with(needle):
				command_field.add_code_completion_option(CodeEdit.KIND_FUNCTION, "#" + cmd, "#" + cmd)
				added += 1
	elif token.begins_with("$"):
		var needle: String = token.substr(1).to_lower()
		var vars: Dictionary[String, bool] = {}
		for v: String in BUILTIN_VARS:
			vars[v] = true
		if engine != null:
			for v: String in engine.effective_vars():
				vars[v] = true
		var sorted_vars: Array = vars.keys()
		sorted_vars.sort()
		for v: Variant in sorted_vars:
			var name_v: String = str(v)
			if needle.is_empty() or name_v.to_lower().begins_with(needle):
				command_field.add_code_completion_option(CodeEdit.KIND_VARIABLE, "$" + name_v, "$" + name_v)
				added += 1
	if added > 0:
		command_field.update_code_completion_options(false)
	else:
		command_field.cancel_code_completion()

func check_syntax() -> void:
	problems = syntax_problems()
	if tab == "slots":
		return
	if problems.is_empty():
		var session_only: bool = tab == "vars" and var_kind_picker.selected == 0 and session_only_box.button_pressed
		var where: String = "this session only" if session_only else ("Core rules" if layer_picker.selected == 0 else "%s's rules" % layer_picker.get_item_text(1))
		syntax_label.text = "Syntax OK · saves to %s" % where
		HudStyle.tint(syntax_label, &"good")
	else:
		syntax_label.text = " · ".join(problems)
		HudStyle.tint(syntax_label, &"warning")
	save_button.disabled = not problems.is_empty()
	dirty_save_button.disabled = save_button.disabled

func syntax_problems() -> PackedStringArray:
	var found: PackedStringArray = []
	if raw_line:
		var why: String = raw_problem()
		return found if why.is_empty() else PackedStringArray([why])
	var name: String = input_field.text.strip_edges()
	if tab == "vars" and var_kind_picker.selected == 1:
		if not name.is_empty() and not CommandEngine.valid_name(name):
			found.append("%s is no name (letters, digits, _ . -)" % name)
		if not name.is_empty() and InputBindings.list_options(command_field.text).size() < 2:
			found.append("a cycle list needs at least two comma-separated options")
		return found
	if tab in ["aliases", "vars"] and not name.is_empty() and not CommandEngine.valid_name(name):
		found.append("%s is no name (letters, digits, _ . -)" % name)
	if tab == "gags":
		return line_rule_form.validation_problems(name)
	if tab == "actions":
		var lbl: String = action_label_field.text.strip_edges()
		if not lbl.is_empty() and not CommandEngine.valid_name(lbl):
			found.append("%s is no label name (letters, digits, _ . -)" % lbl)
		if not name.is_empty() and InputProfile.label_of(name)[0].has("label"):
			var inline_lbl: String = str(InputProfile.label_of(name)[0]["label"])
			if not inline_lbl.is_empty() and not CommandEngine.valid_name(inline_lbl):
				found.append("%s is no label name (letters, digits, _ . -)" % inline_lbl)
	if tab == "vars":
		return found
	var depth: int = 0
	var lines: PackedStringArray = command_field.text.split("\n")
	for at: int in range(lines.size()):
		var line: String = lines[at].strip_edges()
		var escaped: bool = false
		for c: String in line:
			if escaped:
				escaped = false
			elif c == "\\":
				escaped = true
			elif c == "{":
				depth += 1
			elif c == "}":
				depth -= 1
				if depth < 0:
					found.append("line %d: a } with no { before it" % (at + 1))
					depth = 0
		for part: String in CommandEngine.split_commands(line, true):
			var step: String = part.strip_edges()
			if not step.begins_with("#") or engine == null:
				continue
			var client: Array[String] = CommandEngine.split_client(step)
			if client.is_empty():
				found.append("line %d: # needs a command's name" % (at + 1))
			elif not (CommandEngine.BUILT_INS.has(client[0]) or engine.handlers.has(client[0]) or engine.help.has(client[0])):
				found.append("line %d: #%s is no client command (#help lists them)" % [at + 1, client[0]])
	if depth > 0:
		found.append("%d { not closed" % depth)
	return found

func raw_problem() -> String:
	var trial := InputProfile.new()
	var why: String = trial.read_line(command_field.text.strip_edges())
	if why.is_empty() and trial.taken_key.get_slice("|", 0) != picked_key.get_slice("|", 0):
		return "this line stays a line of its own kind (%s)" % str(picked_row()[0]).get_slice(" ", 0) if not picked_row().is_empty() else "another kind of line"
	return why

func save_raw() -> bool:
	var line: String = command_field.text.strip_edges()
	var trial := InputProfile.new()
	if not trial.read_line(line).is_empty():
		return false
	var key: String = trial.taken_key
	var into: InputProfile = target_layer()
	if stands_already(into, key, trial.line_of(key)):
		refuse_name(into, key)
		return false
	if renames(into, key):
		into.moves.append({"from": picked_key, "key": key, "line": line})
		into.drop_line(picked_key)
	into.copy_line(trial, key)
	engine.hold(into, key, trial.held(key)[RuleRows.id_of(key)])
	engine.changed.emit(InputProfile.kind_of_key(key), into)
	clear_dirty()
	refresh()
	pick(shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]) == key and str(row[3]) == into.name))
	if tab == "bindings":
		note.text = saved_note(key, into.line_of(key))
	return true

func stands_already(into: InputProfile, key: String, line: String) -> bool:
	if key.is_empty() or (picked_from == into.name and key == picked_key) or not into.has_line(key):
		return false
	return into.line_of(key) != line and not (key.begins_with("bind|") and str(into.held(key)[RuleRows.id_of(key)]).is_empty())

func refuse_name(into: InputProfile, key: String) -> void:
	note.text = "Not saved: %s already has %s. Pick that line to change it, or choose another name." % [shown_source(into.name),
		into.line_of(key).get_slice("\n", 0)]

func renames(into: InputProfile, key: String) -> bool:
	return not picked_key.is_empty() and picked_from == into.name and key != picked_key and not key.is_empty() \
		and not into.has_line(key) and into.has_line(picked_key)

func run_in_place(moving: String, key: String, line: String) -> void:
	var into: InputProfile = target_layer()
	var was: String = picked_key
	var old: Variant = into.held(was).get(RuleRows.id_of(was)) if not was.is_empty() else null
	var move: Dictionary = {}
	var renamed: bool = (tab != "bindings" or not moving.is_empty()) and renames(into, key)
	if renamed:
		move = {"from": was, "key": key, "line": line}
		into.held(was).erase(RuleRows.id_of(was))
	elif was.is_empty() and section_picker.selected > 0 and not key.is_empty() and not into.has_line(key):
		move = {"heading": section_picker.get_item_text(section_picker.selected), "key": key, "line": line}
	if not move.is_empty():
		into.moves.append(move)
	engine.run(entry_line())
	if engine.stopped() and not move.is_empty():
		into.moves.erase(move)
		if renamed:
			into.held(was)[RuleRows.id_of(was)] = old

func save_entry() -> bool:
	if engine == null or (input_field.text.strip_edges().is_empty() and not raw_line):
		return false
	check_syntax()
	if not problems.is_empty():
		note.text = "Not saved: " + " · ".join(problems)
		return false
	var into: InputProfile = target_layer()
	if raw_line:
		return save_raw()
	var session_only: bool = tab == "vars" and var_kind_picker.selected == 0 and session_only_box.button_pressed
	var trial := InputProfile.new()
	var key: String = trial.taken_key if trial.read_line(entry_line(false, true)).is_empty() else ""
	var line: String = trial.line_of(key) if not key.is_empty() else ""
	var over_character: bool = hides_character_key(key)
	if not session_only and (stands_already(into, key, line) or over_character) and (tab != "bindings" or move_onto != key):
		if tab != "bindings":
			refuse_name(into, key)
			return false
		move_onto = key
		save_button.text = MOVE_WORDS
		note.text = "Not saved: %s is taken by a line of yours, %s. \"%s\" replaces it." % [InputBindings.shown_key(key),
			(engine.character if over_character else into).line_of(key).get_slice("\n", 0), MOVE_WORDS]
		return false
	var moving: String = moved_from()
	if over_character:
		engine.run("#unbind -char %s" % InputBindings.shown_key(key.trim_prefix("bind|")))
	save_button.text = "Save"
	var saved_name: String = input_field.text.strip_edges()
	var saved_to: String = RuleRows.SESSION if session_only else target_layer().name
	if session_only:
		engine.run(entry_line())
	else:
		run_in_place(moving, key, line)
	if engine.stopped():
		return false
	if not moving.is_empty():
		var layer: String = "-char " if layer_picker.selected == 1 else ""
		engine.run("#unbind %s%s" % [layer, moving])
	picked = []
	clear_dirty()
	refresh()
	for index: int in range(shown.size()):
		if (str(shown[index][0]) == saved_name or (not key.is_empty() and str(shown[index][RuleRows.INFO]["key"]) == key)) \
				and (str(shown[index][3]) == saved_to or not overridden_box.button_pressed or (tab == "vars" and session_only_box.button_pressed)) \
				and (tab != "bindings" or str(shown[index][1]) == InputBindings.CONTEXTS[context_picker.selected]):
			pick(index)
			break
	if tab == "bindings":
		note.text = saved_note(key, command_text().strip_edges()) + silenced_note(moving)
	return true

func saved_note(key: String, command: String) -> String:
	var id: String = RuleRows.id_of(key)
	var covered: String = built_in_under(key)
	return "%s now does%s%s." % [InputBindings.shown_key(id) if key.begins_with("bind|") else id,
		": " + command if not command.is_empty() else " nothing",
		", over built-in: " + covered if not covered.is_empty() and covered != command else ""]

func silenced_note(moved: String) -> String:
	if moved.is_empty():
		return ""
	var key: String = InputBindings.key_of(moved)
	if built_in_under("bind|" + key).is_empty() or not engine.binding(key.get_slice("|", 0), RuleRows.id_of(key)).is_empty():
		return ""
	return " %s now does nothing; pick its row and press \"Reset to built-in\" to bring it back." % InputBindings.shown_key(key)

func built_in_under(key: String) -> String:
	var found: String = ""
	for layer: InputProfile in engine.shipped:
		if key.begins_with("bind|"):
			found = str(layer.bindings.get(RuleRows.id_of(key), found))
		elif layer.has_line(key):
			found = layer.line_of(key)
	return found

func hides_character_key(key: String) -> bool:
	if tab != "bindings" or key.is_empty() or layer_picker.selected != 0 or (picked_from == "core" and key == picked_key):
		return false
	var id: String = RuleRows.id_of(key)
	return not str(engine.character.bindings.get(id, "")).is_empty() and engine.character.bindings[id] != command_text()

func moved_from() -> String:
	if tab != "bindings" or picked.size() < 3 or str(picked[0]).is_empty():
		return ""
	var context: String = InputBindings.CONTEXTS[context_picker.selected]
	if str(picked[2]) != command_text() or command_text().strip_edges().is_empty() or str(picked[1]) != context:
		return ""
	if InputBindings.key_of(context + ":" + str(picked[0])) == binding_key():
		return ""
	return str(picked[0]) if context == InputBindings.PLAY else context + ":" + str(picked[0])

func remove_entry() -> void:
	if tab == "vars" and picked_key.begins_with("list|") and own(picked_from):
		var from_list: InputProfile = engine.core if picked_from == "core" else engine.character
		engine.drop(from_list, picked_key)
		engine.changed.emit("bindings", from_list)
		refresh()
		new_entry()
		return
	if raw_line and own(picked_from):
		var from: InputProfile = engine.core if picked_from == "core" else engine.character
		engine.drop(from, picked_key)
		engine.changed.emit(InputProfile.kind_of_key(picked_key), from)
		refresh()
		new_entry()
		return
	if engine == null or input_field.text.strip_edges().is_empty():
		return
	engine.run(entry_line(true))
	refresh()
	new_entry()

func reset_entry() -> void:
	var key: String = binding_key()
	if engine == null or key.is_empty():
		return
	engine.reset_binding(key)
	refresh()
	note.text = engine.reset_words(key, shown_source)

func switch_entry() -> void:
	var row: Array = picked_row()
	if engine == null or row.size() < 5 or not row[4] is Dictionary or str(row[4].get("label", "")).is_empty():
		return
	switch_rule(row[4], not bool(row[4].get("on", true)))

func open_file() -> void:
	if engine == null:
		return
	var origin: String = picked_from
	if origin.is_empty() or origin == RuleRows.SESSION:
		origin = layer_filter if layer_filter not in [RuleRows.ALL, RuleRows.CHARACTER] else target_layer().name
	for layer: InputProfile in RuleRows.files(engine):
		if layer.name == origin or (layer_filter == RuleRows.CHARACTER and picked_from.is_empty() and layer == engine.character):
			file_asked.emit(engine.tree.origin_path(layer, picked_key))
			return
	file_asked.emit(engine.tree.own_path(target_layer()))

func start_capture() -> void:
	capturing = true
	capturing_combo = false
	_combo_first = ""
	press_button.text = "Press a key…"
	combo_button.text = "Combo…"
	save_button.text = "Save"
	note.text = "The next key or mouse button is taken as the input (click Save when ready)."

func start_combo_capture() -> void:
	capturing = true
	capturing_combo = true
	_combo_first = ""
	combo_button.text = "1st key…"
	press_button.text = "Press…"
	save_button.text = "Save"
	note.text = "Press the first key of the combo (Esc cancels)."

func start_slot_capture() -> void:
	capturing = true
	capturing_combo = false
	_combo_first = ""
	slots_page.key_button.text = SlotsPage.KEY_WAIT_WORDS

func _input(event: InputEvent) -> void:
	if not capturing or not is_visible_in_tree():
		capturing = capturing and is_visible_in_tree()
		return
	if tab == "slots" and is_capture_left(event):
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
		end_capture()
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		var key: InputEventKey = event
		if key.keycode == KEY_ESCAPE and capturing_combo:
			end_capture()
			note.text = "Combo capture cancelled."
			return
		if is_modifier_key(key):
			return
		var written: String = KeysDialog.key_input(key)
		if written.is_empty():
			note.text = "That key has no name a binding can use (%s); press another." % KeysDialog.key_label(key)
			return
		if capturing_combo:
			if key.ctrl_pressed or key.alt_pressed or key.shift_pressed or key.meta_pressed or InputBindings.Chord.on_keypad(key.physical_keycode):
				note.text = "Combos use two plain non-keypad keys (no Ctrl/Alt/Shift)."
				return
			if _combo_first.is_empty():
				_combo_first = written
				combo_button.text = "%s + …" % _combo_first
				note.text = "First key %s recorded. Now press the second key…" % _combo_first
				return
			if written == _combo_first:
				note.text = "Press a different second key than %s (Esc cancels)." % _combo_first
				return
			var combo_written: String = "%s+%s" % [_combo_first, written]
			end_capture()
			captured(combo_written)
			return
		end_capture()
		captured(written)
	elif event is InputEventMouseButton and event.is_pressed() and not capturing_combo:
		get_viewport().set_input_as_handled()
		var written: String = InputBindings.of_mouse(event)
		if written.is_empty():
			note.text = "That mouse button has no name a binding can use; press another."
			return
		end_capture()
		captured(written)

static func is_modifier_key(key: InputEventKey) -> bool:
	return key.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META] or key.physical_keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

static func is_capture_left(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	var key := event as InputEventKey
	return key != null and key.pressed and key.keycode == KEY_ESCAPE

func captured(written: String) -> void:
	if tab == "slots":
		slots_page.take_key(written)
	else:
		take(written)

func end_capture() -> void:
	capturing = false
	capturing_combo = false
	_combo_first = ""
	press_button.text = "Press…"
	combo_button.text = "Combo…"
	slots_page.key_button.text = SlotsPage.KEY_WORDS

static func key_input(key: InputEventKey) -> String:
	var code: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	if InputBindings.Chord.on_keypad(key.physical_keycode):
		code = key.physical_keycode
	if code == KEY_NONE:
		return ""
	var named: String = InputBindings.key_name(code)
	if InputBindings.Chord.on_keypad(code):
		named = named.replace("Kp ", "Keypad ")
	if named.is_empty():
		return ""
	var mods: PackedStringArray = []
	if key.ctrl_pressed: mods.append("Ctrl")
	if key.alt_pressed: mods.append("Alt")
	if key.shift_pressed: mods.append("Shift")
	if key.meta_pressed: mods.append("Meta")
	mods.append(named)
	var made: InputBindings.Spec = InputBindings.parse("+".join(mods))
	return made.text if made != null else ""

static func key_label(key: InputEventKey) -> String:
	return "label %s, keycode %d, place %d" % [InputBindings.key_name(key.key_label), key.keycode, key.physical_keycode]

func take(written: String) -> void:
	var final_written: String = _with_physical(written, physical_box.button_pressed)
	input_field.text = final_written
	sync_physical_box()
	mark_dirty()
	var owner: String = owner_of(final_written)
	var command: String = command_text().strip_edges()
	update_buttons()
	show_conflict()
	check_syntax()
	if not owner.is_empty():
		save_button.text = MOVE_WORDS
		move_onto = "bind|" + binding_key()
		note.text = "%s is taken: %s. Review Core/Character and click \"%s\" to take it%s." % [final_written, owner, MOVE_WORDS,
			"" if not command.is_empty() else " (type the command first)"]
		if is_inside_tree():
			command_field.grab_focus()
		return
	var covered: String = built_in_under("bind|" + binding_key())
	if command.is_empty():
		note.text = "%s is built-in (%s): type the command, then Save." % [final_written, covered] if not covered.is_empty() \
			else "%s is free: type the command, then Save." % final_written
		if is_inside_tree():
			command_field.grab_focus()
	else:
		note.text = "%s filled%s: review Core/Character and click Save." % [final_written,
			" (overrides built-in: %s)" % covered if not covered.is_empty() else ""]

static func _supports_physical(text: String) -> bool:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return true
	for prefix: String in ["press:", "release:", "hold:"]:
		if trimmed.begins_with(prefix):
			trimmed = trimmed.trim_prefix(prefix).strip_edges()
			break
	if trimmed.contains(" on ") or trimmed.begins_with("Mouse ") or trimmed.begins_with("Wheel ") or trimmed.begins_with("Double "):
		return false
	if trimmed in ["Left", "Right", "Middle"]:
		return false
	var spec: InputBindings.Spec = InputBindings.parse(trimmed)
	if spec != null and (InputBindings.is_combo(spec) or spec.button > 0):
		return false
	return true

static func _has_physical(text: String) -> bool:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return false
	for prefix: String in ["press:", "release:", "hold:"]:
		if trimmed.begins_with(prefix):
			trimmed = trimmed.trim_prefix(prefix).strip_edges()
			break
	var parts: PackedStringArray = trimmed.split("+")
	return parts[parts.size() - 1].strip_edges().to_lower().begins_with("physical ")

static func _with_physical(text: String, on: bool) -> String:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty() or not _supports_physical(trimmed):
		return trimmed
	var mode_prefix: String = ""
	for prefix: String in ["press:", "release:", "hold:"]:
		if trimmed.begins_with(prefix):
			mode_prefix = prefix
			trimmed = trimmed.trim_prefix(prefix).strip_edges()
			break
	var parts: PackedStringArray = trimmed.split("+")
	var last_idx: int = parts.size() - 1
	var last: String = parts[last_idx].strip_edges()
	var is_phys: bool = last.to_lower().begins_with("physical ")
	if on:
		if not is_phys:
			parts[last_idx] = "Physical " + last
	elif is_phys:
		parts[last_idx] = last.substr(9).strip_edges()
	return mode_prefix + "+".join(parts)

func set_line_filter(which: String) -> void:
	line_filter = which if which in LINE_FILTERS else "all"
	refresh()

func mark_dirty() -> void:
	if _filling_form:
		return
	_dirty = true

func clear_dirty() -> void:
	_dirty = false
	_pending_switch = Callable()
	dirty_bar.visible = false

func is_dirty() -> bool:
	return _dirty

func request_pick(index: int) -> void:
	if not _dirty:
		pick(index)
		return
	if index == _picked_index:
		return
	var target_row: Array = shown[index] if index >= 0 and index < shown.size() else []
	var target_key: String = str(target_row[RuleRows.INFO]["key"]) if target_row.size() > RuleRows.INFO else ""
	var target_origin: String = str(target_row[3]) if target_row.size() > 3 else ""
	var target_name: String = str(target_row[0]) if not target_row.is_empty() else ""
	_pending_switch = func() -> void:
		var found: int = -1
		if not target_key.is_empty():
			found = shown.find_custom(func(r: Array) -> bool: return str(r[RuleRows.INFO]["key"]) == target_key and str(r[3]) == target_origin)
		if found < 0 and not target_name.is_empty():
			found = shown.find_custom(func(r: Array) -> bool: return str(r[0]) == target_name and str(r[3]) == target_origin)
		if found >= 0:
			pick(found)
		elif index >= 0 and index < shown.size():
			pick(index)
	dirty_bar.visible = true
	_reverting_pick = true
	if _picked_index >= 0 and _picked_index < shown.size():
		select_index(_picked_index)
	else:
		list.deselect_all()
	_reverting_pick = false

func request_tab(index: int) -> void:
	if index < 0 or index >= TABS.size():
		return
	if not _dirty:
		_programmatic_switch = true
		tabs.current_tab = index
		_programmatic_switch = false
		return
	_pending_switch = func() -> void:
		_programmatic_switch = true
		tabs.current_tab = index
		_programmatic_switch = false
	dirty_bar.visible = true

func discard_and_continue() -> void:
	var next: Callable = _pending_switch
	clear_dirty()
	if next.is_valid():
		next.call()

func save_and_continue() -> void:
	var next: Callable = _pending_switch
	if save_entry() and next.is_valid():
		next.call()

func sync_physical_box() -> void:
	var was: bool = _filling_form
	_filling_form = true
	var text: String = input_field.text.strip_edges()
	var can_phys: bool = _supports_physical(text)
	physical_box.disabled = not can_phys
	physical_box.set_pressed_no_signal(can_phys and _has_physical(text))
	_filling_form = was

func on_physical_toggled(on: bool) -> void:
	if _filling_form:
		return
	var text: String = input_field.text.strip_edges()
	if not _supports_physical(text):
		sync_physical_box()
		return
	var updated: String = _with_physical(text, on)
	if updated == text:
		return
	input_field.text = updated
	update_buttons()
	show_conflict()
	check_syntax()
	mark_dirty()

func apply_mouse_builder() -> void:
	if mouse_btn_picker.selected <= 0:
		return
	var btn: String = MOUSE_BUTTON_WORDS[mouse_btn_picker.selected]
	var tgt: String = "" if mouse_target_picker.selected <= 0 else MOUSE_TARGET_WORDS[mouse_target_picker.selected]
	var composed: String = ("%s %s" % [btn, tgt]).strip_edges() if not tgt.is_empty() else ("Mouse " + btn if btn in ["Left", "Right"] else btn)
	take(composed)

func open_binding_for(key_input: String, context: String = InputBindings.PLAY) -> void:
	show_tab("bindings")
	filter.text = ""
	layer_filter = RuleRows.ALL
	refresh()
	var wanted_key: String = InputBindings.key_of(context + ":" + key_input)
	for idx: int in range(shown.size()):
		if str(shown[idx][RuleRows.INFO]["key"]) == "bind|" + wanted_key:
			pick(idx)
			return
	for idx: int in range(shown.size()):
		if str(shown[idx][0]).to_lower() == key_input.to_lower() and str(shown[idx][1]) == context:
			pick(idx)
			return
	new_entry()
	var ctx_idx: int = InputBindings.CONTEXTS.find(context)
	if ctx_idx >= 0:
		context_picker.select(ctx_idx)
	input_field.text = key_input
	sync_physical_box()
	update_buttons()
	show_conflict()
	check_syntax()

func open_files_popup() -> void:
	files_popup.open_for(engine, files_button, shown_source)

func update_action_buttons() -> void:
	var lbl: String = action_label_field.text.strip_edges()
	action_slot_button.disabled = lbl.is_empty() or not CommandEngine.valid_name(lbl)

func update_action_sample() -> void:
	var res: Dictionary = RuleHelpers.test_action_pattern(input_field.text, action_sample_field.text, engine.fates if engine != null else null)
	var err: String = str(res["error"])
	if not err.is_empty() and not input_field.text.strip_edges().is_empty():
		action_sample_result.text = "Pattern error: %s" % err
		HudStyle.tint(action_sample_result, &"warning")
		return
	if action_sample_field.text.strip_edges().is_empty():
		action_sample_result.text = ""
		return
	if bool(res["matched"]):
		var caps: String = RuleHelpers.format_captures(res["captures"] as Dictionary)
		action_sample_result.text = "Matches" + (" · %s" % caps if not caps.is_empty() else "")
		HudStyle.tint(action_sample_result, &"good")
	else:
		action_sample_result.text = "Does not match sample line."
		HudStyle.tint(action_sample_result, &"text_dim")

func assign_action_switch_to_slot() -> void:
	var lbl: String = action_label_field.text.strip_edges()
	if lbl.is_empty():
		return
	var free_slot: int = _first_free_slot_number()
	show_slot(free_slot)
	var switch_cmd: String = "#action !%s" % lbl
	var idx: int = slots_page.hold_names.find(SlotsPage.SWITCH_PREFIX + switch_cmd)
	if idx >= 0:
		slots_page.holds.select(idx)
		slots_page.holds.item_selected.emit(idx)
	else:
		slots_page.customize_as_command()
		slots_page.label_field.text = lbl
		slots_page.command_field.text = switch_cmd

func update_alias_usage() -> void:
	var alias_name: String = input_field.text.strip_edges()
	var uses: PackedStringArray = RuleHelpers.alias_usages(alias_name, engine, slots_page.rows)
	alias_usage_label.text = "Used by: %s" % ", ".join(uses) if not uses.is_empty() else "Not assigned to any slot or key yet."
	alias_slot_button.disabled = alias_name.is_empty()
	alias_bind_button.disabled = alias_name.is_empty()

func update_alias_preview() -> void:
	if engine == null or command_field.text.strip_edges().is_empty():
		alias_preview_label.text = ""
		return
	var steps: PackedStringArray = RuleHelpers.preview_alias(engine, command_field.text, alias_args_field.text)
	alias_preview_label.text = "Sends: " + " ; ".join(steps) if not steps.is_empty() else ""

func assign_alias_to_slot() -> void:
	var alias_name: String = input_field.text.strip_edges()
	if alias_name.is_empty():
		return
	var free_slot: int = _first_free_slot_number()
	show_slot(free_slot)
	var idx: int = slots_page.hold_names.find(SlotsPage.ALIAS_PREFIX + alias_name)
	if idx >= 0:
		slots_page.holds.select(idx)
		slots_page.holds.item_selected.emit(idx)

func bind_alias_to_key() -> void:
	var alias_name: String = input_field.text.strip_edges()
	if alias_name.is_empty():
		return
	show_tab("bindings")
	new_entry()
	command_field.text = alias_name
	check_syntax()
	note.text = "Pick a key for alias '%s' (Press… or type it), then click Save." % alias_name

func _first_free_slot_number() -> int:
	for row: ActionButtons in slots_page.rows:
		if row == null:
			continue
		var free_place: int = row.first_free()
		if free_place >= 0:
			return row.first_slot + free_place
	return 1

func set_builtin_vars_open(on: bool) -> void:
	builtin_vars_open = on
	builtin_vars_toggle.text = ("▾ " if on else "▸ ") + "Built-in & Live Variables"
	builtin_vars_panel.visible = tab == "vars" and on
	if on:
		fill_builtin_vars()

func fill_builtin_vars() -> void:
	for child: Node in builtin_vars_panel.get_children():
		builtin_vars_panel.remove_child(child)
		child.queue_free()
	for row: Array in RuleHelpers.builtin_var_rows(engine):
		var line := HudStyle.text("$%s = %s  ·  %s" % [str(row[0]), str(row[1]), str(row[2])], HudStyle.TINY_SIZE, &"text_dim")
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		builtin_vars_panel.add_child(line)

func duplicate_entry() -> void:
	if picked_row().is_empty() or raw_line:
		return
	list.deselect_all()
	forget_pick()
	detail_title.text = "Duplicate %s" % KIND_WORDS[tab]
	save_button.text = "Save"
	note.text = "Change the name or input, then click Save to add a copy."
	mark_dirty()
	update_buttons()
	show_state()
	show_conflict()
	check_syntax()
	if is_inside_tree():
		input_field.grab_focus()

func move_layer_entry() -> void:
	if engine == null or not own(picked_from) or picked_key.is_empty() or layer_picker.is_item_disabled(1):
		return
	if tab == "vars" and not raw_line and var_kind_picker.selected == 0 and session_only_box.button_pressed:
		return
	check_syntax()
	if not problems.is_empty():
		note.text = "Not moved: " + " · ".join(problems)
		return
	var from_index: int = layer_picker.selected
	var from_name: String = picked_from
	var from_layer: InputProfile = engine.core if from_name == "core" else engine.character
	var old_key: String = picked_key
	var to_index: int = 1 if from_name == "core" else 0
	var to_layer: InputProfile = engine.core if to_index == 0 else engine.character
	if to_layer.has_line(old_key) and to_layer.line_of(old_key) != from_layer.line_of(old_key):
		refuse_name(to_layer, old_key)
		return
	layer_picker.select(to_index)
	picked_from = ""
	picked_key = ""
	if tab == "bindings" and from_layer == engine.character:
		move_onto = old_key
	var ok: bool = save_entry()
	if not ok:
		layer_picker.select(from_index)
		picked_from = from_name
		picked_key = old_key
		move_onto = ""
		update_buttons()
		show_state()
		return
	if to_layer != from_layer and from_layer.has_line(old_key):
		engine.drop(from_layer, old_key)
		engine.changed.emit(InputProfile.kind_of_key(old_key), from_layer)
		refresh()
		var moved_idx: int = shown.find_custom(func(row: Array) -> bool: return str(row[RuleRows.INFO]["key"]) == old_key and str(row[3]) == to_layer.name)
		if moved_idx >= 0:
			pick(moved_idx)
		note.text = "Moved to %s." % shown_source(to_layer.name)

func show_state() -> void:
	if tab == "vars" and not raw_line and var_kind_picker.selected == 0 and session_only_box.button_pressed:
		state_label.text = "Session only: sets the variable for this session without saving to disk."
		return
	var row: Array = picked_row()
	var where: String = "the Core profile" if layer_picker.selected == 0 else "the Character profile (%s)" % layer_picker.get_item_text(layer_picker.selected)
	if row.is_empty():
		state_label.text = "New entry: Save adds it to %s." % where
		return
	var origin: String = str(row[3])
	var named: String = str(row[0])
	if own(origin):
		var over: String = ""
		var covered: String = built_in_under(str(row[RuleRows.INFO]["key"])) if tab == "bindings" else ""
		if not covered.is_empty():
			over = ", over built-in: %s" % covered
		elif tab == "bindings" and bindings != null:
			for entry: Dictionary in bindings.taken():
				if str(entry["input"]) == named and str(entry["by"]) == str(row[2]):
					over = ", over the inherited %s" % str(entry["from"])
		var wins: String = str(row[RuleRows.INFO]["over"])
		state_label.text = "Editing %s: yours, in %s%s.%s" % [named, shown_profile(origin), over,
			" %s's line for it wins." % shown_source(wins) if not wins.is_empty() else ""]
		if origin == "character:" + engine.character.character and layer_picker.selected == 0:
			state_label.text += " Saved to Core, %s's own line still wins." % shown_source(origin)
	elif origin == "this session":
		state_label.text = "Editing %s: made this session; Save keeps it in %s." % [named, where]
	else:
		var source: String = shown_source(origin) if origin == "system" else "inherited from %s" % shown_source(origin)
		state_label.text = "Editing %s: %s; Save makes your own copy in %s, over it." % [named, source, where]

func show_conflict() -> void:
	var written: String = input_field.text.strip_edges()
	var owner: String = owner_of(written) if not written.is_empty() else ""
	conflict_label.text = "%s is taken: %s." % [written, owner] if not owner.is_empty() else ""
	conflict_label.visible = not owner.is_empty()

func owner_of(written: String) -> String:
	if tab != "bindings" or engine == null:
		return ""
	var context: String = InputBindings.CONTEXTS[context_picker.selected]
	var key: String = InputBindings.key_of(context + ":" + written)
	var wanted: String = command_text().strip_edges()
	var mine: String = str(picked[2]) if picked.size() >= 3 else ""
	var bound: Array = engine.effective_bindings().get(key, ["", ""])
	var command: String = str(bound[0])
	if not command.is_empty() and str(bound[1]) != "system" and command != wanted and command != mine:
		return command + " (" + shown_source(str(bound[1])) + ")"
	return ""
