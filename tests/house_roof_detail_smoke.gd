# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	for straw: bool in [true, false]:
		for yaw: float in [0.0, PI * 0.5]:
			cap(straw, yaw)
	field()
	activity()
	var roof := MapRoof.new()
	var surface := HouseKitCrown._crown_material("shingle", "")
	roof.add_mesh(BoxMesh.new(), surface, "HouseKitCrown")
	var piece := roof.pieces.front() as MeshInstance3D
	roof.set_faded(true)
	check(piece.material_override == surface and piece.get_instance_shader_parameter("house_cutaway") == true, "Cut only foreground fragments on the original roof")
	roof.set_faded(false)
	check(piece.material_override == surface and piece.get_instance_shader_parameter("house_cutaway") == false, "Restore the solid roof when sight clears")
	roof.free()
	var trim := {"ground": true, "size": [2, 1, 0.3], "origin": [-8, -3, 0], "yaw": 270}
	var upper := {"size": [2, 4, 0.3], "origin": [-8, 2, 0], "yaw": 270}
	var plan := {"placements": [trim, upper]}
	var shift := Vector3.RIGHT * Grid.SIZE
	var gaps: Array[AABB] = [AABB(Vector3(-9, 0, -1.5), Vector3(2, 4, 3))]
	var target := HouseKitCrown.storey_plan(plan, shift, gaps)
	check(target["shift"] == shift + Vector3.UP * Grid.LEVEL_HEIGHT, "Eave-relative trim starts one storey above the floor")
	check(target["crown"]["placements"] == [upper], "Leave the upper storey above an open passage")
	check(HouseKitCrown.storey_plan(plan, shift, [])["crown"]["placements"] == [trim, upper], "A second use retains the closed facade")
	end_test()


func cap(straw: bool, yaw: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := Vector3(17, 0.6, 0.5)
	var pose := Transform3D(Basis.from_euler(Vector3(0, yaw, 0.02)), Vector3(9, 18, -12))
	HouseKitCrown._roof_cap(tool, size, pose, straw)
	var arrays := GpuReadback.arrays(GpuReadback.made(tool), 0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var bounds := AABB()
	var inverse := pose.affine_inverse()
	var correct := true
	for i: int in vertices.size():
		var vertex := inverse * vertices[i]
		bounds = bounds.expand(vertex)
		if coords[i].x != -1.0 or absf(coords[i].y - (vertex.x / size.x + 0.5) * 18.0) > 0.001:
			correct = false
	check(correct, "Ridge bindings rotate and tilt with the placement")
	check(vertices.size() > 36, "Ridge has shaped shoulders")
	check(bounds.position.distance_to(-size / 2.0) < 0.001 and bounds.size.distance_to(size) < 0.001, "Cap retains planned envelope")


func field() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices: Array[Vector3] = [Vector3(-4, 2, 0), Vector3(4, 2, 0), Vector3(4, 6, 5), Vector3(-4, 6, 5)]
	HouseKitCrown._hull_faces(tool, vertices, [[0, 1, 2, 3]], Transform3D.IDENTITY, 0.0)
	var arrays := GpuReadback.arrays(GpuReadback.made(tool), 0)
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i: int in points.size():
		check(coords[i].is_equal_approx(Vector2(points[i].y - 2, 6 - points[i].y)), "Exposure describes distances from eave and ridge")
	for material: String in ["shingle", "thatch", "slate", "ridge", "plaster", "timber"]:
		var mat := HouseKitCrown._crown_material(material, "") as ShaderMaterial
		check(mat != null and (mat.get_shader_parameter("roof_courses") == true) == (material not in ["plaster", "timber"]), "Weather follows only roof materials")

		if mat != null and material in ["shingle", "slate", "thatch"]:
			check(mat.get_shader_parameter("roof_pattern") == ["ridge", "shingle", "slate", "thatch"].find(material), "Roof repair follows " + material)
	var first := HouseKitCrown._crown_material("thatch", "", "prancing-pony") as ShaderMaterial
	var second := HouseKitCrown._crown_material("thatch", "", "fornost-smithy") as ShaderMaterial
	if first != null and second != null:
		check(first.get_shader_parameter("roof_offset") != second.get_shader_parameter("roof_offset"), "Different roofs have different repairs")

func activity() -> void:
	check(MapLighting.fire_levels(4.0) == Vector3(0, 1, 0), "Only ovens burn before dawn")
	check(MapLighting.fire_levels(12.0) == Vector3.ONE, "All three trades active at noon")
	check(MapLighting.fire_levels(21.0) == Vector3(0, 0, 1), "Only hearths burn late")
	check(MapLighting.fire_levels(24.0) == MapLighting.fire_levels(0.0), "Hearth spans midnight")
	var breeze := MapLighting.smoke_gravity(0, 0, 1)
	var gale := MapLighting.smoke_gravity(0, 1, 1)
	check(gale.length() > breeze.length() and gale.slide(Vector3.UP).normalized().is_equal_approx(WeatherView.WIND.normalized()), "Smoke follows blizzard drift")
	var holder := Node3D.new()
	var offset := Vector3(16, 4.6, -16)
	var pot := {"part": "chimney_pot", "size": [0.45, 0.64, 0.45], "origin": [1, 7, 3]}
	HouseKitCrown.chimney_activity(holder, {"key": "unused", "placements": [pot]}, offset)
	HouseKitCrown.chimney_activity(holder, {"key": "fornost-smithy", "placements": []}, offset)
	check(holder.get_child_count() == 0, "A cold chimney or a missing pot cannot smoke")
	var last := 0
	for key: String in ["prancing-pony", "brightly-lit-bakery", "fornost-smithy"]:
		HouseKitCrown.chimney_activity(holder, {"key": key, "placements": [pot]}, offset)
		var smoke := holder.get_node_or_null("ChimneySmoke") as CPUParticles3D
		check(smoke != null, key + " has an active flue")
		if smoke != null:
			check(smoke.position.is_equal_approx(offset + Vector3(1, 7.32, 3)), "Smoke starts at the placed pot rim")
			check(smoke.amount > last and smoke.local_coords, "Hearth, oven and forge grow progressively stronger")
			check(not smoke.emitting and smoke.is_in_group(&"house_chimneys"), "Wait for local conditions")
			last = smoke.amount
			smoke.free()
	holder.free()
