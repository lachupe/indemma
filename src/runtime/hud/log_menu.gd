class_name LogMenu
extends PopupMenu

const EDIT_FATE: int = 1

var edit_fate: Callable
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
	if edit_fate.is_valid():
		add_item("Edit Line Fate…", EDIT_FATE)

## Opens the menu at a screen point for `on_entry`; with nothing to offer it stays shut.
func open_at(on_entry: Dictionary, at: Vector2) -> void:
	fill(on_entry)
	if item_count == 0:
		return
	popup(Rect2i(Vector2i(at), Vector2i.ZERO))

func choose(id: int) -> void:
	match id:
		EDIT_FATE:
			if edit_fate.is_valid():
				edit_fate.call(entry)
