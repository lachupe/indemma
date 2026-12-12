class_name ProfileKnowledge
extends Node

# What one profile knows of the map: the rooms its body has stood in and the secret doors it has
# found. Discovery mode draws the map from it (DiscoveryPolicy, docs/current/hud-and-input.md, "Discovery mode"), and it is kept
# the same whether the mode is on or off.
#
#     <profile folder>/knowledge.json
#     {"schema": 1,
#      "rooms":      {key: {"first": unix, "last": unix, "visits": n, "src": "live" | "offline",
#                             "fp": "…", "mume": "<server id>"}},
#      "exits":      {key: {direction: {"found": unix, "src": "live", "evidence": "observed-open" |
#                             "listed" | "traversed" | "same-door" | "searched", "door": "<name>", "targets": [map ids], "fp": "…",
#                             "used": unix}}},   "found" for a secret door found; "used" for a way walked live (FEAT.11:
#                    its road signs stand from then on in Discovery mode), either or both
#      "glimpsed":   {},   not filled: Discovery mode maps only the rooms entered
#      "zones":      {zone key: {"found": unix, "told": unix}},   the Zones (FEAT.6) of rooms entered: "told" once
#                    the Zone found notice was shown, 0 where the Zone counted silently (found before, or with the
#                    mode off)
#      "mume_known": {}}   not filled: MUME's own Room.Known list, which maps nothing either
#
# A room is keyed by the id MUME gives it, "mume:<server id>", which survives the map being
# exported again. The rooms MUME gave no id are keyed "local:<map id>" instead, and carry the map's
# fingerprint of the room (MapCatalogue.room_fingerprint(), the same the overlay keys such a room by:
# its name, description, terrain, exits and the rooms they lead to), so that a later map in which that
# id names another room can be told apart, and the room found again under its new id. When a map is
# loaded, rekey() moves every record whose id now names another room to the room with its fingerprint,
# and brings records made before this fingerprint -- which hashed the name and description alone -- up
# to it.
#
# Where a visit came from is kept with it. "live" is a room MUME itself named in a GMCP Room.Info
# that MMapper, attached to the game, then reported the body in; "offline" is the explorer's own
# step by a known way into the next room. Nothing else is recorded -- not a room chosen from the
# search or a menu, nor a position MMapper reported without a Room.Info, which is what _map goto
# and MMapper's offline moves produce (map_explorer.gd, note_visit()). A room visited both ways
# is "live": the stronger evidence wins. A "local:" room entered live keeps the MUME id the
# Room.Info gave it as "mume", so that a later map that knows the id can re-key it.
#
# Saved a minute after the first change not yet written (SAVE_DELAY_MS), or sooner at a quiet moment
# (IoQueue.save_due()), as the mob database is, and at once when the window is closed, the profile is
# switched or this node is freed. Nothing is ever written while `persist` is false. The save that comes
# after a change is made on the writer's thread (IoQueue.run()) from a copy of the records (save_copy()), as the mob database's is: turning a
# character who knows the whole map into text was projected at 150-250 ms. At most one is under
# way, a change made meanwhile is saved after it, and the saves made at once (flush()) wait for it
# first.

const SCHEMA: int = 1
const FILE: String = "knowledge.json"
## A save is due this long after the first change not yet written: at most once a minute (IoQueue).
const SAVE_DELAY_MS: int = IoQueue.DB_SAVE_INTERVAL_MS
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var path: String = ""
var persist: bool = true
var data: Dictionary = empty()
var dirty: bool = false
var error: String = ""
## The debounced save: when it is due, the quiet-moment rule, the close and the free (SavedStore).
var saver: SavedStore = SavedStore.new(self, save_at_exit, SAVE_DELAY_MS)
## The save being written on a thread of its own, and the file it goes to.
var _writer: IoJob = null
var _writing_path: String = ""
## The map the records were last brought up to (rekey()): a profile opened later is brought up to it
## too. Held weakly; the knowledge outlives any one map.
var _rekeyed_for: WeakRef = null

static func empty() -> Dictionary:
	return {"schema": SCHEMA, "rooms": {}, "exits": {}, "glimpsed": {}, "mume_known": {}, "zones": {}}

## Reads the knowledge kept in `folder`, or starts with none.
func open(folder: String, keep: bool) -> void:
	flush()
	persist = keep
	error = ""
	path = folder.path_join(FILE) if not folder.is_empty() else ""
	data = empty()
	dirty = false
	saver.clear()
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	var parsed: Dictionary = ProfileStoreScript.read_json(path)
	# A file of another schema is not understood, and not written over either.
	if TypedRead.int_of(parsed, "schema", SCHEMA) != SCHEMA:
		error = "%s has knowledge schema %s; it is left as it is." % [path, str(parsed.get("schema"))]
		persist = false
		return
	# Every section and field is kept, those this client does not know too, to be written back as read.
	data.merge(parsed, true)
	for section: String in ["rooms", "exits", "glimpsed", "mume_known", "zones"]:
		if not data.get(section) is Dictionary:
			data[section] = {}
	# Opened with a map already loaded (a profile switched to): brought up to that map now, as a map loaded
	# later brings it (rekey()).
	var map: MapCatalogue = null
	if _rekeyed_for != null:
		map = _rekeyed_for.get_ref()
	if map != null:
		rekey(map)

## A secret door found: the room's exit `direction`, where the map marks it hidden, seen open
## ("observed-open"), listed by MUME shut ("listed"), walked through ("traversed") or found from the other side ("same-door"). Kept with
## the door's name and a fingerprint of the room; never taken back, whatever the door does after.
## Whether it was new.
func record_secret(catalogue: MapCatalogue, id: String, direction: String, evidence: String) -> bool:
	if not catalogue.rooms.has(id):
		return false
	var entry: Dictionary = TypedRead.dict(TypedRead.dict(catalogue.rooms[id], "exits"), direction)
	if not DiscoveryPolicy.secret_of(catalogue, id, direction):
		return false
	var key: String = key_of(catalogue, id)
	var exits: Dictionary = TypedRead.dict(TypedRead.dict(data, "exits"), key).duplicate()
	var record: Dictionary = TypedRead.dict(exits, direction).duplicate()
	if record.has("found"):
		return false
	record.merge({"found": int(Time.get_unix_time_from_system()), "src": "live",
		"evidence": evidence, "door": str(entry.get("door_name", "")),
		"targets": TypedRead.arr(entry, "outgoing").duplicate(), "fp": DiscoveryPolicy.fingerprint(catalogue, id)}, true)
	exits[direction] = record
	TypedRead.dict(data, "exits")[key] = exits
	touch()
	return true

## A way walked live by the profile's character: the room's exit `direction`, the step MUME confirmed (FEAT.11: an
## exit's road signs stand once it is used, in Discovery mode). Kept as "used", the first time, in the exit's record
## beside a secret's "found", with a fingerprint of the room. Whether it was new.
func record_exit_used(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if not catalogue.rooms.has(id) or not TypedRead.dict(catalogue.rooms[id], "exits").has(direction):
		return false
	var key: String = key_of(catalogue, id)
	var exits: Dictionary = TypedRead.dict(TypedRead.dict(data, "exits"), key).duplicate()
	var record: Dictionary = TypedRead.dict(exits, direction).duplicate()
	if record.has("used"):
		return false
	record["used"] = int(Time.get_unix_time_from_system())
	record["fp"] = DiscoveryPolicy.fingerprint(catalogue, id)
	exits[direction] = record
	TypedRead.dict(data, "exits")[key] = exits
	touch()
	return true

## The key a room is known by: its MUME id where it has one, otherwise its id in this map.
static func key_of(catalogue: MapCatalogue, id: String) -> String:
	return RoomKey.of(catalogue, id, RoomKey.Purpose.PROFILE)

## The fingerprint records were made with before the map's own: the room's name and description alone.
## Read only to bring those records up to date (rekey()).
static func legacy_fingerprint(catalogue: MapCatalogue, id: String) -> String:
	if not catalogue.rooms.has(id):
		return ""
	var words: String = "%s\n%s" % [str(catalogue.rooms[id].get("name", "")), MapCatalogue.first_field(catalogue.rooms[id], "description")]
	return words.sha256_text().left(12)

## Brings the records of rooms without a MUME id up to `catalogue`, the map just loaded. A record whose
## "local:<map id>" names the room it was made in keeps its key, and one made before the map's own
## fingerprint has its "fp" brought up to it. A record whose id names another room here, or none, moves to
## the room with its fingerprint, found by the map's fingerprint or by the old one where exactly one room
## without a MUME id has it. A record whose room has a MUME id here -- the one a live visit gave it
## ("mume"), or its own in this map -- moves under "mume:<id>". A record moved onto one already there is
## merged with it: the visits added up, the first and last kept, a live visit winning. A record with no
## fingerprint, or one found in no way, is kept as it is, for a map that has its room. Returns
## {"moved", "updated", "unresolved"}; anything changed is saved as a change is.
func rekey(catalogue: MapCatalogue) -> Dictionary:
	var counts: Dictionary = {"moved": 0, "updated": 0, "unresolved": 0}
	if catalogue == null:
		return counts
	# The records are changed in place below, so the save being written from them waits (save_copy()).
	finish_writing()
	_rekeyed_for = weakref(catalogue)
	var legacy: Dictionary[String, Array] = {}
	var legacy_ready: bool = false
	var keys: Dictionary[String, bool] = {}
	for section: String in ["rooms", "exits"]:
		for key: Variant in data.get(section, {}):
			if str(key).begins_with("local:"):
				keys[str(key)] = true
	var ordered: Array = keys.keys()
	ordered.sort()
	var moves: Array[Array] = []
	for key: String in ordered:
		var record: Dictionary = TypedRead.dict(data, "rooms").get(key, {})
		var exits: Dictionary = TypedRead.dict(data, "exits").get(key, {})
		var recorded: String = str(record.get("fp", ""))
		if recorded.is_empty():
			for direction: Variant in exits:
				var said: Dictionary = TypedRead.dict(exits, direction)
				if not str(said.get("fp", "")).is_empty():
					recorded = str(said["fp"])
					break
		var id: String = RoomKey.profile_id(key)
		var alias: String = str(record.get("mume", ""))
		var found: String = ""
		if not alias.is_empty() and catalogue.server_ids.has(alias):
			found = str(catalogue.server_ids[alias])
		elif recorded.is_empty():
			found = ""
		elif catalogue.rooms.has(id) and (recorded == DiscoveryPolicy.fingerprint(catalogue, id) or recorded == legacy_fingerprint(catalogue, id)):
			found = id
		else:
			# The profile matches a room by what it shows (its own records' `fp`, not a room key; a follow-up of FIX.915).
			var shown: Array[String] = catalogue.rooms_with_fingerprint(recorded)
			found = shown[0] if shown.size() == 1 else ""
			if found.is_empty():
				if not legacy_ready:
					for room: String in catalogue.rooms:
						if str(catalogue.rooms[room].get("server_id", "")).is_empty():
							var old: String = legacy_fingerprint(catalogue, room)
							if not legacy.has(old):
								legacy[old] = []
							(legacy[old] as Array).append(room)
					legacy_ready = true
				var alike: Array = legacy.get(recorded, [])
				if alike.size() == 1:
					found = str(alike[0])
		if found.is_empty():
			counts["unresolved"] += 1
			continue
		var target: String = key_of(catalogue, found)
		var fresh: String = DiscoveryPolicy.fingerprint(catalogue, found)
		if target != key:
			moves.append([key, target, fresh])
			continue
		var brought: bool = false
		if not record.is_empty() and str(record.get("fp", "")) != fresh:
			record["fp"] = fresh
			brought = true
		for direction: Variant in exits:
			if exits[direction] is Dictionary and str(TypedRead.dict(exits, direction).get("fp", "")) != fresh:
				TypedRead.dict(exits, direction)["fp"] = fresh
				brought = true
		if brought:
			counts["updated"] += 1
	# Every record that moves is taken out before any is put back, so that two rooms whose ids an export
	# swapped do not land on each other.
	var taken: Array[Array] = []
	for move: Array in moves:
		var key: String = move[0]
		taken.append([move[1], move[2], TypedRead.dict(data, "rooms").get(key, {}), TypedRead.dict(data, "exits").get(key, {})])
		TypedRead.dict(data, "rooms").erase(key)
		TypedRead.dict(data, "exits").erase(key)
	for item: Array in taken:
		var target: String = item[0]
		var fresh: String = item[1]
		var record: Dictionary = item[2]
		var exits: Dictionary = item[3]
		if not record.is_empty():
			if target.begins_with("local:"):
				record["fp"] = fresh
			else:
				record.erase("fp")
			TypedRead.dict(data, "rooms")[target] = merged_visits(TypedRead.dict(TypedRead.dict(data, "rooms"), target), record)
		if not exits.is_empty():
			var there: Dictionary = TypedRead.dict(data, "exits").get(target, {})
			for direction: Variant in exits:
				if not there.has(direction):
					var moved: Dictionary = TypedRead.dict(exits, direction).duplicate(true)
					moved["fp"] = fresh
					there[direction] = moved
			TypedRead.dict(data, "exits")[target] = there
		counts["moved"] += 1
	if TypedRead.int_of(counts, "moved") + TypedRead.int_of(counts, "updated") > 0:
		touch()
	return counts

## Two records of one room as one: the visits added up, the first visit the earlier and the last the
## later, live if either was, and whatever else either says, the one already there winning.
static func merged_visits(there: Dictionary, moved: Dictionary) -> Dictionary:
	if there.is_empty():
		return moved
	var result: Dictionary = moved.duplicate(true)
	result.merge(there, true)
	result["visits"] = TypedRead.int_of(there, "visits", 0) + TypedRead.int_of(moved, "visits", 0)
	if there.has("first") and moved.has("first"):
		result["first"] = mini(TypedRead.int_of(there, "first"), TypedRead.int_of(moved, "first"))
	if there.has("last") and moved.has("last"):
		result["last"] = maxi(TypedRead.int_of(there, "last"), TypedRead.int_of(moved, "last"))
	if str(there.get("src", "")) == "live" or str(moved.get("src", "")) == "live":
		result["src"] = "live"
	return result

## The body has come into room `id`. Returns the room's record. Where it is not an `arrival` --
## the first word heard of where the character already stood, perhaps MMapper's replay of it -- a
## room already recorded is only brought up to date, and not counted as visited again. `mume` is
## the MUME id a Room.Info gave a room the map knows none for.
func record_visit(catalogue: MapCatalogue, id: String, source: String, when: int = -1, arrival: bool = true, mume: String = "") -> Dictionary:
	if catalogue == null or not catalogue.rooms.has(id):
		return {}
	var now: int = when if when >= 0 else int(Time.get_unix_time_from_system())
	var key: String = key_of(catalogue, id)
	var rooms: Dictionary = data["rooms"]
	var entry: Dictionary = TypedRead.dict_of(rooms.get(key, {"first": now, "visits": 0, "src": source})).duplicate()
	entry["last"] = now
	if arrival or TypedRead.int_of(entry, "visits", 0) == 0:
		entry["visits"] = TypedRead.int_of(entry, "visits", 0) + 1
	if source == "live":
		entry["src"] = "live"
	if not mume.is_empty() and key.begins_with("local:"):
		entry["mume"] = mume
	if key.begins_with("local:"):
		entry["fp"] = DiscoveryPolicy.fingerprint(catalogue, id)
	rooms[key] = entry
	touch()
	return entry

## A Zone found (FEAT.6, decision 8: a room of it entered), keyed by ZoneBook.key_of(): recorded once, `told` when its
## Zone found notice is shown now. Whether it was new. A record is replaced by a changed copy, never changed in place
## (save_copy()).
func record_zone(key: String, told: bool, when: int = -1) -> bool:
	if key.is_empty():
		return false
	var zones: Dictionary = data["zones"]
	if zones.has(key):
		return false
	var now: int = when if when >= 0 else int(Time.get_unix_time_from_system())
	zones[key] = {"found": now, "told": now if told else 0}
	touch()
	return true

func zone_found(key: String) -> bool:
	return TypedRead.dict(data, "zones").has(key)

func room(key: String) -> Dictionary:
	return TypedRead.dict(data, "rooms").get(key, {})

## Every room record, keyed by room key; live, read-only for callers.
func records() -> Dictionary:
	return data.get("rooms", {})

func room_count() -> int:
	return TypedRead.dict(data, "rooms").size()

func touch() -> void:
	dirty = true
	if persist:
		saver.touch()

## Writes what is not yet written, now, after the save under way on its own thread if there is one.
func flush() -> Error:
	saver.clear()
	finish_writing()
	if not dirty or not persist or path.is_empty():
		return OK
	var result: Error = write_out(path, data)
	if result == OK:
		dirty = false
	else:
		error = "Could not write %s (%s)" % [path, error_string(result)]
	return result

## Starts a save of what is not yet written on a thread of its own, from a copy of the records,
## so that the game does not wait for it. Waits for the next frame instead while an earlier save is
## still being written.
func save_in_background() -> void:
	if _writer != null:
		return
	if not dirty or not persist or path.is_empty():
		saver.clear()
		return
	var copy: Dictionary = save_copy()
	# A change made while the copy is being written makes the knowledge dirty again and is saved
	# after it.
	dirty = false
	_writing_path = path
	saver.began()
	_writer = IoQueue.run(write_out.bind(path, copy), path)

## The records for a save's thread: each section copied, the records in it shared. A record is never
## changed in place while a save may be under way, only replaced by a changed copy (record_visit(),
## record_secret()), and rekey(), which does change them in place, first waits for the save; so the
## thread reads records nothing changes. A deep copy of 30,000 rooms held the game for some 25 ms,
## this one for a few. A new way of recording must keep to it.
func save_copy() -> Dictionary:
	var copy: Dictionary = data.duplicate()
	for section: Variant in copy.keys():
		if copy[section] is Dictionary:
			copy[section] = TypedRead.dict(copy, section).duplicate()
	return copy

## Waits for a save being written on its own thread, if there is one. One that failed leaves the
## knowledge dirty again, to be written with the next change or at once when it closes.
func finish_writing() -> void:
	if _writer == null:
		return
	var result: Error = _writer.wait_to_finish()
	_writer = null
	if result != OK:
		error = "Could not write %s (%s)" % [_writing_path, error_string(result)]
		dirty = true
	_writing_path = ""

## Writes `records` to `file`. It touches nothing of the knowledge's own, so that it can run on a
## thread of its own with a copy of the records.
static func write_out(file: String, records: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	# Written without indentation: laid out for reading, a save took up to 200 ms for a character
	# who knows most of the map, and it comes every few seconds while walking.
	return JsonFile.write(file, records, JsonFile.Style.COMPACT)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"save")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	if _writer != null and not _writer.is_alive():
		finish_writing()
	# At most once a DB_SAVE_INTERVAL_MS, or sooner at a quiet moment (IoQueue.save_due()).
	if saver.due():
		save_in_background()

func _notification(what: int) -> void:
	saver.notify(what)

## What is left to write, written (the close request, the free, and QuitExit before the process ends without the free).
## Whether it wrote.
func save_at_exit() -> bool:
	finish_writing()
	var wrote: bool = dirty and persist and not path.is_empty()
	flush()
	return wrote
