# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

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

func unsupported_and_unmarked_rooms() -> void:
	var map := MapCatalogue.new()
	map.index_room({"id": "900", "name": "Plain", "terrain": "CITY", "description": "Stone.", "sundeath": "", "position": [0, 0, 0], "exits": {}})
	var empty_overlay := MapOverlay.new()
	var plain: RoomFloor = RoomFloor.of(map, empty_overlay, "900", DiscoveryPolicy.of(map))
	check(not plain.input.has("round_holes") and plain.metas["floor_basin"] == null, "Unmarked room has no round_holes or floor_basin meta")
	var view := MapRoomView.new()
	view.id = "900"
	check(FloorBasin.build(view, map) == null, "FloorBasin returns null for unmarked room")
	view.free()
	var water_map := MapCatalogue.new()
	water_map.index_room({"id": "901", "name": "Water", "terrain": "WATER", "description": "Water.", "sundeath": "", "position": [0, 0, 0], "exits": {}})
	var basin_overlay := MapOverlay.new()
	basin_overlay.data["rooms"]["901"] = {"floor_basin": sample_record()}
	var wet: RoomFloor = RoomFloor.of(water_map, basin_overlay, "901", DiscoveryPolicy.of(water_map))
	check(wet.metas["floor_basin"] == null and not wet.input.has("round_holes"), "Water room rejects floor_basin before cutting")

func basin_geometry_and_place_cover() -> void:
	var spec: Dictionary = FloorBasinSpec.of({"floor_basin": sample_record()}, Vector2(2.0, 2.0))
	var view := MapRoomView.new()
	view.id = "66"
	view.shape_back = RectIndex.shape_back(Vector2(2.0, 2.0))
	view.set_meta("floor_basin", spec)
	var built: Node3D = FloorBasin.build(view, null)
	check(built != null, "FloorBasin builds root node")
	if built != null:
		var stone := built.get_node_or_null(FloorBasin.STONE_NAME) as MeshInstance3D
		var water := built.get_node_or_null(FloorBasin.WATER_NAME) as MeshInstance3D
		check(stone != null and stone.mesh != null, "FloorBasinStone mesh built")
		check(water != null and water.mesh != null, "FloorBasinWater mesh built")
		if stone != null and stone.mesh != null:
			var s_arr: Array = stone.mesh.surface_get_arrays(0)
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
			check(outer_ok == GroundProducer.ROUND_SIDES and bad_norm == 0, "Outer ring matches 4.5m cut and normals face up (%d, %d)" % [outer_ok, bad_norm])
		if water != null and water.mesh != null:
			var w_arr: Array = water.mesh.surface_get_arrays(0)
			var w_pts: PackedVector3Array = w_arr[Mesh.ARRAY_VERTEX]
			var max_r: float = 0.0
			var y_bad: int = 0
			for p: Vector3 in w_pts:
				max_r = maxf(max_r, Vector2(p.x, p.z).length())
				if absf(p.y - (-0.28)) > 0.001:
					y_bad += 1
			check(absf(max_r - 3.97) < 0.01 and y_bad == 0, "Water disc sits at y=-0.28 r=3.97 (%.3f, %d)" % [max_r, y_bad])
			var mat := water.material_override as ShaderMaterial
			check(mat != null and WaterShaders.is_surface_shader(mat.shader), "Water uses WaterShaders surface shader")
	view.free()
	var map := MapCatalogue.new()
	map.index_room({"id": "66", "name": "Zaram", "terrain": "CITY", "description": "Pool.", "sundeath": "", "position": [0, 0, 0], "exits": {}})
	map.index_room({"id": "67", "name": "Gabil", "terrain": "CITY", "description": "Hall.", "sundeath": "", "position": [1, 0, 0], "exits": {}})
	var overlay := MapOverlay.new()
	overlay.data["rooms"]["66"] = {"ground_cover": {"family": "puddle", "kind": "pool", "origin": "reading"}, "floor_basin": sample_record()}
	overlay.data["rooms"]["67"] = {"ground_cover": {"family": "puddle", "kind": "pool", "origin": "reading"}}
	var entries: Dictionary = PlaceCover.entries_of(map, overlay)
	check(not entries.has("66") and entries.has("67"), "PlaceCover suppresses 66 puddle while keeping 67")
