# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	made_up()
	if argument("map").is_empty():
		print("Place fronts: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	real_map()
	end_test(1 if failed else 0)

func argument(name: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return ""

func room(map: MapCatalogue, id: String, cell: Vector3i, name: String, description: String, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "description": [description]}, "exits": built})

func labels(icon: PortalIcon) -> Array[String]:
	var found: Array[String] = []
	for piece: MeshInstance3D in icon.pieces:
		found.append(str(piece.get_meta("label", "")))
	return found

func check_front(edges: BakedEdges, id: String, direction: String, expected: String, message: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	var edge: EdgeWay = edges.record_at(id, side)
	check(edge != null, "The fixture has a baked edge for %s %s" % [id, direction])
	check_eq(PlaceFronts.look_at(edges.catalogue_of(), edge, id, side), expected, message)

func made_up() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	room(map, "1", Vector3i(0, 0, 0), "A Road", "A dusty road.", "ROAD", {"north": "10", "east": "20", "south": "30", "west": "40"})
	room(map, "10", Vector3i(0, 5, 0), "At the Base of a Large Tree", "You stand at the base of a large tree. A hollow in the tree yawns, dark.", "FOREST", {"south": "1"})
	room(map, "20", Vector3i(5, 0, 0), "Beyond the Road", "A green place, quiet and still.", "FOREST", {"west": "1"})
	room(map, "30", Vector3i(0, -5, 0), "A Clearing", "A small hut stands in the clearing.", "FIELD", {"north": "1"})
	room(map, "40", Vector3i(-5, 0, 0), "A Tower Door", "A stone tower stands here.", "FIELD", {"east": "1"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"tree:test": {"rooms": ["10"], "front": "1 north", "origin": "hand", "display": "miniature"},
		"plain:test": {"rooms": ["20"], "front": "1 east", "origin": "hand", "display": "miniature"},
		"hut:test": {"rooms": ["30"], "front": "1 south", "origin": "hand", "display": "miniature"},
		"hand:test": {"rooms": ["40"], "front": "1 west", "origin": "hand", "display": "miniature", "icon": "tower"}}))
	bake_made_up(map, overlay)
	var edges: BakedEdges = BakedEdges.of(map)
	check_front(edges, "1", "north", "hollow", "A place whose words name a hollow in a tree shows the hollow")
	check_front(edges, "1", "east", "", "A place whose words name nothing shows only the way")
	check_front(edges, "1", "south", "hut", "A place whose words name a small hut shows the hut")
	check_front(edges, "1", "west", "", "A place with a hand icon keeps its own front")
	check_front(edges, "10", "south", "", "The back of the way shows no front")
	var holder := Node3D.new()
	root.add_child(holder)
	var every: Array[String] = []
	for look: String in ["hollow", "gap", "hut", "house", "tower", "cave", "gate", "door"]:
		var icon := PortalIcon.new()
		holder.add_child(icon)
		icon.build(PlaceFronts.icon_record({"id": &"x", "name": "X", "display": "miniature"}, look), {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION})
		var made: Array[String] = labels(icon)
		check(not made.is_empty() or look == "", "%s: something is drawn" % look)
		var filled: bool = "Mouth" in made or "DoorLeaf" in made
		check(filled or not ("Frame" in made or "Lintel" in made or "Jamb" in made or ("Post" in made and "Hatch" not in made)),
			"%s: no empty door frame among its pieces: %s" % [look, made])
		every.append("%s:%d" % [look, made.size()])
	print("Place fronts built: ", every)
	var hollow := PortalIcon.new()
	holder.add_child(hollow)
	hollow.build(PlaceFronts.icon_record({"id": &"x", "name": "X"}, "hollow"), {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION})
	check(not labels(hollow).has("Door") and not labels(hollow).has("Arch"), "The hollow is no door: %s" % [labels(hollow)])
	holder.free()

func real_map() -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(MapSource.require())
	if not laid.error.is_empty():
		return
	var map: MapCatalogue = laid.catalogue
	var edges: BakedEdges = BakedEdges.of(map)
	check(edges.loaded(), "The map's baked edges are read")
	if not edges.loaded():
		return
	var pieces: SidePieces = SidePieces.of(edges)
	check(pieces != null and pieces.loaded, "The side pieces are read")
	if pieces == null or not pieces.loaded:
		return
	var framed: int = 0
	var shown: int = 0
	var worded: Dictionary[String, int] = {}
	for key: String in pieces.entrances:
		if str(pieces.entrances[key][2]) != "portal":
			continue
		var at: int = pieces.edge_index.get(key, -1)
		if at < 0:
			continue
		if not pieces.draws(key):
			continue
		framed += 1
		for half: String in key.split("|", false):
			var id: String = half.get_slice(":", 0)
			var side: int = Grid.SIDES.find(half.get_slice(":", 1))
			var look: String = PlaceFronts.look_at(map, edges.record_at(id, side), id, side)
			if not look.is_empty():
				shown += 1
				worded[look] = int(worded.get(look, 0)) + 1
	print("Place fronts on the map: %d ways into spaces; a word look %d %s, nothing but the track %d" % [framed, shown, worded, framed - shown])
