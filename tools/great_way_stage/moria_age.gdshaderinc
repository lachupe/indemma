uniform sampler2D stone : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres = 24.0;
uniform vec3 tint = vec3(1.0);
uniform float rough : hint_range(0.0, 1.0) = 0.5;
uniform float shine : hint_range(0.0, 1.0) = 0.3;
uniform vec3 dust_colour = vec3(0.15, 0.155, 0.165);
uniform vec3 film = vec3(0.7, 0.8, 0.92);
uniform float worn = 0.25;
uniform float base = 0.72;
uniform float heap = 0.28;
uniform float drift = 3.0;
uniform float patchy = 0.55;
uniform float stain = 0.6;
uniform float nose_dust = 0.2;
uniform float broken = 0.0;
uniform float pocket = 0.0;
uniform vec3 spill = vec3(0.0);
uniform vec3 bounce = vec3(0.0);
uniform float lean = 0.0;
uniform vec3 lamp = vec3(1000000.0);
uniform float close_by = 2.0;
uniform vec2 climb = vec2(0.0);
uniform float settle = 0.0;
uniform float ledge = 0.0;
uniform vec2 wander = vec2(0.22, 2.2);
uniform vec4 lanes[4];
uniform float lane_half[4];
uniform int lane_count = 0;
uniform vec3 feet[8];
uniform int foot_count = 0;
uniform vec4 room = vec4(-1000000.0, 1000000.0, 1000000.0, 0.0);
uniform vec4 flight = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec2 edge = vec2(0.0, 0.0);

float age_cell(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float age_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(age_cell(i), age_cell(i + vec2(1.0, 0.0)), f.x), mix(age_cell(i + vec2(0.0, 1.0)), age_cell(i + vec2(1.0, 1.0)), f.x), f.y);
}

float untrodden(vec2 p) {
	float stray = (age_noise(p * wander.x) - 0.5) * wander.y + (age_noise(p * 2.3) - 0.5) * 0.8 + (age_noise(p * 6.7) - 0.5) * 0.35;
	vec2 bend = p + (vec2(age_noise(p * 0.13 + 3.0), age_noise(p * 0.13 + 41.0)) - 0.5) * 2.6;
	float still = 1.0;
	for (int i = 0; i < lane_count; i++) {
		vec2 along = lanes[i].zw - lanes[i].xy;
		float t = clamp(dot(bend - lanes[i].xy, along) / max(dot(along, along), 0.0001), 0.0, 1.0);
		float off = length(bend - lanes[i].xy - along * t) + stray;
		still = min(still, smoothstep(lane_half[i] * 0.6, lane_half[i] * 1.4, off));
	}
	float scuffs = age_noise(p * 0.8 + 17.0) * 0.55 + age_noise(p * 2.9 + 5.0) * 0.3 + age_noise(p * 8.3) * 0.15;
	return max(still, broken * smoothstep(0.38, 0.62, scuffs));
}

float nearest(vec2 p) {
	float near = min(min(p.x - room.x, room.y - p.x), room.z - abs(p.y));
	for (int i = 0; i < foot_count; i++) {
		near = min(near, length(max(abs(p - feet[i].xy) - vec2(feet[i].z), vec2(0.0))));
	}
	return near;
}

float corner(vec2 p) {
	return 1.0 - smoothstep(0.2, drift, nearest(p));
}

float step_edge(float x) {
	for (int i = 0; i < 2; i++) {
		float into = x - flight[i] + edge.x;
		if (into > 0.0 && into < flight.w) {
			return 1.0 - step(edge.y, fract(into / flight.z) * flight.z);
		}
	}
	return 0.0;
}

float beside_wall(vec2 p) {
	return step(min(min(p.x - room.x, room.y - p.x), room.z - abs(p.y)), 1.2);
}

vec3 returned(vec3 place, vec3 out_of, vec3 share) {
	float turned = 1.0 - max(dot(out_of, normalize(lamp - place)), 0.0);
	return share * (1.0 + close_by * turned * (1.0 - smoothstep(3.0, 12.0, distance(place, lamp))));
}

float on_climb(float x) {
	return step(climb.x, x) * step(x, climb.y);
}

float dust_at(vec3 place, vec3 facing) {
	vec2 p = place.xz;
	float patches = age_noise(p * 0.35) * 0.6 + age_noise(p * 1.7) * 0.4;
	float lies = clamp(base + corner(p) * heap + (patches - 0.5) * patchy, 0.0, 1.0);
	float bare = mix(1.0, nose_dust, step_edge(p.x + 0.01));
	float holds = max(smoothstep(0.35, 0.85, facing.y), settle * on_climb(p.x));
	return holds * mix(worn, 1.0, untrodden(p)) * lies * bare;
}

vec3 dust_on(vec3 place) {
	vec2 p = place.xz;
	float reach = 0.15 + 2.4 * age_noise(p * 0.6 + 9.0) * age_noise(p * 0.27) + 0.6 * age_noise(p * 2.7);
	float grain = 0.8 + 0.25 * age_noise(p * 4.1) + 0.15 * age_noise(p * 13.0);
	return dust_colour * grain * (1.0 + pocket * (1.0 - smoothstep(0.0, reach, nearest(p))));
}

float stain_at(vec3 place, vec3 facing) {
	float along = abs(facing.x) > 0.5 ? place.z : place.x;
	float runs = smoothstep(0.35, 0.75, age_noise(vec2(along * 0.9, place.y * 0.12)));
	float clouds = smoothstep(0.4, 0.7, age_noise(vec2(along, place.y) * 0.3));
	float below = beside_wall(place.xz) * step(place.y, ledge) * (1.0 - smoothstep(0.0, 7.0, ledge - place.y));
	float drips = below * smoothstep(0.42, 0.7, age_noise(vec2(along * 2.3 + 7.0, place.y * 0.2)));
	return min((runs * 0.6 + clouds * 0.4 + drips * 0.6) * stain, 0.85) * (1.0 - step(0.5, abs(facing.y)));
}
