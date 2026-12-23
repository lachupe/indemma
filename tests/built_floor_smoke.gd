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
	steps_where_steep()
	steps_drawn()
	print("Built floor smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func ramped(gap: float, side: int = 2) -> PackedFloat32Array:
	var relief := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, BUILT,
		0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	relief[ReliefMaths.LIFT_AT + 1 + side] = gap
	relief.append_array(PackedFloat32Array([float(side) + ReliefMaths.STRAIGHT_CODE + ReliefMaths.RAMP_CODE, -8.0, 8.0, gap, 0.0, 0.0]))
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

func steps_where_steep() -> void:
	for gap: float in [0.5, 2.3, 2.5] as Array[float]:
		check(BedStair.flights(ramped(gap)).is_empty(), "A gap of %.1f is a ramp without steps" % gap)
	var soft: PackedFloat32Array = ramped(4.6)
	soft[ReliefMaths.LAND_AT] = 0.0
	soft.resize(ReliefMaths.LIFT_AT + 10)
	check(BedStair.flights(soft).is_empty(), "Natural ground has no steps")
	for kit: String in ["dwarven", "mannish"]:
		for side: int in range(4):
			for gap: float in [2.75, 4.6, 11.2, 13.0] as Array[float]:
				one_stair(kit, side, gap)

func one_stair(kit: String, side: int, gap: float) -> void:
	var what: String = "%s %s %.2f" % [kit, Grid.SIDES[side], gap]
	var relief: PackedFloat32Array = ramped(gap, side)
	var flights: Array[BedStair.Flight] = BedStair.flights(relief)
	check(flights.size() == 1 and flights[0].side == side, "%s: one stair, on its side" % what)
	if flights.size() != 1:
		return
	var flight: BedStair.Flight = flights[0]
	var count: int = BedStair.steps_of(flight)
	var rise: float = gap / count
	var mesh: ArrayMesh = BedStair.mesh_of(kit, flight)
	var box: AABB = mesh.get_aabb()
	var faces: TriangleMesh = GpuReadback.triangles(mesh)
	if side == 0:
		print("%s: %d steps, %d triangles" % [what, count, faces.get_faces().size() / 3])
	check(is_equal_approx(flight.wide, 6.0), "%s: as wide as the ramp: %.2f" % [what, flight.wide])
	check(absf(box.position.y) < 0.01 and absf(box.end.y - gap) < 0.01, "%s: from the lower floor to the upper: %s" % [what, box])
	check(box.end.z < 0.01 and box.position.z > -flight.reach - 0.05, "%s: inside its bed: %s" % [what, box])
	check(absf(box.size.x - (flight.wide + flight.cheek * 2.0)) < 0.01, "%s: the cheeks close the bed's sides: %s" % [what, box])
	var tread: float = flight.reach / count
	for step: int in count:
		var along: float = -flight.reach + (step + 0.5) * tread
		var top: float = top_of(faces, Vector2(0.0, along))
		check(absf(top - (step + 1) * rise) < 0.03, "%s: tread %d at %.2f, not %.2f" % [what, step, top, (step + 1) * rise])
		for aside: float in [-3.9, -3.5, -3.1, -2.9, 0.0, 2.9, 3.1, 3.5, 3.9] as Array[float]:
			var spot: Vector3 = flight.place * Vector3(aside, 0.0, along)
			var bed: float = walked(relief, Vector2(spot.x, spot.z))
			var stone: float = top_of(faces, Vector2(aside, along))
			check(stone >= bed - 0.01, "%s: the bed stays under the stone at %.1f, %.2f: %.2f over %.2f" % [what, aside, along, bed, stone])
			check(absf(aside) > 3.0 or stone - bed <= rise + 0.01, "%s: who walks the bed is at most one rise under the tread: %.2f" % [what, stone - bed])
			check(absf(aside) < 3.0 or stone >= top - 0.03, "%s: the cheek is no lower than its tread: %.2f, %.2f" % [what, stone, top])

func top_of(faces: TriangleMesh, at: Vector2) -> float:
	var hit: Dictionary = faces.intersect_ray(Vector3(at.x, 40.0, at.y), Vector3.DOWN)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -INF

func steps_drawn() -> void:
	var view := MapRoomView.new()
	view.wall_kit = "dwarven"
	view.ground_facts.relief = ramped(4.6)
	view.anchors = {"exit:up": {"way": "winding", "at": [-5.0, 0.0], "size": [3.0, 3.0], "facing": 0.0}}
	BedStair.build(view)
	var stair := RoomGroundFrame.ground_node(view).get_node_or_null("BedStair2") as MeshInstance3D
	check(stair != null and stair.material_override != null, "The room draws the stair in its stone")
	check(BedStair.stands(view, 2) and not BedStair.stands(view, 0), "The room says on which side a stair stands")
	view.free()
	var held := MapRoomView.new()
	held.wall_kit = "dwarven"
	held.ground_facts.relief = ramped(4.6)
	held.anchors = {"exit:up": {"way": "winding", "at": [5.0, 0.0], "size": [3.0, 3.0], "facing": 0.0}}
	BedStair.build(held)
	check(not BedStair.stands(held, 2), "Where the room's own way up stands on the ramp no second stair is laid")
	held.free()

func walked(relief: PackedFloat32Array, at: Vector2) -> float:
	return GroundHeight.room_drawn_at(relief, PackedFloat32Array(), at)
