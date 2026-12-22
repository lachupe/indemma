# tier: map
extends "res://tests/test_support.gd"


var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_grid_aliases()
	check_side_span()
	check_said_up_a_tree()
	check_map_memos()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("  no --map: the rooms of a map are not checked")
	else:
		check_map(map_path)
	print("room_facts_smoke: " + ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

func check_map_memos() -> void:
	var map := MapCatalogue.new()
	var other := MapCatalogue.new()
	check(map.derived_get(&"t", "k") == null, "a map holds nothing before it is asked")
	check(map.derived_keep(&"t", "k", 1) == 1 and map.derived_keep(&"t", "k", 2) == 1, "derived_keep(): the first to keep a value wins, and the other is handed it")
	map.derived_set(&"t", "k", 3)
	check(map.derived_get(&"t", "k") == 3, "derived_set() replaces what was kept")
	check(other.derived_get(&"t", "k") == null and map.derived_get(&"u", "k") == null, "another map, and another table, hold none of it")
	var id: int = map.get_instance_id()
	map = null
	check(not is_instance_id_valid(id), "a map freed is freed: nothing holds it (the memos were once static, keyed by its id)")

func check_grid_aliases() -> void:
	check(Grid.SIDES.is_typed() and Grid.SIDES.get_typed_builtin() == TYPE_STRING,
		"Grid.SIDES is still an Array[String]")
	check(Grid.OFFSETS.is_typed() and Grid.OFFSETS.get_typed_builtin() == TYPE_VECTOR3I,
		"Grid.OFFSETS is still an Array[Vector3i]")

func check_side_span() -> void:
	var rects: Array[Rect2] = [Rect2(0, 0, 1, 1), Rect2(3.5, -2, 2, 0.5), Rect2(-7, 4, 0.25, 3)]
	for rect: Rect2 in rects:
		for side: int in range(4):
			var want := Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)
			var got: Vector2 = RoomSpots.side_span(rect, side)
			if got != want or RoomSpots.side_span(rect, side) != got:
				check(false, "side_span(%s, %d) is %s, through MapRoomView %s, wanted %s"
					% [rect, side, got, RoomSpots.side_span(rect, side), want])
				return
	check(true, "side_span() gives each side's interval, the same through MapRoomView")

func check_said_up_a_tree() -> void:
	var overlay := MapOverlay.new()
	overlay.data["rooms"] = {"1": {"up_a_tree": true}, "2": {"up_a_tree": false}, "3": {"up_a_tree": "yes"}, "4": {}}
	var want: Dictionary = {"1": true, "2": false, "3": null, "4": null, "5": null}
	for room: String in want:
		var got: Variant = RoomFacts.said_up_a_tree(overlay, room)
		check(got == want[room] and RoomFacts.said_up_a_tree(overlay, room) == got,
			"said_up_a_tree() of room %s is %s" % [room, got])
	check(RoomFacts.said_up_a_tree(null, "1") == null, "said_up_a_tree() with no overlay is null")
	var up: Dictionary = {"flags": ["EXIT"], "outgoing": ["11", "12"]}
	var down: Dictionary = {"flags": ["EXIT"], "outgoing": ["10"]}
	var catalogue := MapCatalogue.new()
	var given: Dictionary = {
		"10": {"name": "Muddy Path", "fields": {"terrain": ["FOREST"]}, "exits": {"up": up}},
		"11": {"name": "Thick Boughs", "fields": {"terrain": ["FOREST"]}, "exits": {"down": down}},
		"12": {"name": "A Wide Branch", "fields": {"terrain": ["FOREST"]}, "exits": {"down": down}},
		"13": {"name": "On a Flet", "fields": {"terrain": ["FOREST"]}, "exits": {}},
	}
	for id: String in given:
		catalogue.room_table.add(room_record(id, given[id]))
	var said := MapOverlay.new()
	said.data["rooms"] = {"12": {"up_a_tree": false}, "13": {"up_a_tree": true}}
	check(RoomFacts.climbed_into_tree(catalogue, "11") and RoomFacts.climbed_into_tree(catalogue, "12"),
		"the climb puts both rooms reached by the way up up a tree")
	check(RoomFacts.up_a_tree(catalogue, said, "11") and not RoomFacts.up_a_tree(catalogue, said, "12")
		and RoomFacts.up_a_tree(catalogue, said, "13") and not RoomFacts.up_a_tree(catalogue, said, "10"),
		"up_a_tree(): the overlay's word wins over the climb either way; the climb answers only where nobody said")

func check_map(map_path: String) -> void:
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, [])
	check(result.error.is_empty(), "the map lays out: %s" % (result.error if not result.error.is_empty() else "ok"))
	if not result.error.is_empty():
		return
	LayoutPipeline.commit(result)
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = catalogue.layout
	var differ: PackedStringArray = []
	var aloft: int = 0
	var units: int = 0
	for id: Variant in catalogue.room_table.ids():
		var room: String = str(id)
		var up: bool = RoomFacts.stands_aloft(catalogue, overlay, room)
		var unit: bool = MapLayout.unit_room(layout, room)
		aloft += int(up)
		units += int(unit)
		if RoomFacts.stands_aloft(catalogue, overlay, room) != up:
			differ.append("%s stands_aloft" % room)
		if MapLayout.unit_room(layout, room) != unit:
			differ.append("%s unit_room" % room)
		if MapLayout.room_scale(layout, room) != MapLayout.room_scale(layout, room):
			differ.append("%s room_scale" % room)
		var rect: Rect2 = layout.rect_of(room)
		for side: int in range(4):
			if RoomSpots.side_span(rect, side) != RoomSpots.side_span(rect, side):
				differ.append("%s side_span %d" % [room, side])
		if str(RoomFacts.side_facts(catalogue, room)) != str(RoomFacts.side_facts(catalogue, room)):
			differ.append("%s side_facts" % room)
	check(differ.is_empty(), "every one of %d rooms has the same facts through MapRoomView and RoomFacts%s"
		% [catalogue.room_table.size(), "" if differ.is_empty() else ": " + ", ".join(differ.slice(0, 20))])
	check(aloft > 0 and units > 0, "some rooms stand aloft (%d) and some are of one cell (%d)" % [aloft, units])
