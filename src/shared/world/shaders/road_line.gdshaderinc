
float road_pick(vec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
bool road_pickb(bvec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
vec4 road_set4(vec4 v, int i, float x) {
	return vec4(i == 0 ? x : v.x, i == 1 ? x : v.y, i == 2 ? x : v.z, i == 3 ? x : v.w);
}

#include "res://src/shared/world/shaders/hash_noise.gdshaderinc"

float road_line_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(cell_hash(c), cell_hash(c + ivec2(1, 0)), f.x),
		mix(cell_hash(c + ivec2(0, 1)), cell_hash(c + ivec2(1, 1)), f.x), f.y);
}

const float ROAD_LINE_SETTLE = 3.0;
const float ROAD_LINE_JOIN = 1.2;
const float ROAD_LINE_CORNER = 4.0;
const float ROAD_LINE_TRAIL_CORNER = 3.0;
const float ROAD_LINE_WIDEN = 0.6;
const float ROAD_LINE_BREATH = 0.12;
const float ROAD_LINE_FAR = 1.5;

float road_line_amplitude(float style) {
	return style > 2.5 ? 0.0 : style > 1.5 ? 0.8 : style > 0.5 ? 1.1 : 0.6;
}

float road_line_style(float width) {
	return width < 2.2 ? 0.0 : width < 3.2 ? 2.0 : width < 3.7 ? 1.0 : 3.0;
}

float road_line_meander(float s, float row) {
	float sway = (road_line_noise(vec2(s / 9.0, row * 0.37 + 3.1)) - 0.5) * 2.0;
	float wobble = (road_line_noise(vec2(s / 3.5, row * 0.53 + 17.9)) - 0.5) * 2.0;
	float gain = mix(0.25, 1.0, smoothstep(0.3, 0.7, road_line_noise(vec2(s * 0.02 + 41.3, row * 0.02 + 7.7))));
	return clamp((sway * 0.72 + wobble * 0.28) * 1.35, -1.0, 1.0) * gain;
}

float road_line_breath(float s, float row) {
	return 1.0 + (road_line_noise(vec2(s * 0.09 + 5.7, row * 0.09 + 23.5)) - 0.5) * 2.0 * ROAD_LINE_BREATH;
}

float road_line_bend(float offset, float extent, float width, float along) {
	float bend = max(extent - width * 0.5, extent * 0.5);
	float t = clamp(along / bend, 0.0, 1.0);
	return offset * t * t * (3.0 - 2.0 * t);
}

float road_line_join(float a, float b) {
	float h = clamp(0.5 + 0.5 * (b - a) / ROAD_LINE_JOIN, 0.0, 1.0);
	return mix(b, a, h) - ROAD_LINE_JOIN * h * (1.0 - h);
}

float road_line_ragged(vec2 p, float style, float pixel) {
	if (style > 2.5) {
		return (road_line_noise(p * 2.1) - 0.5) * 0.035;
	}
	return (road_line_noise(p * 2.1) - 0.5) * 0.28 * (1.0 - smoothstep(0.25, 0.7, pixel * 2.1))
		+ (road_line_noise(p * 0.4 + 8.0) - 0.5) * 0.6;
}

float road_line_through(float u, float s, float row, float extent, float low_offset, float high_offset, float low_width,
		float high_width, float amplitude) {
	float line_base = u < 0.0 ? road_line_bend(low_offset, extent, low_width, -u) : road_line_bend(high_offset, extent, high_width, u);
	return line_base + amplitude * road_line_meander(s, row) * smoothstep(0.0, ROAD_LINE_SETTLE, extent - abs(u));
}

float road_line_through_field(float u, float v, float s, float row, float extent, int low, int high, vec4 widths, vec4 edges,
		vec4 styles, vec4 offsets, out float across, out float width, out float style, out float centre) {
	float amplitude = mix(road_line_amplitude(road_pick(styles, low)), road_line_amplitude(road_pick(styles, high)), smoothstep(-extent, extent, u));
	int near = u < 0.0 ? low : high;
	style = road_pick(styles, near);
	float plain = u < 0.0 ? road_line_bend(road_pick(offsets, low), extent, road_pick(widths, low), -u) : road_line_bend(road_pick(offsets, high), extent, road_pick(widths, high), u);
	float outer = max(road_line_amplitude(road_pick(styles, low)), road_line_amplitude(road_pick(styles, high)))
		+ max(max(road_pick(widths, low), road_pick(widths, high)), max(road_pick(edges, low), road_pick(edges, high))) * 0.5 * (1.0 + ROAD_LINE_BREATH);
	if (abs(v - plain) > outer + ROAD_LINE_FAR) {
		centre = plain;
		across = v - plain;
		width = road_pick(widths, near);
		return abs(v - plain) - outer;
	}
	centre = road_line_through(u, s, row, extent, road_pick(offsets, low), road_pick(offsets, high), road_pick(widths, low), road_pick(widths, high), amplitude);
	float ahead = road_line_through(u + 0.25, s + 0.25, row, extent, road_pick(offsets, low), road_pick(offsets, high), road_pick(widths, low), road_pick(widths, high), amplitude);
	float rise = (ahead - centre) / 0.25;
	across = (v - centre) / sqrt(1.0 + rise * rise);
	float wide = mix(road_pick(widths, low), road_pick(widths, high), smoothstep(-2.0, 2.0, u)) * road_line_breath(s, row);
	width = mix(wide, road_pick(edges, near), smoothstep(extent - 4.5, extent, abs(u)));
	return abs(across) - width * 0.5;
}

float road_line_corner_field(vec2 q, vec2 middle, vec2 extent, int h, int v, vec4 widths, vec4 edges, vec4 styles,
		vec4 offsets, out float across, out float width, out float style) {
	vec2 turn = vec2(h == 0 ? 1.0 : -1.0, v == 1 ? 1.0 : -1.0);
	vec2 at = q * turn;
	vec2 corner = vec2(road_pick(offsets, v), road_pick(offsets, h)) * turn;
	float radius = road_pick(styles, h) < 0.5 && road_pick(styles, v) < 0.5 ? ROAD_LINE_TRAIL_CORNER : ROAD_LINE_CORNER;
	radius = clamp(min(corner.x + extent.x, corner.y + extent.y) - 1.0, 0.0, radius);
	vec2 hub = corner - vec2(radius);
	float off;
	float round_to = 0.0;
	if (at.x > hub.x && at.y > hub.y) {
		vec2 d = at - hub;
		off = length(d) - radius;
		round_to = 1.0 - atan(max(d.y, 0.0), max(d.x, 1e-4)) / 1.5707963;
	} else if (at.y > hub.y || (at.x <= hub.x && abs(at.y - corner.y) <= abs(at.x - corner.x))) {
		off = at.y - corner.y;
	} else {
		off = at.x - corner.x;
		round_to = 1.0;
	}
	style = round_to < 0.5 ? road_pick(styles, h) : road_pick(styles, v);
	float outer = max(road_line_amplitude(road_pick(styles, h)), road_line_amplitude(road_pick(styles, v))) + ROAD_LINE_WIDEN
		+ max(max(road_pick(widths, h), road_pick(widths, v)), max(road_pick(edges, h), road_pick(edges, v))) * 0.5 * (1.0 + ROAD_LINE_BREATH);
	if (abs(off) > outer + ROAD_LINE_FAR) {
		across = off;
		width = mix(road_pick(widths, h), road_pick(widths, v), round_to);
		return abs(off) - outer;
	}
	float s = at.x - at.y;
	float row = middle.x * 0.73 + middle.y * 1.37;
	float amplitude = mix(road_line_amplitude(road_pick(styles, h)), road_line_amplitude(road_pick(styles, v)), round_to);
	float settle = smoothstep(0.0, ROAD_LINE_SETTLE, min(at.x + extent.x, at.y + extent.y));
	across = off - amplitude * road_line_meander(s, row) * settle;
	float wide = mix(road_pick(widths, h), road_pick(widths, v), round_to) * road_line_breath(s, row);
	wide = mix(wide, road_pick(edges, h), smoothstep(extent.x - 4.5, extent.x, -at.x));
	width = mix(wide, road_pick(edges, v), smoothstep(extent.y - 4.5, extent.y, -at.y));
	float bent = (1.0 - smoothstep(0.0, 2.0, hub.x - at.x)) * (1.0 - smoothstep(0.0, 2.0, hub.y - at.y)) * step(0.01, radius);
	return across < 0.0 ? -across - width * 0.5 - ROAD_LINE_WIDEN * bent : across - width * 0.5;
}

float road_line_arm_field(vec2 q, vec2 p, vec2 middle, vec2 extent, int k, vec4 widths, vec4 edges, vec4 styles,
		vec4 offsets, bool capped, float junction, out float across, out float width, out float style, out float ruts) {
	bool west_east = k % 2 == 0;
	float toward = k < 2 ? -1.0 : 1.0;
	float u = (west_east ? q.x : q.y) * toward;
	float v = west_east ? q.y : q.x;
	float s = west_east ? p.x : p.y;
	float row = west_east ? middle.y : middle.x;
	float arm_extent = west_east ? extent.x : extent.y;
	float amplitude = road_line_amplitude(road_pick(styles, k));
	float start = capped ? junction : 0.0;
	style = road_pick(styles, k);
	float plain = road_line_bend(road_pick(offsets, k), arm_extent, road_pick(widths, k), u);
	float outer = amplitude + max(road_pick(widths, k), road_pick(edges, k)) * 0.5 * (1.0 + ROAD_LINE_BREATH);
	if (abs(v - plain) > outer + ROAD_LINE_FAR || u < start - outer - ROAD_LINE_FAR) {
		across = v - plain;
		width = road_pick(widths, k);
		ruts = 0.0;
		return max(abs(v - plain) - outer, start - u - outer);
	}
	float settle = smoothstep(0.0, ROAD_LINE_SETTLE, arm_extent - u);
	float line = road_line_bend(road_pick(offsets, k), arm_extent, road_pick(widths, k), u) + amplitude * road_line_meander(s, row) * settle;
	float ahead = road_line_bend(road_pick(offsets, k), arm_extent, road_pick(widths, k), u + 0.25)
		+ amplitude * road_line_meander(s + 0.25 * toward, row) * smoothstep(0.0, ROAD_LINE_SETTLE, arm_extent - u - 0.25);
	float rise = (ahead - line) / 0.25;
	across = (v - line) / sqrt(1.0 + rise * rise);
	float wide = road_pick(widths, k) * road_line_breath(s, row);
	width = mix(wide, road_pick(edges, k), smoothstep(arm_extent - 4.5, arm_extent, u));
	ruts = smoothstep(-0.1 * width, 0.45 * width, u - start);
	if (capped) {
		return max(abs(across) - width * 0.5, start - u);
	}
	return length(vec2(max(-u, 0.0), across)) - width * 0.5;
}

float road_line_field(vec2 q, vec2 p, vec2 middle, vec2 extent, vec4 widths, vec4 edges, vec4 styles, vec4 offsets,
		float pixel, out float across, out float width, out float style, out float ruts) {
	across = 0.0;
	width = 0.0;
	style = 0.0;
	ruts = 1.0;
	bool west = widths.x > 0.0;
	bool north = widths.y > 0.0;
	bool east = widths.z > 0.0;
	bool south = widths.w > 0.0;
	int count = int(west) + int(north) + int(east) + int(south);
	if (count == 0) {
		return 1e4;
	}
	float field = 1e4;
	float best = 1e4;
	float part_across;
	float part_width;
	float part_style;
	float part_ruts;
	bool west_east = west && east;
	bool north_south = north && south;
	float centre_we = 0.0;
	float centre_ns = 0.0;
	if (west_east) {
		float d = road_line_through_field(q.x, q.y, p.x, middle.y, extent.x, 0, 2, widths, edges, styles, offsets,
			part_across, part_width, part_style, centre_we);
		field = road_line_join(field, d);
		if (d < best) {
			best = d;
			across = part_across;
			width = part_width;
			style = part_style;
			ruts = 1.0;
		}
	}
	if (north_south) {
		float d = road_line_through_field(q.y, q.x, p.y, middle.x, extent.y, 1, 3, widths, edges, styles, offsets,
			part_across, part_width, part_style, centre_ns);
		field = road_line_join(field, d);
		if (d < best) {
			best = d;
			across = part_across;
			width = part_width;
			style = part_style;
			ruts = 1.0;
		}
	}
	if (count == 2 && !west_east && !north_south) {
		int h = west ? 0 : 2;
		int v = north ? 1 : 3;
		field = road_line_corner_field(q, middle, extent, h, v, widths, edges, styles, offsets, across, width, style);
		ruts = 1.0;
	} else {
		for (int k = 0; k < 4; k++) {
			if (road_pick(widths, k) <= 0.0 || (k % 2 == 0 && west_east) || (k % 2 == 1 && north_south)) {
				continue;
			}
			bool capped = k % 2 == 0 ? north_south : west_east;
			float junction = (k % 2 == 0 ? centre_ns : centre_we) * (k < 2 ? -1.0 : 1.0);
			float d = road_line_arm_field(q, p, middle, extent, k, widths, edges, styles, offsets, capped, junction,
				part_across, part_width, part_style, part_ruts);
			field = road_line_join(field, d);
			if (d < best) {
				best = d;
				across = part_across;
				width = part_width;
				style = part_style;
				ruts = part_ruts;
			}
		}
	}
	if (field > 1.0) {
		return field;
	}
	if (count >= 3) {
		ruts *= 1.0 - smoothstep(0.0, ROAD_LINE_JOIN * 0.25, best - field);
	}
	return field + road_line_ragged(p, style, pixel);
}
