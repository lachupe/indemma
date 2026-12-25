class_name FanOut
extends RefCounted


static func may_fan_out() -> bool:
	return OS.get_processor_count() > 1 and WorkerThreadPool.get_caller_task_id() == -1 \
		and WorkerThreadPool.get_caller_group_id() == -1

static func run(task: Callable, count: int, label: String) -> void:
	if count <= 0:
		return
	if count == 1 or not may_fan_out():
		for index: int in range(count):
			task.call(index)
		return
	FanOut._item(0, 0, task)
	var group: int = WorkerThreadPool.add_group_task(FanOut._item.bind(1, task), count - 1,
		maxi(1, OS.get_processor_count() - 1), true, label)
	WorkerThreadPool.wait_for_group_task_completion(group)

static func start(task: Callable, count: int, label: String, workers: int = -1) -> int:
	if count <= 0:
		return -1
	if not may_fan_out():
		for index: int in range(count):
			task.call(index)
		return -1
	return WorkerThreadPool.add_group_task(task, count, workers, true, label)

static func half() -> int:
	return clampi(OS.get_processor_count() >> 1, 1, 8)

static func finished(group: int) -> bool:
	return group < 0 or WorkerThreadPool.is_group_task_completed(group)

static func wait(group: int) -> void:
	if group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(group)

static func _item(index: int, offset: int, task: Callable) -> void:
	task.call(index + offset)
