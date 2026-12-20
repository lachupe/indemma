#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/palette.gdshaderinc"
#include "res://src/shared/world/shaders/rock_parallax.gdshaderinc"

uniform float relief = 0.0;
#ifdef PALETTE_CUT
uniform float cut_y = 1.0e6;
#endif
global uniform bool ground_fine;

#ifdef FRAME_SOIL
uniform sampler2DArray gs_albedo_map : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 grass_sample;
uniform vec4 soil_sample;
uniform vec2 soil_origin;

vec3 soil_grain(vec2 at, vec4 layer) {
	vec3 ratio = texture(gs_albedo_map, vec3(at, layer.w)).rgb / layer.rgb;
	return clamp(mix(vec3(dot(ratio, vec3(0.299, 0.587, 0.114))), ratio, 0.38), vec3(0.45), vec3(1.55));
}

vec3 frame_surface(vec3 colour, vec3 world, vec3 face, float away) {
	vec2 at = world.xz + soil_origin;
	float fields = cover_noise(at * 0.027);
	float patches = cover_noise(at * 0.124 + fields * 2.4);
	float grass = smoothstep(0.26, 0.72, fields * 0.56 + patches * 0.44) * smoothstep(0.60, 0.95, face.y);
	vec3 grain = mix(soil_grain(at / 4.2, soil_sample), soil_grain(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * at / 5.3, grass_sample), grass);
	vec3 pigment = mix(vec3(1.10, 0.96, 0.82), vec3(0.76, 0.94, 0.65), grass);
	pigment *= mix(0.84, 1.14, patches) * mix(vec3(1.0), grain, 0.86);
	float weight = smoothstep(0.08, 0.46, face.y) * step(0.9, instance_tint.a) * (1.0 - smoothstep(170.0, 320.0, away));
	return colour * mix(vec3(1.0), pigment, weight);
}
#endif

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 face = cover_face(world, INV_VIEW_MATRIX[3].xyz);
#ifdef PALETTE_CUT
	if (world.y > cut_y || sight_cleared(world, FRAGCOORD.xy)) {
#else
	if (sight_cleared(world, FRAGCOORD.xy)) {
#endif
		discard;
	}
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float away = length(eye - world);
	vec2 seen = relief > 0.0 && use_texture ? rock_relief_uv(UV, world, normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), (eye - world) / max(away, 0.001), source_texture, relief,
		ground_fine ? rock_parallax_share(away) : 0.0, ground_fine ? rock_parallax_steps(away) : 0) : UV;
	vec3 surface = surface_detail(palette_albedo(seen).rgb, world, face, eye);
#ifdef FRAME_SOIL
	surface = frame_surface(surface, world, face, away);
#endif
	vec3 lit_albedo = dusting(surface, world, face);
	float pbr_rough = 0.94;
	float pbr_spec = 0.15;
	float pbr_metal = 0.0;
	palette_pbr(lit_albedo, world, face, pbr_rough, pbr_spec, pbr_metal);
	ALBEDO = to_output(lit_albedo);
	NORMAL = mapped_normal(NORMAL, VERTEX, UV, seen);
	ROUGHNESS = pbr_rough;
	SPECULAR = pbr_spec;
	METALLIC = pbr_metal;
}
