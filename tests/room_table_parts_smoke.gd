# tier: fast
extends "res://tests/test_support.gd"

const SEEDS: Array[String] = ["res://tests/fixtures/parity/map_seed", "res://tests/fixtures/parity/exit_rule",
	"res://tests/fixtures/parity/shared_cell"]

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for seed_folder: String in SEEDS:
		both_packers(seed_folder)
	edits()
	refused_files()
	print("Room table parts smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func read_text(seed_folder: String) -> MapCatalogue:
	var map := MapCatalogue.new()
	var files: Dictionary[String, PackedByteArray] = MapSeed.read_files(seed_folder)
	map.source_hash = MapCatalogue.seed_hash(files)
	check(map._read_text(files, Callable(), false), "%s: the text reads %s" % [seed_folder.get_file(), map.error])
	return map

func read_packed(seed_folder: String) -> MapCatalogue:
	var map := MapCatalogue.new()
	map.source_hash = MapCatalogue.seed_hash(MapSeed.read_files(seed_folder))
	check(map._take_packed(seed_folder + ".var"), "%s: Python's file is of this seed" % seed_folder.get_file())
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
	for id: String in told.room_table.ids():
		for direction: String in told.room_table.exits(id):
			check_eq(taken.room_table.leads(id, direction), told.room_table.leads(id, direction), "%s: %s %s leads" % [what, id, direction])
	for map: MapCatalogue in [told, taken]:
		var first: String = map.room_table.id_at(0)
		check(is_same(map.layout.room_table, map.room_table) and map.layout.mmapper_cell(first) == map.coordinate(first),
			what + ": the layout made before the load reads the loaded table")
		check_eq(map.layout.get(BakedLayout.WORLD_CELLS), map.room_table.cell_index(), what + ": a layout not laid out tells the map's cells")
		var nowhere: Dictionary[Vector3i, Array] = {}
		map.layout.set(BakedLayout.WORLD_CELLS, nowhere)
		check(map.layout.rooms_at(MapLayout.WORLD, map.coordinate(first)).is_empty(), what + ": and one laid out tells its own")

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
	var hash: String = MapCatalogue.seed_hash(MapSeed.read_files(SEEDS[0]))
	refused(good, "0".repeat(64), "a file of another seed")
	var wrong: Dictionary = read_text(SEEDS[0]).room_table.pack()
	var right: Dictionary = wrong.duplicate()
	wrong["targets"] = "no numbers"
	for change: Dictionary in [{"version": RoomTable.VERSION + 1}, {"rules": RoomTable.RULES + 1}, {}, {"map_version": ""},
			{"map_version": "", "markers": []}]:
		var head: Dictionary = {"format": RoomTable.FORMAT, "version": RoomTable.VERSION, "rules": RoomTable.RULES, "seed": hash}
		head.merge(change, true)
		var path: String = test_path("room_table_refused.var")
		var file := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_DEFLATE)
		file.store_var(head)
		if change.has("map_version"):
			file.store_var(wrong if change.has("markers") else right)
		file.close()
		refused(path, hash, "a file with %s" % (str(change) if not change.is_empty() else "a head and no table"))
	check(not RoomTable.new().take_file(good, hash).is_empty(), "and the good file is taken")

func refused(path: String, hash: String, what: String) -> void:
	var rooms := RoomTable.new()
	check(rooms.take_file(path, hash).is_empty() and rooms.is_empty(), what + " is not taken")
