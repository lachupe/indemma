class_name FloorJob
extends PlanJob
const LapSpy_floor_job = preload("res://tools/lap_spy.gd")

var mesh: ArrayMesh = null
var inputs: Array = []
var arrays: Array = []

func _init(floor_inputs: Array = [], floor_mesh: ArrayMesh = null) -> void:
	LapSpy_floor_job.lap("floor_job:9")
	inputs = floor_inputs
	LapSpy_floor_job.lap("floor_job:10")
	mesh = floor_mesh
	LapSpy_floor_job.lap("floor_job:11")
	if mesh == null and not inputs.is_empty():
		LapSpy_floor_job.lap("floor_job:12")
		mesh = ArrayMesh.new()
		LapSpy_floor_job.lap("floor_job:13")
		mesh.set_meta(RoomRelief.FLOOR_INPUTS, inputs)

func compute(_frozen: bool) -> void:
	LapSpy_floor_job.lap("floor_job:16")
	arrays = GroundProducer.relief_arrays(inputs[0], inputs[1], inputs[2], inputs[3], inputs[4])

func usable() -> bool:
	LapSpy_floor_job.lap("floor_job:19")
	return not arrays.is_empty()

func lay_order() -> int:
	LapSpy_floor_job.lap("floor_job:22")
	return 0

func lay(_view: MapRoomView, _shift: int) -> int:
	LapSpy_floor_job.lap("floor_job:25")
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_floor_job.lap("floor_job:26")
	RoomRelief.keep_grid(mesh, arrays)
	LapSpy_floor_job.lap("floor_job:27")
	mesh.remove_meta(RoomRelief.FLOOR_INPUTS)
	LapSpy_floor_job.lap("floor_job:28")
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy_floor_job.lap("floor_job:31")
	return FloorJob.new(inputs, mesh)
