class_name RulesHash
extends RefCounted

# The space rules' stamp (ARCH.16): RULES_VERSION and the values the rules read (rules_constants()). found.json records
# it, the rules' cache keys on it, and FoundLayer.check() says "rules changed" when it differs. RULES_CODE is a ledger of
# the scripts in SOURCES that makes a forgotten version bump a failing test. tests/rules_hash_smoke.gd holds the contract.

## The scripts whose code decides what the rules find (ARCH.16), and no drawing script (MapBuildings was, unread, and an
## eave's fix made found.json stale): a code change in one is a new key, as is one of the values in rules_constants().
const SOURCES: Array[String] = ["res://src/shared/map/space_rules.gd", "res://src/shared/map/space_rules_map.gd",
	"res://src/shared/map/space_rules_frames.gd", "res://src/shared/map/space_rules_finds.gd", "res://src/shared/map/sky_rule.gd",
	"res://src/shared/map/room_words.gd", "res://src/shared/map/space_ids.gd", "res://src/shared/map/room_key.gd",
	"res://src/shared/map/found_family.gd", "res://src/shared/map/space_kind.gd"]

## Every other class the rule modules name in code, and how the key covers it (tests/rules_hash_smoke.gd fails on one not
## here): "input" keyed apart (map hash, fingerprint(), layout_inputs, digest), "value" in rules_constants() (with RULE_WORDS,
## the word lists they read). Every rule code the rules call is hashed: none is read "after" the key any longer.
const RULE_READS: Dictionary[String, String] = {"MapCatalogue": "input", "MapOverlay": "input", "MapLayout": "input",
	"RuleSettings": "input", "Grid": "value", "WordLists": "value", "Vocab": "value"}

const RULE_WORDS: Array[String] = ["space_rules_map.DEATH_FIRE", "space_rules_map.DEATH_WATER", "space_rules_map.DEATH_FALL",
	"found_family.PERCH_WORDS", "found_family.CAVE_WORDS", "found_family.DEN_WORDS", "found_family.PATCH_WORDS", "found_family.BUILDING_WORDS",
	"space_kind.VILLAGE_NAMES", "space_kind.TOWN_NAMES"]

## Raised by hand when a rule's output changes (what the rules find on a map, or what the stored spaces hold). Part of
## found.json's stamp and of the rules' cache key. RULES_CODE below only reminds: tests/rules_hash_smoke.gd fails when the
## rule code is not the ledger, and found_fresh_smoke fails when the output moved with this number as stored.
const RULES_VERSION: int = 13

## The ledger: code_ledger() of SOURCES as last committed. An edit of rule code that leaves RULES_CODE as it is fails
## tests/rules_hash_smoke.gd, which says the new value; a comment, rename or refactor then only updates this line, and a
## change of output also raises RULES_VERSION. No script is read at run time: an export and the editor agree by construction.
const RULES_CODE: String = "0a9780d70c2df2c596d4200ae8fdb9b7"

## found.json's "rules" stamp: RULES_VERSION and the values the rules read from elsewhere (rules_constants()). It is no
## hash of source files, so an edit that changes no output leaves found.json as it is.
static func stamp(settings: RuleSettings = null) -> String:
	return ("%d|%s" % [RULES_VERSION, rules_constants(settings)]).md5_text()

## The rules' cache key part: the stamp and the ledger, so that any code edit misses a cached result once.
static func cache_key(settings: RuleSettings = null) -> String:
	return (stamp(settings) + RULES_CODE).md5_text()

## What the code of SOURCES comes to now (code_md5 of each, in SOURCES order, without paths so that a move is no change),
## read from the scripts under `root` (a test's copy); a script that is not there counts as missing. Tests only.
static func code_ledger(root: String = "res://") -> String:
	var parts: PackedStringArray = []
	for path: String in SOURCES:
		var file: String = root + path.trim_prefix("res://")
		parts.append(code_md5(file) if FileAccess.file_exists(file) else "missing")
	return "|".join(parts).md5_text()

## The md5 of a script's text with its whole-line comments (`#`, `##`) left out, so that a comment's edit (a doc
## citation repointed, D6) does not count as a change of the rules and leave found.json stale.
static func code_md5(path: String) -> String:
	var kept: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			kept.append(line)
	return "\n".join(kept).md5_text()

## The values the rules read from elsewhere, in words: every threshold and word list of the RuleSettings (its
## digest; the built-in defaults where none is given), the sky rule's largest pocket and body of water
## (SkyRule), the step across each side of a room (Grid.OFFSETS), the overlay's prefix for MUME's ids and RULE_WORDS.
static func rules_constants(settings: RuleSettings = null) -> String:
	if settings == null:
		settings = RuleSettings.new()
	return "|".join(PackedStringArray([settings.digest(), str(SkyRule.POCKET_ROOMS), str(SkyRule.WATER_ROOMS),
		str(Grid.OFFSETS), RoomKey.SERVER_PREFIX, "|".join(PackedStringArray(RULE_WORDS.map(WordLists.pattern))), str(Vocab.terrain("water"))]))
