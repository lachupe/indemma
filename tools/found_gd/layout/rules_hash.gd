class_name RulesHash
extends RefCounted


const SOURCES: Array[String] = ["res://tools/found_gd/layout/space_rules.gd", "res://tools/found_gd/layout/space_rules_map.gd",
	"res://tools/found_gd/layout/space_rules_frames.gd", "res://tools/found_gd/layout/space_rules_finds.gd", "res://tools/found_gd/rooms/sky_rule.gd",
	"res://src/shared/map/room_words.gd", "res://src/shared/map/space_ids.gd", "res://src/shared/map/room_key.gd",
	"res://tools/found_gd/rooms/found_family.gd", "res://tools/found_gd/rooms/space_kind.gd", "res://src/shared/map/exit_rule.gd"]

const RULE_READS: Dictionary[String, String] = {"MapCatalogue": "input", "MapOverlay": "input", "MapLayout": "input", "RoomTable": "input",
	"RuleSettings": "input", "Grid": "value", "WordLists": "value", "Vocab": "value", "SpaceSchema": "value",
	"JsonFile": "value", "TypedRead": "value"}

const RULE_WORDS: Array[String] = ["space_rules_map.DEATH_FIRE", "space_rules_map.DEATH_WATER", "space_rules_map.DEATH_FALL",
	"found_family.PERCH_WORDS", "found_family.CAVE_WORDS", "found_family.DEN_WORDS", "found_family.PATCH_WORDS", "found_family.BUILDING_WORDS",
	"space_kind.VILLAGE_NAMES", "space_kind.TOWN_NAMES", "sky_rule.OVERHEAD", "sky_rule.OPEN_TOP"]

const RULES_VERSION: int = 18

const RULES_CODE: String = "253915150176f7ce4390087c8a76439e"

static func stamp(settings: RuleSettings = null) -> String:
	return ("%d|%s" % [RULES_VERSION, rules_constants(settings)]).md5_text()

static func cache_key(settings: RuleSettings = null) -> String:
	return (stamp(settings) + RULES_CODE).md5_text()

static func code_ledger(root: String = "res://") -> String:
	var parts: PackedStringArray = []
	for path: String in SOURCES:
		var file: String = root + path.trim_prefix("res://")
		parts.append(code_md5(file) if FileAccess.file_exists(file) else "missing")
	return "|".join(parts).md5_text()

static func code_md5(path: String) -> String:
	var kept: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			kept.append(line)
	return "\n".join(kept).md5_text()

static func rules_constants(settings: RuleSettings = null) -> String:
	if settings == null:
		settings = RuleSettings.new()
	return "|".join(PackedStringArray([settings.digest(), str(SkyRule.POCKET_ROOMS), str(SkyRule.WATER_ROOMS),
		str(Grid.OFFSETS), RoomKey.SERVER_PREFIX, "|".join(PackedStringArray(RULE_WORDS.map(WordLists.pattern))), str(Vocab.terrain("water")), SpaceSchema.LEGEND_DOOR, SkyRule.open_keys()]))
