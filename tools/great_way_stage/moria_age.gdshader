shader_type spatial;
#include "res://tools/great_way_stage/moria_age.gdshaderinc"

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 out_of = normalize(facing);
	float lies = dust_at(place, out_of);
	float tone = min(max(COLOR.r, max(COLOR.g, COLOR.b)), 1.0);
	vec3 bare = texture(stone, UV / metres).rgb * tint * COLOR.rgb * film * (1.0 - stain_at(place, out_of));
	ALBEDO = mix(bare, dust_on(place) * tone, lies);
	float rising = on_climb(place.x);
	EMISSION = ALBEDO * returned(place, out_of, spill + bounce * rising);
	float above = smoothstep(lamp.y - 1.0, lamp.y + 0.5, place.y);
	float riser = 1.0 - step(0.5, out_of.y);
	vec3 tipped = mix(vec3(-0.4, 0.9165, 0.0), vec3(-0.7071, 0.7071, 0.0), above);
	vec3 slope = (VIEW_MATRIX * vec4(tipped, 0.0)).xyz;
	NORMAL = normalize(mix(NORMAL, slope, rising * mix(lean * above, mix(0.9, lean, above), riser)));
	ROUGHNESS = mix(rough, 0.95, lies);
	SPECULAR = mix(shine, 0.1, lies) * tone;
}
