# tier: map
extends "res://tests/test_support.gd"

const KNOWN: String = "17700"
const ON_A_SLOPE: String = "760"
const FOOTING: String = "HouseFooting"
const EDGE_STEPS: int = 32
const SAMPLED: int = 5
const TRIED: int = 12
const GRID: int = 9
const ABOVE_A_FLOOR: float = 1.0

func _initialize() -> void:
	run.call_deferred()

func floor_of(view: MapRoomView) -> MeshInstance3D:
	return null if view == null or view.ground == null else view.ground.get_node_or_null(HouseInside.FLOOR) as MeshInstance3D

func shaded(view: MapRoomView) -> bool:
	var sheet := view.get_node_or_null(MapRoomView.SHADE) as MeshInstance3D
	return sheet != null and sheet.is_visible_in_tree()

func model_over(window: MapWindow, house: String) -> MapRoof:
	for roof: MapRoof in window.roofing.roofs.values():
		if house in roof.rooms and roof.has_meta("turf_model"):
			return roof
	return null

func open_gap(view: MapRoomView, laid: MeshInstance3D, cut: Rect2) -> float:
	var footing := laid.get_node_or_null(FOOTING) as MeshInstance3D
	var corners: PackedVector3Array = PackedVector3Array() if footing == null else footing.global_transform * footing.mesh.get_faces()
	var land: Callable = Placement.view_ground(view)
	var to_view: Transform3D = view.global_transform.affine_inverse()
	var around: Array[Vector2] = [cut.position, Vector2(cut.end.x, cut.position.y), cut.end, Vector2(cut.position.x, cut.end.y)]
	var worst: float = 0.0
	for side: int in range(4):
		for step: int in range(EDGE_STEPS):
			var at: Vector2 = around[side].lerp(around[(side + 1) % 4], float(step) / EDGE_STEPS)
			var local: Vector3 = to_view * Vector3(at.x, laid.global_position.y, at.y)
			var height: float = land.call(local)
			var ground: float = (view.global_transform * Vector3(local.x, height, local.z)).y
			var closed: float = laid.global_position.y
			for corner: Vector3 in corners:
				if Vector2(corner.x, corner.z).distance_to(at) < 0.02:
					closed = maxf(closed, corner.y)
			worst = maxf(worst, ground - closed)
	return worst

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
		check(not shaded(view), "%s: its yard keeps the sun while the body is outside" % house)
		WindowRoofs.follow_way_lids(window.views, roof, true, window.catalogue)
		var laid := floor_of(view)
		check(laid != null and laid.is_visible_in_tree(), "%s has a floor of its own while the body is inside" % house)
		check(shaded(view) == view.has_node(MapRoomView.SHADE), "%s: its floor is out of the sun while the body is inside" % house)
		if house == KNOWN:
			check(view.has_node(MapRoomView.SHADE), "%s has a whole roof, so it has a shade to hide" % house)
		if laid != null:
			var middle: Vector3 = laid.global_transform.origin
			var cuts: Array[Rect2] = HouseInside.openings(window.views).filter(func(rect: Rect2) -> bool:
				return rect.has_point(Vector2(middle.x, middle.z)))
			if house == KNOWN:
				check(cuts.size() == 1, "%s on level land: the land is cut inside its walls" % house)
			if house == ON_A_SLOPE:
				check(cuts.is_empty(), "%s on a slope: the land that stands high in it is not cut, or the sky shows under its walls" % house)
			for cut: Rect2 in cuts:
				var gap: float = open_gap(view, laid, cut)
				check(gap < 0.03, "%s: its footing reaches the cut land all round, %.2f open" % [house, gap])
	window.queue_free()
	await process_frame
	return modelled

func own_floor(roof: MapRoof, room_floor: float) -> float:
	var box: AABB = roof.turf_extent
	var from := Vector2(box.position.x + box.size.x * 0.25, box.position.z + box.size.z * 0.25)
	var step := Vector2(box.size.x, box.size.z) * 0.5 / float(GRID - 1)
	var tops: Dictionary[int, float] = {}
	for piece: MeshInstance3D in roof.pieces:
		if not piece.has_meta(MapRoof.MODEL_FOOT):
			continue
		var faces: PackedVector3Array = piece.transform * piece.mesh.get_faces()
		for first: int in range(0, faces.size(), 3):
			var a: Vector3 = faces[first]
			var b: Vector3 = faces[first + 1]
			var c: Vector3 = faces[first + 2]
			var low := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
			var high := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
			var first_at := Vector2i(((low - from) / step).ceil()).maxi(0)
			var last_at := Vector2i(((high - from) / step).floor()).mini(GRID - 1)
			for x: int in range(first_at.x, last_at.x + 1):
				for z: int in range(first_at.y, last_at.y + 1):
					var from_above := Vector3(from.x + x * step.x, room_floor + ABOVE_A_FLOOR, from.y + z * step.y)
					var hit: Variant = Geometry3D.ray_intersects_triangle(from_above, Vector3.DOWN, a, b, c)
					if hit != null:
						var at: Vector3 = hit
						tops[x * GRID + z] = maxf(tops.get(x * GRID + z, -INF), at.y)
	if tops.size() * 2 < GRID * GRID:
		return room_floor
	var heights: Array[float] = tops.values()
	heights.sort()
	return heights[heights.size() >> 1]

func no_model_floor_over_the_figure(world: MapCatalogue, visuals: MapOverlay) -> void:
	var buildings := BuildingIndex.new()
	buildings.configure(world)
	var keys: Dictionary[String, bool] = {}
	for id: Variant in world.room_table.ids():
		var key: String = buildings.key_of(str(id))
		if not key.is_empty():
			keys[key] = true
	var spared: float = SightCone.MIDDLE - SightCone.KNEE * SightCone.RADIUS
	var opening: int = 0
	for key: String in keys:
		var record: Dictionary = buildings.building(key)
		var levels: Dictionary[int, bool] = {}
		for cell: Vector3i in record.get("cells", []):
			levels[cell.z] = true
		for level: int in levels:
			var cluster: Dictionary = BuildingIndex.on_level(record, level, level, world.layout, null)
			if cluster.is_empty() or MapRoof.named_model_of(cluster).is_empty():
				continue
			var anchor: String = str(cluster["anchor"])
			if not TypedRead.flag(cluster.get("roof", {}), "keeps_inside") or world.layout.frame_of(anchor) != MapLayout.WORLD:
				continue
			var roof := MapRoof.new()
			roof.map_catalogue = world
			roof.map_overlay = visuals
			root.add_child(roof)
			roof.build(cluster, {"tint": Color.WHITE, "saturation": 1.0, "roof": Color.GRAY, "gable": Color.GRAY})
			var cells: Array = cluster["cells"]
			var at_anchor: Vector3i = cells[maxi((cluster["rooms"] as Array).find(anchor), 0)]
			var room_floor: float = MapRoof.offset(roof.covered_cells[0] - at_anchor).y
			var over: float = own_floor(roof, room_floor) - room_floor
			check(over > -SurfaceRank.STEP and over < spared, "%s %s: its floor stands %.2f over the room floor the figure is on, the sight cone spares below %.2f" % [anchor, MapRoof.named_model_of(cluster).get_file(), over, spared])
			opening += 1
			roof.free()
	check(opening > 0, "houses drawn by a model that opens were measured")
	print("Measured the floor of %d opening model houses" % opening)

func run() -> void:
	check(HouseInside.floor_name("", "INDOORS").is_empty() and HouseInside.floor_name("planks", "FOREST") == "planks" \
		and HouseInside.floor_name("", "FOREST") == "earth", "a floor the words state wins, a hollow in a tree or a bank has earth, a house its paving")
	var map_path: String = real_map_path()
	if map_path.is_empty():
		skip("no map")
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
	for known: String in [ON_A_SLOPE, KNOWN]:
		check(known in houses, "%s is a house over a room of the land" % known)
		houses.erase(known)
		houses.push_front(known)
	var seen: int = 0
	var walked: Array[String] = []
	for house: String in houses.slice(0, TRIED):
		if seen < SAMPLED and await walk_in(world, laid.overlay, house):
			seen += 1
			walked.append(house)
	check(KNOWN in walked and ON_A_SLOPE in walked, "a house on level land and one on a slope were walked into")
	print("Walked into %s" % ", ".join(walked))
	no_model_floor_over_the_figure(world, laid.overlay)
	end_test(0)
