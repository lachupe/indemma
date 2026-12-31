class_name MapCatalogue
extends RefCounted
const LapSpy_map_catalogue = preload("res://tools/lap_spy.gd")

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
	LapSpy_map_catalogue.lap("map_catalogue:55")
	_memo_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:56")
	var kept: Variant = (_derived.get(table, {}) as Dictionary).get(key)
	LapSpy_map_catalogue.lap("map_catalogue:57")
	_memo_lock.unlock()
	LapSpy_map_catalogue.lap("map_catalogue:58")
	return kept

func derived_keep(table: StringName, key: Variant, value: Variant) -> Variant:
	LapSpy_map_catalogue.lap("map_catalogue:61")
	_memo_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:62")
	if not _derived.has(table):
		LapSpy_map_catalogue.lap("map_catalogue:63")
		_derived[table] = {}
	LapSpy_map_catalogue.lap("map_catalogue:64")
	var memo: Dictionary = _derived[table]
	LapSpy_map_catalogue.lap("map_catalogue:65")
	if memo.has(key):
		LapSpy_map_catalogue.lap("map_catalogue:66")
		value = memo[key]
	else:
		LapSpy_map_catalogue.lap("map_catalogue:68")
		memo[key] = value
	LapSpy_map_catalogue.lap("map_catalogue:69")
	_memo_lock.unlock()
	LapSpy_map_catalogue.lap("map_catalogue:70")
	return value

func derived_drop(table: StringName) -> void:
	LapSpy_map_catalogue.lap("map_catalogue:73")
	_memo_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:74")
	_derived.erase(table)
	LapSpy_map_catalogue.lap("map_catalogue:75")
	_memo_lock.unlock()

func derived_set(table: StringName, key: Variant, value: Variant) -> void:
	LapSpy_map_catalogue.lap("map_catalogue:78")
	_memo_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:79")
	if not _derived.has(table):
		LapSpy_map_catalogue.lap("map_catalogue:80")
		_derived[table] = {}
	LapSpy_map_catalogue.lap("map_catalogue:81")
	(_derived[table] as Dictionary)[key] = value
	LapSpy_map_catalogue.lap("map_catalogue:82")
	_memo_lock.unlock()

func mapped(id: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:85")
	return room_table.has(id) and (discovery == null or discovery.mapped(id))

func placed(id: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:88")
	return room_table.has(id) and not layout.undrawn(id)

func drawn(id: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:91")
	return room_table.has(id) and (discovery == null or discovery.drawn(id)) and not layout.undrawn(id)

func discovering() -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:94")
	return discovery != null and discovery.discovering()

func side_concealed(row: Dictionary) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:97")
	return discovery != null and discovery.side_concealed(row)

func side_unknown(id: String, side: int) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:100")
	return discovery != null and discovery.side_unknown(self, id, side, layout.beside(id, side))

func houses_standing() -> Dictionary:
	LapSpy_map_catalogue.lap("map_catalogue:103")
	return discovery.houses_standing(self) if discovery != null else {}

func house_parted(house: Array) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:106")
	return discovery != null and discovery.house_parted(self, house)

func house_shut(house: Array, kept: Callable) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:109")
	return discovery != null and discovery.house_shut(self, house, kept)

func vertical_way_hidden(id: String, direction: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:112")
	return discovery != null and discovery.vertical_way_hidden(self, id, direction)

func deathtrap(id: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:115")
	return "DEATHTRAP" in room_table.values(id, "loadflag")

func city_street(id: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:118")
	_city_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:119")
	if _city_streets == null:
		LapSpy_map_catalogue.lap("map_catalogue:120")
		_city_streets = _make_city_streets()
	LapSpy_map_catalogue.lap("map_catalogue:121")
	var streets: Dictionary = _city_streets
	LapSpy_map_catalogue.lap("map_catalogue:122")
	_city_lock.unlock()
	LapSpy_map_catalogue.lap("map_catalogue:123")
	return streets.has(id)

func _make_city_streets() -> Dictionary:
	LapSpy_map_catalogue.lap("map_catalogue:126")
	var terrain: PackedStringArray = room_table.column("terrain")
	LapSpy_map_catalogue.lap("map_catalogue:127")
	var near: Dictionary[int, Array] = {}
	LapSpy_map_catalogue.lap("map_catalogue:128")
	for number: int in room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:129")
		if terrain[number] != "CITY":
			LapSpy_map_catalogue.lap("map_catalogue:130")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:131")
		for direction: String in room_table.exits_at(number):
			LapSpy_map_catalogue.lap("map_catalogue:132")
			for target: int in room_table.leads_at(number, direction):
				LapSpy_map_catalogue.lap("map_catalogue:133")
				if target != number and terrain[target] == "CITY":
					LapSpy_map_catalogue.lap("map_catalogue:134")
					(near.get_or_add(number, []) as Array).append(target)
					LapSpy_map_catalogue.lap("map_catalogue:135")
					(near.get_or_add(target, []) as Array).append(number)
	LapSpy_map_catalogue.lap("map_catalogue:136")
	var out: Dictionary = {}
	LapSpy_map_catalogue.lap("map_catalogue:137")
	var seen := PackedByteArray()
	LapSpy_map_catalogue.lap("map_catalogue:138")
	seen.resize(room_table.size())
	LapSpy_map_catalogue.lap("map_catalogue:139")
	for start: int in room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:140")
		if seen[start] == 1 or terrain[start] != "CITY":
			LapSpy_map_catalogue.lap("map_catalogue:141")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:142")
		var group: PackedInt32Array = [start]
		LapSpy_map_catalogue.lap("map_catalogue:143")
		seen[start] = 1
		LapSpy_map_catalogue.lap("map_catalogue:144")
		var at: int = 0
		LapSpy_map_catalogue.lap("map_catalogue:145")
		while at < group.size():
			LapSpy_map_catalogue.lap("map_catalogue:146")
			for next: int in near.get(group[at], []):
				LapSpy_map_catalogue.lap("map_catalogue:147")
				if seen[next] == 0:
					LapSpy_map_catalogue.lap("map_catalogue:148")
					seen[next] = 1
					LapSpy_map_catalogue.lap("map_catalogue:149")
					group.append(next)
			LapSpy_map_catalogue.lap("map_catalogue:150")
			at += 1
		LapSpy_map_catalogue.lap("map_catalogue:151")
		if group.size() >= CITY_MIN:
			LapSpy_map_catalogue.lap("map_catalogue:152")
			for number: int in group:
				LapSpy_map_catalogue.lap("map_catalogue:153")
				out[room_table.id_at(number)] = true
	LapSpy_map_catalogue.lap("map_catalogue:154")
	return out

func exits_of(id: String) -> Dictionary:
	LapSpy_map_catalogue.lap("map_catalogue:157")
	if not BuildClock.on:
		LapSpy_map_catalogue.lap("map_catalogue:158")
		return _exits_of_body(id)
	LapSpy_map_catalogue.lap("map_catalogue:159")
	var clock_at: int = BuildClock.enter()
	LapSpy_map_catalogue.lap("map_catalogue:160")
	var result: Dictionary = _exits_of_body(id)
	LapSpy_map_catalogue.lap("map_catalogue:161")
	BuildClock.leave(&"catalogue.exits_of", clock_at)
	LapSpy_map_catalogue.lap("map_catalogue:162")
	return result

func _exits_of_body(id: String) -> Dictionary:
	LapSpy_map_catalogue.lap("map_catalogue:165")
	if not room_table.has(id):
		LapSpy_map_catalogue.lap("map_catalogue:166")
		return {}
	LapSpy_map_catalogue.lap("map_catalogue:167")
	return room_table.exits(id) if discovery == null else discovery.exits(self, id)

func known_outgoing(id: String, direction: String) -> Array[String]:
	LapSpy_map_catalogue.lap("map_catalogue:170")
	if discovery == null or not room_table.has(id):
		LapSpy_map_catalogue.lap("map_catalogue:171")
		return room_table.outgoing(id, direction)
	LapSpy_map_catalogue.lap("map_catalogue:172")
	return discovery.known_outgoing(self, id, direction)

func known_targets(id: String, direction: String) -> Array[String]:
	LapSpy_map_catalogue.lap("map_catalogue:175")
	if not room_table.has(id):
		LapSpy_map_catalogue.lap("map_catalogue:176")
		return []
	LapSpy_map_catalogue.lap("map_catalogue:177")
	return room_table.leads(id, direction) if discovery == null else discovery.known_targets(self, id, direction)

var rule_settings: RefCounted = null

func _init() -> void:
	LapSpy_map_catalogue.lap("map_catalogue:182")
	layout = MapLayout.new(self)

const SHARED_WITH_SIBLING: Array[String] = ["room_table", "source_path", "source_hash", "loaded_from", "xml_version",
	"warnings", "load_ms", "markers", "mob_marks", "fingerprint_census", "_fingerprints", "_keys",
	"_keys_for", "_by_fingerprint", "_by_fingerprint_for", "_fingerprint_lock", "rule_settings", "lineage_state",
	"lineage_why", "unresolved_keys"]

func sibling() -> MapCatalogue:
	LapSpy_map_catalogue.lap("map_catalogue:190")
	var other := MapCatalogue.new()
	LapSpy_map_catalogue.lap("map_catalogue:191")
	for field: String in SHARED_WITH_SIBLING:
		LapSpy_map_catalogue.lap("map_catalogue:192")
		other.set(field, get(field))
	LapSpy_map_catalogue.lap("map_catalogue:193")
	other.bake_folder = BakeFolder.folder()
	LapSpy_map_catalogue.lap("map_catalogue:194")
	other.layout = MapLayout.new(other)
	LapSpy_map_catalogue.lap("map_catalogue:195")
	return other

const COUNT_EVERY: int = 500
const FILES_AT_ONCE: int = 16
const PACKED: String = BakeFolder.MAP_TABLE
const TEXT: String = "the seed's text"

func load_map(path: String, counter: Callable = Callable(), parallel: bool = true) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:203")
	var started: int = Time.get_ticks_msec()
	LapSpy_map_catalogue.lap("map_catalogue:204")
	source_path = path
	LapSpy_map_catalogue.lap("map_catalogue:205")
	bake_folder = BakeFolder.folder()
	LapSpy_map_catalogue.lap("map_catalogue:206")
	if not MapSeed.is_seed(path):
		LapSpy_map_catalogue.lap("map_catalogue:207")
		return fail("Cannot open map: " + path)
	LapSpy_map_catalogue.lap("map_catalogue:208")
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files(path)
	LapSpy_map_catalogue.lap("map_catalogue:209")
	source_hash = MapSeed.sum(files, parallel)
	LapSpy_map_catalogue.lap("map_catalogue:210")
	var packed: bool = take_packed(bake_folder.path_join(BakeFolder.MAP_TABLE), bake_folder.path_join(RoomTable.MANIFEST))
	LapSpy_map_catalogue.lap("map_catalogue:211")
	loaded_from = PACKED if packed else TEXT
	LapSpy_map_catalogue.lap("map_catalogue:212")
	if loaded_from == TEXT and not read_text(files, counter, parallel):
		LapSpy_map_catalogue.lap("map_catalogue:213")
		return false
	LapSpy_map_catalogue.lap("map_catalogue:214")
	if counter.is_valid():
		LapSpy_map_catalogue.lap("map_catalogue:215")
		counter.call(room_table.size())
	LapSpy_map_catalogue.lap("map_catalogue:216")
	place_mob_marks()
	LapSpy_map_catalogue.lap("map_catalogue:217")
	index_fingerprints()
	LapSpy_map_catalogue.lap("map_catalogue:218")
	check_lineage()
	LapSpy_map_catalogue.lap("map_catalogue:219")
	load_ms = Time.get_ticks_msec() - started
	LapSpy_map_catalogue.lap("map_catalogue:220")
	print("Map: %d rooms from %s in %d ms" % [room_table.size(), loaded_from, load_ms])
	LapSpy_map_catalogue.lap("map_catalogue:221")
	return true

func take_packed(path: String, manifest: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:224")
	var head: Dictionary = room_table.take_file(path, manifest, source_hash)
	LapSpy_map_catalogue.lap("map_catalogue:225")
	if head.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:226")
		return false
	LapSpy_map_catalogue.lap("map_catalogue:227")
	xml_version = head["map_version"]
	LapSpy_map_catalogue.lap("map_catalogue:228")
	markers.assign(head["markers"])
	LapSpy_map_catalogue.lap("map_catalogue:229")
	note_shared_cells()
	LapSpy_map_catalogue.lap("map_catalogue:230")
	return true

func read_text(files: Dictionary[String, PackedByteArray], counter: Callable, parallel: bool) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:233")
	var head: MapSeed.Parsed = MapSeed.parse_items(files[MapSeed.MAP_FILE].get_string_from_utf8(), MapSeed.MAP_FILE)
	LapSpy_map_catalogue.lap("map_catalogue:234")
	if not head.error.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:235")
		return fail(head.error)
	LapSpy_map_catalogue.lap("map_catalogue:236")
	for item: Array in head.items:
		LapSpy_map_catalogue.lap("map_catalogue:237")
		if item[0] == "version":
			LapSpy_map_catalogue.lap("map_catalogue:238")
			xml_version = item[1]
	LapSpy_map_catalogue.lap("map_catalogue:239")
	if files.has(MapSeed.MARKERS_FILE):
		LapSpy_map_catalogue.lap("map_catalogue:240")
		var marks: MapSeed.Parsed = MapSeed.parse_markers(files[MapSeed.MARKERS_FILE].get_string_from_utf8(), MapSeed.MARKERS_FILE)
		LapSpy_map_catalogue.lap("map_catalogue:241")
		if not marks.error.is_empty():
			LapSpy_map_catalogue.lap("map_catalogue:242")
			return fail(marks.error)
		LapSpy_map_catalogue.lap("map_catalogue:243")
		markers.assign(marks.items)
	LapSpy_map_catalogue.lap("map_catalogue:244")
	files.erase(MapSeed.MAP_FILE)
	LapSpy_map_catalogue.lap("map_catalogue:245")
	files.erase(MapSeed.MARKERS_FILE)
	LapSpy_map_catalogue.lap("map_catalogue:246")
	while not files.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:247")
		var names: PackedStringArray = PackedStringArray(files.keys().slice(0, FILES_AT_ONCE))
		LapSpy_map_catalogue.lap("map_catalogue:248")
		var texts: Array[PackedByteArray] = []
		LapSpy_map_catalogue.lap("map_catalogue:249")
		for name: String in names:
			LapSpy_map_catalogue.lap("map_catalogue:250")
			texts.append(files[name])
			LapSpy_map_catalogue.lap("map_catalogue:251")
			files.erase(name)
		LapSpy_map_catalogue.lap("map_catalogue:252")
		var parsed: Array[MapSeed.Parsed] = []
		LapSpy_map_catalogue.lap("map_catalogue:253")
		parsed.resize(names.size())
		LapSpy_map_catalogue.lap("map_catalogue:254")
		if parallel:
			LapSpy_map_catalogue.lap("map_catalogue:255")
			FanOut.run(MapCatalogue._parse_file.bind(names, texts, parsed), names.size(), "MapCatalogue seed files")
		else:
			LapSpy_map_catalogue.lap("map_catalogue:257")
			for k: int in names.size():
				LapSpy_map_catalogue.lap("map_catalogue:258")
				_parse_file(k, names, texts, parsed)
		LapSpy_map_catalogue.lap("map_catalogue:259")
		for k: int in names.size():
			LapSpy_map_catalogue.lap("map_catalogue:260")
			if not _index_file(names[k], parsed[k], counter):
				LapSpy_map_catalogue.lap("map_catalogue:261")
				return false
	LapSpy_map_catalogue.lap("map_catalogue:262")
	if room_table.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:263")
		return fail("The map seed holds no room: " + source_path)
	LapSpy_map_catalogue.lap("map_catalogue:264")
	room_table.settle()
	LapSpy_map_catalogue.lap("map_catalogue:265")
	ExitRule.finish_doors(room_table)
	LapSpy_map_catalogue.lap("map_catalogue:266")
	room_table.forget_pools()
	LapSpy_map_catalogue.lap("map_catalogue:267")
	note_shared_cells()
	LapSpy_map_catalogue.lap("map_catalogue:268")
	return true

func _index_file(file: String, parsed: MapSeed.Parsed, counter: Callable) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:271")
	if parsed == null:
		LapSpy_map_catalogue.lap("map_catalogue:272")
		return fail("Cannot read " + file)
	LapSpy_map_catalogue.lap("map_catalogue:273")
	if not parsed.error.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:274")
		return fail(parsed.error)
	LapSpy_map_catalogue.lap("map_catalogue:275")
	var block: String = file.get_file().get_basename()
	LapSpy_map_catalogue.lap("map_catalogue:276")
	for room: Dictionary in parsed.rooms:
		LapSpy_map_catalogue.lap("map_catalogue:277")
		var id: String = room["room_id"]
		LapSpy_map_catalogue.lap("map_catalogue:278")
		if not block.is_valid_int() or int(id) / MapSeed.BLOCK != int(block) or room_table.has(id):
			LapSpy_map_catalogue.lap("map_catalogue:279")
			return fail("Missing, invalid or duplicate local room ID: %s (%s)" % [id, file.get_file()])
		LapSpy_map_catalogue.lap("map_catalogue:280")
		if not index_room(room):
			LapSpy_map_catalogue.lap("map_catalogue:281")
			return false
		LapSpy_map_catalogue.lap("map_catalogue:282")
		if counter.is_valid() and room_table.size() % COUNT_EVERY == 0:
			LapSpy_map_catalogue.lap("map_catalogue:283")
			counter.call(room_table.size())
	LapSpy_map_catalogue.lap("map_catalogue:284")
	return true

static func _parse_file(index: int, names: PackedStringArray, texts: Array[PackedByteArray], parsed: Array[MapSeed.Parsed]) -> void:
	LapSpy_map_catalogue.lap("map_catalogue:287")
	parsed[index] = MapSeed.parse_rooms(texts[index].get_string_from_utf8(), names[index])

func index_room(room: Dictionary) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:290")
	if not room.has("map_position_enu"):
		LapSpy_map_catalogue.lap("map_catalogue:291")
		return fail("Room has no coordinates: " + str(room["room_id"]))
	LapSpy_map_catalogue.lap("map_catalogue:292")
	var server: String = room["server_id"]
	LapSpy_map_catalogue.lap("map_catalogue:293")
	if not server.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:294")
		if not server.is_valid_int() or int(server) < 1 or int(server) >= 4294967295 or str(int(server)) != server or room_table.has_server(server):
			LapSpy_map_catalogue.lap("map_catalogue:295")
			return fail("Invalid or duplicate server ID: " + server)
	LapSpy_map_catalogue.lap("map_catalogue:296")
	room_table.add(room)
	LapSpy_map_catalogue.lap("map_catalogue:297")
	return true

func note_shared_cells() -> void:
	LapSpy_map_catalogue.lap("map_catalogue:300")
	if room_table.cell_count() == room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:301")
		return
	LapSpy_map_catalogue.lap("map_catalogue:302")
	for number: int in room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:303")
		var cell: Vector3i = room_table.coordinate_at(number)
		LapSpy_map_catalogue.lap("map_catalogue:304")
		if room_table.number_at_cell(cell) != number:
			LapSpy_map_catalogue.lap("map_catalogue:305")
			warnings.append("Multiple rooms at " + str(cell))

func fail(message: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:308")
	error = message
	LapSpy_map_catalogue.lap("map_catalogue:309")
	return false

func place_mob_marks() -> void:
	LapSpy_map_catalogue.lap("map_catalogue:312")
	mob_marks.clear()
	LapSpy_map_catalogue.lap("map_catalogue:313")
	var reach: int = ceili(MARK_REACH)
	LapSpy_map_catalogue.lap("map_catalogue:314")
	for mark: Dictionary in markers:
		LapSpy_map_catalogue.lap("map_catalogue:315")
		if mark["class"] != "MOB" or str(mark["text"]).is_empty():
			LapSpy_map_catalogue.lap("map_catalogue:316")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:317")
		var at: Vector3 = mark["at"]
		LapSpy_map_catalogue.lap("map_catalogue:318")
		var centre := Vector3i(roundi(at.x), roundi(at.y), roundi(at.z))
		LapSpy_map_catalogue.lap("map_catalogue:319")
		var best: String = ""
		LapSpy_map_catalogue.lap("map_catalogue:320")
		var best_distance: float = MARK_REACH
		LapSpy_map_catalogue.lap("map_catalogue:321")
		for y: int in range(-reach, reach + 1):
			LapSpy_map_catalogue.lap("map_catalogue:322")
			for x: int in range(-reach, reach + 1):
				LapSpy_map_catalogue.lap("map_catalogue:323")
				var cell: Vector3i = centre + Vector3i(x, y, 0)
				LapSpy_map_catalogue.lap("map_catalogue:324")
				for id: String in room_table.rooms_at(cell):
					LapSpy_map_catalogue.lap("map_catalogue:325")
					var distance: float = Vector2(cell.x - at.x, cell.y - at.y).length()
					LapSpy_map_catalogue.lap("map_catalogue:326")
					if distance <= best_distance:
						LapSpy_map_catalogue.lap("map_catalogue:327")
						best = id
						LapSpy_map_catalogue.lap("map_catalogue:328")
						best_distance = distance
		LapSpy_map_catalogue.lap("map_catalogue:329")
		if best.is_empty():
			LapSpy_map_catalogue.lap("map_catalogue:330")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:331")
		if not mob_marks.has(best):
			LapSpy_map_catalogue.lap("map_catalogue:332")
			mob_marks[best] = PackedStringArray()
		LapSpy_map_catalogue.lap("map_catalogue:333")
		mob_marks[best].append(str(mark["text"]))

func marks_of(id: String) -> PackedStringArray:
	LapSpy_map_catalogue.lap("map_catalogue:336")
	return mob_marks.get(id, PackedStringArray())

static func append_field(fields: Dictionary, key: String, value: String) -> void:
	LapSpy_map_catalogue.lap("map_catalogue:339")
	if not fields.has(key):
		LapSpy_map_catalogue.lap("map_catalogue:340")
		fields[key] = []
	LapSpy_map_catalogue.lap("map_catalogue:341")
	fields[key].append(value)

static func finish_exit(room: Dictionary, direction: String, entry: Dictionary) -> void:
	LapSpy_map_catalogue.lap("map_catalogue:344")
	ExitRule.finish_flags(entry["flags"])
	LapSpy_map_catalogue.lap("map_catalogue:345")
	room["exits"][direction] = entry

func field(id: String, key: String, fallback: String = "") -> String:
	LapSpy_map_catalogue.lap("map_catalogue:348")
	if not BuildClock.on:
		LapSpy_map_catalogue.lap("map_catalogue:349")
		return room_table.field(id, key, fallback)
	LapSpy_map_catalogue.lap("map_catalogue:350")
	var clock_at: int = BuildClock.enter()
	LapSpy_map_catalogue.lap("map_catalogue:351")
	var result: String = room_table.field(id, key, fallback)
	LapSpy_map_catalogue.lap("map_catalogue:352")
	BuildClock.leave(&"catalogue.field", clock_at)
	LapSpy_map_catalogue.lap("map_catalogue:353")
	return result

func neighborhood(id: String, radius: int = 4, limit: int = 100) -> Array[String]:
	LapSpy_map_catalogue.lap("map_catalogue:356")
	var result: Array[String] = [id]
	LapSpy_map_catalogue.lap("map_catalogue:357")
	var origin: Vector3i = room_table.coordinate(id)
	LapSpy_map_catalogue.lap("map_catalogue:358")
	for ring: int in range(radius + 1):
		LapSpy_map_catalogue.lap("map_catalogue:359")
		for y: int in range(-ring, ring + 1):
			LapSpy_map_catalogue.lap("map_catalogue:360")
			for x: int in range(-ring, ring + 1):
				LapSpy_map_catalogue.lap("map_catalogue:361")
				if maxi(absi(x), absi(y)) != ring:
					LapSpy_map_catalogue.lap("map_catalogue:362")
					continue
				LapSpy_map_catalogue.lap("map_catalogue:363")
				for candidate: String in room_table.rooms_at(origin + Vector3i(x, y, 0)):
					LapSpy_map_catalogue.lap("map_catalogue:364")
					if not result.has(candidate) and result.size() < limit:
						LapSpy_map_catalogue.lap("map_catalogue:365")
						result.append(candidate)
	LapSpy_map_catalogue.lap("map_catalogue:366")
	return result


static func fingerprint_text(rooms: RoomTable, id: String, extended: bool = false) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:370")
	var exits: Dictionary = rooms.exits(id)
	LapSpy_map_catalogue.lap("map_catalogue:371")
	var letters: Array[String] = []
	LapSpy_map_catalogue.lap("map_catalogue:372")
	var by_letter: Dictionary[String, String] = {}
	LapSpy_map_catalogue.lap("map_catalogue:373")
	for direction: Variant in exits:
		LapSpy_map_catalogue.lap("map_catalogue:374")
		var letter: String = FINGERPRINT_LETTERS.get(str(direction), "")
		LapSpy_map_catalogue.lap("map_catalogue:375")
		var entry: Dictionary = exits[direction]
		LapSpy_map_catalogue.lap("map_catalogue:376")
		if letter.is_empty() or not (entry.get("flags", []) as Array).has("EXIT"):
			LapSpy_map_catalogue.lap("map_catalogue:377")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:378")
		letters.append(letter)
		LapSpy_map_catalogue.lap("map_catalogue:379")
		by_letter[letter] = str(direction)
	LapSpy_map_catalogue.lap("map_catalogue:380")
	letters.sort()
	LapSpy_map_catalogue.lap("map_catalogue:381")
	var names: PackedStringArray = []
	LapSpy_map_catalogue.lap("map_catalogue:382")
	var descriptions: PackedStringArray = []
	LapSpy_map_catalogue.lap("map_catalogue:383")
	for letter: String in letters:
		LapSpy_map_catalogue.lap("map_catalogue:384")
		var target: String = first_target(rooms.outgoing(id, by_letter[letter]))
		LapSpy_map_catalogue.lap("map_catalogue:385")
		names.append(rooms.name_of(target))
		LapSpy_map_catalogue.lap("map_catalogue:386")
		if extended:
			LapSpy_map_catalogue.lap("map_catalogue:387")
			descriptions.append(rooms.field(target, "description"))
	LapSpy_map_catalogue.lap("map_catalogue:388")
	var text: String = "%s\n%s\n%s\n%s\n%s" % [rooms.name_of(id), rooms.field(id, "description"),
		rooms.field(id, "terrain"), ",".join(letters), "\n".join(names)]
	LapSpy_map_catalogue.lap("map_catalogue:390")
	if extended:
		LapSpy_map_catalogue.lap("map_catalogue:391")
		text += "\n" + "\n".join(descriptions)
	LapSpy_map_catalogue.lap("map_catalogue:392")
	return text

static func first_target(targets: Array[String]) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:395")
	var first: String = ""
	LapSpy_map_catalogue.lap("map_catalogue:396")
	for id: String in targets:
		LapSpy_map_catalogue.lap("map_catalogue:397")
		if first.is_empty() or (id.is_valid_int() and first.is_valid_int() and int(id) < int(first)) \
				or (not (id.is_valid_int() and first.is_valid_int()) and id < first):
			LapSpy_map_catalogue.lap("map_catalogue:399")
			first = id
	LapSpy_map_catalogue.lap("map_catalogue:400")
	return first

static func digest(text: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:403")
	return text.sha256_text().left(FINGERPRINT_LENGTH)

static func valid_fingerprint(value: String) -> bool:
	LapSpy_map_catalogue.lap("map_catalogue:406")
	if value.length() != FINGERPRINT_LENGTH:
		LapSpy_map_catalogue.lap("map_catalogue:407")
		return false
	LapSpy_map_catalogue.lap("map_catalogue:408")
	for index: int in range(value.length()):
		LapSpy_map_catalogue.lap("map_catalogue:409")
		if not "0123456789abcdef".contains(value[index]):
			LapSpy_map_catalogue.lap("map_catalogue:410")
			return false
	LapSpy_map_catalogue.lap("map_catalogue:411")
	return true

func carried_fingerprint(id: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:414")
	var value: String = room_table.fingerprint_of(id).strip_edges().to_lower()
	LapSpy_map_catalogue.lap("map_catalogue:415")
	return value if valid_fingerprint(value) else ""

func fingerprints_carried() -> int:
	LapSpy_map_catalogue.lap("map_catalogue:418")
	var count: int = 0
	LapSpy_map_catalogue.lap("map_catalogue:419")
	for number: int in room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:420")
		if not carried_fingerprint(room_table.id_at(number)).is_empty():
			LapSpy_map_catalogue.lap("map_catalogue:421")
			count += 1
	LapSpy_map_catalogue.lap("map_catalogue:422")
	return count

func room_fingerprint(id: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:425")
	if not room_table.has(id):
		LapSpy_map_catalogue.lap("map_catalogue:426")
		return ""
	LapSpy_map_catalogue.lap("map_catalogue:427")
	_fingerprint_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:428")
	var known: String = _fingerprints.get(id, "")
	LapSpy_map_catalogue.lap("map_catalogue:429")
	if known.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:430")
		known = carried_fingerprint(id)
		LapSpy_map_catalogue.lap("map_catalogue:431")
		if known.is_empty():
			LapSpy_map_catalogue.lap("map_catalogue:432")
			known = digest(fingerprint_text(room_table, id))
		LapSpy_map_catalogue.lap("map_catalogue:433")
		_fingerprints[id] = known
	LapSpy_map_catalogue.lap("map_catalogue:434")
	_fingerprint_lock.unlock()
	LapSpy_map_catalogue.lap("map_catalogue:435")
	return known

func index_fingerprints() -> void:
	LapSpy_map_catalogue.lap("map_catalogue:438")
	_fingerprint_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:439")
	if _keys_for == room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:440")
		_fingerprint_lock.unlock()
		LapSpy_map_catalogue.lap("map_catalogue:441")
		return
	LapSpy_map_catalogue.lap("map_catalogue:442")
	_keys.clear()
	LapSpy_map_catalogue.lap("map_catalogue:443")
	var groups: Dictionary[String, Array] = {}
	LapSpy_map_catalogue.lap("map_catalogue:444")
	var counted: int = 0
	LapSpy_map_catalogue.lap("map_catalogue:445")
	for number: int in room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:446")
		if not room_table.server_at(number).is_empty():
			LapSpy_map_catalogue.lap("map_catalogue:447")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:448")
		var id: String = room_table.id_at(number)
		LapSpy_map_catalogue.lap("map_catalogue:449")
		counted += 1
		LapSpy_map_catalogue.lap("map_catalogue:450")
		var own: String = room_fingerprint(id)
		LapSpy_map_catalogue.lap("map_catalogue:451")
		if not groups.has(own):
			LapSpy_map_catalogue.lap("map_catalogue:452")
			groups[own] = []
		LapSpy_map_catalogue.lap("map_catalogue:453")
		(groups[own] as Array).append(id)
	LapSpy_map_catalogue.lap("map_catalogue:454")
	var unique: int = 0
	LapSpy_map_catalogue.lap("map_catalogue:455")
	var shared: Array[String] = []
	LapSpy_map_catalogue.lap("map_catalogue:456")
	for own: String in groups:
		LapSpy_map_catalogue.lap("map_catalogue:457")
		if (groups[own] as Array).size() == 1:
			LapSpy_map_catalogue.lap("map_catalogue:458")
			_keys[str(groups[own][0])] = own
			LapSpy_map_catalogue.lap("map_catalogue:459")
			unique += 1
		else:
			LapSpy_map_catalogue.lap("map_catalogue:461")
			for id: Variant in groups[own]:
				LapSpy_map_catalogue.lap("map_catalogue:462")
				shared.append(str(id))
	LapSpy_map_catalogue.lap("map_catalogue:463")
	var second: Dictionary[String, Array] = {}
	LapSpy_map_catalogue.lap("map_catalogue:464")
	for id: String in shared:
		LapSpy_map_catalogue.lap("map_catalogue:465")
		var wider: String = digest(fingerprint_text(room_table, id, true))
		LapSpy_map_catalogue.lap("map_catalogue:466")
		if not second.has(wider):
			LapSpy_map_catalogue.lap("map_catalogue:467")
			second[wider] = []
		LapSpy_map_catalogue.lap("map_catalogue:468")
		(second[wider] as Array).append(id)
	LapSpy_map_catalogue.lap("map_catalogue:469")
	var extended: int = 0
	LapSpy_map_catalogue.lap("map_catalogue:470")
	var ambiguous: Array[String] = []
	LapSpy_map_catalogue.lap("map_catalogue:471")
	for wider: String in second:
		LapSpy_map_catalogue.lap("map_catalogue:472")
		var ids: Array = second[wider]
		LapSpy_map_catalogue.lap("map_catalogue:473")
		if ids.size() == 1 and not groups.has(wider):
			LapSpy_map_catalogue.lap("map_catalogue:474")
			_keys[str(ids[0])] = wider
			LapSpy_map_catalogue.lap("map_catalogue:475")
			extended += 1
			LapSpy_map_catalogue.lap("map_catalogue:476")
			continue
		LapSpy_map_catalogue.lap("map_catalogue:477")
		for id: Variant in ids:
			LapSpy_map_catalogue.lap("map_catalogue:478")
			ambiguous.append(str(id))
	LapSpy_map_catalogue.lap("map_catalogue:479")
	ambiguous.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	LapSpy_map_catalogue.lap("map_catalogue:480")
	fingerprint_census = {"rooms": counted, "unique": unique, "extended": extended, "ambiguous": ambiguous.size(),
		"ambiguous_rooms": ambiguous}
	LapSpy_map_catalogue.lap("map_catalogue:482")
	_keys_for = room_table.size()
	LapSpy_map_catalogue.lap("map_catalogue:483")
	_fingerprint_lock.unlock()

func stable_key(id: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:486")
	if not room_table.has(id):
		LapSpy_map_catalogue.lap("map_catalogue:487")
		return ""
	LapSpy_map_catalogue.lap("map_catalogue:488")
	var server: String = room_table.server_of(id)
	LapSpy_map_catalogue.lap("map_catalogue:489")
	return RoomKey.server(server) if not server.is_empty() else unserved_key(id)

func unserved_key(id: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:492")
	return lineage_key(id)

static func lineage_key(id: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:495")
	return LINEAGE_PREFIX + id

func told_fingerprint(id: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:498")
	if not room_table.has(id) or not room_table.server_of(id).is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:499")
		return ""
	LapSpy_map_catalogue.lap("map_catalogue:500")
	if _keys_for != room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:501")
		index_fingerprints()
	LapSpy_map_catalogue.lap("map_catalogue:502")
	return _keys.get(id, "")

func room_of_key(key: String, source: RoomKey.Source = RoomKey.Source.SHIPPED) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:505")
	if key.begins_with(RoomKey.SERVER_PREFIX):
		LapSpy_map_catalogue.lap("map_catalogue:506")
		var served: String = room_table.by_server(key.trim_prefix(RoomKey.SERVER_PREFIX))
		LapSpy_map_catalogue.lap("map_catalogue:507")
		return served if not served.is_empty() else unresolved(key, "no room has this server id")
	LapSpy_map_catalogue.lap("map_catalogue:508")
	if key.begins_with(LINEAGE_PREFIX):
		LapSpy_map_catalogue.lap("map_catalogue:509")
		var id: String = key.trim_prefix(LINEAGE_PREFIX)
		LapSpy_map_catalogue.lap("map_catalogue:510")
		if source == RoomKey.Source.SHIPPED and lineage_state != "same":
			LapSpy_map_catalogue.lap("map_catalogue:511")
			return unresolved(key, "a shipped mm: key binds only on a map of its lineage; this map is %s: %s" % [lineage_state, lineage_why])
		LapSpy_map_catalogue.lap("map_catalogue:512")
		return id if room_table.has(id) else unresolved(key, "no room has this MMapper id")
	LapSpy_map_catalogue.lap("map_catalogue:513")
	if room_table.has(key):
		LapSpy_map_catalogue.lap("map_catalogue:514")
		return key
	LapSpy_map_catalogue.lap("map_catalogue:515")
	return unresolved(key, "not a room key (FIX.915: only mume:<server id> and mm:<MMapper id> name rooms; rewrite an old one with tools/fix915_rekey.py)")

func unresolved(key: String, why: String) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:518")
	_fingerprint_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:519")
	var first: bool = not unresolved_keys.has(key)
	LapSpy_map_catalogue.lap("map_catalogue:520")
	unresolved_keys[key] = why
	LapSpy_map_catalogue.lap("map_catalogue:521")
	var count: int = unresolved_keys.size()
	LapSpy_map_catalogue.lap("map_catalogue:522")
	_fingerprint_lock.unlock()
	LapSpy_map_catalogue.lap("map_catalogue:523")
	if first and count <= UNRESOLVED_TOLD:
		LapSpy_map_catalogue.lap("map_catalogue:524")
		push_warning("Room key %s names no room of %s: %s%s" % [key, source_path.get_file() if not source_path.is_empty() else "this map", why,
			" (more go to MapCatalogue.unresolved_keys)" if count == UNRESOLVED_TOLD else ""])
	LapSpy_map_catalogue.lap("map_catalogue:526")
	return ""

func check_lineage(record: Dictionary = {}) -> String:
	LapSpy_map_catalogue.lap("map_catalogue:529")
	if record.is_empty() and FileAccess.file_exists(LINEAGE_FILE):
		LapSpy_map_catalogue.lap("map_catalogue:530")
		var parsed: Variant = JsonFile.read_quiet(LINEAGE_FILE)
		LapSpy_map_catalogue.lap("map_catalogue:531")
		if parsed is Dictionary:
			LapSpy_map_catalogue.lap("map_catalogue:532")
			record = parsed
	LapSpy_map_catalogue.lap("map_catalogue:533")
	var anchors: Dictionary = record.get("anchors", {}) if record.get("anchors") is Dictionary else {}
	LapSpy_map_catalogue.lap("map_catalogue:534")
	if anchors.is_empty():
		LapSpy_map_catalogue.lap("map_catalogue:535")
		lineage_state = "unchecked"
		LapSpy_map_catalogue.lap("map_catalogue:536")
		lineage_why = "no lineage record"
		LapSpy_map_catalogue.lap("map_catalogue:537")
		return lineage_state
	LapSpy_map_catalogue.lap("map_catalogue:538")
	var present: int = 0
	LapSpy_map_catalogue.lap("map_catalogue:539")
	var same: int = 0
	LapSpy_map_catalogue.lap("map_catalogue:540")
	for id: Variant in anchors:
		LapSpy_map_catalogue.lap("map_catalogue:541")
		if room_table.has(str(id)):
			LapSpy_map_catalogue.lap("map_catalogue:542")
			present += 1
			LapSpy_map_catalogue.lap("map_catalogue:543")
			if room_table.server_of(str(id)) == str(anchors[id]):
				LapSpy_map_catalogue.lap("map_catalogue:544")
				same += 1
	LapSpy_map_catalogue.lap("map_catalogue:545")
	if present < LINEAGE_MIN_ANCHORS:
		LapSpy_map_catalogue.lap("map_catalogue:546")
		lineage_state = "unchecked"
		LapSpy_map_catalogue.lap("map_catalogue:547")
		lineage_why = "%d of %d anchors in the map" % [present, anchors.size()]
	elif same < LINEAGE_SHARE * present:
		LapSpy_map_catalogue.lap("map_catalogue:549")
		lineage_state = "other"
		LapSpy_map_catalogue.lap("map_catalogue:550")
		lineage_why = "only %d of %d anchors carry their server id: the map is not of lineage %s, so its mm: keys name nothing" % [
			same, present, str(record.get("lineage", "?"))]
		LapSpy_map_catalogue.lap("map_catalogue:552")
		warnings.append(lineage_why)
		LapSpy_map_catalogue.lap("map_catalogue:553")
		push_warning("MapCatalogue: " + lineage_why)
	else:
		LapSpy_map_catalogue.lap("map_catalogue:555")
		lineage_state = "same"
		LapSpy_map_catalogue.lap("map_catalogue:556")
		lineage_why = "%d of %d anchors" % [same, present]
	LapSpy_map_catalogue.lap("map_catalogue:557")
	return lineage_state

func rooms_with_fingerprint(fp: String) -> Array[String]:
	LapSpy_map_catalogue.lap("map_catalogue:560")
	_fingerprint_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:561")
	if _by_fingerprint_for != room_table.size():
		LapSpy_map_catalogue.lap("map_catalogue:562")
		_by_fingerprint.clear()
		LapSpy_map_catalogue.lap("map_catalogue:563")
		for id: String in room_table.ids():
			LapSpy_map_catalogue.lap("map_catalogue:564")
			var value: String = room_fingerprint(id)
			LapSpy_map_catalogue.lap("map_catalogue:565")
			if not _by_fingerprint.has(value):
				LapSpy_map_catalogue.lap("map_catalogue:566")
				_by_fingerprint[value] = []
			LapSpy_map_catalogue.lap("map_catalogue:567")
			(_by_fingerprint[value] as Array).append(id)
		LapSpy_map_catalogue.lap("map_catalogue:568")
		_by_fingerprint_for = room_table.size()
	LapSpy_map_catalogue.lap("map_catalogue:569")
	var found: Array[String] = []
	LapSpy_map_catalogue.lap("map_catalogue:570")
	found.assign(_by_fingerprint.get(fp.to_lower(), []))
	LapSpy_map_catalogue.lap("map_catalogue:571")
	_fingerprint_lock.unlock()
	LapSpy_map_catalogue.lap("map_catalogue:572")
	return found

func forget_fingerprints() -> void:
	LapSpy_map_catalogue.lap("map_catalogue:575")
	_fingerprint_lock.lock()
	LapSpy_map_catalogue.lap("map_catalogue:576")
	_fingerprints.clear()
	LapSpy_map_catalogue.lap("map_catalogue:577")
	_keys.clear()
	LapSpy_map_catalogue.lap("map_catalogue:578")
	_keys_for = -1
	LapSpy_map_catalogue.lap("map_catalogue:579")
	_by_fingerprint.clear()
	LapSpy_map_catalogue.lap("map_catalogue:580")
	_by_fingerprint_for = -1
	LapSpy_map_catalogue.lap("map_catalogue:581")
	_fingerprint_lock.unlock()

