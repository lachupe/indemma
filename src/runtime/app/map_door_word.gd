class_name MapDoorWord
extends RefCounted

# The word the client puts for a door of the map (FEAT.369; the user, 2026-11-27: "read only access to the database
# of the game ... depending of the discovery mode ... configurable, with hints or not, with command working or not";
# ADR 0162). One rule for `$map.door.<dir>`, bare `$map.door` (the first secret door's word, FEAT.400), the door row
# and the keys:
#
#   Discovery off                 the map's name, secret doors included; `exit` where the map has none
#   on, Door names "found"        the map's name of a door that is not hidden, and of a secret door once found
#                                 (DiscoveryPolicy.way_unknown()); a secret not found is no door at all
#   on, Door names "never"        `exit` always: the player types the name (a name he typed or MUME printed is
#                                 DoorState's, and wins over this: SessionController.door_word())
#
# A way with no door is `exit` too, MUME's own word for any door that is not hidden. Pure: the catalogue's
# DiscoveryPolicy (DiscoveryPolicy.of(catalogue)) says whether the mode is on and what was found.
#
# tests/map_doors_smoke.gd

const ANY_DOOR: String = "exit"

## Whether the client may name or offer the door of room `id`'s way `direction`: a door the map knows, a hidden one
## only with Discovery off or once found under "found".
static func offered(catalogue: MapCatalogue, id: String, direction: String, door_names: String) -> bool:
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	if not ExitRule.map_door(entry):
		return false
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if policy == null or not policy.enabled or not DiscoveryPolicy.secret_of(catalogue, id, direction):
		return true
	return door_names == DiscoveryOptions.DOOR_NAMES_FOUND and not policy.way_unknown(catalogue, id, direction)

## The door's word for room `id`'s way `direction`: its name by the rule above, else `exit`.
static func word(catalogue: MapCatalogue, id: String, direction: String, door_names: String) -> String:
	if not offered(catalogue, id, direction, door_names):
		return ANY_DOOR
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if policy != null and policy.enabled and door_names == DiscoveryOptions.DOOR_NAMES_NEVER:
		return ANY_DOOR
	var name: String = KnownExits.door_name(catalogue, id, direction).to_lower()
	return name if not name.is_empty() else ANY_DOOR

## The way of room `id`'s first secret door the client offers (offered()), in the map's order; "" for none. Bare
## `$map.door` is its word (FEAT.400).
static func first_secret_way(catalogue: MapCatalogue, id: String, door_names: String) -> String:
	for direction: String in offered_ways(catalogue, id, door_names):
		if KnownExits.secret_known(catalogue, id, direction):
			return direction
	return ""

## The ways of room `id` whose doors the client offers (offered()), in the map's order.
static func offered_ways(catalogue: MapCatalogue, id: String, door_names: String) -> Array[String]:
	var ways: Array[String] = []
	if catalogue == null or not catalogue.room_table.has(id):
		return ways
	for direction: String in catalogue.exits_of(id):
		if offered(catalogue, id, direction, door_names):
			ways.append(direction)
	return ways
