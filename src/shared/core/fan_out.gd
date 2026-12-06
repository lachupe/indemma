class_name FanOut
extends RefCounted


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
