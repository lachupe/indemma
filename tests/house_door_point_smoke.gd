# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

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
	check(past < 0.0, "%s:%s: others come and go before the house's front, not %.2f past it" % [id, direction, past])
	var door: Vector3 = app.window.in_room(id, app.walker.walk_out_local(id, side, null))
	var arrival: Vector3 = app.walker.spot_in_room(id, direction)
	check(door.is_equal_approx(arrival), "%s:%s: others' door %s is where the player arrives %s" % [id, direction, door, arrival])

func every_face() -> void:
	var faces: int = 0
	var behind: PackedStringArray = []
	for id: String in app.catalogue.layout.frames.fronts_from:
		for side: int in range(4):
			if SpaceRead.inner_footprint(app.catalogue.layout, id, side).is_empty():
				continue
			faces += 1
			if past_front(id, side) >= 0.0:
				behind.append("%s:%s" % [id, Grid.SIDES[side]])
	print("Faces with a house before the window: %d" % faces)
	check(faces > 0, "The map has faces with a house before the window")
	check(behind.is_empty(), "%d of %d faces walk others out past the house's front: %s" % [behind.size(), faces, " ".join(behind)])
