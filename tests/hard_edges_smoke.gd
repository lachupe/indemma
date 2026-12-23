# tier: fast
extends "res://tests/test_support.gd"

const FLAT := 40.0

var failed := false

func _initialize() -> void:
	steps_keep_their_faces()
	lining_shows_through_a_gap()
	end_test(1 if failed else 0)

func stairs(missing: bool) -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.0, 0.1), Vector2(1.0, 0.4), Vector2(1.0, 0.5), Vector2(2.0, 0.8)])
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	for at: Vector2 in profile:
		for side: float in [-1.0, 1.0]:
			points.append(Vector3(side, at.y, 1.0 - at.x))
			normals.append(Vector3(0.0, -1.0, 0.0))
			uvs.append(Vector2(side, at.x))
	var indices := PackedInt32Array()
	for step: int in profile.size() - 1:
		var k := step * 2
		indices.append_array([k, k + 2, k + 3])
		if not missing or step != 1:
			indices.append_array([k, k + 3, k + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	GpuReadback.add_surface(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func least_agreement(mesh: Mesh) -> float:
	var arrays := GpuReadback.arrays(mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var least := 1.0
	for at: int in range(0, indices.size(), 3):
		var a := points[indices[at]]
		var face := (points[indices[at + 2]] - a).cross(points[indices[at + 1]] - a).normalized()
		for corner: int in 3:
			least = minf(least, normals[indices[at + corner]].dot(face))
	return least

func steps_keep_their_faces() -> void:
	var bent := stairs(false)
	check(least_agreement(bent) < 0.5, "The made steps start with normals off their faces")
	var hard := HardEdges.creased(bent, FLAT)
	check(least_agreement(hard) > 0.99, "Each step is lit as the face it is: %.2f" % least_agreement(hard))
	check_eq(GpuReadback.faces(hard).size(), GpuReadback.faces(bent).size(), "no face is lost")
	var round_edge := HardEdges.creased(bent, 180.0)
	check(least_agreement(round_edge) < 0.9, "A crease angle no edge reaches leaves the steps rounded")
	check(HardEdges.dressed(bent, {}) == bent, "A piece that states neither keeps its own mesh")

func hits(mesh: Mesh, from: Vector3) -> bool:
	return not GpuReadback.triangles(mesh).intersect_ray(from, Vector3.DOWN).is_empty()

func lining_shows_through_a_gap() -> void:
	var holed := ArrayMesh.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	GpuReadback.append(tool, stairs(true), 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 1.0)))
	GpuReadback.append(tool, stairs(false), 0, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -1.0)))
	GpuReadback.made(tool, holed)
	var gap := Vector3(0.9, 5.0, 1.9)
	check(not hits(holed, gap), "A face is missing from the slope")
	var lined := HardEdges.dressed(holed, {"lined": 0.985})
	check(hits(lined, gap), "The lining closes the gap with the slope across from it")
	var whole := holed.get_aabb()
	check(whole.grow(0.001).encloses(lined.get_aabb()), "The lining stays inside the piece")
	check(lined.get_surface_count() == 1, "and is drawn with it")
