class_name InspectorRecord
extends RefCounted

const KEEP_S: float = 600.0
const ENTRIES_MOST: int = 20000
const LETTERS_MOST: int = 32000000
const LETTERS_KEPT: int = 28000000
const MOMENTS_MOST: int = 3
const VALUE_MOST: int = 300
const ROWS_MOST: int = 60

var entries: Array[Dictionary] = []
var moments: Dictionary[String, Array] = {}
var count: int = 0
var letters: int = 0
var _sizes: PackedInt32Array = []
var _old: int = 0
var _old_letters: int = 0

func clear() -> void:
	entries.clear()
	moments.clear()
	_sizes.clear()
	letters = 0
	_old = 0
	_old_letters = 0

func add(who: String, what: Dictionary, size: int) -> Dictionary:
	count += 1
	var entry: Dictionary = {"n": count, "t": snappedf(Time.get_unix_time_from_system(), 0.001), "from": who}
	entry.merge(what)
	entries.append(entry)
	_sizes.append(size)
	letters += size
	forget(told_at(entry))
	return entry

func forget(now: float) -> void:
	var over: int = entries.size() - ENTRIES_MOST
	var room: int = LETTERS_MOST if letters <= LETTERS_MOST else LETTERS_KEPT
	while _old < entries.size() - 1 and (_old < over or now - told_at(entries[_old]) > KEEP_S or letters - _old_letters > room):
		_old_letters += _sizes[_old]
		_old += 1
	if _old >= 256 or letters > LETTERS_MOST:
		entries = entries.slice(_old)
		_sizes = _sizes.slice(_old)
		letters -= _old_letters
		_old = 0
		_old_letters = 0

static func told_at(entry: Dictionary) -> float:
	return entry["t"]

func keep(name: String) -> int:
	if not moments.has(name) and moments.size() >= MOMENTS_MOST:
		moments.erase(moments.keys()[0])
	moments[name] = entries.duplicate()
	return entries.size()

static func catch_up(before: Dictionary, now: Dictionary) -> Dictionary:
	var changed: Dictionary = {}
	for section: Variant in now:
		var was: Dictionary = {section: before[section]} if before.has(section) else {}
		if not was.is_empty() and typeof(was[section]) == typeof(now[section]) and was[section] == now[section]:
			continue
		compare("", was, {section: now[section]}, changed)
		before[section] = copied(now[section])
	for section: Variant in before.keys():
		if not now.has(section):
			note(changed, str(section), before[section], null)
			before.erase(section)
	return changed

static func copied(value: Variant) -> Variant:
	if value is Dictionary:
		var fields: Dictionary = value
		return fields.duplicate(true)
	if value is Array:
		var rows: Array = value
		return rows.duplicate(true)
	return value

static func compare(path: String, was: Dictionary, now: Dictionary, changed: Dictionary) -> void:
	for key: Variant in now:
		var at: String = named(path, key)
		if not was.has(key):
			note(changed, at, null, now[key])
		elif was[key] is Dictionary and now[key] is Dictionary:
			var before: Dictionary = was[key]
			var after: Dictionary = now[key]
			compare(at, before, after, changed)
		elif typeof(was[key]) != typeof(now[key]) or was[key] != now[key]:
			note(changed, at, was[key], now[key])
	for key: Variant in was:
		if not now.has(key):
			note(changed, named(path, key), was[key], null)

static func named(path: String, key: Variant) -> String:
	return str(key) if path.is_empty() else "%s.%s" % [path, key]

static func note(changed: Dictionary, at: String, was: Variant, now: Variant) -> void:
	if changed.size() < ROWS_MOST:
		changed[at] = [shown(was), shown(now)]
	else:
		changed["(more)"] = [null, "over %d values changed at once" % ROWS_MOST]

static func shown(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return JSON.stringify(value).left(VALUE_MOST)
	if value is String:
		return str(value).left(VALUE_MOST)
	return value
