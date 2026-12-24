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

var unknown_rooms: UnknownRooms = null

func resolve_room(catalogue: MapCatalogue, payload: Dictionary) -> String:
	if catalogue == null:
		return ""
	var server: int = MumeLink.server_id(payload)
	if server < 0:
		return ""
	return catalogue.room_table.by_server(str(server))

func note_unplaced(catalogue: MapCatalogue, payload: Dictionary) -> void:
	if unknown_rooms == null or catalogue == null or catalogue.room_table.size() == 0:
		return
	var server: int = MumeLink.server_id(payload)
	if server >= 0 and resolve_room(catalogue, payload).is_empty():
		unknown_rooms.note(server, str(payload.get("name", "")))

## The sync's answers (ADR 0176): how sure place() is of the room.
const CONFIRMED: String = "confirmed"
const TRACKED: String = "tracked"
const GUESS: String = "guess"
const SEARCHING: String = "searching"

func place(catalogue: MapCatalogue, payload: Dictionary) -> Dictionary:
	var id: String = resolve_room(catalogue, payload)
	if not id.is_empty():
		return {"how": CONFIRMED, "room": id, "count": 1}
	note_unplaced(catalogue, payload)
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
