class_name SpiderComfort
extends RefCounted

# Settings > Comfort > Spiders as ladybirds (FEAT.10; the user, 2026-10-07: "we need a flag to hide spiders and replace
# them with something harmless :)", decided 2026-10-17). Off as shipped, and each profile's own choice (its prefs'
# PREF), copied with its other settings when a profile is made from another (ProfileStore.copy_groups(), Other settings).
#
# While it is on:
#   - a spider's figure is the ladybird (LADYBIRD_MODEL: the rigged Tripo beetle repainted by tools/ladybird_variant.py)
#     at the spider's own height and place, its plate, ring and verbs untouched (ladybird());
#   - which mob is a spider is the mob database's word, its race "spider" (data/mobs/mobs.json, each with the source of
#     its race), never a reading of the name here (is_spider()); players are never swapped;
#   - the webs are vines: a cobweb prop and the dark woods' webs between the trunks (TerrainDressing.hang_webs()), and a
#     web across a way is a plain veil of mist (WayObject.web_material()); cocoons hanging are vines, cocoons and
#     egg-sacs on the floor a low patch of mist (RoomObjectView).
# Every word stays MUME's: names, room lines, the Log, the Transcript and the details dialog are not touched, so the
# game is never misread.
#
# The switch is one static flag, read where the webs and figures are built, which have no context to carry it: the
# app's ProfilesController.set_spiders_as_ladybirds() flips it and redraws what is standing (the figures through
# RoomOccupants, the props and the webs through GROUP, the veils' shared material), so nothing waits for a rebuild.

const PREF: String = "spiders_as_ladybirds"
const LABEL: String = "Spiders as ladybirds"
const LADYBIRD_MODEL: String = "res://assets/creatures/tripo/Ladybird_Tripo.glb"
const SPIDER_RACE: String = "spider"
## The nodes that draw a web or a cocoon: the dark woods' webs (a MultiMeshInstance3D, given TerrainDressing.webs_mesh())
## and the props, each drawing itself again for the flag in apply_spider_comfort().
const GROUP: StringName = &"spider_signs"
## The leaves the webs become, the project's dark ivy (RoomObjectView.build_vine()).
const VINE_COLOUR := Color(0.22, 0.34, 0.16)
## The mist a web across a way and a cocoon on the floor become: pale, mostly see-through.
const MIST_COLOUR := Color(0.78, 0.80, 0.80, 0.22)

static var ladybirds: bool = false

## Whether `mob` (a Room.Chars record) is a spider by the mob database. Never a player.
static func is_spider(database: MobDatabase, mob: Dictionary) -> bool:
	if database == null or RoomChars.is_player(mob):
		return false
	return database.race_of(MobDatabase.key_of(str(mob.get("name", "")))) == SPIDER_RACE

## `appearance` as it is drawn now: the ladybird for a spider while the switch is on, else as it was.
static func swapped(database: MobDatabase, mob: Dictionary, appearance: Dictionary) -> Dictionary:
	if not ladybirds or not is_spider(database, mob):
		return appearance
	return ladybird(appearance)

## The ladybird in the place of `appearance`: the same height, tint and side, the beetle's own clips (Idle, Walk,
## Death, found by name) in place of the spider's.
static func ladybird(appearance: Dictionary) -> Dictionary:
	var looks: Dictionary = CreatureCatalogue.with_model(appearance.duplicate(), LADYBIRD_MODEL)
	looks["ladybird"] = true
	return looks
