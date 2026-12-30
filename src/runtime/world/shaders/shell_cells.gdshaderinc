// Which rooms of a cave shell may show (CaveShellCells, FEAT.212): with Discovery mode on, the shell's rock under a room not entered or seen is left
// out, as the room itself would not be built. One texel a map cell, the storeys one above another; a cell with no room of its own takes its
// neighbours' state, so that the rock round the rooms drawn stands. Off (`shell_cells_on` false) everything shows.

uniform sampler2D shell_cells : filter_linear, repeat_disable, hint_default_white;
uniform bool shell_cells_on = false;
// x, y: the cell (east, north) of the picture's first texel; z: its columns; w: its rows a storey.
uniform vec4 shell_cells_grid = vec4(0.0, 0.0, 1.0, 1.0);
// The lowest storey the picture holds and how many it holds.
uniform vec2 shell_cells_storeys = vec2(0.0, 1.0);
uniform vec2 shell_levels = vec2(0.0, 1.0);

float shell_storey_at(float stands) {
	return floor((stands - shell_levels.x) / shell_levels.y + 0.5);
}

// `local`: the point in its frame's own space, a room 16 units, north toward -z.
bool shell_cell_hidden(vec3 local, float storey) {
	if (!shell_cells_on) {
		return false;
	}
	float row = storey - shell_cells_storeys.x;
	if (row < -0.5 || row > shell_cells_storeys.y - 0.5) {
		return true;
	}
	float north = clamp(-local.z / 16.0 - shell_cells_grid.y + 0.5, 0.5, shell_cells_grid.w - 0.5);
	vec2 at = vec2(local.x / 16.0 - shell_cells_grid.x + 0.5, floor(row + 0.5) * shell_cells_grid.w + north);
	return textureLod(shell_cells, at / vec2(shell_cells_grid.z, shell_cells_grid.w * shell_cells_storeys.y), 0.0).r < 0.5;
}
