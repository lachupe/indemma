# tier: fast
extends "res://tests/test_support.gd"

# The space rules' hash keys what the rules decide, not whole files (ARCH.16): found.json records it, and
# FoundLayer.check() says "rules changed" when the code's differs. Before, the hash took MapBuildings' whole file, and
# an eave's fix in it marked found.json stale with no answer changed. The contract:
#
# - The hashed scripts (RulesHash.SOURCES) name in their code no project class but each other and those RULE_READS
#   declares, with how the key covers it: a new reach of the rules fails here until it is hashed or declared, so the
#   hash cannot go silently stale. MapBuildings (drawing) is neither. Every word list the rules read is in RULE_WORDS,
#   and its pattern is in the key.
# - On a copy of the scripts (a fixture under user://): a code edit of any rule module, a rule turned the other way,
#   a changed threshold change the hash; a comment edit, and any edit of MapBuildings' drawing, do not.
#
#   ./run.sh --headless --script tests/rules_hash_smoke.gd
#
# No map is needed. The fixture is under user://, removed at the end.

## The drawing script whose edits once made found.json stale: the rules must not name it, and it is not hashed.
const DRAWING: String = "res://src/shared/map/map_buildings.gd"
## The scripts that hold the hash and load the result (the cache, found.json's reading, the ids adopted): not rules, so
## not hashed, and the rules name neither.
const LOADING: Array[String] = ["res://src/shared/map/rules_hash.gd", "res://src/shared/map/space_rules_load.gd"]
## How many classes RULE_READS may declare "after" (keyed by found_fresh_smoke's re-run, not the hash): none. The ids,
## naming and shape code the rules call is in the hashed SpaceIds and RoomKey.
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

	# What the hashed code names: each a hashed class or a declared one.
	var named: Dictionary[String, bool] = {}
	var words: Dictionary[String, bool] = {}
	var word_call := RegEx.create_from_string("WordLists\\.(?:rx|pattern)\\(\"([^\"]+)\"\\)")
	var identifier := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9_]*\\b")
	for path: String in RulesHash.SOURCES:
		var code: String = code_of(FileAccess.get_file_as_string(path))
		for found: RegExMatch in word_call.search_all(FileAccess.get_file_as_string(path)):
			words[found.get_string(1)] = true
		for found: RegExMatch in identifier.search_all(code):
			if paths.has(found.get_string()):
				named[found.get_string()] = true
	# The cycle FoundLayer <-> SpaceRules is gone (ARCH.16): the file's format names no rules, the review is a tool's.
	var found_code: String = code_of(FileAccess.get_file_as_string("res://src/shared/map/found_layer.gd"))
	check(not found_code.contains("SpaceRules") and not found_code.contains("FoundReview"), "FoundLayer names neither SpaceRules nor the review")
	var undeclared: PackedStringArray = []
	for name: String in named:
		if not hashed_classes.has(name) and not RulesHash.RULE_READS.has(name):
			undeclared.append(name)
	check(undeclared.is_empty(), "every class the rules name is hashed or declared in RulesHash.RULE_READS: %s" % [undeclared])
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

	# A fixture: the hashed scripts and MapBuildings, copied.
	var root: String = test_path("rules_hash_tree") + "/"
	var copied: Array[String] = RulesHash.SOURCES.duplicate()
	copied.append(DRAWING)
	for path: String in copied:
		write(root, path, FileAccess.get_file_as_string(path))
	var real: String = RulesHash.code_ledger()
	check(real == RulesHash.RULES_CODE, "RulesHash.RULES_CODE is the rules' code ledger: set RULES_CODE = \"%s\" (and raise RULES_VERSION if what the rules find changed)" % real)
	check(hash_in(root) == real, "the copy has the ledger of the scripts")

	# Not a rule change: a comment in a rule module, a drawing edit in MapBuildings.
	var map_rules: String = "res://src/shared/map/space_rules_map.gd"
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

	# Not a rule change either: code in the cache and found-loading scripts (a threshold of the cache, a reading of
	# found.json), which are not hashed, and the rules name neither.
	var loading_edit: bool = true
	for path: String in LOADING:
		var text: String = FileAccess.get_file_as_string(path)
		write(root, path, text + "\nconst LOADING_EDIT: int = 1\n")
		loading_edit = loading_edit and hash_in(root) == real
		write(root, path, text)
	check(loading_edit, "a code edit in RulesHash or SpaceRulesLoad leaves the hash")
	for name: String in ["RulesHash", "SpaceRulesLoad"]:
		check(not named.has(name), "the rules do not name %s" % name)

	# A rule change: the building rule turned around, and a code edit in each rule module.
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

## The ledger of the scripts as the fixture under `root` holds them.
func hash_in(root: String) -> String:
	return RulesHash.code_ledger(root)

## Writes `text` as `path` (res://...) under `root`.
func write(root: String, path: String, text: String) -> void:
	var target: String = root + path.trim_prefix("res://")
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	var out := FileAccess.open(target, FileAccess.WRITE)
	out.store_string(text)
	out.close()

## A script's code without its strings and comments, where a class's name in a word or a note is no reach of it.
static func code_of(text: String) -> String:
	var strings := RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"|'(?:[^'\\\\\\n]|\\\\.)*'")
	var kept: PackedStringArray = []
	for line: String in strings.sub(text, "\"\"", true).split("\n"):
		kept.append(line.get_slice("#", 0))
	return "\n".join(kept)
