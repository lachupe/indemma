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
	EMISSION = ALBEDO * (spill + bounce * rising);
	vec3 slope = (VIEW_MATRIX * vec4(-0.7071, 0.7071, 0.0, 0.0)).xyz;
	float above = smoothstep(lamp_high - 1.0, lamp_high + 0.5, place.y);
	NORMAL = normalize(mix(NORMAL, slope, lean * rising * max(1.0 - step(0.5, out_of.y), above)));
	ROUGHNESS = mix(rough, 0.95, lies);
	SPECULAR = mix(shine, 0.1, lies) * tone;
}
