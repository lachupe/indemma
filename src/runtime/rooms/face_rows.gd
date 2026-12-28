class_name FaceRows
extends RefCounted

var nothing: bool = true
var cliff: bool = false
var lip: bool = false
var leaves: bool = false
var toned: bool = false
var looked: bool = false
var key: String = ""
var arrays: Array = []
var crest: Array = []
var metas: Dictionary = {}
var hips: Dictionary = {}
var rocks: Array = []

func drawn() -> bool:
	return arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array \
		and not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty()

func bytes() -> int:
	var total: int = 0
	for each: Variant in arrays + crest:
		if each is PackedVector3Array:
			total += (each as PackedVector3Array).size() * 12
		elif each is PackedColorArray:
			total += (each as PackedColorArray).size() * 16
		elif each is PackedInt32Array:
			total += (each as PackedInt32Array).size() * 4
		elif each is PackedFloat32Array:
			total += (each as PackedFloat32Array).size() * 4
		elif each is PackedVector2Array:
			total += (each as PackedVector2Array).size() * 8
	return total
