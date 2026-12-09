# tier: fast
extends "res://tests/test_support.gd"

# WordLists (ARCH.25): the drawing's word lists in data/vocab/room_words.json, compiled once at class load. Held here: every list
# compiles, a list is the same object on every ask, every key a script names is in the file and every key of the file is named
# by a script (a typo would otherwise be a rule that never matches, said once at run time), and a missing key never matches.
#
#   ./run.sh --headless --script tests/word_lists_smoke.gd
#
# No map is needed.

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func scripts_under(dir: String, out: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		scripts_under(dir.path_join(sub), out)
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd") or file.ends_with(".py"):
			out.append(dir.path_join(file))

func run() -> void:
	var keys: Array[String] = WordLists.keys()
	check(keys.size() > 80, "the file holds the lists: %d" % keys.size())
	var bad: PackedStringArray = []
	for key: String in keys:
		var rx: RegEx = WordLists.rx(key)
		if not rx.is_valid() or WordLists.pattern(key) != rx.get_pattern() or rx.get_pattern().is_empty() or WordLists.rx(key) != rx:
			bad.append(key)
	check(bad.is_empty(), "every list compiles, is not empty and is one object: %s" % [bad])
	var named: Dictionary[String, bool] = {}
	var found := RegEx.create_from_string("(?:WordLists|words)\\.(?:rx|pattern)\\(\"([^\"]+)\"\\)")
	var quoted := RegEx.create_from_string("[\"']([a-z_]+\\.[A-Z][A-Z_]*)[\"']")
	var built := RegEx.create_from_string("\"([a-z_]+\\.(?:[A-Z]+_)?)\" \\+")
	var paths := PackedStringArray()
	for root_dir: String in ["res://src", "res://bake", "res://tools"]:
		scripts_under(root_dir, paths)
	for path: String in paths:
		if path == "res://src/shared/map/word_lists.gd":
			continue
		var text: String = FileAccess.get_file_as_string(path)
		for one: RegExMatch in found.search_all(text):
			named[one.get_string(1)] = true
		for one: RegExMatch in quoted.search_all(text):
			if one.get_string(1) in keys:
				named[one.get_string(1)] = true
		for one: RegExMatch in built.search_all(text):
			for key: String in keys:
				if key.begins_with(one.get_string(1)):
					named[key] = true
	var missing: PackedStringArray = []
	for key: String in named:
		if not key in keys:
			missing.append(key)
	var unused: PackedStringArray = []
	for key: String in keys:
		if not named.has(key):
			unused.append(key)
	check(missing.is_empty(), "every key a script names is in the file: %s" % [missing])
	check(unused.is_empty(), "every list in the file is named by a script: %s" % [unused])
	var never: RegEx = WordLists.rx("no_such_file.NO_SUCH_LIST")
	check(never.search("the quick brown fox") == null and never.search("") == null, "a missing list matches nothing")
	print("Word lists smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
