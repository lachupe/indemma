# tier: capture
extends "res://tests/test_support.gd"

# The pipeline cache keeps a warm start after play (FEAT.154, 2026-10-29; indemma-knowledge proposals/review-2026-10-28/
# performance/shader-cache-2026-10-29.md). Godot 4.7.2's save in play can name less in the file's header than it
# writes (QuitExit's header: the cache grew while a worker copied it out), the next start then throws the whole cache
# away and compiles every pipeline again, and the game's quit (QuitExit, the process ends by a kill) leaves the last
# save of play as it is. It holds, off screen, in a user:// and driver caches of its own:
#   - a start on the map, a walk to a room and the game's quit (tools/quit_probe.gd --fast-exit=1, the window manager's
#     close request), its last save made long on purpose (--pipeline-cache-long), leave a whole pipeline cache file;
#   - the next start (quit_probe again, until its warm-up has said its line), with the driver's own disk caches off (so only the
#     engine's file can make it warm), takes that file: its shader warm-up says "from the caches".
# Headless, under Compatibility or on a software Vulkan (llvmpipe, lavapipe, SwiftShader) nothing is checked: it says
# SKIPPED and passes. The synthetic checks of the file's shapes are io_queue_smoke's (g).
#
#   tests/run_all.sh pipeline_cache_smoke@mobile     (tiers.txt: capture, xvfb, Mobile on Vulkan)
#
# Two Godots of its own, one after the other (about 1-2 minutes on the desktop, more on an iGPU).

## The room the first start walks to (quit_probe's first).
const ROOM: String = "4951"
## The bytes added to the cache's end before the quit.
const LONG_BYTES: int = 1 << 20
const TAKEN: String = "Startup PSO cache ("

var failed: bool = false
## Software renderers (headless_gpu_run.sh's list): no driver's pipeline cache to check.
var software_adapter: RegEx = RegEx.create_from_string("(?i)llvmpipe|lavapipe|swiftshader")

func run() -> void:
	var method: String = RenderingServer.get_current_rendering_method()
	if DisplayServer.get_name() == "headless" or method == "gl_compatibility":
		skip("SKIPPED, not checked: no Vulkan renderer draws here (%s, %s)" % [DisplayServer.get_name(), method])
		return
	# A software Vulkan (an Xvfb without DRI3, as on the ThinkPad, 2026-10-29) is no GPU's cache: its children ran
	# 7-8 minutes there and failed the checks for nothing. The same names headless_gpu_run.sh throws away.
	var adapter: String = RenderingServer.get_video_adapter_name()
	if software_adapter.search(adapter) != null:
		skip("SKIPPED, not checked: a software renderer draws here (%s)" % adapter)
		return
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var root: String = ProjectSettings.globalize_path(test_path("pipeline-cache"))
	var data: String = root.path_join("data")
	DirAccess.make_dir_recursive_absolute(data)
	DirAccess.make_dir_recursive_absolute(root.path_join("cache"))
	# The children's own user:// (and the driver caches pointed into the test's folder, then turned off).
	OS.set_environment("XDG_DATA_HOME", data)
	OS.set_environment("XDG_CACHE_HOME", root.path_join("cache"))
	OS.set_environment("MESA_SHADER_CACHE_DIR", root.path_join("cache"))
	OS.set_environment("MESA_SHADER_CACHE_DISABLE", "true")
	OS.set_environment("__GL_SHADER_DISK_CACHE_PATH", root.path_join("cache"))
	OS.set_environment("__GL_SHADER_DISK_CACHE", "0")
	OS.set_environment("INDEMMA_TEST_DATA", data)
	var engine := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--display-driver",
		DisplayServer.get_name().to_lower(), "--rendering-method", method, "--rendering-driver", "vulkan"])
	var first: String = child(engine + PackedStringArray(["--script", "res://tools/quit_probe.gd", "--", "--map=" + map_path,
		"--rooms=" + ROOM, "--fast-exit=1", "--pipeline-cache-long=%d" % LONG_BYTES]))
	check(first.contains("QP pipeline cache made long"), "the first start's cache was made long before its quit")
	check(first.contains("the process ends without the free"), "the first start quit the game's way (QuitExit)")
	var vulkan: String = data.path_join("godot/app_userdata").path_join(ProjectSettings.get_setting("application/config/name")).path_join("vulkan")
	var files: PackedStringArray = QuitExit.cache_files(vulkan)
	check(files.size() == 1, "the first start left one pipeline cache file: %s" % [files])
	for path: String in files:
		check_eq(QuitExit.cache_state(path), QuitExit.CacheState.WHOLE, "the pipeline cache is whole after the quit (%s, %d bytes)"
			% [path.get_file(), _length(path)])
	# The second start runs until its warm-up has said its line (once the twins are done too).
	var saved_mb: float = _length(files[0]) / 1048576.0 if files.size() == 1 else -1.0
	var second: String = child(engine + PackedStringArray(["--verbose", "--script", "res://tools/quit_probe.gd", "--", "--map=" + map_path,
		"--rooms=" + ROOM, "--until-warmed=1", "--fast-exit=1"]))
	var taken: String = _line(second, TAKEN)
	check(saved_mb > 1.0 and taken.trim_prefix(TAKEN).to_float() >= saved_mb * 0.95, "the engine took the whole saved file, %.1f MB: %s" % [saved_mb, taken])
	var line: String = _line(second, "Shader warm-up (")
	print("pipeline_cache_smoke: the second start: %s" % line)
	check(line.contains("from the caches"), "the second start's warm-up came from the caches (the engine took the file): %s" % line)
	print("pipeline_cache_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Runs a Godot of the project with `arguments`, its output kept and echoed (the lines that tell). Returns the output.
func child(arguments: PackedStringArray) -> String:
	var output: Array = []
	var began: int = Time.get_ticks_msec()
	var code: int = OS.execute(OS.get_executable_path(), arguments, output, true)
	var text: String = "\n".join(PackedStringArray(output))
	print("pipeline_cache_smoke: a child ended with %d after %d s" % [code, (Time.get_ticks_msec() - began) / 1000])
	for row: String in text.split("\n"):
		if row.begins_with("QP ") or row.begins_with("Shader warm-up (") or row.begins_with("START ") \
				or row.contains("pipeline cache") or row.contains("Pipeline cache") or row.contains("PSO cache") or row.begins_with("SCRIPT ERROR"):
			print("  | " + row)
	return text

static func _line(text: String, prefix: String) -> String:
	for row: String in text.split("\n"):
		if row.begins_with(prefix):
			return row
	return ""

static func _length(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else -1
