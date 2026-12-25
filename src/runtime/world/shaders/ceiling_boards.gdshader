shader_type spatial;

uniform sampler2DArray grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normals : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer;
uniform vec3 tint : source_color = vec3(1.0);
uniform float metres = 0.0;
uniform float rough = 0.9;
uniform float bump = 1.0;
uniform float coat = 0.0;
varying vec2 wood_uv;
varying vec3 stone_at;
varying vec3 stone_face;

void vertex() {
	vec2 axes = UV.x > 0.5 ? VERTEX.xz : vec2(VERTEX.z, VERTEX.x + VERTEX.y);
	wood_uv = axes * vec2(0.36, 1.15) + vec2(COLOR.r * 11.0, 0.0);
	stone_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stone_face = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (metres > 0.0) {
		vec3 p = stone_at / metres;
		vec3 w = pow(abs(stone_face), vec3(4.0));
		w /= w.x + w.y + w.z;
		vec4 down = texture(grain, vec3(p.x, p.z, layer));
		vec4 side_x = texture(grain, vec3(p.z, p.y, layer));
		vec4 side_z = texture(grain, vec3(p.x, p.y, layer));
		vec4 a = down * w.y + side_x * w.x + side_z * w.z;
		vec4 m = texture(normals, vec3(p.x, p.z, layer));
		vec2 slope = (m.rg * 2.0 - 1.0) * bump * 0.7 * w.y;
		vec3 bent = vec3(slope.x, 0.0, slope.y);
		float grey = mix(dot(a.rgb, vec3(0.299, 0.587, 0.114)), 0.78, 0.5);
		ALBEDO = mix(a.rgb, vec3(grey), coat) * COLOR.rgb * tint;
		AO = mix(1.0, m.b, w.y) * mix(1.0, smoothstep(0.0, 0.65, a.a), clamp(0.5 * bump, 0.0, 1.0));
		ROUGHNESS = clamp(mix(m.a, rough, 0.18), 0.0, 1.0);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bent, 0.0)).xyz);
	} else {
		vec3 wood = texture(grain, vec3(wood_uv, layer)).rgb;
		float value = dot(wood, vec3(0.30, 0.56, 0.14));
		ALBEDO = COLOR.rgb * tint * (0.50 + 2.4 * value);
		ROUGHNESS = 0.88;
	}
}
