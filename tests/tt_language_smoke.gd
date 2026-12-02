# tier: fast
extends "res://tests/test_support.gd"

# The client language's reader from GDScript (FEAT.457 slice 2, ADR 0214): TtLanguage, the binding in
# native/mumecore_godot (src/tt_language.cpp) of indemma-libs mumeproto's TtScript and TtKeys. No map. read() turns
# tt++ text into rule records, classes and diagnostics with their lines; a pattern's regex runs in Godot's RegEx and
# fills the arguments its group_args name; normalize_key() gives webcockpit's key names (the old `Keypad 8` too);
# check_verb() refuses an Indemma verb named like a tt++ one. The calls go through ClassDB, so the test skips where
# libmumecore_godot.so is not built (tools/build_native.sh --only=mumecore_godot).
#
#   ./run.sh --headless --script tests/tt_language_smoke.gd

var failed: bool = false

const TEXT: String = """#nop The doors: a tt++ file as MUME Cockpit writes it.
#class {doors} {open}
#action {^%1 unlocks the %2.} {#variable {tmpdoor} {%2}} {4}
#gag {^You are hungry.}
#class {doors} {close}
#alias {gt} {tell group %0}
#variable {pack} {backpack}
#macro {Keypad 8} {north}
#macro {Alt+Left} {#turn left}
#macro {Double Left on mob} {#target $mob}
#action {^{[0-9]+ broken}} {say oops}
#class {open} {nonsense}
"""

func run() -> void:
	if not ClassDB.class_exists(&"TtLanguage"):
		print("tt_language_smoke: skipped: TtLanguage is not there (libmumecore_godot.so not built with the reader)")
		end_test(0)
		return
	reading()
	keys()
	verbs()
	print("tt_language_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func call_tt(method: StringName, argument: String) -> Variant:
	return ClassDB.class_call_static(&"TtLanguage", method, argument)

func reading() -> void:
	var read: Dictionary = call_tt(&"read", TEXT)
	var rules: Array = read.get("rules", [])
	check_eq(rules.size(), 8, "eight rules are read")
	var by_kind: Dictionary = {}
	for rule: Dictionary in rules:
		by_kind[str(rule["kind"]) + " " + str(rule["name"])] = rule
	var unlocks: Dictionary = by_kind.get("action ^%1 unlocks the %2.", {})
	check(not unlocks.is_empty(), "the action is read by its pattern: %s" % [by_kind.keys()])
	if not unlocks.is_empty():
		check_eq(unlocks["group"], "doors", "in its class")
		check_eq(unlocks["commands"], "#variable {tmpdoor} {%2}", "its commands kept as written")
		check_eq(unlocks["priority"], 4.0, "its priority")
		check_eq(unlocks["line"], 3, "its line")
		check(unlocks["enabled"], "on")
		var pattern: Dictionary = unlocks["patterns"][0]
		check_eq(pattern["kind"], "text", "a text pattern")
		check(pattern["anchor_start"] and not pattern["anchor_end"], "anchored at the start only")
		check_eq(pattern["max_arg"], 2, "two arguments")
		check_eq(pattern["literal"], " unlocks the ", "the prefilter's literal")
		var regex := RegEx.create_from_string(str(pattern["regex"]))
		check(regex != null and regex.is_valid(), "the regex compiles in Godot: %s" % pattern["regex"])
		var found: RegExMatch = regex.search("The dwarf unlocks the door.") if regex != null else null
		check(found != null, "and matches a line")
		var group_args: PackedInt32Array = pattern["group_args"]
		# group_args[i] is the argument group i fills; index 0 is the whole match.
		if found != null and group_args.size() == 3:
			var args: Dictionary = {}
			for index: int in range(1, group_args.size()):
				args[group_args[index]] = found.get_string(index)
			check_eq(args, {1: "The dwarf", 2: "door"}, "its groups fill %1 and %2")
		else:
			check(false, "the whole match and two groups: %s" % [group_args])
	check_eq(by_kind.get("gag ^You are hungry.", {}).get("group", "?"), "doors", "the gag in the class too")
	check_eq(by_kind.get("alias gt", {}).get("commands", ""), "tell group %0", "the alias")
	check_eq(by_kind.get("variable pack", {}).get("value", ""), "backpack", "the variable")
	check_eq(by_kind.get("alias gt", {}).get("group", "?"), "", "the class closed before the alias")
	var north: Dictionary = by_kind.get("macro Keypad 8", {})
	check(not north.is_empty() and north["patterns"][0]["kind"] == "key" and north["patterns"][0]["key"] == "Numpad8",
		"a macro's key is canonical: %s" % [north.get("patterns", [])])
	var click: Dictionary = by_kind.get("macro Double Left on mob", {})
	check(not click.is_empty() and click["patterns"][0]["key"] == "", "a click is kept for the client, no key")
	var classes: Array = read.get("classes", [])
	check(classes.size() >= 1 and classes[0]["name"] == "doors" and not classes[0]["open"], "the class, closed at the end: %s" % [classes])
	var severities: Dictionary = {}
	for said: Dictionary in read.get("diagnostics", []):
		severities[int(said["line"])] = str(said["severity"])
		check(not str(said["message"]).is_empty(), "a diagnostic says why")
	check_eq(severities.get(12, ""), "warning", "an unknown #class option warns at its line")
	check_eq(severities.get(10, ""), "info", "the click is noted at its line")
	var broken: Dictionary = call_tt(&"read", "#alias {a} {say {unclosed}\n#alias {b} {c}")
	var errors: int = 0
	for said: Dictionary in broken.get("diagnostics", []):
		errors += 1 if said["severity"] == "error" else 0
	check(errors >= 1, "an unclosed brace is an error: %s" % [broken.get("diagnostics", [])])
	check_eq(call_tt(&"read", "").get("rules", null), [], "an empty text reads no rules")

func keys() -> void:
	for pair: Array in [["Keypad 8", "Numpad8"], ["Alt+Left", "Alt+ArrowLeft"],
			["F5", "F5"], ["ctrl+shift+a", "Ctrl+Shift+A"], ["\\eOp", "Numpad0"], ["Double Left on mob", ""]]:
		check_eq(call_tt(&"normalize_key", pair[0]), pair[1], "the key %s" % pair[0])

func verbs() -> void:
	check_eq(call_tt(&"check_verb", "window"), "", "#window may be an Indemma verb")
	check(not str(call_tt(&"check_verb", "action")).is_empty(), "#action may not: it is tt++'s")
	check(not str(call_tt(&"check_verb", "act")).is_empty(), "nor #act, a prefix of a tt++ command")
