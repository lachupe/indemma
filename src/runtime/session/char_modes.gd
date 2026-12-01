class_name CharModes
extends Node

# The character's standing modes and movement states (TODO 11.7), read off MUME's GMCP `Char.Vitals`,
# which is MUME's prompt in structured form and reaches the client unchanged through MMapper
# (mume.org/help/gmcp_char; the study in handover-files/todo-handover-session/prompt-gmcp-study.md):
#
#     sneak         null off, "s" on but blocked just now, "S" sneaking      (prompt S / s)
#     climb         null off, "c" or "C" climbing (prompt c / C); shown as plain "Climb", the modes not
#                   told apart (the user, 2026-09-30: "Go with the normal or old climb, mark it as just climb")
#     swim          bool, trying to swim                                     (prompt W)
#     ride, ridden  bool                                                     (prompt R / r)
#     hidden        bool, in a hiding place                                  (prompt H)
#     spell-effort  "quick", "fast", "normal", "careful", "thorough"         (prompt S1..S5)
#     mood          "wimpy", "prudent", "normal", "brave", "aggressive", "berserk" (prompt M1..M6)
#     mount-moves   the mount's moves word ("rested", "slow", ...)
#     alertness     "normal", "careful", ..., "paranoid" (the whole list and its order not seen yet); kept here
#                   for its serial, which the alertness badge waits on (ModeBadges, TODO 8.5)
#
# GMCP sends what changed: a key absent from a frame is unchanged, and null clears it. A key MUME has
# never sent is unknown, never off: the stats bar (StatsBar) shows it as unknown rather than guessing.
# Each key keeps when it last arrived (for the freshness dot) and a serial that goes up with every
# frame that carries it, which is how a button that sent a command knows MUME has answered.
#
# Not verified live (the study's list): whether MUME sends these keys while the matching prompt field
# is off, whether the login frame carries every key or only those not at their default, and the
# spell-effort order. (Which `climb` value the "normal" mode gives no longer matters: any value is "on".)

signal changed(key: String)

const PACKAGE: String = Protocol.CHAR_VITALS
const KEYS: PackedStringArray = ["sneak", "climb", "swim", "ride", "ridden", "hidden", "spell-effort",
	"mood", "mount-moves", "alertness"]
## MUME's spellcasting efforts in its prompt's order, S1 to S5, as `change spellcasting` takes them.
const SPELL_EFFORTS: PackedStringArray = ["quick", "fast", "normal", "careful", "thorough"]
## MUME's moods in its prompt's order, M1 on, as `change mood` takes them.
const MOODS: PackedStringArray = ["wimpy", "prudent", "normal", "brave", "aggressive", "berserk"]

## What `change` sets, by the word after it (MUME's own: `change mood`, `change spellcasting`, `change alertness`,
## `change wimpy`), and the key the answer comes back under (Char.Vitals; the wimpy by CharSheet).
const CHANGES: Dictionary[String, String] = {"mood": "mood", "spellcasting": "spell-effort", "alertness": "alertness",
	"wimpy": "wimpy"}
## The client's shorter names for them (`#change cast quick`, `#change alert paranoid`).
const CHANGE_NAMES: Dictionary[String, String] = {"cast": "spellcasting", "effort": "spellcasting", "alert": "alertness"}

## The setting a `change` line sets, as MUME reads it, abbreviations included (`cha mo agg`): [key, value], the value
## the whole word where it is one of the known ones (MOODS, SPELL_EFFORTS) and as typed otherwise; [] for any other line.
## FEAT.413: every way such a line goes (typed, an alias, a key, a button) makes the HUD wait for MUME's answer.
static func change_of(line: String) -> Array[String]:
	var words: PackedStringArray = line.strip_edges().to_lower().split(" ", false)
	if words.size() < 3 or words[0].length() < 3 or not "change".begins_with(words[0]):
		return []
	var setting: String = setting_of(words[1])
	if setting.is_empty():
		return []
	return [CHANGES[setting], word_of(setting, words[2])]

## The `change` setting a word names, abbreviated or by the client's names; "" for none.
static func setting_of(word: String) -> String:
	var said: String = word.strip_edges().to_lower()
	if CHANGE_NAMES.has(said):
		return CHANGE_NAMES[said]
	if said.length() < 2:
		return ""
	for setting: String in CHANGES:
		if setting.begins_with(said):
			return setting
	return ""

## The whole word a value's abbreviation stands for among a setting's known values, else the value as given.
static func word_of(setting: String, value: String) -> String:
	var known: PackedStringArray = MOODS if setting == "mood" else SPELL_EFFORTS if setting == "spellcasting" else PackedStringArray()
	for word: String in known:
		if word.begins_with(value):
			return word
	return value

## Key -> the value as last stated (null included: cleared).
var values: Dictionary = {}
## Key -> when it last arrived, in seconds since the engine started.
var received_at: Dictionary = {}
## Key -> how many frames have carried it. Kept through clear(), so that a wait still sees it rise.
var serials: Dictionary = {}

var _link: MumeLink = null

func _init() -> void:
	name = "CharModes"

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	PackageRouter.of(link).on(PACKAGE, receive)

func receive(package: String, payload: Variant) -> void:
	if package != PACKAGE or not payload is Dictionary:
		return
	var fields: Dictionary = payload
	var at: float = now()
	for key: String in KEYS:
		if not fields.has(key):
			continue
		values[key] = fields[key]
		received_at[key] = at
		serials[key] = int(serials.get(key, 0)) + 1
		changed.emit(key)

## Whether MUME has said anything of `key`, null included.
func known(key: String) -> bool:
	return values.has(key)

## 1 yes, 0 no (false or null), -1 unknown, for `swim`, `ride`, `ridden` and `hidden`.
func flag(key: String) -> int:
	if not values.has(key):
		return -1
	var said: Variant = values[key]
	if said is bool:
		return 1 if said else 0
	if said is float or said is int:
		return 1 if float(said) != 0.0 else 0
	if said is String:
		return 0 if (said as String).is_empty() else 1
	return 0

## "on" (S), "blocked" (s: on, but not possible just now), "off" (null), or "" while unknown.
func sneak_state() -> String:
	if not values.has("sneak"):
		return ""
	var said: Variant = values["sneak"]
	if said is String and said == "S":
		return "on"
	if said is String and said == "s":
		return "blocked"
	if said is bool and said:
		return "on"
	return "off"

## "on" (c or C: MUME's climbing modes are not told apart, the user's decision of 2026-09-30), "off"
## (null), or "" while unknown.
func climb_state() -> String:
	if not values.has("climb"):
		return ""
	var said: Variant = values["climb"]
	if (said is String and not (said as String).is_empty()) or (said is bool and said):
		return "on"
	return "off"

## A word key (`spell-effort`, `mood`, `mount-moves`, `alertness`) in lowercase, or "" while unknown or cleared.
func word(key: String) -> String:
	var said: Variant = values.get(key)
	return (said as String).to_lower() if said is String else ""

## Seconds since `key` last arrived, or -1 while it never has.
func age(key: String) -> float:
	if not received_at.has(key):
		return -1.0
	return maxf(0.0, now() - float(received_at[key]))

## How many frames have carried `key`: a button that sent a command waits for this to go up.
func serial(key: String) -> int:
	return int(serials.get(key, 0))

## The link went away or the character left the game: nothing observed outlives it.
func clear() -> void:
	values.clear()
	received_at.clear()
	changed.emit("")

## Seconds from anywhere: the session's clock where SessionReaders.use_clock() gave one.
var clock: Callable = Callable()

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0
