extends Node

# Which group members the player pinned to the group's column or hid from it (GroupFrames,
# TODO 8.1 phase 2), kept in the profile between sessions, by the member's name: GMCP's ids last
# one session only.
#
#     <profile folder>/profile.json
#     "group_frames": {"<Name>": "pinned" | "hidden"}
#
# A member not named is "auto": shown in the group's order while there is room. Written through the
# profile store's own save (ProfileStore.save_profile()), as the experience floors are
# (profile_xp_floors.gd): a few seconds after the first change not yet written, and at once when the
# window is closed, the profile is switched or this node is freed. The store writes nothing while
# its `persist` is false. With no profile open, choices are kept for this run only.

const FIELD: String = "group_frames"
const PINNED: String = "pinned"
const AUTO: String = "auto"
const HIDDEN: String = "hidden"
const CHOICES: PackedStringArray = [PINNED, AUTO, HIDDEN]
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

signal changed

var store: ProfileStoreScript = null
## The profile being played, the very dictionary its owner saves, so that either save keeps both.
var profile: Dictionary = {}

## Keeps the choices in `chosen`, saved through `with`, after writing down the last profile's.
func open(with: ProfileStoreScript, chosen: Dictionary) -> void:
	flush()
	store = with
	profile = chosen
	changed.emit()

static func key_of(member_name: String) -> String:
	return member_name.strip_edges()

## "pinned", "auto" or "hidden" for the member called `member_name`.
func choice(member_name: String) -> String:
	var kept: Dictionary = TypedRead.dict(profile, FIELD)
	var said: String = str(kept.get(key_of(member_name), AUTO))
	return said if said in CHOICES else AUTO

## Every member named, with their choice: {name: "pinned" | "hidden"}.
func choices() -> Dictionary:
	return TypedRead.dict(profile, FIELD).duplicate()

func set_choice(member_name: String, value: String) -> void:
	var key: String = key_of(member_name)
	if key.is_empty() or not value in CHOICES or choice(key) == value:
		return
	var kept: Dictionary = profile.get(FIELD) if profile.get(FIELD) is Dictionary else {}
	if value == AUTO:
		kept.erase(key)
	else:
		kept[key] = value
	if store != null:
		store.set_field(profile, FIELD, kept)
	else:
		ProfileStore.put_field(profile, FIELD, kept)
	changed.emit()

## Writes what is not yet written, now (the store's: ProfileStore.flush()).
func flush() -> Error:
	return store.flush() if store != null else OK
