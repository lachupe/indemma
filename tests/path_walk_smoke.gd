# tier: fast
extends "res://tests/test_support.gd"

# The walk along a trodden path (Walker, src/runtime/app/walker.gd; docs/current/ground-and-ways.md, "Trodden paths"; package P4): while the
# layout draws the paths (MapLayout.paths_drawn), a step along a way the layout draws as a path (PathRules, MapLayout.path_of()) walks its
# course -- out of its room by the crossing of the named side, along the road line through each cell between and round
# a K's corner, in by the far room's side to its spot -- on the ground: the rooms' drawn ground, and over the free cells
# the land's height (LandHeight, here a made-up sloping surface). Off, every step walks as it did. On a made-up map in
# the game itself; needs no map file, the fast tier.
#
#   ./run.sh --headless --script tests/path_walk_smoke.gd
#
#   - the classifier finds an X (round the corner over two free cells), a W over two free cells and a K;
#   - off: step_way() and the walk's end are the same as with no paths at all;
#   - on: each case's walked points pass every crossing of the course in order, stay within half a trail's width of the
#     course as the floor and the land draw it (the floors' arms, PathRecord.offset_on(), and each cell's
#     RoadLines.road_line(), worked out here on their own), and stand within 0.2 of the land's height over the free
#     cells and of the drawn ground in the rooms; the X walked back the other way too;
#   - the step is given time for its length at a jog (Walker.PATH_PACE), no more than Walker.PATH_LONGEST_STEP;
#   - the navigator's step walks it: the body goes to the far room's spot by the course.
#   - LandHeight: its trilinear read of a made-up mipmapped image, and how far the mesh between its vertices
#     (drawn_at()) stands off it on the made-up slope.
#   - a deck's end over a bank drawn lower at its seam: the straight walk onto and off the deck, and the ride off it from
#     the saddle's height, never runs under it, for an arched and a level deck, along both axes; a walk
#     upon it, under it or with no deck there is as it was.

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func add(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"]}, "exits": built})

## X: east to the room north of it, over the free cells east and north-east; W: east over two free cells; K: north to
## the room on the diagonal ahead, round the corner of the open room north of it. Each with its way back.
func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	add(map, "100", Vector3i(0, 0, 0), {"east": "101"})
	add(map, "101", Vector3i(0, 1, 0), {"west": "100"})
	add(map, "140", Vector3i(20, 0, 0), {"east": "141"})
	add(map, "141", Vector3i(23, 0, 0), {"west": "140"})
	add(map, "120", Vector3i(40, 0, 0), {"north": "121"})
	add(map, "121", Vector3i(41, 1, 0), {"south": "120"})
	add(map, "122", Vector3i(40, 1, 0), {})
	add(map, "150", Vector3i(60, 0, 0), {"east": "151", "north": "151"})
	add(map, "151", Vector3i(61, 1, 0), {"west": "150", "south": "150"})
	add(map, "160", Vector3i(70, 0, 0), {"east": "161", "north": "161"})
	add(map, "161", Vector3i(71, 0, 0), {"west": "160", "south": "160"})
	map.room_table.change_exit("160", "east", {"flags": ["EXIT", "SPECIAL"]})
	map.room_table.change_exit("161", "west", {"flags": ["EXIT", "SPECIAL"]})
	return map

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await frames(3)

## A made-up land: a surface sloping up to the east and the north over the box, one texel a cell, lifted as a whole.
func made_up_land(origin: Vector3i) -> LandHeight:
	var made := LandHeight.new()
	var image := Image.create_empty(60, 20, false, Image.FORMAT_RF)
	for y: int in range(20):
		for x: int in range(60):
			# Rows run from the north (box.y).
			image.set_pixel(x, y, Color(0.04 * x + 0.06 * (19 - y), 0, 0))
	made.heights = image
	made.box = Vector4(-5, 10, 60, 20)
	made.origin = Vector2(origin.x, origin.y)
	made.on = true
	made.ramp_near = 0.0
	made.ramp_far = 0.0
	return made

## The distance from `point` to the polyline `line`, flat on the floor.
static func off_line(point: Vector3, line: PackedVector3Array) -> float:
	var best: float = INF
	var at := Vector2(point.x, point.z)
	for k: int in range(line.size() - 1):
		var a := Vector2(line[k].x, line[k].z)
		var b := Vector2(line[k + 1].x, line[k + 1].z)
		best = minf(best, Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at))
	return best

## The course as drawn, worked out here on its own from the record: the arms of the two rooms (their crossings in to
## their middles) and each cell's road line between its two crossings, as MapTerrain draws a trail with those sides.
func drawn_course(record: PathRecord, from: String) -> Array[PackedVector3Array]:
	var pieces: Array[PackedVector3Array] = []
	var crossings: Array[PathRecord.Crossing] = Walker.walk_crossings(record, from)
	var to: String = record.to if record.from == from else record.from
	var origin: Vector3i = app.window.origin
	var width: float = float(MapPresentation.ROAD_WIDTH["trail"])
	var reach := Vector2(8.0, 8.0)
	var ends: Array = [[from, crossings[0].side, crossings[0]], [to, (crossings[crossings.size() - 1].side + 2) % 4,
		crossings[crossings.size() - 1]]]
	for end: Array in ends:
		var side: int = end[1]
		var widths := Vector4.ZERO
		var offsets := Vector4.ZERO
		widths[side] = width
		offsets[side] = PathRecord.offset_on(app.catalogue.layout, str(end[0]), side, end[2] as PathRecord.Crossing, width)
		var piece := PackedVector3Array()
		for at: Vector2 in RoadLines.road_line({"kind": "arm", "sides": [side], "capped": false}, widths, Vector4.ZERO, offsets, reach, 0.1):
			piece.append(app.window.in_room(str(end[0]), Vector3(at.x, 0.0, at.y)))
		pieces.append(piece)
	for k: int in range(1, crossings.size()):
		var a: PathRecord.Crossing = crossings[k - 1]
		var b: PathRecord.Crossing = crossings[k]
		var widths := Vector4.ZERO
		var offsets := Vector4.ZERO
		var in_side: int = (a.side + 2) % 4
		widths[in_side] = width
		widths[b.side] = width
		offsets[in_side] = along_side(a, b.cell, in_side)
		offsets[b.side] = along_side(b, b.cell, b.side)
		var middle := Vector3((b.cell.x - origin.x) * 16.0, 0.0, -(b.cell.y - origin.y) * 16.0)
		var piece := PackedVector3Array()
		for at: Vector2 in RoadLines.road_line(RoadLines.road_parts(widths)[0], widths, Vector4.ZERO, offsets, reach, 0.1):
			piece.append(middle + Vector3(at.x, 0.0, at.y))
		pieces.append(piece)
	return pieces

## A crossing's offset along a side of the cell `cell`, as the floor's road_offsets read it (east along a north or south
## side, south along a west or east one), worked out here: its share of the side from the cell's middle, kept half a
## trail's width and PathRecord.CORNER_CLEAR from the corners.
static func along_side(crossing: PathRecord.Crossing, cell: Vector2i, side: int) -> float:
	var along: float = (crossing.cell.x + crossing.offset - cell.x) * 16.0 if side % 2 == 1 else -(crossing.cell.y + crossing.offset - cell.y) * 16.0
	var reach: float = 8.0 - float(MapPresentation.ROAD_WIDTH["trail"]) * 0.5 - PathRecord.CORNER_CLEAR
	return clampf(along, -reach, reach)

## Where a crossing is, worked out here: on its cell's side, along_side() off its middle.
func crossing_at(crossing: PathRecord.Crossing) -> Vector3:
	var origin: Vector3i = app.window.origin
	var middle := Vector3((crossing.cell.x - origin.x) * 16.0, 0.0, -(crossing.cell.y - origin.y) * 16.0)
	var normal := Vector3(Grid.OFFSETS[crossing.side].x, 0.0, -Grid.OFFSETS[crossing.side].y)
	var off: float = along_side(crossing, crossing.cell, crossing.side)
	return middle + normal * 8.0 + (Vector3(off, 0, 0) if crossing.side % 2 == 1 else Vector3(0, 0, off))

## One case: the walk from `from` along its path, checked against the course as drawn, the crossings and the ground.
func check_walk(name: String, from: String, land: LandHeight) -> void:
	var walker: Walker = app.walker
	var record: PathRecord = walker.path_record(from, record_to(from))
	check(record != null, "%s: the walker finds the path from %s" % [name, from])
	if record == null:
		return
	var start: Vector3 = app.actor.position
	var walk: Dictionary = walker.path_points(record, from, start)
	var points: PackedVector3Array = walk["points"]
	var rooms: Array[String] = []
	rooms.assign(walk["rooms"])
	var line := PackedVector3Array([start])
	line.append_array(points)
	# Every crossing, in order.
	var crossings: Array[PathRecord.Crossing] = Walker.walk_crossings(record, from)
	var index: int = 0
	var passed: int = 0
	for crossing: PathRecord.Crossing in crossings:
		var at: Vector3 = crossing_at(crossing)
		while index < line.size() and RectIndex.flat(line[index] - at, false).length() > 0.3:
			index += 1
		if index < line.size():
			passed += 1
	check(passed == crossings.size(), "%s: the walk passes all %d crossings in order (%d)" % [name, crossings.size(), passed])
	# On the course: from the first crossing to where it leaves the far room's arm for its spot, each point within half a
	# trail's width of the course drawn.
	var course: Array[PackedVector3Array] = drawn_course(record, from)
	var worst: float = 0.0
	var first: int = 0
	while first < line.size() and RectIndex.flat(line[first] - crossing_at(crossings[0]), false).length() > 0.3:
		first += 1
	for k: int in range(first, line.size() - 1):
		var a: Vector3 = line[k]
		var b: Vector3 = line[k + 1]
		var steps: int = maxi(1, ceili(a.distance_to(b) / 0.25))
		for n: int in range(steps + 1):
			var sample: Vector3 = a.lerp(b, float(n) / steps)
			var off: float = INF
			for piece: PackedVector3Array in course:
				off = minf(off, off_line(sample, piece))
			worst = maxf(worst, off)
	var half: float = float(MapPresentation.ROAD_WIDTH["trail"]) * 0.5
	check(worst <= half, "%s: the walk keeps within half a trail's width (%.2f) of the course drawn: %.3f at most" % [name, half, worst])
	# On the ground.
	var off_ground: float = 0.0
	var free_points: int = 0
	for k: int in range(points.size()):
		var point: Vector3 = points[k]
		var room: String = rooms[k]
		var ground: float
		if room.is_empty():
			free_points += 1
			ground = land.drawn_at(Vector2(point.x, point.z))
		else:
			ground = app.window.shaped.surface_at(Vector3(point.x, app.window.center(room).y, point.z), app.window.center(room).y)
		off_ground = maxf(off_ground, absf(point.y - ground))
	check(off_ground <= 0.2 and (record.kind == PathRecord.K or free_points > 10),
		"%s: the walk stands on the ground: %.3f off at most, %d points over the free cells" % [name, off_ground, free_points])
	# Its time.
	var walked: float = 0.0
	for k: int in range(line.size() - 1):
		walked += line[k].distance_to(line[k + 1])
	var seconds: float = Walker.path_seconds(walked, 0.33)
	check(seconds >= 0.33 and seconds <= Walker.PATH_LONGEST_STEP and walked / seconds <= Walker.PATH_PACE * 16.0 / 0.33 + 0.01,
		"%s: %.1f units in %.2f s, %.0f units a second (a step's %.0f)" % [name, walked, seconds, walked / seconds, 16.0 / 0.33])
	# The navigator's step walks it.
	var to: String = record_to(from)
	app.navigator.confirm_room(to)
	await frames(2)
	check(app.actor.target_position.distance_to(walk["goal"] as Vector3) < 0.01 and app.walker.step_way(from, to) in Grid.SIDES,
		"%s: the step walks to the far room's spot along the course" % name)
	await settle_scene()
	await await_frames_until(func() -> bool: return not app.actor.moving(), 5.0)

func record_to(from: String) -> String:
	return {"100": "101", "101": "100", "140": "141", "120": "121"}[from]

func plain_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points := PackedVector3Array()
	for k: int in range(1, 8):
		points.append(app.walker.on_drawn_ground(from.lerp(to, k / 8.0)))
	points.append(to)
	return points

static func same_path(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in range(a.size()):
		if not a[k].is_equal_approx(b[k]):
			return false
	return true

static func under_deck(deck: MapRoomView, from: Vector3, points: PackedVector3Array) -> float:
	var worst: float = -INF
	var previous: Vector3 = from
	for point: Vector3 in points:
		for n: int in range(101):
			var at: Vector3 = previous.lerp(point, n / 100.0)
			var local: Vector3 = deck.to_local(at)
			if maxf(absf(local.x), absf(local.z)) <= 7.94:
				worst = maxf(worst, deck.global_position.y + DrawnGround.deck_lift(deck, at) - at.y)
		previous = point
	return worst

func made_up_room(holder: Node3D, id: String, at: Vector3) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.position = at
	holder.add_child(view)
	app.window.views[id] = view
	return view

func check_deck_ends() -> void:
	var walker: Walker = app.walker
	var layout: MapLayout = app.catalogue.layout
	var elevation: Dictionary[String, float] = layout.land.elevation
	layout.land.elevation = {"100": 0.0}
	var arch: Dictionary = {"rise": 0.5, "origin": Vector3.ZERO, "along": Vector3.RIGHT, "length": 16.0}
	for turned: Basis in [Basis.IDENTITY, Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0))]:
		var holder := Node3D.new()
		holder.transform = Transform3D(turned, Vector3(1600.0, 40.0, 1600.0))
		root.add_child(holder)
		var bank: MapRoomView = made_up_room(holder, "bank", Vector3.ZERO)
		var floor_mesh := ArrayMesh.new()
		floor_mesh.set_meta("floor_grid", {"xs": PackedFloat32Array([-8.0, 4.0, 8.0]), "zs": PackedFloat32Array([-8.0, 8.0]),
			"ys": PackedFloat32Array([0.0, 0.0, -0.2, 0.0, 0.0, -0.2])})
		bank.set_meta("floor_mesh", floor_mesh)
		bank.ground_facts.relief = PackedFloat32Array([0.0])
		app.window.shaped.add(bank)
		var deck: MapRoomView = made_up_room(holder, "deck", Vector3(16, 0, 0))
		deck.bridge = true
		made_up_room(holder, "river", Vector3(16, -2, 0))
		made_up_room(holder, "downstream", Vector3(16, -2, 16))
		app.window.shaped.shaped_changed()
		for arched: bool in [true, false]:
			bank.position.y = 0.0 if arched else -0.3
			if arched:
				deck.set_meta(DrawnGround.DECK_ARCH, arch)
			else:
				deck.remove_meta(DrawnGround.DECK_ARCH)
			var name: String = "%s deck%s" % ["an arched" if arched else "a level", "" if turned == Basis.IDENTITY else ", turned"]
			var ashore: Vector3 = holder.to_global(Vector3(3.0, bank.position.y, 0.0))
			var aboard: Vector3 = holder.to_global(Vector3(13.0, 0.0, 0.0))
			aboard.y += DrawnGround.deck_lift(deck, aboard)
			var mounted: Vector3 = aboard + Vector3.UP * 0.6
			for walk: Array in [["onto", ashore, aboard], ["off", aboard, ashore], ["ridden off", mounted, ashore]]:
				var from: Vector3 = walk[1]
				var to: Vector3 = walk[2]
				var plain: float = under_deck(deck, from, plain_path(from, to))
				var walked: float = under_deck(deck, from, walker.ground_path(from, to))
				check(plain > 0.1, "%s %s: the ground at every eighth alone runs under its end: %.3f" % [walk[0], name, plain])
				check(walked <= 0.02, "%s %s: the walk never runs under it: %.3f" % [walk[0], name, walked])
			var across: Vector3 = holder.to_global(Vector3(19.0, 0.0, 2.0))
			across.y += DrawnGround.deck_lift(deck, across)
			if arched:
				check(same_path(walker.ground_path(aboard, across), plain_path(aboard, across)), "%s: a walk upon it is as it was" % name)
			var below: Vector3 = holder.to_global(Vector3(16.0, -2.0, 0.0))
			var beyond: Vector3 = holder.to_global(Vector3(16.0, -2.1, 14.0))
			check(same_path(walker.ground_path(below, beyond), plain_path(below, beyond)), "%s: a walk under it is as it was" % name)
		deck.bridge = false
		deck.position.y = 0.6
		app.window.shaped.shaped_changed()
		var low: Vector3 = holder.to_global(Vector3(3.0, -0.3, 0.0))
		var high: Vector3 = holder.to_global(Vector3(13.0, 0.6, 0.0))
		for walk: Array in [[low, high], [high, low], [low, holder.to_global(Vector3(-6.0, 0.1, 5.0))]]:
			var from: Vector3 = walk[0]
			var to: Vector3 = walk[1]
			var points: PackedVector3Array = walker.ground_path(from, to)
			check(points.size() == 8 and same_path(points, plain_path(from, to)), "No deck there: the walk is as it was, %d points" % points.size())
		for id: String in ["bank", "deck", "river", "downstream"]:
			app.window.views.erase(id)
		holder.free()
		app.window.shaped.shaped_changed()
	layout.land.elevation = elevation

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	PathRules.find_all(map.layout, map, BakedFixture.baking(overlay), null)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	var x: PathRecord = map.layout.path_of("100", "east")
	var w: PathRecord = map.layout.path_of("140", "east")
	var k: PathRecord = map.layout.path_of("120", "north")
	check(x != null and x.kind == PathRecord.X and x.cells.size() == 2 and not x.steep, "An X over two free cells: %s" % x)
	check(w != null and w.kind == PathRecord.W and w.cells.size() == 2 and not w.steep, "A W over two free cells: %s" % w)
	check(k != null and k.kind == PathRecord.K and k.pivot == "122" and not k.steep, "A K round 122's corner: %s" % k)

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	check(map.layout.paths_drawn, "the layout draws the paths by default")
	map.layout.paths_drawn = false
	app.window.configure(map, overlay, "100")
	app.navigator.confirm_room("100", true)
	await settle_scene()
	var walker: Walker = app.walker

	check(not map.layout.paths_drawn and walker.path_way("100", "101").is_empty(), "Off: no step walks a path")
	var kept: Dictionary[String, PathRecord] = map.layout.paths
	var ways_with: Array[String] = []
	var ways_without: Array[String] = []
	for pair: Array in [["100", "101"], ["140", "141"], ["120", "121"], ["101", "100"]]:
		ways_with.append(walker.step_way(pair[0], pair[1]))
	map.layout.paths = {}
	for pair: Array in [["100", "101"], ["140", "141"], ["120", "121"], ["101", "100"]]:
		ways_without.append(walker.step_way(pair[0], pair[1]))
	app.navigator.confirm_room("140", true)
	await settle_scene()
	app.navigator.confirm_room("141")
	await frames(2)
	var end_without: Vector3 = app.actor.target_position
	map.layout.paths = kept
	app.navigator.confirm_room("140", true)
	await settle_scene()
	app.navigator.confirm_room("141")
	await frames(2)
	check(ways_with == ways_without and app.actor.target_position.is_equal_approx(end_without),
		"Off, the steps and the walk's end are as with no paths: %s, %s" % [ways_with, app.actor.target_position])

	map.layout.paths_drawn = true
	app.window.configure(map, overlay, "100")
	app.navigator.confirm_room("100", true)
	await settle_scene()
	check(not walker.road_record_of("100").is_empty() and (walker.road_record_of("100")["widths"] as Vector4)[2] > 0.0,
		"100's floor draws the X's arm on its east side")
	var land: LandHeight = made_up_land(app.window.origin)
	walker.land = land
	walker.land_fixed = true
	check(walker.step_way("100", "101") == "east" and walker.step_way("101", "100") == "west" and walker.step_way("140", "141") == "east"
		and walker.step_way("120", "121") == "north", "On, a path's step goes the way of its exit")
	for direction: String in ["east", "north"]:
		check(walker.step_way("150", "151", direction) == direction and walker.path_record("150", "151", direction) == map.layout.path_of("150", direction),
			"Two rooms joined twice: walked %s takes that exit's path" % direction)
	check(map.layout.path_of("150", "east") != map.layout.path_of("150", "north"), "and the two exits have paths of their own")
	check(map.layout.path_of("160", "north") == null and map.layout.path_of("161", "south") == null,
		"Rooms that already meet by a level exit have no path laid by another")
	check(walker.step_way("160", "161", "east") == "east" and walker.path_record("160", "161", "east") == null
		and walker.step_way("161", "160", "west") == "west", "and the exit they meet by is a straight step")
	check(walker.step_way("160", "161", "north") == "east" and walker.step_way("161", "160", "south") == "west"
		and walker.path_record("160", "161", "east") == null,
		"The exit without a path of rooms that meet by another side is a straight step by that side: %s, %s" % [
			walker.step_way("160", "161", "north"), walker.step_way("161", "160", "south")])
	check(walker.step_way("160", "161") == "east" and walker.step_way("161", "160") == "west",
		"and so is a step no direction is known for")
	for walked: String in ["north", ""]:
		app.navigator.confirm_room("160", true)
		await settle_scene()
		app.navigator.confirm_room("161", false, -1, walked)
		check(app.actor.moving(), "The body walks from 160 to 161, walked '%s'" % walked)
		await frames(2)
	app.navigator.confirm_room("100", true)
	await settle_scene()
	check(walker.came_in_by("100", "101", "east") == "east" and walker.came_in_by("101", "100", "west") == "east"
		and walker.came_in_by("140", "141", "east") == "west", "The X comes into 101 by its east side, round the corner, and back "
		+ "into 100 by its east side, its named side; the W into 141 by its west side")
	for case: Array in [["X", "100"], ["X back", "101"], ["W", "140"], ["K", "120"]]:
		app.navigator.confirm_room(str(case[1]), true)
		await settle_scene()
		await check_walk(str(case[0]), str(case[1]), land)

	var gap: float = 0.0
	for n: int in range(200):
		var at := Vector2(-40.0 + n * 1.37, -20.0 + fmod(n * 7.3, 60.0))
		gap = maxf(gap, absf(land.at(at) - land.drawn_at(at)))
	check(gap < 0.01, "On a surface of one texel a cell the mesh between its vertices stands within %.4f of LandHeight.at()" % gap)

	check_deck_ends()

	print("Path walk smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
