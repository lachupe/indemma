class_name QuickButtons
extends PanelContainer

const MOST: int = 6
const PRIORITY_LEAST: int = 0
const PRIORITY_MOST: int = 9
const PRIORITY_USUAL: int = 5
const LABEL_LETTERS: int = 24
const TAKEOVER_REST: float = 1.0
const FOR_OPTION: String = "-for"
const PRIORITY_OPTION: String = "-pri"
const SAVED_OPTIONS: PackedStringArray = ["-room", "-mob", "-item"]
const QUICK_HELP: String = "#quick N (1 to 6): press the quick action bar's button number N, as a click does; Alt+1 to Alt+6 as shipped, and each button shows its key. #quick [-for SECONDS] [-pri N] LABEL=COMMAND: a button on the quick action bar (over the cells, beside the door" \
	+ " buttons) for this session; a click runs COMMAND. -for: it leaves by itself after SECONDS, the polite form: without it the" \
	+ " button stays until #unquick, the link's end, or until others push it out. -pri N, 0 to 9 (5 where none): the higher stands" \
	+ " first, the newer first among equals. At most %d stand: one more pushes out the lowest priority, the oldest among equals." % MOST \
	+ " The same LABEL again replaces the button and starts its time anew. Never saved (#button is the saved kind) · #quick lists them"
const UNQUICK_HELP: String = "#unquick LABEL: take a #quick button off the quick action bar"

var held_back: bool = false:
	set(value):
		held_back = value
		visible = not held_back and not entries.is_empty()

class Entry:
	var label: String = ""
	var command: String = ""
	var values: Dictionary = {}
	var priority: int = PRIORITY_USUAL
	var made: int = 0
	var number: int = 0
	var left: float = INF

class Reply:
	var text: String = ""
	var bad: bool = false

	func _init(said: String = "", wrong: bool = false) -> void:
		text = said
		bad = wrong

var run: Callable = Callable()
var entries: Array[Entry] = []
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

func _init() -> void:
	name = "QuickButtons"
	add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_soft", HudStyle.ROUND, 4.0, 2.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	visible = false

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.quick_buttons")
	advance(delta)
	if bindings != null and bindings.laid != _laid:
		rebuild()
	FrameBudget.end(&"hud.quick_buttons")

static func stands_before(one: Entry, other: Entry) -> bool:
	return one.priority > other.priority or (one.priority == other.priority and one.made > other.made)

func standing() -> Array[Entry]:
	var order: Array[Entry] = entries.duplicate()
	order.sort_custom(stands_before)
	return order

func labels() -> Array[String]:
	var out: Array[String] = []
	for entry: Entry in standing():
		out.append(entry.label)
	return out

func drawn_labels() -> Array[String]:
	var out: Array[String] = []
	var order: Array[Entry] = standing()
	for index: int in range(buttons.size()):
		if buttons[index].visible:
			out.append(order[index].label)
	return out

static func number_command(number: int) -> String:
	return "#quick %d" % number

func key_of(entry: Entry) -> String:
	return bindings.hint(number_command(entry.number)) if bindings != null else ""

func number_for(label: String) -> int:
	var free: Array[int] = []
	for number: int in range(1, MOST + 1):
		if not entries.any(func(entry: Entry) -> bool: return entry.number == number):
			free.append(number)
	var before: int = _last_number.get(label, 0)
	if before in free:
		return before
	for number: int in free:
		if _clock - float(_freed_at.get(number, -INF)) >= TAKEOVER_REST:
			return number
	return free[0]

func seat(entry: Entry, number: int) -> void:
	entry.number = number
	_last_number[entry.label] = number
	var before: Entry = _freed_by.get(number)
	if before != null and before.label != entry.label and shown(before) != shown(entry):
		_rest_until[number] = maxf(float(_rest_until.get(number, -INF)), float(_freed_at[number]) + TAKEOVER_REST)

func resting(number: int) -> bool:
	return _clock < float(_rest_until.get(number, -INF))

func drop(entry: Entry) -> void:
	entries.erase(entry)
	_freed_at[entry.number] = _clock
	_freed_by[entry.number] = entry

func entry_of(label: String) -> Entry:
	for entry: Entry in entries:
		if entry.label == label:
			return entry
	return null

func put(label: String, command: String, priority: int = PRIORITY_USUAL, seconds: float = INF, values: Dictionary = {}, instead_of: String = "") -> bool:
	var old: Entry = entry_of(label)
	if old == null and not instead_of.is_empty():
		old = entry_of(instead_of)
	if old != null:
		drop(old)
	var entry := Entry.new()
	entry.label = label
	entry.command = command
	entry.values = values
	entry.priority = clampi(priority, PRIORITY_LEAST, PRIORITY_MOST)
	entry.left = seconds
	_made += 1
	entry.made = _made
	entries.append(entry)
	if entries.size() > MOST:
		var last: Entry = standing()[-1]
		if last == entry:
			entries.erase(entry)
			return false
		drop(last)
	seat(entry, old.number if old != null else number_for(label))
	rebuild()
	return true

func take(label: String) -> bool:
	var entry: Entry = entry_of(label)
	if entry == null:
		return false
	drop(entry)
	rebuild()
	return true

func clear() -> void:
	_last_number.clear()
	_freed_at.clear()
	_freed_by.clear()
	_rest_until.clear()
	if entries.is_empty():
		return
	entries.clear()
	rebuild()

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
		rebuild()

func press(label: String) -> void:
	var entry: Entry = entry_of(label)
	if entry != null and run.is_valid():
		run.call(entry.command, entry.values)

func press_number(number: int) -> void:
	if not visible or resting(number):
		return
	var order: Array[Entry] = standing()
	for index: int in range(buttons.size()):
		var entry: Entry = order[index]
		if entry.number == number and buttons[index].visible:
			press(entry.label)
			return

func rebuild() -> void:
	for button: Button in buttons:
		row.remove_child(button)
		button.queue_free()
	buttons.clear()
	_laid = bindings.laid if bindings != null else -1
	for entry: Entry in standing():
		var button := Button.new()
		HudStyle.soft_button(button, KeyHints.worded(key_of(entry), entry.label), HudStyle.TINY_SIZE)
		button.name = "Quick_%d" % entry.made
		KeyHints.set_hint(button, KeyHints.worded("", shown(entry)))
		button.pressed.connect(press.bind(entry.label))
		row.add_child(button)
		buttons.append(button)
	visible = not held_back and not entries.is_empty()
	update_minimum_size()

func sides() -> float:
	return get_theme_stylebox("panel").get_minimum_size().x

func least_width() -> float:
	return sides() + (buttons[0].get_combined_minimum_size().x if not buttons.is_empty() else 0.0)

func fit(room: float) -> void:
	var gap: float = float(row.get_theme_constant("separation"))
	var used: float = sides()
	var fits: bool = true
	for index: int in range(buttons.size()):
		var button: Button = buttons[index]
		used += button.get_combined_minimum_size().x + (gap if index > 0 else 0.0)
		fits = fits and (index == 0 or used <= room)
		if button.visible != fits:
			button.visible = fits

static func valid_label(label: String) -> bool:
	return not label.is_empty() and label.length() <= LABEL_LETTERS \
		and not ("=" in label or "{" in label or "}" in label or ";" in label)

static func shown(entry: Entry) -> String:
	return str(entry.values.get(CommandEngine.KEPT_TEXT, entry.command))

func quick_command(args: String, values: Dictionary = {}) -> Reply:
	var rest: String = args.strip_edges()
	if rest.is_empty():
		return Reply.new(listing(), false)
	if rest.is_valid_int():
		press_number(rest.to_int())
		return Reply.new()
	var seconds: float = INF
	var priority: int = PRIORITY_USUAL
	while true:
		var space: int = rest.find(" ")
		var option: String = rest if space < 0 else rest.substr(0, space)
		if option in SAVED_OPTIONS:
			return Reply.new("#quick %s: the saved place buttons are not built yet; #quick [-for SECONDS] [-pri N] LABEL=COMMAND is." % option, true)
		if option != FOR_OPTION and option != PRIORITY_OPTION:
			break
		var after: String = "" if space < 0 else rest.substr(space + 1).strip_edges()
		var end: int = after.find(" ")
		var value: String = after if end < 0 else after.substr(0, end)
		rest = "" if end < 0 else after.substr(end + 1).strip_edges()
		if option == FOR_OPTION:
			if not value.is_valid_float() or value.to_float() <= 0.0:
				return Reply.new("#quick -for wants a number of seconds over 0, not %s." % ("nothing" if value.is_empty() else value), true)
			seconds = value.to_float()
		else:
			if not value.is_valid_int() or value.to_int() < PRIORITY_LEAST or value.to_int() > PRIORITY_MOST:
				return Reply.new("#quick -pri wants %d to %d, not %s." % [PRIORITY_LEAST, PRIORITY_MOST, "nothing" if value.is_empty() else value], true)
			priority = value.to_int()
	var parts: Array[String] = CommandEngine.split_assignment(rest)
	if parts.size() < 2 or parts[1].strip_edges().is_empty():
		return Reply.new("#quick wants LABEL=COMMAND (#unquick LABEL takes it away).", true)
	if not valid_label(parts[0]):
		return Reply.new("#quick: %s is no label (at most %d letters, no = ; or braces)." % [parts[0], LABEL_LETTERS], true)
	if not put(parts[0], parts[1], priority, seconds, values):
		return Reply.new("#quick: %s is not shown: %d buttons of a higher priority stand." % [parts[0], MOST], false)
	return Reply.new("", false)

func unquick_command(args: String) -> Reply:
	var label: String = args.strip_edges()
	if label.is_empty():
		return Reply.new("#unquick wants a LABEL (#quick lists them).", true)
	if not take(label):
		return Reply.new("No quick button %s." % label, false)
	return Reply.new("", false)

func listing() -> String:
	var lines: PackedStringArray = []
	for entry: Entry in standing():
		lines.append("%d: %s=%s (priority %d%s)" % [entry.number, entry.label, shown(entry), entry.priority,
			"" if is_inf(entry.left) else ", %d s left" % ceili(entry.left)])
	return "Quick buttons: " + ("none" if lines.is_empty() else "\n".join(lines))
