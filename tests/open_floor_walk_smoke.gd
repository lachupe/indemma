# tier: fast
extends "res://tests/far_ways_smoke.gd"

const FLOORS: Dictionary[String, Array] = {
	"10": [[-1.5, 8.0], [1.5, 8.0], [1.5, 1.5], [8.0, 1.5], [8.0, -1.5], [1.5, -1.5], [1.5, -8.0], [-1.5, -8.0]],
	"11": [[-8.0, 1.5], [5.5, 1.5], [5.5, -8.0], [2.5, -8.0], [2.5, -1.5], [-8.0, -1.5]],
	"12": [[4.5, 8.0], [7.5, 8.0], [7.5, -6.0], [4.5, -6.0]],
	"30": ACROSS, "31": ACROSS, "32": ACROSS}
const ACROSS: Array = [[-8.0, 1.5], [8.0, 1.5], [8.0, -1.5], [-8.0, -1.5]]
const LANDING: String = "40"
const LANDING_FLOOR: Array[Vector2] = [Vector2(-0.25, 0.25), Vector2(0.25, 0.25), Vector2(0.25, -1.0), Vector2(5.0, -1.0), Vector2(5.0, -3.0), Vector2(-0.25, -3.0)]
const LANDING_STAND: Vector2 = Vector2(4.0, -2.0)
const RAISED: Dictionary[String, float] = {"31": 2.0, "32": 2.0}
const OFF_GROUND: float = 0.5
const BY_THE_SIDE: float = 0.5
const DOOR: Vector3 = Vector3(-8.0, 0.0, -5.0)
const STEPS: Array[Array] = [["10", "11", "east"], ["11", "12", "north"], ["12", "11", "south"], ["11", "10", "west"], ["10", "13", "north"], ["13", "10", "south"]]
const LOOKS: int = 20000
const SLOWLY: float = 1.5
const WALKED: int = 600

var landing: Array = []

class Doored extends Walker:
	var door: Vector3

	func _init(explorer_ports: Contexts, stands: Vector3) -> void:
		super(explorer_ports)
		door = stands

	func doorways(from: String, to: String, way: String, start: Vector3, goal: Vector3) -> PackedVector3Array:
		return PackedVector3Array([door]) if from == "13" and to == "14" else super(from, to, way, start, goal)

class Topped extends Walker:
	var top: ModelTop

	func _init(explorer_ports: Contexts, model: ModelTop) -> void:
		super(explorer_ports)
		top = model

	func top_of(id: String) -> ModelTop:
		return top if id == top.room else null

	func climb_of(id: String) -> ModelTop:
		return top if id == top.room or id == top.foot else null

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "10"}, "The Road", {"terrain": ["ROAD"]})
	add_room(map, "10", Vector3i(10, 0, 0), {"west": "1", "east": "11", "north": "13"}, "A Bend")
	add_room(map, "11", Vector3i(11, 0, 0), {"west": "10", "north": "12"}, "A Junction")
	add_room(map, "12", Vector3i(11, 1, 0), {"south": "11", "west": "13"}, "A Broken End")
	add_room(map, "13", Vector3i(10, 1, 0), {"south": "10", "east": "12", "west": "14"}, "A Hall")
	add_room(map, "14", Vector3i(9, 1, 0), {"east": "13"}, "A Side Hall")
	add_room(map, "20", Vector3i(15, 0, 5), {"down": LANDING}, "The Seventh Level")
	add_room(map, "30", Vector3i(10, 5, 0), {"east": "31"}, "A Low Walk")
	add_room(map, "31", Vector3i(11, 5, 0), {"west": "30", "east": "32"}, "A High Walk")
	add_room(map, "32", Vector3i(12, 5, 0), {"west": "31"}, "The High Walk's End")
	add_room(map, LANDING, Vector3i(15, 0, 0), {"up": "20"}, "A Stair's Foot")
	var positions: Dictionary = {}
	var at: Dictionary = {"10": [0, 0, 0], "11": [1, 0, 0], "12": [1, 1, 0], "13": [0, 1, 0], "14": [-1, 1, 0], "20": [5, 0, 5], LANDING: [5, 0, 0],
		"30": [0, 5, 0], "31": [1, 5, 0], "32": [2, 5, 0]}
	for id: String in at:
		positions[id] = {"local": {"space": "cave", "at": at[id], "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave": {"rooms": at.keys(), "front": "1 east",
		"origin": "hand", "display": "instance", "name": "The Cave"}}), null, positions)
	LayoutLand.apply_elevation(map.layout, {"heights": RAISED})
	return map

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	var records: Dictionary = {}
	for id: String in FLOORS:
		records[id] = {"zone": FLOORS[id], "open": true}
	landing = floor_round_a_way(RoomAnchors.placed_ways(map, LANDING, ["up"])["up"])
	records[LANDING] = {"zone": landing, "open": true}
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
	for id: String in ["10", "11", "12"]:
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
	await through_ordinary_rooms()
	await walked_about()
	await walked_from_the_edge()
	await other_heights()
	await out_of_a_way()
	await off_a_model()
	await over_a_models_climb()
	print("open floor walk smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func local_of(id: String, point: Vector3) -> Vector2:
	var local: Vector3 = app.window.placement(id).affine_inverse() * point
	return Vector2(local.x, local.z)

func by_the_way(anchor: Dictionary, at: Vector2) -> Vector2:
	var half: Vector2 = WayShape.size_of(anchor) * 0.5
	var inward: float = 1.0 if (WayShape.frame("up", anchor).affine_inverse() * Vector3.ZERO).x >= 0.0 else -1.0
	var across: float = (at.x + signf(at.x) * half.x) * inward
	var point: Vector3 = WayShape.walk_in_room("up", anchor, Vector3(across, 0.0, at.y + signf(at.y) * half.y))
	return Vector2(point.x, point.z)

func floor_round_a_way(anchor: Dictionary) -> Array:
	var outline: Array = []
	for corner: Vector2 in LANDING_FLOOR:
		var at: Vector2 = by_the_way(anchor, corner)
		outline.append([at.x, at.y])
	return outline

func floor_drawn(id: String) -> PackedVector2Array:
	return PlayZone.outline_of({"zone": landing if id == LANDING else FLOORS.get(id, [])})

func on_floors(ids: Array[String], point: Vector3) -> bool:
	for id: String in ids:
		var local: Vector2 = local_of(id, point)
		var zone: PackedVector2Array = floor_drawn(id)
		if zone.is_empty():
			if maxf(absf(local.x), absf(local.y)) <= Grid.SIZE * 0.5 + 0.02:
				return true
		elif FloorRoute.holds(zone, local) or FloorRoute.edge_point(zone, local).distance_to(local) < 0.02:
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

func through_ordinary_rooms() -> void:
	var door: Vector3 = app.window.in_room("13", DOOR)
	var walker := Doored.new(app.contexts, door)
	var start: Vector3 = app.walker.player_spot("10", "south")
	for chain: PackedStringArray in [PackedStringArray(["10", "north", "13", "west", "14"]), PackedStringArray(["10", "north", "13", "west", "14", "east", "13"])]:
		var walk: Walker.FloorWalk = walker.walk_on_floors(chain, start, app.walker.player_spot(chain[-1], "east"))
		check(walk != null, "off a walk and on through ordinary rooms, the floor still counts: %s" % chain)
		if walk == null:
			continue
		var at: int = walk.stops.find(door)
		check(at >= 0 and walk.rooms[at] == "13", "%s: the step between two ordinary rooms goes through its door: %s in %s" % [chain, walk.stops, walk.rooms])
		check(walk.rooms.size() == walk.stops.size() and walk.rooms[walk.gate] == chain[-3], "%s: each stop has its room, the last side is the last step's" % chain)
	var goal: Vector3 = app.walker.player_spot("14", "east")
	check(walker.walk_on_floors(PackedStringArray(["13", "west", "14"]), start, goal) == null, "between ordinary rooms alone the walk is today's")
	check(app.walker.floor_walk("13", "14", "west", start, goal) == null, "and no floor decides it")
	var across := Walker.FloorWalk.new()
	across.add(app.window.in_room("13", Vector3.ZERO), "13")
	across.add(app.window.in_room("14", Vector3(7.4, 0.0, 0.0)), "14")
	var hall: MapRoomView = app.window.view_of("13")
	var kept: Variant = hall.get_meta(StandClear.MODELS) if hall.has_meta(StandClear.MODELS) else null
	hall.set_meta(StandClear.MODELS, [AABB(Vector3(-5.0, 0.0, -0.5), Vector3.ONE)] as Array[AABB])
	var turns: PackedVector3Array = app.walker.turns_round("10", "14", across, 1, across.stops[0], across.stops[1])
	check(not turns.is_empty() and turns == WalkRound.between(app.window, "13", "14", across.stops[0], across.stops[1]),
		"a step between two ordinary rooms goes round the models of both: %s" % turns)
	hall.set_meta(StandClear.MODELS, kept)
	app.actor.stop_moving()
	app.actor.snap(start)
	app.walker.walk_into(app.actor, "10", "13", SLOWLY, "north")
	await process_frame
	app.walker.walk_into(app.actor, "13", "14", SLOWLY, "west")
	check(app.actor.target_position.is_equal_approx(goal), "two quick steps into ordinary rooms end where the player stands")
	await follow(["10", "13", "14"], "off a walk into ordinary rooms")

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
	app.navigator.confirm_room(LANDING, true)
	await settle_scene()
	var view: MapRoomView = app.window.view_of(LANDING)
	check(view != null and not PeopleFloor.opened_here(view).is_empty(), "the room at the stair's foot is built with its open floor")
	if view == null:
		return
	for side: String in ["", "up"]:
		var spot: Vector3 = app.walker.player_spot(LANDING, side)
		check(on_floors([LANDING], spot), "at the stair's foot from \"%s\" the player stands on its floor: %s" % [side, local_of(LANDING, spot)])
	var foot: Vector3 = app.walker.stair_point(LANDING, "up")
	var stand: Vector2 = by_the_way(app.window.places(LANDING)["exit:up"], LANDING_STAND)
	var goal: Vector3 = app.walker.on_drawn_ground(app.window.in_room(LANDING, Vector3(stand.x, 0.0, stand.y)), LANDING)
	check(on_floors([LANDING], foot), "the way up has its foot on the floor: %s" % local_of(LANDING, foot))
	check(FloorRoute.between(floor_drawn(LANDING), local_of(LANDING, foot), stand).size() == 1, "a corner of the floor lies between the way's foot and the place")
	app.walker.come_out_of_way(app.actor, LANDING, "up", goal, 0.4)
	check(app.actor.target_position.is_equal_approx(goal), "out of the way up it goes to its place")
	check(app.actor.position.y > foot.y + 1.0, "it starts up on the flight: %.2f, the foot %.2f" % [app.actor.position.y, foot.y])
	await follow([LANDING], "out of the way up, from the flight to its place")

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

func walked_from_the_edge() -> void:
	var steps: RoomSteps = app.input_controller.steps
	var view: MapRoomView = app.window.view_of("10")
	var bend: PackedVector2Array = PlayZone.outline_of({"zone": FLOORS["10"]})
	for from: Vector2 in [Vector2(1.5, -1.5), Vector2(7.0, -1.499), Vector2(7.0, -1.5), Vector2(7.0, -1.501), Vector2(1.501, -7.0), Vector2(7.0, -1.8)]:
		var off: float = FloorRoute.nearest(bend, from).distance_to(from)
		var farthest: float = 0.0
		var inmost: float = 0.0
		for eighth: int in 8:
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, eighth * PI / 4.0)
			app.actor.stop_moving()
			app.actor.snap(app.window.in_room("10", Vector3(from.x, 0.0, from.y)))
			steps.start()
			for look: int in WALKED:
				if not steps.go(view, way, RoomSteps.LONGEST_FRAME):
					break
				var at: Vector2 = local_of("10", app.actor.position)
				farthest = maxf(farthest, FloorRoute.edge_point(bend, at).distance_to(at) if not Geometry2D.is_point_in_polygon(at, bend) else 0.0)
				if Geometry2D.is_point_in_polygon(at, bend):
					inmost = maxf(inmost, FloorRoute.edge_point(bend, at).distance_to(at))
			app.input_controller.cancel_holds()
		check(farthest <= off + FloorRoute.ON_EDGE * 2.0, "Shift from %s never goes farther off the floor: %.3f, %.3f at first" % [from, farthest, off])
		check(inmost > 1.0, "and it goes back in from there: %.2f from the outline" % inmost)
	app.actor.stop_moving()

func ground_of(id: String) -> float:
	var view: MapRoomView = app.window.view_of(id)
	return view.global_position.y + DrawnGround.in_room(view, view.to_local(app.actor.position))

func other_heights() -> void:
	app.actor.stop_moving()
	app.navigator.confirm_room("30", true)
	await settle_scene()
	var row: Array[String] = ["30", "31", "32"]
	for id: String in row:
		var view: MapRoomView = app.window.view_of(id)
		check(view != null and not PeopleFloor.opened_here(view).is_empty(), "room %s is built with its open floor" % id)
		if view == null:
			return
	var rise: float = app.window.center("31").y - app.window.center("30").y
	check(is_equal_approx(rise, RAISED["31"]), "the second walk lies higher than the first: %.2f" % rise)
	var back: Array[String] = ["32", "31", "30"]
	for rooms: Array[String] in [row, back]:
		var way: String = "east" if rooms == row else "west"
		for count: int in [1, 2]:
			app.actor.stop_moving()
			app.actor.snap(app.walker.player_spot(rooms[0], ""))
			for step: int in count:
				if step > 0:
					await process_frame
					check(app.walker.in_square(rooms[0], app.actor.position), "the next step is given in the first room still")
				app.walker.walk_into(app.actor, rooms[step], rooms[step + 1], SLOWLY, way)
			var looked: Dictionary[String, bool] = {}
			var looks: int = 0
			while app.actor.moving() and looks < LOOKS:
				looks += 1
				for id: String in rooms:
					var at: Vector2 = local_of(id, app.actor.position)
					if maxf(absf(at.x), absf(at.y)) < Grid.SIZE * 0.5 - BY_THE_SIDE:
						looked[id] = true
						check(absf(app.actor.position.y - ground_of(id)) < OFF_GROUND,
							"%d steps %s: in %s the feet are on its floor: %.2f, the floor %.2f" % [count, way, id, app.actor.position.y, ground_of(id)])
				await process_frame
			check(looked.size() == count + 1, "%d steps %s: each room's floor was looked at: %s" % [count, way, looked.keys()])

func off_a_model() -> void:
	app.actor.stop_moving()
	app.navigator.confirm_room("10", true)
	await settle_scene()
	var climb := PackedVector3Array()
	for point: Vector3 in [Vector3(4.0, 2.0, 0.0), Vector3(5.5, 1.0, 0.0), Vector3(7.0, 0.0, 0.0)]:
		climb.append(app.window.in_room("10", point))
	app.actor.snap(climb[0])
	var goal: Vector3 = app.walker.player_spot("10", "")
	app.walker.climb_model(app.actor, climb, PackedStringArray(), "13", "10", SLOWLY)
	check(app.actor.target_position.is_equal_approx(goal), "down a model it ends where the player stands")
	await follow(["10"], "down a model and over its foot's floor")
	var start: Vector3 = app.window.in_room("10", Vector3(0.0, 0.0, -7.0))
	var last: Vector3 = start
	var path: PackedVector3Array = app.walker.path_in_one_room("10", start, climb[-1])
	check(path.size() > 1 and path[-1].is_equal_approx(climb[-1]), "a corner of the floor lies between the place and the model's foot: %s" % path)
	for point: Vector3 in path:
		for share: int in range(21):
			var at: Vector3 = last.lerp(point, share / 20.0)
			check(on_floors(["10"], at), "to the model's foot the feet stay on the floor: %s" % at)
		last = point
	for place: Vector3 in [Vector3(0.0, 0.0, -7.0), Vector3(0.0, 0.0, 6.0)]:
		app.actor.stop_moving()
		app.actor.snap(app.window.in_room("10", place))
		app.walker.climb_model(app.actor, climb, PackedStringArray(), "13", "10", SLOWLY)
		check(app.actor.target_position.is_equal_approx(goal), "turned back before the climb it ends where the player stands")
		var highest: float = app.actor.position.y
		while app.actor.moving():
			highest = maxf(highest, app.actor.position.y)
			check(on_floors(["10"], app.actor.position), "turned back before the climb the feet stay on the floor: %s" % app.actor.position)
			await process_frame
		check(highest < climb[1].y, "turned back before the climb nobody goes up it: %.2f" % highest)
	check(app.walker.path_in_one_room("13", start, climb[-1]) == app.walker.ground_path(start, climb[-1]), "on an ordinary floor the way is today's")

func model_round_the_corner() -> ModelTop:
	var top := ModelTop.new()
	top.room = "13"
	top.foot = "11"
	top.place = app.window.placement("11")
	top.corner = Vector2(3.5, -3.0)
	top.heights = [[2.0, 2.0], [2.0, 2.0]]
	top.stand = Vector2(4.0, -2.5)
	top.climb = PackedVector3Array([Vector3(4.0, 0.0, -7.0), Vector3(4.0, 1.0, -5.0), Vector3(4.0, 2.0, -3.0)])
	return top

func over_a_models_climb() -> void:
	var top: ModelTop = model_round_the_corner()
	var walker := Topped.new(app.contexts, top)
	var climb: PackedVector3Array = top.route("11", "13")
	var spot: Vector3 = walker.player_spot("11", "")
	check(FloorRoute.between(floor_drawn("11"), local_of("11", spot), local_of("11", climb[0])).size() == 1,
		"a corner of the floor lies between the place and the climb's foot")
	app.actor.stop_moving()
	app.actor.snap(spot)
	walker.walk_into(app.actor, "11", "13", SLOWLY, "up")
	check(app.actor.target_position.is_equal_approx(top.spot()), "up the climb it ends on the model")
	var north: Vector3 = RectIndex.flat(climb[0] - climb[1])
	var looked_ahead: int = 0
	while app.actor.moving():
		check(on_floors(["11"], app.actor.position), "over the foot's floor to the climb and up: %s" % app.actor.position)
		var along: float = local_of("11", app.actor.position).y
		if along < -5.0 and along > -6.5 and app.actor.position.y < climb[0].y + 0.1:
			looked_ahead += 1
			check(app.actor.basis.z.dot(north) > 0.0, "past the corner it looks the way it goes, not up the climb behind it")
		await process_frame
	check(looked_ahead > 1, "the way past the corner was looked at %d times" % looked_ahead)
	check(app.actor.basis.z.normalized().dot(RectIndex.flat(climb[2] - climb[1])) > 0.9, "and looks the way the climb goes")
	walker.walk_into(app.actor, "13", "11", SLOWLY, "down")
	check(app.actor.target_position.is_equal_approx(spot), "down the climb it ends where the player stands")
	await follow(["11"], "down the climb and round the corner")
	app.actor.snap(walker.player_spot("10", "north"))
	walker.walk_into(app.actor, "10", "11", SLOWLY, "east")
	await process_frame
	check(walker.in_square("10", app.actor.position), "the climb is asked for in the room before still")
	walker.walk_into(app.actor, "11", "13", SLOWLY, "up")
	check(app.actor.target_position.is_equal_approx(top.spot()), "two quick steps end on the model")
	await follow(["10", "11"], "two quick steps, the second up a climb")
	app.actor.snap(walker.player_spot("10", "north"))
	walker.walk_into(app.actor, "10", "11", SLOWLY, "east")
	await process_frame
	walker.walk_into(app.actor, "11", "13", SLOWLY, "up")
	await process_frame
	check(walker.in_square("10", app.actor.position), "up and back down are both asked for in the room before")
	walker.walk_into(app.actor, "13", "11", SLOWLY, "down")
	check(app.actor.target_position.is_equal_approx(spot), "three quick steps end where the player stands")
	await process_frame
	check(walker.in_square("10", app.actor.position), "and a fourth step is asked for there too")
	walker.walk_into(app.actor, "11", "13", SLOWLY, "up")
	await follow(["10", "11"], "four quick steps, up a climb, back before it was reached and up again")
	check(app.actor.target_position.is_equal_approx(top.spot()), "four quick steps end on the model")
	app.actor.snap(climb[1])
	walker.walk_into(app.actor, "11", "10", SLOWLY, "west")
	check(app.actor.position.is_equal_approx(climb[0]), "another way taken half way up starts at the climb's foot: %s" % app.actor.position)
	await follow(["11", "10"], "from the climb's foot to the next room")
	app.actor.stop_moving()
