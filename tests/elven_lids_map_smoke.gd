# tier: map
# world: readonly
extends "res://tests/test_support.gd"

var failed: bool = false

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var holder := MapHolder.new()
	holder.catalogue = laid.catalogue
	holder.overlay = laid.overlay
	root.add_child(holder)
	var seen: Dictionary = {}
	var elven_buildings: int = 0
	var planned: int = 0
	var older: Array[String] = []
	var wrong: Array[String] = []
	for id: String in laid.catalogue.rooms:
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		var in_elven_place: bool = false
		for member: Variant in building["rooms"]:
			if MapRoof.is_elven(laid.catalogue, laid.overlay, str(member)):
				in_elven_place = true
				break
		in_elven_place = in_elven_place or str((building.get("roof", {}) as Dictionary).get("culture_around", "")) in MapRoof.ELVEN_CULTURES
		if not in_elven_place:
			continue
		elven_buildings += 1
		var roof := MapRoof.new()
		roof.map_catalogue = holder.catalogue
		roof.map_overlay = holder.overlay
		holder.add_child(roof)
		roof.build(building, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
		if roof.covering != "elven" and roof.covering != "turf":
			wrong.append("%s (anchor %s %s, area %s): %s" % [key, building["anchor"],
				laid.catalogue.rooms[str(building["anchor"])].get("name", ""), laid.catalogue.field(str(building["anchor"]), "area", ""), roof.covering])
		for cell: Vector3i in roof.covered_cells:
			var room: String = roof.rooms[roof.cells.find(cell)]
			if HouseKitRoofs.plan_of(room).is_empty():
				continue
			planned += 1
			if HouseKitRoofs.over(roof).is_empty():
				older.append(room)
		roof.queue_free()
	print("elven buildings: %d; not elven: %d" % [elven_buildings, wrong.size()])
	for line: String in wrong:
		print("  " + line)
	check(elven_buildings > 0, "the map has buildings in elven places")
	check(wrong.is_empty(), "every lid over a building in an elven place is elven: %d are not" % wrong.size())
	check(planned > 0 and older.is_empty(), "every room with a planned roof draws it, not the older lid: %d of %d do not: %s" % [older.size(), planned, older])
	holder.queue_free()
	end_test(1 if failed else 0)
