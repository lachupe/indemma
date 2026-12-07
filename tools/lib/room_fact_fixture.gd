class_name RoomFactFixture
extends RefCounted

const LAYOUT_ROOMS = preload("res://bake/steps/layout_rooms.gd")

static func bake(catalogue: MapCatalogue, overlay: MapOverlay) -> BakedRooms:
	var layout: Dictionary = {}
	var paths_drawn: bool = true
	var has_elevation: bool = false
	if catalogue.layout != null:
		catalogue.layout.build_incoming()
		paths_drawn = catalogue.layout.paths_drawn
		has_elevation = catalogue.layout.has_elevation()
		var game_looks: Callable = MapOverlay.resolver
		RoomLook.install()
		var buildings: MapBuildings = LAYOUT_ROOMS.buildings_of(catalogue, overlay)
		for key: Variant in catalogue.rooms:
			layout[str(key)] = LAYOUT_ROOMS.room_of(catalogue, catalogue.layout, str(key), buildings)
		MapOverlay.resolver = game_looks
	var given: String = OS.get_user_data_dir().path_join("room_fact_fixture_%d.json" % OS.get_process_id())
	var made: String = given.get_basename() + "_facts.json"
	var file := FileAccess.open(given, FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": catalogue.rooms, "overlay": overlay.data, "layout": layout, "paths_drawn": paths_drawn, "has_elevation": has_elevation}))
	file.close()
	var printed: Array = []
	var run: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.room_facts import fixture; sys.exit(fixture.main(sys.argv[2:]))"
	var code: int = OS.execute("python3", ["-c", run, ProjectSettings.globalize_path("res://"), "--in=" + given, "--out=" + made], printed, true)
	assert(code == 0, "bake.room_facts.fixture failed: %s" % "".join(printed))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(made))
	DirAccess.remove_absolute(given)
	DirAccess.remove_absolute(made)
	return BakedRooms.install(catalogue, parsed as Dictionary)
