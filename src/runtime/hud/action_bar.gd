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

## Moves the buttons not yet moved into the free cells; the number moved.
func migrate() -> int:
	if engine == null or rows.size() < 3 or rows[0].character().is_empty():
		return 0
	# Not before the first fill from `prac` (a choice exists for the skills' and the spells' row).
	if rows[0].choice() == null or rows[1].choice() == null:
		return 0
	var done: Array = rows[0].extra("migrated", []) if rows[0].extra("migrated", []) is Array else []
	var fresh: Array = []
	for button: Array in engine.effective_buttons():
		var label: String = str(button[0])
		if InputProfile.is_section(label) or label in done:
			continue
		fresh.append(button)
	if fresh.is_empty():
		return 0
	var lists: Array = []
	for row: ActionButtons in rows:
		lists.append(row.saved_items())
	var moved: int = 0
	var changed: Array = [false, false, false]
	for button: Array in fresh:
		var placed: bool = false
		for at: int in range(rows.size()):
			var list: Array = lists[at]
			# The first free cell: an empty one between held ones (FIX.238), else the next after them.
			var free: int = list.find("")
			if free < 0 and list.size() < rows[at].places:
				free = list.size()
			if free >= 0:
				var taken: Array = []
				for item: Variant in list:
					taken.append(str((item as Dictionary).get("label", "")) if item is Dictionary else str(item))
				var label: String = str(button[0])
				var unique: String = label
				var number: int = 2
				while unique in taken:
					unique = "%s %d" % [label, number]
					number += 1
				var item: Dictionary = {"label": unique, "command": str(button[1])}
				if not str(button[3]).is_empty():
					item["icon"] = str(button[3])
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
