## The faces of the mesh as they are made: packed arrays, which a SurfaceTool cost several times over.
class_name SurroundFaces
extends RefCounted

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()

func add(point: Vector3, normal: Vector3, colour: Color) -> void:
	vertices.append(point)
	normals.append(normal)
	colours.append(colour)

## One triangle with its points' own normals, wound to face up (add_face()), without the arrays.
func triangle(p0: Vector3, p1: Vector3, p2: Vector3, c0: Color, c1: Color, c2: Color, n0: Vector3, n1: Vector3, n2: Vector3) -> void:
	c0.a = 1.0
	c1.a = 1.0
	c2.a = 1.0
	if (p1 - p0).cross(p2 - p0).y > 0.0:
		vertices.append_array([p0, p2, p1])
		normals.append_array([n0, n2, n1])
		colours.append_array([c0, c2, c1])
	else:
		vertices.append_array([p0, p1, p2])
		normals.append_array([n0, n1, n2])
		colours.append_array([c0, c1, c2])

func arrays() -> Array:
	if vertices.is_empty():
		return []
	var packed: Array = []
	packed.resize(Mesh.ARRAY_MAX)
	packed[Mesh.ARRAY_VERTEX] = vertices
	packed[Mesh.ARRAY_NORMAL] = normals
	packed[Mesh.ARRAY_COLOR] = colours
	# The palette's shader reads its colour map at the UV; a flat one reads none.
	var uvs := PackedVector2Array()
	uvs.resize(vertices.size())
	packed[Mesh.ARRAY_TEX_UV] = uvs
	return packed

func mesh() -> ArrayMesh:
	return SurroundMesh.mesh_of(arrays())
