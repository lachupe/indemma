class_name ProfileFriends
extends RefCounted

# The character's own hand list of friends (TODO 8.13 step 2b), kept in the profile between sessions, by the
# figure's name without its article, lower case:
#
#     <profile folder>/profile.json
#     "friends": {"<name>": "friend" | "anger" | "foe"}
#
# "friend": always a friend; "anger": not to be angered; "foe": never a friend, whatever the shipped rules
# (data/ui/friends.json) say. FriendRules reads the very dictionary (list_of()), and marks made from the room menu
# are written at once (save()): they are rare. The store writes nothing while its `persist` is false, and with no
# profile open the list is kept for this run only.

const FIELD: String = "friends"

## The profile's list, or a new one where it has none: the dictionary FriendRules keeps and changes. The profile
## itself is not touched until a mark is saved.
static func list_of(profile: Dictionary) -> Dictionary:
	var kept: Variant = profile.get(FIELD)
	return kept if kept is Dictionary else {}

## Puts the list in the profile and writes it, now. Nothing with no profile open.
static func save(store: ProfileStore, profile: Dictionary, list: Dictionary) -> Error:
	if store == null or not profile.has("slug"):
		return OK
	return store.set_field_now(profile, FIELD, list)
