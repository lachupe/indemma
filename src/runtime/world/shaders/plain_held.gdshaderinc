#include "res://src/runtime/world/shaders/rock_held.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool repeats = true;
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform bool vertex_colour = false;
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 1.0;

void vertex() {
	UV = UV * uv_scale.xy + uv_offset.xy;
	if (held_gone(NODE_POSITION_WORLD, MAIN_CAM_INV_VIEW_MATRIX[3].xyz)) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec4 base = albedo * texture(texture_albedo, repeats ? UV : clamp(UV, vec2(0.0), vec2(1.0)));
	if (vertex_colour) {
		base *= COLOR;
	}
	ALBEDO = base.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = 0.5;
	EMISSION = emission * emission_energy;
}
