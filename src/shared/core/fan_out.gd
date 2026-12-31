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
	var probe_a: int = Time.get_ticks_usec()
	FanOut._item(0, 0, task)
	var probe_b: int = Time.get_ticks_usec()
	var group: int = WorkerThreadPool.add_group_task(FanOut._item.bind(1, task), count - 1,
		maxi(1, OS.get_processor_count() - 1), true, label)
	WorkerThreadPool.wait_for_group_task_completion(group)
	if Time.get_ticks_usec() - probe_a > 30000:
		print("URGENT %s at=%d count=%d own_us=%d wait_us=%d" % [label, probe_a, count, probe_b - probe_a, Time.get_ticks_usec() - probe_b])

static func start(task: Callable, count: int, label: String, first: bool) -> int:
	if count <= 0:
		return -1
	if not may_fan_out():
		for index: int in range(count):
			task.call(index)
		return -1
	if count == 1 or not first:
		return WorkerThreadPool.add_group_task(task, count, -1, false, label)
	var first_done := Semaphore.new()
	return WorkerThreadPool.add_group_task(FanOut._behind_first.bind(count, task, first_done), count, -1, false, label)

static func finished(group: int) -> bool:
	return group < 0 or WorkerThreadPool.is_group_task_completed(group)

static func wait(group: int) -> void:
	if group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(group)

static func _behind_first(index: int, count: int, task: Callable, first_done: Semaphore) -> void:
	if index > 0:
		first_done.wait()
		task.call(index)
		return
	FanOut._item(0, 0, task)
	first_done.post(count - 1)

static func _item(index: int, offset: int, task: Callable) -> void:
	task.call(index + offset)
