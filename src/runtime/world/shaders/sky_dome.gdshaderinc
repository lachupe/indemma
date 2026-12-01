// The dome's body, shared by sky.gdshader (the flat cloud layer) and sky_volumetric.gdshader (the same sky, its clouds
// ray-marched in the half-resolution pass: Game > Graphics > Sky clouds, FEAT.378). Each of the two says
// `shader_type sky` and its render modes, and the volumetric one defines VOLUMETRIC_CLOUDS before including this.

// Every colour here is authored in sRGB, as the Compatibility renderer runs a sky shader, and turned linear once
// at the end on Forward+ and Mobile, which read the sky's COLOR as linear (colour_space.gdshaderinc).
#define COLOUR_SPACE_SKY
#include "res://src/runtime/world/shaders/colour_space.gdshaderinc"

// The sky over open ground. SkyDome sets every value from MapLighting, once a frame; nothing
// here runs on the shader's own clock, so a captured frame is the frame the game showed.
//
// East is +X, south +Z and up +Y, as SkyModel's vectors are.

// The dome's own colours, straight up and along the horizon, and the plain backdrop below it.
uniform vec3 zenith_color : source_color = vec3(0.27, 0.46, 0.74);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.75, 0.84);
uniform vec3 ground_color : source_color = vec3(0.19, 0.23, 0.25);
// How much of the dome shows above the horizon: all of it in the open, none under a roof or
// rock, and none once the camera is pulled back to read the map.
uniform float presence : hint_range(0.0, 1.0) = 1.0;
// Weather fog over all of it.
uniform float haze : hint_range(0.0, 1.0) = 0.0;
uniform vec3 haze_color : source_color = vec3(0.5, 0.5, 0.5);

// Where the sun truly is, even under the horizon: the moon's lit side faces it.
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
// How much of the disc shows: none under the horizon, less through cloud.
uniform float sun_disc : hint_range(0.0, 1.0) = 1.0;
// The cosine of the disc's angular radius.
uniform float sun_cos = 0.9996;
// A sunrise's or a sunset's glow, along the horizon towards the sun.
uniform vec3 glow_color : source_color = vec3(1.0, 0.62, 0.40);
uniform float glow : hint_range(0.0, 1.0) = 0.0;
// How much the scattering model shapes the dome around the sun (below): none at night, under
// overcast or in the Darkness, where there is no sunlit air to see.
uniform float atmosphere : hint_range(0.0, 1.0) = 0.0;

uniform vec3 moon_direction = vec3(0.0, -1.0, 0.0);
// Angular radius, in radians.
uniform float moon_radius = 0.04;
uniform float moon_disc : hint_range(0.0, 1.0) = 0.0;
uniform vec3 moon_color : source_color = vec3(0.86, 0.89, 0.96);
// How dark the sky behind the moon is, 0 by day to 1 at night: its unlit side shows only then.
uniform float night : hint_range(0.0, 1.0) = 0.0;

uniform float stars : hint_range(0.0, 1.0) = 0.0;
// How far the stars have turned about the pole, in radians.
uniform float star_turn = 0.0;

uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.0;
uniform vec2 cloud_offset = vec2(0.0);
uniform vec3 cloud_light : source_color = vec3(0.92, 0.93, 0.95);
uniform vec3 cloud_shade : source_color = vec3(0.52, 0.55, 0.60);
// What lights the clouds' edges: the sun by day, the moon at night, and how strongly.
uniform vec3 cloud_lamp = vec3(0.0, 1.0, 0.0);
uniform vec3 cloud_lamp_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float cloud_lamp_light : hint_range(0.0, 1.0) = 0.0;

// The Necromancer's clouds: a churning shroud of their own, under everything else.
uniform float darkness : hint_range(0.0, 1.0) = 0.0;
uniform vec2 darkness_offset = vec2(0.0);

#ifdef VOLUMETRIC_CLOUDS
// The volumetric clouds' fine 3D detail (SkyDome.detail()), which wears their edges; and how much the volume is drawn
// instead of the flat layer: 0 under a roof, while the map is read, or eased between.
uniform sampler3D cloud_detail : repeat_enable, filter_linear;
uniform float volume : hint_range(0.0, 1.0) = 0.0;
#endif

// Lightning overhead, lighting the clouds from inside; and a storm seen from afar, lighting
// the horizon on one side.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float distant_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec2 distant_bearing = vec2(0.0, 1.0);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

// The stars turn about the celestial pole, due north and fifty degrees up.
vec3 turned(vec3 d) {
	vec3 axis = vec3(0.0, 0.766, -0.643);
	float c = cos(star_turn);
	float s = sin(star_turn);
	return d * c + cross(axis, d) * s + axis * dot(axis, d) * (1.0 - c);
}

// A star in some of the cells a sphere passes through: how far through its cell the sphere
// passes decides how bright a star looks, which is all the variety a sky needs.
float star_field(vec3 d) {
	vec3 q = turned(d) * 120.0;
	vec3 cell = floor(q);
	float h = hash13(cell);
	if (h < 0.962) {
		return 0.0;
	}
	vec3 centre = 0.5 + (hash33(cell) - 0.5) * 0.6;
	// One or two pixels across at a first-person view's width, so a star stays a star.
	float size = mix(0.12, 0.26, fract(h * 53.1));
	return (1.0 - smoothstep(size * 0.2, size, length(fract(q) - centre))) * mix(0.4, 1.3, fract(h * 97.3));
}

// The air's light around the sun, after Sky3D's atmosphere (Common.gdshaderinc and SkyMaterial.gdshader,
// MIT: Copyright (c) 2023-2026 Cory Petkovsek and Contributors, Copyright (c) 2021 J. Cuellar;
// https://github.com/TokisanGames/Sky3D): Rayleigh and Mie scattering over a simple optical depth. Its colours
// are not used as they come out: the dome keeps MapLighting's own (muted) zenith and horizon, and the model
// only says how much brighter, and of what tint, each part of the sky is than the plain gradient there.
const float RAYLEIGH_ZENITH_LENGTH = 8.4e3;
const float MIE_ZENITH_LENGTH = 1.25e3;
const vec3 BETA_RAY = vec3(0.00001, 0.00001, 0.00003) * 0.7;
const vec3 BETA_MIE = vec3(0.00000003038);
// The Mie phase's constant parts, as Sky3D has them: a strong forward lobe round the sun.
const vec3 MIE_PARTIAL = vec3(0.36, 1.64, 1.6);

float rayleigh_phase(float mu) {
	return 3.0 / (8.0 * PI) * (1.0 + mu * mu);
}

float mie_phase(float mu) {
	return 4.0 * PI * MIE_PARTIAL.x * pow(max(MIE_PARTIAL.y - MIE_PARTIAL.z * mu, 0.0001), -1.5);
}

// The light the air scatters towards the eye along `d` (Sky3D's calc_atmospheric_scatter, day part).
vec3 scatter(vec3 d, vec3 sun) {
	float y = max(0.03, d.y + 0.03);
	float sr = RAYLEIGH_ZENITH_LENGTH / y;
	float sm = MIE_ZENITH_LENGTH / y;
	vec3 extinction = clamp(exp(-(BETA_RAY * sr + BETA_MIE * sm)), 0.0, 1.0);
	float low = clamp(1.0 - sun.y, 0.0, 1.0);
	vec3 through = mix(1.0 - extinction, (1.0 - extinction) * extinction, mix(0.35, 1.0, low));
	float mu = dot(d, sun);
	vec3 phase = (BETA_RAY * rayleigh_phase(mu) + BETA_MIE * mie_phase(mu)) / (BETA_RAY + BETA_MIE);
	vec3 light = phase * through;
	return mix(light, light * (1.0 - extinction), 0.5) + vec3(0.00001);
}

// How the air changes the gradient at `d`: the model's sky there over the model's own gradient, made as the
// dome's is, between the horizon square to the sun and the zenith. So the gradient keeps its colours on average
// and gains what a gradient alone cannot show: a brighter, whiter sky towards the sun and a dimmer one opposite.
// Only the brightness is taken, softened, and the whitening near the sun: the model's own hues (its lavender
// twilights, its cyan aureole) are not the muted sky this world keeps. x is the brightness, y the whitening.
vec2 air(vec3 d, float t) {
	vec3 sun = normalize(sun_direction);
	vec2 across = normalize(vec2(-sun.z, sun.x) + vec2(0.00001, 0.0));
	vec3 side = normalize(vec3(across.x, 0.0, across.y));
	vec3 model_gradient = mix(scatter(side, sun), scatter(vec3(0.0, 1.0, 0.0), sun), t);
	vec3 ratio = scatter(d, sun) / model_gradient;
	// Eased towards a ceiling, never cut at one, so the aureole fades out with no rim.
	float x = log(max(dot(ratio, vec3(0.3333)), 0.001)) * 0.4;
	float brightness = exp(x > 0.0 ? x / (1.0 + x / 0.14) : x / (1.0 - x / 0.2));
	// The forward Mie lobe is grey where the Rayleigh sky is blue: red gaining on blue is the aureole.
	float whitening = clamp((ratio.r - ratio.b) / max(ratio.b, 0.001), 0.0, 1.0);
	return vec2(brightness, whitening);
}

// The cloud pattern where the eye looks, before cover is applied. The layer is a plane overhead, so its pattern
// shrinks towards the horizon as a real one does. A slow, wide bend of the pattern (Skydome's idea of a warp)
// rolls the noise into billows rather than an even sheet.
float cloud_pattern(vec2 a, out vec2 bend) {
	bend = vec2(texture(cloud_noise, a * 0.21 + vec2(0.17, 0.53)).r,
		texture(cloud_noise, a * 0.21 + vec2(0.71, 0.29)).r) - 0.5;
	a += bend * 0.09;
	return texture(cloud_noise, a).r * 0.62
		+ texture(cloud_noise, a * 2.3 + vec2(0.31, 0.77) + cloud_offset * 0.4).r * 0.28
		+ texture(cloud_noise, a * 5.1 - cloud_offset * 0.2).r * 0.10;
}

// The same pattern a little way towards the light, with the bend already found and the fine detail left out:
// more cloud there is cloud between this point and the light.
float cloud_pattern_towards(vec2 a, vec2 bend) {
	a += bend * 0.09;
	return texture(cloud_noise, a).r * 0.62
		+ texture(cloud_noise, a * 2.3 + vec2(0.31, 0.77) + cloud_offset * 0.4).r * 0.28 + 0.05;
}

float cloud_threshold(float cover) {
	return mix(0.78, 0.16, cover);
}

// Cloud where the pattern is `n`, 0 to 1, and how thick it is there.
float cloud_density(float n, float cover, out float thick) {
	float threshold = cloud_threshold(cover);
	thick = smoothstep(threshold + 0.05, threshold + 0.45, n);
	float density = smoothstep(threshold, threshold + 0.22, n);
	// A sky that is all cloud has no gaps left in it.
	return mix(density, 1.0, smoothstep(0.7, 1.0, cover) * 0.85);
}

vec3 draw_moon(vec3 d, vec3 col) {
	if (moon_disc <= 0.001) {
		return col;
	}
	vec3 m = normalize(moon_direction);
	if (dot(d, m) < cos(moon_radius * 7.0)) {
		return col;
	}
	vec3 side = abs(m.y) > 0.999 ? vec3(1.0, 0.0, 0.0) : normalize(cross(m, vec3(0.0, 1.0, 0.0)));
	vec3 rise = cross(side, m);
	vec2 p = vec2(dot(d, side), dot(d, rise)) / moon_radius;
	float r2 = dot(p, p);
	// A halo round it at night, as wide as the moon is bright.
	col += srgb_in(moon_color) * moon_disc * night * 0.10 * exp(-r2 * 0.18);
	// and a wide, faint glow of moonlit air about it.
	col += srgb_in(moon_color) * moon_disc * night * 0.035 * exp(-sqrt(r2) * 0.45);
	if (r2 >= 1.0) {
		return col;
	}
	// The face is a sphere lit from wherever the sun is, so its phase and which side is lit
	// both follow from where the two stand.
	float z = sqrt(1.0 - r2);
	vec3 n = normalize(p.x * side + p.y * rise - z * m);
	float lit = smoothstep(-0.04, 0.10, dot(n, normalize(sun_direction)));
	float maria = texture(cloud_noise, p * 0.23 + vec2(0.61, 0.27)).r;
	vec3 face = srgb_in(moon_color) * mix(0.68, 1.0, smoothstep(0.38, 0.66, maria)) * 1.2;
	// The unlit side hides the stars behind it at night, and by day is only sky.
	vec3 dark_side = mix(col, col * 0.35 + srgb_in(moon_color) * 0.025, night);
	vec3 moon = mix(dark_side, face, lit);
	return mix(col, moon, (1.0 - smoothstep(0.9, 1.0, r2)) * moon_disc);
}

#ifdef VOLUMETRIC_CLOUDS
// The volumetric clouds (FEAT.378): the flat layer's own pattern, cover and drift, given depth. The march runs through
// a slab from the flat layer's plane (VOLUME_BASE) up to VOLUME_TOP, in the plane's own measure: a point's xz is where
// the flat layer would put it, so both looks agree on where the clouds and the gaps are. A cloud rises where the
// pattern is strongest above the cover's threshold, so heaped clouds have tall tops and thin ones stay low; the 3D
// detail wears their edges. After clayjohn's godot-volumetric-cloud-demo (MIT, Copyright (c) 2007-2021 Juan Linietsky,
// Ariel Manzur, Copyright (c) 2014-2021 Godot Engine contributors; https://github.com/clayjohn/godot-volumetric-cloud-demo):
// a march between two levels with fewer steps towards the horizon, Beer's law towards the light with a softer second
// lobe, drawn in the sky's half-resolution pass. No clock: the drift is cloud_offset, the jitter is hashed from the pixel.
const float VOLUME_BASE = 1.0;
const float VOLUME_TOP = 1.55;
const float VOLUME_THICKNESS = 7.0;

// The cloud's density at `p` (xz on the plane's measure, y the height), 0 to 1, and the plane's pattern there.
float volume_density(vec3 p, float threshold, float overcast, out vec2 bend, out float n) {
	vec2 a = p.xz * 0.5 + cloud_offset;
	n = cloud_pattern(a, bend);
	float h = clamp((p.y - VOLUME_BASE) / (VOLUME_TOP - VOLUME_BASE), 0.0, 1.0);
	float over = n - threshold;
	// Its top as high as the pattern stands over the threshold; a flat-ish base. An overcast is a deck, still thicker
	// and denser where the pattern is strong, so it keeps the flat layer's streaks and bodies.
	float strong = smoothstep(0.30, 0.80, n);
	float top = mix(clamp(over / 0.30, 0.0, 1.0), 0.40 + 0.45 * strong, overcast);
	float profile = smoothstep(0.0, 0.10, h) * (1.0 - smoothstep(top * 0.55, top + 0.02, h));
	float body = mix(smoothstep(0.0, 0.22, over), 0.35 + 0.65 * strong, overcast * 0.85);
	float detail = texture(cloud_detail, vec3(p.x * 2.3, p.y * 3.1, p.z * 2.3) + vec3(cloud_offset.x, 0.0, cloud_offset.y) * 1.6).r;
	return clamp(body * profile - detail * 0.35 * (1.0 - body * profile), 0.0, 1.0);
}

// The clouds seen along `d`, from the ground: the light they send the eye, and how much of the sky behind they hide.
vec4 volume_clouds(vec3 d, vec2 pixel) {
	float yb = max(d.y, 0.0) + 0.1;
	float steps = mix(20.0, 30.0, clamp(d.y * 2.5, 0.0, 1.0));
	float s0 = VOLUME_BASE / yb;
	float ds = (VOLUME_TOP - VOLUME_BASE) / yb / steps;
	float threshold = cloud_threshold(cloud_cover);
	float overcast = smoothstep(0.7, 1.0, cloud_cover);
	vec3 lamp = normalize(cloud_lamp);
	// A forward lobe round the light and a little light scattered back, as clayjohn stacks them.
	float facing = dot(d, lamp);
	float phase = 0.55 + 0.9 * pow(max(facing, 0.0), 6.0) + 0.15 * max(-facing, 0.0);
	vec3 light = srgb_in(cloud_light);
	vec3 shade = srgb_in(cloud_shade);
	vec3 lamp_color = srgb_in(cloud_lamp_color);
	vec3 bolt = vec3(0.80, 0.84, 1.0);
	float through = 1.0;
	vec3 seen = vec3(0.0);
	float s = s0 + ds * hash13(vec3(pixel, 7.0));
	for (int i = 0; i < 30; i++) {
		if (float(i) >= steps || through < 0.03) {
			break;
		}
		vec3 p = vec3(d.x * s, yb * s, d.z * s);
		vec2 bend;
		float n;
		float density = volume_density(p, threshold, overcast, bend, n);
		if (density > 0.005) {
			float h = clamp((p.y - VOLUME_BASE) / (VOLUME_TOP - VOLUME_BASE), 0.0, 1.0);
			// The cloud between here and the light, from two looks towards it.
			vec2 b2;
			float n2;
			float near = volume_density(p + lamp * 0.05, threshold, overcast, b2, n2);
			float far = volume_density(p + lamp * 0.16, threshold, overcast, b2, n2);
			float depth = (near + far) * 1.6;
			float lit = max(exp(-depth * 2.2), exp(-depth * 0.6) * 0.55);
			// Bodies shaded from below, tops lit; the light's own share on top; the storm darkens them through
			// cloud_shade, as it does the flat layer.
			vec3 color = mix(shade, light, smoothstep(0.0, 0.8, h) * 0.6 + 0.35);
			// Where the pattern is heavy the cloud is thick above too, and its underside dark, as the flat layer's is.
			color = mix(color, shade * 0.85, smoothstep(0.45, 0.85, n) * 0.4);
			color += lamp_color * lit * phase * 0.55 * cloud_lamp_light;
			color = mix(color, shade * 0.85, (1.0 - lit) * 0.35 * cloud_lamp_light);
			// Lightning lights them from inside: the deeper in, the more of it.
			color = mix(color, bolt, flash * (0.35 + 0.55 * (1.0 - lit)));
			float taken = 1.0 - exp(-density * VOLUME_THICKNESS * ds);
			seen += through * taken * color;
			through *= 1.0 - taken;
		}
		s += ds;
	}
	float alpha = 1.0 - through;
	// Far clouds are seen through more air, take the horizon's colour, and fade into the band along it, as the flat
	// layer's do.
	float low = 1.0 - smoothstep(0.0, 0.3, d.y);
	seen = mix(seen, srgb_in(horizon_color) * alpha, low * 0.45);
	float fade = mix(0.6, 1.0, smoothstep(-0.02, 0.12, d.y));
	return vec4(seen * fade, alpha * fade);
}
#endif

void sky() {
	vec3 d = normalize(EYEDIR);
#ifdef VOLUMETRIC_CLOUDS
	// The half-resolution pass draws only the volume (the sky processor may not return early); the full pass lays it
	// over the dome below.
	if (AT_HALF_RES_PASS) {
		vec4 v = vec4(0.0);
		if (volume > 0.001 && cloud_cover > 0.001 && d.y > -0.02) {
			v = volume_clouds(d, FRAGCOORD.xy);
		}
		COLOR = v.rgb;
		ALPHA = v.a;
	} else {
#endif
	float up = d.y;
	float height = max(up, 0.0);
	float t = pow(clamp(up, 0.0, 1.0), 0.5);
	vec3 horizon = srgb_in(horizon_color);
	vec3 col = mix(horizon, srgb_in(zenith_color), t);
	if (atmosphere > 0.001) {
		vec2 lit = air(d, t);
		col *= mix(1.0, lit.x, atmosphere);
		col = mix(col, vec3(dot(col, vec3(0.299, 0.587, 0.114))) * 1.04, lit.y * 0.5 * atmosphere);
	}
	// The thickest air lies along the horizon: a pale band just above it, which also softens the edge where the
	// dome meets the flat backdrop.
	float band = exp(-height * 14.0);
	col = mix(col, horizon * 1.05 + vec3(0.01), band * 0.25);

	vec2 flat_eye = normalize(d.xz + vec2(0.00001, 0.0));
	vec2 flat_sun = normalize(sun_direction.xz + vec2(0.00001, 0.0));
	float towards_sun = max(dot(flat_eye, flat_sun), 0.0);
	col += srgb_in(glow_color) * glow * pow(towards_sun, 3.0) * exp(-height * 6.0);

	col += vec3(stars * star_field(d) * smoothstep(0.0, 0.2, up));
	col = draw_moon(d, col);

	float sc = dot(d, normalize(sun_direction));
	float disc = smoothstep(sun_cos - 0.00008, sun_cos + 0.00004, sc);
	// Darker and warmer towards its rim, as the sun's own disc is.
	float rim = clamp(sqrt(max(1.0 - sc * sc, 0.0)) / sqrt(max(1.0 - sun_cos * sun_cos, 1e-8)), 0.0, 1.0);
	float limb = sqrt(max(1.0 - rim * rim, 0.0));
	vec3 face = srgb_in(sun_color) * 1.6 * mix(vec3(0.78, 0.70, 0.62), vec3(1.0), 0.4 + 0.6 * limb);
	col = mix(col, face, disc * sun_disc);
	col += srgb_in(sun_color) * sun_disc * (pow(max(sc, 0.0), 800.0) * 0.5 + pow(max(sc, 0.0), 24.0) * 0.12);

	// The clouds' plane, seen from under it.
	vec2 uv = d.xz / (height + 0.1);
	// How much of the volume shows instead of the flat layer: never in the cubemap (the radiance map, which nothing
	// here lights with), so that and the flat look cost what they always did.
	float volumetric = 0.0;
#ifdef VOLUMETRIC_CLOUDS
	volumetric = AT_CUBEMAP_PASS ? 0.0 : volume;
	vec3 under = col;
#endif
	if (cloud_cover > 0.001 && volumetric < 0.999) {
		vec2 a = uv * 0.5 + cloud_offset;
		vec2 bend;
		float n = cloud_pattern(a, bend);
		float thick;
		float density = cloud_density(n, cloud_cover, thick);
		density *= mix(0.6, 1.0, smoothstep(-0.02, 0.12, up));
		vec3 cloud = mix(srgb_in(cloud_light), srgb_in(cloud_shade), thick);
		if (cloud_lamp_light > 0.001) {
			// Lit edges and shaded bodies (Sky3D's and Skydome's cloud light, as a single look-up): the pattern a
			// step towards the light says how much cloud the light passes through to reach this point.
			vec3 lamp = normalize(cloud_lamp);
			vec2 towards = lamp.xz * min(length(lamp.xz) / max(lamp.y + 0.25, 0.25), 1.6) * 0.035;
			float n_lamp = cloud_pattern_towards(a + towards, bend);
			float threshold = cloud_threshold(cloud_cover);
			float between = max(n_lamp - threshold, 0.0);
			// Beer's law over the cloud in the way: the far side of a billow is in its own shadow.
			float shadow = 1.0 - exp(-between * 5.0);
			// Where the cloud thins towards the light, the edge faces it and catches it.
			float edge = smoothstep(0.0, 0.10, n - n_lamp) * (1.0 - thick * 0.6);
			vec3 lamp_color = srgb_in(cloud_lamp_color);
			cloud = mix(cloud, srgb_in(cloud_shade) * 0.85, shadow * 0.55 * cloud_lamp_light);
			cloud += lamp_color * edge * 0.28 * cloud_lamp_light;
			// The silver lining: thin cloud before the light glows with it.
			float lining = pow(max(dot(d, lamp), 0.0), 8.0);
			cloud += lamp_color * lining * 0.30 * cloud_lamp_light * (1.0 - thick);
		}
		cloud = mix(cloud, vec3(0.80, 0.84, 1.0), flash * (0.4 + 0.6 * thick));
		// Far clouds are seen through more air, and take the horizon's colour.
		cloud = mix(cloud, horizon, (1.0 - smoothstep(0.0, 0.3, up)) * 0.45);
		col = mix(col, cloud, density);
	}
#ifdef VOLUMETRIC_CLOUDS
	if (cloud_cover > 0.001 && volumetric > 0.001) {
		vec4 v = HALF_RES_COLOR;
		col = mix(col, under * (1.0 - v.a) + v.rgb, volumetric);
	}
#endif
	if (darkness > 0.001) {
		vec2 b = uv * 0.28 + darkness_offset;
		float churn = texture(cloud_noise, b).r * 0.6
			+ texture(cloud_noise, b * 2.7 + vec2(0.13, 0.57) - darkness_offset * 0.5).r * 0.4;
		float shroud = clamp(smoothstep(0.30, 0.60, churn) * 0.5 + 0.55, 0.0, 1.0) * darkness;
		vec3 smoke = mix(vec3(0.035, 0.025, 0.022), vec3(0.11, 0.065, 0.048), smoothstep(0.35, 0.8, churn));
		// An ember light low down, as if fires burned under it.
		smoke += vec3(0.20, 0.06, 0.02) * exp(-height * 10.0) * 0.5;
		smoke = mix(smoke, vec3(0.45, 0.40, 0.46), flash * 0.5);
		col = mix(col, smoke, shroud);
	}
	col += vec3(0.50, 0.53, 0.62) * flash * 0.35;
	if (distant_flash > 0.001) {
		float towards = max(dot(flat_eye, normalize(distant_bearing)), 0.0);
		col += vec3(0.70, 0.75, 0.92) * distant_flash * pow(towards, 5.0) * exp(-height * 5.0);
	}

	float above = smoothstep(-0.05, 0.02, up);
	col = mix(srgb_in(ground_color), col, above * presence);
	COLOR = to_output(mix(col, srgb_in(haze_color), haze));
#ifdef VOLUMETRIC_CLOUDS
	}
#endif
}
