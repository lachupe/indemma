# tier: fast
extends "res://tests/local_spaces_base.gd"


const SpaceFixture = preload("res://tests/space_fixture.gd")
const PositionCensus = preload("res://tools/entrance_position_census.gd")
const DRAWING: Array[String] = ["res://src/runtime/world/local_space_root.gd", "res://src/runtime/rooms/portal_icon.gd",
	"res://src/runtime/world/model_footing.gd", "res://src/runtime/rooms/entrance_models.gd", "res://src/runtime/rooms/map_room_view.gd",
	"res://src/runtime/rooms/room_ways_builder.gd", "res://tools/found_gd/ground/ground_edges.gd"]
const OLD_READS: String = "\\b(?:record|root\\.record)(?:\\.get\\(\\s*\"(?:anchor|entrance|way|side)\"|\\[\\s*\"(?:anchor|entrance|way|side)\"\\s*\\])" \
	+ "|\\.side_door\\(|\\bside_doors_of\\(|\\bsized_side_doors\\(|\\bconfigure_side_door\\("

func run() -> void:
	check_contract()
	var map := MapCatalogue.new()
	room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2"})
	room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "east": "3", "north": "10"})
	room(map, "3", Vector3i(2, 0, 0), "HILLS", {"west": "2", "north": "11"})
	room(map, "10", Vector3i(40, 40, 0), "TUNNEL", {"south": "2", "east": "11"})
	room(map, "11", Vector3i(41, 40, 0), "TUNNEL", {"west": "10", "south": "3"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"cave:test": {"rooms": ["10", "11"], "front": "2 north", "origin": "hand", "display": "instance"}}))
	var layout: MapLayout = map.layout
	var north: int = MapLayout.HORIZONTAL.find("north")
	var side: Dictionary = layout.side_portal("3", north)
	check(not side.is_empty() and side == layout.portal(&"cave:test", "3 north") and side["look"] == "model",
		"The model at 3 north is the cave's Portal there: %s" % [side])
	check(layout.side_portal("2", north).is_empty(), "The main way's Portal is no side door's: %s" % [layout.side_portal("2", north)])
	var holder := Node3D.new()
	get_root().add_child(holder)
	var main := LocalSpaceRoot.new()
	holder.add_child(main)
	main.configure(map, MapOverlay.new(), &"cave:test", null, Vector3i.ZERO)
	check(main.entry == layout.front_way(&"cave:test") and main.outside_room() == "2" and main.icon != null,
		"The cave's root stands at its main way, from 2: %s" % [main.entry])
	var door := LocalSpaceRoot.new()
	holder.add_child(door)
	door.configure_portal(map, MapOverlay.new(), side, null, Vector3i.ZERO)
	check(door.entry == side and door.outside_room() == "3" and door.space == &"cave:test" and SpaceSchema.front_room(door.record) != "3",
		"The side door's root stands at its Portal, from 3, by the same path, with no record made up that 3 is the anchor: %s" % [door.entry])
	check(door.icon != null and not door.icon.pieces.is_empty() and main.icon != null,
		"A piece is drawn at 3 north, whatever the bake laid: icon %s, look %s" % [door.icon, CaveMouth.look_of(map, door.record, side)])
	var gated := LocalSpaceRoot.new()
	holder.add_child(gated)
	var records := WayRecords.new()
	records.side_rows = {"11:south|3:north": {"key": "11:south|3:north", "leaf": {"kind": "palisade_gate", "hung": {"path": "res://gate.glb", "stands": {"b": {"out": 0.5, "foot": 0.0, "turned": true}}}},
		"faces": {"a": {"room": "11", "dir": "south"}, "b": {"room": "3", "dir": "north"}}}}
	map.set_meta(WayRecords.HELD, records)
	gated.configure_portal(map, MapOverlay.new(), side, null, Vector3i.ZERO)
	check(gated.icon == null, "Where the way hangs its own gate no marker or model stands in its opening")
	var outside := LocalSpaceRoot.new()
	holder.add_child(outside)
	records.side_rows["11:south|3:north"]["leaf"]["hung"]["stands"] = {"a": {"out": 0.5, "foot": 0.0, "turned": false}}
	outside.configure_portal(map, MapOverlay.new(), side, null, Vector3i.ZERO)
	check(outside.icon != null, "Where only the town's face of the way hangs a gate the model outside stands")
	map.remove_meta(WayRecords.HELD)
	var field := MapCatalogue.new()
	room(field, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2"})
	room(field, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "east": "3", "north": "10"})
	room(field, "3", Vector3i(2, 0, 0), "FIELD", {"west": "2", "east": "4", "north": "11"})
	room(field, "4", Vector3i(3, 0, 0), "FIELD", {"west": "3", "east": "5"})
	room(field, "5", Vector3i(4, 0, 0), "FIELD", {"west": "4", "north": "12"})
	room(field, "6", Vector3i(2, 1, 0), "FIELD", {})
	room(field, "10", Vector3i(40, 40, 0), "INDOORS", {"south": "2", "east": "11"})
	room(field, "11", Vector3i(41, 40, 0), "INDOORS", {"west": "10", "south": "3", "east": "12"})
	room(field, "12", Vector3i(42, 40, 0), "INDOORS", {"west": "11", "south": "5"})
	LayoutSpaces.apply_spaces(field.layout, SpaceFixture.section({
		"house:test": {"rooms": ["10", "11", "12"], "front": "2 north", "origin": "hand", "display": "instance"}}))
	for stood: Array in [["5", false], ["3", true]]:
		var way: Dictionary = field.layout.side_portal(str(stood[0]), north)
		check(not way.is_empty() and bool(way["inside"]) == bool(stood[1]), "The model at %s north stands %s: %s" % [stood[0],
			"inside its room" if bool(stood[1]) else "across the side", way])
		if way.is_empty():
			continue
		var made := LocalSpaceRoot.new()
		holder.add_child(made)
		made.configure_portal(field, MapOverlay.new(), way, null, Vector3i.ZERO)
		check(made.icon != null and not made.icon.pieces.is_empty(), "A piece is drawn at %s north" % [stood[0]])
		if made.icon == null or made.icon.pieces.is_empty():
			continue
		check(made.entry == way and made.icon.outside_room() == str(stood[0]) and SpaceSchema.front_room(made.record) != str(stood[0]),
			"and its model goes by %s, the room outside its way, with no record made up that it is the anchor: %s" % [stood[0], SpaceSchema.front_room(made.record)])
		check(made.icon.way_in() == way and EntranceModels.way_of(field, made.record, made.icon.way_in()) == way,
			"its look is read from its own way: %s" % [made.icon.way_in()])
		var at: Dictionary = PositionCensus.against(made.transform * made.icon.transform, ModelFooting.bounds(made.icon), field.layout, str(stood[0]), "north")
		var edge: float = float(at["off"]) + (float(at["size"][1]) if bool(stood[1]) else 0.0)
		check(absf(edge) <= PositionCensus.EDGE and absf(float(at["aside"])) <= PositionCensus.EDGE and float(at["facing_error"]) < 1.0,
			"The %s piece at %s north stands on that room's north side line (%s), at its middle, facing the room: %s" % [made.icon.kind, stood[0],
				"its back, inside the room" if bool(stood[1]) else "its front", at])
	holder.free()
	print("Portal drawing smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_contract() -> void:
	var rule := RegEx.create_from_string(OLD_READS)
	var found: Array[String] = []
	for path: String in DRAWING:
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for index: int in range(lines.size()):
			var code: String = lines[index].get_slice("#", 0)
			if rule.search(code) != null:
				found.append("%s:%d %s" % [path.get_file(), index + 1, lines[index].strip_edges()])
	check(found.is_empty(), "No drawing file reads the anchor's records (DESIGN A7, A8): %s" % [found])

func room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})
