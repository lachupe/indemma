extends "res://tools/long_frames_probe.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "900"))).timeout.connect(func() -> void:
		push_error("gem_stand_probe: out of time")
		quit(2))
	if not await load_world(HeadlessWorld.argument("start", local_reference("1578"))):
		return
	var surface: WorldSurfaceScript = app.catalogue.layout.ground.land.surface
	for row: Dictionary in surface.sockets:
		cold_row(row)
		await process_frame
	var floor_ids: Array = surface.floor_rooms()
	for id: String in floor_ids:
		if app.catalogue.room_table.has(id) and surface.socket_of(id).is_empty():
			var view: MapRoomView = view_for(id)
			var from: int = Time.get_ticks_usec()
			GemStand.stand(view, app.catalogue)
			print("FLOOR room=%s ms=%.1f" % [id, since(from)])
			view.free()
			await process_frame
	quit(0)

static func since(from: int) -> float:
	return (Time.get_ticks_usec() - from) / 1000.0

func view_for(id: String) -> MapRoomView:
	return app.window.make_view(id, app.catalogue.layout.frame_of(id))

func cold_row(row: Dictionary) -> void:
	var id: String = GemStand.carrier(row)
	var name: String = str(row.get("id", ""))
	if not app.catalogue.room_table.has(id):
		print("SKIP gem=%s carrier=%s" % [name, id])
		return
	var model: String = GemStand.piece_of(row)
	var parts: Array = TypedRead.arr(row, "parts") + TypedRead.arr(row, "plug")
	var pieces: Array[String] = []
	if not model.is_empty():
		pieces.append(model)
	for part: Variant in parts:
		var piece: String = str((part as Dictionary)["piece"])
		if not pieces.has(piece):
			pieces.append(piece)
	var from: int = Time.get_ticks_usec()
	for piece: String in pieces:
		var held: bool = NatureMeshes.cached(piece)
		var one: int = Time.get_ticks_usec()
		NatureMeshes.mesh(piece)
		print("MESH gem=%s piece=%s cached=%s ms=%.1f" % [name, piece, held, since(one)])
	var meshes_ms: float = since(from)
	var view: MapRoomView = view_for(id)
	var steps: Dictionary = {}
	var at: int = Time.get_ticks_usec()
	GemStand.hang_gates(view, app.catalogue, row)
	at = lap(steps, "gates", at)
	var spot: Transform3D = GemStand.spot_in(row, app.catalogue.layout, id)
	GemLeaves.hang(view, spot if not (row.get("leaves", []) as Array).is_empty() else Transform3D.IDENTITY, row, {}, app.catalogue)
	at = lap(steps, "leaves", at)
	var fort: Node3D = HouseKitCrown.stand_gem(app.catalogue.gem_drafts, TypedRead.text(row, "space"))
	if fort != null:
		fort.free()
	at = lap(steps, "fort", at)
	var lifted_model: bool = bool((NatureKit.entry_of(model).get("gem", {}) as Dictionary).get("lift", false))
	for piece: String in pieces:
		var node: MeshInstance3D = MapProps.kit_piece({"piece": piece}, view)
		at = lap(steps, "kit_piece", at)
		if node == null:
			continue
		if piece != model or lifted_model:
			colours(name, piece, node.mesh)
			at = lap(steps, "mean_colour", at)
			GemStand.lift(node, view)
			at = lap(steps, "lift_shade", at)
		node.free()
	if TypedRead.flag(row, "settlement"):
		SmallTown.stand(app.catalogue, row, view).free()
		at = lap(steps, "settlement", at)
	var ring: Node3D = PalisadeRing.of_row(row, app.catalogue)
	if ring != null:
		ring.free()
	lap(steps, "ring", at)
	view.free()
	var again: MapRoomView = view_for(id)
	var warm: int = Time.get_ticks_usec()
	GemStand.stand(again, app.catalogue)
	var warm_ms: float = since(warm)
	again.free()
	var words: PackedStringArray = []
	var total: float = 0.0
	for part_name: String in steps:
		words.append("%s=%.1f" % [part_name, steps[part_name]])
		total += float(steps[part_name])
	print("GEM gem=%s room=%s pieces=%d parts=%d meshes_ms=%.1f cold_ms=%.1f warm_stand_ms=%.1f %s" % [name, id, pieces.size(), parts.size(), meshes_ms, total, warm_ms, " ".join(words)])

static func lap(steps: Dictionary, part_name: String, from: int) -> int:
	var now: int = Time.get_ticks_usec()
	steps[part_name] = float(steps.get(part_name, 0.0)) + (now - from) / 1000.0
	return now

func colours(name: String, piece: String, mesh: Mesh) -> void:
	for surface: int in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		var cached: bool = mesh.has_meta("mean_colour_%d" % surface)
		var read_ms: float = 0.0
		var open_ms: float = 0.0
		var size: String = "none"
		if not cached and source != null and source.albedo_texture != null:
			var from: int = Time.get_ticks_usec()
			var picture: Image = GpuReadback.image(source.albedo_texture)
			read_ms = since(from)
			if picture != null and not picture.is_empty():
				size = "%dx%d/%d" % [picture.get_width(), picture.get_height(), picture.get_format()]
				from = Time.get_ticks_usec()
				if picture.is_compressed():
					picture.decompress()
				open_ms = since(from)
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var drawn: PackedInt32Array = []
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			drawn = arrays[Mesh.ARRAY_INDEX]
		var from_all: int = Time.get_ticks_usec()
		Palette.mean_colour(mesh, surface)
		print("COLOUR gem=%s piece=%s surface=%d cached=%s tris=%d texture=%s read_ms=%.1f decompress_ms=%.1f mean_ms=%.1f" % [name, piece, surface, cached, roundi(drawn.size() / 3.0), size, read_ms, open_ms, since(from_all)])
