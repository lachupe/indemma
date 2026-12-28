shader_type spatial;
render_mode world_vertex_coords, cull_disabled, shadows_disabled, diffuse_burley;

#include "res://src/runtime/world/shaders/far_haze.gdshaderinc"

uniform sampler2D colours : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D facings : filter_linear_mipmap, repeat_disable;
uniform vec2 span = vec2(23.0, 30.6);
const float VIEWS = 8.0;
const vec2 GRID = vec2(4.0, 2.0);
varying vec3 at;
varying flat vec3 across;
varying flat vec3 ahead;
varying flat vec2 cell;
varying flat vec3 tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 to = CAMERA_POSITION_WORLD - root;
	ahead = normalize(vec3(to.x, 0.0, to.z));
	across = vec3(ahead.z, 0.0, -ahead.x);
	float turn = atan(ahead.x, ahead.z) - INSTANCE_CUSTOM.x;
	float view = mod(round(turn / TAU * VIEWS), VIEWS);
	cell = vec2(mod(view, GRID.x), floor(view / GRID.x));
	VERTEX = root + across * (UV.x - 0.5) * span.x * INSTANCE_CUSTOM.y * 1.08 + vec3(0.0, (1.0 - UV.y) * span.y * INSTANCE_CUSTOM.y, 0.0);
	at = VERTEX;
	float tone = INSTANCE_CUSTOM.z;
	tint = tone < 0.5 ? vec3(1.06, 1.03, 0.9) : (tone < 0.78 ? vec3(1.07, 0.97, 0.79) : vec3(0.82, 0.95, 0.78));
	tint *= 0.92 + 0.2 * fract(tone * 37.0);
}

void fragment() {
	vec2 uv = (cell + clamp(UV, vec2(0.01), vec2(0.99))) / GRID;
	vec4 seen = texture(colours, uv);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec2 pixels = uv * vec2(textureSize(colours, 0));
	vec2 dx = dFdx(pixels);
	vec2 dy = dFdy(pixels);
	float blur = 0.5 * log2(max(1.0, max(dot(dx, dx), dot(dy, dy))));
#else
	float blur = max(0.0, textureQueryLod(colours, uv).x);
#endif
	ALPHA = clamp(seen.a * (1.0 + 0.3 * blur), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	vec3 facing = texture(facings, uv).xyz * 2.0 - 1.0;
	float veil = veil_at(length(at - CAMERA_POSITION_WORLD));
	float leafy = smoothstep(0.1, 0.3, max(seen.r, max(seen.g, seen.b)) - min(seen.r, min(seen.g, seen.b)));
	ALBEDO = seen.rgb * mix(vec3(1.0), tint, leafy) * (1.0 - veil);
	EMISSION = haze * veil;
	BACKLIGHT = vec3(0.30, 0.32, 0.20) * (1.0 - veil);
	ROUGHNESS = 0.94;
	SPECULAR = 0.15;
	NORMAL = normalize((VIEW_MATRIX * vec4(across * facing.x + vec3(0.0, facing.y, 0.0) + ahead * facing.z, 0.0)).xyz);
}
