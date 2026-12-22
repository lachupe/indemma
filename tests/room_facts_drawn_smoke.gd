# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func built(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	return view

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {}, {"description": "A meadow."})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {}, {"description": "A meadow."})
	map.room_table.set_exit("1", "east", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["2"]})
	map.room_table.set_exit("2", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["1"]})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	BakedFixture.rooms(map, overlay)
	var meadow: MapRoomView = built(map, overlay, "1")
	check(not meadow.indoor and meadow.sky == BakedRooms.OPEN, "A meadow the bake calls open is drawn open")
	check(DiscoveryPolicy.secret_of(map, "1", "east") and KnownExits.door_name(map, "1", "east") == "slab",
		"The bake writes the secret door and its name")
	var told: Dictionary = BakedRooms.of(map).rows.row(BakedRooms.TABLE, "1").duplicate(true)
	told["indoor"] = true
	told["sky"] = BakedRooms.UNDERGROUND
	told["look_sky"] = BakedRooms.UNDERGROUND
	BakedFixture.room_rows(map, {"1": told})
	meadow.queue_free()
	var cave: MapRoomView = built(map, overlay, "1")
	check(cave.indoor and cave.sky == BakedRooms.UNDERGROUND, "The game draws what the bake says, not what the words say")
	DiscoveryPolicy.of(map).enabled = true
	check(KnownExits.door_name(map, "1", "east").is_empty() and KnownExits.target(map, "1", "east").is_empty(),
		"Discovery hides the secret door not found")
	DiscoveryPolicy.of(map).secrets["1"] = {"east": true}
	check(KnownExits.target(map, "1", "east") == "2", "and shows it once found")
	check(not BakedRooms.of(map).rows.has(BakedRooms.TABLE, "2") and BakedRooms.sky(map, "2") == BakedRooms.OPEN and not BakedRooms.indoor(map, "2"),
		"A room the bake never saw answers the bake's defaults")
	print("Room facts drawn smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
