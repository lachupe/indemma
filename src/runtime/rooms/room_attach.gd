class_name RoomAttach
extends RefCounted

const GROUND_NODE: String = "TerrainSurface"
const KEYED_SHADERS: Dictionary[String, Shader] = {
	GroundProducer.LAND: preload("res://src/runtime/world/shaders/terrain_land.gdshader"),
	GroundProducer.CLIFF: preload("res://src/runtime/world/shaders/terrain_cliff.gdshader"),
	GroundProducer.WATER: preload("res://src/runtime/world/shaders/terrain.gdshader"),
}

static func ground(view: MapRoomView, sink: RoomSink, plans: RoomPlans) -> void:
	for batch: Dictionary in sink.of_part(RoomSink.GROUND):
		var record: Dictionary = batch["record"]
		var node := MeshInstance3D.new()
		node.name = GROUND_NODE
		node.transform = record.get("transform", Transform3D.IDENTITY)
		node.mesh = ground_mesh(view, batch, plans)
		node.material_override = MaterialLibrary.of_shader(KEYED_SHADERS[str(batch["key"])], record.get("params", {}))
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
