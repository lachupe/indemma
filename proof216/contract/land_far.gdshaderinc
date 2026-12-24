uniform sampler2DArray far_levels : filter_linear_mipmap, repeat_disable;
uniform vec2 far_first[3];
uniform int far_held[3];
uniform int far_tiles[3];
uniform vec4 far_shape[3];
uniform float far_lod_last = 0.0;

const int FAR_LEVELS = 3;
const int FAR_PASSES = 3;

float far_use(int level, vec2 field, float pixel, out vec3 at, out float lod) {
	vec4 shape = far_shape[level];
	int ring = far_tiles[level];
	if (ring <= 0) {
		return 0.0;
	}
	float span = shape.x * shape.y;
	vec2 tile = floor(field / span);
	ivec2 rel = ivec2(tile - far_first[level]);
	if (rel.x < 0 || rel.y < 0 || rel.x >= ring || rel.y >= ring) {
		return 0.0;
	}
	ivec2 slot = ivec2(int(mod(tile.x, float(ring))), int(mod(tile.y, float(ring))));
	int index = slot.y * ring + slot.x;
	if (((far_held[level] >> index) & 1) == 0) {
		return 0.0;
	}
	float side = shape.y + 2.0 * shape.z;
	at = vec3(((field - tile * span) / shape.x + shape.z) / side, shape.w + float(index * FAR_PASSES));
	lod = clamp(log2(max(pixel / shape.x, 1.0)), 0.0, far_lod_last);
	vec2 inside = (field - far_first[level] * span) / (span * float(ring));
	vec2 edge = min(inside, 1.0 - inside);
	float last = level == FAR_LEVELS - 1 || far_tiles[min(level + 1, FAR_LEVELS - 1)] <= 0 ? 1.0 : 0.0;
	return max(last, smoothstep(0.0, 0.04, min(edge.x, edge.y)) * (1.0 - smoothstep(1.5, 3.0, pixel / shape.x)));
}

void far_read(vec2 xz, float pixel, out vec3 colour, out vec3 bump, out float sea, out float river, out float hold, out float road, out float marsh, out float country) {
	vec4 sums[3] = vec4[3](vec4(srgb_in(water_color), 0.0), vec4(0.5, 0.5, 1.0, 0.0), vec4(1.0, 0.0, 1.0, 0.0));
	vec2 field = vec2(xz.x + world_origin.x * 16.0, xz.y - world_origin.y * 16.0);
	for (int level = FAR_LEVELS - 1; level >= 0; level--) {
		vec3 at;
		float lod;
		float use = far_use(level, field, pixel, at, lod);
		if (use > 0.0) {
			for (int p = 0; p < FAR_PASSES; p++) {
				sums[p] = mix(sums[p], textureLod(far_levels, vec3(at.xy, at.z + float(p)), lod), use);
			}
		}
	}
	colour = sums[0].rgb;
	marsh = sums[0].a;
	vec2 n = sums[1].rg * 2.0 - 1.0;
	bump = vec3(n.x, sqrt(max(1.0 - dot(n, n), 0.0)), n.y);
	sea = sums[1].b;
	country = sums[1].a;
	hold = sums[2].r;
	road = sums[2].g;
	river = sums[2].b;
}

float far_fine(vec2 field, float pixel) {
	vec3 at;
	float lod;
	return far_use(0, field, pixel, at, lod);
}

float atlas_marshland(vec2 field) {
	vec3 at;
	float lod;
	float use = far_use(FAR_LEVELS - 1, field, 0.0, at, lod);
	return use > 0.0 ? textureLod(far_levels, at, far_lod_last).a * use : 0.0;
}

vec3 atlas_colour(vec3 atlas_base, vec3 atlas_slope, float atlas_road, float atlas_water, float atlas_marsh, float marshland, float fine) {
	float lightness = dot(atlas_base, COVER_LUMA);
	float yellow = atlas_base.g - atlas_base.b;
	float ruddy = atlas_base.r - atlas_base.g;
	float blueness = (2.0 * atlas_base.b - atlas_base.r - atlas_base.g) / max(lightness, 0.05) + 0.2 * (1.0 - atlas_water);
	float thin = 1.0 - smoothstep(0.5, 0.6, atlas_water);
	float marshy = fine * (0.03 + (0.1 + 0.6 * atlas_marsh) * thin);
	float open_water = 1.0 - (1.0 - smoothstep(-0.42, -0.28, blueness - marshy)) * smoothstep(0.05, 0.2, marshland);
	float covered = smoothstep(0.015, 0.6, atlas_water);
	float wet = covered * (1.0 - open_water);
	atlas_marsh = max(atlas_marsh * (1.0 - smoothstep(0.33, 0.43, lightness)), wet);
	float woods = smoothstep(0.0, 0.04, yellow) * (1.0 - smoothstep(-0.03, 0.01, ruddy)) * (1.0 - smoothstep(0.32, 0.4, lightness)) * (1.0 - atlas_marsh);
	float bright = smoothstep(0.46, 0.7, lightness);
	float field = max(smoothstep(0.02, 0.12, yellow), smoothstep(0.02, 0.06, ruddy)) * (1.0 - woods) * (1.0 - bright);
	vec3 pigment = max(vec3(0.0), mix(vec3(lightness), atlas_base, 1.35));
	vec3 land = mix(pigment, atlas_base, bright);
	land = mix(land, lightness * vec3(0.98, 1.1, 0.66), field * 0.6);
	land = mix(land, lightness * vec3(0.5, 0.86, 0.6), woods * 0.85);
	land = mix(land, atlas_wetland(lightness, wet * 0.2), atlas_marsh * 0.75);
	float facing = dot(atlas_slope.xz, normalize(SLOPE_LIGHT_FROM.xz));
	float rise = facing * 1.6 / (1.0 + abs(facing) * 1.2) * (1.0 - bright * 0.5);
	land *= vec3(1.0) + rise * (rise > 0.0 ? vec3(0.8, 0.74, 0.6) : vec3(0.68, 0.6, 0.44));
	vec3 russet = vec3(0.47, 0.235, 0.1) * (0.8 + lightness * 0.5);
	land = mix(land, russet, smoothstep(0.04, 0.34, atlas_road) * 0.8);
	return mix(land, atlas_open_water(atlas_base), covered * open_water);
}

