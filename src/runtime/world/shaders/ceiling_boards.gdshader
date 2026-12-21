shader_type spatial;

uniform sampler2DArray grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer;
uniform vec3 tint : source_color = vec3(1.0);
varying vec2 wood_uv;

void vertex() {
	vec2 axes = UV.x > 0.5 ? VERTEX.xz : vec2(VERTEX.z, VERTEX.x + VERTEX.y);
	wood_uv = axes * vec2(0.36, 1.15) + vec2(COLOR.r * 11.0, 0.0);
}

void fragment() {
	vec3 wood = texture(grain, vec3(wood_uv, layer)).rgb;
	float value = dot(wood, vec3(0.30, 0.56, 0.14));
	ALBEDO = COLOR.rgb * tint * (0.50 + 2.4 * value);
	ROUGHNESS = 0.88;
}
