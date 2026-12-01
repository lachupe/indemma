class_name FanOut
extends RefCounted

# Work split into numbered items and run on WorkerThreadPool's threads, the calling thread waiting for all of them:
# the one place that hands a group of items to the pool (the map's chunked parse, MapCatalogue.read_chunks(); the
# elevation's words, MapElevation's Solver.read_all()), so that two rules are kept here and not at each call.
#
# 1. Item 0 runs on the calling thread before the pool starts on the others. GDScript keeps, in each untyped operator
#    of a function (a `match` pattern is one), the evaluator it found the first time the operator ran. It writes the
#    operand types that evaluator is for before the evaluator itself, without ordering the two: a second thread that
#    runs the same operator for the first time at that moment can take the types and call an evaluator not written
#    yet, a jump to nowhere (signal 11; godot#124010, still so in 4.7.2's gdscript_vm.cpp). Once an operator has run
#    on one thread its cache is filled for the process. Items of one fan-out run the same code, so one item run here
#    first fills the caches that every other item then only reads (the crash of 2026-10-01, CHANGELOG; the guard is
#    tests/parse_stress_smoke.gd). It costs one item's time on the calling thread, about 1/count of the work.
# 2. Never from one of the pool's own tasks (may_fan_out()): a task waiting for others holds its pool thread while
#    it waits, and nested waits can deadlock the pool. There, and on a machine of one core, run() runs every item on
#    the calling thread, in order.
#
# Nothing is static but the functions: there is no state.

## Whether the calling thread may hand work to WorkerThreadPool and wait for it: not from one of the pool's own tasks,
## whose wait would hold a pool thread while it waits on the others (a nested wait can deadlock), and not on a
## machine of one core.
static func may_fan_out() -> bool:
	return OS.get_processor_count() > 1 and WorkerThreadPool.get_caller_task_id() == -1 \
		and WorkerThreadPool.get_caller_group_id() == -1

## Calls `task` with each index 0 .. count - 1 and returns when all have returned: index 0 on the calling thread first,
## then the others as one group task on the pool (at most one thread fewer than the cores, the calling thread being
## busy waiting), named `label` in the pool's debugging. Serially, in order, where may_fan_out() says no. Each call must
## write only what is its own item's (its own slot of an array made before), since the calls run at once.
static func run(task: Callable, count: int, label: String) -> void:
	if count <= 0:
		return
	if count == 1 or not may_fan_out():
		for index: int in range(count):
			task.call(index)
		return
	# Through _item(), as the pool will call it, so that this run fills its caches too.
	FanOut._item(0, 0, task)
	var group: int = WorkerThreadPool.add_group_task(FanOut._item.bind(1, task), count - 1,
		maxi(1, OS.get_processor_count() - 1), true, label)
	WorkerThreadPool.wait_for_group_task_completion(group)

## One item of run(): the pool counts from 0, the items it is given from `offset`.
static func _item(index: int, offset: int, task: Callable) -> void:
	task.call(index + offset)
