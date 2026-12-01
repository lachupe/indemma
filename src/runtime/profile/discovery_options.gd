class_name DiscoveryOptions
extends RefCounted

# Discovery mode's options (FEAT.9; the user, 2026-10-17), kept per profile: the master switch is the profile's own
# "mode" ("explorer" for on), and the options that depend on it stand in its preferences as "discovery":
#
#   deathtraps     Show deathtraps anyway: death posts (FEAT.11) at the deadly exits of rooms entered, before the
#                  deathtrap is known. On.
#   minimap        "off" (no minimap), "discovered" (the rooms entered) or "everything" (the whole map: the user's
#                  deliberate exception to "Discovery hides every trace of an unentered room"). Discovered rooms.
#   secrets_early  Secrets in room info early: hidden exits and doors named in the room panel and the exits list
#                  before they are found. Off. Before FEAT.9 this was "found_doors_only" (the inverse) in the Map menu;
#                  a profile that turned that off reads as on here.
#   signs_early    Exit signs before learning: FEAT.11's warning signs (climb, fall, no riding...) before that exit
#                  was used. Off.
#   door_names     Door names in commands (FEAT.369; the user, 2026-11-27): the word `$map.door.<dir>` and the door
#                  row put for a door. "found" (with hints): the map's name, a secret door's once it is found; "never"
#                  (without): MUME's word `exit` always, the player types the name. With the mode off the map's name,
#                  secret doors included (MapDoorWord). Found doors.
#   portal_signs   Signs at rooms no portal reaches: the warning sign of a way into a room MUME marks NOT_PORTABLE
#                  (the user, 2026-10-29: "not needed always"). Off; shown whether Discovery mode is on or not.
#
# Pure: the Settings window's Discovery tab (DiscoveryController), the create-profile dialog (ProfileScreen) and the
# store's copy (ProfileStore.copy_groups()) read and write a profile's dictionary through this.
#
# tests/discovery_options_smoke.gd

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
## The door names' choices as the Settings tab and the create-profile dialog name them, in DOOR_NAMES_MODES' order.
const DOOR_NAMES_NAMES: PackedStringArray = ["Found doors (hints)", "Never: exit (no hints)"]
const MINIMAP_OFF: String = "off"
const MINIMAP_DISCOVERED: String = "discovered"
const MINIMAP_EVERYTHING: String = "everything"
const MINIMAP_MODES: PackedStringArray = [MINIMAP_OFF, MINIMAP_DISCOVERED, MINIMAP_EVERYTHING]
## The minimap's choices as the Settings tab and the create-profile dialog name them, in MINIMAP_MODES' order.
const MINIMAP_NAMES: PackedStringArray = ["Off", "Discovered rooms", "Everything"]
## The rows' words, by option.
const LABELS: Dictionary[String, String] = {DEATHTRAPS: "Show deathtraps anyway", MINIMAP: "Minimap",
	SECRETS_EARLY: "Secrets in room info early", SIGNS_EARLY: "Exit signs before learning",
	PORTAL_SIGNS: "Signs at rooms no portal reaches", DOOR_NAMES: "Door names in commands"}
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
