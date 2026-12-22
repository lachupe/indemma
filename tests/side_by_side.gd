extends RefCounted

static func play(tree: SceneTree, works: Array[Callable]) -> void:
	var left: Array[int] = [works.size()]
	for work: Callable in works:
		_one(work, left)
	while left[0] > 0:
		await tree.process_frame

static func _one(work: Callable, left: Array[int]) -> void:
	await work.call()
	left[0] -= 1
