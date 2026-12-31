class_name MapBake
extends RefCounted
const LapSpy_map_bake = preload("res://tools/lap_spy.gd")

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const UNBAKED_ENV: String = "INDEMMA_UNBAKED"
const UNBAKED_READ: String = "MapBake: a map that never went through the bake was read"
const UNBAKED_TOLD: StringName = &"map_bake_unbaked_told"

static func of_map(catalogue: Object) -> String:
	LapSpy_map_bake.lap("map_bake:10")
	var map: MapCatalogue = catalogue as MapCatalogue
	LapSpy_map_bake.lap("map_bake:11")
	if map == null:
		LapSpy_map_bake.lap("map_bake:12")
		return ""
	LapSpy_map_bake.lap("map_bake:13")
	if not map.bake_folder.is_empty():
		LapSpy_map_bake.lap("map_bake:14")
		return map.bake_folder
	LapSpy_map_bake.lap("map_bake:15")
	var unbaked: String = OS.get_environment(UNBAKED_ENV)
	LapSpy_map_bake.lap("map_bake:16")
	if not unbaked.is_empty():
		LapSpy_map_bake.lap("map_bake:17")
		_tell_unbaked(map)
	LapSpy_map_bake.lap("map_bake:18")
	return unbaked

static func in_map(catalogue: Object, file: String) -> String:
	LapSpy_map_bake.lap("map_bake:21")
	var bake: String = of_map(catalogue)
	LapSpy_map_bake.lap("map_bake:22")
	return "" if bake.is_empty() else bake.path_join(file)

static func fits(surface: WorldSurfaceScript, catalogue: MapCatalogue) -> bool:
	LapSpy_map_bake.lap("map_bake:25")
	if not surface.loaded or catalogue == null:
		LapSpy_map_bake.lap("map_bake:26")
		return false
	LapSpy_map_bake.lap("map_bake:27")
	var anchors: Array = surface.info.get("anchors", [])
	LapSpy_map_bake.lap("map_bake:28")
	if anchors.is_empty():
		LapSpy_map_bake.lap("map_bake:29")
		return true
	LapSpy_map_bake.lap("map_bake:30")
	var found: int = 0
	LapSpy_map_bake.lap("map_bake:31")
	for anchor: Variant in anchors:
		LapSpy_map_bake.lap("map_bake:32")
		if not anchor is Dictionary:
			LapSpy_map_bake.lap("map_bake:33")
			continue
		LapSpy_map_bake.lap("map_bake:34")
		var id: String = str(anchor.get("room", ""))
		LapSpy_map_bake.lap("map_bake:35")
		var cell := Vector3i(int(anchor.get("x", 0)), int(anchor.get("y", 0)), 0)
		LapSpy_map_bake.lap("map_bake:36")
		var name: String = str(anchor.get("name", ""))
		LapSpy_map_bake.lap("map_bake:37")
		if catalogue.room_table.has(id) and catalogue.room_table.name_of(id) == name and catalogue.room_table.coordinate(id) == cell:
			LapSpy_map_bake.lap("map_bake:38")
			found += 1
			LapSpy_map_bake.lap("map_bake:39")
			continue
		LapSpy_map_bake.lap("map_bake:40")
		for other: String in catalogue.layout.rooms_at(MapLayout.WORLD, cell):
			LapSpy_map_bake.lap("map_bake:41")
			if catalogue.room_table.name_of(other) == name:
				LapSpy_map_bake.lap("map_bake:42")
				found += 1
				LapSpy_map_bake.lap("map_bake:43")
				break
	LapSpy_map_bake.lap("map_bake:44")
	return found * 10 >= anchors.size() * 7

static func _tell_unbaked(map: MapCatalogue) -> void:
	LapSpy_map_bake.lap("map_bake:47")
	if map.has_meta(UNBAKED_TOLD):
		LapSpy_map_bake.lap("map_bake:48")
		return
	LapSpy_map_bake.lap("map_bake:49")
	map.set_meta(UNBAKED_TOLD, true)
	LapSpy_map_bake.lap("map_bake:50")
	push_error(UNBAKED_READ + ": bake a made-up map with bake_made_up() (BakedFixture), open the real map with open_baked_map() (BakedMapLoad.open_map)")
