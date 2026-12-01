extends Node

# Where each character's current level began, as near as this client has seen it, kept in the
# profile between sessions so that the experience line (CharVitals.xp_progress(), UnitFrame) does
# not start again from nothing every time the game is joined (FIX.14): MUME does not say where a
# level began, only what the next one still needs.
#
#     <profile folder>/profile.json
#     "xp_floors": {"<Character>": {"level": n, "xp": x, "exact": bool, "seen": unix}}
#
# One entry per character name, for its current level only. CharVitals decides what goes in (see
# CharVitals.note_floor()): a level-up watched gives an exact floor; otherwise the floor is the
# lowest experience ever seen at that level, so it only ever comes closer to the truth; another
# level replaces the entry, and experience below the floor lowers it and makes it inexact. `seen`
# is when the figure was first seen, for the tooltip's "since first seen, <date>".
#
# Beside it, where each level begins, as MUME's own figures give it (MMapper.Char.Level, the reply to
# `info MMXP %l %x %X %t %T`: at level L, xp + neededXp is where level L + 1 begins). These are the
# exact floors, kept for every level seen, since they do not change:
#
#     "xp_level_starts": {"<Character>": {"<level>": xp, ...}}
#
# Written through the profile store (ProfileStore.set_field(): its one debounced save, a few seconds after the first change
# not yet written, and at once when the window is closed or the profile is switched). The store writes nothing while its
# `persist` is false.

const FIELD: String = "xp_floors"
const STARTS_FIELD: String = "xp_level_starts"
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var store: ProfileStoreScript = null
## The profile being played, the very dictionary its owner saves, so that either save keeps both.
var profile: Dictionary = {}

## Keeps the floors in `chosen`, saved through `with`, after writing down the last profile's.
func open(with: ProfileStoreScript, chosen: Dictionary) -> void:
	flush()
	store = with
	profile = chosen

## What is remembered of `character`: {level, xp, exact, seen}, or an empty dictionary.
func recall(character: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(profile, FIELD), ProfileStoreScript.tidy_name(character))

## Keeps `record` as `character`'s floor, replacing what was kept for it.
func remember(character: String, record: Dictionary) -> void:
	var name: String = ProfileStoreScript.tidy_name(character)
	if name.is_empty() or profile.is_empty() or store == null:
		return
	var kept: Dictionary = profile.get(FIELD) if profile.get(FIELD) is Dictionary else {}
	kept[name] = record.duplicate()
	store.set_field(profile, FIELD, kept)

## Where `level` begins for `character`, as MUME's figures gave it, or -1 where they have not.
func level_start(character: String, level: int) -> float:
	var starts: Dictionary = TypedRead.dict(TypedRead.dict(profile, STARTS_FIELD), ProfileStoreScript.tidy_name(character))
	var said: Variant = starts.get(str(level))
	return TypedRead.num_of(said, -1.0) if said is float or said is int else -1.0

## Keeps `xp` as where `level` begins for `character`; nothing is written where it is kept already.
func remember_level_start(character: String, level: int, xp: float) -> void:
	var name: String = ProfileStoreScript.tidy_name(character)
	if name.is_empty() or profile.is_empty() or store == null or level < 1 or xp < 0.0:
		return
	if roundi(level_start(name, level)) == roundi(xp):
		return
	var kept: Dictionary = profile.get(STARTS_FIELD) if profile.get(STARTS_FIELD) is Dictionary else {}
	var starts: Dictionary = kept.get(name) if kept.get(name) is Dictionary else {}
	starts[str(level)] = roundi(xp)
	kept[name] = starts
	store.set_field(profile, STARTS_FIELD, kept)

## Writes what is not yet written, now (the store's: ProfileStore.flush()).
func flush() -> Error:
	return store.flush() if store != null else OK
