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
layout(location=0)  out vec2 local_point;
layout(location=1) flat out vec3 colour_srgb;
void vertex() {
 local_point = VERTEX.xz;
 colour_srgb = srgb_in(ground_color.rgb);
}
void main() {
 vec2 c = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0);
 VERTEX = vec3(centre_.x + c.x * span_.x, 0.0, centre_.y - c.y * span_.y);
 vertex();
 gl_Position = vec4(c, 0.0, 1.0);
}
