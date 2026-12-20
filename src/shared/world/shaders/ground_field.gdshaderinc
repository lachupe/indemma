#ifndef GROUND_FIELD_INCLUDED
#define GROUND_FIELD_INCLUDED

uniform sampler2DArray ground_field : filter_nearest, repeat_disable;
uniform ivec2 field_first = ivec2(0);
uniform int field_held = 0;
uniform int field_pictures = 0;
uniform float field_unit = 1.0;
uniform vec2 field_corner = vec2(-7.5);
uniform float field_fade = 0.0;

int field_floor_div(int a, int b) {
	int q = a / b;
	return q * b > a ? q - 1 : q;
}

int field_layer(ivec2 point, out ivec2 local) {
	ivec3 size = textureSize(ground_field, 0);
	int side = max(size.x, 1);
	int pictures = field_pictures > 0 ? field_pictures : COVER_FIELD_PICTURES;
	int ring = int(sqrt(float(size.z / pictures)) + 0.5);
	ivec2 tile = ivec2(field_floor_div(point.x, side), field_floor_div(point.y, side));
	local = point - tile * side;
	ivec2 rel = tile - field_first;
	if (ring <= 0 || rel.x < 0 || rel.y < 0 || rel.x >= ring || rel.y >= ring) {
		return -1;
	}
	ivec2 slot = tile - ivec2(field_floor_div(tile.x, ring), field_floor_div(tile.y, ring)) * ring;
	int index = slot.y * ring + slot.x;
	if (((field_held >> index) & 1) == 0) {
		return -1;
	}
	return index * pictures;
}

vec4 field_picture(ivec2 local, int layer, int picture) {
	return texelFetch(ground_field, ivec3(local, layer + picture), 0);
}

vec2 field_at(vec2 absolute) {
	return (absolute - field_corner) / field_unit;
}

#endif
