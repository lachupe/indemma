# tier: fast
extends "res://tests/test_support.gd"


const DRAWING: String = "res://bake/rooms/map_buildings.gd"
const LOADING: Array[String] = ["res://bake/layout/rules_hash.gd", "res://bake/layout/space_rules_load.gd"]
const AFTER_MAX: int = 0

var failed: bool = false

func run() -> void:
	var paths: Dictionary[String, String] = {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		paths[str(entry["class"])] = str(entry["path"])
	var hashed_classes: Dictionary[String, bool] = {}
	for name: String in paths:
		if paths[name] in RulesHash.SOURCES:
			hashed_classes[name] = true
	check(RulesHash.SOURCES.size() == hashed_classes.size(), "each hashed script is a named class: %s" % [hashed_classes.keys()])
	check(not DRAWING in RulesHash.SOURCES, "MapBuildings, the roofs and eaves drawn, is not hashed")

	var named: Dictionary[String, bool] = {}
	var words: Dictionary[String, bool] = {}
	var word_call := RegEx.create_from_string("WordLists\\.(?:rx|pattern)\\(\"([^\"]+)\"\\)")
	var identifier := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9_]*\\b")
	var script_path := RegEx.create_from_string("res://[^\"']+\\.gd")
	var loaded: PackedStringArray = []
	for path: String in RulesHash.SOURCES:
		var code: String = code_of(FileAccess.get_file_as_string(path))
		for found: RegExMatch in script_path.search_all(uncommented(FileAccess.get_file_as_string(path))):
			if not found.get_string() in RulesHash.SOURCES:
				loaded.append(found.get_string())
		for found: RegExMatch in word_call.search_all(FileAccess.get_file_as_string(path)):
			words[found.get_string(1)] = true
		for found: RegExMatch in identifier.search_all(code):
			if paths.has(found.get_string()):
				named[found.get_string()] = true
	var found_code: String = code_of(FileAccess.get_file_as_string("res://bake/layout/found_layer.gd"))
	check(not found_code.contains("SpaceRules") and not found_code.contains("FoundReview"), "FoundLayer names neither SpaceRules nor the review")
	var undeclared: PackedStringArray = []
	for name: String in named:
		if not hashed_classes.has(name) and not RulesHash.RULE_READS.has(name):
			undeclared.append(name)
	check(undeclared.is_empty(), "every class the rules name is hashed or declared in RulesHash.RULE_READS: %s" % [undeclared])
	check(loaded.is_empty(), "every script the rules load by path is hashed: %s" % [loaded])
	var dead: PackedStringArray = []
	for name: String in RulesHash.RULE_READS:
		if not named.has(name):
			dead.append(name)
	check(dead.is_empty(), "every class RULE_READS declares is one the rules name: %s" % [dead])
	check(not named.has("MapBuildings") and not RulesHash.RULE_READS.has("MapBuildings"), "the rules do not name MapBuildings")
	var after: int = 0
	var kinds_known: bool = true
	for name: String in RulesHash.RULE_READS:
		kinds_known = kinds_known and RulesHash.RULE_READS[name] in ["input", "value", "after"]
		after += 1 if RulesHash.RULE_READS[name] == "after" else 0
	check(kinds_known, "each declared class is an input, a value or after the find")
	check(after <= AFTER_MAX, "no more classes outside the key than %d (ratchet to 0): %d" % [AFTER_MAX, after])
	var unlisted: PackedStringArray = []
	for key: String in words:
		if not key in RulesHash.RULE_WORDS:
			unlisted.append(key)
	check(unlisted.is_empty() and words.size() == RulesHash.RULE_WORDS.size(),
		"the word lists the rules read are RulesHash.RULE_WORDS: %s" % [unlisted])
	var constants: String = RulesHash.rules_constants()
	var patterns_keyed: bool = true
	for key: String in RulesHash.RULE_WORDS:
		patterns_keyed = patterns_keyed and constants.contains(WordLists.pattern(key))
	check(patterns_keyed, "their patterns are in the key")

	var root: String = test_path("rules_hash_tree") + "/"
	var copied: Array[String] = RulesHash.SOURCES.duplicate()
	copied.append(DRAWING)
	for path: String in copied:
		write(root, path, FileAccess.get_file_as_string(path))
	var real: String = RulesHash.code_ledger()
	check(real == RulesHash.RULES_CODE, "RulesHash.RULES_CODE is the rules' code ledger: set RULES_CODE = \"%s\" (and raise RULES_VERSION if what the rules find changed)" % real)
	check(hash_in(root) == real, "the copy has the ledger of the scripts")

	var map_rules: String = "res://bake/layout/space_rules_map.gd"
	var map_text: String = FileAccess.get_file_as_string(map_rules)
	write(root, map_rules, map_text.replace("## Whether a room is the inside of a building", "## Whether a room (said again) is the inside of a building"))
	check(hash_in(root) == real, "a comment's edit in a rule module leaves the hash")
	write(root, map_rules, map_text)
	var drawing: String = FileAccess.get_file_as_string(DRAWING)
	var eave: String = "func eave_reaches(beside: Vector3i, own: Array[Vector3i], frame: StringName = MapLayout.WORLD) -> bool:"
	check(drawing.contains(eave), "the fixture's eave function is there to edit")
	write(root, DRAWING, drawing.replace(eave, eave + "\n\tif own.is_empty():\n\t\treturn false") + "\nconst EAVE_OVERHANG: float = 0.25\n")
	check(hash_in(root) == real, "an eave's edit in MapBuildings leaves the hash (the day found.json went stale for one)")
	write(root, DRAWING, drawing)

	var loading_edit: bool = true
	for path: String in LOADING:
		var text: String = FileAccess.get_file_as_string(path)
		write(root, path, text + "\nconst LOADING_EDIT: int = 1\n")
		loading_edit = loading_edit and hash_in(root) == real
		write(root, path, text)
	check(loading_edit, "a code edit in RulesHash or SpaceRulesLoad leaves the hash")
	for name: String in ["RulesHash", "SpaceRulesLoad"]:
		check(not named.has(name), "the rules do not name %s" % name)

	var roofed: String = "return sky(i) == SKY_ROOFED"
	check(map_text.contains(roofed), "the fixture's building rule is there to edit")
	write(root, map_rules, map_text.replace(roofed, "return sky(i) != SKY_ROOFED"))
	check(hash_in(root) != real, "the building rule turned the other way is another hash")
	write(root, map_rules, map_text)
	var each_counts: bool = true
	for path: String in RulesHash.SOURCES:
		var text: String = FileAccess.get_file_as_string(path)
		write(root, path, text + "\nconst RULE_EDIT: int = 1\n")
		each_counts = each_counts and hash_in(root) != real
		write(root, path, text)
	check(each_counts, "a code edit in any hashed script is another hash")
	check(hash_in(root) == real, "and the copy put back hashes as before")
	var settings := RuleSettings.new()
	settings.city_rooms += 1
	check(RulesHash.stamp(settings) != RulesHash.stamp(), "a changed threshold is another stamp")
	check(RulesHash.stamp() == RulesHash.stamp(RuleSettings.new()) and RulesHash.stamp().length() == 32, "the stamp is the version and the values")
	print("Rules hash smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func hash_in(root: String) -> String:
	return RulesHash.code_ledger(root)

func write(root: String, path: String, text: String) -> void:
	var target: String = root + path.trim_prefix("res://")
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var out := FileAccess.open(target, FileAccess.WRITE)
	out.store_string(text)
	out.close()

static func uncommented(text: String) -> String:
	var kept: PackedStringArray = []
	for line: String in text.split("\n"):
		if not line.strip_edges().begins_with("#"):
			kept.append(line)
	return "\n".join(kept)

static func code_of(text: String) -> String:
	var strings := RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"|'(?:[^'\\\\\\n]|\\\\.)*'")
	var kept: PackedStringArray = []
	for line: String in strings.sub(text, "\"\"", true).split("\n"):
		kept.append(line.get_slice("#", 0))
	return "\n".join(kept)
