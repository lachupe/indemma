#ifndef FLOOR_WHERE_INCLUDED
#define FLOOR_WHERE_INCLUDED
uniform sampler2D floor_where : filter_linear_mipmap, repeat_disable;
uniform vec4 where_uv = vec4(0.0625, 0.0625, 0.5, 0.5);
uniform bool has_where = false;
vec4 where_at(vec2 local_point) {
	return has_where ? texture(floor_where, local_point * where_uv.xy + where_uv.zw) : vec4(0.0);
}
#endif
