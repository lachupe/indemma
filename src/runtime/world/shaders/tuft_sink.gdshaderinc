uniform vec3 tuft_focus = vec3(0.0);
uniform vec4 tuft_reach = vec4(26.0, 42.0, 6.0, 0.0);
uniform vec2 tuft_eye = vec2(130.0, 170.0);

float tuft_keep(vec3 tuft_at, vec3 eye) {
	vec3 tuft_hash = fract(tuft_at.xzx * 0.1031);
	tuft_hash += dot(tuft_hash, tuft_hash.yzx + 33.33);
	float tuft_share = fract((tuft_hash.x + tuft_hash.y) * tuft_hash.z);
	float tuft_out = mix(tuft_reach.x, tuft_reach.y, tuft_share);
	float keep = 1.0 - smoothstep(tuft_out - tuft_reach.z * 0.5, tuft_out + tuft_reach.z * 0.5,
		distance(tuft_at.xz, tuft_focus.xz));
	float tuft_eye_out = mix(tuft_eye.x, tuft_eye.y, tuft_share);
	keep *= 1.0 - smoothstep(tuft_eye_out - 8.0, tuft_eye_out + 8.0, distance(tuft_at, eye));
	return keep;
}
