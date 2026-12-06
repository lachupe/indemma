# tier: fast
extends "res://tests/test_support.gd"

# RuleSettings (docs/current/map-knowledge.md, "The found layer", landing 1): the shipped data/world/rule_settings.json loads, holds
# exactly the built-in defaults (so that moving the thresholds out of code changed nothing), reaches the space rules
# and the layout through the catalogue, and is part of the space rules' cache key: a changed value is a new key.
# A missing or broken file is an error and the defaults stand in.
#
#   ./run.sh --headless --script tests/rule_settings_smoke.gd
#
# No map is needed. The broken file it makes is under user://, removed at the end.

## The word lists outside the digest (RuleSettings.opening_words: "Not in KEYS: a drawing rule"); FEAT.158's one-way kinds likewise.
const UNKEYED_WORDS: Array[String] = ["opening_words", "opening_away", "opening_far", "gap_words", "oneway_water", "oneway_chute",
	"oneway_slide", "oneway_drop", "oneway_magic", "oneway_guard", "oneway_growth", "oneway_arrival"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var shipped: RuleSettings = RuleSettings.load_file()
	var defaults := RuleSettings.new()
	check(shipped.error.is_empty() and shipped.source == RuleSettings.PATH,
		"The shipped file loads without a problem: %s" % shipped.error)
	check(shipped.digest() == defaults.digest(), "and holds exactly the built-in defaults")
	var differing: PackedStringArray = []
	var values: Dictionary = shipped.values()
	var built_in: Dictionary = defaults.values()
	for path: String in built_in:
		if values.get(path) != built_in[path] or typeof(values.get(path)) != typeof(built_in[path]):
			differing.append(path)
	check(differing.is_empty(), "value by value, to the last digit: %s" % [differing])
	check(shipped.vertical_scales[4] == 2.0 / 3.0 and shipped.vertical_scales[8] == 1.0 / 3.0,
		"the two thirds of the vertical scales are read back exactly")
	check(shipped.kinds.size() == 13 and shipped.kinds[0][0] == "dark tower" and shipped.kinds[12][0] == "shaft",
		"the kinds come in their order: %d" % shipped.kinds.size())
	var all_compile: bool = true
	for member: String in RuleSettings.PATTERNS:
		all_compile = all_compile and shipped.regex(member) != null and shipped.regex(member).is_valid()
	check(all_compile, "every word list compiles")
	check(shipped.regex("tower_hint").search("the old watchtower") != null and shipped.regex("tower_hint").search("a hovel") == null,
		"and reads as the words did")

	# A changed value is another digest, another key.
	var changed := RuleSettings.new()
	changed.space_cut = defaults.space_cut + 1
	check(changed.digest() != defaults.digest(), "A changed threshold changes the digest")
	var worded := RuleSettings.new()
	worded.camp_names = "\\b(?:camps?)\\b"
	check(worded.digest() != defaults.digest(), "and so does a changed word list")
	# ARCH.25: every word list the digest keys is in it, one by one; the ones it does not key are named, so a new list is
	# either keyed or listed here with its reason (the drawing's and the one-ways' words, no space rule: found.json's
	# check would call every layer stale if they joined the rules' hash).
	var keyed: Array = RuleSettings.KEYS.values()
	var unkeyed: PackedStringArray = []
	var every_word_counts: bool = true
	for member: String in RuleSettings.PATTERNS:
		if not member in keyed:
			unkeyed.append(member)
			continue
		var edited := RuleSettings.new()
		edited.set(member, str(edited.get(member)) + "|extra")
		every_word_counts = every_word_counts and edited.digest() != defaults.digest()
	check(every_word_counts, "a changed word list changes the digest, whichever it is")
	check(unkeyed == PackedStringArray(UNKEYED_WORDS), "the word lists the digest does not key are the named ones: %s" % [unkeyed])
	check(RulesHash.stamp(changed) != RulesHash.stamp(defaults)
		and RulesHash.stamp(shipped) == RulesHash.stamp(defaults)
		and RulesHash.stamp() == RulesHash.stamp(defaults),
		"The space rules' stamp holds the values: a changed one is a new stamp")
	# A comment's edit is no change of the rules; a code line's is.
	var script_a: String = test_path("rules_code_a.gd")
	var script_b: String = test_path("rules_code_b.gd")
	var script_c: String = test_path("rules_code_c.gd")
	for pair: Array in [[script_a, "# old doc\nvar x := 1\n\t## note\n"], [script_b, "# new doc, section\nvar x := 1\n\t## other note\n"],
			[script_c, "# old doc\nvar x := 2\n\t## note\n"]]:
		var out := FileAccess.open(str(pair[0]), FileAccess.WRITE)
		out.store_string(str(pair[1]))
		out.close()
	check(RulesHash.code_md5(script_a) == RulesHash.code_md5(script_b) and RulesHash.code_md5(script_a) != RulesHash.code_md5(script_c),
		"the rules' hash leaves comment lines out and keeps code lines")
	# A catalogue reads the shipped file; its layout and rules hold the catalogue's.
	var map := MapCatalogue.new()
	check(RuleSettings.of_map(map) != null and RuleSettings.of_map(map).source == RuleSettings.PATH and RuleSettings.of(map.layout) == RuleSettings.of_map(map)
		and SpaceRules.new(map, null).settings == RuleSettings.of_map(map),
		"A catalogue holds the settings it read, and its layout and rules read those")

	# A missing or a broken file is an error, and the defaults stand in.
	var path: String = "user://rule_settings_broken_%d.json" % OS.get_process_id()
	var missing: RuleSettings = RuleSettings.load_file("user://no_such_rule_settings.json")
	check(not missing.error.is_empty() and missing.source == "built-in defaults" and missing.digest() == defaults.digest(),
		"A missing file is an error, and the defaults stand in: %s" % missing.error)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{\"schema\": 1, \"space\": {\"cut\": \"ten\"}}")
	file.close()
	var broken: RuleSettings = RuleSettings.load_file(path)
	check(not broken.error.is_empty() and broken.source == "built-in defaults" and broken.space_cut == 10,
		"so is a broken one: %s" % broken.error)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Rule settings smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
