shader_type spatial;
render_mode cull_disabled, specular_disabled;

#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/distance_dial.gdshaderinc"

uniform vec2 reach = vec2(40.0, 72.0);
uniform float fade = 6.0;
uniform vec3 backlight : source_color = vec3(0.26, 0.28, 0.16);

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 h = fract(at.xzx * 0.1031);
	h += dot(h, h.yzx + 33.33);
	float share = fract((h.x + h.y) * h.z);
	float out_at = mix(reach.x, reach.y, share);
	float keep = 1.0 - smoothstep(out_at - fade * 0.5, out_at + fade * 0.5, distance(at.xz, focus_point.xz));
	VERTEX = dial_vertex(VERTEX, at, INSTANCE_CUSTOM) * keep;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.6));
}

void fragment() {
	if (UV.x > 0.5 && !FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = to_output(COLOR.rgb);
	ROUGHNESS = 1.0;
	BACKLIGHT = backlight;
}
