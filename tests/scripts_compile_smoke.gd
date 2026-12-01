# tier: fast
extends "res://tests/test_support.gd"

# Every GDScript file of the project loads: it parses and compiles, with the types the project's settings check. The
# quick gate (tools/quick_gate.sh, 2026-10-07) runs this one test instead of the tests that would each compile a part
# of the project: a script that does not compile is the commonest break a branch brings, and one headless Godot that
# loads them all finds it in every file, a test's and a tool's included, whoever names it.
#
# A file that fails is named with the engine's own error above it (a SCRIPT ERROR, which fails the test by itself).
# What this cannot see: an error at run time, a scene or a resource that names a missing script, a shader (the
# headless renderer compiles none; shader_compile_smoke@... under xvfb does).
#
#   ./run.sh --headless --script tests/scripts_compile_smoke.gd        (no map)
#   ... -- --root=res://some/folder     only the scripts under that folder (for trying it on a broken copy)

const ROOTS: PackedStringArray = ["res://src", "res://scenes", "res://bake", "res://tools", "res://tests"]
## Scripts that cannot load in a headless game, each with its reason. None so far.
const SKIP: PackedStringArray = []

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func scripts_under(folder: String, into: PackedStringArray) -> void:
	for name: String in DirAccess.get_directories_at(folder):
		if not name.begins_with("."):
			scripts_under(folder.path_join(name), into)
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension() == "gd":
			into.append(folder.path_join(name))

func run() -> void:
	var roots: PackedStringArray = ROOTS
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--root="):
			roots = [argument.trim_prefix("--root=")]
	var paths: PackedStringArray = []
	for root_folder: String in roots:
		scripts_under(root_folder, paths)
	paths.sort()
	var began: int = Time.get_ticks_msec()
	var broken: PackedStringArray = []
	for path: String in paths:
		if path in SKIP:
			continue
		var script: Script = load(path) as Script
		# A script loaded before with an error comes back from the cache without a new error: ask it too.
		var ok: bool = script != null and (script.can_instantiate()
			or (script.has_method(&"is_abstract") and bool(script.call(&"is_abstract"))))
		if not ok:
			broken.append(path)
		check(ok, "%s does not compile" % path)
	print("scripts_compile_smoke: %d scripts loaded in %d ms, %d broken" % [paths.size(), Time.get_ticks_msec() - began,
		broken.size()])
	for path: String in broken:
		print("  does not compile: ", path)
	check(paths.size() > 0, "found scripts to load under %s" % ", ".join(roots))
	print("scripts_compile_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)
