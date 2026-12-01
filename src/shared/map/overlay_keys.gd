class_name OverlayKeys
extends RefCounted

# How an overlay names rooms and spaces: in a file by keys that outlast an export of the map (`mume:<server
# id>`, `fp:<fingerprint>`, an old `local:<export's hash>:<map id>`), in memory by the map file's ids, and
# the translation between the two when a file is read (bind_*()) and when one is written (portable_*()).
# Also the checks of what a file's keys still mean in this map (revalidate()) and the re-pointing of the
# frames a hand's lines name (repoint_frame()). These were MapOverlay's own functions; they moved here as
# they were (docs/current/architecture.md, "Split files"), the instance ones taking the overlay as their first
# parameter. Callers ask OverlayKeys itself; MapOverlay keeps SERVER_PREFIX as an alias.
#
# Threads: nothing here keeps state. The bind_*() run on whichever thread reads the files (the loader's for
# LayoutPipeline); revalidate() and repoint_frame() write the overlay they are given, on its owner's thread.

## How a room key names the game's own id.
const SERVER_PREFIX: String = RoomKey.SERVER_PREFIX

## Turns the room keys of a file just read into the map file's ids, which is what everything
## downstream looks rooms up by: `mume:<server id>`, `fp:<fingerprint>` and an old
## `local:<export's hash>:<map id>`. A key this map cannot resolve stays as it is. The same room named
## twice in one file is merged field by field: the entry under the game's id is the more deliberate one
## and wins over one under the map id, and that wins over one under the fingerprint, since a line under
## the map id in a file already keyed by fingerprints is a later word, from a tool that still writes map
## ids. The frames of its position and size are bound as a space's id is (SpaceIds.bound_space_id()).
static func bind_rooms(candidate: Dictionary, catalogue: MapCatalogue) -> void:
	var rooms: Dictionary = candidate.get("rooms", {})
	var bound: Dictionary = {}
	var ranks: Dictionary = {}
	for key: String in rooms:
		var entry: Dictionary = (rooms[key] as Dictionary).duplicate(true)
		var target: String = key
		var rank: int = 1
		if key.begins_with(SERVER_PREFIX):
			rank = 2
			var server: String = key.trim_prefix(SERVER_PREFIX)
			var id: String = str(catalogue.server_ids.get(server, "")) if catalogue != null else ""
			if not id.is_empty():
				target = id
				entry["server_id"] = server
		elif SpaceIds.stored_key(key):
			rank = 0
			target = SpaceIds.bound_key(key, catalogue)
			# A line keyed by the room's fingerprint before it had a MUME id, read against a map where it has
			# one: the line now records that id, so the next save writes it under `mume:` (portable()).
			if target != key and catalogue != null and catalogue.rooms.has(target):
				var gained: String = str(catalogue.rooms[target].get("server_id", ""))
				if not gained.is_empty():
					entry["server_id"] = gained
		bind_frames(entry, catalogue)
		if not bound.has(target):
			bound[target] = entry
			ranks[target] = rank
		elif rank > int(ranks[target]):
			(bound[target] as Dictionary).merge(entry, true)
			ranks[target] = rank
		else:
			entry.merge(bound[target], true)
			bound[target] = entry
	candidate["rooms"] = bound

## The same for the `spaces` section: the rooms each space names, adds and takes out, its anchor and its
## seed, and its own id where that embeds a room's key. A space named twice in one file, by a map id and by
## a fingerprint, is merged as a room is, the map id's entry winning field by field.
static func bind_spaces(candidate: Dictionary, catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	var spaces: Dictionary = candidate.get("spaces", {})
	var bound: Dictionary = {}
	var ranks: Dictionary = {}
	var translate: Callable = func(room: String) -> String: return SpaceIds.bound_key(room, catalogue)
	for key: String in spaces:
		var entry: Dictionary = space_keys(spaces[key], translate)
		# A hand's stored parent (FEAT.83 step 2) is a space's id, bound as one.
		if entry.get("parent") is String and not str(entry["parent"]).is_empty():
			entry["parent"] = SpaceIds.bound_space_id(str(entry["parent"]), catalogue)
		var target: String = SpaceIds.bound_space_id(key, catalogue)
		var rank: int = 1 if target == key else 0
		if not bound.has(target):
			bound[target] = entry
			ranks[target] = rank
		elif rank > int(ranks[target]):
			(bound[target] as Dictionary).merge(entry, true)
			ranks[target] = rank
		else:
			entry.merge(bound[target], true)
			bound[target] = entry
	candidate["spaces"] = bound

## The key a room held in memory as `key` is written under: a room of `catalogue` without a MUME id by its
## fingerprint (MapCatalogue.fingerprint_key()); anything else as it is -- a `mume:` key, the map id of a
## room with a MUME id, a key this map lacks.
static func portable_key(key: String, catalogue: MapCatalogue) -> String:
	if catalogue == null or not catalogue.rooms.has(key):
		return key
	var stored: String = catalogue.fingerprint_key(key)
	return stored if not stored.is_empty() else key

## A space's id as written: `house:2447` is `house:fp:...` where room 2447 has no MUME id.
static func portable_space_id(id: String, catalogue: MapCatalogue) -> String:
	return SpaceIds.map_space_id(id, func(part: String) -> String: return portable_key(part, catalogue))

## A space's entry with each room key it holds passed through `translate`: the rooms it names, adds and
## takes out, its seed, its main way's room (`front`), the room inside it names (`into`) and the room of each way its
## Portals serve (`portals`' keys). A copy; the entry is left as it was.
static func space_keys(entry: Dictionary, translate: Callable) -> Dictionary:
	var result: Dictionary = entry.duplicate(true)
	for field: String in ["rooms", "add", "remove", "house_join"]:
		if result.get(field) is Array:
			var keys: Array = []
			for key: Variant in result[field]:
				keys.append(str(translate.call(key)) if key is String else key)
			result[field] = keys
	if result.get("seed") is String:
		result["seed"] = str(translate.call(result["seed"]))
	if result.get("into") is String:
		result["into"] = str(translate.call(result["into"]))
	if result.get("front") is String and not str(result["front"]).is_empty():
		var way: PackedStringArray = SpaceIds.way_of(str(result["front"]))
		result["front"] = SpaceIds.way_key(str(translate.call(way[0])), way[1])
	if result.get("portals") is Dictionary:
		var portals: Dictionary = {}
		for key: Variant in result["portals"]:
			var way: PackedStringArray = SpaceIds.way_of(str(key))
			portals[str(key) if way[0].is_empty() else SpaceIds.way_key(str(translate.call(way[0])), way[1])] = result["portals"][key]
		result["portals"] = portals
	return result

## The space a room's `local` names (its place and size there), bound as space ids are.
static func bind_frames(entry: Dictionary, catalogue: MapCatalogue) -> void:
	if entry.get("local") is Dictionary and (entry["local"] as Dictionary).get("space") is String:
		entry["local"]["space"] = SpaceIds.bound_space_id(str(entry["local"]["space"]), catalogue)

## The same, written: a copy of the entry with each frame by the key a file keeps.
static func portable_frames(entry: Dictionary, catalogue: MapCatalogue) -> Dictionary:
	var result: Dictionary = entry.duplicate(true)
	if result.get("local") is Dictionary and (result["local"] as Dictionary).get("space") is String:
		result["local"]["space"] = portable_space_id(str(result["local"]["space"]), catalogue)
	return result

## found.json's keys (FoundLayer; docs/current/map-knowledge.md, "The found layer"), bound as a load reads them: its `rooms` as
## bind_rooms() binds an overlay's; each space's id, and its `parent`, as bind_spaces() binds a space's id (a `mume:`
## key stays in an id, which is how SpaceRules names a space); and every room the spaces and the facts name to the
## map id it has here (found_room()), since what SpaceRulesLoad.as_rules() hands the layout is SpaceRules' shape, whose
## members are map ids. A key this map cannot resolve stays as it is; as_rules() leaves it out. `retired`, `held` and
## `bake` are the tool's and are left as written. Nothing to bind without a catalogue.
static func bind_found(candidate: Dictionary, catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	bind_rooms(candidate, catalogue)
	var room: Callable = func(key: String) -> String: return found_room(key, catalogue)
	var spaces: Dictionary = candidate.get("spaces", {})
	var bound: Dictionary = {}
	for id: String in spaces:
		var entry: Dictionary = space_keys(spaces[id], room)
		if entry.get("own") is Array:
			entry["own"] = (entry["own"] as Array).map(func(key: Variant) -> Variant: return room.call(key) if key is String else key)

		if entry.get("parent") is String and not str(entry["parent"]).is_empty():
			entry["parent"] = SpaceIds.bound_space_id(str(entry["parent"]), catalogue)
		bound[SpaceIds.bound_space_id(id, catalogue)] = entry
	candidate["spaces"] = bound
	var facts: Dictionary = candidate.get("facts", {})
	for fact: String in facts:
		var value: Variant = facts[fact]
		if value is Dictionary:
			var keyed: Dictionary = {}
			for key: String in value:
				keyed[room.call(key)] = value[key]
			facts[fact] = keyed
		elif value is Array:
			facts[fact] = (value as Array).map(func(key: Variant) -> Variant: return room.call(key) if key is String else key)

## The map id a room key of found.json names in `catalogue`: a `mume:` key's by the game's id, a `fp:` or `local:`
## key's as SpaceIds.bound_key() finds it; a key the map lacks comes back as it is.
static func found_room(key: String, catalogue: MapCatalogue) -> String:
	if catalogue == null:
		return key
	if key.begins_with(SERVER_PREFIX):
		var id: String = str(catalogue.server_ids.get(key.trim_prefix(SERVER_PREFIX), ""))
		return id if not id.is_empty() else key
	return SpaceIds.bound_key(key, catalogue)

static func revalidate(overlay: MapOverlay, catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	var data: Dictionary = overlay.data
	var warnings: Array[String] = overlay.warnings
	for id: String in data["rooms"]:
		if id.begins_with(SERVER_PREFIX) or SpaceIds.stored_key(id):
			warnings.append("Overlay room %s is not in this map; kept for one that has it" % id)
			continue
		if not catalogue.rooms.has(id):
			warnings.append("Unresolved overlay room: " + id)
			continue
		# A recorded server id that no longer matches means the map was reimported and the
		# room ids moved; the override is probably now on the wrong room.
		var recorded: String = str(data["rooms"][id].get("server_id", ""))
		var actual: String = str(catalogue.rooms[id]["server_id"])
		if not recorded.is_empty() and not actual.is_empty() and recorded != actual:
			warnings.append("Room %s now has server id %s, overlay expected %s" % [id, actual, recorded])

## Points the hand's positions and sizes made in space `old_id` at `new_id` instead ("" for the world):
## for a space whose id changed -- its door room did, or a hand's space took over from a rules' one -- so
## that they are applied again. In memory: each line changed now differs from the layers under the
## edited file and is written at the next save, and the caller marks the overlay unsaved. Returns the
## rooms changed, sorted.
static func repoint_frame(overlay: MapOverlay, old_id: String, new_id: String) -> Array[String]:
	var changed: Array[String] = []
	if old_id.is_empty() or old_id == new_id:
		return changed
	var rooms: Dictionary = overlay.rooms()
	for key: Variant in rooms:
		if not rooms[key] is Dictionary:
			continue
		var touched: bool = SpaceSchema.repoint_room(rooms[key], old_id, new_id)
		if touched:
			changed.append(str(key))
	if not changed.is_empty():
		overlay.forget_resolved()
	changed.sort()
	return changed

## The key of a room that outlasts an export of the map: `mume:<server id>` where the game supplied
## one, else `fp:<fingerprint>` (MapCatalogue.fingerprint_key()), and for the few rooms alike to another
## even in their neighbours' descriptions `local:<export's hash>:<map id>`, which only this export
## resolves. What a file keys a room by, and what its procedural appearance is seeded from.
##
## Deliberately not the map-file id used for authoring: map-file ids are reassigned when a
## map is exported again, and a room whose scatter rearranged itself after a reimport would
## look like a different place.
static func stable_key(catalogue: MapCatalogue, id: String) -> String:
	return RoomKey.of(catalogue, id, RoomKey.Purpose.PORTABLE)
