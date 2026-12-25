# tier: capture xvfb --rendering-method gl_compatibility --rendering-driver opengl3
extends "res://tests/test_support.gd"

const BODY: String = "res://src/runtime/world/shaders/land_vertex.gdshaderinc"
const CUTOFF: String = "void vertex() {"
const PROBE_TAIL: String = """
const int SLOTS = 24;
const int CASE_WIDE = 256;
uniform sampler2D cases : filter_nearest, repeat_disable;
uniform ivec2 out_size = ivec2(1);
uniform int pass_kind = 1;
varying flat float byte_value;
void vertex() {
	int slot = VERTEX_ID % SLOTS;
	int id = VERTEX_ID / SLOTS;
	vec2 v = texelFetch(cases, ivec2(id % CASE_WIDE, id / CASE_WIDE), 0).rg;
	vec2 on;
	float h = ring0_drawn(v, on);
	float value = slot < 8 ? on.x : slot < 16 ? on.y : h;
	uint bits = floatBitsToUint(value);
	uint nibble = (bits >> uint(4 * (slot % 8))) & 15u;
	byte_value = pass_kind == 0 ? float((id % 16) * 17) : float(nibble * 17u);
	vec2 pixel = vec2(float(slot + SLOTS * (id % CASE_WIDE)), float(id / CASE_WIDE));
	POSITION = vec4((pixel.x + 0.5) / float(out_size.x) * 2.0 - 1.0, 1.0 - (pixel.y + 0.5) / float(out_size.y) * 2.0, 0.5, 1.0);
	POINT_SIZE = 1.0;
}
void fragment() {
	ALBEDO = vec3(byte_value / 255.0);
	ALPHA = 1.0;
}
"""

const SLOTS: int = 24
const NIBBLES: int = 16
const MIN_GAP: int = 8
const CASE_WIDE: int = 256
const WINDOW_CELLS: int = 8
const PER: int = 8
const FIRST: float = 32.0
const LAST: float = 80.0
const STEPS: Array[float] = [0.5, 1.0, 2.0]
const LEVELS: Array[float] = [0.0, 1.0, 1.0, 2.5]
const SHOWN: int = 5
const HEIGHT_SLACK: float = 1.0e-6
const RAMP_X: float = 0.125
const RAMP_Z: float = 0.25
const RAMP_BASE: float = 2.625

var failed: bool = false
var material: ShaderMaterial = null
var viewport: SubViewport = null
var instance: MeshInstance3D = null
var heights: Image = null
var cuts: Image = null
var levels := PackedInt32Array()
var lost: int = 0

func run() -> void:
	if RenderingServer.get_rendering_device() == null and DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the ring 0 vertex shader draws only with a renderer (%s)" % DisplayServer.get_name())
		return
	var source: String = FileAccess.get_file_as_string(BODY)
	var cut: int = source.find(CUTOFF)
	check(cut > 0, "land_vertex.gdshaderinc has the vertex() the probe cuts at")
	var shader := Shader.new()
	shader.code = "shader_type spatial;\n" + source.substr(0, cut) + PROBE_TAIL
	material = ShaderMaterial.new()
	material.shader = shader
	for key: String in LandTable.FAR_GLOBALS:
		RenderingServer.global_shader_parameter_set(key, LandTable.FAR_GLOBALS[key])
	field()
	material.set_shader_parameter("world_near", near_texture(heights, cuts))
	material.set_shader_parameter("near_rect", Vector4(-0.5, 0.5, WINDOW_CELLS, 1.0))
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	viewport.add_child(camera)
	instance = MeshInstance3D.new()
	instance.material_override = material
	viewport.add_child(instance)
	root.add_child(viewport)
	if await calibrate() and await ramp_check():
		for step: float in STEPS:
			await compare(step, true, true)
			await compare(step, false, true)
			await compare(step, true, false)
	viewport.queue_free()
	end_test(1 if failed else 0)

func field() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1439
	var side: int = WINDOW_CELLS * PER
	heights = Image.create_empty(side, side, false, Image.FORMAT_RF)
	cuts = Image.create_empty(side, side, false, Image.FORMAT_R8)
	for j: int in range(side):
		for i: int in range(side):
			heights.set_pixel(i, j, Color(LEVELS[rng.randi() % LEVELS.size()], 0.0, 0.0))
			var density: float = 0.5 if i < side / 2 else 0.15
			var bits: int = (rng.randi() % 8) << LandCodecs.EAST_Q_SHIFT | (rng.randi() % 8) << LandCodecs.SOUTH_Q_SHIFT
			bits |= LandCodecs.CUT_EAST if rng.randf() < density else 0
			bits |= LandCodecs.CUT_SOUTH if rng.randf() < density else 0
			cuts.set_pixel(i, j, Color8(bits, 0, 0))

func near_texture(from_heights: Image, from_cuts: Image) -> Texture2DArray:
	var bits := Image.create_empty(from_heights.get_width(), from_heights.get_height(), false, Image.FORMAT_RF)
	for j: int in range(bits.get_height()):
		for i: int in range(bits.get_width()):
			bits.set_pixel(i, j, Color(float(from_cuts.get_pixel(i, j).r8) / 255.0, 0.0, 0.0))
	var layers: Array[Image] = [from_heights, bits]
	var texture := Texture2DArray.new()
	texture.create_from_images(layers)
	return texture

func ground_for(step: float, with_cuts: bool) -> GroundHeight:
	var ground := GroundHeight.new()
	ground.land.source = GroundHeight.Source.FINE
	ground.land.image = heights
	ground.land.cuts = cuts if with_cuts else null
	ground.land.per = PER
	ground.land.west = 0
	ground.land.north = 0
	ground.land.wide = WINDOW_CELLS
	ground.land.deep = WINDOW_CELLS
	ground.ring0_step = step
	return ground

func cases_for(step: float) -> PackedVector2Array:
	var made := PackedVector2Array()
	for kz: int in range(ceili((FIRST - 1.0) / step), floori((LAST - 1.0) / step) + 1):
		for kx: int in range(ceili((FIRST - 1.0) / step), floori((LAST - 1.0) / step) + 1):
			made.append(Vector2(1.0 + kx * step, 1.0 + kz * step))
	return made

func draw(points: PackedVector2Array, kind: int) -> Image:
	var rows: int = ceili(float(points.size()) / CASE_WIDE)
	var table := Image.create_empty(CASE_WIDE, rows, false, Image.FORMAT_RGF)
	for n: int in range(points.size()):
		table.set_pixel(n % CASE_WIDE, n / CASE_WIDE, Color(points[n].x, points[n].y, 0.0))
	material.set_shader_parameter("cases", ImageTexture.create_from_image(table))
	material.set_shader_parameter("pass_kind", kind)
	var size := Vector2i(SLOTS * CASE_WIDE, rows)
	material.set_shader_parameter("out_size", size)
	viewport.size = size
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices := PackedVector3Array()
	vertices.resize(rows * CASE_WIDE * SLOTS)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	mesh.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)
	instance.mesh = mesh
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await settle(4)
	var image: Image = viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image

func calibrate() -> bool:
	var ramp := PackedVector2Array()
	ramp.resize(CASE_WIDE)
	var image: Image = await draw(ramp, 0)
	levels = PackedInt32Array()
	var apart: bool = true
	for id: int in range(NIBBLES):
		var pixel: Color = image.get_pixel(SLOTS * id, 0)
		apart = apart and pixel.r8 == pixel.g8 and pixel.g8 == pixel.b8
		if id > 0:
			apart = apart and pixel.r8 - levels[id - 1] >= MIN_GAP
		levels.append(pixel.r8)
	print("ring0_snap_parity_smoke: the 16 nibble levels come back as %s, apart %s" % [levels, apart])
	check(apart, "the viewport carries the 16 nibble levels back grey, in order and well apart")
	return apart

func nibble_of(value: int) -> int:
	var best: int = 0
	for n: int in range(NIBBLES):
		if absi(levels[n] - value) < absi(levels[best] - value):
			best = n
	return best

static func ulps(a: float, b: float) -> int:
	var ia: int = PackedFloat32Array([a]).to_byte_array().decode_s32(0)
	var ib: int = PackedFloat32Array([b]).to_byte_array().decode_s32(0)
	ia = -2147483648 - ia if ia < 0 else ia
	ib = -2147483648 - ib if ib < 0 else ib
	return absi(ia - ib)

func read_back(image: Image, count: int) -> PackedFloat32Array:
	var raw: PackedByteArray = image.get_data()
	var width: int = image.get_width()
	var bytes := PackedByteArray()
	bytes.resize(count * 12)
	lost = 0
	for id: int in range(count):
		var row: int = image.get_height() - 1 - id / CASE_WIDE
		for slot: int in range(0, SLOTS, 2):
			var low: int = raw[(row * width + slot + SLOTS * (id % CASE_WIDE)) * 4]
			var high: int = raw[(row * width + slot + 1 + SLOTS * (id % CASE_WIDE)) * 4]
			var low_n: int = nibble_of(low)
			var high_n: int = nibble_of(high)
			lost += 1 if absi(levels[low_n] - low) > MIN_GAP / 2 or absi(levels[high_n] - high) > MIN_GAP / 2 else 0
			bytes[id * 12 + slot / 2] = low_n | high_n << 4
	return bytes.to_float32_array()

func ramp_check() -> bool:
	var plane := Image.create_empty(WINDOW_CELLS * PER, WINDOW_CELLS * PER, false, Image.FORMAT_RF)
	var flat := Image.create_empty(WINDOW_CELLS * PER, WINDOW_CELLS * PER, false, Image.FORMAT_R8)
	for j: int in range(plane.get_height()):
		for i: int in range(plane.get_width()):
			plane.set_pixel(i, j, Color(0.25 * i + 0.5 * j, 0.0, 0.0))
	material.set_shader_parameter("world_near", near_texture(plane, flat))
	material.set_shader_parameter("near_cuts_on", false)
	material.set_shader_parameter("split_on", true)
	var sound: bool = true
	for step: float in STEPS:
		var points: PackedVector2Array = cases_for(step)
		material.set_shader_parameter("ring0_step", step)
		var drawn: PackedFloat32Array = read_back(await draw(points, 1), points.size())
		var wrong: int = 0
		var shown: Array[String] = []
		for id: int in range(points.size()):
			var p: Vector2 = points[id]
			var want := Vector3(p.x, p.y, RAMP_BASE + RAMP_X * p.x + RAMP_Z * p.y)
			var got := Vector3(drawn[id * 3], drawn[id * 3 + 1], drawn[id * 3 + 2])
			if got != want:
				wrong += 1
				if shown.size() < SHOWN:
					shown.append("%s: want %s, read %s" % [p, want, got])
		print("ring0_snap_parity_smoke: ramp self-check, step %s: %d vertices, %d wrong, %d bytes lost" % [step, points.size(), wrong, lost])
		for line: String in shown:
			print("ring0_snap_parity_smoke:   %s" % line)
		sound = sound and wrong == 0 and lost == 0
	check(sound, "readback broken: a known ramp without cuts did not read back exactly")
	material.set_shader_parameter("world_near", near_texture(heights, cuts))
	return sound

func texel_note(p: Vector2) -> String:
	var i: int = floori(p.x / 2.0 + 3.5)
	var j: int = floori(p.y / 2.0 + 3.5)
	var corners: Array[float] = []
	var bits: Array[int] = []
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		corners.append(heights.get_pixel(i + d.x, j + d.y).r)
		bits.append(cuts.get_pixel(i + d.x, j + d.y).r8)
	return "texel (%d, %d) corner heights %s cut bits %s" % [i, j, corners, bits]

func compare(step: float, with_cuts: bool, split: bool) -> void:
	var points: PackedVector2Array = cases_for(step)
	material.set_shader_parameter("ring0_step", step)
	material.set_shader_parameter("near_cuts_on", with_cuts)
	material.set_shader_parameter("split_on", split)
	var drawn: PackedFloat32Array = read_back(await draw(points, 1), points.size())
	var ground: GroundHeight = ground_for(step, with_cuts)
	var moved: int = 0
	var wrong: int = 0
	var worst := Vector3i.ZERO
	var worst_height: float = 0.0
	var shown: Array[String] = []
	for id: int in range(points.size()):
		var p: Vector2 = points[id]
		var cpu: Vector3 = ground.ring0_vertex(p.x, p.y, split)
		var gpu := Vector3(drawn[id * 3], drawn[id * 3 + 2], drawn[id * 3 + 1])
		moved += 1 if cpu.x != p.x or cpu.z != p.y else 0
		var off := Vector3i(ulps(cpu.x, gpu.x), ulps(cpu.y, gpu.y), ulps(cpu.z, gpu.z))
		worst = Vector3i(maxi(worst.x, off.x), maxi(worst.y, off.y), maxi(worst.z, off.z))
		worst_height = maxf(worst_height, absf(cpu.y - gpu.y))
		if off.x != 0 or off.z != 0 or absf(cpu.y - gpu.y) > HEIGHT_SLACK:
			wrong += 1
			if shown.size() < SHOWN:
				shown.append("%s: cpu %s, shader %s, %s" % [p, cpu, gpu, texel_note(p)])
	var named: String = "step %s, cuts %s, split %s" % [step, with_cuts, split]
	print("ring0_snap_parity_smoke: %s: %d vertices, %d snapped, %d differ, worst ulps (x, height, z) %s, worst height difference %s, %d bytes lost" % [named, points.size(), moved, wrong, worst, worst_height, lost])
	for line: String in shown:
		print("ring0_snap_parity_smoke:   %s" % line)
	check_eq(lost, 0, "every byte of the drawn values came back (%s)" % named)
	if split:
		check_eq(wrong, 0, "the CPU ring0_vertex() equals the shader's vertices: position bit for bit, height within float32 rounding (%s): %s" % [named, shown])
