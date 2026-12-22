# tier: map
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var told := MapCatalogue.new()
	check(told._read_text(MapSeed.read_files(map_path), Callable(), true), "The seed's text reads: " + told.error)
	var again := RoomTable.new()
	again.take(told.room_table.pack())
	same_rooms(told.room_table, again, "a table packed and unpacked")
	again.seal()
	check(again.is_sealed(), "a sealed table says so")
	var map := MapCatalogue.new()
	check(map.load_map(map_path), "The map loads: " + map.error)
	check(is_same(map.layout.room_table, map.room_table) and map.layout.room_table.size() == told.room_table.size(),
		"the layout reads the loaded table, read from %s" % map.loaded_from)
	if not FileAccess.file_exists(map.bake_folder.path_join(BakeFolder.MAP_TABLE)):
		skip("no %s in %s: the next bake's step 8m writes it" % [BakeFolder.MAP_TABLE, map.bake_folder])
		return
	check_eq(map.loaded_from, MapCatalogue.PACKED, "the packed table is of this seed and is the one read")
	same_rooms(told.room_table, map.room_table, "the packed table and the seed's text")
	check_eq(map.xml_version, told.xml_version, "the map's version")
	check_eq(map.markers, told.markers, "the markers")
	print("Room table smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func same_rooms(want: RoomTable, got: RoomTable, what: String) -> void:
	check_eq(got.ids(), want.ids(), what + ": the rooms and their order")
	check_eq(got.servers(), want.servers(), what + ": the server ids")
	check_eq(got.cell_index(), want.cell_index(), what + ": the cells and the order of the rooms in each")
	var other: PackedStringArray = []
	for id: String in want.ids():
		if got.record(id) != want.record(id):
			other.append(id)
	check(other.is_empty(), "%s: every room is the same; %d differ, first %s" % [what, other.size(), other.slice(0, 5)])
