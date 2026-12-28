# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const MADE: Array[String] = ["kit", "plank", "timber_gate", "iron_gate"]

var failed: bool = false
var map: MapCatalogue
var policy: DiscoveryPolicy
var view: MapRoomView
var doors: WayFixture.FakeDoors

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	build()
	for kind: String in MADE:
		check_on_bare_ground(kind)
	check_without_a_word()
	print("unfound_bare_ground_smoke: %s" % ("FAILED" if failed else "ok"))
	PlacePeople.reset()
	end_test(1 if failed else 0)

func build() -> void:
	map = MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {}, {"area": "Delving"})
	map.room_table.set_exit("1", "east", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "carving", "outgoing": ["2"]})
	map.room_table.set_exit("2", "west", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "carving", "outgoing": ["1"]})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	view = MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	RoomMaterials.dress(view, map, overlay)
	doors = WayFixture.FakeDoors.new()
	root.add_child(doors)
	policy = DiscoveryPolicy.of(map)

func hang(kind: String, wall: String, word: String) -> WayObject:
	policy.configure(map, {}, true)
	var row: Dictionary = WayFixture.row_between("1", 2, "2", {"kind": kind}, true)
	row["faces"]["a"].merge({"wall": wall, "cover": {"of": "leaf", "word": word}}, true)
	return WayFixture.hang(view, map, doors, row)

func drop(way: WayObject) -> void:
	way.still_leaves()
	way.get_parent().remove_child(way)
	way.free()

func rocks(way: WayObject) -> int:
	return WayFixture.pieces(way, WayObject.COVER_NODE).filter(func(piece: MeshInstance3D) -> bool: return str(piece.get_meta("made", "")) == "rock").size()

func check_on_bare_ground(kind: String) -> void:
	var way: WayObject = hang(kind, "land", "rocks")
	var all: int = WayFixture.pieces(way, WayObject.COVER_NODE).size()
	check_eq(way.shown, WayObject.COVER, "%s on bare ground: covered before the way is found" % kind)
	check(all > 0 and rocks(way) == all, "%s on bare ground: only rocks stand before it is found (%d of %d pieces)" % [kind, rocks(way), all])
	check(way.get_node_or_null(WayObject.COVER_NODE + "/Collider") != null, "%s on bare ground: the unfound side is closed" % kind)
	policy.learn("1", "east")
	way.refresh()
	check(way.shown == WayObject.LEAF and way.hung_kind() == kind and rocks(way) == 0,
			"%s on bare ground: found, its own door is drawn (%s, %s)" % [kind, way.shown, way.hung_kind()])
	drop(way)

func check_without_a_word() -> void:
	var way: WayObject = hang("kit", "kit", "")
	check_eq(rocks(way), 0, "a leaf cover with no word gets no rocks")
	drop(way)
