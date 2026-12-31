class_name MapTerrain
extends RefCounted
const LapSpy_map_terrain = preload("res://tools/lap_spy.gd")

static func build(room: MapRoomView, catalogue: MapCatalogue, patch: Dictionary, overlay: MapOverlay = null) -> void:
	LapSpy_map_terrain.lap("map_terrain:5")
	var knowledge: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	LapSpy_map_terrain.lap("map_terrain:6")
	var ground: RoomFloor = RoomFloor.of(catalogue, overlay, room.id, knowledge)
	LapSpy_map_terrain.lap("map_terrain:7")
	room.ground_facts.take(ground.facts)
	LapSpy_map_terrain.lap("map_terrain:8")
	for name: String in ground.metas:
		LapSpy_map_terrain.lap("map_terrain:9")
		if ground.metas[name] == null:
			LapSpy_map_terrain.lap("map_terrain:10")
			room.remove_meta(name)
		else:
			LapSpy_map_terrain.lap("map_terrain:12")
			room.set_meta(name, ground.metas[name])
	LapSpy_map_terrain.lap("map_terrain:13")
	room.ground_across = ground.ground_across
	LapSpy_map_terrain.lap("map_terrain:14")
	if ground.shaped and room.ground_facts.shaped != null:
		LapSpy_map_terrain.lap("map_terrain:15")
		(room.ground_facts.shaped as ShapedRooms).add(room)
	LapSpy_map_terrain.lap("map_terrain:16")
	if room.has_meta("floor_mesh"):
		LapSpy_map_terrain.lap("map_terrain:17")
		room.remove_meta("floor_mesh")
	LapSpy_map_terrain.lap("map_terrain:18")
	room.floor_inputs = {}
	LapSpy_map_terrain.lap("map_terrain:19")
	room.floor_laid = false
	LapSpy_map_terrain.lap("map_terrain:20")
	room.floor_undrawn = false
	LapSpy_map_terrain.lap("map_terrain:21")
	room.floor_transform = Transform3D.IDENTITY
	LapSpy_map_terrain.lap("map_terrain:22")
	room.floor_look = null
	LapSpy_map_terrain.lap("map_terrain:23")
	room.floor_picture = null
	LapSpy_map_terrain.lap("map_terrain:24")
	var in_city: bool = MallornFrames.laid(room.id)
	LapSpy_map_terrain.lap("map_terrain:25")
	if ground.laid and not room.aloft and not in_city:
		LapSpy_map_terrain.lap("map_terrain:26")
		var sink: RoomSink = RoomTiles.sink_of(catalogue, room.id, overlay, knowledge)
		LapSpy_map_terrain.lap("map_terrain:27")
		if RoomTiles.ground_row(catalogue, room.id, overlay, knowledge) < 0:
			LapSpy_map_terrain.lap("map_terrain:28")
			var flat := ground.produce()
			LapSpy_map_terrain.lap("map_terrain:29")
			if sink != null:
				LapSpy_map_terrain.lap("map_terrain:30")
				flat.prop_plan = sink.prop_plan
				LapSpy_map_terrain.lap("map_terrain:31")
				for batch: Dictionary in sink.batches:
					LapSpy_map_terrain.lap("map_terrain:32")
					if batch["part"] != RoomSink.GROUND:
						LapSpy_map_terrain.lap("map_terrain:33")
						flat.batches.append(batch)
			LapSpy_map_terrain.lap("map_terrain:34")
			sink = flat
		LapSpy_map_terrain.lap("map_terrain:35")
		room.room_sink = sink
		LapSpy_map_terrain.lap("map_terrain:36")
		room.prop_plan = sink.prop_plan
		LapSpy_map_terrain.lap("map_terrain:37")
		var plans: RoomPlans = room.plans if ground.deferring and room.plans != null and room.plans.deferring else null
		LapSpy_map_terrain.lap("map_terrain:38")
		var picture: FloorPicture = FloorPictureJob.begin(room.plans, plans != null, catalogue, ground)
		LapSpy_map_terrain.lap("map_terrain:39")
		FrameBudget.begin(&"room.attach", room.id)
		LapSpy_map_terrain.lap("map_terrain:40")
		RoomAttach.ground(room, sink, plans, picture)
		LapSpy_map_terrain.lap("map_terrain:41")
		FrameBudget.end(&"room.attach")
		LapSpy_map_terrain.lap("map_terrain:42")
		if room.floor_laid and not room.floor_undrawn and int(room.floor_inputs.get("terrain_type", 0)) in FloorSlots.WATER_TYPES:
			LapSpy_map_terrain.lap("map_terrain:43")
			build_floor_water(room, catalogue, picture)
	else:
		LapSpy_map_terrain.lap("map_terrain:45")
		room.prop_plan = RoomTiles.props_of(catalogue, room.id, overlay, knowledge)
	LapSpy_map_terrain.lap("map_terrain:46")
	if not ground.dressed or in_city:
		LapSpy_map_terrain.lap("map_terrain:47")
		return
	LapSpy_map_terrain.lap("map_terrain:48")
	if room.terrain == "UNDERWATER":
		LapSpy_map_terrain.lap("map_terrain:49")
		build_water_over(room, catalogue)
	LapSpy_map_terrain.lap("map_terrain:50")
	if not ZoneDressing.dressed(catalogue, room.id): return
	LapSpy_map_terrain.lap("map_terrain:51")
	if room.cave and WallKits.available(room.masonry):
		LapSpy_map_terrain.lap("map_terrain:52")
		FrameBudget.begin(&"room.dressing", room.id)
		LapSpy_map_terrain.lap("map_terrain:53")
		var cave_bytes: int = GpuReadback.gpu_bytes()
		LapSpy_map_terrain.lap("map_terrain:54")
		TerrainDressing.build_cave_details(room, catalogue)
		LapSpy_map_terrain.lap("map_terrain:55")
		GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - cave_bytes)
		LapSpy_map_terrain.lap("map_terrain:56")
		FrameBudget.end(&"room.dressing")
		LapSpy_map_terrain.lap("map_terrain:57")
		return
	LapSpy_map_terrain.lap("map_terrain:58")
	if room.indoor: return
	LapSpy_map_terrain.lap("map_terrain:59")
	if room.has_meta("aloft"): return
	LapSpy_map_terrain.lap("map_terrain:60")
	if catalogue.layout.ground.raise_of(room.id) > ElevationRead.SAME \
			and str(catalogue.layout.elevation_record(room.id).get("kind", "")) == "tree":
		LapSpy_map_terrain.lap("map_terrain:62")
		room.set_meta("canopy", true)
	LapSpy_map_terrain.lap("map_terrain:63")
	FrameBudget.begin(&"room.dressing", room.id)
	LapSpy_map_terrain.lap("map_terrain:64")
	var bytes: int = GpuReadback.gpu_bytes()
	LapSpy_map_terrain.lap("map_terrain:65")
	var copies: int = int(GpuReadback.count()["copies"]) if GpuReadback.logging() else 0
	LapSpy_map_terrain.lap("map_terrain:66")
	var began: int = Time.get_ticks_usec()
	LapSpy_map_terrain.lap("map_terrain:67")
	TerrainDressing.build_details(room, catalogue, patch, overlay)
	LapSpy_map_terrain.lap("map_terrain:68")
	GpuReadback.charge(&"room.dressing", GpuReadback.gpu_bytes() - bytes)
	LapSpy_map_terrain.lap("map_terrain:69")
	if GpuReadback.logging():
		LapSpy_map_terrain.lap("map_terrain:70")
		print("DRESS room=%s frame=%d ms=%.1f gpu_new_mb=%.1f copies=%d" % [room.id, Engine.get_process_frames(),
			(Time.get_ticks_usec() - began) / 1000.0, (GpuReadback.gpu_bytes() - bytes) / 1048576.0, int(GpuReadback.count()["copies"]) - copies])
	LapSpy_map_terrain.lap("map_terrain:72")
	FrameBudget.end(&"room.dressing")

static func bank_slopes(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	LapSpy_map_terrain.lap("map_terrain:75")
	return (RoomFloor.bank_profile(catalogue, room.id, room.ground_across)["slopes"] as Array)[0]

static func bank_shades(catalogue: MapCatalogue, room: MapRoomView) -> Vector4:
	LapSpy_map_terrain.lap("map_terrain:78")
	return (RoomFloor.bank_profile(catalogue, room.id, room.ground_across)["shades"] as Array)[0]

const WATER_OVER: float = Grid.LEVEL_HEIGHT * 0.86
const SHEET: String = "WaterSheet"

static func build_water_over(room: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_map_terrain.lap("map_terrain:84")
	room.add_child(water_sheet(room, catalogue, ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE)), Transform3D(Basis.IDENTITY, Vector3.UP * WATER_OVER), "WaterOver"))

static func build_floor_water(room: MapRoomView, catalogue: MapCatalogue, picture: FloorPicture = null) -> MeshInstance3D:
	LapSpy_map_terrain.lap("map_terrain:87")
	var ground: Node3D = RoomGroundFrame.ground_node(room)
	LapSpy_map_terrain.lap("map_terrain:88")
	var floor := ground.get_node_or_null(RoomAttach.GROUND_NODE) as MeshInstance3D
	LapSpy_map_terrain.lap("map_terrain:89")
	var mesh: Mesh = floor.mesh if floor != null else ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))
	LapSpy_map_terrain.lap("map_terrain:90")
	var sheet: MeshInstance3D = water_sheet(room, catalogue, mesh, room.floor_transform.translated(Vector3.UP * SurfaceRank.offset(SurfaceRank.Layer.WATER_SHEET)), SHEET)
	LapSpy_map_terrain.lap("map_terrain:91")
	sheet.set_meta(StandClear.WALKABLE, true)
	LapSpy_map_terrain.lap("map_terrain:92")
	ground.add_child(sheet)
	LapSpy_map_terrain.lap("map_terrain:93")
	if picture != null:
		LapSpy_map_terrain.lap("map_terrain:94")
		sheet.visible = false
		LapSpy_map_terrain.lap("map_terrain:95")
		picture.attach(sheet.material_override as ShaderMaterial, WaterLook.fit_sheet.bind(sheet))
	LapSpy_map_terrain.lap("map_terrain:96")
	return sheet

static func see_through_floor(room: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_map_terrain.lap("map_terrain:99")
	var floor := RoomGroundFrame.ground_node(room).get_node_or_null(RoomAttach.GROUND_NODE) as Node3D
	LapSpy_map_terrain.lap("map_terrain:100")
	if floor != null:
		LapSpy_map_terrain.lap("map_terrain:101")
		floor.visible = false
	LapSpy_map_terrain.lap("map_terrain:102")
	room.set_meta("see_through", true)
	LapSpy_map_terrain.lap("map_terrain:103")
	if catalogue.layout.ground.ground_type(room.id) in GroundKinds.WATER_TYPES:
		LapSpy_map_terrain.lap("map_terrain:104")
		var sheet: MeshInstance3D = sheet_of(room)
		LapSpy_map_terrain.lap("map_terrain:105")
		if sheet == null:
			LapSpy_map_terrain.lap("map_terrain:106")
			sheet = build_floor_water(room, catalogue)
		else:
			LapSpy_map_terrain.lap("map_terrain:108")
			sheet.visible = true
			LapSpy_map_terrain.lap("map_terrain:109")
			(PieceSurfaces.own_override(sheet) as ShaderMaterial).set_shader_parameter("room_look", false)
		LapSpy_map_terrain.lap("map_terrain:110")
		if RoomFloor.sea_look(catalogue, room.id, room._overlay, room.sky):
			LapSpy_map_terrain.lap("map_terrain:111")
			var material := PieceSurfaces.own_override(sheet) as ShaderMaterial
			LapSpy_map_terrain.lap("map_terrain:112")
			material.set_shader_parameter("open_sea", 1.0)
			LapSpy_map_terrain.lap("map_terrain:113")
			material.set_shader_parameter("sea_color", RoomFloor.SEA_COLOUR)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_map_terrain.lap("map_terrain:116")
	var meshes: Array[Mesh] = [ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))]
	LapSpy_map_terrain.lap("map_terrain:117")
	meshes.append_array(RoomAttach.warm_floor_meshes())
	LapSpy_map_terrain.lap("map_terrain:118")
	var drawn: Array[Dictionary] = []
	LapSpy_map_terrain.lap("map_terrain:119")
	for mesh: Mesh in meshes:
		LapSpy_map_terrain.lap("map_terrain:120")
		var sheet := MeshInstance3D.new()
		LapSpy_map_terrain.lap("map_terrain:121")
		sheet.mesh = mesh
		LapSpy_map_terrain.lap("map_terrain:122")
		sheet.material_override = MaterialLibrary.shaded(WaterShaders.SURFACE_PLAIN)
		LapSpy_map_terrain.lap("map_terrain:123")
		drawn.append({"piece": sheet, "needs": {"feature": FeatureGroups.WATER_PLAIN}})
	LapSpy_map_terrain.lap("map_terrain:124")
	return drawn

static func sheet_of(room: MapRoomView) -> MeshInstance3D:
	LapSpy_map_terrain.lap("map_terrain:127")
	return RoomGroundFrame.ground_node(room).get_node_or_null(SHEET) as MeshInstance3D

static func refresh_sheet(room: MapRoomView) -> void:
	LapSpy_map_terrain.lap("map_terrain:130")
	var sheet: MeshInstance3D = sheet_of(room)
	LapSpy_map_terrain.lap("map_terrain:131")
	if sheet == null or room.has_meta("see_through"):
		LapSpy_map_terrain.lap("map_terrain:132")
		return
	LapSpy_map_terrain.lap("map_terrain:133")
	var held: Dictionary = room.floor_inputs
	LapSpy_map_terrain.lap("map_terrain:134")
	WaterShaders.apply_inputs(PieceSurfaces.own_override(sheet) as ShaderMaterial,
		WaterLook.sheet_inputs(held, int(held.get("terrain_type", 0)), int(held.get("floor_kind", 0))))

static func water_sheet(room: MapRoomView, catalogue: MapCatalogue, mesh: Mesh, transform: Transform3D, sheet_name: String) -> MeshInstance3D:
	LapSpy_map_terrain.lap("map_terrain:138")
	var view := MeshInstance3D.new()
	LapSpy_map_terrain.lap("map_terrain:139")
	view.name = sheet_name
	LapSpy_map_terrain.lap("map_terrain:140")
	view.mesh = mesh
	LapSpy_map_terrain.lap("map_terrain:141")
	view.transform = transform
	LapSpy_map_terrain.lap("map_terrain:142")
	var material := ShaderMaterial.new()
	LapSpy_map_terrain.lap("map_terrain:143")
	WaterShaders.bind_surface(view, material)
	LapSpy_map_terrain.lap("map_terrain:144")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_terrain.lap("map_terrain:145")
	var cell: Vector3i = layout.cell_of(room.id)
	LapSpy_map_terrain.lap("map_terrain:146")
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	LapSpy_map_terrain.lap("map_terrain:147")
	var params: Dictionary = {"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z), "room_scale": layout.dims_of(room.id)}
	LapSpy_map_terrain.lap("map_terrain:148")
	RoomFloor.set_corner_flows(params, catalogue, room.id)
	LapSpy_map_terrain.lap("map_terrain:149")
	WaterShaders.apply_inputs(material, params)
	LapSpy_map_terrain.lap("map_terrain:150")
	var held: Dictionary = room.floor_inputs
	LapSpy_map_terrain.lap("map_terrain:151")
	WaterShaders.apply_inputs(material, WaterLook.sheet_inputs(held, int(held.get("terrain_type", 0)), int(held.get("floor_kind", 0))))
	LapSpy_map_terrain.lap("map_terrain:152")
	DrawReach.none(view)
	LapSpy_map_terrain.lap("map_terrain:153")
	view.set_meta("decorative", true)
	LapSpy_map_terrain.lap("map_terrain:154")
	return view
