# tier: map
extends "res://tests/test_support.gd"

# The ships at their moorings (FIX.74): the White Ship west of At the End of the Pier (1707, the Grey Havens), the same
# ship south of the Lamplit Quays (1802, Avallone) and the large fishing boat south of the Fish Quay (1724) are
# instances drawn outside as a ship (icon "ship", ShipModel). On the real map, from inside the frame each is moored in:
# the ship's model is built (its kit parts, no flags or skulls), it lays no ground of its own, its waterline stands at
# the frame's sea level (SeaLevel.sea_level(), or SEA_DROP under its quay where the frame has no sea), and
# GroundField.surface() under the hull's middle answers OPEN water there, not land or paving.
#
#   ./run.sh --headless --script tests/ship_moorings_smoke.gd -- --map=$(tools/store_paths.py map)
#
# Without --map it fails: there is nothing to check. Nothing is rendered: how the ships look is unseen.

const MapSource = preload("res://tests/map_source.gd")
## A room of each ship (the White Ship, the fishing boat, the other White Ship), which finds its space (space_holding()).
const SHIP_ROOMS: Array[String] = ["mume:6007578", "mume:15066602", "mm:1814"]
## A room of Avallone (the Lamplit Quays).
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

## The ships' spaces, found by their rooms.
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
		# Moored alongside (FIX.74, ShipModel.alongside_z()): the hull's side, all its parts, ALONGSIDE off the
		# footprint's front (-Z, the quay or pier of its anchor), or less where its beam fills the footprint (the fishing
		# boat), not centred a body's width out in the water (5.39 off at the Grey Havens and Avallone before).
		var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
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

## The rooms aboard (TODO FIX.77; the user: rooms aboard big boats and ferries "cannot be like this, without water
## outside too", "fix the ferries everywhere"): the ten rooms the hand lists as a vessel's deck (data/overlays/
## readings.json, `waterfront` kind "vessel") lie under the open sky whatever MMapper's terrain says, are decks
## (MapPresentation.waterfront_deck()) with the ship's planks (PropLooks.deck_look()), and in a ship's instance the sea
## stands at a level (SeaLevel.sea_level()), under the deck. Below Decks stays a room indoors, in its ship's frame, of
## planks and timber. Built: Aboard a Large Fishing Boat (1725) is a bridge's deck "ship_deck" with no wall on any side
## and a bulwark on its three outboard sides, none on the gangway's (north); Upon the White Ship (1708) the same with
## a bulwark west only: its ways lead north and east, and the Foredeck lies south.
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
	# At the Grey Havens the three decks are one straight hull across the pier's end (the user, 2026-10-08: "About the
	# white ship - yes. The idea is that the ship is docked in different direction"): the Aftdeck north of midships,
	# where its way north leads, the Foredeck south, Below Decks under the Aftdeck; at Avallone the hull lies east-west.
	var mid: Vector2 = layout.centre_of("1708")
	check(layout.centre_of("1840").is_equal_approx(mid + Vector2(0, 1)) and layout.centre_of("1841").is_equal_approx(mid + Vector2(0, -1))
			and layout.centre_of("95615").is_equal_approx(mid + Vector2(0, 1)) and layout.storey_of("95615") == -1,
			"The White Ship at the Grey Havens is one line north-south: aft %s, midships %s, fore %s, the hold %s" % [layout.centre_of("1840"), mid, layout.centre_of("1841"), layout.centre_of("95615")])
	var at_sea: Vector2 = layout.centre_of("1814")
	check(layout.centre_of("1842").is_equal_approx(at_sea + Vector2(-1, 0)) and layout.centre_of("1843").is_equal_approx(at_sea + Vector2(1, 0)),
			"At Avallone it is one line east-west: fore %s, midships %s, aft %s" % [layout.centre_of("1842"), at_sea, layout.centre_of("1843")])
	# No closed house stands in a cell a ship's rooms left on MMapper's grid (SpaceNesting.holes()): the sea is there.
	# With the decks in a line, Below Decks' old cell beside the Foredeck and Avallone's footprint drew one.
	for space: StringName in ships_of(layout):
		check(SpaceNesting.holes(layout, space).is_empty(), "%s has no building mass in a cell its rooms left: %s" % [space, SpaceNesting.holes(layout, space)])
	for space: StringName in ships_of(layout):
		var level: float = SeaLevel.sea_level(catalogue, space, 0, overlay)
		check(not is_nan(level), "%s has its sea round the decks, at %.2f" % [space, level])
	# Below Decks lies in the sea too (FIX.77: "round Below Decks the surround is bare land, not the sea with the hull in
	# it"): its storey has no waterfront, so its sea is the deck's (SeaLevel.sea_level() on a ship's lower storey), and
	# the surround seeds it right round the hull's inside. Standing there, the ground just outside its west side is open
	# water at the deck's sea level.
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

## The Ferry in the Anduin (111275, TODO FIX.113) stands on the river between its banks, not three cells south of
## them on a patch of reeds (MMapper's 454,-176): a hand position (tools/place_by_hand/anduin_ferry.json) stands it in
## the cell of Anduin River (98125), and the river stays there under its deck as a river under a bridge
## (LayoutLand.rivers_under(), the hand's bridge over the river's own cell), so the ferry's deck lies on the river's own
## water and lays no sheet of its own. Its ways west to Light Forest on the Riverbank (98121) and east to Forest of Oaks
## (98049) meet across a side, and its bulwarks stand north and south, along the river.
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
	# The user's answer of 2026-10-15 (FIX.113, shape A): a hull about 4 wide by 10 long in the river's channel, with
	# gangplanks to both banks and the water showing round it, its bulwarks closing the hull's ends.
	check(view.bridge and deck != null and str(deck.get_meta("appearance", "")) == "ferry_hull", "The ferry is built as a ferry's hull (%s)" % deck)
	for side: String in ["north", "south"]:
		var rail: Node3D = view.get_node_or_null("Bulwark_" + side) as Node3D
		check(rail != null and is_equal_approx(rail.position.length(), ObjectBridges.FERRY_LENGTH / 2),
			"The ferry has its bulwark %s, at the hull's end: %s" % [side, rail.position if rail != null else null])
	for side: String in ["west", "east"]:
		check(view.get_node_or_null("Bulwark_" + side) == null, "and none %s, where its way leaves" % side)
	# (That the deck lies AFLOAT_DECK, 0.6, over its water and not a bridge's height is the bake's: settle_surface() in
	# tools/world_bake.py, tests/test_bake_rules.py; since height-field step 2b the layout no longer settles.)
	check(app.window.view_of(FERRY_RIVER) != null, "The river is drawn under the deck")
	# Afloat (its position's `afloat`), no bridge: the river is not dipped into a trough under it nor its banks raised.
	check(absf(layout.ground.room_floor(FERRY_RIVER) - (layout.ground.room_floor("98025") + layout.ground.room_floor("98123")) * 0.5) < 1.0,
		"The river under the ferry lies at the water either side: %.2f, %.2f and %.2f" % [layout.ground.room_floor(FERRY_RIVER), layout.ground.room_floor("98025"), layout.ground.room_floor("98123")])
	print("Ferry: cell %s, deck %.2f, river %.2f, banks %.2f %.2f, water %.2f %.2f" % [layout.cell_of(FERRY), layout.ground.room_floor(FERRY), layout.ground.room_floor(FERRY_RIVER), layout.ground.room_floor("98121"), layout.ground.room_floor("98049"), layout.ground.room_floor("98025"), layout.ground.room_floor("98123")])

## Nothing of Avallone is drawn from the White Ship while she lies at the Grey Havens (the user, 2026-10-08: "no"): the
## space's entry says `outside`: "none" (OverlaySchema), so no model and no ground of it stands at its way in from Upon
## the White Ship (1708). It is entered as before: 1708's way north leads to the Lamplit Quays (1802), a room of
## Avallone, which is built when the body stands there, with the ship's model at its own quay.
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
