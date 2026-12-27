# tier: parked
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const COURSE: float = 0.3
const REST_LINES: float = 1080.0
const REST_UNITS: float = 20.0
const REST_PITCH: float = 0.8
const LEAST_PIXELS: float = 4.0
const PLAN_SECONDS: float = 60.0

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
	var index := BuildingIndex.new()
	index.configure(map, HouseKitCrown.wall_plans(map), SideKitDraw.site_facts)
	sorcerer_lid(map, laid.overlay, index)
	sorcerer_rail(map)
	clay_crown_from_street(map, laid.overlay, index)
	shaded_stone_windows(map)
	every_plot_stands(map)
	var towns: Array[Dictionary] = []
	for row: Dictionary in map.layout.ground.land.surface.sockets:
		if TypedRead.flag(row, "settlement") and TypedRead.flag(row, "drawn"):
			towns.append(row)
	if towns.is_empty():
		skip("the bake at hand draws no settlement")
		return
	for row: Dictionary in towns:
		town_rules(map, row)
		await late_arrival(map, row)
		quit_unfinished(map, row)
	end_test(1 if failed else 0)

func sorcerer_lid(map: MapCatalogue, overlay: MapOverlay, index: BuildingIndex) -> void:
	var key := index.key_held("117694")
	var house := index.building(key)
	check(not house.is_empty() and index.key_held("117695") == key, "The balcony and tower share a building")
	if house.is_empty():
		return
	var ground := RectIndex.authored_cell(map.layout, "117694").z
	var frame := map.layout.frame_of("117694")
	var peak := NAN
	for step: int in [0, 1, 0]:
		var cluster := BuildingIndex.on_level(house, ground + step, ground + step, map.layout)
		check(TypedRead.text(cluster, "anchor") == "117694", "The tower stays seated on the hall on both floors")
		if cluster.is_empty():
			return
		var roof := MapRoof.new()
		roof.map_catalogue = map
		roof.map_overlay = overlay
		roof.transform = LidPlacement.of_house(map, cluster, frame, Vector3i.ZERO)
		roof.build(cluster, {})
		check(roof.labels.has("HouseKitCrown") and roof.extent.end.y > 20.0, "Both floors draw the authored spire")
		check(roof.holds("117694") and roof.holds("117695") and not roof.holds("117668"), "Entering either floor cuts away the same lid")
		roof.take_off(roof.holds("117694" if step == 0 else "117695"))
		check(not roof.visible, "The lid lifts when standing in the tower")
		roof.take_off(roof.holds("117668"))
		check(roof.visible, "The garden sees the lid again")
		var height := (roof.transform * roof.extent).end.y
		if is_nan(peak):
			peak = height
		check(is_equal_approx(peak, height), "Going upstairs and back keeps the spire at one elevation")
		roof.free()

func sorcerer_rail(map: MapCatalogue) -> void:
	var edge := "117695:west|"
	var pieces := SidePieces.of(BakedEdges.of(map))
	var chunks := SideChunks.new()
	if pieces == null or not chunks.read(MapBake.in_map(map, SideChunks.FILE)):
		check(false, "The balcony has baked sides")
		return
	var draw := SideDraw.new()
	draw.take_pieces(pieces)
	var kits := SideKitDraw.new()
	kits.here = "117695"
	var rails := 0
	var floor_y := SpaceRead.floor_in_frame(map.layout, kits.here, map.layout.frame_of(kits.here))
	for tile: Vector4i in pieces.tiles_of_room(kits.here):
		var key := tile
		key.x = chunks.frames.find(pieces.frames[tile.x])
		var decoded := SideChunks.decode(chunks.blob(key))
		if decoded.is_empty() or not decoded["edges"].has(edge):
			continue
		var indices := PackedInt32Array()
		for name: String in decoded["edges"]:
			indices.append(pieces.edge_index.get(name, -1))
		decoded["game_edges"] = indices
		decoded["drawn"] = PackedStringArray()
		decoded["count"] = 0
		var prepared := draw.kit_prepared(SideDraw.pose_chunk(decoded, pieces, {}, {}))
		var groups := TypedRead.dict(prepared["groups"], edge)
		if groups.is_empty():
			continue
		prepared["groups"] = {edge: groups}
		prepared["tile"] = tile
		var root_node := Node3D.new()
		kits.build(pieces, root_node, prepared, map)
		for holder: Node3D in root_node.get_children():
			check(not holder.has_node("HousePanels"), "The west rail has no full-height wall")
			for layer: Node in holder.find_children("Side_*balustrade*", "MultiMeshInstance3D", true, false):
				var multi := (layer as MultiMeshInstance3D).multimesh
				rails += multi.instance_count
				check(holder.visible, "The wooden rail appears on entry")
				for group: Array in groups.values():
					if not str(group[0]).contains("balustrade"):
						continue
					for pose: Transform3D in SideKitDraw.poses_of(group[4]):
						var high := (pose * multi.mesh.get_aabb()).end.y + tile.y * Grid.LEVEL_HEIGHT - floor_y
						check(high > 0.5 and high < 1.65, "The rail stands below eye level on the occupied balcony")
		root_node.free()
	draw.free()
	check(rails > 0, "The west edge draws the baked balustrade on entry")

func clay_crown_from_street(map: MapCatalogue, overlay: MapOverlay, index: BuildingIndex) -> void:
	var crowns := BuildingIndex.resolved(map, "crowns")
	var plan := TypedRead.dict(crowns, "117696")
	check(TypedRead.flag(plan, "hillside_crown"), "The red clay smial's authored crown fits")
	var cluster := index.building(index.key_of("117696"))
	var facts := TypedRead.dict(cluster, "roof")
	check(not cluster.is_empty() and not TypedRead.flag(facts, "smial") and not TypedRead.flag(facts, "wall_entrances"), "The authored cap stands instead of the turf lid")
	if cluster.is_empty():
		return
	check(TypedRead.arr(BuildingIndex.resolved(map, "sights"), "117696").has("117672"), "The clay dome is in the view from its south street")
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.map_overlay = overlay
	roof.build(cluster, {})
	check(roof.labels.has("HouseKitCrown") and not roof.labels.has("Turf") and not roof.dug_in, "Roof dispatch draws the clay crown and no turf")
	check(roof.extent.end.y > 8.0, "The drawn crown reaches above the high dome")
	roof.free()
	var next := index.building(index.key_of("117697"))
	check(TypedRead.flag(TypedRead.dict(next, "roof"), "smial"), "The adjacent hobbit hole keeps its turf roof")

func shaded_stone_windows(map: MapCatalogue) -> void:
	var plan := TypedRead.dict(BuildingIndex.resolved(map, "crowns"), "117681")
	var windows := BuildingIndex.ground_windows(plan, [0, 0])
	for side: int in Grid.SIDES.size():
		var expected: int = 2 if Grid.SIDES[side] in ["east", "west"] else 0
		var panes := TypedRead.arr(windows, side)
		check_eq(panes.size(), expected, "Shaded Stone Building has the named windows on " + Grid.SIDES[side])
		for pane: Rect2 in panes:
			check(pane.position.y >= 2.6 and pane.end.y <= 3.8 and pane.size.x <= 0.9 and pane.size.y <= 1.0, "The four small windows stand near the top of the stone wall")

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
	var crowns := HouseKitCrown.town_crowns(TypedRead.text(row, "space"))
	check(SmallTown.drawable(row), "%s has the crowns of its own space" % name)
	var town := SmallTown.new(map, row, crowns)
	town.settle()
	var made := town.form()
	var windows := town.panes().poses.size()
	var triangles := floori(made.vertices.size() / 3.0) + windows * 4
	print("%s: planned in %d ms, %d triangles, scale %.4f" % [name, Time.get_ticks_msec() - began, triangles, town.scale])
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
	check(node != null and node.get_child_count() <= 2, "%s is two draws at most" % name)
	if node != null:
		var pixels := inside.get_area() * pow(REST_LINES / REST_UNITS, 2.0) * sin(REST_PITCH)
		check(triangles * LEAST_PIXELS <= pixels, "%s: a triangle covers %.0f pixels or more at the resting view: %d in %d" % [name, LEAST_PIXELS, triangles, int(pixels)])
		node.free()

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
			if not SpaceRead.within(map.layout, map.layout.frame_of(room), town.space) or map.layout.cell_of(room).z != 0 or not accepted.has(anchor):
				continue
			if upstairs(map.layout, town.space, crowns, room):
				if houses.has(room):
					wrong.append("%s: an upper storey stands beside its house" % room)
				continue
			if int(homes.has(room)) + int(houses.get(room, "") == anchor) != 1:
				wrong.append("%s: a home %s, a house of %s" % [room, homes.has(room), houses.get(room, "none")])
	for room: String in SpaceRead.members_of(map.layout, town.space):
		var plan := TypedRead.dict(crowns, room)
		if map.layout.cell_of(room).z == 0 and not BuildingIndex.hillside_ways(map, room).is_empty() and not TypedRead.flag(plan, "hillside_crown") and not homes.has(room):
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
