# tier: fast
extends "res://tests/test_support.gd"

# Every shader the game draws with or the bake paints with compiles: each .gdshader under src/ and bake/ (and with
# them every .gdshaderinc they include); the bake paints in Forward+ only, so a Compatibility run leaves its
# shaders out; no script builds a shader from code (facts row render.shader_files). A
# SHADER ERROR logged while one is compiled fails the test and names the shader.
#
# Two stages. The shading language: every renderer, the headless one included, parses a shader when it is first
# handed one (Shader.get_rid()), and reports an unknown name, a wrong type or a bad include there (measured
# 2026-09-30: a broken copy of palette.gdshader, merely loaded, says nothing headless; handed to the renderer it
# logs "SHADER ERROR: Unknown identifier" from the dummy renderer). The GPU's own compile: only a real renderer
# turns that into GLSL and builds pipelines (Forward+) or GL programs (Compatibility), so under xvfb-run each
# shader is also drawn once, on a box before a camera lit by two lights with shadows, or as the sky. What only
# the drawing finds (measured 2026-09-30): a uniform array too big for a GL uniform buffer parses everywhere and
# draws on Forward+, but fails to link on Compatibility, and passes headless. Both renderers want their own run;
# under xvfb-run on this machine's NVIDIA card both get the GPU (Vulkan and OpenGL 3.3), not a software renderer.
#
#   ./run.sh --headless --script tests/shader_compile_smoke.gd -- --map=<map>      (the language only)
#   env -u WAYLAND_DISPLAY tools/xvfb.sh ./run.sh --script tests/shader_compile_smoke.gd -- --map=<map>
#   env -u WAYLAND_DISPLAY tools/xvfb.sh ./run.sh --rendering-method gl_compatibility \
#       --rendering-driver opengl3 --script tests/shader_compile_smoke.gd -- --map=<map>
#
# `tests/run_all.sh --tier=capture` makes the three xvfb runs (tests/tiers.txt: shader_compile_smoke@forward_plus,
# @mobile and @gl_compatibility, each on an xvfb display of its own and with --renderer=); the fast tier makes the
# headless one. Only the drawn runs find a built-in that Compatibility (GLSL ES 3.0) lacks, as textureGather
# (FIX.317: "only supported on high-end platforms"): the headless parse passes it in every rendering method.
#
# The map is not read; the argument is accepted as every test takes it. Outside xvfb-run a run that is not
# headless refuses to open a window and fails, unless given --allow-window. --renderer=forward_plus (or
# gl_compatibility, mobile) fails the run when Godot is running another renderer than the one asked for (a
# fallback). --extra=<res:// or absolute path> adds a shader file to the list, to see the test catch a broken one.

const FRAMES_EACH: int = 4
const BAKE_SHADERS: String = "res://bake"
const COMPATIBILITY: String = "gl_compatibility"
const NO_INSTANCE_UNIFORM_SHADERS: PackedStringArray = [
	"res://src/runtime/world/shaders/palette.gdshaderinc",
	"res://src/runtime/world/shaders/palette_opaque.gdshaderinc",
	"res://src/runtime/world/shaders/palette.gdshader",
	"res://src/runtime/world/shaders/palette_both.gdshader",
	"res://src/runtime/world/shaders/palette_cutout.gdshader",
	"res://src/runtime/world/shaders/palette_bush_cards.gdshader",
	"res://src/runtime/world/shaders/palette_bush_albedo.gdshaderinc",
	"res://src/runtime/world/shaders/palette_canopy.gdshader",
	"res://src/runtime/world/shaders/palette_canopy_body.gdshaderinc",
	"res://src/runtime/world/shaders/palette_leaf_cards.gdshader",
	"res://src/runtime/world/shaders/palette_cut.gdshader",
	"res://src/runtime/world/shaders/palette_scan.gdshaderinc",
	"res://src/runtime/world/shaders/palette_scan.gdshader",
	"res://src/runtime/world/shaders/palette_scan_cut.gdshader",
	"res://src/runtime/world/shaders/way_piece.gdshader",
]

## Every error the shader compilers log while the test runs (a SHADER ERROR, or an error naming a shader, as a GL
## program that fails to link does), from any thread, with the shader being compiled at the time.
class ShaderErrors extends Logger:
	var mutex := Mutex.new()
	var current: String = ""
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		var text := "%s %s" % [code, rationale]
		if error_type != ERROR_TYPE_SHADER and not ("shader" in text.to_lower() or "shader" in file.to_lower()):
			return
		mutex.lock()
		errors.append("%s: %s (%s:%d %s)" % [current if current != "" else "(no shader being drawn)",
				text.strip_edges(), file, line, function])
		mutex.unlock()

	func begin(name: String) -> void:
		mutex.lock()
		current = name
		mutex.unlock()

	func count() -> int:
		mutex.lock()
		var result := errors.size()
		mutex.unlock()
		return result

var failed: bool = false
var shader_errors := ShaderErrors.new()
var camera: Camera3D
var environment: WorldEnvironment

func _initialize() -> void: call_deferred("run")

func option(name: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % name):
			return argument.substr(name.length() + 3)
	return ""

func run() -> void:
	OS.add_logger(shader_errors)
	var headless := DisplayServer.get_name() == "headless"
	var method := RenderingServer.get_current_rendering_method()
	print("Shader compile smoke: display %s, rendering method %s, driver %s, adapter %s" % [DisplayServer.get_name(),
			method, RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	if not headless and OS.get_environment("INDEMMA_XVFB").is_empty() and not "xvfb-run" in OS.get_environment("XAUTHORITY") and not "--allow-window" in OS.get_cmdline_user_args():
		check(false, "Not on a virtual display: this test would open a window on the screen; run it under tools/xvfb.sh (or pass --allow-window)")
		finish()
		return
	var wanted := option("renderer")
	check(wanted == "" or wanted == method, "Asked for the %s renderer, running %s (Godot fell back?)" % [wanted, method])

	var files: PackedStringArray = PackedStringArray(ShaderCatalogue.files())
	var painted: PackedStringArray = PackedStringArray(ShaderCatalogue.files(BAKE_SHADERS))
	check(not painted.is_empty(), "Found %d .gdshader files under %s" % [painted.size(), BAKE_SHADERS])
	var includes: PackedStringArray = []
	collect(ShaderCatalogue.UNDER, includes)
	var extra := option("extra")
	if extra != "":
		files.append(extra)
	check(files.size() >= 10, "Found %d .gdshader files under %s" % [files.size(), ShaderCatalogue.UNDER])
	if method != COMPATIBILITY:
		files.append_array(painted)
	var shaders: Array[Dictionary] = []
	for path in files:
		var shader := load_shader(path)
		check(shader != null and shader.code != "", "%s loads" % path)
		if shader != null:
			shaders.append({"name": path, "shader": shader})
	shaders.append_array(check_includes(shaders, includes, painted))
	check_no_palette_instance_uniforms()

	# The shading language itself, which even the headless renderer runs when a shader is first handed to it.
	for entry in shaders:
		shader_errors.begin(entry["name"])
		var before := shader_errors.count()
		(entry["shader"] as Shader).get_rid()
		report(entry["name"], shader_errors.count() - before, "parsing")
	if headless:
		summary(shaders.size(), "parsed (headless: nothing compiled for a GPU; run it under xvfb-run, see the header)")
		finish()
		return

	# The GPU's own compile of what the language made: GLSL built into pipelines or GL programs, per pass.
	stage()
	for entry in shaders:
		await draw(entry["name"], entry["shader"])
	shader_errors.begin("(after the last shader)")
	for i in FRAMES_EACH:
		await RenderingServer.frame_post_draw
	summary(shaders.size(), "parsed and drawn in %s" % RenderingServer.get_current_rendering_method())
	finish()

func summary(count: int, what: String) -> void:
	for line in shader_errors.errors:
		printerr(line)
	check(shader_errors.count() == 0, "%d shader error(s) among %d shaders" % [shader_errors.count(), count])
	print("Shader compile smoke: %d shaders %s" % [count, what])

func report(name: String, errors: int, stage_name: String) -> void:
	if errors > 0:
		failed = true
		printerr("%s: %d shader error(s) %s" % [name, errors, stage_name])

func finish() -> void:
	OS.remove_logger(shader_errors)
	print("Shader compile smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func collect(directory: String, includes: PackedStringArray) -> void:
	for name in DirAccess.get_files_at(directory):
		if name.ends_with(".gdshaderinc"):
			includes.append(directory.path_join(name))
	for name in DirAccess.get_directories_at(directory):
		collect(directory.path_join(name), includes)

## A shader from the project by resource path, or from anywhere by its text (an --extra outside the project).
func load_shader(path: String) -> Shader:
	var text := ""
	if path.begins_with("res://"):
		var loaded := load(path) as Shader
		if loaded == null:
			return null
		text = loaded.code
	else:
		text = FileAccess.get_file_as_string(path)
	if text == "":
		return null
	var shader := Shader.new()
	shader.code = text
	return shader

## Every include under src/ is compiled by some shader drawn here, directly or through another include, so a
## broken include cannot go unnoticed because nothing drawn here reads it. One that no shader includes yet (one
## written ahead of its users, as src/runtime/core/grid.gdshaderinc) is returned wrapped in a spatial shader of its own.
func check_includes(shaders: Array[Dictionary], includes: PackedStringArray, painted: PackedStringArray) -> Array[Dictionary]:
	var reached := {}
	var pending: Array[String] = []
	for entry in shaders:
		pending.append((entry["shader"] as Shader).code)
	for path in painted:
		pending.append((load(path) as Shader).code)
	while not pending.is_empty():
		var code: String = pending.pop_back()
		for line in code.split("\n"):
			var stripped := line.strip_edges()
			if not stripped.begins_with("#include"):
				continue
			var path := stripped.get_slice("\"", 1)
			if path in reached:
				continue
			reached[path] = true
			check(ResourceLoader.exists(path), "%s is included and exists" % path)
			if ResourceLoader.exists(path):
				pending.append((load(path) as ShaderInclude).code)
	var wrapped: Array[Dictionary] = []
	for path in includes:
		if path in reached:
			continue
		print("Shader compile smoke: %s is included by no shader; drawn in a shader of its own" % path)
		var shader := Shader.new()
		shader.code = "shader_type spatial;\n#include \"%s\"\nvoid fragment() {\n\tALBEDO = vec3(0.5);\n}\n" % path
		wrapped.append({"name": path + " (alone)", "shader": shader})
	return wrapped

func check_no_palette_instance_uniforms() -> void:
	var rx := RegEx.new()
	rx.compile("\\binstance\\s+uniform\\b")
	for path: String in NO_INSTANCE_UNIFORM_SHADERS:
		var text: String = FileAccess.get_file_as_string(path)
		check(text != "", "%s is readable for instance uniform check" % path)
		check(rx.search(text) == null, "%s must not declare instance uniform (overflows 4096 instance buffer)" % path)

## A camera looking at the origin, a light with shadows (so the shadow pass is built too) and an environment
## whose sky each sky shader takes in turn.
func stage() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0.0, 0.0, 3.0)
	root.add_child(camera)
	camera.make_current()
	var light := DirectionalLight3D.new()
	light.shadow_enabled = true
	light.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	root.add_child(light)
	var omni := OmniLight3D.new()
	omni.position = Vector3(1.0, 1.0, 1.5)
	omni.shadow_enabled = true
	root.add_child(omni)
	environment = WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	root.add_child(environment)

func draw(name: String, shader: Shader) -> void:
	shader_errors.begin(name)
	var before := shader_errors.count()
	var material := ShaderMaterial.new()
	material.shader = shader
	var node: Node = null
	match shader.get_mode():
		Shader.MODE_SKY:
			var sky := Sky.new()
			sky.sky_material = material
			environment.environment.sky = sky
			environment.environment.background_mode = Environment.BG_SKY
		Shader.MODE_SPATIAL:
			var mesh := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.5, 1.5, 0.2)
			mesh.mesh = box
			mesh.material_override = material
			mesh.rotation_degrees = Vector3(20.0, 30.0, 0.0)
			root.add_child(mesh)
			node = mesh
		Shader.MODE_CANVAS_ITEM:
			var rect := ColorRect.new()
			rect.size = Vector2(64.0, 64.0)
			rect.material = material
			root.add_child(rect)
			node = rect
		_:
			check(false, "%s: a shader mode this test does not draw (%d)" % [name, shader.get_mode()])
	for i in FRAMES_EACH:
		await RenderingServer.frame_post_draw
	if node != null:
		node.queue_free()
	if shader.get_mode() == Shader.MODE_SKY:
		environment.environment.background_mode = Environment.BG_COLOR
		environment.environment.sky = null
	await process_frame
	report(name, shader_errors.count() - before, "drawing")
