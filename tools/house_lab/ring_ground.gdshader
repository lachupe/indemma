shader_type spatial;

uniform sampler2DArray gs_albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;

float lot(ivec2 i) {
	uint n = uint(i.x + 4096) * 73856093u ^ uint(i.y + 4096) * 19349663u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float grain(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(lot(i), lot(i + ivec2(1, 0)), f.x), mix(lot(i + ivec2(0, 1)), lot(i + ivec2(1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec4 picture(sampler2DArray map, float layer, float turn) {
	vec2 p = at.xz / 3.2;
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at.xz / 4.7;
	return mix(texture(map, vec3(p, layer)), texture(map, vec3(q, layer)), turn);
}

void fragment() {
	float patch_ = smoothstep(0.35, 0.65, grain(at.xz / 2.7));
	float worn = 0.15 + 0.4 * mix(grain(at.xz / 9.0 + 31.0), grain(at.xz / 2.1), 0.4);
	vec4 grass = mix(picture(gs_albedo_map, 1.0, patch_), picture(gs_albedo_map, 3.0, patch_), worn);
	vec4 earth = mix(picture(gs_albedo_map, 6.0, patch_), picture(gs_albedo_map, 7.0, patch_), 0.35 * worn);
	float loose = 0.5 * grain(at.xz / 3.1) + 0.3 * grain(at.xz / 0.9) + 0.2 * grain(at.xz / 0.3) - 0.5;
	float soil = smoothstep(0.3, 0.62, COLOR.r + 0.35 * (earth.a - grass.a) + 0.9 * loose);
	vec3 bump = mix(picture(gs_normal_map, 1.0, patch_), picture(gs_normal_map, 6.0, patch_), soil).rgb;
	vec4 fallen = mix(picture(gs_albedo_map, 4.0, patch_), picture(gs_albedo_map, 5.0, patch_), 0.55);
	vec4 mire = picture(gs_albedo_map, 8.0, patch_);
	float litter = smoothstep(0.3, 0.62, COLOR.g + 0.35 * (fallen.a - earth.a) + 0.9 * loose) * step(0.01, COLOR.g);
	float mud = smoothstep(0.3, 0.62, COLOR.b + 0.35 * (mire.a - earth.a) + 0.9 * loose) * step(0.01, COLOR.b);
	bump = mix(mix(bump, picture(gs_normal_map, 5.0, patch_).rgb, litter), picture(gs_normal_map, 8.0, patch_).rgb, mud);
	vec3 bare = mix(grass.rgb * vec3(0.82, 0.84, 0.72), earth.rgb * vec3(0.72, 0.69, 0.64), soil);
	bare = mix(mix(bare, fallen.rgb, litter), mire.rgb, mud);
	ALBEDO = bare * COLOR.a * (0.8 + 0.2 * grain(at.xz / 11.0) + 0.2 * grain(at.xz / 1.9));
	ROUGHNESS = mix(0.96, 0.62, mud * smoothstep(0.45, 0.8, grain(at.xz / 1.3)));
	vec2 lean = bump.xy * 2.0 - 1.0;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up + vec3(lean.x, 0.0, -lean.y) * 0.7), 0.0)).xyz);
}
