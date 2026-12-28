# tier: fast
extends "res://tests/test_support.gd"

const EDGE: String = "lane:north|"
const MODULE := {"box": true, "look": "earth", "piece": "wall", "width": 1.0, "height": 1.0, "depth": 0.6}
const SIZES: Array[Vector3] = [Vector3(10.0, 1.65, 0.6), Vector3(16.0, 0.55, 0.6)]

var failed: bool = false

class BoxSide extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [EDGE]
		edge_index = {EDGE: 0}
		closed = PackedByteArray([1])
		_walls = PackedInt32Array([-1])

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	box_piece_keeps_the_wall_module()
	print("Kit box piece smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func box_piece_keeps_the_wall_module() -> void:
	var town := MapCatalogue.new()
	town.index_room({"room_id": "lane", "server_id": "", "name": "lane", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CITY"]}, "exits": {}})
	BakedFixture.room_rows(town, {"lane": {"sky": BakedRooms.OPEN, "roads": {}}})
	town.layout.take_grounds({"lane": {"f": 0.0}})
	town.set_meta(BakedEdges.HELD, BakedEdges.new())
	town.set_meta(&"way_records", WayRecords.new())
	town.derived_set(BuildingIndex.PLANS, &"current", {"owners": {}, "sockets": {}, "finishes": {}, "courses": {}})
	var rows := PackedFloat32Array()
	for i: int in SIZES.size():
		var size := SIZES[i]
		rows.append_array(PackedFloat32Array([size.x, 0.0, 0.0, 0.0, 0.0, size.y, 0.0, 3.0 * i, 0.0, 0.0, size.z, 0.0]))
	var group: Array = ["kit:box", [], 0, SIZES.size(), rows, 0.0, Rect2(), true, MODULE]
	var tile := Node3D.new()
	SideKitDraw.new().build(BoxSide.new(), tile, {"groups": {EDGE: {"kit:box": group}}, "lines": {}, "locals": {}, "tile": Vector4i(1, 0, 0, 0)}, town)
	var drawn: Array[AABB] = []
	var triangles: int = 0
	var stretched: int = 0
	for layer: Node in tile.find_children("Side_*", "MultiMeshInstance3D", true, false):
		var multi := (layer as MultiMeshInstance3D).multimesh
		var poses := multi.buffer
		for at: int in range(0, poses.size(), 12):
			var pose := Transform3D(Basis(Vector3(poses[at], poses[at + 4], poses[at + 8]), Vector3(poses[at + 1], poses[at + 5], poses[at + 9]),
				Vector3(poses[at + 2], poses[at + 6], poses[at + 10])), Vector3(poses[at + 3], poses[at + 7], poses[at + 11]))
			drawn.append(pose * multi.mesh.get_aabb())
			stretched += 0 if pose.basis.get_scale().is_equal_approx(Vector3.ONE) else 1
		for surface: int in multi.mesh.get_surface_count():
			var arrays := GpuReadback.arrays(multi.mesh, surface)
			var order: Variant = arrays[Mesh.ARRAY_INDEX]
			var count: int = (order as PackedInt32Array).size() if order != null and not (order as PackedInt32Array).is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			triangles += count / 3
	check_eq(drawn.size(), SIZES.size(), "Each box is drawn once")
	for i: int in SIZES.size():
		var size := SIZES[i]
		var want := AABB(Vector3(-size.x * 0.5, 3.0 * i, -size.z * 0.5), size)
		check(drawn.any(func(box: AABB) -> bool: return box.position.distance_to(want.position) < 0.05 and box.end.distance_to(want.end) < 0.05),
			"A box fills its %s, drawn %s" % [size, drawn])
	check_eq(stretched, 0, "The wall's module is cut to the box, not stretched over it")
	check(triangles > 12 * SIZES.size(), "A box shows the wall's module, not six flat faces: %d triangles" % triangles)
	tile.free()
