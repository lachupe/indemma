# tier: fast
extends "res://tests/test_support.gd"

var sent: Array[String] = []
var bad: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func engine() -> CommandEngine:
	var made := CommandEngine.new()
	made.send = func(text: String) -> void: sent.append(text)
	made.said.connect(func(text: String, is_bad: bool) -> void:
		if is_bad:
			bad.append(text))
	made.game_var = func(asked: String) -> Variant: return "42" if asked == "gmcp.Char.Vitals.hp" else null
	return made

func typed(made: CommandEngine, line: String) -> Array[String]:
	sent.clear()
	bad.clear()
	made.run_typed(line)
	return sent

func value(made: CommandEngine, text: String) -> String:
	made.vars.erase("out")
	typed(made, "#var out=(%s)" % text)
	return str(made.vars.get("out", ""))

func sums() -> void:
	var made: CommandEngine = engine()
	made.vars["n"] = "4"
	made.vars["mob"] = "an orc"
	made.vars["none"] = ""
	made.vars["half"] = "3.5"
	var wanted: Dictionary[String, String] = {
		"$n + 1": "5", "2 + 3 * 4": "14", "(2 + 3) * 4": "20", "10 - 3 - 2": "5", "7 / 2": "3", "-7 / 2": "-3", "7 / 2.0": "3.5",
		"7 % 4": "3", "0.1 + 0.2 == 0.3": "1", "-$n": "-4", "2 * -3": "-6", "!0": "1", "!$n": "0", "1 - 1": "0", "0 * -1": "0",
		"$n > 3 && $n < 5": "1", "$n > 4 || $n == 1": "0", "1 || 0 && 0": "1", "$n >= 4": "1", "$n <= 3": "0", "$n != 4": "0",
		"$mob == \"an orc\"": "1", "$mob == 'An orc'": "0", "\"$mob!\"": "an orc!", "$gmcp.Char.Vitals.hp + 1": "43", "${n}+1": "5",
		"6 / 2.0 / 4": "0.75", "$half / 2": "1.75", "9007199254740 * 2": "18014398509480", "$none < 5": "0", "$none >= 5": "0", "$none + 1": "", "-$none": "", "1 / $none": "",
		"$none == 0": "0", "$none == \"\"": "1", "!($none >= 5)": "1",
		"0 && $nobody": "0", "1 || $nobody": "1", "$n == 4.0": "1", "$n": "4",
	}
	for text: String in wanted:
		check_eq(value(made, text), wanted[text], "(%s)" % text)
		check(bad.is_empty(), "(%s) says nothing: %s" % [text, bad])
	for text: String in ["$nobody + 1", "1 / 0", "1 % 0", "$mob + 1", "$mob < 3", "1 +", "* 2", "1 2", "$n = 4 4 +", "\"a\" + 1",
			"999999999999999 * 999999999999999", "$gmcp.Nothing + 1", "(1 + 2"]:
		typed(made, "#if (%s) say yes;#else say no" % text)
		check(sent.is_empty() and bad.size() == 1, "(%s) is one notice and runs nothing: %s %s" % [text, sent, bad])
	typed(made, "#if (" + "(".repeat(300) + "1" + ")".repeat(300) + ") say yes")
	check(sent.is_empty() and bad.size() == 1, "an endless sum is refused: %s" % [bad])

func text_stays() -> void:
	var made: CommandEngine = engine()
	made.vars["n"] = "4"
	for text: String in ["(very tired)", "(don't)", "(a) and (b)", "(1) of 2", ":-)", "(", "()"]:
		typed(made, "#var out=" + text)
		check(bad.is_empty() and made.vars["out"] == text, "%s stays text: %s %s" % [text, made.vars["out"], bad])
	typed(made, "#var out={(5)}")
	check(made.vars["out"] == "(5)", "braces keep a number in brackets: %s" % made.vars["out"])
	typed(made, "#var out=(you are $n)")
	check(made.vars["out"] == "(you are 4)", "text still takes its variables: %s" % made.vars["out"])
	made.vars["out"] = "old"
	typed(made, "#var out=(1 +);say after")
	check(made.vars["out"] == "old" and bad.size() == 1 and sent.is_empty(), "a sum with a mistake sets nothing: %s" % [bad])
	var file := InputProfile.new()
	check(file.read_text("#var n=(1 + 2)\n", "t").is_empty() and file.vars["n"] == "(1 + 2)", "a file's starting value is taken as written")

func values_are_data() -> void:
	var made: CommandEngine = engine()
	for held: String in ["orc) || (1", "\"", "'", "a;say hacked", "$n", "${n", "{", "}", "1 == 1", "#else"]:
		made.vars["mob"] = held
		typed(made, "#if ($mob == \"orc\") say hit;#else say miss")
		check(sent == ["say miss"] and bad.is_empty(), "a value of %s is only a value: %s %s" % [held, sent, bad])
		typed(made, "#var copy=($mob)")
		check(made.vars["copy"] == held, "and is copied whole: %s" % made.vars["copy"])
		sent.clear()
		made.run_rule("action x", "#if (\"$1\" == $mob) say same", {"1": held})
		check(sent == ["say same"], "%s in quotes too: %s %s" % [held, sent, bad])

func branches() -> void:
	var made: CommandEngine = engine()
	var wanted: Dictionary[String, Array] = {
		"#if (0) say a": [],
		"#if (1) say a;say b": ["say a", "say b"],
		"#if (0) say a;say b": ["say b"],
		"#if (0) say a;#else say b": ["say b"],
		"#if (1) say a;#else say b": ["say a"],
		"#if (0) {say a;say b};#else {say c;say d};say e": ["say c", "say d", "say e"],
		"#if (1) {#if (0) say a;#else say b};#else say c": ["say b"],
		"#if (0) {#if (0) say a;#else say b};#else say c": ["say c"],
		"#if (0) #if (1) say a;#else say b": [],
		"#if (1) #if (0) say a;#else say b": ["say b"],
		"#if (0) say a;#else #if (0) say b;#else say c": ["say c"],
		"#if (0) say a;#else #if (1) say b;#else say c": ["say b"],
		"#if (1) say a;#else #if (1) say b;#else say c": ["say a"],
		"#if (1) {\n  say a\n}\n# a comment\n#else {\n  say b\n}": ["say a"],
		"#if (0) {\n  say a\n}\n# a comment\n#else {\n  say b\n}": ["say b"],
	}
	for line: String in wanted:
		typed(made, line)
		check_eq(sent, wanted[line], line)
		check(bad.is_empty(), "%s says nothing: %s" % [line, bad])
	for line: String in ["#else say a", "say_nothing;#else say a", "#if (1) #print a;#print b;#else say a", "#if 1 say a", "#if (1)", "#if (1 say a",
			"#if (0) #print a;#else", "#if (1) {say a", "#if (1) {say a} say b", "#if (1) say a #else say b", "#if (1) #print a;#else #print b;#else say c"]:
		typed(made, line)
		check(bad.size() == 1 and "say a" not in sent and "say c" not in sent, "%s is one notice: %s %s" % [line, sent, bad])
	typed(made, "#alias greet={#if (\"$1\" == \"\") say hello;#else say hello $1}")
	check(typed(made, "greet") == ["say hello"] and typed(made, "greet Kili") == ["say hello Kili"], "an alias tells whether it was given a word")
	check(made.variables_of("#if ($a > 1) {say $b};#else say $c") == PackedStringArray(["b", "c"]), "what a line's commands read is found inside its branches")

func by_hand() -> void:
	var made: CommandEngine = engine()
	var seen: Array[bool] = []
	made.handlers["probe"] = func(_args: String, _context: Dictionary) -> void:
		made.run("#print nested")
		seen.append(made.by_hand)
	typed(made, "#probe")
	made.run("#probe")
	check(seen == [true, false], "a nested run leaves by_hand as it was: %s" % [seen])
	made.handlers.clear()

func files() -> void:
	var body: String = "#if ($1 > 3) {say a;say b};#else say c"
	var one := InputProfile.new()
	check(one.read_text("#alias pick=%s\n#action >hurt You lose $1 points.={%s}\n" % [body, body], "t").is_empty(), "a file takes a rule that holds #if and #else")
	var again := InputProfile.new()
	check(again.read_text(one.all_text(), "t").is_empty(), "what is written reads clean")
	check(one.aliases["pick"] == body and again.aliases["pick"] == body, "and the body is unchanged: %s" % again.aliases["pick"])

func run() -> void:
	sums()
	text_stays()
	values_are_data()
	branches()
	by_hand()
	files()
	end_test()
