class_name FanOut
extends RefCounted

class Items:
	var task: Callable
	var count: int = 0
	var _next: int = 0
	var _lock := Mutex.new()

	func _init(work: Callable, how_many: int) -> void:
		task = work
		count = how_many

	func take() -> int:
		_lock.lock()
		var item: int = _next
		_next += 1
		_lock.unlock()
		return item if item < count else -1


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

static func start(task: Callable, count: int, label: String, first: bool) -> int:
	if count <= 0:
		return -1
	if not may_fan_out():
		for index: int in range(count):
			task.call(index)
		return -1
	var work: Callable = task if count == 1 or not first else FanOut._behind_first.bind(count, task, Semaphore.new())
	return WorkerThreadPool.add_group_task(FanOut._lane.bind(Items.new(work, count)), mini(count, Workers.low_priority_threads()), -1, false, label)

static func finished(group: int) -> bool:
	return group < 0 or WorkerThreadPool.is_group_task_completed(group)

static func wait(group: int) -> void:
	if group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(group)

static func _lane(_index: int, items: Items) -> void:
	Workers.wake_a_free_thread()
	var item: int = items.take()
	while item >= 0:
		items.task.call(item)
		item = items.take()

static func _behind_first(index: int, count: int, task: Callable, first_done: Semaphore) -> void:
	if index > 0:
		first_done.wait()
		task.call(index)
		return
	FanOut._item(0, 0, task)
	first_done.post(count - 1)

static func _item(index: int, offset: int, task: Callable) -> void:
	task.call(index + offset)
