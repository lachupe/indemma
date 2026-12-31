class_name BakedWorld
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var catalogue := MapCatalogue.new()
var overlay := MapOverlay.new()
var surface := WorldSurfaceScript.new()
var error: String = ""


static func open(map_path: String) -> BakedWorld:
	LapSpy.lap("baked_world:13")
	var world := BakedWorld.new()
	LapSpy.lap("baked_world:14")
	world.overlay.claim()
	LapSpy.lap("baked_world:15")
	world.error = parse(world.catalogue, map_path)
	LapSpy.lap("baked_world:16")
	if world.error.is_empty():
		LapSpy.lap("baked_world:17")
		world.error = read_overlay(world.overlay, world.catalogue)
	LapSpy.lap("baked_world:18")
	if world.error.is_empty():
		LapSpy.lap("baked_world:19")
		if not world.surface.load_file():
			LapSpy.lap("baked_world:20")
			push_warning(world.surface.error)
		LapSpy.lap("baked_world:21")
		world.error = lay(world.catalogue, world.overlay, world.surface)
	LapSpy.lap("baked_world:22")
	return world


static func parse(map: MapCatalogue, map_path: String, counter: Callable = Callable()) -> String:
	LapSpy.lap("baked_world:26")
	if not map.load_map(map_path, counter, FanOut.may_fan_out()):
		LapSpy.lap("baked_world:27")
		return map.error
	LapSpy.lap("baked_world:28")
	WayRecords.mark_laid(map)
	LapSpy.lap("baked_world:29")
	return ""


static func read_overlay(into: MapOverlay, map: MapCatalogue) -> String:
	LapSpy.lap("baked_world:33")
	return OverlayCompiled.fill(into, map, OverlayCompiled.read(map.bake_folder))


static func lay(map: MapCatalogue, into: MapOverlay, land: WorldSurfaceScript) -> String:
	LapSpy.lap("baked_world:37")
	if land.loaded and MapBake.fits(land, map):
		LapSpy.lap("baked_world:38")
		LandRead.take_land(map.layout, land.height_at)
	LapSpy.lap("baked_world:39")
	var why: String = BakedLayout.fill(map, BakedLayout.open(map.bake_folder), map.loaded_from == MapCatalogue.PACKED)
	LapSpy.lap("baked_world:40")
	into.looks = BakedRooms.looks(map)
	LapSpy.lap("baked_world:41")
	return why if not why.is_empty() else BakedRooms.of(map).refused
