uniform sampler2DArray scan_albedo_height : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray scan_normal_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_map : filter_linear_mipmap;
uniform vec3 scan_layers = vec3(0.0);
uniform vec3 scan_bumps = vec3(1.0);
uniform vec3 scan_grains = vec3(1.0);

const vec3 SCAN_TILE = vec3(16.0 / 7.0, 2.3, 16.0 / 7.0);
const vec2 SCAN_SHIFT = vec2(0.381966, 0.618034);
const float SCAN_DEPTH = 0.016;
const vec2 SCAN_NEAR = vec2(9.0, 16.0);
const float SCAN_MEAN = 0.5;

struct ScanRead {
	vec3 colour;
	vec3 normal;
	float roughness;
	float occlusion;
};

ScanRead scan_read(vec2 uv, vec3 world, vec3 face, vec3 normal, vec3 to_eye, float away, bool fine) {
	vec3 along_x = dFdx(world);
	vec3 along_y = dFdy(world);
	vec2 uv_x = dFdx(uv);
	vec2 uv_y = dFdy(uv);
	vec4 mapped = texture(surface_map, uv);
	float kind = floor(mapped.a * 7.0 + 0.5);
	vec3 pick = kind < 4.5 ? vec3(1.0, 0.0, 0.0) : (kind < 6.5 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
	float worn = step(0.5, kind);
	float layer = dot(pick, scan_layers);
	float bump = dot(pick, scan_bumps) * worn;
	float grain = dot(pick, scan_grains) * worn;

	vec3 size = abs(face);
	vec3 side = vec3(face.x < 0.0 ? -1.0 : 1.0, face.y < 0.0 ? -1.0 : 1.0, face.z < 0.0 ? -1.0 : 1.0);
	vec3 right = vec3(side.z, 0.0, 0.0);
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (size.y > size.x && size.y > size.z) {
		right = vec3(1.0, 0.0, 0.0);
		up = vec3(0.0, 0.0, -side.y);
	} else if (size.x > size.z) {
		right = vec3(0.0, 0.0, -side.x);
	}
	vec3 u_axis = right / SCAN_TILE;
	vec3 v_axis = -up / SCAN_TILE;
	vec2 at = vec2(dot(world, u_axis), dot(world, v_axis)) + SCAN_SHIFT * kind;
	vec2 at_x = vec2(dot(along_x, u_axis), dot(along_x, v_axis));
	vec2 at_y = vec2(dot(along_y, u_axis), dot(along_y, v_axis));
	float share = fine ? 1.0 - smoothstep(SCAN_NEAR.x, SCAN_NEAR.y, away) : 0.0;
	if (share > 0.0) {
		vec3 slant = -(to_eye - face * dot(to_eye, face)) * SCAN_DEPTH * bump * share;
		vec2 reach = vec2(dot(slant, u_axis), dot(slant, v_axis));
		vec2 seen = at;
		for (int i = 0; i < 3; i++) {
			seen = at + reach * (1.0 - textureGrad(scan_albedo_height, vec3(seen, layer), at_x, at_y).a);
		}
		at = seen;
	}
	vec4 colour = textureGrad(scan_albedo_height, vec3(at, layer), at_x, at_y);
	vec4 fine_read = textureGrad(scan_normal_rough, vec3(at, layer), at_x, at_y);

	vec3 facing_right = cross(vec3(0.0, 1.0, 0.0), normal);
	facing_right = length(facing_right) < 0.05 ? vec3(1.0, 0.0, 0.0) : normalize(facing_right);
	vec3 facing_up = cross(normal, facing_right);
	float turn = (uv_x.x * uv_y.y - uv_x.y * uv_y.x) * dot(cross(along_x, along_y), normal) > 0.0 ? -1.0 : 1.0;
	vec2 lean = mapped.rg * 2.0 - 1.0;
	vec2 rough_lean = (fine_read.rg * 2.0 - 1.0) * bump;

	float broad = cover_noise_at(world.xz * 0.31 + world.y * vec2(0.23, 0.41)) * 0.65 + cover_noise_at(world.xz * 1.1 + world.y * vec2(0.9, 0.7) + 17.0) * 0.35;
	float stone = fract(kind * 0.618034) - 0.5;
	ScanRead read;
	read.colour = mix(vec3(1.0), colour.rgb / SCAN_MEAN, grain) * (1.0 + worn * ((broad - 0.5) * 0.16 + (kind < 4.5 ? stone * 0.1 : 0.0)));
	read.normal = normalize(normal + right * rough_lean.x + up * rough_lean.y + facing_right * lean.x * turn + facing_up * lean.y);
	read.roughness = mix(0.4, fine_read.a, worn);
	read.occlusion = mapped.b * mix(1.0, fine_read.b, worn);
	return read;
}
