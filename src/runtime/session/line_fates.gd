class_name LineFates
extends RefCounted

signal sounds_changed(ids: Array[String])

const NATIVE_LIBRARY: String = "res://native/mumecore_godot.gdextension"
const NATIVE_CLASS: StringName = &"LineEngineNode"
const LIBRARY_ENV: String = "INDEMMA_NATIVE_CORE_LIBRARY"
const PALETTE: Dictionary[String, String] = {
	"green": "#93b77a", "red": "#d36b52", "yellow": "#dcb862", "blue": "#86a4c8",
	"magenta": "#bd8fb3", "cyan": "#7fb4ad", "white": "#ece4d0", "orange": "#d88f4f",
}
const ATTENTION: Dictionary[String, int] = {"pulse": 2, "notice": 3}

var engine: RefCounted
var missing: String = ""
var sound_ids: Array[String] = []
var _kind_sounds: Dictionary[String, Dictionary] = {}

func _init() -> void:
	engine = make_engine()
	if engine == null:
		missing = load_native()

static func load_native() -> String:
	return NativeLoader.load_library(NATIVE_LIBRARY, NATIVE_CLASS, LIBRARY_ENV)

static func make_engine() -> RefCounted:
	if not load_native().is_empty():
		return null
	return ClassDB.instantiate(NATIVE_CLASS) as RefCounted

static func is_kind_id(text: String) -> bool:
	var parts: PackedStringArray = text.split(".")
	if parts.size() < 2 or not (text[0] >= "a" and text[0] <= "z") or text != text.to_lower():
		return false
	for part: String in parts:
		if part.is_empty() or not ("_" + part).is_valid_ascii_identifier():
			return false
	return true

static func slots_of(pattern: String) -> Array[int]:
	var found: Array[int] = []
	var scratch: RefCounted = make_engine()
	if scratch == null:
		return found
	for slot: int in (scratch.call(&"pattern_info", pattern) as Dictionary)["slots"]:
		found.append(slot)
	return found

static func pattern_error(pattern: String) -> String:
	var scratch: RefCounted = make_engine()
	return str((scratch.call(&"pattern_info", pattern) as Dictionary)["error"]) if scratch != null else ""

static func pattern_matches(pattern: String, sample: String) -> bool:
	var scratch: RefCounted = make_engine()
	if scratch == null:
		return false
	scratch.call(&"set_rules", [{"kind": "action", "id": "check", "pattern": pattern}])
	var fate: Dictionary = scratch.call(&"evaluate", {"plain": sample, "want_fate": false})
	return not (fate.get("actions", []) as Array).is_empty()

static func literal_text(text: String) -> String:
	var scratch: RefCounted = make_engine()
	return str(scratch.call(&"literal_text", text)) if scratch != null else text

var scratch: RefCounted

func checker() -> RefCounted:
	if scratch == null:
		scratch = make_engine()
	return scratch

func error_of(pattern: String) -> String:
	var engine_now: RefCounted = checker()
	return str((engine_now.call(&"pattern_info", pattern) as Dictionary)["error"]) if engine_now != null else ""

func matches_in(pattern: String, sample: String) -> bool:
	var engine_now: RefCounted = checker()
	if engine_now == null:
		return false
	engine_now.call(&"set_rules", [{"kind": "action", "id": "check", "pattern": pattern}])
	var fate: Dictionary = engine_now.call(&"evaluate", {"plain": sample, "want_fate": false})
	return not (fate.get("actions", []) as Array).is_empty()

func available() -> bool:
	return engine != null

func clean(plain: String) -> String:
	return str(engine.call(&"clean_line", plain)) if engine != null else plain.replace("\r", "").strip_edges()

static func sound_of(fate: Dictionary, inherited: String) -> String:
	for decision: Dictionary in fate.get("decisions", []):
		if TypedRead.text(decision, "field") == "sound":
			return TypedRead.text(fate, "sound")
	return inherited

func for_kind(kind: String) -> Dictionary:
	if not _kind_sounds.has(kind):
		_kind_sounds[kind] = explain_line("", "", false, {"rule": kind})
	return _kind_sounds[kind]

func set_rows(specs: Array) -> PackedStringArray:
	_kind_sounds.clear()
	var problems: PackedStringArray = []
	if engine == null:
		return problems
	for status: Dictionary in engine.call(&"set_rules", specs):
		if not str(status["error"]).is_empty():
			problems.append("%s: %s" % [status["id"], status["error"]])
	var ids: Array[String] = []
	for row: Dictionary in specs:
		var id: String = TypedRead.text(row, "sound") if TypedRead.int_of(row, "layer", 1) > 0 else ""
		if not id.is_empty() and id not in ids and TypedRead.flag(row, "enabled", true):
			ids.append(id)
	if ids != sound_ids:
		sound_ids = ids
		sounds_changed.emit(sound_ids)
	return problems

static func width_of(text: String) -> int:
	if text.to_utf8_buffer().size() == text.length():
		return text.length()
	var width: int = text.length()
	for index: int in text.length():
		if text.unicode_at(index) > 0xFFFF:
			width += 1
	return width

static func places_within(places: Array, from: int, width: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for value: Variant in places:
		var place: Dictionary = TypedRead.dict_of(value)
		var start: int = TypedRead.int_of(place, "start") - from
		var end: int = TypedRead.int_of(place, "end") - from
		if start < width and end > 0:
			out.append({"tag": TypedRead.text(place, "tag"), "start": maxi(start, 0), "end": mini(end, width),
				"continued": start < 0 or TypedRead.flag(place, "continued")})
	return out

func evaluate_line(plain: String, ansi: String = "", own: bool = false, given: Dictionary = {}, tags: PackedStringArray = [],
		want_fate: bool = true, want_actions: bool = true, places: Array = []) -> Dictionary:
	if engine == null:
		return {}
	var input: Dictionary = {"plain": plain, "ansi": ansi, "own": own, "want_fate": want_fate, "want_actions": want_actions}
	if not given.is_empty():
		input["given"] = given
	if not tags.is_empty():
		input["tags"] = tags
	if not places.is_empty():
		input["xml"] = places
	return engine.call(&"evaluate", input)

func explain_line(plain: String, ansi: String = "", own: bool = false, given: Dictionary = {}, tags: PackedStringArray = []) -> Dictionary:
	if engine == null:
		return {}
	var input: Dictionary = {"plain": plain, "ansi": ansi, "own": own}
	if not given.is_empty():
		input["given"] = given
	if not tags.is_empty():
		input["tags"] = tags
	return engine.call(&"explain", input)

func hits(rule_key: String) -> int:
	return int(engine.call(&"hits", rule_key)) if engine != null else 0

func style_of(fate: Dictionary, ansi: String, plain: String) -> Dictionary:
	var mark: Variant = fate.get("mark")
	if not mark is Dictionary:
		return {}
	var shown_mark: Dictionary = mark
	var colour_name: String = str(shown_mark.get("colour", ""))
	var line: String = str(fate.get("cleaned", ""))
	var found: Dictionary = {"rule": mark_source(fate), "colour": PALETTE.get(colour_name, colour_name if colour_name.begins_with("#") else ""),
		"bold": bool(shown_mark.get("bold", false)), "level": int(shown_mark.get("attention", 1)), "start": -1, "end": -1, "line": line}
	var start: int = int(shown_mark.get("start", -1))
	var end: int = int(shown_mark.get("end", -1))
	if start >= 0 and end > start:
		var shown: String = HighlightStyle.shown_of(ansi) if not ansi.is_empty() else plain.replace("\r", "")
		var offset: int = shown.find(line)
		if offset >= 0:
			found["start"] = offset + start
			found["end"] = offset + end
	return found

static func mark_source(fate: Dictionary) -> String:
	for decision: Dictionary in fate.get("decisions", []):
		if str(decision["field"]) == "mark":
			return str(decision["source"])
	return ""
