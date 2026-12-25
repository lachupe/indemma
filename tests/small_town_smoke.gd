# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const COURSE: float = 0.3
const REST_LINES: float = 1080.0
const REST_UNITS: float = 20.0
const REST_PITCH: float = 0.8
const LEAST_PIXELS: float = 4.0
const PLAN_SECONDS: float = 60.0
const GATE_MEET: float = 1.0

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		skip("no map")
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	var map: MapCatalogue = laid.catalogue
	BuildingIndex.new().configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	every_plot_stands(map)
	drawable_by_its_plans(map)
	var towns: Array[Dictionary] = []
	for row: Dictionary in map.layout.ground.land.surface.sockets:
		if TypedRead.flag(row, "settlement") and TypedRead.flag(row, "drawn"):
			towns.append(row)
	if towns.is_empty():
		skip("the bake at hand draws no settlement")
		return
	for row: Dictionary in towns:
		town_rules(map, row)
		entry_meets_gate(map, row)
		await through_gem_stand(map, row)
		await late_arrival(map, row)
		quit_unfinished(map, row)
	end_test(1 if failed else 0)

func drawable_by_its_plans(map: MapCatalogue) -> void:
	check(not SmallTown.drawable(map, {"id": "gem.nowhere", "space": "space:nowhere"}), "a space with no crown and no plot design is not drawable")
	var seen: Dictionary[String, bool] = {}
	for plot: Variant in BakedEdges.plots_on(map):
		var rooms := TypedRead.arr(TypedRead.dict_of(plot), "rooms")
		if rooms.is_empty() or not map.room_table.has(str(rooms[0])):
			continue
		var frame := str(map.layout.frame_of(str(rooms[0])))
		if frame == str(MapLayout.WORLD) or seen.has(frame):
			continue
		seen[frame] = true
		var plans := HouseKitCrown.town_plans(map, StringName(frame))
		var small := plans.values().any(func(plan: Dictionary) -> bool: return not TypedRead.arr(TypedRead.dict(plan, "small"), "faces").is_empty())
		check(SmallTown.drawable(map, {"id": "gem.made " + frame, "space": frame}) == small, "%s is drawable exactly when its crowns or plot designs have small forms" % frame)

func every_plot_stands(map: MapCatalogue) -> void:
	var accepted := BuildingIndex.resolved(map, "crowns")
	var owners := BuildingIndex.resolved(map, "owners")
	var plots := BakedEdges.plots_on(map)
	var refused: Array[String] = []
	for row: Variant in plots:
		var rooms := TypedRead.arr(TypedRead.dict_of(row), "rooms")
		if not accepted.has(rooms[0]) or not rooms.all(func(room: Variant) -> bool: return owners.get(room) == rooms[0]):
			refused.append(str(rooms[0]))
	print("plot houses: %d, refused: %d" % [plots.size(), refused.size()])
	check(not plots.is_empty() or not BakedEdges.plans_plots(map), "a world whose bake plans plot houses has some")
	check(refused.is_empty(), "every house the bake plans on its plot stands: refused %s" % [refused])
	var plans := HouseKitCrown.wall_plans(map)
	var left := BuildingIndex.refused(map, plans, BuildingIndex.in_use(map))
	check(left.is_empty(), "every planned house stands, one on more than one cell too: refused %s" % [left])

func town_rules(map: MapCatalogue, row: Dictionary) -> void:
	var name := TypedRead.text(row, "id")
	var began := Time.get_ticks_msec()
	var crowns := HouseKitCrown.town_plans(map, TypedRead.text(row, "space"))
	check(SmallTown.drawable(map, row), "%s has the crowns of its own space" % name)
	var town := SmallTown.new(map, row, crowns)
	town.settle()
	var made := town.form()
	var windows := town.panes().poses.size()
	var far := floori(made.vertices.size() / 3.0)
	var triangles := far + floori(town.fine.vertices.size() / 3.0) + windows * 4
	print("%s: planned in %d ms, %d triangles near, %d far, scale %.4f" % [name, Time.get_ticks_msec() - began, triangles, far, town.scale])
	check(far < triangles, "%s: the far step leaves out the window marks and the fine ring work" % name)
	check(town.scale > 0.0, "%s has rooms to draw" % name)
	drawn_once(map, town, crowns, name)
	var xs := town.lines(0)
	var zs := town.lines(1)
	var tall := town.heights(xs, zs)
	var off: Array[String] = []
	for plot: SmallTown.Plot in town.plots:
		if plot.kind != SmallTown.HOUSE:
			continue
		var cols := SmallTown.span(xs, plot.rect.position.x - SmallTown.FINEST, plot.rect.end.x + SmallTown.FINEST)
		var rows := SmallTown.span(zs, plot.rect.position.y - SmallTown.FINEST, plot.rect.end.y + SmallTown.FINEST)
		for j: int in range(rows.x, rows.y + 1):
			for i: int in range(cols.x, cols.y + 1):
				if absf(tall[j * xs.size() + i] - town.stand_at(plot.floor)) > COURSE * town.scale * SmallTown.STEEP and touches_alone(town, plot, Vector2(xs[i], zs[j])):
					off.append("%s at %.1f, %.1f" % [plot.id, xs[i], zs[j]])
	check(off.is_empty(), "%s: the ground meets every house within a course: %s" % [name, off.slice(0, 8)])
	var inside := Rect2((town.rim.position - town.heart) * town.scale, town.rim.size * town.scale).grow(0.05)
	var outside := 0
	for vertex: Vector3 in made.vertices:
		if vertex.y > SmallTown.LIFT + 0.001 and not inside.has_point(Vector2(vertex.x, vertex.z)):
			outside += 1
	check(outside == 0, "%s: nothing but the level roads at its gates leaves the hedge (%d points)" % [name, outside])
	var lines := TypedRead.dict(TypedRead.dict(row, "enclosure"), "lines")
	var ring := Rect2(-TypedRead.num(lines, "west"), -TypedRead.num(lines, "north"), 0, 0).expand(Vector2(TypedRead.num(lines, "east"), TypedRead.num(lines, "south")))
	check(ring.encloses(inside), "%s stands inside the hedge the bake laid: %s in %s" % [name, inside, ring])
	var node := SmallTown.stand(map, row)
	check(node != null and node.get_child_count() <= 3, "%s is three draws at most: the body, the fine detail, the window marks" % name)
	if node != null:
		var pixels := inside.get_area() * pow(REST_LINES / REST_UNITS, 2.0) * sin(REST_PITCH)
		check(triangles * LEAST_PIXELS <= pixels, "%s: a triangle covers %.0f pixels or more at the resting view: %d in %d" % [name, LEAST_PIXELS, triangles, int(pixels)])
		node.free()

func entry_meets_gate(map: MapCatalogue, row: Dictionary) -> void:
	var name := TypedRead.text(row, "id")
	var town := SmallTown.new(map, row, HouseKitCrown.town_plans(map, TypedRead.text(row, "space")))
	town.settle()
	var enclosure := TypedRead.dict(row, "enclosure")
	var ends: Array[Vector2] = []
	for road: SmallTown.Road in town.roads:
		ends.append(road.points[0])
		ends.append(road.points[road.points.size() - 1])
	var sides: Dictionary[String, bool] = {}
	for gate: Variant in TypedRead.arr(town.ring, "gates"):
		sides[TypedRead.text(TypedRead.dict_of(gate), "side")] = true
	for bed: Variant in TypedRead.arr(enclosure, "gates"):
		var way := TypedRead.dict_of(bed)
		var door := town.bed_door(way)
		var reached := INF
		for end: Vector2 in ends:
			reached = minf(reached, end.distance_to(door))
		var gated := sides.has(TypedRead.text(way, "side"))
		print("%s: the bed's door for %s at %s: a gate stands on its side %s, nearest road end %.1f" % [name, TypedRead.text(way, "room"), door, gated, reached])
		check(not gated or reached <= GATE_MEET, "%s: the road from the bed's door for %s runs to the drawn gate of its side: %.1f off" % [name, TypedRead.text(way, "room"), reached])

func through_gem_stand(map: MapCatalogue, row: Dictionary) -> void:
	var name := TypedRead.text(row, "id")
	var draws: Array[Callable] = []
	var view := waiting_room(draws)
	view.id = GemStand.carrier(row)
	var stood: Node3D = GemStand.stand(view, map)
	check(stood != null, "%s stands through GemStand whatever its row holds (parts %d, piece '%s')" % [name, TypedRead.arr(row, "parts").size(), GemStand.piece_of(row)])
	check(GemStand.fronts(map.layout, TypedRead.text(row, "space")), "%s is the front of its space" % name)
	if stood == null:
		view.free()
		return
	var holder := stood.get_node_or_null("Settlement") as Node3D
	check(holder != null, "%s: the gem holds its Settlement" % name)
	if holder != null:
		var plan := SmallTown.plan_of(map, row)
		var ready: bool = await await_frames_until(plan.ready, PLAN_SECONDS)
		check(ready, "%s: its plan ends in time" % name)
		for draw: Callable in draws:
			draw.call(view)
		check(holder.get_child_count() > 0, "%s: the Settlement holds its meshes" % name)
	view.free()

func drawn_once(map: MapCatalogue, town: SmallTown, crowns: Dictionary, name: String) -> void:
	var houses := town.standing()
	var homes: Dictionary[String, bool] = {}
	for plot: SmallTown.Plot in town.plots:
		if plot.kind == SmallTown.HOME:
			homes[plot.id] = true
	var wrong: Array[String] = []
	var owned: Dictionary[String, bool] = {}
	var accepted := BuildingIndex.resolved(map, "crowns")
	for anchor: String in crowns:
		for room: String in TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms"):
			if owned.has(room):
				wrong.append("%s in two crowns" % room)
			owned[room] = true
			if not SpaceRead.within(map.layout, map.layout.frame_of(room), town.space) or map.layout.cell_of(room).z != 0 or not accepted.has(anchor) or (town.grow > 1.0 and not town.held.has(room)):
				continue
			if upstairs(map.layout, town.space, crowns, room):
				if houses.has(room):
					wrong.append("%s: an upper storey stands beside its house" % room)
				continue
			if int(homes.has(room)) + int(houses.get(room, "") == anchor) != 1:
				wrong.append("%s: a home %s, a house of %s" % [room, homes.has(room), houses.get(room, "none")])
	for room: String in SpaceRead.members_of(map.layout, town.space):
		if map.layout.cell_of(room).z == 0 and not BuildingIndex.hillside_ways(map, room).is_empty() and not homes.has(room) and not (town.grow > 1.0 and not town.held.has(room)):
			wrong.append("%s: a hillside home not drawn" % room)
	check(wrong.is_empty(), "%s draws every crown and every home once: %s" % [name, wrong])

func upstairs(layout: MapLayout, space: StringName, crowns: Dictionary, room: String) -> bool:
	var tall := RectIndex.room_transform(layout, room, space).origin.y
	for anchor: String in crowns:
		for below: String in TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms"):
			if below == room or not layout.room_table.has(below) or layout.frame_of(below) != layout.frame_of(room) or layout.cell_of(below) != layout.cell_of(room):
				continue
			if RectIndex.room_transform(layout, below, space).origin.y < tall:
				return true
	return false

func touches_alone(town: SmallTown, plot: SmallTown.Plot, point: Vector2) -> bool:
	for other: SmallTown.Plot in town.plots:
		if other != plot and other.kind != SmallTown.OPEN and other.rect.grow(SmallTown.APRON).has_point(point):
			return false
	return not town.roads.any(func(road: SmallTown.Road) -> bool: return road.rect.grow(SmallTown.FINEST).has_point(point))

func late_arrival(map: MapCatalogue, row: Dictionary) -> void:
	var name := TypedRead.text(row, "id")
	var asked := row.duplicate()
	asked["id"] = name + " late"
	var draws: Array[Callable] = []
	var left := waiting_room(draws)
	var stayed := waiting_room(draws)
	left.add_child(SmallTown.stand(map, asked, left))
	var holder := SmallTown.stand(map, asked, stayed)
	stayed.add_child(holder)
	check(holder.get_child_count() == 0 and draws.is_empty(), "%s stands empty until its plan is ready" % name)
	left.free()
	var plan := SmallTown.plan_of(map, asked)
	var ready: bool = await await_frames_until(plan.ready, PLAN_SECONDS)
	check(ready and draws.size() == 2, "%s: the plan ends though a room that asked for it is gone, and answers each once (%d)" % [name, draws.size()])
	var filled: Array = draws.map(func(draw: Callable) -> bool: return draw.call(stayed))
	check(filled == [false, true], "%s is drawn for the room that stayed and not for the one that is gone: %s" % [name, filled])
	var parts := holder.get_child_count()
	check(parts > 0, "%s stands in the room that waited" % name)
	check(draws.all(func(draw: Callable) -> bool: return not draw.call(stayed)) and holder.get_child_count() == parts, "%s is drawn once however often it arrives" % name)
	stayed.free()

func quit_unfinished(map: MapCatalogue, row: Dictionary) -> void:
	var asked := row.duplicate()
	asked["id"] = TypedRead.text(row, "id") + " at quit"
	var plan := SmallTown.plan_of(map, asked)
	plan.start()
	var task := plan.task
	Workers.end_all()
	check(Workers.was_waited(task), "a plan unfinished at the quit is collected by it")
	plan.finish()

func waiting_room(draws: Array[Callable]) -> MapRoomView:
	var room := MapRoomView.new()
	room.queue_prop = func(draw: Callable) -> void: draws.append(draw)
	return room
