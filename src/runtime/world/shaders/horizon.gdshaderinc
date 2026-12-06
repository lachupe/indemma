#include "res://src/runtime/world/shaders/world_surface.gdshaderinc"
uniform bool grid_enabled = false;
uniform bool grid_soft = false;
uniform float darkness = 0.0;
uniform vec2 focus = vec2(0.0);
uniform float reach = 400.0;
uniform vec3 sky_tint = vec3(1.0);
varying vec2 point;
varying vec2 world_point;
varying vec4 widths;
varying vec4 tint;
void vertex() {
	point = VERTEX.xz;
	widths = INSTANCE_CUSTOM;
	tint = COLOR;
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += world_lift(world_point);
}
#ifdef WEDGE_CLIP
#include "res://src/runtime/world/shaders/wedge_clip.gdshaderinc"
#endif
void fragment() {
#ifdef WEDGE_CLIP
	if (outside_wedge(WEDGE_POINT)) {
		discard;
	}
#endif
	float road = 0.0;
	for (int side = 0; side < 4; side++) {
		float width = side == 0 ? widths.x : (side == 1 ? widths.y : (side == 2 ? widths.z : widths.w));
		if (width <= 0.0) continue;
		float along = side == 0 ? -point.x : side == 1 ? -point.y : side == 2 ? point.x : point.y;
		float across = mod(float(side), 2.0) == 0.0 ? point.y : point.x;
		float distance = max(abs(across) - width * 0.5, -along - width * 0.5);
		float aa = max(fwidth(distance), 0.08);
		road = max(road, 1.0 - smoothstep(-aa, aa, distance));
	}
	vec3 color = mix(tint.rgb, vec3(0.37, 0.34, 0.28), road * 0.9);
	if (world_on > 0.5) {
		color *= mix(1.0, world_shade(world_point), world_ramp(world_point));
	}
	if (grid_enabled) {
		float edge = min(8.0 - abs(point.x), 8.0 - abs(point.y));
		float pixel = max(fwidth(edge), 0.02);
		float line = (1.0 - smoothstep(pixel * 0.75, pixel * 1.75, edge)) * (1.0 - smoothstep(1.2, 2.8, pixel));
		color = mix(color, vec3(0.86, 0.87, 0.78), line * (grid_soft ? 0.26 : 0.55));
	}
	float away = smoothstep(reach * 0.35, reach, distance(world_point, focus));
	color = mix(color * sky_tint, lit_as_rooms(color, vec3(0.0, 1.0, 0.0)), lit_share);
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	ALBEDO = to_output(color);
}
