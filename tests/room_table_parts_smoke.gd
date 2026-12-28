# tier: fast
extends "res://tests/test_support.gd"

const Packed = preload("res://tests/compressed_file_smoke.gd")
const SEEDS: Array[String] = ["res://tests/fixtures/parity/map_seed", "res://tests/fixtures/parity/exit_rule",
	"res://tests/fixtures/parity/shared_cell"]
const ROUNDS: int = 7
const REFUSED_FOLDER: String = "res://tests/fixtures/parity/map_table_refused"
const REFUSED: Dictionary[String, String] = {"version": "another format number", "no_table": "a head and no table",
	"no_markers": "a head without its markers", "wrong_kind": "a column of the wrong kind"}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for seed_folder: String in SEEDS:
		both_packers(seed_folder)
	edits()
	refused_files()
	refused_seeds()
	await whole_loads()
	start_cost()
	print("Room table parts smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func read_text(seed_folder: String) -> MapCatalogue:
	var map := MapCatalogue.new()
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files(seed_folder)
	map.source_hash = MapSeed.sum(files, false)
	check(map.read_text(files, Callable(), false), "%s: the text reads %s" % [seed_folder.get_file(), map.error])
	return map

func read_packed(seed_folder: String) -> MapCatalogue:
	var map := MapCatalogue.new()
	map.source_hash = MapSeed.sum(MapSeed.read_files(seed_folder), true)
	check(map.take_packed(seed_folder + ".var", seed_folder + ".manifest.json"),
		"%s: Python's file and its manifest are of this seed, by one formula" % seed_folder.get_file())
	return map

func both_packers(seed_folder: String) -> void:
	var told: MapCatalogue = read_text(seed_folder)
	var taken: MapCatalogue = read_packed(seed_folder)
	var what: String = seed_folder.get_file()
	check_eq(taken.room_table.records(), told.room_table.records(), what + ": every room is the same from both packers")
	check_eq(taken.room_table.servers(), told.room_table.servers(), what + ": the server ids")
	check_eq(taken.room_table.cell_index(), told.room_table.cell_index(), what + ": the cells and the order of the rooms in each")
	check_eq(taken.markers, told.markers, what + ": the markers")
	check_eq(taken.warnings, told.warnings, what + ": the warnings")
	check_eq(told.warnings.count("Multiple rooms at (4, 5, 0)"), 2 if what == "shared_cell" else 0, what + ": every further room in a shared cell is warned of")
	for id: String in told.room_table.ids():
		for direction: String in told.room_table.exits(id):
			check_eq(taken.room_table.leads(id, direction), told.room_table.leads(id, direction), "%s: %s %s leads" % [what, id, direction])
	for map: MapCatalogue in [told, taken]:
		var first: String = map.room_table.id_at(0)
		check(is_same(map.layout.room_table, map.room_table) and map.layout.mmapper_cell(first) == map.room_table.coordinate(first),
			what + ": the layout made before the load reads the loaded table")
		check_eq(map.layout.get(BakedLayout.WORLD_CELLS), map.room_table.cell_index(), what + ": a layout not laid out tells the map's cells")
		var nowhere: Dictionary[Vector3i, Array] = {}
		map.layout.set(BakedLayout.WORLD_CELLS, nowhere)
		check(map.layout.rooms_at(MapLayout.WORLD, map.room_table.coordinate(first)).is_empty(), what + ": and one laid out tells its own")

func edits() -> void:
	check_eq(read_packed(SEEDS[2]).room_table.rooms_at(Vector3i(4, 5, 0)), ["1", "2", "4"] as Array[String], "rooms of one cell keep the map's order")
	var rooms: RoomTable = read_packed(SEEDS[1]).room_table
	var untouched: Dictionary = rooms.record("1")
	rooms.set_exit("2", "up", {"flags": ["EXIT"], "outgoing": ["1", "not here"]})
	check_eq(rooms.outgoing("2", "up"), ["1", "not here"] as Array[String], "a new exit names what was written")
	check_eq(rooms.leads("2", "up"), ["1"] as Array[String], "and leads only to rooms of the map")
	rooms.settle()
	check_eq(rooms.outgoing("2", "up"), ["1", "not here"] as Array[String], "settling keeps an absent room's name")
	rooms.change_exit("2", "up", {"door_name": "hatch"})
	check(rooms.exit_of("2", "up")["door_name"] == "hatch" and rooms.leads("2", "up") == ["1"], "a changed exit keeps the rest")
	rooms.set_field("2", "terrain", ["CAVERN"])
	rooms.set_field("2", "description", ["Dark."])
	check(rooms.field("2", "terrain") == "CAVERN" and rooms.field("2", "description") == "Dark.", "a short and a long field are set")
	rooms.drop_exit("2", "up")
	check(rooms.exit_of("2", "up").is_empty() and rooms.leads("2", "up").is_empty(), "a dropped exit is gone")
	check_eq(rooms.record("1"), untouched, "a room that shares records with the edited one stays as it was")
	rooms.set_exit("2", "up", {"flags": ["EXIT"], "outgoing": ["not here"]})
	rooms.add({"room_id": "not here", "map_position_enu": [90, 90, 0]})
	check(rooms.leads_at(rooms.number_of("2"), "up") == PackedInt32Array([rooms.number_of("not here")]), "and by number")
	check_eq(rooms.leads("2", "up"), ["not here"] as Array[String], "a room added later is led to")
	rooms.seal()
	rooms.set_field("2", "terrain", ["FIELD"])
	check(rooms.field("2", "terrain") == "CAVERN", "a sealed table refuses a write")

func refused_files() -> void:
	var good: String = SEEDS[0] + ".var"
	var hash: String = seed_sum(SEEDS[0])
	for name: String in REFUSED:
		var path: String = REFUSED_FOLDER.path_join(name + ".var")
		check(FileAccess.file_exists(path), path + " is there")
		refused(path, manifest_for(path, hash), hash, "a file with %s" % REFUSED[name])
	var damaged: String = test_path("damaged_room_table.var")
	write_bytes(damaged, Packed.last_damaged(FileAccess.get_file_as_bytes(good)))
	refused(damaged, manifest_for(damaged, hash), hash, "a file with a damaged block")
	check(not RoomTable.new().take_file(good, SEEDS[0] + ".manifest.json", hash).is_empty(), "and the good file is taken")

func refused_seeds() -> void:
	var good: String = SEEDS[0] + ".var"
	var manifest: String = SEEDS[0] + ".manifest.json"
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files(SEEDS[0])
	var edited: String = files.keys().back()
	var text: PackedByteArray = files[edited].duplicate()
	text.append_array("note x\n".to_utf8_buffer())
	files[edited] = text
	refused(good, manifest, MapSeed.sum(files, true), "a file of a seed with one edited room")
	var hash: String = seed_sum(SEEDS[0])
	refused(good, test_path("no_manifest.json"), hash, "a file without a manifest")
	var cut: String = test_path("cut_manifest.json")
	write_bytes(cut, FileAccess.get_file_as_bytes(manifest).slice(0, 60))
	refused(good, cut, hash, "a file beside a damaged manifest")
	refused(good, manifest_for(SEEDS[1] + ".var", hash), hash, "a file the manifest does not record")

func whole_loads() -> void:
	for seed_folder: String in SEEDS:
		await same_load(seed_folder)
	var seed_folder: String = copied_seed(SEEDS[0])
	var bake: String = test_path("whole_load_bake")
	DirAccess.make_dir_recursive_absolute(bake)
	var table: String = bake.path_join(BakeFolder.MAP_TABLE)
	var manifest: String = bake.path_join(RoomTable.MANIFEST)
	var good: PackedByteArray = FileAccess.get_file_as_bytes(SEEDS[0] + ".var")
	write_bytes(manifest, FileAccess.get_file_as_bytes(SEEDS[0] + ".manifest.json"))
	var unpacked: MapCatalogue = await loaded(seed_folder, bake)
	check_eq(unpacked.loaded_from, MapCatalogue.TEXT, "with no packed file the seed's text is read")
	write_bytes(table, good)
	var packed: MapCatalogue = await loaded(seed_folder, bake)
	check_eq(packed.loaded_from, MapCatalogue.PACKED, "an unchanged seed is read from its packed file")
	check_eq(facts_of(packed), facts_of(unpacked), "with the same rooms and lookups")
	var damaged: PackedByteArray = good.duplicate()
	damaged[damaged.size() >> 1] ^= 1
	write_bytes(table, damaged)
	var beside_damage: MapCatalogue = await loaded(seed_folder, bake)
	check_eq(beside_damage.loaded_from, MapCatalogue.TEXT, "a packed file with one changed bit is not taken")
	check_eq(facts_of(beside_damage), facts_of(unpacked), "and the text gives the same rooms and lookups")
	write_bytes(table, good)
	var rooms_file: String = seed_folder.path_join(MapSeed.ROOMS_FOLDER).path_join("001.txt")
	var modified: int = FileAccess.get_modified_time(rooms_file)
	var text: String = FileAccess.get_file_as_string(rooms_file)
	var edited: String = text.replace("name Far Room", "name Fir Room")
	check(edited != text and edited.length() == text.length(), "the edit keeps the file's length")
	write_bytes(rooms_file, edited.to_utf8_buffer())
	check_eq(OS.execute("touch", ["-d", "@%d" % modified, ProjectSettings.globalize_path(rooms_file)]), 0, "and its time is set back")
	check_eq(FileAccess.get_modified_time(rooms_file), modified, "the edited file has the old one's time")
	var replaced: MapCatalogue = await loaded(seed_folder, bake)
	check_eq(replaced.loaded_from, MapCatalogue.TEXT, "a seed replaced at the same path, length and time is read from its text")
	check_eq(replaced.room_table.name_of("1004"), "Fir Room", "and tells the new name")

func same_load(seed_folder: String) -> void:
	var what: String = seed_folder.get_file()
	var bake: String = test_path("same_load_" + what)
	DirAccess.make_dir_recursive_absolute(bake)
	var told: MapCatalogue = await loaded(seed_folder, bake)
	write_bytes(bake.path_join(BakeFolder.MAP_TABLE), FileAccess.get_file_as_bytes(seed_folder + ".var"))
	write_bytes(bake.path_join(RoomTable.MANIFEST), FileAccess.get_file_as_bytes(seed_folder + ".manifest.json"))
	var taken: MapCatalogue = await loaded(seed_folder, bake)
	check(told.loaded_from == MapCatalogue.TEXT and taken.loaded_from == MapCatalogue.PACKED, what + ": once from the text and once packed")
	check_eq(facts_of(taken), facts_of(told), what + ": both loads give the same rooms and lookups")

func loaded(seed_folder: String, bake: String) -> MapCatalogue:
	var map := MapCatalogue.new()
	await BakedFixture.within(bake, func() -> void: check(map.load_map(seed_folder, Callable(), false), "%s loads: %s" % [seed_folder.get_file(), map.error]))
	return map

func facts_of(map: MapCatalogue) -> Dictionary:
	var by_id: Dictionary = {}
	for number: int in map.room_table.size():
		var id: String = map.room_table.id_at(number)
		by_id[id] = [map.room_table.number_of(id) == number, map.room_table.by_server(map.room_table.server_at(number)),
			map.room_table.rooms_at(map.room_table.coordinate_at(number)), map.stable_key(id), map.told_fingerprint(id), map.room_fingerprint(id)]
	return {"rooms": map.room_table.records(), "lookups": by_id, "warnings": map.warnings, "census": map.fingerprint_census,
		"carried": map.fingerprints_carried(), "markers": map.markers, "version": map.xml_version}

func copied_seed(seed_folder: String) -> String:
	var out: String = test_path("copied_seed")
	DirAccess.make_dir_recursive_absolute(out.path_join(MapSeed.ROOMS_FOLDER))
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files(seed_folder)
	for name: String in files:
		write_bytes(out.path_join(name), files[name])
	return out

func seed_sum(seed_folder: String) -> String:
	return MapSeed.sum(MapSeed.read_files(seed_folder), false)

func manifest_for(path: String, map_sum: String) -> String:
	var record: Dictionary = {"inputs": {"arg:map": map_sum}, "outputs": {BakeFolder.MAP_TABLE: {"sha256": FileAccess.get_sha256(path)}}}
	var out: String = test_path("manifest_of_%s.json" % path.get_file().get_basename())
	write_bytes(out, JSON.stringify(record, " ").to_utf8_buffer())
	return out

func write_bytes(path: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()

func refused(path: String, manifest: String, hash: String, what: String) -> void:
	var rooms := RoomTable.new()
	check(rooms.take_file(path, manifest, hash).is_empty() and rooms.is_empty(), what + " is not taken")

func start_cost() -> void:
	var manifest: String = BakeFolder.DATA.path_join(RoomTable.MANIFEST)
	var table: String = BakeFolder.DATA.path_join(BakeFolder.MAP_TABLE)
	var text: String = FileAccess.get_file_as_string(manifest)
	var recorded: Variant = RoomTable.manifest_part(text, "inputs").get("arg:map")
	check(recorded is String and RoomTable.manifest_part(text, "outputs").has(BakeFolder.MAP_TABLE),
		"the game reads the map's sum and the table's record out of the release's manifest")
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files("res://data/map")
	var old_us: PackedInt64Array = []
	var new_us: PackedInt64Array = []
	var sum_us: PackedInt64Array = []
	for round_number: int in range(ROUNDS):
		var started: int = Time.get_ticks_usec()
		old_seed_hash(files)
		var hashed: int = Time.get_ticks_usec()
		MapSeed.sum(files, true)
		var summed: int = Time.get_ticks_usec()
		if FileAccess.file_exists(table):
			RoomTable.not_of_seed(table, manifest, str(recorded))
		old_us.append(hashed - started)
		sum_us.append(summed - hashed)
		new_us.append(Time.get_ticks_usec() - hashed)
	var table_bytes: int = FileAccess.get_file_as_bytes(table).size() if FileAccess.file_exists(table) else 0
	print("Map check cost, median of %d: old %d us, new %d us (of it MapSeed.sum %d us), map.var %d bytes" % [
		ROUNDS, median(old_us), median(new_us), median(sum_us), table_bytes])

func old_seed_hash(files: Dictionary[String, PackedByteArray]) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for name: String in files:
		hashing.update((name + "\n" + str(files[name].size()) + "\n").to_utf8_buffer())
		if not files[name].is_empty():
			hashing.update(files[name])
	return hashing.finish().hex_encode()

func median(values: PackedInt64Array) -> int:
	values.sort()
	return values[values.size() >> 1]
