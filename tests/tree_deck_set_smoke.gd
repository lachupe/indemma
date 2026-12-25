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
		var id := str(i + 1)
		LayoutOrder.add_room(map, id, Vector3i(i * 4, 0, 0), "FIELD", {}, {"area": areas[i]})
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		RoomTrees.build_deck(view, map)
		check(view.has_node(^"Deck"), "a room up a tree of \"%s\" has a deck to stand on" % areas[i])
		check_eq(view.has_node(^"Deck/Rails"), i < 2, "\"%s\" wears the set of its own people" % areas[i])
		view.free()
	end_test(0)
