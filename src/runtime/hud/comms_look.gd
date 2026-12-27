class_name CommsLook
extends RefCounted

signal changed

const SWITCHES: Array[StringName] = [&"transparent", &"border", &"title", &"ornament"]
const TIMES: Array[StringName] = [&"always", &"ctrl", &"never"]
const USAGE: String = "transparent, border, title or ornament with on or off, or times with always, ctrl or never"

var times: StringName = &"always"
var _on: Dictionary[StringName, bool] = {}

func _init() -> void:
	for part: StringName in SWITCHES:
		_on[part] = true

func has(part: StringName) -> bool:
	return _on[part]

func set_part(part: StringName, on: bool) -> void:
	if _on[part] == on:
		return
	_on[part] = on
	changed.emit()

func set_times(when: StringName) -> void:
	if times == when:
		return
	times = when
	changed.emit()

func times_shown(ctrl_held: bool) -> bool:
	return times == &"always" or (times == &"ctrl" and ctrl_held)

static func names(word: String) -> bool:
	return word == "times" or StringName(word) in SWITCHES

static func asked(words: PackedStringArray, now: bool) -> String:
	if words.size() == 1:
		return "off" if now else "on"
	return words[1] if words.size() == 2 and words[1] in ["on", "off"] else ""

func run(words: PackedStringArray) -> String:
	if words[0] == "times":
		if words.size() != 2 or not StringName(words[1]) in TIMES:
			return USAGE
		set_times(StringName(words[1]))
		return ""
	var part := StringName(words[0])
	var wanted: String = asked(words, has(part))
	if wanted.is_empty():
		return USAGE
	set_part(part, wanted == "on")
	return ""

func to_settings() -> Dictionary:
	var kept: Dictionary = {"times": String(times)}
	for part: StringName in SWITCHES:
		kept[String(part)] = has(part)
	return kept

func from_settings(raw: Variant) -> void:
	var kept: Dictionary = raw if raw is Dictionary else {}
	for part: StringName in SWITCHES:
		_on[part] = TypedRead.flag(kept, String(part), true)
	var when := StringName(TypedRead.text(kept, "times", "always"))
	times = when if when in TIMES else &"always"
	changed.emit()
