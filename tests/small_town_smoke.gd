# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const COURSE: float = 0.3
const MOST_TRIANGLES: int = 22980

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
	BuildingIndex.new().configure(map, HouseKitCrown.wall_plans(), SideKitDraw.site_facts)
	var towns: Array[Dictionary] = []
	for row: Dictionary in map.layout.ground.land.surface.sockets:
		if TypedRead.flag(row, "settlement") and TypedRead.flag(row, "drawn"):
			towns.append(row)
	if towns.is_empty():
		skip("the bake at hand draws no settlement")
		return
	for row: Dictionary in towns:
		town_rules(map, row)
	end_test(1 if failed else 0)

func town_rules(map: MapCatalogue, row: Dictionary) -> void:
	var name := TypedRead.text(row, "id")
	var began := Time.get_ticks_msec()
	var town := SmallTown.new(map, row, HouseKitCrown.wall_plans())
	var made := town.form()
	var windows := town.panes().poses.size()
	var triangles := floori(made.vertices.size() / 3.0) + windows * 4
	print("%s: planned in %d ms, %d triangles, scale %.4f" % [name, Time.get_ticks_msec() - began, triangles, town.scale])
	check(town.scale > 0.0, "%s has rooms to draw" % name)
	var missing: Array[String] = []
	for anchor: String in BuildingIndex.resolved(map, "crowns"):
		var rooms := TypedRead.arr(TypedRead.dict(town.crowns, anchor), "rooms")
		if SpaceRead.within(map.layout, map.layout.frame_of(anchor), town.space) and map.layout.cell_of(anchor).z == 0 and not town.stands(TypedRead.dict(town.crowns, anchor)):
			missing.append("%s %s" % [anchor, rooms])
	check(missing.is_empty(), "%s draws every house of its streets: %s" % [name, missing])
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
	var half := town.rim.size * 0.5 * town.scale
	var outside := 0
	for vertex: Vector3 in made.vertices:
		if absf(vertex.x) > half.x + 0.05 and absf(vertex.z) > SmallTown.STREET * 0.5 * town.scale + 0.05 or absf(vertex.z) > half.y + 0.05:
			outside += 1
	check(outside == 0, "%s: only the gate roads leave the hedge (%d points)" % [name, outside])
	var node := SmallTown.stand(map, row)
	check(node != null and node.get_child_count() <= 2, "%s is two draws at most" % name)
	if node != null:
		check(triangles <= MOST_TRIANGLES, "%s costs no more than the five house models it replaced: %d" % [name, triangles])
		node.free()

func touches_alone(town: SmallTown, plot: SmallTown.Plot, point: Vector2) -> bool:
	for other: SmallTown.Plot in town.plots:
		if other != plot and other.kind != SmallTown.OPEN and other.rect.grow(SmallTown.APRON).has_point(point):
			return false
	return not town.roads.any(func(road: SmallTown.Road) -> bool: return road.rect.grow(SmallTown.FINEST).has_point(point))
