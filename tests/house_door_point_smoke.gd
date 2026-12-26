# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const OFF: float = 0.5

var failed: bool = false
var app: MapExplorer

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
	stands_before("2224", "south")
	stands_before("104542", "west")
	every_face()
	hidden_until_found("12861", "south")
	own_arrival_stands_clear()
	print("House door point smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func past_front(id: String, side: int) -> float:
	var inner: Dictionary = SpaceRead.inner_footprint(app.catalogue.layout, id, side)
	var towards := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
	var at: Vector2 = inner["at"]
	var size: Vector2 = inner["size"]
	var near: float = at.dot(towards) - (size.x if towards.x != 0.0 else size.y) * 0.5
	var door: Vector3 = app.walker.walk_out_local(id, side, null)
	return Vector2(door.x, -door.z).dot(towards) - near

func stands_before(id: String, direction: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	check(not SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty(), "%s:%s has a house before it" % [id, direction])
	if SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty():
		return
	var past: float = past_front(id, side)
	check(past <= OFF, "%s:%s: others are never behind the house's front, not %.2f past it" % [id, direction, past])
	var view: MapRoomView = app.window.view_of(id)
	var door: Vector3 = app.walker.walk_out_local(id, side, view)
	var arrival: Vector3 = app.window.placement(id).affine_inverse() * app.walker.spot_in_room(id, direction)
	var normal: Vector3 = RectIndex.side_normal(side)
	var aside: Vector3 = arrival - door
	aside.y = 0.0
	var step: float = -aside.dot(normal)
	aside += normal * step
	check(aside.length() <= OFF, "%s:%s: others and the player use one door, %.2f apart sideways" % [id, direction, aside.length()])
	check(absf(step - Walker.PLAYER_INSET * 0.6) <= OFF, "%s:%s: the player arrives his step before the others' door, not %.2f" % [id, direction, step])

func every_face() -> void:
	var faces: int = 0
	var off_middle: int = 0
	var behind: PackedStringArray = []
	var moved: PackedStringArray = []
	for id: String in app.catalogue.layout.frames.fronts_from:
		for side: int in range(4):
			if SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty():
				continue
			faces += 1
			if past_front(id, side) > OFF:
				behind.append("%s:%s" % [id, Grid.SIDES[side]])
			if app.walker.drawn_opening(id, side) != Vector3.INF:
				continue
			var normal: Vector3 = RectIndex.side_normal(side)
			var opened: Vector3 = SidePieces.opened_door(app.catalogue, id, side)
			var aside: Vector3 = opened - app.walker.walk_out_local(id, side, null)
			aside -= normal * aside.dot(normal)
			aside.y = 0.0
			if (opened - normal * opened.dot(normal)).length() > OFF:
				off_middle += 1
			if aside.length() > OFF:
				moved.append("%s:%s" % [id, Grid.SIDES[side]])
	print("Faces with a house before the window: %d, door off the middle: %d" % [faces, off_middle])
	check(faces > 0, "The map has faces with a house before the window")
	check(behind.is_empty(), "%d of %d faces walk others out past the house's front: %s" % [behind.size(), faces, " ".join(behind)])
	check(moved.is_empty(), "%d of %d faces lose their door's place at the side: %s" % [moved.size(), faces, " ".join(moved)])

func hidden_until_found(id: String, direction: String) -> void:
	var side: int = Grid.SIDES.find(direction)
	check(not SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty(), "%s:%s has a house before it" % [id, direction])
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	policy.configure(app.catalogue, {}, true)
	policy.visit(id)
	check(WayRecords.side_concealed(app.catalogue, id, direction), "%s:%s is a hidden way nobody has found" % [id, direction])
	var normal: Vector3 = RectIndex.side_normal(side)
	var unworked: Vector3 = RectIndex.door_local(app.catalogue.layout, id, side)
	unworked = unworked - normal * unworked.dot(normal) + normal * RoomOccupants.ENTRY_RADIUS
	for view: MapRoomView in [null, app.window.view_of(id)]:
		var told: Vector3 = app.walker.walk_out_local(id, side, view) - unworked
		told.y = 0.0
		check(told.length() <= OFF, "%s:%s: unfound, the walk out stops where a side without a way stops it, not %.2f along and %.2f across" % [id, direction, told.dot(normal), (told - normal * told.dot(normal)).length()])
	policy.learn(id, direction)
	check(past_front(id, side) <= OFF and past_front(id, side) >= -OFF, "%s:%s: found, the walk out stands at the house's front again, not %.2f past it" % [id, direction, past_front(id, side)])
	policy.configure(app.catalogue, {}, false)

func own_arrival_stands_clear() -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(app.catalogue)
	var hidden: int = 0
	var inside: PackedStringArray = []
	for id: String in app.catalogue.layout.frames.fronts_from:
		for side: int in range(4):
			var inner: Dictionary = SpaceRead.inner_footprint(app.catalogue.layout, id, side)
			if inner.is_empty():
				continue
			policy.configure(app.catalogue, {}, true)
			policy.visit(id)
			if not WayRecords.side_concealed(app.catalogue, id, Grid.SIDES[side]):
				continue
			hidden += 1
			var towards := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
			var at: Vector2 = inner["at"]
			var size: Vector2 = inner["size"]
			var near: float = at.dot(towards) - (size.x if towards.x != 0.0 else size.y) * 0.5
			var spot: Vector3 = app.window.placement(id).affine_inverse() * app.walker.spot_in_room(id, Grid.SIDES[side])
			var past: float = Vector2(spot.x, -spot.z).dot(towards) - near
			if past > 0.0:
				inside.append("%s:%s %.2f" % [id, Grid.SIDES[side], past])
	policy.configure(app.catalogue, {}, false)
	print("Unfound hidden ways into a house: %d" % hidden)
	check(hidden > 0, "The map has unfound hidden ways with a house before the window")
	check(inside.is_empty(), "%d of %d unfound hidden ways put the player's own arrival inside the house: %s" % [inside.size(), hidden, ", ".join(inside)])
