# tier: fast
extends "res://tests/test_support.gd"

const BUILT: float = float(1 << ReliefMaths.BUILT_AT)
const NO_HOLES: Array[Rect2] = []

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	flat_and_ramp()
	drawn_as_walked(NO_HOLES)
	drawn_as_walked([Rect2(-1.3, 2.15, 2.7, 1.9)] as Array[Rect2])
	sharp_edges()
	natural_ground_stays_smooth()
	print("Built floor smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func ramped(gap: float) -> PackedFloat32Array:
	var relief := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, BUILT,
		0.0, 0.0, 0.0, gap, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	relief.append_array(PackedFloat32Array([2.0 + ReliefMaths.STRAIGHT_CODE + ReliefMaths.RAMP_CODE, -8.0, 8.0, gap, 0.0, 0.0]))
	return relief

func flat_and_ramp() -> void:
	for gap: float in [0.5, 1.5, 2.3] as Array[float]:
		var relief: PackedFloat32Array = ramped(gap)
		var reach: float = ceilf(2.0 * gap - 0.001)
		var worst: float = 0.0
		for row: int in range(-8, 9):
			for column: int in range(-8, 9):
				if float(column) > 8.0 - reach:
					continue
				worst = maxf(worst, absf(walked(relief, Vector2(float(column), float(row)))))
		check(worst < 0.0001, "The floor before a ramp of %.1f is flat: %.4f off" % [gap, worst])
		for step: int in range(int(reach) + 1):
			var want: float = gap * float(step) / reach
			var height: float = walked(relief, Vector2(8.0 - reach + float(step), 0.0))
			check(absf(height - want) < 0.0001, "The ramp of %.1f is straight: %.4f at step %d, not %.4f" % [gap, height, step, want])

func drawn_as_walked(holes: Array[Rect2]) -> void:
	var relief: PackedFloat32Array = ramped(2.3)
	var arrays: Array = GroundProducer.relief_arrays(relief, holes, 0.32, PackedFloat32Array(), PackedFloat32Array())
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	check(normals.size() == vertices.size(), "Every point has a normal")
	var grid: Dictionary = RoomRelief.relief_grid(arrays)
	var worst: float = 0.0
	var on_grid: float = 0.0
	for index: int in range(indices.size() / 2):
		var point: Vector3 = vertices[indices[index]]
		var at := Vector2(point.x, point.z)
		worst = maxf(worst, absf(point.y - GroundHeight.room_ground_at(relief, PackedFloat32Array(), at)))
		on_grid = maxf(on_grid, absf(point.y - RoomRelief.grid_height(grid, at)))
	check(worst < 0.001, "The drawn points stand at the walking height: %.4f off" % worst)
	check(on_grid < 0.001, "The kept grid is the drawn floor: %.4f off" % on_grid)

func sharp_edges() -> void:
	var arrays: Array = GroundProducer.relief_arrays(ramped(2.3), NO_HOLES, 0.0, PackedFloat32Array(), PackedFloat32Array())
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var least: float = 1.0
	for at: int in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[at]]
		var face: Vector3 = (vertices[indices[at + 2]] - a).cross(vertices[indices[at + 1]] - a).normalized()
		for k: int in range(3):
			least = minf(least, normals[indices[at + k]].dot(face))
	check(least > 0.999, "No face of a built floor is shaded round: %.4f" % least)

func natural_ground_stays_smooth() -> void:
	var relief: PackedFloat32Array = ramped(2.3)
	relief[ReliefMaths.LAND_AT] = 0.0
	relief.resize(ReliefMaths.LIFT_AT + 10)
	var arrays: Array = GroundProducer.relief_arrays(relief, NO_HOLES, 0.0, PackedFloat32Array(), PackedFloat32Array())
	check((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == 17 * 17, "Natural ground keeps one point per square corner")
	check(walked(relief, Vector2(4.0, 0.0)) > 0.1, "Natural ground still rises softly over the room")

func walked(relief: PackedFloat32Array, at: Vector2) -> float:
	return GroundHeight.room_drawn_at(relief, PackedFloat32Array(), at)
