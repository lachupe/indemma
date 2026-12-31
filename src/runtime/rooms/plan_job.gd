class_name PlanJob
extends RefCounted
const LapSpy_plan_job = preload("res://tools/lap_spy.gd")
## One piece of a room's build that may be left to a worker thread (ARCH.15, FEAT.132): a land border's
## pieces (BorderSite), the shaped floor's arrays (FloorJob), the soil skirt's edge (SkirtJob). What builds the room hands its job to
## RoomPlans.plan(), which alone decides now or later and alone holds the lane (godot#124010, RoomPlans' header):
##
##   prepare(kit)     on the main thread, as the room's plan is handed to a worker: from here the job's data is its own (a band
##                    takes a frozen copy of the kit's table);
##   compute(frozen)  the pure part, on a worker (`frozen`: it reads only what prepare() froze) or on the main thread;
##   lay(view, shift) on the main thread: what was computed put into the room, at `at` among `holder`'s children (`shift` more where
##                    jobs laid before it in the same holder added children); how many children it added there;
##   reset(kit)       a job of the same inputs with nothing computed, for the main thread while a worker may still read this one.
##
## A job is used as computed only where usable() and no worker holds it (RoomPlans.finish()); else it is reset and computed there.

## Where it lays: the node its pieces stand in, and the child index they stand at (-1: last).
var holder: Node3D = null
var at: int = -1

## Whether it may be left to the worker for a room built in steps (RoomPlans.begin()); else it is computed at once.
func deferrable(_plans: RoomPlans) -> bool:
	LapSpy_plan_job.lap("plan_job:22")
	return true

func apart() -> bool:
	LapSpy_plan_job.lap("plan_job:25")
	return false

func answered() -> bool:
	LapSpy_plan_job.lap("plan_job:28")
	return false

## Whether a worker computes it; false: the main thread works it out when the room is laid (a skirt, a slice a frame).
func on_worker() -> bool:
	LapSpy_plan_job.lap("plan_job:32")
	return true

## Whether its compute() runs with RoomPlans' lane held.
func laned() -> bool:
	LapSpy_plan_job.lap("plan_job:36")
	return true

func prepare(_kit: Dictionary) -> void:
	LapSpy_plan_job.lap("plan_job:39")
	pass

func compute(_frozen: bool) -> void:
	LapSpy_plan_job.lap("plan_job:42")
	pass

## Whether it is computed and whole: laid as it is (RoomPlans.finish()).
func usable() -> bool:
	LapSpy_plan_job.lap("plan_job:46")
	return false

## Where it is laid among a room's jobs: the floor, the bands, the borders, the skirt (RoomPlans.finish()), as the room built at once
## lays them.
func lay_order() -> int:
	LapSpy_plan_job.lap("plan_job:51")
	return 0

## The frame budget's owner its laying is counted under (FrameBudget), or none.
func budget() -> StringName:
	LapSpy_plan_job.lap("plan_job:55")
	return &""

func lay(_view: MapRoomView, _shift: int) -> int:
	LapSpy_plan_job.lap("plan_job:58")
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy_plan_job.lap("plan_job:61")
	return self
