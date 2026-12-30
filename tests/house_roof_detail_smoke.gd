# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	for straw: bool in [true, false]:
		for yaw: float in [0.0, PI * 0.5]:
			cap(straw, yaw)
	field()
	curved()
	var roof := MapRoof.new()
	var surface := HouseKitCrown.crown_material("shingle", "")
	roof.add_mesh(BoxMesh.new(), surface, "HouseKitCrown")
	var piece := roof.pieces.front() as MeshInstance3D
	roof.set_faded(true)
	var cut := piece.material_override as ShaderMaterial
	check(cut != surface and cut.shader == (surface as ShaderMaterial).shader and cut.get_shader_parameter(&"house_cutaway") == true,
		"Cut only foreground fragments on the original roof")
	check((surface as ShaderMaterial).get_shader_parameter(&"house_cutaway") != true, "One roof's cut leaves the shared material whole")
	roof.set_faded(false)
	check(piece.material_override == surface, "Restore the solid roof when sight clears")
	roof.free()
	worn_values(surface as ShaderMaterial)
	var trim := {"ground": true, "size": [2, 1, 0.3], "origin": [-8, -3, 0], "yaw": 270}
	var upper := {"size": [2, 4, 0.3], "origin": [-8, 2, 0], "yaw": 270}
	var plan := {"placements": [trim, upper]}
	var shift := Vector3.RIGHT * Grid.SIZE
	var gaps: Array[AABB] = [AABB(Vector3(-9, 0, -1.5), Vector3(2, 4, 3))]
	var target := HouseKitCrown.storey_plan(plan, shift, gaps)
	check(target["shift"] == shift + Vector3.UP * Grid.LEVEL_HEIGHT, "Eave-relative trim starts one storey above the floor")
	check(target["crown"]["placements"] == [upper], "Leave the upper storey above an open passage")
	check(HouseKitCrown.storey_plan(plan, shift, [])["crown"]["placements"] == [trim, upper], "A second use retains the closed facade")
	painted_faces()
	boards_meet()
	end_test()


func worn_values(surface: ShaderMaterial) -> void:
	var aged: ShaderMaterial = Palette.with_values(surface, {&"house_age": 0.5})
	check(aged == Palette.with_values(surface, {&"house_age": 0.5}), "Pieces wearing the same values share one material")
	var resources: float = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
	check(Palette.with_values(aged, {&"house_age": 0.5}) == aged and Palette.with_values(aged, {&"house_cutaway": null}) == aged
		and Palette.with_values(surface, {&"house_age": null}) == surface, "Asking for the values a material wears returns it")
	check(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT) == resources, "Asking again creates no material")
	var both: ShaderMaterial = Palette.with_values(aged, {&"house_cutaway": true})
	check(both.get_shader_parameter(&"house_age") == 0.5 and aged.get_shader_parameter(&"house_cutaway") != true,
		"A further value makes its own material and keeps the first")
	check(Palette.with_values(both, {&"house_cutaway": null}) == aged, "Taking a value off returns the material worn before")
	check(Palette.with_values(aged, {&"house_age": null}) == surface, "Taking the last value off returns the plain material")
	var wall := HouseScans.material_for("stone", "", Palette.HOUSE_WALL) as ShaderMaterial
	var aged_wall: ShaderMaterial = Palette.with_values(wall, {&"house_age": 0.5})
	var see_through := MaterialLibrary.faded_model(aged_wall, 0.5) as ShaderMaterial
	check(see_through.get_shader_parameter(&"house_age") == 0.5, "A see-through wall keeps the piece's values")
	check(Palette.with_values(see_through, {&"house_age": 0.5}) == see_through, "A see-through look stays see-through when dressed again")


func boards_meet() -> void:
	for along: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var boards: Array[AABB] = []
		for i: int in 7:
			var size := along * 0.242 + Vector3.UP * 2.0 + (Vector3.ONE - Vector3.UP - along) * 0.13
			boards.append(AABB(along * 0.25 * i + Vector3.UP * 0.1 * i - size * 0.5, size))
		var laid := HouseKitCrown.lapped(boards, Vector3.UP.cross(along))
		for i: int in laid.size() - 1:
			check(laid[i].intersects(laid[i + 1]), "No light falls between two boards")
			check(not is_equal_approx(laid[i].position.dot(Vector3.UP.cross(along)), laid[i + 1].position.dot(Vector3.UP.cross(along))),
				"The joint shows as a step")
		var turned := boards.duplicate()
		turned.reverse()
		for row: Array[AABB] in [boards, turned]:
			var whole := AABB(row[0])
			for board: AABB in row:
				whole = whole.merge(board)
			var covered := AABB(HouseKitCrown.lapped(row, Vector3.ZERO)[0])
			for board: AABB in HouseKitCrown.lapped(row, Vector3.ZERO):
				covered = covered.merge(board)
			check(covered.is_equal_approx(whole), "A run of boards ends where it ended")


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


func curved() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(Vector2.ZERO)
	var shift := Transform3D(Basis.IDENTITY, Vector3(30, 11, -17))
	var line: Array[Vector2] = [Vector2(0, 6), Vector2(3, 2), Vector2(6, 0)]
	var run := 0.0
	for i: int in 2:
		var above := line[i]
		var below := line[i + 1]
		var strip: Array[Vector3] = [Vector3(-4, above.y, above.x), Vector3(4, above.y, above.x), Vector3(4, below.y, below.x), Vector3(-4, below.y, below.x),
			Vector3(0, -9, 3)]
		HouseKitCrown._hull_faces(tool, strip, [[0, 1, 2, 3]], shift, 0.0, {"eave": 0.0, "ridge": 6.0, "run": run, "valley": [2.0, -1.0, 0.0]})
		run += above.distance_to(below)
	var arrays := GpuReadback.arrays(GpuReadback.made(tool), 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var falls: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var slides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i: int in points.size():
		var at := points[i] - shift.origin
		check(falls[i].is_equal_approx(Vector2(at.y, 6.0 - at.y)), "A curved slope weathers from its own eave and ridge, not from each strip's")
		check(absf(slides[i].x - 2.0 + at.x) < 0.001, "The valley is as near as the plan says")
		var down := Vector3.UP.cross(facing[i]).normalized().cross(facing[i])
		var laid := 0.0 if at.z < 0.01 else (5.0 if at.z < 3.01 else run)
		check(absf(points[i].dot(down) + slides[i].y - laid) < 0.01, "The courses run on over the bend: %.3f, %.3f" % [points[i].dot(down) + slides[i].y, laid])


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
	for material: String in ["weathered_shingle", "shingle", "thatch", "thatch_comb", "slate", "ridge", "plaster", "timber"]:
		var mat := HouseKitCrown.crown_material(material, "") as ShaderMaterial
		check(mat != null and (mat.get_shader_parameter("roof_courses") == true) == (material not in ["plaster", "timber"]), "Weather follows only roof materials")
		check(mat != null and (TypedRead.num_of(mat.get_shader_parameter("scatter")) > 0.0) == (material == "weathered_shingle"), "Only weathered shingles vary their course offset")
		check(mat != null and (TypedRead.num_of(mat.get_shader_parameter("course_height")) > 0.0) == (material in ["thatch", "thatch_comb"]), "Only thatch shows laid courses")

func painted_faces() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices: Array[Vector3] = [Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT + Vector3.UP, Vector3.UP, Vector3.BACK]
	var uv := [[0, 0], [1, 0], [1, 1], [0, 1]]
	HouseKitCrown._hull_faces(tool, vertices, [[0, 1, 2, 3], [3, 2, 1, 0]], Transform3D.IDENTITY, 0.0, {}, [uv, [[0, 1], [1, 1], [1, 0], [0, 0]]])
	var arrays := tool.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	check_eq(points.size(), 12, "Both windings of a painted quad yield two triangles")
	for i: int in points.size():
		check_eq(marks[i], Vector2(points[i].x, points[i].y), "A painted face retains its grain when turned outward")
	var finish := HouseKitCrown.crown_material("oak_bark", "") as StandardMaterial3D
	check(finish != null and finish.albedo_texture != null and finish.albedo_texture.get_width() == 1024, "The felled oak uses its bark picture")
