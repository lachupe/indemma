class_name FaceRows
extends RefCounted
const LapSpy_face_rows = preload("res://tools/lap_spy.gd")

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
	LapSpy_face_rows.lap("face_rows:18")
	return arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array \
		and not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty()

func bytes() -> int:
	LapSpy_face_rows.lap("face_rows:22")
	var total: int = 0
	LapSpy_face_rows.lap("face_rows:23")
	for each: Variant in arrays + crest:
		LapSpy_face_rows.lap("face_rows:24")
		if each is PackedVector3Array:
			LapSpy_face_rows.lap("face_rows:25")
			total += (each as PackedVector3Array).size() * 12
		elif each is PackedColorArray:
			LapSpy_face_rows.lap("face_rows:27")
			total += (each as PackedColorArray).size() * 16
		elif each is PackedInt32Array:
			LapSpy_face_rows.lap("face_rows:29")
			total += (each as PackedInt32Array).size() * 4
		elif each is PackedFloat32Array:
			LapSpy_face_rows.lap("face_rows:31")
			total += (each as PackedFloat32Array).size() * 4
		elif each is PackedVector2Array:
			LapSpy_face_rows.lap("face_rows:33")
			total += (each as PackedVector2Array).size() * 8
	LapSpy_face_rows.lap("face_rows:34")
	return total
