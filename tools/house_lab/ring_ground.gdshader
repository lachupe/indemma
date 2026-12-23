shader_type spatial;

uniform sampler2DArray gs_albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 at;

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)),
			dot(i + vec2(1.0), vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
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
	float worn = smoothstep(0.35, 0.7, grain(at.xz / 7.0 + 31.0));
	vec4 grass = mix(picture(gs_albedo_map, 1.0, patch_), picture(gs_albedo_map, 3.0, patch_), worn);
	vec4 earth = mix(picture(gs_albedo_map, 6.0, patch_), picture(gs_albedo_map, 7.0, patch_), 0.35 * worn);
	float soil = smoothstep(0.35, 0.65, COLOR.r + 0.35 * (earth.a - grass.a) + 0.25 * (grain(at.xz / 1.3) - 0.5));
	vec3 bump = mix(picture(gs_normal_map, 1.0, patch_), picture(gs_normal_map, 6.0, patch_), soil).rgb;
	ALBEDO = mix(grass.rgb * vec3(0.82, 0.84, 0.72), earth.rgb * vec3(0.72, 0.69, 0.64), soil) * (0.82 + 0.3 * grain(at.xz / 11.0));
	ROUGHNESS = 0.96;
	vec2 lean = bump.xy * 2.0 - 1.0;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up + vec3(lean.x, 0.0, -lean.y) * 0.7), 0.0)).xyz);
}
