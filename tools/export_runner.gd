class_name ExportRunner
extends SceneTree

# Runs one of the project's SceneTree scripts (a tool, a probe, a test) in an EXPORTED build, whose binary has no
# `--script` (4.7.2's export templates leave it out: the option is the editor binary's alone). An exported build can
# name a script class as its main loop instead (application/run/main_loop_type), so tools/export_bench.sh writes an
# override.cfg beside the binary that makes this class the main loop and tools/export_runner.tscn, an empty scene,
# the main scene. This main loop then turns into the script asked for:
#
#   <exported binary> --headless -- --script=res://tools/perf_probe.gd --map=/path/to/arda.xml --layout-only
#
# The script is put on this very object (set_script()) from a helper, once none of this script's own code is running,
# and its _initialize() is called as Godot would have: from there on it is the main loop, as under `--script`.
# TODO P.11, docs/current/world-streaming.md, "How to verify" (archive: performance.md, "Release builds and threads").

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

class Swap:
	extends RefCounted
	func run(tree: SceneTree, script: Script) -> void:
		tree.set_script(script)
		# Let go once this call has returned: kept until the engine's end, the helper is freed after GDScript is
		# (a crash on the way out).
		Engine.remove_meta.call_deferred(&"export_runner_swap")
		if tree.has_method("_initialize"):
			tree.call("_initialize")

func _initialize() -> void:
	var path: String = ""
	path = HeadlessWorld.argument("script", path)
	if path.is_empty():
		push_error("export_runner: give the script after `--`: --script=res://tools/<name>.gd")
		quit(2)
		return
	var script: Script = load(path) as Script
	if script == null or script.get_instance_base_type() != &"SceneTree":
		push_error("export_runner: %s is not a script that extends SceneTree" % path)
		quit(2)
		return
	# A Callable does not keep its object alive: the helper is kept in the Engine's meta, and this script with it.
	var swap := Swap.new()
	Engine.set_meta("export_runner_swap", swap)
	swap.run.call_deferred(self, script)
