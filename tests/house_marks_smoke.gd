# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const NAMED: Array[String] = ["2224:south", "104542:west"]
const UNFOUND: String = "12861:south"
const SLACK: float = 0.01
const FREE: float = 6.5
const FAR_TRIES: int = 8
const HOUSE_FRONTS: Array[String] = ["house", "hut", "tower", "dark_tower", "chapel"]

var app: MapExplorer
var faces: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var layout: MapLayout = app.catalogue.layout
	for id: String in layout.frames.fronts_from:
		for side: int in range(4):
			if app.catalogue.room_table.has(id) and not SpaceRead.house_front(layout, id, side).is_empty():
				faces.append("%s:%s" % [id, Grid.SIDES[side]])
	check(not faces.is_empty(), "The map has ways into a house standing before them")
	no_ride_signs_away_from_houses()
	var chosen: Array[String] = NAMED.duplicate()
	choose(chosen, "a sign", func(id: String, direction: String) -> bool: return RoomExits.has_signs(app.catalogue, id, direction))
	choose(chosen, "a death post", func(id: String, direction: String) -> bool: return ExitSigns.warning(app.catalogue, id, direction) == "DEATH")
	choose(chosen, "a climb or a fall", func(id: String, direction: String) -> bool:
		var manner: String = BakedRooms.exit_word(app.catalogue, id, direction, "manner")
		return "climb" in manner or "fall" in manner)
	for face: String in chosen:
		await marks_before_the_house(face)
	await far_ways_before_the_house()
	await unfound_stays(UNFOUND)
	end_test(0)

func drawn_house(id: String, direction: String, taken: String) -> bool:
	var front: Dictionary = BuildingFront.of(app.catalogue, {"room": id, "dir": direction})
	return HouseDoor.house_on(app.catalogue.layout, taken) or TypedRead.text(front, "piece") in HOUSE_FRONTS

func no_ride_signs_away_from_houses() -> void:
	var before_houses: Array[String] = []
	var elsewhere: int = 0
	var told: int = 0
	for id: String in app.catalogue.room_table.ids():
		for direction: String in app.catalogue.room_table.exits(id):
			var taken: String = KnownExits.target(app.catalogue, id, direction)
			if taken.is_empty() or not BakedRooms.exit_flag(app.catalogue, id, direction, "into_noride"):
				continue
			var house: bool = drawn_house(id, direction, taken)
			told += int(house and "noride" in ExitSigns.flag_words(app.catalogue, id, direction))
			if not RoomExits.SIGN_NO_RIDE in RoomExits.sign_kinds(app.catalogue, id, direction):
				continue
			if house:
				before_houses.append("%s:%s" % [id, direction])
			else:
				elsewhere += 1
	check(before_houses.is_empty(), "No no-ride sign stands at a way into a drawn house: %d do: %s" % [before_houses.size(), before_houses.slice(0, 12)])
	check(elsewhere > 0, "No-ride signs still stand at ways elsewhere")
	check(told > 0, "The exit list still says no riding into a house")

func choose(chosen: Array[String], what: String, has: Callable) -> void:
	for face: String in faces:
		if not face in chosen and has.call(face.get_slice(":", 0), face.get_slice(":", 1)):
			chosen.append(face)
			return
	print("House marks smoke: no way into a house has %s" % what)

func go(id: String) -> MapRoomView:
	if not app.navigator.request_room(id, true):
		return null
	await HeadlessWorld.view_drawn(self, app, id, 60.0)
	await await_frames_until(func() -> bool: return app.window.view_of(id) != null)
	return app.window.view_of(id)

func out_of(at: Vector3, side: int) -> float:
	return Vector2(at.x, -at.z).dot(Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y))

func house_at(id: String, side: int) -> float:
	var house: Dictionary = SpaceRead.house_front(app.catalogue.layout, id, side)
	var at: Vector2 = house["at"]
	var size: Vector2 = house["size"]
	var towards := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	return at.dot(towards) - (size.x if towards.x != 0.0 else size.y) * 0.5

func farthest(box: AABB, side: int) -> float:
	var most: float = -INF
	for corner: int in range(8):
		most = maxf(most, out_of(box.get_endpoint(corner), side))
	return most

func marks_before_the_house(face: String) -> void:
	var id: String = face.get_slice(":", 0)
	var direction: String = face.get_slice(":", 1)
	var side: int = Grid.SIDES.find(direction)
	var view: MapRoomView = await go(id)
	check(view != null, "%s is drawn" % face)
	if view == null:
		return
	var near: float = house_at(id, side)
	var points: Dictionary = view.get_meta(RoomExits.EXIT_POINTS, {})
	check(points.has(direction), "%s has its exit's place" % face)
	if not points.has(direction):
		return
	var point: Vector3 = points[direction]
	check(out_of(point, side) <= near + SLACK, "%s: the exit's place and labels stand %.2f past the house's front" % [face, out_of(point, side) - near])
	for kind: String in ["ExitWarning_", "ExitManner_", "ExitSign_"]:
		var marks: Node = view.get_node_or_null(kind + direction + "/Marks")
		if marks == null:
			continue
		for piece: Node3D in marks.get_children():
			var reach: float = out_of(piece.position, side)
			var mesh: MeshInstance3D = piece as MeshInstance3D
			if mesh != null and mesh.mesh != null:
				reach = farthest(mesh.transform * mesh.mesh.get_aabb(), side)
			check(reach <= near + SLACK, "%s: %s stands %.2f past the house's front" % [face, piece.name, reach - near])

func far_ways() -> FarWays:
	for feature: Node in app.features:
		if feature is FarWays:
			return feature
	return null

func far_ways_before_the_house() -> void:
	var layout: MapLayout = app.catalogue.layout
	var tried: int = 0
	var found: int = 0
	for face: String in faces:
		var id: String = face.get_slice(":", 0)
		var direction: String = face.get_slice(":", 1)
		var leads_far: Callable = func(way: Dictionary) -> bool: return way["direction"] == direction
		if not FarWays.ways_of(app.catalogue, id).any(leads_far):
			continue
		if tried >= FAR_TRIES or found >= 2:
			break
		tried += 1
		if await go(id) == null:
			continue
		await process_frame
		await process_frame
		var side: int = Grid.SIDES.find(direction)
		for way: Dictionary in far_ways().ways:
			if way["room"] != id or way["direction"] != direction:
				continue
			found += 1
			var node: Node3D = way["node"]
			var extent: AABB = node.get_meta("extent")
			var past: float = farthest(extent, side) - house_at(id, side)
			check(past <= SLACK, "%s: the far way stands %.2f past the house's front" % [face, past])
	print("House marks smoke: far ways into a house looked at: %d, in %d rooms tried" % [found, tried])

func unfound_stays(face: String) -> void:
	var id: String = face.get_slice(":", 0)
	var direction: String = face.get_slice(":", 1)
	var side: int = Grid.SIDES.find(direction)
	check(not SpaceRead.house_front(app.catalogue.layout, id, side).is_empty(), "%s has a house before it" % face)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, true)
	policy.visit(id)
	check(WayRecords.side_concealed(app.catalogue, id, direction), "%s is a hidden way nobody has found" % face)
	await go(id)
	var rebuilt: Array[String] = [id]
	app.window.rebuild_rooms(rebuilt)
	var view: MapRoomView = await go(id)
	var points: Dictionary = view.get_meta(RoomExits.EXIT_POINTS, {}) if view != null else {}
	check(points.has(direction), "%s has its side's place" % face)
	if points.has(direction):
		var point: Vector3 = points[direction]
		check(absf(out_of(point, side) - FREE) <= SLACK, "%s: unfound, the side's place says nothing of the house: %.2f from the middle" % [face, out_of(point, side)])
	policy.configure(app.catalogue, {}, false)
