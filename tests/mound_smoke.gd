# tier: fast
extends "res://tests/test_support.gd"

const CAIRN_CELL: float = 16.0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var table: Dictionary = MoundModel.shapes_table()
	check(not table.is_empty(), "the rules hold mound shapes")
	for style: String in table:
		_closed(style, MoundModel.shape_of(style))
	_tall_cairn()
	_stood()
	end_test()


func _closed(style: String, shape: Dictionary) -> void:
	var arrays: Array = MoundModel.dome(shape).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var edges: Dictionary = {}
	for face: int in range(0, indices.size(), 3):
		for side: int in range(3):
			var from: Vector3 = points[indices[face + side]].snappedf(0.001)
			var to: Vector3 = points[indices[face + (side + 1) % 3]].snappedf(0.001)
			var key: Array[Vector3] = []
			key.append(from if from < to else to)
			key.append(to if from < to else from)
			edges[key] = int(edges.get(key, 0)) + 1
	var open_above_ground: int = 0
	for key: Array[Vector3] in edges:
		var first: Vector3 = key[0]
		var second: Vector3 = key[1]
		var seen: int = edges[key]
		if seen < 2 and (first.y >= 0.0 or second.y >= 0.0):
			open_above_ground += 1
	check(open_above_ground == 0, "%s: no open edge above the ground" % style)
	var parts: Array[Array] = MoundModel.build(style)
	check(not parts.is_empty(), "%s: something is built" % style)
	var dark: int = 0
	for part: Array in parts:
		var label: String = part[3]
		if label in ["Doorway", "Jamb"]:
			dark += 1
	check(dark == 0, "%s: no doorway in a closed mound" % style)


func _stood() -> void:
	var table: Dictionary = MoundModel.shapes_table()
	for style: String in table:
		var stood: Node3D = MoundModel.stand(style)
		var loose: int = MoundModel.build(style).size()
		check(stood.get_child_count() > 0, "%s: stands" % style)
		check(stood.get_child_count() < loose or loose < 3, "%s: the stones of one material are one mesh" % style)
		stood.free()


func _tall_cairn() -> void:
	var labels: Dictionary = {}
	for part: Array in MoundModel.tall_cairn(CAIRN_CELL * 0.5, CAIRN_CELL * 0.5):
		var label: String = part[3]
		var seen: int = labels.get(label, 0)
		labels[label] = seen + 1
	check(int(labels.get("Doorway", 0)) == 1, "the walk-in cairn has one doorway")
	check(int(labels.get("Jamb", 0)) == 2, "the doorway stands between two stones")
	check(int(labels.get("Capstone", 0)) == 1, "a stone lies over the doorway")
