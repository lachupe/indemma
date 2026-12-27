# tier: fast
extends "res://tests/test_support.gd"

const ShellDraw = preload("res://src/runtime/world/cave_shell_draw.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

const CAVE: String = "inst:cave"
const ROCK: String = "6b5a48"
const WAY_DOWN: Dictionary = {"way": "stairs", "at": [2.4, 4.2], "facing": 270.0, "size": [1.8, 3.4], "reach": 4.0}

var failed: bool = false

func run() -> void:
	var map: MapCatalogue = cave_map()
	var shells := TileStore.new()
	for id: String in ["s1", "s0"]:
		shells.owned[id] = true
		shells.rock_of[id] = ROCK
	map.set_meta(&"cave_shells", shells)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	check(policy.way_unknown(map, "s1", "down"), "the way down from s1 is hidden and not found")
	var view := MapRoomView.new()
	root.add_child(view)
	view.begin_build(map, overlay(), "s1")
	check(view.anchors.has("exit:down") and WayShape.has_down_opening(view.anchors["exit:down"]),
		"the room holds its hidden way down from the start of its build: %s" % [view.anchors.keys()])
	var views: Dictionary = {"s1": view}
	var building: int = holes_over(shells, views, map)
	check(building == 0, "while the room is being built no hole is cut at a way not found (%d)" % building)
	while view.build_next_piece():
		pass
	check(view.room_build == null, "the room's build is over")
	var built: int = holes_over(shells, views, map)
	check(built == 0, "after the build no hole is cut at a way not found (%d)" % built)

	var draw: CaveShellDraw = ShellDraw.new()
	root.add_child(draw)
	draw.file = shells
	draw.ground_of(ROCK)
	cut(draw, views, map)
	check(holes_of(draw) == 0, "the draw that lives on cuts none either (%d)" % holes_of(draw))
	var other := MapRoomView.new()
	root.add_child(other)
	other.build_map_room(map, overlay(), "s0")
	views["s0"] = other
	cut(draw, views, map)
	check(holes_of(draw) == 0, "nor when a neighbour joins and the holes are gathered again (%d)" % holes_of(draw))
	policy.learn("s1", "down")
	check(not policy.way_unknown(map, "s1", "down"), "the way is found")
	cut(draw, views, map)
	check(holes_of(draw) == 1, "once found, the same rooms get the way's hole without being built again (%d)" % holes_of(draw))
	var blank: int = holes_over(shells, views, null)
	check(blank == 0, "with no map to ask, nothing is taken as known (%d)" % blank)
	draw.queue_free()
	view.queue_free()
	other.queue_free()
	end_test(1 if failed else 0)

func overlay() -> MapOverlay:
	var made := MapOverlay.new()
	made.looks = func(_id: String) -> Variant: return {}
	return made

func cut(draw: CaveShellDraw, views: Dictionary, map: MapCatalogue) -> void:
	draw.cut_holes(views, Vector3.ZERO, map, 0)

func holes_of(draw: CaveShellDraw) -> int:
	var count: Variant = (draw.ground_of(ROCK) as ShaderMaterial).get_shader_parameter("floor_hole_count")
	return 0 if count == null else int(count)

func holes_over(shells: TileStore, views: Dictionary, map: MapCatalogue) -> int:
	var draw: CaveShellDraw = ShellDraw.new()
	root.add_child(draw)
	draw.file = shells
	draw.ground_of(ROCK)
	cut(draw, views, map)
	var count: int = holes_of(draw)
	draw.queue_free()
	return count

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var hidden: bool = str(exits[direction]).begins_with("*")
		built[direction] = {"flags": ["DOOR", "EXIT"] if hidden else ["EXIT"], "outgoing": [str(exits[direction]).trim_prefix("*")],
			"door_name": "", "door_flags": ["HIDDEN"] if hidden else [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["TUNNEL"], "description": [""]}, "exits": built})

func cave_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "s1", Vector3i(0, 0, 1), {"down": "*s0"})
	add_room(map, "s0", Vector3i(0, 0, 0), {"up": "s1"})
	var positions: Dictionary = {}
	for id: String in ["s1", "s0"]:
		positions[id] = {"local": {"space": CAVE, "at": [0, 0, 1 if id == "s1" else 0], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({CAVE: {"rooms": ["s1", "s0"], "front": "1 east", "origin": "hand",
		"display": "instance", "name": "cave"}}), null, positions)
	map.set_meta(WayRecords.LAID_MAP, true)
	map.set_meta(FrontStairsRead.HELD, {"s1": {"down": WayRecords.encode("down", WAY_DOWN).merged({"room_name": "Room s1"})}})
	var records := WayRecords.new()
	records.side_rows = {"row": {"faces": {"a": {"room": "s1", "dir": "down", "secret": true}}}}
	map.set_meta(WayRecords.HELD, records)
	BakedFixture.room_rows(map, {"s1": {"cave": true, "exits": {"down": {"visible": true, "target": "s0"}}},
		"s0": {"cave": true, "exits": {"up": {"visible": true, "target": "s1"}}}})
	map.layout.take_grounds({"s1": {"f": 0.0}, "s0": {"f": -4.0}})
	BakedFixture.edge_rows(map, {"exit_doors": {"s1:down": {"secret": true, "seamless": false, "delayed": false, "label": ""}}})
	records.found = true
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = true
	for id: String in ["s1", "s0"]:
		policy.visited[id] = true
	return map
