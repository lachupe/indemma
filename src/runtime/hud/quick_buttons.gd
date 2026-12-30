class_name QuickButtons
extends PanelContainer

const MOST: int = 6
const PRIORITY_SPARE: int = -3
const PRIORITY_ESCAPE: int = -2
const PRIORITY_RESCUE: int = -1
const PRIORITY_LEAST: int = 0
const PRIORITY_MOST: int = 9
const PRIORITY_USUAL: int = 5
const LABEL_LETTERS: int = 24
const TAKEOVER_REST: float = 1.0
const REST_ALPHA: float = 0.45
const QUICK_HELP: String = "#quick N (1 to 6): press the quick action bar's button number N, as a click does; Alt+1 to Alt+6 as shipped. " \
		+ "#quick [-for SECONDS] [-pri N] LABEL=COMMAND: a button on the quick action bar (over the cells) for this" \
		+ " session; a click runs COMMAND, and the button shows the key bound to COMMAND, else its number's. -for: it leaves by itself after SECONDS, the polite form: without it the" \
		+ " button stays until #unquick, the link's end, or until others push it out. The buttons stand in the order of their numbers." \
		+ " At most %d stand: -pri N, 0 to 9 (5 where none), says which stay, one more pushes out the lowest priority, the oldest among equals." % MOST \
		+ " The same LABEL again replaces the button and starts its time anew. #quick [-char] -room [ID]|-mob WORD|-item WORD [-pri N]" \
		+ " LABEL=COMMAND: a saved button, there only while you stand in that room (no ID: this one; an ID as #goto takes it), or while a" \
		+ " mob or a thing on the ground answers to WORD; -char keeps it for this character alone. An action, a timer or a script saves none, and a saved COMMAND" \
		+ " holds no $0 to $9. #quick lists them all"
const UNQUICK_HELP: String = "#unquick LABEL: take a #quick button off the quick action bar. #unquick [-char] -room [ID]|-mob WORD|-item WORD LABEL:" \
		+ " remove that saved button, or switch off a shipped one"

signal cleared

var held_back: bool = false:
	set(value):
		held_back = value
		visible = not held_back and not entries.is_empty()

class Entry:
	var key: String = ""
	var label: String = ""
	var command: String = ""
	var values: Dictionary = {}
	var priority: int = PRIORITY_USUAL
	var made: int = 0
	var number: int = 0
	var left: float = INF
	var act: Callable = Callable()
	var owned: bool = false

class Reply:
	var text: String = ""
	var bad: bool = false

	func _init(said: String = "", wrong: bool = false) -> void:
		text = said
		bad = wrong

var run: Callable = Callable()
var entries: Array[Entry] = []
var present: Array[Entry] = []
var row := HBoxContainer.new()
var buttons: Array[Button] = []
var _made: int = 0
var bindings: InputBindings = null
var _laid: int = -1
var _clock: float = 0.0
var _last_number: Dictionary[String, int] = {}
var _freed_at: Dictionary[int, float] = {}
var _freed_by: Dictionary[int, Entry] = {}
var _rest_until: Dictionary[int, float] = {}
var _drawn: Array[Entry] = []
var _places: Dictionary[String, Rect2] = {}
var _still_from: Dictionary[String, float] = {}
var _unsorted: bool = false

func _init() -> void:
	name = "QuickButtons"
	add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_soft", HudStyle.ROUND, 4.0, 2.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.sort_children.connect(_row_sorted)
	add_child(row)
	visible = false

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.quick_buttons")
	advance(delta)
	if bindings != null and bindings.laid != _laid:
		rebuild()
	FrameBudget.end(&"hud.quick_buttons")

static func ranks_before(one: Entry, other: Entry) -> bool:
	return one.priority > other.priority or (one.priority == other.priority and one.made > other.made)

func ranked() -> Array[Entry]:
	var order: Array[Entry] = entries.duplicate()
	order.sort_custom(ranks_before)
	return order

func standing() -> Array[Entry]:
	var order: Array[Entry] = entries.duplicate()
	order.sort_custom(func(one: Entry, other: Entry) -> bool: return one.number < other.number)
	return order

func labels() -> Array[String]:
	var out: Array[String] = []
	for entry: Entry in standing():
		out.append(entry.label)
	return out

func drawn_labels() -> Array[String]:
	var out: Array[String] = []
	for index: int in range(buttons.size()):
		if buttons[index].visible:
			out.append(_drawn[index].label)
	return out

static func number_command(number: int) -> String:
	return "#quick %d" % number

func key_of(entry: Entry) -> String:
	if bindings == null:
		return ""
	var command: String = shown(entry)
	var numbered: String = number_command(entry.number)
	var own: String = bindings.own_hint(command)
	if not own.is_empty():
		return own
	var own_number: String = bindings.own_hint(numbered)
	if not own_number.is_empty():
		return own_number
	var command_key: String = bindings.hint(command)
	return command_key if not command_key.is_empty() else bindings.hint(numbered)

func told(entry: Entry) -> String:
	if bindings != null and key_of(entry).is_empty():
		for lost: Dictionary in bindings.taken():
			if str(lost["from"]) == number_command(entry.number):
				return "%s · %s is yours: %s" % [shown(entry), lost["input"], lost["by"]]
	return shown(entry)

func number_for(entry: Entry) -> int:
	var free: Array[int] = []
	for number: int in range(1, MOST + 1):
		if not entries.any(func(other: Entry) -> bool: return other.number == number):
			free.append(number)
	var open: Array[int] = free.filter(func(number: int) -> bool: return not freed_by_another_owner(number, entry))
	if open.is_empty():
		open = free
	var before: int = _last_number.get(entry.key, 0)
	if before in open:
		return before
	for number: int in open:
		if _freed_by.has(number) and shown(_freed_by[number]) == shown(entry):
			return number
	for number: int in open:
		if _clock - float(_freed_at.get(number, -INF)) >= TAKEOVER_REST:
			return number
	return open[0]

func freed_by_another_owner(number: int, entry: Entry) -> bool:
	var before: Entry = _freed_by.get(number)
	return before != null and before.owned and before.key != entry.key

func seat(entry: Entry, number: int) -> void:
	entry.number = number
	_last_number[entry.key] = number
	var before: Entry = _freed_by.get(number)
	if before != null and before.key != entry.key and shown(before) != shown(entry):
		_rest_until[number] = maxf(float(_rest_until.get(number, -INF)), float(_freed_at[number]) + TAKEOVER_REST)

func resting(number: int) -> bool:
	return _clock < float(_rest_until.get(number, -INF))

func click_rests(entry: Entry) -> bool:
	return resting(entry.number) or _clock < float(_still_from.get(entry.key, INF))

func watch_places() -> void:
	if _unsorted:
		return
	var reach: float = float(row.get_theme_constant("separation"))
	var places: Dictionary[String, Rect2] = {}
	var still_from: Dictionary[String, float] = {}
	for index: int in range(buttons.size()):
		var entry: Entry = _drawn[index]
		if buttons[index].is_visible_in_tree():
			var at: Rect2 = buttons[index].get_global_rect()
			var was: Rect2 = _places.get(entry.key, Rect2())
			var moved: bool = not _places.has(entry.key) or absf(at.position.x - was.position.x) >= reach \
					or absf(at.end.x - was.end.x) >= reach or absf(at.position.y - was.position.y) >= reach
			places[entry.key] = at if moved else was
			still_from[entry.key] = _clock + TAKEOVER_REST if moved else _still_from[entry.key]
	_places = places
	_still_from = still_from
	for index: int in range(buttons.size()):
		dim(buttons[index], _drawn[index])

func dim(button: Button, entry: Entry) -> void:
	button.modulate.a = REST_ALPHA if click_rests(entry) else 1.0

func click(entry: Entry) -> void:
	watch_places()
	if not _unsorted and not click_rests(entry):
		press_entry(entry)

func _row_sorted() -> void:
	_unsorted = false
	watch_places()

func drop(entry: Entry) -> void:
	entries.erase(entry)
	_freed_at[entry.number] = _clock
	_freed_by[entry.number] = entry

func entry_of(label: String) -> Entry:
	for entry: Entry in entries:
		if entry.key == label:
			return entry
	for entry: Entry in entries:
		if entry.owned and entry.label == label:
			return entry
	return null

func put(label: String, command: String, priority: int = PRIORITY_USUAL, seconds: float = INF, values: Dictionary = {}, key: String = "") -> bool:
	var old: Entry = entry_of(label if key.is_empty() else key)
	if old != null:
		drop(old)
	var entry := Entry.new()
	entry.key = label if key.is_empty() else key
	entry.owned = not key.is_empty()
	entry.label = label
	entry.command = command
	entry.values = values
	entry.priority = clampi(priority, PRIORITY_SPARE, PRIORITY_MOST)
	entry.left = seconds
	_made += 1
	entry.made = old.made if old != null and entry.owned else _made
	if not admit(entry, old):
		return false
	rebuild()
	return true

func admit(entry: Entry, old: Entry = null) -> bool:
	if entries.size() >= MOST:
		var last: Entry = ranked()[-1]
		if ranks_before(last, entry):
			return false
		drop(last)
	var number: int = old.number if old != null else number_for(entry)
	entries.append(entry)
	seat(entry, number)
	return true

func show_present(found: Array[Entry]) -> void:
	var before: Array[Entry] = entries.duplicate()
	var now: Array[Entry] = []
	var arrived: Array[Entry] = []
	for entry: Entry in found:
		var same: Entry = present_as(entry)
		if same == null:
			_made += 1
			entry.made = _made
			arrived.append(entry)
		now.append(entry if same == null else same)
	for entry: Entry in present:
		if entry not in now and entry in entries:
			drop(entry)
	present = now
	for entry: Entry in arrived:
		admit(entry)
	fill()
	if entries != before:
		rebuild()

func present_as(wanted: Entry) -> Entry:
	for entry: Entry in present:
		if entry.key == wanted.key and entry.command == wanted.command and entry.priority == wanted.priority:
			return entry
	return null

func fill() -> void:
	var waiting: Array[Entry] = []
	for entry: Entry in present:
		if entry not in entries:
			waiting.append(entry)
	waiting.sort_custom(ranks_before)
	for entry: Entry in waiting:
		if entries.size() >= MOST:
			return
		admit(entry)

func take(label: String) -> bool:
	var entry: Entry = entry_of(label)
	if entry == null:
		return false
	drop(entry)
	fill()
	rebuild()
	return true

func clear() -> void:
	_last_number.clear()
	_freed_at.clear()
	_freed_by.clear()
	_rest_until.clear()
	_places.clear()
	_still_from.clear()
	present.clear()
	if not entries.is_empty():
		entries.clear()
		rebuild()
	cleared.emit()

func advance(delta: float) -> void:
	_clock += delta
	var over: Array[Entry] = []
	for entry: Entry in entries:
		entry.left -= delta
		if entry.left <= 0.0:
			over.append(entry)
	for entry: Entry in over:
		drop(entry)
	if not over.is_empty():
		fill()
		rebuild()
	watch_places()

func press(label: String) -> void:
	press_entry(entry_of(label))

func press_entry(entry: Entry) -> void:
	if entry == null:
		return
	if entry.act.is_valid():
		entry.act.call()
	elif run.is_valid():
		run.call(entry.command, entry.values)

func press_number(number: int) -> void:
	if not visible or resting(number):
		return
	for index: int in range(buttons.size()):
		if _drawn[index].number == number and buttons[index].visible:
			press_entry(_drawn[index])
			return

func rebuild() -> void:
	for button: Button in buttons:
		row.remove_child(button)
		button.queue_free()
	buttons.clear()
	_laid = bindings.laid if bindings != null else -1
	_drawn = standing()
	_unsorted = not _drawn.is_empty()
	for entry: Entry in _drawn:
		var button := Button.new()
		HudStyle.soft_button(button, KeyHints.worded(key_of(entry), entry.label), HudStyle.TINY_SIZE)
		button.name = "Quick_%d" % entry.made
		KeyHints.set_hint(button, KeyHints.worded("", told(entry)))
		button.pressed.connect(click.bind(entry))
		dim(button, entry)
		row.add_child(button)
		buttons.append(button)
	visible = not held_back and not entries.is_empty()
	update_minimum_size()

func sides() -> float:
	return get_theme_stylebox("panel").get_minimum_size().x

func least_width() -> float:
	return sides() + (buttons[_drawn.find(ranked()[0])].get_combined_minimum_size().x if not buttons.is_empty() else 0.0)

func full_width() -> float:
	var width: float = sides() + float(row.get_theme_constant("separation")) * maxf(float(buttons.size() - 1), 0.0)
	for button: Button in buttons:
		width += button.get_combined_minimum_size().x
	return width

func fit(room: float) -> void:
	var gap: float = float(row.get_theme_constant("separation"))
	var used: float = sides()
	var fits: bool = true
	var order: Array[Entry] = ranked()
	for rank: int in range(order.size()):
		var button: Button = buttons[_drawn.find(order[rank])]
		used += button.get_combined_minimum_size().x + (gap if rank > 0 else 0.0)
		fits = fits and (rank == 0 or used <= room)
		if button.visible != fits:
			button.visible = fits

static func valid_label(label: String) -> bool:
	return not label.is_empty() and label.length() <= LABEL_LETTERS \
		and not ("=" in label or "{" in label or "}" in label or ";" in label) and not QuickLine.is_option(label.get_slice(" ", 0))

static func shown(entry: Entry) -> String:
	return str(entry.values.get(CommandEngine.KEPT_TEXT, entry.command))

func quick_command(args: String, values: Dictionary = {}) -> Reply:
	var rest: String = args.strip_edges()
	if rest.is_empty():
		return Reply.new(listing(), false)
	if rest.is_valid_int():
		press_number(rest.to_int())
		return Reply.new()
	var line: QuickLine = QuickLine.read(rest)
	if not line.error.is_empty():
		return Reply.new(line.error, true)
	if line.is_off():
		return Reply.new("#quick wants LABEL=COMMAND (#unquick LABEL takes it away).", true)
	if not put(line.label, line.command, line.priority, line.seconds, values):
		return Reply.new("#quick: %s is not shown: %d buttons of a higher priority stand." % [line.label, MOST], false)
	return Reply.new("", false)

func unquick_command(args: String) -> Reply:
	var label: String = QuickLine.head_of(args).rest
	if label.is_empty():
		return Reply.new("#unquick wants a LABEL (#quick lists them).", true)
	if not take(label):
		return Reply.new("No quick button %s." % label, false)
	return Reply.new("", false)

func listing() -> String:
	var lines: PackedStringArray = []
	for entry: Entry in standing():
		lines.append("%d: %s=%s (priority %d%s%s)" % [entry.number, entry.label, shown(entry), entry.priority,
			"" if is_inf(entry.left) else ", %d s left" % ceili(entry.left), ", saved" if entry in present else ""])
	return "Quick buttons: " + ("none" if lines.is_empty() else "\n".join(lines))
