class_name DiscoveryOptions
extends RefCounted

const PREFS_FIELD: String = "discovery"
const DEATHTRAPS: String = "deathtraps"
const MINIMAP: String = "minimap"
const SECRETS_EARLY: String = "secrets_early"
const SIGNS_EARLY: String = "signs_early"
const PORTAL_SIGNS: String = "portal_signs"
const DOOR_NAMES: String = "door_names"
const DOOR_NAMES_FOUND: String = "found"
const DOOR_NAMES_NEVER: String = "never"
const DOOR_NAMES_MODES: PackedStringArray = [DOOR_NAMES_FOUND, DOOR_NAMES_NEVER]
const DOOR_NAMES_NAMES: PackedStringArray = ["Doors I have found", "Never, always 'exit'"]
const MINIMAP_OFF: String = "off"
const MINIMAP_DISCOVERED: String = "discovered"
const MINIMAP_EVERYTHING: String = "everything"
const MINIMAP_MODES: PackedStringArray = [MINIMAP_OFF, MINIMAP_DISCOVERED, MINIMAP_EVERYTHING]
const MINIMAP_NAMES: PackedStringArray = ["Off", "Rooms I have been in", "The whole map"]
const LABELS: Dictionary[String, String] = {DEATHTRAPS: "Warn of deadly exits before I find them", MINIMAP: "The minimap shows",
	SECRETS_EARLY: "Show hidden exits and doors before I find them", SIGNS_EARLY: "Show exit warnings (climb, fall, no riding) before I use the exit",
	PORTAL_SIGNS: "Warn at rooms a portal cannot reach", DOOR_NAMES: "Door commands use the door's name for"}
const DEFAULTS: Dictionary = {DEATHTRAPS: true, MINIMAP: MINIMAP_DISCOVERED, SECRETS_EARLY: false, SIGNS_EARLY: false,
	PORTAL_SIGNS: false, DOOR_NAMES: DOOR_NAMES_FOUND}
## The preference before FEAT.9, read once into secrets_early.
const LEGACY_FOUND_DOORS: String = "found_doors_only"

## Whether `profile` plays in Discovery mode.
static func enabled_in(profile: Dictionary) -> bool:
	return str(profile.get("mode", "cartographer")) == "explorer"

## `profile`'s options, every one there: what it keeps, the defaults for the rest.
static func of(profile: Dictionary) -> Dictionary:
	var result: Dictionary = DEFAULTS.duplicate()
	var prefs: Dictionary = profile.get("prefs", {}) if profile.get("prefs") is Dictionary else {}
	if prefs.has(LEGACY_FOUND_DOORS):
		result[SECRETS_EARLY] = not TypedRead.flag(prefs, LEGACY_FOUND_DOORS)
	var kept: Dictionary = prefs.get(PREFS_FIELD, {}) if prefs.get(PREFS_FIELD) is Dictionary else {}
	return merged(result, kept)

## `base` with what `values` says of each option, where it says something the option can take.
static func merged(base: Dictionary, values: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate()
	for key: String in [DEATHTRAPS, SECRETS_EARLY, SIGNS_EARLY, PORTAL_SIGNS]:
		if values.get(key) is bool:
			result[key] = values[key]
	if str(values.get(MINIMAP, "")) in MINIMAP_MODES:
		result[MINIMAP] = str(values[MINIMAP])
	if str(values.get(DOOR_NAMES, "")) in DOOR_NAMES_MODES:
		result[DOOR_NAMES] = str(values[DOOR_NAMES])
	return result

## Writes `values` (every option, as of() gives them) into `profile`'s preferences, dropping the legacy switch.
static func store_in(profile: Dictionary, values: Dictionary) -> void:
	var prefs: Dictionary = profile.get("prefs", {}) if profile.get("prefs") is Dictionary else {}
	prefs[PREFS_FIELD] = merged(DEFAULTS, values)
	prefs.erase(LEGACY_FOUND_DOORS)
	profile["prefs"] = prefs
