#ifndef ARCHET_VIEW_INCLUDED
#define ARCHET_VIEW_INCLUDED

const float VIEW_EYE = 1.75;
const float VIEW_TREES = 46.0;
const float VIEW_HOUSES = 30.0;
const float VIEW_WELL = 15.0;
const float VIEW_HEDGE = 19.0;

float view_hash(vec2 p) {
	vec3 q = fract(vec3(p.x, p.y, p.x) * 0.1031);
	q += dot(q, vec3(q.y, q.z, q.x) + vec3(33.33));
	return fract((q.x + q.y) * q.z);
}

float view_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (vec2(3.0) - 2.0 * f);
	float a = mix(view_hash(i), view_hash(i + vec2(1.0, 0.0)), u.x);
	float b = mix(view_hash(i + vec2(0.0, 1.0)), view_hash(i + vec2(1.0, 1.0)), u.x);
	return mix(a, b, u.y);
}

float view_rough(vec2 p) {
	return view_noise(p) * 0.55 + view_noise(p * 2.7 + vec2(7.3, 1.9)) * 0.3 + view_noise(p * 7.1 + vec2(3.1, 8.7)) * 0.15;
}

vec3 view_sky(vec3 way) {
	float high = clamp(way.y * 2.2, 0.0, 1.0);
	vec3 sky = mix(vec3(0.80, 0.86, 0.88), vec3(0.42, 0.60, 0.80), high);
	float flat_way = max(way.y, 0.03);
	float cloud = view_rough(vec2(way.x / flat_way, way.z / flat_way) * 0.55 + vec2(4.0, 9.0));
	return mix(sky, vec3(0.95, 0.95, 0.93), smoothstep(0.48, 0.72, cloud) * smoothstep(0.03, 0.25, way.y));
}

vec3 view_leaves(vec2 at, vec3 dark, vec3 bright) {
	float leaf = view_noise(at * 5.0) * 0.5 + view_noise(at * 17.0) * 0.5;
	return mix(dark, bright, leaf);
}

float view_crown(vec2 at, vec2 middle, vec2 size) {
	vec2 off = (at - middle) / size;
	return 1.0 - length(off) + (view_rough(at * 1.3) - 0.5) * 0.55;
}

vec4 view_house(vec2 at, float middle, float seed, float glow) {
	float x = at.x - middle;
	float half_wide = 3.1 + seed * 0.8;
	float eave = 2.7;
	float ridge = 5.2 + seed;
	float gable = eave + (ridge - eave) * (1.0 - abs(x) / (half_wide + 0.45));
	vec4 found = vec4(0.0);
	if (at.y >= 0.0 && at.y < eave + 0.1 && abs(x) < half_wide) {
		vec2 stone = vec2(at.x * 1.8 + floor(at.y * 3.2) * 0.5, at.y * 3.2);
		vec3 wall = mix(vec3(0.50, 0.48, 0.44), vec3(0.68, 0.65, 0.58), view_hash(floor(stone) + vec2(seed * 40.0, 0.0)));
		vec2 pane = vec2(abs(abs(x) - 1.75), abs(at.y - 1.45));
		if (abs(x) < 0.5 && at.y < 2.0) {
			wall = vec3(0.28, 0.19, 0.12);
		} else if (pane.x < 0.42 && pane.y < 0.45) {
			wall = mix(vec3(0.16, 0.19, 0.22), vec3(1.9, 1.05, 0.38), glow);
		}
		found = vec4(wall, 1.0);
	} else if (at.y >= eave - 0.12 && at.y < gable + 0.12) {
		found = vec4(mix(vec3(0.42, 0.33, 0.20), vec3(0.60, 0.50, 0.32), view_noise(vec2(at.x * 6.0, at.y * 1.6))), 1.0);
	} else if (abs(x - 1.6) < 0.38 && at.y >= eave && at.y < ridge + 0.6) {
		found = vec4(0.46, 0.43, 0.39, 1.0);
	}
	return found;
}

vec4 view_smial(vec2 at, float middle, float glow) {
	float x = at.x - middle;
	float mound = 3.3 * sqrt(max(0.0, 1.0 - (x * x) / 36.0)) + (view_noise(at * 3.0) - 0.5) * 0.14;
	if (at.y < 0.0 || at.y > mound || abs(x) > 6.0) {
		return vec4(0.0);
	}
	vec3 colour = view_leaves(at * vec2(1.0, 2.0), vec3(0.22, 0.32, 0.12), vec3(0.44, 0.54, 0.24));
	float door = length(vec2(x, at.y - 0.95));
	float left = length(vec2(abs(x) - 2.6, at.y - 1.25));
	if (door < 1.02) {
		colour = door < 0.86 ? vec3(0.16, 0.34, 0.20) : vec3(0.40, 0.29, 0.18);
	} else if (left < 0.62) {
		colour = left < 0.48 ? mix(vec3(0.16, 0.19, 0.22), vec3(1.9, 1.05, 0.38), glow) : vec3(0.40, 0.29, 0.18);
	}
	return vec4(colour, 1.0);
}

vec4 view_willow(vec2 at, float middle) {
	float x = at.x - middle;
	float crown = view_crown(at, vec2(middle, 6.4), vec2(5.6, 3.2));
	float strand = view_noise(vec2(at.x * 3.2, 1.7));
	float hang = 1.3 + strand * 2.6 + abs(x) * 0.12;
	bool hanging = abs(x) < 5.3 && at.y > hang && at.y < 6.4 && view_noise(vec2(at.x * 9.0, at.y * 0.5)) > 0.40;
	if (crown > 0.0 || hanging) {
		float shade = view_noise(vec2(at.x * 11.0, at.y * 1.2));
		return vec4(mix(vec3(0.24, 0.33, 0.13), vec3(0.55, 0.62, 0.31), shade * 0.75 + clamp(at.y / 40.0, 0.0, 0.25)), 1.0);
	}
	if (at.y >= 0.0 && at.y < 5.2 && abs(x - 0.5 + at.y * 0.05) < 0.52 - at.y * 0.03) {
		return vec4(mix(vec3(0.24, 0.19, 0.14), vec3(0.38, 0.31, 0.23), view_noise(vec2(at.x * 12.0, at.y * 2.0))), 1.0);
	}
	return vec4(0.0);
}

vec4 view_fountain(vec2 at, float middle) {
	float x = abs(at.x - middle);
	if (at.y < 0.0) {
		return vec4(0.0);
	}
	bool basin = at.y < 0.85 && x < 1.75 - at.y * 0.1;
	bool stem = at.y < 1.65 && x < 0.26;
	bool bowl = at.y >= 1.45 && at.y < 1.70 && x < 0.75;
	if (basin || stem || bowl) {
		float stone = view_noise(at * 5.5);
		vec3 colour = mix(vec3(0.44, 0.45, 0.45), vec3(0.72, 0.72, 0.69), stone);
		return vec4(at.y > 0.76 && basin && x < 1.5 ? vec3(0.50, 0.63, 0.70) : colour, 1.0);
	}
	return vec4(0.0);
}

vec4 view_tree(vec2 at, float middle, float seed) {
	float tall = 7.5 + seed * 3.0;
	if (view_crown(at, vec2(middle, tall * 0.66), vec2(3.1 + seed, tall * 0.42)) > 0.0) {
		vec3 bright = mix(vec3(0.38, 0.50, 0.20), vec3(0.52, 0.52, 0.22), seed);
		return vec4(view_leaves(at, vec3(0.17, 0.26, 0.10), bright), 1.0);
	}
	if (at.y >= 0.0 && at.y < tall * 0.5 && abs(at.x - middle) < 0.32) {
		return vec4(0.27, 0.21, 0.15, 1.0);
	}
	return vec4(0.0);
}

vec3 view_ground(vec2 at, float side) {
	vec3 grass = mix(vec3(0.27, 0.36, 0.14), vec3(0.45, 0.52, 0.24), view_rough(at * 1.4));
	float edge = (view_noise(at * 0.9) - 0.5) * 0.9;
	float lane = side == 0.0 ? abs(at.y - 6.8 + edge) - 1.9 : abs(at.x + side * (at.y * 0.12 + 3.4) + edge) - 1.8;
	float walk = side == 0.0 && at.y < 6.8 ? abs(at.x + edge * 0.4) - 0.8 : 1.0;
	vec3 dirt = mix(vec3(0.42, 0.33, 0.23), vec3(0.60, 0.49, 0.35), view_rough(at * 2.3));
	float blades = view_noise(at * 19.0) * 0.6 + view_noise(at * 43.0) * 0.4;
	return mix(dirt, grass, smoothstep(-0.25, 0.25, min(lane, walk) + (blades - 0.5) * 0.3)) * (0.78 + 0.44 * blades);
}

vec4 view_layer(vec2 at, float layer, float side, float glow) {
	vec4 found = vec4(0.0);
	if (layer == 0.0) {
		float line = 6.0;
		float shade = 0.0;
		for (int k = 0; k < 3; k++) {
			float spot = floor(at.x / 5.0) + float(k) - 1.0;
			float seed = view_hash(vec2(spot, side * 7.0 + 31.0));
			vec2 off = (at - vec2((spot + 0.2 + seed * 0.6) * 5.0, 5.2 + seed * 3.4)) / vec2(3.6 + seed, 3.4 + seed * 1.6);
			float crown = 1.0 - length(off) + (view_rough(at * 0.9) - 0.5) * 0.4;
			if (crown > 0.0) {
				line = max(line, at.y + 1.0);
				shade = max(shade, 0.35 + 0.45 * seed + 0.25 * off.y);
			}
		}
		if (at.y >= 0.0 && at.y < line) {
			vec3 deep = view_leaves(at * 0.5, vec3(0.15, 0.22, 0.13), vec3(0.24, 0.32, 0.18));
			found = vec4(mix(deep, view_leaves(at * 0.7, vec3(0.24, 0.33, 0.15), vec3(0.46, 0.54, 0.28)), clamp(shade, 0.0, 1.0)), 1.0);
		}
	} else if (layer == 1.0) {
		if (side == 0.0) {
			found = view_house(at, -15.0, 0.3, glow);
			found = found.a > 0.0 ? found : view_smial(at, 16.0, glow);
		} else if (side < 0.0) {
			found = view_house(at, 9.0, 0.7, glow);
			found = found.a > 0.0 ? found : view_smial(at, -6.0, glow);
			found = found.a > 0.0 ? found : view_house(at, -19.0, 0.1, glow);
		} else {
			found = view_house(at, -11.0, 0.9, glow);
			found = found.a > 0.0 ? found : view_tree(at, 2.0, 0.2);
			found = found.a > 0.0 ? found : view_tree(at, 11.0, 0.8);
		}
	} else if (layer == 2.0) {
		if (side > 0.0 && at.y >= 0.0 && at.y < 1.5 + view_noise(vec2(at.x * 5.0, 2.0)) * 0.08) {
			found = vec4(view_leaves(at * 1.8, vec3(0.12, 0.22, 0.08), vec3(0.28, 0.41, 0.15)), 1.0);
		} else if (side < 0.0) {
			found = view_tree(at, 15.0, 0.5);
		}
	} else if (side == 0.0) {
		found = view_fountain(at, 2.6);
		found = found.a > 0.0 ? found : view_willow(at, 3.6);
	}
	return found;
}

vec3 archet_view(vec2 from, vec3 way, float side, float night) {
	float ahead = max(way.z, 0.02);
	vec3 colour = view_sky(way);
	float mist = 0.42;
	float covered = 1000.0;
	for (int layer = 0; layer < 4; layer++) {
		float far = layer == 0 ? VIEW_TREES : (layer == 1 ? VIEW_HOUSES : (layer == 2 ? VIEW_HEDGE : VIEW_WELL));
		vec2 at = from + vec2(way.x, way.y) * (far / ahead);
		vec4 found = view_layer(at, float(layer), side, night);
		if (found.a > 0.0) {
			colour = mix(found.rgb, vec3(0.74, 0.80, 0.82), mist * (1.0 - night));
			covered = far;
		}
		mist *= 0.45;
	}
	if (way.y < -0.0005) {
		float reach = from.y / -way.y;
		vec2 at = vec2(from.x + way.x * reach, ahead * reach);
		if (at.y < covered) {
			colour = mix(view_ground(at, side), vec3(0.74, 0.80, 0.82), clamp(at.y / 120.0, 0.0, 0.42) * (1.0 - night));
		}
	}
	vec3 dark = vec3(0.09, 0.13, 0.22) * (0.4 + 0.8 * dot(colour, vec3(0.3, 0.5, 0.2)));
	vec3 lamps = vec3(0.95, 0.62, 0.26) * step(1.2, colour.x);
	return mix(colour, dark + lamps, night);
}

#endif
