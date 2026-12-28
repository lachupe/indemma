// The dark of every opening (FIX.715): one shader for every way in drawn dark (OpeningDark), its colour from opening_dark.gdshaderinc.
// The opening's shape comes from the piece it is drawn on, never a fixed oval or square, by `shape`:
//   0 a volume set behind its opening (a box, a half sphere, a cylinder): its rim from the mesh's own bounds (`centre`, `half_size`, in
//     the mesh's units) across the axis it recedes along (`facing`, the axis only: what shows through the opening is the face toward
//     it): lighter at the opening's rim, darker toward its middle;
//   1 an arch panel (a cave mouth's inset, MouthFrame.dark(); a rock's veil, RockMass.veil()): its UV in the opening's units, x across
//     from the middle, y up from the floor; straight sides to `spring`, a round crown of half width `half_width`;
//   2 a flat opening (a hole on the land, a shaft's or a pit's floor, a mouth's quad): its UV 0..1 across the opening, deeper toward
//     its middle;
//   4 a shaft's wall (the ways' wells, RoomWaysBuilder lining()): its UV.y 0 at the lip, 1 at the bottom: the stone round it at the
//     lip, going down into the dark;
//   3 a fan of its own outline (a recess's ragged back, PlaceEnvelope.back_of()): the vertex colour's red is the rim, 0 at the fan's
//     foot, 1 on its outline.
//   5 the panel behind an open way between built spaces (OpeningDark.passage()): a short stone passage traced along the view ray
//     through the opening, flagged floor, coursed walls and a vault fading into the dark; `gate` = half width, height, floor, setback,
//     `facing` the way in, `floor_tint` the floor's stone;
// Lit, diffuse only: no shine, no glow; it darkens with the night as the rock round it does.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://src/shared/world/shaders/colour_space.gdshaderinc"
#include "res://src/runtime/world/shaders/opening_dark.gdshaderinc"

// The rock round the opening (sRGB, set from a Color): the haze at the rim is tinted by it.
uniform vec3 tint : source_color = vec3(0.5, 0.5, 0.5);
// The dark's own colours (CaveLight.OPENING_DEEP, OPENING_HAZE; OpeningDark sets them on every material): the far inside's umber and
// the rim's haze. No default of their own here: a material without them is black, and OpeningDark is the only maker.
uniform vec3 deep : source_color;
uniform vec3 haze : source_color;
uniform int shape = 0;
uniform vec3 centre = vec3(0.0);
uniform vec3 half_size = vec3(0.5);
uniform vec3 facing = vec3(0.0, 0.0, -1.0);
uniform float half_width = 1.3;
uniform float spring = 2.0;
uniform float lift = 0.0;
uniform vec3 cut = vec3(0.0);
uniform vec3 cut_into = vec3(0.0, 0.0, -1.0);
uniform vec3 floor_tint : source_color = vec3(0.5);
uniform vec4 gate = vec4(1.0, 2.5, 0.0, 0.45);

const float PASSAGE_LONG = 3.0;
const float FLAG_LONG = 0.75;
const float COURSE_HIGH = 0.5;

varying vec3 at;
varying vec3 from;

// A floor going in seen through an opening: a wedge from the sill (`up` 0) the full width (`side` -1..1 across), narrowing to the point
// where the way vanishes at `vanish` of the opening's height, fading as it goes; its edge rough with the noise at `p`. Beside it, fainter,
// the way's walls closing in.
float opening_path(float up, float side, float vanish, vec2 p) {
	float along = clamp(up / vanish, 0.0, 1.0);
	float wide = (1.0 - along) * (0.85 + 0.15 * opening_dark_noise(p * 2.7 + 5.0));
	float inside = 1.0 - smoothstep(wide - 0.12, wide + 0.05, abs(side));
	float floor_seen = inside * (1.0 - smoothstep(0.0, 1.0, along));
	// the way's side walls closing in toward where it vanishes: a fainter band outside the floor, higher up, fading as they recede
	float high = clamp(up / (vanish * 2.0), 0.0, 1.0);
	float walls = smoothstep(wide + 0.05, wide + 0.35, abs(side)) * (1.0 - smoothstep(0.92, 1.0, abs(side))) * (1.0 - high);
	return max(floor_seen, 0.45 * walls) * step(0.0, up);
}

float passage_joint(float along, float every) {
	float off = abs(fract(along / every) - 0.5) * every;
	float soft = fwidth(along) + 0.02;
	return smoothstep(every * 0.5 - soft, every * 0.5, off);
}

vec4 passage_seen(vec3 eye, vec3 spot, vec3 wall, vec3 floor_in, vec3 dark) {
	vec3 across = vec3(-facing.z, 0.0, facing.x);
	vec3 o = vec3(dot(eye, across), eye.y - gate.z, dot(eye, facing) + gate.w);
	vec3 d = vec3(dot(spot, across), spot.y - gate.z, dot(spot, facing) + gate.w) - o;
	float half_wide = gate.x;
	float spring_at = max(gate.y - half_wide, 0.0);
	if (d.z <= 0.0001) {
		return vec4(dark, 0.0);
	}
	vec2 run = d.xy / d.z;
	vec2 in_at = o.xy - run * o.z;
	vec2 crown = vec2(in_at.x, in_at.y - spring_at);
	bool outside = abs(in_at.x) > half_wide || in_at.y < 0.0 || (crown.y > 0.0 && length(crown) > half_wide);
	float u = 0.0;
	float shade = 0.7;
	vec3 colour = wall;
	if (!outside) {
		u = PASSAGE_LONG;
		int met = 0;
		if (run.y < 0.0 && in_at.y / -run.y < u) {
			u = in_at.y / -run.y;
			met = 1;
		}
		float side = (half_wide - sign(run.x) * in_at.x) / max(abs(run.x), 0.0001);
		if (side < u && in_at.y + run.y * side <= spring_at) {
			u = side;
			met = 2;
		}
		float a = max(dot(run, run), 0.000001);
		float b = dot(crown, run);
		float under = b * b - a * (dot(crown, crown) - half_wide * half_wide);
		float vault = under > 0.0 ? (-b + sqrt(under)) / a : PASSAGE_LONG;
		if (vault > 0.0 && vault < u && in_at.y + run.y * vault > spring_at) {
			u = vault;
			met = 3;
		}
		vec2 hit = in_at + run * u;
		float n = opening_dark_noise(vec2(hit.x + hit.y, u) * 2.3);
		if (met == 1) {
			float joint = max(passage_joint(u, FLAG_LONG), passage_joint(hit.x + 0.4 * step(FLAG_LONG, mod(u, 2.0 * FLAG_LONG)), 0.8));
			colour = floor_in;
			shade = (0.95 + 0.15 * n) * (1.0 - 0.3 * joint);
		} else if (met == 2) {
			float course = floor(hit.y / COURSE_HIGH);
			float joint = max(passage_joint(hit.y, COURSE_HIGH), passage_joint(u + 0.45 * mod(course, 2.0), 0.9));
			shade = (0.62 + 0.16 * n) * (1.0 - 0.35 * joint);
		} else if (met == 3) {
			shade = (0.45 + 0.1 * n) * (1.0 - 0.35 * passage_joint(u, FLAG_LONG));
		} else {
			shade = 0.0;
		}
	}
	float lit = 1.0 - smoothstep(0.0, PASSAGE_LONG, u);
	return vec4(mix(dark, colour * shade, lit), lit);
}

void vertex() {
	at = VERTEX;
	vec3 eye = (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	from = PROJECTION_MATRIX[3][3] > 0.5 ? VERTEX - (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, -1.0, 0.0)).xyz * 100.0 : eye;
	if (lift > 0.0) {
		float off = dot(NORMAL, VERTEX - eye);
		if (off < -lift) {
			VERTEX = eye + (VERTEX - eye) * (1.0 + lift / off);
		}
	}
}

bool past_opening(vec3 eye, vec3 spot) {
	vec3 ray = spot - eye;
	float run = dot(ray, cut_into);
	if (cut.x <= 0.0 || run <= 0.0001) {
		return false;
	}
	vec3 hit = spot - ray * ((dot(spot, cut_into) + cut.z) / run);
	return abs(dot(hit, vec3(-cut_into.z, 0.0, cut_into.x))) > cut.x || hit.y > cut.y;
}

void fragment() {
	if (past_opening(from, at)) {
		discard;
	}
	float lit_in = -1.0;
	float edge = 0.0;
	float depth = 1.0;
	float path = 0.0;
	vec2 p = at.xy;
	if (shape == 0) {
		vec3 q = (at - centre) / max(half_size, vec3(0.01));
		vec3 axis = abs(facing);
		// across: the two axes of the opening's face, the rim where either reaches the bounds
		vec2 across = axis.x > 0.5 ? q.yz : (axis.y > 0.5 ? q.xz : q.xy);
		edge = mix(max(abs(across.x), abs(across.y)), length(across), 0.5);
		depth = 0.3;
		// a doorway's floor going in (a volume behind a side opening; a pit looking up or down has none): -1 at its foot, 1 at its top
		if (axis.y < 0.5) {
			float up = axis.x > 0.5 ? across.x : across.y;
			float side = axis.x > 0.5 ? across.y : across.x;
			path = opening_path((up + 1.0) * 0.5, side, 0.45, p);
		}
		p = (axis.x > 0.5 ? at.yz : (axis.y > 0.5 ? at.xz : at.xy));
	} else if (shape == 1) {
		p = UV;
		float w = max(half_width, 0.05);
		edge = p.y < spring ? abs(p.x) / w : length(vec2(p.x, p.y - spring)) / w;
		// the sill's haze, fading up from the floor, as the rim's
		edge = max(edge, (1.0 - smoothstep(0.0, 0.6, p.y)) * 0.9);
		depth = 0.0;
		// the way going in from the sill: up in units of the opening's height, across in its half widths
		path = opening_path(p.y / max(spring + w, 0.1), p.x / w, 0.4, p);
	} else if (shape == 5) {
		vec3 wall = srgb_in(tint);
		vec4 seen = passage_seen(from, at, wall, srgb_in(floor_tint), opening_deep_colour(1.0, at.xy + vec2(at.z), wall, srgb_in(deep)));
		lit_in = seen.a;
		ALBEDO = to_output(seen.rgb);
	} else if (shape == 3) {
		edge = COLOR.r;
		depth = 0.0;
		p = at.xz + vec2(at.y);
	} else {
		vec2 uv = UV * 2.0 - 1.0;
		// a hole seen at the land's level shows more of its sides than an arch does: its rim band wider (edge squared toward 1)
		edge = sqrt(max(abs(uv.x), abs(uv.y)));
		// at its lip the stone round it, deeper toward the middle (a hole seen at the land's level: 518's mine shaft), its walls going
		// down in faint rings toward the middle
		depth = 1.0 - edge;
		p = at.xz;
		float rings = 0.5 + 0.5 * sin(edge * 26.0 + opening_dark_noise(uv * 3.0) * 2.5);
		path = rings * smoothstep(0.15, 0.85, edge) * 0.35;
	}
	if (shape == 5) {
	} else if (shape == 4) {
		ALBEDO = to_output(opening_shaft_colour(UV.y, at.xz + vec2(at.y * 1.3), srgb_in(tint), srgb_in(deep)));
	} else {
		ALBEDO = to_output(opening_dark_colour(edge, depth, p, srgb_in(tint), path, srgb_in(deep), srgb_in(haze)));
	}
	ROUGHNESS = 1.0;
	AO = lit_in >= 0.0 ? mix(0.3, 1.0, lit_in) : (shape == 4 ? mix(1.0, 0.3, clamp(UV.y, 0.0, 1.0)) : mix(0.25, 1.0, clamp(edge, 0.0, 1.0)));
	AO_LIGHT_AFFECT = 0.0;
}
