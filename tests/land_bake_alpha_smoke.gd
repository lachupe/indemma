# tier: capture
extends "res://tests/test_support.gd"

const SIDE: int = 64
const CODE: String = """shader_type spatial;
#include "res://src/runtime/world/shaders/land_bake_blend.gdshaderinc"
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"
uniform sampler2D expected : filter_nearest;
void fragment() {
	vec4 e = texelFetch(expected, ivec2(FRAGCOORD.xy), 0);
	ALBEDO = to_output(e.rgb);
	ALPHA = e.a;
}
"""

var failed: bool = false

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the land's bake passes draw only with a rendering device (%s)" % DisplayServer.get_name())
		return
	var noise := RandomNumberGenerator.new()
	noise.seed = 1210
	var bytes := PackedByteArray()
	bytes.resize(SIDE * SIDE * 4)
	for n: int in range(bytes.size()):
		bytes[n] = noise.randi() & 255
	for n: int in range(8):
		bytes[n * 4 + 3] = 0 if n % 2 == 0 else 255
	var worst: Vector4i = await worst_off(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, bytes))
	print("land_bake_alpha_smoke: %s, worst byte off %s" % [RenderingServer.get_current_rendering_method(), worst])
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		check(worst == Vector4i.ZERO, "a bake pass over a cleared transparent target keeps rgb and alpha exact, also where alpha is 0 (worst byte off %s)" % worst)
	var near := PackedByteArray()
	near.resize(SIDE * SIDE * 4)
	for n: int in range(SIDE * SIDE):
		for c: int in range(3):
			near[n * 4 + c] = 128 + (n * (c + 1) + c * 37) % 128
		near[n * 4 + 3] = 255
	var near_worst: Vector4i = await worst_off(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, near))
	print("land_bake_alpha_smoke: %s, the near codec's bytes worst off %s" % [RenderingServer.get_current_rendering_method(), near_worst])
	check(near_worst == Vector4i.ZERO, "every byte the near codec writes (128 to 255, alpha 1) lands exact (worst byte off %s)" % near_worst)
	end_test(1 if failed else 0)

func worst_off(expected: Image) -> Vector4i:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CODE
	material.set_shader_parameter("expected", ImageTexture.create_from_image(expected))
	var viewport: SubViewport = LandBind.pass_viewport(material)
	LandBind.pass_aim(viewport, LandBind.pass_quad(SIDE, LandBind.pass_segments(SIDE, 1.0)), Vector2.ZERO, Vector2i(SIDE, SIDE))
	root.add_child(viewport)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await settle(4)
	var got: Image = viewport.get_texture().get_image()
	got.convert(Image.FORMAT_RGBA8)
	var worst := Vector4i.ZERO
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			var g: Color = got.get_pixel(x, y)
			var e: Color = expected.get_pixel(x, y)
			worst = Vector4i(maxi(worst.x, absi(g.r8 - e.r8)), maxi(worst.y, absi(g.g8 - e.g8)), maxi(worst.z, absi(g.b8 - e.b8)),
				maxi(worst.w, absi(g.a8 - e.a8)))
	check(got.get_size() == Vector2i(SIDE, SIDE), "the pass reads back %s pixels" % got.get_size())
	viewport.queue_free()
	return worst
