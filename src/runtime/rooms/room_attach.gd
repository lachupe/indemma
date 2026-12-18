class_name RoomAttach
extends RefCounted

const GROUND_NODE: String = "TerrainSurface"
const KEYED_SHADERS: Dictionary[String, Shader] = {
	GroundProducer.LAND: preload("res://src/runtime/world/shaders/terrain_land.gdshader"),
	GroundProducer.WATER: preload("res://src/runtime/world/shaders/terrain.gdshader"),
}

const FLOOR_MAPS: StringName = &"room_floor_maps"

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
	}
	params.merge(maps)
	catalogue.derived_set(FLOOR_MAPS, GroundProducer.LAND, params)

static func ground_material(catalogue: MapCatalogue, key: String, params: Dictionary) -> Material:
	if catalogue != null and key == GroundProducer.LAND:
		var maps: Variant = catalogue.derived_get(FLOOR_MAPS, key)
		if maps is Dictionary:
			params = params.merged(maps)
	return MaterialLibrary.of_shader(KEYED_SHADERS[key], params)

static func warm_drawn() -> Array[Dictionary]:
	var lifted := PackedFloat32Array()
	lifted.resize(ReliefMaths.LIFT_AT + 10)
	var drawn: Array[Dictionary] = []
	for key: String in KEYED_SHADERS:
		for arrays: Array in [GroundProducer.flat_arrays([Rect2(0.0, 0.0, 1.0, 1.0)], 0.0),
				GroundProducer.relief_arrays(lifted, [], 0.0, PackedFloat32Array(), PackedFloat32Array())]:
			var mesh := ArrayMesh.new()
			GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.material_override = ground_material(null, key, {})
			drawn.append({"piece": piece})
	return drawn

static func ground(view: MapRoomView, sink: RoomSink, plans: RoomPlans) -> void:
	for batch: Dictionary in sink.of_part(RoomSink.GROUND):
		var record: Dictionary = batch["record"]
		var node := MeshInstance3D.new()
		node.name = GROUND_NODE
		node.transform = record.get("transform", Transform3D.IDENTITY)
		node.mesh = ground_mesh(view, batch, plans)
		node.material_override = ground_material(view.catalogue_of(), str(batch["key"]), record.get("params", {}))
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
