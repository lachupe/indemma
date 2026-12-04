# tier: map
extends "res://tests/test_support.gd"

# The hobbit-houses over the rooms of a hobbit's house drawn as rooms (MapRoof.build_turf_model()). The user,
# 2026-10-10: "Also the one we procedurally generate is sometimes needed, but appears to be very slow. Can we replace it
# with these?", and asked whether over the houses drawn as rooms too, "Models everywhere".
#
#   ./run.sh --headless --script tests/smial_roofs_smoke.gd -- --map=/path/to/arda.xml
#
# With the map, under the shipped layers: every building Settlements.is_smial() calls a hole gets a turf lid; of those with
# one way out (no other way to keep open), most stand as one of the Shire's hobbit-house models; each model covers its
# rooms and their walls, stands over them, faces its way in, and is put away whole while the character is inside and
# back outside; a house with other ways out keeps the built hill, so they stay open (Small Hobbit Farm). In the game's
# window outside a modelled house (the room its way out leads to), no wall of a modelled house's rooms stands round it from
# outside, and they stand again inside.

const MapSource = preload("res://tests/map_source.gd")

## A hole drawn with one way out, an anchor room: Bag End's.
const BAG_END: String = "2448"

var failed: bool = false

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var options := LayoutPipeline.Options.new()
	options.seeding = RoomSeeding.seeded_items
	options.check_edits = false
	LayoutPipeline.warm()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.stack([MapSource.OVERLAY]), options)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	LayoutPipeline.commit(laid)
	var index := MapBuildings.new()
	index.configure(laid.catalogue, laid.overlay)
	var holder := MapHolder.new()
	holder.catalogue = laid.catalogue
	holder.overlay = laid.overlay
	root.add_child(holder)
	var seen: Dictionary = {}
	var holes: int = 0
	var modelled: Array[String] = []
	var hills: Array[String] = []
	var open_hills: int = 0
	var chosen: Dictionary[String, int] = {}
	var outside: String = ""
	var started: int = Time.get_ticks_msec()
	for id: String in laid.catalogue.rooms:
		var key: String = index.key_of(id)
		if key.is_empty() or seen.has(key):
			continue
		seen[key] = true
		var building: Dictionary = index.building(key)
		if not Settlements.is_smial(laid.catalogue, laid.overlay, building["rooms"]):
			building_checks(building, holder, laid)
			continue
		holes += 1
		var roof := MapRoof.new()
		roof.map_catalogue = holder.get("catalogue")
		roof.map_overlay = holder.get("overlay")
		holder.add_child(roof)
		roof.build(building, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
		var label: String = "%s %s" % [key, laid.catalogue.rooms[str(building["anchor"])].get("name", "")]
		check(roof.covering == "turf", "%s has a turf lid: %s" % [label, roof.covering])
		if roof.has_meta("turf_model"):
			modelled.append(label)
			chosen[str(roof.get_meta("turf_model"))] = chosen.get(str(roof.get_meta("turf_model")), 0) + 1
			model_checks(roof, label)
			if outside.is_empty():
				outside = outside_of(laid.catalogue, building["rooms"])
		else:
			hills.append(label)
			if not roof.turf_open.is_empty():
				open_hills += 1
			check(not roof.turf_open.is_empty() or roof.turf_front.is_empty() or roof.pieces.any(
				func(piece: MeshInstance3D) -> bool: return roof.label_of(piece) == "Turf"),
				"%s keeps the built hill: %s" % [label, roof.pieces.map(func(piece: MeshInstance3D) -> String: return roof.label_of(piece))])
		roof.queue_free()
	print("Building models not dug in: %d, with a turf apron: %s" % [buildings, aproned])
	check(buildings > 0 and aproned.is_empty(), "No building model but a hole's stands in a turf apron (FIX.703): %d, %s" % [buildings, aproned])
	print("Rooms under a building model on their ground: %d, the land drawing the floor of all but %s; buildings with a room off its ground: %d, their lid's base over the ground rooms' floor: %s"
		% [held, unheld.slice(0, 12), lofted, raised.slice(0, 12)])
	print("  of those, a base on the highest room's floor would stand over the ground rooms: %d" % off_rooms_lifted_base)
	check(unheld.is_empty(), "Every room under a building model on its ground, on the world's land or a miniature's, has the land as its floor "
		+ "(GroundHeight.land_holds(): no built plate of its own; MapLayout.house_floor(), FIX.703, FIX.689): %s" % [unheld.slice(0, 12)])
	check(raised.is_empty(), "A model house with a room off its ground (a loft, a cellar) has its lid's base on its ground rooms' floor, never the "
		+ "loft's (LidPlacement.walls_floor(); FIX.703 review): %s" % [raised.slice(0, 12)])
	print("Hobbit houses drawn as rooms: %d; with a model %d, the hill %d (%d of them with other ways out kept open); %d ms"
		% [holes, modelled.size(), hills.size(), open_hills, Time.get_ticks_msec() - started])
	print("  models: %s" % [chosen])
	print("  the hill: %s" % [hills])
	check(holes > 0, "the map has hobbit houses drawn as rooms")
	check(modelled.size() > hills.size() - open_hills, "most of those with one way out stand as models: %d models, %d hills"
		% [modelled.size(), hills.size()])
	check(chosen.size() >= 2 or modelled.size() < 4, "and they vary: %s" % [chosen])
	holder.queue_free()
	await process_frame
	check(not outside.is_empty(), "a modelled hobbit-house has a way out to a room on the land")
	if not outside.is_empty():
		await walls_checks(map_path, outside)
	end_test(1 if failed else 0)

var buildings: int = 0
var aproned: Array[String] = []
var held: int = 0
var unheld: Array[String] = []
var lofted: int = 0
var raised: Array[String] = []
var off_rooms_lifted_base: int = 0

## A building that is no hole and carries a building model (a hand's `house_model`, world land or a miniature's): no turf apron under it,
## one rule (FIX.703: Bree's miniature houses stood on pale square pads; FIX.668 had covered the world land's only).
func building_checks(building: Dictionary, holder: MapHolder, laid: LayoutPipeline.LayoutResult) -> void:
	if not (building["rooms"] as Array).any(func(id: Variant) -> bool:
			return not DoorLook.building_model(laid.catalogue, laid.overlay, str(id)).is_empty()):
		return
	var layout: MapLayout = laid.catalogue.layout
	var ground_floor: float = -INF
	var off_ground: bool = false
	for id: Variant in building["rooms"]:
		var room: String = str(id)
		if not layout.on_its_ground(room):
			off_ground = true
			continue
		if layout.storey_of(str(building["anchor"])) == 0 and layout.ground != null:
			ground_floor = maxf(ground_floor, layout.ground.room_floor(room))
		if layout.house_floor(room) and layout.ground != null and layout.ground.has_land():
			held += 1
			if not layout.ground.land_holds(room):
				unheld.append(room)
	if off_ground and ground_floor > -INF:
		lofted += 1
		var every: float = -INF
		for id: Variant in building["rooms"]:
			every = maxf(every, layout.ground.room_floor(str(id)))
		if every > ground_floor + 0.05:
			off_rooms_lifted_base += 1      # the base the highest room's floor would give (before the FIX.703 review)
		var base: float = LidPlacement.walls_floor(layout, building)
		if not is_nan(base) and base > ground_floor + 0.05:
			raised.append("%s %+.2f" % [str(building["anchor"]), base - ground_floor])
	var roof := MapRoof.new()
	roof.map_catalogue = holder.get("catalogue")
	roof.map_overlay = holder.get("overlay")
	holder.add_child(roof)
	roof.build(building, {"tint": Palette.COUNTRY, "saturation": Palette.SATURATION, "roof": Color.GRAY, "gable": Color.GRAY})
	if roof.has_meta("turf_model"):
		buildings += 1
		if roof.pieces.any(func(piece: MeshInstance3D) -> bool: return roof.label_of(piece) == "TurfApron"):
			aproned.append(str(building["anchor"]))
	roof.queue_free()

## A room on the land a way out of the building's `rooms` leads to (its street, the land before its door), else "".
static func outside_of(catalogue: MapCatalogue, rooms: Array) -> String:
	var own: Dictionary = {}
	for id: Variant in rooms:
		own[str(id)] = true
	for id: String in own:
		for dir: Variant in catalogue.exits_of(id):
			for to: String in catalogue.known_targets(id, str(dir)):
				if not own.has(to) and catalogue.rooms.has(to) and catalogue.layout.frame_of(to) == MapLayout.WORLD:
					return to
	return ""

## In the game's window, at `street` (the room outside a modelled house: outside_of(); it was Newbury's 3130 in Buckland till its houses
## were drawn otherwise): a hobbit-house model over a house drawn as rooms stands with no wall of its rooms round it, nor of the rooms
## beside it on their side, while the body is outside (the user, 2026-10-10: "the hobbit house should not be enclosed in walls"); walked
## in, its rooms' walls stand again.
func walls_checks(map_path: String, street: String) -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.navigator.request_room(street, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	var camera: Camera3D = root.get_camera_3d()
	app.window.roofing.update_roofs(camera, app.window.view_of(street).global_position)
	var houses: int = 0
	var walled: Array[String] = []
	var inside_room: String = ""
	for key: String in app.window.roofing.roofs:
		var lid: MapRoof = app.window.roofing.roofs[key]
		if not lid.has_meta("turf_model"):
			continue
		houses += 1
		for id: String in lid.rooms:
			var view: MapRoomView = app.window.view_of(id)
			if view == null:
				continue
			inside_room = id if inside_room.is_empty() else inside_room
			for side: int in range(4):
				if view.wall_shells[side].visible:
					walled.append("%s %s" % [id, Grid.SIDES[side]])
	print("Hobbit-house models in the window at %s: %d; walls shown round them: %s" % [street, houses, walled])
	check(houses > 0 and walled.is_empty(), "No wall stands round a hobbit-house model from outside: %d houses, %s" % [houses, walled])
	if not inside_room.is_empty():
		app.navigator.request_room(inside_room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		app.window.roofing.update_roofs(camera, app.window.view_of(inside_room).global_position)
		var view: MapRoomView = app.window.view_of(inside_room)
		var standing: int = 0
		for side: int in range(4):
			standing += int(view.wall_shells[side].visible)
		check(standing > 0, "Walked into %s, its walls stand again: %d" % [inside_room, standing])

## One model over its house's rooms: TurfModel pieces and its turf apron and worn patch only (round 2: set into the land, no square
## floor under it), the model over the cells of its top storey and their walls, taller than the walls, the apron past them; off whole
## inside, back outside.
func model_checks(roof: MapRoof, label: String) -> void:
	var drawn := AABB()
	var apron := AABB()
	for piece: MeshInstance3D in roof.pieces:
		check(roof.label_of(piece) in [MapRoof.TURF_MODEL, "TurfApron", "TurfWorn"], "%s: only the model's pieces: %s" % [label, roof.label_of(piece)])
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		if roof.label_of(piece) == "TurfApron":
			apron = box
		elif roof.label_of(piece) == MapRoof.TURF_MODEL:
			drawn = box if drawn.size == Vector3.ZERO else drawn.merge(box)
	var index: int = roof.rooms.find(roof.anchor_id)
	var anchor: Vector3i = roof.cells[maxi(index, 0)]
	var rooms_box := AABB()
	for cell: Vector3i in roof.covered_cells:
		var at: Vector3 = MapRoof.offset(cell - anchor)
		var box := AABB(at - Vector3(Grid.SIZE * 0.5, at.y - drawn.position.y, Grid.SIZE * 0.5), Vector3(Grid.SIZE, 0.1, Grid.SIZE))
		rooms_box = box if rooms_box.size == Vector3.ZERO else rooms_box.merge(box)
	if roof.named_model.is_empty():
		check(drawn.position.x <= rooms_box.position.x + 0.05 and drawn.end.x >= rooms_box.end.x - 0.05
			and drawn.position.z <= rooms_box.position.z + 0.05 and drawn.end.z >= rooms_box.end.z - 0.05
			and drawn.size.y >= Smial.EDGE_HEIGHT, "%s: the model covers the rooms and stands over their walls: %s over %s"
			% [label, drawn, rooms_box])
	else:
		# A hand's model (a room's `house_model`) is held to a kit house's height (SmialModel.house_scale()) and, where that leaves it
		# smaller than its rooms, stands in their middle (MapRoof.build_turf_model(); FIX.401: A Comfortable Smial, 2431, MAPEDIT.323).
		var off: Vector3 = drawn.get_center() - rooms_box.get_center()
		check(Vector2(off.x, off.z).length() < 0.1 and drawn.size.y >= Smial.EDGE_HEIGHT,
			"%s: the hand's model stands in the middle of its rooms, over their walls: %s over %s" % [label, drawn, rooms_box])
	if roof.on_house_floor():
		# A hand's model on a house floor stands on the land levelled under it (the bake's house pad, FIX.668): no turf apron round it
		# (2217 The Mayor's Office, 2219 A Cupboard).
		check(apron.size == Vector3.ZERO, "%s: a model on its house floor has no turf apron: %s" % [label, apron])
	else:
		check(apron.position.x < rooms_box.position.x and apron.end.x > rooms_box.end.x and apron.position.z < rooms_box.position.z
			and apron.end.z > rooms_box.end.z, "%s: its turf apron reaches past the rooms' lines: %s over %s" % [label, apron, rooms_box])
	roof.take_off(true)
	check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return not piece.is_visible_in_tree()),
		"%s: inside, the model is put away" % label)
	roof.take_off(false)
	check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.visible), "%s: outside, it stands again" % label)
	# ADR 0093: a model that is its room's own interior (`house_inside`: Durin's Tower 38004) stays up inside, as the room's walls
	roof.house_inside = true
	roof.take_off(true)
	check(roof.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.is_visible_in_tree()), "%s: a house_inside model stays up inside" % label)
	roof.house_inside = false

func _initialize() -> void: call_deferred("run")
