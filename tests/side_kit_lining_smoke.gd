# tier: fast
extends "res://tests/test_support.gd"

# FIX.793 C2 (ADR 0403): a wall's lining is its kit's piece built flat (SideKitDraw.flattened()), never squashed by its pose: every normal stays
# unit long, keeps its facing sign and stays square to the flattened faces.
#
#   ./run.sh --headless --script tests/side_kit_lining_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var points := PackedVector3Array([Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, -0.5),
		Vector3(0, 0, 0), Vector3(0, 1, -2), Vector3(1, 0, -1)])
	var normals := PackedVector3Array()
	for at: int in range(0, points.size(), 3):
		var face: Vector3 = (points[at + 1] - points[at]).cross(points[at + 2] - points[at]).normalized()
		normals.append_array([face, face, face])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var source := ArrayMesh.new()
	GpuReadback.add_surface(source, Mesh.PRIMITIVE_TRIANGLES, arrays)
	source.surface_set_material(0, StandardMaterial3D.new())
	var share: float = 0.05
	var flat: Mesh = SideKitDraw.flattened(source, share)
	var got: Array = GpuReadback.arrays(flat, 0)
	var vertices: PackedVector3Array = got[Mesh.ARRAY_VERTEX]
	var turned: PackedVector3Array = got[Mesh.ARRAY_NORMAL]
	check_eq(vertices.size(), points.size(), "every vertex is kept")
	for i: int in range(points.size()):
		check(absf(vertices[i].z - points[i].z * share) < 1e-5 and absf(vertices[i].x - points[i].x) < 1e-5, "vertex %d flattened across the wall alone" % i)
		check(absf(turned[i].length() - 1.0) < 1e-3, "normal %d stays unit long" % i)
		check(signf(turned[i].z) == signf(normals[i].z) and signf(turned[i].x) == signf(normals[i].x), "normal %d keeps its facing" % i)
	for at: int in range(0, vertices.size(), 3):
		for edge: Vector3 in [vertices[at + 1] - vertices[at], vertices[at + 2] - vertices[at]]:
			check(absf(turned[at].dot(edge.normalized())) < 1e-3, "face %d's normal is square to its flattened face" % (at / 3))
	check(flat.surface_get_material(0) == source.surface_get_material(0), "the surface keeps its material")
	var named := ArrayMesh.new()
	var names: Array[String] = ["stone", "oak", "pane"]
	for name: String in names:
		var one: Array = []
		one.resize(Mesh.ARRAY_MAX)
		one[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 0, 0)])
		one[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
		GpuReadback.add_surface(named, Mesh.PRIMITIVE_TRIANGLES, one)
		named.surface_set_name(named.get_surface_count() - 1, name)
		named.surface_set_material(named.get_surface_count() - 1, StandardMaterial3D.new())
	check(SideKitDraw.named_surfaces(named), "a mesh whose surfaces are stone, oak and pane is named")
	check(not SideKitDraw.named_surfaces(source), "a mesh without those surface names is not named")
	var finished: Mesh = SideKitDraw.named_shape(named)
	var seen: Array[Material] = []
	for i: int in range(names.size()):
		check(finished.surface_get_name(i) == names[i], "surface %d keeps its name" % i)
		var material: Material = finished.surface_get_material(i)
		check(material != null, "surface %s takes a material" % names[i])
		check(not seen.has(material), "surface %s has its own material" % names[i])
		seen.append(material)
	var flat_named: Mesh = SideKitDraw.flattened(named, share)
	var turned_named: Mesh = SideKitDraw.mirrored(named)
	for i: int in range(names.size()):
		check(flat_named.surface_get_name(i) == names[i] and flat_named.surface_get_material(i) == named.surface_get_material(i),
			"flattening keeps surface %s" % names[i])
		check(turned_named.surface_get_name(i) == names[i] and turned_named.surface_get_material(i) == named.surface_get_material(i),
			"mirroring keeps surface %s" % names[i])
	print("Side kit lining smoke: %s" % ["FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
