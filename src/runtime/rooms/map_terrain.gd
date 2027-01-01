class_name MapTerrain
extends RefCounted

static func build(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> void:
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, room.id, knowledge)
	room.ground_facts.take(ground.facts)
	for name: String in ground.metas:
		if ground.metas[name] == null:
			room.remove_meta(name)
		else:
			room.set_meta(name, ground.metas[name])
	room.ground_across = ground.ground_across
	if ground.shaped and room.ground_facts.shaped != null:
		(room.ground_facts.shaped as ShapedRooms).add(room)
	if room.has_meta("floor_mesh"):
		room.remove_meta("floor_mesh")
	room.floor_inputs = {}
	room.floor_laid = false
	room.floor_undrawn = false
	room.floor_transform = Transform3D.IDENTITY
	room.floor_look = null
	room.floor_picture = null
	var in_city: bool = MallornFrames.laid(room.id)
	if ground.laid and not room.aloft and not in_city:
		var sink: RoomSink = RoomTiles.sink_of(catalogue, room.id, overlay, knowledge)
		if RoomTiles.ground_row(catalogue, room.id, overlay, knowledge) < 0:
			var flat := ground.produce()
			if sink != null:
				flat.prop_plan = sink.prop_plan
				for batch: Dictionary in sink.batches:
					if batch["part"] != RoomSink.GROUND:
						flat.batches.append(batch)
			sink = flat
		room.room_sink = sink
		room.prop_plan = sink.prop_plan
		var plans: RoomPlans = room.plans if ground.deferring and room.plans != null and room.plans.deferring else null
		var picture: FloorPicture = FloorPictureJob.begin(room.plans, plans != null, catalogue, ground)
		FrameBudget.begin(&"room.attach", room.id)
		RoomAttach.ground(room, sink, plans, picture)
		FrameBudget.end(&"room.attach")
		if room.floor_laid and not room.floor_undrawn and int(room.floor_inputs.get("terrain_type", 0)) in FloorSlots.WATER_TYPES:
			build_floor_water(room, catalogue, picture)
	else:
		room.prop_plan = RoomTiles.props_of(catalogue, room.id, overlay, knowledge)
	if not ground.dressed or in_city:
		return
	if room.terrain == "UNDERWATER":
		build_water_over(room, catalogue)
	if not ZoneDressing.dressed(catalogue, room.id): return
	if room.cave and WallKits.available(room.masonry):
		FrameBudget.begin(&"room.dressing", room.id)
		var cave_bytes: int = GpuReadback.gpu_bytes()
		TerrainDressing.build_cave_details(room, catalogue)
		GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - cave_bytes)
		FrameBudget.end(&"room.dressing")
		return
	if room.indoor: return
	if room.has_meta("aloft") or RockSite.stands_on_one(catalogue, room.id): return
	if catalogue.layout.ground.raise_of(room.id) > ElevationRead.SAME \
			and str(catalogue.layout.elevation_record(room.id).get("kind", "")) == "tree":
		room.set_meta("canopy", true)
	FrameBudget.begin(&"room.dressing", room.id)
	var bytes: int = GpuReadback.gpu_bytes()
	var copies: int = int(GpuReadback.count()["copies"]) if GpuReadback.logging() else 0
	var began: int = Time.get_ticks_usec()
	TerrainDressing.build_details(room, catalogue, patch, overlay)
	GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - bytes)
	if GpuReadback.logging():
		print("DRESS room=%s frame=%d ms=%.1f gpu_new_mb=%.1f copies=%d" % [room.id, Engine.get_process_frames(),
			(Time.get_ticks_usec() - began) / 1000.0, (GpuReadback.gpu_bytes() - bytes) / 1048576.0, int(GpuReadback.count()["copies"]) - copies])
	FrameBudget.end(&"room.dressing")

static func bank_slopes(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	return (RoomFloor.bank_profile(catalogue, room.id, room.ground_across)["slopes"] as Array)[0]

static func bank_shades(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	return (RoomFloor.bank_profile(catalogue, room.id, room.ground_across)["shades"] as Array)[0]

const WATER_OVER: float = Grid.LEVEL_HEIGHT * 0.86
const SHEET: String = "WaterSheet"

static func build_water_over(room: MapRoomView, catalogue: MapCatalogue) -> void:
	room.add_child(water_sheet(room, catalogue, ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE)), Transform3D(Basis.IDENTITY, Vector3.UP * WATER_OVER), "WaterOver"))

static func build_floor_water(room: MapRoomView, catalogue: MapCatalogue, picture: FloorPicture = null) -> MeshInstance3D:
	var ground: Node3D = RoomGroundFrame.ground_node(room)
	var floor := ground.get_node_or_null(RoomAttach.GROUND_NODE) as MeshInstance3D
	var mesh: Mesh = floor.mesh if floor != null else ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))
	var sheet: MeshInstance3D = water_sheet(room, catalogue, mesh, room.floor_transform.translated(Vector3.UP * SurfaceRank.offset(SurfaceRank.Layer.WATER_SHEET)), SHEET)
	sheet.set_meta(StandClear.WALKABLE, true)
	ground.add_child(sheet)
	if picture != null:
		sheet.visible = false
		picture.attach(sheet.material_override as ShaderMaterial, WaterLook.fit_sheet.bind(sheet))
	return sheet

static func see_through_floor(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var floor := RoomGroundFrame.ground_node(room).get_node_or_null(RoomAttach.GROUND_NODE) as Node3D
	if floor != null:
		floor.visible = false
	room.set_meta("see_through", true)
	if catalogue.layout.ground.ground_type(room.id) in GroundKinds.WATER_TYPES:
		var sheet: MeshInstance3D = sheet_of(room)
		if sheet == null:
			sheet = build_floor_water(room, catalogue)
		else:
			sheet.visible = true
			(PieceSurfaces.own_override(sheet) as ShaderMaterial).set_shader_parameter("room_look", false)
		if RoomFloor.sea_look(catalogue, room.id, room._overlay, room.sky):
			var material := PieceSurfaces.own_override(sheet) as ShaderMaterial
			material.set_shader_parameter("open_sea", 1.0)
			material.set_shader_parameter("sea_color", RoomFloor.SEA_COLOUR)

static func warm_drawn() -> Array[Dictionary]:
	var meshes: Array[Mesh] = [ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))]
	meshes.append_array(RoomAttach.warm_floor_meshes())
	var drawn: Array[Dictionary] = []
	for mesh: Mesh in meshes:
		var sheet := MeshInstance3D.new()
		sheet.mesh = mesh
		sheet.material_override = MaterialLibrary.shaded(WaterShaders.SURFACE_PLAIN)
		drawn.append({"piece": sheet, "needs": {"feature": FeatureGroups.WATER_PLAIN}})
	return drawn

static func sheet_of(room: MapRoomView) -> MeshInstance3D:
	return RoomGroundFrame.ground_node(room).get_node_or_null(SHEET) as MeshInstance3D

static func refresh_sheet(room: MapRoomView) -> void:
	var sheet: MeshInstance3D = sheet_of(room)
	if sheet == null or room.has_meta("see_through"):
		return
	var held: Dictionary = room.floor_inputs
	WaterShaders.apply_inputs(PieceSurfaces.own_override(sheet) as ShaderMaterial,
		WaterLook.sheet_inputs(held, int(held.get("terrain_type", 0)), int(held.get("floor_kind", 0))))

static func water_sheet(room: MapRoomView, catalogue: MapCatalogue, mesh: Mesh, transform: Transform3D, sheet_name: String) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.name = sheet_name
	view.mesh = mesh
	view.transform = transform
	var material := ShaderMaterial.new()
	WaterShaders.bind_surface(view, material)
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(room.id)
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	var params: Dictionary = {"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z), "room_scale": layout.dims_of(room.id)}
	RoomFloor.set_corner_flows(params, catalogue, room.id)
	WaterShaders.apply_inputs(material, params)
	var held: Dictionary = room.floor_inputs
	WaterShaders.apply_inputs(material, WaterLook.sheet_inputs(held, int(held.get("terrain_type", 0)), int(held.get("floor_kind", 0))))
	DrawReach.none(view)
	view.set_meta("decorative", true)
	return view
