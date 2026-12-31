# tier: fast
extends "res://tests/far_ways_smoke.gd"

const FLOORS: Dictionary[String, Array] = {
	"10": [[-1.5, 8.0], [1.5, 8.0], [1.5, 1.5], [8.0, 1.5], [8.0, -1.5], [1.5, -1.5], [1.5, -8.0], [-1.5, -8.0]],
	"11": [[-8.0, 1.5], [5.5, 1.5], [5.5, -8.0], [2.5, -8.0], [2.5, -1.5], [-8.0, -1.5]],
	"12": [[4.5, 8.0], [7.5, 8.0], [7.5, -6.0], [4.5, -6.0]]}
const STEPS: Array[Array] = [["10", "11", "east"], ["11", "12", "north"], ["12", "11", "south"], ["11", "10", "west"], ["10", "13", "north"], ["13", "10", "south"]]
const LOOKS: int = 20000
const SLOWLY: float = 1.5
const WALKED: int = 600

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "10"}, "The Road", {"terrain": ["ROAD"]})
	add_room(map, "10", Vector3i(10, 0, 0), {"west": "1", "east": "11", "north": "13"}, "A Bend")
	add_room(map, "11", Vector3i(11, 0, 0), {"west": "10", "north": "12", "up": "20"}, "A Junction")
	add_room(map, "12", Vector3i(11, 1, 0), {"south": "11", "west": "13"}, "A Broken End")
	add_room(map, "13", Vector3i(10, 1, 0), {"south": "10", "east": "12"}, "A Hall")
	add_room(map, "20", Vector3i(11, 0, 5), {"down": "11"}, "The Seventh Level")
	var positions: Dictionary = {}
	var at: Dictionary = {"10": [0, 0, 0], "11": [1, 0, 0], "12": [1, 1, 0], "13": [0, 1, 0], "20": [1, 0, 5]}
	for id: String in at:
		positions[id] = {"local": {"space": "cave", "at": at[id], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave": {"rooms": at.keys(), "front": "1 east",
		"origin": "hand", "display": "instance", "name": "The Cave"}}), null, positions)
	return map

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	var records: Dictionary = {}
	for id: String in FLOORS:
		records[id] = {"zone": FLOORS[id], "open": true}
	map.derived_set(PeopleFloor.TABLE, map.bake_folder, records)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "10")
	app.navigator.confirm_room("10", true)
	await settle_scene()
	for id: String in FLOORS:
		var view: MapRoomView = app.window.view_of(id)
		check(view != null and not PeopleFloor.opened_here(view).is_empty(), "room %s is built with its open floor" % id)
	for id: String in ["10", "11", "12"]:
		for side: String in ["", "west", "north", "east", "south", "up", "down"]:
			var spot: Vector3 = app.walker.player_spot(id, side)
			check(on_floors([id], spot), "arriving in %s from \"%s\" the player stands on its floor: %s" % [id, side, local_of(id, spot)])
	for step: Array in STEPS:
		await one_step(str(step[0]), str(step[1]), str(step[2]))
	for count: int in [2, 3, 4]:
		await quick_steps(count)
	await late_prop()
	await out_of_a_way()
	await walked_about()
	check(app.walker.floor_walk("13", "13", "north", Vector3.ZERO, Vector3.ONE) == null, "between ordinary rooms the walk is today's")
	print("open floor walk smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func local_of(id: String, point: Vector3) -> Vector2:
	var local: Vector3 = app.window.placement(id).affine_inverse() * point
	return Vector2(local.x, local.z)

func on_floors(ids: Array[String], point: Vector3) -> bool:
	for id: String in ids:
		var local: Vector2 = local_of(id, point)
		if FLOORS.has(id) and FloorRoute.edge_point(PlayZone.outline_of({"zone": FLOORS[id]}), local).distance_to(local) < 0.02:
			return true
		if FLOORS.has(id) and FloorRoute.holds(PlayZone.outline_of({"zone": FLOORS[id]}), local):
			return true
		if not FLOORS.has(id) and maxf(absf(local.x), absf(local.y)) <= Grid.SIZE * 0.5 + 0.02:
			return true
	return false

func follow(ids: Array[String], label: String) -> void:
	var looks: int = 0
	while app.actor.moving() and looks < LOOKS:
		looks += 1
		check(on_floors(ids, app.actor.position), "%s: the feet stay on the floor: %s" % [label, app.actor.position])
		await process_frame
	check(looks > 1, "%s: the walk was looked at %d times" % [label, looks])

func one_step(from: String, to: String, way: String) -> void:
	var label: String = "%s %s to %s" % [from, way, to]
	for came: String in ["west", "north", "east", "south"]:
		app.actor.stop_moving()
		app.actor.snap(app.walker.player_spot(from, came))
		var goal: Vector3 = app.walker.player_spot(to, BakedRooms.opposite(way))
		var walk: Walker.FloorWalk = app.walker.floor_walk(from, to, way, app.actor.position, goal)
		check(walk != null and walk.gate < walk.stops.size(), "%s: a floor that ends in a drop decides the walk" % label)
		app.walker.walk_into(app.actor, from, to, 0.4, way)
		check(app.actor.target_position.is_equal_approx(goal), "%s: it ends where the player stands" % label)
		await follow([from, to], "%s, come from the %s" % [label, came])

func quick_steps(count: int) -> void:
	var rooms: Array[String] = ["10", "11", "12", "11", "10"]
	var ways: Array[String] = ["east", "north", "south", "west"]
	app.actor.stop_moving()
	app.actor.snap(app.walker.player_spot("10", "north"))
	for step: int in count:
		app.walker.walk_into(app.actor, rooms[step], rooms[step + 1], SLOWLY, ways[step])
		check(app.walker.strides_of(app.actor).size() == 2 * step + 3, "%d steps: the whole unfinished way is kept: %s" % [step + 1, app.walker.strides_of(app.actor)])
		if step < count - 1:
			await process_frame
			check(app.actor.moving() and app.walker.in_square("10", app.actor.position), "step %d is given in the first room still" % (step + 2))
	await follow(["10", "11", "12"], "%d quick steps" % count)
	app.walker.walk_into(app.actor, rooms[count], rooms[count - 1], 0.4, BakedRooms.opposite(ways[count - 1]))
	check(app.walker.strides_of(app.actor).size() == 3, "a way walked to its end is forgotten")
	app.actor.stop_moving()

func late_prop() -> void:
	app.actor.stop_moving()
	app.actor.snap(app.walker.player_spot("10", "north"))
	app.walker.walk_into(app.actor, "10", "11", SLOWLY, "east")
	await process_frame
	check(app.walker.in_square("10", app.actor.position), "a prop comes late, the figure still in the room before")
	var goal: Vector3 = app.walker.player_spot("11", "north")
	app.actor.move_path(app.walker.path_in(app.actor, "11", goal), SLOWLY)
	check(app.actor.target_position.is_equal_approx(goal), "it goes to its new place")
	await follow(["10", "11"], "a new place half way")

func out_of_a_way() -> void:
	app.actor.stop_moving()
	var goal: Vector3 = app.walker.player_spot("11", "north")
	app.walker.come_out_of_way(app.actor, "11", "up", goal, 0.4)
	check(app.actor.target_position.is_equal_approx(goal), "out of the way up it goes to its place")
	var on: bool = false
	var looks: int = 0
	while app.actor.moving() and looks < LOOKS:
		looks += 1
		var here: bool = on_floors(["11"], app.actor.position)
		check(here or not on, "out of the way up, once on the floor the feet stay on it: %s" % local_of("11", app.actor.position))
		on = on or here
		await process_frame
	check(on, "and it comes onto the floor")

func walked_about() -> void:
	app.actor.stop_moving()
	app.navigator.confirm_room("10", true)
	await settle_scene()
	var steps: RoomSteps = app.input_controller.steps
	var view: MapRoomView = app.window.view_of("10")
	var bend: PackedVector2Array = PlayZone.outline_of({"zone": FLOORS["10"]})
	for way: Vector3 in [Vector3(1.0, 0.0, 1.0), Vector3(1.0, 0.0, -1.0), Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		app.actor.stop_moving()
		app.actor.snap(app.walker.player_spot("10", "north"))
		steps.start()
		for look: int in WALKED:
			if not steps.go(view, way.normalized(), RoomSteps.LONGEST_FRAME):
				break
			check(on_floors(["10"], app.actor.position), "Shift towards %s: the feet stay on the floor: %s" % [way, local_of("10", app.actor.position)])
		var ended: Vector2 = local_of("10", app.actor.position)
		check(way.x != way.z or ended.x > 4.0, "Shift goes round the corner into the side arm: %s" % ended)
		app.input_controller.cancel_holds()
		check(not steps.about and not app.actor.moving(), "letting go ends it")
		steps.back_in_line()
		check(way.x != way.z or app.actor.moving(), "a fight calls it back in line")
		var looks: int = 0
		while app.actor.moving() and looks < LOOKS:
			looks += 1
			var at: Vector2 = local_of("10", app.actor.position)
			check(FloorRoute.nearest(bend, at, 0.0).distance_to(at) < 0.02, "and it walks back round the corner: %s" % at)
			await process_frame
