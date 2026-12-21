extends Node3D

func _init() -> void:
	var models: Dictionary = JsonFile.fixed("res://data/house_kit/standing.json")
	var plan: Dictionary = models["res://src/runtime/houses/sentry_box.tscn"]
	var front: Dictionary = plan["faces"]["front"]
	var door: Dictionary = front["opening"]
	var width := TypedRead.num(door, "width")
	var height := TypedRead.num(door, "height")
	var depth := TypedRead.num(door, "depth")
	var half := width * 0.5
	var x := HouseKitCrown._as_float(plan["size"][0]) * 0.5
	var z := HouseKitCrown._as_float(plan["size"][2]) * 0.5
	var top := HouseKitCrown._as_float(plan["size"][1])
	var eave := top - 1.05
	var walls: Array[AABB] = [
		AABB(Vector3(-x, 0, -z), Vector3(2 * x, eave, 0.55)),
		AABB(Vector3(-half, height, z - 0.55), Vector3(width, eave - height, 0.55))
	]
	var trim: Array[AABB] = [
		AABB(Vector3(-x, eave, -z), Vector3(2 * x, 0.18, 2 * z)),
		AABB(Vector3(-x, top - 0.16, -z), Vector3(2 * x, 0.16, 0.6)),
		AABB(Vector3(-x, top - 0.16, z - 0.6), Vector3(2 * x, 0.16, 0.6))
	]
	var reveals: Array[AABB] = []
	for side: float in [-1.0, 1.0]:
		var edge := -x if side < 0 else x - 0.55
		walls.append(AABB(Vector3(edge, 0, -z + 0.55), Vector3(0.55, eave, 2 * z - 1.1)))
		var start := -x if side < 0 else half
		for band: Vector2 in [Vector2(0, 1.35), Vector2(2.55, eave)]:
			walls.append(AABB(Vector3(start, band.x, z - 0.55), Vector3(x - half, band.y - band.x, 0.55)))
		var cursor := start
		var centres := Vector2(-5.6, -2.8) if side < 0 else Vector2(2.8, 5.6)
		for centre: float in [centres.x, centres.y]:
			walls.append(AABB(Vector3(cursor, 1.35, z - 0.55), Vector3(centre - 0.16 - cursor, 1.2, 0.55)))
			cursor = centre + 0.16
			reveals.append(AABB(Vector3(centre - 0.16, 1.35, z - 0.56), Vector3(0.32, 1.2, 0.04)))
			trim.append(AABB(Vector3(centre - 0.36, 1.23, z - 0.32), Vector3(0.72, 0.12, 0.31)))
		walls.append(AABB(Vector3(cursor, 1.35, z - 0.55), Vector3(start + x - half - cursor, 1.2, 0.55)))
		trim.append(AABB(Vector3(edge, top - 0.16, -z + 0.6), Vector3(0.55, 0.16, 2 * z - 1.2)))
		walls.append(AABB(Vector3(edge, eave + 0.18, -z), Vector3(0.55, 0.71, 2 * z)))
		walls.append(AABB(Vector3(-x + 0.55, eave + 0.18, -z if side < 0 else z - 0.55), Vector3(2 * x - 1.1, 0.71, 0.55)))
	HouseKitCrown.add_course(self, "Masonry", walls, HouseKitCrown.material_for("stone"))
	HouseKitCrown.add_course(self, "Coping", trim, HouseKitCrown.material_for("rubble"))
	HouseKitCrown.add_course(self, "Slits", reveals, MaterialLibrary.standard(Color("211e1a"), 0.9))
	var oak: Array[AABB] = [AABB(Vector3(0, 0, -depth * 0.5), Vector3(width, height, depth))]
	var leaf := str(front["leaves"][0])
	HouseKitCrown.add_course(self, leaf, oak, HouseKitCrown.material_for("oak"))
	(get_node(NodePath(leaf)) as Node3D).position = Vector3(-half, 0, z - depth * 0.5)
