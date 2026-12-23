#version 450
uniform vec3 flat_[4];
uniform float style_c_, has_d_, third_, fourth_;
#define TIME 100.0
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
vec2 water_flow_at(vec2 local, vec4 north_corners, vec4 south_corners) {
 vec2 t = clamp((local + 8.0) / 16.0, vec2(0.0), vec2(1.0));
 vec2 north = mix(north_corners.xy, north_corners.zw, t.x);
 vec2 south = mix(south_corners.xy, south_corners.zw, t.x);
 return mix(north, south, t.y);
}
uniform sampler2D sea_noise ;
vec4 stones_noise(vec2 uv) {
 return textureLod(sea_noise, fract(uv), 0.0);
}
const int ROAD_STONES_NONE = 0;
const int ROAD_STONES_FLAGS = 1;
const int ROAD_STONES_COBBLES = 2;
const int ROAD_STONES_LONG_SETTS = 3;
const int ROAD_STONES_RANDOM_FLAGS = 4;
const int ROAD_STONES_GRAVEL = 5;
const int ROAD_STONES_ROCKS = 6;
const int ROAD_STONES_FIELD = 7;
const int ROAD_STONES_STREET_FLAGS = 8;
const float STREET_FLAG_RATIO = 0.58;
const vec3 STREET_FLAGS_SRGB = vec3(0.455, 0.442, 0.41);
const vec3 STREET_SETTS_SRGB = vec3(0.45, 0.437, 0.405);
vec3 street_stone_srgb(int kind) {
 return kind == ROAD_STONES_COBBLES ? STREET_SETTS_SRGB : STREET_FLAGS_SRGB;
}
const vec3 STREET_STONE_WEAR = vec3(0.18, 0.08, 0.008);
float street_mottle(vec2 xz) {
 return 0.9 + stones_noise(xz / 9.0 + vec2(0.29, 0.61)).r * 0.2;
}
bool road_stones_flags(int kind) {
 return kind == ROAD_STONES_FLAGS || kind == ROAD_STONES_STREET_FLAGS;
}
float road_stone_unit(int kind) {
 return kind == ROAD_STONES_STREET_FLAGS ? STREET_FLAG_RATIO : 1.0;
}
bool road_stones_in_courses(int kind) {
 return road_stones_flags(kind) || kind == ROAD_STONES_COBBLES || kind == ROAD_STONES_LONG_SETTS;
}
bool road_stones_domed(int kind) {
 return kind == ROAD_STONES_COBBLES || kind == ROAD_STONES_LONG_SETTS || kind == ROAD_STONES_GRAVEL || kind == ROAD_STONES_ROCKS
  || kind == ROAD_STONES_FIELD;
}
bool road_stones_bedded(int kind) {
 return kind == ROAD_STONES_GRAVEL || kind == ROAD_STONES_ROCKS || kind == ROAD_STONES_FIELD;
}
vec2 road_stone_size(int kind) {
 return kind == ROAD_STONES_COBBLES ? vec2(0.25, 0.2)
  : kind == ROAD_STONES_LONG_SETTS ? vec2(0.42, 0.17)
  : kind == ROAD_STONES_RANDOM_FLAGS ? vec2(0.52)
  : kind == ROAD_STONES_GRAVEL ? vec2(0.085)
  : kind == ROAD_STONES_ROCKS ? vec2(0.42)
  : kind == ROAD_STONES_FIELD ? vec2(0.27) : vec2(0.64, 0.46) * road_stone_unit(kind);
}
float road_stone_scale(int kind) {
 return road_stone_size(kind).y;
}
float road_stone_depth(int kind) {
 return kind == ROAD_STONES_COBBLES ? 0.072
  : kind == ROAD_STONES_LONG_SETTS ? 0.065
  : kind == ROAD_STONES_GRAVEL ? 0.03
  : kind == ROAD_STONES_ROCKS ? 0.12
  : kind == ROAD_STONES_FIELD ? 0.075 : 0.06 * road_stone_unit(kind);
}
float road_course_y(vec2 xz, float course) {
 vec2 grid = xz / (course * vec2(4.5, 1.0));
 vec2 f = fract(grid);
 vec4 corners = lattice_hash(ivec2(floor(grid)));
 vec2 offsets = mix(corners.xz, corners.yw, smoothstep(0.0, 1.0, f.x));
 return xz.y + course * 0.42 * (mix(offsets.x, offsets.y, f.y) - 0.5);
}
float road_joint_shift(int col, int row) {
 return (cell_hash(ivec2(col, row) + ivec2(3307, 811)) - 0.5) * 0.5;
}
ivec2 road_stone_scatter(vec2 xz, float cell, out vec2 p, out float edge) {
 vec2 g = xz / cell;
 vec2 cell0 = floor(g);
 vec2 f = g - cell0;
 ivec2 b = ivec2(cell0);
 float d1 = 1e9;
 float d2 = 1e9;
 ivec2 best = b;
 vec2 o1 = vec2(0.5);
 for (int j = -1; j <= 1; j++) {
  for (int i = -1; i <= 1; i++) {
   ivec2 c = b + ivec2(i, j);
   vec2 o = vec2(float(i), float(j)) + 0.12 + 0.76 * vec2(cell_hash(c + ivec2(17, 31)), cell_hash(c + ivec2(59, 7)));
   vec2 r = o - f;
   float d = dot(r, r);
   if (d < d1) {
    d2 = d1;
    d1 = d;
    best = c;
    o1 = o;
   } else if (d < d2) {
    d2 = d;
   }
  }
 }
 p = (f - o1) * cell;
 edge = (sqrt(d2) - sqrt(d1)) * 0.5 * cell;
 return best;
}
vec2 road_field_point(vec2 xz) {
 return xz + (stones_noise(xz / 16.0 + vec2(0.43, 0.27)).rb - 0.5) * 0.14;
}
ivec2 road_stone_cell(vec2 xz, int kind, out float len, out vec2 p) {
 vec2 size = road_stone_size(kind);
 if (!road_stones_in_courses(kind)) {
  float edge;
  len = size.x;
  return road_stone_scatter(kind == ROAD_STONES_FIELD ? road_field_point(xz) : xz, size.x, p, edge);
 }
 float cy = road_course_y(xz, size.y);
 float row = floor(cy / size.y);
 float rh = cell_hash(ivec2(int(row), 7919));
 len = size.x * (road_stones_flags(kind) ? mix(0.72, 1.32, rh) : mix(0.82, 1.2, rh));
 float along = xz.x + cell_hash(ivec2(int(row), 104729)) * len;
 float col = floor(along / len);
 float f = along / len - col;
 if (f < road_joint_shift(int(col), int(row))) {
  col -= 1.0;
 } else if (f >= 1.0 + road_joint_shift(int(col) + 1, int(row))) {
  col += 1.0;
 }
 float from = col + road_joint_shift(int(col), int(row));
 float to = col + 1.0 + road_joint_shift(int(col) + 1, int(row));
 p = vec2(along - (from + to) * 0.5 * len, cy - (row + 0.5) * size.y);
 len *= to - from;
 return ivec2(int(col), int(row));
}
struct RoadStone {
 float h;
 float stone;
 float crack;
 vec3 hash;
 float edge;
 float foot;
};
RoadStone road_stone_at(vec2 xz, int lay, vec3 wear, float world_pixel) {
 RoadStone r;
 float unit = road_stone_unit(lay);
 int kind = lay == ROAD_STONES_STREET_FLAGS ? ROAD_STONES_FLAGS : lay;
 float pixel = world_pixel / unit;
 vec2 size = road_stone_size(kind);
 bool courses = road_stones_in_courses(kind);
 bool domed = road_stones_domed(kind);
 float joint = courses ? (kind == ROAD_STONES_FLAGS ? 0.021 : 0.016) : 0.03;
 float aa = max(pixel, 0.002) * 0.7;
 float sd;
 vec2 p;
 vec2 b;
 ivec2 id;
 float fill = 0.1;
 if (courses) {
  float len;
  id = road_stone_cell(xz, lay, len, p);
  p /= unit;
  len /= unit;
  float hs = cell_hash(id + ivec2(4049, 2711));
  if (kind == ROAD_STONES_FLAGS && len > size.y * 1.35 && hs < 0.4) {
   float cut = (fract(hs * 13.7) - 0.5) * (len - size.y);
   bool left = p.x < cut;
   float l2 = left ? (cut + len * 0.5) : (len * 0.5 - cut);
   p.x -= left ? (cut - l2 * 0.5) : (cut + l2 * 0.5);
   len = l2;
   id = ivec2(id.x * 2 + (left ? 0 : 1), id.y + 50000);
  }
  float h1c = cell_hash(id + ivec2(3571, 0));
  float h2c = cell_hash(id + ivec2(0, 6151));
  vec2 half_cell = vec2(len, size.y) * 0.5;
  vec2 fit = vec2(h1c, h2c);
  b = half_cell - joint * (0.55 + fit * 0.48);
  p -= joint * ((fit.yx - 0.5) * 0.58 + (fract(fit * 13.7) - 0.5) * 0.74 * p.yx / half_cell.yx);
  float round_r = min((kind == ROAD_STONES_FLAGS ? 0.048 : 0.055) * mix(0.6, 1.6, fract(hs * 7.31)), min(b.x, b.y) * 0.9);
  vec2 q = abs(p) - b + round_r;
  sd = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - round_r;
 } else {
  float edge;
  id = road_stone_scatter(kind == ROAD_STONES_FIELD ? road_field_point(xz) : xz, size.x, p, edge);
  float h0s = cell_hash(id + ivec2(811, 97));
  if (kind == ROAD_STONES_FIELD) {
   sd = mix(0.035, 0.09, fract(h0s * 7.3)) * 0.5 - edge;
   b = vec2(max(length(p) - sd, 0.01));
   fill = 0.12;
  } else if (kind == ROAD_STONES_RANDOM_FLAGS) {
   sd = joint * 0.5 - edge;
   b = vec2(size.x * 0.45);
  } else {
   float a = h0s * 3.14159;
   vec2 u = vec2(cos(a), sin(a));
   vec2 pr = vec2(dot(p, u), dot(p, vec2(-u.y, u.x)));
   float rad = size.x * (kind == ROAD_STONES_ROCKS ? mix(0.2, 0.44, fract(h0s * 5.1)) : mix(0.26, 0.47, fract(h0s * 5.1)));
   b = rad * vec2(1.0, mix(0.6, 0.95, fract(h0s * 9.7)));
   vec2 pn0 = pr / b;
   float blocky = kind == ROAD_STONES_ROCKS ? 0.45 : 0.15;
   float shape = mix(length(pn0), max(abs(pn0.x), abs(pn0.y)) * 1.08, blocky);
   sd = max((shape - 1.0) * min(b.x, b.y), -edge + joint * 0.3);
   p = pr;
   if (kind == ROAD_STONES_ROCKS && fract(h0s * 3.3) > 0.55) {
    sd = 1.0;
   }
   fill = kind == ROAD_STONES_ROCKS ? 0.34 : 0.3;
  }
 }
 float h0 = cell_hash(id);
 float h1 = cell_hash(id + ivec2(3571, 0));
 float h2 = cell_hash(id + ivec2(0, 6151));
 r.hash = vec3(h0, h1, h2);
 if (courses) {
  vec2 corner = vec2(fract(h1 * 5.3) < 0.5 ? -1.0 : 1.0, fract(h2 * 3.7) < 0.5 ? -1.0 : 1.0);
  if (fract(h0 * 11.3) < (kind == ROAD_STONES_FLAGS ? 0.45 : 0.25) && dot(sign(p + 1e-6), corner) > 1.5) {
   float chip = mix(0.04, 0.12, fract(h2 * 17.1)) * (kind == ROAD_STONES_FLAGS ? 1.0 : 0.6);
   sd = max(sd, (abs(p.x) + abs(p.y) - (b.x + b.y - chip)) * 0.7071);
  }
 }
 vec4 rubble = stones_noise(xz / 0.9 + vec2(0.31, 0.77));
 sd += (rubble.g - 0.5) * (kind == ROAD_STONES_GRAVEL ? 0.008 : (domed ? 0.018 : 0.026));
 float face = smoothstep(-aa, aa, -sd);
 vec2 pn = p / max(b, vec2(0.01));
 float top = mix(0.72, 1.0, h2);
 if (kind == ROAD_STONES_FIELD) {
  float out_r = clamp(length(p) / b.x, 0.0, 1.0);
  top *= sqrt(max(1.0 - out_r * out_r * out_r, 0.0)) * 0.8 + 0.2;
 } else if (domed) {
  top *= 1.0 - (kind == ROAD_STONES_GRAVEL || kind == ROAD_STONES_ROCKS ? 0.45 : 0.42) * min(dot(pn, pn), 1.4);
 } else {
  top += dot(pn, vec2(h1, h0) - 0.5) * 0.18 - 0.08 * dot(pn, pn);
 }
 top -= stones_noise(xz / 1.3 + vec2(0.53, 0.19)).b * 0.12;
 float wear_r = (domed ? 0.07 : 0.05) * mix(0.7, 1.4, h1) * (kind == ROAD_STONES_GRAVEL ? 0.4 : (kind == ROAD_STONES_FIELD ? 1.3 : 1.0));
 if (courses) {
  wear_r *= mix(0.53, 0.92, h0);
 }
 r.edge = smoothstep(0.0, wear_r, -sd);
 fill += 0.08 * h1;
 if (road_stones_bedded(kind)) {
  fill += (stones_noise(xz / 0.6 + vec2(0.17, 0.83)).r - 0.5) * 0.14;
 }
 float h = mix(fill, top, face * mix(0.35, 1.0, sqrt(r.edge)));
 r.crack = 0.0;
 if (h1 < wear.y && (kind == ROAD_STONES_FLAGS || kind == ROAD_STONES_RANDOM_FLAGS)) {
  float a = h2 * 3.14159;
  vec2 n = vec2(cos(a), sin(a));
  float dl = abs(dot(p - (vec2(h0, h1) - 0.5) * b, n) + (stones_noise(xz / 0.5).r - 0.5) * 0.03);
  r.crack = (1.0 - smoothstep(0.005, 0.005 + aa * 1.5, dl)) * face * r.edge;
  h -= r.crack * 0.35;
 }
 if (kind != ROAD_STONES_GRAVEL && fract(h0 * 29.7) < wear.z * (kind == ROAD_STONES_FIELD ? 0.5 : 1.0)) {
  if (courses) {
   float detail = 1.0 - smoothstep(0.012, 0.06, pixel);
   vec2 fracture = vec2(h1 < 0.5 ? -1.0 : 1.0, h2 < 0.5 ? -1.0 : 1.0);
   float lip = smoothstep(0.16, 0.78, dot(pn, fracture) + (rubble.r - 0.5) * 1.6);
   float chips = mix(0.21, smoothstep(0.63, 0.82, rubble.a), detail);
   float silt = mix(0.5, rubble.b, detail);
   float fragments = r.edge * max(lip, chips * (0.52 + silt * 0.34));
   h = fill + r.edge * (0.06 + 0.11 * silt) + fragments * 0.41;
   face = fragments;
   r.crack = 0.0;
  } else {
   face = 0.0;
   h = fill * 0.8;
  }
 }
 r.foot = (1.0 - smoothstep(0.0, 0.05, sd)) * (1.0 - face);
 r.stone = face;
 r.h = h;
 return r;
}
const int ROAD_STONE_TAPS = 6;
float road_stone_height(vec2 xz, int kind, vec3 wear, float pixel) {
 return road_stone_at(xz, kind, wear, pixel).h;
}
vec4 road_stones_look(vec2 xz, int kind, vec3 wear, float pixel, out vec2 slope) {
 slope = vec2(0.0);
 if (kind == ROAD_STONES_NONE) {
  return vec4(1.0, 1.0, 1.0, 0.5);
 }
 float scale = road_stone_scale(kind);
 float fade = 1.0 - smoothstep(scale * (kind == ROAD_STONES_GRAVEL ? 1.0 : 0.7), scale * (kind == ROAD_STONES_GRAVEL ? 2.6 : 1.8), pixel);
 if (fade <= 0.0) {
  return vec4(1.0, 1.0, 1.0, 0.6);
 }
 RoadStone r = road_stone_at(xz, kind, wear, pixel);
 float depth = road_stone_depth(kind);
 float e = max(pixel, kind == ROAD_STONES_GRAVEL ? 0.004 : 0.008);
 vec2 to_light = normalize(SLOPE_LIGHT_FROM.xz);
 float climb = SLOPE_LIGHT_FROM.y / length(SLOPE_LIGHT_FROM.xz) * 0.6;
 float shade = 0.0;
 float shade_step = depth / climb * 0.3;
 float hx = r.h;
 float hz = r.h;
 int taps = ROAD_STONE_TAPS + int(min(pixel, 0.0));
 for (int i = 0; i < taps; i++) {
  vec2 at = i == 0 ? vec2(e, 0.0) : (i == 1 ? vec2(0.0, e) : to_light * (shade_step * float(i - 1)));
  float h = road_stone_height(xz + at, kind, wear, pixel);
  if (i == 0) {
   hx = h;
  } else if (i == 1) {
   hz = h;
  } else {
   float t = shade_step * float(i - 1);
   float above = (h - r.h) * depth - t * climb;
   shade = max(shade, smoothstep(-depth * 0.05, depth * 0.4, above) * (1.0 - 0.12 * float(i - 2)));
  }
 }
 vec2 grad = vec2(hx - r.h, hz - r.h) / e * depth;
 slope = -grad * (1.0 - smoothstep(scale * 0.2, scale * 1.1, pixel)) * fade;
 shade *= 1.0 - smoothstep(scale * 0.15, scale * 0.7, pixel);
 vec3 hsh = r.hash;
 bool scattered = road_stones_bedded(kind);
 float tone = (scattered ? mix(0.82, 1.22, hsh.x) : mix(0.8, 1.16, hsh.x)) * (fract(hsh.y * 7.7) < 0.12 ? 0.82 : 1.0);
 vec3 face = (kind == ROAD_STONES_FIELD ? mix(vec3(0.98, 0.97, 0.98), vec3(1.07, 1.0, 0.91), hsh.y) : mix(vec3(0.93, 0.98, 1.06), vec3(1.07, 1.0, 0.91), hsh.y)) * tone;
 vec4 grain = stones_noise(xz / 0.35 + vec2(hsh.x, hsh.z));
 face *= mix(0.92, 1.07, grain.a);
 float lichen = smoothstep(0.62, 0.8, stones_noise(xz / 0.6 + hsh.zx * 3.0).r) * step(hsh.z, 0.35 + wear.x * 0.4)
  * (kind == ROAD_STONES_GRAVEL ? 0.0 : 1.0);
 face = mix(face, face * vec3(1.08, 1.06, 0.72), lichen * 0.7);
 face *= mix(scattered ? 0.92 : 0.68, 1.04, r.edge) * mix(0.9, 1.08, clamp(r.h, 0.0, 1.0));
 if (scattered) {
  face *= kind == ROAD_STONES_GRAVEL ? vec3(1.06, 1.08, 1.14) : (kind == ROAD_STONES_FIELD ? vec3(1.24, 1.17, 1.06) : vec3(1.1, 1.14, 1.24));
 }
 face *= 1.0 - r.crack * 0.55;
 vec2 rise = grad / max(1.0, length(grad));
 float facing = dot(-rise, normalize(SLOPE_LIGHT_FROM.xz)) * length(SLOPE_LIGHT_FROM.xz) / SLOPE_LIGHT_FROM.y;
 face *= clamp(1.0 + facing * (scattered ? 0.8 : 0.4), 0.6, 1.3);
 float moss = smoothstep(1.0 - wear.x, 1.0 - wear.x * 0.4, stones_noise(xz / 0.7 + vec2(0.13, 0.41)).g * 0.7 + hsh.z * 0.3);
 vec3 dirt = scattered ? vec3(1.0) * mix(0.92, 1.06, stones_noise(xz / 0.45 + vec2(0.61, 0.29)).a)
  : vec3(0.6, 0.53, 0.44);
 dirt = mix(dirt, dirt * vec3(0.85, 1.12, 0.7), moss * (kind == ROAD_STONES_FIELD ? 1.0 : (scattered ? 0.5 : 0.0)));
 if (!scattered) {
  dirt = mix(dirt, vec3(0.56, 0.68, 0.38), moss);
 }
 if (road_stones_in_courses(kind)) {
  float fines = grain.r;
  dirt *= mix(0.84, 1.28, fines);
  face = mix(face, dirt, (1.0 - r.edge) * (0.13 + 0.46 * fines));
 }
 vec3 c = mix(dirt, face, r.stone);
 float ao = scattered ? 1.0 - r.foot * 0.4 * (1.0 - r.stone) : mix(0.5, 1.0, smoothstep(0.05, 0.75, r.h));
 c *= ao * (1.0 - shade * 0.5);
 c /= kind == ROAD_STONES_COBBLES ? 0.8 : (kind == ROAD_STONES_LONG_SETTS ? 0.82 : (scattered ? 0.97 : 0.9));
 return vec4(mix(vec3(1.0), c, fade), mix(0.6, r.h, fade));
}
uniform vec2 map_origin = vec2(0.0);
uniform int floor_kind = 0;
uniform vec4 road_widths = vec4(0.0);
uniform vec4 edge_widths = vec4(0.0);
uniform vec4 road_styles = vec4(0.0);
uniform vec4 road_partner_styles = vec4(-1.0);
uniform vec2 room_scale = vec2(1.0);
uniform vec4 road_offsets = vec4(0.0);
uniform vec4 flow_north = vec4(0.0);
uniform vec4 flow_south = vec4(0.0);
uniform vec4 land_sides = vec4(0.0);
uniform bool land_spanned = false;
uniform vec4 land_spans[4] ;
uniform float land_round = 0.0;
layout(location=0)  in vec2 in_local_point;
vec2 local_point;
const float slope = 0.0;
layout(location=1) flat in vec3 in_colour_srgb;
vec3 colour_srgb;
float body_pick4(vec4 v, int i) {
 return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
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
const vec3 STREET_WEAR = STREET_STONE_WEAR;
const vec3 TILE_WEAR = vec3(0.04, 0.02, 0.0);
const vec3 BROKEN_WEAR = vec3(0.55, 0.34, 0.12);
const vec3 FLAG_COLOUR = vec3(0.42, 0.405, 0.355);
vec3 street_stones(vec2 p, vec2 sp, int kind, vec3 wear, vec3 colour, float pixel, out vec3 stones_out) {
 vec2 stones_slope;
 vec4 look = road_stones_look(sp, kind, wear, pixel, stones_slope);
 stones_out = vec3(stones_slope, look.a);
 float macro = noise(p * 0.13 + vec2(4.7, 11.3));
 float damp_patch = smoothstep(0.45, 0.82, noise(p * 0.31 + vec2(23.1, 7.9)));
 vec3 mineral = mix(vec3(0.95, 0.96, 1.02), vec3(1.05, 1.01, 0.94), macro);
 vec3 stone = colour * mineral * pow(max(look.rgb, vec3(0.0)), vec3(1.0 / 2.2)) * (0.94 + road_fbm(p * 3.0, pixel) * 0.12);
 float joint_moss = smoothstep(0.58, 0.84, noise(p * 0.24 + vec2(17.3, 9.1))) * (1.0 - smoothstep(0.28, 0.58, look.a));
 stone = mix(stone, stone * vec3(0.76, 0.88, 0.68), joint_moss * 0.42);
 stone *= mix(1.0, 0.88, damp_patch * 0.45);
 return stone;
}
vec3 cobbles(vec2 p, vec2 sp, int lay, vec3 colour, float pixel, out vec3 stones_out) {
 return street_stones(p, sp, lay, STREET_WEAR, colour, pixel, stones_out);
}
vec3 earth_floor(vec2 p, float pixel) {
 vec3 earth = mix(vec3(0.44, 0.38, 0.30), vec3(0.55, 0.49, 0.39), road_fbm(p * 1.3, pixel));
 earth = mix(earth, earth * vec3(1.06, 1.04, 1.0), smoothstep(0.55, 0.8, noise(p * 0.35)) * 0.5);
 vec3 stones = road_stones(p, 0.4, 0.08, pixel);
 return mix(earth, mix(vec3(0.42, 0.40, 0.36), vec3(0.54, 0.52, 0.47), stones.z), stones.x * 0.7);
}
vec3 broken_paving(vec2 p, vec2 sp, vec3 colour, float pixel, out vec3 stones_out) {
 vec3 stone = street_stones(p, sp, ROAD_STONES_STREET_FLAGS, BROKEN_WEAR, colour, pixel, stones_out);
 vec3 mud = earth_floor(p * 1.4, pixel) * vec3(0.7, 0.67, 0.62);
 float patch_ = smoothstep(0.42, 0.72, noise(p * 0.3 + 2.7) * 0.7 + noise(p * 1.1) * 0.3);
 float low = 1.0 - smoothstep(0.12, 0.45, stones_out.z);
 float wet = clamp(max(low * smoothstep(0.05, 0.4, patch_ + low * 0.3), patch_ * smoothstep(0.6, 0.9, patch_)), 0.0, 1.0);
 stones_out.xy *= 1.0 - wet * 0.8;
 return mix(stone, mud, wet * 0.9);
}
float rock_plates(vec2 q, out float tone) {
 vec2 base = floor(q);
 vec2 frac = fract(q);
 float d1 = 8.0;
 float d2 = 8.0;
 ivec2 best = ivec2(0);
 for (int dy = -1; dy <= 1; dy++) {
  for (int dx = -1; dx <= 1; dx++) {
   ivec2 c = ivec2(base) + ivec2(dx, dy);
   vec2 o = vec2(cell_hash(c + ivec2(11, 3)), cell_hash(c + ivec2(29, 17))) * 0.78 + 0.11;
   vec2 r = vec2(float(dx), float(dy)) + o - frac;
   float d = dot(r, r);
   if (d < d1) {
    d2 = d1;
    d1 = d;
    best = c;
   } else if (d < d2) {
    d2 = d;
   }
  }
 }
 tone = cell_hash(best + ivec2(53, 71));
 return sqrt(d2) - sqrt(d1);
}
float rock_micro_height(vec2 p, float pixel) {
 float medium = road_fbm(p * 3.6 + vec2(11.7, 2.9), pixel * 3.6);
 float fine = road_fbm(p * 10.5 + vec2(1.3, 6.4), pixel * 10.5);
 return medium * 0.65 + fine * 0.35;
}
vec3 rock_floor(vec2 p, vec3 ground, float pixel, out vec3 stones_out) {
 float detail_fade = 1.0 - smoothstep(0.08, 0.28, pixel);
 vec2 warp = vec2(road_fbm(p * 1.1 + vec2(2.1, 7.3), pixel * 1.1), road_fbm(p * 1.1 + vec2(9.4, 3.8), pixel * 1.1)) - 0.5;
 vec2 q = p * 0.62 + warp * 0.32;
 float plate_tone = 0.5;
 float edge = rock_plates(q, plate_tone);
 float seam = (1.0 - smoothstep(0.015, 0.055 + pixel * 0.9, edge)) * detail_fade;
 float bevel = smoothstep(0.03, 0.14, edge);
 float broad = road_fbm(p * 0.45 + vec2(4.1, 9.3), pixel * 0.45);
 float strata = road_fbm(vec2(p.x * 1.3 + warp.x * 0.5, p.y * 2.4 + warp.y * 0.5) + vec2(3.7, 11.2), pixel * 1.8);
 float micro = rock_micro_height(p, pixel);
 float grit = road_fbm(p * 22.0 + vec2(6.2, 4.7), pixel * 22.0);
 float shade = 0.80 + broad * 0.18 + (plate_tone - 0.5) * 0.18 + (strata - 0.5) * 0.22 + (micro - 0.5) * 0.30 * detail_fade + (grit - 0.5) * 0.16 * detail_fade;
 vec3 tint = mix(vec3(0.95, 0.96, 0.99), vec3(1.06, 1.03, 0.98), plate_tone * 0.6 + strata * 0.4);
 vec3 rock = ground * tint * shade;
 rock = mix(rock, rock * 0.52, seam * 0.68);
 float eps = max(0.04, pixel * 1.1);
 float hx = rock_micro_height(p + vec2(eps, 0.0), pixel);
 float hz = rock_micro_height(p + vec2(0.0, eps), pixel);
 vec2 rock_slope = vec2(micro - hx, micro - hz) / eps * (0.22 * detail_fade);
 stones_out = vec3(rock_slope, clamp(0.45 + bevel * 0.28 + (micro - 0.5) * 0.25 - seam * 0.32, 0.12, 0.92));
 return rock;
}
vec3 planks(vec2 p, float pixel) {
 const float width = 0.32;
 float row = floor(p.y / width);
 float span = 2.4 + cell_hash(ivec2(int(row), 41)) * 1.6;
 float along = p.x / span + cell_hash(ivec2(int(row), 13));
 ivec2 c = ivec2(int(floor(along)), int(row));
 vec2 f = vec2(fract(along) * span, fract(p.y / width) * width);
 float soft = pixel + 0.008;
 float seam = 1.0 - smoothstep(0.012, 0.03 + soft, min(f.y, width - f.y));
 float butt = 1.0 - smoothstep(0.012, 0.03 + soft, min(f.x, span - f.x));
 float tone = cell_hash(c + ivec2(5, 3));
 vec3 wood = mix(vec3(0.44, 0.36, 0.27), vec3(0.56, 0.47, 0.36), tone);
 wood *= 0.9 + road_fbm(vec2(p.x * 0.6, p.y * 9.0) + vec2(c) * 3.1, pixel) * 0.2;
 float sharp = 1.0 - smoothstep(0.1, 0.3, pixel / width);
 return mix(wood, vec3(0.22, 0.18, 0.14), max(seam, butt) * 0.75 * sharp);
}
vec3 rushes(vec2 p, float pixel) {
 vec3 straw = mix(vec3(0.58, 0.52, 0.36), vec3(0.68, 0.61, 0.43), noise(p * 3.0));
 float strew = 0.0;
 for (int layer = 0; layer < 2; layer++) {
  vec2 q = p * (layer == 0 ? 2.2 : 3.4) + float(layer) * 7.7;
  ivec2 c = ivec2(floor(q));
  float angle = cell_hash(c + ivec2(17, 4)) * 3.14159;
  vec2 dir = vec2(cos(angle), sin(angle));
  vec2 f = fract(q) - 0.5;
  float across = abs(dot(f, vec2(-dir.y, dir.x)));
  float along = abs(dot(f, dir));
  float stalk = (1.0 - smoothstep(0.025, 0.05 + pixel * 2.0, across)) * (1.0 - smoothstep(0.38, 0.48, along));
  strew = max(strew, stalk * step(0.25, cell_hash(c + ivec2(3, 9))));
 }
 float fade = 1.0 - smoothstep(0.05, 0.2, pixel);
 return mix(mix(earth_floor(p, pixel), straw, 0.45), straw, strew * fade);
}
vec3 gravel_floor(vec2 p, vec3 ground, float pixel) {
 bool wet_bed = true;
 vec3 bed = mix(ground, mix(vec3(0.5, 0.48, 0.43), vec3(0.6, 0.57, 0.51), road_fbm(p * 3.0, pixel)), 0.55);
 return gravel_stones(p, bed, pixel, wet_bed);
}
vec3 floor_ground(vec2 p, vec3 color) {
 return color * (0.82 + noise(p * 0.11) * 0.26 + noise(p * 5.0) * 0.06);
}
vec3 loose_floor(vec2 p, vec3 ground, float pixel) {
 if (floor_kind == 10) {
  return gravel_floor(p, ground, pixel);
 }
 return mix(ground, mix(vec3(0.55, 0.51, 0.41), vec3(0.62, 0.58, 0.47), road_fbm(p * 2.5, pixel)), 0.5);
}
vec3 built_floor(vec2 p, vec2 sp, vec3 color, float pixel, out vec3 stones_out) {
 stones_out = vec3(0.0, 0.0, 0.6);
 vec3 ground = floor_ground(p, color);
 if (floor_kind == 1) {
  return mix(ground, planks(p, pixel), 0.6);
 } else if (floor_kind == 2) {
  return mix(ground, earth_floor(p, pixel), 0.55);
 } else if (floor_kind == 3) {
  return mix(ground, rushes(p, pixel), 0.6);
 } else if (floor_kind == 4) {
  return cobbles(p, sp, ROAD_STONES_COBBLES, street_stone_srgb(ROAD_STONES_COBBLES) * street_mottle(p), pixel, stones_out);
 } else if (floor_kind == 5) {
  vec3 tiles = street_stones(p * 1.8, sp * 1.8, ROAD_STONES_FLAGS, TILE_WEAR, mix(ground, FLAG_COLOUR, 0.38), pixel * 1.8, stones_out);
  stones_out.xy *= 1.8;
  return tiles;
 } else if (floor_kind == 6) {
  vec3 marble_ground = mix(ground, mix(FLAG_COLOUR, vec3(0.66, 0.65, 0.62), 0.6), 0.45);
  vec3 marble = street_stones(p * 0.8, sp * 0.8, ROAD_STONES_FLAGS, TILE_WEAR, marble_ground, pixel * 0.8, stones_out);
  stones_out.xy *= 0.8 * 0.6;
  return mix(marble_ground, marble, 0.6);
 } else if (floor_kind == 7) {
  return rock_floor(p, ground, pixel, stones_out);
 } else if (floor_kind == 8 || floor_kind == 10) {
  return loose_floor(p, ground, pixel);
 } else if (floor_kind == 9) {
  return broken_paving(p, sp, mix(ground, FLAG_COLOUR, 0.45), pixel, stones_out);
 }
 return ground;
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
bool floor_is_street() {
 return false;
}
vec4 a_=vec4(0.),b_=vec4(0.),kw_=vec4(0.);
uniform int mode_;
uniform int cut_mode_;
bool cut_ = false;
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
 bool river = false;
 vec2 street_at = p;
 vec3 street_relief = vec3(0.0, 0.0, 0.6);
 vec2 flow = water_flow_at(local_point, flow_north, flow_south);
 vec3 ground = mix(vec3(0.22, 0.22, 0.18), vec3(0.30, 0.29, 0.23), noise(p * 0.5) * 0.7 + noise(p * 2.1) * 0.3);
 float weed = smoothstep(0.58, 0.72, noise(p * 0.7 + 4.0) * 0.7 + noise(p * 2.9) * 0.3);
 ground = mix(ground, vec3(0.13, 0.17, 0.11), weed * 0.7);
 vec3 stones = road_stones(p, 0.55, 0.22, pixel);
 ground = mix(ground, mix(vec3(0.24, 0.24, 0.22), vec3(0.34, 0.33, 0.30), stones.z) * (0.8 + stones.y * 0.3), stones.x * 0.85);
 vec2 drift = flow * 0.4 + vec2(0.35, 0.21);
 float c1 = 1.0 - abs(noise(p * 0.9 + drift * TIME) * 2.0 - 1.0);
 float c2 = 1.0 - abs(noise(p * 1.3 - vec2(drift.y, -drift.x) * TIME + 7.0) * 2.0 - 1.0);
 float light = 0.0;
 if (floor_kind > 0) {
  vec3 under_relief;
  ground = mix(built_floor(p, p, colour_srgb, pixel, under_relief) * vec3(0.62, 0.70, 0.62), ground, 0.25 + weed * 0.35);
 }
 ground = flat_[0]; vec3 bare_ground_ = ground; float other_ = 0.0; vec4 kq_ = vec4(1.0, 0.0, 0.0, 0.0);
 vec3 land_normal = vec3(0.0, 1.0, 0.0);
 const float water_cover = 0.0;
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
 /*out*/float t3_ = kq_.z * third_; float t4_ = kq_.w * fourth_; float ks_ = max(kq_.x + kq_.y + t3_ + t4_, 0.001); if (mode_ != 0) { t3_ = 0.0; t4_ = 0.0; }
 float more_ = (1.0 - road_g_) * (t3_ + t4_) / ks_; float second_ = road_d_ + (1.0 - road_g_) * (fourth_ > 0.5 && third_ > 0.5 ? t4_ : third_ > 0.5 && style_c_ >= 0.0 ? t3_ : 0.0) / ks_; float g_all_ = road_g_ + more_;
 vec3 full_ = ground * (1.0 - road_g_) + lay_full_; vec3 bare_ = bare_ground_ * (1.0 - road_g_) + lay_bare_;
 a_ = mode_ == 0 ? vec4(other_, g_all_, second_ / max(g_all_, 0.001), cut_mode_ != 0 ? (cut_ ? 0.0 : 1.0) : 100.0) : vec4(0.0);
 b_ = vec4(road_g_ == 0.0 && ground == bare_ground_ ? vec3(1.0) : full_ / max(bare_, vec3(0.004)), standing_);
}
layout(location=0) out vec4 o0;
layout(location=1) out vec4 o1;
void main() {
 local_point = in_local_point;
 colour_srgb = in_colour_srgb;
 fragment();
 o0 = a_;
 o1 = b_;
}
