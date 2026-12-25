# tier: map
extends "res://tests/test_support.gd"

# The lines the engine prints of the game's own doing while it runs and as it closes (the user's console, 2026-10-08):
#   ERROR: BUG, indexing did not unpair geometries from light.   (at instance_set_scenario, and at instance_set_base)
#   WARNING: N ObjectDB instances were leaked at exit
#   ERROR: N resources still in use at exit
#
#   ./run.sh --headless --script tests/console_lines_smoke.gd -- --map=$(tools/store_paths.py map)
#   tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tests/console_lines_smoke.gd -- --map=...                 (the variant @drawn, capture tier)
#
# The unpair line is Godot's #121989 (4.7; fixed in 4.8): a geometry is paired with an omni or spot light only while
# its layers meet the light's mask, and under Forward+ it is not unpaired when its layers change, so a geometry moved
# to layers no light's mask meets while a light reaches it stays in that light's list, and the light prints the line
# twice when it leaves the tree. The game did that in one place: MapHorizon took the distant map's batches off every
# layer (`layers = 0`) where the land draws the world's ground, and the lantern stood in their box when the body came
# down from an upper storey. They go to RenderLayers.UNDRAWN_LAYER now. The line is printed only where the scene is
# drawn, so:
#   - everywhere: UNDRAWN_LAYER is outside what a camera draws and inside what a light lights by default; no script
#     under src/ takes a geometry off every layer, and none gives an omni or spot light a mask of its own (a
#     directional light is not paired, so the suns' masks are free);
#   - where it draws (not --headless): a mesh under an omni light goes to UNDRAWN_LAYER and is no longer drawn, and
#     the light leaves the tree without the line; then the game itself: the body goes up a storey of the world and
#     down again (tools/console_walk.gd's stair), the horizon's batches are on UNDRAWN_LAYER, and the lantern taken
#     out of the tree and put back prints nothing.
# What the engine prints after the test's verdict, as the game is freed, is counted by tests/run_all.sh from the log
# (LEAK and UNPAIR in the results line): with the map this test starts the whole game and walks, and must leave no
# object and no resource (tests/leaks.txt holds it to 0).

const MapSource = preload("res://tests/map_source.gd")
const Walk = preload("res://tools/console_walk.gd")

## Counts the engine's unpair lines, from any thread.
class Unpaired extends Logger:
	var count: int = 0

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if code.contains("did not unpair") or rationale.contains("did not unpair"):
			count += 1

var failed: bool = false

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func run() -> void:
	var unpaired := Unpaired.new()
	OS.add_logger(unpaired)
	var drawn: bool = DisplayServer.get_name() != "headless"
	# The layer itself.
	var camera := Camera3D.new()
	var omni := OmniLight3D.new()
	var spot := SpotLight3D.new()
	check(RenderLayers.UNDRAWN_LAYER != 0 and RenderLayers.UNDRAWN_LAYER & camera.cull_mask == 0,
		"No camera draws the undrawn layer by default: %d against %d" % [RenderLayers.UNDRAWN_LAYER, camera.cull_mask])
	check(RenderLayers.UNDRAWN_LAYER & omni.light_cull_mask != 0 and RenderLayers.UNDRAWN_LAYER & spot.light_cull_mask != 0,
		"Every omni and spot light reaches the undrawn layer by default")
	check(RenderLayers.UNDRAWN_LAYER & (RenderLayers.ROCK_LAYER | RenderLayers.OUTSIDE_LAYER | RenderLayers.EVERY_LAYER) == 0,
		"The undrawn layer is none of the drawn ones")
	camera.free()
	omni.free()
	spot.free()
	# The scripts: nothing taken off every layer, no omni or spot light with a mask of its own.
	var off_layers := RegEx.create_from_string("\\blayers\\s*=\\s*0\\b|\\blayers\\s*=\\s*0\\s+if\\b|\\belse\\s+0\\s*$")
	var masked := RegEx.create_from_string("\\blight_cull_mask\\s*=")
	var taken_off: Array[String] = []
	var masks: Array[String] = []
	var scripts: int = 0
	var folders: Array[String] = ["res://src"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(sub))
		for file: String in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			scripts += 1
			var number: int = 0
			for line: String in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
				number += 1
				var code: String = line.get_slice("#", 0)
				if code.contains("layers") and not code.contains("RenderLayers.UNDRAWN_LAYER") and off_layers.search(code) != null:
					taken_off.append("%s:%d" % [folder.path_join(file), number])
				if masked.search(code) != null and file != "map_lighting.gd":
					masks.append("%s:%d" % [folder.path_join(file), number])
	check(scripts > 300, "The scripts under src/ are read: %d" % scripts)
	check(taken_off.is_empty(), "No script takes a geometry off every layer (RenderLayers.UNDRAWN_LAYER is for that): %s" % [taken_off])
	check(masks.is_empty(), "No light but MapLighting's suns has a mask of its own: %s" % [masks])
	if drawn:
		await draw_checks(unpaired)
	else:
		print("console_lines_smoke: headless, nothing is drawn and no light is paired: the drawn checks are the @drawn variant's")
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await game_checks(unpaired, drawn)
	check(unpaired.count == 0, "The engine did not say 'did not unpair geometries from light': %d times" % unpaired.count)
	OS.remove_logger(unpaired)
	print("console_lines_smoke: %d checks, drawn %s, %s" % [checks_run, drawn, "FAILED" if failed else "ok"])
	end_test(1 if failed else 0)

## A mesh under an omni light, alone before a camera: drawn, then on the undrawn layer not drawn, and the light leaves
## the tree in silence.
func draw_checks(unpaired: Unpaired) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.0, 6.0)
	stage.add_child(camera)
	camera.make_current()
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.0, 0.0)
	stage.add_child(light)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	stage.add_child(box)
	await frames(6)
	var shown: int = int(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	box.layers = RenderLayers.UNDRAWN_LAYER
	await frames(6)
	var hidden: int = int(root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	check(shown > 0 and hidden == 0, "A mesh on the undrawn layer is not drawn: %d primitives, then %d" % [shown, hidden])
	stage.remove_child(light)
	await frames(2)
	check(unpaired.count == 0, "A light leaves the tree in silence after a mesh under it went to the undrawn layer: %d lines" % unpaired.count)
	light.free()
	stage.queue_free()
	await frames(2)

## The game: up a storey of the world and down again, the horizon's batches undrawn on the ground, the lantern out of
## the tree and back.
func game_checks(unpaired: Unpaired, drawn: bool) -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path_of(), "")
	if not await await_frames_until(func() -> bool: return not app.loading, 240.0):
		check(false, "The game loads the map")
		return
	var stair: Array = Walk.world_stair(app.catalogue)
	check(stair.size() == 3, "The map has a way up a storey in the world's own frame: %s" % [stair])
	if stair.size() < 3:
		return
	var first: bool = true
	for room: Variant in stair:
		app.navigator.confirm_room(str(room), first)
		first = false
		await frames(8)
		await await_frames_until(func() -> bool: return app.window.drawn_whole(), 30.0)
		app.camera_controller.set_first_person(true)
		await frames(8)
		app.camera_controller.set_first_person(false)
		await frames(4)
	var horizon: MapHorizon = null
	for node: Node in app.find_children("*", "MultiMeshInstance3D", true, false):
		if node is MapHorizon:
			horizon = node as MapHorizon
	check(horizon != null, "The game has its distant map")
	if horizon != null and horizon.land_over:
		check(horizon.layers == RenderLayers.UNDRAWN_LAYER and horizon.tiles.layers == RenderLayers.UNDRAWN_LAYER,
			"On the world's ground the distant map's tiles are on the undrawn layer: %d, %d" % [horizon.layers, horizon.tiles.layers])
	elif horizon != null:
		print("console_lines_smoke: the land does not draw the ground here (land_over off): the tiles' layer is not looked at")
	var lantern: Light3D = app.lighting.lantern
	var holder: Node = lantern.get_parent()
	var place: int = lantern.get_index()
	holder.remove_child(lantern)
	await frames(2)
	holder.add_child(lantern)
	holder.move_child(lantern, place)
	await frames(2)
	check(unpaired.count == 0, "The lantern leaves the tree in silence after the walk%s: %d lines" % ["" if drawn else " (headless: nothing was paired)", unpaired.count])

func map_path_of() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			return argument.trim_prefix("--map=")
	return ""
