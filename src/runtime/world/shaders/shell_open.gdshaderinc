#include "res://src/runtime/world/shaders/shell_cells.gdshaderinc"

uniform vec4 floor_holes[16];
uniform int floor_hole_count = 0;
uniform vec4 secret_cuts[32];
uniform float secret_cut_storeys[32];
uniform int secret_cut_count = 0;

bool shell_opened(vec3 world, vec3 origin) {
	float storey = shell_storey_at(origin.y);
	if (shell_cell_hidden(world - origin, storey)) {
		return true;
	}
	for (int i = 0; i < floor_hole_count; i++) {
		if (world.x > floor_holes[i].x && world.z > floor_holes[i].y && world.x < floor_holes[i].z && world.z < floor_holes[i].w) {
			return true;
		}
	}
	for (int i = 0; i < secret_cut_count; i++) {
		if (abs(storey - secret_cut_storeys[i]) < 0.5 && world.x > secret_cuts[i].x && world.z > secret_cuts[i].y && world.x < secret_cuts[i].z && world.z < secret_cuts[i].w) {
			return true;
		}
	}
	return false;
}
