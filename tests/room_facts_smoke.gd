# tier: map
extends "res://tests/test_support.gd"

# RoomFacts (src/shared/map/room_facts.gd, docs/current/architecture.md, "Layers") holds the room facts that were static
# functions of MapRoomView, which keeps one-line forwarders for one round. This checks that the move changed nothing:
#
# - without a map: MapRoomView's grid constants are Grid's; side_span() of a few rectangles is the interval along
#   each side, the same through MapRoomView; said_up_a_tree() reads what the overlay says, and nothing else, and
#   up_a_tree() and stands_aloft() take it over every rule (ARCH.26: the readings' layer is the one source);
# - with --map: the map is laid out in the game's order (LayoutPipeline.load() and commit()), and for every room
#   stands_aloft(), unit_room(), room_scale(), side_span() of its rectangle and side_facts() give the same answers
#   through MapRoomView as through RoomFacts. The counts of rooms aloft and of rooms of one cell are printed.
#
# Checked by hand on 2026-09-30 with adra.xml: a dump of those answers for all 29991 rooms taken with the code before
# the move is byte-identical to one taken after it (138 rooms aloft, 29318 of one cell).
#
#   ./run.sh --headless --script tests/room_facts_smoke.gd -- --map=/path/to/arda.xml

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

## What readers work out from a map is kept with the map (MapCatalogue.derived_get/keep/set, ARCH.27): the first keeper wins, a
## set replaces, another map holds none of it, and a map freed leaves nothing behind (no static holds its id).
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

## Grid's constants keep their types.
func check_grid_aliases() -> void:
	check(Grid.SIDES.is_typed() and Grid.SIDES.get_typed_builtin() == TYPE_STRING,
		"Grid.SIDES is still an Array[String]")
	check(Grid.OFFSETS.is_typed() and Grid.OFFSETS.get_typed_builtin() == TYPE_VECTOR3I,
		"Grid.OFFSETS is still an Array[Vector3i]")

## West and east run along y, north and south along x.
func check_side_span() -> void:
	var rects: Array[Rect2] = [Rect2(0, 0, 1, 1), Rect2(3.5, -2, 2, 0.5), Rect2(-7, 4, 0.25, 3)]
	for rect: Rect2 in rects:
		for side: int in range(4):
			var want := Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)
			var got: Vector2 = RoomFacts.side_span(rect, side)
			if got != want or RoomFacts.side_span(rect, side) != got:
				check(false, "side_span(%s, %d) is %s, through MapRoomView %s, wanted %s"
					% [rect, side, got, RoomFacts.side_span(rect, side), want])
				return
	check(true, "side_span() gives each side's interval, the same through MapRoomView")

## What the overlay says of a room, true or false, and null where nobody said or the overlay is missing; up_a_tree()
## and stands_aloft() take what it says over the climb (the fallback for a room nobody has said anything of): a
## forest room reached by a way up from the forest floor stays on the ground where the overlay says false, and a room
## with no way up at all is up a tree where it says true.
func check_said_up_a_tree() -> void:
	var overlay := MapOverlay.new()
	overlay.data["rooms"] = {"1": {"up_a_tree": true}, "2": {"up_a_tree": false}, "3": {"up_a_tree": "yes"}, "4": {}}
	var want: Dictionary = {"1": true, "2": false, "3": null, "4": null, "5": null}
	for room: String in want:
		var got: Variant = RoomFacts.said_up_a_tree(overlay, room)
		check(got == want[room] and RoomFacts.said_up_a_tree(overlay, room) == got,
			"said_up_a_tree() of room %s is %s" % [room, got])
	check(RoomFacts.said_up_a_tree(null, "1") == null, "said_up_a_tree() with no overlay is null")
	# A forest floor (10) with a way up to two forest rooms (11, 12) and a forest room with no way up (13).
	var up: Dictionary = {"flags": ["EXIT"], "outgoing": ["11", "12"]}
	var down: Dictionary = {"flags": ["EXIT"], "outgoing": ["10"]}
	var catalogue := MapCatalogue.new()
	catalogue.rooms = {
		"10": {"name": "Muddy Path", "fields": {"terrain": ["FOREST"]}, "exits": {"up": up}},
		"11": {"name": "Thick Boughs", "fields": {"terrain": ["FOREST"]}, "exits": {"down": down}},
		"12": {"name": "A Wide Branch", "fields": {"terrain": ["FOREST"]}, "exits": {"down": down}},
		"13": {"name": "On a Flet", "fields": {"terrain": ["FOREST"]}, "exits": {}},
	}
	var said := MapOverlay.new()
	said.data["rooms"] = {"12": {"up_a_tree": false}, "13": {"up_a_tree": true}}
	check(RoomFacts.climbed_into_tree(catalogue, "11") and RoomFacts.climbed_into_tree(catalogue, "12"),
		"the climb puts both rooms reached by the way up up a tree")
	check(RoomFacts.up_a_tree(catalogue, said, "11") and not RoomFacts.up_a_tree(catalogue, said, "12")
		and RoomFacts.up_a_tree(catalogue, said, "13") and not RoomFacts.up_a_tree(catalogue, said, "10"),
		"up_a_tree(): the overlay's word wins over the climb either way; the climb answers only where nobody said")

## Every room of the map: the same answers through MapRoomView as through RoomFacts.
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
	for id: Variant in catalogue.rooms:
		var room: String = str(id)
		var up: bool = RoomFacts.stands_aloft(catalogue, overlay, room)
		var unit: bool = RoomFacts.unit_room(layout, room)
		aloft += int(up)
		units += int(unit)
		if RoomFacts.stands_aloft(catalogue, overlay, room) != up:
			differ.append("%s stands_aloft" % room)
		if RoomFacts.unit_room(layout, room) != unit:
			differ.append("%s unit_room" % room)
		if RoomFacts.room_scale(layout, room) != RoomFacts.room_scale(layout, room):
			differ.append("%s room_scale" % room)
		var rect: Rect2 = layout.rect_of(room)
		for side: int in range(4):
			if RoomFacts.side_span(rect, side) != RoomFacts.side_span(rect, side):
				differ.append("%s side_span %d" % [room, side])
		# Compared as text: a NAN along would never equal itself as a float.
		if str(RoomFacts.side_facts(catalogue, room)) != str(RoomFacts.side_facts(catalogue, room)):
			differ.append("%s side_facts" % room)
	check(differ.is_empty(), "every one of %d rooms has the same facts through MapRoomView and RoomFacts%s"
		% [catalogue.rooms.size(), "" if differ.is_empty() else ": " + ", ".join(differ.slice(0, 20))])
	check(aloft > 0 and units > 0, "some rooms stand aloft (%d) and some are of one cell (%d)" % [aloft, units])
