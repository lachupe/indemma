# tier: fast
extends "res://tests/test_support.gd"

const OPEN_EDGE: String = "road:west|yard:east"
const HIDDEN_EDGE: String = "hut:east|yard:west"
const HOME_TILE := Vector4i(0, 0, 0, 0)

class FixtureSides extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [OPEN_EDGE, HIDDEN_EDGE]
		edge_index = {OPEN_EDGE: 0, HIDDEN_EDGE: 1}
		closed = PackedByteArray([1, 1])
		_walls = PackedInt32Array([-1, -1])
		room_a = PackedStringArray(["road", "hut"])
		room_b = PackedStringArray(["yard", "yard"])
		_lit.resize(2)
		for room: String in ["road", "yard", "hut"]:
			add_room_tile(room, HOME_TILE)

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		for key: String in edges:
			if "%s:%s" % [id, Grid.SIDES[side]] in key.split("|"):
				return key
		return ""

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func make_room(id: String, terrain: String, cell: Array, exits: Dictionary) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": cell,
		"fields": {"terrain": [terrain]}, "exits": exits}

func run() -> void:
	upper_storey_socket_and_visibility()
	connected_upper_room_keeps_walls_for_neighbour()
	zero_and_positive_fences()
	hidden_way_concealed_until_learned()
	print("ingrove_walls_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func upper_storey_socket_and_visibility() -> void:
	var map := MapCatalogue.new()
	map.index_room(make_room("street", "CITY", [-1, 0, 0], {"east": {"flags": ["EXIT"], "outgoing": ["ground"], "door_name": "", "door_flags": []}}))
	map.index_room(make_room("ground", "INDOORS", [0, 0, 0], {
		"west": {"flags": ["EXIT"], "outgoing": ["street"], "door_name": "", "door_flags": []},
		"up": {"flags": ["EXIT"], "outgoing": ["upper"], "door_name": "", "door_flags": []},
	}))
	map.index_room(make_room("upper", "INDOORS", [0, 0, 1], {
		"down": {"flags": ["EXIT"], "outgoing": ["ground"], "door_name": "", "door_flags": []},
	}))
	BakedFixture.room_rows(map, {"street": {"sky": BakedRooms.OPEN}, "ground": {"sky": BakedRooms.ROOFED}, "upper": {"sky": BakedRooms.ROOFED}})
	map.layout.take_grounds({"street": {"f": 0.0}, "ground": {"f": 0.0}, "upper": {"f": 0.0}})
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	map.layout.buildings = MapBuildings.records(map, overlay)

	var s1_plan := {"rooms": ["ground"], "offsets": [[0.0, 0.0]], "size": [1.0, 1.0], "wall_top": 4.6,
		"finish": {"lining": "plank", "material": "plank", "colour": "54402f", "framing": []},
		"placements": [{"key": "roof/lid", "part": "lid"}]}
	var s2_plan := s1_plan.merged({"placements": [
		{"key": "s1/north/0-4/wall", "part": "vale_log"},
		{"key": "roof/lid", "part": "lid"},
	]}, true)
	check(not BuildingIndex.has_upper_storey(s1_plan), "one-storey plan has no s1 placements")
	check(BuildingIndex.has_upper_storey(s2_plan), "two-storey plan detects s1 placements")

	BuildingIndex.new().configure(map, {"ground": s2_plan})
	var sockets := BuildingIndex.resolved(map, "sockets")
	var finishes := BuildingIndex.resolved(map, "finishes")
	check(sockets.has("ground"), "ground storey gets a wall socket")
	check(sockets.has("upper"), "upper storey over two-storey plot gets a wall socket")
	var upper_socket: Vector2 = sockets["upper"]
	check(is_equal_approx(upper_socket.x, Grid.LEVEL_HEIGHT), "upper socket sits at storey 1 floor")
	check(is_equal_approx(upper_socket.y, 4.6), "upper socket matches wall_top")
	check(TypedRead.flag(TypedRead.dict(finishes, "upper"), "upper"), "upper finish is flagged upper")
	check_eq(TypedRead.text(TypedRead.dict(finishes, "upper"), "lining"), "plank", "upper finish inherits plank lining")
	check(not TypedRead.flag(TypedRead.dict(finishes, "ground"), "upper"), "ground finish is not flagged upper")

	check_eq(SideKitDraw.upper_inside(PackedStringArray(["upper"]), finishes), PackedStringArray(["upper"]), "upper-only edge is inside-only")
	check(SideKitDraw.upper_inside(PackedStringArray(["ground"]), finishes).is_empty(), "ground edge is not upper inside-only")
	check(SideKitDraw.upper_inside(PackedStringArray(["upper", "street"]), finishes).is_empty(), "mixed upper/street edge is not upper inside-only")

	var holder := Node3D.new()
	holder.set_meta(InsideOnly.META, PackedStringArray(["upper"]))
	check(SideKitDraw.inside_shows(holder, "upper"), "upper walls show when standing inside upper room")
	check(not SideKitDraw.inside_shows(holder, "street"), "upper walls hide when standing outside on street")
	holder.free()

func connected_upper_room_keeps_walls_for_neighbour() -> void:
	var map := MapCatalogue.new()
	map.index_room(make_room("lane", "CITY", [-1, 0, 0], {"east": {"flags": ["EXIT"], "outgoing": ["base"], "door_name": "", "door_flags": []}}))
	map.index_room(make_room("base", "INDOORS", [0, 0, 0], {
		"west": {"flags": ["EXIT"], "outgoing": ["lane"], "door_name": "", "door_flags": []},
		"up": {"flags": ["EXIT"], "outgoing": ["upper_a"], "door_name": "", "door_flags": []},
	}))
	map.index_room(make_room("upper_a", "INDOORS", [0, 0, 1], {
		"down": {"flags": ["EXIT"], "outgoing": ["base"], "door_name": "", "door_flags": []},
		"south": {"flags": ["EXIT"], "outgoing": ["upper_b"], "door_name": "", "door_flags": []},
	}))
	map.index_room(make_room("upper_b", "INDOORS", [0, -1, 1], {
		"north": {"flags": ["EXIT"], "outgoing": ["upper_a"], "door_name": "", "door_flags": []},
	}))
	BakedFixture.room_rows(map, {"lane": {"sky": BakedRooms.OPEN}, "base": {"sky": BakedRooms.ROOFED},
		"upper_a": {"sky": BakedRooms.ROOFED}, "upper_b": {"sky": BakedRooms.ROOFED}})
	map.layout.take_grounds({"lane": {"f": 0.0}, "base": {"f": 0.0}, "upper_a": {"f": 0.0}, "upper_b": {"f": 0.0}})
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	map.layout.buildings = MapBuildings.records(map, overlay)

	var s2_plan := {"rooms": ["base"], "offsets": [[0.0, 0.0]], "size": [1.0, 1.0], "wall_top": 4.6,
		"finish": {"lining": "plank", "material": "plank", "colour": "54402f", "framing": []},
		"placements": [{"key": "s1/north/0-4/wall", "part": "vale_log"}, {"key": "roof/lid", "part": "lid"}]}
	check(not BuildingIndex.upper_unconnected(map, "upper_a"), "upper room with horizontal exit is not unconnected")
	BuildingIndex.new().configure(map, {"base": s2_plan})
	var sockets := BuildingIndex.resolved(map, "sockets")
	var finishes := BuildingIndex.resolved(map, "finishes")
	check(sockets.has("base"), "ground base room keeps its socket")
	check(not sockets.has("upper_a"), "connected upper room is not adopted as inside-only")
	check(not finishes.has("upper_a"), "connected upper room keeps neighbour-visible walls")
	check(SideKitDraw.upper_inside(PackedStringArray(["upper_a"]), finishes).is_empty(), "neighbour upper_b still sees upper_a walls")

func zero_and_positive_fences() -> void:
	var map := MapCatalogue.new()
	map.index_room(make_room("road", "CITY", [0, 0, 0], {}))
	map.index_room(make_room("yard", "CITY", [-1, 0, 0], {}))
	BakedFixture.room_rows(map, {"road": {"sky": BakedRooms.OPEN}, "yard": {"sky": BakedRooms.OPEN}})
	map.layout.take_grounds({"road": {"f": 0.0}, "yard": {"f": 0.0}})
	var pieces := FixtureSides.new()
	var edges := BakedEdges.new()
	edges.bake_pieces = pieces
	map.set_meta(BakedEdges.HELD, edges)

	check_eq(StreetDressing.fence_side(map, OPEN_EDGE, "road"), 0, "open boundary resolves west side on road")
	var zero_holder := Node3D.new()
	check(SideKitDraw.stand_fence(zero_holder, pieces, OPEN_EDGE, HOME_TILE, map, 0.0), "zero-height fence consumes edge")
	check_eq(zero_holder.get_child_count(), 0, "zero-height fence draws no wall or fence geometry")
	zero_holder.free()

	var tall_holder := Node3D.new()
	check(SideKitDraw.stand_fence(tall_holder, pieces, OPEN_EDGE, HOME_TILE, map, 2.0), "positive-height fence consumes edge")
	check(tall_holder.get_child_count() > 0, "positive-height fence builds fence geometry")
	tall_holder.free()
	check(not StreetDressing.fenced(map, "road", 0, {OPEN_EDGE: {"height": 0.0}}), "open boundary leaves the street unfenced")
	check(StreetDressing.fenced(map, "road", 0, {OPEN_EDGE: {"height": 2.0}}), "raised fence closes the street side")

func hidden_way_concealed_until_learned() -> void:
	var map := MapCatalogue.new()
	map.index_room(make_room("hut", "INDOORS", [-2, 0, 0], {
		"east": {"flags": ["EXIT", "DOOR"], "outgoing": ["yard"], "door_name": "", "door_flags": ["HIDDEN"]},
	}))
	map.index_room(make_room("yard", "CITY", [-1, 0, 0], {
		"west": {"flags": ["EXIT", "DOOR"], "outgoing": ["hut"], "door_name": "", "door_flags": ["HIDDEN"]},
	}))
	BakedFixture.room_rows(map, {"hut": {"sky": BakedRooms.ROOFED}, "yard": {"sky": BakedRooms.OPEN}})
	map.layout.take_grounds({"hut": {"f": 0.0}, "yard": {"f": 0.0}})
	var row := {
		"key": HIDDEN_EDGE,
		"kind": "door",
		"states": ["open", "closed"],
		"drawer": WayObject.DRAWER,
		"frame": {"kind": WayObject.FREE_FRAME, "size": [1.4, 2.4]},
		"leaf": {"kind": "plank", "material": "timber", "file": "", "hinge": "a", "pivot": "left", "size": [1.4, 2.4]},
		"faces": {
			"a": {"room": "hut", "far": "yard", "frame": "", "dir": "east", "exit": true, "wall": "kit", "secret": true,
				"covered": false, "cover": null,
				"window": {"at": [8.0, 0.0], "width": 1.4, "height": 2.4, "depth": 0.6}},
			"b": {"room": "yard", "far": "hut", "frame": "", "dir": "west", "exit": true, "wall": "kit", "secret": true,
				"covered": true, "cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.5, 0.5]},
				"window": {"at": [-8.0, 0.0], "width": 1.4, "height": 2.4, "depth": 0.6}},
		},
	}
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {HIDDEN_EDGE: row}
	map.set_meta(&"way_records", file)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	check(WayRecords.side_concealed(map, "yard", "west"), "hidden bear-trap exit stays concealed before discovery")
	policy.learn("yard", "west")
	check(not WayRecords.side_concealed(map, "yard", "west"), "hidden bear-trap exit opens once learned")
