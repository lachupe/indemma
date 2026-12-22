class_name MapTerrain
extends RefCounted

const GROUND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain.gdshader")
const LAND_SHADER: Shader = preload("res://src/runtime/world/shaders/terrain_land.gdshader")
const FLOOR_NOISE: Texture2D = preload("res://assets/noise/fbm_tile.png")
const FLOOR_NOISE_PARAM: StringName = &"fbm_tile"

static func ground_material(shader: Shader = GROUND_SHADER, params: Dictionary = {}) -> ShaderMaterial:
	assert(shader == GROUND_SHADER or shader == LAND_SHADER, "a floor material is drawn by terrain or terrain_land")
	var made := MaterialLibrary.of_shader(shader, params) as ShaderMaterial
	made.set_shader_parameter(FLOOR_NOISE_PARAM, FLOOR_NOISE)
	return made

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
	if ground.laid and not room.aloft:
		var sink: RoomSink = RoomTiles.sink_of(catalogue, room.id, overlay, knowledge)
		if catalogue.layout.ground.building_sockets.has(room.id) or catalogue.layout.ground.building_approaches.has(room.id):
			var flat := ground.produce()
			if sink != null:
				flat.prop_plan = sink.prop_plan
				for batch: Dictionary in sink.batches:
					if batch["part"] != RoomSink.GROUND:
						flat.batches.append(batch)
			sink = flat
		elif sink == null:
			sink = ground.produce()
		room.room_sink = sink
		room.prop_plan = sink.prop_plan
		FrameBudget.begin(&"room.attach", room.id)
		RoomAttach.ground(room, sink, room.plans if ground.deferring and room.plans != null and room.plans.deferring else null)
		FrameBudget.end(&"room.attach")
	else:
		room.prop_plan = RoomTiles.props_of(catalogue, room.id, overlay, knowledge)
	if not ground.dressed:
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
	if room.has_meta("aloft"): return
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

static func build_water_over(room: MapRoomView, catalogue: MapCatalogue) -> void:
	build_water_sheet(room, catalogue, WATER_OVER, "WaterOver")

static func see_through_floor(room: MapRoomView, catalogue: MapCatalogue) -> void:
	var ground: Node3D = RoomGroundFrame.ground_node(room)
	var floor := ground.get_node_or_null(RoomAttach.GROUND_NODE) as Node3D
	var height: float = 0.0
	if floor != null:
		height = (ground.transform * floor.transform).origin.y
		floor.visible = false
	room.set_meta("see_through", true)
	if catalogue.layout.ground.ground_type(room.id) in GroundKinds.WATER_TYPES:
		var sheet: MeshInstance3D = build_water_sheet(room, catalogue, height, "WaterSeen")
		if RoomFloor.sea_look(catalogue, room.id, room._overlay, room.sky):
			var material := sheet.material_override as ShaderMaterial
			material.set_shader_parameter("open_sea", 1.0)
			material.set_shader_parameter("sea_color", RoomFloor.SEA_COLOUR)

static func warm_drawn() -> Array[Dictionary]:
	var sheet := MeshInstance3D.new()
	sheet.mesh = ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))
	sheet.material_override = MaterialLibrary.shaded(WaterShaders.SURFACE_PLAIN)
	return [{"piece": sheet, "needs": {"feature": FeatureGroups.WATER_PLAIN}}]

static func build_water_sheet(room: MapRoomView, catalogue: MapCatalogue, height: float, sheet_name: String) -> MeshInstance3D:
	var plane := ShapeLibrary.make_plane(Vector2(Grid.SIZE, Grid.SIZE))
	var view := MeshInstance3D.new()
	view.name = sheet_name
	view.mesh = plane
	view.position = Vector3(0.0, height, 0.0)
	var material := ShaderMaterial.new()
	WaterShaders.bind_surface(view, material)
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(room.id)
	var middle: Vector3 = RectIndex.size_offset(layout, room.id)
	var params: Dictionary = {"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z), "room_scale": layout.dims_of(room.id)}
	RoomFloor.set_corner_flows(params, catalogue, room.id)
	for name: String in params:
		material.set_shader_parameter(name, params[name])
	DrawReach.none(view)
	view.set_meta("decorative", true)
	room.add_child(view)
	return view
