shader_type spatial;

#include "res://tools/house_lab/shaders/house_surface.gdshaderinc"

instance uniform float house_shade = 0.0;
instance uniform float house_age = 0.0;

varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 hs_unpack(vec4 s) {
	vec2 xy = (s.rg * 2.0 - 1.0) * bump;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 w = hs_weights(n);
	vec3 p = world_position / metres;
	vec2 ux = vec2(p.z * sign(n.x), -p.y);
	vec2 uy = vec2(p.x, -p.z * sign(n.y));
	vec2 uz = vec2(-p.x * sign(n.z), -p.y);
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
	float age = clamp(house_age, 0.0, 1.0);
	float grain = mix(dot(a.rgb, vec3(0.299, 0.587, 0.114)), 0.78, 0.5);
	vec3 base = mix(a.rgb, vec3(grain), painted_coat);
	vec3 colour = base * tint * (0.86 + 0.28 * macro) * (1.0 + house_shade * 1.6);
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = mix(colour, vec3(grey) * vec3(0.97, 0.95, 0.9), age * 0.35) * (1.0 - age * 0.18);
	float cavity = mix(1.0, smoothstep(0.0, 0.55, a.a), clamp(0.45 * bump, 0.0, 1.0));
	ALBEDO = colour * COLOR.rgb;
	AO = m.b * cavity;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(mix(m.a, rough, 0.35) + age * 0.08 + (1.0 - macro) * 0.05, 0.0, 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);
}
