# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for seed: int in range(4):
		var model: ArrayMesh = leaning_tree(seed)
		var points: PackedVector3Array = points_of(model)
		var middles: PackedVector2Array = NatureMeshes.trunk_middles(model)
		var box: AABB = model.get_aabb()
		check(middles.size() >= int(box.size.y / NatureMeshes.TRUNK_BAND), "every band up to the top has its middle")
		for band: int in middles.size():
			var want: Vector2 = climbed(points, box, band)
			check(middles[band].is_equal_approx(want), "tree %d, band %d: the trunk's middle is the one climbed to from the foot: %s, %s" % [seed, band, middles[band], want])
	check(NatureMeshes.trunk_middles(ArrayMesh.new()).is_empty(), "a shape without a surface has no trunk")
	end_test(1 if failed else 0)

func leaning_tree(seed: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 300 + seed
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: int in range(900):
		var height: float = random.randf_range(0.0, 9.0)
		if seed == 1 and height > 3.0 and height < 4.0:
			height += 1.0
		var spread: float = 0.2 if height < 5.0 or random.randf() < 0.3 else 3.0
		tool.add_vertex(Vector3(height * 0.15 + random.randf_range(-spread, spread), height - 0.4, random.randf_range(-spread, spread)))
	return GpuReadback.made(tool)

func points_of(model: ArrayMesh) -> PackedVector3Array:
	return GpuReadback.arrays(model, 0)[Mesh.ARRAY_VERTEX]

func climbed(points: PackedVector3Array, box: AABB, band: int) -> Vector2:
	var reach: float = maxf(box.size.x, box.size.z) * 0.12
	var middle := Vector2.INF
	for step: int in range(band + 1):
		var sum := Vector2.ZERO
		var count: int = 0
		for point: Vector3 in points:
			if maxi(0, int((point.y - box.position.y) / NatureMeshes.TRUNK_BAND)) != step:
				continue
			var flat := Vector2(point.x, point.z)
			if middle != Vector2.INF and flat.distance_to(middle) > reach:
				continue
			sum += flat
			count += 1
		if count > 0:
			middle = sum / float(count)
	return middle
