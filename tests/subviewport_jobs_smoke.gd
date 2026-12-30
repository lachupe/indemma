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

const ENGINE_GLOW_LEVELS: int = 7
const ENGINE_GLOW_LEVEL_SEEN: float = 0.01
const ENGINE_MIPS_PAST_HIGHEST_LEVEL: int = 3

const SCALE_SETTING: String = "rendering/scaling_3d/scale"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	sizing_pass()
	await window_size_pass()
	var before: Variant = ProjectSettings.get_setting(SCALE_SETTING)
	for scale: float in RendererChoice.SCALE_CHOICES:
		ProjectSettings.set_setting(SCALE_SETTING, scale)
		await warm_up_pass(scale)
		await feature_pass(scale)
	ProjectSettings.set_setting(SCALE_SETTING, before)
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


static func drawn_environment(view: SubViewport) -> Environment:
	var camera: Camera3D = view.get_camera_3d()
	if camera != null and camera.environment != null:
		return camera.environment
	var world: World3D = view.find_world_3d()
	if world == null:
		return null
	return world.environment if world.environment != null else world.fallback_environment


static func glow_mips_needed(environment: Environment) -> int:
	if environment == null or not environment.glow_enabled:
		return 0
	var highest: int = -1
	for level: int in range(ENGINE_GLOW_LEVELS):
		if environment.get_glow_level(level) > ENGINE_GLOW_LEVEL_SEEN:
			highest = level
	if highest < 0:
		return 0
	return highest + ENGINE_MIPS_PAST_HIGHEST_LEVEL


static func mips_of(size: Vector2i) -> int:
	return Image.create_empty(maxi(size.x, 1), maxi(size.y, 1), true, Image.FORMAT_RGBAH).get_mipmap_count()


static func game_atmospheres() -> Array[Environment]:
	var made: Array[Environment] = []
	for enhanced: bool in [false, true]:
		var environment := Environment.new()
		GraphicsSettings.apply_atmosphere(environment, enhanced)
		made.append(environment)
	return made


static func most_mips_needed() -> int:
	var most: int = 0
	for environment: Environment in game_atmospheres():
		most = maxi(most, glow_mips_needed(environment))
	return most


static func drawn_side(view: SubViewport) -> Vector2i:
	return Vector2i(Vector2(view.size) * view.scaling_3d_scale)


static func warm_view_faults(view: SubViewport, scale: float) -> PackedStringArray:
	var found := PackedStringArray()
	var needed: int = most_mips_needed()
	var side: Vector2i = drawn_side(view)
	if not is_equal_approx(view.scaling_3d_scale, scale):
		found.append("%s draws at scale %.2f, the game's is %.2f" % [view.name, view.scaling_3d_scale, scale])
	if mips_of(side) < needed:
		found.append("%s %s draws %s: %d mips, needs %d" % [view.name, view.size, side, mips_of(side), needed])
	if mips_of(side / 2) >= needed:
		found.append("%s %s draws %s, larger than the %d mips need" % [view.name, view.size, side, needed])
	return found


static func short_of_glow(node: Node) -> PackedStringArray:
	var found := PackedStringArray()
	if node is SubViewport and not (node as SubViewport).disable_3d:
		var view := node as SubViewport
		var side: Vector2i = drawn_side(view)
		var needed: int = glow_mips_needed(drawn_environment(view))
		if mips_of(side) < needed:
			found.append("%s %s has %d mips, needs %d" % [view.get_path(), view.size, mips_of(side), needed])
	for child: Node in node.get_children(true):
		found.append_array(short_of_glow(child))
	return found


func sizing_pass() -> void:
	check(GraphicsSettings.glow_least_side(null) == 1, "no environment needs no glow side")
	var plain := Environment.new()
	plain.glow_enabled = false
	check(GraphicsSettings.glow_least_side(plain) == 1, "an environment with glow off needs no glow side")
	check(most_mips_needed() > 0, "an atmosphere the game applies has glow on")
	fitted_glow_pass()


func fitted_glow_pass() -> void:
	var full: Environment = game_atmospheres()[1]
	var fitted: Environment = game_atmospheres()[1]
	var needed: int = glow_mips_needed(full)
	for side: int in [1920, 256, 255, 128, 64, 32, 16, 255, 256, 1920]:
		var drawn := Vector2i(side, side / 2)
		GraphicsSettings.fit_glow(fitted, drawn)
		check(glow_mips_needed(fitted) == mini(needed, mips_of(drawn)), "%s draws every glow level it holds and no more" % drawn)
		if mips_of(drawn) < needed:
			continue
		for level: int in range(ENGINE_GLOW_LEVELS):
			check(is_equal_approx(fitted.get_glow_level(level), full.get_glow_level(level)),
					"%s keeps glow level %d as the atmosphere set it" % [drawn, level])


func window_size_pass() -> void:
	var size_before: Vector2i = root.size
	var scale_before: float = root.scaling_3d_scale
	root.size = Vector2i(512, 320)
	root.scaling_3d_scale = 0.5
	await process_frame
	check(root.get_visible_rect().size != Vector2(root.size), "the small window is drawn under the project's stretch")
	var drawn: Vector2i = MapLighting.drawn_size(root)
	check(drawn == root.size / 2, "a %s window at 0.5 has a 3D size of half its pixels, not %s" % [root.size, drawn])
	root.size = size_before
	root.scaling_3d_scale = scale_before
	await process_frame


func feature_pass(scale: float) -> void:
	var glowing := Environment.new()
	GraphicsSettings.apply_atmosphere(glowing, true)
	var feature := FeatureWarm.new()
	root.add_child(feature)
	feature.begin(PackedStringArray([FeatureGroups.ATMOSPHERE_ENHANCED]), glowing)
	await process_frame
	var short: PackedStringArray = short_of_glow(feature)
	var feature_view := feature.find_child("FeatureWarmView", true, false) as SubViewport
	check(feature_view != null, "FeatureWarm holds its view")
	if feature_view != null:
		short.append_array(warm_view_faults(feature_view, scale))
	check(feature.running() and short.is_empty(),
		"at render scale %.2f FeatureWarm's view is not smaller than its environment's glow needs: %s" % [scale, short])
	feature.queue_free()
	await process_frame


func warm_up_pass(scale: float) -> void:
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
	warmup.stamp_path = folder + "/stamp.json"
	warmup.ladder_path = folder + "/ladder.json"
	var world: World3D = root.find_world_3d()
	var before: Environment = world.environment
	world.environment = Environment.new()
	GraphicsSettings.apply_atmosphere(world.environment, true)
	root.add_child(warmup)
	warmup.begin(true)
	var during: bool = false
	var short := PackedStringArray()
	var frames: int = 0
	var viewed: bool = false
	while warmup.holding_load() and frames < 2000:
		await process_frame
		frames += 1
		during = during or not drawing_always(warmup).is_empty()
		short.append_array(short_of_glow(warmup))
		viewed = viewed or warmup.find_child("WarmView", true, false) != null
		var warm_view := warmup.find_child("WarmView", true, false) as SubViewport
		if warm_view != null:
			short.append_array(warm_view_faults(warm_view, scale))
	warmup.cold = false
	warmup.view_opening(root)
	warmup.view_built(true)
	while not warmup.done() and frames < 4000:
		await process_frame
		frames += 1
		during = during or not drawing_always(warmup).is_empty()
		short.append_array(short_of_glow(warmup))
		viewed = viewed or warmup.find_child("WarmView", true, false) != null
		var warm_view := warmup.find_child("WarmView", true, false) as SubViewport
		if warm_view != null:
			short.append_array(warm_view_faults(warm_view, scale))
	check(warmup.done(), "the warm-up's pass ends (%d frames)" % frames)
	check(viewed, "the warm-up held its WarmView")
	check(during, "its view draws every frame while its pieces are shown")
	check(short.is_empty(), "at render scale %.2f, with glow on in the world, its view is never smaller than the glow needs: %s" % [scale, short])
	world.environment = before
	await process_frame
	var left: PackedStringArray = drawing_always(root)
	check(left.is_empty(), "the warm-up done, nothing in the tree draws every frame: %s" % [left])
	warmup.queue_free()
	for name: String in ["shipped.json", "record.json", "stamp.json"]:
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
	var short: PackedStringArray = short_of_glow(root)
	check(short.is_empty(), "no SubViewport of the game's scene draws 3D smaller than its glow needs: %s" % [short])
	app.queue_free()
	await process_frame


static func count_views(node: Node) -> int:
	var count: int = 1 if node is SubViewport else 0
	for child: Node in node.get_children(true):
		count += count_views(child)
	return count
