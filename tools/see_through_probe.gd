extends "res://tools/frame_cost_probe.gd"

# The see-through probe (docs/tasks/archive/height-field/render.md, R0; design/render.md section 7): at each reported place, about 80
# camera poses, each captured twice, off screen on the real GPU:
#   .c.png  the colour, with the background a key colour (magenta), no fog, the sky, the horizon and the distant map hidden, so
#           that a gap in the land shows the key colour and is not covered by far tiles;
#   .d.png  the view depth of every pixel (a full-screen quad reading the depth texture), the three bytes of depth * 32 in
#           r, g, b, written so that they survive the encoding exactly (calibration() checks that).
# and, per place, meta.json with every pose's camera (transform, projection matrix, viewport) and the window's origin.
# tools/see_through.py casts the ray of every pixel against the land's heights (GroundHeight.at(), the fine grid) and counts
# the holes: a pixel whose ray meets the land within 600 units while the capture shows the key colour (sky through the land) or
# a depth well beyond the hit (something seen through it).
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=forward_plus|gl_compatibility --display=xvfb \
#       --vk-icd=/usr/share/vulkan/icd.d/nvidia_icd.json --egl-vendor=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
#       --size=960x540 --expect=NVIDIA --done='^FC done' -- --script res://tools/see_through_probe.gd -- \
#       --map=$(tools/store_paths.py map) --rooms=8186,7625 --shot=OUT [--poses=all|quick] [--settle=3] [--pose-settle=0.4] [--pose=NAME,..] [--hide=class,..]
#
# Poses ("all", 80): the play camera's orbit at yaw 0..330 in 30 degree steps, pitch 25, 40 and 60 degrees, at the play zoom
# and twice it (72), and the first-person view at 8 bearings. "quick" (20): yaw in 90 degree steps and 45 (north-east, R2b: 8087), the three pitches, the
# play zoom, and the first-person bearings 0, 45, 90, 180, 270.

const KEY_COLOR := Color(1.0, 0.0, 1.0)
const DEPTH_SCALE: float = 32.0

const DEPTH_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;
uniform float compat = 0.0;
uniform float scale = 32.0;
uniform vec3 fixed_bytes = vec3(-1.0);
float srgb_to_linear(float c) {
	return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}
void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}
void fragment() {
	vec3 bytes = fixed_bytes;
	if (fixed_bytes.x < 0.0) {
		float depth = texture(depth_texture, SCREEN_UV).x;
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, compat > 0.5 ? depth * 2.0 - 1.0 : depth);
		vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		view.xyz /= view.w;
		float linear_depth = -view.z;
		uint d = uint(clamp(linear_depth * scale, 0.0, 16777215.0));
		bytes = vec3(float((d >> 16u) & 255u), float((d >> 8u) & 255u), float(d & 255u));
	}
	vec3 c = bytes / 255.0;
	ALBEDO = vec3(srgb_to_linear(c.r), srgb_to_linear(c.g), srgb_to_linear(c.b));
}
"""

var _env: Environment
var _quad: MeshInstance3D
var _quad_material: ShaderMaterial
var _out: String = ""
var _compat: bool = false
var _play_size: float = 20.0
var _calibrated: bool = false

func measure_room() -> void:
	_out = HeadlessWorld.argument("shot", "")
	if _out.is_empty():
		print("FC no --shot=DIR")
		return
	_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if _env == null:
		make_tools()
	if not _calibrated:
		_calibrated = true
		await calibration()
	var dir: String = "%s/%s" % [_out, room]
	DirAccess.make_dir_recursive_absolute(dir)
	set_canvas(false)
	await settle(2.0)
	collect()
	var terrain: Node3D = find_terrain()
	var extra: PackedStringArray = HeadlessWorld.argument("hide", "").split(",", false)
	for kind: String in ["sky", "horizon"] + Array(extra):
		hide_class(kind, true)
	var poses: Array[Dictionary] = pose_list(HeadlessWorld.argument("poses", "all"))
	var only: PackedStringArray = HeadlessWorld.argument("pose", "").split(",", false)
	if not only.is_empty():
		poses = poses.filter(func(pose: Dictionary) -> bool: return str(pose["name"]) in only)
	var meta: Array = []
	var started: int = Time.get_ticks_msec()
	var camera_before: Camera3D = root.get_camera_3d()
	_play_size = (app.rig.camera as Camera3D).size
	for pose: Dictionary in poses:
		await place_pose(pose)
		var info: Dictionary = await capture_pose(dir, str(pose["name"]))
		info["pose"] = pose
		meta.append(info)
	for kind: String in ["sky", "horizon"] + Array(extra):
		hide_class(kind, false)
	set_canvas(true)
	if app.first_person:
		app.camera_controller.set_first_person(false)
	camera_before = root.get_camera_3d()
	camera_before.environment = null
	(app.rig.camera as Camera3D).environment = null
	var origin: Vector3i = app.window.origin
	var document: Dictionary = {
		"room": room, "poses": meta, "origin": [origin.x, origin.y], "terrain_absolute": terrain.get("absolute") if terrain != null else null,
		"rendering_method": RenderingServer.get_current_rendering_method(), "play_size": _play_size,
		"cell": app.catalogue.layout.cell_of(room) if app.catalogue != null else Vector3i.ZERO,
		"bake": BakeFolder.folder(),
	}
	var file := FileAccess.open("%s/meta.json" % dir, FileAccess.WRITE)
	file.store_string(JSON.stringify(document))
	file.close()
	print("FC see_through room=%s poses=%d dir=%s seconds=%.1f" % [room, poses.size(), dir, (Time.get_ticks_msec() - started) / 1000.0])

## The poses asked for: names are unique per room and tell what they are.
func pose_list(which: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var quick: bool = which == "quick"
	var yaws: Array = [0, 45, 90, 180, 270] if quick else range(0, 360, 30)
	var zooms: Array = [1.0] if quick else [1.0, 2.0]
	for zoom: float in zooms:
		for pitch: int in [25, 40, 60]:
			for yaw: int in yaws:
				result.append({"name": "o_z%d_p%d_y%03d" % [int(zoom), pitch, yaw], "mode": "orbit", "zoom": zoom, "pitch": pitch, "yaw": yaw})
	var bearings: Array = [0, 45, 90, 180, 270] if quick else range(0, 360, 45)
	for bearing: int in bearings:
		result.append({"name": "f_b%03d" % bearing, "mode": "eyes", "bearing": bearing})
	return result

func place_pose(pose: Dictionary) -> void:
	var camera: Camera3D
	if str(pose["mode"]) == "orbit":
		if app.first_person:
			app.camera_controller.set_first_person(false)
			await wait(0.5)
		app.camera_controller.cut_forced = false
		app.rig.yaw = -deg_to_rad(float(pose["yaw"]))
		app.rig.pitch = deg_to_rad(float(pose["pitch"]))
		app.rig.camera.size = _play_size * float(pose["zoom"])
		app.rig._keep_cut = true
		app.rig.update_camera()
		camera = app.rig.camera
	else:
		if not app.first_person:
			app.camera_controller.set_first_person(true)
			await wait(0.5)
		app.fps.yaw = -deg_to_rad(float(pose["bearing"]))
		app.fps.pitch = -0.03
		app.fps.orient()
		camera = root.get_camera_3d()
	camera.environment = _env
	await settle(float(HeadlessWorld.argument("pose-settle", "0.4")))

func capture_pose(dir: String, name: String) -> Dictionary:
	var camera: Camera3D = root.get_camera_3d()
	camera.environment = _env
	_quad.visible = false
	for frame: int in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var colour: Image = root.get_texture().get_image()
	var transform: Transform3D = camera.get_camera_transform()
	var projection: Projection = camera.get_camera_projection()
	var cutaway: float = -1.0
	var terrain: Node3D = find_terrain()
	if terrain != null:
		cutaway = float((terrain.get("materials")[0] as ShaderMaterial).get_shader_parameter("cutaway"))
	colour.save_png("%s/%s.c.png" % [dir, name])
	_quad.visible = true
	_quad_material.set_shader_parameter("fixed_bytes", Vector3(-1.0, 0.0, 0.0))
	for frame: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.d.png" % [dir, name])
	_quad.visible = false
	var basis: Basis = transform.basis
	return {
		"name": name, "origin_xyz": [transform.origin.x, transform.origin.y, transform.origin.z],
		"basis": [basis.x.x, basis.x.y, basis.x.z, basis.y.x, basis.y.y, basis.y.z, basis.z.x, basis.z.y, basis.z.z],
		"projection": [projection.x.x, projection.x.y, projection.x.z, projection.x.w, projection.y.x, projection.y.y, projection.y.z, projection.y.w,
			projection.z.x, projection.z.y, projection.z.z, projection.z.w, projection.w.x, projection.w.y, projection.w.z, projection.w.w],
		"size": [colour.get_width(), colour.get_height()], "cutaway": cutaway, "ortho": camera.projection == Camera3D.PROJECTION_ORTHOGONAL,
		"fov": camera.fov, "scale": DEPTH_SCALE, "cull_mask": camera.cull_mask,
	}

func find_terrain() -> Node3D:
	return app.world_terrain as Node3D

func make_tools() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = KEY_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.55, 0.55, 0.55)
	_env.ambient_light_energy = 1.0
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.fog_enabled = false
	_env.glow_enabled = false
	_env.adjustment_enabled = false
	_env.ssao_enabled = false
	_env.ssil_enabled = false
	_env.sdfgi_enabled = false
	_env.volumetric_fog_enabled = false
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	root.use_debanding = false
	var shader := Shader.new()
	shader.code = DEPTH_SHADER
	_quad_material = ShaderMaterial.new()
	_quad_material.shader = shader
	_quad_material.set_shader_parameter("compat", 1.0 if _compat else 0.0)
	_quad_material.set_shader_parameter("scale", DEPTH_SCALE)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	mesh.custom_aabb = AABB(Vector3(-1.0e5, -1.0e5, -1.0e5), Vector3(2.0e5, 2.0e5, 2.0e5))
	_quad = MeshInstance3D.new()
	_quad.mesh = mesh
	_quad.material_override = _quad_material
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.extra_cull_margin = 16384.0
	_quad.visible = false
	app.add_child(_quad)

## Whether bytes written through the depth quad come back exactly: three known values and the key colour.
func calibration() -> void:
	var camera: Camera3D = root.get_camera_3d()
	camera.environment = _env
	_quad.visible = true
	var tests: Array[Vector3] = [Vector3(12, 200, 77), Vector3(0, 0, 0), Vector3(255, 255, 255), Vector3(1, 254, 128)]
	var good: bool = true
	for test: Vector3 in tests:
		_quad_material.set_shader_parameter("fixed_bytes", test)
		for frame: int in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var got: Color = image.get_pixel(image.get_width() / 2, image.get_height() / 2)
		var bytes := Vector3(roundf(got.r * 255.0), roundf(got.g * 255.0), roundf(got.b * 255.0))
		if bytes != test:
			good = false
		print("FC calibration wrote %s read %s" % [str(test), str(bytes)])
	_quad_material.set_shader_parameter("fixed_bytes", Vector3(-1.0, 0.0, 0.0))
	_quad.visible = false
	print("FC calibration %s" % ("ok" if good else "FAILED"))
