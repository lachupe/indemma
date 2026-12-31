shader_type spatial;
#include "res://tools/great_way_stage/moria_age.gdshaderinc"

uniform sampler2D skin : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 place;
varying vec3 facing;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 out_of = normalize(facing);
	float lies = dust_at(place, out_of);
	float tone = min(max(COLOR.r, max(COLOR.g, COLOR.b)), 1.0);
	vec3 bare = texture(skin, UV).rgb * texture(stone, UV2 / metres).rgb * tint * COLOR.rgb * film * (1.0 - stain_at(place, out_of));
	ALBEDO = mix(bare, dust_on(place) * tone, lies);
	EMISSION = ALBEDO * returned(place, out_of, spill);
	ROUGHNESS = mix(rough, 0.95, lies);
	SPECULAR = mix(shine, 0.1, lies) * tone;
	NORMAL_MAP = texture(bumps, UV).rgb;
}
