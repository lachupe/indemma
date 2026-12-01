class_name SkirtJob
extends PlanJob
## A room's soil skirt as a plan job (SoilSkirt.build(); ARCH.15): its reading made on the main thread (`ctx`), the points of its
## edge worked out a slice a frame (step(), RoomPlans.finish_ready()) or at once (compute()), and the skirt stood among the Ground's
## children at `at` when laid. Main-thread work, never the worker's: it reads the map and the rooms round it.

## SoilSkirt.outline_step()'s state: {"ctx", "samples", "at" (the next point)}.
var state: Dictionary = {}

func _init(parent: Node3D = null, context: Dictionary = {}) -> void:
	holder = parent
	at = parent.get_child_count() if parent != null else -1
	var samples: Array[Dictionary] = []
	state = {"ctx": context, "samples": samples, "at": 0}

func deferrable(plans: RoomPlans) -> bool:
	return plans.skirts_deferred

func on_worker() -> bool:
	return false

func laned() -> bool:
	return false

## Works out the edge's points until `until` (microseconds; -1: to the end). Whether it is whole.
func step(until: int) -> bool:
	return SoilSkirt.outline_step(state, until)

## The rest of the edge's points, from where step() left them.
func compute(_frozen: bool) -> void:
	step(-1)

func samples() -> Array[Dictionary]:
	return state["samples"]

func lay_order() -> int:
	return 3

func lay(view: MapRoomView, _shift: int) -> int:
	SoilSkirt.attach(holder, state["ctx"], samples(), at)
	# As make_room() left the rest of the room: under rock on the rock's layer, its material kept.
	view.mark_rock()
	IceCoat.again(view)
	MaterialLibrary.keep_under(holder)
	return 0
