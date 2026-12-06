# tier: map
extends "res://tests/test_support.gd"

# No SubViewport draws every frame once its job is over (PERF.53 part b). The user, 2026-12-05, on v0.0.1: "GPU on
# the other hand is working nonstop. Even when idling." A SubViewport left at UPDATE_ALWAYS draws its world each frame
# for nothing; its update mode follows its job: drawn every frame only while the job needs it (a warm-up's view while
# its pieces are shown), once a change (UPDATE_ONCE: the minimap's cache, a request's picture), only while its
# picture is on the screen (UPDATE_WHEN_VISIBLE: the figure previews), or freed.
#
#   ./run.sh --headless --script tests/subviewport_jobs_smoke.gd
#
# The rule, over every SubViewport in the tree whatever its owner or name (internal children included):
#   - the shader warm-up's pass, run to its end on a made-up set: its view draws every frame during the pass, and once
#     done() nothing in the tree draws every frame;
#   - the game's scene (scenes/world.tscn, its HUD, minimap, inventory and profile screens, its light), built and
#     settled without a map: nothing in it draws every frame.
# MapLighting's own warm-up (the Compatibility renderer's, never headless) frees its view in the frame its queue ends.

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await warm_up_pass()
	await game_scene()
	print("subviewport_jobs_smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)


## Every SubViewport under `node` (`node` too) that draws every frame, by path.
static func drawing_always(node: Node) -> PackedStringArray:
	var found := PackedStringArray()
	if node is SubViewport and (node as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		found.append(str(node.get_path()))
	for child: Node in node.get_children(true):
		found.append_array(drawing_always(child))
	return found


func warm_up_pass() -> void:
	var folder: String = "user://subviewport_jobs_smoke-%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var list: String = folder + "/shipped.json"
	var plain: String = ShaderWarmup.id_of(MaterialLibrary.standard(Color(0.4, 0.5, 0.6), 0.8))
	var format: int = Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT
	var lines: PackedStringArray = []
	for extra: int in [0, Mesh.ARRAY_FORMAT_COLOR]:
		lines.append(JSON.stringify({"m": plain, "f": format | extra, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}))
	var file := FileAccess.open(list, FileAccess.WRITE)
	file.store_string("{\"kinds\": [%s]}" % ",".join(lines))
	file.close()
	var warmup := ShaderWarmup.new()
	warmup.shipped_path = list
	warmup.record_path = folder + "/record.json"
	warmup.stamp_path = folder + "/stamp.json"
	warmup.pending_path = folder + "/pending.json"
	warmup.verdicts_path = folder + "/verdicts.json"
	warmup.shaders_provider = WarmMaterials.shader_files
	root.add_child(warmup)
	warmup.begin(true)
	var during: bool = false
	var frames: int = 0
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		during = during or not drawing_always(warmup).is_empty()
	warmup.cold = false
	warmup.view_opening(root)
	while not warmup.done() and frames < 4000:
		await process_frame
		frames += 1
		during = during or not drawing_always(warmup).is_empty()
	check(warmup.done(), "the warm-up's pass ends (%d frames)" % frames)
	check(during, "its view draws every frame while its pieces are shown")
	await process_frame
	var left: PackedStringArray = drawing_always(root)
	check(left.is_empty(), "the warm-up done, nothing in the tree draws every frame: %s" % [left])
	warmup.queue_free()
	for name: String in ["shipped.json", "record.json", "stamp.json", "pending.json", "verdicts.json"]:
		DirAccess.remove_absolute(folder + "/" + name)
	DirAccess.remove_absolute(folder)
	await process_frame


func game_scene() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await settle(10)
	var views: int = count_views(root)
	var left: PackedStringArray = drawing_always(root)
	print("The game's scene holds %d SubViewports." % views)
	check(views > 0 and left.is_empty(),
		"the game's scene settled: %d SubViewports, none drawing every frame: %s" % [views, left])
	app.queue_free()
	await process_frame


static func count_views(node: Node) -> int:
	var count: int = 1 if node is SubViewport else 0
	for child: Node in node.get_children(true):
		count += count_views(child)
	return count
