class_name MapMatch
extends RefCounted

# The room a position names in the loaded map (ARCH.5: out of MumeLink, which only relays packages). The session
# composition owns the one (SessionReaders.map_match) and hands it to the readers that place the body.
#
# ADR 0169: the client keys rooms by MUME's own id, `serverId`, alone. MMapper's map (its file's ids, its fingerprints,
# its name and room count in MMapper.Session.State) is not read: the map is Indemma's, and MMapper's sync of it is not
# trusted. A position without a `serverId` names no room here, unless the built-in core's position sync names one in
# Indemma's own map (ADR 0176, place()). Both links send the same MMapper.Map.Position (FEAT.423 5c, the spec's 12.5):
# the GUI MMapper's adds its map's ids and riding, never read here; the core's adds `sync`. So one reader serves both.

## Resolves a position payload to a room id of `catalogue`: the room MUME's `serverId` names, "" where the payload has
## none or the map has no room with it. MMapper's session-local `id` and its map's `externalId` are never read.
func resolve_room(catalogue: MapCatalogue, payload: Dictionary) -> String:
	if catalogue == null:
		return ""
	var server: int = MumeLink.server_id(payload)
	return catalogue.room_table.by_server(str(server)) if server >= 0 else ""

## The sync's answers (ADR 0176): how sure place() is of the room.
const CONFIRMED: String = "confirmed"
const TRACKED: String = "tracked"
const GUESS: String = "guess"
const SEARCHING: String = "searching"

## Where a position places the body (ADR 0176): {"how", "room", "count"}. MUME's `serverId` decides alone: "confirmed".
## Without one, the built-in core's `sync` (written over Indemma's own map, SyncMap: its keys are this catalogue's map
## ids): "confirmed" or "tracked" (one room fits since MUME last named one), "guess" (several fit, `room` the one that
## matched the most evidence, `count` of them), or "searching" (none, or more than the sync's cap: `room` ""). A
## position with neither, or naming a room this map lacks, is "" with `room` "".
func place(catalogue: MapCatalogue, payload: Dictionary) -> Dictionary:
	var id: String = resolve_room(catalogue, payload)
	if not id.is_empty():
		return {"how": CONFIRMED, "room": id, "count": 1}
	var sync: Variant = payload.get("sync")
	if catalogue == null or not sync is Dictionary:
		return {"how": "", "room": "", "count": 0}
	var how: String = str((sync as Dictionary).get("how", ""))
	var count: int = int(MumeLink.id_number((sync as Dictionary).get("count")))
	if how == SEARCHING:
		return {"how": SEARCHING, "room": "", "count": maxi(count, 0)}
	var room: Variant = (sync as Dictionary).get("room")
	var key: String = str(room) if room is String else ""
	if how in [CONFIRMED, TRACKED, GUESS] and catalogue.room_table.has(key):
		return {"how": how, "room": key, "count": maxi(count, 1)}
	return {"how": "", "room": "", "count": 0}
