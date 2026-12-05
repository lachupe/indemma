class_name KeysDialog
extends PanelContainer

# Settings › Keys and aliases (TODO 9.7; FEAT.367 lays it out on the one bindings list of the client language,
# docs/tasks/client-language/spec.md): one window over the rules files, a tab for each kind of rule (Bindings, Aliases,
# Variables, Actions, Gags, Buttons), each a table of what is in effect with where it comes from, and an editor for one
# entry at a time. Also the Locked fallback's window (CONTEXT.md): the menu's entry and Ctrl+Shift+Esc always open it.
#
# Bindings: grouped by context (play, typing, in a window, everywhere), each row the input ("F5", "Left on mob"), the
# command it runs and its source, the layer it comes from (shipped, preset NAME, include:NAME, Core, Character). The
# list is the engine's (CommandEngine.effective_bindings()), the store the resolver lays (one list, one store). A row is
# edited in the fields under the table and saved, unbound (an empty binding over what is under it), its key caught
# with Press…, or reset to shipped (the Core's and the Character's own entry for it taken away). Under the table the
# fixed inputs and the mouse's help (KeysFoot), read only; the old "Mouse and more" tab (FIX.469) is that foot now.
# Under the Bindings list, what a profile's binding took from a layer under it (InputBindings.taken()).
#
# An entry is saved into the Core profile or the Character profile (when a character is played): as the Client
# command it is (#bind, #alias, #var, #action, #gag, #button), through the engine, so that typing it and editing it
# here are one thing. Press… takes the next key or mouse press, whatever it is, as the input (FIX.658: never dropped
# without a word; a taken key names its owner and Save turns into "Move it here"). Ctrl+Shift+Esc is refused.
#
# The footer: "Reset all keys to shipped" (the Locked fallback's, in danger, at the left) and the rules files: their
# folder, Import, Export, Reload (FEAT.386, the user 2026-11-28: the Rules group lives here, not in Data and logs).

## The HUD's table (the shop's, the skills'): columns, titles, small type.
const _TradeWindow = preload("res://src/runtime/hud/trade_window.gd")

## What the footer asks of the game: "folder" (the rules files' folder), "import", "export", "reload", "reset".
signal asked(what: String)

## The tabs, in order, and their words.
const TABS: Array[String] = ["bindings", "aliases", "vars", "actions", "gags", "buttons"]
const TAB_WORDS: Array[String] = ["Bindings", "Aliases", "Variables", "Actions", "Gags", "Buttons"]
## The table's column titles on each tab.
const COLUMNS: Dictionary[String, Array] = {
	"bindings": ["Input", "Command", "Source"], "aliases": ["Alias", "Commands", "Source"],
	"vars": ["Variable", "Value", "Source"], "actions": ["Pattern", "Commands", "Source"],
	"gags": ["Pattern", "Kept out this session", "Source"], "buttons": ["Button", "Command", "Source"],
}
## How the table's width is shared on each tab: [first, second, source].
const RATIOS: Dictionary[String, Array] = {"bindings": [2, 4, 1], "aliases": [2, 5, 1], "vars": [2, 4, 1], "actions": [4, 3, 1],
	"gags": [5, 2, 1], "buttons": [2, 4, 1]}
## The bindings' contexts in the order they are listed, with their heads.
const CONTEXT_HEADS: Dictionary[String, String] = {
	InputBindings.PLAY: "Play", InputBindings.TEXT: "While typing in a field", InputBindings.DIALOG: "In a window",
	InputBindings.GLOBAL: "Everywhere (before text fields)",
}
## The head the play context's combos stand under (W+E), apart from the single keys.
const COMBOS: String = "combos"
## The New action's words on each tab.
const NEW_WORDS: Dictionary[String, String] = {"bindings": "New binding", "aliases": "New alias", "vars": "New variable",
	"actions": "New action", "gags": "New gag", "buttons": "New button"}
## What the note says after New, on each tab.
const NEW_NOTES: Dictionary[String, String] = {
	"bindings": "New binding: type a key or click Press…, then the command; Save keeps it.",
	"aliases": "New alias: its name, then the commands ($0, $1 … for what follows it); Save keeps it.",
	"vars": "New variable: its name, then its value; Save keeps it.",
	"actions": "New action: [>label] the pattern ($1 one word, &1 any text, ^ the line's start), then the commands; Save keeps it.",
	"gags": "New gag: [>label] the pattern; lines that match stay out of the Log (the Transcript keeps them).",
	"buttons": "New button: a short label, the command, an icon if you like; Save puts it on the row.",
}
## The first field's hint on each tab.
const INPUT_HINTS: Dictionary[String, String] = {"bindings": "Key or click (or Press…)", "aliases": "Alias name",
	"vars": "Variable name", "actions": "[>label] pattern", "gags": "[>label] pattern", "buttons": "Button label"}

var engine: CommandEngine = null
var bindings: InputBindings = null
## The entry picked from the list, as it was: [input, context, command]; a binding whose key is changed in the field
## and whose command is kept moves: the old key is unbound (8.11: the slots' keys are rebound here).
var picked: Array = []
## The rows of the tab as shown, in order (entries()); the table's items carry their index.
var shown: Array[Array] = []

var title := HudStyle.text("Keys and aliases", HudStyle.WINDOW_SIZE, &"title")
var tabs := TabBar.new()
var filter := LineEdit.new()
var list: Tree = _TradeWindow.table(3)
var input_field := LineEdit.new()
var press_button := Button.new()
var context_picker := OptionButton.new()
var command_field := LineEdit.new()
var layer_picker := OptionButton.new()
var new_button := Button.new()
## A button's icon (Buttons tab only): "No icon", then AliasButtons.ICONS in order.
var icon_picker := OptionButton.new()
var save_button := Button.new()
var remove_button := Button.new()
## Bindings: the picked row back to what the shipped files say. Actions and gags: a labelled one on or off.
var reset_button := Button.new()
var switch_button := Button.new()
var note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var close_button := Button.new()
## Under the Bindings list: the profile layers that bind over the defaults; "" hides it.
var layers_note := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The fixed inputs and the mouse's help, under the Bindings table.
var foot := KeysFoot.new()
var tab: String = "bindings"
## Set by embed(): Close (and Escape) closes the Settings window it stands in rather than itself.
var on_close: Callable
var _head: HBoxContainer
## Waiting for a press to take as the input.
var capturing: bool = false
## The editor's row of fields, and the row its pickers move to with less room than HudStyle.NARROW_WIDTH (FIX.739):
## [context] [icon] [layer] above [input] [Press…] [command].
var editor_line := HBoxContainer.new()
var picker_line := HBoxContainer.new()
var narrowed: bool = false
## What the editor holds (FEAT.432, the dialogs review: Core versus Character and inherited or overridden state shown
## while editing): the entry, the profile it is in or goes to, what it is over.
var state_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## Under the input: the binding that holds the input already, in the warning colour; hidden when none does.
var conflict_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")

func _init() -> void:
	name = "KeysDialog"
	visible = false
	# A Workspace window (guide 8.2) that folds its editor's pickers onto a row of their own where narrow (fit_room()),
	# so beside the room panel it may narrow below the class's least; its height by its content; the rules list shows
	# six rows at least (guide 8.3) and takes what the window has beyond.
	WindowPlace.fit(self, &"workspace", true)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "Close"
	_head = HudStyle.window_head(title, close, [], close_button)
	column.add_child(_head)
	for words: String in TAB_WORDS:
		tabs.add_tab(words)
	tabs.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.tab_changed.connect(func(index: int) -> void:
		tab = TABS[index]
		end_capture()
		picked = []
		refresh())
	column.add_child(tabs)
	filter.placeholder_text = "Search"
	filter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	filter.text_changed.connect(func(_t: String) -> void: refresh())
	column.add_child(filter)
	list.name = "Rules"
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.y = HudStyle.LIST_ROW * WindowPlace.LEAST_ROWS
	for at: int in range(3):
		list.set_column_clip_content(at, true)
	list.item_selected.connect(func() -> void:
		var item: TreeItem = list.get_selected()
		if item != null and item.get_metadata(0) != null:
			pick(int(item.get_metadata(0))))
	column.add_child(list)
	layers_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(layers_note)
	column.add_child(editor_rows())
	column.add_child(foot)
	column.add_child(footer())

## The fields and the actions under the table: [context] [input] [Press…] [command] [icon] [layer], then New, Save,
## Unbind or Remove, Reset to shipped or Switch off, and the note.
func editor_rows() -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	state_label.name = "EditorState"
	state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(state_label)
	picker_line.add_theme_constant_override("separation", HudStyle.GAP)
	picker_line.visible = false
	rows.add_child(picker_line)
	var row := editor_line
	row.add_theme_constant_override("separation", HudStyle.GAP)
	rows.add_child(row)
	for context: String in InputBindings.CONTEXTS:
		context_picker.add_item(context)
	context_picker.select(InputBindings.CONTEXTS.find(InputBindings.PLAY))
	row.add_child(context_picker)
	input_field.custom_minimum_size.x = 170.0
	row.add_child(input_field)
	press_button.text = "Press…"
	press_button.pressed.connect(start_capture)
	row.add_child(press_button)
	command_field.placeholder_text = "Command (empty: unbound)"
	command_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_field.text_submitted.connect(func(_t: String) -> void: save_entry())
	row.add_child(command_field)
	icon_picker.add_item("No icon")
	for entry: Array in AliasButtons.ICONS:
		var picture: Texture2D = AliasButtons.icon_texture(str(entry[0]))
		if picture != null:
			icon_picker.add_icon_item(picture, str(entry[1]))
		else:
			icon_picker.add_item(str(entry[1]))
	icon_picker.add_theme_constant_override("icon_max_width", 16)
	row.add_child(icon_picker)
	layer_picker.add_item("Core")
	layer_picker.add_item("Character")
	row.add_child(layer_picker)
	conflict_label.name = "Conflict"
	conflict_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conflict_label.visible = false
	rows.add_child(conflict_label)
	input_field.text_changed.connect(func(_t: String) -> void: show_conflict())
	command_field.text_changed.connect(func(_t: String) -> void: show_conflict())
	context_picker.item_selected.connect(func(_i: int) -> void: show_conflict())
	layer_picker.item_selected.connect(func(_i: int) -> void: show_state())
	var edit := HBoxContainer.new()
	edit.add_theme_constant_override("separation", HudStyle.GAP)
	rows.add_child(edit)
	for pair: Array in [[new_button, "New binding", new_entry], [save_button, "Save", save_entry], [remove_button, "Unbind", remove_entry],
			[reset_button, "Reset to shipped", reset_entry], [switch_button, "Switch off", switch_entry]]:
		# Save is the editor's agreeable choice: the default mark (ADR 0227, amended by the user 2026-12-03).
		HudStyle.window_button(pair[0], pair[1], &"primary" if pair[0] == save_button else &"", pair[2])
		edit.add_child(pair[0])
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	edit.add_child(note)
	for control: Control in [press_button, context_picker, icon_picker, layer_picker]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(control)
	for control: Control in [input_field, command_field]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	return rows

## [Reset all keys to shipped] apart at the left in danger; the rules files' actions right-aligned as plain
## secondaries after their name; Close is the head's "×" (FEAT.239).
func footer() -> HBoxContainer:
	var files: Array[Button] = []
	var reset: Array[Button] = []
	for entry: Array in [["Open the folder", "folder"], ["Import", "import"], ["Export", "export"], ["Reload", "reload"],
			["Reset all keys to shipped", "reset"]]:
		var what: String = entry[1]
		var button: Button = HudStyle.window_button(null, entry[0], &"danger" if what == "reset" else &"", func() -> void:
			asked.emit(what)
			refresh())
		button.name = "Rules" + what.capitalize()
		(reset if what == "reset" else files).append(button)
	var made: HBoxContainer = HudStyle.window_foot(files, reset)
	var words: Label = HudStyle.text("Rules files:", HudStyle.SMALL_SIZE, &"text_dim")
	made.add_child(words)
	made.move_child(words, made.get_node("Gap").get_index() + 1)
	return made

## Fits the window's editor to the room beside the room panel (FIX.739, WindowPlace.place(), which gives the width by
## the Workspace class): with less room than HudStyle.NARROW_WIDTH the editor's pickers on a row of their own above the
## input and the command, the input field narrower. Not as the Settings window's tab. (It was 760 of its own: beside the
## minimap at 1280x800 the row fits, but the folded window grew past the room; 2026-12-03.)
func fit_room(room: Vector2) -> void:
	if on_close.is_valid():
		return
	var narrow_now: bool = room.x < HudStyle.NARROW_WIDTH
	if narrow_now == narrowed:
		return
	narrowed = narrow_now
	for picker: Control in [context_picker, icon_picker, layer_picker]:
		picker.get_parent().remove_child(picker)
		(picker_line if narrowed else editor_line).add_child(picker)
	if not narrowed:
		editor_line.move_child(context_picker, 0)
	picker_line.visible = narrowed
	input_field.custom_minimum_size.x = 120.0 if narrowed else 170.0

func open() -> void:
	capturing = false
	layer_picker.set_item_disabled(1, engine == null or engine.character.character.is_empty())
	layer_picker.set_item_text(1, "Character" if engine == null or engine.character.character.is_empty() else engine.character.character)
	refresh()
	visible = true

func close() -> void:
	capturing = false
	if on_close.is_valid():
		on_close.call()
		return
	visible = false

## Stands as the Settings window's Keys and aliases tab (SettingsWindow.add_page(), as GraphicsDialog does): no frame or
## head of its own; `closing` closes the window.
func embed(closing: Callable) -> void:
	on_close = closing
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_head.visible = false
	# The tab's width and height, not the window's: no sideways scroll in the Settings window.
	custom_minimum_size.x = 0.0
	remove_meta(WindowPlace.SIZE_CLASS)

## Every entry of the tab as shown, filtered by the search: [input, context, command, source, extra]; extra is a
## button's icon or an action's dictionary. Bindings come by context (CONTEXT_HEADS' order), then by input.
func entries() -> Array[Array]:
	var rows: Array[Array] = []
	if engine == null:
		return rows
	match tab:
		"aliases":
			var all: Dictionary = engine.effective_aliases()
			for alias: String in all:
				rows.append([alias, InputBindings.PLAY, all[alias][0], all[alias][1]])
		"vars":
			for variable: String in engine.vars:
				var origin: String = "this session"
				for layer: InputProfile in engine.layers():
					if layer.vars.has(variable):
						origin = layer.name
				rows.append([variable, "", engine.vars[variable], origin])
		"actions", "gags":
			# In the order they are tried, not sorted.
			var tried: Array[Array] = []
			for action: Dictionary in engine.effective_actions():
				if bool(action["gag"]) == (tab == "gags"):
					tried.append([written_action(action), "", str(action["commands"]) if tab == "actions" else hits_of(action),
						str(action["layer"]), action])
			return filtered(tried)
		"buttons":
			# In the row's order, not sorted.
			var placed: Array[Array] = []
			for button: Array in engine.effective_buttons():
				placed.append([button[0], "", button[1], button[2], button[3]])
			return filtered(placed)
		_:
			var all: Dictionary = engine.effective_bindings()
			for key: String in all:
				rows.append([key.substr(key.find("|") + 1), key.get_slice("|", 0), all[key][0], all[key][1]])
	rows = filtered(rows)
	var order: Array = CONTEXT_HEADS.keys()
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		var by: int = order.find(str(a[1])) - order.find(str(b[1]))
		return by < 0 if by != 0 else str(a[0]).naturalnocasecmp_to(str(b[0])) < 0)
	return rows

## An action or a gag as its first field shows it: `>label pattern`, or the pattern alone.
static func written_action(action: Dictionary) -> String:
	var label: String = str(action.get("label", ""))
	return (">%s %s" % [label, action["pattern"]]) if not label.is_empty() else str(action["pattern"])

## A gag's hits this session, as its row shows them.
func hits_of(action: Dictionary) -> String:
	var hits: int = int(engine.gag_hits.get(str(action["key"]), 0))
	return "%d this session" % hits if hits > 0 else ""

## The rows the search leaves.
func filtered(rows: Array[Array]) -> Array[Array]:
	var wanted: String = filter.text.strip_edges().to_lower()
	if wanted.is_empty():
		return rows
	return rows.filter(func(row: Array) -> bool:
		return wanted in " ".join(row.slice(0, 4).map(func(v: Variant) -> String: return str(v))).to_lower())

## A layer's name as the Source column says it: shipped, preset NAME, include:NAME, Core, Character.
static func source_words(origin: String) -> String:
	if origin == "default":
		return "shipped"
	if origin.begins_with("preset:"):
		return "preset " + origin.trim_prefix("preset:")
	if origin == "core":
		return "Core"
	if origin.begins_with("character:"):
		return "Character"
	return origin

## Whether a row comes from the player's own Core or Character profile (not shipped, a preset or an include file).
static func own(origin: String) -> bool:
	return origin == "core" or origin.begins_with("character:")

func refresh() -> void:
	var binding_tab: bool = tab == "bindings"
	var layers: PackedStringArray = []
	if bindings != null and binding_tab:
		for entry: Dictionary in bindings.taken():
			if not str(entry["layer"]).begins_with("preset") and str(entry["layer"]) != "default":
				layers.append("%s: %s, was %s (%s)" % [entry["input"], entry["by"], entry["from"], source_words(str(entry["layer"]))])
	layers_note.text = "Your bindings over the shipped ones: " + " · ".join(layers) if not layers.is_empty() else ""
	layers_note.visible = not layers.is_empty()
	foot.visible = binding_tab
	fill_table()
	input_field.placeholder_text = INPUT_HINTS[tab]
	context_picker.visible = binding_tab
	press_button.visible = binding_tab
	reset_button.visible = binding_tab
	switch_button.visible = tab in ["actions", "gags"]
	command_field.visible = tab != "gags"
	# With no command field (Gags) the pattern takes the row.
	input_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL if tab == "gags" else Control.SIZE_FILL
	command_field.placeholder_text = "Command (empty: unbound)" if binding_tab else ("Value" if tab == "vars" else "Commands")
	icon_picker.visible = tab == "buttons"
	remove_button.text = "Unbind" if binding_tab else "Remove"
	new_button.text = NEW_WORDS[tab]
	update_buttons()
	show_state()
	show_conflict()
	if engine != null and not engine.character.character.is_empty():
		note.text = "Character profile: %s (its entries win)." % engine.character.character
	else:
		note.text = "No character played: entries go to the Core profile."

## The table anew: the tab's columns, a head per context on Bindings, a row per entry.
func fill_table() -> void:
	list.clear()
	var titles: Array = COLUMNS[tab]
	for at: int in range(3):
		list.set_column_expand_ratio(at, int(RATIOS[tab][at]))
		list.set_column_title(at, str(titles[at]))
		list.set_column_title_alignment(at, HORIZONTAL_ALIGNMENT_LEFT)
	var top: TreeItem = list.create_item()
	shown = entries()
	if shown.is_empty():
		var none: TreeItem = head_item(top, "None yet: %s adds one." % NEW_WORDS[tab] if filter.text.strip_edges().is_empty() else "Nothing matches the search.")
		none.set_custom_color(0, HudStyle.ink(list, &"text_dim"))
	var heads: Dictionary[String, TreeItem] = {}
	var turned: Dictionary[String, String] = {}
	if tab == "bindings":
		turned = on_release_warnings()
	for index: int in range(shown.size()):
		var row: Array = shown[index]
		var parent: TreeItem = top
		if tab == "bindings":
			var context: String = str(row[1])
			# Combos stand under their own head, which first lists the keys they turn to on-release.
			if context == InputBindings.PLAY and InputBindings.is_combo(InputBindings.parse(str(row[0]))):
				context = COMBOS
			if not heads.has(context):
				heads[context] = head_item(top, CONTEXT_HEADS.get(context, context) if context != COMBOS else "Combos")
				if context == COMBOS and not turned.is_empty():
					warning_item(heads[context], "Run on release now, as a combo uses them: " + ", ".join(turned.keys()))
			parent = heads[context]
		var item: TreeItem = list.create_item(parent)
		item.set_metadata(0, index)
		item.set_text(0, str(row[0]))
		var command: String = str(row[2])
		var off: bool = row.size() > 4 and row[4] is Dictionary and not bool((row[4] as Dictionary).get("on", true))
		item.set_text(1, command if not command.is_empty() or tab != "bindings" else "(unbound)")
		item.set_text(2, source_words(str(row[3])) + (", off" if off else ""))
		item.set_tooltip_text(0, str(row[0]))
		item.set_tooltip_text(1, command)
		for at: int in range(3):
			var dim: bool = at == 2 or off or (command.is_empty() and tab == "bindings")
			item.set_custom_color(at, HudStyle.ink(list, &"text_dim" if dim else &"text"))
		if tab == "bindings" and str(row[1]) == InputBindings.PLAY and turned.has(str(row[0])):
			warning_item(item, turned[str(row[0])])

## The play keys a bound combo turns to on-release (InputBindings.on_release_keys(); the user, 2026-12-03: "warn in
## case of switch to on-release"): input -> "W now runs on release: W+E uses it".
func on_release_warnings() -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if bindings == null:
		return out
	for entry: Dictionary in bindings.on_release_keys():
		out[str(entry["input"])] = "%s now runs on release: %s uses it" % [entry["input"], entry["combo"]]
	return out

## A warning line under `parent`: not selectable, in the warning colour.
func warning_item(parent: TreeItem, words: String) -> TreeItem:
	var line: TreeItem = list.create_item(parent)
	line.set_text(0, words)
	line.set_tooltip_text(0, words)
	line.set_custom_color(0, HudStyle.ink(list, &"warning"))
	for at: int in range(3):
		line.set_selectable(at, false)
	return line

## A context's head row: not selectable, in the accent.
func head_item(top: TreeItem, words: String) -> TreeItem:
	var head: TreeItem = list.create_item(top)
	head.set_text(0, words)
	head.set_custom_color(0, HudStyle.ink(list, &"accent"))
	for at: int in range(3):
		head.set_selectable(at, false)
	return head

## What the action buttons may do for the row picked (or the fields' entry).
func update_buttons() -> void:
	var row: Array = picked_row()
	var origin: String = str(row[3]) if row.size() > 3 else ""
	var key: String = binding_key()
	reset_button.disabled = key.is_empty() or engine == null or not (engine.core.bindings.has(key) or engine.character.bindings.has(key))
	var label: String = str((row[4] as Dictionary).get("label", "")) if row.size() > 4 and row[4] is Dictionary else ""
	switch_button.disabled = label.is_empty()
	switch_button.text = "Switch on" if row.size() > 4 and row[4] is Dictionary and not bool(row[4].get("on", true)) else "Switch off"
	remove_button.disabled = tab != "bindings" and not row.is_empty() and not own(origin) and origin != "this session"

## The row picked from the table, [] for none.
func picked_row() -> Array:
	var item: TreeItem = list.get_selected()
	if item == null or item.get_metadata(0) == null or int(item.get_metadata(0)) >= shown.size():
		return []
	return shown[int(item.get_metadata(0))]

## The binding key ("play|F5") of the fields, "" off the Bindings tab or with no input.
func binding_key() -> String:
	if tab != "bindings" or input_field.text.strip_edges().is_empty():
		return ""
	return InputBindings.key_of(InputBindings.CONTEXTS[context_picker.selected] + ":" + input_field.text.strip_edges())

## The tab's New action: empty fields, nothing picked, the played character's profile (else the Core), the caret in
## the first field. Save then adds the entry.
func new_entry() -> void:
	list.deselect_all()
	picked = []
	end_capture()
	save_button.text = "Save"
	input_field.text = ""
	command_field.text = ""
	icon_picker.select(0)
	context_picker.select(InputBindings.CONTEXTS.find(InputBindings.PLAY))
	layer_picker.select(1 if not layer_picker.is_item_disabled(1) else 0)
	var where: String = layer_picker.get_item_text(layer_picker.selected)
	note.text = NEW_NOTES[tab] + " (%s profile)" % ("Core" if layer_picker.selected == 0 else where)
	update_buttons()
	show_state()
	show_conflict()
	if is_inside_tree():
		input_field.grab_focus()

## Row `index` of entries() into the fields (and selected in the table).
func pick(index: int) -> void:
	if index < 0 or index >= shown.size():
		return
	var row: Array = shown[index]
	select_index(index)
	input_field.text = str(row[0])
	if tab == "bindings":
		context_picker.select(maxi(InputBindings.CONTEXTS.find(str(row[1])), 0))
	command_field.text = str(row[2]) if tab != "gags" else ""
	layer_picker.select(1 if str(row[3]).begins_with("character") and not layer_picker.is_item_disabled(1) else 0)
	if tab == "buttons":
		icon_picker.select(icon_index(str(row[4]) if row.size() > 4 else ""))
	picked = [input_field.text, str(row[1]), command_field.text] if tab == "bindings" else []
	save_button.text = "Save"
	update_buttons()
	show_state()
	show_conflict()
	if not own(str(row[3])) and tab != "bindings" and str(row[3]) != "this session":
		note.text = "From %s: Save puts your own copy in the %s profile; it cannot be removed here." % [source_words(str(row[3])),
			layer_picker.get_item_text(layer_picker.selected)]

## The table's item for row `index` selected, without picking it again.
func select_index(index: int) -> void:
	var item: TreeItem = list.get_root()
	while item != null:
		if item.get_metadata(0) != null and int(item.get_metadata(0)) == index:
			if not item.is_selected(0):
				item.select(0)
			list.scroll_to_item(item, true)
			return
		item = item.get_next_in_tree()

## The Client command for the entry in the fields, as typed it would be.
func entry_line(removing: bool = false) -> String:
	var layer: String = "-char " if layer_picker.selected == 1 else ""
	var name: String = input_field.text.strip_edges()
	match tab:
		"aliases":
			return "#unalias %s%s" % [layer, name] if removing else "#alias %s%s={%s}" % [layer, name, command_field.text]
		"vars":
			var where: String = "-char " if layer_picker.selected == 1 else "-core "
			return "#unvar %s%s" % [where, name] if removing else "#var %s%s={%s}" % [where, name, command_field.text]
		"actions", "gags":
			var where: String = "-char " if layer_picker.selected == 1 else "-core "
			if removing:
				var head: Array = InputProfile.label_of(name)
				var word: String = str(head[0]["label"]) if not str(head[0]["label"]).is_empty() else str(head[1])
				return "#un%s %s%s" % ["gag" if tab == "gags" else "action", where, word]
			if tab == "gags":
				return "#gag %s%s" % [layer, name]
			return "#action %s%s={%s}" % [layer, name.replace("\\=", "=").replace("=", "\\="), command_field.text]
		"buttons":
			return "#unbutton %s%s" % [layer, name] if removing else "#button %s-icon %s %s={%s}" % [layer, picked_icon(), name, command_field.text]
	var context: String = InputBindings.CONTEXTS[context_picker.selected]
	var input: String = name if context == InputBindings.PLAY else context + ":" + name
	return "#unbind %s%s" % [layer, input] if removing else "#bind %s%s={%s}" % [layer, input, command_field.text]

## The icon picked for a button, as buttons.txt names it ("none" for No icon).
func picked_icon() -> String:
	return InputProfile.NO_ICON if icon_picker.selected <= 0 else str(AliasButtons.ICONS[icon_picker.selected - 1][0])

## The picker's index for an icon's name (0, No icon, for none or an unknown one).
func icon_index(icon: String) -> int:
	for at: int in range(AliasButtons.ICONS.size()):
		if str(AliasButtons.ICONS[at][0]) == icon:
			return at + 1
	return 0

func save_entry() -> void:
	if engine == null or input_field.text.strip_edges().is_empty():
		return
	var moving: String = moved_from()
	# Taken from a Character binding while saving to the Core: the Character's would still win; it goes (FIX.658).
	if tab == "bindings" and layer_picker.selected == 0 and not owner_of(input_field.text.strip_edges()).is_empty():
		var key: String = binding_key()
		if engine.character.bindings.has(key) and not str(engine.character.bindings[key]).is_empty():
			engine.run("#unbind -char %s" % InputBindings.shown_key(key))
	save_button.text = "Save"
	engine.run(entry_line())
	# A binding's key changed in the field, its command kept: the key moves (the slots, 8.11).
	if not moving.is_empty() and not engine.stopped():
		var layer: String = "-char " if layer_picker.selected == 1 else ""
		engine.run("#unbind %s%s" % [layer, moving])
	picked = []
	refresh()

## The input a save moves away from, as #unbind takes it: the picked binding's key was changed in the field and its
## command was not; "" otherwise.
func moved_from() -> String:
	if tab != "bindings" or picked.size() < 3 or str(picked[0]).is_empty():
		return ""
	var context: String = InputBindings.CONTEXTS[context_picker.selected]
	if str(picked[2]) != command_field.text or command_field.text.strip_edges().is_empty() or str(picked[1]) != context:
		return ""
	if InputBindings.key_of(context + ":" + str(picked[0])) == binding_key():
		return ""
	return str(picked[0]) if context == InputBindings.PLAY else context + ":" + str(picked[0])

## Unbind (Bindings: the input then does nothing, whatever is under it) or Remove (the entry of the profile picked).
func remove_entry() -> void:
	if engine == null or input_field.text.strip_edges().is_empty():
		return
	engine.run(entry_line(true))
	refresh()

## The binding in the fields back to what the shipped files (and include files) say: the Core's and the Character's
## own entry for that input taken away.
func reset_entry() -> void:
	var key: String = binding_key()
	if engine == null or key.is_empty():
		return
	engine.reset_binding(key)
	var now: String = engine.binding(key.get_slice("|", 0), key.substr(key.find("|") + 1))
	refresh()
	note.text = "%s is as shipped: %s." % [InputBindings.shown_key(key), now if not now.is_empty() else "nothing"]

## A labelled action or gag on or off where it stands (#action +label / -label).
func switch_entry() -> void:
	var row: Array = picked_row()
	if engine == null or row.size() < 5 or not row[4] is Dictionary or str(row[4].get("label", "")).is_empty():
		return
	engine.run("#action %s%s" % ["-" if bool(row[4].get("on", true)) else "+", row[4]["label"]])
	refresh()

func start_capture() -> void:
	capturing = true
	press_button.text = "Press a key…"
	save_button.text = "Save"
	note.text = "The next key or mouse button is taken as the input (Ctrl+Shift+Esc is the window's own)."

## While capturing, the next press is the input and nothing else: no game action, no text, no closing.
func _input(event: InputEvent) -> void:
	if not capturing or not is_visible_in_tree():
		capturing = capturing and is_visible_in_tree()
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		var key: InputEventKey = event
		if key.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META] or key.physical_keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
			return
		var written: String = KeysDialog.key_input(key)
		if written.is_empty():
			# Never dropped without a word (FIX.658): the capture waits on for a key that has a name.
			note.text = "That key has no name a binding can use (%s); press another." % KeysDialog.key_label(key)
			return
		if written == "Ctrl+Shift+Escape":
			note.text = "Ctrl+Shift+Esc is the Locked fallback's: it always opens this window. Press another key."
			return
		end_capture()
		take(written)
	elif event is InputEventMouseButton and event.is_pressed():
		get_viewport().set_input_as_handled()
		var written: String = InputBindings.of_mouse(event)
		if written.is_empty():
			note.text = "That mouse button has no name a binding can use; press another."
			return
		end_capture()
		take(written)

func end_capture() -> void:
	capturing = false
	press_button.text = "Press…"

## A key press as the input a binding takes ("Ctrl+F5", "Keypad 8"), "" for a key with no name. The keycode, else
## the key's place (physical_keycode: a layout or a window system that gives a key no keycode); the keypad by place.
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

## What the window system said of a key, for a note: its label, keycode and place.
static func key_label(key: InputEventKey) -> String:
	return "label %s, keycode %d, place %d" % [InputBindings.key_name(key.key_label), key.keycode, key.physical_keycode]

## The input caught: into the field; saved at once when a command is in the field and the input is nobody else's;
## when it is another's, the owner is named and Save moves it here.
func take(written: String) -> void:
	input_field.text = written
	var owner: String = owner_of(written)
	var command: String = command_field.text.strip_edges()
	update_buttons()
	# Set here, not typed: no text_changed (FEAT.432).
	show_conflict()
	if not owner.is_empty():
		save_button.text = "Move it here"
		note.text = "%s is taken: %s. \"Move it here\" takes it from there%s; Press… for another key." % [written, owner,
			"" if not command.is_empty() else " (type the command first)"]
		if is_inside_tree():
			command_field.grab_focus()
		return
	if command.is_empty():
		note.text = "%s is free: type the command, then Save." % written
		if is_inside_tree():
			command_field.grab_focus()
		return
	save_entry()
	note.text = "%s now does: %s." % [written, command]

## The editor's state line (FEAT.432): a new entry and the profile it goes to; a row of the player's own, its profile
## and the binding it is over; a row from elsewhere, where it comes from and that Save makes the player's copy.
func show_state() -> void:
	var row: Array = picked_row()
	var where: String = "Core" if layer_picker.selected == 0 else "Character (%s)" % layer_picker.get_item_text(layer_picker.selected)
	if row.is_empty():
		state_label.text = "New entry: Save adds it to the %s profile." % where
		return
	var origin: String = str(row[3])
	var named: String = str(row[0])
	if own(origin):
		var over: String = ""
		if tab == "bindings" and bindings != null:
			for entry: Dictionary in bindings.taken():
				if str(entry["input"]) == named and str(entry["by"]) == str(row[2]):
					over = ", over the inherited %s" % str(entry["from"])
		state_label.text = "Editing %s: yours, in the %s profile%s." % [named, source_words(origin), over]
	elif origin == "this session":
		state_label.text = "Editing %s: made this session; Save keeps it in the %s profile." % [named, where]
	else:
		state_label.text = "Editing %s: inherited from %s; Save makes your own copy in the %s profile, over it." % [named,
			source_words(origin), where]

## The conflict line under the input (FEAT.432): who holds the input in the context already, hidden when nobody does.
func show_conflict() -> void:
	var written: String = input_field.text.strip_edges()
	var owner: String = owner_of(written) if not written.is_empty() else ""
	conflict_label.text = "%s is taken: %s." % [written, owner] if not owner.is_empty() else ""
	conflict_label.visible = not owner.is_empty()

## Who has the input in the field's context besides the entry being edited: "" for nobody, else the binding's
## command and its source.
func owner_of(written: String) -> String:
	if tab != "bindings" or engine == null:
		return ""
	var context: String = InputBindings.CONTEXTS[context_picker.selected]
	var key: String = InputBindings.key_of(context + ":" + written)
	var wanted: String = command_field.text.strip_edges()
	var mine: String = str(picked[2]) if picked.size() >= 3 else ""
	var bound: Array = engine.effective_bindings().get(key, ["", ""])
	var command: String = str(bound[0])
	if not command.is_empty() and command != wanted and command != mine:
		return command + " (" + source_words(str(bound[1])) + ")"
	return ""
