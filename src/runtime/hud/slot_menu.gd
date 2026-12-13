extends PopupMenu

const SLOTS: int = 12

var _entry: String = ""
var _slot_of: Callable
var _name_in: Callable
var _run: Callable

func _init() -> void:
	name = "SlotMenu"
	id_pressed.connect(func(id: int) -> void:
		if id >= 1 and id <= SLOTS and _run.is_valid():
			_run.call(put_command(id, _entry)))

static func put_command(number: int, entry_name: String) -> String:
	return "#slot %d %s" % [number, entry_name]

func open_for(entry_name: String, at: Vector2, slot_of: Callable, name_in: Callable, run: Callable) -> void:
	_entry = entry_name
	_slot_of = slot_of
	_name_in = name_in
	_run = run
	clear()
	var here: int = int(slot_of.call(entry_name)) if slot_of.is_valid() else 0
	for number: int in range(1, SLOTS + 1):
		var holder: String = str(name_in.call(number)) if name_in.is_valid() else ""
		var words: String = "Slot %d" % number if holder.is_empty() else "Slot %d · %s" % [number, holder]
		add_item(words, number)
		set_item_disabled(get_item_count() - 1, number == here)
	WindowPlace.menu_at(self, at)
