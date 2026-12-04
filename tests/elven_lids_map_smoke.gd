# tier: map
extends "res://tests/test_support.gd"

# Every lid over rooms of an elven place is the elven lid (FEAT.407, the user 2026-11-29: "Some buildings in rivendell on the
# screenshots rendered the usual default roofs"). A rule over the whole map, not a room list: of every building of the map (the
# window's and a miniature's lids alike are made from these clusters), a MapRoof built as the window builds it, over any building
# one of whose rooms the Elves built (PlacePeople, the people step's record), has the covering "elven" -- whichever of its rooms the
# building's anchor is, and unless it is a hobbit's turf. Also: the lids no room stands under (a mass in a hole) take the
# culture of the rooms flanking it.
#
#   ./run.sh --headless --script tests/elven_lids_map_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	options.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	LayoutPipeline.commit(laid)
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	var holder := MapHolder.new()
	holder.catalogue = laid.catalogue
	holder.overlay = laid.overlay
	root.add_child(holder)
	var seen: Dictionary = {}
	var elven_buildings: int = 0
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
		# also a building whose rooms have no area, in the place of the rooms about it (Naril's Chambers, Rivendell)
		in_elven_place = in_elven_place or Settlements.culture_around(laid.catalogue, laid.overlay, building["rooms"]) == MapRoof.ELVEN_CULTURE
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
		roof.queue_free()
	print("elven buildings: %d; not elven: %d" % [elven_buildings, wrong.size()])
	for line: String in wrong:
		print("  " + line)
	check(elven_buildings > 0, "the map has buildings in elven places")
	check(wrong.is_empty(), "every lid over a building in an elven place is elven: %d are not" % wrong.size())
	holder.queue_free()
	end_test(1 if failed else 0)
