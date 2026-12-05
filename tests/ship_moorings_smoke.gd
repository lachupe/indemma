# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const SHIP_ROOMS: Array[String] = ["mume:6007578", "mume:15066602", "mm:1814"]
const avallone_ROOM: String = "1802"

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	InstanceSurround.threaded = false
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	check(not map_path.is_empty(), "The test needs --map")
	if not map_path.is_empty():
		await check_map(map_path)
		if app != null and app.catalogue != null:
			await check_decks(app.catalogue, app.overlay)
			await check_ferry(app.catalogue)
			await check_avallone(app.catalogue)
	InstanceSurround.threaded = true
	print("Ship moorings smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole() and not app.window.surround.building)
	for frame: int in range(5):
		await process_frame

func ships_of(layout: MapLayout) -> Array[StringName]:
	var found: Array[StringName] = []
	for room: String in SHIP_ROOMS:
		found.append(space_holding(layout, room))
	return found

func check_map(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	for id: StringName in ships_of(layout):
		var record: Dictionary = layout.space(id)
		check(not record.is_empty() and str(record.get("display", "")) == "portal" and str(record.get("icon", "")) == "ship",
			"%s is a ship instance: %s %s" % [id, record.get("display"), record.get("icon")])
		if record.is_empty():
			continue
		var anchor: String = SpaceEntries.front_room(record)
		app.navigator.request_room(anchor, true)
		await settle_scene()
		var window: MapWindow = app.window
		var holder: LocalSpaceRoot = find_root(id)
		check(holder != null and holder.icon != null, "%s: its model is drawn from its anchor %s" % [id, anchor])
		if holder == null or holder.icon == null:
			continue
		var labels: Array[String] = []
		for piece: MeshInstance3D in holder.icon.pieces:
			labels.append(str(piece.name))
		check(labels.has("Ship_hull") and labels.has("Ship_sail") and not labels.has("Ship_black") and not labels.has("Ship_skull"),
			"%s: hull and sails, no flags or skulls: %s" % [id, labels])
		check(holder.ground == null, "%s: no ground of its own under the hull" % id)
		var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
		var deep: float = size.x if posmod(roundi(LayoutPlacement.fit_facing(record) / 90.0), 2) == 1 else size.y
		var hull_box := AABB()
		for piece: MeshInstance3D in holder.icon.pieces:
			var placed: AABB = piece.transform * piece.mesh.get_aabb()
			hull_box = placed if hull_box.size == Vector3.ZERO else hull_box.merge(placed)
		check(hull_box.position.z + deep * 0.5 <= ShipModel.ALONGSIDE + 0.05 and hull_box.position.z + deep * 0.5 >= 0.0,
			"%s: the hull lies alongside its anchor's quay, %.2f off the footprint's front (want %.2f at most; deep %.1f)"
				% [id, hull_box.position.z + deep * 0.5, ShipModel.ALONGSIDE, deep])
		var seat: float = LocalSpaceRoot.ship_seat(catalogue, app.overlay, id)
		check(absf(holder.icon.position.y - seat) < 0.001, "%s: the hull is seated at the sea: %.2f" % [id, holder.icon.position.y])
		var hull: Vector3 = holder.icon.global_position
		var surround: InstanceSurround = window.surround
		var field := GroundField.new(catalogue, null, window.views, surround.waters.sea_at_world if surround.visible else Callable(), window.shaped)
		var answer: Dictionary = field.surface(hull.x, hull.z, hull.y)
		check(str(answer.get("kind", "")) == GroundField.OPEN,
			"%s: open water under the hull, not land or paving: %s (frame %s)" % [id, answer, window.active_frame])
		if str(answer.get("kind", "")) == GroundField.OPEN:
			check(absf(float(answer.get("water_y", NAN)) - hull.y) < 0.05,
				"%s: its waterline at the water's level: hull %.2f, water %.2f" % [id, hull.y, float(answer.get("water_y", NAN))])
		print("%s: anchor %s, frame %s, seat %.2f, hull at %s, surface %s" % [id, anchor, window.active_frame, seat, hull, answer])

func find_root(id: StringName) -> LocalSpaceRoot:
	for node: Node in app.find_children("*", "Node3D", true, false):
		if node is LocalSpaceRoot and str(node.get_meta("space", "")) == str(id) and not node.has_meta("side_door"):
			return node as LocalSpaceRoot
	return null

const DECKS: Array[String] = ["1708", "1840", "1841", "1814", "1842", "1843", "1725", "1711", "95766", "111275"]

func check_decks(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	for id: String in DECKS:
		if not catalogue.rooms.has(id):
			check(false, "Room %s is on the map" % id)
			continue
		var front: Dictionary = MapPresentation.waterfront_deck(catalogue, overlay, id)
		check(str(front.get("kind", "")) == MapPresentation.VESSEL and RoomSky.sky_of(catalogue, overlay, id) == RoomSky.OPEN
				and not MapPresentation.is_indoor(catalogue, overlay, id),
				"%s (%s) is a vessel's deck under the open sky: %s, sky %s" % [catalogue.rooms[id].get("name", ""), id, front.get("kind", ""), RoomSky.sky_of(catalogue, overlay, id)])
	check(PropLooks.deck_look({"kind": "vessel", "deck": "planks"}) == "ship_deck" and PropLooks.deck_look({"kind": "pier", "deck": "planks"}) == "pier"
			and PropLooks.deck_look({"kind": "vessel", "deck": "planks", "hull": "ferry"}) == "ferry_hull",
			"A vessel's deck is the ship's planks, a ferry's its small hull (FIX.113), a pier's stays a pier's")
	check(OverlaySchema.valid_value("waterfront", {"kind": "vessel", "hull": "ferry"}) and not OverlaySchema.valid_value("waterfront", {"kind": "vessel", "hull": "raft"}),
			"A vessel's hull is a ship's or a ferry's")
	for pair: Array in [["95615", str(space_holding(layout, "mume:6007578"))], ["95624", str(space_holding(layout, "mm:1814"))]]:
		var id: String = pair[0]
		check(MapPresentation.is_indoor(catalogue, overlay, id) and str(layout.space_of(id)) == str(pair[1])
				and MapPresentation.waterfront_deck(catalogue, overlay, id).is_empty(),
				"Below Decks (%s) stays indoors, in its ship's frame %s, no deck: %s" % [id, pair[1], layout.space_of(id)])
		var materials: Dictionary = overlay.resolve(catalogue, id).get("materials", {})
		check(str(materials.get("floor", "")) == "planks" and str(materials.get("walls", "")) == "timber", "Below Decks (%s) is planks and timber: %s" % [id, materials])
	var mid: Vector2 = layout.centre_of("1708")
	check(layout.centre_of("1840").is_equal_approx(mid + Vector2(0, 1)) and layout.centre_of("1841").is_equal_approx(mid + Vector2(0, -1))
			and layout.centre_of("95615").is_equal_approx(mid + Vector2(0, 1)) and layout.storey_of("95615") == -1,
			"The White Ship at the Grey Havens is one line north-south: aft %s, midships %s, fore %s, the hold %s" % [layout.centre_of("1840"), mid, layout.centre_of("1841"), layout.centre_of("95615")])
	var at_sea: Vector2 = layout.centre_of("1814")
	check(layout.centre_of("1842").is_equal_approx(at_sea + Vector2(-1, 0)) and layout.centre_of("1843").is_equal_approx(at_sea + Vector2(1, 0)),
			"At Avallone it is one line east-west: fore %s, midships %s, aft %s" % [layout.centre_of("1842"), at_sea, layout.centre_of("1843")])
	for space: StringName in ships_of(layout):
		check(SpaceNesting.holes(layout, space).is_empty(), "%s has no building mass in a cell its rooms left: %s" % [space, SpaceNesting.holes(layout, space)])
	for space: StringName in ships_of(layout):
		var level: float = SeaLevel.sea_level(catalogue, space, 0, overlay)
		check(not is_nan(level), "%s has its sea round the decks, at %.2f" % [space, level])
	for pair: Array in [["95615", str(space_holding(layout, "mume:6007578"))], ["95624", str(space_holding(layout, "mm:1814"))]]:
		var below: String = pair[0]
		var space := StringName(str(pair[1]))
		var deck_level: float = SeaLevel.sea_level(catalogue, space, 0, overlay)
		var own_level: float = SeaLevel.sea_level(catalogue, space, RectIndex.authored_cell(layout, below).z, overlay)
		check(not is_nan(own_level) and is_equal_approx(own_level, deck_level),
			"Below Decks' storey (%s) has the deck's sea: %.2f, the deck's %.2f" % [below, own_level, deck_level])
		app.navigator.request_room(below, true)
		await settle_scene()
		var surround: InstanceSurround = app.window.surround
		var view: MapRoomView = app.window.view_of(below)
		check(view != null and surround != null and surround.visible and not is_nan(surround.waters.sea_y),
			"Standing in Below Decks (%s) the surround has its sea (sea_y %s, frame %s)" % [below, surround.waters.sea_y if surround != null else NAN, app.window.active_frame])
		if view == null or surround == null or is_nan(surround.waters.sea_y):
			continue
		var outside: Vector3 = view.global_position + Vector3(-(Grid.SIZE * 0.5 + 3.0), 0.0, 0.0)
		var sea: Dictionary = surround.waters.sea_at_world(outside.x, outside.z)
		check(not sea.is_empty(), "Just west of Below Decks (%s) is the sea, not bare land: %s" % [below, sea])
	for row: Array in [["1725", ["west", "east", "south"], ["north"]], ["1708", ["west"], ["north", "east", "south"]]]:
		var id: String = row[0]
		app.navigator.request_room(id, true)
		await settle_scene()
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			check(false, "Room %s is built" % id)
			continue
		var deck: Node3D = view.get_node_or_null("Props/bridge") as Node3D
		check(view.bridge and deck != null and str(deck.get_meta("appearance", "")) == "ship_deck", "%s is built as a ship's deck (%s)" % [id, deck])
		for side: int in range(4):
			if not Grid.SIDES[side] in view.doors:
				check(str(view.boundary_styles[side]) == "none", "%s has no wall on its %s side (%s)" % [id, Grid.SIDES[side], view.boundary_styles[side]])
		for side: String in row[1]:
			check(view.get_node_or_null("Bulwark_" + side) != null, "%s has a bulwark along its %s side" % [id, side])
		for side: String in row[2]:
			check(view.get_node_or_null("Bulwark_" + side) == null, "%s has no bulwark on its %s side, where a way leaves" % [id, side])

const FERRY: String = "111275"
const FERRY_RIVER: String = "98125"

func check_ferry(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	for id: String in [FERRY, FERRY_RIVER, "98121", "98049"]:
		if not catalogue.rooms.has(id):
			check(false, "Room %s is on the map" % id)
			return
	check(layout.cell_of(FERRY) == layout.cell_of(FERRY_RIVER) and layout.frame_of(FERRY) == MapLayout.WORLD,
		"The ferry (111275) stands in the Anduin's cell (98125): %s, the river %s" % [layout.cell_of(FERRY), layout.cell_of(FERRY_RIVER)])
	check(LayoutLand.river_under(layout, FERRY) == FERRY_RIVER, "The Anduin (98125) runs under the ferry's deck: %s" % LayoutLand.river_under(layout, FERRY))
	check(layout.centre_of("98121").is_equal_approx(layout.centre_of(FERRY) + Vector2(-1, 0))
			and layout.centre_of("98049").is_equal_approx(layout.centre_of(FERRY) + Vector2(1, 0)),
		"Its banks meet it west and east: %s, %s, the ferry %s" % [layout.centre_of("98121"), layout.centre_of("98049"), layout.centre_of(FERRY)])
	app.navigator.request_room(FERRY, true)
	await settle_scene()
	var view: MapRoomView = app.window.view_of(FERRY)
	if view == null:
		check(false, "The ferry is built")
		return
	var deck: Node3D = view.get_node_or_null("Props/bridge") as Node3D
	check(view.bridge and deck != null and str(deck.get_meta("appearance", "")) == "ferry_hull", "The ferry is built as a ferry's hull (%s)" % deck)
	for side: String in ["north", "south"]:
		var rail: Node3D = view.get_node_or_null("Bulwark_" + side) as Node3D
		check(rail != null and is_equal_approx(rail.position.length(), ObjectBridges.FERRY_LENGTH / 2),
			"The ferry has its bulwark %s, at the hull's end: %s" % [side, rail.position if rail != null else null])
	for side: String in ["west", "east"]:
		check(view.get_node_or_null("Bulwark_" + side) == null, "and none %s, where its way leaves" % side)
	check(app.window.view_of(FERRY_RIVER) != null, "The river is drawn under the deck")
	check(absf(layout.ground.room_floor(FERRY_RIVER) - (layout.ground.room_floor("98025") + layout.ground.room_floor("98123")) * 0.5) < 1.0,
		"The river under the ferry lies at the water either side: %.2f, %.2f and %.2f" % [layout.ground.room_floor(FERRY_RIVER), layout.ground.room_floor("98025"), layout.ground.room_floor("98123")])
	print("Ferry: cell %s, deck %.2f, river %.2f, banks %.2f %.2f, water %.2f %.2f" % [layout.cell_of(FERRY), layout.ground.room_floor(FERRY), layout.ground.room_floor(FERRY_RIVER), layout.ground.room_floor("98121"), layout.ground.room_floor("98049"), layout.ground.room_floor("98025"), layout.ground.room_floor("98123")])

func check_avallone(catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var avallone: StringName = space_holding(layout, avallone_ROOM)
	check(str(layout.space(avallone).get("outside", "")) == "none" and str(layout.space(avallone).get("display", "")) == "portal",
			"Avallone is an instance with no outside drawn: %s, %s" % [layout.space(avallone).get("display", ""), layout.space(avallone).get("outside", "")])
	check(OverlaySchema.space_error({"front": "1 west", "portals": {"1 west": {"look": "none"}}}).is_empty()
			and not OverlaySchema.space_error({"portals": {"1 west": {"look": "small"}}}).is_empty(),
			"A front Portal's `look` takes \"none\" (nothing drawn at its way in), and no made-up word")
	app.navigator.request_room("1708", true)
	await settle_scene()
	var holder: LocalSpaceRoot = find_root(avallone)
	check(holder == null or (holder.icon == null and holder.find_children("*", "MeshInstance3D", true, false).is_empty()),
			"From the White Ship's deck nothing of Avallone is built: %s" % [holder])
	check("1802" in ExitRule.of_room(layout.rooms, "1708", "north") and layout.space_of("1802") == avallone, "1708's way north still leads into Avallone: %s" % [ExitRule.of_room(layout.rooms, "1708", "north")])
	app.navigator.request_room("1802", true)
	await settle_scene()
	check(app.window.view_of("1802") != null and app.window.active_frame == avallone, "Standing on the Lamplit Quays, Avallone is built: frame %s" % app.window.active_frame)
	var ship: LocalSpaceRoot = find_root(space_holding(layout, "mm:1814"))
	check(ship != null and ship.icon != null, "and the White Ship's model lies at Avallone's own quay")
