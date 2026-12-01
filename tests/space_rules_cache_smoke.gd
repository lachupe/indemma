# tier: fast
extends "res://tests/test_support.gd"

# The space rules' cache keeps several results per map (TODO FIX.2, docs/current/world-streaming.md, "The window"): results of two
# versions of the rules for one map, written in turn, are both read back; past SpaceRulesLoad.CACHE_FILES for one
# map the least recently used goes, a file read counting as used; another map's file is left alone.
#
#   ./run.sh --headless --script tests/space_rules_cache_smoke.gd
#
# No map is needed. It writes to a directory of its own under user://, removed at the end.

var failed: bool = false

func _initialize() -> void: call_deferred("run")

## A result under `key`, with one entry that names it.
static func result(key: String) -> SpaceRules:
	var rules := SpaceRules.new(null, null)
	rules.key = key
	rules.entries[StringName(key)] = {"rule": "test", "rooms": [key]}
	return rules

## Whether the file for `key` is there and reads back as written.
static func reads_back(key: String) -> bool:
	var rules := SpaceRules.new(null, null)
	rules.key = key
	return SpaceRulesLoad.read_cache(rules) and rules.source == "cache" and rules.entries.has(StringName(key))

func files_of(dir: String, prefix: String) -> int:
	var count: int = 0
	for name: String in DirAccess.get_files_at(dir):
		if name.begins_with(prefix):
			count += 1
	return count

func run() -> void:
	# A test's results lie in a folder of the code's own (run.sh's INDEMMA_CODE_KEY, TODO T.15).
	var key: String = OS.get_environment(SpaceRulesLoad.CODE_KEY)
	check(key.is_empty() or SpaceRulesLoad.default_cache_dir() == "%s/%s" % [SpaceRulesLoad.CACHE_DIR, key],
		"the rules' cache is the code's own folder: %s for %s" % [SpaceRulesLoad.default_cache_dir(), key])
	var kept_dir: String = SpaceRulesLoad.cache_dir
	var dir: String = "user://test_space_rules_cache_%d" % OS.get_process_id()
	SpaceRulesLoad.cache_dir = dir
	var map: String = "aaaaaaaaaaaaaaaaaaaaaaaa"
	var main_rules: String = "%s-%d-111111111111-ffffffffffff" % [map, RulesHash.RULES_VERSION]
	var other_rules: String = "%s-%d-222222222222-ffffffffffff" % [map, RulesHash.RULES_VERSION]
	var other_map: String = "bbbbbbbbbbbbbbbbbbbbbbbb-%d-111111111111-ffffffffffff" % RulesHash.RULES_VERSION
	SpaceRulesLoad.write_cache(result(other_map))
	SpaceRulesLoad.write_cache(result(main_rules))
	SpaceRulesLoad.write_cache(result(other_rules))
	check(reads_back(main_rules), "the first rules' result is still read after the second rules' run for the same map")
	check(reads_back(other_rules), "the second rules' result is read back")
	SpaceRulesLoad.write_cache(result(main_rules))
	check(reads_back(main_rules) and reads_back(other_rules), "both are still read after the first rules run again")
	# Least recently used: v0 and v1 oldest, v1 then written over by nobody, v0 read later, so v1 goes first.
	var versions: Array[String] = []
	for k: int in range(SpaceRulesLoad.CACHE_FILES + 1):
		versions.append("%s-%d-%012d-ffffffffffff" % [map, RulesHash.RULES_VERSION, k])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s.bin" % [dir, main_rules]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s.bin" % [dir, other_rules]))
	SpaceRulesLoad.write_cache(result(versions[0]))
	SpaceRulesLoad.write_cache(result(versions[1]))
	OS.delay_msec(1100)
	for k: int in range(2, SpaceRulesLoad.CACHE_FILES):
		SpaceRulesLoad.write_cache(result(versions[k]))
	OS.delay_msec(1100)
	check(reads_back(versions[0]), "the oldest result is read")
	OS.delay_msec(1100)
	SpaceRulesLoad.write_cache(result(versions[SpaceRulesLoad.CACHE_FILES]))
	check(files_of(dir, map) == SpaceRulesLoad.CACHE_FILES, "a map keeps CACHE_FILES results (%d)" % files_of(dir, map))
	check(reads_back(versions[0]), "a result read lately is kept")
	check(not reads_back(versions[1]), "the least recently used result goes")
	check(reads_back(versions[SpaceRulesLoad.CACHE_FILES]), "the newest result is kept")
	check(reads_back(other_map), "another map's result is left alone")
	for name: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s" % [dir, name]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	SpaceRulesLoad.cache_dir = kept_dir
	print("Space rules cache smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
