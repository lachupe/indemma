class_name DomeRule
extends RefCounted

static func domed(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	if overlay != null:
		var said: Variant = overlay.resolve(catalogue, id).get("dome")
		if said is bool:
			return said
	return says_dome(RoomWords.joined(catalogue, id))

static func says_dome(words: String) -> bool:
	return WordLists.rx("dome_rule.DOME_WORDS").search(RoomWords.normalize(words)) != null

static func of_rooms(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> Array[String]:
	var found: Array[String] = []
	for room: Variant in rooms:
		if not str(room) in found and domed(catalogue, overlay, str(room)):
			found.append(str(room))
	return found
