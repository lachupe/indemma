// The water of a reach (render step R4, WaterReaches, tools/water_bake.py): flat sheets at each reach's level over the bed the
// bake let down. The banks cut the shore by the depth test, so it lies where land meets water, curved, never on a cell's line.
// How much water lies over the bed comes from the scene's depth behind the sheet: thin water shows the bed through it in an
// olive brown, deep water is a dark slate green; at the edge a soft wet band. Calm ripples run down the reach's way (COLOR.rg) and
// fade with the distance; a lake's water (no way) only swells. Lit, as the floors are, so it darkens with the night; no depth write.
//   VERTEX.y  the reach's level, in world units (lifted as the land is: world_surface.gdshaderinc)
//   COLOR     rg the reach's way (east, south) * 0.5 + 0.5, b how strongly it runs, a 1 (0: a marsh's water, FEAT.93: shallow and
//             green, the ground and the plants seen through it, never as dark as a lake)
//   UV.x      1 on the sea's water (water.json `sea`, FIX.271: the Gulf of Lhun and the tidal Lhun at the sea's level): drawn as a room of the
//             sea is (sea_color, SeaLevel.SEA_COLOUR, with the calm sea's waves, sea_waves(..., SEA_CALM)), no wet band at its edge, so it
//             reads as the water it is and runs on into the world's sea past its open sides (the user at River Lhun 104394, 2026-10-25:
//             "It does not look like water")
//   UV.y      1 on the sea's water where no room of the world stands (past the open sides, FIX.298): not drawn, so the world's own deep
//             sea shows there (world_terrain.gdshader's deep_sea_color and strong waves, which it draws from the rooms' side out) and the
//             line between the water that can be entered and the water that cannot is the rooms' side, not the end of the sheet past it
//             (the user, 2026-10-26: "the line where water colour differs ... is somehow at least one room to the west then it should be")
// The shore (FIX.372): the sheet shows only where the fine land lies under it (land_under(): the near texture, world_terrain's world_near,
// bound by WorldTerrain.follow_near()), and its depth is read from that land too: past ring 0 the land's mesh is 8 and 16 units a vertex
// (and stands under the water near it, world_terrain.gdshader's ring_height()), so the depth test against it drew the shore in its
// quads' steps. Outside the near window the depth test alone, as before.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "res://src/runtime/world/shaders/world_surface.gdshaderinc"
#include "res://src/runtime/world/shaders/water.gdshaderinc"
#include "res://src/runtime/world/shaders/water_ssr.gdshaderinc"

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2DArray world_near : filter_linear, repeat_disable;
uniform vec4 near_rect = vec4(0.0);
global uniform vec3 water_sky;
// How much of a clear noon's sun is shining (MapLighting.apply_water_sky()): 0 at night and under rock, where the shallow beds show no
// caustics.
global uniform float water_sun;
// The light's share on the water (CaveLight.light_share()): the foam is lit, never self-bright under rock (FIX.796 step 1).
global uniform float water_light;
// Graphics > Water (FEAT.376/377): 0 on Plain, where the foam, the caustics and the surf are not drawn (nor worked out); 1 otherwise.
global uniform float water_detail;
uniform vec3 shallow_color : source_color = vec3(0.29, 0.28, 0.21);
uniform vec3 deep_color : source_color = vec3(0.13, 0.18, 0.17);
uniform vec3 foam_color : source_color = vec3(0.58, 0.60, 0.55);
// How fast the water grows opaque with its depth (per unit), and the most it hides.
uniform float clarity = 6.0;
uniform float opacity = 0.94;
// A marsh's water (FEAT.93, the user: "more like the greeny patches with some more water in them"): lighter and greener, clearer.
uniform vec3 marsh_shallow_color : source_color = vec3(0.33, 0.36, 0.24);
uniform vec3 marsh_deep_color : source_color = vec3(0.22, 0.29, 0.21);
uniform float marsh_clarity = 2.2;
uniform float marsh_opacity = 0.62;
// The sea's water (FIX.271): a room of the sea's colour (SeaLevel.SEA_COLOUR; WaterReaches sets it), how fast it grows opaque, the most.
uniform vec3 sea_color : source_color = vec3(0.239, 0.353, 0.420);
uniform float sea_clarity = 3.0;
uniform float sea_opacity = 0.9;
// Toward the deep sea past the rooms' side (UV2.x, WaterReaches.edge_blend(): 1 at the side, 0 half a cell in, along a wandering line):
// the world's deep sea's colour (world_terrain's deep_sea_color; WaterReaches sets it) with its strong waves, opaque, so the rooms' sea
// meets the deep in a blend, not a square edge, and the two looks stay (FEAT.54; the Gulf of Lhun by 110559, 2026-11-12).
uniform vec3 deep_sea_color : source_color = vec3(0.184, 0.325, 0.447);
// The foam at the banks and round anything standing in the water (FEAT.376): how wide its band is (units of water seen through), and
// the most it covers on a lake, on running water and on the sea's water (the surf). Muted and broken, never a ring all round.
uniform float shore_foam_width = 0.6;
uniform float shore_foam_lake = 0.38;
uniform float shore_foam_river = 0.55;
uniform float shore_foam_sea = 0.6;
// The light on a shallow bed (FEAT.376): its colour and how much of it at the most; it fades with the depth, the distance and the night.
uniform vec3 caustic_color : source_color = vec3(0.80, 0.80, 0.68);
uniform float caustic_strength = 0.3;

varying vec3 world_point;
varying vec2 flow;
varying float running;
varying float marsh;
varying float sea;
varying float open_sea;
varying float deep_sea;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float level = VERTEX.y;
	world_point = vec3(at.x, level, at.z);
	// The land's own lift (world_terrain.gdshader's lift_of()): in the world's frame with the grid every height stands as it is.
	VERTEX.y = world_on > 0.5 ? (level - world_focus_height) * world_ramp(at.xz) : level;
	flow = COLOR.rg * 2.0 - 1.0;
	running = COLOR.b;
	marsh = 1.0 - COLOR.a;
	sea = UV.x;
	open_sea = UV2.x;
	deep_sea = UV.y;
}

// How far the fine land lies under the point `xz` of the sheet at `level` (world_terrain.gdshader's land_height() inside its near window,
// whole cells in from its edge), or a large number where the window does not reach (the depth test alone decides there).
float land_under(vec2 xz, float level) {
	if (near_rect.w < 0.5) {
		return 1e6;
	}
	vec2 cell = vec2(xz.x / 16.0 + world_origin.x, -xz.y / 16.0 + world_origin.y);
	vec2 d = vec2(cell.x - near_rect.x, near_rect.y - cell.y);
	if (min(min(d.x, near_rect.z - d.x), min(d.y, near_rect.z - d.y)) < 2.0) {
		return 1e6;
	}
	return level - textureLod(world_near, vec3(d / near_rect.z, 0.0), 0.0).r;
}

// The point behind the sheet in the view's frame (what the scene's depth holds there): the bed, or whatever stands in the water.
vec3 scene_behind(vec2 screen_uv, mat4 inv_projection) {
	float depth = texture(scene_depth, screen_uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(screen_uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(screen_uv * 2.0 - 1.0, depth);
#endif
	vec4 behind = inv_projection * vec4(ndc, 1.0);
	return behind.xyz / behind.w;
}

// Light gathered on a shallow bed by the ripples over it (FEAT.376): a slow web of bright lines on the bed's own position, two layers
// drifting apart so it never repeats as a pattern; 0 to 1. Ridged value noise, cheap (after the store's Stylized Water Shader's idea of
// caustics projected on the bottom; nothing taken from it, which is under its own licence).
float caustics(vec2 bed, float time) {
	float a = 1.0 - abs(noise_d(bed * 0.9 + vec2(time * 0.11, time * 0.05)).x * 2.0 - 1.0);
	float b = 1.0 - abs(noise_d(bed * 1.3 + vec2(4.1, 7.7) - vec2(time * 0.06, time * 0.12)).x * 2.0 - 1.0);
	return pow(a * b, 4.0);
}

void fragment() {
	vec2 p = world_point.xz;
	vec2 way = flow * mix(0.25, 1.2, running);
	// Calm water (the user, 2026-10-18: "shimmering like real bad"): a slow swell and a fine chop, both fading out with the distance, so
	// far water is a plain colour and no glint flickers on it.
	float far = length(VERTEX);
	float near_fade = 1.0 - smoothstep(18.0, 70.0, far);
	vec3 swell = flowing(p * 0.4, way * 0.4, 0.25, 3.1, TIME);
	vec3 chop = flowing(p * 0.8 + vec2(5.3, 1.9), way * 0.8, 0.6, 1.7, TIME + 0.4);
	vec2 slope = (swell.yz * 0.05 + chop.yz * mix(0.01, 0.025, running)) * near_fade;
	vec3 lifted = normalize(vec3(-slope.x, 1.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(lifted, 0.0)).xyz);
	// The sight line's run through the water, turned into depth by how steeply it looks down; never longer than the fine land under the
	// sheet allows (land_under()), and no water where that land stands over it: the shore is the fine land's, not the mesh's.
	vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float down = clamp(dot(normalize(-VERTEX), up_view), 0.15, 1.0);
	float under = land_under(p, world_point.y);
	if (under <= 0.0) {
		discard;
	}
	vec3 behind = scene_behind(SCREEN_UV, INV_PROJECTION_MATRIX);
	// How far the sight line runs through the water, and its share straight down (the water's depth there).
	float through = min(max(length(behind) - length(VERTEX), 0.0), under / down);
	float depth = through * down;
	float alpha = clamp(1.0 - exp(-mix(clarity, marsh_clarity, marsh) * through), 0.0, mix(opacity, marsh_opacity, marsh));
	vec3 shallow_here = mix(srgb_in(shallow_color), srgb_in(marsh_shallow_color), marsh);
	vec3 water = mix(shallow_here, mix(srgb_in(deep_color), srgb_in(marsh_deep_color), marsh), smoothstep(0.05, 0.7, depth));
	water *= 0.97 + (swell.x - 0.5) * 0.05 * near_fade;
	// Moving water (the waterfall rework, MAPEDIT.108: "river and cascade surfaces that show flow direction and speed, a visible
	// current, foam at rocks and narrows"): pale streaks drawn out along the way and carried down it as fast as the water runs
	// (`running`: a reach with a way at the least, more down a drop, most down a ramp of the sheet: a rapid, a cascade); white water
	// breaking where it runs fast; foam where the running water is thin (over a rock or a bar, at the banks of a narrows: the scene's
	// depth under it). None on the sea or a marsh. Near only.
	float moving = running * (1.0 - sea) * (1.0 - marsh);
	vec2 dir = length(flow) > 0.01 ? normalize(flow) : vec2(0.0, 1.0);
	vec2 frame = vec2(dot(p, vec2(-dir.y, dir.x)), dot(p, dir));
	float pace = mix(0.8, 4.5, moving);
	// The streaks' lanes wander with the swell, so none is a ruled line.
	float lane = frame.x + (swell.x - 0.5) * 1.6;
	float lines = noise_d(vec2(lane * 1.8, (frame.y - TIME * pace) * 0.35)).x * 0.65
		+ noise_d(vec2(lane * 3.7 + 5.0, (frame.y - TIME * pace * 1.2) * 0.7)).x * 0.35;
	float streaks = smoothstep(0.6, 0.86, lines) * smoothstep(0.15, 0.6, moving);
	float churn = noise_d(vec2(lane * 2.4, frame.y * 2.4 - TIME * pace * 1.2) + chop.yz).x * 0.6
		+ noise_d(vec2(lane * 5.1 + 3.0, frame.y * 5.1 - TIME * pace * 2.0)).x * 0.4;
	// (soft-edged flecks, never patches: the churn's two octaves with the chop, thresholded high and gently)
	float white = smoothstep(0.6, 1.0, moving) * smoothstep(0.62, 0.9, churn * 0.5 + lines * 0.3 + chop.x * 0.2);
	float thin = (1.0 - smoothstep(0.08, 0.45, depth)) * smoothstep(0.02, 0.12, through);
	float rocks = thin * smoothstep(0.3, 0.8, moving) * smoothstep(0.58, 0.85, churn);
	float foam_here = clamp(streaks * 0.12 + white * 0.45 + rocks * 0.5, 0.0, 0.6) * near_fade;
	water = mix(water, srgb_in(foam_color) * (0.85 + 0.15 * churn) * water_light, foam_here);
	// The sea's water: the sea's colour and its calm waves at the world position (one water with the world's sea across an open side).
	vec2 sea_wave = sea_waves(p, TIME, SEA_CALM);
	vec3 sea_here = mix(srgb_in(sea_color) * sea_wave.x, SEA_CAP, sea_wave.y);
	vec2 open_wave = sea_waves(p, TIME, SEA_STRONG);
	sea_here = mix(sea_here, mix(srgb_in(deep_sea_color) * open_wave.x, SEA_CAP, open_wave.y), open_sea);
	water = mix(water, sea_here, sea);
	// Light on a shallow bed (FEAT.376): where the bed is seen through a little water, by day, near; none past the rooms' side, faint in a
	// marsh's brown water. Laid on the bed under the sheet at the end (the water's colour over it as before), so it brightens the bed.
	// Worked out only where it can show (near, by day, a shallow bed, not the open sea): elsewhere the noise is never read.
	float caustic = 0.0;
	if (water_detail > 0.5 && near_fade > 0.0 && water_sun > 0.0 && depth > 0.02 && depth < 2.6 && open_sea * sea < 0.999) {
		vec3 bed = (INV_VIEW_MATRIX * vec4(behind, 1.0)).xyz;
		// The bed of a river lies about 2 units down in its middle (the beds the bake lets down): the light reaches that far, fading
		// from 1.2, or it would only show in the thin band at the banks, under the foam.
		float shallow_bed = smoothstep(0.02, 0.1, depth) * (1.0 - smoothstep(1.2, 2.5, depth));
		caustic = caustics(bed.xz, TIME) * shallow_bed * caustic_strength * clamp(water_sun, 0.0, 1.0) * near_fade
			* (1.0 - open_sea * sea) * mix(1.0, 0.35, marsh);
	}
	// Foam at the banks and round anything standing in the water (FEAT.376: a rock, a pillar, a pier's post, someone wading): the scene's
	// depth behind the sheet is the same small number there, so one band does both. Broken by noise carried down the reach's way (the
	// flow map's two copies, so it never stretches) and coming and going slowly with the swell, so no ring is drawn all round and nothing
	// shimmers (the user, 2026-10-18); fading out with the distance. A lake's is faint, running water's more, the sea's water a surf that
	// comes up the shore on each swell; none in a marsh, none past the rooms' side.
	// Worked out only where it can show: within its distance, on water thin enough for the band at its widest, not in a marsh or
	// past the rooms' side; elsewhere the noise is never read (the user, 2026-11-27).
	float shore_foam = 0.0;
	if (water_detail > 0.5 && far < 120.0 && through < shore_foam_width * 1.25 && marsh < 0.999 && open_sea * sea < 0.999) {
		vec3 drift = flowing(p * 0.9 + vec2(2.7, 8.1), way * 0.9, 1.1, 2.3, TIME + 1.1);
		float lap = sin(TIME * 0.7 + dot(p, vec2(0.21, 0.13))) * 0.5 + 0.5;
		float sea_lap = sin(sea_phase(p, TIME, vec2(0.992, 0.124), 11.0, 0.0, 0.2)) * 0.5 + 0.5;
		lap = mix(lap, sea_lap, sea);
		float reach_in = 1.0 - through / (shore_foam_width * mix(0.85, 1.25, lap));
		float edge_noise = drift.x * 0.7 + noise_d(p * 0.33 + vec2(TIME * 0.03, 0.0)).x * 0.3;
		float shore = smoothstep(edge_noise - 0.1, edge_noise + 0.1, reach_in) * smoothstep(0.01, 0.04, through);
		float shore_most = mix(mix(shore_foam_lake, shore_foam_river, smoothstep(0.1, 0.5, running)), shore_foam_sea, sea);
		shore_foam = shore * shore_most * (1.0 - marsh) * (1.0 - open_sea * sea) * (1.0 - smoothstep(40.0, 120.0, far));
		water = mix(water, mix(srgb_in(foam_color), SEA_CAP, sea) * (0.9 + 0.1 * drift.x) * water_light, shore_foam);
	}
	alpha = mix(alpha, mix(clamp(1.0 - exp(-sea_clarity * through), 0.0, sea_opacity), 1.0, open_sea), sea);
	// The sky at a glancing angle (Schlick, F0 0.02), held under 0.22 so the water keeps its own colour.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = min(0.02 + 0.98 * pow(1.0 - facing, 5.0), 0.22);
	// Where Graphics > Water is on and the ray meets the scene (water_ssr.gdshaderinc), that share of the sky is the
	// bank, the trees, the swimmer mirrored instead: light from the drawn scene, so written as emission, the albedo's share taken
	// out. Ripples break it up (the normal above); the map's camera, looking down, gets next to none of it (the Fresnel share).
	vec4 mirrored = fresnel < 0.03 ? vec4(0.0) : water_reflection(scene_depth, VERTEX, NORMAL, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, ssr_jitter(FRAGCOORD.xy));
	float mirror = fresnel * mirrored.a;
	vec3 color = water * (1.0 - fresnel) + water_sky * (fresnel - mirror);
	// The bed's light seen through the water (FEAT.376): the sheet hides a bed under more than a few hundredths of water, so half of
	// the light is laid on the sheet too, as the water would show it (the reflection, emission, stays on top of it).
	color = mix(color, srgb_in(caustic_color), caustic * 0.5);
	// A soft wet band where the water is thinnest at the bank: the bed's colour darkened, as wet earth, broken by a slow noise; it gives
	// way where the foam lies (FEAT.376), so the foam stays pale.
	float band = (1.0 - smoothstep(0.02, 0.22, through)) * (1.0 - sea);
	band *= 1.0 - clamp(shore_foam * 2.0, 0.0, 1.0);
	float broken = 0.75 + 0.25 * noise_d(p * 0.3).x;
	color = mix(color, shallow_here * 0.7, band * 0.5 * broken);
	alpha = max(alpha, band * 0.35);
	// Foam shows on water too thin to show its colour.
	alpha = max(alpha, max(foam_here, shore_foam) * 0.85 * smoothstep(0.0, 0.05, through));
	// The very edge fades in over a few hundredths, so the shore is soft, not a cut line.
	alpha *= smoothstep(0.0, 0.05, through);
	// Past the rooms (no room of the world stands there, FIX.298) the world's deep sea under the sheet is the water: the sheet fades out
	// over the lattice quad across the rooms' side.
	alpha *= 1.0 - deep_sea * sea;
	// The light on the bed (FEAT.376) as a layer under the sheet: what the sheet lets through of it is added over the bed.
	float bed_light = caustic * (1.0 - deep_sea * sea) * (1.0 - alpha);
	float shown = alpha + bed_light;
	color = (color * alpha + srgb_in(caustic_color) * bed_light) / max(shown, 0.0001);
	// (the mirrored light is the sheet's own, so it keeps the sheet's share of the blend, not the bed light's)
	float sheet_share = alpha / max(shown, 0.0001);
	alpha = shown;
	ALBEDO = to_output(color);
	EMISSION = mirrored.rgb * mirror * (1.0 - band * 0.5) * sheet_share;
	ALPHA = alpha;
	ROUGHNESS = 0.6;
	SPECULAR = 0.2;
}
