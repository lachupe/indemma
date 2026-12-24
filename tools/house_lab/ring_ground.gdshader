shader_type spatial;

uniform sampler2DArray gs_albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray gs_normal_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool turf = false;
uniform vec2 road = vec2(0.0);
varying vec3 at;
varying vec3 way;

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
	way = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec4 plane(sampler2DArray map, vec2 on, float layer, float turn) {
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * on / 4.7;
	return mix(texture(map, vec3(on / 3.2, layer)), texture(map, vec3(q, layer)), turn);
}

vec4 picture(sampler2DArray map, float layer, float turn) {
	if (!turf) {
		return plane(map, at.xz, layer, turn);
	}
	vec3 w = pow(abs(normalize(way)), vec3(5.0));
	w /= w.x + w.y + w.z;
	return plane(map, at.xz, layer, turn) * w.y + plane(map, at.xy, layer, turn) * w.z + plane(map, at.zy, layer, turn) * w.x;
}

float mottle(float size, float shift) {
	if (!turf) {
		return grain(at.xz / size + shift);
	}
	vec3 w = pow(abs(normalize(way)), vec3(3.0));
	w /= w.x + w.y + w.z;
	return grain(at.xz / size + shift) * w.y + grain(at.xy / size + shift) * w.z + grain(at.zy / size + shift) * w.x;
}

void fragment() {
	vec2 on = at.xz;
	float patch_ = smoothstep(0.35, 0.65, mottle(2.7, 0.0));
	float worn = 0.15 + 0.4 * mix(mottle(9.0, 31.0), mottle(2.1, 0.0), 0.4);
	vec4 grass = mix(picture(gs_albedo_map, 1.0, patch_), picture(gs_albedo_map, 3.0, patch_), worn);
	vec4 earth = mix(picture(gs_albedo_map, 6.0, patch_), picture(gs_albedo_map, 7.0, patch_), 0.35 * worn);
	float loose = 0.5 * mottle(3.1, 0.0) + 0.3 * mottle(0.9, 0.0) + 0.2 * mottle(0.3, 0.0) - 0.5;
	float soil = smoothstep(0.3, 0.62, COLOR.r + 0.35 * (earth.a - grass.a) + 0.9 * loose);
	if (turf) {
		grass.rgb = mix(grass.rgb, picture(gs_albedo_map, 2.0, patch_).rgb * 1.15, 0.55 * mottle(3.7, 9.0) * (1.0 - COLOR.b));
		earth.rgb = mix(earth.rgb, picture(gs_albedo_map, 8.0, patch_).rgb, COLOR.g);
	}
	float paved = 0.0;
	if (road.y > 0.0) {
		float reach = length(at.xz) + 0.7 * (mottle(1.9, 0.0) - 0.5);
		paved = smoothstep(road.x - 0.3, road.x + 0.3, reach) * (1.0 - smoothstep(road.y - 0.3, road.y + 0.3, reach));
		vec2 stones = on / 0.42;
		vec2 cell = floor(stones);
		vec2 near = vec2(9.0);
		float tone = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				ivec2 c = ivec2(cell) + ivec2(i, j);
				float d = length(stones - vec2(c) - 0.15 - 0.7 * vec2(lot(c), lot(c + ivec2(57, 13))));
				if (d < near.x) {
					near = vec2(d, near.x);
					tone = lot(c + ivec2(5, 91));
				} else {
					near.y = min(near.y, d);
				}
			}
		}
		float joint = mix(smoothstep(0.03, 0.16, near.y - near.x), 0.85, smoothstep(0.3, 1.2, length(fwidth(stones))));
		vec3 stone = vec3(0.98, 0.95, 0.88) * (0.72 + 0.28 * tone) * (0.7 + 0.8 * dot(picture(gs_albedo_map, 8.0, patch_).rgb, vec3(0.33)));
		earth.rgb = mix(earth.rgb, mix(mix(grass.rgb, earth.rgb, 0.6), stone, joint), paved);
		soil = max(soil, paved);
	}
	vec3 bump = mix(picture(gs_normal_map, 1.0, patch_), picture(gs_normal_map, 6.0, patch_), soil).rgb;
	ALBEDO = mix(grass.rgb * vec3(0.82, 0.84, 0.72), earth.rgb * vec3(0.72, 0.69, 0.64), soil) * (0.8 + 0.2 * mottle(11.0, 0.0) + 0.2 * mottle(1.9, 0.0));
	ROUGHNESS = turf ? 0.96 - 0.5 * COLOR.g : 0.96;
	vec2 lean = bump.xy * 2.0 - 1.0;
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(up + (turf && up.y < 0.7 ? vec3(lean.x, lean.y, 0.0) : vec3(lean.x, 0.0, -lean.y)) * 0.7), 0.0)).xyz);
}
