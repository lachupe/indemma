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
# Then the pairs built in the window: the burrow a mound with dark mouths under its brush, which parts; the boulder a
# rock of the bank that rolls aside in an arc, slowly; the gate a timber gate between posts in a run of fence, no stone;
# the secret gate a bay of the fence that turns. With Discovery mode on, before they are found, the thicket, the
# burrow, the boulder and the secret gate build no leaf, frame, mound or label, and their sides have no opening.
#
#   ./run.sh --headless --script tests/outdoor_doors_smoke.gd

var failed: bool = false
var app: Node3D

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
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "10")
	app.navigator.confirm_room("10", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(20): await process_frame
	var said: PackedStringArray = []
	if NatureKit.available():
		said.append(check_burrow())
		said.append(await check_boulder())
		said.append(await check_gates())
		said.append(await check_review_doors(map, overlay))
	else:
		said.append("NatureKit missing: the leaves were not looked at")
	said.append(await check_unfound(map, overlay))
	print(("PASS: outdoor doors (%d checks): %s" % [checks_run, "; ".join(said)]) if not failed else "FAIL: outdoor doors")
	PlacePeople.reset()
	end_test(1 if failed else 0)

## The view of a room, with the character moved there first when the window has not built it.
func view_of(id: String) -> MapRoomView:
	var view: MapRoomView = app.window.views.get(id)
	if view == null:
		app.navigator.confirm_room(id, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for frame: int in range(10): await process_frame
		view = app.window.views.get(id)
	check(view != null, "The room %s is built" % id)
	return view

## The pieces of a side's doorway that are not leaves: its frame's meshes, by name.
func frame_pieces(view: MapRoomView, side: int) -> PackedStringArray:
	var names: PackedStringArray = []
	var frame: Node = view.wall_shells[side].get_node_or_null("DoorFrame")
	if frame != null:
		for child: Node in frame.get_children():
			if child is MeshInstance3D and not str(child.name).begins_with("DoorLeaf"):
				names.append(str(child.name).rstrip("0123456789"))
	return names

## The burrow built from both rooms: no arch and no frame of timber or stone, a mound of earth with a dark mouth on
## each face under roots, its brush two halves of growth (DoorLeaf, DoorLeafB) that part when the door opens, its
## label "◇ burrow" from both sides.
func check_burrow() -> String:
	var said: PackedStringArray = []
	for id: String in ["10", "11"]:
		var view: MapRoomView = app.window.views.get(id)
		var side: int = 2 if id == "10" else 0
		if view == null:
			check(false, "The room %s is built" % id)
			continue
		# The copy the window shows, whichever room built it (the other is freed: MapWindow.shown_copy(), ARCH.15).
		var shown: Array = app.window.shown_copy(id, side)
		view = shown[0]
		side = shown[1]
		var direction: String = Grid.SIDES[side]
		check(view.wall_groups[side].get_node_or_null("DoorArch") == null, "No arch stands round the burrow in %s" % id)
		var pieces: PackedStringArray = frame_pieces(view, side)
		var other: int = 0
		for piece: String in pieces:
			other += 0 if piece.begins_with("Burrow") else 1
		check(other == 0 and pieces.count("BurrowMound") == 1 and pieces.count("BurrowMouth") == 2 and pieces.count("BurrowRoot") >= 4,
			"A mound with a mouth on each face under roots, and no frame of timber or stone, in %s: %s" % [id, pieces])
		var mouth := (view.wall_shells[side].get_node("DoorFrame").find_child("BurrowMouth*", false, false)) as MeshInstance3D
		check(mouth != null and mouth.material_override is ShaderMaterial and (mouth.material_override as ShaderMaterial).shader == OpeningDark.OpeningDarkShader,
			"and the mouth is an opening's dark (OpeningDark, FIX.715) in %s" % id)
		var leaves: Array[MeshInstance3D] = RoomDoors.door_leaves(view, direction)
		var made: Array = leaves.map(func(leaf: MeshInstance3D) -> String: return str(leaf.get_meta("made", "")))
		check(leaves.size() == 2 and made == ["growth", "growth"], "Its brush is two halves of growth in %s: %s" % [id, made])
		check(label_text(view, side) == "◇ burrow", "and the map's name stands over it with a ◇ in %s: %s" % [id, label_text(view, side)])
		if leaves.size() == 2:
			var tall: float = leaf_box(leaves[0]).size.y
			check(tall < 2.4, "The brush over the burrow is low, %.2f, not the hedge's door" % tall)
			var shut: float = middle(leaves[0]).distance_to(middle(leaves[1]))
			check(RoomDoors.set_door_open(view, direction, true, false), "It opens in %s" % id)
			var apart: float = middle(leaves[0]).distance_to(middle(leaves[1]))
			var turned: bool = Door.of(leaves[0]).angle > 0.5 and Door.of(leaves[1]).angle > 0.5
			check(turned and apart > shut + 0.5, "both halves turn aside in %s, apart: %.2f -> %.2f" % [id, shut, apart])
			RoomDoors.set_door_open(view, direction, false, false)
			check(is_equal_approx(Door.of(leaves[0]).angle, 0.0) and is_equal_approx(Door.of(leaves[1]).angle, 0.0), "and close again in %s" % id)
			said.append("%s parts %.2f -> %.2f" % [id, shut, apart])
	return "burrow: " + ", ".join(said)

## The secret DELAYED boulder between two hills, from both rooms: a hidden door of rock reads as its barrier until it opens (FEAT.91
## package 18, the user, 2026-10-25): a screen of the bank's rocks across the gap in two halves (BarrierOpening.hang_rock_screen()),
## no arch, no frame, no boulder rolled about, its label "◇ boulder"; opened, the halves part, slowly; shut again they are back. The
## nameless door of the dirtclump between two fields is the mouth of a hole, not a boulder.
func check_boulder() -> String:
	var said: PackedStringArray = []
	for id: String in ["70", "71"]:
		var view: MapRoomView = await view_of(id)
		if view == null:
			continue
		var side: int = 2 if id == "70" else 0
		# The copy the window shows (MapWindow.shown_copy(), ARCH.15).
		var shown: Array = app.window.shown_copy(id, side)
		view = shown[0]
		side = shown[1]
		var direction: String = Grid.SIDES[side]
		var leaves: Array[MeshInstance3D] = RoomDoors.door_leaves(view, direction)
		check(leaves.size() == 2 and leaves.all(func(leaf: MeshInstance3D) -> bool: return str(leaf.get_meta("made", "")) == "rock"),
			"The hidden boulder door is a screen of rocks in two halves in %s: %s" % [id, leaves])
		check(view.wall_groups[side].get_node_or_null("DoorArch") == null and not frame_pieces(view, side).has("DoorShoulder"),
			"with no arch, no frame and no shoulder stones, in %s: %s" % [id, frame_pieces(view, side)])
		check(label_text(view, side) == "◇ boulder", "and \"◇ boulder\" over it in %s: %s" % [id, label_text(view, side)])
		if leaves.size() != 2:
			continue
		var plane: Vector3 = view.global_transform * (view.normals[side] * Grid.SIZE * 0.5)
		var shut: Array[Vector3] = []
		var tallest: float = 0.0
		for leaf: MeshInstance3D in leaves:
			var box: AABB = leaf_box(leaf)
			shut.append(box.get_center())
			tallest = maxf(tallest, box.size.y)
			check(Vector2(box.get_center().x - plane.x, box.get_center().z - plane.z).length() < 2.0, "Shut, a half fills the gap in %s" % id)
			check(absf(box.position.y - view.global_position.y) < 0.8, "and sits on the ground: foot %.2f" % (box.position.y - view.global_position.y))
			check(Door.of(leaf).seconds > 1.0, "A DELAYED screen parts slowly: %.1f s" % Door.of(leaf).seconds)
		check(tallest >= BarrierOpening.SCREEN_TALL.x - 0.3, "and stands as tall as the bank's rocks: %.2f" % tallest)
		RoomDoors.set_door_open(view, direction, true, false)
		var moved: float = 0.0
		for k: int in range(2):
			moved = maxf(moved, leaf_box(leaves[k]).get_center().distance_to(shut[k]))
		check(moved > 0.8, "Opened its halves part in %s: %.2f moved" % [id, moved])
		RoomDoors.set_door_open(view, direction, false, false)
		check(leaf_box(leaves[0]).get_center().distance_to(shut[0]) < 0.01, "and shut they are back in %s" % id)
		said.append("%s parts %.2f" % [id, moved])
	var clump: MapRoomView = await view_of("100")
	if clump != null:
		var made: Array = RoomDoors.door_leaves(clump, "east").map(func(leaf: MeshInstance3D) -> String: return str(leaf.get_meta("made", "")))
		check(made == ["growth", "growth"] and frame_pieces(clump, 2).count("BurrowMound") == 1,
			"The dirtclump is a mound under brush, not a boulder: %s %s" % [made, frame_pieces(clump, 2)])
	return "boulder: " + ", ".join(said)

## The gate between two fields: a run of fence across the side, two posts and a timber gate that swings, and nothing
## of dressed stone; the secret gate a run of the fence that turns, with no posts; the gate in the castle wall stone.
func check_gates() -> String:
	var said: PackedStringArray = []
	for id: String in ["30", "31", "90"]:
		var view: MapRoomView = await view_of(id)
		if view == null:
			continue
		var side: int = 2 if id != "31" else 0
		# The copy the window shows (MapWindow.shown_copy(); the other is freed, ARCH.15).
		var copy: Array = app.window.shown_copy(id, side)
		view = copy[0]
		side = copy[1]
		var direction: String = Grid.SIDES[side]
		var group: Node3D = view.wall_groups[side]
		var names: PackedStringArray = []
		for child: Node in group.get_children():
			names.append(str(child.name).rstrip("0123456789"))
		var stone: bool = group.get_node_or_null("DoorArch") != null or view.boundary_styles[side] == "stone"
		check(not stone and names.count("Fence") == 2, "A fence runs across the side either side of the gate in %s, no stone: %s" % [id, names])
		var leaves: Array[MeshInstance3D] = RoomDoors.door_leaves(view, direction)
		check(leaves.size() == 1 and str(leaves[0].get_meta("made", "")) == "fence", "Its gate is one leaf in %s: %s" % [id, leaves])
		if id == "90":
			check(names.count("GatePost") == 0 and leaves.size() == 1
				and leaves[0].material_override == (group.get_node("Fence") as MeshInstance3D).material_override,
				"The secret gate is a bay of the fence itself, with no posts: %s" % [names])
			check(label_text(view, side) == "◇ gate", "and \"◇ gate\" over it: %s" % label_text(view, side))
		else:
			check(names.count("GatePost") == 2, "between two posts in %s: %s" % [id, names])
		if leaves.size() == 1:
			var shut: Vector3 = leaf_box(leaves[0]).get_center()
			RoomDoors.set_door_open(view, direction, true, false)
			var opened: Vector3 = leaf_box(leaves[0]).get_center()
			check(Door.of(leaves[0]).angle > 1.0 and opened.distance_to(shut) > 0.8, "It swings open in %s: %.2f" % [id, opened.distance_to(shut)])
			RoomDoors.set_door_open(view, direction, false, false)
			check(leaf_box(leaves[0]).get_center().distance_to(shut) < 0.01, "and shut again in %s" % id)
			said.append("%s %s" % [id, "secret" if id == "90" else "gate"])
	var castle: MapRoomView = await view_of("80")
	if castle != null:
		check(castle.boundary_styles[2] == "stone" and RoomDoors.door_leaves(castle, "east").size() == 1
			and castle.wall_groups[2].find_child("Fence*", false, false) == null, "The gate in the castle wall stays in dressed stone")
	return "gates: " + ", ".join(said)

## The doors of the exits package 2 review (FEAT.144 T9): the tree's door in the hall's wall, the dwarven
## secret door of rock.
func check_review_doors(map: MapCatalogue, overlay: MapOverlay) -> String:
	var said: PackedStringArray = []
	var hall: MapRoomView = await view_of("190")
	var wood: MapRoomView = await view_of("191")
	if hall != null and wood != null:
		hall.room_build = RoomBuild.new(map, overlay)
		wood.room_build = RoomBuild.new(map, overlay)
		# The hall's wall is the side both rooms build (a building's wall wins, MapPresentation.boundary()): one door, the wall's own.
		# Both names say growth since FIX.512 widened GROWTH_DOOR ("rotting wood"), so the face's own name is read (DoorLook.door_named()).
		check(str(RoomDoors.door_of(hall, 2).get("named", "")) in ["rottingwood", "oldbark"] and str(RoomDoors.door_of(hall, 2).get("look", "")) == "growth"
			and not str(RoomDoors.door_of(hall, 2).get("leaf", "")) in ["thicket", "branches", "boulder", "heap"]
			and RoomDoors.door_of(wood, 0).get("leaf", "") == RoomDoors.door_of(hall, 2).get("leaf", ""),
			"The tree's door (\"rottingwood\", \"oldbark\") is a built door in the hall's wall, not a clump of growth: %s, %s (%s, %s)"
			% [RoomDoors.door_of(hall, 2).get("leaf", ""), RoomDoors.door_of(wood, 0).get("leaf", ""), hall.boundary_styles[2], wood.boundary_styles[0]])
		check(hall.wall_groups[2].get_node_or_null("DoorArch") == null or not RoomDoors.door_leaves(hall, "east").is_empty(),
			"and a leaf hangs in its arch")
		hall.room_build = null
		wood.room_build = null
		said.append("tree door")
	var chute: MapRoomView = await view_of("200")
	if chute != null:
		chute.room_build = RoomBuild.new(map, overlay)
		var kit: String = chute.side_kits[2] if chute.side_kits.size() > 2 else ""
		if not kit.is_empty():
			check(not str(RoomDoors.door_of(chute, 2).get("leaf", "")) in ["boulder", "heap", "thicket"],
				"A door of rock in the dwarven kit's masonry is the wall's own door, a stone leaf: %s on %s" % [RoomDoors.door_of(chute, 2).get("leaf", ""), kit])
			# The kit's doorway round it is the bake's (SideDraw, FEAT.67; no bake on this made-up map): the leaf is asked, not the arch.
			check(not RoomDoors.door_leaves(chute, "east").is_empty(), "a leaf hangs, seen: not hidden in the wall")
			said.append("dwarven door (%s)" % kit)
		else:
			said.append("dwarven door: no side kit")
		chute.room_build = null
	return "review: " + ", ".join(said)

## Discovery mode on, both rooms of each secret pair visited and the door not found: neither builds a leaf, a frame, a
## mound, a fence's gate or a label on the side, and the side has no opening; found, the thicket is a door of growth again.
func check_unfound(map: MapCatalogue, overlay: MapOverlay) -> String:
	map.discovery.configure(map, {}, true)
	var pairs: Array[String] = ["20", "10", "70", "90"]
	var rooms: Array[String] = []
	for id: String in pairs:
		rooms.append(id)
		rooms.append(str(int(id) + 1))
	for id: String in rooms:
		map.discovery.visit(id)
	for id: String in pairs:
		var edge: Dictionary = MapPresentation.boundary(map, overlay, id, 2)
		check(not bool(edge["opening"]) and not bool(edge["door"]) and MapPresentation.door_entry(map, id, 2).is_empty(),
			"An unfound secret door out of doors opens nothing in %s: %s" % [id, edge])
	app.window.rebuild_rooms(rooms)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(6): await process_frame
	var traces: PackedStringArray = []
	for id: String in rooms:
		var view: MapRoomView = app.window.views.get(id)
		if view == null:
			continue
		var side: int = 2 if int(id) % 2 == 0 else 0
		if not RoomDoors.door_leaves(view, "east" if side == 2 else "west").is_empty():
			traces.append(id + " leaf")
		if view.wall_shells[side].get_node_or_null("DoorFrame") != null:
			traces.append(id + " frame")
		if not view.wall_shells[side].find_children("*", "Label3D", true, false).is_empty():
			traces.append(id + " label")
		if not view.find_children("Burrow*", "", true, false).is_empty() or not view.wall_groups[side].find_children("GatePost*", "", true, false).is_empty():
			traces.append(id + " mound or post")
		if view.boundary_styles[side] == "fence":
			traces.append(id + " fence")
	check(traces.is_empty(), "and no room builds anything of them: %s" % [traces])
	map.discovery.learn("20", "east")
	var found: Dictionary = MapPresentation.boundary(map, overlay, "20", 2)
	check(bool(found["door"]) and str(found["kind"]) == "hedge", "Found, it is a door of growth in a hedge: %s" % [found])
	map.discovery.configure(map, {}, false)
	return "unfound: no trace (%s)" % ("none" if traces.is_empty() else ", ".join(traces))

## The middle of a leaf's mesh, in the world.
func middle(leaf: MeshInstance3D) -> Vector3:
	return leaf.global_transform * leaf.mesh.get_aabb().get_center()

## A leaf's bounds in the world.
func leaf_box(leaf: MeshInstance3D) -> AABB:
	return leaf.global_transform * leaf.mesh.get_aabb()

func label_text(view: MapRoomView, side: int) -> String:
	var frame: Node = view.wall_shells[side].get_node_or_null("DoorFrame")
	if frame == null:
		return ""
	for child: Node in frame.get_children():
		if child is Label3D:
			return (child as Label3D).text
	return ""
