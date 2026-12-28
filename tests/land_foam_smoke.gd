# tier: capture
extends "res://tests/test_support.gd"

const SIDE: int = 8
const TOLERANCE: int = 2
const CODE: String = """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, blend_premul_alpha;
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://bake/land_painter/land_foam.gdshaderinc"
#include "res://src/runtime/world/shaders/land_grain.gdshaderinc"
void fragment() {
	vec2 at = (FRAGCOORD.xy - 0.5) / 7.0;
	vec2 parts = foam_split(at.x, at.y);
	float footprint = at.x * 3.5;
	float broad = at.y < 0.5 ? 0.1 : 0.85;
	float water = (at.y > 0.1 && at.y < 0.2) ? 1.0 : 0.0;
	float road = (at.y > 0.2 && at.y < 0.3) ? 1.0 : 0.0;
	float atlas = (at.y > 0.3 && at.y < 0.5) ? 1.0 : 0.0;
	float grain = land_grain(footprint, broad, water, road, atlas);
	ALBEDO = to_output(vec3(parts, 0.5 * grain));
	ALPHA = 1.0;
}
"""

var failed: bool = false

func run() -> void:
	if RenderingServer.get_rendering_device() == null or DisplayServer.get_name() == "headless":
		skip("SKIPPED, not checked: the foam split is drawn only with a rendering device (%s)" % DisplayServer.get_name())
		return
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = CODE
	var viewport: SubViewport = LandBind.pass_viewport(material)
	LandBind.pass_aim(viewport, LandBind.pass_quad(SIDE, LandBind.pass_segments(SIDE, 1.0)), Vector2.ZERO, Vector2i(SIDE, SIDE))
	root.add_child(viewport)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await settle(4)
	var got: Image = viewport.get_texture().get_image()
	got.convert(Image.FORMAT_RGBA8)
	var worst: int = 0
	var lake_foam_kept: bool = true
	var sea_foam_kept: bool = true
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			var foam: float = x / 7.0
			var ocean: float = y / 7.0
			var pixel: Color = got.get_pixel(x, y)
			worst = maxi(worst, absi(pixel.r8 - roundi(foam * ocean * 255.0)))
			worst = maxi(worst, absi(pixel.g8 - roundi((foam - foam * ocean) * 255.0)))
			if y == 0 and x > 0 and pixel.g8 < roundi(foam * 255.0) - TOLERANCE:
				lake_foam_kept = false
			if y == SIDE - 1 and x > 0 and pixel.r8 < roundi(foam * 255.0) - TOLERANCE:
				sea_foam_kept = false
	print("land_foam_smoke: %s, worst byte off %d" % [RenderingServer.get_current_rendering_method(), worst])
	check(worst <= TOLERANCE, "foam goes to the told alpha by the share of ocean and the rest stays in the tone (worst byte off %d)" % worst)
	check(lake_foam_kept, "foam on a lake (ocean 0) stays whole in the clean tone and none goes to the told alpha")
	check(sea_foam_kept, "foam on the sea (ocean 1) goes whole to the told alpha and none stays in the tone")
	check_grain(got)
	viewport.queue_free()
	end_test(1 if failed else 0)

func check_grain(got: Image) -> void:
	for y: int in range(SIDE):
		for x: int in range(SIDE):
			var tone := got.get_pixel(x, y).b8
			if x == 0 or x >= 6 or y in [1, 2, 3]:
				check(absi(tone - 128) <= TOLERANCE, "near ground, horizon, water, roads and atlas keep their tone at %d,%d" % [x, y])
			elif x == 2:
				check(tone < 124 if y == 0 else tone > 132, "distant land shows both light and dark grain at row %d" % y)
			if y == 0:
				check(absi(tone + got.get_pixel(x, SIDE - 1).b8 - 255) <= 2 * TOLERANCE, "opposite grain values preserve average land tone at %d" % x)
