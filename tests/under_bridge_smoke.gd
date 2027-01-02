# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const RIVER: String = "5375"
const BRIDGE: String = "5012"
const WEST: String = "4995"
const EAST: String = "5024"
const FISSURE: String = "5110"

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(5):
		await process_frame

func walk_low() -> float:
	var centre: Vector3 = app.window.center(BRIDGE)
	var lowest: float = INF
	for frame: int in range(600):
		var at: Vector3 = app.actor.position
		if absf(at.x - centre.x) <= 7.5 and absf(at.z - centre.z) <= 7.5:
			lowest = minf(lowest, at.y)
		if app.actor.motion == null or not app.actor.motion.is_running():
			break
		await process_frame
	return lowest

func deck_pieces() -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	var view: MapRoomView = app.window.views.get(BRIDGE, null)
	if view == null:
		return found
	for child: Node in view.find_children("*", "MeshInstance3D", true, false):
		if child.name != BridgeAbutment.NODE_NAME:
			found.append(child as MeshInstance3D)
	return found

static func opacity_of(piece: MeshInstance3D) -> float:
	var material: Material = piece.material_override
	for index: int in range(piece.get_surface_override_material_count()):
		if material == null:
			material = piece.get_surface_override_material(index)
	if material is ShaderMaterial:
		return float((material as ShaderMaterial).get_shader_parameter("opacity"))
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).albedo_color.a
	return 1.0

static func clip_halfspace(points: Array[Vector3], normal: Vector3, bound: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if points.is_empty():
		return result
	var previous: Vector3 = points[points.size() - 1]
	var previous_d: float = normal.dot(previous) - bound
	var previous_in: bool = previous_d >= 0.0
	for point: Vector3 in points:
		var distance: float = normal.dot(point) - bound
		var within: bool = distance >= 0.0
		if within:
			if not previous_in:
				result.append(previous.lerp(point, previous_d / (previous_d - distance)))
			result.append(point)
		elif previous_in:
			result.append(previous.lerp(point, previous_d / (previous_d - distance)))
		previous = point
		previous_d = distance
		previous_in = within
	return result

static func clip_volume(triangle: Array[Vector3], opening: Vector3, limit: float, offset: float) -> Array[Vector3]:
	var side: float = signf(opening.z)
	var points: Array[Vector3] = triangle
	points = clip_halfspace(points, Vector3.RIGHT, opening.x + offset)
	points = clip_halfspace(points, Vector3.LEFT, -opening.y + offset)
	points = clip_halfspace(points, Vector3(0.0, 0.0, side), limit + offset)
	points = clip_halfspace(points, Vector3.UP, -0.6 + offset)
	return points

static func polygon_area(points: Array[Vector3]) -> float:
	if points.size() < 3:
		return 0.0
	var sum := Vector3.ZERO
	for index: int in range(1, points.size() - 1):
		sum += (points[index] - points[0]).cross(points[index + 1] - points[0])
	return sum.length() * 0.5

## How far the drawn deck reaches to each side of its middle line: what the bake sets the stairs beside (bake/ways/deck_ends.py model_edge(), FIX.2428).
func drawn_half(id: String) -> float:
	var row: Dictionary = BridgeCatalogue.room(OverlayKeys.stable_key(app.catalogue, id))
	var walk: Dictionary = BridgeCatalogue.walk_of(str(row.get("model", "")))
	return TypedRead.num_of(walk.get("outer", 0.0)) * TypedRead.num_of(row.get(BridgeCatalogue.FIT_SCALE, 1.0)) / 2.0

func ways_checks() -> void:
	var layout: MapLayout = app.layout
	var catalogue: MapCatalogue = app.catalogue
	check(LayoutLand.bank_side(layout, RIVER) == 2, "The flight up from under the Nen-i-Sul bridge stands on the east bank: side %d" % LayoutLand.bank_side(layout, RIVER))
	var down: Dictionary = RoomLayout.placed_ways(catalogue, app.overlay, BRIDGE, []).get("down", {})
	var up: Dictionary = RoomLayout.placed_ways(catalogue, app.overlay, RIVER, []).get("up", {})
	check(str(down.get("way", "")) == "stairs" and bool(down.get("beside_deck", false)) and not bool(down.get("beneath", true))
		and int(down.get("border", -1)) == 2 and bool(up.get("beside_deck", false)),
		"Its stairs stand beside the deck, both ends: %s" % [down])
	var rect: Rect2 = WayShape.stairwell_rect("down", down)
	var half: float = drawn_half(BRIDGE)
	check(half > 1.0 and half <= WayShape.deck_width() / 2.0, "the bridge's drawn model says how wide it is: %.2f to a side" % half)
	check(rect.position.x >= 0.0 and rect.end.x <= 8.01 and (rect.position.y >= half - 0.01 or rect.end.y <= -half + 0.01)
		and absf(rect.position.y) <= 8.01 and absf(rect.end.y) <= 8.01,
		"between the deck's edge and the side of the cell, in the east half: %s" % rect)
	if down.has("ground_way"):
		var profile: PackedVector3Array = (down["ground_way"] as Dictionary).get("profile", PackedVector3Array())
		var finite: bool = profile.size() >= 2
		for point: Vector3 in profile:
			finite = finite and point.is_finite()
		check(finite and profile[0].y > profile[profile.size() - 1].y,
			"Its stairs are laid on the ground and run down from the deck towards the river: %s" % [profile])
	else:
		var mesher := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
		var size: Vector2 = WayShape.size_of(down)
		RoomWaysBuilder.shape(mesher, "stairs", "down", size, "stone", "earth", false, down)
		var head: ArrayMesh = mesher.plain_mesh()
		var box: AABB = head.get_aabb() if head != null else AABB()
		check(head != null and box.end.z <= size.y / 2.0 + 0.05 and box.position.z < -size.y / 2.0 + 1.0
			and absf(box.position.x) <= size.x / 2.0 + 0.05,
			"Its head's posts and rails stay inside the flight's width and run down it, not out past its back: %s" % box)
	if catalogue.room_table.has("116166") and catalogue.room_table.has("12034"):
		var drop: Dictionary = RoomLayout.placed_ways(catalogue, app.overlay, "116166", []).get("down", {})
		check(not drop.is_empty() and bool(drop.get("beside_deck", false)) and not bool(drop.get("beneath", true))
			and str((drop.get("support", {}) as Dictionary).get("kind", "")) == "deck",
			"A way down from a bridge whose words name no hatch is a ladder beside the deck: %s" % [drop])
	if catalogue.room_table.has("5549") and LandRead.under_bridge(layout, "5774") == "5549":
		check(LayoutLand.bank_side(layout, "5774") == 0, "Scenery words name no bank: The Last Bridge's way stands on side %d" % LayoutLand.bank_side(layout, "5774"))

func covered_checks() -> void:
	var covered: String = "117014"
	if not app.catalogue.room_table.has(covered):
		print("under_bridge: no Covered Bridge over a Confluence on this map; its roof not checked")
		return
	var off: String = ""
	for other: String in app.catalogue.room_table.leads(covered, "north") + app.catalogue.room_table.leads(covered, "south"):
		off = other
	app.navigator.confirm_room(covered, true)
	await settle_scene()
	var view: MapRoomView = app.window.views.get(covered, null)
	var roof: Node3D = view.find_child(ObjectBridges.COVER_NODE, true, false) as Node3D if view != null else null
	check(roof != null, "The Covered Bridge over a Confluence has a roof")
	if roof == null:
		return
	check(not roof.visible, "and it is off while the character is on the deck")
	app.camera_controller.set_first_person(true)
	await settle_scene()
	check(roof.visible, "but overhead in first person")
	app.camera_controller.set_first_person(false)
	await settle_scene()
	check(not roof.visible, "and off again from above")
	if not off.is_empty():
		app.navigator.confirm_room(off, true)
		await settle_scene()
		check(is_instance_valid(roof) and roof.visible, "Off the bridge, on %s, the roof is back" % off)

func bridge_water(map: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	var sheet: float = NAN
	var course: Variant = null
	var floor_mesh: ArrayMesh = floor_mesh_of_view(view, map, overlay) if view.floor_laid else null
	if floor_mesh != null:
		sheet = -INF
		for point: Vector3 in floor_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			sheet = maxf(sheet, point.y + view.floor_transform.origin.y)
		course = view.floor_inputs.get("course")
	var result: Array = [sheet, course, view.ground_across, view.bridge]
	view.free()
	return result

func made_up_under() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "9", Vector3i(-1, 0, 0), "WATER", {"east": "10"})
	LayoutOrder.add_room(map, "10", Vector3i(0, 0, 0), "WATER", {"west": "9", "east": "12"})
	LayoutOrder.add_room(map, "11", Vector3i(1, 0, 0), "ROAD", {"north": "13", "south": "14"}, {}, "A Bridge")
	LayoutOrder.add_room(map, "12", Vector3i(2, 0, 0), "WATER", {"west": "10", "east": "19"})
	LayoutOrder.add_room(map, "19", Vector3i(3, 0, 0), "WATER", {"west": "12"})
	LayoutOrder.add_room(map, "13", Vector3i(1, 1, 0), "ROAD", {"south": "11"})
	LayoutOrder.add_room(map, "14", Vector3i(1, -1, 0), "ROAD", {"north": "11"})
	var k: int = 20
	for x: int in [-1, 0, 2, 3]:
		for y: int in [1, -1]:
			LayoutOrder.add_room(map, str(k), Vector3i(x, y, 0), "FIELD")
			k += 1
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	overlay.data["rooms"]["11"] = {"props": ["bridge"]}
	BakedFixture.room_rows(map, {"11": {"bridge": true}})
	var layout: MapLayout = map.layout
	BakedFixture.land(layout, func(_x: int, _y: int) -> float: return 0.0)
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	PathRules.find_all(layout, map, BakedFixture.baking(overlay), null)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up river's layout is baked")
	var record: PathRecord = layout.path_of("10", "east")
	check(record != null and record.kind == PathRecord.UNDER and record.pivot == "11", "A east to B is an UNDER path under the bridge: %s" % record)
	check(MapLayout.river_under(layout, "11").is_empty(), "No river room is placed under the bridge")
	var bridge_cell: Array = layout.rooms_at(MapLayout.WORLD, layout.cell_of("11"))
	layout.paths_drawn = false
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up river's layout is baked with the paths off")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up river's edges and ways are baked")
	check(MapLayout.waters_under(layout, "11").is_empty(), "Off, the bridge is registered for nobody")
	check(LandRead.facing_in(layout, "", bridge_cell) == "11", "Off, the bridge's cell is the bridge's ground")
	var a_off: Vector4 = RoomFloor.course_sides(map, "10")
	check(a_off[2] != 1.0, "Off, A's channel does not run on into the bridge's cell: %s" % a_off)
	var off: Array = bridge_water(map, overlay, "11")
	var beside: float = RoomFloor.water_beside(map, "11") - layout.ground.room_floor("11")
	var expected: float = minf(beside, -RoomFloor.BRIDGE_SHEET)
	check(off[3] and is_equal_approx(float(off[0]), expected) and (off[1] == null or off[1] == Vector4.ZERO) and (off[2] as PackedColorArray).is_empty(),
		"Off, the bridge lays a flat square sheet at %.2f with no course: %s" % [expected, off])
	layout.paths_drawn = true
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up river's layout is baked with the paths on")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up river's edges and ways are baked")
	check(MapLayout.waters_under(layout, "11") == ["10", "12"], "On, the bridge is registered over A and B: %s" % [MapLayout.waters_under(layout, "11")])
	check(LandRead.facing_in(layout, "", bridge_cell) == "10", "On, the bridge's cell is the river's ground")
	check(LandRead.facing_in(layout, "10", bridge_cell) == "12" and LandRead.facing_in(layout, "12", bridge_cell) == "10",
		"On, A meets B in the bridge's cell and B meets A")
	check(LandRead.facing_in(layout, "13", bridge_cell) == "11" and LandRead.facing_in(layout, "14", bridge_cell) == "11",
		"On, the deck's road banks still meet the deck")
	check(layout.ground.cell_room("10", 1, 0) == "10", "On, A's ground east is the river's: '%s'" % layout.ground.cell_room("10", 1, 0))
	var a_on: Vector4 = RoomFloor.course_sides(map, "10")
	var b_on: Vector4 = RoomFloor.course_sides(map, "12")
	check(a_on[2] == 1.0 and b_on[0] == 1.0, "On, A's and B's channels open towards the bridge's cell: %s %s" % [a_on, b_on])
	var on: Array = bridge_water(map, overlay, "11")
	var grounds: PackedColorArray = on[2]
	check(on[3] and is_equal_approx(float(on[0]), expected), "On, the bridge's water lies at the river's level, %.2f: %.2f" % [expected, float(on[0])])
	check(on[1] is Vector4 and (on[1] as Vector4)[0] == 1.0 and (on[1] as Vector4)[2] == 1.0 and (on[1] as Vector4)[1] == 0.0,
		"On, it is the river's channel from A to B: %s" % [on[1]])
	check(grounds.size() == 9 and int(grounds[4].a + 0.5) - 1 in GroundKinds.WATER_TYPES, "On, its own ground is the river's: %s" % [grounds])
	print("under_bridge: made-up A-bridge-B: off sheet %.2f, on sheet %.2f course %s" % [float(off[0]), float(on[0]), on[1]])

func put_meta(source: Mesh, name: StringName, value: Variant) -> void:
	if value != null:
		source.set_meta(name, value)
	elif source.has_meta(name):
		source.remove_meta(name)

func planned_deck(id: String) -> void:
	var plans: RoomPlans = app.window.plans
	var source: Mesh = NatureMeshes.mesh(BridgeCatalogue.model(OverlayKeys.stable_key(app.catalogue, id)))
	check(source != null, "%s: its bridge has a model" % id)
	if source == null:
		return
	plans.finish_all()
	var decks: Variant = TypedRead.meta(source, DeckJob.KEPT)
	var arrays: Variant = TypedRead.meta(source, GpuReadback.KEPT)
	put_meta(source, DeckJob.KEPT, null)
	var hurried: MapRoomView = app.window.ladder.build_planned(id, app.layout.frame_of(id))
	put_meta(source, DeckJob.KEPT, null)
	plans.finish(hurried)
	check(not source.has_meta(DeckJob.KEPT), "%s: a room finished at once carves no deck on the main thread" % id)
	check(plans.waits_for_deck(hurried) and plans.pending() > 0, "%s: its props wait for the deck job" % id)
	plans.finish_all()
	check(not plans.waits_for_deck(hurried) and source.get_meta(DeckJob.KEPT, {}).size() == 1, "%s: the deck job lands and keeps the deck" % id)
	app.window.retire(hurried)
	put_meta(source, DeckJob.KEPT, null)
	var at_once: int = plans.finished_at_once
	var view: MapRoomView = app.window.ladder.build_planned(id, app.layout.frame_of(id))
	check(plans.waits(view) and not source.has_meta(DeckJob.KEPT), "%s: the room's shell leaves its deck to the plans' worker" % id)
	plans.finish_all()
	var made: Dictionary = source.get_meta(DeckJob.KEPT, {})
	var carved: int = made.size()
	check(carved == 1, "%s: the worker carved its deck before the props: %d decks kept" % [id, carved])
	check(plans.finished_at_once == at_once, "%s: and no room was finished at once on the main thread" % id)
	put_meta(source, GpuReadback.KEPT, null)
	app.window.props_piece(view, &"room.props")
	var read: Array = source.get_meta(GpuReadback.KEPT, [])
	var reads: int = read.filter(func(surface: Variant) -> bool: return surface is Array).size()
	check(reads == 0, "%s: the props stage does not read the model to carve it: %d surfaces read" % [id, reads])
	made = source.get_meta(DeckJob.KEPT, {})
	check(made.size() == carved, "%s: nor carves a deck of its own: %d kept, %d before" % [id, made.size(), carved])
	var span := view.find_child("BridgeModel", true, false) as MeshInstance3D
	check(span != null and made.values().any(func(shapes: Array[Mesh]) -> bool: return span.mesh == shapes[0] and span.mesh != source),
		"%s: the deck put up is the kept one" % id)
	print("under_bridge: %s built through the plans: %d deck carved by the worker, %d surfaces read by the props" % [id, carved, reads])
	put_meta(source, GpuReadback.KEPT, arrays)
	put_meta(source, DeckJob.KEPT, decks)
	app.window.retire(view)

func bridge_source(id: String) -> Mesh:
	return NatureMeshes.mesh(BridgeCatalogue.model(OverlayKeys.stable_key(app.catalogue, id)))

func carves(source: Mesh, on_main: bool) -> Vector2i:
	var found := Vector2i.ZERO
	for carve: Vector2i in source.get_meta(DeckJob.CARVES, []):
		if (carve.x == 1) == on_main:
			found = Vector2i(found.x + 1, maxi(found.y, carve.y))
	return found

func main_carves(label: String, source: Mesh) -> bool:
	var main: Vector2i = carves(source, true)
	print("under_bridge: %s: %d carves on the main thread, longest %d us; %d off it" % [label, main.x, main.y, carves(source, false).x])
	check(main.x == 0 and main.y == 0, "%s: no deck is carved on the main thread: %d, longest %d us" % [label, main.x, main.y])
	return not source.has_meta(DeckJob.KEPT)

func reached_path(label: String, id: String) -> void:
	var source: Mesh = bridge_source(id)
	if source == null:
		return
	var decks: Variant = TypedRead.meta(source, DeckJob.KEPT)
	app.window.plans.finish_all()
	put_meta(source, DeckJob.KEPT, null)
	put_meta(source, DeckJob.CARVES, null)
	var view: MapRoomView = app.window.ladder.build_planned(id, app.layout.frame_of(id))
	check(view.plan_pending, "%s: the room waits for its plan" % label)
	var pool: RestingPool = app.window.resting_pool
	match label:
		"hidden_view":
			pool.rest(view)
			check(app.window.hidden_view(id) == view, "hidden_view: the kept room is the one asked for")
		"stall wake":
			pool.rest(view)
			pool.wake(id)
		_:
			app.window.plans.finish(view)
	var left: bool = main_carves(label, source)
	check(left, "%s: the deck is not kept before its job lands" % label)
	app.window.plans.finish_all()
	check(source.get_meta(DeckJob.KEPT, {}).size() == 1 and carves(source, false).x >= 1 and carves(source, true).x == 0,
		"%s: the job carves the deck off the main thread" % label)
	if label == "cached frame":
		var carved: int = carves(source, false).x
		var again: MapRoomView = app.window.ladder.build_planned(id, app.layout.frame_of(id))
		app.window.plans.finish(again)
		check(not app.window.plans.waits_for_deck(again), "%s: a deck another room kept is not sent again" % label)
		app.window.plans.finish_all()
		check(carves(source, false).x == carved and carves(source, true).x == 0, "%s: and is not carved again: %d carves, %d before" % [label, carves(source, false).x, carved])
		app.window.retire(again)
	if pool.resting.get(id) == view:
		pool.resting.erase(id)
	if app.window.views.get(id) == view:
		app.window.erase_view(id)
	app.window.retire(view)
	put_meta(source, DeckJob.KEPT, decks)

func rebuilt_deck(id: String, deck: float) -> void:
	var window: MapWindow = app.window
	var plans: RoomPlans = window.plans
	var source: Mesh = bridge_source(id)
	var old: MapRoomView = window.views.get(id)
	if source == null or old == null:
		check(false, "rebuilt: the bridge room is shown")
		return
	var middle: Vector3 = window.center(id)
	var arch: float = DrawnGround.deck_lift(old, middle)
	var decks: Variant = TypedRead.meta(source, DeckJob.KEPT)
	plans.finish_all()
	put_meta(source, DeckJob.KEPT, null)
	put_meta(source, DeckJob.CARVES, null)
	var ids: Array[String] = [id]
	window.rebuild_rooms(ids)
	var view: MapRoomView = window.views.get(id)
	var left: bool = main_carves("rebuilt room", source)
	check(view != null and view != old and left, "rebuilt: the room is new and the deck not kept yet")
	check(view != null and window.ladder.rung_of(id) == RoomRung.SHELL and plans.waits_for_deck(view), "rebuilt: the room stays at its shell while the deck job is out")
	check(view != null and view.find_child(BridgeModel.NODE, true, false) == null, "rebuilt: and has no bridge model yet")
	for step: int in range(6):
		window.ladder.step(Time.get_ticks_usec() + 20000)
	check(view != null and window.ladder.rung_of(id) == RoomRung.SHELL and view.find_child(BridgeModel.NODE, true, false) == null and not source.has_meta(DeckJob.KEPT),
		"rebuilt: the ladder's steps leave the props alone while the deck job is out")
	check(carves(source, true).x == 0, "rebuilt: and carve nothing on the main thread")
	window.ladder.settle()
	check(view != null and window.ladder.rung_of(id) == RoomRung.PROPS and view.find_child(BridgeModel.NODE, true, false) != null and plans.pending() == 0,
		"rebuilt: settled, the room has its props, the deck and no job out")
	check(carves(source, true).x == 0 and carves(source, false).x >= 1, "rebuilt: the deck was carved off the main thread only")
	var lift: float = DrawnGround.deck_lift(view, middle)
	check(absf(lift - arch) < 0.01, "rebuilt: the deck's arch is the same after: %.3f against %.3f" % [lift, arch])
	check(absf(window.shaped.surface_at(middle, deck) - (deck + lift)) < 0.05,
		"rebuilt: figures standing on the deck's middle are at the arched deck, %.2f: %.2f" % [deck + lift, window.shaped.surface_at(middle, deck)])
	var foot: Vector3 = app.actor.position
	await create_timer(0.3).timeout
	if absf(foot.x - middle.x) < Grid.SIZE * 0.5 and absf(foot.z - middle.z) < Grid.SIZE * 0.5 and foot.y > deck - 0.5:
		var level: float = deck + DrawnGround.deck_lift(view, app.actor.position)
		check(absf(app.actor.position.y - level) < 0.1, "rebuilt: the player stands at the arched deck, %.2f against %.2f" % [app.actor.position.y, level])
	else:
		print("under_bridge: the player is not on the deck; its height is not checked")
	put_meta(source, DeckJob.KEPT, decks)

func run() -> void:
	made_up_under()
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
	check(app.catalogue != null, "The map loads")
	if app.catalogue == null:
		end_test(1)
		return
	var layout: MapLayout = app.layout
	for id: String in [RIVER, BRIDGE, WEST, EAST]:
		if not app.catalogue.room_table.has(id):
			print("under_bridge: the Nen-i-Sul bridge is not on this map; not checked")
			end_test(0)
			return
	check(LandRead.under_bridge(layout, RIVER) == BRIDGE and layout.cell_of(RIVER) == layout.cell_of(BRIDGE),
		"Under the Nen-i-Sul Bridge stands in the bridge's cell, under it")
	var there: Array = layout.rooms_at(MapLayout.WORLD, layout.cell_of(BRIDGE))
	check(LandRead.facing_in(layout, "5002", there) == RIVER and LandRead.facing_in(layout, "4989", there) == RIVER and LandRead.facing_in(layout, "", there) == RIVER,
		"The water on the river's course either side, and the cell's own ground, are the river's")
	check(LandRead.facing_in(layout, WEST, there) == BRIDGE and LandRead.facing_in(layout, EAST, there) == BRIDGE, "and the road either side meets the deck")
	var deck: float = layout.ground.room_floor(BRIDGE)
	var water: float = layout.ground.room_floor(RIVER)
	print("under_bridge: the deck stands %.2f over the river" % (deck - water))
	ways_checks()

	app.navigator.confirm_room(RIVER, true)
	await settle_scene()
	var centre: Vector3 = app.window.center(BRIDGE)
	check(absf(centre.y - deck) < 0.01 and absf(app.window.center(RIVER).y - water) < 0.01, "The deck and the river are drawn at their floors")
	var view: MapRoomView = app.window.views.get(BRIDGE, null)
	check(view != null and view.bridge, "The bridge is built, as a bridge")
	var decks: Array[Node] = view.find_children("*", "Node3D", true, false) if view != null else []
	var openings: Array[Vector3] = []
	for piece: Node in decks:
		if piece is RoomObjectView and (piece as RoomObjectView).shape_kind == "bridge":
			openings.assign((piece as RoomObjectView).openings)
		elif piece.has_meta(BridgeModel.OPENINGS):
			openings.assign(piece.get_meta(BridgeModel.OPENINGS))
	check(openings.size() == 1 and absf(openings[0].y - openings[0].x) < 3.0 and maxf(absf(openings[0].x), absf(openings[0].y)) > 6.0,
		"The deck's parapet is left open by the landing of the flight beside it, near the deck's end: %s" % [openings])
	var model: Node3D = view.find_child(BridgeModel.NODE, true, false) as Node3D if view != null else null
	var model_drawn: MeshInstance3D = model.get_node_or_null("BridgeModel") as MeshInstance3D if model != null else null
	if model_drawn == null or model_drawn.mesh == null:
		check(false, "and its model deck is built with the opening")
	else:
		var deck_width: float = TypedRead.num_of(model.get_meta(ObjectBridges.WIDTH_META))
		var limit: float = deck_width * 0.5 - 0.05
		if not openings.is_empty():
			var opening: Vector3 = openings[0]
			var stairs: Dictionary = RoomLayout.placed_ways(app.catalogue, app.overlay, BRIDGE, []).get("down", {})
			var turn := Basis(Vector3.UP, WayShape.exit_turn("down", stairs))
			var head := WayShape.point(stairs) + turn * Vector3.BACK * (WayShape.size_of(stairs).y * 0.5 - 0.35)
			var local := model.to_local(view.to_global(head))
			check(local.x > opening.x and local.x < opening.y and local.z * opening.z > 0.0,
				"The opening lines up with the head of the stairs: %s in %s" % [local, opening])
			var opposite: Vector3 = Vector3(opening.x, opening.y, -signf(opening.z))
			var blocked: int = 0
			var overlap: float = 0.0
			var opposite_area: float = 0.0
			for surface: int in range(model_drawn.mesh.get_surface_count()):
				var arrays: Array = GpuReadback.arrays(model_drawn.mesh, surface)
				if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
					continue
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
				var count: int = indices.size() if not indices.is_empty() else vertices.size()
				for i: int in range(0, count - 2, 3):
					var ia: int = indices[i] if not indices.is_empty() else i
					var ib: int = indices[i + 1] if not indices.is_empty() else i + 1
					var ic: int = indices[i + 2] if not indices.is_empty() else i + 2
					var triangle: Array[Vector3] = [model_drawn.transform * vertices[ia],
						model_drawn.transform * vertices[ib], model_drawn.transform * vertices[ic]]
					var covered: float = polygon_area(clip_volume(triangle, opening, limit, 0.0001))
					if covered > 0.00001:
						blocked += 1
						overlap += covered
					opposite_area += polygon_area(clip_halfspace(clip_volume(triangle, opposite, limit, 0.0001), Vector3.UP, 0.15))
			check(blocked == 0, "and its model has no geometry through the landing: %d triangles, %.3f area" % [blocked, overlap])
			check(opposite_area > 0.01, "and its opposite parapet is kept: %.3f area" % opposite_area)
			var retained: TriangleMesh = GpuReadback.triangles(model_drawn.mesh)
			var to_model: Transform3D = model_drawn.transform.affine_inverse()
			var inner: float = limit - 0.12
			var probes: int = 0
			var lost: int = 0
			for along: int in range(5):
				var x: float = lerpf(opening.x, opening.y, (float(along) + 1.0) / 6.0)
				for z: float in [-inner, 0.0, inner]:
					var hit: Dictionary = retained.intersect_segment(to_model * Vector3(x, 12.0, z), to_model * Vector3(x, -12.0, z))
					probes += 1
					if hit.is_empty() or (model_drawn.transform * (hit["position"] as Vector3)).y < -0.6:
						lost += 1
			check(probes > 0 and lost == 0, "and its walkable deck remains under the landing: %d of %d probes missed" % [lost, probes])
	check(view != null and bool(view.get_meta("deck_faded", false)), "Under it, its deck is seen through")
	var faded: int = 0
	var shadows: int = 0
	var opaque: int = 0
	for piece: MeshInstance3D in deck_pieces():
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and piece.visible:
			shadows += 1
		if not piece.has_meta(PieceSurfaces.DECK):
			continue
		faded += 1
		if absf(opacity_of(piece) - WallFade.DECK_OPACITY) > 0.001:
			opaque += 1
	check(faded > 0, "Its pieces are faded: %d" % faded)
	check(opaque == 0, "all at the deck's opacity, %.2f: %d are not" % [WallFade.DECK_OPACITY, opaque])
	check(shadows == 0, "and nothing of it casts a shadow on the water or the swimmer: %d pieces do" % shadows)
	var abutments := view.get_node_or_null("Ground/" + BridgeAbutment.NODE_NAME) if view != null else null
	print("under_bridge: abutments %s" % ("built" if abutments != null else "not built"))
	check(app.walker.room_water(RIVER) == "float" and app.actor.water == "float", "A swimmer under the deck floats: '%s'" % app.actor.water)
	check(app.walker.room_water("4989") == "swim", "and swims in the open river beside it")
	await create_timer(EntityView.FLOAT_SECONDS + 0.3).timeout
	var held: float = float(EntityView.SWIM_DEPTH["float_idle"]) * app.actor._height
	if app.actor.swims():
		check(absf(app.actor.float_offset - held) < 0.02,
			"treads water at the float's depth, %+.2f: %+.2f" % [held, app.actor.float_offset])
	else:
		print("under_bridge: the figure has no swimming clips here; its depth is not checked")
	check(float(EntityView.SWIM_DEPTH["float_idle"]) <= float(EntityView.SWIM_DEPTH["swim_idle"]) + 0.001
		and float(EntityView.SWIM_DEPTH["float"]) >= float(EntityView.SWIM_DEPTH["swim"]) - 0.001
		and float(EntityView.SWIM_DEPTH["float"]) <= 0.001,
		"A floater is lifted no higher and sunk no deeper than a swimmer, idle and moving")
	var middle := Vector3(centre.x, deck, centre.z)
	var middle_deck: float = deck + (DrawnGround.deck_lift(view, middle) if view != null else 0.0)
	check(absf(app.window.shaped.surface_at(middle, deck) - middle_deck) < 0.05, "From the deck the ground there is the deck")
	middle.y = water
	check(absf(app.window.shaped.surface_at(middle, water) - water) < 0.3, "and from the water, the river's floor")

	app.navigator.confirm_room(BRIDGE)
	await walk_low()
	await create_timer(0.3).timeout
	check(absf(app.actor.position.y - deck) < 0.1,
		"Come up from the river the player stands on the deck: %.2f against the deck's %.2f" % [app.actor.position.y, deck])
	check(absf(app.walker.stair_point(BRIDGE, "down").y - deck) < 0.1, "The way down leaves the deck at the deck's height")
	check(app.actor.water == "", "and is out of the water")
	await settle_scene()
	var restored: bool = view != null and is_instance_valid(view) and not bool(view.get_meta("deck_faded", false))
	var kept: int = 0
	var casting: int = 0
	for piece: MeshInstance3D in deck_pieces():
		if piece.has_meta(PieceSurfaces.DECK) or piece.has_meta(PieceSurfaces.HELD):
			kept += 1
		if piece.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			casting += 1
	check(restored and kept == 0, "On the deck it is solid again: %d pieces still faded" % kept)
	check(casting > 0, "and casts its shadows again")

	for side: String in [WEST, EAST]:
		app.navigator.confirm_room(side)
		await walk_low()
		await create_timer(0.2).timeout
		app.navigator.confirm_room(BRIDGE)
		var lowest: float = await walk_low()
		check(lowest >= minf(deck, layout.ground.room_floor(side)) - 0.1,
			"Walked onto the bridge from %s, the figure stays on the deck in its cell: lowest %.2f, deck %.2f" % [side, lowest, deck])
		var stopped: float = deck + (DrawnGround.deck_lift(view, app.actor.position) if view != null else 0.0)
		check(absf(app.actor.position.y - stopped) < 0.1, "and stops on it: %.2f" % app.actor.position.y)

	app.navigator.confirm_room(RIVER)
	await walk_low()
	await create_timer(0.5).timeout
	var river_view: Node = app.window.views.get(RIVER)
	var foot: Vector3 = river_view.to_local(app.actor.position) if river_view != null else Vector3.ZERO
	var stood: float = maxf(DrawnGround.in_room(river_view, foot), DrawnGround.swum_level(river_view, foot)) if river_view != null else NAN
	var stood_y: float = river_view.to_global(Vector3(foot.x, stood, foot.z)).y if river_view != null else NAN
	var off: Vector3 = app.actor.position - app.window.center(RIVER)
	check(absf(off.x) <= Grid.SIZE * 0.5 and absf(off.z) <= Grid.SIZE * 0.5, "Down again the player is under the bridge, in its cell: %s" % off)
	check(app.actor.position.y >= water - 0.1 and absf(app.actor.position.y - stood_y) < 0.1,
		"and stands on the river's water or its bank there: %.2f against %.2f (the water %.2f)" % [app.actor.position.y, stood_y, water])
	print("under_bridge: down again the actor is '%s'" % app.actor.water)
	check(view != null and is_instance_valid(view) and bool(view.get_meta("deck_faded", false)), "and the deck is seen through again")
	await covered_checks()
	for id: String in [FISSURE, BRIDGE]:
		planned_deck(id)
	for label: String in ["hidden_view", "cached frame", "stall wake"]:
		reached_path(label, FISSURE)
	app.navigator.confirm_room(BRIDGE)
	if not await await_until(func() -> bool: return app.window.ladder.rung_of(BRIDGE) == RoomRung.PROPS, 60.0, "the bridge room's furniture"):
		return
	await walk_low()
	await settle_scene()
	await rebuilt_deck(BRIDGE, deck)
	print("PASS: under the Nen-i-Sul bridge: the deck seen through without shadows, the swimmer floating, the way up onto the deck and the road across it" if not failed else "FAIL: under the bridge")
	end_test(1 if failed else 0)
