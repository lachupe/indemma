extends PopupMenu

const SLOTS: int = 12
const TOTAL_SLOTS: int = 24
const EXTRA_SUBMENU: String = "ExtraSlots"

var _entry: String = ""
var _slot_of: Callable
var _name_in: Callable
var _run: Callable
var _extra := PopupMenu.new()

func _init() -> void:
	name = "SlotMenu"
	_extra.name = EXTRA_SUBMENU
	add_child(_extra)
	id_pressed.connect(_pick)
	_extra.id_pressed.connect(_pick)

func _pick(id: int) -> void:
	if id >= 1 and id <= TOTAL_SLOTS and _run.is_valid():
		_run.call(put_command(id, _entry))

static func put_command(number: int, entry_name: String) -> String:
	return "#slot %d %s" % [number, entry_name]

func open_for(entry_name: String, at: Vector2, slot_of: Callable, name_in: Callable, run: Callable) -> void:
	_entry = entry_name
	_slot_of = slot_of
	_name_in = name_in
	_run = run
	clear()
	_extra.clear()
	var here: int = int(slot_of.call(entry_name)) if slot_of.is_valid() else 0
	for number: int in range(1, SLOTS + 1):
		var holder: String = str(name_in.call(number)) if name_in.is_valid() else ""
		var words: String = "Slot %d" % number if holder.is_empty() else "Slot %d · %s" % [number, holder]
		add_item(words, number)
		set_item_disabled(get_item_count() - 1, number == here)
	add_separator()
	for number: int in range(SLOTS + 1, TOTAL_SLOTS + 1):
		var holder: String = str(name_in.call(number)) if name_in.is_valid() else ""
		var words: String = "Slot %d" % number if holder.is_empty() else "Slot %d · %s" % [number, holder]
		_extra.add_item(words, number)
		_extra.set_item_disabled(_extra.get_item_count() - 1, number == here)
	add_submenu_node_item("Extra slots (13–24)", _extra)
	WindowPlace.menu_at(self, at)
