class_name FloorJob
extends PlanJob
## A room's shaped floor as a plan job (MapTerrain.relief_mesh(), RoomPlans.defer_floor(); ARCH.15): its arrays made from
## relief_arrays()' five arguments (`inputs`), its surface added to `mesh` when laid. Until then the mesh keeps the inputs
## (RoomRelief.FLOOR_INPUTS), so that what stands on the floor meanwhile reads the ground the arrays will give.

var mesh: ArrayMesh = null
var inputs: Array = []
var arrays: Array = []

func _init(floor_inputs: Array = [], floor_mesh: ArrayMesh = null) -> void:
	inputs = floor_inputs
	mesh = floor_mesh
	if mesh == null and not inputs.is_empty():
		mesh = ArrayMesh.new()
		mesh.set_meta(RoomRelief.FLOOR_INPUTS, inputs)

func compute(_frozen: bool) -> void:
	arrays = MapTerrain.relief_arrays(inputs[0], inputs[1], inputs[2], inputs[3], inputs[4])

func usable() -> bool:
	return not arrays.is_empty()

func lay_order() -> int:
	return 0

func lay(_view: MapRoomView, _shift: int) -> int:
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	RoomRelief.keep_grid(mesh, arrays)
	mesh.remove_meta(RoomRelief.FLOOR_INPUTS)
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	return FloorJob.new(inputs, mesh)
