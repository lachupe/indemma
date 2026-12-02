class_name SkillPicker
extends PopupPanel

# The spell and skill picker for a cell of the twelve (HUD v1 round 3; the user, 2026-10-10: "Add a spell & skill
# selection dialog -- just for fun of seeing the icons"): every picture of the generated library (HudIcons,
# assets/ui/generated/v1), skills then spells, each with its name under it; a click puts that one in the cell the
# picker was opened for (ActionButtons.open_picker(): a right click on a cell, or a click on an empty one). "Empty
# this slot" clears the cell. The names are the catalogue's, as MUME's `prac` writes them ("lightning bolt"); a name
# the character does not know is MUME's to refuse when pressed. Opened on a press only; it sends nothing.
#
# Sorted (round 4; the user, 2026-10-11: "skill selector needs some sorting or so. Guild based, plus likely skills your
# char actually has or can use"): first "Yours" -- what the character's `prac` table says it knows, else its guild's --
# then each guild under its heading (Mage, Cleric, Shaman, Warrior, Thief, Ranger, General), the others dimmed; a
# passive skill (data/ui/skills.json usable false) dimmed too. A spell's guild is MUME's help class (the catalogue);
# a skill's is GUILD_OF_SKILL, by its nature, not checked against MUME's guilds one by one.
#
# Commands (FEAT.60; the user, 2026-10-17: a cell holds "any command", not only a skill or a spell): over the pictures
# stands a "Command" line, a label and a command line with "Set": the cell then sends that line, as a Binding does
# (aliases, `;`, `#window map` -- anything the command line takes). Under it "Your aliases" lists the player's
# aliases, each a button that puts that alias in the cell under its own name. A cell is given a command the same way
# by `#slot N =command` (CommandRunner). The line's "asks" field (decision 6) marks the cell as asking for input: a
# label such as `tell:` makes a click open the Prompted field under it, and the typed text runs as $0, $1 ...; it holds
# for the Set line and for an alias put in from the list alike. Empty: the click sends the line as it stands.
#
# FEAT.437 slice 7: titled for its slot ("Slot 6: a skill, a spell or a command"); a search line over everything
# (search()) keeps only the pictures and aliases whose name holds the words; the Command line stands under the list, and
# the foot -- Clear slot at the left, apart from the picks, Cancel at the right -- is always on screen, the list alone
# scrolling between them.

signal picked(entry_name: String)
signal emptied
## A command cell was asked for: its label ("" for one made from the line), its command line, and the label of the input
## it asks for ("" for none).
signal commanded(label: String, command: String, ask: String)

const ICON: float = 40.0
const COLUMNS: int = 10
const NAME_SIZE: int = HudStyle.TINY_SIZE
const GUILDS: PackedStringArray = ["mage", "cleric", "shaman", "warrior", "thief", "ranger", "general"]
const GUILD_OF_CLASS: Dictionary = {"Magic User": "mage", "Mage": "mage", "Cleric": "cleric", "Shaman": "shaman", "All": "general"}
const GUILD_OF_SKILL: Dictionary = {
	"bash": "warrior", "kick": "warrior", "rescue": "warrior", "charge": "warrior", "parry": "warrior",
	"two-handed weapons": "warrior", "two handed weapons": "warrior", "cleaving weapons": "warrior", "concussion weapons": "warrior",
	"piercing weapons": "warrior", "slashing weapons": "warrior", "stabbing weapons": "warrior", "unarmed combat": "warrior",
	"attack": "warrior", "endurance": "warrior", "leadership": "warrior", "command": "warrior", "dark oath": "warrior",
	"backstab": "thief", "hide": "thief", "sneak": "thief", "steal": "thief", "pick": "thief", "envenom": "thief",
	"dodge": "thief", "search": "thief",
	"track": "ranger", "missile": "ranger", "wilderness": "ranger", "awareness": "ranger",
	"bandage": "general", "escape": "general", "climb": "general", "swim": "general", "ride": "general",
}
## The profile's class (data/races.json) to its guild.
const GUILD_OF_PROFILE: Dictionary = {"mage": "mage", "healer": "cleric", "warrior": "warrior", "scout": "thief", "ranger": "ranger"}
const DIM: float = 0.45
const COMMAND_WORDS: String = "Command"
const ALIASES_WORDS: String = "Your aliases"
const CLEAR_WORDS: String = "Clear slot"
const SEARCH_WORDS: String = "Search skills, spells and aliases"
const LABEL_LETTERS: int = InputProfile.LABEL_LETTERS

## The ids left out: an earlier draft of a picture kept beside its successor.
const SKIP_SUFFIX: String = "-v2"

var icons: HudIcons
## The sections, each a heading and a grid of its pictures (fill()).
var sections := VBoxContainer.new()
## The names under "Yours", in order.
var mine: PackedStringArray = []
var scroll := ScrollContainer.new()
var heading := Label.new()
var empty_button := Button.new()
var cancel_button := Button.new()
var search_field := LineEdit.new()
## The command line of the picker: the label and the command to put in the cell, and its button.
var label_field := LineEdit.new()
var command_field := LineEdit.new()
var ask_field := LineEdit.new()
var set_button := Button.new()
## The aliases' section, over the pictures (list_aliases()), and the names listed.
var alias_section: Control = null
var alias_names: PackedStringArray = []
## The names offered, in the grid's order.
var names: PackedStringArray = []

func _init() -> void:
	name = "SkillPicker"
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	heading.text = "A skill, a spell or a command"
	empty_button.name = "ClearSlot"
	HudStyle.window_button(empty_button, CLEAR_WORDS, &"danger", func() -> void:
		emptied.emit()
		hide())
	cancel_button.name = "Cancel"
	HudStyle.window_button(cancel_button, "Cancel", &"", hide)
	# The window frame (FEAT.234): the title and the "×".
	column.add_child(HudStyle.window_head(heading, hide))
	search_field.name = "Search"
	search_field.placeholder_text = SEARCH_WORDS
	search_field.clear_button_enabled = true
	search_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	search_field.text_changed.connect(search)
	column.add_child(search_field)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	sections.add_theme_constant_override("separation", 4)
	scroll.add_child(sections)
	var command_line := HBoxContainer.new()
	command_line.name = "CommandLine"
	command_line.add_theme_constant_override("separation", 6)
	var command_words := Label.new()
	command_words.text = COMMAND_WORDS
	command_words.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(command_words, &"title")
	command_line.add_child(command_words)
	label_field.placeholder_text = "label"
	label_field.max_length = LABEL_LETTERS
	label_field.custom_minimum_size.x = 90.0
	label_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	command_line.add_child(label_field)
	command_field.placeholder_text = "command line: rest, f, cast 'armour', #window map"
	command_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	command_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	command_field.text_submitted.connect(func(_text: String) -> void: set_command())
	command_line.add_child(command_field)
	ask_field.name = "AskField"
	ask_field.placeholder_text = "asks: tell: (empty: no input)"
	ask_field.max_length = LABEL_LETTERS
	ask_field.custom_minimum_size.x = 150.0
	ask_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	ask_field.text_submitted.connect(func(_text: String) -> void: set_command())
	command_line.add_child(ask_field)
	HudStyle.framed_button(set_button, "Set", HudStyle.SMALL_SIZE)
	set_button.name = "SetCommand"
	set_button.pressed.connect(set_command)
	command_line.add_child(set_button)
	column.add_child(command_line)
	column.add_child(HudStyle.window_foot([cancel_button] as Array[Button], [empty_button] as Array[Button]))

## Keeps only the pictures and aliases whose name holds every word of `text` (case ignored), and each heading over
## anything kept; empty shows all.
func search(text: String) -> void:
	var words: PackedStringArray = text.to_lower().split(" ", false)
	for child: Node in sections.get_children():
		if child == alias_section:
			var any_alias: bool = false
			for button: Node in alias_section.find_children("Alias_*", "Button", true, false):
				var kept: bool = matches((button as Button).text, words)
				(button as Button).visible = kept
				any_alias = any_alias or kept
			alias_section.visible = any_alias
		elif child is GridContainer:
			var any_cell: bool = false
			for cell: Node in child.get_children():
				var kept: bool = matches(str(cell.get_meta(&"entry", "")), words)
				(cell as Control).visible = kept
				any_cell = any_cell or kept
			(child as Control).visible = any_cell
			var at: int = child.get_index()
			if at > 0 and sections.get_child(at - 1) is Label:
				(sections.get_child(at - 1) as Label).visible = any_cell

static func matches(named: String, words: PackedStringArray) -> bool:
	var lower: String = named.to_lower()
	for word: String in words:
		if not lower.contains(word):
			return false
	return true


## The Set button: the line typed becomes the cell's command; nothing without a line.
func set_command() -> void:
	var line: String = command_field.text.strip_edges()
	if line.is_empty():
		return
	commanded.emit(label_field.text.strip_edges(), line, ask_field.text.strip_edges())
	label_field.text = ""
	command_field.text = ""
	ask_field.text = ""
	hide()

## Lists the player's aliases (name -> [body, layer], CommandEngine.effective_aliases()) as buttons over the pictures: a
## click puts the alias in the cell, labelled by its name and sending it.
func list_aliases(found: Dictionary) -> void:
	if alias_section != null:
		sections.remove_child(alias_section)
		alias_section.queue_free()
		alias_section = null
	alias_names.clear()
	if found.is_empty():
		return
	var names_sorted: Array = found.keys()
	names_sorted.sort()
	var box := VBoxContainer.new()
	box.name = "AliasSection"
	box.add_child(HudStyle.label(ALIASES_WORDS, HudStyle.SMALL_SIZE, HudStyle.TITLE))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 4)
	for alias: Variant in names_sorted:
		var alias_name: String = str(alias)
		alias_names.append(alias_name)
		var button := Button.new()
		button.name = "Alias_" + InputProfile.slug(alias_name)
		HudStyle.framed_button(button, alias_name, HudStyle.SMALL_SIZE)
		button.pressed.connect(func() -> void:
			commanded.emit(alias_name, alias_name, ask_field.text.strip_edges())
			ask_field.text = ""
			hide())
		flow.add_child(button)
	box.add_child(flow)
	sections.add_child(box)
	sections.move_child(box, 0)
	alias_section = box

## The catalogue's name of an id: "spell.lightning-bolt" -> "lightning bolt".
static func name_of(id: String) -> String:
	var slug: String = id.get_slice(".", 1)
	return slug.replace("-", " ")

## The guild an id belongs to.
func guild_of(id: String) -> String:
	var said: String = icons.class_of(id) if icons != null else ""
	if not said.is_empty():
		return str(GUILD_OF_CLASS.get(said, "general"))
	return str(GUILD_OF_SKILL.get(name_of(id), "general"))

## Fills the grid from `library`: "Yours" first -- the names in `own` (the character's `prac` table), else the ids of
## `guild` -- then every guild under its heading, the rest dimmed; `passive` names are dimmed too.
func fill(library: HudIcons, own: PackedStringArray = [], guild: String = "", passive: PackedStringArray = []) -> void:
	icons = library
	for child: Node in sections.get_children():
		sections.remove_child(child)
		child.queue_free()
	alias_section = null
	names.clear()
	mine.clear()
	if icons == null:
		return
	var by_guild: Dictionary = {}
	for kind: String in ["skill", "spell"]:
		for id: String in icons.ids_of(kind):
			if id.ends_with(SKIP_SUFFIX):
				continue
			var entry_name: String = name_of(id)
			var yours: bool = entry_name in own if not own.is_empty() else (not guild.is_empty() and guild_of(id) == guild)
			var key: String = "yours" if yours else guild_of(id)
			if not by_guild.has(key):
				by_guild[key] = []
			(by_guild[key] as Array).append(id)
	for key: String in ["yours"] + Array(GUILDS):
		if not by_guild.has(key):
			continue
		var heading_label := HudStyle.label("Yours" if key == "yours" else key.capitalize(), HudStyle.SMALL_SIZE, HudStyle.TITLE)
		sections.add_child(heading_label)
		var block := GridContainer.new()
		block.columns = COLUMNS
		block.add_theme_constant_override("h_separation", 6)
		block.add_theme_constant_override("v_separation", 6)
		sections.add_child(block)
		for id: String in by_guild[key]:
			var entry_name: String = name_of(id)
			names.append(entry_name)
			if key == "yours":
				mine.append(entry_name)
			var cell: Control = make_cell(id, entry_name)
			if key != "yours" or entry_name in passive:
				cell.modulate.a = DIM
			block.add_child(cell)

func make_cell(id: String, entry_name: String) -> Control:
	var cell := VBoxContainer.new()
	cell.set_meta(&"entry", entry_name)
	cell.add_theme_constant_override("separation", 1)
	var button := Button.new()
	button.name = entry_name.capitalize().replace(" ", "")
	button.icon = icons.texture(id)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(ICON, ICON)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	HudStyle.framed_button(button, "", HudStyle.SMALL_SIZE)
	button.pressed.connect(func() -> void:
		picked.emit(entry_name)
		hide())
	cell.add_child(button)
	var words := HudStyle.label(entry_name.capitalize(), NAME_SIZE, HudStyle.DIM)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.custom_minimum_size.x = ICON + 14.0
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(words)
	return cell

## Opens the picker in the middle of the window, as tall as it allows; `filled` says whether Clear slot stands. The
## search starts empty; the list alone takes what height is left over the head, search, Command line and foot.
func open_for(slot_number: int, filled: bool, viewport_size: Vector2) -> void:
	heading.text = "Slot %d: a skill, a spell or a command" % slot_number if slot_number > 0 else "A skill, a spell or a command"
	empty_button.visible = filled
	search_field.text = ""
	search("")
	var width: float = COLUMNS * (ICON + 14.0 + 6.0) + 40.0
	var height: float = minf(viewport_size.y * 0.75, 720.0)
	scroll.custom_minimum_size = Vector2(width - 20.0, maxf(height - 150.0, 120.0))
	reset_size()
	var at: Vector2 = (viewport_size - Vector2(width, height)) * 0.5
	popup(Rect2i(Vector2i(at.max(Vector2.ZERO)), Vector2i(int(width), int(height))))
