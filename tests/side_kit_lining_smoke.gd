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
	print("Side kit lining smoke: %s" % ["FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
