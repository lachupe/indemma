class_name ProfileSaver
extends Node

# The one frame hook of ProfileStore's debounced save (ARCH.10): a child of whatever node the store is bound to, so that the
# store (a RefCounted) has a place in the tree for its timer, its close/free handling and QuitExit's registry. It holds
# nothing but the store; the store keeps what is written.

var store: ProfileStore = null

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"profile.profile_saver")
	process_frame_work(_delta)
	FrameBudget.end(&"profile.profile_saver")

func process_frame_work(_delta: float) -> void:
	if store != null:
		store.process_frame_work()

func _notification(what: int) -> void:
	if store != null:
		store.notify(what)
