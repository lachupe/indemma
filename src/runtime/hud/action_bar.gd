class_name ActionBar
extends Node

signal lock_changed(on: bool)
signal spell_effort_changed(spell: String, mode: String)

const POLL_S: float = 0.5
const EFFORT_MODES: PackedStringArray = ["hud", "none", "quick", "fast", "normal", "careful", "thorough"]
const EFFORT_LABELS: PackedStringArray = ["Follow HUD", "Server default", "Fixed: quick", "Fixed: fast", "Fixed: normal", "Fixed: careful", "Fixed: thorough"]

var rows: Array[ActionButtons] = []
var engine: CommandEngine = null
var locked: bool = false
var _locked_for: String = ""
var _since: float = 0.0

func _init() -> void:
	name = "ActionBar"

func bind(first: ActionButtons, second: ActionButtons, third: ActionButtons) -> void:
	rows = [first, second, third]
	for row: ActionButtons in rows:
		row.drag_allowed = can_drag
		if not row.slot_dropped.is_connected(swap_slots):
			row.slot_dropped.connect(swap_slots)

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.action_bar")
	process_frame_work(delta)
	FrameBudget.end(&"hud.action_bar")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= POLL_S:
		_since = 0.0
		migrate()

func is_locked() -> bool:
	if not rows.is_empty():
		var who: String = "%s|%s" % [rows[0].character(), TypedRead.text(rows[0].profile, "slug")]
		if who != _locked_for:
			_locked_for = who
			var saved: Variant = rows[0].extra("locked", false)
			var next: bool = saved is bool and bool(saved)
			if locked != next:
				locked = next
				lock_changed.emit(locked)
	return locked

func set_locked(on: bool) -> void:
	if not rows.is_empty():
		var char_name: String = rows[0].character()
		_locked_for = "%s|%s" % [char_name, TypedRead.text(rows[0].profile, "slug")]
		if not char_name.is_empty():
			rows[0].set_extra("locked", on)
	if locked == on:
		return
	locked = on
	lock_changed.emit(on)

func can_drag() -> bool:
	if is_locked():
		return false
	for row: ActionButtons in rows:
		if row.gate != null and row.gate.in_fight_self():
			return false
	return true

func spell_effort_default(spell_name: String) -> String:
	var key: String = spell_name.strip_edges().to_lower()
	for row: ActionButtons in rows:
		if row.table.has(key):
			var info: Dictionary = TypedRead.dict(row.table, key)
			var val: String = TypedRead.text(info, "effort_default", "none")
			return val if val in EFFORT_MODES else "none"
	return "none"

func spell_effort_of(spell_name: String) -> String:
	var key: String = spell_name.strip_edges().to_lower()
	if key.is_empty():
		return "none"
	if not rows.is_empty():
		var saved: Variant = rows[0].extra("spell_effort", {})
		if saved is Dictionary and (saved as Dictionary).has(key):
			var chosen: String = str((saved as Dictionary)[key])
			if chosen in EFFORT_MODES:
				return chosen
	return spell_effort_default(key)

func set_spell_effort(spell_name: String, mode: String) -> bool:
	var key: String = spell_name.strip_edges().to_lower()
	if key.is_empty() or mode not in EFFORT_MODES or rows.is_empty():
		return false
	var raw: Variant = rows[0].extra("spell_effort", {})
	var map: Dictionary = (raw as Dictionary).duplicate() if raw is Dictionary else {}
	if mode == spell_effort_default(key):
		map.erase(key)
	else:
		map[key] = mode
	rows[0].set_extra("spell_effort", map)
	for row: ActionButtons in rows:
		row.refresh()
	spell_effort_changed.emit(key, mode)
	return true

func row_of(number: int) -> ActionButtons:
	for row: ActionButtons in rows:
		if number >= row.first_slot and number < row.first_slot + row.places:
			return row
	return null

func cell_rect_of(number: int) -> Rect2:
	var row: ActionButtons = row_of(number)
	return row.cell_rect(number - row.first_slot) if row != null else Rect2()

func swap_slots(first_slot: int, second_slot: int) -> bool:
	if first_slot == second_slot:
		return false
	var row_a: ActionButtons = row_of(first_slot)
	var row_b: ActionButtons = row_of(second_slot)
	if row_a == null or row_b == null:
		return false
	var place_a: int = first_slot - row_a.first_slot
	var place_b: int = second_slot - row_b.first_slot
	var entry_a: Dictionary = row_a.entry_at(place_a)
	var entry_b: Dictionary = row_b.entry_at(place_b)
	var item_a: Variant = "" if entry_a.is_empty() else ActionButtons.saved_of(entry_a)
	var item_b: Variant = "" if entry_b.is_empty() else ActionButtons.saved_of(entry_b)
	var ex_a: bool = row_a.is_exchanged(place_a)
	var ex_b: bool = row_b.is_exchanged(place_b)
	var skill_a: String = str(item_a) if item_a is String else ""
	var skill_b: String = str(item_b) if item_b is String else ""
	var items_a: Array = row_a.saved_items()
	var items_b: Array = items_a if row_a == row_b else row_b.saved_items()
	while items_a.size() <= place_a:
		items_a.append("")
	while items_b.size() <= place_b:
		items_b.append("")
	if ex_a and not skill_a.is_empty():
		_clear_skill_from(items_a, skill_a)
		if row_b != row_a:
			_clear_skill_from(items_b, skill_a)
	if ex_b and not skill_b.is_empty():
		_clear_skill_from(items_a, skill_b)
		if row_b != row_a:
			_clear_skill_from(items_b, skill_b)
	items_a[place_a] = item_b
	items_b[place_b] = item_a
	row_a.forget_exchange(place_a, skill_a)
	row_b.forget_exchange(place_b, skill_b)
	if not skill_a.is_empty():
		row_b.forget_exchange(-1, skill_a)
	if not skill_b.is_empty():
		row_a.forget_exchange(-1, skill_b)
	if row_a == row_b:
		row_a.set_choice(items_a)
	else:
		row_a.set_choice(items_a)
		row_b.set_choice(items_b)
	_prune_matching_exchanges(row_a)
	if row_b != row_a:
		_prune_matching_exchanges(row_b)
	return true

static func _clear_skill_from(items: Array, skill_name: String) -> void:
	for idx: int in range(items.size()):
		if items[idx] is String and str(items[idx]) == skill_name:
			items[idx] = ""

static func _prune_matching_exchanges(row: ActionButtons) -> void:
	var mine: Dictionary = row.exchanged.get(row.character(), {})
	if mine.is_empty():
		return
	var saved: Array = row.saved_items()
	var pruned: bool = false
	for at: Variant in mine.keys():
		var idx: int = int(at)
		if idx >= 0 and idx < saved.size() and JSON.stringify(mine[at]) == JSON.stringify(saved[idx]):
			mine.erase(at)
			pruned = true
	if pruned:
		row.rebuild()

func duplicate_slot(from_slot: int, to_slot: int) -> bool:
	if from_slot == to_slot:
		return false
	var row_a: ActionButtons = row_of(from_slot)
	var row_b: ActionButtons = row_of(to_slot)
	if row_a == null or row_b == null:
		return false
	var place_a: int = from_slot - row_a.first_slot
	var place_b: int = to_slot - row_b.first_slot
	var entry: Dictionary = row_a.entry_at(place_a)
	if entry.is_empty() or not ActionButtons.is_command(entry):
		return false
	return row_b.put_command(place_b, TypedRead.text(entry, "name"), TypedRead.text(entry, "command"),
		TypedRead.text(entry, "icon"), TypedRead.text(entry, "ask"))

func put_skill_unique(number: int, skill_name: String) -> bool:
	var target_row: ActionButtons = row_of(number)
	if target_row == null:
		return false
	if not skill_name.is_empty():
		for row: ActionButtons in rows:
			if row == target_row:
				continue
			var items: Array = row.saved_items()
			var at: int = items.find(skill_name)
			if at >= 0:
				row.forget_exchange(at, skill_name)
				items[at] = ""
				row.set_choice(items)
			elif row.forget_exchange(-1, skill_name):
				row.rebuild()
	target_row.put(number - target_row.first_slot, skill_name)
	return true

func clear_slot(number: int) -> bool:
	var row: ActionButtons = row_of(number)
	if row == null:
		return false
	row.put(number - row.first_slot, "")
	return true

func restore_saved(number: int) -> bool:
	var row: ActionButtons = row_of(number)
	if row == null:
		return false
	var place: int = number - row.first_slot
	if not row.is_exchanged(place):
		return false
	row.forget_exchange(place)
	row.rebuild()
	return true

func keep_exchanged(number: int) -> bool:
	var row: ActionButtons = row_of(number)
	if row == null:
		return false
	var place: int = number - row.first_slot
	if not row.is_exchanged(place):
		return false
	var entry: Dictionary = row.entry_at(place)
	if entry.is_empty():
		row.put(place, "")
		return true
	if ActionButtons.is_command(entry):
		var saved_cmd: bool = row.put_command(place, str(entry["name"]), str(entry["command"]),
			str(entry.get("icon", "")), str(entry.get("ask", "")))
		_prune_matching_exchanges(row)
		return saved_cmd
	var saved_skill: bool = put_skill_unique(number, str(entry["name"]))
	_prune_matching_exchanges(row)
	return saved_skill

func reset_defaults() -> bool:
	if rows.size() < 3:
		return false
	for row: ActionButtons in rows:
		var who: String = row.character()
		row.exchanged.erase(who)
		if row.kind == ActionButtons.EXTRAS:
			row.set_choice([])
		elif row.known != null and row.known.known and row.filled_by_table():
			row.set_choice(row.default_names())
		else:
			row.set_choice(row.starter_names())
	return true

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
