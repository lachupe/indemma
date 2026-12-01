class_name MessagePlaces
extends RefCounted

# Where each game message is shown (FEAT.419, ADR 0184): the one reader of
# data/ui/message_places.json. A view asks it and decides nothing of its own: the side an effect stands on in the status
# line (side_of(): good, bad, lock, neutral), whether a phase of it is critical, and the place of the moment
# (place_of(): change, alert, none; the Log and the game text always hold the line too, and are not asked).
#
# CharAffects owns the client's one (CharAffects.places, read at its start), and the views ask that one; a test may
# load another file (load_file()). Names are CharAffects'
# (stat's word in lowercase); a name the table does not know is class "other", neutral, shown nowhere of its own.

const PATH: String = "res://data/ui/message_places.json"
## The community table's timings (ADR 0184): defaults for a countdown, never the game's word.
const TIMINGS_PATH: String = "res://data/ui/effect_timings.json"

const GOT: String = "got"
const CONTINUING: String = "continuing"
const REFRESHED: String = "refreshed"
const PARTLY_CURED: String = "partly_cured"
const LOST: String = "lost"

const CHANGE: String = "change"
const ALERT: String = "alert"
const STATUS: String = "status"
## The row under the player's portrait (CharacterEffects): where the good effects' state stands (ADR 0191).
const FRAME: String = "frame"
const NONE: String = "none"

const UNKNOWN_CLASS: String = "other"
const SIDES: PackedStringArray = ["good", "bad", "lock", "neutral"]

## effect name -> its row (class, critical, word, ...).
var effects: Dictionary[String, Dictionary] = {}
## class -> {about, state, side}.
var classes: Dictionary[String, Dictionary] = {}
## "class|phase|severity" -> place.
var rows: Dictionary[String, String] = {}
## The community table's name, in lowercase -> its seconds (only those with a timing).
var timings: Dictionary[String, float] = {}

func load_file(path: String) -> bool:
	var parsed: Dictionary = TypedRead.dict_of(JsonFile.read(path))
	if parsed.is_empty():
		push_warning("MessagePlaces: %s is missing or is not a JSON object; every message is shown nowhere of its own" % path)
		return false
	effects.clear()
	classes.clear()
	rows.clear()
	var named: Dictionary = TypedRead.dict(parsed, "effects")
	for key: Variant in named:
		effects[str(key)] = TypedRead.dict_of(named[key])
	var kinds: Dictionary = TypedRead.dict(parsed, "classes")
	for key: Variant in kinds:
		classes[str(key)] = TypedRead.dict_of(kinds[key])
	for row: Variant in TypedRead.arr(parsed, "rows"):
		var each: Dictionary = TypedRead.dict_of(row)
		rows[_key(TypedRead.text(each, "class"), TypedRead.text(each, "phase"), TypedRead.text(each, "severity", "any"))] = \
			TypedRead.text(each, "place", NONE)
	return true

static func _key(cls: String, phase: String, severity: String) -> String:
	return "%s|%s|%s" % [cls, phase, severity]

## The table's row of `name`: the name itself, else the longest effect name it begins with and a space ("mandos sleep
## for 89 days"); {} when it knows neither.
func effect_of(name: String) -> Dictionary:
	if effects.has(name):
		return effects[name]
	var best: String = ""
	for key: String in effects:
		if key.length() > best.length() and name.begins_with(key + " "):
			best = key
	return effects[best] if not best.is_empty() else {}

func class_of(name: String) -> String:
	return TypedRead.text(effect_of(name), "class", UNKNOWN_CLASS)

## Which side of the status line the effect stands on: good, bad, lock or neutral (its class's `side`).
func side_of(name: String) -> String:
	var side: String = TypedRead.text(TypedRead.dict_of(classes.get(class_of(name))), "side", "neutral")
	return side if side in SIDES else "neutral"

## Where the effect's lasting state stands: FRAME (the row under the portrait), STATUS (the troubles' column at the
## right edge) or NONE (its class's `state`; ADR 0191).
func state_of(name: String) -> String:
	return TypedRead.text(TypedRead.dict_of(classes.get(class_of(name))), "state", NONE)

## Whether `phase` of the effect is critical (the table's `critical` phases).
func critical(name: String, phase: String) -> bool:
	return phase in TypedRead.strings(effect_of(name), "critical")

## Where the moment `phase` of the effect is said: CHANGE, ALERT or NONE. A critical row wins over the ordinary one.
func place_of(name: String, phase: String) -> String:
	var cls: String = class_of(name)
	if critical(name, phase) and rows.has(_key(cls, phase, "critical")):
		return rows[_key(cls, phase, "critical")]
	return rows.get(_key(cls, phase, "any"), NONE)

## Whether the effect's word stands beside its icon (the table's `word`, FEAT.412's important ones); for a wound, when
## MUME's `severity` word is among its `word_when`.
func word(name: String, severity: String = "") -> bool:
	var row: Dictionary = effect_of(name)
	return TypedRead.flag(row, "word") or (not severity.is_empty() and severity in TypedRead.strings(row, "word_when"))

## Reads the community timings (data/ui/effect_timings.json's `effects`).
func load_timings(path: String) -> bool:
	var parsed: Dictionary = TypedRead.dict_of(JsonFile.read(path))
	timings.clear()
	var named: Dictionary = TypedRead.dict(parsed, "effects")
	for key: Variant in named:
		var seconds: float = TypedRead.num(TypedRead.dict_of(named[key]), "seconds", -1.0)
		if seconds > 0.0:
			timings[str(key).to_lower()] = seconds
	return not timings.is_empty()

## How long the effect lasts by the community table, in real seconds; -1 where it cites none or the effect is
## contested (ADR 0184: no countdown then).
func seconds_of(name: String) -> float:
	var row: Dictionary = effect_of(name)
	if TypedRead.flag(row, "contested"):
		return -1.0
	var key: String = TypedRead.text(row, "community", name).to_lower()
	return timings.get(key, -1.0)
