# tier: map
extends "res://tests/test_support.gd"

# The ways up and down: what the words make of them, and how they are built and used.
#
#   ./run.sh --headless --script tests/stairs_smoke.gd
#   ./run.sh --headless --script tests/stairs_smoke.gd -- --map=/path/to/arda.xml
#
# - The kind of a way comes from the words of the two rooms it joins (the sentence that says the
#   way it goes counts most, the name more than the description), then the door's name, the
#   CLIMB flag and the terrain; both ends agree, and a hand's `ways` in the overlay wins.
# - Every kind is built inside its room: inside the floor it takes, clear of the walls and the
#   doorways, of the props and of where people stand; a way up reaches one storey and a way down
#   goes one storey down through a hole lined all round with a floor at the bottom, and the
#   ceiling opens over a way up.
# - With a map: every exit up and down is counted by kind and by where its kind came from, and
#   the same measures are taken over real rooms of every kind; the explorer's figure climbs out
#   of a ladder with the climbing clip and walks off stairs.
# - A room with a way up and a way down makes them one stairwell (WayRules.arrange()): in the fixture
#   rooms and, with a map, in 37199 (whose flight up and linked flight down overlapped) and in the first
#   real room whose two flights share a well side by side, both ways are built to fit as above, neither
#   into the other.

const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
## How many real ways of each kind and direction map_checks() builds and measures.
const SAMPLED: int = 3
## Real ways measured whatever the sample holds, by room and direction (when the map still has that way). 11145 (Dusty Cellar, a trapdoor up): on
## 2026-10-08 this room alone showed a wide crate standing in the trapdoor's landing (fixed by the crate kind's
## "widest"). 106703 (Creaking Boughs, a slope down from a tree's deck): the slab under its deck lay over the opening (FIX.879).
const KEPT: Dictionary = {"11145": "up", "106703": "down"}
const KNIGHT: String = "res://assets/creatures/meshy/players/Man_Warrior_Male_Meshy.glb"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, name: String, description: String, position: Array, exits: Dictionary = {},
		sundeath: String = "NO_SUNDEATH") -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]}, "exits": {}}
	for direction: String in exits:
		var spec: Variant = exits[direction]
		var target: String = str(spec) if not spec is Array else str(spec[0])
		var flags: Array = ["EXIT"]
		var door_name: String = ""
		if spec is Array:
			flags.append_array(spec[1])
			if spec.size() > 2:
				door_name = str(spec[2])
		entry["exits"][direction] = {"outgoing": [target], "door_name": door_name, "flags": flags,
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	# Made-up rooms, and the map's rooms on a catalogue of their own (map_checks(): no layout of the game's, so not the bake's records): the
	# rules themselves (the bake's mode). The figure on the map, loaded as the game loads it, reads the bake's records.
	WayRecords.use_rules(true)
	await word_checks()
	await geometry_checks()
	stepped_checks()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await map_checks(map_path)
	WayRecords.use_rules(false)
	if not map_path.is_empty():
		await figure_checks(map_path)
	if failed:
		end_test(1)
		return
	print("PASS: ways up and down are read from their words and built to fit, and climbed")
	end_test(0)

# --- The words -------------------------------------------------------------------------------

## Pairs of rooms, one over the other, each with the words of a kind of way, and what each way
## should come out as.
func word_checks() -> void:
	var catalogue := MapCatalogue.new()
	var pairs: Array[Array] = [
		# [kind wanted, terrain, lower name, lower words, upper name, upper words, exit flags, door name]
		["ladder", "INDOORS", "A Cellar", "A sturdy ladder leads up to the kitchen.", "Kitchen", "A dusty kitchen.", [], ""],
		["rope", "TUNNEL", "Bottom of a Shaft", "A knotted rope hangs down from the darkness above.", "Ledge", "A ledge.", [], ""],
		["rope_ladder", "FOREST", "Under the Mallorn", "A grey rope ladder leads up to the flet.", "Platform", "A wooden platform.", [], ""],
		["winding", "INDOORS", "Foot of the Tower", "A narrow spiral staircase winds up into the tower.", "Tower Room", "A round room.", [], ""],
		["stairs", "INDOORS", "Hall", "The hall is bare.", "Landing", "Broad stone stairs lead down to the hall below.", [], ""],
		["slope", "CAVERN", "Low Cave", "The tunnel slopes up steeply to the north.", "High Cave", "A cave.", [], ""],
		["trapdoor", "INDOORS", "Storeroom", "Sacks are piled here. A trapdoor is set in the ceiling.", "Loft", "A loft.", [], ""],
		["hole", "TUNNEL", "Burrow", "Roots hang here.", "Den", "A dark hole in the floor leads down.", [], ""],
		["tree", "FOREST", "Deep Forest", "Old trees stand close.", "Up in a Tree", "Leaves rustle.", [], ""],
		["climb", "MOUNTAINS", "Foot of a Cliff", "A sheer cliff rises above you.", "Ledge", "A windy ledge.", [], ""],
		# Nothing said: the door's name, the flag, the terrain.
		["hole", "HILLS", "A Hillside", "Grass.", "A Hilltop", "Grass.", ["DOOR"], "slab"],
		["trapdoor", "INDOORS", "A Room", "A plain room.", "An Attic", "Another room.", ["DOOR"], "hatch"],
		["trapdoor", "INDOORS", "A Quiet Room", "A plain room.", "An Upper Room", "Another room.", ["DOOR"], ""],
		["climb", "TUNNEL", "A Crawl", "A narrow way.", "A Crawl", "Another narrow way.", ["CLIMB"], ""],
		["tree", "FOREST", "Woods", "Trees.", "Woods", "More trees.", ["CLIMB"], ""],
		["stairs", "INDOORS", "Parlour", "Chairs.", "Bedroom", "A bed.", [], ""],
		["stairs", "CITY", "Street", "Cobbles.", "Balcony", "A balcony.", [], ""],
		["slope", "TUNNEL", "Passage", "Damp rock.", "Passage", "More damp rock.", [], ""],
		["tree", "FOREST", "Glade", "Grass.", "Glade", "Leaves.", [], ""],
		["slope", "FIELD", "Meadow", "Grass.", "Knoll", "A knoll.", [], ""],
	]
	for i: int in range(pairs.size()):
		var pair: Array = pairs[i]
		var lower: String = str(100 + 2 * i)
		var upper: String = str(101 + 2 * i)
		catalogue.index_room(room(lower, pair[1], pair[2], pair[3], [3 * i, 0, 0], {"up": [upper, pair[6], pair[7]]}))
		catalogue.index_room(room(upper, pair[1], pair[4], pair[5], [3 * i, 0, 1], {"down": [lower, pair[6], pair[7]]}))
	var overlay := MapOverlay.new()
	for i: int in range(pairs.size()):
		var lower: String = str(100 + 2 * i)
		var upper: String = str(101 + 2 * i)
		var below: Dictionary = RoomWays.way_of(catalogue, overlay, lower, "up")
		var above: Dictionary = RoomWays.way_of(catalogue, overlay, upper, "down")
		check(below["kind"] == pairs[i][0], "%s: the way up is a %s, not a %s (%s)" % [pairs[i][2], pairs[i][0], below["kind"], below["evidence"]])
		check(above["kind"] == below["kind"], "%s: both ends agree: %s and %s" % [pairs[i][2], below["kind"], above["kind"]])
		check(not str(below["evidence"]).is_empty(), "%s: the kind keeps its evidence" % pairs[i][2])
	check(RoomWays.way_of(catalogue, overlay, "100", "up")["origin"] == "words", "A ladder in the words is from the words")
	check(RoomWays.way_of(catalogue, overlay, "120", "up")["origin"] == "door", "A slab is from the door's name")
	check(RoomWays.way_of(catalogue, overlay, "126", "up")["origin"] == "flag", "A CLIMB exit is from its flag")
	check(RoomWays.way_of(catalogue, overlay, "130", "up")["origin"] == "terrain", "A parlour's stairs are the terrain's")
	check(RoomWays.way_of(catalogue, overlay, "100", "up")["material"] == "wood", "A ladder is wood")
	check(RoomWays.way_of(catalogue, overlay, "108", "up")["material"] == "stone", "Stone stairs are stone")
	check(RoomWays.way_of(catalogue, overlay, "106", "up")["material"] == "wood", "A tower's stairs in a house are wood")
	# A hand's word wins, at either end, and the editor's field is part of the schema.
	check(OverlaySchema.patch_error({"ways": {"up": "rope"}}).is_empty(), "An overlay may say what a way is")
	check(not OverlaySchema.patch_error({"ways": {"up": "escalator"}}).is_empty(), "but only as one of the kinds")
	check(not OverlaySchema.patch_error({"ways": {"north": "rope"}}).is_empty(), "and only for up and down")
	overlay.set_room_entry("130", {"ways": {"up": "rope"}})
	var hand: Dictionary = RoomWays.way_of(catalogue, overlay, "130", "up")
	check(hand["kind"] == "rope" and hand["origin"] == "hand" and hand["said"] == "stairs",
		"A hand makes the parlour's stairs a rope, and the words' stairs are still known: %s" % hand)
	check(RoomWays.way_of(catalogue, overlay, "131", "down")["kind"] == "rope", "and the room above comes down the same rope")
	var places: Dictionary = RoomLayout.resolve(catalogue, overlay, "130", ["up"])
	check(places["exit:up"]["way"] == "rope" and places["exit:up"]["way_origin"] == "hand", "The room's place for its way carries the kind and its origin")
	await process_frame

# --- The building --------------------------------------------------------------------------------

## Every kind, up and down, in rooms walled by the kit, in a building and in a cave, each checked for
## fit; and ceilings on, to see each way up go through its opening.
func geometry_checks() -> void:
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var index: int = 0
	var ids: Array[String] = []
	for terrain: String in ["INDOORS", "TUNNEL"]:
		for kind: String in RoomWays.KINDS:
			# A room with a way up and a way down, walled on every side, the kinds set by hand. The names name a built thing
			# ("room", PlaceFloor.BUILT_NAME): an INDOORS room called "Middle" is a natural place, MOUNTAINS, since the review of
			# 2026-10-18 (PlaceFloor), and the fixture would stand on rock.
			var x: int = index * 3
			var middle: String = str(1000 + index * 3)
			var over: String = str(1001 + index * 3)
			var under: String = str(1002 + index * 3)
			catalogue.index_room(room(middle, terrain, "Middle Room", "A plain chamber.", [x, 0, 0], {"up": over, "down": under}))
			catalogue.index_room(room(over, terrain, "Upper Room", "A plain chamber.", [x, 0, 1], {"down": middle}))
			catalogue.index_room(room(under, terrain, "Lower Room", "A plain chamber.", [x, 0, -1], {"up": middle}))
			overlay.set_room_entry(middle, {"ways": {"up": kind, "down": kind}})
			ids.append(middle)
			index += 1
	var window := MapWindow.new()
	window.radius = 1
	root.add_child(window)
	window.configure(catalogue, overlay, ids[0])
	for id: String in ids:
		if not window.views.has(id):
			window.create_room(id)
	window.update_boundaries()
	window.roofing.set_ceilings(true)
	var worst: Dictionary = {}
	var wells: Dictionary = {}
	for id: String in ids:
		var view: MapRoomView = window.views[id]
		var joined: String = str(view.anchors["exit:up"].get("joined", "")) if bool(view.anchors["exit:up"].get("well", false)) \
			else str(view.anchors["exit:down"].get("joined", "")) if bool(view.anchors["exit:down"].get("well", false)) else "apart"
		wells[str(view.anchors["exit:up"]["way"]) + " " + view.terrain] = joined
		for direction: String in ["up", "down"]:
			var found: Dictionary = measure_way(view, direction)
			var kind: String = str(view.anchors["exit:" + direction]["way"])
			check(bool(found["fits"]), "%s %s in %s: %s" % [kind, direction, view.terrain, found])
			worst[kind + " " + direction + " " + view.terrain] = found["summary"]
	# FIX.47: a soft light from above over each built way in a room with no light of its own (MapRoomView.
	# build_way_fills()): in the rooms under rock, one a way; none in the roofed rooms, which have a lamp; none in a
	# room under rock with no way. It is the carried light's: out until MapLighting gives it its share.
	var alone := "1999"
	catalogue.index_room(room(alone, "TUNNEL", "Alone", "A plain chamber.", [-6, 0, 0]))
	window.create_room(alone)
	var fills: Dictionary = {"dark": 0, "dark ways": 0, "lit": 0, "lit ways": 0}
	var bare: Array[String] = []
	for id: String in ids:
		var view: MapRoomView = window.views[id]
		var found: Array = view.find_children(MapRoomView.WAY_FILL + "*", "SpotLight3D", false, false)
		var dark: bool = view.sky == RoomSky.UNDERGROUND
		fills["dark" if dark else "lit"] += found.size()
		# A way with nothing built of it (a kind drawn by its mark alone) has nothing to light.
		for direction: String in view.vertical_exits:
			var frame: Node3D = view.stair_frames.get(direction)
			if frame != null and frame.find_children("*", "MeshInstance3D", true, false).any(func(piece: Node) -> bool: return (piece as MeshInstance3D).mesh != null):
				fills["dark ways" if dark else "lit ways"] += 1
			elif dark:
				bare.append("%s %s" % [view.anchors["exit:" + direction].get("way", ""), direction])
		for light: Node in found:
			check(bool(light.get_meta("carried", false)) and light.is_in_group(RenderLayers.LAMP_GROUP) and (light as Light3D).light_energy == 0.0
				and not (light as Light3D).shadow_enabled and float(light.get_meta("energy", 0.0)) > 0.0,
				"%s's %s is the carried light's, out until it is given its share, with no shadow" % [id, light.name])
	print("Way fills: ", fills, "; ways under rock with nothing built: ", bare)
	check(int(fills["dark"]) == int(fills["dark ways"]) and int(fills["dark ways"]) > 0,
		"Every built way in a room under rock has its fill from above: %s" % [fills])
	check(int(fills["lit"]) == 0 and int(fills["lit ways"]) > 0, "No way in a room with a lamp of its own has one: %s" % [fills])
	check(window.views.has(alone) and window.views[alone].find_children(MapRoomView.WAY_FILL + "*", "SpotLight3D", false, false).is_empty(),
		"A room under rock with no way has none")
	print("Fixture ways: ", worst)
	print("Fixture rooms' two ways, one well or apart: ", wells)
	check(str(wells.get("stairs INDOORS", "")) in ["beside", "turned", "end for end"],
		"A room's flight up and flight down share one stairwell: %s" % wells.get("stairs INDOORS", ""))
	window.queue_free()
	await process_frame

## Stair models in place of built ways (RoomWaysBuilder.chosen_model(), the Meshy stairs of 2026-10-06/07): which ways
## have models, how one is picked (the same for the same room every time, varied across rooms, by the room's words and
## the way's size), and how it is fitted (the way's reach tall, the built footprint, its first tread where the built
## stair's is, a flight rising to the back).
func stair_model_checks() -> void:
	var spirals: Array[String] = NatureKit.way_pieces("winding", "stone")
	var flights: Array[String] = NatureKit.way_pieces("stairs", "stone")
	check(spirals.size() == 1 and NatureKit.way_pieces("winding", "wood").is_empty(),
		"A stone winding stair has a model, a wooden one stays built: %s" % str(spirals))
	check(flights.size() >= 4 and NatureKit.way_pieces("stairs", "wood").size() >= 2,
		"Stone flights have several models, wooden ones two or more: %s, %s" % [str(flights), str(NatureKit.way_pieces("stairs", "wood"))])
	var h: float = Grid.LEVEL_HEIGHT
	var size: Vector2 = RoomWays.SIZES["stairs"]
	# The pick: plain words take the untagged and the `anywhere` models, mossy words the mossy ones; a flight too gentle
	# for a whole storey (the overgrown one) only where the way climbs less; the same seed always the same model.
	var plain_seen: Dictionary = {}
	var moss_seen: Dictionary = {}
	for i: int in range(60):
		plain_seen[RoomWaysBuilder.pick_model(flights, "stairs", h, size, "a dusty hall.", "room%d|up" % i)] = true
		moss_seen[RoomWaysBuilder.pick_model(flights, "stairs", h, size, "moss-covered steps climb.", "room%d|up" % i)] = true
	check(plain_seen.size() >= 2 and not plain_seen.has(""), "Plain rooms vary among the plain flights: %s" % str(plain_seen.keys()))
	var mossy: bool = true
	for piece: String in moss_seen:
		mossy = mossy and "moss" in str((NatureKit.entry_of(piece).get("way", {}) as Dictionary).get("tags", []))
	check(moss_seen.size() >= 2 and mossy, "Mossy rooms take the mossy flights: %s" % str(moss_seen.keys()))
	check(not moss_seen.has("stair_flight_overgrown")
		and RoomWaysBuilder.pick_model(["stair_flight_overgrown"], "stairs", h * 0.4, size, "overgrown", "a|up") == "stair_flight_overgrown",
		"and the gentle overgrown flight only where the way climbs less")
	check(RoomWaysBuilder.pick_model(flights, "stairs", h, size, "a dusty hall.", "room7|up")
		== RoomWaysBuilder.pick_model(flights, "stairs", h, size, "a dusty hall.", "room7|up"), "The same room keeps its stair")
	# A model stands in for the built steps where the anchor carries it.
	for kind: String in ["winding", "stairs"]:
		var piece: String = spirals[0] if kind == "winding" else flights[0]
		var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(mesher, kind, "up", RoomWays.SIZES[kind], "stone", "stone", false, {"way": kind, "way_model": piece})
		check(mesher.model == piece and mesher.steps >= 8, "A %s with a model is the model, not built steps: %s, %d" % [kind, mesher.model, mesher.steps])
	for direction: String in ["up", "down"]:
		var up: bool = direction == "up"
		var node: MeshInstance3D = RoomWaysBuilder.way_model(spirals[0], up, h, RoomWays.SIZES["winding"])
		var box: AABB = node.transform * node.mesh.get_aabb()
		check(absf(box.size.y - h) < 0.05 and absf(box.position.y - (0.0 if up else -h)) < 0.05,
			"The spiral stands the way's reach, %s from the floor: %s" % [direction, str(box)])
		check(box.size.x > 2.6 and box.size.x < 3.4 and box.size.z > 2.6 and box.size.z < 3.4,
			"and about the built steps' width across: %s" % str(box.size))
		check(towards(node, box, up, 0.75).normalized().dot(Vector2(0.0, -1.0)) > 0.9,
			"its %s end towards -Z" % ["lowest" if up else "highest"])
		for piece: String in flights:
			var flight: MeshInstance3D = RoomWaysBuilder.way_model(piece, up, h, size)
			var fbox: AABB = flight.transform * flight.mesh.get_aabb()
			check(absf(fbox.size.y - h) < 0.05 and absf(fbox.size.x - (size.x - 0.2)) < 0.05 and absf(fbox.size.z - size.y) < 0.05,
				"The flight %s %s fills the built footprint and the reach: %s" % [piece, direction, str(fbox.size)])
			# Its high end: the top slice's middle at the back (+Z) going up; going down, the low end at the back.
			# Its high end (a solid flight's base spans its whole length, so only the top tells): at the back going up, at
			# the front going down, where the way starts from the floor.
			var high: Vector2 = towards(flight, fbox, false, 0.0)
			check(high.y > 0.3 if up else high.y < -0.3, "and %s to the back: its high end at %s" % ["rises" if up else "falls", str(high)])
			flight.free()
		node.free()

## The middle (x, z) of a model's vertices in its lowest twelfth (`low`) or its highest, beyond `reach` from the axis.
func towards(node: MeshInstance3D, box: AABB, low: bool, reach: float) -> Vector2:
	var sum := Vector2.ZERO
	var count: int = 0
	for surface: int in range(node.mesh.get_surface_count()):
		for vertex: Vector3 in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var at: Vector3 = node.transform * vertex
			var share: float = (at.y - box.position.y) / box.size.y
			if (share < 1.0 / 12.0 if low else share > 11.0 / 12.0) and Vector2(at.x, at.z).length() > reach:
				sum += Vector2(at.x, at.z)
				count += 1
	return sum / maxf(count, 1)

## FIX.47: a way of the stair kind is built as steps, never as a bare wedge or a bare opening. A flight, a winding
## stair, and a slope or a hole in a built place ("stone", RoomWaysBuilder.hewn()) and a slope in a worked tunnel have
## steps going up, and going down
## steps inside the opening; a flight's opening, and a hole's, has an edge (a kerb, a rail or a lip of stones). A slope
## in natural rock or earth stays a ramp.
func stepped_checks() -> void:
	var cases: Array = [["stairs", "stone"], ["stairs", "wood"], ["winding", "stone"], ["winding", "wood"],
		["slope", "stone"], ["hole", "stone"]]
	for case: Array in cases:
		var kind: String = case[0]
		var material: String = case[1]
		for direction: String in ["up", "down"]:
			var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
			RoomWaysBuilder.shape(mesher, kind, direction, RoomWays.SIZES[kind], material, "stone", false, {"way": kind})
			check(mesher.steps >= 8 and mesher.ramps == 0, "A %s %s of %s is built as steps, not a bare wedge: %d steps, %d ramps"
				% [kind, direction, material, mesher.steps, mesher.ramps])
			if direction == "down" and kind != "winding":
				check(mesher.edges > 0, "The opening of a %s down of %s has an edge round it" % [kind, material])
	stair_model_checks()
	# A worked slope (RoomWays.worked(), the user 2026-10-04: "by the words and by the zone - in cities or buildings etc,
	# stairs"): steps where the words say so or a city is at either end; a bare tunnel keeps its ramp.
	var catalogue := MapCatalogue.new()
	var plain: Array[String] = ["Plain rock and a floor."]
	var carved: Array[String] = ["Steps are carved into the rock here, leading up."]
	for spec: Array in [["1", "TUNNEL", [0, 0, 0], {"up": "2"}, plain], ["2", "TUNNEL", [0, 0, 1], {"down": "1"}, plain],
			["3", "TUNNEL", [5, 0, 0], {"up": "4"}, carved], ["4", "TUNNEL", [5, 0, 1], {"down": "3"}, plain],
			["5", "TUNNEL", [9, 0, 0], {"up": "6"}, plain], ["6", "CITY", [9, 0, 1], {"down": "5"}, plain],
			["7", "ROAD", [14, 0, 0], {"up": "8"}, plain], ["8", "FIELD", [14, 0, 1], {"down": "7"}, plain],
			["9", "FIELD", [19, 0, 0], {"up": "10"}, plain], ["10", "FIELD", [19, 0, 1], {"down": "9"}, plain],
			["11", "FIELD", [24, 0, 0], {"up": "12"}, plain], ["12", "FIELD", [24, 0, 1], {"down": "11"}, plain]]:
		var exits: Dictionary = {}
		for direction: String in spec[3]:
			var flags: Array = ["EXIT", "ROAD"] if spec[0] == "11" else ["EXIT"]
			exits[direction] = {"flags": flags, "outgoing": [str(spec[3][direction])], "door_name": "", "door_flags": [], "fields": {}}
		catalogue.index_room({"room_id": spec[0], "server_id": "", "name": "Room " + str(spec[0]), "attributes": {},
			"map_position_enu": spec[2], "fields": {"terrain": [spec[1]], "description": spec[4], "sundeath": ["NO_SUNDEATH"]},
			"exits": exits})
	check(not RoomWays.worked(catalogue, "1", "up"), "a slope in a bare tunnel is not worked: it stays a ramp")
	check(RoomWays.worked(catalogue, "3", "up"), "a slope whose words say carved steps is worked")
	check(RoomWays.worked(catalogue, "5", "up"), "a slope up into a city is worked")
	# FIX.290 (the user at 3991 Road inside the Walls: "Why are we using this brick, if we have better stairs?"): a slope on a road
	# room or along an exit marked ROAD is steps; a slope over open fields stays a ramp, the way kit's, never the bare wedge
	check(RoomWays.worked(catalogue, "7", "up"), "a slope up from a road room is worked")
	check(RoomWays.worked(catalogue, "11", "up"), "a slope along an exit marked ROAD is worked")
	check(not RoomWays.worked(catalogue, "9", "up"), "a slope over open fields is not worked")
	check(RoomWaysBuilder.model_kind("slope", "stone") == "stairs" and RoomWaysBuilder.model_kind("slope", "earth") == "slope",
		"a worked slope takes the stair models, a natural one the ramps")
	check(RoomWaysBuilder.model_material("slope", "earth") == "rock" and RoomWaysBuilder.model_material("slope", "rock") == "rock",
		"a natural slope of earth or rock takes the kit's ramp of rock")
	var ramps: Array[String] = NatureKit.way_pieces("slope", "rock")
	if not ramps.is_empty():
		check(not RoomWaysBuilder.pick_model(ramps, "slope", 4.6, RoomWays.SIZES["slope"], "a field of grass", "x|up").is_empty(),
			"a natural slope whose words name no loose rock still gets the kit's ramp (no bare wedge)")
	var worked_slope := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	RoomWaysBuilder.shape(worked_slope, "slope", "up", RoomWays.SIZES["slope"], "stone", "rock", false, {"way": "slope"})
	check(worked_slope.steps >= 8 and worked_slope.ramps == 0, "and a worked slope, stone, is built as steps")
	var tunnel_city: Array[String] = ["TUNNEL", "CITY"]
	var tunnel_only: Array[String] = ["TUNNEL"]
	check(RoomWays.material_for("slope", "", tunnel_city) == "stone" and RoomWays.material_for("slope", "", tunnel_only) == "rock",
		"a slope between a tunnel and a city is worked stone, one in a bare tunnel rock: %s, %s"
		% [RoomWays.material_for("slope", "", tunnel_city), RoomWays.material_for("slope", "", tunnel_only)])
	for material: String in ["rock", "earth"]:
		var natural := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		RoomWaysBuilder.shape(natural, "slope", "up", RoomWays.SIZES["slope"], material, "rock", false, {"way": "slope"})
		check(natural.ramps == 1 and natural.steps == 0, "A slope of %s stays a ramp" % material)

## Measures one way of a built room: whether its pieces keep inside their footprint and the room,
## clear of the walls and the doorways, of the props and of where people stand, reach a storey, and
## are lined (down) or opened over (up). {"fits": bool, "summary": short text, and the numbers}.
func measure_way(view: MapRoomView, direction: String) -> Dictionary:
	var result: Dictionary = {"fits": true}
	var problems: PackedStringArray = []
	var anchor: Dictionary = view.anchors["exit:" + direction]
	var node: Node3D = view.get_node_or_null("Ground/" + ("Ascent" if direction == "up" else "Descent") + "/Pieces/Way")
	# A hidden way down not yet found is built whole and hidden under its cover (RoomExits.hidden_down(), cover_until_found(); 101290's
	# rock, 101155's slab, 105635's treebark): it is measured as it stands once found (door_ways_down_smoke holds the hiding).
	var descent: Node3D = view.get_node_or_null("Ground/Descent")
	if direction == "down" and descent != null and not descent.visible:
		descent.visible = true
	# The upper end of a facing pair, or either end of a flat one, is drawn as its arrow alone (RoomWays.arrow_only(),
	# since the facing ways, 11487c32d): the partner's one flight is the way, here nothing is built and no hole is cut.
	# 100835 Small Cavern's slope down is one (FIX.177).
	# A way to a room beside is a way over the ground (GroundWays, part E): drawn once, by the room at the pair's lower end, as a
	# "GroundWay" in its ground; the other end builds nothing of it. Its ends, aim and top are ways_ends_smoke's.
	if anchor.has("ground_way"):
		var drawn: bool = bool(anchor.get("drawn_here", false))
		var built: bool = view.find_child("GroundWay", true, false) != null
		var ok: bool = built if drawn else true
		return {"fits": ok, "summary": ("a way over the ground, drawn here" if built else "a way over the ground, drawn here but not built") if drawn
			else "a way over the ground, drawn by %s" % anchor.get("to", "?"), "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	if RoomWays.arrow_only(anchor):
		var bare_arrow: bool = node == null and not RoomExits.stair_hole(view).has_area()
		return {"fits": bare_arrow, "summary": "the arrow alone, facing %s" % anchor.get("facing_to", "?") if bare_arrow
			else "the arrow alone, but something is built or cut", "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	if node == null:
		return {"fits": false, "summary": "no way built", "problems": ["no way built"], "wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	# Open water, between a river and the bottom of it, is swum through: nothing is built, and no hole
	# is cut in the water over it.
	if str(anchor.get("way", "")) == "water":
		var bare: bool = boxes_under(view, node).is_empty() and not RoomExits.stair_hole(view).has_area()
		return {"fits": bare, "summary": "open water, nothing built" if bare else "open water, but something is built or cut",
			"wall_gap": -1.0, "prop_gap": -1.0, "spot_gap": -1.0}
	var box: AABB = boxed(view, node)
	var rect: Rect2 = RoomLayout.stairwell_rect(direction, anchor)
	var h: float = Grid.LEVEL_HEIGHT
	# A ruin that is the way (RoomWaysBuilder.way_head()) stands on the floor as large as the room lets it: measured as
	# itself, inside the room and clear of its walls, props and people, with no storey to reach and no hole to line.
	var ruin: bool = node.find_child("WayHead", true, false) != null
	# What props keep clear of is the way's own footprint (RoomExits.in_stairwell()); a ruin is drawn past it, as large as the
	# room lets it, before the props are laid, so props are held to the footprint only (FIX.331: 101155's rubble, a baked reading
	# prop, lies on the ruin's far reach and not in the well).
	var well: Rect2 = rect
	var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if ruin:
		rect = flat
	# Inside the floor it takes, and inside the room: its footprint and the opening it cuts with the stones on its rim (WayMouth.REACH past
	# the record's opening).
	var drawn: Rect2 = rect
	if not ruin:
		if direction == "down":
			drawn = drawn.merge(RoomLayout.hole_rect(anchor).grow(RoomWays.OPENING_MARGIN + WayMouth.REACH))
	if not drawn.grow(0.15).encloses(flat):
		problems.append("outside its footprint %s by %s" % [rect, flat])
	# A way down's mouth (its ring and the stones on it) may lie over the room's edge by its reach (WayMouth.REACH) where the opening is cut
	# by the side (101290 Twisted Brush, 101960 Marked Grassland): the land goes on there. Its pieces stay in the room (the footprint, above).
	if not Rect2(-8, -8, 16, 16).grow(WayMouth.REACH if direction == "down" and not ruin else 0.0).encloses(flat):
		problems.append("outside the room %s" % flat)
	# One storey.
	if not ruin and direction == "up" and (box.end.y < h - 0.25 or box.end.y > h + 0.05):
		problems.append("reaches %.2f, not a storey" % box.end.y)
	if not ruin and direction == "down" and absf(box.position.y + h) > 0.1:
		problems.append("goes down to %.2f, not a storey" % box.position.y)
	# Clear of the walls and doorways: nearest approach of the footprint to any wall piece.
	var nearest_wall: float = INF
	for side: int in range(view.wall_groups.size()):
		for wall: AABB in boxes_under(view, view.wall_groups[side]):
			var wall_flat := Rect2(wall.position.x, wall.position.z, wall.size.x, wall.size.z)
			var overlap: Rect2 = wall_flat.intersection(rect)
			if overlap.has_area() and minf(overlap.size.x, overlap.size.y) > 0.05 and wall.end.y > 0.1:
				problems.append("into a wall piece on the %s by %.2f (%s)" % [Grid.SIDES[side], minf(overlap.size.x, overlap.size.y), wall_flat])
			nearest_wall = minf(nearest_wall, rect_gap(rect, wall_flat))
		for frame: AABB in boxes_under(view, view.wall_shells[side].get_node_or_null("DoorFrame")):
			if Rect2(frame.position.x, frame.position.z, frame.size.x, frame.size.z).intersection(rect).has_area():
				problems.append("into the doorway on the %s" % Grid.SIDES[side])
	result["wall_gap"] = snappedf(nearest_wall, 0.01)
	# Clear of the props.
	var props: Node = view.get_node_or_null("Props")
	var nearest_prop: float = INF
	if props != null:
		for prop: Node in props.get_children():
			# A bridge's deck spans the whole room; the way stands on it like everything else.
			var item: String = str(prop.get_meta("item", ""))
			if not item.is_empty() and MapOverlay.is_span(RoomProps.kind_of(OverlaySchema.item_name(item))):
				continue
			if prop is Node3D:
				var piece: AABB = boxed(view, prop as Node3D)
				var prop_flat := Rect2(piece.position.x, piece.position.z, piece.size.x, piece.size.z)
				if prop_flat.intersection(well).has_area() and minf(prop_flat.intersection(well).size.x, prop_flat.intersection(well).size.y) > 0.05:
					problems.append("into the prop %s" % prop.name)
				nearest_prop = minf(nearest_prop, rect_gap(well, prop_flat))
	result["prop_gap"] = snappedf(nearest_prop, 0.01) if nearest_prop != INF else -1.0
	# Clear of where people stand: the player's spot for every way in, the crowd's middle, and the
	# doorways' approaches.
	var nearest_spot: float = INF
	var spots: Array[Vector2] = [Vector2.ZERO]
	for offset: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
		spots.append(offset)
	for spot: String in RoomLayout.SPOTS:
		if view.anchors.has("spot:" + spot):
			var at: Vector3 = RoomLayout.point(view.anchors["spot:" + spot])
			spots.append(Vector2(at.x, at.z))
	for other: String in ["up", "down"]:
		if other != direction and view.anchors.has("exit:" + other):
			var off: Vector3 = RoomWays.in_room(other, view.anchors["exit:" + other], RoomWays.mouth(view.anchors["exit:" + other]))
			var inward: Vector3 = -off
			inward.y = 0.0
			var stand: Vector3 = off + inward.normalized() * minf(3.5, inward.length())
			spots.append(Vector2(stand.x, stand.z))
			# A winding stair, a ladder or a rope going on up from where the way down goes down is one well
			# (RoomWays.well_places(), "post"): the two stand in one place and one frame, and are one way.
			var other_anchor: Dictionary = view.anchors["exit:" + other]
			var one_well: bool = bool(anchor.get("well", false)) and bool(other_anchor.get("well", false)) \
				and OverlayIO.same(anchor["at"], other_anchor["at"]) and is_zero_approx(wrapf(RoomLayout.exit_turn(direction, anchor)
					- RoomLayout.exit_turn(other, other_anchor), -PI, PI))
			if not one_well and rect.intersects(RoomLayout.stairwell_rect(other, other_anchor)):
				problems.append("into the way %s" % other)
	var stood_on: Array[Vector2] = []
	for spot: Vector2 in spots:
		var gap: float = rect_gap(rect, Rect2(spot - Vector2(0.45, 0.45), Vector2(0.9, 0.9)))
		nearest_spot = minf(nearest_spot, gap)
		if gap <= 0.0:
			stood_on.append(spot)
	if nearest_spot <= 0.0:
		problems.append("where people stand %s, in %s" % [stood_on, rect])
	result["spot_gap"] = snappedf(nearest_spot, 0.01)
	# Lined, or opened over.
	var faces: PackedVector3Array = faces_of(view, node)
	if ruin:
		pass
	elif direction == "down":
		var cut: Rect2 = RoomLayout.hole_rect(anchor)
		var middle: Vector2 = cut.get_center()
		var open: int = 0
		for dir: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			if not hits(faces, Vector3(middle.x, -h * 0.6, middle.y), dir, 8.0):
				open += 1
		for u: float in [0.2, 0.5, 0.8]:
			for v: float in [0.2, 0.5, 0.8]:
				var at := Vector2(cut.position.x + cut.size.x * u, cut.position.y + cut.size.y * v)
				if not hits(faces, Vector3(at.x, -0.05, at.y), Vector3.DOWN, h + 1.0):
					open += 1
		if open > 0:
			problems.append("%d looks into the void from the hole" % open)
		# Nothing of the room's own floor lies over the opening: its floor, the slab under it, a tree's deck (FIX.879: 106703 Creaking
		# Boughs, the slab under its deck filled the deck's opening with a flat pale square).
		for piece: Node in view.find_children("*", "MeshInstance3D", true, false):
			if not str(piece.name) in ["TerrainSurface", "Terrace", "Deck"] or not (piece as MeshInstance3D).is_visible_in_tree():
				continue
			var into: Transform3D = view.global_transform.affine_inverse() * (piece as MeshInstance3D).global_transform
			var floor_faces := PackedVector3Array()
			for point: Vector3 in (piece as MeshInstance3D).mesh.get_faces():
				floor_faces.append(into * point)
			if hits(floor_faces, Vector3(middle.x, 1.0, middle.y), Vector3.DOWN, 1.5):
				problems.append("the floor's %s lies over the opening" % piece.name)
		result["hole"] = cut
	elif view.ceiling != null and view.ceiling.visible:
		var opening: Rect2 = RoomCeiling.opening_for(rect)
		if not opening.grow(0.05).encloses(flat):
			problems.append("goes up through the ceiling, not its opening %s" % opening)
	result["problems"] = problems
	result["fits"] = problems.is_empty()
	result["summary"] = "walls %.2f props %.2f spots %.2f top %.2f bottom %.2f%s" % [nearest_wall, nearest_prop if nearest_prop != INF else -1.0,
		nearest_spot, box.end.y, box.position.y, "" if problems.is_empty() else " " + ", ".join(problems)]
	return result

## The gap between two rectangles of floor, 0 where they touch or overlap.
static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dz: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dz).length()

## What the visible meshes under `node` fill, in the room's frame.
static func boxed(view: MapRoomView, node: Node3D) -> AABB:
	var result := AABB()
	var first: bool = true
	for piece: AABB in boxes_under(view, node):
		result = piece if first else result.merge(piece)
		first = false
	return result

static func boxes_under(view: MapRoomView, node: Node) -> Array[AABB]:
	var result: Array[AABB] = []
	if node == null:
		return result
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for child: Node in meshes:
		var mesh: MeshInstance3D = child
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		result.append(view.global_transform.affine_inverse() * (mesh.global_transform * mesh.get_aabb()))
	return result

## Every triangle of the meshes under `node`, in the room's frame.
static func faces_of(view: MapRoomView, node: Node3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child
		var into: Transform3D = view.global_transform.affine_inverse() * mesh.global_transform
		for point: Vector3 in mesh.mesh.get_faces():
			result.append(into * point)
	return result

static func hits(faces: PackedVector3Array, from: Vector3, direction: Vector3, reach: float) -> bool:
	for i: int in range(0, faces.size(), 3):
		var at: Variant = Geometry3D.ray_intersects_triangle(from, direction, faces[i], faces[i + 1], faces[i + 2])
		if at != null and from.distance_to(at) <= reach:
			return true
	return false

# --- The map -----------------------------------------------------------------------------------

func map_checks(map_path: String) -> void:
	var world := MapCatalogue.new()
	check(world.load_map(map_path), world.error)
	var visuals := MapOverlay.new()
	visuals.seeding = RoomSeeding.seeded_items
	check(OverlayIO.load_files(visuals, MapOverlay.DEFAULTS, world), visuals.error)
	var counts: Dictionary = {}
	var origins: Dictionary = {}
	var samples: Dictionary = {}
	var total: int = 0
	var disagree: int = 0
	var ids: Array = world.rooms.keys()
	ids.sort()
	for id: String in ids:
		for direction: String in ["up", "down"]:
			if not MapPresentation.visible_exit(world.rooms[id]["exits"].get(direction, {})):
				continue
			total += 1
			var way: Dictionary = RoomWays.way_of(world, visuals, id, direction)
			var kind: String = way["kind"]
			counts[kind] = int(counts.get(kind, 0)) + 1
			origins[str(way["origin"])] = int(origins.get(str(way["origin"]), 0)) + 1
			var key: String = kind + " " + direction
			if not samples.has(key):
				samples[key] = []
			# Three of each kind and direction (six until 2026-10-08: the kinds' fit is the fixtures' matter above, the
			# real rooms are a sample of what the map does to them), and the rooms KEPT names whatever the count.
			if ((samples[key] as Array).size() < SAMPLED and int(id) % 5 == 0) or KEPT.get(id, "") == direction:
				if id not in (samples[key] as Array):
					samples[key].append(id)
			var other: String = RoomWays.far_end(world, id, direction)
			var back: String = MapPresentation.opposite(direction)
			if not other.is_empty() and MapPresentation.visible_exit(world.rooms[other]["exits"].get(back, {})) \
					and id in world.rooms[other]["exits"][back]["outgoing"]:
				if RoomWays.way_of(world, visuals, other, back)["kind"] != kind:
					disagree += 1
	print("Ways up and down on the map: %d; by kind %s; by origin %s; ends disagreeing %d" % [total, counts, origins, disagree])
	for kind: String in RoomWays.KINDS:
		# a kind only a way over the ground draws (RoomWays.OWN_KIND, the hand's "ledge", FIX.246 step 6) is another kind in its
		# own room, so way_of() never names it: zigzag_ledge_smoke guards it
		if RoomWays.OWN_KIND.has(kind):
			continue
		check(int(counts.get(kind, 0)) > 0, "Some way on the map is a %s" % kind)
	check(disagree * 100 < total, "The two ends of a way agree nearly always: %d of %d do not" % [disagree, total])
	# Real rooms of every kind, built as the explorer builds them.
	var measured: int = 0
	var sampled: int = 0
	var worst: Dictionary = {"wall_gap": INF, "prop_gap": INF, "spot_gap": INF}
	var keys: Array = samples.keys()
	keys.sort()
	for key: String in keys:
		for id: String in samples[key]:
			var direction: String = key.get_slice(" ", 1)
			var window := MapWindow.new()
			window.radius = 1
			root.add_child(window)
			window.configure(world, visuals, id)
			window.build_all_pending()
			window.update_boundaries()
			if world.rooms[id]["exits"].has("up") or world.rooms[id]["exits"].has("down"):
				window.roofing.set_ceilings(true)
			var view: MapRoomView = window.views[id]
			sampled += 1
			# A sampled way without its anchor was skipped without a word until 2026-10-08.
			check(view.anchors.has("exit:" + direction), "Room %s (%s) %s has its way's anchor" % [id, world.rooms[id]["name"], key])
			if view.anchors.has("exit:" + direction):
				var found: Dictionary = measure_way(view, direction)
				measured += 1
				check(bool(found["fits"]), "Room %s (%s) %s %s: %s" % [id, world.rooms[id]["name"], key, view.terrain, found["summary"]])
				for gap: String in ["wall_gap", "prop_gap", "spot_gap"]:
					if float(found[gap]) >= 0.0:
						worst[gap] = minf(float(worst[gap]), float(found[gap]))
			window.queue_free()
			await process_frame
	check(measured == sampled and measured > 0, "Every sampled way was measured: %d of %d" % [measured, sampled])
	print("Measured %d real ways; the nearest any came to a wall %.2f, a prop %.2f, a person's spot %.2f" % [
		measured, worst["wall_gap"], worst["prop_gap"], worst["spot_gap"]])
	# Rooms with a way up and a way down: 37199, and the first whose two flights share one well side by side.
	# Since the facing ways (11487c32d) a way whose partner stands in the same frame, not stacked, faces it and joins no
	# well (WayRules.well_joiner() leaves "facing" out): on adra.xml of 2026-09-20, 81 of the 82 rooms with two flights
	# face both partners and the last (4000) has one way placed otherwise, so no real room's two flights share a well any
	# more. The well is the fixture rooms' matter (above); here the first real room with one is measured where there is
	# one, and every room's two flights are counted (FIX.177; until 11487c32d one was required).
	var shared: String = ""
	var flights: int = 0
	var facing: int = 0
	for id: String in ids:
		var exits: Dictionary = world.rooms[id]["exits"]
		if not (MapPresentation.visible_exit(exits.get("up", {})) and MapPresentation.visible_exit(exits.get("down", {}))):
			continue
		var two: Dictionary = RoomLayout.resolve(world, visuals, id, ["up", "down"])
		if not (str(two["exit:up"]["way"]) == "stairs" and str(two["exit:down"]["way"]) == "stairs"):
			continue
		flights += 1
		if str(two["exit:up"]["placed_by"]) == "facing" and str(two["exit:down"]["placed_by"]) == "facing":
			facing += 1
		if shared.is_empty() and bool(two["exit:up"].get("well", false)) \
				and str(two["exit:up"].get("joined", two["exit:down"].get("joined", ""))) != "post":
			shared = id
	print("Real rooms with two flights: %d, facing both partners %d; the first sharing one well: %s" % [flights, facing,
		shared if not shared.is_empty() else "none"])
	check(flights > 0 and (not shared.is_empty() or facing > 0), "Some real room's two flights share one well or face their partners (%d rooms, %d facing)" % [
		flights, facing])
	for id: String in ["37199", shared]:
		if id.is_empty() or not world.rooms.has(id):
			continue
		var window := MapWindow.new()
		window.radius = 1
		root.add_child(window)
		window.configure(world, visuals, id)
		window.build_all_pending()
		window.update_boundaries()
		window.roofing.set_ceilings(true)
		var view: MapRoomView = window.views[id]
		for direction: String in ["up", "down"]:
			var found: Dictionary = measure_way(view, direction)
			var anchor: Dictionary = view.anchors["exit:" + direction]
			print("Room %s %s: %s %s at %s%s: %s" % [id, direction, anchor["way"], anchor["placed_by"], anchor["at"],
				" (%s)" % anchor["joined"] if anchor.has("joined") else "", found["summary"]])
			check(bool(found["fits"]), "Room %s (%s), both ways, %s: %s" % [id, world.rooms[id]["name"], direction, found["summary"]])
		window.queue_free()
		await process_frame

# --- The figure ----------------------------------------------------------------------------------

## The explorer walks its figure up a ladder and up stairs on the real map: out of the ladder it
## climbs, with the climbing clip, rising from under the floor; off the stairs it walks.
func figure_checks(map_path: String) -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var wanted: Dictionary = {"ladder": "", "stairs": ""}
	var ids: Array = app.catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var entry: Dictionary = app.catalogue.rooms[id]["exits"].get("up", {})
		if not MapPresentation.visible_exit(entry):
			continue
		var above: String = RoomWays.far_end(app.catalogue, id, "up")
		if above.is_empty() or app.walker.step_way(id, above) != "up":
			continue
		# A climb out of the way's top: the upper room draws its end (one way per pair, WayRules.one_drawer(): a pair on one storey is
		# drawn by its lower room, and the upper room has its arrow alone, which a figure comes in at).
		if RoomWays.arrow_only(RoomLayout.placed_ways(app.catalogue, app.overlay, above, ["down"]).get("down", {})):
			continue
		var kind: String = RoomWays.way_of(app.catalogue, app.overlay, id, "up")["kind"]
		if wanted.has(kind) and str(wanted[kind]).is_empty():
			wanted[kind] = id
	for kind: String in wanted:
		var below: String = wanted[kind]
		check(not below.is_empty(), "The map has a %s up to walk" % kind)
		if below.is_empty():
			continue
		var above: String = RoomWays.far_end(app.catalogue, below, "up")
		app.navigator.confirm_room(below, true)
		for i: int in range(5):
			await process_frame
		var actor: EntityView = app.actor
		app.navigator.confirm_room(above)
		var floor_y: float = app.window.center(above).y
		var start: Vector3 = actor.position
		var mouth: Vector3 = app.walker.stair_point(above, "down")
		check(actor.target_position.distance_to(app.walker.player_spot(above, "down")) < 0.01, "%s: the figure makes for its spot off the way" % kind)
		# What the figure plays as it sets off, read in the frame the walk starts (confirm_room() sends it and starts the
		# climb at once): a way's climb lasts about as long as its length at the walking pace (RoomWays.way_seconds(),
		# review 2026-10-18 E11), a tenth of a second for the 1.9 a climber comes up out of a hole, and a frame of this
		# headless run on the full map lasts about as long. Godot steps a timer made during a frame by that whole frame,
		# so read a frame later the climb was already over when that frame ran long (FIX.888, 1 run in 3 on 2026-12-04).
		var playing: String = str(actor.animator.current_animation) if actor.animator != null else ""
		await process_frame
		# At the size the room is drawn: in a miniature walked in place the way is as much smaller.
		var size: float = app.window.drawn_scale(above)
		if kind == "ladder":
			check(start.y < floor_y - 1.0 * size, "%s: the climber comes up from under the floor: %.2f under" % [kind, floor_y - start.y])
			check(playing.to_lower().contains("climb"), "%s: climbing out plays the climbing clip, not %s" % [kind, playing])
		else:
			check(start.y < floor_y - 0.5 * size, "%s: the walker comes up the flight: %.2f under" % [kind, floor_y - start.y])
			check(not playing.to_lower().contains("climb"), "%s: stairs are walked, not climbed: %s" % [kind, playing])
		for frame: int in range(240):
			if actor.motion == null or not actor.motion.is_running():
				break
			await process_frame
		check(actor.position.distance_to(app.walker.player_spot(above, "down")) < 0.05, "%s: and it ends on its spot" % kind)
		check(absf(actor.position.y - floor_y) < 0.05, "%s: on the floor" % kind)
		check(Vector2(mouth.x - start.x, mouth.z - start.z).length() < 6.0, "%s: out of this room's own way" % kind)
		var after: String = str(actor.animator.current_animation) if actor.animator != null else ""
		print("Figure out of a %s: rooms %s up to %s, first seen %.2f under the floor playing %s, then %s" % [
			kind, below, above, floor_y - start.y, playing, after])
		check(not after.to_lower().contains("climb"), "%s: and stands, not climbs, once off: %s" % [kind, after])
	app.queue_free()
	await process_frame
