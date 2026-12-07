# tier: fast
extends "res://tests/test_support.gd"

# Doors out of doors (docs/current/room-rendering.md, "Doors"): a door between two rooms under the open sky is what its name, the rooms'
# words about the way or their land say it is (MapPresentation.door_look()), and a secret one the character has not
# found leaves no trace with Discovery mode on.
#
# A small synthetic map, pairs of rooms side by side joined east-west by a door:
#   burrow   a wood and a field, a secret door called burrow named from the wood only (the burrow north of Deep
#            within the Wild Forest, 7386, "a standalone stone wall with an arched door"): ground, in a hedge;
#   thicket  two woods, a nameless secret door, the words of a thicket: growth;
#   gate     two fields, a nameless door, "A gate is to your east": built in the country, a gate in a fence;
#   town     two streets, a nameless door: built, in dressed stone; so is a "hole" at a town's edge and a way through
#            bushes between two streets (a town keeps its doors: MapPresentation.door_look(), TODO FIX.65);
#   kit      a "gate" between two gardens that wear a wall kit: a fence line with its gate, never the kit's wall (FIX.475);
#            a nameless way from a grove of the kit into one without, even where the words speak of a thicket: the kit's
#            doorway in stone;
#   hills    two hills, a nameless door, nothing said: rock;
#   indoor   a hall and a field, a door called burrow: not out of doors, what its name says as before ("");
#   boulder  two hills, a secret DELAYED door called boulder: rock, slow;
#   castle   two fields, a door called gate, "the gate in the castle wall": built, but in dressed stone;
#   wicket   two fields, a secret door called gate: a fence whose leaf is a run of the fence itself;
#   clump    two fields, a door called dirtclump: ground, not the rock its name's family says;
#   log      a road and a wood, a nameless door, "an old tree has fallen ... blocks the path": a fallen tree, in a hedge.
# And three of the exits package 2 review (its free marble gate went in FEAT.67 S4c D1) (FEAT.144 T9, the user, 2026-10-29), rules not rooms:
#   marble   two fields, "underhill" from the first, "marblegate" from the second (11015 north): the name of the gate's
#            material gives the look over the hole's, dressed stone;
#   tree     a hall and a wood, "rottingwood" from the hall, "oldbark" from the wood (97154 south): the look growth, but in the
#            hall's wall a built door, never a clump of plants in its arch;
#   dwarven  two tunnels of the dwarven wall kit, "fungialcove" and "mouldstone" (119183 west): a door of rock in the kit's
#            masonry is the kit's doorway with a stone leaf, never a boulder squeezed into it nor hidden in the wall.
# Then the pairs' leaves as WayObject draws them from the door records (FIX.794: the one drawer; the rows come from the same records):
# the burrow a mound with dark mouths under its brush; the boulder a screen of rocks in two halves; the gate a timber gate. A door shows
# its leaf shut and nothing open; with Discovery mode on, before they are found, the thicket, the burrow, the boulder and the secret
# gate draw no leaf, mound or label (a cover at most), and their sides have no opening.
#
#   ./run.sh --headless --script tests/outdoor_doors_smoke.gd

const WayFixture = preload("res://tests/way_fixture.gd")

var failed: bool = false
var doors: WayFixture.FakeDoors
## The door records the rooms give with Discovery mode off, by room (the rows the bake writes come from the same records): with it on, an
## unfound secret has no record to read.
var records: Dictionary = {}

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, description: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": "Room " + id, "description": description,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "description": [description]}, "exits": {}})

func door(map: MapCatalogue, id: String, direction: String, target: String, name: String, flags: Array) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT", "DOOR"], "door_flags": flags,
		"door_name": name, "outgoing": [target]}

## Two rooms side by side on row `row`, the first's east joined to the second's west by a door.
func pair(map: MapCatalogue, first: String, row: int, terrains: Array, name: String, hidden: bool, words: Array = ["", ""],
		far_name: String = "", flags: Array = []) -> void:
	var second: String = str(int(first) + 1)
	add_room(map, first, Vector3i(0, row, 0), terrains[0], words[0])
	add_room(map, second, Vector3i(1, row, 0), terrains[1], words[1])
	var door_flags: Array = (["HIDDEN"] if hidden else []) + flags
	door(map, first, "east", second, name, door_flags)
	door(map, second, "west", first, far_name, door_flags)

func small_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	pair(map, "10", 0, ["FOREST", "FIELD"], "burrow", true,
		["The undergrowth here is a bit sparser than in other places in the forest.", "A small animal has burrowed into the undergrowth here."])
	pair(map, "20", 2, ["FOREST", "FOREST"], "", true,
		["Thorny bushes close in on every side. To the east you might squeeze through the thicket.", "A clearing in a dense thicket."])
	pair(map, "30", 4, ["FIELD", "FIELD"], "", false, ["Sheep graze here. A gate is to your east, in a high fence.", "A pasture."])
	pair(map, "40", 6, ["CITY", "CITY"], "", false, ["A cobbled street.", "A yard behind the houses."])
	pair(map, "50", 8, ["HILLS", "HILLS"], "", true, ["Grassy downs roll away.", "Grassy downs roll away."])
	pair(map, "60", 10, ["INDOORS", "FIELD"], "burrow", true, ["A small hall.", "A field."])
	pair(map, "70", 12, ["HILLS", "HILLS"], "boulder", true, ["Stony slopes.", "A hollow among the hills."], "boulder", ["DELAYED"])
	pair(map, "80", 14, ["FIELD", "FIELD"], "gate", false, ["The gate in the castle wall is to the east.", "A meadow."], "gate")
	pair(map, "90", 16, ["FIELD", "FIELD"], "gate", true, ["A pasture.", "A pasture."], "gate")
	pair(map, "100", 18, ["FIELD", "FIELD"], "dirtclump", true, ["Grassy fields.", "A fox hollow."], "dirtclump")
	# A town keeps its doors as they were (TODO FIX.65: a town's side with a door is its wall from corner to corner): a
	# hole at the town's edge and a way the words put through bushes between two streets are doors in its wall.
	pair(map, "110", 20, ["CITY", "FIELD"], "hole", true, ["A back lane.", "A field under the town's wall."], "hole")
	pair(map, "120", 22, ["CITY", "CITY"], "", true, ["A lane. To the east you might squeeze through the bushes.", "A garden."])
	# A garden of a place that wears a wall kit: a gate between two unbuilt rooms, nothing said of a wall, is a fence line with
	# its gate, never the kit's wall (FIX.475, the user, 2026-11-13: "If the exit is a fence or a gate - pick one"; decided by
	# Fable, 2026-11-22, FIX.599: the gate's name counts as the words do). A nameless way nothing is said of, from a room of the kit
	# into one without, and one whose words speak of a thicket by the way, is the kit's doorway (the user, 2026-10-07:
	# stone-built, not a hedge; a kit's garden speaks of plants on every side).
	pair(map, "130", 24, ["FIELD", "FIELD"], "gate", false, ["A garden.", "A lawn."], "gate")
	pair(map, "140", 26, ["FOREST", "FOREST"], "", false, ["A grove.", "A grove."])
	pair(map, "150", 28, ["FOREST", "FOREST"], "", true, ["A grove. To the east you might squeeze through the thicket.", "A grove."])
	# A fallen tree across the way (review 2026-10-18 E20, 105930 The Entrance to Mirkwood): the tree, in the growth's band.
	pair(map, "160", 30, ["ROAD", "FOREST"], "", false, ["An old tree has fallen recently and blocks the path with its entangled crown.",
		"A trail through the woods."], "", ["DELAYED"])
	pair(map, "170", 32, ["FIELD", "FIELD"], "underhill", true, ["An old graveyard.", "Among the hedgerow."], "marblegate")
	pair(map, "190", 42, ["INDOORS", "FOREST"], "rottingwood", false, ["Inside a fallen tree.", "A wood."], "oldbark")
	pair(map, "200", 44, ["TUNNEL", "TUNNEL"], "fungialcove", true, ["The bottom of a chute.", "A hall."], "mouldstone")
	# FEAT.144 T1a, rules for the one resolver: a hand's door_looks over a boulder's name, and the lids of ways up (a boulder, a trapdoor).
	pair(map, "210", 46, ["HILLS", "HILLS"], "boulder", true, ["Stony slopes.", "A hollow among the hills."], "boulder")
	for lid: Array in [["220", "boulder"], ["222", "trapdoor"], ["224", "hedge"]]:
		add_room(map, str(lid[0]), Vector3i(0, 50, 0), "FIELD", "A field.")
		add_room(map, str(int(lid[0]) + 1), Vector3i(0, 50, 1), "FIELD", "A loft.")
		door(map, str(lid[0]), "up", str(int(lid[0]) + 1), str(lid[1]), [])
		door(map, str(int(lid[0]) + 1), "down", str(lid[0]), str(lid[1]), [])
	return map

func run() -> void:
	var map: MapCatalogue = small_map()
	var overlay := MapOverlay.new()
	for id: String in ["130", "131", "140", "150", "151"]:
		overlay.set_room_entry(id, {"culture": "elven", "masonry": "worked"})
	for id: String in ["200", "201"]:
		overlay.set_room_entry(id, {"culture": "dwarven", "masonry": "worked"})
	# Who built them: the people step's record (bake/folk.py; made up here as its chain reads those layer lines, O1).
	var built: Dictionary = {}
	for id: String in ["130", "131", "140", "150", "151"]:
		built[id] = ["elven", "spread"]
	for id: String in ["200", "201"]:
		built[id] = ["dwarven", "spread"]
	PlacePeople.use_record({"rooms": built})
	check(str(overlay.resolve(map, "130").get("wall_kit", "")) == "elven" and str(overlay.resolve(map, "140").get("wall_kit", "")) == "elven",
		"The garden and the grove wear the elven wall kit: %s, %s" % [overlay.resolve(map, "130").get("wall_kit", ""), overlay.resolve(map, "140").get("wall_kit", "")])
	var looks: Dictionary = {"10": "ground", "20": "growth", "30": "fence", "40": "", "50": "rock", "60": "", "70": "rock",
		"80": "", "90": "fence", "100": "ground", "110": "", "120": "", "130": "fence", "140": "", "150": "", "160": "log"}
	var kinds: Dictionary = {"10": "hedge", "20": "hedge", "30": "fence", "40": "stone", "50": "rock", "70": "rock",
		"80": "stone", "90": "fence", "100": "hedge", "110": "stone", "120": "stone", "130": "fence", "140": "stone", "150": "stone",
		"160": "hedge"}
	# A hand's door_looks entry beats the name, the words and the land (door_look(), from either room).
	overlay.set_room_entry("210", {"door_looks": {"east": "fence"}})
	check(MapPresentation.door_look(map, overlay, "210", 2) == "fence" and MapPresentation.door_look(map, overlay, "211", 0) == "fence"
		and EdgeWays.door_on(map, overlay, "210", 2).get("look", "") == "fence",
		"A hand's door_looks entry beats a boulder's name, from both rooms and as the edge holds it")
	# A vertical way's lid is the edge's family: a boulder's rock, a hedge's growth, a trapdoor's plank (none).
	check(EdgeWays.family_on(map, overlay, "220", "up") == "rock" and EdgeWays.family_on(map, overlay, "221", "down") == "rock"
		and EdgeWays.family_on(map, overlay, "224", "up") == "growth" and EdgeWays.family_on(map, overlay, "222", "up").is_empty(),
		"The lid of a way up is the edge's door family, from either room: boulder rock, hedge growth, trapdoor a plank lid")
	for id: String in looks:
		var far: String = str(int(id) + 1)
		var near_look: String = MapPresentation.door_look(map, overlay, id, 2)
		var far_look: String = MapPresentation.door_look(map, overlay, far, 0)
		check(near_look == looks[id] and far_look == looks[id], "The door of %s is %s from both rooms: %s, %s" % [id, looks[id], near_look, far_look])
		if kinds.has(id):
			var near_kind: String = str(MapPresentation.boundary(map, overlay, id, 2)["kind"])
			var far_kind: String = str(MapPresentation.boundary(map, overlay, far, 0)["kind"])
			check(near_kind == kinds[id] and far_kind == kinds[id], "and its side is %s from both: %s, %s" % [kinds[id], near_kind, far_kind])
	# Indoors, a door named for a thing is that thing on a piece of the wall that turns: the Small Alcove's statuary
	# (38018) was a timber door in an arch.
	check(MapPresentation.door_family("statuary") == "furniture" and DoorLook.furniture_of("statuary")["piece"] == "statue"
		and DoorLook.furniture_of("fallenpillar")["piece"] == "column" and MapPresentation.door_family("plaque") == "wall"
		and MapPresentation.door_family("sconce") == "wall", "A statuary is a statue, a pillar a column, a plaque or a sconce a piece of the wall")
	check(MapPresentation.door_name(map, "11", "west") == "burrow", "The burrow is named from the wood only, and both rooms know its name")
	check(MapPresentation.door_label(MapPresentation.door_entry(map, "20", 2)).is_empty(),
		"A nameless door has no words over it, whatever it is drawn as")

	# The marble gate (11015 north): the gate's name gives the look whichever face names it, a hole's name never does.
	var marble: Dictionary = EdgeWays.door_on(map, overlay, "170", 2)
	check(str(marble.get("named", "")) == "marblegate" and str(marble.get("look", "x")) == "" and EdgeWays.door_on(map, overlay, "171", 0) == marble,
		"A marblegate's look is its own, not underhill's hole: %s" % [marble])
	check(str(MapPresentation.boundary(map, overlay, "170", 2)["kind"]) == "stone" and str(MapPresentation.boundary(map, overlay, "171", 0)["kind"]) == "stone",
		"and it stands in dressed stone from both rooms")
	check(MapPresentation.stone_door("marblegate") and MapPresentation.stone_door("StoneDoor") and not MapPresentation.stone_door("irongate")
		and not MapPresentation.stone_door("stone") and MapPresentation.built_look("marblegate", "", ["FIELD", "FIELD"]) == ""
		and MapPresentation.built_look("gate", "", ["FIELD", "FIELD"]) == "fence", "A gate of stone is never a timber gate in a fence")
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	for id: String in map.rooms:
		for side: int in [0, 2]:
			if map.rooms[id]["exits"].has(Grid.SIDES[side]):
				records[id] = EdgeWays.door_on(map, overlay, id, side)
	doors = WayFixture.FakeDoors.new()
	root.add_child(doors)
	var said: PackedStringArray = []
	if NatureKit.available():
		said.append(await check_burrow(map, overlay))
		said.append(await check_boulder(map, overlay))
		said.append(await check_gates(map, overlay))
		said.append(await check_review_doors(map, overlay))
	else:
		said.append("NatureKit missing: the leaves were not looked at")
	said.append(await check_unfound(map, overlay))
	print(("PASS: outdoor doors (%d checks): %s" % [checks_run, "; ".join(said)]) if not failed else "FAIL: outdoor doors")
	PlacePeople.reset()
	end_test(1 if failed else 0)

## The room `id` built and its east (or, for an odd id, west) way hung as WayObject draws it from the door record.
func way_of(map: MapCatalogue, overlay: MapOverlay, id: String) -> WayObject:
	var side: int = 2 if int(id) % 2 == 0 else 0
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomMaterials.dress(view, map, overlay)
	var other: String = str(int(id) + (1 if side == 2 else -1))
	return WayFixture.hang(view, map, doors, WayFixture.row_of_door(view, side, other, records.get(id, {}), 1.4, 2.4, map), overlay)

func view_of(way: WayObject) -> MapRoomView:
	return way.get_parent().get_parent() as MapRoomView

func free_view(way: WayObject) -> void:
	view_of(way).free()

## The names of the pieces a way's leaf holds, trailing digits off.
func piece_names(way: WayObject, node_name: String = WayObject.LEAF_NODE) -> PackedStringArray:
	var names: PackedStringArray = []
	var node: Node = way.get_node_or_null(node_name)
	if node != null:
		for child: Node in node.find_children("*", "MeshInstance3D", true, false):
			names.append(str(child.name).rstrip("0123456789"))
	return names

func label_text(way: WayObject) -> String:
	return way.label.text if way.label != null else ""

## Open (from either room) a way's window holds nothing; shut it holds its leaf again: the one rule of a door's state.
func check_state(map: MapCatalogue, way: WayObject, id: String) -> void:
	var face: Dictionary = way.row["faces"]["a"]
	var key: String = doors.key_of(map, id)
	doors.open(key, str(face["dir"]), true)
	check(way.shown == WayObject.NOTHING and WayFixture.pieces(way).is_empty(), "Open, the window of %s holds nothing" % id)
	doors.open(key, str(face["dir"]), false)
	check(way.shown == WayObject.LEAF and not WayFixture.pieces(way).is_empty(), "and shut again, its leaf is back in %s" % id)

## The burrow from both rooms, a secret: unfound, its cover is the burrow, a mound of earth with a dark mouth on each face under roots and
## its brush, no label over it; found, the way's leaf stands with its name "◇ burrow"; open, nothing. Not a plain board.
func check_burrow(map: MapCatalogue, overlay: MapOverlay) -> String:
	for id: String in ["10", "11", "100"]:
		DiscoveryPolicy.of(map).configure(map, {}, true)
		DiscoveryPolicy.of(map).visit(id)
		var way: WayObject = way_of(map, overlay, id)
		var names: PackedStringArray = piece_names(way, WayObject.COVER_NODE)
		check(way.shown == WayObject.COVER, "The unfound burrow of %s stands as its cover: %s" % [id, way.shown])
		check(names.count("BurrowMound") == 1 and names.count("BurrowMouth") == 2 and names.count("BurrowRoot") >= 4,
			"A burrow draws a mound with a mouth on each face under roots, not a plain board, in %s: %s" % [id, names])
		var mouth: MeshInstance3D = null
		for piece: MeshInstance3D in WayFixture.pieces(way, WayObject.COVER_NODE):
			if str(piece.name).begins_with("BurrowMouth"):
				mouth = piece
		check(mouth != null and mouth.material_override is ShaderMaterial and (mouth.material_override as ShaderMaterial).shader == OpeningDark.OpeningDarkShader,
			"and the mouth is an opening's dark (OpeningDark, FIX.715) in %s" % id)
		check(way.label == null or not way.label.visible, "and no words stand over the unfound one in %s" % id)
		DiscoveryPolicy.of(map).learn(id, "east" if int(id) % 2 == 0 else "west")
		check(way.shown == WayObject.LEAF and way.find_child(WayObject.COVER_NODE, true, false) == null and not WayFixture.pieces(way).is_empty(),
			"Found, the cover is gone and the leaf stands in %s: %s" % [id, way.shown])
		if id != "100":
			# Where the room's words show the door from one face only (`shown_face`), no words stand over it (WayObject.labelled()).
			var side: int = 2 if int(id) % 2 == 0 else 0
			var entry: Dictionary = MapPresentation.door_entry(map, id, side, overlay)
			var one_face: bool = int(entry.get("shown_face", 0)) != 0
			# The map's name for the door (the far side's where this one has none, and only where that exit is known: a secret unvisited from its
			# other room names nothing here), with a ◇; none where the words show one face only.
			var words: String = "" if one_face else MapPresentation.door_label(entry)
			check(label_text(way) == words and (words.is_empty() or (words.begins_with("◇ ") and way.label.visible)),
				"and the map's name stands over it with a ◇ unless the words show one face only, in %s: %s" % [id, label_text(way)])
		check_state(map, way, id)
		free_view(way)
	DiscoveryPolicy.of(map).configure(map, {}, false)
	return "burrow"

## The secret DELAYED boulder between two hills: a hidden door of rock reads as its barrier until found (FEAT.91 package 18, the user,
## 2026-10-25): found, a screen of the bank's rocks in two halves (WayLooks), its label "◇ boulder". The nameless door of the dirtclump between
## two fields is the mouth of a hole, not a boulder.
func check_boulder(map: MapCatalogue, overlay: MapOverlay) -> String:
	for id: String in ["70", "71"]:
		var way: WayObject = way_of(map, overlay, id)
		DiscoveryPolicy.of(map).learn(id, "east" if id == "70" else "west")
		check(way.shown == WayObject.LEAF and WayFixture.looked(way), "The hidden boulder door draws its look of rocks in %s: %s" % [id, piece_names(way)])
		check(WayFixture.pieces(way).all(func(leaf: MeshInstance3D) -> bool: return leaf.get_meta("made", "") == "rock" or leaf.get_meta("made", "") == ""),
			"and nothing else but rock in %s" % id)
		check(label_text(way) == "◇ boulder", "and \"◇ boulder\" over it in %s: %s" % [id, label_text(way)])
		check_state(map, way, id)
		free_view(way)
	return "boulder"

## The gates between two fields (a timber gate hung by the row, not a plain board) and the castle's in dressed stone.
func check_gates(map: MapCatalogue, overlay: MapOverlay) -> String:
	for id: String in ["30", "31", "90"]:
		var way: WayObject = way_of(map, overlay, id)
		DiscoveryPolicy.of(map).learn(id, "east" if int(id) % 2 == 0 else "west")
		var view: MapRoomView = view_of(way)
		var side: int = Grid.SIDES.find(way.direction())
		check(view.boundary_styles[side] == "fence" and view.wall_groups[side].get_node_or_null("DoorArch") == null,
			"The side of the gate in %s is a fence, no stone: %s" % [id, view.boundary_styles[side]])
		check(way.shown == WayObject.LEAF and not WayFixture.pieces(way).is_empty(), "and the gate stands shut in %s" % id)
		if id == "90":
			check(label_text(way) == "◇ gate", "and \"◇ gate\" over the secret one: %s" % label_text(way))
		check_state(map, way, id)
		free_view(way)
	var castle: WayObject = way_of(map, overlay, "80")
	check(view_of(castle).boundary_styles[2] == "stone" and castle.shown == WayObject.LEAF, "The gate in the castle wall stays in dressed stone")
	free_view(castle)
	return "gates"

## The doors of the exits package 2 review (FEAT.144 T9): the tree's door in the hall's wall, the dwarven secret door of rock.
func check_review_doors(map: MapCatalogue, overlay: MapOverlay) -> String:
	var said: PackedStringArray = []
	var hall: MapRoomView = MapRoomView.new()
	root.add_child(hall)
	hall.build_map_room(map, overlay, "190")
	var wood: MapRoomView = MapRoomView.new()
	root.add_child(wood)
	wood.build_map_room(map, overlay, "191")
	hall.room_build = RoomBuild.new(map, overlay)
	wood.room_build = RoomBuild.new(map, overlay)
	# The hall's wall is the side both rooms build (a building's wall wins, MapPresentation.boundary()): one door, the wall's own.
	# Both names say growth since FIX.512 widened GROWTH_DOOR ("rotting wood"), so the face's own name is read (DoorLook.door_named()).
	var door: Dictionary = EdgeWays.door_on(map, overlay, "190", 2)
	check(str(door.get("named", "")) in ["rottingwood", "oldbark"] and str(door.get("look", "")) == "growth"
		and not str(door.get("leaf", "")) in ["thicket", "branches", "boulder", "heap"]
		and EdgeWays.door_on(map, overlay, "191", 0).get("leaf", "") == door.get("leaf", ""),
		"The tree's door (\"rottingwood\", \"oldbark\") is a built door in the hall's wall, not a clump of growth: %s" % [door.get("leaf", "")])
	hall.room_build = null
	wood.room_build = null
	hall.free()
	wood.free()
	var tree: WayObject = way_of(map, overlay, "190")
	check(tree.shown == WayObject.LEAF and not WayFixture.pieces(tree).is_empty(), "and a leaf stands in its doorway")
	free_view(tree)
	said.append("tree door")
	var kit: String = ""
	var chute := MapRoomView.new()
	root.add_child(chute)
	chute.build_map_room(map, overlay, "200")
	kit = chute.side_kits[2] if chute.side_kits.size() > 2 else ""
	chute.free()
	var rock: WayObject = way_of(map, overlay, "200")
	DiscoveryPolicy.of(map).learn("200", "east")
	if not kit.is_empty():
		check(not str(EdgeWays.door_on(map, overlay, "200", 2).get("leaf", "")) in ["boulder", "heap", "thicket"],
			"A door of rock in the dwarven kit's masonry is the wall's own door, a stone leaf: %s on %s" % [EdgeWays.door_on(map, overlay, "200", 2).get("leaf", ""), kit])
		check(rock.shown == WayObject.LEAF and not WayFixture.pieces(rock).is_empty(), "a leaf stands, seen: not hidden in the wall")
		said.append("dwarven door (%s)" % kit)
	else:
		said.append("dwarven door: no side kit")
	free_view(rock)
	return "review: " + ", ".join(said)

## Discovery mode on, both rooms of each secret pair visited and the door not found: the side has no opening, and the way draws no leaf,
## mound, gate or label (a cover at most); found, the thicket is a door of growth again.
func check_unfound(map: MapCatalogue, overlay: MapOverlay) -> String:
	DiscoveryPolicy.of(map).configure(map, {}, true)
	var pairs: Array[String] = ["20", "10", "70", "90"]
	var rooms: Array[String] = []
	for id: String in pairs:
		rooms.append(id)
		rooms.append(str(int(id) + 1))
	for id: String in rooms:
		DiscoveryPolicy.of(map).visit(id)
	for id: String in pairs:
		var edge: Dictionary = MapPresentation.boundary(map, overlay, id, 2)
		check(not bool(edge["opening"]) and not bool(edge["door"]) and MapPresentation.door_entry(map, id, 2).is_empty(),
			"An unfound secret door out of doors opens nothing in %s: %s" % [id, edge])
	var traces: PackedStringArray = []
	for id: String in rooms:
		var way: WayObject = way_of(map, overlay, id)
		if way.shown != WayObject.COVER or way.find_child(WayObject.LEAF_NODE, true, false) != null:
			traces.append(id + " leaf")
		if way.label != null and way.label.visible:
			traces.append(id + " label")
		free_view(way)
	check(traces.is_empty(), "and no room draws anything of them: %s" % [traces])
	DiscoveryPolicy.of(map).learn("20", "east")
	var found: Dictionary = MapPresentation.boundary(map, overlay, "20", 2)
	check(bool(found["door"]) and str(found["kind"]) == "hedge", "Found, it is a door of growth in a hedge: %s" % [found])
	DiscoveryPolicy.of(map).configure(map, {}, false)
	return "unfound: no trace (%s)" % ("none" if traces.is_empty() else ", ".join(traces))
