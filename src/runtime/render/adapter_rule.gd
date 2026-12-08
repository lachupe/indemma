class_name AdapterRule
extends RefCounted

const TABLE: String = "res://data/render/adapter_rules.json"
const KEY: String = "adapter_rule"
const OFF: String = "off"
const PLAYER_KEYS: Array[String] = [GraphicsSettings.WARM_KEY, GraphicsSettings.SHADOWS_KEY, GraphicsSettings.PROPS_KEY,
	GraphicsSettings.TREES_KEY, GraphicsSettings.TREE_SHADOWS_KEY, GraphicsSettings.CASCADES_KEY,
	GraphicsSettings.LAND_DETAIL_KEY, GraphicsSettings.WATER_KEY, GraphicsSettings.GROUND_FINE_KEY,
	GraphicsSettings.SKY_CLOUDS_KEY, GraphicsSettings.LAND_LIGHT_KEY, GraphicsSettings.TEXTURES_KEY,
	GraphicsSettings.CHARACTER_TEXTURES_KEY, GraphicsSettings.BARRIER_DETAIL_KEY, GraphicsSettings.FULL_TEXTURES_KEY]


static func rules(table: String = TABLE) -> Array:
	var parsed: Variant = JsonFile.read(table)
	if parsed is Dictionary and (parsed as Dictionary).get("rules") is Array:
		return (parsed as Dictionary)["rules"]
	return []


static func matching(adapter: String, os_name: String, table: Array) -> Dictionary:
	for each: Variant in table:
		if not each is Dictionary:
			continue
		var rule: Dictionary = each
		var wanted: String = str(rule.get("adapter", ""))
		if not wanted.is_empty() and adapter.to_lower().contains(wanted.to_lower()) and str(rule.get("os", "")) == os_name \
				and GraphicsSettings.PRESETS.has(str(rule.get("preset", ""))) and str(rule.get("renderer", "")) in RendererChoice.METHODS:
			return rule
	return {}


static func player_made(auto_method: String, path: String = RendererChoice.CFG) -> bool:
	var method: String = RendererChoice.configured_in(path)
	if not method.is_empty() and method != auto_method:
		return true
	if RendererChoice.fps_in(path) >= 0 and not RendererChoice.fps_automatic(path):
		return true
	if RendererChoice.scale_in(path) > 0.0 and not RendererChoice.scale_automatic(path):
		return true
	var file: ConfigFile = RendererChoice._open(path)
	for key: String in PLAYER_KEYS:
		if file.has_section_key(GraphicsSettings.SECTION, key):
			return true
	return false


static func settle(choice: String, adapter: String, os_name: String, auto_method: String,
		path: String = RendererChoice.CFG, table: Array = []) -> String:
	var rule: Dictionary = matching(adapter, os_name, table if not table.is_empty() else rules())
	var mark: String = str(GraphicsSettings.stored(KEY, "", path))
	if rule.is_empty() or choice != "auto" or mark == OFF:
		return choice
	var method: String = str(rule["renderer"])
	if mark == str(rule["id"]):
		return method if RendererChoice.configured_in(path) == method else choice
	if player_made(auto_method, path):
		return choice
	if not GraphicsSettings.store_preset(str(rule["preset"]), path) or not RendererChoice.write(method, path) \
			or not GraphicsSettings.store(KEY, str(rule["id"]), path):
		return choice
	return method
