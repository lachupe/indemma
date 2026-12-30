# tier: fast
extends "res://tests/test_support.gd"

# ProtocolFrames against the golden frames (ARCH.29): every builder that has a golden frame in
# tests/fixtures/protocol_frames/ (ARCH.4, indemma-libs mumeproto/tests/golden/frontend/) is called with that frame's own values
# and must give its key set and value types, nested objects and the first element of a list included. A key a
# builder drops, adds or types differently fails here; the optional-field rules are pinned beside them.
#
#   ./run.sh --headless --script tests/protocol_frames_contract_smoke.gd        (no map)

const FRAMES_DIR: String = "res://tests/fixtures/protocol_frames"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	contract()
	optional_rules()
	vocabulary()
	end_test(1 if failed else 0)

func check_failed(condition: bool, message: String) -> void:
	check(condition, message)
	if not condition:
		failed = true

## The golden payload of `package`; where the GUI and the core fill it differently (FEAT.423 5c), the core-host case,
## the one without MMapper's map, as ProtocolFrames builds it.
func golden(package: String) -> Dictionary:
	var path: String = "%s/%s.json" % [FRAMES_DIR, package]
	if not FileAccess.file_exists(path):
		path = "%s/%s.core-host.json" % [FRAMES_DIR, package]
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check_failed(parsed is Dictionary, "%s.json is a frame" % package)
	return (parsed as Dictionary).get("payload", {}) if parsed is Dictionary else {}

## The frame as the wire carries it: through JSON, so that whole numbers are floats as the golden's are.
func on_wire(entry: Array) -> Dictionary:
	return JSON.parse_string(JSON.stringify(entry[1]))

## The differences of `built` from `want`: keys missing, keys not in the golden, and types that differ, by path.
func differences(built: Variant, want: Variant, path: String) -> Array[String]:
	var found: Array[String] = []
	if typeof(built) != typeof(want):
		found.append("%s: type %s, golden %s" % [path, type_string(typeof(built)), type_string(typeof(want))])
	elif built is Dictionary:
		var have: Dictionary = built
		var golden_keys: Dictionary = want
		for key: Variant in golden_keys:
			if not have.has(key):
				found.append("%s.%s missing" % [path, key])
			else:
				found.append_array(differences(have[key], golden_keys[key], "%s.%s" % [path, key]))
		for key: Variant in have:
			if not golden_keys.has(key):
				found.append("%s.%s not in the golden" % [path, key])
	elif built is Array and not (built as Array).is_empty() and not (want as Array).is_empty():
		found.append_array(differences((built as Array)[0], (want as Array)[0], path + "[0]"))
	return found

func against_golden(package: String, built: Array, state: String = "") -> void:
	check_failed(built[0] == package, "%s: the builder names its package" % package)
	var found: Array[String] = differences(on_wire(built), golden(package + state), package)
	check_failed(found.is_empty(), "%s: key set and types as the golden frame%s" % [package, "" if found.is_empty() else ": " + "; ".join(found)])

func contract() -> void:
	against_golden("MMapper.Combat.Event", ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BLOW,
		"You pound the one-eyed orc's left arm extremely hard and shatter it.", {"outcome": "hit", "actor": "you",
		"effect": "shatter", "part": "left arm", "severity": "extremely hard", "target": "the one-eyed orc", "verb": "pound"}))
	against_golden("MMapper.Session.State", ProtocolFrames.session_state({"game": "playing"}))
	against_golden("MMapper.Char.Level", ProtocolFrames.char_level(56, {"xp": 45370716, "neededXp": 1029284, "tp": 271013,
		"neededTp": 0}, "MMXP 56 45,370,716 1,029,284 271,013 0"))
	against_golden("MMapper.Question.State", ProtocolFrames.question_state(3, "Are you sure you want to leave retirement?", ["yes", "no"]), ".open")
	against_golden("MMapper.Question.State", ProtocolFrames.question_state(3), ".closed")
	against_golden("MMapper.Account.Reply", ProtocolFrames.account_reply("prompt", "Account>"))
	against_golden("MMapper.Account.Chars", ProtocolFrames.account_chars("dmitry", [ProtocolFrames.account_char("Porien", "")]))
	against_golden("MMapper.Xml.Element", ProtocolFrames.xml_element("hit", "combat", "A dirty uruk barely slashes your body.",
		{"attributes": {"dir": "north"}, "children": [ProtocolFrames.xml_payload("character", "entity", "A dirty uruk")]}))
	against_golden("MMapper.Room.Contents", ProtocolFrames.room_contents({"serverId": 812345},
		[ProtocolFrames.room_object(0, "A wooden chest stands in the corner.", {"container": true, "keyword": "chest",
			"state": {"open": false, "locked": true, "known": 1790000000}})]))

## What the producer leaves out when a line said nothing for it.
func optional_rules() -> void:
	var quiet_blow: Dictionary = on_wire(ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BLOW, "t", {"actor": "", "outcome": "miss"}))
	check_failed(not quiet_blow.has("actor") and not quiet_blow.has("phase") and not quiet_blow.has("severity"),
		"a combat event sends actor, phase and severity only when not empty")
	check_failed(quiet_blow.get("outcome") == "miss", "and a blow always its outcome")
	var death: Dictionary = on_wire(ProtocolFrames.combat_event(Protocol.COMBAT_KIND_DEATH, "t", {"actor": "x"}))
	check_failed(not death.has("outcome"), "an outcome only for a blow")
	var stat: Dictionary = on_wire(ProtocolFrames.char_stat({"condition": [], "ob": 5}))
	check_failed(stat.has("affects") and stat.has("wounds") and stat.has("text") and not stat.has("condition") and not stat.has("db"),
		"Char.Stat: affects, wounds and text always, condition and the numbers when given")
	var burden: Dictionary = on_wire(ProtocolFrames.char_burden(114))
	check_failed(burden.has("pounds") and burden.has("text") and not burden.has("word"), "Char.Burden: the word only when not empty")
	var reply: Dictionary = on_wire(ProtocolFrames.account_reply("wait", "x"))
	check_failed(not reply.has("seconds") and not reply.has("command"), "Account.Reply: seconds and command only when given")
	var element: Dictionary = on_wire(ProtocolFrames.xml_element("a", "b", "c"))
	check_failed(element.size() == 3, "Xml.Element: no direction, attributes, children or truncated when there are none")
	var output: Dictionary = on_wire(ProtocolFrames.terminal_output("x"))
	check_failed(output.has("format") and output.has("encoding") and output.get("goAhead") == false, "Terminal.Output: format, encoding, goAhead")

## Every package a builder names is of the vocabulary, and a combat kind is one of MMapper's.
func vocabulary() -> void:
	var vocab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/protocol/protocol_vocab.json"))
	var known: Dictionary[String, bool] = {}
	for package: Dictionary in vocab["packages"]:
		known[str(package["name"])] = true
	var kinds: Dictionary[String, bool] = {}
	for entry: Dictionary in vocab["enums"]["CombatKindEnum"]:
		kinds[str(entry["wire"])] = true
	var built: Array[Array] = [ProtocolFrames.terminal_output("x"), ProtocolFrames.session_state(), ProtocolFrames.xml_element("a", "b", "c"),
		ProtocolFrames.room_contents({"serverId": 1}, []), ProtocolFrames.char_stat(), ProtocolFrames.char_score(),
		ProtocolFrames.char_burden(1), ProtocolFrames.char_level(1), ProtocolFrames.account_menu([]),
		ProtocolFrames.account_chars("a", []), ProtocolFrames.account_reply("wait", "x"), ProtocolFrames.char_name("x"),
		ProtocolFrames.char_vitals({}), ProtocolFrames.char_status_vars({}), ProtocolFrames.group_set([]),
		ProtocolFrames.group_update({}), ProtocolFrames.room_chars_set([]), ProtocolFrames.room_chars_add({}),
		ProtocolFrames.room_chars_remove(1), ProtocolFrames.room_chars_update(1, {}),
		ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BLOW, "x")]
	for entry: Array in built:
		check_failed(known.has(str(entry[0])), "%s is a package of the vocabulary" % entry[0])
	for kind: String in [Protocol.COMBAT_KIND_BLOW, Protocol.COMBAT_KIND_FLEE, Protocol.COMBAT_KIND_BASH, Protocol.COMBAT_KIND_DEATH,
			Protocol.COMBAT_KIND_CAST]:
		check_failed(kinds.has(kind), "combat kind %s is in CombatKindEnum" % kind)
	check_failed(not kinds.has("start"), "CombatKindEnum has no `start` (hud_probe used to send one)")
