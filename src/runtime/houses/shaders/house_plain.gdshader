shader_type spatial;

#include "res://src/runtime/houses/shaders/house_surface.gdshaderinc"

varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 w = hs_weights(local_normal);
	vec3 p = local_position / metres;
	vec3 c = texture(albedo_height, vec3(p.z, -p.y, layer)).rgb * w.x
		+ texture(albedo_height, vec3(p.x, -p.z, layer)).rgb * w.y
		+ texture(albedo_height, vec3(p.x, -p.y, layer)).rgb * w.z;
	ALBEDO = c * tint;
	ROUGHNESS = rough;
}
