class_name ActionBar
extends Node

# The action bar's housekeeping across its three rows (FEAT.60, the user, 2026-10-17): the skills' six, the spells' six
# and the commands row (ActionButtons), one bar for any command. The cells and their filling are the rows' own; what
# belongs to the three together is here: moving the player's buttons from buttons.txt into the bar.
#
# The alias row of FEAT.46 no longer stands (the user's decision 3). Its data stays what the Keys and aliases window's
# Buttons tab and `#button` make, per character with the Core as fallback (CommandEngine.effective_buttons()); this
# moves each of those into a free cell, once, the labels done kept in the character's record of the profile
# ("migrated"). So a button typed later with `#button` arrives in the bar too, and one taken off the bar stays off.
# Free cells are taken in slot order: the skills' row, the spells' row, then the commands row (13-24); a section
# (`#button |rings`) has no cell and is skipped, and what no cell is left for waits (it is tried again when one frees).
# It moves nothing before the rows have been filled once from `prac` (their choices exist), so that a character's
# first table is not pre-empted by a button.
#
# tests/action_bar_smoke.gd

## How often the buttons are looked at, seconds.
const POLL_S: float = 0.5

## The rows, in slot order.
var rows: Array[ActionButtons] = []
var engine: CommandEngine = null
var _since: float = 0.0

func _init() -> void:
	name = "ActionBar"

func bind(first: ActionButtons, second: ActionButtons, third: ActionButtons) -> void:
	rows = [first, second, third]

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.action_bar")
	process_frame_work(delta)
	FrameBudget.end(&"hud.action_bar")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= POLL_S:
		_since = 0.0
		migrate()

func migrate() -> int:
	if engine == null or rows.size() < 3 or rows[0].character().is_empty():
		return 0
	if rows[0].choice() == null or rows[1].choice() == null:
		return 0
	var initial: bool = rows[0].extra("migrated", null) == null
	var done: Array = rows[0].extra("migrated", []) if rows[0].extra("migrated", []) is Array else []
	var slotted: Array = []
	var unslotted: Array = []
	for button: Array in engine.effective_buttons():
		var label: String = str(button[0])
		if InputProfile.is_section(label) or label in done:
			continue
		var wanted_slot: int = int(button[4]) if button.size() > 4 else 0
		if wanted_slot > 0:
			slotted.append(button)
		else:
			unslotted.append(button)
	if slotted.is_empty() and unslotted.is_empty():
		return 0
	var lists: Array = []
	for row: ActionButtons in rows:
		lists.append(row.saved_items())
	var moved: int = 0
	var changed: Array = [false, false, false]
	var ordered: Array = slotted + unslotted
	for button: Array in ordered:
		var wanted_slot: int = int(button[4]) if button.size() > 4 else 0
		var placed: bool = false
		if wanted_slot > 0:
			for at: int in range(rows.size()):
				var row: ActionButtons = rows[at]
				if wanted_slot >= row.first_slot and wanted_slot < row.first_slot + row.places:
					var place: int = wanted_slot - row.first_slot
					var list: Array = lists[at]
					if is_empty_cell(list, place) or (initial and is_default_cell(row, list, place)):
						while list.size() <= place:
							list.append("")
						list[place] = button_item(button, list, place)
						changed[at] = true
						placed = true
					break
		if not placed:
			for at: int in range(rows.size()):
				var list: Array = lists[at]
				var free: int = list.find("")
				if free < 0 and list.size() < rows[at].places:
					free = list.size()
				if free >= 0:
					var item: Dictionary = button_item(button, list, free)
					if free < list.size():
						list[free] = item
					else:
						list.append(item)
					changed[at] = true
					placed = true
					break
		if placed:
			done.append(str(button[0]))
			moved += 1
	if moved == 0:
		return 0
	for at: int in range(rows.size()):
		if changed[at]:
			rows[at].set_choice(lists[at])
	rows[0].set_extra("migrated", done)
	return moved

static func is_empty_cell(list: Array, place: int) -> bool:
	return place >= list.size() or (list[place] is String and str(list[place]).is_empty())

static func is_default_cell(row: ActionButtons, list: Array, place: int) -> bool:
	if is_empty_cell(list, place):
		return true
	var defaults: Array = row.default_names()
	return place < defaults.size() and JSON.stringify(list[place]) == JSON.stringify(defaults[place])

static func button_item(button: Array, list: Array, skip: int) -> Dictionary:
	var taken: Array[String] = []
	for index: int in range(list.size()):
		if index == skip:
			continue
		var item: Variant = list[index]
		taken.append(str((item as Dictionary).get("label", "")) if item is Dictionary else str(item))
	var label: String = str(button[0])
	var unique: String = label
	var number: int = 2
	while unique in taken:
		unique = "%s %d" % [label, number]
		number += 1
	var entry: Dictionary = {"label": unique, "command": str(button[1])}
	if not str(button[3]).is_empty():
		entry["icon"] = str(button[3])
	return entry
