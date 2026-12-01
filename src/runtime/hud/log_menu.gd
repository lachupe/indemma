class_name LogMenu
extends PopupMenu

# A Log line's short menu (FEAT.34, FEAT.35, FEAT.43; FEAT.57 decision 6): a right click on a line of MUME's in the Log
# opens it (ConsolePanel.log_menu): "Gag this line…" (the Gag editor), "Highlight this line…" (the same editor making a
# Highlight) and "Rank this line in MMapper…" (MMapper's rule editor, LogRuleEditor). Nothing else: the Gag and
# Highlight groups, the automatic commands, reload and the rules folder are in the Log & Transcript settings
# (LogSettingsDialog), and a click past the text goes on to the world.

const GAG_LINE: int = 1
const RANK_LINE: int = 2
const HIGHLIGHT_LINE: int = 5

## (entry: Dictionary) -> void: the editor making a Highlight of a line; unset, no such item.
var highlight_line: Callable
## (entry: Dictionary) -> void: the Gag editor for a line; unset, no such item.
var gag_line: Callable
## (entry: Dictionary) -> void: MMapper's rule editor for a line; unset, no such item.
var rank_line: Callable
## The entry the menu was opened on ({} for none).
var entry: Dictionary = {}

func _init() -> void:
	name = "LogMenu"
	id_pressed.connect(choose)

## Fills the menu for `on_entry`; off a line ({}) it is empty.
func fill(on_entry: Dictionary) -> void:
	entry = on_entry
	clear()
	if entry.is_empty():
		return
	if gag_line.is_valid():
		add_item("Gag this line…", GAG_LINE)
	if highlight_line.is_valid():
		add_item("Highlight this line…", HIGHLIGHT_LINE)
	if rank_line.is_valid():
		add_item("Rank this line in MMapper…", RANK_LINE)

## Opens the menu at a screen point for `on_entry`; with nothing to offer it stays shut.
func open_at(on_entry: Dictionary, at: Vector2) -> void:
	fill(on_entry)
	if item_count == 0:
		return
	popup(Rect2i(Vector2i(at), Vector2i.ZERO))

func choose(id: int) -> void:
	match id:
		GAG_LINE:
			if gag_line.is_valid():
				gag_line.call(entry)
		RANK_LINE:
			if rank_line.is_valid():
				rank_line.call(entry)
		HIGHLIGHT_LINE:
			if highlight_line.is_valid():
				highlight_line.call(entry)
