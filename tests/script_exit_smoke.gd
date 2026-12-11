# tier: fast own
extends SceneTree

static var retained_script: Script

func _initialize() -> void:
	call_deferred(&"_prepare_exit")

func _prepare_exit() -> void:
	var base := load("res://tests/fixtures/script_exit/base.gd") as Script
	var derived := load("res://tests/fixtures/script_exit/derived.gd") as Script
	if base == null or derived == null or derived.get_base_script() != base:
		push_error("The exit fixture needs a script extending the previously loaded base.")
		quit(1)
		return
	derived.set(&"retained_script", derived)
	if derived.get(&"retained_script") != derived:
		push_error("The derived script must hold itself until cleanup.")
		quit(1)
		return
	retained_script = get_script() as Script
	quit(0)

func _finalize() -> void:
	var keeper := load("res://src/runtime/core/script_keeper.gd") as Script
	if keeper == null or not keeper.has_method(&"hold_loaded"):
		push_error("The exit fixture could not load ScriptKeeper.")
		quit(1)
		return
	keeper.call(&"hold_loaded")
