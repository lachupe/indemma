class_name AutoFilter
extends RefCounted

signal changed
signal chosen

const SHEET_POOLS: Array[Array] = [["hit points", "hp", "maxhp"], ["mana", "mana", "maxmana"], ["moves", "mp", "maxmp"]]
const SHEET_FIELDS: Array[Array] = [["OB %s", "ob"], ["DB %s", "db"], ["PB %s", "pb"], ["armour %s", "armour"],
	["wimpy %s", "wimpy"], ["citizen %s", "citizen"], ["war fame %s", "warFame"], ["played %s hours", "playedHours"]]

var _log_shown: bool = false
var _transcript_shown: bool = false
var _hidden_sources: Dictionary[String, bool] = {}

static func answer_lines(command: String, reply: Dictionary, named: bool, level: Dictionary = {}) -> PackedStringArray:
	var written := PackedStringArray()
	var sheet: Variant = reply.get("sheet")
	if sheet is Dictionary:
		written = sheet_lines(sheet)
	else:
		for line: Variant in TypedRead.arr_of(reply.get("lines", [])):
			var said: String = ExamineCapture.clean(str(line)).trim_suffix("\n")
			if said.begins_with("MMXP "):
				if said.strip_edges() == str(level.get("text", "")).strip_edges():
					written.append(level_words(level))
			elif not said.begins_with("MMAB "):
				written.append(said)
	var status: String = str(reply.get("status", ""))
	if status != "done":
		var reason: String = str(reply.get("reason", ""))
		written.append("%s: %s" % ["cut short" if status == "stopped" else "not read",
			TranscriptFilter.REASON_WORDS.get(reason, reason if not reason.is_empty() else status)])
	if not named and not written.is_empty():
		written.insert(0, "> " + command)
	return written

static func level_words(level: Dictionary) -> String:
	var words: String = "level %d" % int(level.get("level", 0))
	if level.has("neededXp"):
		words += ", %s experience to go" % CharVitals.grouped(maxf(CharVitals.number(level["neededXp"], 0.0), 0.0))
	return words

static func sheet_lines(sheet: Dictionary) -> PackedStringArray:
	var pools := PackedStringArray()
	for pool: Array in SHEET_POOLS:
		if sheet.has(pool[1]) and sheet.has(pool[2]):
			pools.append("%s %d/%d" % [pool[0], int(sheet[pool[1]]), int(sheet[pool[2]])])
	var rest := PackedStringArray()
	for field: Array in SHEET_FIELDS:
		if sheet.has(field[1]):
			var value: Variant = sheet[field[1]]
			rest.append(str(field[0]) % (value if value is String else str(int(value))))
	var written := PackedStringArray()
	for words: PackedStringArray in [pools, rest]:
		if not words.is_empty():
			written.append(", ".join(words))
	return written

func shown(source: String = "") -> bool:
	return _log_shown if source.is_empty() else not _hidden_sources.has(source)

func set_shown(source: String, on: bool) -> void:
	if shown(source) == on:
		return
	if source.is_empty():
		_log_shown = on
	elif on:
		_hidden_sources.erase(source)
	else:
		_hidden_sources[source] = true
	_choose()

func transcript_shown() -> bool:
	return _transcript_shown

func set_transcript_shown(on: bool) -> void:
	if _transcript_shown == on:
		return
	_transcript_shown = on
	_choose()

func hides_from_log(entry: Dictionary) -> bool:
	return AutoCommands.TAG in entry.get("tags", []) and not (_log_shown and shown(str(entry.get("source", ""))))

func settings() -> Dictionary:
	var hidden: Array[String] = []
	hidden.assign(_hidden_sources.keys())
	hidden.sort()
	return {"in_log": _log_shown, "in_transcript": _transcript_shown, "hidden": hidden}

func restore(kept: Variant) -> void:
	var saved: Dictionary = kept if kept is Dictionary else {}
	_log_shown = bool(saved.get("in_log", false))
	_transcript_shown = bool(saved.get("in_transcript", false))
	_hidden_sources.clear()
	var hidden: Variant = saved.get("hidden", [])
	if hidden is Array:
		for source: Variant in hidden:
			_hidden_sources[str(source)] = true
	changed.emit()

func _choose() -> void:
	changed.emit()
	chosen.emit()
