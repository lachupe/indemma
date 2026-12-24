#version 450
uniform vec2 span_;
uniform vec2 centre_;
vec3 VERTEX=vec3(0),NORMAL=vec3(0,1,0),TANGENT=vec3(1,0,0),BINORMAL=vec3(0,0,1);
bool OUTPUT_IS_SRGB=false;
vec3 lit_encoded(vec3 x) {
 x = max(x, vec3(0.0));
 return mix(x * 12.92, 1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), x));
}
vec3 srgb_in(vec3 c) {
 return (!OUTPUT_IS_SRGB) ? lit_encoded(c) : c;
}
uniform vec4 ground_color = vec4(0.32, 0.40, 0.23, 1.0);
uniform bool cell_blend = false;
uniform vec4 cell_grounds[9] ;
uniform int rect_count = 0;
uniform vec4 rect_grounds[16] ;
layout(location=0)  out vec2 local_point;
layout(location=1) flat out vec3 colour_srgb;
layout(location=2)  out float relief;
layout(location=3)  out float slope;
layout(location=4) flat out int same_grounds;
layout(location=5) flat out vec3 own_srgb;
layout(location=6)  out vec2 sea_xz;
void vertex() {
 local_point = VERTEX.xz;
 relief = 0.0;
 slope = 0.0;
 colour_srgb = srgb_in(ground_color.rgb);
 own_srgb = cell_blend ? srgb_in(cell_grounds[4].rgb) : colour_srgb;
 int same = 0;
 if (cell_blend) {
  vec4 mine = cell_grounds[4];
  vec3 mine_rgb = srgb_in(mine.rgb);
  int mine_kind = mine.a < 0.5 ? -1 : int(mine.a + 0.5) - 1;
  for (int k = 0; k < 9; k++) {
   vec4 ground = cell_grounds[k];
   int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
   if (k == 4 || (kind == mine_kind && abs(ground.a - mine.a) < 0.01
     && all(lessThan(abs(srgb_in(ground.rgb) - mine_rgb), vec3(0.002))))) {
    same |= 1 << k;
   }
  }
 }
 if (rect_count > 0) {
  vec4 mine = rect_grounds[0];
  vec3 mine_rgb = srgb_in(mine.rgb);
  int mine_kind = mine.a < 0.5 ? -1 : int(mine.a + 0.5) - 1;
  for (int k = 0; k < min(rect_count, 16); k++) {
   vec4 ground = rect_grounds[k];
   int kind = ground.a < 0.5 ? -1 : int(ground.a + 0.5) - 1;
   if (k == 0 || (kind == mine_kind && abs(ground.a - mine.a) < 0.01
     && all(lessThan(abs(srgb_in(ground.rgb) - mine_rgb), vec3(0.002))))) {
    same |= 1 << (9 + k);
   }
  }
 }
 same_grounds = same;
 sea_xz = VERTEX.xz;
}
void main() {
 vec2 c = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0);
 VERTEX = vec3(centre_.x + c.x * span_.x, 0.0, centre_.y - c.y * span_.y);
 vertex();
 gl_Position = vec4(c, 0.0, 1.0);
}
