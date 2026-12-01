class_name Later
extends RefCounted

# A call made a while from now on behalf of a node, and not made at all once that node is gone (FEAT.88).
#
# The way it was done -- `node.get_tree().create_timer(s).timeout.connect(func() -> void: if is_instance_valid(node): ...)`
# -- outlives the node: the tree's timer still fires, and Godot hands the lambda null for each object it captured that
# has been freed, printing "Lambda capture at index 0 was freed" before the lambda's own is_instance_valid() could
# look (local_spaces_synthetic_smoke, a figure's turn after its walk firing in the next explorer). Here the timer's
# call holds the node by a weak reference and makes `call` only while the node is still there, so `call` is never
# handed a freed capture.

## Calls `call` after `seconds` (a SceneTreeTimer of the game's one tree, as before; `owner` need not be in it) unless
## `owner` has been freed by then.
static func after(owner: Object, seconds: float, call: Callable) -> void:
	var held: WeakRef = weakref(owner)
	(Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout.connect(func() -> void:
		if held.get_ref() != null:
			call.call())
