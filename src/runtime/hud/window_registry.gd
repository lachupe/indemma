class_name WindowRegistry
extends RefCounted

signal changed

const COMMAND: String = "#window"
const NEAR: float = 0.5

class Entry extends RefCounted:
	var name: String = ""
	var title: String = ""
	var opener: Callable
	var closer: Callable
	var shown: Callable
	var condition: Callable
	var refusal: String = ""

	func when(allowed: Callable, reason: String) -> Entry:
		condition = allowed
		refusal = reason
		return self

	func can_open() -> bool:
		return not condition.is_valid() or TypedRead.flag_of(condition.call())

	func is_open() -> bool:
		return shown.is_valid() and TypedRead.flag_of(shown.call())

var _windows: Dictionary[String, Entry] = {}
var _words: Dictionary[String, Entry] = {}

func add(name: String, title: String, opener: Callable, closer: Callable, shown: Callable) -> Entry:
	var entry: Entry = _entry(name, title, opener)
	entry.closer = closer
	entry.shown = shown
	_windows[name] = entry
	changed.emit()
	return entry

func add_word(name: String, title: String, action: Callable) -> void:
	var entry: Entry = _entry(name, title, action)
	_words[name] = entry
	changed.emit()

func _entry(name: String, title: String, opener: Callable) -> Entry:
	if _windows.has(name) or _words.has(name):
		push_warning("WindowRegistry: %s is registered twice" % name)
	var entry := Entry.new()
	entry.name = name
	entry.title = title
	entry.opener = opener
	return entry

func clear() -> void:
	_windows.clear()
	_words.clear()

func has(name: String) -> bool:
	return _windows.has(name)

func find(name: String) -> Entry:
	return _windows[name] if _windows.has(name) else null

func names() -> PackedStringArray:
	var found := PackedStringArray(_windows.keys())
	found.sort()
	return found

func words() -> PackedStringArray:
	var found: PackedStringArray = names()
	found.append_array(PackedStringArray(_words.keys()))
	found.sort()
	return found

func is_open(name: String) -> bool:
	return _windows.has(name) and _windows[name].is_open()

func can_open(name: String) -> bool:
	return _windows.has(name) and _windows[name].can_open()

func toggle(name: String) -> String:
	return close(name) if is_open(name) else open(name)

func open(name: String) -> String:
	if not _windows.has(name):
		return unknown(name)
	var entry: Entry = _windows[name]
	if not entry.can_open():
		return entry.refusal
	entry.opener.call()
	return "" if entry.is_open() else "%s does not open now" % entry.title

func close(name: String) -> String:
	if not _windows.has(name):
		return unknown(name)
	var entry: Entry = _windows[name]
	if not entry.is_open():
		return ""
	entry.closer.call()
	return "%s does not close now" % entry.title if entry.is_open() else ""

func run(args: String) -> String:
	var parts: PackedStringArray = args.to_lower().replace("\t", " ").split(" ", false)
	if parts.is_empty():
		return "which window? %s" % ", ".join(words())
	var name: String = parts[0]
	if _words.has(name):
		if parts.size() > 1:
			return "%s takes no on or off" % name
		_words[name].opener.call()
		return ""
	if not _windows.has(name):
		return unknown(name)
	if parts.size() == 1:
		return toggle(name)
	if parts.size() > 2 or parts[1] not in ["on", "off"]:
		return "%s on, %s off, or %s alone to toggle it" % [name, name, name]
	if parts[1] == "off":
		return close(name)
	return "" if is_open(name) else open(name)

func unknown(name: String) -> String:
	var nearest: String = ""
	var best: float = 0.0
	for word: String in words():
		var likeness: float = 1.0 if word.begins_with(name) or name.begins_with(word) else word.similarity(name)
		if likeness > best:
			best = likeness
			nearest = word
	if best >= NEAR:
		return "no window %s; did you mean %s?" % [name, nearest]
	return "no window %s; there are %s" % [name, ", ".join(words())]

func listing() -> String:
	var lines: PackedStringArray = ["Windows (%s NAME opens or closes one):" % COMMAND]
	for name: String in names():
		var entry: Entry = _windows[name]
		lines.append("  %s: %s%s" % [name, entry.title, " (open)" if entry.is_open() else ""])
	for name: String in _words:
		lines.append("  %s: %s" % [name, _words[name].title])
	return "\n".join(lines)

func help_text() -> String:
	return "%s NAME [on|off]: opens or closes a window; alone, lists them and says which are open. NAME is %s" % [COMMAND, ", ".join(words())]

func completion(before: String) -> PackedStringArray:
	var command: String = before.get_slice(";", before.get_slice_count(";") - 1)
	var parts: PackedStringArray = command.to_lower().replace("\t", " ").split(" ", false)
	if parts.is_empty() or parts[0] != COMMAND:
		return []
	if parts.size() == 1:
		return words()
	if parts.size() == 2 and _windows.has(parts[1]):
		return ["on", "off"]
	return []
