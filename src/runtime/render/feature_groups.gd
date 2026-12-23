class_name FeatureGroups
extends RefCounted

const NORMAL_ROUGHNESS: String = "normal_roughness"
const SDFGI: String = "sdfgi"
const GROUPS: Array[String] = [NORMAL_ROUGHNESS, SDFGI]
const NAMES: Dictionary[String, String] = {NORMAL_ROUGHNESS: "ambient occlusion and reflections", SDFGI: "global illumination"}
const SCOPES: Array[String] = ["minimum", "laptop", "full"]
const AT_START_ONLY: Array[String] = [SDFGI]
const WATER_PLAIN: String = "water_plain"
const WATER_SSR: String = "water_ssr"
const ATMOSPHERE_CLASSIC: String = "atmosphere_classic"
const ATMOSPHERE_ENHANCED: String = "atmosphere_enhanced"
const LAND_MAP: String = "land_map"
const LAND_NATURAL: String = "land_natural"
const CHOICES: Dictionary[String, Dictionary] = {
	GraphicsSettings.WATER_KEY: {"plain": WATER_PLAIN, "low": WATER_SSR, "high": WATER_SSR},
	GraphicsSettings.ATMOSPHERE_KEY: {"classic": ATMOSPHERE_CLASSIC, "enhanced": ATMOSPHERE_ENHANCED},
	GraphicsSettings.LAND_LIGHT_KEY: {"map": LAND_MAP, "natural": LAND_NATURAL},
}
const DEFAULTS: Dictionary[String, String] = {
	GraphicsSettings.WATER_KEY: GraphicsSettings.WATER_DEFAULT,
	GraphicsSettings.ATMOSPHERE_KEY: GraphicsSettings.ATMOSPHERE_DEFAULT,
	GraphicsSettings.LAND_LIGHT_KEY: GraphicsSettings.LAND_LIGHT_DEFAULT,
}
const CHOICE_ROWS: Dictionary[String, String] = {
	GraphicsSettings.WATER_KEY: "water", GraphicsSettings.ATMOSPHERE_KEY: "atmosphere", GraphicsSettings.LAND_LIGHT_KEY: "land_light",
}
const CHOICE_NAMES: Dictionary[String, String] = {
	GraphicsSettings.WATER_KEY: "the water", GraphicsSettings.ATMOSPHERE_KEY: "the atmosphere",
	GraphicsSettings.LAND_LIGHT_KEY: "the terrain lighting",
}


static func rows_of(group: String) -> PackedStringArray:
	match group:
		NORMAL_ROUGHNESS:
			return PackedStringArray(["ssao", "ssr", "ssil"])
		SDFGI:
			return PackedStringArray(["sdfgi"])
	var key: String = key_of(group)
	return PackedStringArray([CHOICE_ROWS[key]]) if not key.is_empty() else PackedStringArray()


static func choice_features() -> PackedStringArray:
	var found: PackedStringArray = []
	for key: String in CHOICES:
		for word: String in CHOICES[key]:
			if not str(CHOICES[key][word]) in found:
				found.append(str(CHOICES[key][word]))
	return found


static func key_of(feature: String) -> String:
	for key: String in CHOICES:
		if feature in CHOICES[key].values():
			return key
	return ""


static func shown_word(key: String, word: String, method: String) -> String:
	match key:
		GraphicsSettings.WATER_KEY:
			return word if GraphicsSettings.water_ssr_steps(word, method) > 0 else "plain"
		GraphicsSettings.ATMOSPHERE_KEY:
			return GraphicsSettings.atmosphere_for(word, method)
		GraphicsSettings.LAND_LIGHT_KEY:
			return GraphicsSettings.land_light_for(word, method)
	return word


static func feature_of(key: String, word: String, method: String) -> String:
	return str(CHOICES.get(key, {}).get(shown_word(key, word, method), ""))


static func chosen(words: Dictionary, method: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for key: String in CHOICES:
		var feature: String = feature_of(key, str(words.get(key, "")), method)
		if not feature.is_empty() and not feature in found:
			found.append(feature)
	return found


static func live_words(through_hold: bool = true) -> Dictionary:
	var lighting: Dictionary = GraphicsSettings.live_lighting(through_hold)
	var words: Dictionary = {}
	for key: String in CHOICES:
		var word: Variant = lighting.get(key, GraphicsSettings.live(key, null) if through_hold else GraphicsSettings.chosen(key, null))
		words[key] = str(word) if word != null and CHOICES[key].has(str(word)) else DEFAULTS[key]
	return words


static func live_chosen() -> PackedStringArray:
	return chosen(live_words(), RenderPath.method())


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
		var key: String = key_of(group)
		said.append(CHOICE_NAMES[key] if not key.is_empty() else NAMES.get(group, group))
	return " and ".join(said)

