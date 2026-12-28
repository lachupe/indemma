uniform vec4 leaf_tint : source_color = vec4(1.0);
uniform bool dry_leaves = false;

vec3 bush_layer(vec3 under, vec2 at, vec2 dx, vec2 dy, vec2 tile, float shade) {
	vec2 size = vec2(458.0, 486.0) / 1024.0;
	vec2 origin = vec2(49.0, 12.0) / 1024.0 + tile * 0.5;
	vec4 leaf = textureGrad(source_texture, origin + fract(at) * size, dx * size, dy * size);
	return mix(under, lit_linear(leaf.rgb) * shade, smoothstep(0.2, 0.55, leaf.a));
}

vec3 bush_core(vec3 point) {
	vec3 face = abs(cross(dFdx(point), dFdy(point)));
	vec3 p = point / 0.30;
	vec2 at = p.xy;
	if (face.x > face.y && face.x > face.z) {
		at = p.zy;
	} else if (face.y > face.z) {
		at = p.xz;
	}
	at.y = -at.y;
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	float clump = sin(p.x * 3.1 + p.y * 1.7) * sin(p.z * 2.7 - p.y * 2.3);
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	mat2 back = transpose(turn);
	vec3 colour = vec3(0.030, 0.062, 0.022);
	colour = bush_layer(colour, at * 1.31 + vec2(0.17, 0.63), dx * 1.31, dy * 1.31, vec2(1.0, 0.0), 0.34);
	colour = bush_layer(colour, turn * at * 1.13 + vec2(0.58, 0.21), turn * dx * 1.13, turn * dy * 1.13, vec2(0.0, 1.0), 0.52);
	colour = bush_layer(colour, back * at + vec2(0.91, 0.44), back * dx, back * dy, vec2(1.0, 1.0), 0.74 + 0.22 * clump);
	return colour * mix(0.55, 1.0, smoothstep(0.0, 0.7, point.y / 0.94));
}

vec4 bush_albedo(vec2 uv, vec2 local_xz) {
	vec3 linear_leaf;
	float alpha = 1.0;
	if (uv.x < -1.5) {
		linear_leaf = bush_core(vec3(local_xz.x, uv.y, local_xz.y));
	} else if (uv.x < 0.0) {
		return vec4(clamp(srgb_in(tint.rgb) * instance_tint.rgb + lift, vec3(0.0), vec3(1.0)), tint.a);
	} else {
		vec4 leaf = texture(source_texture, uv);
		linear_leaf = lit_linear(leaf.rgb);
		alpha = leaf.a;
	}
	vec3 colour = lit_encoded(linear_leaf * vec3(0.785, 1.0, 0.92) * instance_tint.rgb);
	float brightness = dot(colour, vec3(0.2126, 0.7152, 0.0722));
	vec3 dyed = dry_leaves ? srgb_in(tint.rgb) * brightness : mix(vec3(brightness), colour, saturation) * srgb_in(leaf_tint.rgb);
	return vec4(clamp(dyed + lift, vec3(0.0), vec3(1.0)), alpha * tint.a);
}
