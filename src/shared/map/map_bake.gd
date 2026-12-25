class_name MapBake
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const UNBAKED_ENV: String = "INDEMMA_UNBAKED"
const UNBAKED_READ: String = "MapBake: a map that never went through the bake was read"
const UNBAKED_TOLD: StringName = &"map_bake_unbaked_told"

static func of_map(catalogue: Object) -> String:
	var map: MapCatalogue = catalogue as MapCatalogue
	if map == null:
		return ""
	if not map.bake_folder.is_empty():
		return map.bake_folder
	var unbaked: String = OS.get_environment(UNBAKED_ENV)
	if not unbaked.is_empty():
		_tell_unbaked(map)
	return unbaked

static func in_map(catalogue: Object, file: String) -> String:
	var bake: String = of_map(catalogue)
	return "" if bake.is_empty() else bake.path_join(file)

static func fits(surface: WorldSurfaceScript, catalogue: MapCatalogue) -> bool:
	if not surface.loaded or catalogue == null:
		return false
	var anchors: Array = surface.info.get("anchors", [])
	if anchors.is_empty():
		return true
	var found: int = 0
	for anchor: Variant in anchors:
		if not anchor is Dictionary:
			continue
		var id: String = str(anchor.get("room", ""))
		var cell := Vector3i(int(anchor.get("x", 0)), int(anchor.get("y", 0)), 0)
		var name: String = str(anchor.get("name", ""))
		if catalogue.room_table.has(id) and catalogue.room_table.name_of(id) == name and catalogue.room_table.coordinate(id) == cell:
			found += 1
			continue
		for other: String in catalogue.layout.rooms_at(MapLayout.WORLD, cell):
			if catalogue.room_table.name_of(other) == name:
				found += 1
				break
	return found * 10 >= anchors.size() * 7

static func _tell_unbaked(map: MapCatalogue) -> void:
	if map.has_meta(UNBAKED_TOLD):
		return
	map.set_meta(UNBAKED_TOLD, true)
	push_error(UNBAKED_READ + ": bake a made-up map with bake_made_up() (BakedFixture), open the real map with open_baked_map() (BakedMapLoad.open_map)")
