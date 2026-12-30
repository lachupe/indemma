class_name Later
extends RefCounted

static func after(owner: Object, seconds: float, call: Callable) -> void:
	var held: WeakRef = weakref(owner)
	(Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout.connect(func() -> void:
		if held.get_ref() != null:
			call.call())

static func deferred(call: Callable, nodes: Array[Node]) -> void:
	var ids: PackedInt64Array = []
	for node: Node in nodes:
		ids.append(0 if node == null else node.get_instance_id())
	_run.call_deferred(call, ids)

static func _run(call: Callable, ids: PackedInt64Array) -> void:
	if not call.is_valid():
		return
	var nodes: Array = []
	for id: int in ids:
		if not is_instance_id_valid(id):
			return
		nodes.append(instance_from_id(id))
	call.callv(nodes)
