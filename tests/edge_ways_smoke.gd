# tier: fast
extends "res://tests/test_support.gd"


const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")
const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func exit_to(target: String, door: String = "", door_flags: Array = []) -> Dictionary:
	var flags: Array = ["EXIT"]
	if not door.is_empty() or not door_flags.is_empty():
		flags.append("DOOR")
	return {"flags": flags, "outgoing": [target], "door_name": door, "door_flags": door_flags, "fields": {}}

func add_room(map: MapCatalogue, id: String, cell: Array, terrain: String, description: String, exits: Dictionary) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": cell, "fields": {"terrain": [terrain], "description": [description]}, "exits": exits})

func make_map() -> Array:
	var map := MapCatalogue.new()
	add_room(map, "1", [0, 0, 0], "INDOORS", "A hall. A door leads east.", {"east": exit_to("2", "door"), "north": exit_to("3"),
		"up": exit_to("5", "hatch"), "south": exit_to("4", "", ["HIDDEN"])})
	add_room(map, "2", [1, 0, 0], "INDOORS", "A side room.", {"west": exit_to("1", "door")})
	add_room(map, "3", [0, 1, 0], "INDOORS", "A closet.", {})
	add_room(map, "4", [0, -1, 0], "INDOORS", "A secret cell.", {"north": exit_to("1", "", ["HIDDEN"])})
	add_room(map, "5", [0, 0, 1], "INDOORS", "An attic.", {"down": exit_to("1", "hatch")})
	add_room(map, "10", [10, 0, 0], "FIELD", "A wide meadow. An archway to the east leads into the next field.", {"east": exit_to("11")})
	add_room(map, "11", [11, 0, 0], "FIELD", "Another meadow.", {"west": exit_to("10")})
	add_room(map, "20", [20, 1, 0], "INDOORS",
		"Cracked tapestries hang from the walls. An archway to the south reveals a view of an avenue.", {"south": exit_to("21")})
	add_room(map, "21", [20, 0, 0], "INDOORS", "An avenue.", {"north": exit_to("20")})
	add_room(map, "30", [30, 0, 0], "FIELD", "A field of tall grass.", {"east": exit_to("31", "secret", ["HIDDEN"])})
	add_room(map, "31", [31, 0, 0], "FIELD", "A stony field.", {"west": exit_to("30", "rocks", ["HIDDEN"])})
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	PropsLayerFixture.lay(overlay, map)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	return [map, overlay]

func run() -> void:
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	var sources := RoomDossier.Sources.new()
	sources.catalogue = map
	sources.overlay = overlay
	var dossier: Dictionary = RoomDossier.build(sources, "1")
	var rows: Array = []
	for section: Dictionary in dossier.get("sections", []):
		if str(section["title"]) == "Edges":
			rows = section["rows"]
			check(bool(section["developer"]), "Edges is a developer section")
	var labels: Array = rows.map(func(row: Dictionary) -> String: return str(row["label"]))
	check("Edge east" in labels and "Edge up" in labels and "Edge north" in labels, "the dossier has a row per edge: %s" % [labels])
	for row: Dictionary in rows:
		if str(row["label"]) == "Edge east":
			check("door" in str(row["value"]) and "1:east|2:west" in str(row.get("why", "")), "the row says the door and the key: %s" % row)
	var stony: Dictionary = BakedEdges.of(map).door("30", "east")
	check(str(stony.get("called", "")) == "secret" and str(stony.get("named", "")) == "rocks" and str(stony.get("look", "")) == "rock"
		and ["look", "named", "leaf"].all(func(field: String) -> bool: return BakedEdges.of(map).door("31", "west").get(field) == stony.get(field)),
		"D1: one door for both faces, its look by \"rocks\" over \"secret\": %s" % stony)
	await builders_once()
	end_test(1 if failed else 0)

func builders_once() -> void:
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked for the builders")
	var door_edges: Dictionary[String, bool] = {}
	var owner: BakedEdges = BakedEdges.of(map)
	var leaves: Dictionary[String, Array] = {}
	for round: int in range(2):
		for id: Variant in map.room_table.ids():
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, overlay, str(id))
			view.room_build = RoomBuild.new(map, overlay)
			for side: int in range(4):
				var edge: EdgeWay = owner.record(str(id), MapPresentation.SIDES[side])
				if edge == null or edge.door.is_empty():
					continue
				door_edges[edge.key] = true
				if not leaves.has(edge.key):
					leaves[edge.key] = []
				leaves[edge.key].append(str(RoomDoors.door_of(view, side).get("leaf", "")))
			view.room_build = null
			view.free()
	check(door_edges.size() >= 3, "the map has its doors at sides: %s" % [door_edges.keys()])
	for key: String in leaves:
		var hung: Array = leaves[key]
		check(hung.all(func(leaf: Variant) -> bool: return leaf == hung[0]), "both faces of %s hang one leaf: %s" % [key, hung])
	check((leaves.get("30:east|31:west", []) as Array).all(func(leaf: Variant) -> bool: return leaf in ["boulder", "heap"]), "the D1 door hangs its rock (a boulder or a heap, the bake's one answer) on both faces: %s" % [leaves.get("30:east|31:west", [])])
