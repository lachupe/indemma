class_name FloorJob
extends PlanJob

var mesh: ArrayMesh = null
var inputs: Array = []
var arrays: Array = []

func _init(floor_inputs: Array = [], floor_mesh: ArrayMesh = null) -> void:
	inputs = floor_inputs
	mesh = floor_mesh
	if mesh == null and not inputs.is_empty():
		mesh = ArrayMesh.new()
		mesh.set_meta(RoomRelief.FLOOR_INPUTS, RoomRelief.Deferred.new(inputs))

func compute(_frozen: bool) -> void:
	arrays = GroundProducer.relief_arrays(inputs[0], inputs[1], inputs[2], inputs[3], inputs[4], inputs[5])

func usable() -> bool:
	return not arrays.is_empty()

func lay_order() -> int:
	return 0

func lay(_view: MapRoomView, _shift: int) -> int:
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	RoomRelief.keep_grid(mesh, arrays)
	mesh.remove_meta(RoomRelief.FLOOR_INPUTS)
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	return FloorJob.new(inputs, mesh)
