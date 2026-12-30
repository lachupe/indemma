# tier: fast
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func room(id: String, name: String, desc: String, pos: Array, exits: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {
		"room_id": id,
		"server_id": "",
		"name": name,
		"attributes": {},
		"map_position_enu": pos,
		"fields": {"terrain": ["INDOORS"], "description": [desc], "sundeath": ["NO_SUNDEATH"]},
		"exits": {},
	}
	for dir: String in exits:
		entry["exits"][dir] = {
			"outgoing": [str(exits[dir])],
			"door_name": "",
			"flags": ["EXIT"],
			"door_flags": [],
			"fields": {},
			"attributes": {"dir": dir},
		}
	return entry

func max_drop_below_surface(mesh: ArrayMesh, plan: Dictionary, x_limit: float, z_limit: float, domed: bool) -> float:
	var drop: float = 0.0
	for s: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, s)
		var pts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for p: Vector3 in pts:
			if absf(p.x) <= x_limit and absf(p.z) <= z_limit:
				var surface_y: float = RoomCeiling.dome_height(plan, p.x, p.z) if domed else RoomCeiling.vault_height(plan, p.z)
				drop = maxf(drop, surface_y - p.y)
	return drop

func run() -> void:
	var half: float = Grid.SIZE / 2.0
	var map := MapCatalogue.new()
	map.index_room(room("1", "By the Dark Altar",
		"A black altar rises in the centre of the room, and far above it in the domed roof of the hall there is a louver.",
		[0, 0, 0], {"south": "2"}))
	map.index_room(room("2", "Domed Chamber",
		"The chamber is greater in width than in height and is covered with a low ornamented dome.",
		[0, -1, 0], {"north": "1"}))
	map.index_room(room("3", "Hall of Lore",
		"The hall vaults up to a lofty height.",
		[2, 0, 0], {"east": "4"}))
	map.index_room(room("4", "Hall of Lore",
		"The hall vaults up to a lofty height.",
		[3, 0, 0], {"west": "3"}))
	var overlay := MapOverlay.new()
	overlay.set_room_entry("1", {"materials": {"roof": "stone", "how": {"roof": "stated"}}, "ceiling_rise": 6.0})
	overlay.set_room_entry("2", {"materials": {"roof": "stone", "how": {"roof": "stated"}}})
	overlay.set_room_entry("3", {"materials": {"roof": "stone", "how": {"roof": "stated"}}, "ceiling_hall": "h1", "ceiling_rise": 6.0})
	overlay.set_room_entry("4", {"materials": {"roof": "stone", "how": {"roof": "stated"}}, "ceiling_hall": "h1", "ceiling_rise": 6.0})
	check_eq(BakedFixture.layout(map, overlay), "", "layout bakes")
	check_eq(BakedFixture.ways(map, overlay), "", "ways bake")

	var altar_out: Dictionary = RoomCeiling.outline_of(map, overlay, "1")
	var dome_out: Dictionary = RoomCeiling.outline_of(map, overlay, "2")
	var hall_out: Dictionary = RoomCeiling.outline_of(map, overlay, "3")
	check(bool(altar_out.get("domed", false)), "By the Dark Altar is domed")
	check(bool(dome_out.get("domed", false)), "Domed Chamber is domed")
	check(not bool(hall_out.get("domed", false)), "multi-room vaulted Hall of Lore is not domed")

	var altar_view := MapRoomView.new()
	root.add_child(altar_view)
	altar_view.build_map_room(map, overlay, "1")
	altar_view.set_meta("ceiling_mural", "res://assets/murals/east-temple-louver-dome.jpg")
	var altar_ceiling: MeshInstance3D = RoomCeiling.build(altar_view, map, overlay)
	var altar_plan: Dictionary = altar_ceiling.get_meta("ceiling_plan")
	check(bool(altar_plan.get("domed", false)) and bool(altar_plan.get("painted", false)),
		"painted dome plan carries both domed and painted")
	var altar_drop: float = max_drop_below_surface(altar_ceiling.mesh, altar_plan, half - 0.5, half - 0.5, true)
	check(altar_drop < 0.05, "painted dome has no bar or rib hanging across its interior: max drop %.3f" % altar_drop)
	var edge_y: float = float(altar_plan["edge"])
	var rise_y: float = float(altar_plan["rise"])
	check(is_equal_approx(RoomCeiling.dome_height(altar_plan, 0.0, 0.0), edge_y + rise_y),
		"dome rises to edge + rise at centre")
	check(is_equal_approx(RoomCeiling.dome_height(altar_plan, half, 0.0), edge_y)
		and is_equal_approx(RoomCeiling.dome_height(altar_plan, -half, 0.0), edge_y)
		and is_equal_approx(RoomCeiling.dome_height(altar_plan, 0.0, half), edge_y)
		and is_equal_approx(RoomCeiling.dome_height(altar_plan, 0.0, -half), edge_y),
		"dome curves down to edge on all four sides")

	var mat := altar_ceiling.get_active_material(0) as ShaderMaterial
	check(mat != null and bool(mat.get_shader_parameter("domed")) and bool(mat.get_shader_parameter("once")),
		"painted dome material enables domed UV mode and once mode")

	var uv_center: Vector2 = RoomCeiling.dome_uv(altar_plan, 0.0, 0.0)
	check(uv_center.is_equal_approx(Vector2(0.5, 0.5)), "dome apex maps to UV centre: %s" % uv_center)
	var middle := Vector2(0.5, 0.5)
	for side: Vector2 in [Vector2(half, 0.0), Vector2(-half, 0.0), Vector2(0.0, half), Vector2(0.0, -half)]:
		check(is_equal_approx(RoomCeiling.dome_uv(altar_plan, side.x, side.y).distance_to(middle), 0.5),
			"the middle of each side lies on the picture's outer circle: %s" % side)
	for corner: Vector2 in [Vector2(-half, -half), Vector2(half, half), Vector2(half, -half), Vector2(-half, half)]:
		var uv_corner: Vector2 = RoomCeiling.dome_uv(altar_plan, corner.x, corner.y)
		check(uv_corner.distance_to(middle) > 0.5 and Rect2(0.0, 0.0, 1.0, 1.0).grow(0.001).has_point(uv_corner),
			"a corner runs past that circle and stays in the picture: %s" % uv_corner)
	var whole: float = RoomCeiling.dome_arc(altar_plan, Vector2(half, 0.0))
	for turn: float in [0.0, 0.3, PI / 4.0, 1.9, 4.0]:
		var toward := Vector2.from_angle(turn)
		var near: float = 0.0
		var far: float = half
		for step: int in 30:
			var mid: float = (near + far) / 2.0
			if RoomCeiling.dome_arc(altar_plan, toward * mid) < whole * 0.6:
				near = mid
			else:
				far = mid
		var uv_ring: Vector2 = RoomCeiling.dome_uv(altar_plan, toward.x * near, toward.y * near)
		check(absf(uv_ring.distance_to(middle) - 0.3) < 0.003 and absf((uv_ring - middle).angle_to(toward)) < 0.001,
			"a course runs round the dome: the same way down from the crown is the same ring (%.2f: %.4f)" % [turn, uv_ring.distance_to(middle)])
	var uv_mid_x: Vector2 = RoomCeiling.dome_uv(altar_plan, half * 0.5, 0.0)
	var uv_mid_z: Vector2 = RoomCeiling.dome_uv(altar_plan, 0.0, half * 0.5)
	var radial_x: float = uv_mid_x.distance_to(Vector2(0.5, 0.5))
	var radial_z: float = uv_mid_z.distance_to(Vector2(0.5, 0.5))
	check(radial_x < 0.24 and radial_x > 0.10 and is_equal_approx(radial_x, radial_z),
		"curved dome UVs pull inward by arc length symmetrically (%.4f, %.4f < 0.25 planar)" % [radial_x, radial_z])
	var flat_plan: Dictionary = altar_plan.duplicate()
	flat_plan["rise"] = 0.0
	check(is_equal_approx(RoomCeiling.dome_uv(flat_plan, half * 0.5, 0.0).distance_to(Vector2(0.5, 0.5)), 0.25),
		"flat dome with zero rise reduces to planar UV")
	var surf0_uvs: PackedVector2Array = GpuReadback.arrays(altar_ceiling.mesh, 0)[Mesh.ARRAY_TEX_UV]
	var min_u: float = INF
	var max_u: float = -INF
	var has_curved_mid: bool = false
	for u: Vector2 in surf0_uvs:
		min_u = minf(min_u, u.x)
		max_u = maxf(max_u, u.x)
		if absf(u.y - 0.5) < 0.001 and u.x > 0.55 and u.x < 0.745:
			has_curved_mid = true
	check(min_u <= 0.001 and max_u >= 0.999 and has_curved_mid,
		"dome mesh surface 0 carries curved dome UVs (%.3f..%.3f)" % [min_u, max_u])
	altar_ceiling.free()
	altar_view.free()

	var hall_view := MapRoomView.new()
	root.add_child(hall_view)
	hall_view.build_map_room(map, overlay, "3")
	var unpainted_vault: MeshInstance3D = RoomCeiling.build(hall_view, map, overlay)
	var unpainted_plan: Dictionary = unpainted_vault.get_meta("ceiling_plan")
	var vault_mid_drop: float = max_drop_below_surface(unpainted_vault.mesh, unpainted_plan, 1.0, half - 0.5, false)
	check(vault_mid_drop < 0.1, "unpainted vaulted ceiling has no splitting bar in the middle: max drop %.3f" % vault_mid_drop)
	unpainted_vault.free()

	hall_view.set_meta("ceiling_mural", "res://assets/murals/vault-of-glory-dome.jpg")
	var painted_vault: MeshInstance3D = RoomCeiling.build(hall_view, map, overlay)
	var painted_plan: Dictionary = painted_vault.get_meta("ceiling_plan")
	var painted_mid_drop: float = max_drop_below_surface(painted_vault.mesh, painted_plan, 1.0, half - 0.5, false)
	check(painted_mid_drop < 0.1, "painted vaulted ceiling has no splitting bar in the middle: max drop %.3f" % painted_mid_drop)
	painted_vault.free()
	hall_view.free()

	if failed:
		end_test(1)
		return
	print("PASS: domed and vaulted ceilings have no middle splitting bar and domes lay their picture in rings by the way down from the crown")
	end_test(0)
