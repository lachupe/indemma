# tier: map
extends "res://tests/test_support.gd"

# Sea edges and waterfronts (TODO FIX.69(a), FIX.73; the user's screenshots of 2026-10-04 at the Gulf of Lhun and at
# Fishing Pier 1618):
#
# - `side_kinds` (OverlaySchema): per side {kind "sea_edge", height?, evidence?}; anything else is refused.
# - Every sea edge tools/readings_sides.py wrote (since 2026-10-04 only the sea's hand list, data/overlays/
#   sea_sides_hand.json, and the waterfronts' water sides: the user, "Shoreline rule is a mistake and only exceptions
#   should be treated differently") is open from both rooms (MapPresentation.boundary() kind none, `sea`). Path above the
#   Cliffs (256) west, onto the gulf; Along a Rocky Beach (1367) west keeps its usual side ("Rooms like 108298, 1368, 1367
#   should have a wall to the west"). A room of the sea draws no bank along such a side: MapPresentation.water_edges()
#   counts it as water across (The Gulf of Lhun 104386 west). Every side without a way of the rooms the user listed
#   (MAPEDIT.5) is such an open sea edge; 1367, 1368 and 108298 keep their west side. The gulf's rooms are drawn as the
#   world's sea (MapTerrain.sea_look(), FIX.112), the rivers beside it as rivers.
# - Piers, jetties, docks and landings on land under the sky are decks over water (MapPresentation.waterfront_deck()):
#   Fishing Pier (1618, Grey Havens) is built as a bridge with a pier's deck (Props/bridge, appearance pier), no wall on
#   a side without a door, no house fronts, and its water at the frame's sea (SeaLevel.sea_level(), the level the
#   instance's surround lays), never less than BRIDGE_SHEET under the deck; On a
#   Dock (709, the Lhun valley, the world's frame) has its water at the water beside it; every dock of water.json `decks` stands
#   at its deck, its planks (LandCodecs.DECK_THICKNESS) clear of the water under them (FIX.481). No deck indoors, under rock or
#   on a room of water; the stair's landing On a Landing (5615) is no waterfront at all.
# - A quay is a stone edge along its open water sides (MapPresentation.quay_sides()): Grand Quay (1651) west, built as
#   QuayEdge_west on the cell's edge.
# - FIX.73's second step (the user's answers of 2026-10-04):
#   (1) "Timber wharf where it says planks": the twelve quays whose words give planks (MapPresentation.wharf()) have
#       planks over the floor (WharfFloor) and timber on pilings along their water sides (WharfEdge_<side>), no stone
#       face: Fish Quay (1660) north; Herb Quay (1662), no water side, the floor alone. Grand Quay (1651) stays stone.
#   (2) "Yes, a deck over the water": the piers and landings that are rooms of water (17143, 113467, 105885, 118302)
#       are decks over their water, their terrain the game's, walked as a bridge's deck (no wading or swimming:
#       room_water() ""); their boats lie on the water across a side. A ruined log dock looks ruined: A Ruined Log Dock
#       in the River (105885) and Ruined Log Dock (105294) "pier_log_ruined", A Disused Dock (13144) "pier_ruined",
#       fewer boards than a whole deck.
#   (3) "Give them a small landing": By the Stinking Pool (4015) a stone landing east, Tharbad's A Landing (11653)
#       north and the cave's Landing (110036) south of planks (InsideLanding_<side>), at the side their way into the
#       water leads through; walls kept, no deck, and no sea outside (SeaLevel's level leaves them out).
#
# On the shipped layers (MapSource.OVERLAY), Discovery mode off. Headless: nothing is drawn.
#
#   ./run.sh --headless --script tests/waterfront_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const WEST: int = 0
const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 3

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_schema()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	for id: String in ["1367", "256", "1618", "1651", "709"]:
		if not map.rooms.has(id):
			skip("the map has no room %s" % id)
			return
	map.discovery.configure(map, {}, false)
	check_sea_edges(map, overlay)
	check_waterfronts(map, overlay)
	await check_pier(map, overlay)
	await check_dock(map)
	await check_quay(map, overlay)
	await check_wharves(map, overlay)
	await check_water_decks(map, overlay)
	await check_inside_landings(map, overlay)
	end_test(1 if failed else 0)

## Counts the engine's errors of a typed list asked for a value of another type, while the schema is asked.
class TypedErrors extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if code.contains("TypedArray") or rationale.contains("TypedArray"):
			count += 1

var typed_errors: TypedErrors = TypedErrors.new()

func schema_errors() -> int:
	return typed_errors.count

func check_schema() -> void:
	OS.add_logger(typed_errors)
	check(OverlaySchema.valid_value("side_kinds", {"west": {"kind": "sea_edge", "evidence": "words"}}), "A sea edge is a valid side kind")
	check(OverlaySchema.valid_value("side_kinds", {"north": {"kind": "sea_edge", "height": 1.5}}), "A side kind may give a height")
	check(not OverlaySchema.valid_value("side_kinds", {"west": {"kind": "moat"}}), "An unknown side kind is refused")
	check(not OverlaySchema.valid_value("side_kinds", {"up": {"kind": "sea_edge"}}), "A side kind on no compass side is refused")
	check(not OverlaySchema.valid_value("side_kinds", {"west": {"kind": "sea_edge", "depth": 3}}), "An unknown part is refused")
	# Each of these was refused only by an engine error (a number asked of a typed list of words) until 2026-10-08.
	check(not OverlaySchema.valid_value("side_kinds", {"west": {"kind": "sea_edge", "along": 3}})
		and not OverlaySchema.valid_value("side_kinds", {"west": {"kind": 7}})
		and not OverlaySchema.valid_value("side_kinds", {"west": {"kind": "sea_edge", "height": true}}),
		"A part whose value is of another type than its words is refused, cleanly")
	check(not OverlaySchema.valid_value("boundaries", {"west": 3}), "A boundary that is no word is refused")
	check(schema_errors() == 0, "and the refusals raise no engine error: %d" % schema_errors())
	check("side_kinds" in OverlaySchema.KEYED_FIELDS, "Side kinds are merged side by side across the layers")
	OS.remove_logger(typed_errors)

func check_sea_edges(map: MapCatalogue, overlay: MapOverlay) -> void:
	var sides: int = 0
	var bad: Array[String] = []
	for id: String in map.rooms:
		if not map.drawn(id):
			continue
		for side: int in range(4):
			if not MapPresentation.sea_edge(map, overlay, id, side):
				continue
			sides += 1
			var ours: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if str(ours["kind"]) != "none" or not bool(ours.get("sea", false)):
				bad.append("%s %s: %s" % [id, Grid.SIDES[side], ours])
			for other: String in map.layout.beside(id, side):
				if not map.drawn(other):
					continue
				var theirs: Dictionary = MapPresentation.boundary(map, overlay, other, (side + 2) % 4)
				if str(theirs["kind"]) != "none" and not bool(theirs["door"]):
					bad.append("%s %s, from %s: %s" % [id, Grid.SIDES[side], other, theirs])
	check(sides >= 45, "The shipped layers carry the sea edges: the hand list and the waterfronts (%d sides)" % sides)
	check(bad.is_empty(), "Every sea edge is open from both rooms (%s)" % ", ".join(bad.slice(0, 8)))
	# "Rooms like 108298, 1368, 1367 should have a wall to the west, where it is due" (the user, 2026-10-04, MAPEDIT.5).
	for id: String in ["1367", "1368", "108298"]:
		if not map.rooms.has(id):
			continue
		var beach: Dictionary = MapPresentation.boundary(map, overlay, id, WEST)
		check(str(beach["kind"]) != "none" and not bool(beach.get("sea", false)),
			"%s west keeps its usual side, not a sea edge (the user, 2026-10-04) (%s)" % [id, beach])
	# MAPEDIT.5's list, room by room: every side of these rooms of the sea without a way is a sea edge, open.
	var listed: Array[String] = []
	for id: String in ["104383", "104384", "104385", "104386", "104387", "104388", "104389", "104390", "104391", "104392",
			"110691", "110690", "110701", "110700", "110698", "110699", "110704", "110563"]:
		if not map.rooms.has(id):
			continue
		for side: int in range(4):
			if not ExitRule.of_room(map.rooms, id, Grid.SIDES[side]).is_empty():
				continue
			var edge: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if str(edge["kind"]) != "none" or not bool(edge.get("sea", false)):
				listed.append("%s %s: %s" % [id, Grid.SIDES[side], edge])
	# River Lhun 104393 and 104394: their west sides (the user's answer of 2026-10-15), no rocky bank.
	for id: String in ["104393", "104394"]:
		if map.rooms.has(id):
			var west: Dictionary = MapPresentation.boundary(map, overlay, id, WEST)
			if str(west["kind"]) != "none" or not bool(west.get("sea", false)):
				listed.append("%s west: %s" % [id, west])
	check(listed.is_empty(), "Every side without a way of the rooms the user listed as the sea (MAPEDIT.5) is open sea (%s)"
		% ", ".join(listed.slice(0, 8)))
	for pin: Array in [["256", WEST], ["1651", WEST]]:
		var edge: Dictionary = MapPresentation.boundary(map, overlay, str(pin[0]), int(pin[1]))
		check(str(edge["kind"]) == "none" and bool(edge.get("sea", false)),
			"%s %s is open onto the gulf (%s)" % [pin[0], Grid.SIDES[int(pin[1])], edge])
	# A room of the sea has more sea, not a bank, beyond its side onto the open sea (MapPresentation.water_edges() with
	# the overlay; the user, 2026-10-04: "the whole west edge should already be open sea"): The Gulf of Lhun (104386)
	# west, with no room there, as its east, where the gulf's next room is. Without the overlay only rooms of water count.
	if map.rooms.has("104386"):
		var edges: Vector4 = MapPresentation.water_edges(map, "104386", overlay)
		check(edges[WEST] == 1.0 and edges[2] == 1.0, "The Gulf of Lhun (104386) has water beyond its west side, a sea edge with no room, and its east (%s)" % edges)
		check(MapPresentation.water_edges(map, "104386")[WEST] == 0.0, "Without the overlay only a room of water across counts (%s)" % MapPresentation.water_edges(map, "104386"))
	# One sea (FIX.112): the gulf's rooms are drawn as the world's sea (MapTerrain.sea_look()), the Lhun's mouth 104390
	# and 104393/104394 by the user's hand list (104393/4 by the answer of 2026-10-15), not a river by its words alone
	# ("The Water" 2403, the Great River Lhun 104375 and 104371 upstream of the list, the Anduin under the ferry 98125). Without the world surface (no bake loaded) only the hand
	# list counts in the world's frame.
	var sea_rooms: Array[String] = ["104390", "104386", "110690", "104393", "104394"]
	if map.layout.has_land():
		sea_rooms.append("110683")
	var looks: Array[String] = []
	for id: String in sea_rooms + ["104375", "104371", "2403", "98125"]:
		if map.rooms.has(id) and MapTerrain.sea_look(map, id, overlay) != (id in sea_rooms):
			looks.append(id)
	check(looks.is_empty(), "The gulf's rooms are drawn as the world's sea and the rivers as rivers (wrong: %s)" % ", ".join(looks))

func check_waterfronts(map: MapCatalogue, overlay: MapOverlay) -> void:
	var decks: int = 0
	var on_water: Array[String] = []
	var wrong: Array[String] = []
	for id: String in map.rooms:
		var front: Dictionary = MapPresentation.waterfront_deck(map, overlay, id)
		if front.is_empty():
			continue
		decks += 1
		if MapPresentation.is_indoor(map, overlay, id) or map.field(id, "terrain", "") == "UNDERWATER":
			wrong.append(id)
		if map.field(id, "terrain", "") in MapPresentation.WATERY:
			on_water.append(id)
	on_water.sort()
	check(decks >= 14, "Piers, jetties, docks and landings are drawn as decks (%d rooms)" % decks)
	check(wrong.is_empty(), "No deck indoors, under rock or under water (%s)" % ", ".join(wrong))
	# The user's four (FIX.73's second step: "Yes, a deck over the water") keep theirs; a reading may make more (1732 Windblown Jetty, FIX.807).
	check(["105885", "113467", "118302", "17143"].all(func(r: String) -> bool: return r in on_water),
		"The four rooms of water the user named have their deck, among %s" % [on_water])
	if map.rooms.has("5615"):
		check(MapPresentation.waterfront(map, overlay, "5615").is_empty(), "A stair's landing (5615) is no waterfront")
	for id: String in ["4015", "11653"]:
		if map.rooms.has(id):
			check(MapPresentation.waterfront_deck(map, overlay, id).is_empty(), "An indoor waterfront (%s) keeps its walls, no deck" % id)
	check(MapPresentation.waterfront_deck(map, overlay, "1651").is_empty(), "A quay (1651) is no deck")

func check_pier(map: MapCatalogue, overlay: MapOverlay) -> void:
	await show("1618")
	var view: MapRoomView = app.window.view_of("1618")
	if view == null:
		check(false, "Fishing Pier (1618) is built")
		return
	check(view.bridge and str(view.deck_front.get("kind", "")) == "pier", "Fishing Pier (1618) is built as a pier's deck")
	var deck: Node3D = view.get_node_or_null("Props/bridge") as Node3D
	# The Grey Havens are the Elves': the planks on pilings edged with the elven jetty (TODO FEAT.3).
	check(deck != null and str(deck.get_meta("appearance", "")) == "elven_pier", "Its deck is a pier's planks on pilings, edged with the elven jetty (%s)" % deck)
	if deck != null:
		check(deck.find_child("ElvenJetty*", true, false) != null, "Its edges are the elven jetty's sections")
	check(view.frontage == 0, "No house fronts on a pier")
	for side: int in range(4):
		if not Grid.SIDES[side] in view.doors:
			check(str(view.boundary_styles[side]) == "none", "Fishing Pier's %s side has no wall (%s)" % [Grid.SIDES[side], view.boundary_styles[side]])
	check(map.layout.frame_of("1618") != MapLayout.WORLD, "Fishing Pier stands in the Grey Havens' own frame")
	# The frame's sea, the level its surround lays (SeaLevel.sea_level(), soil-sealevel), never less than BRIDGE_SHEET
	# under the deck.
	var frame: StringName = map.layout.frame_of("1618")
	var level: float = SeaLevel.sea_level(map, frame, RectIndex.authored_cell(map.layout, "1618").z, overlay)
	var deck_y: float = SeaLevel.floor_in_frame(map.layout, "1618", frame)
	var drop: float = MapTerrain.waterfront_drop(map, "1618", overlay)
	check(not is_nan(level) and is_equal_approx(drop, minf(level - deck_y, -MapTerrain.BRIDGE_SHEET)) and drop <= -MapTerrain.BRIDGE_SHEET,
		"Its water lies at the frame's sea, %.2f under the deck (the sea %.2f, the deck %.2f)" % [-drop, level, deck_y])
	# MAPEDIT.37 (the user, 2026-10-15, in Rocky Crag 1619: "there should be a wall to the east"): with no way between
	# them, Rocky Crag's own wall east is the copy shown, not the pier's open side (MapWindow.update_owners()).
	var crag: MapRoomView = app.window.view_of("1619")
	check(crag != null, "Rocky Crag (1619) is built beside the pier")
	if crag != null:
		check(str(crag.boundary_styles[EAST]) != "none" and crag.wall_shells[EAST].visible and not view.wall_shells[WEST].visible,
			"Rocky Crag's east side is its wall, shown (%s, shown %s; the pier's copy shown %s)" % [crag.boundary_styles[EAST],
			crag.wall_shells[EAST].visible, view.wall_shells[WEST].visible])
		# MAPEDIT.37, 2026-10-25 (the user in Rocky Crag: "This exact room 1619 is not walled in. Its some crag in the city, an
		# exception to the walls rule, i guess"): its closed sides are the crag's rock (the cliff its words name, the rocks the
		# waves crash on), the east one toward the pier too, not the Havens' town wall (MapPresentation.natural_city()).
		for side: int in range(4):
			if not crag.open_sides[side]:
				check(str(crag.boundary_styles[side]) == "rock", "Rocky Crag's closed %s side is the crag's rock: %s" % [Grid.SIDES[side],
					crag.boundary_styles[side]])
				# the low steep rock face its words name ("a small cliff ... not high but it is steep"): the rock kit's face, no boulders
				check(not str(crag.cave_sides[side]).is_empty(), "and its %s side is the rock kit's face: '%s'" % [Grid.SIDES[side], crag.cave_sides[side]])
		check(MapPresentation.natural_city(map, "1619"), "and it is a town's room of natural ground (RoomBorders.border_place(): rock country)")
		# FEAT.67 S4: the side between it and the pier is the bake's since S4b B6 (two city rooms): the edge bake gives both faces the rock
		# kit's facts (KitFace.of(): cause "cave"), so the bake lays the crag's rock face there, not a plate with no wall (FrameGeometry "k")
		var crag_face: Dictionary = KitFace.of(map, overlay, "1619", EAST)
		var pier_face: Dictionary = KitFace.of(map, overlay, "1618", WEST)
		check(str(crag_face.get("cause", "")) == "cave" and str(pier_face.get("cause", "")) == "cave",
			"and the edge bake gives the crag's side to the pier the rock kit's facts on both faces: %s / %s" % [crag_face.get("cause"), pier_face.get("cause")])
	# The rule's rooms on the map: a town's room whose name names the land and whose words name nothing built; no street flips.
	var natural: Array[String] = []
	for id: String in map.rooms:
		if MapPresentation.natural_city(map, id):
			natural.append(id)
	natural.sort()
	check(natural == ["1619", "1714", "3852"], "The town's rooms of natural ground: Rocky Crag, Small Cove, Small Pond under the Cliff: %s" % [natural])

func check_dock(map: MapCatalogue) -> void:
	check(map.layout.frame_of("709") == MapLayout.WORLD, "On a Dock (709) stands in the world's frame")
	var beside: float = MapTerrain.water_beside(map, "709")
	check(not is_nan(beside), "On a Dock has water rooms beside it")
	if not is_nan(beside):
		var want: float = minf(beside - map.layout.ground.room_floor("709"), -MapTerrain.BRIDGE_SHEET)
		check(is_equal_approx(MapTerrain.waterfront_drop(map, "709"), want),
			"Its water lies at the water beside it (%.2f, want %.2f)" % [MapTerrain.waterfront_drop(map, "709"), want])
	# Every dock or pier the bake decked over its water (water.json `decks`) stands at that deck, and its planks (MapProps.deck_level()) clear
	# the water drawn under them (FIX.481: the game stood 709 at the bed let down under its planks, 0.3 under its water).
	var ground: GroundHeight = map.layout.ground
	var decks: Dictionary = ground.surface.water_decks if ground.surface != null else {}
	check(not decks.is_empty(), "The bake decks its docks over their water (water.json decks)")
	var wet: PackedStringArray = []
	for id: String in decks:
		var water: float = map.layout.deck_water(id)
		var top: float = ground.room_floor(id) + MapProps.deck_level(map, id)
		if not is_equal_approx(ground.room_floor(id), float(decks[id])) or (not is_nan(water) and top - water < LandCodecs.DECK_THICKNESS):
			wet.append("%s floor %.2f deck %.2f top %.2f water %.2f" % [id, ground.room_floor(id), float(decks[id]), top, water])
	check(wet.is_empty(), "Every dock stands at its deck, the planks clear of its water: %s" % ", ".join(wet))

func check_quay(map: MapCatalogue, overlay: MapOverlay) -> void:
	var sides: Array[int] = MapPresentation.quay_sides(map, overlay, "1651")
	check(sides == [WEST], "Grand Quay (1651) has its stone edge west (%s)" % [sides])
	await show("1651")
	var view: MapRoomView = app.window.view_of("1651")
	if view == null:
		check(false, "Grand Quay (1651) is built")
		return
	var edge: Node3D = view.get_node_or_null("QuayEdge_west") as Node3D
	check(edge != null, "Grand Quay's stone edge is built west")
	if edge != null:
		check(absf(edge.position.x + Grid.SIZE / 2) < 0.01 and absf(edge.position.z) < 0.01, "It stands on the west edge (%s)" % edge.position)
		check(edge.get_child_count() >= 3, "It has its face, coping and bollards (%d pieces)" % edge.get_child_count())
		# The Grey Havens are the Elves': the elven quay edge and bollards, not the built stone face (TODO FEAT.3).
		check(edge.find_child("ElvenQuay_Edge*", false, false) != null and edge.find_child("ElvenBollard*", false, false) != null,
			"Grand Quay's edge is the elven quay edge with elven bollards")
	check(str(view.boundary_styles[WEST]) == "none", "No wall on the quay's water side (%s)" % view.boundary_styles[WEST])
	check(view.get_node_or_null("QuayEdge_east") == null, "No stone edge on its town side")

const WHARVES: Array[String] = ["1660", "1664", "1723", "1724", "1661", "1662", "1726", "1727", "1721", "110637", "95764", "119659"]

func check_wharves(map: MapCatalogue, overlay: MapOverlay) -> void:
	var found: Array[String] = []
	for id: String in map.rooms:
		if MapPresentation.wharf(map, overlay, id):
			found.append(id)
	var want: Array[String] = WHARVES.duplicate()
	want.sort()
	found.sort()
	check(found == want, "The twelve quays whose words give planks are timber wharves (%s)" % [found])
	check(not MapPresentation.wharf(map, overlay, "1651"), "Grand Quay (1651), of flagstones, keeps its stone edge")
	await show("1660")
	var view: MapRoomView = app.window.view_of("1660")
	if view == null:
		check(false, "Fish Quay (1660) is built")
		return
	var floor_node: Node3D = view.get_node_or_null("WharfFloor") as Node3D
	check(floor_node != null and floor_node.get_child_count() >= 30, "Fish Quay (1660) has planks over its floor (%s)" % floor_node)
	if floor_node != null:
		check(is_equal_approx(floor_node.rotation.y, 0.0), "Its boards run along its water side, north")
	var edge: Node3D = view.get_node_or_null("WharfEdge_north") as Node3D
	# An elven wharf (the Grey Havens, TODO FEAT.3): sections of the elven jetty along its water side, not the built timber.
	check(edge != null and edge.find_child("ElvenJetty*", false, false) != null, "Its edge north is the elven jetty (%s)" % edge)
	check(view.get_node_or_null("QuayEdge_north") == null, "No stone face on a timber wharf")
	if edge != null:
		check(absf(edge.position.z + Grid.SIZE / 2) < 0.01, "It stands on the north edge (%s)" % edge.position)
	check(str(view.boundary_styles[NORTH]) == "none", "No wall on the wharf's water side (%s)" % view.boundary_styles[NORTH])
	await show("1662")
	view = app.window.view_of("1662")
	check(view != null and view.get_node_or_null("WharfFloor") != null, "Herb Quay (1662), with no water side, has its plank floor")
	if view != null:
		for side: int in range(4):
			check(view.get_node_or_null("WharfEdge_" + Grid.SIDES[side]) == null and view.get_node_or_null("QuayEdge_" + Grid.SIDES[side]) == null,
				"and no edge %s" % Grid.SIDES[side])

func check_water_decks(map: MapCatalogue, overlay: MapOverlay) -> void:
	check(PropLooks.deck_look({"deck": "planks"}) == "pier" and PropLooks.deck_look({"deck": "stone"}) == "jetty"
		and PropLooks.deck_look({"deck": "logs", "ruined": true}) == "pier_log_ruined"
		and PropLooks.deck_look({"deck": "planks", "ruined": true}) == "pier_ruined", "A deck's look follows its deck and ruin")
	var whole: int = -1
	for pin: Array in [["1618", "elven_pier"], ["17143", "pier"], ["113467", "elven_pier"], ["118302", "pier"], ["105885", "pier_log_ruined"],
			["105294", "pier_log_ruined"], ["13144", "pier_ruined"]]:
		var id: String = str(pin[0])
		if not map.rooms.has(id):
			skip("the map has no room %s" % id)
			continue
		await show(id)
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			check(false, "%s is built" % id)
			continue
		var deck: Node3D = view.get_node_or_null("Props/bridge") as Node3D
		check(view.bridge and deck != null and str(deck.get_meta("appearance", "")) == str(pin[1]),
			"%s is a deck, %s (%s)" % [id, pin[1], deck.get_meta("appearance", "") if deck != null else "none"])
		if map.field(id, "terrain", "") in MapPresentation.WATERY:
			check(app.walker.room_water(id) == "", "%s's deck is walked, not waded or swum (%s)" % [id, app.walker.room_water(id)])
			var drop: float = MapTerrain.waterfront_drop(map, id, overlay)
			check(drop <= -MapTerrain.BRIDGE_SHEET, "%s's water lies under its deck (%.2f)" % [id, drop])
			var props: Node = view.get_node_or_null("Props")
			if props != null:
				for prop: Node in props.get_children():
					if str(prop.get_meta("kind", "")) == "boat_afloat":
						var at: Vector3 = (prop as Node3D).position
						check(maxf(absf(at.x), absf(at.z)) > Grid.SIZE / 2, "%s's boat lies on the water across a side, off the deck (%s)" % [id, at])
		var pieces: int = deck_pieces(deck)
		if id == "1618":
			whole = pieces
		elif str(pin[1]) == "pier_ruined":
			check(whole < 0 or pieces < whole, "A Disused Dock (13144) has gaps in its deck (%d pieces, a whole pier %d)" % [pieces, whole])

## The pieces of a deck as RoomObjectView built it, under its holder.
func deck_pieces(deck: Node3D) -> int:
	if deck == null:
		return 0
	for child: Node in deck.get_children():
		if child is RoomObjectView:
			return child.get_child_count()
	return deck.get_child_count()

func check_inside_landings(map: MapCatalogue, overlay: MapOverlay) -> void:
	for pin: Array in [["4015", EAST, "stone"], ["11653", NORTH, "planks"], ["110036", SOUTH, "planks"]]:
		var id: String = str(pin[0])
		if not map.rooms.has(id):
			skip("the map has no room %s" % id)
			continue
		var landing: Dictionary = MapPresentation.inside_landing(map, overlay, id)
		check(int(landing.get("side", -1)) == int(pin[1]) and str(landing.get("deck", "")) == str(pin[2]),
			"%s has a %s landing inside, %s (%s)" % [id, pin[2], Grid.SIDES[int(pin[1])], landing])
		await show(id)
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			check(false, "%s is built" % id)
			continue
		var inside: Node3D = view.get_node_or_null("InsideLanding_" + Grid.SIDES[int(pin[1])]) as Node3D
		check(inside != null and inside.get_child_count() >= 3, "%s's landing is built at its water (%s; miniature %s, unit room %s)"
			% [id, inside, view.miniature, RoomFacts.unit_room(map.layout, id)])
		check(not view.bridge and view.get_node_or_null("Props/bridge") == null, "%s keeps its walls, no deck" % id)
		# Its walls: every side no way leaves by stays walled, as an indoor room's (no waterfront opens it). A side a way leaves by into
		# a room of the same hall may be open floor: By the Stinking Pool (4015), the end of the quay, is open to its beginning (4014)
		# and to the pool (4016), all three under rock in the cellars' space (stale since FIX.73 counted three walls; fixes2, 2026-10-18).
		var walls: int = 0
		var open_blind: Array[String] = []
		var exits: Dictionary = map.exits_of(id)
		for side: int in range(4):
			if str(view.boundary_styles[side]) != "none":
				walls += 1
			elif not exits.has(Grid.SIDES[side]):
				open_blind.append(Grid.SIDES[side])
		check(open_blind.is_empty() and walls >= 2, "%s keeps its walls (%s; open with no way: %s)" % [id, view.boundary_styles, open_blind])
	for id: String in ["4015", "110036"]:
		if map.rooms.has(id):
			check(is_nan(SeaLevel.of_room(map, id, overlay)), "No sea outside %s (its frame's sea level %s)" % [id, SeaLevel.of_room(map, id, overlay)])
	check(MapPresentation.inside_landing(map, overlay, "1651").is_empty() and MapPresentation.inside_landing(map, overlay, "1618").is_empty(),
		"No landing inside a waterfront under the sky")

## The window built round `id` afresh.
func show(id: String) -> void:
	app.navigator.confirm_room(id, true)
	app.window.reload_visuals(true)
	for i: int in range(20):
		await process_frame
