class_name AliasButtons
extends HBoxContainer

# The alias row in the stats corner (FEAT.46; the user, 2026-10-15: "It should be possible to place any aliases on
# the aliases panel in the stats panel"). It stands over OB/DB/PB, where FIX.214 left room, a thin rule under it
# (Hud). Each button is a short label and a Command, kept in the Core or the Character profile as a `#button
# label=command` line (InputProfile, buttons.txt); a click runs the Command as a Binding does, so a button "f" whose
# Command is the alias `f` does what typing `f` does, and a `draw <item>` button is just that Command (FEAT.38).
#
# Sections (the user, FEAT.38's decision of 2026-10-15: "small buttons in sections with a thin separator (cloaks,
# helm, rings, boots ...), set up by the player, per character"): an entry `#button |rings` starts a section, drawn
# as a thin upright rule; its name is not drawn, only listed (the Keys and aliases window, the menu). Per character
# with the Core as fallback (CommandEngine.effective_buttons()): a character with buttons of its own shows those, any
# other the Core profile's. A change made on the row while a character is played goes to that character's set,
# which starts as a copy of the Core's (own_layer()); typed, `#button` goes to the Core and `#button -char` to the
# character, as the other rules do.
#
# Mouse only, and plain: small status cells (HudStyle.status_cell at the tiny size), parted by a thin "·", no frame,
# no tooltip. A faint "+" at the row's outer (left) end adds one. A right click on a button opens its menu: Move
# left, Move right, Edit…, Remove, and Add a button… / Add a section…; on the "+" only the adds. Adding and editing ask
# for `label=command` in the Prompted field over the command line (CommandRunner.ask_button()), so a button is made
# exactly as typing `#button label=command` makes one. The Keys and aliases window lists them too (its Buttons tab).
#
# Where it stands (the user's first live play-test, 2026-10-16): under OB/DB/PB and the mood and spellcasting, over the
# system strip, where the equipment placeholders stood (Hud). A button may carry an icon (ICONS: small line glyphs in
# the HUD's parchment ink, assets/ui/icons; the user chose them over the painted skill art), drawn before its label;
# it is picked in the window's Buttons tab and kept as `#button -icon NAME label=command` (InputProfile).

const ADD_WORD: String = "+"
const ADD_ALPHA: float = 0.45
## The menu's ids.
const MOVE_LEFT: int = 1
const MOVE_RIGHT: int = 2
const EDIT: int = 3
const REMOVE: int = 4
const ADD: int = 5
const ADD_SECTION: int = 6
## A section's rule: how wide its place, how far it stays from the row's top and bottom.
const RULE_WIDTH: float = 9.0
const RULE_INSET: float = 6.0
## The icons a button can carry, by the name buttons.txt keeps, in the picker's order: [name, words, file].
const ICONS: Array[Array] = [
	["aggressive", "Aggressive", "res://assets/ui/icons/buttons/aggressive.svg"],
	["wimpy", "Wimpy", "res://assets/ui/icons/buttons/wimpy.svg"],
	["berserk", "Berserk", "res://assets/ui/icons/buttons/berserk.svg"],
	["wimpy-hp", "Wimpy setting", "res://assets/ui/icons/buttons/wimpy-hp.svg"],
	["bash", "Bash", "res://assets/ui/icons/buttons/bash.svg"],
	["rescue", "Rescue", "res://assets/ui/icons/buttons/rescue.svg"],
	["flee", "Flee", "res://assets/ui/icons/buttons/flee.svg"],
	["swap", "Weapon swap", "res://assets/ui/icons/buttons/swap.svg"],
	["offence", "Offence", "res://assets/ui/icons/offense.svg"],
	["defence", "Defence", "res://assets/ui/icons/defense.svg"],
	["move", "Moves", "res://assets/ui/icons/move.svg"],
	["recall", "Recall", "res://assets/ui/icons/buttons/recall.svg"],
	["cast", "Cast", "res://assets/ui/icons/buttons/cast.svg"],
	["casting", "Casting gear", "res://assets/ui/icons/casting.svg"],
]
## An icon's side on the row, in pixels.
const ICON_SIDE: int = 14

## A section's start: a thin upright rule, which takes a right click for its menu.
class Rule extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(RULE_WIDTH, 0.0)
		size_flags_vertical = Control.SIZE_FILL
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var x: float = round(size.x * 0.5)
		draw_line(Vector2(x, RULE_INSET), Vector2(x, maxf(size.y - RULE_INSET, RULE_INSET)), Color(HudStyle.ink(null, &"outline"), 0.5), 1.0)

## Where the buttons come from: CommandEngine.effective_buttons(), and its two profiles for the moves.
var engine: CommandEngine = null
## Runs a button's Command: Callable(command: String) (CommandRunner.run).
var run: Callable = Callable()
## Asks for a button's `label=command` in the Prompted field: Callable(initial: String, layer: String, section: bool)
## with the layer's option ("" or "-char"); `section` asks for a section's name (CommandRunner.ask_button).
var ask: Callable = Callable()
## Called after a move, which the engine does not announce: Callable(layer: InputProfile) (CommandRunner.save_buttons).
var moved: Callable = Callable()
## Whether the row stands at all: the HUD follows the stats' visibility.
var wanted: bool = true

var add := Button.new()
var menu := PopupMenu.new()
## Label -> its button (a section's "|name" -> its Rule), in the row's order.
var buttons: Dictionary[String, Control] = {}
## The button the menu was opened for, "" for the "+".
var menu_label: String = ""
## What the row shows now, to rebuild only when it changes.
var _shown: Array = []

func _init() -> void:
	name = "AliasButtons"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	alignment = BoxContainer.ALIGNMENT_END
	HudStyle.status_cell(add, ADD_WORD)
	add.name = "AddButton"
	add.modulate.a = ADD_ALPHA
	HudStyle.keep_keys_away(add)
	add.pressed.connect(func() -> void: ask_new())
	add.gui_input.connect(func(event: InputEvent) -> void: on_input(event, ""))
	add_child(add)
	menu.name = "AliasMenu"
	menu.id_pressed.connect(choose)
	add_child(menu)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.alias_buttons")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.alias_buttons")

func process_frame_work(_delta: float) -> void:
	refresh()

## The buttons as the profiles say now; rebuilt only when they changed.
func refresh() -> void:
	var now: Array = engine.effective_buttons() if engine != null else []
	if now == _shown:
		return
	_shown = now.duplicate(true)
	for label: String in buttons:
		var old: Control = buttons[label]
		remove_child(old)
		old.queue_free()
	for child: Node in get_children():
		if child is Label:
			remove_child(child)
			child.queue_free()
	buttons.clear()
	var after_rule: bool = true
	for entry: Array in now:
		var label: String = str(entry[0])
		if InputProfile.is_section(label):
			var rule := Rule.new()
			rule.name = "Section_" + InputProfile.slug(label.substr(1))
			rule.gui_input.connect(func(event: InputEvent) -> void: on_input(event, label))
			add_child(rule)
			buttons[label] = rule
			after_rule = true
			continue
		if not after_rule:
			add_child(HudStyle.status_dot())
		after_rule = false
		var button := Button.new()
		HudStyle.status_cell(button, label)
		button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
		var picture: Texture2D = icon_texture(str(entry[3]) if entry.size() > 3 else "")
		if picture != null:
			button.icon = picture
			button.expand_icon = false
			button.add_theme_constant_override("icon_max_width", ICON_SIDE)
			button.add_theme_constant_override("h_separation", 3)
		button.name = "Alias_" + InputProfile.slug(label)
		HudStyle.keep_keys_away(button)
		button.pressed.connect(func() -> void: press(label))
		button.gui_input.connect(func(event: InputEvent) -> void: on_input(event, label))
		add_child(button)
		buttons[label] = button
	move_child(menu, get_child_count() - 1)

## The texture of an icon named in buttons.txt, or null for none or a name not in ICONS (the label stands alone).
static func icon_texture(icon: String) -> Texture2D:
	var path: String = icon_path(icon)
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null

static func icon_path(icon: String) -> String:
	for entry: Array in ICONS:
		if str(entry[0]) == icon:
			return str(entry[2])
	return ""

## A click on a button: its Command, as the profile has it now.
func press(label: String) -> void:
	for entry: Array in engine.effective_buttons() if engine != null else []:
		if str(entry[0]) == label and not InputProfile.is_section(label) and run.is_valid():
			run.call(str(entry[1]))
			return

func on_input(event: InputEvent, label: String) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	open_menu(label)
	if is_inside_tree():
		get_viewport().set_input_as_handled()

## The menu of a button or section ("" for the "+"), opened upward from it.
func open_menu(label: String) -> void:
	menu_label = label
	menu.clear()
	if not label.is_empty():
		var order: Array = shown_labels()
		var at: int = order.find(label)
		menu.add_item("Move left", MOVE_LEFT)
		menu.set_item_disabled(menu.get_item_index(MOVE_LEFT), at <= 0)
		menu.add_item("Move right", MOVE_RIGHT)
		menu.set_item_disabled(menu.get_item_index(MOVE_RIGHT), at < 0 or at >= order.size() - 1)
		if not InputProfile.is_section(label):
			menu.add_item("Edit…", EDIT)
		menu.add_item("Remove", REMOVE)
		menu.add_separator()
	menu.add_item("Add a button…", ADD)
	menu.add_item("Add a section…", ADD_SECTION)
	if not is_inside_tree():
		return
	var at_control: Control = buttons.get(label, add)
	var size_now: Vector2 = menu.get_contents_minimum_size()
	menu.position = Vector2i(at_control.get_screen_position() + Vector2(0.0, -size_now.y))
	menu.popup()

func shown_labels() -> Array:
	return (engine.effective_buttons() if engine != null else []).map(func(entry: Array) -> String: return str(entry[0]))

## Whether a character is played (its profile can hold buttons).
func playing_character() -> bool:
	return engine != null and not engine.character.character.is_empty()

## The profile the row's changes go to: the played character's, which starts as a copy of the Core's set when it has
## none of its own (so that what the player sees is what is changed); the Core's when nobody is played.
func own_layer() -> InputProfile:
	if not playing_character():
		return engine.core if engine != null else null
	if engine.character.buttons.is_empty() and not engine.core.buttons.is_empty():
		engine.character.buttons = engine.core.buttons.duplicate()
		engine.character.button_icons = engine.core.button_icons.duplicate()
		engine.character.button_slots = engine.core.button_slots.duplicate()
		if moved.is_valid():
			moved.call(engine.character)
	return engine.character

func choose(id: int) -> void:
	if engine == null:
		return
	var label: String = menu_label
	var layer: InputProfile = own_layer()
	var option: String = "-char" if layer == engine.character and playing_character() else ""
	match id:
		MOVE_LEFT, MOVE_RIGHT:
			if layer.move_button(label, -1 if id == MOVE_LEFT else 1) and moved.is_valid():
				moved.call(layer)
		EDIT:
			if layer.buttons.has(label) and ask.is_valid():
				ask.call("%s=%s" % [label, layer.buttons[label]], option, false)
		REMOVE:
			if layer.buttons.has(label):
				engine.run("#unbutton %s%s" % [option + " " if not option.is_empty() else "", label])
		ADD:
			ask_new()
		ADD_SECTION:
			if ask.is_valid():
				ask.call("", option, true)

func ask_new() -> void:
	if ask.is_valid() and engine != null:
		ask.call("", "-char" if own_layer() == engine.character and playing_character() else "", false)
