// ---- light: two encodes, not three
vec3 s_lit_sheen(vec3 colour, vec3 normal, vec3 sheen) {
	vec3 albedo = lit_linear(colour);
	vec3 sun = albedo * lit_sun * max(dot(normal, lit_sun_way), 0.0) + sheen;
	vec3 sky = albedo * lit_ambient;
	vec3 one = lit_split > 0.5 ? sky : sky + sun;
	vec3 out_colour = vec3(0.0);
	for (int k = 0; k < 2 + int(min(lit_split, 0.0)); k++) {
		out_colour += lit_encoded(one);
		one = lit_split > 0.5 ? sun : vec3(0.0);
	}
	return out_colour;
}
