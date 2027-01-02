class_name BakedWorld
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var catalogue := MapCatalogue.new()
var overlay := MapOverlay.new()
var surface := WorldSurfaceScript.new()
var error: String = ""


static func open(map_path: String, folder: String = "") -> BakedWorld:
	var world := BakedWorld.new()
	world.overlay.claim()
	world.error = parse(world.catalogue, map_path)
	if not folder.is_empty():
		world.catalogue.bake_folder = folder
	if world.error.is_empty():
		world.error = read_overlay(world.overlay, world.catalogue)
	if world.error.is_empty():
		if not world.surface.load_file():
			push_warning(world.surface.error)
		world.error = lay(world.catalogue, world.overlay, world.surface)
	return world


static func parse(map: MapCatalogue, map_path: String, counter: Callable = Callable()) -> String:
	if not map.load_map(map_path, counter, FanOut.may_fan_out()):
		return map.error
	WayRecords.mark_laid(map)
	return ""


static func read_overlay(into: MapOverlay, map: MapCatalogue) -> String:
	return OverlayCompiled.fill(into, map, OverlayCompiled.read(map.bake_folder))


static func lay(map: MapCatalogue, into: MapOverlay, land: WorldSurfaceScript) -> String:
	if land.loaded and MapBake.fits(land, map):
		LandRead.take_land(map.layout, land.height_at)
	var why: String = BakedLayout.fill(map, BakedLayout.open(map.bake_folder), map.loaded_from == MapCatalogue.PACKED)
	into.looks = BakedRooms.looks(map)
	return why if not why.is_empty() else BakedRooms.of(map).refused
