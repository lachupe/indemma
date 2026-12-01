// Screen-space reflections on the water (Game > Graphics > Water, GraphicsSettings.water_ssr_steps()).
// The water is drawn see-through (blend_mix, depth_draw_never), and the engine's own Environment SSR reflects on opaque
// surfaces only, so the reflection is marched here, in the water's own fragment(): from the water's point along the sight
// line turned about the ripples' normal, in view space, a step at a time projected onto the screen; where the scene's depth
// stands in front of the ray it has met the bank, a tree, a house or a swimmer, and the colour drawn there is what the
// water mirrors. Where the ray leaves the screen or meets nothing the sky colour (water_sky) stays, as before.
// The technique follows marcelb's Transparent SSR Water Shader for Godot (github.com/marcelb/GodotSSRWater, MIT,
// (c) 2023 Marcel Bankmann); written anew here, with the steps growing with the distance, a jittered start, a refine of
// the hit and the fades the water needs (the screen's edge, the ray's length, rays turned back to the camera).
//
// The caller includes colour_space.gdshaderinc first and declares its own depth texture (hint_depth_texture).
// The reflection is light, not paint: the colour comes from the drawn (lit, linear) scene, so the caller writes it to
// EMISSION and takes the same share out of ALBEDO; the Fresnel share of the caller decides how much (strong only at a
// glancing look, as from the character's own eyes; next to nothing from the map's camera looking down). It never
// touches ALPHA: the bed and whoever swims there are seen through the water as without it.
#ifndef WATER_SSR_INCLUDED
#define WATER_SSR_INCLUDED

// How many steps a ray takes (GraphicsSettings: 0 off, the "low" and "high" counts); 0 on Compatibility, whose fragment()
// runs in sRGB and whose screen copy is not the lit scene's.
global uniform float water_ssr;
uniform sampler2D ssr_screen : hint_screen_texture, filter_linear, repeat_disable;

// How far a ray runs, in units (16 a cell) per step it takes: Low (16 steps) 128, eight cells, High (32 steps) 256, sixteen,
// so a far shore, an island or the hills across a bay show in open water (the user, 2026-11-27: four cells left most of it
// the sky's colour). How thick a thing the depth buffer shows is taken to be behind its face, at the least and per unit of
// the ray (a step further out may pass a thin trunk's back).
const float SSR_REACH_PER_STEP = 8.0;
const float SSR_THICK = 0.6;
const float SSR_THICK_PER_UNIT = 0.08;

// The view-space point the depth texture holds at `uv`.
vec3 ssr_scene_at(sampler2D depth_texture, vec2 uv, mat4 inv_projection) {
	float depth = textureLod(depth_texture, uv, 0.0).r;
	vec4 at = inv_projection * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return at.xyz / at.w;
}

vec2 ssr_uv_of(vec3 view_point, mat4 projection) {
	vec4 clip = projection * vec4(view_point, 1.0);
	return clip.xy / clip.w * 0.5 + 0.5;
}

// The reflection at the water's view-space point `from` with the view-space normal `normal`: rgb the scene's linear colour
// where the ray meets it, a how sure the hit is (0 a miss: the caller keeps its sky). `jitter` 0..1 per pixel shifts the
// steps, so their banding turns to a fine grain the frame's own noise hides.
vec4 water_reflection(sampler2D depth_texture, vec3 from, vec3 normal, mat4 projection, mat4 inv_projection, float jitter) {
	float steps = water_ssr;
	if (steps < 1.0 || !COLOUR_SPACE_LINEAR) {
		return vec4(0.0);
	}
	vec3 dir = normalize(reflect(normalize(from), normal));
	// A ray turned back toward the camera meets mostly what the screen does not hold (the camera's own side): faded out.
	float toward = smoothstep(0.55, 0.15, dir.z);
	if (toward <= 0.0) {
		return vec4(0.0);
	}
	float last = 0.0;
	float reach = SSR_REACH_PER_STEP * steps;
	vec2 hit_uv = vec2(-1.0);
	float hit_at = 0.0;
	for (float i = 0.0; i < 64.0; i += 1.0) {
		if (i >= steps) {
			break;
		}
		// The steps grow with the distance: fine near the water, where a bank's foot meets it, coarse far out.
		float s = (i + jitter) / steps;
		float t = reach * s * s;
		vec3 p = from + dir * t;
		if (p.z >= -0.05) {
			break;
		}
		vec2 uv = ssr_uv_of(p, projection);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
			break;
		}
		float behind = ssr_scene_at(depth_texture, uv, inv_projection).z - p.z;
		if (behind > 0.0 && behind < SSR_THICK + SSR_THICK_PER_UNIT * t + (t - last)) {
			// Halve the last step's span four times for the face itself.
			float lo = last;
			float hi = t;
			for (int k = 0; k < 4; k++) {
				float mid = 0.5 * (lo + hi);
				vec3 q = from + dir * mid;
				if (ssr_scene_at(depth_texture, ssr_uv_of(q, projection), inv_projection).z - q.z > 0.0) {
					hi = mid;
				} else {
					lo = mid;
				}
			}
			hit_at = hi;
			hit_uv = ssr_uv_of(from + dir * hi, projection);
			break;
		}
		last = t;
	}
	if (hit_uv.x < 0.0) {
		return vec4(0.0);
	}
	// Fades: near the screen's edge (what lies past it is unknown), and toward the ray's end.
	vec2 edge = min(hit_uv, 1.0 - hit_uv);
	float sure = smoothstep(0.0, 0.08, min(edge.x, edge.y));
	sure *= 1.0 - smoothstep(0.75, 1.0, hit_at / reach);
	sure *= toward;
	return vec4(textureLod(ssr_screen, hit_uv, 0.0).rgb, sure);
}

// A per-pixel shift for the steps (interleaved gradient noise).
float ssr_jitter(vec2 frag) {
	return fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715))));
}

#endif
