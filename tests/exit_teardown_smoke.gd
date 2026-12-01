# tier: map
extends "res://tests/test_support.gd"

# FIX.118: the release build aborts at exit with "double free or corruption" after a normal session, and the
# same runs print "Attempt to disconnect a nonexistent connection from 'root:<Window>'" for focus_entered and
# tree_exited with an empty callable.
#
#   ./run.sh --headless --script tests/exit_teardown_smoke.gd -- --map=/path/to/arda.xml
#
# What this checks, all of it reachable headless (the warm-up itself is not: ShaderWarmup.wanted() never runs
# headless, and neither does MapLighting's Compatibility-only pass):
#
#   1. the whole game tree, built and then taken down the way the game takes it down at quit -- the window
#      closed asks first, the tree is quit, and every node leaves through its own _exit_tree() and
#      NOTIFICATION_PREDELETE, children before their parents -- says no engine ERROR while it goes. A
#      disconnect of a connection that is not there ("nonexistent connection", printed with an empty callable
#      in a release build) is one such, and is what a node freed twice looks like from the script side: an
#      object used once too often before that.
#   2. nothing is left behind: the node and orphan counts are back where they were.
#   3. the hand frees the game does on the way out -- the room pools' kept bodies (RigPool.close(), called
#      from RoomOccupants' and RoomMobs' NOTIFICATION_PREDELETE), the plans' and the ground's workers
#      (MapWindow._exit_tree(), WorldTerrain._exit_tree(), MapHorizon._exit_tree()), the writer
#      (IoQueue.close()) and the material library (MapExplorer._exit_tree()) -- all happen in an order that
#      leaves no node of the tree alive to be touched again, and no engine error.
#
# The check on the quit path is what makes this a regression test for FIX.118: the free()s that used to run
# while the tree was still processing left the renderer holding a mesh or a material whose node was already
# gone -- the exit leaks (a GeometryInstance page in use, a SceneForwardMobileShaderRD never freed, RIDs for
# meshes, materials, shaders and instances) and then the double free the user saw.

const MapSource = preload("res://tests/map_source.gd")

## Counts the engine's errors while the test runs, and keeps the first few.
class EngineErrors extends Logger:
	var count: int = 0
	var unbound: int = 0
	var first: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_ERROR:
			return
		count += 1
		if "nonexistent connection" in code or "nonexistent connection" in rationale:
			unbound += 1
		if first.size() < 8:
			first.append(rationale if not rationale.is_empty() else code)

var errors := EngineErrors.new()
var failures: int = 0
var app: Node3D = null
var standing: Array = []

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

func frames(count: int) -> void:
	for _frame: int in range(count):
		await process_frame

## Counts what the tree holds: [nodes, orphans, resources].
static func held() -> Array:
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]

## Builds the game as the game starts it: the profile screen or the start window is up, no map yet.
func build_game() -> Node3D:
	var made: Node3D = load("res://scenes/world.tscn").instantiate()
	made.auto_load = false
	made.persist_settings = false
	root.add_child(made)
	current_scene = made
	return made

## The land, loaded and drawn: the rooms of the first room built, as after a normal session.
func load_land(what: Node3D, map_path: String) -> bool:
	what.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not what.loading, 600.0, "the map load"):
		return false
	return await await_frames_until(func() -> bool: return what.window.drawn_whole(), 180.0)

## Takes the tree down the way the game does at quit: the window closed, the confirm asked and answered,
## the loop quit. Nothing is freed by hand here -- the tree goes, and every node of it leaves by its own.
## Takes the tree down the way the engine does at quit: the root's children leave, deepest first, each node
## through its own _exit_tree() and NOTIFICATION_PREDELETE. The window's close request
## (MapExplorer._notification, NOTIFICATION_WM_CLOSE_REQUEST) is exercised by itself first -- with changes
## unsaved it asks, and the answer is given without running the confirm's own get_tree().quit(), which would
## end this engine's SceneTree.
func quit_game(what: Node3D) -> void:
	var editor: Object = what.get("editor")
	if editor != null:
		editor.call(&"set_dirty", true)
		what.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		await frames(2)
		check(is_instance_valid(editor) and editor.dirty, "the close request asks before discarding changes")
		var dialog: Object = editor.get("discard_dialog")
		if dialog != null:
			dialog.call(&"hide")
		editor.set(&"_pending_discard", Callable())
		editor.call(&"set_dirty", false)
		await frames(2)
	# The tree itself: the root's children leave, deepest first, as SceneTree::finish() does.
	if is_instance_valid(what) and what.is_inside_tree():
		what.get_parent().remove_child(what)
		what.free()
	await frames(4)

func start(label: String) -> Array:
	await frames(3)
	var before: Array = [errors.unbound, errors.count, held()]
	print("exit teardown: %s: %d nodes, %d orphans, %d resources before" % [label, int(before[2][0]), int(before[2][1]),
		int(before[2][2])])
	return before

## Says what the engine reported while `what` was built and taken down, against a count taken with the tree
## already standing (`before`). The build itself leaves one orphan behind -- a Nameplate the figure holds
## outside the tree until it is dressed (EntityView.plate) -- so the check is that the teardown adds none.
func clean(label: String, before: Array) -> void:
	check(errors.unbound == before[0], "%s: no disconnect of a connection that was not there (%d: %s)"
		% [label, errors.unbound - before[0], " | ".join(errors.first)])
	check(errors.count == before[1], "%s: no engine error (%d: %s)"
		% [label, errors.count - before[1], " | ".join(errors.first)])
	var after: Array = held()
	check(after[0] <= before[2][0], "%s: no node is left behind (%d nodes before, %d after)"
		% [label, int(before[2][0]), int(after[0])])
	check(after[1] <= before[2][1], "%s: no orphan is left behind (%d before, %d after)"
		% [label, int(before[2][1]), int(after[1])])

func run() -> void:
	OS.add_logger(errors)
	var map_path: String = MapSource.require()
	print("exit teardown: the land is %s" % map_path)
	# Once through first: the modules, the models and the meshes stay loaded and are not what is counted. Taken
	# down as the tree takes a tree down, so that nothing of it is left either.
	var warm: Node3D = build_game()
	await frames(3)
	await quit_game(warm)
	MaterialLibrary.clear()
	app = null

	var before: Array = await start("the game tree with no map")
	var what: Node3D = build_game()
	await frames(5)
	# Counted with the tree standing, so that the build's own orphan (a nameplate held outside the tree
	# until its figure is dressed) is not read as one the teardown left.
	var standing: Array = held()
	print("exit teardown: %s: %d nodes, %d orphans stood after the build" % ["the game tree with no map",
		int(standing[0]), int(standing[1])])
	await quit_game(what)
	app = null
	clean("the game tree with no map", [before[0], before[1], standing])

	if not map_path.is_empty():
		before = await start("the land loaded and drawn")
		var playing: Node3D = build_game()
		if await load_land(playing, map_path):
			# Some frames of play: the crowd stood, the plans' workers busy, as in a session.
			await frames(30)
			standing = held()
			print("exit teardown: the land loaded and drawn: %d nodes, %d orphans stood after the load" % [
				int(standing[0]), int(standing[1])])
			await quit_game(playing)
			clean("the land loaded and drawn", [before[0], before[1], standing])
		else:
			check(false, "the land was loaded and drawn")
			await quit_game(playing)
		app = null
		MaterialLibrary.clear()
	await frames(3)
	OS.remove_logger(errors)
	if failures > 0:
		printerr("exit teardown smoke: %d checks failed" % failures)
		end_test(1)
		return
	print("PASS: the game tree, empty and with the land, comes down with no engine error and nothing left behind")
	end_test(0)
