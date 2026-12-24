# tier: map
extends "res://tests/test_support.gd"

const KNOWN: String = "17700"
const SAMPLED: int = 3
const TRIED: int = 12

func _initialize() -> void:
	run.call_deferred()

func floor_of(view: MapRoomView) -> MeshInstance3D:
	return null if view == null or view.ground == null else view.ground.get_node_or_null(HouseInside.FLOOR) as MeshInstance3D

func model_over(window: MapWindow, house: String) -> MapRoof:
	for roof: MapRoof in window.roofing.roofs.values():
		if house in roof.rooms and roof.has_meta("turf_model"):
			return roof
	return null

func walk_in(world: MapCatalogue, visuals: MapOverlay, house: String) -> bool:
	var window := MapWindow.new()
	window.radius = 1
	root.add_child(window)
	window.configure(world, visuals, house)
	window.build_all_pending()
	window.update_boundaries()
	window.settle_now()
	var roof := model_over(window, house)
	var modelled: bool = roof != null
	if modelled:
		var view: MapRoomView = window.views[house]
		WindowRoofs.follow_way_lids(window.views, roof, false, window.catalogue)
		check(floor_of(view) == null, "%s keeps the land under its model seen from outside" % house)
		WindowRoofs.follow_way_lids(window.views, roof, true, window.catalogue)
		var laid := floor_of(view)
		check(laid != null and laid.is_visible_in_tree(), "%s has a floor of its own while the body is inside" % house)
		if laid != null:
			var middle: Vector3 = laid.global_transform.origin
			check(HouseInside.openings(window.views).any(func(rect: Rect2) -> bool: return rect.has_point(Vector2(middle.x, middle.z))),
				"%s: the land is cut inside its walls" % house)
	window.queue_free()
	await process_frame
	return modelled

func run() -> void:
	check(HouseInside.floor_name("", "INDOORS").is_empty() and HouseInside.floor_name("planks", "FOREST") == "planks" \
		and HouseInside.floor_name("", "FOREST") == "earth", "a floor the words state wins, a hollow in a tree or a bank has earth, a house its paving")
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var opts := BakedMapLoad.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	var loader := Thread.new()
	loader.start(func() -> BakedMapLoad.Loaded: return BakedMapLoad.open_map(map_path, opts))
	var laid: BakedMapLoad.Loaded = loader.wait_to_finish()
	check(laid.error.is_empty(), "the baked map is opened as the game opens it %s" % laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	var world: MapCatalogue = laid.catalogue
	var layout: MapLayout = world.layout
	var houses: Array = world.house_floors.keys().filter(func(id: String) -> bool:
		return layout.house_floor(id) and layout.ground.surfaced(id) and BakedRooms.look_sky(world, id) != BakedRooms.OPEN)
	houses.sort()
	check(KNOWN in houses, "%s is a house over a room of the land" % KNOWN)
	houses.erase(KNOWN)
	houses.push_front(KNOWN)
	var seen: int = 0
	for house: String in houses.slice(0, TRIED):
		if seen < SAMPLED and await walk_in(world, laid.overlay, house):
			seen += 1
	check(seen > 0, "a house under a model was walked into")
	print("Walked into %d houses" % seen)
	end_test(0)
