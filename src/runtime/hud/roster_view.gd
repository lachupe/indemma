class_name RosterView
extends RefCounted

const FREE: StringName = &"free"
const SHADOW: StringName = &"shadow"
const ALL: String = ""
const SIDE_OF_RACE: Dictionary[String, StringName] = {"man": FREE, "elf": FREE, "dwa": FREE, "hob": FREE, "h-e": FREE,
	"orc": SHADOW, "zau": SHADOW, "tro": SHADOW, "bn": SHADOW}
const SIDE_NAMES: Dictionary[StringName, String] = {FREE: "Free Peoples", SHADOW: "Dark Side"}
const SORT_MUME: StringName = &"mume"
const SORT_RECENT: StringName = &"recent"
const SORT_LEVEL: StringName = &"level"
const SORT_NAME: StringName = &"name"
const SORT_RACE: StringName = &"race"
const SORTS: Array[StringName] = [SORT_MUME, SORT_RECENT, SORT_LEVEL, SORT_NAME, SORT_RACE]
const SORT_NAMES: Dictionary[StringName, String] = {SORT_MUME: "MUME's order", SORT_RECENT: "Last played", SORT_LEVEL: "Level ↓",
	SORT_NAME: "Name A–Z", SORT_RACE: "Race"}
const UNIT_SECONDS: Dictionary[String, int] = {"sec": 1, "min": 60, "hour": 3600, "hr": 3600, "day": 86400, "week": 604800,
	"wk": 604800, "month": 2592000, "mth": 2592000, "year": 31536000, "yr": 31536000}
const NEVER: int = 1 << 60

var query: String = ""
var side: StringName = &""
var race: String = ALL
var klass: String = ALL
var sort: StringName = SORT_MUME
var pinned: Dictionary[String, bool] = {}

static func side_of(entry: Dictionary) -> StringName:
	return SIDE_OF_RACE.get(str(entry.get("race", "")), &"")

static func age_seconds(entry: Dictionary) -> int:
	if bool(entry.get("playing", false)):
		return 0
	var parts: PackedStringArray = str(entry.get("logon", "")).strip_edges().split(" ", false)
	if parts.size() != 2 or not parts[0].is_valid_int():
		return NEVER
	for unit: String in UNIT_SECONDS:
		if parts[1].to_lower().begins_with(unit):
			return parts[0].to_int() * UNIT_SECONDS[unit]
	return NEVER

static func level_of(entry: Dictionary) -> int:
	var level: Variant = entry.get("level")
	return int(level) if level is float or level is int else -1

func is_pinned(character: String) -> bool:
	return pinned.has(character.to_lower())

func set_pinned(character: String, on: bool) -> void:
	if on:
		pinned[character.to_lower()] = true
	else:
		pinned.erase(character.to_lower())

func pinned_names() -> PackedStringArray:
	return PackedStringArray(pinned.keys())

func restore_pinned(names: Variant) -> void:
	pinned.clear()
	if names is Array:
		for one: Variant in names:
			if str(one) != "":
				pinned[str(one).to_lower()] = true

func filtered(entries: Array[Dictionary]) -> Array[Dictionary]:
	var wanted: String = query.strip_edges().to_lower()
	var kept: Array[Dictionary] = []
	for entry: Dictionary in entries:
		if side != &"" and side_of(entry) != side:
			continue
		if race != ALL and str(entry.get("race", "")) != race:
			continue
		if klass != ALL and str(entry.get("class", "")) != klass:
			continue
		if not wanted.is_empty() and not matches(entry, wanted):
			continue
		kept.append(entry)
	return ordered(kept)

func matches(entry: Dictionary, wanted: String) -> bool:
	for key: String in ["name", "race", "sub", "area", "lvl"]:
		if str(entry.get(key, "")).to_lower().contains(wanted):
			return true
	return false

func ordered(entries: Array[Dictionary]) -> Array[Dictionary]:
	var keyed: Array = []
	for at: int in entries.size():
		keyed.append([entries[at], at])
	keyed.sort_custom(before)
	var sorted: Array[Dictionary] = []
	for one: Array in keyed:
		sorted.append(one[0])
	return sorted

func before(a: Array, b: Array) -> bool:
	var left: Dictionary = a[0]
	var right: Dictionary = b[0]
	var left_pin: bool = is_pinned(str(left.get("name", "")))
	var right_pin: bool = is_pinned(str(right.get("name", "")))
	if left_pin != right_pin:
		return left_pin
	match sort:
		SORT_RECENT:
			var by_age: int = age_seconds(left) - age_seconds(right)
			if by_age != 0:
				return by_age < 0
		SORT_LEVEL:
			var by_level: int = level_of(right) - level_of(left)
			if by_level != 0:
				return by_level < 0
		SORT_NAME:
			var by_name: int = str(left.get("name", "")).nocasecmp_to(str(right.get("name", "")))
			if by_name != 0:
				return by_name < 0
		SORT_RACE:
			var by_race: int = str(left.get("race", "")).nocasecmp_to(str(right.get("race", "")))
			if by_race != 0:
				return by_race < 0
	return int(a[1]) < int(b[1])

static func races_in(entries: Array[Dictionary]) -> PackedStringArray:
	return distinct(entries, "race")

static func classes_in(entries: Array[Dictionary]) -> PackedStringArray:
	return distinct(entries, "class")

static func distinct(entries: Array[Dictionary], key: String) -> PackedStringArray:
	var seen: PackedStringArray = []
	for entry: Dictionary in entries:
		var word: String = str(entry.get(key, ""))
		if not word.is_empty() and not seen.has(word):
			seen.append(word)
	return seen
