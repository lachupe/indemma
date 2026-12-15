class_name RoomAttach
extends RefCounted

const GROUND_NODE: String = "TerrainSurface"
const KEYED_SHADERS: Dictionary[String, Shader] = {
	GroundProducer.LAND: preload("res://src/runtime/world/shaders/terrain_land.gdshader"),
	GroundProducer.WATER: preload("res://src/runtime/world/shaders/terrain.gdshader"),
}

static var _floor_maps: Dictionary = {}

static func floor_sample(layer: int) -> Vector4:
	var mean: Array = CoverCodecs.LAYER_TABLE[layer]
	return Vector4(mean[0], mean[1], mean[2], layer)

static func bind_floor_maps(maps: Dictionary[String, Texture]) -> void:
	_floor_maps.clear()
	if maps.is_empty():
		return
	_floor_maps.merge(maps)
	_floor_maps["floor_grain_on"] = true
	_floor_maps["earth_sample"] = floor_sample(CoverCodecs.LAYER_PACKED_EARTH)
	_floor_maps["gravel_sample"] = floor_sample(CoverCodecs.LAYER_GRAVEL)
	_floor_maps["stone_sample"] = floor_sample(CoverCodecs.LAYER_GRANITE)

static func ground_material(key: String, params: Dictionary) -> Material:
	if key == GroundProducer.LAND and not _floor_maps.is_empty():
		params = params.merged(_floor_maps)
	return MaterialLibrary.of_shader(KEYED_SHADERS[key], params)

static func ground(view: MapRoomView, sink: RoomSink, plans: RoomPlans) -> void:
	for batch: Dictionary in sink.of_part(RoomSink.GROUND):
		var record: Dictionary = batch["record"]
		var node := MeshInstance3D.new()
		node.name = GROUND_NODE
		node.transform = record.get("transform", Transform3D.IDENTITY)
		node.mesh = ground_mesh(view, batch, plans)
		node.material_override = ground_material(str(batch["key"]), record.get("params", {}))
		DrawReach.none(node)
		node.visible = not bool(record.get("hidden", false)) and not view.has_meta(CaveRoomField.META)
		RoomGroundFrame.ground_node(view).add_child(node)

static func ground_mesh(view: MapRoomView, batch: Dictionary, plans: RoomPlans) -> ArrayMesh:
	var relief: bool = bool((batch["record"] as Dictionary).get("relief", false))
	var mesh: ArrayMesh
	if not RoomSink.whole(batch) and plans != null:
		mesh = plans.defer_floor(batch[GroundProducer.INPUTS])
	else:
		GroundProducer.complete(batch)
		mesh = ArrayMesh.new()
		var arrays: Array = batch["arrays"]
		if not (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
		if relief:
			RoomRelief.keep_grid(mesh, batch["arrays"])
	if relief:
		view.set_meta("floor_mesh", mesh)
	return mesh
