# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var reaching: PackedStringArray = []
	var joined := 0
	for id: String in laid.catalogue.room_table.ids():
		var hall: Dictionary = Ceiling.hall_of(laid.catalogue, laid.overlay, id)
		if hall.is_empty() or laid.overlay.rooms().get(id, {}).get("ceiling_hall") is String:
			continue
		joined += 1
		if Ceiling.reaches_floor_over(laid.catalogue, laid.overlay, id):
			reaching.append(id)
	check(joined > 0, "the map has rooms joined to a hall")
	check(reaching.is_empty(), "no joined room's ceiling reaches the floor of a room over it: %s" % ", ".join(reaching))
	stair_ends_closed(laid)
	end_test()

func stair_ends_closed(laid: BakedMapLoad.Loaded) -> void:
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	var open: PackedStringArray = []
	var looked := 0
	for id: String in laid.catalogue.room_table.ids():
		if laid.catalogue.room_table.leads(id, "up").is_empty() \
				or not Ceiling.outline_of(laid.catalogue, laid.overlay, id)["kind"] in [Ceiling.HEWN, Ceiling.VAULT]:
			continue
		var view := MapRoomView.new()
		view.build_map_room(laid.catalogue, laid.overlay, id, index)
		var plan: Dictionary = Ceiling.plan_for(view, laid.catalogue, laid.overlay)
		view.free()
		if bool(plan["domed"]) or Ceiling.broken_stone(plan):
			continue
		for side: int in [0, 2]:
			var hole: Rect2 = plan["hole"]
			if not Ceiling.hole_touches(hole, side) or Ceiling.side_runs_on(plan, side):
				continue
			var spans: Array[Vector2] = [Vector2(hole.position.y, hole.end.y)]
			var z: float = (spans[0].x + spans[0].y) / 2.0
			if absf(Ceiling.vault_height(plan, z) - float(plan["edge"])) < 0.1:
				z = 0.0 if spans[0].x < 0.0 and spans[0].y > 0.0 else spans[0].x if absf(spans[0].x) < absf(spans[0].y) else spans[0].y
				z += 0.1 if z < spans[0].y - 0.1 else -0.1
			var crown: float = Ceiling.vault_height(plan, z)
			if crown - float(plan["edge"]) < 0.1:
				continue
			looked += 1
			var outward: float = -1.0 if side == 0 else 1.0
			var at := Vector3(outward * (Grid.SIZE / 2.0 - 0.5), (float(plan["edge"]) + crown) / 2.0, z)
			if not meets(Ceiling.mesh_for(plan), at, at + Vector3.RIGHT * outward):
				open.append("%s/%d" % [id, side])
	print("stair ends: %d looked at, %d open" % [looked, open.size()])
	check(looked > 0, "the map has stair openings at the end of a vault")
	check(open.is_empty(), "a vault's end is closed under a stair opening: %d of %d open, first %s" % [open.size(), looked, ", ".join(open.slice(0, 12))])

func meets(mesh: ArrayMesh, from: Vector3, to: Vector3) -> bool:
	var faces: PackedVector3Array = mesh.get_faces()
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false
