extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const BODY: String = "res://src/runtime/world/shaders/land_body.gdshaderinc"
const BODY_CUT: String = "void fragment()"
const LAND_PATHS: Array[String] = ["res://src/runtime/world/shaders/land.gdshader", "res://src/runtime/world/shaders/land_lit.gdshader"]
const VIEWS: Array[Array] = [["open", "15970:high"], ["open_far", "15970:third+orbit,90,0.27,36"], ["bree", "117635:high"], ["cave_mouth", "8604:third+orbit,90,0.27,36"], ["cut_away", "105888:high"]]
const CLASSES: Array[Array] = [
	["land", "top", 0], ["hidden", "top", 1], ["hidden_finer_ring", "top", 2], ["hidden_land_cut", "top", 3], ["hidden_room", "top", 4], ["hidden_rest", "top", 5],
	["sunk", "top", 6], ["sunk_all", "top", 7], ["sunk_seen", "seen", 6], ["sunk_all_seen", "seen", 7],
	["front_hidden", "front", 1], ["front_finer_ring", "front", 2], ["front_land_cut", "front", 3], ["front_room", "front", 4], ["front_rest", "front", 5]]
const MUST_SHOW: Array[String] = ["land"]
const VARIANTS: Array[String] = ["top", "seen", "front"]
const THRESHOLD: int = 64
const SETTLE_FRAMES: int = 150
const WARM_FRAMES: int = 30
const RENDER_FRAMES: int = 6
const TIMED_FRAMES: int = 120
const TOP_PRIORITY: int = 127

const FRAGMENT: String = """void fragment() {
	vec2 uv = world_uv(world_xz);
	float cut_rim;
	bool hidden = shell_left_out(uv, CAMERA_POSITION_WORLD, CAMERA_DIRECTION_WORLD, FRAGCOORD.xy, cut_rim);
	bool finer = inner.z > inner.x && world_xz.x > inner.x && world_xz.x < inner.z && world_xz.y > inner.y && world_xz.y < inner.w;
	bool cut = !finer && land_cut_count > 0 && in_land_cut(world_xz);
	bool under_room = !finer && !cut && room_covers(uv);
	bool chosen = false;
	if (probe_class == 0) {
		chosen = !hidden;
	} else if (probe_class == 1) {
		chosen = hidden;
	} else if (probe_class == 2) {
		chosen = hidden && finer;
	} else if (probe_class == 3) {
		chosen = hidden && cut;
	} else if (probe_class == 4) {
		chosen = hidden && under_room;
	} else if (probe_class == 5) {
		chosen = hidden && !finer && !cut && !under_room;
	} else if (probe_class == 6) {
		chosen = !hidden && sunk > 0.0;
	} else if (probe_class == 7) {
		chosen = !hidden && sunk > 0.999;
	}
"""
const END_ON_TOP: String = """	if (!chosen) {
		discard;
	}
	ALBEDO = vec3(probe_bright);
	ALPHA = 1.0;
}
"""
const END_SEEN: String = """	if (hidden) {
		discard;
	}
	ALBEDO = vec3(chosen ? probe_bright : 0.0);
}
"""

var app: MapExplorer
var console: CaptureConsole
var shaders: Dictionary[String, Shader] = {}
var out: String = ""
var views_only: bool = false

func _initialize() -> void:
	OS.delta_smoothing = false
	Engine.physics_jitter_fix = 0.0
	run.call_deferred()

func fail(why: String) -> void:
	print("Land hidden probe: failed: %s" % why)
	quit(1)

func run() -> void:
	if not HeadlessWorld.require_drawing("land_hidden_probe"):
		fail("no renderer")
		return
	out = HeadlessWorld.argument("out")
	if out.is_empty():
		fail("give --out=DIR")
		return
	DirAccess.make_dir_recursive_absolute(out)
	views_only = HeadlessWorld.argument("only") == "views"
	var size: PackedStringArray = HeadlessWorld.argument("size", "1920x1080").split("x")
	root.size = Vector2i(int(size[0]), int(size[1])) if size.size() == 2 else Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "land_hidden_probe")
	if app == null:
		fail("no world scene")
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		fail("no map")
		return
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if not HeadlessWorld.require_land(app, "land_hidden_probe"):
		fail("the map or its land did not load")
		return
	var broken: String = build_shaders()
	if not broken.is_empty():
		fail(broken)
		return
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = float(HeadlessWorld.argument("watchdog", "120"))
	console.fixed_step = true
	app.render_scale.set_dynamic(false)
	for line: String in ["#hud hide", "#hour 12.5", "#weather clear"]:
		var reply: Dictionary = await console.run(line)
		if not bool(reply["ok"]):
			fail("%s: %s" % [line, str(reply.get("error", ""))])
			return
	var results: Array[Dictionary] = []
	var wrong: PackedStringArray = []
	for view: Array in VIEWS:
		var name: String = view[0]
		var usual: String = view[1]
		var result: Dictionary = await measure(name, HeadlessWorld.argument(name.replace("_", "-"), usual))
		if result.has("error"):
			fail("%s: %s" % [name, str(result["error"])])
			return
		results.append(result)
		var classes: Dictionary = result["classes"]
		for wanted: String in MUST_SHOW:
			if classes.has(wanted) and int((classes[wanted] as Dictionary)["pixels"]) == 0:
				wrong.append("%s/%s" % [name, wanted])
	report(results)
	if not wrong.is_empty():
		fail("the two renders are identical where land is on screen: %s" % ", ".join(wrong))
		return
	print("Land hidden probe: done")
	quit(0)

func build_shaders() -> String:
	var body: String = FileAccess.get_file_as_string(BODY)
	var at: int = body.find(BODY_CUT)
	if at < 0:
		return "no '%s' in %s" % [BODY_CUT, BODY]
	var head: String = body.substr(0, at)
	var uniforms: String = "uniform int probe_class = 0;\nuniform float probe_bright = 0.0;\n\n"
	for variant: String in VARIANTS:
		var modes: String = "fog_disabled, depth_test_disabled" if variant == "top" else "fog_disabled"
		var shader := Shader.new()
		shader.code = "shader_type spatial;\nrender_mode %s;\n%s%s%s%s" % [modes, head, uniforms, FRAGMENT, END_SEEN if variant == "seen" else END_ON_TOP]
		var declared: Array = shader.get_shader_uniform_list()
		if not declared.any(func(each: Dictionary) -> bool: return str(each["name"]) == "probe_class"):
			return "the counting shader '%s' did not compile (see the SHADER ERROR above)" % variant
		shaders[variant] = shader
	return ""

func land_materials() -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	for material: ShaderMaterial in app.world_terrain.materials:
		if material.shader != null and LAND_PATHS.has(material.shader.resource_path):
			found.append(material)
	return found

func measure(name: String, spec: String) -> Dictionary:
	var parts: PackedStringArray = spec.split(":")
	if parts.size() != 2:
		return {"error": "a view is ROOM:CAMERA, not %s" % spec}
	var lines: PackedStringArray = ["#goto %s" % parts[0]]
	for step: String in parts[1].split("+"):
		lines.append("#cam %s" % step.replace(",", " "))
	Engine.time_scale = 1.0
	app.process_mode = Node.PROCESS_MODE_INHERIT
	app.camera_controller.cut_forced = false
	app.rig.yaw = 0.0
	for line: String in lines:
		var reply: Dictionary = await console.run(line)
		if not bool(reply["ok"]):
			return {"error": "%s: %s" % [line, str(reply.get("error", ""))]}
	var late: String = await console.wait_for([CaptureEvents.SETTLED] as Array[String])
	if not late.is_empty():
		return {"error": late}
	for _frame: int in SETTLE_FRAMES:
		await process_frame
	for _step: int in 3:
		app.lighting.advance(30.0)
	app.lighting.snap(app.lighting.sky)
	await process_frame
	Engine.time_scale = 0.0
	app.process_mode = Node.PROCESS_MODE_DISABLED
	var materials: Array[ShaderMaterial] = land_materials()
	if materials.is_empty():
		return {"error": "no land material was found"}
	quiet_screen()
	var folder: String = "%s/%s" % [out, name]
	DirAccess.make_dir_recursive_absolute(folder)
	var cutaway: float = 0.0
	var cuts: int = 0
	for material: ShaderMaterial in materials:
		var shown: Variant = material.get_shader_parameter("cutaway")
		var counted_cuts: Variant = material.get_shader_parameter("land_cut_count")
		cutaway = maxf(cutaway, 0.0 if shown == null else float(shown))
		cuts = maxi(cuts, 0 if counted_cuts == null else int(counted_cuts))
	var first: Image = await render(WARM_FRAMES)
	var again: Image = await render(RENDER_FRAMES)
	first.save_png("%s/view.png" % folder)
	var total: int = first.get_width() * first.get_height()
	var result: Dictionary = {"view": name, "spec": spec, "camera_mode": str(app.camera_controller.mode()), "cutaway": cutaway, "land_cut_count": cuts,
		"cut_forced": app.camera_controller.cut_forced, "width": first.get_width(), "height": first.get_height(), "materials": materials.size(),
		"threshold": THRESHOLD, "noise_pixels": differing(first, again)}
	var times: PackedFloat32Array = await gpu_times()
	result["gpu_ms"] = {"median": times[times.size() / 2], "tenth": times[times.size() / 10], "ninetieth": times[times.size() * 9 / 10], "frames": times.size()}
	result["cut_grid"] = cut_grid()
	var classes: Dictionary = {}
	var warmed: PackedStringArray = []
	var wanted: Array[Array] = []
	if not views_only:
		wanted = CLASSES
	for entry: Array in wanted:
		var label: String = entry[0]
		var variant: String = entry[1]
		var number: int = entry[2]
		var frames: int = RENDER_FRAMES if warmed.has(variant) else WARM_FRAMES
		warmed.append(variant)
		var pixels: int = await count_class(materials, variant, number, frames, "%s/%s" % [folder, label])
		classes[label] = {"pixels": pixels, "percent": 100.0 * float(pixels) / float(total)}
	result["classes"] = classes
	return result

func gpu_times() -> PackedFloat32Array:
	var target: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(target, true)
	await console.draw_frames(WARM_FRAMES)
	var times := PackedFloat32Array()
	for _frame: int in TIMED_FRAMES:
		await console.draw_frames(1)
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(target))
	RenderingServer.viewport_set_measure_render_time(target, false)
	times.sort()
	return times

func cut_grid() -> Dictionary:
	var grid: LandCutGrid = app.world_terrain.cuts_for_shader()
	var filled: int = 0
	var most: int = 0
	var held: int = 0
	for told: float in grid.buckets:
		var here: int = roundi(told) & LandCutGrid.HELD_MOST
		filled += 1 if here > 0 else 0
		most = maxi(most, here)
		held += here
	return {"cuts": grid.count, "bucket": LandCutGrid.BUCKET, "buckets": grid.buckets.size(), "filled": filled, "most_in_one": most, "held_in_all": held}

func quiet_screen() -> void:
	var environment: Environment = app.lighting.environment
	environment.glow_enabled = false
	environment.adjustment_enabled = false
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.0
	environment.fog_enabled = false
	environment.volumetric_fog_enabled = false
	environment.ssao_enabled = false
	environment.ssil_enabled = false
	environment.ssr_enabled = false
	root.use_taa = false
	root.use_debanding = false
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	root.scaling_3d_scale = 1.0

func render(frames: int) -> Image:
	await console.draw_frames(frames)
	var picture: Image = root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	return picture

func count_class(materials: Array[ShaderMaterial], variant: String, number: int, frames: int, path: String) -> int:
	var shader_before: Array[Shader] = []
	var next_before: Array[Material] = []
	var priority_before: Array[int] = []
	var counting: Array[ShaderMaterial] = []
	for material: ShaderMaterial in materials:
		shader_before.append(material.shader)
		next_before.append(material.next_pass)
		priority_before.append(material.render_priority)
		var target: ShaderMaterial = material
		if variant == "front":
			target = material.duplicate() as ShaderMaterial
			target.next_pass = null
			material.next_pass = target
		target.shader = shaders[variant]
		target.set_shader_parameter("probe_class", number)
		if variant != "seen":
			target.render_priority = TOP_PRIORITY
		counting.append(target)
	var pair: Array[Image] = []
	for bright: float in [0.0, 1.0]:
		for target: ShaderMaterial in counting:
			target.set_shader_parameter("probe_bright", bright)
		pair.append(await render(frames))
	for index: int in materials.size():
		var material: ShaderMaterial = materials[index]
		material.shader = shader_before[index]
		material.next_pass = next_before[index]
		material.render_priority = priority_before[index]
	pair[1].save_png("%s.png" % path)
	return differing(pair[0], pair[1])

func differing(one: Image, other: Image) -> int:
	var a: PackedByteArray = one.get_data()
	var b: PackedByteArray = other.get_data()
	var pixels: int = 0
	for at: int in range(0, mini(a.size(), b.size()), 3):
		if absi(a[at] - b[at]) > THRESHOLD or absi(a[at + 1] - b[at + 1]) > THRESHOLD or absi(a[at + 2] - b[at + 2]) > THRESHOLD:
			pixels += 1
	return pixels

func report(results: Array[Dictionary]) -> void:
	var method: String = RenderingServer.get_current_rendering_method()
	print("Land hidden probe: renderer %s; a pixel counts when a channel differs by more than %d/255" % [method, THRESHOLD])
	for result: Dictionary in results:
		var on: bool = float(result["cutaway"]) > 0.001
		print("%s %s: %dx%d, camera %s, cutaway %.3f (%s%s), land cuts %d, noise pixels %d" % [str(result["view"]), str(result["spec"]), int(result["width"]),
			int(result["height"]), str(result["camera_mode"]), float(result["cutaway"]), "active" if on else "NOT active",
			", forced" if bool(result["cut_forced"]) else "", int(result["land_cut_count"]), int(result["noise_pixels"])])
		var gpu: Dictionary = result["gpu_ms"]
		var grid: Dictionary = result["cut_grid"]
		print("%s: GPU ms a frame, median %.3f (tenth %.3f, ninetieth %.3f, %d frames); cut grid: %d cuts, %d of %d buckets of %d units filled, most in one %d, mean %.2f" % [
			str(result["view"]), float(gpu["median"]), float(gpu["tenth"]), float(gpu["ninetieth"]), int(gpu["frames"]), int(grid["cuts"]), int(grid["filled"]),
			int(grid["buckets"]), int(grid["bucket"]), int(grid["most_in_one"]), float(grid["held_in_all"]) / maxf(float(grid["filled"]), 1.0)])
	var header: String = "%-20s" % "class"
	for result: Dictionary in results:
		header += "%22s" % str(result["view"])
	print(header)
	for entry: Array in CLASSES:
		var label: String = entry[0]
		var row: String = "%-20s" % label
		for result: Dictionary in results:
			var classes: Dictionary = result["classes"]
			if classes.has(label):
				var counted: Dictionary = classes[label]
				row += "%13d %7.2f%%" % [int(counted["pixels"]), float(counted["percent"])]
		if not views_only:
			print(row)
	var file: FileAccess = FileAccess.open("%s/land_hidden.json" % out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"renderer": method, "views": results}, "\t"))
	file.close()
