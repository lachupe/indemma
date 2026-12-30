class_name EffectBubbles
extends RefCounted

const EFFECTS: Dictionary = {
	"hungry": ["Hungry", ["hungry", "hunger"]],
	"thirsty": ["Thirsty", ["thirsty", "thirst"]],
	"blind": ["Blind", ["blind", "blinded"]],
	"poison": ["Poisoned", ["poison", "poisoned"]],
	"wound": ["Bleeding", ["bleeding"]],
	"snared": ["Snared", ["snared", "entangled"]],
	"slept": ["Asleep", ["slept"]],
}

var vitals: CharVitals
var sheet: CharSheet
var group: GroupState
var gate: SessionGate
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
		if from == "MUME's lines" and stat.get("condition") is Array and stat_age >= 0.0 and stat_age <= StatsBar.STALE \
				and sheet.now() - stat_age > needs_at(key):
			said = -1
		var aged: String = ""
		if said < 0:
			said = 0 if from == "MUME's lines" else said
			for word: String in EFFECTS[key][1]:
				if word in stat_words:
					said = 1
					aged = " (from your last stat, %s ago)" % CharAffects.span(stat_age)
					break
		if said == 1:
			found[key] = "%s%s" % [EFFECTS[key][0], aged]
	return found

func shown() -> Array:
	var now: Dictionary = current()
	var words: Array = []
	for key: String in EFFECTS:
		if now.has(key):
			words.append(word_of(key))
	return words

func word_of(key: String) -> String:
	return str(EFFECTS[key][0])

func needs_state(key: String) -> int:
	return sheet.needs.state(key) if sheet != null and sheet.needs != null else -1

func needs_at(key: String) -> float:
	return sheet.needs.told_at(key) if sheet != null and sheet.needs != null else -1.0

func own_member() -> Dictionary:
	return group.own_member() if group != null else {}
