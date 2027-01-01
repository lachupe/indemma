# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SmallWorld = preload("res://tests/small_world.gd")
const SeedMaps = preload("res://tests/seed_maps.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

class Body extends EntityView:
	var walked: PackedVector3Array
	var took: float = 0.0

	func move_path(points: PackedVector3Array, duration: float) -> void:
		walked = points
		took = duration
		target_position = points[-1]

var failed: bool = false

func run() -> void:
	check_bends()
	check_rooms()
	await check_walker()
	end_test(1 if failed else 0)

func everywhere(_at: Vector2) -> bool:
	return true

func length_of(from: Vector2, turns: PackedVector2Array, to: Vector2) -> float:
	var line := PackedVector2Array([from])
	line.append_array(turns)
	line.append(to)
	var length: float = 0.0
	for k: int in range(line.size() - 1):
		length += line[k].distance_to(line[k + 1])
	return length

func clear_line(from: Vector2, turns: PackedVector2Array, to: Vector2, boxes: Array[Rect2]) -> bool:
	var line := PackedVector2Array([from])
	line.append_array(turns)
	line.append(to)
	for k: int in range(line.size() - 1):
		if WalkRound.blocked(line[k], line[k + 1], boxes):
			return false
	return true

func check_bends() -> void:
	var rock: Array[Rect2] = [Rect2(-1.0, -2.0, 6.0, 4.0)]
	var from := Vector2(0.0, 7.0)
	var to := Vector2(0.0, -7.0)
	var turns: PackedVector2Array = WalkRound.bends(from, to, rock, everywhere)
	check(turns.size() == 2 and clear_line(from, turns, to, rock), "A walk across a model goes round it: %s" % turns)
	check(turns.size() == 2 and turns[0].x < -1.0 and turns[1].x < -1.0, "by the shorter side: %s" % turns)
	var back: PackedVector2Array = WalkRound.bends(to, from, rock, everywhere)
	back.reverse()
	check(back == turns, "and the same way back: %s" % back)
	check(WalkRound.bends(Vector2(-3.0, 7.0), Vector2(-3.0, -7.0), rock, everywhere).is_empty(), "A walk beside a model stays straight")
	check(WalkRound.bends(Vector2(-1.3, 7.0), Vector2(-1.3, -7.0), rock, everywhere).is_empty(), "and so does one touching its clearance")
	var pair: Array[Rect2] = [Rect2(-1.0, -2.0, 6.0, 4.0), Rect2(-4.0, -1.0, 3.0, 2.0)]
	var wide: PackedVector2Array = WalkRound.bends(from, to, pair, everywhere)
	check(not wide.is_empty() and clear_line(from, wide, to, pair), "Touching boxes are passed as one model: %s" % wide)
	var middle := Vector2(0.0, 0.0)
	var out: PackedVector2Array = WalkRound.bends(middle, to, rock, everywhere)
	check(not out.is_empty() and not WalkRound.held(out[0], rock) and length_of(middle, out, to) < 12.0, "A body inside the model leaves by the near side: %s" % out)
	var into: PackedVector2Array = WalkRound.bends(from, middle, rock, everywhere)
	check(not into.is_empty() and length_of(from, into, middle) < 12.0, "A goal inside is reached without a loop: %s" % into)
	check(WalkRound.bends(Vector2(1.0, 1.0), middle, rock, everywhere).is_empty(), "With both ends inside, the walk stays straight")
	var strip := func(at: Vector2) -> bool: return at.x > -1.5
	var east: PackedVector2Array = WalkRound.bends(from, to, rock, strip)
	check(not east.is_empty() and east[0].x > 5.0 and clear_line(from, east, to, rock), "With the short side closed, it takes the other: %s" % east)
	var lane := func(at: Vector2) -> bool: return at.x > -1.5 and at.x < 5.5
	check(WalkRound.bends(from, to, rock, lane).is_empty(), "With no room on either side, the walk stays straight")

func check_rooms() -> void:
	var made := MapCatalogue.new()
	for room: Array in [["51", Vector3i(0, -1, 0)], ["52", Vector3i(0, 0, 0)], ["53", Vector3i(1, 0, 0)]]:
		var cell: Vector3i = room[1]
		made.index_room({"room_id": room[0], "server_id": "", "name": room[0], "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
			"fields": {"terrain": ["FIELD"]}, "exits": {}})
	made.layout = MapLayout.new(made)
	made.layout.take_grounds({"51": {"s": 1.0}, "52": {"s": 1.0}, "53": {"s": 1.0}})
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [], "floor": [{"id": "gem.made", "drawn": true, "rooms": {"52": "on"}, "over": ["51"],
		"piece": "", "size": [4.0, 8.0], "at": [3.0, -10.0], "turn": 270.0, "scale": 1.0, "sink": 0.0}]})
	made.layout.ground.land.surface = surface
	var window := MapWindow.new()
	window.catalogue = made
	for id: String in ["51", "52", "53"]:
		var view: MapRoomView = window.make_view(id, made.layout.frame_of(id))
		window.remove_child(view)
		root.add_child(view)
		view.boundary_styles = ["none", "none", "none", "none"]
		view.open_sides = [true, true, true, true]
		window.views[id] = view
	var from := Vector3(1.0, 0.0, 20.0)
	var to := Vector3(1.0, 1.0, 0.0)
	var boxes: Array[Rect2] = WalkRound.boxes_of(window, ["51", "52"])
	check(boxes.size() == 1, "Two rooms that hold one model give one box: %s" % [boxes])
	var turns: PackedVector3Array = WalkRound.between(window, "51", "52", from, to)
	var flat := PackedVector2Array()
	for turn: Vector3 in turns:
		flat.append(Vector2(turn.x, turn.z))
	check(not turns.is_empty() and clear_line(Vector2(1.0, 20.0), flat, Vector2(1.0, 0.0), boxes), "Between two open rooms the walk goes round: %s" % turns)
	check(not turns.is_empty() and turns[0].y > 0.0 and turns[0].y < 1.0, "at a height between its ends: %s" % turns)
	check_drawn_path(window, from, to, boxes)
	window.views["51"].remove_meta(StandClear.MODELS)
	check(not WalkRound.between(window, "51", "52", from, to).is_empty(), "One room's view holding the model is enough")
	var shut: MapRoomView = window.views["52"]
	shut.boundary_styles = ["stone", "stone", "stone", "stone"]
	shut.open_sides = [false, false, false, false]
	check(WalkRound.between(window, "51", "52", from, to).is_empty(), "A detour does not cut the wall beside the opening")
	window.views.erase("51")
	check(WalkRound.between(window, "51", "52", from, to).is_empty(), "A room not built counts as walled")
	window.views.erase("52")
	check(WalkRound.between(window, "51", "52", from, to).is_empty(), "With no view, no model is known")
	for child: Node in root.get_children():
		if child is MapRoomView:
			child.free()
	window.free()

func check_drawn_path(window: MapWindow, from: Vector3, to: Vector3, boxes: Array[Rect2]) -> void:
	for x: float in [1.0, -4.0]:
		var points := PackedVector3Array()
		var rooms: Array[String] = []
		var entry: int = -1
		for k: int in range(1, 21):
			points.append(Vector3(x, 0.0, 20.0 - k))
			rooms.append("51" if k <= 12 else "52")
			if k == 12:
				entry = points.size() - 1
		var walk: Dictionary = {"points": points, "rooms": rooms, "entry": entry}
		WalkRound.bend_path(window, walk, "51", "52", Vector3(x, 0.0, from.z), 1.0)
		var bent: PackedVector3Array = walk["points"]
		var names: Array[String] = walk["rooms"]
		var at: int = walk["entry"]
		if x < -1.5:
			check(bent == points and names == rooms and at == entry, "A drawn path beside the model keeps its line")
			continue
		var clear: bool = true
		for k: int in range(bent.size() - 1):
			clear = clear and not WalkRound.blocked(Vector2(bent[k].x, bent[k].z), Vector2(bent[k + 1].x, bent[k + 1].z), boxes)
		check(bent != points and clear, "A drawn path across the model goes round it: %s" % bent)
		check(names.size() == bent.size() and bent[-1] == points[-1], "with a room to each point, to the same end")
		check(at >= 0 and at < names.size() - 1 and names[at] == "51" and names[at + 1] == "52", "and its entry at the rooms' side: %d in %s" % [at, names])
	for ends: Array in [[from, to], [Vector3(1.0, 0.0, 6.0), Vector3(1.0, 0.0, -4.0)]]:
		var gate: WalkRound.Gate = WalkRound.gate_of(window.placement("51"), Grid.SIDES.find("north"), Vector2(ends[0].x, ends[0].z), Vector2(ends[1].x, ends[1].z))
		check(is_equal_approx(gate.middle.y, 8.0), "The opening lies on the shared edge, also for a leg inside one room: %s" % gate.middle)

func check_walker() -> void:
	var rooms: PackedStringArray = [SeedMaps.room("201", "4200000201", "A Field", Vector3i(0, 0, 0), "FIELD", {"north": "202"}),
		SeedMaps.room("202", "4200000202", "A Field", Vector3i(0, 1, 0), "FIELD", {"south": "201"})]
	var held: Dictionary = await SmallWorld.made(SeedMaps.join(rooms), SpaceFixture.file({}, {}))
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	if not await SmallWorld.load_into(self, app, held):
		return
	app.navigator.confirm_room("201", true)
	await settle_window(app.window)
	var window: MapWindow = app.window
	var walker: Walker = app.walker
	var body := Body.new()
	window.get_parent().add_child(body)
	body.position = walker.player_spot("201", "")
	var start: Vector3 = body.position
	walker.walk_into(body, "201", "202", 0.8, "north")
	var plain: float = body.took
	var goal: Vector3 = body.walked[-1]
	var middle: Vector3 = start.lerp(goal, 0.5)
	var view: MapRoomView = window.view_of("202")
	view.set_meta(StandClear.MODELS, [view.global_transform.affine_inverse() * AABB(middle - Vector3(2.0, 0.0, 1.0), Vector3(5.0, 1.0, 2.0))] as Array[AABB])
	body.position = start
	walker.walk_into(body, "201", "202", 0.8, "north")
	var boxes: Array[Rect2] = WalkRound.boxes_of(window, ["202"])
	var line := PackedVector2Array()
	for point: Vector3 in body.walked:
		line.append(Vector2(point.x, point.z))
	var last: Vector2 = line[-1]
	line.remove_at(line.size() - 1)
	check(clear_line(Vector2(start.x, start.z), line, last, boxes), "The figure walks round a model between two rooms: %s" % body.walked)
	check(body.walked[-1].is_equal_approx(goal), "to the same spot: %s" % body.walked[-1])
	check(is_equal_approx(body.took, plain), "in the same time: %.3f and %.3f" % [body.took, plain])
	body.position = start
	body.rotation.y = PI * 0.5
	var corner: Vector3 = start + Vector3(0.0, 0.0, -2.0)
	var faced: Vector3 = walker.walk_through(body, PackedVector3Array([corner]), corner + Vector3(0.005, 0.0, 0.0), 0.8, "201", "201")
	check(faced.is_equal_approx(Vector3(0.0, 0.0, -1.0)), "A walk that ends just past a corner faces the way it last went: %s" % faced)
	body.free()
	app.queue_free()
	await settle()
