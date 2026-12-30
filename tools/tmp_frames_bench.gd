extends SceneTree

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var walls: Array[Array] = []
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "crowns")
	for anchor: String in crowns:
		var plan := TypedRead.dict(crowns, anchor)
		var ground := TypedRead.arr(plan, "miniature_ground")
		var finish := {"plan": plan, "offset": [1.0, 2.0]}
		var rooms := TypedRead.dict(plan, "frames")
		for room: String in rooms:
			for side: String in TypedRead.dict(rooms, room):
				var rows: Array = TypedRead.arr(TypedRead.dict(TypedRead.dict(rooms, room), side), "rows").map(func(at: Variant) -> Dictionary: return TypedRead.dict_of(ground[int(float(str(at)))]))
				if not rows.is_empty():
					walls.append([finish, rows])
	var kits := SideKitDraw.new()
	for turn: int in 3:
		var holder := Node3D.new()
		var from := Time.get_ticks_usec()
		for wall: Array in walls:
			var finish: Dictionary = wall[0]
			var rows: Array = wall[1]
			HouseKitCrown.stand_rows(holder, finish, rows, Vector3(12.0, 1.5, -20.0), "Frame", kits.frame_cuts)
		var took := Time.get_ticks_usec() - from
		var sum := HashingContext.new()
		sum.start(HashingContext.HASH_SHA256)
		for node: Node in holder.get_children():
			var mesh := (node as MeshInstance3D).mesh
			for surface: int in mesh.get_surface_count():
				sum.update(var_to_bytes(mesh.surface_get_arrays(surface)))
		print("BENCH turn=%d walls=%d nodes=%d ms=%.1f sum=%s" % [turn, walls.size(), holder.get_child_count(), took / 1000.0, sum.finish().hex_encode().left(16)])
		print("SPLIT ", HouseKitParts.x_t)
		HouseKitParts.x_t.clear()
		holder.free()
	quit(0)
