class_name EffectBubbles
extends RefCounted

# The character's troubles as the live flags tell them: where each is read from and which source wins. It was a
# row of small bubbles in the band's right corner (TODO 11.7 second pass, 8.10; the user, 2026-09-30: "effects
# like thirsty, hungry, blind, wounds (accumulated) may be placed on top of the stats bar, like bubbles"); since
# 2026-10-02 it draws nothing: the troubles are words at the right end of the effects strip in the status line
# (EffectsStrip, src/runtime/hud/effects_strip.gd; the user: "I wanted to 'bubble up' the negative effects on the right
# side and keep them there"), and this is the one place that says which of them are on.
#
#     Hungry  Thirsty  Blind  Poisoned  Bleeding  Snared  Asleep  Wounds 3
#
# Read from what the client already has, the livest first:
#   - for hungry and thirsty, MUME's own lines (CharSheet.needs, CharNeeds, FIX.188): up on "You are hungry.",
#     down on eating or drinking. Group's member carries the two keys too, but MUME sends them at login and not
#     again, so its value counts over the lines only where it changed after them (a Group.Update that says so),
#     and a `stat` newer than the line that lists its `condition` decides;
#   - the player's own member of GMCP Group (`type` "you"): the affects MMapper's group panel shows,
#     true or false (GroupState.AFFECTS: blind, poison, wound, hungry, thirsty, snared, slept);
#   - GMCP Char.Vitals, where it carries the same key (CharVitals.flag(); not seen live);
#   - the last `stat` (MMapper.Char.Stat): its `condition` words ("hungry", "thirsty") and `affects`
#     ("hunger", "thirst"), only while younger than StatsBar.STALE, since nothing says when they end;
#   - the wounds of the last `stat` or `info`, counted, each listed in what current() says of them.
# The effects CharAffects tracks (poison, blindness, sleep, hunger, thirst and the rest of data/ui/affects.json's
# bad ones) are the strip's to add: it shows one word where a flag here and an effect there say the same thing,
# and a live no from the group or Char.Vitals (live()) takes that word down. Bleeding and Snared are no state
# there at all (MUME does not say when they end). Out of the game nothing is on. tests/effect_bubbles_smoke.gd.

## Key -> [the word, what the sheet's words for it are], in the order shown() gives them.
const EFFECTS: Dictionary = {
	"hungry": ["Hungry", ["hungry", "hunger"]],
	"thirsty": ["Thirsty", ["thirsty", "thirst"]],
	"blind": ["Blind", ["blind", "blinded"]],
	"poison": ["Poisoned", ["poison", "poisoned"]],
	"wound": ["Bleeding", ["bleeding"]],
	"snared": ["Snared", ["snared", "entangled"]],
	"slept": ["Asleep", ["slept"]],
}
## The key of the wounds' count, which is no flag.
const WOUNDS: String = "wounds"

var vitals: CharVitals
var sheet: CharSheet
var group: GroupState
var gate: SessionGate
## key -> when the player's own Group member last changed it (sheet's clock): a value that changed after a need
## line is newer than it; one only ever sent at login is not.
var group_changed_at: Dictionary = {}

func bind(character_vitals: CharVitals, character_sheet: CharSheet, group_state: GroupState, session_gate: SessionGate) -> void:
	vitals = character_vitals
	sheet = character_sheet
	group = group_state
	gate = session_gate
	group_changed_at.clear()
	if group != null and not group.member_updated.is_connected(_on_member_updated):
		group.member_updated.connect(_on_member_updated)

func _on_member_updated(_id: int, member: Dictionary, changed: PackedStringArray) -> void:
	if not GroupState.is_you(member):
		return
	for key: String in changed:
		group_changed_at[key] = sheet.now() if sheet != null else Time.get_ticks_msec() / 1000.0

func playing() -> bool:
	return gate != null and gate.playing()

## What the live sources say of a flag, the group's own member before Char.Vitals: [1, 0 or -1 for nothing said,
## the source's name].
func live(key: String) -> Array:
	var me: Dictionary = own_member()
	var lines: int = needs_state(key)
	if lines >= 0 and not (me.has(key) and me[key] is bool and float(group_changed_at.get(key, -1.0)) > needs_at(key)):
		return [lines, "MUME's lines"]
	if me.has(key) and me[key] is bool:
		return [1 if me[key] else 0, "group (GMCP)"]
	if vitals != null and vitals.flag(key) >= 0:
		return [vitals.flag(key), Protocol.CHAR_VITALS]
	return [-1, ""]

## What is on the character now: key -> the line that says where it came from.
func current() -> Dictionary:
	var found: Dictionary = {}
	if not playing():
		return found
	var stat: Dictionary = sheet.section("stat") if sheet != null else {}
	var stat_age: float = sheet.age("stat") if sheet != null else -1.0
	var stat_words: PackedStringArray = []
	if stat_age >= 0.0 and stat_age <= StatsBar.STALE:
		for list: String in ["condition", "affects"]:
			if stat.get(list) is Array:
				for word: Variant in stat[list]:
					stat_words.append(str(word).to_lower().strip_edges())
	for key: String in EFFECTS:
		var told: Array = live(key)
		var said: int = told[0]
		var from: String = told[1]
		# A stat newer than the need line that lists its condition decides.
		if from == "MUME's lines" and stat.get("condition") is Array and stat_age >= 0.0 and stat_age <= StatsBar.STALE \
				and sheet.now() - stat_age > needs_at(key):
			said = -1
		if said < 0:
			said = 0 if from == "MUME's lines" else said
			for word: String in EFFECTS[key][1]:
				if word in stat_words:
					said = 1
					from = "your last stat, %s ago" % StatsBar.span(stat_age)
					break
		if said == 1:
			found[key] = "%s (from %s)" % [EFFECTS[key][0], from]
	var wounds: Array = wound_list()
	if not wounds.is_empty():
		found[WOUNDS] = "Wounds (%s):\n%s" % [wounds_source(), "\n".join(PackedStringArray(wounds.map(func(w: Variant) -> String: return "- " + str(w))))]
	return found

## The words of what is on the character now, in EFFECTS' order with the wounds last: "Hungry", "Wounds 3".
func shown() -> Array:
	var now: Dictionary = current()
	var words: Array = []
	for key: String in EFFECTS:
		if now.has(key):
			words.append(word_of(key))
	if now.has(WOUNDS):
		words.append(word_of(WOUNDS))
	return words

## A key's word: the flag's, or the wounds with their count.
func word_of(key: String) -> String:
	return "Wounds %d" % wound_list().size() if key == WOUNDS else str(EFFECTS[key][0])

## What MUME's need lines say of a key: 1, 0, or -1 for nothing said (CharSheet.needs).
func needs_state(key: String) -> int:
	return sheet.needs.state(key) if sheet != null and sheet.needs != null else -1

func needs_at(key: String) -> float:
	return sheet.needs.told_at(key) if sheet != null and sheet.needs != null else -1.0

## The player's own member of the group ("you"), or {}.
func own_member() -> Dictionary:
	return group.own_member() if group != null else {}

## The wounds of the newest `stat` or `info`.
func wound_list() -> Array:
	if sheet == null:
		return []
	var part: String = wounds_part()
	var list: Variant = sheet.section(part).get("wounds") if not part.is_empty() else null
	return list if list is Array else []

func wounds_part() -> String:
	var best: String = ""
	var best_age: float = -1.0
	for part: String in ["stat", "score"]:
		if sheet.section(part).get("wounds") is Array:
			var age: float = sheet.age(part)
			if age >= 0.0 and (best_age < 0.0 or age < best_age):
				best = part
				best_age = age
	return best

func wounds_source() -> String:
	var part: String = wounds_part()
	return "from your last %s, %s ago" % ["stat" if part == "stat" else "info", StatsBar.span(sheet.age(part))]
