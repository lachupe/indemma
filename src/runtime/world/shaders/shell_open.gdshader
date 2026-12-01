// An opened mountain (WindowRoofs.open_shell): its own colour and picture, see-through, cut above the instance's cut_y
// (its lid gone over the character's head).
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform bool has_tex = false;
uniform float alpha = 0.35;
instance uniform float cut_y = 0.0;
varying float world_y;
void vertex() { world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	if (world_y > cut_y) { discard; }
	vec4 colour = albedo_color * (has_tex ? texture(albedo_tex, UV) : vec4(1.0));
	ALBEDO = colour.rgb;
	ALPHA = alpha;
	ROUGHNESS = 0.9;
}
