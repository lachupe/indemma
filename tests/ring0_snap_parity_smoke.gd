# tier: capture xvfb --rendering-method gl_compatibility --rendering-driver opengl3
extends "res://tests/test_support.gd"

const BODY: String = "res://src/shared/world/shaders/land_vertex.gdshaderinc"
const CUTOFF: String = "void vertex() {"
const PROBE_TAIL: String = """
const int SLOTS = 13;
const int CASE_WIDE = 256;
uniform sampler2D cases : filter_nearest, repeat_disable;
uniform ivec2 out_size = ivec2(1);
uniform int pass_kind = 1;
uniform int encode = 0;
varying flat float byte_value;
float to_linear(float c) {
	return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}
void vertex() {
	int slot = VERTEX_ID % SLOTS;
	int id = VERTEX_ID / SLOTS;
	vec2 v = texelFetch(cases, ivec2(id % CASE_WIDE, id / CASE_WIDE), 0).rg;
	vec2 read = v;
	vec2 own_cell = vec2(-1e9);
	ivec3 own_bits = ivec3(0);
	vec2 on = v;
	float h = 0.0;
	if (split_on) {
		on = ring0_snap(v, read, own_cell, own_bits);
		h = ring0_height_known(read, own_cell, own_bits);
	} else {
		h = ring_height(v, spacing);
	}
	float value = slot < 4 ? on.x : slot < 8 ? on.y : h;
	uint bits = floatBitsToUint(value);
	byte_value = pass_kind == 0 ? float(id) : float((bits >> uint(8 * (slot % 4))) & 255u);
	vec2 pixel = vec2(float(slot + SLOTS * (id % CASE_WIDE)), float(id / CASE_WIDE));
	POSITION = vec4((pixel.x + 0.5) / float(out_size.x) * 2.0 - 1.0, 1.0 - (pixel.y + 0.5) / float(out_size.y) * 2.0, 0.5, 1.0);
	POINT_SIZE = 1.0;
}
void fragment() {
	float c = byte_value / 255.0;
	ALBEDO = vec3(encode == 0 ? c : to_linear(c));
	ALPHA = 1.0;
}
"""

const SLOTS: int = 13
const CASE_WIDE: int = 256
const WINDOW_CELLS: int = 8
const PER: int = 8
const FIRST: float = 32.0
const LAST: float = 80.0
const STEPS: Array[float] = [0.5, 1.0, 2.0]
const LEVELS: Array[float] = [0.0, 1.0, 1.0, 2.5]
const SHOWN: int = 4

var failed: bool = false
var material: ShaderMaterial = null
var viewport: SubViewport = null
var instance: MeshInstance3D = null
var heights: Image = null
var cuts: Image = null
var received: Dictionary = {}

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
	material.set_shader_parameter("world_near", near_texture())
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
	if await calibrate():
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

func near_texture() -> Texture2DArray:
	var bits := Image.create_empty(heights.get_width(), heights.get_height(), false, Image.FORMAT_RF)
	for j: int in range(bits.get_height()):
		for i: int in range(bits.get_width()):
			bits.set_pixel(i, j, Color(float(cuts.get_pixel(i, j).r8) / 255.0, 0.0, 0.0))
	var layers: Array[Image] = [heights, bits]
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
	for kz: int in range(ceili((-LAST - 1.0) / step), floori((-FIRST - 1.0) / step) + 1):
		for kx: int in range(ceili((FIRST - 1.0) / step), floori((LAST - 1.0) / step) + 1):
			made.append(Vector2(1.0 + kx * step, 1.0 + kz * step))
	return made

func draw(points: PackedVector2Array, kind: int, encode: int) -> Image:
	var rows: int = ceili(float(points.size()) / CASE_WIDE)
	var table := Image.create_empty(CASE_WIDE, rows, false, Image.FORMAT_RGF)
	for n: int in range(points.size()):
		table.set_pixel(n % CASE_WIDE, n / CASE_WIDE, Color(points[n].x, points[n].y, 0.0))
	material.set_shader_parameter("cases", ImageTexture.create_from_image(table))
	material.set_shader_parameter("pass_kind", kind)
	material.set_shader_parameter("encode", encode)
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
	for encode: int in range(2):
		var image: Image = await draw(ramp, 0, encode)
		var seen: Dictionary = {}
		var grey: bool = true
		for id: int in range(CASE_WIDE):
			var pixel: Color = image.get_pixel(SLOTS * id, 0)
			grey = grey and pixel.r8 == pixel.g8 and pixel.g8 == pixel.b8
			seen[pixel.r8] = id
		print("ring0_snap_parity_smoke: byte ramp with encoding %d comes back as %d distinct values, grey %s" % [encode, seen.size(), grey])
		if seen.size() != CASE_WIDE:
			var back := PackedInt32Array()
			for id: int in range(CASE_WIDE):
				back.append(image.get_pixel(SLOTS * id, 0).r8)
			print("ring0_snap_parity_smoke: ramp back, encoding %d: %s" % [encode, back])
		if seen.size() == CASE_WIDE and grey:
			received = seen
			return true
	check(false, "the viewport carries every byte of the drawn value back distinct (no encoding found)")
	return false

static func ulps(a: float, b: float) -> int:
	var ia: int = PackedFloat32Array([a]).to_byte_array().decode_s32(0)
	var ib: int = PackedFloat32Array([b]).to_byte_array().decode_s32(0)
	ia = -2147483648 - ia if ia < 0 else ia
	ib = -2147483648 - ib if ib < 0 else ib
	return absi(ia - ib)

func compare(step: float, with_cuts: bool, split: bool) -> void:
	var points: PackedVector2Array = cases_for(step)
	material.set_shader_parameter("ring0_step", step)
	material.set_shader_parameter("near_cuts_on", with_cuts)
	material.set_shader_parameter("split_on", split)
	var image: Image = await draw(points, 1, 0)
	var raw: PackedByteArray = image.get_data()
	var width: int = image.get_width()
	var bytes := PackedByteArray()
	bytes.resize(points.size() * 12)
	var lost: int = 0
	for id: int in range(points.size()):
		for slot: int in range(12):
			var value: int = raw[((id / CASE_WIDE) * width + slot + SLOTS * (id % CASE_WIDE)) * 4]
			if received.has(value):
				bytes[id * 12 + slot] = received[value]
			else:
				lost += 1
	var drawn: PackedFloat32Array = bytes.to_float32_array()
	var ground: GroundHeight = ground_for(step, with_cuts)
	var moved: int = 0
	var wrong: int = 0
	var worst := Vector3i.ZERO
	var shown: Array[String] = []
	for id: int in range(points.size()):
		var p: Vector2 = points[id]
		var cpu: Vector3 = ground.ring0_vertex(p.x, p.y, split)
		var gpu := Vector3(drawn[id * 3], drawn[id * 3 + 2], drawn[id * 3 + 1])
		moved += 1 if cpu.x != p.x or cpu.z != p.y else 0
		var off := Vector3i(ulps(cpu.x, gpu.x), ulps(cpu.y, gpu.y), ulps(cpu.z, gpu.z))
		worst = Vector3i(maxi(worst.x, off.x), maxi(worst.y, off.y), maxi(worst.z, off.z))
		if off != Vector3i.ZERO:
			wrong += 1
			if shown.size() < SHOWN:
				shown.append("%s: cpu %s, shader %s" % [p, cpu, gpu])
	var named: String = "step %s, cuts %s, split %s" % [step, with_cuts, split]
	print("ring0_snap_parity_smoke: %s: %d vertices, %d snapped, %d differ, worst ulps (x, height, z) %s, %d bytes lost" % [named, points.size(), moved, wrong, worst, lost])
	for line: String in shown:
		print("ring0_snap_parity_smoke:   %s" % line)
	check_eq(lost, 0, "every byte of the drawn values came back (%s)" % named)
	if split:
		check_eq(wrong, 0, "the CPU ring0_vertex() equals the shader's vertices bit for bit (%s): %s" % [named, shown])
