# tier: fast
extends "res://tests/test_support.gd"

const EDGE: String = "lane:north|"
const MODULE := {"box": true, "look": "earth", "piece": "wall", "width": 1.0, "height": 1.0, "depth": 0.6}
const SIZES: Array[Vector3] = [Vector3(10.0, 1.65, 0.6), Vector3(16.0, 0.55, 0.6)]
const RAGGED_ENDS: Array[String] = ["res://assets/wallkits/numenorean/wall.glb",
	"res://assets/props/meshy-desolation-models/Ruin_Wall_Numenorean_Run.glb"]
const HEIGHT_ROWS: int = 40
const FOOT: float = 0.03
const CRACK: float = 0.004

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
	neighbouring_pieces_of_a_box_leave_no_gap()
	cuts_start_warm()
	box_cut_ahead_is_what_is_drawn()
	box_a_little_taller_than_the_module_is_stretched()
	wall_run_of_a_box_spans_the_box()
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

func neighbouring_pieces_of_a_box_leave_no_gap() -> void:
	for path: String in RAGGED_ENDS:
		for size: Vector3 in SIZES:
			var facts := {"box": true, "path": path, "width": 1.0, "height": 1.0, "depth": 0.6}
			var box := SideKitDraw.cut_box("kit:%s:box" % path.get_file().get_basename(), facts, size)
			var bounds := box.get_aabb()
			check(absf(bounds.size.x - size.x) < 0.05 and absf(bounds.size.y - size.y) < 0.05,
				"A box of %s keeps its length and height %s, drawn %s" % [path.get_file(), size, bounds.size])
			check(absf(bounds.position.z + bounds.end.z) < 0.05,
				"A box of %s stands on both sides of its line, drawn %s" % [path.get_file(), bounds])
			var faces := box.get_faces()
			var open := PackedStringArray()
			for row: int in HEIGHT_ROWS:
				var height := FOOT + (row + 0.5) * (size.y - 2.0 * FOOT) / HEIGHT_ROWS
				var gap := widest_gap(faces, height, size.x * 0.5 - 0.2)
				if gap > CRACK:
					open.append("%.2f m up: %.3f" % [height, gap])
			check(open.is_empty(), "No gap between neighbouring pieces of %s in a box %s: %s" % [path.get_file(), size, open])

func cuts_start_warm() -> void:
	var at: int = Time.get_ticks_usec()
	var warmed: Mesh = SideKitDraw.warm_cut()
	print("warm cut: %.1f ms" % ((Time.get_ticks_usec() - at) / 1000.0))
	check(warmed != null and warmed.get_surface_count() == 1 and warmed.get_aabb().size.is_equal_approx(Vector3(3.0, 2.5, 0.15)),
		"the cut is run through once before any worker cuts: %s" % [warmed.get_aabb() if warmed != null else AABB()])
	check(warmed != null and warmed.get_meta(FarLevels.MADE, false) == true and warmed.has_meta(WallPieces.MODEL_META),
		"the first cut goes through the far levels too, as a worker's does (godot#124010)")

func box_cut_ahead_is_what_is_drawn() -> void:
	for path: String in RAGGED_ENDS:
		var facts := {"box": true, "path": path, "width": 1.0, "height": 1.0, "depth": 0.6}
		var named := "kit:%s:box" % path.get_file().get_basename()
		var kits := SideKitDraw.new()
		kits.cut_ahead(named, facts, SIZES)
		check(kits.cut_warm, "the first cut ahead ran the cut through on the main thread")
		check(kits.cuts_done(true), "Every cut of %s is taken when waited for" % path.get_file())
		var module := kits.mesh_of(named, facts)
		check(module.get_faces().size() / 3 > 12, "The wall of a box kit is its module, never a six-faced block: %s" % path.get_file())
		for size: Vector3 in SIZES:
			var drawn := kits.box_of(named, facts, size)
			check(drawn != null and drawn != module and is_same(drawn, kits.box_of(named, facts, size)),
				"A box of %s cut ahead is kept and drawn" % path.get_file())
			check(drawn != null and absf(drawn.get_aabb().size.x - size.x) < 0.05 and absf(drawn.get_aabb().size.y - size.y) < 0.05,
				"A box of %s cut ahead has its length and height %s" % [path.get_file(), size])

func box_a_little_taller_than_the_module_is_stretched() -> void:
	for path: String in RAGGED_ENDS:
		var facts := {"box": true, "path": path, "width": 1.0, "height": 1.0, "depth": 0.6}
		var named := "kit:%s:box" % path.get_file().get_basename()
		var high := SideKitDraw.make_mesh(named, facts).get_aabb().size.y
		var whole := SideKitDraw.cut_box(named, facts, Vector3(10.0, high, 0.6))
		var taller := SideKitDraw.cut_box(named, facts, Vector3(10.0, high * 1.06, 0.6))
		check(absf(taller.get_aabb().size.y - high * 1.06) < 0.05,
			"A box of %s a little taller than its module has the box's height, drawn %s" % [path.get_file(), taller.get_aabb().size])
		check_eq(taller.get_faces().size(), whole.get_faces().size(),
			"A box of %s a little taller than its module is one stretched course, not a second course stacked on it" % path.get_file())

func wall_run_of_a_box_spans_the_box() -> void:
	var size := SIZES[0]
	var rows := PackedFloat32Array([size.x, 0.0, 0.0, 0.0, 0.0, size.y, 0.0, 0.0, 0.0, 0.0, size.z, 0.0])
	var runs := SideKitDraw.new().wall_runs({"kit:box": ["kit:box", [], 0, 1, rows, 0.0, Rect2(), true, MODULE]}, BoxSide.new(), false, false)
	check(runs.size() == 1 and runs[0].size.distance_to(size) < 0.01, "The wall run of a box is as long and tall as the box: %s" % [runs])

func widest_gap(faces: PackedVector3Array, height: float, half: float) -> float:
	var spans: Array[Vector2] = []
	for at: int in range(0, faces.size(), 3):
		var span := Vector2(INF, -INF)
		for side: int in 3:
			var from := faces[at + side]
			var to := faces[at + (side + 1) % 3]
			if (from.y - height) * (to.y - height) < 0.0:
				var x := lerpf(from.x, to.x, (height - from.y) / (to.y - from.y))
				span = Vector2(minf(span.x, x), maxf(span.y, x))
		if span.x <= span.y:
			spans.append(span)
	spans.sort()
	var reach := -half
	var widest: float = 0.0
	for span: Vector2 in spans:
		if span.x > reach and reach < half:
			widest = maxf(widest, minf(span.x, half) - reach)
		reach = maxf(reach, span.y)
	return maxf(widest, half - reach)
