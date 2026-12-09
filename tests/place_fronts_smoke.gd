# tier: parked
extends "res://tests/test_support.gd"

# A place with no model of its own takes its look from its words, never a bare door frame (FEAT.144 T14; the user, 2026-11-08, D5 answer 6).
# The bake lays no frame at a way into a space ("portal", FEAT.67 feat/67-entrances' rule test), and PlaceFronts stands what the words of the front room and of the place's first room say: a hollow, a gap in the bushes, a building on open
# ground, else nothing but the track. A hand's icon or model leaves a place as it is.
#
#   ./run.sh --headless --script tests/place_fronts_smoke.gd
#   ./run.sh --headless --script tests/place_fronts_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	words()
	made_up()
	if argument("map").is_empty():
		print("Place fronts: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	await real_map()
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

## The rule over words alone.
func words() -> void:
	check(DoorLook.front_of("at the base of a large tree . you see a hollow in the tree, dark and deep.", true) == "hollow", "a hollow in the tree: a hollow")
	check(DoorLook.front_of("under the oak . a small hole going down between the roots of the tree.", true) == "hollow", "a hole under a tree: a hollow")
	check(DoorLook.front_of("fox hollow . a green valley with a stream.", true) == "", "a hollow that is a valley, no tree: nothing")
	check(DoorLook.front_of("a field . a gap in the hedge leads on.", true) == "gap", "a gap in the hedge: a gap")
	check(DoorLook.front_of("a field . you can push through the bushes to the north.", true) == "gap", "through the bushes: a gap")
	check(DoorLook.front_of("the road . a path into the wood goes north, beside a small hut.", true) == "", "a path into the wood: only the track, though a hut is near")
	check(DoorLook.front_of("a track . a small hut stands here.", true) == "hut", "a small hut: the hut")
	check(DoorLook.front_of("a track . a small hut stands here.", false) == "", "a hut word in a built place: it has its own walls, nothing beside them")
	check(DoorLook.front_of("a track . an old stone tower rises.", true) == "tower", "a tower: the tower")
	check(DoorLook.front_of("a track . a quiet cottage by the road.", true) == "house", "a cottage: the house")
	check(DoorLook.front_of("a quiet place . the grass is long and green.", true) == "", "words that name nothing: nothing")

## The front the bake's edge record holds for the way through room `id`'s side `side` (the edge's portal, DoorLook.portal_of()).
func front_at(map: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var edge: EdgeWay = EdgeWays.owner_for(map, overlay).record(id, MapPresentation.SIDES[side])
	return PlaceFronts.look_at(map, edge, id, side)

## Made-up places: what each shows at its way in.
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
	var north: int = MapPresentation.SIDES.find("north")
	var east: int = MapPresentation.SIDES.find("east")
	var south: int = MapPresentation.SIDES.find("south")
	var west: int = MapPresentation.SIDES.find("west")
	check(front_at(map, overlay, "1", north) == "hollow", "A place whose words say a hollow in a tree: the hollow, got '%s'" % front_at(map, overlay, "1", north))
	check(front_at(map, overlay, "1", east).is_empty(), "A place whose words name nothing: no front object, only the way")
	check(front_at(map, overlay, "1", south) == "hut", "A place whose words say a small hut: the hut, got '%s'" % front_at(map, overlay, "1", south))
	check(front_at(map, overlay, "1", west).is_empty(), "A place with a hand icon: left as it is")
	check(front_at(map, overlay, "10", south).is_empty(), "The back of the way, a room of the place itself: no front")
	var holder := Node3D.new()
	root.add_child(holder)
	var every: Array[String] = []
	for look: String in ["hollow", "gap", "hut", "house", "tower", "cave", "gate", "door"]:
		var icon := PortalIcon.new()
		holder.add_child(icon)
		icon.build(PlaceFronts.icon_record({"id": &"x", "name": "X", "display": "miniature"}, look), {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION})
		var made: Array[String] = labels(icon)
		check(not made.is_empty() or look == "", "%s: something is drawn" % look)
		# A frame is empty where nothing fills it: a cave's rocks and slabs round its dark opening (the "Mouth" panel, CaveMouth's inset)
		# or round a leaf are a mouth, as posts over a hatch are a cellar's way down.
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

## On the real map: the fronts of the drawn ways into spaces are counted.
func real_map() -> void:
	var opts := LayoutPipeline.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	opts.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(MapSource.require(), MapSource.stack([MapSource.OVERLAY]), opts)
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	LayoutPipeline.commit(laid)
	var map: MapCatalogue = laid.catalogue
	var pieces: SidePieces = SidePieces.of(BakedEdges.of(map))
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
		for half: String in key.split("|"):
			var side: int = MapPresentation.SIDES.find(half.get_slice(":", 1))
			var look: String = front_at(map, laid.overlay, half.get_slice(":", 0), side)
			if not look.is_empty():
				shown += 1
				worded[look] = int(worded.get(look, 0)) + 1
	print("Place fronts on the map: %d ways into spaces; a word look %d %s, nothing but the track %d" % [framed, shown, worded, framed - shown])
