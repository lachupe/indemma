# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func scripts_under(dir: String, extension: String, out: PackedStringArray) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		scripts_under(dir.path_join(sub), extension, out)
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == extension:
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
	var found := RegEx.create_from_string("WordLists\\.(?:rx|pattern)\\(\"([^\"]+)\"\\)")
	var quoted := RegEx.create_from_string("[\"']([a-z_]+\\.[A-Z][A-Z_]*)[\"']")
	var joined := RegEx.create_from_string("rx\\(\"([a-z_]+\\.)\" \\+ (\\w+)\\) for (\\w+) in \\(([^)]*)\\)")
	var part := RegEx.create_from_string("\"([A-Z][A-Z_]*)\"")
	var paths := PackedStringArray()
	scripts_under("res://src", "gd", paths)
	scripts_under("res://tools/found_gd", "gd", paths)
	scripts_under("res://bake", "py", paths)
	for path: String in paths:
		if path == "res://src/shared/map/word_lists.gd":
			continue
		for one: RegExMatch in found.search_all(FileAccess.get_file_as_string(path)):
			named[one.get_string(1)] = true
		for one: RegExMatch in quoted.search_all(FileAccess.get_file_as_string(path)):
			if one.get_string(1) in keys:
				named[one.get_string(1)] = true
		for one: RegExMatch in joined.search_all(FileAccess.get_file_as_string(path)):
			if one.get_string(2) == one.get_string(3):
				for name: RegExMatch in part.search_all(one.get_string(4)):
					named[one.get_string(1) + name.get_string(1)] = true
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
