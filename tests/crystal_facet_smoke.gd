# tier: capture
extends "res://tests/test_support.gd"

const SIDE: int = 256
const SPAN: float = 2.5
const HEIGHT: float = 0.137
const LEAST_FACING: float = 0.45
const SAME_BYTES: int = 2
const MOST_OF_A_LINE: float = 0.5
const CODE: String = """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/runtime/world/shaders/crystal_facets.gdshaderinc"
void fragment() {
	vec2 at = FRAGCOORD.xy / %f * %f;
	vec3 facet = crystal_facet(vec3(at.x, at.y, %f), vec3(0.0, 0.0, 1.0));
	ALBEDO = to_output(facet * 0.5 + 0.5);
}
"""

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the crystal facets are drawn only with a rendering device (%s)" % DisplayServer.get_name())
		return
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CODE % [float(SIDE), SPAN, HEIGHT]
	var viewport: SubViewport = LandBind.pass_viewport(material)
	LandBind.pass_aim(viewport, LandBind.pass_quad(SIDE, LandBind.pass_segments(SIDE, 1.0)), Vector2.ZERO, Vector2i(SIDE, SIDE))
	root.add_child(viewport)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await settle(4)
	var got: Image = viewport.get_texture().get_image()
	got.convert(Image.FORMAT_RGBA8)
	var facing: float = 1.0
	var across: PackedInt32Array = PackedInt32Array()
	var down: PackedInt32Array = PackedInt32Array()
	across.resize(SIDE)
	down.resize(SIDE)
	var borders: int = 0
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			var pixel: Color = got.get_pixel(x, y)
			facing = minf(facing, pixel.b * 2.0 - 1.0)
			if x > 0 and differs(pixel, got.get_pixel(x - 1, y)):
				across[x] += 1
				borders += 1
			if y > 0 and differs(pixel, got.get_pixel(x, y - 1)):
				down[y] += 1
				borders += 1
	var straight: int = maxi(Array(across).max() as int, Array(down).max() as int)
	print("crystal_facet_smoke: least facing %.2f, border pixels %d, longest straight border %d of %d" % [facing, borders, straight, SIDE])
	check(borders > SIDE, "the facets differ from one another")
	check(facing >= LEAST_FACING, "every facet faces the side of its surface, so none is lit from inside the rock (least %.2f)" % facing)
	check(straight <= SIDE * MOST_OF_A_LINE, "no straight border runs across the facets, so no square cells show (%d of %d pixels in one line)" % [straight, SIDE])
	viewport.queue_free()
	end_test(0)

func differs(one: Color, other: Color) -> bool:
	return absi(one.r8 - other.r8) > SAME_BYTES or absi(one.g8 - other.g8) > SAME_BYTES or absi(one.b8 - other.b8) > SAME_BYTES
