# tier: capture
extends "res://tests/test_support.gd"

const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")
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
	var expected := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGBA8, bytes)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CODE
	material.set_shader_parameter("expected", ImageTexture.create_from_image(expected))
	var viewport: SubViewport = LandBakeScript.pass_viewport(material)
	var camera: Camera3D = viewport.get_child(0)
	var quad: MeshInstance3D = viewport.get_child(1)
	quad.mesh = ShapeLibrary.make_plane(Vector2(SIDE, SIDE))
	camera.size = SIDE
	camera.position = Vector3(0.0, 2000.0, 0.0)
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
	print("land_bake_alpha_smoke: %s, worst byte off %s" % [RenderingServer.get_current_rendering_method(), worst])
	if LandBakeScript.available():
		check(worst == Vector4i.ZERO, "a bake pass over a cleared transparent target keeps rgb and alpha exact, also where alpha is 0 (worst byte off %s)" % worst)
	else:
		check(worst != Vector4i.ZERO, "LandBake is kept off on %s only where its passes do not land exact" % RenderingServer.get_current_rendering_method())
	viewport.queue_free()
	end_test(1 if failed else 0)
