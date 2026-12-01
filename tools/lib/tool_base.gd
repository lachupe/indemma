extends SceneTree

const _World = preload("res://tools/lib/headless_world.gd")
const _Keeper = preload("res://src/runtime/core/script_keeper.gd")

# The base of the tools that wait on the game and end with a verdict (ARCH.21; the tools' half of what tests/test_support.gd
# gives a test). A tool extends it, and, as a test does, has a run() that starts by itself, awaits the game with
# await_until(), counts check()s and ends with end_test(). It has no watchdog and does not read the engine's error log:
# a tool is run by hand, and its own limits are the timers it sets. Nothing under src/ or tests/ depends on it.

## How many checks ran, and the messages of those that failed.
var checks_run: int = 0
var _failures: PackedStringArray = []

func _initialize() -> void:
	# One parse of each map for the process (LayoutPipeline.shared_parse()), as in a test run.
	OS.set_environment("INDEMMA_SHARE_PARSE", "1")
	if has_method("run"):
		call_deferred("run")

## Awaits frames until `condition` holds, for at most `seconds` of real time, and says whether it held. When the time
## runs out first the tool ends with 1 (naming `what`) and the caller returns.
func await_until(condition: Callable, seconds: float, what: String = "a wait") -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() >= limit:
			_failures.append("%s did not end within %s s" % [what, seconds])
			printerr("tool: FAILED: %s did not end within %s s" % [what, seconds])
			end_test(1)
			return false
		await process_frame
	return true

## await_until() that does not end the tool: says whether the condition came to hold within `seconds`.
func await_frames_until(condition: Callable, seconds: float = 120.0) -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() >= limit:
			return false
		await process_frame
	return true

## Counts a check; on a failed condition sets the tool's `failed` (where its script declares one), keeps the message and
## push_errors "FAIL: <message>".
func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		if "failed" in self:
			set(&"failed", true)
		_failures.append(message)
		push_error("FAIL: " + message)

## Waits `frames` process frames (3 by default).
func settle(frames: int = 3) -> void:
	for _frame: int in range(frames):
		await process_frame

## Ends the tool with `code`, or 1 where a check failed (or its `failed` is set) and `code` is 0. As quit(), it does not
## stop the caller, which returns.
func end_test(code: int = 0) -> void:
	var failing: bool = not _failures.is_empty() or get("failed") == true
	quit(1 if failing and code == 0 else code)

## The map named by --map=, or "" with the tool ended with 1 where none is named or it is not there.
func real_map_path() -> String:
	var path: String = _World.require()
	if path.is_empty():
		check(false, "A map is needed: -- --map=/path/to/arda.xml")
		end_test(1)
	return path

## Ends a tool that has nothing to do here on purpose (a pack not installed): quits 0; the caller returns.
func skip(reason: String) -> void:
	print("skipped: " + reason)
	quit(0)

## What the engine keeps for good in play is let go of, and every loaded script held until the exit has cleared them
## all, as the game and the tests do (MapExplorer._exit_tree(), FIX.165).
func _finalize() -> void:
	MaterialLibrary.clear()
	_Keeper.hold_loaded()
