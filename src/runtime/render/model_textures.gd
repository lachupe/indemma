class_name ModelTextures
extends RefCounted

## Canonical paths remain in catalogues and profiles; only the resource being read changes.
## Both variants retain the finished model's geometry, UVs, rigs and material parameters.
const INDEX: JSON = preload("res://data/meshy_texture_variants.json")
## Character bodies' texture tiers (FEAT.102, tools/meshy/character_tiers.py): a canonical body (1024 px, the Low tier)
## to its "medium" (2048) and "high" (4096) copies and its class: "player" (the player races: every tier) or "big" (a
## big or important mob: medium at most). A body not named keeps its 1024 px whatever the setting.
const TIERS: JSON = preload("res://data/character_texture_tiers.json")
const CHARACTER_CAPS: Dictionary[String, String] = {"player": "high", "big": "medium"}

static func resolve(path: String, preview: bool = false) -> String:
	FullTextures.install_if_on()  # Graphics > Full-quality textures: once, before the first model is read
	var tiers: Dictionary = (TIERS.data as Dictionary).get("bodies", {})
	if tiers.has(path):
		return character(path, tiers[path], preview)
	# A player-race body is never drawn below its 1024 px Low tier (FEAT.102), whatever the Model textures row says.
	if preview or path.contains("/players/") or GraphicsSettings.live_model_textures() != "low":
		return path
	var low: String = str((INDEX.data as Dictionary).get(path, ""))
	return low if not low.is_empty() and ResourceLoader.exists(low) else path

## The tier a body of `kind` ("player", "big") is drawn at: the Character textures setting (High for a preview), capped
## by its class; Low on Compatibility, the web's renderer.
static func character_tier(kind: String, preview: bool = false) -> String:
	if RenderPath.method() == "gl_compatibility":
		return "low"
	var choices: Array[String] = GraphicsSettings.CHARACTER_TEXTURE_CHOICES
	var wanted: String = "high" if preview else GraphicsSettings.live_character_textures()
	var cap: String = CHARACTER_CAPS.get(kind, "low")
	return choices[mini(choices.find(wanted), choices.find(cap))]

## The copy of the tier character_tier() picks, or the next lower one that is installed; the canonical body for Low.
static func character(path: String, entry: Dictionary, preview: bool = false) -> String:
	var choices: Array[String] = GraphicsSettings.CHARACTER_TEXTURE_CHOICES
	for index: int in range(choices.find(character_tier(str(entry.get("class", "")), preview)), 0, -1):
		var copy: String = str(entry.get(choices[index], ""))
		if not copy.is_empty() and imported(copy):
			return copy
	return path

## Whether a tier copy can be loaded: its .import names a result that is there. ResourceLoader.exists() answers yes as
## soon as the .import is pulled, before an import has made the result, and a body that does not load is no body at all
## (2026-10-24: new tier copies pulled on the ThinkPad, not yet imported, drew no player).
static func imported(copy: String) -> bool:
	if not ResourceLoader.exists(copy):
		return false
	var record := ConfigFile.new()
	if record.load(copy + ".import") != OK:
		return true
	var result: String = str(record.get_value("remap", "path", ""))
	return result.is_empty() or FileAccess.file_exists(result)

static func load_scene(path: String, preview: bool = false) -> PackedScene:
	return load(resolve(path, preview)) as PackedScene
