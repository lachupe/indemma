# tier: fast
extends "res://tests/test_support.gd"

# The edge records' contract (EdgeWay, EdgeWays, FEAT.142 package 1; CONCEPT.md §4.6 of the exits study), on a small map made
# here, rules and not rooms:
#   T2  both rooms of an edge get the same record, and the record does not depend on which room asked first;
#   T5  the door's look is asked once per edge (EdgeWays.door_looks), however often either room asks;
#   T1  (read-only) a words' doorway on an edge neither face closes, with no Portal, is flagged loose_arch, and one in a
#       closed side is not;
#   and: a one-way exit says so, a way up is "vertical" with its door, a hidden door is secret, the records start over when
#   what the player knows changes, a new layout is a new owner, and the room dossier shows each edge.
# Package 2 (door look once, FEAT.141): T5 over the builders -- every room of the map built, twice, asks door_look() once per
# edge with a door at a side (the owner's door_looks; no other caller can ask, see the scan), and no source of src/ but EdgeWays asks it; both faces of an
# edge hang the same leaf; where the faces name the door differently the name that says what it is made of gives the look
# (D1: "rocks" over "secret").
#
#   ./run.sh --headless --script tests/edge_ways_smoke.gd

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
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
	# 1 <-> 2: a door both ways, indoors (a hall and its side room).
	add_room(map, "1", [0, 0, 0], "INDOORS", "A hall. A door leads east.", {"east": exit_to("2", "door"), "north": exit_to("3"),
		"up": exit_to("5", "hatch"), "south": exit_to("4", "", ["HIDDEN"])})
	add_room(map, "2", [1, 0, 0], "INDOORS", "A side room.", {"west": exit_to("1", "door")})
	# 1 -> 3: one way (3 has no way back).
	add_room(map, "3", [0, 1, 0], "INDOORS", "A closet.", {})
	# 1 <-> 4: a hidden door both ways.
	add_room(map, "4", [0, -1, 0], "INDOORS", "A secret cell.", {"north": exit_to("1", "", ["HIDDEN"])})
	# 1 <-> 5: a hatch up.
	add_room(map, "5", [0, 0, 1], "INDOORS", "An attic.", {"down": exit_to("1", "hatch")})
	# 10 <-> 11: an archway the words stand east, in open fields.
	add_room(map, "10", [10, 0, 0], "FIELD", "A wide meadow. An archway to the east leads into the next field.", {"east": exit_to("11")})
	add_room(map, "11", [11, 0, 0], "FIELD", "Another meadow.", {"west": exit_to("10")})
	# 20 <-> 21: an archway to the south indoors (props_smoke's antechamber).
	add_room(map, "20", [20, 1, 0], "INDOORS",
		"Cracked tapestries hang from the walls. An archway to the south reveals a view of an avenue.", {"south": exit_to("21")})
	add_room(map, "21", [20, 0, 0], "INDOORS", "An avenue.", {"north": exit_to("20")})
	# 30 <-> 31: a hidden door between two fields, "secret" from 30 and "rocks" from 31 (D1: the look by the exit's nature).
	add_room(map, "30", [30, 0, 0], "FIELD", "A field of tall grass.", {"east": exit_to("31", "secret", ["HIDDEN"])})
	add_room(map, "31", [31, 0, 0], "FIELD", "A stony field.", {"west": exit_to("30", "rocks", ["HIDDEN"])})
	var overlay := MapOverlay.new()
	PropsLayerFixture.lay(overlay, map)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	return [map, overlay]

## FEAT.158: one pair of rooms a kind, each A's way east into B (down for the chute), on a map of their own: rules, not rooms.
## [kind, A's terrain, A's name, A's words, flags, B's terrain, B's name, B's words, B's way back west, B's load flags]
const KIND_PAIRS: Array[Array] = [
	["drop-or-ledge", "FIELD", "A Field", "Grass.", ["FALL"], "FIELD", "Below", "Grass.", "", []],
	["slide-or-slope", "HILLS", "A Hillside", "A slippery slope of loose scree runs east.", [], "HILLS", "Foot", "Stones.", "", []],
	["climb-one-side", "MOUNTAINS", "A Ledge", "Rock.", ["CLIMB"], "HILLS", "Below the Ledge", "Rock.", "", []],
	["water-current", "WATER", "A River", "The current sweeps everything east, downstream.", [], "WATER", "Lower River", "Water.", "", []],
	["trapdoor-or-chute", "INDOORS", "A Cellar", "A dark chute opens in the floor and leads down.", [], "INDOORS", "A Pit", "Straw.", "", []],
	["maze", "FOREST", "Lost in the Maze", "Trees.", [], "FOREST", "Trees", "Trees.", "", []],
	["random-or-special", "FIELD", "A Field", "Grass.", ["RANDOM"], "FIELD", "Another Field", "Grass.", "", []],
	["reverse-unmapped", "FIELD", "A Field", "Grass.", [], "FIELD", "Another Field", "Grass.", "nowhere", []],
	["bent-way", "FIELD", "A Field", "Grass.", [], "FIELD", "Another Field", "Grass.", "elsewhere", []],
	["guarded-or-door", "INDOORS", "A Hall", "A hall.", ["DOOR"], "INDOORS", "A Room", "A room.", "", []],
	["growth-closes-behind", "FIELD", "Edge of a Wood", "Grass.", [], "FOREST", "A Dense Thicket", "Thick undergrowth closes behind you.", "", []],
	["portal-or-magic", "INDOORS", "A Chamber", "A shimmering portal stands to the east.", [], "INDOORS", "Elsewhere", "Stone.", "", []],
	["silent", "FIELD", "A Field", "Grass.", [], "FIELD", "Another Field", "Grass.", "", []],
	["into-deathtrap", "FIELD", "A Field", "Grass.", [], "FIELD", "Certain Death", "Death.", "", ["DEATHTRAP"]],
	["", "FIELD", "A Field", "Grass.", [], "FIELD", "Another Field", "Grass.", "back", []],
]

func check_kinds() -> void:
	var map := MapCatalogue.new()
	var exit := func(target: String, flags: Array) -> Dictionary:
		var all: Array = ["EXIT"]
		all.append_array(flags)
		return {"flags": all, "outgoing": [target], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": "900", "server_id": "", "name": "Elsewhere", "attributes": {}, "map_position_enu": [40, 40, 0],
		"fields": {"terrain": ["FIELD"], "description": ["Far off."]}, "exits": {}})
	for row: int in range(KIND_PAIRS.size()):
		var pair: Array = KIND_PAIRS[row]
		var a: String = str(100 + row * 2)
		var b: String = str(101 + row * 2)
		var chute: bool = pair[0] == "trapdoor-or-chute"
		var way: String = "down" if chute else "east"
		var back_exits: Dictionary = {}
		match str(pair[8]):
			"nowhere":
				back_exits["west"] = exit.call("no-such-room", [])
			"elsewhere":
				back_exits["west"] = exit.call("900", [])
			"back":
				back_exits["west"] = exit.call(a, [])
		map.index_room({"room_id": a, "server_id": "", "name": pair[2], "attributes": {}, "map_position_enu": [0, row * 3, 0],
			"fields": {"terrain": [pair[1]], "description": [pair[3]]}, "exits": {way: exit.call(b, pair[4])}})
		map.index_room({"room_id": b, "server_id": "", "name": pair[6], "attributes": {},
			"map_position_enu": [0, row * 3, -1] if chute else [1, row * 3, 0],
			"fields": {"terrain": [pair[5]], "description": [pair[7]], "loadflag": pair[9]}, "exits": back_exits})
	var said: PackedStringArray = []
	var wanted: PackedStringArray = []
	for row: int in range(KIND_PAIRS.size()):
		var pair: Array = KIND_PAIRS[row]
		var way: String = "down" if pair[0] == "trapdoor-or-chute" else "east"
		said.append(str(OneWayKind.of(map, str(100 + row * 2), way, str(101 + row * 2)).get("kind", "?")))
		wanted.append(str(pair[0]))
	check_eq(", ".join(said), ", ".join(wanted), "FEAT.158: the kind per exit, one pair a kind")
	for kind: String in wanted:
		check(kind.is_empty() or kind in OneWayKind.KINDS, "%s is one of OneWayKind.KINDS" % kind)
	check(not OneWayKind.marked("maze") and not OneWayKind.marked("random-or-special") and OneWayKind.marked("silent")
		and OneWayKind.marked("growth-closes-behind"), "mazes and random ways stay unmarked (Q5), every other kind is marked")
	var slide: Dictionary = OneWayKind.of(map, "102", "east", "103")
	check(str(slide["cue"]).contains("scree") and (slide["words_from"] as Dictionary).has("slide") and int(slide["way_back"]) == -1,
		"the slide keeps its cue, its words and no way back: %s" % slide)
	# On the edge's record: the kind, the face it leaves from, the cue; "" on a way both ways.
	var overlay := MapOverlay.new()
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	LayoutLand.apply_elevation(map.layout, SpaceElevation.solve(map, overlay))
	var owner: EdgeWays = EdgeWays.owner_for(map, overlay)
	var edge: EdgeWay = owner.record("103", "west")
	check(edge != null and edge.one_way and edge.one_way_kind == "slide-or-slope" and edge.high_face == "a" and edge.a == "102"
		and edge.cue.contains("scree") and (edge.evidence["one_way"] as Dictionary)["reason"] != "",
		"EdgeWay keeps the kind, asked from either face: %s" % (edge.to_dict() if edge != null else {}))
	var both: EdgeWay = owner.record("128", "east")
	check(both != null and not both.one_way and both.one_way_kind.is_empty() and both.high_face.is_empty(), "a way both ways has no kind")

func run() -> void:
	check_kinds()
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	var owner: EdgeWays = EdgeWays.owner_for(map, overlay)
	check(owner != null and EdgeWays.owner_for(map, overlay) == owner, "one owner per layout")

	# T2: the same record from both rooms, and the same whichever asks first.
	var from_1: EdgeWay = owner.record("1", "east")
	var from_2: EdgeWay = owner.record("2", "west")
	check(from_1 != null and from_1 == from_2, "T2: both rooms of the edge get the same record")
	check(from_1.a == "1" and from_1.b == "2" and from_1.dir_a == "east" and from_1.dir_b == "west" and from_1.key == "1:east|2:west",
		"the faces are sorted: a is the lower room: %s" % from_1.key)
	var again: Array = make_map()
	var other: EdgeWays = EdgeWays.owner_for(again[0], again[1])
	var first_2: EdgeWay = other.record("2", "west")
	check_eq(JSON.stringify(first_2.to_dict()), JSON.stringify(from_1.to_dict()), "T2: asked first from the other room, the record is equal")
	for direction: String in ["north", "south", "up", "east"]:
		check_eq(JSON.stringify(other.record("1", direction).to_dict()), JSON.stringify(owner.record("1", direction).to_dict()),
			"T2: two owners of the same map agree on 1 %s" % direction)

	# T5: the door's look is asked once per edge.
	var looks_before: int = owner.door_looks
	for i: int in range(3):
		owner.record("1", "east")
		owner.record("2", "west")
		owner.of_room("1")
		owner.of_room("2")
	var door_edges: int = 0
	for edge: EdgeWay in owner.all():
		if not edge.door.is_empty() and edge.passage != "vertical":
			door_edges += 1
	check_eq(owner.door_looks, door_edges, "T5: door_look() asked once per edge with a door, however often asked (before %d)" % looks_before)
	check(not from_1.door.is_empty() and str(from_1.door["called"]) == "door" and (from_1.door["names"] as Array) == ["door", "door"],
		"the door's names from both faces: %s" % from_1.door)

	# One way, secret, vertical.
	var closet: EdgeWay = owner.record("1", "north")
	check(closet != null and closet.one_way and closet.exit_a and not closet.exit_b, "a way with no way back is one way: %s" % closet.to_dict())
	var cell: EdgeWay = owner.record("4", "north")
	check(cell == owner.record("1", "south") and bool(cell.discovery["secret"]) and bool(cell.door.get("secret", false)),
		"a hidden door is secret, on one record: %s" % cell.discovery)
	var hatch: EdgeWay = owner.record("1", "up")
	check(hatch == owner.record("5", "down") and hatch.passage == "vertical" and hatch.way_kind == "door" and hatch.closure_a.is_empty(),
		"a hatch up is a vertical way with its door and no closure: %s" % hatch.to_dict())
	check(from_1.passage == "level" and from_1.class_pair == "indoors>indoors/level", "a level door indoors: %s" % from_1.class_pair)
	check(owner.record("3", "south") == closet, "the far face of a one-way edge is the same edge, once asked from the near one")
	var fresh: Array = make_map()
	check_eq(JSON.stringify(EdgeWays.owner_for(fresh[0], fresh[1]).record("3", "south").to_dict()), JSON.stringify(closet.to_dict()),
		"T2: the far face of a one-way edge asked first gets the same record")
	check(owner.record("2", "north") == null, "no record where no way leads")

	# T1 read-only: loose_arch is "neither face closed, no Portal", wherever a doorway is read.
	var doorways: int = 0
	for edge: EdgeWay in owner.all():
		if edge.doorway_prop.is_empty():
			continue
		doorways += 1
		var loose: bool = not EdgeWay.closed(edge.closure_a) and not EdgeWay.closed(edge.closure_b) and edge.passage != "into-space"
		check_eq(bool(edge.doorway_prop["loose_arch"]), loose, "T1: loose_arch follows the closures of %s: %s %s" % [edge.key,
			edge.closure_a, edge.closure_b])
	var antechamber: EdgeWay = owner.record("20", "south")
	check(not antechamber.doorway_prop.is_empty() and str(antechamber.doorway_prop["kind"]) == "archway"
		and str(antechamber.doorway_prop["room"]) == "20", "the words' archway is on the edge it names: %s" % antechamber.doorway_prop)
	check(doorways >= 1, "a doorway was read (%d)" % doorways)
	check(not str(antechamber.evidence.get("doorway_prop", "")).is_empty() and not str(antechamber.evidence.get("way_kind", "")).is_empty(),
		"each field keeps what said it: %s" % antechamber.evidence)

	# What the player knows changes: the records start over (a secret not found is not in exits_of()).
	map.discovery.enabled = true
	var after: EdgeWay = owner.record("1", "east")
	check(after != from_1, "a change of Discovery's mode drops the records")
	map.discovery.enabled = false

	# A new layout is a new owner.
	var old_layout: MapLayout = map.layout
	map.layout = MapLayout.new(map)
	check(EdgeWays.owner_for(map, overlay) != owner, "a new layout has its own owner")
	map.layout = old_layout

	# D1: the faces name the door "secret" and "rocks"; the look is read from the name that says what it is made of.
	var stony: Dictionary = EdgeWays.owner_for(map, overlay).door("30", "east")
	check(str(stony.get("called", "")) == "secret" and str(stony.get("named", "")) == "rocks" and str(stony.get("look", "")) == "rock"
		and EdgeWays.owner_for(map, overlay).door("31", "west") == stony, "D1: one door for both faces, its look by \"rocks\" over \"secret\": %s" % stony)
	check(stony.is_read_only(), "the door handed to both faces cannot be changed by either")

	# The dossier shows each edge.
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
	await builders_once()
	sources_scan()
	end_test(1 if failed else 0)

## T5 over the builders: every room of a fresh map built as the window builds it, then again; door_look() is asked once
## per edge with a door at a side, and both faces' builders hang the same leaf (RoomDoors.made_of()).
func builders_once() -> void:
	var made: Array = make_map()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	var door_edges: Dictionary[String, bool] = {}
	var owner: EdgeWays = EdgeWays.owner_for(map, overlay)
	var leaves: Dictionary[String, Array] = {}
	for round: int in range(2):
		for id: Variant in map.rooms:
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, overlay, str(id))
			# made_of() reads the edge's door only while the room is built: ask it as build_doorway() does, from the view's own sides.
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

## T5 in the sources: no script of src/ asks MapPresentation.door_look() but EdgeWays (and its own definition).
func sources_scan() -> void:
	var askers: PackedStringArray = []
	for path: String in scripts_under("res://src"):
		if not path.ends_with("/edge_ways.gd"):
			askers.append_array(asks_door_look(path))
	check(askers.is_empty(), "T5: only EdgeWays asks MapPresentation.door_look() in src/: %s" % [askers])
	check(asks_door_look("res://bake/edges/edge_ways.gd").size() >= 2, "the scan finds EdgeWays' own asks")
	# FEAT.144 T1a: no leaf is hung by a name read afresh: door_family() is called by MapPresentation, EdgeWays and DoorLook (the bake's
	# door look, FEAT.217) alone (ratchet 0).
	var families: PackedStringArray = []
	for path: String in scripts_under("res://src"):
		if not path.ends_with("/edge_ways.gd") and not path.ends_with("/map_presentation.gd") and not path.ends_with("/door_look.gd"):
			families.append_array(asks_door_look(path, "door_family("))
	check(families.is_empty(), "FEAT.144 T1a: only EdgeWays, MapPresentation and the bake's DoorLook call door_family() in src/: %s" % [families])
	check(asks_door_look("res://bake/edges/edge_ways.gd", "door_family(").size() >= 2, "the scan finds EdgeWays' own door_family() calls")

## The lines of a script that call `call` (door_look()), its strings and comments left out.
func asks_door_look(path: String, call: String = "door_look(") -> PackedStringArray:
	var found: PackedStringArray = []
	var strings := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	for i: int in range(lines.size()):
		var code: String = strings.sub(lines[i], "\"\"", true).split("#")[0]
		if code.contains(call) and not code.contains("func " + call):
			found.append("%s:%d" % [path, i + 1])
	return found

func scripts_under(dir: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for name: String in DirAccess.get_files_at(dir):
		if name.ends_with(".gd"):
			found.append(dir.path_join(name))
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(scripts_under(dir.path_join(sub)))
	return found
