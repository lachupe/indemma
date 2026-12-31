extends RefCounted

static var on: bool = false
static var main: int = OS.get_main_thread_id()
static var at: int = 0
static var label: String = ""
static var spent: Dictionary[String, int] = {}
static var counts: Dictionary[String, int] = {}

static func lap(what: String) -> void:
	if not on or OS.get_thread_caller_id() != main:
		return
	var now: int = Time.get_ticks_usec()
	spent[label] = spent.get(label, 0) + now - at
	counts[label] = counts.get(label, 0) + 1
	label = what
	at = Time.get_ticks_usec()

static func start() -> void:
	spent.clear()
	counts.clear()
	label = "step"
	at = Time.get_ticks_usec()

static func top(count: int) -> String:
	lap("end")
	var names: Array = spent.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return spent[a] > spent[b])
	var words: PackedStringArray = []
	for name: String in names.slice(0, count):
		words.append("%s=%.1f/%d" % [name, spent[name] / 1000.0, counts[name]])
	return " ".join(words)
