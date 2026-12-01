# tier: fast
extends "res://tests/test_support.gd"

# The Gag engines (FEAT.34; docs/adr/0001-gags-in-a-client-engine.md). Synthetic: no map, no MUME, no MMapper.
#   - GagRule turns the spec's syntax (`*`, `%w`, `%d`, `{a|b}`, `re:`, `\*`, a colour condition) into one regex each;
#   - GagIndex.analyse() (GDScript) and NativeGagIndex.analyse() (C++) read the same index keys off every regex;
#   - the two engines give the same rule for every line of a captured session, with the fixture's 5000 rules
#     (tests/fixtures/gags/, tools/gag_fixture.py), and again after removing some; and the same as trying every rule in
#     order, on a sample;
#   - the time per line with 5000 rules, both engines, printed; the C++ one must stay under 1 ms a line.
#
#   ./run.sh --headless --script tests/gag_engine_smoke.gd        (no map)

const RULES: String = "res://tests/fixtures/gags/rules_5000.txt"
const SESSION: String = "res://tests/fixtures/gags/session_lines.txt"
const BUDGET_US: float = 1000.0

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	syntax_checks()
	analyse_checks()
	parity_checks()
	end_test(1 if failed else 0)

## Whether `rule` (gags.txt syntax) matches `line` through its compiled regex.
func matches(rule: String, line: String) -> bool:
	var compiled: GagRule = GagRule.compile(rule)
	if not compiled.error.is_empty():
		return false
	return RegEx.create_from_string(compiled.regex).search(line) != null

func syntax_checks() -> void:
	check(GagRule.compile("You are hungry.").regex == "^You are hungry\\.$", "an exact line is its own text, escaped and anchored")
	check(matches("You are hungry.", "You are hungry.") and not matches("You are hungry.", "You are hungry. Very."), "an exact rule matches to the line's end")
	check(matches("You are *", "You are hungry.") and matches("You are *", "You are "), "a trailing * matches any rest")
	check(GagRule.compile("You are *").regex == "^You are ", "a trailing * leaves the end open")
	check(matches("You fl*s.", "You flees.") and matches("*arrives from the north.", "A large rat arrives from the north."),
		"* inside a word and across words")
	check(matches("%w tells you *", "Gandalf tells you 'hi'") and not matches("%w tells you *", "The old man tells you 'hi'"),
		"%w is exactly one word")
	check(matches("You have %d gold.", "You have 120 gold.") and not matches("You have %d gold.", "You have some gold."), "%d is a number")
	check(matches("The {orc|troll} leaves north.", "The troll leaves north.") and not matches("The {orc|troll} leaves north.", "The elf leaves north."),
		"{a|b} is one of these")
	check(matches("re:^The \\w+ (?:arrives|leaves)", "The rat arrives from the east.") and matches("re:rat", "rat food"),
		"re: is a raw regex, anchored at the start")
	check(not matches("re:rat", "A rat"), "a raw regex is anchored at the line's start too")
	check(matches("2 \\* 3 = 6", "2 * 3 = 6") and not matches("2 \\* 3 = 6", "2 x 3 = 6"), "\\* is a star itself")
	check(matches("100% sure", "100% sure") and matches("{a.b|c}", "a.b") and not matches("{a.b|c}", "axb"), "% and . stay text")
	var coloured: GagRule = GagRule.compile("%w tells you * @ $1=bold")
	check(coloured.error.is_empty() and coloured.condition == "$1=bold" and coloured.colour.size() == 1
		and coloured.regex.begins_with("^(?<c1>\\S+) tells you "), "a colour condition names a placeholder's group: %s" % coloured.regex)
	var worded: GagRule = GagRule.compile("You are hungry. @ hungry.=yellow, are=red+bold")
	check(worded.error.is_empty() and worded.colour.size() == 2 and "(?<c1>hungry\\.)" in worded.regex and "(?<c2>are)" in worded.regex,
		"a colour condition names a word of the rule: %s" % worded.regex)
	check(GagRule.compile("Say hi @ mom").condition.is_empty() and GagRule.compile("Say hi @ mom").pattern == "Say hi @ mom",
		"a tail that is no condition stays the rule's text")
	check(not GagRule.compile("x @ $3=bold").error.is_empty() and not GagRule.compile("x @ y=bold").error.is_empty(),
		"a condition on a part the rule does not have is an error")
	check(not GagRule.compile("re:(unclosed").error.is_empty() and not GagRule.compile("").error.is_empty(), "a broken regex and an empty rule are errors")

func analyse_checks() -> void:
	var cases: Dictionary = {
		"^You are hungry\\.$": [GagIndex.KIND_EXACT, "You are hungry."],
		"^You are ": [GagIndex.KIND_WORD, "You"],
		"^\\S+ tells you .*$": [GagIndex.KIND_WORD, "tells"],
		"^You fl.*s\\.$": [GagIndex.KIND_WORD, "You"],
		"^.*arrives from the north\\.$": [GagIndex.KIND_WORD, "from"],
		"^(?:a|b) leaves$": [GagIndex.KIND_WORD, "leaves"],
		"^a|b$": [GagIndex.KIND_GENERAL, ""],
		"^x+ y?$": [GagIndex.KIND_GENERAL, ""],
		"^A [abc] B$": [GagIndex.KIND_WORD, "A"],
		"^Ab{2} c d$": [GagIndex.KIND_WORD, "c"],
		"^(?:rat)": [GagIndex.KIND_GENERAL, ""],
	}
	var native: bool = LineRuleList.load_native().is_empty()
	check(native, "the C++ engine loads: %s" % LineRuleList.load_native())
	for regex: String in cases:
		var found: Array = GagIndex.analyse(regex)
		check(found == cases[regex], "analyse(%s) = %s" % [regex, found])
		if native:
			var native_found: Array = ClassDB.class_call_static(&"NativeGagIndex", &"analyse", regex)
			check(native_found == found, "and the C++ analyse() agrees: %s" % [native_found])

func parity_checks() -> void:
	if not LineRuleList.load_native().is_empty():
		return
	var rules: Array[String] = []
	var parsed := LineRuleList.new()
	parsed.parse(FileAccess.get_file_as_string(RULES))
	for rule: Dictionary in parsed.rules():
		rules.append(str(rule["regex"]))
	parsed.free()
	check(rules.size() == 5000 and not "" in rules, "the fixture's 5000 rules all compile")
	var lines: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(SESSION).split("\n", false):
		lines.append(LineStart.clean(line))
	# Analysis agrees on every one.
	var differ: int = 0
	var kinds: Array[int] = [0, 0, 0]
	for regex: String in rules:
		var found: Array = GagIndex.analyse(regex)
		kinds[int(found[0])] += 1
		if found != ClassDB.class_call_static(&"NativeGagIndex", &"analyse", regex):
			differ += 1
	check(differ == 0, "the two analyse() agree on all 5000 rules (%d exact, %d by word, %d general)" % kinds)
	var script_engine := GagIndex.new()
	var native_engine: Object = ClassDB.instantiate(&"NativeGagIndex")
	for id: int in rules.size():
		script_engine.add_rule(id, rules[id])
		native_engine.call(&"add_rule", id, rules[id])
	check(script_engine.rule_count() == 5000 and int(native_engine.call(&"rule_count")) == 5000, "both engines hold 5000 rules")
	var script_ids: PackedInt64Array = []
	var native_ids: PackedInt64Array = []
	var started: int = Time.get_ticks_usec()
	for line: String in lines:
		script_ids.append(script_engine.match_line(line))
	var script_us: float = float(Time.get_ticks_usec() - started) / lines.size()
	started = Time.get_ticks_usec()
	for line: String in lines:
		native_ids.append(int(native_engine.call(&"match_line", line)))
	var native_us: float = float(Time.get_ticks_usec() - started) / lines.size()
	var gagged: int = 0
	for id: int in native_ids:
		if id >= 0:
			gagged += 1
	check(script_ids == native_ids, "both engines give the same rule for all %d session lines (%d gagged)" % [lines.size(), gagged])
	check(gagged > lines.size() / 10 and gagged < lines.size(), "a fair share of the session is gagged: %d of %d" % [gagged, lines.size()])
	# Brute force on a sample: every rule in order, the first match.
	var brute: Array[RegEx] = []
	for regex: String in rules:
		brute.append(RegEx.create_from_string(regex))
	var wrong: int = 0
	for index: int in range(0, lines.size(), 15):
		var expected: int = -1
		for id: int in brute.size():
			if brute[id].search(lines[index]) != null:
				expected = id
				break
		if expected != native_ids[index]:
			wrong += 1
			if wrong <= 3:
				push_error("line %d %s: brute %d, engine %d" % [index, lines[index], expected, native_ids[index]])
	check(wrong == 0, "the engine's answer is the first rule in order that matches, on a sample of %d lines" % ceili(lines.size() / 15.0))
	# Removing rules: both still agree, and a removed rule matches nothing any more.
	for id: int in range(0, rules.size(), 7):
		script_engine.remove_rule(id)
		native_engine.call(&"remove_rule", id)
	var after_script: PackedInt64Array = []
	var after_native: PackedInt64Array = []
	var removed_hit: int = 0
	for line: String in lines:
		var a: int = script_engine.match_line(line)
		after_script.append(a)
		after_native.append(int(native_engine.call(&"match_line", line)))
		if a >= 0 and a % 7 == 0:
			removed_hit += 1
	check(after_script == after_native and removed_hit == 0, "after removing every 7th rule both agree, and no removed rule matches")
	print("gag engine: 5000 rules, %d lines: C++ %.1f us a line, GDScript %.1f us a line" % [lines.size(), native_us, script_us])
	check(native_us < BUDGET_US, "the C++ engine stays under %d us a line with 5000 rules: %.1f us" % [int(BUDGET_US), native_us])
	# The worst case: lines no rule matches, every candidate tried (each session line behind a word no rule has).
	var misses: PackedStringArray = []
	for line: String in lines:
		misses.append("Zqx " + line)
	started = Time.get_ticks_usec()
	var missed: int = 0
	for line: String in misses:
		if int(native_engine.call(&"match_line", line)) < 0:
			missed += 1
	var miss_native_us: float = float(Time.get_ticks_usec() - started) / misses.size()
	started = Time.get_ticks_usec()
	for line: String in misses:
		script_engine.match_line(line)
	var miss_script_us: float = float(Time.get_ticks_usec() - started) / misses.size()
	print("gag engine, lines no rule matches (%d of %d): C++ %.1f us a line, GDScript %.1f us a line" % [missed, misses.size(), miss_native_us, miss_script_us])
	check(miss_native_us < BUDGET_US, "and under %d us a line where nothing matches: %.1f us" % [int(BUDGET_US), miss_native_us])
