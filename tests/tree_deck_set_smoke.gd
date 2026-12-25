# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ALOFT: JSON = preload("res://data/props/aloft_tree.json")

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var areas: Array[String] = ["", "Mirkwood"]
	for area: String in ALOFT.data["kept_areas"]:
		areas.append(area)
	for i: int in areas.size():
		LayoutOrder.add_room(map, str(i + 1), Vector3i(i * 4, 0, 0), "FIELD", {}, {"area": areas[i]})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	for i: int in areas.size():
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, str(i + 1))
		RoomTrees.build_deck(view, map)
		check(view.has_node(^"Deck"), "a room up a tree of \"%s\" has a deck to stand on" % areas[i])
		check_eq(view.has_node(^"Deck/Rails"), i < 2, "\"%s\" wears the set of its own people" % areas[i])
		if i >= 2:
			check_eq(view.find_children("*", "MultiMeshInstance3D", true, false).size(), 0, "a flet with no word of a rail has none in %s" % areas[i])
		view.free()
	end_test(0)
