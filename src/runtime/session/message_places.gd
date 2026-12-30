class_name MessagePlaces
extends RefCounted

const PATH: String = "res://data/ui/message_places.json"
## The community table's timings (ADR 0184): defaults for a countdown, never the game's word.
const TIMINGS_PATH: String = "res://data/ui/effect_timings.json"

const GOT: String = "got"
const CONTINUING: String = "continuing"
const REFRESHED: String = "refreshed"
const PARTLY_CURED: String = "partly_cured"
const LOST: String = "lost"

const STATUS: String = "status"
## The row under the player's portrait (CharacterEffects): where the good effects' state stands (ADR 0191).
const FRAME: String = "frame"
const NONE: String = "none"

const MOMENT_CLASS: String = "event"
const UNKNOWN_CLASS: String = "other"
const SIDES: PackedStringArray = ["good", "bad", "lock", "neutral"]

## effect name -> its row (class, critical, word, ...).
var effects: Dictionary[String, Dictionary] = {}
## class -> {about, state, side}.
var classes: Dictionary[String, Dictionary] = {}
## The community table's name, in lowercase -> its seconds (only those with a timing).
var timings: Dictionary[String, float] = {}
var early: Dictionary[String, bool] = {}

func load_file(path: String) -> bool:
	var parsed: Dictionary = TypedRead.dict_of(JsonFile.read(path))
	if parsed.is_empty():
		push_warning("MessagePlaces: %s is missing or is not a JSON object; every message is shown nowhere of its own" % path)
		return false
	effects.clear()
	classes.clear()
	var named: Dictionary = TypedRead.dict(parsed, "effects")
	for key: Variant in named:
		effects[str(key)] = TypedRead.dict_of(named[key])
	var kinds: Dictionary = TypedRead.dict(parsed, "classes")
	for key: Variant in kinds:
		classes[str(key)] = TypedRead.dict_of(kinds[key])
	return true

func known_name(name: String) -> String:
	if effects.has(name):
		return name
	var best: String = ""
	for key: String in effects:
		if key.length() > best.length() and name.begins_with(key + " "):
			best = key
	return best

func effect_of(name: String) -> Dictionary:
	return effects.get(known_name(name), {})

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

func reaction_id(name: String, phase: String) -> String:
	var known: String = known_name(name)
	var named: String = Reactions.part(known if not known.is_empty() else name)
	var cls: String = class_of(name)
	if cls == MOMENT_CLASS:
		return Reactions.PART.join(["moment", named, phase])
	return Reactions.PART.join(["effect", cls, phase, named])

## Whether the effect's word stands beside its icon (the table's `word`, FEAT.412's important ones); for a wound, when
## MUME's `severity` word is among its `word_when`.
func word(name: String, severity: String = "") -> bool:
	var row: Dictionary = effect_of(name)
	return TypedRead.flag(row, "word") or (not severity.is_empty() and severity in TypedRead.strings(row, "word_when"))

## Reads the community timings (data/ui/effect_timings.json's `effects`).
func load_timings(path: String) -> bool:
	var parsed: Dictionary = TypedRead.dict_of(JsonFile.read(path))
	timings.clear()
	early.clear()
	var named: Dictionary = TypedRead.dict(parsed, "effects")
	for key: Variant in named:
		var seconds: float = TypedRead.num(TypedRead.dict_of(named[key]), "seconds", -1.0)
		if TypedRead.flag(TypedRead.dict_of(named[key]), "ends_early_when_hit"):
			early[str(key).to_lower()] = true
		if seconds > 0.0:
			timings[str(key).to_lower()] = seconds
	return not timings.is_empty()

## How long the effect lasts by the community table, in real seconds; -1 where it cites none or the effect is
## contested (ADR 0184: no countdown then).
func seconds_of(name: String) -> float:
	var row: Dictionary = effect_of(name)
	if TypedRead.flag(row, "contested"):
		return -1.0
	return timings.get(community_name(name), -1.0)

func community_name(name: String) -> String:
	return TypedRead.text(effect_of(name), "community", name).to_lower()

func ends_early(name: String) -> bool:
	return early.has(community_name(name))
