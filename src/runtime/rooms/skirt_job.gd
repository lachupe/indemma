class_name SkirtJob
extends PlanJob
const LapSpy_skirt_job = preload("res://tools/lap_spy.gd")
## A room's soil skirt as a plan job (SoilSkirt.build(); ARCH.15): its reading made on the main thread (`ctx`), the points of its
## edge worked out a slice a frame (step(), RoomPlans.finish_ready()) or at once (compute()), and the skirt stood among the Ground's
## children at `at` when laid. Main-thread work, never the worker's: it reads the map and the rooms round it.

## SoilSkirt.outline_step()'s state: {"ctx", "samples", "at" (the next point)}.
var state: Dictionary = {}

func _init(parent: Node3D = null, context: Dictionary = {}) -> void:
	LapSpy_skirt_job.lap("skirt_job:11")
	holder = parent
	LapSpy_skirt_job.lap("skirt_job:12")
	at = parent.get_child_count() if parent != null else -1
	LapSpy_skirt_job.lap("skirt_job:13")
	var samples: Array[Dictionary] = []
	LapSpy_skirt_job.lap("skirt_job:14")
	state = {"ctx": context, "samples": samples, "at": 0}

func deferrable(plans: RoomPlans) -> bool:
	LapSpy_skirt_job.lap("skirt_job:17")
	return plans.skirts_deferred

func on_worker() -> bool:
	LapSpy_skirt_job.lap("skirt_job:20")
	return false

func laned() -> bool:
	LapSpy_skirt_job.lap("skirt_job:23")
	return false

## Works out the edge's points until `until` (microseconds; -1: to the end). Whether it is whole.
func step(until: int) -> bool:
	LapSpy_skirt_job.lap("skirt_job:27")
	return SoilSkirt.outline_step(state, until)

## The rest of the edge's points, from where step() left them.
func compute(_frozen: bool) -> void:
	LapSpy_skirt_job.lap("skirt_job:31")
	step(-1)

func samples() -> Array[Dictionary]:
	LapSpy_skirt_job.lap("skirt_job:34")
	return state["samples"]

func lay_order() -> int:
	LapSpy_skirt_job.lap("skirt_job:37")
	return 3

func lay(_view: MapRoomView, _shift: int) -> int:
	LapSpy_skirt_job.lap("skirt_job:40")
	SoilSkirt.attach(holder, state["ctx"], samples(), at)
	LapSpy_skirt_job.lap("skirt_job:41")
	MaterialLibrary.keep_under(holder)
	LapSpy_skirt_job.lap("skirt_job:42")
	return 0
