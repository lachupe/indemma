shader_type spatial;

#include "res://src/runtime/houses/shaders/house_surface.gdshaderinc"

instance uniform float house_shade = 0.0;
instance uniform float house_age = 0.0;

uniform vec3 outer_normal = vec3(0.0);
uniform vec3 outer_colour : source_color = vec3(1.0);

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 hs_unpack(vec4 s) {
	vec2 xy = (s.rg * 2.0 - 1.0) * bump * 1.4;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

vec2 hs_pom(vec2 uv, vec2 dir, float depth) {
	vec2 cur = uv;
	for (int i = 0; i < 4; i++) {
		float h = 1.0 - texture(albedo_height, vec3(cur, layer)).a;
		cur -= dir * h * depth * 0.25;
	}
	return cur;
}

float hs_micro(vec3 p) {
	vec2 q = p.xz * 7.3 + p.y * vec2(5.1, 8.7);
	return hs_noise(q) * 0.65 + hs_noise(q * 2.3 + 11.0) * 0.35;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 w = hs_weights(n);
	vec3 p = world_position / metres;
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - world_position);
	float ndv = abs(dot(view_w, n));
	float pdepth = clamp(0.036 * bump, 0.0, 0.055) * smoothstep(0.15, 0.55, ndv) / max(ndv, 0.35);
	vec2 ux = hs_pom(vec2(p.z * sign(n.x), -p.y), vec2(view_w.z * sign(n.x), -view_w.y), pdepth);
	vec2 uy = hs_pom(vec2(p.x, -p.z * sign(n.y)), vec2(view_w.x, -view_w.z * sign(n.y)), pdepth);
	vec2 uz = hs_pom(vec2(-p.x * sign(n.z), -p.y), vec2(-view_w.x * sign(n.z), -view_w.y), pdepth);
	vec4 ax = texture(albedo_height, vec3(ux, layer));
	vec4 ay = texture(albedo_height, vec3(uy, layer));
	vec4 az = texture(albedo_height, vec3(uz, layer));
	vec4 nx = texture(normal_rough, vec3(ux, layer));
	vec4 ny = texture(normal_rough, vec3(uy, layer));
	vec4 nz = texture(normal_rough, vec3(uz, layer));
	vec4 a = ax * w.x + ay * w.y + az * w.z;
	vec4 m = nx * w.x + ny * w.y + nz * w.z;
	vec3 tx = hs_unpack(nx);
	vec3 ty = hs_unpack(ny);
	vec3 tz = hs_unpack(nz);
	tx = vec3(tx.x * sign(n.x), tx.y, tx.z);
	tz = vec3(-tz.x * sign(n.z), tz.y, tz.z);
	ty = vec3(ty.x, ty.y * sign(n.y), ty.z);
	vec3 bx = vec3(abs(tx.z) * n.x, tx.y + n.y, tx.x + n.z);
	vec3 by = vec3(ty.x + n.x, abs(ty.z) * n.y, ty.y + n.z);
	vec3 bz = vec3(tz.x + n.x, tz.y + n.y, abs(tz.z) * n.z);
	vec3 bent = normalize(bx * w.x + by * w.y + bz * w.z);
	float macro = hs_macro(world_position);
	float micro = hs_micro(world_position);
	float patch_tone = 0.94 + 0.12 * hs_noise(vec2(floor(world_position.x / 6.0) + floor(world_position.z / 6.0), floor(world_position.y / 3.0)));
	float age = clamp(house_age, 0.0, 1.0);
	float grain = mix(dot(a.rgb, vec3(0.299, 0.587, 0.114)), 0.78, 0.5);
	float outer = smoothstep(0.0, 0.7, dot(n, outer_normal));
	vec3 base = mix(a.rgb, vec3(grain), mix(painted_coat, 0.72, outer));
	vec3 colour = base * mix(tint, outer_colour, outer) * patch_tone * (0.84 + 0.28 * macro) * (0.93 + 0.14 * micro) * (1.0 + house_shade * 1.6);
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey) * vec3(0.97, 0.95, 0.9), age * 0.35) * (1.0 - age * 0.18);
	float cavity = mix(1.0, smoothstep(0.0, 0.65, a.a), clamp(0.72 * bump, 0.0, 1.0));
	ALBEDO = colour * COLOR.rgb;
	AO = m.b * cavity;
	AO_LIGHT_AFFECT = 0.78;
	ROUGHNESS = clamp(mix(m.a, rough, 0.18) + age * 0.08 + (1.0 - macro) * 0.06 + (0.5 - micro) * 0.08, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
}
