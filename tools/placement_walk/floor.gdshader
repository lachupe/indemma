shader_type spatial;
render_mode cull_disabled;

uniform vec3 feet;
uniform float cut_above = 2.6;
uniform float cut_radius = 16.0;
uniform float glow = 0.18;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to_camera = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	vec3 from_feet = place - feet;
	float along = dot(from_feet, to_camera);
	if (along > 0.0 && from_feet.y > cut_above && length(from_feet - to_camera * along) < cut_radius) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * glow;
}
