class_name FeatureGroups
extends RefCounted

const NORMAL_ROUGHNESS: String = "normal_roughness"
const SDFGI: String = "sdfgi"
const GROUPS: Array[String] = [NORMAL_ROUGHNESS, SDFGI]
const NAMES: Dictionary[String, String] = {NORMAL_ROUGHNESS: "ambient occlusion and reflections", SDFGI: "global illumination"}
const SCOPES: Array[String] = ["minimum", "laptop", "full"]
const AT_START_ONLY: Array[String] = [SDFGI]


static func rows_of(group: String) -> PackedStringArray:
	match group:
		NORMAL_ROUGHNESS:
			return PackedStringArray(["ssao", "ssr", "ssil"])
		SDFGI:
			return PackedStringArray(["sdfgi"])
	return PackedStringArray()


static func scope_groups(scope: String) -> PackedStringArray:
	match scope:
		"laptop":
			return PackedStringArray([NORMAL_ROUGHNESS])
		"full":
			return PackedStringArray([NORMAL_ROUGHNESS, SDFGI])
	return PackedStringArray()


static func groups_of(lighting: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	for group: String in GROUPS:
		for row: String in rows_of(group):
			if bool(lighting.get(row, false)):
				found.append(group)
				break
	return found


static func without(lighting: Dictionary, groups: PackedStringArray) -> Dictionary:
	var kept: Dictionary = lighting.duplicate()
	for group: String in groups:
		for row: String in rows_of(group):
			if kept.has(row):
				kept[row] = false
	return kept


static func live(groups: PackedStringArray) -> PackedStringArray:
	var found: PackedStringArray = []
	for group: String in groups:
		if not group in AT_START_ONLY:
			found.append(group)
	return found


static func words(groups: PackedStringArray) -> String:
	var said: PackedStringArray = []
	for group: String in groups:
		said.append(NAMES.get(group, group))
	return " and ".join(said)


static func with_groups(base: Environment, groups: PackedStringArray) -> Environment:
	var made: Environment = base.duplicate() as Environment if base != null else Environment.new()
	if NORMAL_ROUGHNESS in groups:
		made.ssao_enabled = true
	if SDFGI in groups:
		made.sdfgi_enabled = true
	return made
