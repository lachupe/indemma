# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const GEMS: String = "res://data/overlays/gems_hand.json"
const WALLED: String = "gem.fornost-town"
const BREE: String = "gem.bree"
const TRIANGLE_CEILING: int = 60000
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
	var row := walled_row()
	check(not row.is_empty(), "the hand row of %s is there" % WALLED)
	if row.is_empty():
		end_test(1)
		return
	check(GemSchema.gem_fault(row).is_empty(), "the row passes the schema: %s" % GemSchema.gem_fault(row))
	var space := TypedRead.text(row, "space")
	var ring := SmallRing.of(StringName(space))
	check(not TypedRead.arr(ring, "runs").is_empty(), "the ring of %s has runs" % space)
	var plans := HouseKitCrown.town_plans(map, StringName(space))
	var began := Time.get_ticks_msec()
	var town := SmallTown.new(map, row, plans)
	town.settle()
	var made := town.form()
	var far := floori(made.vertices.size() / 3.0)
	var triangles := far + floori(town.fine.vertices.size() / 3.0)
	print("%s: built in %d ms, %d triangles near without window marks, %d far" % [WALLED, Time.get_ticks_msec() - began, triangles, far])
	var houses := town.standing()
	print("%s: %d houses standing, %d roads, scale %.4f, %d triangles" % [WALLED, houses.size(), town.roads.size(), town.scale, triangles])
	check(not houses.is_empty(), "%s stands houses of its own rooms: %d" % [WALLED, houses.size()])
	check(town.mouths.is_empty() and (TypedRead.arr(ring, "gates").is_empty() or not town.roads.is_empty()), "a town with a drawn gate has a road to it and no mouth past the turf: %d roads, %d mouths" % [town.roads.size(), town.mouths.size()])
	check(triangles <= TRIANGLE_CEILING, "%s stays under %d triangles: %d" % [WALLED, TRIANGLE_CEILING, triangles])
	var without := SmallTown.new(map, row, plans)
	without.ring = {}
	without.settle()
	var bare := floori(without.form().vertices.size() / 3.0)
	print("ring and towers and gates: %d triangles, the rest %d" % [triangles - bare, bare])
	check(triangles > bare, "the ring draws something")
	var covered := TypedRead.arr(town.ring, "covered_ways")
	check(not town.covered_way("0", "0"), "no way joins a room to itself")
	for pair: Variant in covered:
		var ends: Array = TypedRead.arr_of(pair)
		check(town.covered_way(str(ends[0]), str(ends[1])) and town.covered_way(str(ends[1]), str(ends[0])), "a covered way is read the same from either room")
	var inside := Rect2((town.rim.position - town.heart) * town.scale, town.rim.size * town.scale).grow(0.05)
	var outside := 0
	for vertex: Vector3 in made.vertices:
		if vertex.y > SmallTown.LIFT + 0.001 and not inside.has_point(Vector2(vertex.x, vertex.z)):
			outside += 1
	check(outside == 0, "%s keeps all it draws inside its rim (%d points)" % [WALLED, outside])
	var node := SmallTown.stand(map, row)
	check(node != null and node.get_child_count() <= 3, "%s is three draws at most: the body, the fine detail, the window marks" % WALLED)
	if node != null:
		node.free()
	write_ply(made, "fornost-small.ply")
	var bree := walled_row(BREE)
	check(not bree.is_empty(), "the hand row of %s is there" % BREE)
	if not bree.is_empty():
		var bree_ring := SmallRing.of(StringName(TypedRead.text(bree, "space")))
		check(not TypedRead.arr(bree_ring, "runs").is_empty(), "Bree has the runs of its course")
		var bree_began := Time.get_ticks_msec()
		var bree_town := SmallTown.new(map, bree, HouseKitCrown.town_plans(map, StringName(TypedRead.text(bree, "space"))))
		bree_town.settle()
		var bree_form := bree_town.form()
		print("%s: built in %d ms, %d triangles far, %d fine, scale %.4f" % [BREE, Time.get_ticks_msec() - bree_began, floori(bree_form.vertices.size() / 3.0), floori(bree_town.fine.vertices.size() / 3.0), bree_town.scale])
		write_ply(bree_form, "bree-small.ply")
	end_test(1 if failed else 0)

func walled_row(wanted: String = WALLED) -> Dictionary:
	var doc := TypedRead.dict_of(JsonFile.fixed(GEMS))
	for gem: Variant in TypedRead.arr(doc, "gems"):
		var row := TypedRead.dict_of(gem).duplicate(true)
		if TypedRead.text(row, "id") != wanted:
			continue
		var enclosure := TypedRead.dict(row, "enclosure")
		var size: Array = TypedRead.arr(row, "size")
		var reach := TypedRead.num_of(size[0]) * 0.5 - TypedRead.num(enclosure, "inset")
		enclosure["lines"] = {"east": reach, "west": reach, "north": reach, "south": reach}
		enclosure["thick"] = 1.0
		enclosure["gates"] = []
		row["enclosure"] = enclosure
		return row
	return {}

func write_ply(made: SmallTown.Form, name: String) -> void:
	var out := OS.get_environment("SMALL_TOWN_OUT")
	if out.is_empty():
		return
	var file := FileAccess.open(out.path_join(name), FileAccess.WRITE)
	if file == null:
		return
	file.store_line("ply\nformat ascii 1.0\nelement vertex %d\nproperty float x\nproperty float y\nproperty float z\nproperty uchar red\nproperty uchar green\nproperty uchar blue" % made.vertices.size())
	file.store_line("element face %d\nproperty list uchar int vertex_indices\nend_header" % floori(made.vertices.size() / 3.0))
	for i: int in made.vertices.size():
		var colour := made.colours[i]
		file.store_line("%f %f %f %d %d %d" % [made.vertices[i].x, -made.vertices[i].z, made.vertices[i].y, colour.r8, colour.g8, colour.b8])
	for i: int in floori(made.vertices.size() / 3.0):
		file.store_line("3 %d %d %d" % [i * 3, i * 3 + 1, i * 3 + 2])
	file.close()
