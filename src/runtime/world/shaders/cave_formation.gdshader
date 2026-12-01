shader_type spatial;
render_mode cull_back, diffuse_burley;

// What grows in a cave shell (CaveFormations): the kit's one shared picture, coloured by each piece's vertices. Toward its root (COLOR.a 0) a piece
// turns into the grain of the cave's own rock, in world space as the floor's is, so that no line shows where it leaves the ground.

uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D rock_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

#include "res://src/runtime/world/shaders/shell_cells.gdshaderinc"

// The floor's own tile (cave_shell_top.gdshader's ROCK_TILE), how dark the root stands, and how raggedly the blend runs.
const float ROCK_TILE = 13.0;
const float ROOT_TONE = 0.16;
const float RAGGED = 0.55;

varying vec3 world_at;
varying vec3 world_normal;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (shell_cell_hidden(world_at - MODEL_MATRIX[3].xyz)) {
		discard;	// Discovery mode: a room not drawn
	}
	vec3 w =pow(abs(normalize(world_normal)), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 grain = texture(rock_map, world_at.zy / ROCK_TILE).rgb * w.x + texture(rock_map, world_at.xz / ROCK_TILE).rgb * w.y + texture(rock_map, world_at.xy / ROCK_TILE).rgb * w.z;
	float mean = max(dot(textureLod(rock_map, vec2(0.5), 12.0).rgb, vec3(0.2126, 0.7152, 0.0722)), 0.02);
	float light = dot(grain, vec3(0.2126, 0.7152, 0.0722)) / mean;
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	float amount = smoothstep(0.0, 1.0, COLOR.a * (1.0 + RAGGED) - RAGGED * clamp(light * 0.5, 0.0, 1.0));
	ALBEDO = mix(tint * ROOT_TONE * light, texture(sheet, UV).rgb * tint, amount);
	ROUGHNESS = 0.88;
	SPECULAR = 0.2;
}
