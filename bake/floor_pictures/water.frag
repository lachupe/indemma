#version 450
uniform vec3 flat_[4];
uniform vec3 flat_ground_[26];
uniform int slot_of_[26];
uniform int group_;
uniform float style_c_, has_d_, third_, fourth_;
#define TIME 100.0
bool OUTPUT_IS_SRGB=false;
vec3 lit_encoded(vec3 x) {
 x = max(x, vec3(0.0));
 return mix(x * 12.92, 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), x));
}
vec3 srgb_in(vec3 c) {
 return (!OUTPUT_IS_SRGB) ? lit_encoded(c) : c;
}
float cell_hash(ivec2 c) {
 uint h = (uint(c.x) * 1597334677u) ^ (uint(c.y) * 3812015801u);
 h ^= h >> 15u;
 h *= 2246822519u;
 h ^= h >> 13u;
 return float(h & 16777215u) / 16777215.0;
}
vec4 lattice_hash(ivec2 c) {
 uint x0 = uint(c.x) * 1597334677u;
 uint y0 = uint(c.y) * 3812015801u;
 uint x1 = x0 + 1597334677u;
 uint y1 = y0 + 3812015801u;
 uvec4 h = uvec4(x0 ^ y0, x1 ^ y0, x0 ^ y1, x1 ^ y1);
 h ^= h >> uvec4(15u);
 h *= uvec4(2246822519u);
 h ^= h >> uvec4(13u);
 return vec4(h & uvec4(16777215u)) / 16777215.0;
}
const vec3 SLOPE_LIGHT_FROM = vec3(-0.55, 0.75, -0.55);
const float SLOPE_LIGHT_FILL = 0.62;
const float SLOPE_LIGHT_GAIN = 0.5;
float slope_light(vec3 world_normal) {
 vec3 from = normalize(SLOPE_LIGHT_FROM);
 return (SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * max(dot(world_normal, from), 0.0)) / (SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * from.y);
}
vec3 noise_d(vec2 p) {
 vec2 i = floor(p);
 vec2 f = fract(p);
 vec2 u = f * f * (3.0 - 2.0 * f);
 vec2 du = 6.0 * f * (1.0 - f);
 ivec2 c = ivec2(i);
 float a = cell_hash(c);
 float b = cell_hash(c + ivec2(1, 0));
 float d = cell_hash(c + ivec2(0, 1));
 float e = cell_hash(c + ivec2(1, 1));
 float k1 = b - a;
 float k2 = d - a;
 float k4 = a - b - d + e;
 return vec3(a + k1 * u.x + k2 * u.y + k4 * u.x * u.y, du.x * (k1 + k4 * u.y), du.y * (k2 + k4 * u.x));
}
vec3 ripples(vec2 p) {
 vec3 a = noise_d(p);
 vec3 b = noise_d(p * 2.13 + vec2(7.1, 3.3));
 vec3 c = noise_d(p * 4.37 + vec2(1.7, 9.2));
 return vec3(a.x * 0.55 + b.x * 0.3 + c.x * 0.15, a.yz * 0.55 + b.yz * (0.3 * 2.13) + c.yz * (0.15 * 4.37));
}
vec3 flowing(vec2 p, vec2 flow, float scale, float cycle, float time) {
 float t0 = fract(time / cycle);
 float t1 = fract(time / cycle + 0.5);
 vec3 a = ripples((p - flow * t0 * cycle) * scale);
 vec3 b = ripples((p - flow * t1 * cycle) * scale + vec2(19.7, 7.3));
 vec3 r = mix(a, b, abs(0.5 - t0) * 2.0);
 return vec3(r.x, r.yz * scale);
}
const vec3 SEA_CAP = vec3(0.56, 0.61, 0.64);
const float SEA_CALM = 0.0;
float sea_phase(vec2 xz, float time, vec2 head, float len, float warp, float pace) {
 float k = 6.2831853 / len;
 float speed = sqrt(9.8 * len / 6.2831853) * pace;
 return k * (dot(head, xz) - speed * time) + warp;
}
vec2 sea_waves(vec2 xz, float time, float strength) {
 float warp = (noise_d(xz * 0.021 + vec2(time * 0.004, 0.0)).x - 0.5) * 5.0;
 float pace = mix(0.2, 0.38, strength);
 float stretch = mix(1.0, 1.6, strength);
 vec2 head_a = vec2(0.992, 0.124);
 vec2 head_b = vec2(0.928, -0.371);
 vec2 head_c = vec2(0.857, 0.514);
 vec3 len = vec3(11.0, 6.5, 3.9) * stretch;
 vec3 share = vec3(0.55, 0.3, 0.15);
 vec3 warps = vec3(1.0, 1.4, 1.8) * warp;
 float steep = mix(0.5, 0.9, strength);
 float choppy = mix(0.45, 0.8, strength);
 vec3 kA = share * steep;
 vec3 carry = choppy * kA * len / 6.2831853;
 vec2 from = xz;
 from -= head_a * carry.x * cos(sea_phase(xz, time, head_a, len.x, warps.x, pace));
 from -= head_b * carry.y * cos(sea_phase(xz, time, head_b, len.y, warps.y, pace));
 from -= head_c * carry.z * cos(sea_phase(xz, time, head_c, len.z, warps.z, pace));
 vec3 phase = vec3(sea_phase(from, time, head_a, len.x, warps.x, pace), sea_phase(from, time, head_b, len.y, warps.y, pace),
  sea_phase(from, time, head_c, len.z, warps.z, pace));
 vec3 rise = sin(phase);
 vec3 fall = cos(phase);
 float height = dot(share, rise);
 float crowd = 1.0 - choppy * dot(kA, rise);
 vec3 k = 6.2831853 / len;
 vec2 slope = (head_a * (share.x * k.x * fall.x) + head_b * (share.y * k.y * fall.y) + head_c * (share.z * k.z * fall.z))
  / max(crowd, 0.3);
 float lit = dot(slope, vec2(0.7071, 0.7071)) * stretch;
 float shade = 1.0 + clamp(lit, -1.0, 1.0) * mix(0.045, 0.12, strength) + height * mix(0.02, 0.05, strength);
 float patches = noise_d(xz * 0.09 + vec2(0.0, time * 0.02)).x;
 float tight = 1.0 - choppy * steep * 0.98;
 float loose = 1.0 - choppy * steep * mix(0.78, 0.55, strength);
 float caps = (1.0 - smoothstep(tight, loose, crowd)) * smoothstep(mix(0.45, 0.25, strength), 0.8, patches);
 return vec2(shade, caps * mix(0.45, 0.7, strength));
}
vec2 water_flow_at(vec2 local, vec4 north_corners, vec4 south_corners) {
 vec2 t = clamp((local + 8.0) / 16.0, vec2(0.0), vec2(1.0));
 vec2 north = mix(north_corners.xy, north_corners.zw, t.x);
 vec2 south = mix(south_corners.xy, south_corners.zw, t.x);
 return mix(north, south, t.y);
}
uniform sampler2D sea_noise ;
vec4 sea_noise_at(vec2 uv) {
 return textureGrad(sea_noise, fract(uv), dFdx(uv), dFdy(uv));
}
uniform vec4 ground_color = vec4(0.32, 0.40, 0.23, 1.0);
uniform vec2 map_origin = vec2(0.0);
uniform int terrain_type = 4;
uniform int floor_kind = 0;
uniform vec4 road_widths = vec4(0.0);
uniform vec4 edge_widths = vec4(0.0);
uniform vec4 road_styles = vec4(0.0);
uniform vec4 road_partner_styles = vec4(-1.0);
uniform vec2 room_scale = vec2(1.0);
uniform vec4 road_offsets = vec4(0.0);
uniform vec4 flow_north = vec4(0.0);
uniform vec4 flow_south = vec4(0.0);
uniform vec4 water_edges = vec4(0.0);
uniform vec4 edge_kinds = vec4(0.0);
uniform float marsh = 0.0;
uniform vec3 water_sky ;
uniform float water_light ;
uniform float open_sea = 0.0;
uniform vec4 sea_ring_a = vec4(-1.0);
uniform vec4 sea_ring_b = vec4(-1.0);
uniform vec3 sea_color = vec3(0.239, 0.353, 0.420);
uniform bool cell_blend = false;
uniform bool world_grid = false;
uniform vec2 grid_shift = vec2(0.0);
uniform vec4 cell_grounds[9] ;
uniform int rect_count = 0;
uniform vec4 ground_rects[16] ;
uniform vec4 rect_grounds[16] ;
uniform bool water_near = false;
uniform vec4 bank_slopes = vec4(0.0);
uniform vec4 bank_shades = vec4(0.0);
uniform vec4 bank_slope_ends[2] ;
uniform vec4 bank_shade_ends[2] ;
uniform vec4 quay_corners = vec4(0.0);
uniform vec4 course = vec4(0.0);
uniform vec4 pool = vec4(0.0);
uniform int land_cells = 0;
uniform bool bank_lit = false;
uniform vec4 land_sides = vec4(0.0);
uniform bool land_spanned = false;
uniform vec4 land_spans[4] ;
uniform float land_round = 0.0;
layout(location=0)  in vec2 in_local_point;
vec2 local_point;
const float relief = 0.0;
const float slope = 0.0;
layout(location=1) flat in vec3 in_colour_srgb;
vec3 colour_srgb;
layout(location=4) flat in int in_same_grounds;
int same_grounds;
layout(location=5) flat in vec3 in_own_srgb;
vec3 own_srgb;
layout(location=6)  in vec2 in_sea_xz;
vec2 sea_xz;
float body_pick4(vec4 v, int i) {
 return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
vec4 body_set4(vec4 v, int i, float x) {
 return vec4(i == 0 ? x : v.x, i == 1 ? x : v.y, i == 2 ? x : v.z, i == 3 ? x : v.w);
}
float body_pick3(vec3 v, int i) {
 return i == 0 ? v.x : (i == 1 ? v.y : v.z);
}
float noise(vec2 p) {
 vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
 vec4 h = lattice_hash(ivec2(i) + ivec2(7919, 4099));
 return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
float road_noise(vec2 p) {
 vec2 i = floor(p);
 vec2 f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 vec4 h = lattice_hash(ivec2(i));
 return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}
float road_fbm(vec2 p, float pixel) {
 float sum = 0.0;
 float weight = 0.5;
 float scale = 1.0;
 float total = 0.0;
 vec2 q = p;
 for (int octave = 0; octave < 5; octave++) {
  float keep = 1.0 - smoothstep(0.25, 0.7, scale * pixel);
  sum += weight * (keep > 0.0 ? mix(0.5, road_noise(q + float(octave) * 17.3), keep) : 0.5);
  total += weight;
  weight *= 0.5;
  scale *= 2.03;
  q = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * q;
 }
 return sum / total;
}
vec3 road_stones(vec2 p, float cell, float chance, float pixel) {
 vec2 q = p / cell;
 ivec2 c = ivec2(floor(q));
 if (cell_hash(c + ivec2(31, 17)) > chance) {
  return vec3(0.0);
 }
 vec2 f = fract(q);
 vec2 centre = 0.3 + vec2(cell_hash(c), cell_hash(c + ivec2(7, 3))) * 0.4;
 float radius = mix(0.12, 0.24, cell_hash(c + ivec2(5, 11)));
 vec2 d = (f - centre) * vec2(1.0, 0.75 + cell_hash(c + ivec2(2, 9)) * 0.5);
 float angular = cell_hash(c + ivec2(4, 21));
 float reach = mix(length(d), max(abs(d.x), abs(d.y)) * 1.12, angular * 0.8);
 float soft = pixel / cell * 1.5 + 0.015;
 float covered = 1.0 - smoothstep(radius - soft, radius + soft, reach);
 float lit = clamp(0.55 - dot(d / radius, vec2(0.45, 0.45)), 0.0, 1.0);
 return vec3(covered * (1.0 - smoothstep(0.2, 0.5, pixel / cell)), lit, cell_hash(c + ivec2(13, 29)));
}
vec3 gravel_stones(vec2 p, vec3 bed, float pixel, bool wet_bed) {
 if (wet_bed) {
  vec2 drift = vec2(noise_d(p * 1.2).x, noise_d(p * 1.2 + vec2(3.1, 7.7)).x);
  p += (drift - 0.5) * 0.37;
 }
 for (int layer = 0; layer < 2; layer++) {
  float cell = layer == 0 ? (wet_bed ? 0.46 : 0.3) : (wet_bed ? 0.21 : 0.14);
  vec3 stone = road_stones(p + float(layer) * 17.3, cell, wet_bed ? 0.78 : (layer == 0 ? 0.55 : 0.75), pixel);
  vec3 pebble = mix(vec3(0.44, 0.42, 0.38), vec3(0.64, 0.61, 0.55), stone.z);
  if (wet_bed) {
   pebble = mix(vec3(0.26, 0.20, 0.16), vec3(0.75, 0.41, 0.27), stone.z);
   pebble = mix(pebble, vec3(0.94, 0.79, 0.52), smoothstep(0.52, 0.93, stone.z));
  }
  bed = mix(bed, pebble * (0.85 + stone.y * 0.3), stone.x * 0.85);
 }
 return bed;
}
float own_ground_=0.;
vec3 track(vec2 p, float style, float width, float across, float edge, float ruts, vec3 turf, float pixel, out float water) {
 float stretch = road_noise(p * 0.06 + 3.7);
 vec3 factor = vec3(1.0);
 water = 0.0;
 float wobble_left = (road_noise(p * 0.21 + 2.9) - 0.5) * 0.36;
 float wobble_right = (road_noise(p * 0.23 + vec2(13.7, 5.3)) - 0.5) * 0.36;
 float lane = abs(across + (wobble_left + wobble_right) * 0.5);
 ruts *= mix(0.4, 1.0, smoothstep(0.3, 0.7, road_noise(p * 0.15 + vec2(27.1, 3.9))));
 float crown = 0.0;
 if (style < 0.5) {
  factor *= 1.0 - (1.0 - smoothstep(0.1, width * 0.35, lane)) * 0.1;
 } else {
  float gauge = min(0.72, width * 0.21);
  float rut_width = 0.2 + stretch * 0.08;
  float off_line = min(abs(across + wobble_left + gauge), abs(across + wobble_right - gauge));
  float rut = (1.0 - smoothstep(rut_width * 0.35, rut_width, off_line)) * ruts * (style > 1.5 ? 0.55 : 1.0);
  float lip = smoothstep(rut_width * 0.9, rut_width * 1.4, off_line) * (1.0 - smoothstep(rut_width * 1.4, rut_width * 2.2, off_line));
  factor *= 1.0 + lip * ruts * 0.07;
  float grown = smoothstep(0.25, 0.75, road_noise(p * 0.045 + 21.0)) * (style > 1.5 ? 0.5 : 1.0);
  crown = (1.0 - smoothstep(gauge * 0.35, gauge * 0.7, lane)) * ruts
   * smoothstep(0.3, 0.55, road_fbm(p * 1.7 + 9.0, pixel) + (grown - 0.5) * 0.6) * grown;
  water = rut;
 }
 float verge = smoothstep(-0.95, 0.0, edge) * smoothstep(0.32, 0.66, road_fbm(p * 2.3 + 1.7, pixel));
 own_ground_ = clamp(max(crown, verge), 0.0, 1.0);
 return factor;
}
vec3 gravel_floor(vec2 p, vec3 ground, float pixel) {
 bool wet_bed = (floor_kind == 8 || floor_kind == 10);
 vec3 bed = mix(ground, mix(vec3(0.5, 0.48, 0.43), vec3(0.6, 0.57, 0.51), road_fbm(p * 3.0, pixel)), 0.55);
 return gravel_stones(p, bed, pixel, wet_bed);
}
const vec3 BED_SILT = vec3(0.285, 0.27, 0.21);
const vec3 BED_WET = vec3(0.78, 0.8, 0.8);
float bed_tint() {
 return floor_kind == 10 ? 0.18 : 0.35;
}
const float BED_CLEAR_REACH = 8.0;
vec3 floor_ground(vec2 p, vec3 color) {
 return color * (0.82 + noise(p * 0.11) * 0.26 + noise(p * 5.0) * 0.06);
}
vec3 loose_floor(vec2 p, vec3 ground, float pixel) {
 if (floor_kind == 10) {
  return gravel_floor(p, ground, pixel);
 }
 return mix(ground, mix(vec3(0.55, 0.51, 0.41), vec3(0.62, 0.58, 0.47), road_fbm(p * 2.5, pixel)), 0.5);
}
vec3 bed_floor(vec2 p, float pixel) {
 return loose_floor(p, floor_ground(p, BED_SILT), pixel) * BED_WET;
}
vec2 ground_warp(vec2 p) {
 return (vec2(road_noise(p * 0.07 + vec2(3.1, 7.7)), road_noise(p * 0.07 + vec2(11.3, 1.9))) - 0.5) * 5.0
  + (vec2(road_noise(p * 0.23 + vec2(5.2, 0.4)), road_noise(p * 0.23 + vec2(17.8, 9.6))) - 0.5) * 5.0
  + (vec2(road_noise(p * 0.8 + vec2(1.7, 4.4)), road_noise(p * 0.8 + vec2(8.3, 2.6))) - 0.5) * 1.6;
}
const float SHORE_WARP = 0.26;
const float BANK_LEAST = 1.55;
const float SHORE_EASE = 2.0;
const float STREAM_SPREAD = 0.35;
const float STREAM_BLEND = 3.0;
const float MOUTH_REACH = 7.0;
const float MOUTH_FADE = 12.0;
const float RIVER_NARROW = 3.5;
const float RIVER_WIDE = 4.7;
const float COURSE_TAPER = 6.0;
const float TURN_WIDEN = 0.8;
const float TURN_NARROW = 0.6;
const float STREAM_TURN_WIDEN = 0.3;
const float STREAM_TURN_NARROW = 0.2;
const float COURSE_SWING_LEAST = 0.6;
const float COURSE_SWING_MOST = 1.4;
const float TURN_ROUND = 1.2;
const float TURN_STEADY = 0.5;
const float RAPIDS_NARROW = 0.85;
const float MARSH_END = 1.2;
int cell_kind(vec2 c) {
 float a = cell_grounds[int(c.y + 1.0) * 3 + int(c.x + 1.0)].a;
 return a < 0.5 ? -1 : int(a + 0.5) - 1;
}
bool water_kind(int kind) {
 return kind == 4 || kind == 6;
}
float land_past(int side, vec2 local) {
 if (!land_spanned) return 0.0;
 float along = side % 2 == 0 ? local.y : local.x;
 float scale = side % 2 == 0 ? room_scale.y : room_scale.x;
 vec4 spans = land_spans[side];
 float past = 1e4;
 if (spans.x <= spans.y) past = min(past, max(max(spans.x - along, along - spans.y), 0.0));
 if (spans.z <= spans.w) past = min(past, max(max(spans.z - along, along - spans.w), 0.0));
 return past * scale;
}
const float ROAD_FRAY = 0.35;
float bank_along(int side, vec2 local, vec4 middle, vec4 first, vec4 second) {
 float along = side % 2 == 0 ? local.y : local.x;
 float t = clamp(abs(along) / 8.0, 0.0, 1.0);
 float m = body_pick4(middle, side);
 float end = along < 0.0 ? body_pick4(first, side) : body_pick4(second, side);
 float before = m - body_pick4(first, side);
 float after = body_pick4(second, side) - m;
 float at_middle = before * after <= 0.0 ? 0.0 : 2.0 * before * after / (before + after) * (along < 0.0 ? -1.0 : 1.0);
 float t2 = t * t;
 float t3 = t2 * t;
 return m * (1.0 - 3.0 * t2 + 2.0 * t3) + end * (3.0 * t2 - 2.0 * t3) + at_middle * (t - 2.0 * t2 + t3) + (end - m) * (t3 - t2);
}
float marsh_of(float a) {
 return clamp((a - 6.0) / 0.4, 0.0, 1.0);
}
const float STREAM_SHARE = 0.6;
bool stream_ground(float a) {
 return a >= 0.5 && int(a + 0.5) - 1 == 5 && marsh_of(a) <= STREAM_SHARE;
}
bool stream_across(vec2 c, vec4 streams) {
 return (c.x == -1.0 && c.y == 0.0 && streams.x > 0.5) || (c.x == 0.0 && c.y == -1.0 && streams.y > 0.5)
  || (c.x == 1.0 && c.y == 0.0 && streams.z > 0.5) || (c.x == 0.0 && c.y == 1.0 && streams.w > 0.5);
}
float water_field_through(vec2 q, vec4 streams) {
 vec2 at = clamp(floor((q + 8.0) / 16.0), vec2(-1.0), vec2(1.0));
 int here = cell_kind(at);
 if (here < 0) {
  here = cell_kind(vec2(0.0));
 }
 bool inside = water_kind(here) || stream_across(at, streams);
 float best = 100.0;
 for (int k = 0; k < 9; k++) {
  vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
  int kind = cell_kind(c);
  if (kind < 0 || (water_kind(kind) || stream_across(c, streams)) == inside) continue;
  vec2 d = abs(q - c * 16.0) - 8.0;
  best = min(best, length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0));
 }
 return inside ? best : -best;
}
float water_field(vec2 q) {
 return water_field_through(q, vec4(0.0));
}
float cell_spline_weight(float t) {
 float a = abs(t);
 return a < 0.5 ? 0.75 - t * t : a < 1.5 ? 0.5 * (1.5 - a) * (1.5 - a) : 0.0;
}
float cell_spline_change(float t) {
 float a = abs(t);
 return a < 0.5 ? -2.0 * t : a < 1.5 ? -sign(t) * (1.5 - a) : 0.0;
}
vec3 cell_spline(float u, out vec3 change) {
 change = vec3(cell_spline_change(u + 1.0), cell_spline_change(u), cell_spline_change(u - 1.0));
 return vec3(cell_spline_weight(u + 1.0), cell_spline_weight(u), cell_spline_weight(u - 1.0));
}
const float SHORE_LEVEL = 0.6;
const float SHORE_ROUND = 2.5;
float water_shore(vec2 q, vec4 streams) {
 vec3 slope_x;
 vec3 slope_y;
 vec3 weight_x = cell_spline(q.x / 16.0, slope_x);
 vec3 weight_y = cell_spline(q.y / 16.0, slope_y);
 float level = 0.0;
 vec2 rise = vec2(0.0);
 for (int k = 0; k < 9; k++) {
  vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
  int kind = cell_kind(c);
  bool natural = (land_cells & (1 << k)) != 0;
  if (!(k == 4 || (kind < 0 && !natural) || water_kind(kind) || stream_across(c, streams))) continue;
  int i = k % 3;
  int j = k / 3;
  float wx = body_pick3(weight_x, i);
  float wy = body_pick3(weight_y, j);
  level += wx * wy;
  rise += vec2(body_pick3(slope_x, i) * wy, wx * body_pick3(slope_y, j));
 }
 return clamp((level - SHORE_LEVEL) / max(length(rise) / 16.0, 0.004), -8.0, 8.0);
}
float smooth_min(float a, float b, float k) {
 float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
 return mix(b, a, h) - k * h * (1.0 - h);
}
float smooth_max(float a, float b, float k) {
 return -smooth_min(-a, -b, k);
}
vec2 side_middle(int side) {
 return side == 0 ? vec2(-8.0, 0.0) : side == 1 ? vec2(0.0, -8.0) : side == 2 ? vec2(8.0, 0.0) : vec2(0.0, 8.0);
}
vec2 along_axis(vec2 p, int side) {
 return side % 2 == 0 ? vec2(p.x, map_origin.y) : vec2(map_origin.x, p.y);
}
float course_bend(vec2 p, int side) {
 return (noise(along_axis(p, side) * 0.11 + float(side % 2) * 5.3) - 0.5) * 5.0;
}
float course_off(vec2 at, vec2 p, int side) {
 vec2 end_point = side_middle(side);
 float t = clamp(dot(at, end_point) / 64.0, 0.0, 2.0);
 vec2 perp = vec2(-end_point.y, end_point.x) / 8.0;
 float bend = course_bend(p, side) * sin(t * 3.14159);
 return length(at - end_point * t - perp * bend);
}
float stream_half_width(vec2 p, float kind, float share) {
 return mix(1.1, 1.9, noise(p * 0.3 + 2.0)) * (kind > 1.5 ? 1.6 : 1.0) * mix(1.0, 0.5, share);
}
float stream_margin(vec2 at, vec2 p, int side, float kind, float share) {
 float t = clamp(dot(at, side_middle(side)) / 64.0, 0.0, 2.0);
 float half_width = stream_half_width(p, kind, share);
 float past = kind > 1.5 ? max(t - 1.0, 0.0) * 8.0 : 0.0;
 half_width += past * past * STREAM_SPREAD * (0.8 + noise(p * 0.21 + 9.0) * 0.4);
 return half_width - course_off(at, p, side);
}
float stream_channel(vec2 at, vec2 p, int side, float kind, float share) {
 return 1.0 - smoothstep(-0.45, 0.35, -stream_margin(at, p, side, kind, share));
}
float meander_swing(vec2 p, int side) {
 vec2 cell = floor(map_origin / 16.0 + 0.5);
 float parity = mod(side % 2 == 0 ? cell.x : cell.y, 2.0) < 0.5 ? 1.0 : -1.0;
 float axis = float(side % 2);
 return parity * mix(COURSE_SWING_LEAST, COURSE_SWING_MOST, noise(along_axis(p, side) * 0.09 + 17.0 + axis * 3.1));
}
vec2 course_line(float a, vec2 p, int side, bool stream) {
 float swing = meander_swing(p, side);
 float middle = swing * cos(a * 0.19635);
 float rise = -swing * 0.19635 * sin(a * 0.19635);
 if (stream) {
  float bend = course_bend(p, side) * (side % 2 == 0 ? 1.0 : -1.0);
  float taken = smoothstep(0.0, COURSE_TAPER, 8.0 - abs(a));
  middle = mix(bend * sin(a * 0.3927), middle, taken);
  rise = mix(bend * 0.3927 * cos(a * 0.3927), rise, taken);
 }
 return vec2(middle, rise);
}
float course_arm(vec2 q, vec2 p, int side, bool stream) {
 float a = side % 2 == 0 ? q.x : q.y;
 float across = side % 2 == 0 ? q.y : q.x;
 float on = side < 2 ? clamp(a, -8.0, 0.0) : clamp(a, 0.0, 8.0);
 vec2 line = course_line(on, p, side, stream);
 return length(vec2(a - on, (across - line.x) / sqrt(1.0 + line.y * line.y)));
}
vec2 course_turn(vec2 q, vec2 p, int first, int second, bool first_stream, bool second_stream) {
 vec2 e1 = side_middle(first);
 vec2 e2 = side_middle(second);
 vec2 v = q - (e1 + e2);
 float theta = clamp(atan(dot(v, -e1 / 8.0), dot(v, -e2 / 8.0)), 0.0, 1.5708);
 float round_on = smoothstep(0.0, 1.0, theta / 1.5708);
 vec2 out1 = first % 2 == 0 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
 vec2 out2 = second % 2 == 0 ? vec2(0.0, 1.0) : vec2(1.0, 0.0);
 float towards1 = dot(out1, -e2 / 8.0);
 float towards2 = dot(out2, -e1 / 8.0);
 vec2 line1 = course_line(first % 2 == 0 ? q.x : q.y, p, first, first_stream);
 vec2 line2 = course_line(second % 2 == 0 ? q.x : q.y, p, second, second_stream);
 float half_way = sin(2.0 * theta);
 half_way *= half_way;
 float swinging = 1.0 - TURN_STEADY * half_way;
 float radius = 8.0 + TURN_ROUND * half_way + mix(line1.x * towards1, line2.x * towards2, round_on) * swinging;
 float grows = mix(-sign(e1.x + e1.y) * line1.y * towards1, sign(e2.x + e2.y) * line2.y * towards2, round_on) * swinging
  + TURN_ROUND * sin(4.0 * theta) * 0.25;
 return vec2((length(v) - radius) / sqrt(1.0 + grows * grows), half_way);
}
const float POOL_RUN = 5.2;
float pool_margin(vec2 q, vec2 p) {
 vec2 seed = map_origin * 0.013;
 if (pool.x < 1.5) {
  vec2 rim = q / max(length(q), 0.001);
  float radius = mix(4.3, 5.9, noise(seed + rim * 1.3 + 3.0) * 0.7 + noise(seed * 2.1 + rim * 3.1) * 0.3);
  return radius - length(q);
 }
 vec2 way = normalize(pool.yz);
 vec2 across = vec2(-way.y, way.x);
 float a = dot(q, way);
 float on = clamp(a, -POOL_RUN, POOL_RUN);
 float bend = (noise(seed + 11.0) - 0.5) * 3.0;
 float middle = bend * cos(on * 1.5708 / POOL_RUN);
 float rise = -bend * 1.5708 / POOL_RUN * sin(on * 1.5708 / POOL_RUN);
 float off = length(vec2(a - on, (dot(q, across) - middle) / sqrt(1.0 + rise * rise)));
 float half_width = mix(2.4, 3.1, noise(p * 0.3 + 2.0)) * (1.0 - 0.45 * (on / POOL_RUN) * (on / POOL_RUN));
 return half_width - off;
}
float streaks(vec2 p, vec2 flow, vec2 along, float time) {
 float cycle = 2.4;
 float t0 = fract(time / cycle);
 float t1 = fract(time / cycle + 0.5);
 float s0 = 0.0;
 float s1 = 0.0;
 for (int k = -2; k <= 2; k++) {
  vec2 step_along = along * float(k) * 0.55;
  s0 += road_noise((p - flow * t0 * cycle + step_along) * 1.9);
  s1 += road_noise((p - flow * t1 * cycle + step_along) * 1.9 + vec2(31.0, 17.0));
 }
 return mix(s0, s1, abs(0.5 - t0) * 2.0) / 5.0;
}
vec3 peat_water(vec2 p, vec3 ripple) {
 vec3 bed = mix(vec3(0.24, 0.23, 0.18), vec3(0.29, 0.27, 0.21), road_noise(p * 1.7));
 vec3 sheet = mix(bed, vec3(0.19, 0.235, 0.225), 0.6) * (0.95 + (ripple.x - 0.5) * 0.12);
 return mix(sheet, water_sky * 0.55, 0.16);
}
const float WARP_MOST = 5.81;
const float BLEND_FAR = 4.75;
bool cells_reach(vec2 q, float soft) {
 vec4 mine = cell_grounds[4];
 int mine_kind = cell_kind(vec2(0.0));
 if (mine_kind < 0 || water_kind(mine_kind) || stream_ground(mine.a)) return true;
 float own_most = length(max(abs(q) + WARP_MOST - 8.0, vec2(0.0)));
 for (int k = 0; k < 9; k++) {
  if (k == 4) continue;
  vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
  int kind = cell_kind(c);
  vec4 ground = cell_grounds[k];
  if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) continue;
  if ((same_grounds & (1 << k)) != 0) continue;
  vec2 out_of = abs(q - c * 16.0) - 8.0;
  if (max(max(out_of.x, out_of.y) - WARP_MOST, 0.0) - own_most <= BLEND_FAR * soft) return true;
 }
 return false;
}
bool rects_reach(vec2 q, float soft) {
 vec4 mine = rect_grounds[0];
 int mine_kind = mine.a < 0.5 ? -1 : int(mine.a + 0.5) - 1;
 if (mine_kind < 0 || water_kind(mine_kind) || stream_ground(mine.a)) return true;
 vec4 own_rect = ground_rects[0];
 float own_most = length(max(max(own_rect.xy - q, q - own_rect.zw) + WARP_MOST, vec2(0.0)));
 for (int k = 1; k < 16; k++) {
  if (k >= rect_count) break;
  vec4 ground = rect_grounds[k];
  int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
  if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) continue;
  if ((same_grounds & (1 << (9 + k))) != 0) continue;
  vec4 r = ground_rects[k];
  vec2 out_of = max(r.xy - q, q - r.zw);
  if (max(max(out_of.x, out_of.y) - WARP_MOST, 0.0) - own_most <= BLEND_FAR * soft) return true;
 }
 return false;
}
int blend_cell(int k, vec2 corner) {
 vec2 cell = floor((corner + vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0) * 8.0 + 8.0) / 16.0);
 return int(cell.y + 1.0) * 3 + int(cell.x + 1.0);
}
float blend_reach(int k, bool by_rects, vec2 q, vec2 corner, out vec4 ground, out bool self) {
 if (by_rects) {
  ground = rect_grounds[k];
  self = k == 0;
  int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
  if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) return -1.0;
  vec4 r = ground_rects[k];
  return length(max(max(r.xy - q, q - r.zw), vec2(0.0)));
 }
 vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
 vec2 cell = floor((corner + side * 8.0 + 8.0) / 16.0);
 self = cell.x == 0.0 && cell.y == 0.0;
 ground = vec4(0.0);
 if (abs(cell.x) > 1.0 || abs(cell.y) > 1.0) return -1.0;
 ground = cell_grounds[int(cell.y + 1.0) * 3 + int(cell.x + 1.0)];
 int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
 if (kind < 0 || water_kind(kind) || stream_ground(ground.a)) return -1.0;
 return length(max(-side * (q - corner), vec2(0.0)));
}
vec4 kq_=vec4(0.);
vec3 two_=vec3(0.);
float two_w_=0.;
float kqm_=0.;
float bed_share_=0.;
vec3 bed_flat_(){ return flat_ground_[25]; }
vec3 land_blend(vec2 p, vec2 sp, bool blended, vec2 q, bool by_rects, int own_kind, vec3 own_ground, inout vec3 own, inout float own_wet,
  inout vec3 own_relief, float soak, float channel, vec2 flow, vec2 along, float still, inout vec3 ripple, inout float lines, float pixel,
  out float wet, out float rocky) {
 vec2 corner = (floor((q + 8.0) / 16.0 + 0.5) * 16.0) - 8.0;
 float soft = 0.3 + pixel * 1.5;
 int count = !blended ? 0 : by_rects ? min(rect_count, 16) : 4;
 vec4 ground;
 bool self;
 float nearest = 1e4;
 for (int k = 0; k < count; k++) {
  float reach = blend_reach(k, by_rects, q, corner, ground, self);
  if (reach >= 0.0) {
   nearest = min(nearest, reach);
  }
 }
 vec3 sum = vec3(0.0);
 float total = 0.0;
 wet = 0.0;
 rocky = 0.0;
 bool moving = false;
 for (int k = own_kind < 0 ? 0 : -1; k < count; k++) {
  bool room = k < 0;
  int kind = own_kind;
  vec3 ground_rgb = own_ground;
  float share = marsh;
  float w = 1.0;
  bool same = false;
  if (!room) {
   float reach = blend_reach(k, by_rects, q, corner, ground, self);
   if (reach < 0.0) continue;
   w = 1.0 / (1.0 + pow((reach - nearest) / soft, 4.0));
   if (w < 0.002) continue;
   kind = int(ground.a + 0.5) - 1;
   same = self || (same_grounds & (1 << (by_rects ? 9 + k : blend_cell(k, corner)))) != 0;
   ground_rgb = srgb_in(ground.rgb);
   share = marsh_of(ground.a);
  }
  int id_ = room ? 0 : by_rects ? 9 + k : blend_cell(k, corner); int slot_ = room ? 0 : slot_of_[id_]; vec3 colour = room ? flat_[0] : slot_ < 2 ? flat_[slot_] : flat_ground_[id_]; bool own_slot_ = slot_ < 2 || (slot_ == 2 && third_ > 0.5) || (slot_ == 3 && fourth_ > 0.5);
  float cell_wet = own_wet;
  vec3 cell_relief = own_relief;
  if (room) {
   own = colour;
   own_wet = cell_wet;
   own_relief = cell_relief;
   continue;
  }
  sum += colour * w; { int g_=slot_-group_*4; if(g_>=0&&g_<4) kq_[g_]+=w; if(own_slot_){two_+=colour*w; two_w_+=w;} }
  wet += cell_wet * w;
  rocky += kind == 2 ? w : 0.0;
  total += w;
 }
 if (total <= 0.0) {
  wet = own_wet;
  rocky = terrain_type == 2 ? 1.0 : 0.0;
  return own;
 }
 wet /= total; kq_/=total; kqm_/=total;
 rocky /= total;
 return sum / total;
}
const float MARSH_FAR = 6.0;
float marsh_near(vec2 q) {
 float share = 0.0;
 float total = exp(-MARSH_FAR * 0.7);
 for (int k = 0; k < 9; k++) {
  vec2 c = vec2(float(k % 3) - 1.0, float(k / 3) - 1.0);
  int kind = cell_kind(c);
  if (kind < 0 || water_kind(kind)) continue;
  vec2 d = abs(q - c * 16.0) - 8.0;
  float w = exp(-length(max(d, vec2(0.0))) * 0.7);
  share += kind == 5 && !stream_ground(cell_grounds[k].a) ? w : 0.0;
  total += w;
 }
 return total > 0.0 ? share / total : 0.0;
}
float water_reach(int k, vec2 corner, vec2 off) {
 vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
 vec2 cell = floor((corner + side * 8.0 + 8.0) / 16.0);
 if (abs(cell.x) > 1.0 || abs(cell.y) > 1.0 || !water_kind(cell_kind(cell))) return -1.0;
 return length(max(-side * off, vec2(0.0)));
}
vec3 water_blend(vec2 q, vec3 own, out float rapids) {
 vec2 corner = (floor((q + 8.0) / 16.0 + 0.5) * 16.0) - 8.0;
 vec2 off = q - corner;
 const float soft = 1.6;
 float nearest = 1e4;
 for (int k = 0; k < 4; k++) {
  float reach = water_reach(k, corner, off);
  if (reach >= 0.0) {
   nearest = min(nearest, reach);
  }
 }
 vec3 sum = vec3(0.0);
 float total = 0.0;
 rapids = 0.0;
 for (int k = 0; k < 4; k++) {
  float reach = water_reach(k, corner, off);
  if (reach < 0.0) continue;
  float w = 1.0 / (1.0 + pow((reach - nearest) / soft, 4.0));
  vec2 side = vec2(k % 2 == 0 ? -1.0 : 1.0, k < 2 ? -1.0 : 1.0);
  vec2 cell = floor((corner + side * 8.0 + 8.0) / 16.0);
  vec4 ground = cell_grounds[int(cell.y + 1.0) * 3 + int(cell.x + 1.0)];
  sum += srgb_in(ground.rgb) * w;
  rapids += cell_kind(cell) == 6 ? w : 0.0;
  total += w;
 }
 if (total <= 0.0) {
  rapids = terrain_type == 6 ? 1.0 : 0.0;
  return own;
 }
 rapids /= total;
 return sum / total;
}
const float EDGE_WANDER = 3.6;
float edge_noise(vec2 p) {
 vec2 i = floor(p);
 vec2 f = fract(p);
 f = f * f * (3.0 - 2.0 * f);
 ivec2 c = ivec2(i);
 return mix(mix(cell_hash(c), cell_hash(c + ivec2(1, 0)), f.x),
  mix(cell_hash(c + ivec2(0, 1)), cell_hash(c + ivec2(1, 1)), f.x), f.y);
}
float edge_reach(vec2 p) {
 float n = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + vec2(17.0, 5.0)) * 0.3;
 return EDGE_WANDER * smoothstep(0.18, 0.82, n);
}
const float FOOTPRINT_SWEEP = 4.0;
float footprint_reach(vec2 p) {
 return edge_reach(p) + FOOTPRINT_SWEEP * smoothstep(0.2, 0.8, edge_noise(p * 0.025 + vec2(-31.0, 11.0)));
}
float road_pick(vec4 v, int i) {
 return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}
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
const float ROAD_STYLE_BLEND = 4.5;
const float STREET_EDGE = 0.19;
const float STREET_EDGE_PIXELS = 1.5;
const float TRACK_FRINGE = 0.36;
const float TRACK_FRINGE_SWAY = 0.28;
const float WOBBLE_SHOULDER = 0.56;
const float WOBBLE_GRAIN = 0.19;
const float WOBBLE_REACH = 0.5 * (WOBBLE_SHOULDER + WOBBLE_GRAIN);
const float SEA_WANDER = 5.0;
float sea_cell(int dx, int dy) {
 if (dx == 0 && dy == 0) return open_sea;
 int k = (dy + 1) * 3 + (dx + 1);
 return k == 0 ? sea_ring_a.x : k == 1 ? sea_ring_a.y : k == 2 ? sea_ring_a.z : k == 3 ? sea_ring_a.w
  : k == 5 ? sea_ring_b.x : k == 6 ? sea_ring_b.y : k == 7 ? sea_ring_b.z : sea_ring_b.w;
}
float sea_share(vec2 real, vec2 p) {
 if (room_scale != vec2(1.0)) return open_sea;
 vec2 q = real + (vec2(noise(p * 0.09), noise(p * 0.09 + vec2(5.2, 1.3))) - 0.5) * SEA_WANDER;
 ivec2 way = ivec2(q.x >= 0.0 ? 1 : -1, q.y >= 0.0 ? 1 : -1);
 vec2 t = smoothstep(vec2(0.0), vec2(1.0), clamp(abs(q) / 16.0, vec2(0.0), vec2(1.0)));
 float sea = 0.0;
 float known = 0.0;
 float shallow = 0.0;
 for (int k = 0; k < 4; k++) {
  ivec2 c = ivec2(k % 2 == 1 ? way.x : 0, k >= 2 ? way.y : 0);
  float w = (k % 2 == 1 ? t.x : 1.0 - t.x) * (k >= 2 ? t.y : 1.0 - t.y);
  float code = sea_cell(c.x, c.y);
  if (code < -0.5) continue;
  known += w;
  sea += code > 0.5 && code < 1.5 ? w : 0.0;
  shallow += code > 1.5 ? w : 0.0;
 }
 float share = known > 0.0001 ? sea / known : open_sea;
 return share * clamp(1.0 - 2.0 * shallow, 0.0, 1.0);
}
bool floor_is_street() {
 return false;
}
vec4 a_=vec4(0.),b_=vec4(0.),kw_=vec4(0.);
uniform int mode_;
uniform int cut_mode_;
bool cut_ = false;
float open_=0.,mar_=100.;
float road_g_=0.,road_d_=0.,standing_=0.;
vec3 lay_full_=vec3(0.),lay_bare_=vec3(0.);
void fragment() {
 vec2 real = local_point * room_scale;
 vec2 p = map_origin + real;
 float wander = land_sides == vec4(0.0) ? 0.0 : land_round > 0.0 ? footprint_reach(p) : edge_reach(p);
 float to_land = 1e4;
 if (land_sides != vec4(0.0)) {
  vec2 from_west_north = (local_point + 8.0) * room_scale;
  vec2 from_east_south = (8.0 - local_point) * room_scale;
  vec4 from_side = vec4(from_west_north.x, from_west_north.y, from_east_south.x, from_east_south.y);
  for (int side = 0; side < 4; side++) {
   if (body_pick4(land_sides, side) > 0.5) {
    to_land = min(to_land, length(vec2(body_pick4(from_side, side), land_past(side, local_point))));
   }
  }
  if (land_round > 0.0) {
   for (int k = 0; k < 4; k++) {
    int sx = (k == 1 || k == 2) ? 2 : 0;
    int sy = k < 2 ? 1 : 3;
    if (body_pick4(land_sides, sx) > 0.5 && body_pick4(land_sides, sy) > 0.5 && body_pick4(from_side, sx) < land_round && body_pick4(from_side, sy) < land_round) {
     vec2 inside = vec2(land_round) - vec2(body_pick4(from_side, sx), body_pick4(from_side, sy));
     to_land = min(to_land, land_round - length(inside));
    }
   }
  }
  if (to_land < wander * ROAD_FRAY) {
   cut_ = true;
  }
 }
 const float pixel = 0.02;
 bool river = (terrain_type == 4 || terrain_type == 6);
 vec2 street_at = p;
 vec3 street_relief = vec3(0.0, 0.0, 0.6);
 bool blending = cell_blend;
 vec2 grid_point = world_grid ? real + grid_shift : local_point;
 bool blend_here = blending;
 if (blending && !river && !(terrain_type == 5)) {
  float soft = 0.3 + pixel * 1.5;
  blend_here = rect_count > 0 ? rects_reach(real, soft) : cells_reach(grid_point, soft);
 }
 vec2 warp = blend_here ? ground_warp(p) : vec2(0.0);
 float into_water = -100.0;
 float straight = 100.0;
 float soak = 0.0;
 if (blend_here && water_near) {
  straight = water_field(grid_point);
  into_water = water_field(grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, abs(straight)));
  soak = smoothstep(-2.0, 1.8, into_water + (road_noise(p * 0.16 + 7.0) - 0.5) * 2.4);
 }
 vec2 flow = water_flow_at(local_point, flow_north, flow_south);
 float pace = length(flow);
 vec2 along = pace > 0.001 ? flow / pace : vec2(0.0, 1.0);
 float still = 1.0 - smoothstep(0.12, 0.6, pace);
 float calm = 1.0 - smoothstep(0.25, 0.9, pace);
 float swift = smoothstep(1.05, 1.8, pace);
 vec3 own_colour = own_srgb;
 float own_wet = 0.0;
 vec3 ripple = vec3(0.5, 0.0, 0.0);
 float lines = 0.0;
 float channel = 0.0;
 vec4 streams = vec4(0.0);
 float funnel = 100.0;
 float stream_fade = 1.0;
 vec4 stream_shares = vec4(0.0);
 bool on_course = river && course != vec4(0.0) && blending && !world_grid && rect_count == 0;
 float pond = -100.0;
 vec3 own = own_colour;
 int own_kind = -1;
 if ((terrain_type == 5)) {
  int first = -1;
  int second = -1;
  int crossed = 0;
  for (int side = 0; side < 4; side++) {
   if (body_pick4(water_edges, side) <= 0.5) continue;
   crossed++;
   if (first < 0) {
    first = side;
   } else {
    second = side;
   }
  }
  if (crossed == 2 && (second - first) % 2 == 1) {
   vec2 round_about = local_point - side_middle(first) - side_middle(second);
   float round_on = clamp(atan(dot(round_about, -side_middle(first) / 8.0), dot(round_about, -side_middle(second) / 8.0)), 0.0, 1.5708) / 1.5708;
   float half_width = mix(stream_half_width(p, body_pick4(edge_kinds, first), marsh), stream_half_width(p, body_pick4(edge_kinds, second), marsh), round_on);
   vec2 turn = course_turn(local_point, p, first, second, true, true);
   half_width += turn.y * (turn.x > 0.0 ? STREAM_TURN_WIDEN : -STREAM_TURN_NARROW);
   channel = 1.0 - smoothstep(-0.45, 0.35, abs(turn.x) - half_width);
  } else {
   for (int side = 0; side < 4; side++) {
    if (body_pick4(water_edges, side) <= 0.5) continue;
    channel = max(channel, stream_channel(local_point, p, side, body_pick4(edge_kinds, side), marsh));
   }
   channel = max(channel, 1.0 - smoothstep(1.4, 2.4, length(local_point) + (noise(p * 0.5) - 0.5) * 1.5));
  }
  if (pool.x > 0.5) {
   pond = pool_margin(local_point, p);
   channel = max(channel, 1.0 - smoothstep(-0.45, 0.35, -pond));
  }
  own_kind = 5;
 } else if (river) {
  own = flat_[0];
  if (blending && !world_grid && rect_count == 0) {
   for (int side = 0; side < 4; side++) {
    vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    if (cell_kind(beyond) != 5) continue;
    float share = marsh_of(cell_grounds[int(beyond.y + 1.0) * 3 + int(beyond.x + 1.0)].a);
    vec2 over_side = local_point - beyond * 16.0;
    channel = max(channel, stream_channel(over_side, p, (side + 2) % 4, 2.0, share) * (1.0 - smoothstep(0.3, 0.9, share)));
    vec2 left = vec2(-beyond.y, beyond.x);
    int left_kind = cell_kind(left);
    int right_kind = cell_kind(-left);
    if (1.0 - smoothstep(0.3, 0.9, share) < 0.5 || (!on_course && (water_kind(left_kind) || water_kind(right_kind)
      || left_kind == 5 || right_kind == 5))) continue;
    streams = body_set4(streams, side, 1.0);
    stream_shares = body_set4(stream_shares, side, share);
    funnel = min(funnel, stream_margin(over_side, p, (side + 2) % 4, 2.0, share));
    float from_side = side == 0 ? local_point.x + 8.0 : side == 1 ? local_point.y + 8.0 : side == 2 ? 8.0 - local_point.x : 8.0 - local_point.y;
    stream_fade *= smoothstep(0.0, STREAM_BLEND, from_side);
   }
  }
 }
 vec3 ground;
 float pooled;
 float marshy = (terrain_type == 5) ? 1.0 : 0.0;
 float rocky;
 float margin = 100.0;
 float wobble = river ? noise(p * 0.28) : 0.0;
 if (river) {
  for (int side = 0; side < 4; side++) {
   float distance = side == 0 ? local_point.x + 8.0 : side == 1 ? local_point.y + 8.0 : side == 2 ? 8.0 - local_point.x : 8.0 - local_point.y;
   vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
   if (body_pick4(land_sides, side) > 0.5) {
    float past = land_past(side, local_point) / (side % 2 == 0 ? room_scale.y : room_scale.x);
    margin = min(margin, length(vec2(distance, past)) - wander - (0.55 + wobble * 0.6));
   } else if (body_pick4(water_edges, side) <= 0.5 && !(blending && cell_kind(beyond) >= 0)) {
    margin = min(margin, distance - (0.65 + wobble * 1.35));
   }
  }
  for (int k = 0; k < 4; k++) {
   if (body_pick4(quay_corners, k) > 0.5) {
    vec2 corner = vec2(k == 0 || k == 3 ? -8.0 : 8.0, k < 2 ? -8.0 : 8.0);
    margin = min(margin, length(local_point - corner) - (0.65 + wobble * 1.35));
   }
  }
 }
 if (river && blending) {
  marshy = marsh_near(grid_point + warp * SHORE_WARP);
  vec2 bent = grid_point + warp * SHORE_WARP * smoothstep(0.0, SHORE_EASE, abs(straight));
  float shore = streams != vec4(0.0) ? water_field_through(bent, streams) : into_water;
  float shore_margin = shore - mix(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy);
  if (world_grid || room_scale == vec2(1.0)) {
   float keep_off = shore - mix(1.65 + wobble * 0.5, BANK_LEAST + wobble * 0.3, marshy);
   shore_margin = smooth_min(water_shore(bent, streams) - mix(0.15 + wobble * 1.35, 0.1 + wobble * 0.5, marshy), keep_off, SHORE_ROUND);
  }
  if (pool.x > 0.5) {
   margin = min(margin, pool_margin(local_point, p));
  } else if (!on_course) {
   margin = min(margin, shore_margin);
  }
  if (on_course) {
   float rapids_here = 0.0;
   water_blend(grid_point + warp, ground_color.rgb, rapids_here);
   float half_width = mix(RIVER_NARROW, RIVER_WIDE, noise(p * 0.07 + 31.0)) * mix(1.0, RAPIDS_NARROW, rapids_here);
   vec4 from_side = vec4(local_point.x + 8.0, local_point.y + 8.0, 8.0 - local_point.x, 8.0 - local_point.y);
   int first = -1;
   int second = -1;
   int crossed = 0;
   for (int side = 0; side < 4; side++) {
    if (body_pick4(course, side) < 0.5) continue;
    crossed++;
    if (first < 0) {
     first = side;
    } else if (second < 0) {
     second = side;
    }
    if (body_pick4(streams, side) > 0.5) {
     half_width = mix(stream_half_width(p, 2.0, body_pick4(stream_shares, side)), half_width, smoothstep(0.0, COURSE_TAPER, body_pick4(from_side, side)));
    } else if (cell_kind(side_middle(side) / 8.0) == 5) {
     half_width = mix(MARSH_END, half_width, smoothstep(0.0, COURSE_TAPER, body_pick4(from_side, side)));
    }
   }
   float reach = -100.0;
   if (crossed == 2 && (second - first) % 2 == 1) {
    vec2 turn = course_turn(local_point, p, first, second, body_pick4(streams, first) > 0.5, body_pick4(streams, second) > 0.5);
    reach = half_width + turn.y * (turn.x > 0.0 ? TURN_WIDEN : -TURN_NARROW) - abs(turn.x);
   } else {
    for (int side = 0; side < 4; side++) {
     if (body_pick4(course, side) > 0.5) {
      reach = max(reach, half_width - course_arm(local_point, p, side, body_pick4(streams, side) > 0.5));
     }
    }
    if (crossed == 1) {
     reach = max(reach, half_width + 1.0 - length(local_point));
    }
   }
   if (streams != vec4(0.0)) {
    channel = 1.0 - smoothstep(-0.45, 0.35, -reach);
   }
   for (int side = 0; side < 4; side++) {
    vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    if (body_pick4(course, side) > 1.5 && water_kind(cell_kind(beyond))) {
     float mouth = shore_margin - MOUTH_FADE * smoothstep(0.0, MOUTH_REACH, body_pick4(from_side, side));
     reach = smooth_max(reach, mouth, 0.001 + 1.5 * smoothstep(0.0, 3.0, body_pick4(from_side, side)));
    } else if (body_pick4(course, side) > 1.5 && cell_kind(beyond) == 5 && body_pick4(streams, side) < 0.5) {
     float cut = body_pick4(from_side, side) - mix(1.65 + wobble * 1.35, BANK_LEAST + wobble * 0.5, marshy);
     float soften = max(2.0 - abs(reach - cut), 0.0) * 0.5;
     reach = min(reach, cut) - soften * soften * 0.5;
    }
   }
   margin = min(margin, reach);
  } else {
   margin = min(margin, funnel);
  }
 }
 if (river && !blending && land_cells != 0 && !world_grid && room_scale == vec2(1.0)) {
  margin = min(margin, water_shore(local_point, vec4(0.0)) - (0.15 + wobble * 1.35));
 }
 ground = land_blend(p, street_at, blend_here && (!river || margin < 0.2 || into_water < 3.4), (rect_count > 0 ? real : grid_point) + warp,
  rect_count > 0, own_kind, own_colour, own, own_wet, street_relief, soak, channel, flow, along, still, ripple, lines, pixel, pooled, rocky);
 if (!(kq_.x + kq_.y + kq_.z + kq_.w > 0.0) && group_ == 0) kq_.x = own_kind < 0 ? 0.0 : 1.0;
 if (!(two_w_ > 0.0)) { two_ = ground; two_w_ = 1.0; }
 vec3 bare_ground_ = two_ / two_w_; float other_ = kq_.y / max(kq_.x + kq_.y, 0.001);
 bool own_stream = (terrain_type == 5) && marsh <= STREAM_SHARE && blending;
 if (own_stream || (river && blending && channel > 0.001)) {
  float stream_wet = smoothstep(0.38, 0.62, channel);
  ground = mix(ground, ground * vec3(0.62, 0.58, 0.5), smoothstep(-1.8, -0.2, pond) * 0.55);
  float bed_cover = own_stream && (floor_kind == 8 || floor_kind == 10) && floor_kind == 10 ? smoothstep(0.06, 0.62, channel) : stream_wet;
  if (bed_cover > 0.001) {
   if (river) {
    ripple = flowing(p, flow, 1.3, 1.8, TIME);
    lines = streaks(p, flow, along, TIME) * (1.0 - still);
   }
   ground = mix(ground, bed_flat_(), bed_cover); bed_share_ = bed_cover;
   pooled = max(pooled, stream_wet);
  }
  if (own_stream) {
   own_wet = stream_wet;
  }
 }
 vec3 land_normal = vec3(0.0, 1.0, 0.0);
 float slope_here = slope;
 float relief_here = relief;
 if ((river || bank_lit) && blending) {
  vec4 from_side = vec4(local_point.x + 8.0, local_point.y + 8.0, 8.0 - local_point.x, 8.0 - local_point.y);
  vec4 banked = vec4(0.0);
  for (int side = 0; side < 4; side++) {
   vec2 beyond = side == 0 ? vec2(-1.0, 0.0) : side == 1 ? vec2(0.0, -1.0) : side == 2 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
   int across = cell_kind(beyond);
   banked = body_set4(banked, side, across >= 0 && !water_kind(across) && (river || across != 5) ? 1.0 : 0.0);
  }
  vec4 fade = (vec4(1.0) - smoothstep(vec4(0.0), vec4(3.2), from_side)) * banked;
  if (on_course) {
   fade = max(fade, vec4(1.0 - smoothstep(-1.5, 0.5, margin)) * banked);
  }
  vec4 share = fade;
  for (int side = 0; side < 4; side++) {
   for (int turn = 1; turn < 4; turn += 2) {
    int next = (side + turn) % 4;
    if (body_pick4(banked, next) > 0.5) {
     share = body_set4(share, side, body_pick4(share, side) * body_pick4(from_side, next) / max(body_pick4(from_side, next) + body_pick4(from_side, side), 0.0001));
    }
   }
  }
  vec4 rising = vec4(0.0);
  float shaded = 0.0;
  float taken = 0.0;
  for (int side = 0; side < 4; side++) {
   if (body_pick4(share, side) <= 0.0) continue;
   rising = body_set4(rising, side, bank_along(side, local_point, bank_slopes, bank_slope_ends[0], bank_slope_ends[1]) * body_pick4(share, side));
   shaded += bank_along(side, local_point, bank_shades, bank_shade_ends[0], bank_shade_ends[1]) * body_pick4(share, side);
   taken += body_pick4(share, side);
  }
  if (taken > 0.0) {
   relief_here = mix(relief, shaded / taken, min(taken, 1.0));
   vec3 tilted = normalize(vec3(rising.x - rising.z, 1.0, rising.y - rising.w));
   land_normal = normalize(mix(vec3(0.0, 1.0, 0.0), tilted, min(taken, 1.0)));
   slope_here = max(slope, 1.0 - tilted.y);
  }
 }
 if (true) {
  float steep = slope_here > 0.01 ? smoothstep(0.07, 0.36, slope_here + (noise(p * 0.9) - 0.5) * 0.12) : 0.0;
  vec3 bare = steep > 0.0 ? mix(vec3(0.115, 0.100, 0.078), vec3(0.150, 0.142, 0.122), noise(p * 1.6)) : vec3(0.0);
  ground = mix(ground, mix(bare, ground * 0.9, rocky), steep * 0.4);
  ground *= 1.0 + clamp(relief_here, 0.0, 4.0) * 0.05;
  ground = mix(ground, ground * vec3(1.03, 1.0, 0.94), smoothstep(0.8, 2.6, relief_here) * 0.5);
  vec3 world_normal = land_normal;
  ground *= slope_light(world_normal);
 }
 float water_cover = 0.0; pooled = 0.0;
 vec2 water_slope = vec2(0.0);
 float foam = 0.0;
 float icing = 0.0;
 float sea = 0.0;
 if (river) {
  float rapids = terrain_type == 6 ? 1.0 : 0.0;
  vec3 tint = blending ? water_blend(grid_point + warp, colour_srgb, rapids) : colour_srgb;
  vec3 swell = flowing(p, flow, 0.55, 2.6, TIME);
  vec3 chop = flowing(p + vec2(3.1, 8.7), flow * 1.25, 1.7, 1.5, TIME + 0.7);
  float clear = (floor_kind == 8 || floor_kind == 10) ? 1.0 : 0.0;
  float depth = smoothstep(0.0, mix(mix(3.4, 5.5, marshy), BED_CLEAR_REACH, clear), margin);
  vec3 bed = mix(vec3(0.25, 0.24, 0.185), vec3(0.32, 0.30, 0.235), noise(p * 0.62));
  if ((floor_kind == 8 || floor_kind == 10)) {
   bed = bed_floor(p, pixel);
  }
  vec3 deep = tint * vec3(0.50, 0.58, 0.61);
  vec3 shallow = mix(mix(bed, tint, mix(0.55, bed_tint(), clear)), peat_water(p, swell), marshy);
  if (open_sea > 0.5 || any(equal(sea_ring_a, vec4(1.0))) || any(equal(sea_ring_b, vec4(1.0)))) {
   sea = sea_share(real, p);
  }
  if (sea > 0.001) {
   vec3 sea_tone = srgb_in(sea_color) * mix(0.92, 1.06, sea_noise_at(sea_xz / 23.0 + vec2(0.0, TIME * 0.01)).r);
   sea_tone *= mix(0.94, 1.04, sea_noise_at(sea_xz / 3.1).a);
   vec2 sea_wave = sea_waves(sea_xz, TIME, SEA_CALM);
   sea_tone = mix(sea_tone * sea_wave.x, SEA_CAP, sea_wave.y);
   deep = mix(deep, sea_tone, sea);
  }
  vec3 water = mix(shallow, deep, depth);
  water *= mix(0.94 + (swell.x - 0.5) * 0.14 + (chop.x - 0.5) * 0.05, 1.0, sea);
  float seam = mix(0.15, 0.0, still) + 0.2 * swift;
  if (seam > 0.0 || rapids > 0.0) {
   lines = streaks(p, flow, along, TIME);
   foam = smoothstep(0.58 - 0.05 * swift, 0.7 - 0.03 * swift, lines) * seam;
   foam = max(foam, smoothstep(0.6, 0.72, lines + (chop.x - 0.5) * 0.3) * 0.4 * swift * (1.0 - rapids));
  }
  foam *= 1.0 - sea;
  if (rapids > 0.001) {
   vec3 churn = flowing(p * 0.8 + vec2(11.0, 3.0), flow * 1.1, 0.9, 1.1, TIME);
   float torn = smoothstep(0.5, 0.62, lines + (churn.x - 0.5) * 0.35);
   float crest = smoothstep(0.6, 0.95, sin(dot(p, along) * 1.7 + churn.x * 6.0) * 0.5 + 0.5);
   foam = max(foam, torn * 0.8 * rapids);
   foam = max(foam, crest * smoothstep(0.4, 0.7, churn.x) * 0.55 * rapids);
  }
  float lap = exp(-pow((margin - 0.35) * 3.0, 2.0)) * (0.3 + rapids * 0.4) * (1.0 - marshy);
  foam = clamp(max(foam, lap), 0.0, 1.0) * (1.0 - icing);
  water = mix(water, vec3(0.53, 0.57, 0.57) * water_light, foam * 0.85);
  vec3 mud = ground * vec3(0.58, 0.54, 0.47) ;
  vec3 bank_color = mix(ground, mud, smoothstep(-1.1, -0.1, margin) * (1.0 - marshy * 0.85) * stream_fade);
  if ((floor_kind == 8 || floor_kind == 10) && floor_kind == 10) {
   float gravel_edge = smoothstep(-0.95, -0.12, margin) * stream_fade * (1.0 - marshy);
   bank_color = mix(bank_color, bed, gravel_edge);
  }
  float open = smoothstep(-0.25, 0.15, margin) * stream_fade;
  ground = mix(bank_color, bed_flat_(), open); bed_share_ = mix(bed_share_, 1.0, open); open_=open; mar_=margin;
  water_cover = 0.0;
  float strength = mix(0.07, 0.04, still) * mix(1.0, 0.7, calm) + swift * 0.03 + rapids * 0.12;
  water_slope = (swell.yz + chop.yz * 0.35) * strength * open * (1.0 - icing) * (1.0 - sea);
  if (pooled * (1.0 - open) > 0.001) {
   water_slope += flowing(p, flow, 1.3, 1.8, TIME).yz * 0.05 * (1.0 - open) * pooled * (1.0 - icing);
  }
 } else if ((terrain_type == 5)) {
  mar_ = (own_wet - 0.5) * 1.667 - 0.05;
  foam = smoothstep(0.6, 0.7, lines) * (1.0 - marsh) * 0.25 * own_wet;
  water_slope = ripple.yz * 0.05 * own_wet * (1.0 - icing);
 }
 float nearest = 100.0;
 float style = 0.0;
 float across = 0.0;
 float arm_width = 0.0;
 float ruts = 1.0;
 if (road_widths != vec4(0.0)) {
  nearest = road_line_field(real, p, map_origin, 8.0 * room_scale, road_widths, edge_widths, road_styles, road_offsets,
   pixel, across, arm_width, style, ruts);
 }
 float partner_style = style;
 float partner_share = 0.0;
 bool partners = false;
 for (int side = 0; side < 4; side++) {
  partners = partners || (body_pick4(road_widths, side) > 0.0 && body_pick4(road_partner_styles, side) >= -0.5 && body_pick4(road_partner_styles, side) != body_pick4(road_styles, side));
 }
 if (partners && nearest < 1.0) {
  vec2 extent = 8.0 * room_scale;
  vec4 from_side = vec4(real.x + extent.x, real.y + extent.y, extent.x - real.x, extent.y - real.y);
  float in_from = ROAD_STYLE_BLEND;
  for (int side = 0; side < 4; side++) {
   if (body_pick4(road_widths, side) <= 0.0 || body_pick4(road_partner_styles, side) < -0.5 || body_pick4(road_partner_styles, side) == body_pick4(road_styles, side)) {
    continue;
   }
   float side_extent = side % 2 == 0 ? extent.x : extent.y;
   float line = road_line_bend(body_pick4(road_offsets, side), side_extent, body_pick4(road_widths, side), side_extent - body_pick4(from_side, side));
   float off = abs((side % 2 == 0 ? real.y : real.x) - line);
   if (off < max(body_pick4(road_widths, side), body_pick4(edge_widths, side)) * 0.5 + 1.6 && body_pick4(from_side, side) < in_from) {
    in_from = body_pick4(from_side, side);
    partner_style = body_pick4(road_partner_styles, side);
   }
  }
  if ((style > 2.5) != (partner_style > 2.5)) {
   if (style > 2.5) {
    float lip = 0.35 + 1.45 * road_noise(p * 0.92);
    partner_share = 1.0 - smoothstep(0.0, lip + 0.85, in_from);
    nearest += (road_line_ragged(p, partner_style, pixel) - road_line_ragged(p, style, pixel)) * partner_share;
   }
  } else {
   partner_share = 0.5 * (1.0 - smoothstep(0.0, ROAD_STYLE_BLEND, in_from));
  }
 }
 float shoulder = 0.0;
 float edge_wobble = 0.0;
 if (false || nearest < max(STREET_EDGE + STREET_EDGE_PIXELS * pixel, TRACK_FRINGE + 0.5 * TRACK_FRINGE_SWAY + pixel) + WOBBLE_REACH) {
  shoulder = road_fbm(p * 1.6, pixel) - 0.5;
  edge_wobble = shoulder * WOBBLE_SHOULDER + (noise(p * 4.2) - 0.5) * WOBBLE_GRAIN;
 }
 float street_edge = 1.0 - smoothstep(-0.2, STREET_EDGE + pixel * STREET_EDGE_PIXELS, nearest + edge_wobble);
 float fringe = TRACK_FRINGE + shoulder * TRACK_FRINGE_SWAY;
 float track_edge = 1.0 - smoothstep(-fringe, fringe + pixel, nearest + edge_wobble);
 float road = style > 2.5 ? street_edge : track_edge;
 if (partner_share > 0.0) {
  road = mix(road, partner_style > 2.5 ? street_edge : track_edge, partner_share);
 }
 if (to_land < wander && road < 0.5) {
  cut_ = true;
 }
 float road_water = 0.0;
 vec3 surface = vec3(0.0);
 vec3 road_relief = vec3(0.0, 0.0, 0.6);
 if (road > 0.0) {
  int passes = partner_share > 0.0 ? 2 : 1;
  for (int pass = 0; pass < passes; pass++) {
   float pass_style = pass == 0 ? style : partner_style; float pass_water = 0.0; own_ground_ = 0.0;
   float portion = passes < 2 ? 1.0 : pass == 0 ? 1.0 - partner_share : partner_share;
   vec3 factor = vec3(1.0); bool second = abs(pass_style - style_c_) > 0.25 && has_d_ > 0.5;
   bool street_ = pass_style > 2.5 && floor_is_street();
   if (!street_ && pass_style <= 2.5) factor = track(p, pass_style, arm_width, across, nearest, ruts, ground, pixel, pass_water);
   float real_ = street_ ? 0.0 : portion * road; vec3 stuff = flat_[second ? 3 : 2];
   road_g_ += real_; if (second) road_d_ += real_; standing_ += pass_water * real_;
   lay_full_ += mix(stuff * factor, ground, own_ground_) * real_; lay_bare_ += stuff * real_;
  }
 }
 /*out*/ { kq_ *= 1.0 - bed_share_; two_ *= 1.0 - bed_share_; two_w_ *= 1.0 - bed_share_; int g_ = slot_of_[25] - group_ * 4; if (g_ >= 0 && g_ < 4) kq_[g_] += bed_share_;
  int bs_ = slot_of_[25]; if (bs_ >= 0 && (bs_ < 2 || (bs_ == 2 && third_ > 0.5) || (bs_ == 3 && fourth_ > 0.5))) { two_ += (bs_ < 2 ? flat_[bs_] : flat_ground_[25]) * bed_share_; two_w_ += bed_share_; } if (two_w_ > 0.001) bare_ground_ = two_ / two_w_; other_ = kq_.y / max(kq_.x + kq_.y, 0.001); }
 float t3_ = kq_.z * third_; float t4_ = kq_.w * fourth_; float ks_ = max(kq_.x + kq_.y + t3_ + t4_, 0.001); if (mode_ != 0) { t3_ = 0.0; t4_ = 0.0; }
 float more_ = (1.0 - road_g_) * (t3_ + t4_) / ks_; float second_ = road_d_ + (1.0 - road_g_) * (fourth_ > 0.5 && third_ > 0.5 ? t4_ : third_ > 0.5 && style_c_ >= 0.0 ? t3_ : 0.0) / ks_; float g_all_ = road_g_ + more_;
 vec3 full_ = ground * (1.0 - road_g_) + lay_full_; vec3 bare_ = bare_ground_ * (1.0 - road_g_) + lay_bare_;
 a_ = mode_ == 0 ? vec4(other_, g_all_, second_ / max(g_all_, 0.001), cut_mode_ != 0 ? (cut_ ? 0.0 : 1.0) : mar_) : kq_;
 b_ = vec4(road_g_ == 0.0 && ground == bare_ground_ ? vec3(1.0) : full_ / max(bare_, vec3(0.004)), standing_);
}
layout(location=0) out vec4 o0;
layout(location=1) out vec4 o1;
void main() {
 local_point = in_local_point;
 colour_srgb = in_colour_srgb;
 same_grounds = in_same_grounds;
 own_srgb = in_own_srgb;
 sea_xz = in_sea_xz;
 fragment();
 o0 = a_;
 o1 = b_;
}
