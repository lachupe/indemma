# ticket: FEAT.154
extends SceneTree

# Which engine calls make the main thread wait for the GPU (FEAT.154, the laptop's stutters of 2026-10-29). Each frame
# records --pending GPU work (a compute dispatch, not yet submitted) and then makes one call of a kind, timed on the main
# thread. A call that reads back from the GPU (a mesh's arrays, a texture's picture) submits the work recorded so far and
# waits for it, so it takes about the pending work's time; one that only uploads does not. On the desktop (RTX 3060 Ti,
# 2026-10-29) with ~30 ms pending: mesh_arrays and texture_image 27-29 ms, the uploads 0.1-0.2 ms, mesh_arrays_kept (through
# GpuReadback, arrays kept) 0.2 ms. Run off screen on a real GPU, never on the user's display:
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --out=DIR --method=mobile --size=1920x1080 --display=xvfb \
#       --vk-icd=/usr/share/vulkan/icd.d/nvidia_icd.json --egl-vendor=/usr/share/glvnd/egl_vendor.d/10_nvidia.json \
#       --expect=NVIDIA --done='^GPU_SYNC done' -- --script res://tools/gpu_sync_probe.gd -- [--pending=200000] \
#       [--load=10] [--reps=10] [--big=6]
# (the ThinkPad: --expect=Intel and the default cage display, as in docs/manual/store-and-machine.md)
#
# --pending: the dispatch's loop count (200000 is ~30 ms on the desktop; 0 records none). --load: a full-screen shader's
# loop count a pixel (the frame's own GPU time). --reps: calls of each kind. --big: big pieces uploaded in one frame.
# One line a kind: `GPU_SYNC kind=... reps=N call_ms_median=... call_ms_max=... gpu_ms=...` (gpu_ms: the viewport's
# measured GPU time a frame), then `GPU_SYNC done`.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const KINDS: Array[String] = ["none", "mesh_upload", "mesh_arrays", "mesh_arrays_kept", "texture_upload", "texture_image",
	"mesh_upload_big", "texture_upload_big"]

## Big pieces uploaded in one frame (mesh_upload_big, texture_upload_big).
var BIG_COUNT: int = 6
var _load: int = 400
var _reps: int = 12
var _kind: int = 0
var _rep: int = -6
var _times: Dictionary[String, Array] = {}
var _gpu: Array[float] = []
var _arrays: Array = []
var _image: Image
var _big_arrays: Array = []
var _big_image: Image
var _keep: Array = []

func _initialize() -> void:
	_load = int(HeadlessWorld.argument("load", str(_load)))
	BIG_COUNT = int(HeadlessWorld.argument("big", str(BIG_COUNT)))
	_pending = int(HeadlessWorld.argument("pending", str(_pending)))
	_reps = int(HeadlessWorld.argument("reps", str(_reps)))
	var sphere := SphereMesh.new()
	sphere.radial_segments = 128
	sphere.rings = 64
	_arrays = sphere.get_mesh_arrays()
	_image = Image.create(512, 512, true, Image.FORMAT_RGBA8)
	_image.fill(Color(0.4, 0.5, 0.3))
	# What a burst of rooms uploads in one frame: ~30 MB of vertices a mesh, a 2048-texel picture with its mipmaps.
	var big := SphereMesh.new()
	big.radial_segments = 1024
	big.rings = 512
	_big_arrays = big.get_mesh_arrays()
	_big_image = Image.create(2048, 2048, true, Image.FORMAT_RGBA8)
	_big_image.fill(Color(0.3, 0.4, 0.5))
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0, 2)
	root.add_child(camera)
	var quad := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(8, 8)
	quad.mesh = plane
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode unshaded; uniform int n = 100;\n" \
		+ "void fragment() { vec3 c = vec3(UV, 0.0); for (int i = 0; i < n; i++) { c = fract(sin(c * 12.9898 + float(i)) * 43758.5453); } ALBEDO = c; }"
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("n", _load)
	quad.material_override = material
	root.add_child(quad)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)

## GPU work recorded into this frame ahead of the call (--pending=N loops a thread), not yet submitted: a call that
## submits the frame's work and waits for it takes about its time (mesh_upload against mesh_arrays shows it).
var _pending: int = 0
var _rd: RenderingDevice
var _pipeline: RID
var _set: RID

func make_pending() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null or _pending <= 0:
		return
	var source := RDShaderSource.new()
	source.source_compute = "#version 450\nlayout(local_size_x = 64) in;\nlayout(set = 0, binding = 0, std430) buffer Data { float v[]; } data;\n" \
		+ "layout(push_constant) uniform P { int n; int a; int b; int c; } p;\nvoid main() { uint i = gl_GlobalInvocationID.x; float x = data.v[i];\n" \
		+ "for (int k = 0; k < p.n; k++) { x = fract(sin(x * 12.9898 + float(k)) * 43758.5453); }\ndata.v[i] = x; }\n"
	var spirv: RDShaderSPIRV = _rd.shader_compile_spirv_from_source(source)
	var shader: RID = _rd.shader_create_from_spirv(spirv)
	_pipeline = _rd.compute_pipeline_create(shader)
	var bytes := PackedFloat32Array()
	bytes.resize(65536)
	var buffer: RID = _rd.storage_buffer_create(bytes.size() * 4, bytes.to_byte_array())
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	uniform.binding = 0
	uniform.add_id(buffer)
	_set = _rd.uniform_set_create([uniform], shader, 0)

func record_pending() -> void:
	if not _pipeline.is_valid():
		return
	var list: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipeline)
	_rd.compute_list_bind_uniform_set(list, _set, 0)
	var constants := PackedInt32Array([_pending, 0, 0, 0]).to_byte_array()
	_rd.compute_list_set_push_constant(list, constants, constants.size())
	_rd.compute_list_dispatch(list, 1024, 1, 1)
	_rd.compute_list_end()

func _process(_delta: float) -> bool:
	if _kind >= KINDS.size():
		return true
	if _pending > 0 and not _pipeline.is_valid():
		make_pending()
	var kind: String = KINDS[_kind]
	record_pending()
	var started: int = Time.get_ticks_usec()
	run(kind)
	var spent: float = (Time.get_ticks_usec() - started) / 1000.0
	if _rep >= 0:
		_times.get_or_add(kind, []).append(spent)
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	_rep += 1
	if _rep >= _reps:
		report(kind)
		_kind += 1
		_rep = -6
		_gpu.clear()
		if _kind >= KINDS.size():
			print("GPU_SYNC done")
			quit(0)
	return false

## One call of `kind`, on a resource made in an earlier frame where the call reads one back (so that its upload is
## in flight, as a kit's mesh is when the room that wants it is built).
var _last_mesh: ArrayMesh
var _last_texture: ImageTexture
func run(kind: String) -> void:
	match kind:
		"mesh_upload":
			_last_mesh = ArrayMesh.new()
			_last_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)
		"mesh_arrays":
			if _last_mesh != null:
				_last_mesh.surface_get_arrays(0)
			_last_mesh = ArrayMesh.new()
			_last_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)
		"mesh_arrays_kept":
			if _last_mesh != null:
				GpuReadback.arrays(_last_mesh, 0)
			_last_mesh = ArrayMesh.new()
			GpuReadback.add_surface(_last_mesh, Mesh.PRIMITIVE_TRIANGLES, _arrays)
		"texture_upload":
			_last_texture = ImageTexture.create_from_image(_image)
		"texture_image":
			if _last_texture != null:
				_last_texture.get_image()
			_last_texture = ImageTexture.create_from_image(_image)
		"mesh_upload_big":
			_keep.clear()
			for i: int in range(BIG_COUNT):
				var mesh := ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _big_arrays)
				_keep.append(mesh)
		"texture_upload_big":
			_keep.clear()
			for i: int in range(BIG_COUNT):
				_keep.append(ImageTexture.create_from_image(_big_image))

func report(kind: String) -> void:
	var times: Array = _times.get(kind, [])
	times.sort()
	var gpu: Array[float] = _gpu.duplicate()
	gpu.sort()
	print("GPU_SYNC kind=%s reps=%d call_ms_median=%.2f call_ms_max=%.2f gpu_ms=%.1f" % [kind, times.size(),
		times[times.size() / 2] if not times.is_empty() else 0.0, times.back() if not times.is_empty() else 0.0,
		gpu[gpu.size() / 2] if not gpu.is_empty() else 0.0])
