class_name MapCatalogue
extends RefCounted

var room_table := RoomTable.new()
var source_path: String = ""
var bake_folder: String = ""
var source_hash: String = ""
var loaded_from: String = ""
var xml_version: String = ""
var error: String = ""
var warnings: Array[String] = []
var gem_drafts: Dictionary = {}
var load_ms: int = 0
var place_floors: Variant = null
var open_skies: Dictionary = {}
var house_floors: Dictionary = {}
var rock_floors: Dictionary = {}
var laid_floors: Dictionary = {}
var dry_rooms: Dictionary = {}
var place_floor_lock := Mutex.new()
var _city_streets: Variant = null
var _city_lock := Mutex.new()
const CITY_MIN: int = 30
var markers: Array[Dictionary] = []
var mob_marks: Dictionary[String, PackedStringArray] = {}
const MARK_REACH: float = 3.5
var layout: MapLayout
var land_inputs: LandInputsFile = null
var discovery: RefCounted = null
var discovery_lock := Mutex.new()
var _all_ways := WayKnowledge.new()
var maze: RefCounted = null

const FINGERPRINT_LETTERS: Dictionary[String, String] = {"north": "N", "south": "S", "east": "E", "west": "W", "up": "U", "down": "D"}
const FINGERPRINT_LENGTH: int = 12
const LINEAGE_PREFIX: String = RoomKey.LINEAGE_PREFIX
const LINEAGE_FILE: String = "res://data/world/map_lineage.json"
const LINEAGE_MIN_ANCHORS: int = 8
const LINEAGE_SHARE: float = 0.75
var lineage_state: String = "unchecked"
var lineage_why: String = ""
var unresolved_keys: Dictionary[String, String] = {}
const UNRESOLVED_TOLD: int = 8
var fingerprint_census: Dictionary = {}
var _fingerprints: Dictionary[String, String] = {}
var _keys: Dictionary[String, String] = {}
var _keys_for: int = -1
var _by_fingerprint: Dictionary[String, Array] = {}
var _by_fingerprint_for: int = -1
var _fingerprint_lock := Mutex.new()

var _derived: Dictionary = {}
var _memo_lock := Mutex.new()

func derived_get(table: StringName, key: Variant) -> Variant:
	_memo_lock.lock()
	var kept: Variant = (_derived.get(table, {}) as Dictionary).get(key)
	_memo_lock.unlock()
	return kept

func derived_keep(table: StringName, key: Variant, value: Variant) -> Variant:
	_memo_lock.lock()
	if not _derived.has(table):
		_derived[table] = {}
	var memo: Dictionary = _derived[table]
	if memo.has(key):
		value = memo[key]
	else:
		memo[key] = value
	_memo_lock.unlock()
	return value

func derived_drop(table: StringName) -> void:
	_memo_lock.lock()
	_derived.erase(table)
	_memo_lock.unlock()

func derived_set(table: StringName, key: Variant, value: Variant) -> void:
	_memo_lock.lock()
	if not _derived.has(table):
		_derived[table] = {}
	(_derived[table] as Dictionary)[key] = value
	_memo_lock.unlock()

func mapped(id: String) -> bool:
	return room_table.has(id) and (discovery == null or discovery.mapped(id))

func placed(id: String) -> bool:
	return room_table.has(id) and not layout.undrawn(id)

func drawn(id: String) -> bool:
	return room_table.has(id) and (discovery == null or discovery.drawn(id)) and not layout.undrawn(id)

func discovering() -> bool:
	return discovery != null and discovery.discovering()

func side_concealed(row: Dictionary) -> bool:
	return discovery != null and discovery.side_concealed(row)

func side_unknown(id: String, side: int) -> bool:
	return discovery != null and discovery.side_unknown(self, id, side, layout.beside(id, side))

func houses_standing() -> Dictionary:
	return discovery.houses_standing(self) if discovery != null else {}

func house_parted(house: Array) -> bool:
	return discovery != null and discovery.house_parted(self, house)

func house_shut(house: Array, kept: Callable) -> bool:
	return discovery != null and discovery.house_shut(self, house, kept)

func way_buried(id: String, direction: String) -> bool:
	return discovery != null and discovery.way_buried(self, id, direction)

func vertical_way_hidden(id: String, direction: String) -> bool:
	return discovery != null and discovery.vertical_way_hidden(self, id, direction)

func deathtrap(id: String) -> bool:
	return "DEATHTRAP" in room_table.values(id, "loadflag")

func city_street(id: String) -> bool:
	_city_lock.lock()
	if _city_streets == null:
		_city_streets = _make_city_streets()
	var streets: Dictionary = _city_streets
	_city_lock.unlock()
	return streets.has(id)

func _make_city_streets() -> Dictionary:
	var terrain: PackedStringArray = room_table.column("terrain")
	var near: Dictionary[int, Array] = {}
	for number: int in room_table.size():
		if terrain[number] != "CITY":
			continue
		for direction: String in room_table.exits_at(number):
			for target: int in room_table.leads_at(number, direction):
				if target != number and terrain[target] == "CITY":
					(near.get_or_add(number, []) as Array).append(target)
					(near.get_or_add(target, []) as Array).append(number)
	var out: Dictionary = {}
	var seen := PackedByteArray()
	seen.resize(room_table.size())
	for start: int in room_table.size():
		if seen[start] == 1 or terrain[start] != "CITY":
			continue
		var group: PackedInt32Array = [start]
		seen[start] = 1
		var at: int = 0
		while at < group.size():
			for next: int in near.get(group[at], []):
				if seen[next] == 0:
					seen[next] = 1
					group.append(next)
			at += 1
		if group.size() >= CITY_MIN:
			for number: int in group:
				out[room_table.id_at(number)] = true
	return out

func exits_of(id: String) -> Dictionary:
	if not BuildClock.on:
		return _exits_of_body(id)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _exits_of_body(id)
	BuildClock.leave(&"catalogue.exits_of", clock_at)
	return result

func _exits_of_body(id: String) -> Dictionary:
	if not room_table.has(id):
		return {}
	return room_table.exits(id) if discovery == null else discovery.exits(self, id)

func known_outgoing(id: String, direction: String) -> Array[String]:
	if discovery == null or not room_table.has(id):
		return room_table.outgoing(id, direction)
	return discovery.known_outgoing(self, id, direction)

func known_targets(id: String, direction: String) -> Array[String]:
	if not room_table.has(id):
		return []
	return room_table.leads(id, direction) if discovery == null else discovery.known_targets(self, id, direction)

var rule_settings: RefCounted = null

func _init() -> void:
	layout = MapLayout.new(self)

const SHARED_WITH_SIBLING: Array[String] = ["room_table", "source_path", "source_hash", "loaded_from", "xml_version",
	"warnings", "load_ms", "markers", "mob_marks", "fingerprint_census", "_fingerprints", "_keys",
	"_keys_for", "_by_fingerprint", "_by_fingerprint_for", "_fingerprint_lock", "rule_settings", "lineage_state",
	"lineage_why", "unresolved_keys"]

func knowledge() -> WayKnowledge:
	var held: WayKnowledge = discovery as WayKnowledge
	return held if held != null else _all_ways

func begin_with(ways: WayKnowledge) -> void:
	assert(discovery == null, "a map is given its knowledge once, before anything asks it")
	discovery = ways

func sibling() -> MapCatalogue:
	var other := MapCatalogue.new()
	for field: String in SHARED_WITH_SIBLING:
		other.set(field, get(field))
	other.bake_folder = BakeFolder.folder()
	other.layout = MapLayout.new(other)
	return other

const COUNT_EVERY: int = 500
const FILES_AT_ONCE: int = 16
const PACKED: String = BakeFolder.MAP_TABLE
const TEXT: String = "the seed's text"

func load_map(path: String, counter: Callable = Callable(), parallel: bool = true) -> bool:
	var started: int = Time.get_ticks_msec()
	source_path = path
	bake_folder = BakeFolder.folder()
	if not MapSeed.is_seed(path):
		return fail("Cannot open map: " + path)
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files(path)
	source_hash = MapSeed.sum(files, parallel)
	var packed: bool = take_packed(bake_folder.path_join(BakeFolder.MAP_TABLE), bake_folder.path_join(RoomTable.MANIFEST))
	loaded_from = PACKED if packed else TEXT
	if loaded_from == TEXT and not read_text(files, counter, parallel):
		return false
	if counter.is_valid():
		counter.call(room_table.size())
	place_mob_marks()
	index_fingerprints()
	check_lineage()
	load_ms = Time.get_ticks_msec() - started
	print("Map: %d rooms from %s in %d ms" % [room_table.size(), loaded_from, load_ms])
	return true

func take_packed(path: String, manifest: String) -> bool:
	var head: Dictionary = room_table.take_file(path, manifest, source_hash)
	if head.is_empty():
		return false
	xml_version = head["map_version"]
	markers.assign(head["markers"])
	note_shared_cells()
	return true

func read_text(files: Dictionary[String, PackedByteArray], counter: Callable, parallel: bool) -> bool:
	var head: MapSeed.Parsed = MapSeed.parse_items(files[MapSeed.MAP_FILE].get_string_from_utf8(), MapSeed.MAP_FILE)
	if not head.error.is_empty():
		return fail(head.error)
	for item: Array in head.items:
		if item[0] == "version":
			xml_version = item[1]
	if files.has(MapSeed.MARKERS_FILE):
		var marks: MapSeed.Parsed = MapSeed.parse_markers(files[MapSeed.MARKERS_FILE].get_string_from_utf8(), MapSeed.MARKERS_FILE)
		if not marks.error.is_empty():
			return fail(marks.error)
		markers.assign(marks.items)
	files.erase(MapSeed.MAP_FILE)
	files.erase(MapSeed.MARKERS_FILE)
	while not files.is_empty():
		var names: PackedStringArray = PackedStringArray(files.keys().slice(0, FILES_AT_ONCE))
		var texts: Array[PackedByteArray] = []
		for name: String in names:
			texts.append(files[name])
			files.erase(name)
		var parsed: Array[MapSeed.Parsed] = []
		parsed.resize(names.size())
		if parallel:
			FanOut.run(MapCatalogue._parse_file.bind(names, texts, parsed), names.size(), "MapCatalogue seed files")
		else:
			for k: int in names.size():
				_parse_file(k, names, texts, parsed)
		for k: int in names.size():
			if not _index_file(names[k], parsed[k], counter):
				return false
	if room_table.is_empty():
		return fail("The map seed holds no room: " + source_path)
	room_table.settle()
	ExitRule.finish_doors(room_table)
	room_table.forget_pools()
	note_shared_cells()
	return true

func _index_file(file: String, parsed: MapSeed.Parsed, counter: Callable) -> bool:
	if parsed == null:
		return fail("Cannot read " + file)
	if not parsed.error.is_empty():
		return fail(parsed.error)
	var block: String = file.get_file().get_basename()
	for room: Dictionary in parsed.rooms:
		var id: String = room["room_id"]
		if not block.is_valid_int() or int(id) / MapSeed.BLOCK != int(block) or room_table.has(id):
			return fail("Missing, invalid or duplicate local room ID: %s (%s)" % [id, file.get_file()])
		if not index_room(room):
			return false
		if counter.is_valid() and room_table.size() % COUNT_EVERY == 0:
			counter.call(room_table.size())
	return true

static func _parse_file(index: int, names: PackedStringArray, texts: Array[PackedByteArray], parsed: Array[MapSeed.Parsed]) -> void:
	parsed[index] = MapSeed.parse_rooms(texts[index].get_string_from_utf8(), names[index])

func index_room(room: Dictionary) -> bool:
	if not room.has("map_position_enu"):
		return fail("Room has no coordinates: " + str(room["room_id"]))
	var server: String = room["server_id"]
	if not server.is_empty():
		if not server.is_valid_int() or int(server) < 1 or int(server) >= 4294967295 or str(int(server)) != server or room_table.has_server(server):
			return fail("Invalid or duplicate server ID: " + server)
	room_table.add(room)
	return true

func note_shared_cells() -> void:
	if room_table.cell_count() == room_table.size():
		return
	for number: int in room_table.size():
		var cell: Vector3i = room_table.coordinate_at(number)
		if room_table.number_at_cell(cell) != number:
			warnings.append("Multiple rooms at " + str(cell))

func fail(message: String) -> bool:
	error = message
	return false

func place_mob_marks() -> void:
	mob_marks.clear()
	var reach: int = ceili(MARK_REACH)
	for mark: Dictionary in markers:
		if mark["class"] != "MOB" or str(mark["text"]).is_empty():
			continue
		var at: Vector3 = mark["at"]
		var centre := Vector3i(roundi(at.x), roundi(at.y), roundi(at.z))
		var best: String = ""
		var best_distance: float = MARK_REACH
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var cell: Vector3i = centre + Vector3i(x, y, 0)
				for id: String in room_table.rooms_at(cell):
					var distance: float = Vector2(cell.x - at.x, cell.y - at.y).length()
					if distance <= best_distance:
						best = id
						best_distance = distance
		if best.is_empty():
			continue
		if not mob_marks.has(best):
			mob_marks[best] = PackedStringArray()
		mob_marks[best].append(str(mark["text"]))

func marks_of(id: String) -> PackedStringArray:
	return mob_marks.get(id, PackedStringArray())

static func append_field(fields: Dictionary, key: String, value: String) -> void:
	if not fields.has(key):
		fields[key] = []
	fields[key].append(value)

static func finish_exit(room: Dictionary, direction: String, entry: Dictionary) -> void:
	ExitRule.finish_flags(entry["flags"])
	room["exits"][direction] = entry

func field(id: String, key: String, fallback: String = "") -> String:
	if not BuildClock.on:
		return room_table.field(id, key, fallback)
	var clock_at: int = BuildClock.enter()
	var result: String = room_table.field(id, key, fallback)
	BuildClock.leave(&"catalogue.field", clock_at)
	return result

func neighborhood(id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	var result: Array[String] = [id]
	var origin: Vector3i = room_table.coordinate(id)
	for ring: int in range(radius + 1):
		for y: int in range(-ring, ring + 1):
			for x: int in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				for candidate: String in room_table.rooms_at(origin + Vector3i(x, y, 0)):
					if not result.has(candidate) and result.size() < limit:
						result.append(candidate)
	return result


static func fingerprint_text(rooms: RoomTable, id: String, extended: bool = false) -> String:
	var exits: Dictionary = rooms.exits(id)
	var letters: Array[String] = []
	var by_letter: Dictionary[String, String] = {}
	for direction: Variant in exits:
		var letter: String = FINGERPRINT_LETTERS.get(str(direction), "")
		var entry: Dictionary = exits[direction]
		if letter.is_empty() or not (entry.get("flags", []) as Array).has("EXIT"):
			continue
		letters.append(letter)
		by_letter[letter] = str(direction)
	letters.sort()
	var names: PackedStringArray = []
	var descriptions: PackedStringArray = []
	for letter: String in letters:
		var target: String = first_target(rooms.outgoing(id, by_letter[letter]))
		names.append(rooms.name_of(target))
		if extended:
			descriptions.append(rooms.field(target, "description"))
	var text: String = "%s\n%s\n%s\n%s\n%s" % [rooms.name_of(id), rooms.field(id, "description"),
		rooms.field(id, "terrain"), ",".join(letters), "\n".join(names)]
	if extended:
		text += "\n" + "\n".join(descriptions)
	return text

static func first_target(targets: Array[String]) -> String:
	var first: String = ""
	for id: String in targets:
		if first.is_empty() or (id.is_valid_int() and first.is_valid_int() and int(id) < int(first)) \
				or (not (id.is_valid_int() and first.is_valid_int()) and id < first):
			first = id
	return first

static func digest(text: String) -> String:
	return text.sha256_text().left(FINGERPRINT_LENGTH)

static func valid_fingerprint(value: String) -> bool:
	if value.length() != FINGERPRINT_LENGTH:
		return false
	for index: int in range(value.length()):
		if not "0123456789abcdef".contains(value[index]):
			return false
	return true

func carried_fingerprint(id: String) -> String:
	var value: String = room_table.fingerprint_of(id).strip_edges().to_lower()
	return value if valid_fingerprint(value) else ""

func fingerprints_carried() -> int:
	var count: int = 0
	for number: int in room_table.size():
		if not carried_fingerprint(room_table.id_at(number)).is_empty():
			count += 1
	return count

func room_fingerprint(id: String) -> String:
	if not room_table.has(id):
		return ""
	_fingerprint_lock.lock()
	var known: String = _fingerprints.get(id, "")
	if known.is_empty():
		known = carried_fingerprint(id)
		if known.is_empty():
			known = digest(fingerprint_text(room_table, id))
		_fingerprints[id] = known
	_fingerprint_lock.unlock()
	return known

func index_fingerprints() -> void:
	_fingerprint_lock.lock()
	if _keys_for == room_table.size():
		_fingerprint_lock.unlock()
		return
	_keys.clear()
	var groups: Dictionary[String, Array] = {}
	var counted: int = 0
	for number: int in room_table.size():
		if not room_table.server_at(number).is_empty():
			continue
		var id: String = room_table.id_at(number)
		counted += 1
		var own: String = room_fingerprint(id)
		if not groups.has(own):
			groups[own] = []
		(groups[own] as Array).append(id)
	var unique: int = 0
	var shared: Array[String] = []
	for own: String in groups:
		if (groups[own] as Array).size() == 1:
			_keys[str(groups[own][0])] = own
			unique += 1
		else:
			for id: Variant in groups[own]:
				shared.append(str(id))
	var second: Dictionary[String, Array] = {}
	for id: String in shared:
		var wider: String = digest(fingerprint_text(room_table, id, true))
		if not second.has(wider):
			second[wider] = []
		(second[wider] as Array).append(id)
	var extended: int = 0
	var ambiguous: Array[String] = []
	for wider: String in second:
		var ids: Array = second[wider]
		if ids.size() == 1 and not groups.has(wider):
			_keys[str(ids[0])] = wider
			extended += 1
			continue
		for id: Variant in ids:
			ambiguous.append(str(id))
	ambiguous.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	fingerprint_census = {"rooms": counted, "unique": unique, "extended": extended, "ambiguous": ambiguous.size(),
		"ambiguous_rooms": ambiguous}
	_keys_for = room_table.size()
	_fingerprint_lock.unlock()

func stable_key(id: String) -> String:
	if not room_table.has(id):
		return ""
	var server: String = room_table.server_of(id)
	return RoomKey.server(server) if not server.is_empty() else unserved_key(id)

func unserved_key(id: String) -> String:
	return lineage_key(id)

static func lineage_key(id: String) -> String:
	return LINEAGE_PREFIX + id

func told_fingerprint(id: String) -> String:
	if not room_table.has(id) or not room_table.server_of(id).is_empty():
		return ""
	if _keys_for != room_table.size():
		index_fingerprints()
	return _keys.get(id, "")

func room_of_key(key: String, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	if key.begins_with(RoomKey.SERVER_PREFIX):
		var served: String = room_table.by_server(key.trim_prefix(RoomKey.SERVER_PREFIX))
		return served if not served.is_empty() else unresolved(key, "no room has this server id")
	if key.begins_with(LINEAGE_PREFIX):
		var id: String = key.trim_prefix(LINEAGE_PREFIX)
		if source == RoomKey.Source.SHIPPED and lineage_state != "same":
			return unresolved(key, "a shipped mm: key binds only on a map of its lineage; this map is %s: %s" % [lineage_state, lineage_why])
		return id if room_table.has(id) else unresolved(key, "no room has this MMapper id")
	if room_table.has(key):
		return key
	return unresolved(key, "not a room key (FIX.915: only mume:<server id> and mm:<MMapper id> name rooms; rewrite an old one with tools/fix915_rekey.py)")

func unresolved(key: String, why: String) -> String:
	_fingerprint_lock.lock()
	var first: bool = not unresolved_keys.has(key)
	unresolved_keys[key] = why
	var count: int = unresolved_keys.size()
	_fingerprint_lock.unlock()
	if first and count <= UNRESOLVED_TOLD:
		push_warning("Room key %s names no room of %s: %s%s" % [key, source_path.get_file() if not source_path.is_empty() else "this map", why,
			" (more go to MapCatalogue.unresolved_keys)" if count == UNRESOLVED_TOLD else ""])
	return ""

func check_lineage(record: Dictionary = {}) -> String:
	if record.is_empty() and FileAccess.file_exists(LINEAGE_FILE):
		var parsed: Variant = JsonFile.read_quiet(LINEAGE_FILE)
		if parsed is Dictionary:
			record = parsed
	var anchors: Dictionary = record.get("anchors", {}) if record.get("anchors") is Dictionary else {}
	if anchors.is_empty():
		lineage_state = "unchecked"
		lineage_why = "no lineage record"
		return lineage_state
	var present: int = 0
	var same: int = 0
	for id: Variant in anchors:
		if room_table.has(str(id)):
			present += 1
			if room_table.server_of(str(id)) == str(anchors[id]):
				same += 1
	if present < LINEAGE_MIN_ANCHORS:
		lineage_state = "unchecked"
		lineage_why = "%d of %d anchors in the map" % [present, anchors.size()]
	elif same < LINEAGE_SHARE * present:
		lineage_state = "other"
		lineage_why = "only %d of %d anchors carry their server id: the map is not of lineage %s, so its mm: keys name nothing" % [
			same, present, str(record.get("lineage", "?"))]
		warnings.append(lineage_why)
		push_warning("MapCatalogue: " + lineage_why)
	else:
		lineage_state = "same"
		lineage_why = "%d of %d anchors" % [same, present]
	return lineage_state

func rooms_with_fingerprint(fp: String) -> Array[String]:
	_fingerprint_lock.lock()
	if _by_fingerprint_for != room_table.size():
		_by_fingerprint.clear()
		for id: String in room_table.ids():
			var value: String = room_fingerprint(id)
			if not _by_fingerprint.has(value):
				_by_fingerprint[value] = []
			(_by_fingerprint[value] as Array).append(id)
		_by_fingerprint_for = room_table.size()
	var found: Array[String] = []
	found.assign(_by_fingerprint.get(fp.to_lower(), []))
	_fingerprint_lock.unlock()
	return found

func forget_fingerprints() -> void:
	_fingerprint_lock.lock()
	_fingerprints.clear()
	_keys.clear()
	_keys_for = -1
	_by_fingerprint.clear()
	_by_fingerprint_for = -1
	_fingerprint_lock.unlock()

