# tier: map
extends "res://tests/test_support.gd"


const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const MapSource = preload("res://tests/map_source.gd")
const WEST: int = 0
const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 3
const VESSELS_EACH: int = 2

var app: Node
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_schema()
	check_small_shore()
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
	DiscoveryPolicy.of(map).configure(map, {}, false)
	check_sea_edges(map, overlay)
	check_waterfronts(map, overlay)
	for id: String in ["1619", "1714", "3852"]:
		if map.room_table.has(id):
			check(MapPresentation.natural_city(map, id), "the authored crag, cove and pond are natural ground in town: %s" % id)
	if map.room_table.has("1618"):
		await check_pier(map, overlay)
	await check_dock(map)
	if map.room_table.has("1651"):
		await check_quay(map, overlay)
	await check_wharves(map, overlay)
	await check_water_decks(map)
	await check_vessels(map, overlay)
	await check_ships(map)
	await check_quay_boats(map)
	await check_inside_landings(map, overlay)
	end_test(1 if failed else 0)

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
	check(not OverlaySchema.valid_value("side_kinds", {"west": {"kind": "sea_edge", "along": 3}})
		and not OverlaySchema.valid_value("side_kinds", {"west": {"kind": 7}})
		and not OverlaySchema.valid_value("side_kinds", {"west": {"kind": "sea_edge", "height": true}}),
		"A part whose value is of another type than its words is refused, cleanly")
	check(not OverlaySchema.valid_value("boundaries", {"west": 3}), "A boundary that is no word is refused")
	check(OverlaySchema.valid_value("waterfront", {"kind": "vessel", "hull": "ferry"})
		and not OverlaySchema.valid_value("waterfront", {"kind": "vessel", "hull": "raft"}), "A vessel's hull is a ship's or a ferry's")
	check(schema_errors() == 0, "and the refusals raise no engine error: %d" % schema_errors())
	check("side_kinds" in OverlaySchema.KEYED_FIELDS, "Side kinds are merged side by side across the layers")
	OS.remove_logger(typed_errors)

func check_small_shore() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i.ZERO)
	LayoutOrder.add_room(map, "2", Vector3i.RIGHT)
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
		if id == "1":
			return {"side_kinds": {"east": {"kind": "sea_edge"}}, "waterfront": {"kind": "pier", "deck": "planks"}}
		return {"boundaries": {"west": "stone"}, "waterfront": {"kind": "quay"}}
	check("2" in map.layout.beside("1", EAST), "the test shore has an opposing side")
	check(MapPresentation.sea_edge(map, overlay, "1", EAST) and not MapPresentation.sea_edge(map, overlay, "1", WEST),
		"only the declared side leads to sea")
	check(str(MapPresentation.boundary(map, overlay, "2", WEST)["kind"]) == "none", "an opposing wall gives way to open sea")
	check(not MapPresentation.waterfront_deck(map, overlay, "1").is_empty()
		and MapPresentation.waterfront_deck(map, overlay, "2").is_empty(), "a pier gets a deck and a quay keeps its floor")
	check_sea_edges(map, overlay)
	check_waterfronts(map, overlay)

func check_sea_edges(map: MapCatalogue, overlay: MapOverlay) -> void:
	var bad: Array[String] = []
	for id: String in map.room_table.ids():
		if not map.drawn(id):
			continue
		for side: int in range(4):
			if not MapPresentation.sea_edge(map, overlay, id, side):
				continue
			var ours: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if str(ours["kind"]) != "none" or not bool(ours.get("sea", false)):
				bad.append("%s %s: %s" % [id, Grid.SIDES[side], ours])
			for other: String in map.layout.beside(id, side):
				if not map.drawn(other):
					continue
				var theirs: Dictionary = MapPresentation.boundary(map, overlay, other, (side + 2) % 4)
				if str(theirs["kind"]) != "none" and not bool(theirs["door"]):
					bad.append("%s %s, from %s: %s" % [id, Grid.SIDES[side], other, theirs])
	check(bad.is_empty(), "Every sea edge is open from both rooms (%s)" % ", ".join(bad.slice(0, 8)))
	for id: String in ["1367", "1368", "108298"]:
		if not map.room_table.has(id):
			continue
		var beach: Dictionary = MapPresentation.boundary(map, overlay, id, WEST)
		check(str(beach["kind"]) != "none" and not bool(beach.get("sea", false)),
			"%s west keeps its usual side, not a sea edge (the user, 2026-10-04) (%s)" % [id, beach])
	var listed: Array[String] = []
	for id: String in ["104383", "104384", "104385", "104386", "104387", "104388", "104389", "104390", "104391", "104392",
			"110691", "110690", "110701", "110700", "110698", "110699", "110704", "110563"]:
		if not map.room_table.has(id):
			continue
		for side: int in range(4):
			if not map.room_table.leads(id, Grid.SIDES[side]).is_empty():
				continue
			var edge: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if str(edge["kind"]) != "none" or not bool(edge.get("sea", false)):
				listed.append("%s %s: %s" % [id, Grid.SIDES[side], edge])
	for id: String in ["104393", "104394"]:
		if map.room_table.has(id):
			var west: Dictionary = MapPresentation.boundary(map, overlay, id, WEST)
			if str(west["kind"]) != "none" or not bool(west.get("sea", false)):
				listed.append("%s west: %s" % [id, west])
	check(listed.is_empty(), "Every side without a way of the rooms the user listed as the sea (MAPEDIT.5) is open sea (%s)"
		% ", ".join(listed.slice(0, 8)))
	for pin: Array in [["256", WEST], ["1651", WEST]]:
		if not map.room_table.has(str(pin[0])):
			continue
		var edge: Dictionary = MapPresentation.boundary(map, overlay, str(pin[0]), int(pin[1]))
		check(str(edge["kind"]) == "none" and bool(edge.get("sea", false)),
			"%s %s is open onto the gulf (%s)" % [pin[0], Grid.SIDES[int(pin[1])], edge])
	if map.room_table.has("104386"):
		var edges: Vector4 = MapPresentation.water_edges(map, "104386", overlay)
		check(edges[WEST] == 1.0 and edges[2] == 1.0, "The Gulf of Lhun (104386) has water beyond its west side, a sea edge with no room, and its east (%s)" % edges)
		check(MapPresentation.water_edges(map, "104386")[WEST] == 0.0, "Without the overlay only a room of water across counts (%s)" % MapPresentation.water_edges(map, "104386"))
	var sea_rooms: Array[String] = ["104390", "104386", "110690", "104393", "104394"]
	if map.layout.has_land():
		sea_rooms.append("110683")
	var looks: Array[String] = []
	for id: String in sea_rooms + ["104375", "104371", "2403", "98125"]:
		if map.room_table.has(id) and RoomFloor.sea_look(map, id, overlay) != (id in sea_rooms):
			looks.append(id)
	check(looks.is_empty(), "The gulf's rooms are drawn as the world's sea and the rivers as rivers (wrong: %s)" % ", ".join(looks))

func check_waterfronts(map: MapCatalogue, overlay: MapOverlay) -> void:
	var on_water: Array[String] = []
	var wrong: Array[String] = []
	for id: String in map.room_table.ids():
		var front: Dictionary = MapPresentation.waterfront_deck(map, overlay, id)
		if front.is_empty():
			continue
		if MapPresentation.is_indoor(map, overlay, id) or map.field(id, "terrain", "") == "UNDERWATER":
			wrong.append(id)
		if map.field(id, "terrain", "") in MapPresentation.WATERY:
			on_water.append(id)
	on_water.sort()
	check(wrong.is_empty(), "No deck indoors, under rock or under water (%s)" % ", ".join(wrong))
	for id: String in ["105885", "113467", "118302", "17143"]:
		if map.room_table.has(id):
			check(id in on_water, "the named water room %s has its deck" % id)
	if map.room_table.has("5615"):
		check(MapPresentation.waterfront(map, overlay, "5615").is_empty(), "A stair's landing (5615) is no waterfront")
	for id: String in ["4015", "11653"]:
		if map.room_table.has(id):
			check(MapPresentation.waterfront_deck(map, overlay, id).is_empty(), "An indoor waterfront (%s) keeps its walls, no deck" % id)
	if map.room_table.has("1651"):
		check(MapPresentation.waterfront_deck(map, overlay, "1651").is_empty(), "A quay (1651) is no deck")

func check_pier(map: MapCatalogue, overlay: MapOverlay) -> void:
	await show("1618")
	var view: MapRoomView = app.window.view_of("1618")
	if view == null:
		check(false, "Fishing Pier (1618) is built")
		return
	check(view.bridge and str(view.deck_front.get("kind", "")) == "pier", "Fishing Pier (1618) is built as a pier's deck")
	var deck: Node3D = view.get_node_or_null("Props/bridge") as Node3D
	check(deck != null and str(deck.get_meta("appearance", "")) == "elven_pier", "Its deck is a pier's planks on pilings, edged with the elven jetty (%s)" % deck)
	if deck != null:
		check(deck.find_child("ElvenJetty*", true, false) != null, "Its edges are the elven jetty's sections")
	check(view.frontage == 0, "No house fronts on a pier")
	for side: int in range(4):
		if not Grid.SIDES[side] in view.doors:
			check(str(view.boundary_styles[side]) == "none", "Fishing Pier's %s side has no wall (%s)" % [Grid.SIDES[side], view.boundary_styles[side]])
	check(map.layout.frame_of("1618") != MapLayout.WORLD, "Fishing Pier stands in the Grey Havens' own frame")
	var frame: StringName = map.layout.frame_of("1618")
	var level: float = SeaLevel.sea_level(map, frame, RectIndex.authored_cell(map.layout, "1618").z, overlay)
	var deck_y: float = SpaceRead.floor_in_frame(map.layout, "1618", frame)
	var drop: float = RoomFloor.waterfront_drop(map, "1618")
	check(not is_nan(level) and is_equal_approx(drop, minf(level - deck_y, -RoomFloor.BRIDGE_SHEET)) and drop <= -RoomFloor.BRIDGE_SHEET,
		"Its water lies at the frame's sea, %.2f under the deck (the sea %.2f, the deck %.2f)" % [-drop, level, deck_y])
	if not map.room_table.has("1619"):
		return
	await await_frames_until(func() -> bool: return app.window.view_of("1619") != null and app.window.ladder.rung_of("1619") >= RoomRung.SHELL, 60.0)
	var crag: MapRoomView = app.window.view_of("1619")
	check(crag != null, "Rocky Crag (1619) is built beside the pier")
	if crag != null:
		check(str(crag.boundary_styles[EAST]) != "none" and crag.wall_shells[EAST].visible and not view.wall_shells[WEST].visible,
			"Rocky Crag's east side is its wall, shown (%s, shown %s; the pier's copy shown %s)" % [crag.boundary_styles[EAST],
			crag.wall_shells[EAST].visible, view.wall_shells[WEST].visible])
		for side: int in range(4):
			if not crag.open_sides[side]:
				check(str(crag.boundary_styles[side]) == "rock", "Rocky Crag's closed %s side is the crag's rock: %s" % [Grid.SIDES[side],
					crag.boundary_styles[side]])
				check(not str(crag.cave_sides[side]).is_empty(), "and its %s side is the rock kit's face: '%s'" % [Grid.SIDES[side], crag.cave_sides[side]])
		check(MapPresentation.natural_city(map, "1619"), "and it is a town's room of natural ground (RoomBorders.border_place(): rock country)")
		var crag_face: Dictionary = KitFace.of(map, overlay, "1619", EAST)
		var pier_face: Dictionary = KitFace.of(map, overlay, "1618", WEST)
		check(str(crag_face.get("cause", "")) == "cave" and str(pier_face.get("cause", "")) == "cave",
			"and the edge bake gives the crag's side to the pier the rock kit's facts on both faces: %s / %s" % [crag_face.get("cause"), pier_face.get("cause")])

func check_dock(map: MapCatalogue) -> void:
	if map.room_table.has("709"):
		check(map.layout.frame_of("709") == MapLayout.WORLD, "On a Dock (709) stands in the world's frame")
		var beside: float = RoomFloor.water_beside(map, "709")
		check(not is_nan(beside), "On a Dock has water rooms beside it")
		if not is_nan(beside):
			var want: float = minf(beside - map.layout.ground.room_floor("709"), -RoomFloor.BRIDGE_SHEET)
			check(is_equal_approx(RoomFloor.waterfront_drop(map, "709"), want),
				"Its water lies at the water beside it (%.2f, want %.2f)" % [RoomFloor.waterfront_drop(map, "709"), want])
	var ground: GroundHeight = map.layout.ground
	var decks: Dictionary = ground.land.surface.water_decks if ground.land.surface != null else {}
	if map.room_table.has("709"):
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
		check(edge.find_child("ElvenQuay_Edge*", false, false) != null and edge.find_child("ElvenBollard*", false, false) != null,
			"Grand Quay's edge is the elven quay edge with elven bollards")
	check(str(view.boundary_styles[WEST]) == "none", "No wall on the quay's water side (%s)" % view.boundary_styles[WEST])
	check(view.get_node_or_null("QuayEdge_east") == null, "No stone edge on its town side")

const WHARVES: Array[String] = ["1660", "1664", "1723", "1724", "1661", "1662", "1726", "1727", "1721", "110637", "95764", "119659"]

func check_wharves(map: MapCatalogue, overlay: MapOverlay) -> void:
	for id: String in WHARVES:
		if map.room_table.has(id):
			check(MapPresentation.wharf(map, overlay, id), "%s has planks in its reading and is a timber wharf" % id)
	if map.room_table.has("1651"):
		check(not MapPresentation.wharf(map, overlay, "1651"), "Grand Quay (1651), of flagstones, keeps its stone edge")
	for id: String in WHARVES:
		if map.room_table.has(id) and DrawnGround.water_decked(map.layout, id):
			await check_wharf_over_water(map, id)
	if map.room_table.has("1660"):
		await check_fish_quay()
	if map.room_table.has("1662"):
		await check_herb_quay()
	for id: String in ["1662", "1650"]:
		if map.room_table.has(id):
			await check_quay_reach(map, id)

func check_quay_reach(map: MapCatalogue, id: String) -> void:
	await show(id)
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		check(false, "%s is built" % id)
		return
	var size: Vector2 = map.layout.dims_of(id) * map.layout.ground.relief_scale(id) * Grid.SIZE
	var planks: Node3D = view.get_node_or_null("WharfFloor") as Node3D
	if planks != null:
		var floor_size: Vector3 = drawn_box(planks).size
		check(absf(floor_size.x - size.x) < 0.1 and absf(floor_size.z - size.y) < 0.1, "%s's planks cover its own rectangle (%s of %s)" % [id, floor_size, size])
	var west: Node3D = view.get_node_or_null("WharfEdge_west" if planks != null else "QuayEdge_west") as Node3D
	check(west != null, "%s has its water edge west" % id)
	if west == null:
		return
	check(absf(drawn_box(west).size.z - size.y) < 1.0, "%s's edge runs the whole west side (%s of %s)" % [id, drawn_box(west).size, size])
	check(west.global_basis.get_scale().is_equal_approx(Vector3.ONE), "%s's edge pieces are not stretched with the room (%s)" % [id, west.global_basis.get_scale()])

func drawn_box(node: Node3D) -> AABB:
	var whole := AABB()
	var first: bool = true
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		whole = box if first else whole.merge(box)
		first = false
	return whole

func check_wharf_over_water(map: MapCatalogue, id: String) -> void:
	await show(id)
	var view: MapRoomView = app.window.view_of(id)
	var planks: Node3D = view.get_node_or_null("WharfFloor") as Node3D if view != null else null
	check(planks != null, "%s, a wharf over water, has planks" % id)
	if planks == null:
		return
	var water: float = map.layout.deck_water(id)
	check(planks.global_position.y > water + 0.25, "The planks of %s lie at %.2f, over its water at %.2f" % [id, planks.global_position.y, water])
	check(absf(view.global_position.y + DrawnGround.in_room(view, Vector3.ZERO) - planks.global_position.y) < 0.01, "%s is walked on its planks" % id)

func check_fish_quay() -> void:
	await show("1660")
	var view: MapRoomView = app.window.view_of("1660")
	if view == null:
		check(false, "Fish Quay (1660) is built")
		return
	var floor_node: Node3D = view.get_node_or_null("WharfFloor") as Node3D
	check(floor_node != null and floor_node.get_child_count() >= 30, "Fish Quay (1660) has planks over its floor (%s)" % floor_node)
	if floor_node != null:
		check(is_equal_approx(floor_node.rotation.y, 0.0), "Its boards run along its water side, north")
		var board: MeshInstance3D = floor_node.get_child(0) as MeshInstance3D if floor_node.get_child_count() > 0 else null
		check(board != null and board.material_override is ShaderMaterial, "Its boards are the weathered plank material, not a flat colour")
	var edge: Node3D = view.get_node_or_null("WharfEdge_north") as Node3D
	check(edge != null and edge.find_child("ElvenJetty*", false, false) != null, "Its edge north is the elven jetty (%s)" % edge)
	check(view.get_node_or_null("QuayEdge_north") == null, "No stone face on a timber wharf")
	if edge != null:
		check(absf(edge.position.z + Grid.SIZE / 2) < 0.01, "It stands on the north edge (%s)" % edge.position)
	check(str(view.boundary_styles[NORTH]) == "none", "No wall on the wharf's water side (%s)" % view.boundary_styles[NORTH])

func check_herb_quay() -> void:
	await show("1662")
	var view: MapRoomView = app.window.view_of("1662")
	check(view != null and view.get_node_or_null("WharfFloor") != null, "Herb Quay (1662) has its plank floor")
	if view != null:
		var west: Node3D = view.get_node_or_null("WharfEdge_west") as Node3D
		check(west != null and absf(west.position.x + Grid.SIZE / 2) < 0.01, "Its wharf edge stands west, on the Gulf of Lhun (%s)" % west)
		check(view.get_node_or_null("QuayEdge_west") == null, "No stone face west")
		for side: int in [NORTH, Grid.SIDES.find("east"), Grid.SIDES.find("south")]:
			check(view.get_node_or_null("WharfEdge_" + Grid.SIDES[side]) == null and view.get_node_or_null("QuayEdge_" + Grid.SIDES[side]) == null,
				"and no edge %s" % Grid.SIDES[side])

func check_water_decks(map: MapCatalogue) -> void:
	check(PropLooks.deck_look({"deck": "planks"}) == "pier" and PropLooks.deck_look({"deck": "stone"}) == "jetty"
		and PropLooks.deck_look({"deck": "logs", "ruined": true}) == "pier_log_ruined"
		and PropLooks.deck_look({"deck": "planks", "ruined": true}) == "pier_ruined"
		and PropLooks.deck_look({"kind": "vessel", "deck": "planks"}) == "ship_deck" and PropLooks.deck_look({"kind": "pier", "deck": "planks"}) == "pier"
		and PropLooks.deck_look({"kind": "vessel", "deck": "planks", "hull": "ferry"}) == "ferry_hull", "A deck's look follows its deck, its ruin and its vessel")
	var whole: int = -1
	for pin: Array in [["1618", "elven_pier"], ["17143", "pier"], ["113467", "elven_pier"], ["118302", "pier"], ["105885", "pier_log_ruined"],
			["105294", "pier_log_ruined"], ["13144", "pier_ruined"]]:
		var id: String = str(pin[0])
		if not map.room_table.has(id):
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
			var drop: float = RoomFloor.waterfront_drop(map, id)
			check(drop <= -RoomFloor.BRIDGE_SHEET, "%s's water lies under its deck (%.2f)" % [id, drop])
			var props: Node = view.get_node_or_null("Props")
			if props != null:
				for prop: Node in props.get_children():
					if str(prop.get_meta("kind", "")) == "boat_afloat":
						var at: Vector3 = (prop as Node3D).position
						check(maxf(absf(at.x), absf(at.z)) > Grid.SIZE / 2, "%s's boat lies on the water across a side, off the deck (%s)" % [id, at])
		if str(pin[1]) == "pier" and deck != null:
			var boards: int = 0
			for node: Node in deck.find_children("*", "MeshInstance3D", true, false):
				var material: Material = (node as MeshInstance3D).material_override
				if material is ShaderMaterial and (material as ShaderMaterial).shader == Palette.HOUSE_WALL:
					boards += 1
			check(boards >= ObjectBridges.PLANK_TINTS.size(), "%s's deck boards, folded to one mesh for each of the %d tints, wear the weathered plank material (%d meshes)" % [id, ObjectBridges.PLANK_TINTS.size(), boards])
		var pieces: int = deck_pieces(deck)
		if id == "1618":
			whole = pieces
		elif str(pin[1]) == "pier_ruined":
			check(whole < 0 or pieces < whole, "A Disused Dock (13144) has gaps in its deck (%d pieces, a whole pier %d)" % [pieces, whole])

func vessel_looks(map: MapCatalogue) -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	for id: String in map.room_table.ids():
		var front: Dictionary = BakedRooms.record(map, id, "waterfront")
		if str(front.get("kind", "")) != BakedRooms.VESSEL or not map.drawn(id) or not MapLayout.unit_room(map.layout, id):
			continue
		var of_look: Array = found.get_or_add(PropLooks.deck_look(front), [])
		if of_look.size() < VESSELS_EACH:
			of_look.append(id)
	return found

func check_quay_boats(map: MapCatalogue) -> void:
	var afloat: int = 0
	for id: String in ["1727", "1723", "1728", "1651", "1664", "1721"]:
		if not map.room_table.has(id) or not PropSlots.quay(map, id):
			continue
		await show(id)
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			check(false, "%s is built" % id)
			continue
		var props: Node = view.get_node_or_null("Props")
		if props == null:
			continue
		for prop: Node in props.get_children():
			if str(prop.get_meta("kind", "")) in ["boat", "boat_afloat"]:
				var at: Vector3 = (prop as Node3D).position
				afloat += 1
				var under: Array[String] = dry_floors_under(map, id, at)
				check(under.is_empty(), "%s's boat lies on the water, over no dry floor (%s, over %s)" % [id, at, under])
	check(afloat > 0, "Some quay's ship lies on the water (%d)" % afloat)

func dry_floors_under(map: MapCatalogue, id: String, at: Vector3) -> Array[String]:
	var near: Array[String] = [id]
	for step: int in range(2):
		for from: String in near.duplicate():
			for side: int in range(4):
				for other: String in map.layout.beside(from, side):
					if not other in near:
						near.append(other)
	var found: Array[String] = []
	var half: float = Grid.SIZE / 2
	for other: String in near:
		var from_own: Vector3 = at - RectIndex.units(map.layout.cell_of(other)) + RectIndex.units(map.layout.cell_of(id))
		if maxf(absf(from_own.x), absf(from_own.z)) < half and not Vocab.has_terrain("water", BakedRooms.water_terrain(map, other)):
			found.append(other)
	return found

func check_vessels(map: MapCatalogue, overlay: MapOverlay) -> void:
	var looks: Dictionary[String, Array] = vessel_looks(map)
	for look: String in looks:
		for id: String in looks[look]:
			check(SkyRule.on(map, overlay).sky(id) == SkyRule.OPEN and not MapPresentation.is_indoor(map, overlay, id),
				"The deck of %s lies under the open sky (%s)" % [id, SkyRule.on(map, overlay).sky(id)])
			await show(id)
			var view: MapRoomView = app.window.view_of(id)
			if view == null:
				check(false, "The vessel %s is built" % id)
				continue
			var deck: Node3D = view.get_node_or_null("Props/bridge") as Node3D
			check(view.bridge and deck != null and str(deck.get_meta("appearance", "")) == look, "%s is built as a %s (%s)" % [id, look, deck])
			var water: Array = BakedRooms.record(map, id, "waterfront").get("water_sides", [])
			for side: int in range(4):
				var gangway: bool = str(BakedEdges.portal_on(map, id, Grid.SIDES[side]).get("icon", "")) == "ship"
				var railed: bool = gangway or Grid.SIDES[side] in water and map.room_table.leads(id, Grid.SIDES[side]).is_empty()
				var rail: Node3D = view.get_node_or_null("Bulwark_" + Grid.SIDES[side]) as Node3D
				check((rail != null) == railed,
					"%s has a bulwark on a water side no way leaves by and on its gangway's side, and nowhere else (%s, want %s)" % [id, Grid.SIDES[side], railed])
				check(rail == null or spans_middle(rail) != gangway, "%s's bulwark %s is open where the gangway comes aboard, and only there" % [id, Grid.SIDES[side]])
				var end: float = (ObjectBridges.FERRY_LENGTH if look == "ferry_hull" else Grid.SIZE) / 2
				check(rail == null or is_equal_approx(rail.position.length(), end),
					"%s's bulwark %s stands at its hull's end, %.2f off the middle (%s)" % [id, Grid.SIDES[side], end, rail.position if rail != null else null])
				check(Grid.SIDES[side] in view.doors or str(view.boundary_styles[side]) == "none",
					"%s has no wall on its %s side (%s)" % [id, Grid.SIDES[side], view.boundary_styles[side]])

func spans_middle(rail: Node3D) -> bool:
	return rail.find_children("*", "MeshInstance3D", true, false).any(func(piece: MeshInstance3D) -> bool:
		var box: AABB = piece.transform * piece.get_aabb()
		return box.position.x < ObjectBridges.GANGWAY_GAP / 2 - 0.01 and box.end.x > -ObjectBridges.GANGWAY_GAP / 2 + 0.01)

func ship_spaces(layout: MapLayout) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("icon", "")) == "ship" and str(record.get("display", "")) == "portal" and not ShipModel.is_wreck(record):
			found.append(id)
	return found

func check_ships(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var ships: Array[StringName] = ship_spaces(layout)
	for id: StringName in ships:
		var deck_sea: float = SeaRead.sea_level(layout, id, 0)
		check(not is_nan(deck_sea), "%s has its sea round the decks" % id)
		for member: String in SpaceRead.members_of(layout, id):
			var storey: int = RectIndex.authored_cell(layout, member).z
			var level: float = SeaRead.sea_level(layout, id, storey)
			check(is_equal_approx(level, deck_sea), "%s in %s has the deck's sea round it: %.2f, the deck's %.2f" % [member, id, level, deck_sea])
		await check_hull(map, id)

func check_hull(map: MapCatalogue, id: StringName) -> void:
	var record: Dictionary = map.layout.space(id)
	await show(SpaceSchema.front_room(record))
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and not app.window.surround.building, 60.0)
	var holder: LocalSpaceRoot = ship_root(id)
	check(holder != null and holder.icon != null and not holder.icon.pieces.is_empty(), "%s: its model is drawn at its quay" % id)
	if holder == null or holder.icon == null or holder.icon.pieces.is_empty():
		return
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	var deep: float = size.x if posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1 else size.y
	var front: float = INF
	for piece: MeshInstance3D in holder.icon.pieces:
		front = minf(front, (piece.transform * piece.mesh.get_aabb()).position.z)
	var off: float = front + deep * 0.5
	check(off >= 0.0 and off <= ShipModel.ALONGSIDE + 0.05, "%s: the hull lies alongside its quay, %.2f off the footprint's front" % [id, off])
	var window: MapWindow = app.window
	var hull: Vector3 = holder.icon.global_position
	var sea: Callable = window.surround.waters.sea_at_world if window.surround.visible else Callable()
	var under: Dictionary = GroundField.new(map, null, window.views, sea, window.shaped).surface(hull.x, hull.z, hull.y)
	check(str(under.get("kind", "")) == GroundField.OPEN and absf(float(under.get("water_y", INF)) - hull.y) < 0.05,
		"%s: open water under the hull, its waterline at %.2f: %s" % [id, hull.y, under])

func ship_root(id: StringName) -> LocalSpaceRoot:
	for node: Node in app.find_children("*", "Node3D", true, false):
		if node is LocalSpaceRoot and str(node.get_meta("space", "")) == str(id) and not node.has_meta("side_door"):
			return node as LocalSpaceRoot
	return null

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
		if not map.room_table.has(id):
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
			% [id, inside, view.miniature, MapLayout.unit_room(map.layout, id)])
		check(not view.bridge and view.get_node_or_null("Props/bridge") == null, "%s keeps its walls, no deck" % id)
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
		if map.room_table.has(id):
			check(is_nan(SeaLevel.of_room(map, id, overlay)), "No sea outside %s (its frame's sea level %s)" % [id, SeaLevel.of_room(map, id, overlay)])
	for id: String in ["1651", "1618"]:
		if map.room_table.has(id):
			check(MapPresentation.inside_landing(map, overlay, id).is_empty(), "no landing inside an outdoor waterfront at %s" % id)

func show(id: String) -> void:
	app.navigator.confirm_room(id, true)
	app.window.reload_visuals(true)
	await await_frames_until(func() -> bool: return app.window.view_of(id) != null and app.window.ladder.rung_of(id) >= RoomRung.PROPS, 60.0)
