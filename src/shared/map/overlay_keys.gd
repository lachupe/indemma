class_name OverlayKeys
extends RefCounted
const LapSpy_overlay_keys = preload("res://tools/lap_spy.gd")

# How an overlay names rooms and spaces: in a file by keys that outlast an export of the map (`mume:<server
# id>`, else `mm:<MMapper id>`, MapCatalogue.unserved_key(); ADR 0255), in memory by the map file's ids, and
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
## downstream looks rooms up by: `mume:<server id>` and `mm:<map id>` (MapCatalogue.room_of_key(), which says a key that names no
## room; the old `fp:` and `local:` forms name none, ADR 0255). A key this map cannot resolve stays as it is. The same room named
## twice in one file is merged field by field: the entry under the game's id is the more deliberate one and wins over one under
## the map id. The frames of its position and size are bound as a space's id is (SpaceIds.bound_space_id()).
##
## `table`, where a Dictionary, is given every key bound and what it was bound to (note_binding(); OverlayCompiled keeps it
## as the binding the compiled overlay holds for, PERF.51). `source`: where the file's keys were written, which decides
## whether its `mm:` keys bind (RoomKey.Source, MapCatalogue.room_of_key(); OverlayIO.key_source() says it per layer).
static func bind_rooms(candidate: Dictionary, catalogue: MapCatalogue, table: Variant = null, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> void:
	LapSpy_overlay_keys.lap("overlay_keys:28")
	var rooms: Dictionary = candidate.get("rooms", {})
	LapSpy_overlay_keys.lap("overlay_keys:29")
	var bound: Dictionary = {}
	LapSpy_overlay_keys.lap("overlay_keys:30")
	var ranks: Dictionary = {}
	LapSpy_overlay_keys.lap("overlay_keys:31")
	for key: String in rooms:
		LapSpy_overlay_keys.lap("overlay_keys:32")
		var entry: Dictionary = (rooms[key] as Dictionary).duplicate(true)
		LapSpy_overlay_keys.lap("overlay_keys:33")
		var binding: Array = room_binding(key, catalogue, source)
		LapSpy_overlay_keys.lap("overlay_keys:34")
		var target: String = binding[0]
		LapSpy_overlay_keys.lap("overlay_keys:35")
		if not str(binding[1]).is_empty():
			LapSpy_overlay_keys.lap("overlay_keys:36")
			entry["server_id"] = binding[1]
		LapSpy_overlay_keys.lap("overlay_keys:37")
		var rank: int = binding[2]
		LapSpy_overlay_keys.lap("overlay_keys:38")
		note_binding(table, ROOM, key, [target, binding[1]])
		LapSpy_overlay_keys.lap("overlay_keys:39")
		bind_frames(entry, catalogue, table, source)
		LapSpy_overlay_keys.lap("overlay_keys:40")
		if not bound.has(target):
			LapSpy_overlay_keys.lap("overlay_keys:41")
			bound[target] = entry
			LapSpy_overlay_keys.lap("overlay_keys:42")
			ranks[target] = rank
		elif rank > int(ranks[target]):
			LapSpy_overlay_keys.lap("overlay_keys:44")
			(bound[target] as Dictionary).merge(entry, true)
			LapSpy_overlay_keys.lap("overlay_keys:45")
			ranks[target] = rank
		else:
			LapSpy_overlay_keys.lap("overlay_keys:47")
			entry.merge(bound[target], true)
			LapSpy_overlay_keys.lap("overlay_keys:48")
			bound[target] = entry
	LapSpy_overlay_keys.lap("overlay_keys:49")
	candidate["rooms"] = bound

static func room_binding(key: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> Array:
	LapSpy_overlay_keys.lap("overlay_keys:52")
	if key.begins_with(SERVER_PREFIX):
		LapSpy_overlay_keys.lap("overlay_keys:53")
		var server: String = key.trim_prefix(SERVER_PREFIX)
		LapSpy_overlay_keys.lap("overlay_keys:54")
		var id: String = catalogue.room_table.by_server(server) if catalogue != null else ""
		LapSpy_overlay_keys.lap("overlay_keys:55")
		return [id, server, 2] if not id.is_empty() else [key, "", 2]
	LapSpy_overlay_keys.lap("overlay_keys:56")
	if SpaceIds.stored_key(key):
		LapSpy_overlay_keys.lap("overlay_keys:57")
		var target: String = SpaceIds.bound_key(key, catalogue, source)
		LapSpy_overlay_keys.lap("overlay_keys:58")
		var gained: String = ""
		LapSpy_overlay_keys.lap("overlay_keys:59")
		if target != key and catalogue != null and catalogue.room_table.has(target):
			LapSpy_overlay_keys.lap("overlay_keys:60")
			gained = catalogue.room_table.server_of(target)
		LapSpy_overlay_keys.lap("overlay_keys:61")
		return [target, gained, 0]
	LapSpy_overlay_keys.lap("overlay_keys:62")
	return [key, "", 1]

## The kinds of binding a load makes (note_binding(), resolve()): a room's key as bind_rooms() binds it, a room key inside
## a space's entry (SpaceIds.bound_key()), a space's id or a frame (SpaceIds.bound_space_id()), a found layer's room key
## (found_room()).
const ROOM: String = "room"
const KEY: String = "key"
const SPACE: String = "space"
const FOUND: String = "found"

## Notes in `table` (where it is a Dictionary) that `key` of `kind` was bound to `value`.
static func note_binding(table: Variant, kind: String, key: String, value: Variant) -> void:
	LapSpy_overlay_keys.lap("overlay_keys:74")
	if table is Dictionary:
		LapSpy_overlay_keys.lap("overlay_keys:75")
		var section: Dictionary = (table as Dictionary).get_or_add(kind, {})
		LapSpy_overlay_keys.lap("overlay_keys:76")
		section[key] = value

## What a key of `kind` is bound to in `catalogue`, as the bind_*() note it: what a binding table is checked against. A
## binding table is the compiled shipped layers' (OverlayCompiled), so its keys are RoomKey.Source.SHIPPED.
static func resolve(kind: String, key: String, catalogue: MapCatalogue) -> Variant:
	LapSpy_overlay_keys.lap("overlay_keys:81")
	match kind:
		ROOM:
			LapSpy_overlay_keys.lap("overlay_keys:83")
			var binding: Array = room_binding(key, catalogue)
			LapSpy_overlay_keys.lap("overlay_keys:84")
			return [binding[0], binding[1]]
		KEY:
			LapSpy_overlay_keys.lap("overlay_keys:86")
			return SpaceIds.bound_key(key, catalogue)
		SPACE:
			LapSpy_overlay_keys.lap("overlay_keys:88")
			return SpaceIds.bound_space_id(key, catalogue)
		FOUND:
			LapSpy_overlay_keys.lap("overlay_keys:90")
			return found_room(key, catalogue)
	LapSpy_overlay_keys.lap("overlay_keys:91")
	return null

## SpaceIds.bound_space_id(), noted in `table`.
static func bound_space(id: String, catalogue: MapCatalogue, table: Variant, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	LapSpy_overlay_keys.lap("overlay_keys:95")
	var bound: String = SpaceIds.bound_space_id(id, catalogue, source)
	LapSpy_overlay_keys.lap("overlay_keys:96")
	note_binding(table, SPACE, id, bound)
	LapSpy_overlay_keys.lap("overlay_keys:97")
	return bound

## The same for the `spaces` section: the rooms each space names, adds and takes out, its anchor and its
## seed, and its own id where that embeds a room's key. A space named twice in one file, by a map id and by
## a fingerprint, is merged as a room is, the map id's entry winning field by field.
static func bind_spaces(candidate: Dictionary, catalogue: MapCatalogue, table: Variant = null, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> void:
	LapSpy_overlay_keys.lap("overlay_keys:103")
	if catalogue == null:
		LapSpy_overlay_keys.lap("overlay_keys:104")
		return
	LapSpy_overlay_keys.lap("overlay_keys:105")
	var spaces: Dictionary = candidate.get("spaces", {})
	LapSpy_overlay_keys.lap("overlay_keys:106")
	var bound: Dictionary = {}
	LapSpy_overlay_keys.lap("overlay_keys:107")
	var ranks: Dictionary = {}
	LapSpy_overlay_keys.lap("overlay_keys:108")
	var translate: Callable = func(room: String) -> String:
		LapSpy_overlay_keys.lap("overlay_keys:109")
		var key: String = SpaceIds.bound_key(room, catalogue, source)
		LapSpy_overlay_keys.lap("overlay_keys:110")
		note_binding(table, KEY, room, key)
		LapSpy_overlay_keys.lap("overlay_keys:111")
		return key
	LapSpy_overlay_keys.lap("overlay_keys:112")
	var member: Callable = func(room: String) -> String:
		LapSpy_overlay_keys.lap("overlay_keys:113")
		var bound_member: String = found_room(room, catalogue, source)
		LapSpy_overlay_keys.lap("overlay_keys:114")
		note_binding(table, FOUND, room, bound_member)
		LapSpy_overlay_keys.lap("overlay_keys:115")
		return bound_member
	LapSpy_overlay_keys.lap("overlay_keys:116")
	for key: String in spaces:
		LapSpy_overlay_keys.lap("overlay_keys:117")
		var entry: Dictionary = space_keys(spaces[key], translate, member)
		# A hand's stored parent (FEAT.83 step 2) is a space's id, bound as one.
		LapSpy_overlay_keys.lap("overlay_keys:119")
		if entry.get("parent") is String and not str(entry["parent"]).is_empty():
			LapSpy_overlay_keys.lap("overlay_keys:120")
			entry["parent"] = bound_space(str(entry["parent"]), catalogue, table, source)
		LapSpy_overlay_keys.lap("overlay_keys:121")
		var target: String = bound_space(key, catalogue, table, source)
		LapSpy_overlay_keys.lap("overlay_keys:122")
		var rank: int = 1 if target == key else 0
		LapSpy_overlay_keys.lap("overlay_keys:123")
		if not bound.has(target):
			LapSpy_overlay_keys.lap("overlay_keys:124")
			bound[target] = entry
			LapSpy_overlay_keys.lap("overlay_keys:125")
			ranks[target] = rank
		elif rank > int(ranks[target]):
			LapSpy_overlay_keys.lap("overlay_keys:127")
			(bound[target] as Dictionary).merge(entry, true)
			LapSpy_overlay_keys.lap("overlay_keys:128")
			ranks[target] = rank
		else:
			LapSpy_overlay_keys.lap("overlay_keys:130")
			entry.merge(bound[target], true)
			LapSpy_overlay_keys.lap("overlay_keys:131")
			bound[target] = entry
	LapSpy_overlay_keys.lap("overlay_keys:132")
	candidate["spaces"] = bound

static func portable_key(key: String, catalogue: MapCatalogue) -> String:
	LapSpy_overlay_keys.lap("overlay_keys:135")
	if catalogue == null or not catalogue.room_table.has(key) or not catalogue.room_table.server_of(key).is_empty():
		LapSpy_overlay_keys.lap("overlay_keys:136")
		return key
	LapSpy_overlay_keys.lap("overlay_keys:137")
	return catalogue.stable_key(key)

## A space's id as written: `house:2447` is `house:mm:2447` where room 2447 has no MUME id.
static func portable_space_id(id: String, catalogue: MapCatalogue) -> String:
	LapSpy_overlay_keys.lap("overlay_keys:141")
	return SpaceIds.map_space_id(id, func(part: String) -> String: return portable_key(part, catalogue))

## A space's entry with each room key it holds passed through `translate`: the rooms it names, adds and
## takes out, its seed, its main way's room (`front`), the room inside it names (`into`) and the room of each way its
## Portals serve (`portals`' keys). Its `one_roof` groups go through `member`. A copy; the entry is left as it was.
static func space_keys(entry: Dictionary, translate: Callable, member: Callable = Callable()) -> Dictionary:
	LapSpy_overlay_keys.lap("overlay_keys:147")
	var result: Dictionary = entry.duplicate(true)
	LapSpy_overlay_keys.lap("overlay_keys:148")
	for field: String in ["rooms", "add", "remove", "house_join"]:
		LapSpy_overlay_keys.lap("overlay_keys:149")
		if result.get(field) is Array:
			LapSpy_overlay_keys.lap("overlay_keys:150")
			var keys: Array = []
			LapSpy_overlay_keys.lap("overlay_keys:151")
			for key: Variant in result[field]:
				LapSpy_overlay_keys.lap("overlay_keys:152")
				keys.append(str(translate.call(key)) if key is String else key)
			LapSpy_overlay_keys.lap("overlay_keys:153")
			result[field] = keys
	LapSpy_overlay_keys.lap("overlay_keys:154")
	if result.get("one_roof") is Array:
		LapSpy_overlay_keys.lap("overlay_keys:155")
		var bind: Callable = member if member.is_valid() else translate
		LapSpy_overlay_keys.lap("overlay_keys:156")
		var groups: Array = []
		LapSpy_overlay_keys.lap("overlay_keys:157")
		for group: Variant in result["one_roof"]:
			LapSpy_overlay_keys.lap("overlay_keys:158")
			groups.append((group as Array).map(func(key: Variant) -> Variant: return str(bind.call(key)) if key is String else key) if group is Array else group)
		LapSpy_overlay_keys.lap("overlay_keys:159")
		result["one_roof"] = groups
	LapSpy_overlay_keys.lap("overlay_keys:160")
	if result.get("seed") is String:
		LapSpy_overlay_keys.lap("overlay_keys:161")
		result["seed"] = str(translate.call(result["seed"]))
	LapSpy_overlay_keys.lap("overlay_keys:162")
	if result.get("into") is String:
		LapSpy_overlay_keys.lap("overlay_keys:163")
		result["into"] = str(translate.call(result["into"]))
	LapSpy_overlay_keys.lap("overlay_keys:164")
	if result.get("front") is String and not str(result["front"]).is_empty():
		LapSpy_overlay_keys.lap("overlay_keys:165")
		var way: PackedStringArray = SpaceIds.way_of(str(result["front"]))
		LapSpy_overlay_keys.lap("overlay_keys:166")
		result["front"] = SpaceIds.way_key(str(translate.call(way[0])), way[1])
	LapSpy_overlay_keys.lap("overlay_keys:167")
	if result.get("portals") is Dictionary:
		LapSpy_overlay_keys.lap("overlay_keys:168")
		var portals: Dictionary = {}
		LapSpy_overlay_keys.lap("overlay_keys:169")
		for key: Variant in result["portals"]:
			LapSpy_overlay_keys.lap("overlay_keys:170")
			var way: PackedStringArray = SpaceIds.way_of(str(key))
			LapSpy_overlay_keys.lap("overlay_keys:171")
			portals[str(key) if way[0].is_empty() else SpaceIds.way_key(str(translate.call(way[0])), way[1])] = result["portals"][key]
		LapSpy_overlay_keys.lap("overlay_keys:172")
		result["portals"] = portals
	LapSpy_overlay_keys.lap("overlay_keys:173")
	return result

## The space a room's `local` names (its place and size there), bound as space ids are.
static func bind_frames(entry: Dictionary, catalogue: MapCatalogue, table: Variant = null, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> void:
	LapSpy_overlay_keys.lap("overlay_keys:177")
	if entry.get("local") is Dictionary and (entry["local"] as Dictionary).get("space") is String:
		LapSpy_overlay_keys.lap("overlay_keys:178")
		entry["local"]["space"] = bound_space(str(entry["local"]["space"]), catalogue, table, source)

## The same, written: a copy of the entry with each frame by the key a file keeps.
static func portable_frames(entry: Dictionary, catalogue: MapCatalogue) -> Dictionary:
	LapSpy_overlay_keys.lap("overlay_keys:182")
	var result: Dictionary = entry.duplicate(true)
	LapSpy_overlay_keys.lap("overlay_keys:183")
	if result.get("local") is Dictionary and (result["local"] as Dictionary).get("space") is String:
		LapSpy_overlay_keys.lap("overlay_keys:184")
		result["local"]["space"] = portable_space_id(str(result["local"]["space"]), catalogue)
	LapSpy_overlay_keys.lap("overlay_keys:185")
	return result

## found.json's keys (FoundLayer; docs/current/map-knowledge.md, "The found layer"), bound as a load reads them: its `rooms` as
## bind_rooms() binds an overlay's; each space's id, and its `parent`, as bind_spaces() binds a space's id (a `mume:`
## key stays in an id, which is how SpaceRules names a space); and every room the spaces and the facts name to the
## map id it has here (found_room()), since what SpaceRulesLoad.as_rules() hands the layout is SpaceRules' shape, whose
## members are map ids. A key this map cannot resolve stays as it is; as_rules() leaves it out. `retired`, `held` and
## `bake` are the tool's and are left as written. Nothing to bind without a catalogue.
static func bind_found(candidate: Dictionary, catalogue: MapCatalogue, table: Variant = null, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> void:
	LapSpy_overlay_keys.lap("overlay_keys:194")
	if catalogue == null:
		LapSpy_overlay_keys.lap("overlay_keys:195")
		return
	LapSpy_overlay_keys.lap("overlay_keys:196")
	bind_rooms(candidate, catalogue, table, source)
	LapSpy_overlay_keys.lap("overlay_keys:197")
	var room: Callable = func(key: String) -> String:
		LapSpy_overlay_keys.lap("overlay_keys:198")
		var bound: String = found_room(key, catalogue, source)
		LapSpy_overlay_keys.lap("overlay_keys:199")
		note_binding(table, FOUND, key, bound)
		LapSpy_overlay_keys.lap("overlay_keys:200")
		return bound
	LapSpy_overlay_keys.lap("overlay_keys:201")
	var spaces: Dictionary = candidate.get("spaces", {})
	LapSpy_overlay_keys.lap("overlay_keys:202")
	var bound: Dictionary = {}
	LapSpy_overlay_keys.lap("overlay_keys:203")
	for id: String in spaces:
		LapSpy_overlay_keys.lap("overlay_keys:204")
		var entry: Dictionary = space_keys(spaces[id], room)
		LapSpy_overlay_keys.lap("overlay_keys:205")
		if entry.get("own") is Array:
			LapSpy_overlay_keys.lap("overlay_keys:206")
			entry["own"] = (entry["own"] as Array).map(func(key: Variant) -> Variant: return room.call(key) if key is String else key)

		LapSpy_overlay_keys.lap("overlay_keys:208")
		if entry.get("parent") is String and not str(entry["parent"]).is_empty():
			LapSpy_overlay_keys.lap("overlay_keys:209")
			entry["parent"] = bound_space(str(entry["parent"]), catalogue, table, source)
		LapSpy_overlay_keys.lap("overlay_keys:210")
		bound[bound_space(id, catalogue, table, source)] = entry
	LapSpy_overlay_keys.lap("overlay_keys:211")
	candidate["spaces"] = bound
	LapSpy_overlay_keys.lap("overlay_keys:212")
	var facts: Dictionary = candidate.get("facts", {})
	LapSpy_overlay_keys.lap("overlay_keys:213")
	for fact: String in facts:
		LapSpy_overlay_keys.lap("overlay_keys:214")
		var value: Variant = facts[fact]
		LapSpy_overlay_keys.lap("overlay_keys:215")
		if value is Dictionary:
			LapSpy_overlay_keys.lap("overlay_keys:216")
			var keyed: Dictionary = {}
			LapSpy_overlay_keys.lap("overlay_keys:217")
			for key: String in value:
				LapSpy_overlay_keys.lap("overlay_keys:218")
				keyed[room.call(key)] = value[key]
			LapSpy_overlay_keys.lap("overlay_keys:219")
			facts[fact] = keyed
		elif value is Array:
			LapSpy_overlay_keys.lap("overlay_keys:221")
			facts[fact] = (value as Array).map(func(key: Variant) -> Variant: return room.call(key) if key is String else key)

static func found_room(key: String, catalogue: MapCatalogue, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	LapSpy_overlay_keys.lap("overlay_keys:224")
	if catalogue == null:
		LapSpy_overlay_keys.lap("overlay_keys:225")
		return key
	LapSpy_overlay_keys.lap("overlay_keys:226")
	if key.begins_with(SERVER_PREFIX):
		LapSpy_overlay_keys.lap("overlay_keys:227")
		var id: String = catalogue.room_table.by_server(key.trim_prefix(SERVER_PREFIX))
		LapSpy_overlay_keys.lap("overlay_keys:228")
		return id if not id.is_empty() else key
	LapSpy_overlay_keys.lap("overlay_keys:229")
	return SpaceIds.bound_key(key, catalogue, source)

static func revalidate(overlay: MapOverlay, catalogue: MapCatalogue) -> void:
	LapSpy_overlay_keys.lap("overlay_keys:232")
	if catalogue == null:
		LapSpy_overlay_keys.lap("overlay_keys:233")
		return
	LapSpy_overlay_keys.lap("overlay_keys:234")
	var data: Dictionary = overlay.data
	LapSpy_overlay_keys.lap("overlay_keys:235")
	var warnings: Array[String] = overlay.warnings
	LapSpy_overlay_keys.lap("overlay_keys:236")
	for id: String in data["rooms"]:
		LapSpy_overlay_keys.lap("overlay_keys:237")
		if id.begins_with(SERVER_PREFIX) or SpaceIds.stored_key(id):
			LapSpy_overlay_keys.lap("overlay_keys:238")
			warnings.append("Overlay room %s is not in this map; kept for one that has it" % id)
			LapSpy_overlay_keys.lap("overlay_keys:239")
			continue
		LapSpy_overlay_keys.lap("overlay_keys:240")
		if not catalogue.room_table.has(id):
			LapSpy_overlay_keys.lap("overlay_keys:241")
			warnings.append("Unresolved overlay room: " + id)
			LapSpy_overlay_keys.lap("overlay_keys:242")
			continue
		LapSpy_overlay_keys.lap("overlay_keys:243")
		var recorded: String = str(data["rooms"][id].get("server_id", ""))
		LapSpy_overlay_keys.lap("overlay_keys:244")
		var actual: String = catalogue.room_table.server_of(id)
		LapSpy_overlay_keys.lap("overlay_keys:245")
		if not recorded.is_empty() and not actual.is_empty() and recorded != actual:
			LapSpy_overlay_keys.lap("overlay_keys:246")
			warnings.append("Room %s now has server id %s, overlay expected %s" % [id, actual, recorded])

## Points the hand's positions and sizes made in space `old_id` at `new_id` instead ("" for the world):
## for a space whose id changed -- its door room did, or a hand's space took over from a rules' one -- so
## that they are applied again. In memory: each line changed now differs from the layers under the
## edited file and is written at the next save, and the caller marks the overlay unsaved. Returns the
## rooms changed, sorted.
static func repoint_frame(overlay: MapOverlay, old_id: String, new_id: String) -> Array[String]:
	LapSpy_overlay_keys.lap("overlay_keys:254")
	var changed: Array[String] = []
	LapSpy_overlay_keys.lap("overlay_keys:255")
	if old_id.is_empty() or old_id == new_id:
		LapSpy_overlay_keys.lap("overlay_keys:256")
		return changed
	LapSpy_overlay_keys.lap("overlay_keys:257")
	var rooms: Dictionary = overlay.rooms()
	LapSpy_overlay_keys.lap("overlay_keys:258")
	for key: Variant in rooms:
		LapSpy_overlay_keys.lap("overlay_keys:259")
		if not rooms[key] is Dictionary:
			LapSpy_overlay_keys.lap("overlay_keys:260")
			continue
		LapSpy_overlay_keys.lap("overlay_keys:261")
		var touched: bool = SpaceSchema.repoint_room(rooms[key], old_id, new_id)
		LapSpy_overlay_keys.lap("overlay_keys:262")
		if touched:
			LapSpy_overlay_keys.lap("overlay_keys:263")
			changed.append(str(key))
	LapSpy_overlay_keys.lap("overlay_keys:264")
	if not changed.is_empty():
		LapSpy_overlay_keys.lap("overlay_keys:265")
		overlay.forget_resolved()
	LapSpy_overlay_keys.lap("overlay_keys:266")
	changed.sort()
	LapSpy_overlay_keys.lap("overlay_keys:267")
	return changed

## The key of a room that outlasts an export of the map: `mume:<server id>` where the game supplied
## one, else `mm:<MMapper id>` (MapCatalogue.unserved_key(), FIX.915); never the map file's hash nor the room's words. What a
## file keys a room by, and what its procedural appearance is seeded from.
static func stable_key(catalogue: MapCatalogue, id: String) -> String:
	LapSpy_overlay_keys.lap("overlay_keys:273")
	return RoomKey.of(catalogue, id, RoomKey.Purpose.PORTABLE)
