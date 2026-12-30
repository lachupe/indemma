# tier: fast
extends "res://tests/test_support.gd"

const PlaceCover = preload("res://src/runtime/world/place_cover.gd")

var failed: bool = false

func run() -> void:
	spec_conversion_and_validation()
	flat_cut_alignment()
	unsupported_and_unmarked_rooms()
	basin_geometry_and_place_cover()
	print("Floor basin smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func sample_record() -> Dictionary:
	return {
		"at": [4.625, -4.625],
		"radius": [4.0, 4.0],
		"rim": 0.5,
		"shelf": 0.8,
		"water": -0.28,
		"depth": -0.85,
		"evidence": "test basin",
	}

func make_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({
		"room_id": id,
		"server_id": "",
		"name": "Room " + id,
		"attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": [terrain]},
		"exits": {},
	})

func make_floor_case(
	id: String,
	cell: Vector3i,
	terrain: String,
	dims: Vector2,
	patch: Dictionary,
	room_row: Dictionary = {},
	ground_row: Dictionary = {},
	scale_val: float = -1.0,
	mini_space: StringName = &""
) -> Dictionary:
	var map := MapCatalogue.new()
	make_room(map, id, cell, terrain)
	var row: Dictionary = {"floor_terrain": terrain, "water_terrain": terrain}
	row.merge(room_row, true)
	BakedFixture.room_rows(map, {id: row})
	BakedFixture.edge_rows(map, {})
	var ground: Dictionary = {"f": 0.0, "gt": GroundKinds.TYPES[terrain]}
	ground.merge(ground_row, true)
	map.layout.take_grounds({id: ground})
	map.layout.rects.sizes[id] = dims
	if scale_val >= 0.0:
		map.layout.rects.scales[id] = scale_val
	if mini_space != &"":
		map.layout.rects.realised[id] = mini_space
	var patches: Dictionary = {id: patch}
	var overlay := MapOverlay.new()
	overlay.looks = func(room_id: String) -> Dictionary: return patches.get(room_id, {})
	return {"map": map, "overlay": overlay}

func floor_of(case_data: Dictionary, id: String, forced_hole: Rect2 = Rect2()) -> RoomFloor:
	var rf := RoomFloor.new()
	rf.catalogue = case_data["map"]
	rf.overlay = case_data["overlay"]
	rf.id = id
	rf.knowledge = WayKnowledge.new()
	rf.read()
	if forced_hole.has_area():
		rf.down_hole = forced_hole
	rf.ground()
	return rf

func downward_faces(mesh: ArrayMesh) -> int:
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idxs: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bad: int = 0
	for i: int in range(0, idxs.size(), 3):
		var a: Vector3 = verts[idxs[i]]
		var b: Vector3 = verts[idxs[i + 1]]
		var c: Vector3 = verts[idxs[i + 2]]
		if (b - a).cross(c - a).y >= 0.0:
			bad += 1
	return bad

func spec_conversion_and_validation() -> void:
	var rec: Dictionary = sample_record()
	check(FloorBasinSpec.valid_record(rec), "Valid floor_basin record passes")
	var spec: Dictionary = FloorBasinSpec.of({"floor_basin": rec}, Vector2(2.0, 2.0))
	check(not spec.is_empty(), "Spec resolves for 2x2 room")
	check((spec["local_center"] as Vector2).is_equal_approx(Vector2(4.625, 4.625)), "local_center flips north to +Z once")
	check((spec["world_center"] as Vector2).is_equal_approx(Vector2(9.25, 9.25)), "world_center converts once to (+9.25, +9.25)")
	check((spec["water_radius"] as Vector2).is_equal_approx(Vector2(4.0, 4.0)), "water_radius stays world (4, 4)")
	check((spec["outer_radius"] as Vector2).is_equal_approx(Vector2(4.5, 4.5)), "outer_radius adds rim")
	check((spec["cut_rect"] as Rect2).is_equal_approx(Rect2(2.375, 2.375, 4.5, 4.5)), "cut_rect aligns to outer bevel ring in [-8,+8]")
	check(FloorBasinSpec.of({"floor_basin": rec}, Vector2(1.0, 1.0)).is_empty(), "Out-of-bounds basin rejected for 1x1 room")
	var bad: Dictionary = rec.duplicate()
	bad["water"] = 0.0
	check(not FloorBasinSpec.valid_record(bad), "Water >= 0 rejected")
	bad = rec.duplicate()
	bad["depth"] = -0.35
	check(not FloorBasinSpec.valid_record(bad), "Depth too close to water rejected")
	bad = rec.duplicate()
	bad["extra"] = true
	check(not FloorBasinSpec.valid_record(bad), "Extra key rejected")

func flat_cut_alignment() -> void:
	var spec: Dictionary = FloorBasinSpec.of({"floor_basin": sample_record()}, Vector2(2.0, 2.0))
	var cut_rect: Rect2 = spec["cut_rect"]
	var rects: Array[Rect2] = RoomFloor.floor_without([cut_rect])
	var arrays: Array = GroundProducer.flat_arrays(rects, 0.0, [cut_rect])
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idxs: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var lc: Vector2 = spec["local_center"]
	var lo: Vector2 = cut_rect.size * 0.5
	var inside_tris: int = 0
	for i: int in range(0, idxs.size(), 3):
		var mid: Vector3 = (verts[idxs[i]] + verts[idxs[i + 1]] + verts[idxs[i + 2]]) / 3.0
		var u: float = (mid.x - lc.x) / lo.x
		var v: float = (mid.z - lc.y) / lo.y
		if u * u + v * v < 0.98:
			inside_tris += 1
	check(inside_tris == 0, "No flat floor triangle overlaps basin bevel (%d)" % inside_tris)

func rejected(rf: RoomFloor) -> bool:
	return rf.metas["floor_basin"] == null and not rf.input.has("round_holes")

func unsupported_and_unmarked_rooms() -> void:
	var rec: Dictionary = sample_record()
	var valid_case: Dictionary = make_floor_case("66", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec})
	var valid_rf: RoomFloor = floor_of(valid_case, "66")
	var valid_holes: Array = valid_rf.input.get("round_holes", [])
	check(valid_rf.laid and valid_rf.metas["floor_basin"] != null and valid_holes == [Rect2(2.375, 2.375, 4.5, 4.5)], "Valid dry flat 2x2 room cuts floor_basin")

	var unmarked_case: Dictionary = make_floor_case("900", Vector3i(0, 0, 0), "CITY", Vector2(1.0, 1.0), {})
	var plain: RoomFloor = floor_of(unmarked_case, "900")
	check(rejected(plain), "Unmarked room has no round_holes or floor_basin meta")
	var view := MapRoomView.new()
	view.id = "900"
	check(FloorBasin.build(view, unmarked_case["map"]) == null, "FloorBasin returns null for unmarked room")
	view.free()

	var water_case: Dictionary = make_floor_case("901", Vector3i(0, 0, 0), "WATER", Vector2(2.0, 2.0), {"floor_basin": rec})
	check(rejected(floor_of(water_case, "901")), "Water room rejects floor_basin before cutting")

	var relief_vals := PackedFloat32Array([0.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var relief_case: Dictionary = make_floor_case("902", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec}, {}, {"rl": relief_vals})
	check(rejected(floor_of(relief_case, "902")), "Relief room rejects floor_basin before cutting")

	var bridge_case: Dictionary = make_floor_case("903", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec}, {"bridge": true})
	check(rejected(floor_of(bridge_case, "903")), "Bridge room rejects floor_basin before cutting")

	var surfaced_case: Dictionary = make_floor_case("904", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec}, {}, {"S": true})
	check(rejected(floor_of(surfaced_case, "904")), "Surfaced room rejects floor_basin before cutting")

	var mini_case: Dictionary = make_floor_case("905", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec}, {}, {}, -1.0, &"mini")
	check(rejected(floor_of(mini_case, "905")), "Miniature room rejects floor_basin before cutting")

	var open_water_case: Dictionary = make_floor_case("906", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec, "open_over_water": true})
	check(rejected(floor_of(open_water_case, "906")), "open_over_water room rejects floor_basin before cutting")

	var shrunk_case: Dictionary = make_floor_case("907", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec}, {}, {}, 0.5)
	check(rejected(floor_of(shrunk_case, "907")), "Shrunk room rejects floor_basin before cutting")

	var overlap_case: Dictionary = make_floor_case("908", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec})
	check(rejected(floor_of(overlap_case, "908", Rect2(4.0, 4.0, 2.0, 2.0))), "Overlapping down_hole rejects floor_basin before cutting")

	var clear_case: Dictionary = make_floor_case("909", Vector3i(0, 0, 0), "CITY", Vector2(2.0, 2.0), {"floor_basin": rec})
	var clear_rf: RoomFloor = floor_of(clear_case, "909", Rect2(-6.0, -6.0, 2.0, 2.0))
	check(clear_rf.metas["floor_basin"] != null and clear_rf.input.get("round_holes", []) == [Rect2(2.375, 2.375, 4.5, 4.5)], "Non-overlapping down_hole keeps floor_basin")

func basin_geometry_and_place_cover() -> void:
	var spec: Dictionary = FloorBasinSpec.of({"floor_basin": sample_record()}, Vector2(2.0, 2.0))
	var map := MapCatalogue.new()
	make_room(map, "66", Vector3i(2, 3, 0), "CITY")
	make_room(map, "68", Vector3i(0, -1, 0), "CITY")
	map.layout.rects.sizes["66"] = Vector2(2.0, 2.0)
	map.layout.rects.sizes["68"] = Vector2(2.0, 2.0)

	var view := MapRoomView.new()
	view.id = "66"
	view.shape_back = RectIndex.shape_back(Vector2(2.0, 2.0))
	view.set_meta("floor_basin", spec)
	var built: Node3D = FloorBasin.build(view, map)
	check(built != null, "FloorBasin builds root node")
	var mat1: ShaderMaterial = null
	if built != null:
		var stone := built.get_node_or_null(FloorBasin.STONE_NAME) as MeshInstance3D
		var water := built.get_node_or_null(FloorBasin.WATER_NAME) as MeshInstance3D
		check(stone != null and stone.mesh != null, "FloorBasinStone mesh built")
		check(water != null and water.mesh != null, "FloorBasinWater mesh built")
		if stone != null and stone.mesh != null:
			check(stone.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Stone disables shadows")
			var smat := stone.material_override as StandardMaterial3D
			check(smat != null and smat.vertex_color_use_as_albedo and smat.vertex_color_is_srgb, "Stone uses cached sRGB vertex-colour material")
			var s_mesh := stone.mesh as ArrayMesh
			var s_arr: Array = s_mesh.surface_get_arrays(0)
			var s_pts: PackedVector3Array = s_arr[Mesh.ARRAY_VERTEX]
			var s_nrm: PackedVector3Array = s_arr[Mesh.ARRAY_NORMAL]
			var outer_ok: int = 0
			var bad_norm: int = 0
			for i: int in range(s_pts.size()):
				var p: Vector3 = s_pts[i]
				if absf(p.y) < 0.001 and absf(Vector2(p.x, p.z).length() - 4.5) < 0.01:
					outer_ok += 1
				if s_nrm[i].y <= 0.0:
					bad_norm += 1
			var s_down: int = downward_faces(s_mesh)
			check(outer_ok == GroundProducer.ROUND_SIDES and bad_norm == 0 and s_down == 0, "Outer ring matches 4.5m cut, normals and winding face up (%d, %d, %d)" % [outer_ok, bad_norm, s_down])
		if water != null and water.mesh != null:
			check(water.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Water disables shadows")
			var w_mesh := water.mesh as ArrayMesh
			var w_arr: Array = w_mesh.surface_get_arrays(0)
			var w_pts: PackedVector3Array = w_arr[Mesh.ARRAY_VERTEX]
			var max_r: float = 0.0
			var y_bad: int = 0
			for p: Vector3 in w_pts:
				max_r = maxf(max_r, Vector2(p.x, p.z).length())
				if absf(p.y - (-0.28)) > 0.001:
					y_bad += 1
			var w_down: int = downward_faces(w_mesh)
			check(absf(max_r - 3.97) < 0.01 and y_bad == 0 and w_down == 0, "Water disc sits at y=-0.28 r=3.97 facing up (%.3f, %d, %d)" % [max_r, y_bad, w_down])
			mat1 = water.material_override as ShaderMaterial
			check(mat1 != null and WaterShaders.is_surface_shader(mat1.shader), "Water uses WaterShaders surface shader")
			if mat1 != null:
				var origin1: Vector2 = mat1.get_shader_parameter(&"map_origin")
				var tint1: Variant = mat1.get_shader_parameter(&"tint")
				check(origin1.is_equal_approx(Vector2(41.25, -38.75)), "Water map_origin negates layout Y (%s)" % str(origin1))
				check(tint1 is Vector3 and (tint1 as Vector3).is_equal_approx(Vector3(0.14, 0.24, 0.28)), "Water tint passes Vector3 (%s)" % str(tint1))

	var view2 := MapRoomView.new()
	view2.id = "68"
	view2.shape_back = RectIndex.shape_back(Vector2(2.0, 2.0))
	view2.set_meta("floor_basin", spec)
	var built2: Node3D = FloorBasin.build(view2, map)
	if built2 != null and mat1 != null:
		var water2 := built2.get_node_or_null(FloorBasin.WATER_NAME) as MeshInstance3D
		var mat2 := water2.material_override as ShaderMaterial if water2 != null else null
		var origin2: Vector2 = mat2.get_shader_parameter(&"map_origin") if mat2 != null else Vector2.ZERO
		check(mat2 != null and mat1 != mat2 and mat1.get_shader_parameter(&"map_origin") != origin2 and origin2.is_equal_approx(Vector2(9.25, 25.25)), "Two built basins own distinct water materials and origins")
	view.free()
	view2.free()

	var tiny_rec: Dictionary = {"at": [0.0, 0.0], "radius": [0.1, 0.1], "rim": 0.1, "shelf": 0.0, "water": -0.2, "depth": -0.5, "evidence": "tiny"}
	var tiny_spec: Dictionary = FloorBasinSpec.of({"floor_basin": tiny_rec}, Vector2(1.0, 1.0))
	check(not tiny_spec.is_empty(), "Tiny valid basin resolves")
	if not tiny_spec.is_empty():
		var tiny_stone_down: int = downward_faces(FloorBasin.stone_mesh(tiny_spec))
		var tiny_water_down: int = downward_faces(FloorBasin.water_mesh(tiny_spec))
		check(tiny_stone_down == 0 and tiny_water_down == 0, "Tiny basin rings stay monotonic with no inverted faces (%d, %d)" % [tiny_stone_down, tiny_water_down])

	var cover_map := MapCatalogue.new()
	make_room(cover_map, "66", Vector3i(0, 0, 0), "CITY")
	make_room(cover_map, "67", Vector3i(1, 0, 0), "CITY")
	BakedFixture.room_rows(cover_map, {"66": {"water_terrain": "CITY"}, "67": {"water_terrain": "CITY"}})
	var overlay := MapOverlay.new()
	overlay.data["rooms"]["66"] = {"ground_cover": {"family": "puddle", "kind": "pool", "origin": "reading"}, "floor_basin": sample_record()}
	overlay.data["rooms"]["67"] = {"ground_cover": {"family": "puddle", "kind": "pool", "origin": "reading"}}
	var entries: Dictionary = PlaceCover.entries_of(cover_map, overlay)
	check(not entries.has("66") and entries.has("67"), "PlaceCover suppresses 66 puddle while keeping 67")
