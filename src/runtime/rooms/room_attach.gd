class_name RoomAttach
extends RefCounted

const GROUND_NODE: String = "TerrainSurface"
const LAND_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_floor.gdshader")
const LAND_CUT_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_floor_cut.gdshader")
const WATER_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_water.gdshader")
const BOTTOM_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_bottom.gdshader")
const FLOOR_NOISE: Texture2D = preload("res://assets/noise/fbm_tile.png")
const FLOOR_NOISE_PARAM: StringName = &"fbm_tile"
const WARM_FLOORS: Array[int] = [0, GroundKinds.TYPES["WATER"], GroundKinds.TYPES["UNDERWATER"]]

const FLOOR_MAPS: StringName = &"room_floor_maps"
const PICTURE_META: StringName = &"floor_picture"

static func floor_sample(layer: int) -> Vector4:
	var mean: Array = CoverCodecs.LAYER_TABLE[layer]
	return Vector4(mean[0], mean[1], mean[2], layer)

static func bind_floor_maps(catalogue: MapCatalogue, maps: Dictionary[String, Texture]) -> void:
	if catalogue == null:
		return
	if maps.is_empty():
		catalogue.derived_drop(FLOOR_MAPS)
		return
	var params: Dictionary = {
		"floor_grain_on": true,
		"earth_sample": floor_sample(CoverCodecs.LAYER_PACKED_EARTH),
		"gravel_sample": floor_sample(CoverCodecs.LAYER_GRAVEL),
		"stone_sample": floor_sample(CoverCodecs.LAYER_GRANITE),
		"rock_sample": floor_sample(CoverCodecs.LAYER_CAVE_ROCK),
	}
	params.merge(maps)
	catalogue.derived_set(FLOOR_MAPS, GroundProducer.LAND, params)

static func frontage_span(rect: Rect2, neighbour: Rect2, side: int) -> Vector2:
	var axis := 1 - side % 2
	var overlap := RectIndex.overlap_along(rect, neighbour, side) - Vector2.ONE * rect.get_center()[axis]
	return (Vector2(-overlap.y, -overlap.x) if axis == 1 else overlap) * Grid.SIZE

static func doorway(face: Dictionary, side: int, scale: Vector2) -> Vector2:
	if face.is_empty() or TypedRead.flag(face, "secret"):
		return Vector2.ZERO
	var opening := WayObject.window_transform(face).origin
	var width := TypedRead.num(TypedRead.dict(face, "window"), "width")
	return Vector2(opening.z if side % 2 == 0 else opening.x, width * 0.5) * scale[1 - side % 2]

static func frontage(view: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	if view.bridge or view.aloft or catalogue == null or catalogue.layout == null or not catalogue.rooms.has(view.id):
		return {}
	if BakedRooms.sky(catalogue, view.id) != BakedRooms.OPEN:
		return {}
	var layout := catalogue.layout
	var rect := layout.rect_of(view.id)
	var owners := BuildingIndex.resolved(catalogue, "owners")
	var spans: Array = [[], [], [], []]
	var centres := Vector4.ZERO
	var widths := Vector4.ZERO
	var found := false
	var street := HouseKitCrown.street_widths(view.id) if view.terrain == "CITY" else Vector4.ZERO
	for side: int in Grid.SIDES.size():
		var neighbours := layout.beside(view.id, side)
		var face := HouseDoor.known_face(catalogue, view.id, Grid.SIDES[side])
		var target := TypedRead.text(face, "far")
		if street.y > 0.0:
			var access := doorway(StreetDressing.way_on(catalogue, view.id, side), side, rect.size)
			centres[side] = access.x
			widths[side] = access.y
		for id: String in neighbours:
			if not owners.has(id) and (BakedRooms.sky(catalogue, id) != BakedRooms.ROOFED or not layout.terrain_of(id) in ["CITY", "INDOORS"]):
				continue
			var span := frontage_span(rect, layout.rect_of(id), side)
			if span.y <= span.x:
				continue
			found = true
			spans[side].append(span)
			if id == target and street.y == 0.0:
				var entry := doorway(face, side, rect.size)
				centres[side] = entry.x
				widths[side] = entry.y
	if not found and street.y == 0.0:
		return {}
	var params := {"house_fronts": RoadLines.span_vectors(spans), "entry_centres": centres, "entry_half_widths": widths, "has_frontage": found}
	if street.y > 0.0:
		params["street_widths"] = street
	return params

static func floor_shader(terrain_type: int, cut: bool = false) -> Shader:
	if terrain_type == GroundKinds.TYPES["UNDERWATER"]:
		return BOTTOM_FLOOR
	if terrain_type >= GroundKinds.TYPES["WATER"]:
		return WATER_FLOOR
	return LAND_CUT_FLOOR if cut else LAND_FLOOR

static func is_land_floor(shader: Shader) -> bool:
	return shader == LAND_FLOOR or shader == LAND_CUT_FLOOR

static func ground_material(catalogue: MapCatalogue, params: Dictionary, yard: bool = false, picture: Dictionary = {}) -> ShaderMaterial:
	var shader := floor_shader(int(params.get("terrain_type", 0)), params.get("land_sides", Vector4.ZERO) != Vector4.ZERO)
	if not is_land_floor(shader):
		var made := MaterialLibrary.of_shader(shader, params) as ShaderMaterial
		made.set_shader_parameter(FLOOR_NOISE_PARAM, FLOOR_NOISE)
		return made
	if catalogue != null:
		var maps: Variant = catalogue.derived_get(FLOOR_MAPS, GroundProducer.LAND)
		if maps is Dictionary:
			params = params.merged(maps)
			if yard and RenderPath.method() != "gl_compatibility":
				params["yard_sample"] = floor_sample(CoverCodecs.LAYER_WORN_GROUND)
	var land := MaterialLibrary.of_shader(shader, FloorSlots.inputs_for(params, picture)) as ShaderMaterial
	land.set_meta(PICTURE_META, picture)
	return land

static func set_land_fact(material: ShaderMaterial, inputs: Dictionary, name: String) -> void:
	if StringName(name) in FloorSlots.FITTED:
		var fitted: Dictionary = FloorSlots.fitted(inputs, TypedRead.dict_of(material.get_meta(PICTURE_META, {})))
		for uniform: String in fitted:
			material.set_shader_parameter(uniform, fitted[uniform])
	elif StringName(name) in FloorSlots.PASSED:
		material.set_shader_parameter(name, inputs[name])

static func warm_drawn() -> Array[Dictionary]:
	var lifted := PackedFloat32Array()
	lifted.resize(ReliefMaths.LIFT_AT + 10)
	var warm: Array[Dictionary] = []
	for terrain_type: int in WARM_FLOORS:
		warm.append({"terrain_type": terrain_type})
	warm.append({"terrain_type": 0, "land_sides": Vector4(1.0, 0.0, 0.0, 0.0)})
	var drawn: Array[Dictionary] = []
	for params: Dictionary in warm:
		for arrays: Array in [GroundProducer.flat_arrays([Rect2(0.0, 0.0, 1.0, 1.0)], 0.0),
				GroundProducer.relief_arrays(lifted, [], 0.0, PackedFloat32Array(), PackedFloat32Array())]:
			var mesh := ArrayMesh.new()
			GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.material_override = ground_material(null, params)
			drawn.append({"piece": piece})
	return drawn

static func ground(view: MapRoomView, sink: RoomSink, plans: RoomPlans) -> void:
	var ground_batches: Array[Dictionary] = sink.of_part(RoomSink.GROUND)
	if ground_batches.is_empty():
		return
	var batch: Dictionary = ground_batches[0]
	var record: Dictionary = batch["record"]
	var site := frontage(view, view.catalogue_of())
	var yard := view.terrain == "FIELD" and not site.is_empty()
	var params := TypedRead.dict(record, "params")
	if batch["key"] == GroundProducer.LAND and not site.is_empty():
		params = params.merged(site)
	var transform: Transform3D = record.get("transform", Transform3D.IDENTITY)
	var undrawn: bool = bool(record.get("hidden", false)) or view.has_meta(CaveRoomField.META)
	view.floor_inputs = params.duplicate()
	view.floor_laid = true
	view.floor_undrawn = undrawn
	view.floor_transform = transform
	var relief: bool = bool(record.get("relief", false))
	if undrawn and not relief:
		return
	var mesh: ArrayMesh = sink.floors[0] if not sink.floors.is_empty() else ground_mesh(batch, plans)
	if relief:
		view.set_meta("floor_mesh", mesh)
	if undrawn:
		return
	var node := MeshInstance3D.new()
	node.name = GROUND_NODE
	node.transform = transform
	node.mesh = mesh
	node.material_override = ground_material(view.catalogue_of(), params, yard)
	DrawReach.none(node)
	for told: Signal in [node.visibility_changed, node.tree_entered, node.tree_exited]:
		told.connect(view.floor_changed.emit)
	RoomGroundFrame.ground_node(view).add_child(node)

static func floor_material(view: MapRoomView) -> ShaderMaterial:
	var surface: MeshInstance3D = view.get_node_or_null("Ground/" + GROUND_NODE) as MeshInstance3D
	return surface.material_override as ShaderMaterial if surface != null else null

static func set_floor_fact(view: MapRoomView, name: String, value: Variant) -> void:
	view.floor_inputs[name] = value
	var material: ShaderMaterial = floor_material(view)
	if material == null:
		return
	if is_land_floor(material.shader):
		set_land_fact(material, view.floor_inputs, name)
	else:
		material.set_shader_parameter(name, value)

static func ground_mesh(batch: Dictionary, plans: RoomPlans) -> ArrayMesh:
	if not RoomSink.whole(batch) and plans != null:
		return plans.defer_floor(batch[GroundProducer.INPUTS])
	return RoomFill.make_floor(batch)
